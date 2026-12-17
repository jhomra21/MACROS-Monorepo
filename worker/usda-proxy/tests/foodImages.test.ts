import { describe, expect, it } from 'bun:test'
import { Hono } from 'hono'
import { createFoodImageApp, MAX_FOOD_IMAGE_BYTES } from '../src/foodImageRoute'
import type { FoodImageDependencies } from '../src/foodImageRoute'
import { imageKeyFromOpenFoodFactsURL, upstreamURLForImageKey } from '../src/foodImageKey'
import { fetchOpenFoodFactsProduct } from '../src/openFoodFacts'
import { normalizeOpenFoodFactsFood } from '../src/normalizedFood'
import { normalizeUSDAFood } from '../src/normalizedFood'

const KEY = '000/000/000/0000/front_en.4'

const JPEG = new Uint8Array([0xff, 0xd8, 0xff, 0xe0, 1, 2, 3, 4])

// Failure list W1-W10 in docs/plans/active/food-images-tracker.md.
function harness(overrides: Partial<FoodImageDependencies> = {}) {
  const store = new Map<string, { response: Response; expiresAt: number }>()
  const upstreamCalls: string[] = []
  const backgroundPromises: Promise<unknown>[] = []
  let now = 0

  const cache = {
    match: async (request: Request | string) => {
      const entry = store.get(new Request(request).url)

      if (entry == null || entry.expiresAt <= now) return undefined

      return entry.response.clone()
    },
    put: async (request: Request | string, response: Response) => {
      const maxAge = Number(response.headers.get('Cache-Control')?.match(/max-age=(\d+)/)?.[1] ?? 0)
      store.set(new Request(request).url, { response, expiresAt: now + maxAge * 1_000 })
    },
  }

  const dependencies: FoodImageDependencies = {
    cache,
    fetcher: async (input) => {
      upstreamCalls.push(String(input))

      return new Response(JPEG, { headers: { 'Content-Type': 'image/jpeg' } })
    },
    userAgent: 'test-agent',
    clientKey: '203.0.113.9',
    waitUntil: (promise: Promise<unknown>) => backgroundPromises.push(promise),
    ...overrides,
  }

  const app = new Hono<{ Bindings: Env }>()
  app.route('/v2/foods/images', createFoodImageApp(async () => dependencies))

  return {
    request: (path: string) => app.request(`/v2/foods/images/${path}`),
    upstreamCalls,
    backgroundPromises,
    advanceTime: (milliseconds: number) => { now += milliseconds },
  }
}

describe('food image keys', () => {
  it('derives a key from the 400 and 200 front photo URLs only', () => {
    const base = 'https://images.openfoodfacts.org/images/products/000/000/000/0000/front_en.4'

    expect(imageKeyFromOpenFoodFactsURL(`${base}.400.jpg`)).toBe(KEY)
    expect(imageKeyFromOpenFoodFactsURL(`${base}.200.jpg`)).toBe(KEY)
    expect(imageKeyFromOpenFoodFactsURL(`${base}.full.jpg`)).toBe(KEY)
  })

  it('rejects other hosts, schemes, queries, traversal and non-front images', () => {
    const bad = [
      'https://evil.example/images/products/000/000/000/0000/front_en.4.400.jpg',
      'http://images.openfoodfacts.org/images/products/000/000/000/0000/front_en.4.400.jpg',
      'https://images.openfoodfacts.org.evil.example/images/products/000/000/000/0000/front_en.4.400.jpg',
      'https://images.openfoodfacts.org/images/products/000/000/000/0000/front_en.4.400.jpg?x=1',
      'https://user@images.openfoodfacts.org/images/products/000/000/000/0000/front_en.4.400.jpg',
      'https://images.openfoodfacts.org/images/products/../../etc/front_en.4.400.jpg',
      'https://images.openfoodfacts.org/images/products/000/000/000/0000/ingredients_en.5.400.jpg',
      'https://images.openfoodfacts.org/images/products/000/000/000/0000/front_en.4.400.png',
      'not a url',
    ]

    for (const url of bad) expect(imageKeyFromOpenFoodFactsURL(url)).toBeUndefined()

    expect(imageKeyFromOpenFoodFactsURL(undefined)).toBeUndefined()
  })

  it('refuses to build an upstream URL for an invalid key', () => {
    expect(upstreamURLForImageKey(KEY, 'detail')).toBe(
      'https://images.openfoodfacts.org/images/products/000/000/000/0000/front_en.4.400.jpg',
    )
    expect(() => upstreamURLForImageKey('../x', 'thumb')).toThrow()
  })
})

