import { Hono } from 'hono'
import type { Context } from 'hono'
import { awaitWithAbort } from './http'
import { backupImageId, backupImageURL, backupLocationForKey, backupProductURL } from './foodImageBackup'
import type { BackupLocation } from './foodImageBackup'
import { isFoodImageKey, isFoodImageSize, upstreamURLForImageKey } from './foodImageKey'
import type { FoodImageSize } from './foodImageKey'
import {
  STAND_IN_CACHE_CONTROL,
  backupObjectMetadata,
  failedBeforeHedge,
  fillOutcome,
  imageCacheControl,
  isBackupObject,
  isImageType,
  otherSize,
  r2ObjectKey,
  responsePolicy,
  sniffImageType,
} from './foodImagePolicy'
import type { FoodImageOutcome, ImageSource, ImageType, UpstreamResult } from './foodImagePolicy'
import { enforceRateLimit } from './rateLimit'
import type { RateLimiter } from './rateLimit'
import type { HTTPFetcher } from './types'

export const MAX_FOOD_IMAGE_BYTES = 2 * 1024 * 1024

// Keep the same upstream request alive in waitUntil after the client deadline, but bound its background lifetime.
export const FOOD_IMAGE_UPSTREAM_TIMEOUT_MS = 28_000

export const FOOD_IMAGE_CLIENT_TIMEOUT_MS = 8_000

// The backup starts this long after the CDN request if the CDN has not produced a complete image; two 5 s requests fit the fill budget.
// Healthy CDN photos normally finish sooner. Do not go lower: Open Food Facts allows 15 product reads a minute per IP.
export const FOOD_IMAGE_BACKUP_DELAY_MS = 1_200

export const FOOD_IMAGE_BACKUP_TIMEOUT_MS = 5_000

export const FOOD_IMAGE_UPGRADE_TIMEOUT_MS = 8_000

const MAX_PRODUCT_JSON_BYTES = 256 * 1024

export interface FoodImageBucket {
  get(key: string): Promise<{
    body: ReadableStream<Uint8Array>
    httpMetadata?: { contentType?: string }
    customMetadata?: Record<string, string>
  } | null>
  put(
    key: string,
    value: ArrayBuffer,
    options: { httpMetadata: { contentType: string }; customMetadata?: Record<string, string> },
  ): Promise<{ key: string }>
}

export interface FoodImageDependencies {
  bucket: FoodImageBucket
  fetcher: HTTPFetcher
  waitUntil: (promise: Promise<unknown>) => void
  limiter?: RateLimiter
  userAgent: string
  clientKey: string
  timeoutMs?: number
  clientTimeoutMs?: number
  backupDelayMs?: number
  backupTimeoutMs?: number
  upgradeTimeoutMs?: number
}

type StoredImage =
  | { kind: 'hit'; body: ReadableStream; type: ImageType; backup: boolean }
  | { kind: 'miss'; r2Failed: boolean }

interface Filled {
  result: UpstreamResult
  source: ImageSource
  backupTried: boolean
}

interface Answer {
  filled: Filled
  response: Response
  outcome: FoodImageOutcome
}

class UpstreamImageError extends Error {}

// The key is validated before it reaches R2 or upstream, and it is never logged,
// so a request can never name a host or path other than a front photo on the image CDN or its AWS mirror.
export function createFoodImageApp(dependencies: (c: Context<{ Bindings: Env }>) => Promise<FoodImageDependencies>) {
  const app = new Hono<{ Bindings: Env }>()

  app.get('/:size/*', async (c) => {
    const size = c.req.param('size')
    const key = decodedKey(c.req.path, size)

    if (!isFoodImageSize(size) || key == null || !isFoodImageKey(key)) {
      return errorResponse(400, 'Invalid image request.')
    }

    return serveFoodImage(size, key, await dependencies(c))
  })

  return app
}

function decodedKey(path: string, size: string): string | undefined {
  const marker = `/${size}/`
  const start = path.indexOf(marker)

  return start < 0 ? undefined : path.slice(start + marker.length)
}

async function serveFoodImage(size: FoodImageSize, key: string, deps: FoodImageDependencies): Promise<Response> {
  const startedAt = Date.now()
  const objectKey = r2ObjectKey(size, key)
  const stored = await readStored(deps.bucket, objectKey)

  if (stored.kind === 'hit') {
    logOutcome('r2-hit', Date.now() - startedAt)

    // A backup copy is served as is; the CDN gets one background attempt per request to replace it.
    if (stored.backup) deps.waitUntil(upgradeFromCDN(objectKey, upstreamURLForImageKey(key, size), deps))

    return imageResponse(stored.body, stored.type, imageCacheControl(stored.backup ? 'backup' : 'cdn'))
  }

  const limited = await enforceRateLimit(deps.limiter, deps.clientKey)

  if (limited != null) return limited

  const answer = answerFromUpstream(size, key, deps)
  deps.waitUntil(storeAndLog(answer, objectKey, deps, stored.r2Failed, startedAt))

  // A separate timeout bounds only this response; the upstream fill remains registered with waitUntil.
  const clientSignal = AbortSignal.timeout(deps.clientTimeoutMs ?? FOOD_IMAGE_CLIENT_TIMEOUT_MS)

  try {
    return (await awaitWithAbort(answer, clientSignal)).response
  } catch {
    // The fill logs this request when it ends.
    return (await readStandIn(size, key, deps)) ?? resultResponse({ kind: 'timeout' })
  }
}

