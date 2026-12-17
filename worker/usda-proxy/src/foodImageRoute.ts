import { Hono } from 'hono'
import type { Context } from 'hono'
import { awaitWithAbort } from './http'
import { isFoodImageKey, isFoodImageSize, upstreamURLForImageKey } from './foodImageKey'
import type { FoodImageSize } from './foodImageKey'
import { enforceRateLimit } from './rateLimit'
import type { RateLimiter } from './rateLimit'
import type { HTTPFetcher } from './types'

export const MAX_FOOD_IMAGE_BYTES = 2 * 1024 * 1024

// Keep the same upstream request alive in waitUntil after the client deadline, but bound its background lifetime.
const UPSTREAM_TIMEOUT_MS = 20_000

const CLIENT_TIMEOUT_MS = 8_000

const IMMUTABLE_CACHE_CONTROL = 'public, max-age=31536000, immutable'

const MISSING_CACHE_CONTROL = 'public, max-age=3600'

const UNAVAILABLE_CACHE_CONTROL = 'public, max-age=300'

const imageFills = new Map<string, Promise<Response>>()

export interface FoodImageDependencies {
  cache: Pick<Cache, 'match' | 'put'>
  fetcher: HTTPFetcher
  waitUntil: (promise: Promise<unknown>) => void
  limiter?: RateLimiter
  userAgent: string
  clientKey: string
  timeoutMs?: number
  clientTimeoutMs?: number
}

type ImageType = 'image/jpeg' | 'image/webp'

class UpstreamImageError extends Error {}

// The key is validated before it reaches the cache or upstream, and it is never logged,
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
  const cacheRequest = new Request(`https://food-images.invalid/${size}/${key}`)
  const cached = await deps.cache.match(cacheRequest)

  if (cached != null) return cached

  const limited = await enforceRateLimit(deps.limiter, deps.clientKey)

  if (limited != null) return limited

  const backgroundFill = startImageFill(cacheRequest, upstreamURLForImageKey(key, size), deps)

  // A separate timeout bounds only this response; the upstream fill remains registered with waitUntil.
  const clientSignal = AbortSignal.timeout(deps.clientTimeoutMs ?? CLIENT_TIMEOUT_MS)

  try {
    return await awaitWithAbort(backgroundFill, clientSignal)
  } catch {
    return errorResponse(503, 'Food image is unavailable right now.')
  }
}

function startImageFill(cacheRequest: Request, url: string, deps: FoodImageDependencies): Promise<Response> {
  const cacheKey = cacheRequest.url
  const activeFill = imageFills.get(cacheKey)

  if (activeFill != null) return activeFill

  const backgroundFill = fillImageCache(cacheRequest, url, deps)
  imageFills.set(cacheKey, backgroundFill)

  const removeFill = () => {
    if (imageFills.get(cacheKey) === backgroundFill) imageFills.delete(cacheKey)
  }

  void backgroundFill.then(removeFill, removeFill)
  deps.waitUntil(backgroundFill)

  return backgroundFill
}

async function fillImageCache(
  cacheRequest: Request,
  url: string,
  deps: FoodImageDependencies,
): Promise<Response> {
  try {
    const image = await fetchUpstreamImage(url, deps)

    if (image == null) {
      const missing = errorResponse(404, 'Image not found.', MISSING_CACHE_CONTROL)
      await deps.cache.put(cacheRequest, missing.clone())

      return missing
    }

    const response = new Response(image.bytes, {
      headers: {
        'Content-Type': image.type,
        'Cache-Control': IMMUTABLE_CACHE_CONTROL,
        'X-Content-Type-Options': 'nosniff',
      },
    })

    await deps.cache.put(cacheRequest, response.clone())

    return response
  } catch (error) {
    console.warn(JSON.stringify({ phase: 'food-image', outcome: 'upstream-unavailable' }))

    if (error instanceof UpstreamImageError) {
      const unavailable = errorResponse(503, 'Food image is unavailable right now.', UNAVAILABLE_CACHE_CONTROL)
      await deps.cache.put(cacheRequest, unavailable.clone())

      return unavailable
    }

    return errorResponse(503, 'Food image is unavailable right now.')
  }
}

async function fetchUpstreamImage(
  url: string,
  deps: FoodImageDependencies,
): Promise<{ bytes: ArrayBuffer; type: ImageType } | null> {
  const signal = AbortSignal.timeout(deps.timeoutMs ?? UPSTREAM_TIMEOUT_MS)

  const response = await awaitWithAbort(
    deps.fetcher(url, {
      headers: { 'User-Agent': deps.userAgent, Accept: 'image/jpeg,image/webp' },
      redirect: 'manual',
      signal,
    }),
    signal,
  )

  if (response.status === 404) return null

  if (response.status !== 200) throw new UpstreamImageError('Unexpected upstream status.')

  const declaredLength = Number(response.headers.get('Content-Length') ?? 0)

  if (declaredLength > MAX_FOOD_IMAGE_BYTES) throw new UpstreamImageError('Image is too large.')

  const bytes = await awaitWithAbort(readCapped(response), signal)
  const type = sniffImageType(new Uint8Array(bytes))

  if (type == null) throw new UpstreamImageError('Upstream body is not an image.')

  return { bytes, type }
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

function sniffImageType(bytes: Uint8Array): ImageType | null {
  if (bytes.length > 3 && bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff) return 'image/jpeg'

  const isRiff = bytes.length > 12 && String.fromCharCode(...bytes.slice(0, 4)) === 'RIFF'

  if (isRiff && String.fromCharCode(...bytes.slice(8, 12)) === 'WEBP') return 'image/webp'

  return null
}

function errorResponse(status: number, message: string, cacheControl = 'no-store'): Response {
  return new Response(JSON.stringify({ error: message }), {
    status,
    headers: { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': cacheControl },
  })
}
