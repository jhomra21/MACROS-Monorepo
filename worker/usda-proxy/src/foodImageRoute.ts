import { Hono } from 'hono'
import type { Context } from 'hono'
import { awaitWithAbort } from './http'
import { isFoodImageKey, isFoodImageSize, upstreamURLForImageKey } from './foodImageKey'
import type { FoodImageSize } from './foodImageKey'
import {
  IMMUTABLE_CACHE_CONTROL,
  isImageType,
  r2ObjectKey,
  responsePolicy,
  sniffImageType,
} from './foodImagePolicy'
import type { FoodImageOutcome, ImageType, UpstreamResult } from './foodImagePolicy'
import { enforceRateLimit } from './rateLimit'
import type { RateLimiter } from './rateLimit'
import type { HTTPFetcher } from './types'

export const MAX_FOOD_IMAGE_BYTES = 2 * 1024 * 1024

// Keep the same upstream request alive in waitUntil after the client deadline, but bound its background lifetime.
export const FOOD_IMAGE_UPSTREAM_TIMEOUT_MS = 28_000

export const FOOD_IMAGE_CLIENT_TIMEOUT_MS = 8_000

export interface FoodImageBucket {
  get(key: string): Promise<{ body: ReadableStream<Uint8Array>; httpMetadata?: { contentType?: string } } | null>
  put(key: string, value: ArrayBuffer, options: { httpMetadata: { contentType: string } }): Promise<{ key: string }>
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
}

type StoredImage = { kind: 'hit'; body: ReadableStream; type: ImageType } | { kind: 'miss'; r2Failed: boolean }

class UpstreamImageError extends Error {}

// The key is validated before it reaches R2 or upstream, and it is never logged,
// so a request can never name a host or path other than a front photo on the image CDN.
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
    logOutcome('r2-hit', startedAt)

    return imageResponse(stored.body, stored.type)
  }

  const limited = await enforceRateLimit(deps.limiter, deps.clientKey)

  if (limited != null) return limited

  const fill = fillFromUpstream(objectKey, upstreamURLForImageKey(key, size), deps, stored.r2Failed, startedAt)
  deps.waitUntil(fill)

  // A separate timeout bounds only this response; the upstream fill remains registered with waitUntil.
  const clientSignal = AbortSignal.timeout(deps.clientTimeoutMs ?? FOOD_IMAGE_CLIENT_TIMEOUT_MS)

  try {
    return await awaitWithAbort(fill, clientSignal)
  } catch {
    return resultResponse({ kind: 'timeout' })
  }
}

async function readStored(bucket: FoodImageBucket, objectKey: string): Promise<StoredImage> {
  try {
    const object = await bucket.get(objectKey)
    const type = object?.httpMetadata?.contentType

    return object != null && isImageType(type) ? { kind: 'hit', body: object.body, type } : { kind: 'miss', r2Failed: false }
  } catch {
    return { kind: 'miss', r2Failed: true }
  }
}

async function fillFromUpstream(
  objectKey: string,
  url: string,
  deps: FoodImageDependencies,
  r2ReadFailed: boolean,
  startedAt: number,
): Promise<Response> {
  const result = await fetchUpstreamImage(url, deps)
  const r2Failed = result.kind === 'image' ? !(await storeImage(deps.bucket, objectKey, result)) || r2ReadFailed : r2ReadFailed

  logOutcome(r2Failed ? 'r2-error' : responsePolicy(result).outcome, startedAt)

  return resultResponse(result)
}

async function storeImage(bucket: FoodImageBucket, objectKey: string, image: { bytes: ArrayBuffer; type: ImageType }) {
  try {
    await bucket.put(objectKey, image.bytes, { httpMetadata: { contentType: image.type } })

    return true
  } catch {
    return false
  }
}

async function fetchUpstreamImage(url: string, deps: FoodImageDependencies): Promise<UpstreamResult> {
  try {
    return await requestUpstreamImage(url, deps)
  } catch (error) {
    return { kind: error instanceof UpstreamImageError ? 'failed' : 'timeout' }
  }
}

async function requestUpstreamImage(url: string, deps: FoodImageDependencies): Promise<UpstreamResult> {
  const signal = AbortSignal.timeout(deps.timeoutMs ?? FOOD_IMAGE_UPSTREAM_TIMEOUT_MS)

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

  const bytes = await awaitWithAbort(readCapped(response), signal)
  const type = sniffImageType(new Uint8Array(bytes))

  if (type == null) throw new UpstreamImageError('Upstream body is not an image.')

  return { kind: 'image', bytes, type }
}

async function readCapped(response: Response): Promise<ArrayBuffer> {
  const reader = response.body?.getReader()

  if (reader == null) throw new UpstreamImageError('Empty body.')

  const chunks: Uint8Array[] = []
  let total = 0

  for (;;) {
    const { done, value } = await reader.read()

    if (done) break

    total += value.byteLength

    if (total > MAX_FOOD_IMAGE_BYTES) {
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
  if (result.kind === 'image') return imageResponse(result.bytes, result.type)

  const policy = responsePolicy(result)

  return errorResponse(policy.status, policy.message ?? '', policy.cacheControl)
}

function imageResponse(body: ReadableStream | ArrayBuffer, type: ImageType): Response {
  return new Response(body, {
    headers: {
      'Content-Type': type,
      'Cache-Control': IMMUTABLE_CACHE_CONTROL,
      'X-Content-Type-Options': 'nosniff',
    },
  })
}

// One line per request that reaches this code; the key and the client are never logged.
function logOutcome(outcome: FoodImageOutcome, startedAt: number): void {
  const line = JSON.stringify({ phase: 'food-image', outcome, ms: Date.now() - startedAt })

  if (outcome === 'r2-hit' || outcome === 'upstream-ok' || outcome === 'upstream-404') console.info(line)
  else console.warn(line)
}

function errorResponse(status: number, message: string, cacheControl = 'no-store'): Response {
  return new Response(JSON.stringify({ error: message }), {
    status,
    headers: { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': cacheControl },
  })
}