describe('food image route', () => {
  it('serves an image with immutable edge cache headers and caches it (W10)', async () => {
    const { request, upstreamCalls } = harness()
    const first = await request(`detail/${KEY}`)

    expect(first.status).toBe(200)
    expect(first.headers.get('Content-Type')).toBe('image/jpeg')
    expect(first.headers.get('Cache-Control')).toBe('public, max-age=31536000, immutable')
    expect(first.headers.get('X-Content-Type-Options')).toBe('nosniff')
    expect(new Uint8Array(await first.arrayBuffer())).toEqual(JPEG)

    const second = await request(`detail/${KEY}`)

    expect(second.status).toBe(200)
    expect(upstreamCalls).toEqual([
      'https://images.openfoodfacts.org/images/products/000/000/000/0000/front_en.4.400.jpg',
    ])
  })

  it('uses the 200 pixel photo for thumb', async () => {
    const { request, upstreamCalls } = harness()
    await request(`thumb/${KEY}`)

    expect(upstreamCalls[0]).toEndWith('front_en.4.200.jpg')
  })

  it('rejects bad keys and sizes with 400 and never fetches (W1, W2, W9)', async () => {
    const { request, upstreamCalls } = harness()

    const paths = [
      'detail/..%2F..%2Fetc%2Fpasswd',
      'detail/000/000/000/0000/../../front_en.4',
      'detail/https://evil.example/x.jpg',
      `detail/${KEY}?x=1`.replace('?x=1', '%3Fx=1'),
      'detail/000/000/000/0000/front_en.4.400.jpg',
      'detail/',
      'full/' + KEY,
      'huge/' + KEY,
    ]

    for (const path of paths) expect((await request(path)).status).toBe(400)

    expect(upstreamCalls).toEqual([])
  })

  it('negative-caches an upstream 404 (W3)', async () => {
    let calls = 0

    const { request } = harness({
      fetcher: async () => {
        calls += 1

        return new Response('missing', { status: 404 })
      },
    })

    const first = await request(`thumb/${KEY}`)
    const second = await request(`thumb/${KEY}`)

    expect(first.status).toBe(404)
    expect(first.headers.get('Cache-Control')).toBe('public, max-age=3600')
    expect(second.status).toBe(404)
    expect(calls).toBe(1)
  })

  it('rejects HTML, oversize and redirect responses with a short unavailable cache (W4)', async () => {
    const responses = [
      () => new Response('<html></html>', { headers: { 'Content-Type': 'image/jpeg' } }),
      () => new Response(new Uint8Array(MAX_FOOD_IMAGE_BYTES + 1).fill(0xff), { headers: { 'Content-Type': 'image/jpeg' } }),
      () => new Response(JPEG, { headers: { 'Content-Length': String(10 * 1024 * 1024) } }),
      () => new Response(null, { status: 302, headers: { Location: 'https://evil.example/x.jpg' } }),
      () => new Response(JPEG, { status: 500 }),
    ]

    for (const makeResponse of responses) {
      const { request } = harness({ fetcher: async () => makeResponse() })

      const first = await request(`detail/${KEY}`)

      expect(first.status).toBe(503)
      expect(first.headers.get('Cache-Control')).toBe('public, max-age=300')
    }
  })

  it('returns quickly while a slow upstream fills the image cache in the background (W5)', async () => {
    let resolveUpstream: (response: Response) => void = () => undefined
    let calls = 0

    const { request, backgroundPromises } = harness({
      clientTimeoutMs: 10,
      timeoutMs: 1_000,
      fetcher: () => {
        calls += 1

        return new Promise<Response>((resolve) => { resolveUpstream = resolve })
      },
    })

    const started = Date.now()

    const response = await request(`detail/${KEY}`)

    expect(response.status).toBe(503)
    expect(response.headers.get('Cache-Control')).toBe('no-store')
    expect(Date.now() - started).toBeLessThan(1_000)
    expect(backgroundPromises).toHaveLength(1)

    resolveUpstream(new Response(JPEG, { headers: { 'Content-Type': 'image/jpeg' } }))
    await backgroundPromises[0]

    expect((await request(`detail/${KEY}`)).status).toBe(200)
    expect(calls).toBe(1)
  })

  it('passes the background fetch promise to waitUntil', async () => {
    let resolveUpstream: (response: Response) => void = () => undefined

    const { request, backgroundPromises } = harness({
      clientTimeoutMs: 10,
      timeoutMs: 1_000,
      fetcher: () => new Promise<Response>((resolve) => { resolveUpstream = resolve }),
    })

    await request(`detail/${KEY}`)
    expect(backgroundPromises[0]).toBeInstanceOf(Promise)

    resolveUpstream(new Response(JPEG))
    await backgroundPromises[0]
  })

  it('does not cache an upstream timeout', async () => {
    let calls = 0

    const { request } = harness({
      clientTimeoutMs: 100,
      timeoutMs: 10,
      fetcher: () => {
        calls += 1

        return new Promise<Response>(() => undefined)
      },
    })

    const response = await request(`detail/${KEY}`)
    const retry = await request(`detail/${KEY}`)

    expect(response.status).toBe(503)
    expect(response.headers.get('Cache-Control')).toBe('no-store')
    expect(retry.status).toBe(503)
    expect(retry.headers.get('Cache-Control')).toBe('no-store')
    expect(calls).toBe(2)
  })

  it('caches a hard failure that arrives after the client deadline', async () => {
    let resolveUpstream: (response: Response) => void = () => undefined

    const { request, backgroundPromises } = harness({
      clientTimeoutMs: 10,
      timeoutMs: 1_000,
      fetcher: () => new Promise<Response>((resolve) => { resolveUpstream = resolve }),
    })

    const first = await request(`detail/${KEY}`)

    expect(first.status).toBe(503)
    expect(first.headers.get('Cache-Control')).toBe('no-store')

    resolveUpstream(new Response('failure', { status: 500 }))
    await backgroundPromises[0]

    const cachedFailure = await request(`detail/${KEY}`)

    expect(cachedFailure.status).toBe(503)
    expect(cachedFailure.headers.get('Cache-Control')).toBe('public, max-age=300')
  })

  it('shares an in-flight fill with a second request and caches its successful image', async () => {
    let resolveUpstream: (response: Response) => void = () => undefined
    let calls = 0

    const { request, backgroundPromises } = harness({
      clientTimeoutMs: 10,
      timeoutMs: 1_000,
      fetcher: () => {
        calls += 1

        return new Promise<Response>((resolve) => { resolveUpstream = resolve })
      },
    })

    const first = await request(`detail/${KEY}`)

    expect(first.status).toBe(503)
    expect(first.headers.get('Cache-Control')).toBe('no-store')

    const secondRequest = request(`detail/${KEY}`)
    await new Promise((resolve) => setTimeout(resolve, 0))
    expect(calls).toBe(1)
    resolveUpstream(new Response(JPEG, { headers: { 'Content-Type': 'image/jpeg' } }))
    const second = await secondRequest

    expect(second.status).toBe(200)
    expect(calls).toBe(1)
    await backgroundPromises[0]
    expect((await request(`detail/${KEY}`)).status).toBe(200)
  })

  it('short-caches upstream failures and replaces the cache after expiry', async () => {
    let calls = 0

    const { request, advanceTime } = harness({
      fetcher: async () => {
        calls += 1

        return calls === 1 ? new Response('failed', { status: 500 }) : new Response(JPEG)
      },
    })

    const failed = await request(`detail/${KEY}`)
    const cachedFailure = await request(`detail/${KEY}`)

    expect(failed.status).toBe(503)
    expect(failed.headers.get('Cache-Control')).toBe('public, max-age=300')
    expect(cachedFailure.status).toBe(503)
    expect(calls).toBe(1)

    advanceTime(300_001)
    expect((await request(`detail/${KEY}`)).status).toBe(200)
    expect((await request(`detail/${KEY}`)).status).toBe(200)
    expect(calls).toBe(2)
  })

  it('rate limits cache misses with Retry-After but still serves cache hits (W6)', async () => {
    let allowed = true

    const { request } = harness({ limiter: { limit: async () => ({ success: allowed }) } })

    expect((await request(`detail/${KEY}`)).status).toBe(200)
    allowed = false
    expect((await request(`detail/${KEY}`)).status).toBe(200)

    const limited = await request('detail/000/000/000/0000/front_fr.1')

    expect(limited.status).toBe(429)
    expect(limited.headers.get('Retry-After')).toBe('60')
  })

  it('logs neither the key nor the client when upstream fails (W8)', async () => {
    const logged: string[] = []
    const original = console.warn
    console.warn = (...args: unknown[]) => void logged.push(args.join(' '))

    try {
      const { request } = harness({ fetcher: async () => new Response('x', { status: 500 }) })
      await request(`detail/${KEY}`)
    } finally {
      console.warn = original
    }

    expect(logged.length).toBe(1)
    expect(logged[0]).not.toContain('301/762')
    expect(logged[0]).not.toContain('203.0.113.9')
  })
})