async function readStored(bucket: FoodImageBucket, objectKey: string): Promise<StoredImage> {
  try {
    const object = await bucket.get(objectKey)
    const type = object?.httpMetadata?.contentType

    if (object == null || !isImageType(type)) return { kind: 'miss', r2Failed: false }

    return { kind: 'hit', body: object.body, type, backup: isBackupObject(object.customMetadata) }
  } catch {
    return { kind: 'miss', r2Failed: true }
  }
}

// The other size of the same photo is a better answer than an error, but it is never copied to the requested key.
async function readStandIn(size: FoodImageSize, key: string, deps: FoodImageDependencies): Promise<Response | undefined> {
  const stored = await readStored(deps.bucket, r2ObjectKey(otherSize(size), key))

  return stored.kind === 'hit' ? imageResponse(stored.body, stored.type, STAND_IN_CACHE_CONTROL) : undefined
}

async function answerFromUpstream(size: FoodImageSize, key: string, deps: FoodImageDependencies): Promise<Answer> {
  const filled = await resolveImage(size, key, deps)
  const { result, source, backupTried } = filled

  if (result.kind === 'image') {
    return { filled, response: imageResponse(result.bytes, result.type, imageCacheControl(source)), outcome: fillOutcome(result, source, backupTried) }
  }

  const standIn = result.kind === 'missing' ? undefined : await readStandIn(size, key, deps)

  return standIn == null
    ? { filled, response: resultResponse(result), outcome: fillOutcome(result, source, backupTried) }
    : { filled, response: standIn, outcome: 'stand-in' }
}

// Runs in waitUntil: the client already has its answer, so the write only decides the logged outcome, not the logged time.
async function storeAndLog(
  answer: Promise<Answer>,
  objectKey: string,
  deps: FoodImageDependencies,
  r2ReadFailed: boolean,
  startedAt: number,
): Promise<void> {
  const { filled, outcome } = await answer
  const ms = Date.now() - startedAt
  const metadata = filled.source === 'backup' ? backupObjectMetadata() : undefined
  const stored = filled.result.kind === 'image' ? await storeImage(deps.bucket, objectKey, filled.result, metadata) : true

  logOutcome(!stored || r2ReadFailed ? 'r2-error' : outcome, ms)
}

async function storeImage(
  bucket: FoodImageBucket,
  objectKey: string,
  image: { bytes: ArrayBuffer; type: ImageType },
  customMetadata?: Record<string, string>,
) {
  try {
    await bucket.put(objectKey, image.bytes, { httpMetadata: { contentType: image.type }, customMetadata })

    return true
  } catch {
    return false
  }
}

// The first valid image wins and the other request is aborted. A CDN 404 is final: the backup never answers for a photo OFF says is gone.
async function resolveImage(size: FoodImageSize, key: string, deps: FoodImageDependencies): Promise<Filled> {
  const cdnAbort = new AbortController()
  const backupAbort = new AbortController()
  const cdnDeadline = AbortSignal.timeout(deps.timeoutMs ?? FOOD_IMAGE_UPSTREAM_TIMEOUT_MS)
  const hedgeSignal = AbortSignal.timeout(deps.backupDelayMs ?? FOOD_IMAGE_BACKUP_DELAY_MS)
  const hedge = new Promise<'hedge'>((resolve) => hedgeSignal.addEventListener('abort', () => resolve('hedge'), { once: true }))
  const cdn = fetchUpstreamImage(upstreamURLForImageKey(key, size), deps, AbortSignal.any([cdnDeadline, cdnAbort.signal]))
  const early = await Promise.race([cdn, hedge])

  if (early !== 'hedge' && !failedBeforeHedge(early, cdnDeadline.aborted)) return { result: early, source: 'cdn', backupTried: false }

  const backup = fetchBackupImage(key, deps, backupAbort.signal)

  const first = await Promise.race([
    cdn.then((result) => ({ source: 'cdn' as const, result })),
    backup.then((result) => ({ source: 'backup' as const, result })),
  ])

  if (first.result.kind === 'image' || (first.source === 'cdn' && first.result.kind === 'missing')) {
    cdnAbort.abort()
    backupAbort.abort()

    return { ...first, backupTried: true }
  }

  if (first.source === 'backup') return { result: await cdn, source: 'cdn', backupTried: true }

  const backupResult = await backup

  return backupResult.kind === 'image'
    ? { result: backupResult, source: 'backup', backupTried: true }
    : { ...first, backupTried: true }
}