describe('imageKey from upstream payloads (W7)', () => {
  const base = 'https://images.openfoodfacts.org/images/products/000/000/000/0000/front_en.4'

  const lookup = (product: { image_front_url?: unknown; image_front_small_url?: unknown }) =>
    fetchOpenFoodFactsProduct(
      '0000000000000',
      { userAgent: 'test', singleRequest: true },
      async () => Response.json({ product: { code: '0000000000000', product_name: 'Nutella', ...product } }),
    )

  it('maps the front photo, prefers 400 then falls back to 200, and drops hostile URLs', async () => {
    expect((await lookup({ image_front_url: `${base}.400.jpg` })).imageKey).toBe(KEY)
    expect((await lookup({ image_front_small_url: `${base}.200.jpg` })).imageKey).toBe(KEY)
    expect((await lookup({ image_front_url: 'https://evil.example/a.jpg' })).imageKey).toBeUndefined()
    expect((await lookup({ image_front_url: 42 })).imageKey).toBeUndefined()
    expect((await lookup({})).imageKey).toBeUndefined()
  })
})

describe('imageKey on normalized foods (W7)', () => {
  const nutrients = { 'energy-kcal_100g': 539, proteins_100g: 6, fat_100g: 31, carbohydrates_100g: 58 }

  it('passes the key through and omits it when the product has no photo', () => {
    const withImage = normalizeOpenFoodFactsFood({ code: '0000000000000', product_name: 'Nutella', nutriments: nutrients, imageKey: KEY })
    const without = normalizeOpenFoodFactsFood({ code: '0000000000000', product_name: 'Nutella', nutriments: nutrients })

    expect(withImage?.imageKey).toBe(KEY)
    expect(without?.imageKey).toBeUndefined()
    expect({ ...withImage, imageKey: undefined }).toEqual({ ...without, imageKey: undefined })
  })

  it('never gives USDA foods a key', () => {
    const food = normalizeUSDAFood({
      id: 'usda:1', name: 'Banana', servingDescription: '1 medium', sourceName: 'USDA', sourceURL: 'https://example.test',
      caloriesPerServing: 105, proteinPerServing: 1, fatPerServing: 0, carbsPerServing: 27,
    })

    expect(food.imageKey).toBeUndefined()
  })
})