async function fetchBackupImage(key: string, deps: FoodImageDependencies, signal: AbortSignal): Promise<UpstreamResult> {
  const location = backupLocationForKey(key)

  if (location == null) return { kind: 'failed' }

  try {
    const imgid = await requestBackupImageId(location, deps, signal)

    if (imgid == null) return { kind: 'failed' }

    const result = await requestImage(backupImageURL(location, imgid), deps, backupSignal(deps, signal))

    return result.kind === 'image' ? result : { kind: 'failed' }
  } catch {
    return { kind: 'failed' }
  }
}

function backupSignal(deps: FoodImageDependencies, external: AbortSignal): AbortSignal {
  return AbortSignal.any([AbortSignal.timeout(deps.backupTimeoutMs ?? FOOD_IMAGE_BACKUP_TIMEOUT_MS), external])
}

async function requestBackupImageId(location: BackupLocation, deps: FoodImageDependencies, external: AbortSignal) {
  const signal = backupSignal(deps, external)

  const response = await awaitWithAbort(
    deps.fetcher(backupProductURL(location), {
      headers: { 'User-Agent': deps.userAgent, Accept: 'application/json' },
      redirect: 'manual',
      signal,
    }),
    signal,
  )

  if (response.status !== 200) return undefined

  const bytes = await awaitWithAbort(readCapped(response, MAX_PRODUCT_JSON_BYTES), signal)

  return backupImageId(new TextDecoder().decode(bytes), location)
}

// Upgrades are best effort: a failure only logs, and the next request for the object tries again.
async function upgradeFromCDN(objectKey: string, url: string, deps: FoodImageDependencies): Promise<void> {
  const startedAt = Date.now()
  const result = await fetchUpstreamImage(url, deps, AbortSignal.timeout(deps.upgradeTimeoutMs ?? FOOD_IMAGE_UPGRADE_TIMEOUT_MS))
  const upgraded = result.kind === 'image' && (await storeImage(deps.bucket, objectKey, result))

  logOutcome(upgraded ? 'upgrade-ok' : 'upgrade-failed', Date.now() - startedAt)
}

async function fetchUpstreamImage(url: string, deps: FoodImageDependencies, signal: AbortSignal): Promise<UpstreamResult> {
  try {
    return await requestImage(url, deps, signal)
  } catch (error) {
    return { kind: error instanceof UpstreamImageError ? 'failed' : 'timeout' }
  }
}

async function requestImage(url: string, deps: FoodImageDependencies, signal: AbortSignal): Promise<UpstreamResult> {
  const response = await awaitWithAbort(
    deps.fetcher(url, {
      headers: { 'User-Agent': deps.userAgent, Accept: 'image/jpeg,image/webp' },
      redirect: 'manual',
      signal,
    }),
    signal,
  )

  if (response.status === 404) return { kind: 'missing' }

  if (response.status !== 200) throw new UpstreamImageError('Unexpected upstream status.')

  const declaredLength = Number(response.headers.get('Content-Length') ?? 0)

  if (declaredLength > MAX_FOOD_IMAGE_BYTES) throw new UpstreamImageError('Image is too large.')

  const bytes = await awaitWithAbort(readCapped(response, MAX_FOOD_IMAGE_BYTES), signal)
  const type = sniffImageType(new Uint8Array(bytes))

  if (type == null) throw new UpstreamImageError('Upstream body is not an image.')

  return { kind: 'image', bytes, type }
}

async function readCapped(response: Response, limit: number): Promise<ArrayBuffer> {
  const reader = response.body?.getReader()

  if (reader == null) throw new UpstreamImageError('Empty body.')

  const chunks: Uint8Array[] = []
  let total = 0

  for (;;) {
    const { done, value } = await reader.read()

    if (done) break

    total += value.byteLength

    if (total > limit) {
      await reader.cancel()
      throw new UpstreamImageError('Image is too large.')
    }

    chunks.push(value)
  }

  const joined = new Uint8Array(total)
  let offset = 0

  for (const chunk of chunks) {
    joined.set(chunk, offset)
    offset += chunk.byteLength
  }

  return joined.buffer
}

function resultResponse(result: UpstreamResult): Response {
  if (result.kind === 'image') return imageResponse(result.bytes, result.type, imageCacheControl('cdn'))

  const policy = responsePolicy(result)

  return errorResponse(policy.status, policy.message ?? '', policy.cacheControl)
}

function imageResponse(body: ReadableStream | ArrayBuffer, type: ImageType, cacheControl: string): Response {
  return new Response(body, {
    headers: {
      'Content-Type': type,
      'Cache-Control': cacheControl,
      'X-Content-Type-Options': 'nosniff',
    },
  })
}

const INFO_OUTCOMES: readonly FoodImageOutcome[] = ['r2-hit', 'upstream-ok', 'upstream-404', 'backup-ok', 'upgrade-ok']

// One line per request that reaches this code; the key and the client are never logged.
function logOutcome(outcome: FoodImageOutcome, ms: number): void {
  const line = JSON.stringify({ phase: 'food-image', outcome, ms })

  if (INFO_OUTCOMES.includes(outcome)) console.info(line)
  else console.warn(line)
}

function errorResponse(status: number, message: string, cacheControl = 'no-store'): Response {
  return new Response(JSON.stringify({ error: message }), {
    status,
    headers: { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': cacheControl },
  })
}
