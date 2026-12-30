import { describe, expect, it } from 'bun:test'
import { Hono } from 'hono'
import { createFoodImageApp, MAX_FOOD_IMAGE_BYTES } from '../src/foodImageRoute'
import type { FoodImageBucket, FoodImageDependencies } from '../src/foodImageRoute'
import { imageKeyFromOpenFoodFactsURL, upstreamURLForImageKey } from '../src/foodImageKey'
import { fetchOpenFoodFactsProduct } from '../src/openFoodFacts'
import { normalizeOpenFoodFactsFood } from '../src/normalizedFood'
import { normalizeUSDAFood } from '../src/normalizedFood'

const KEY = '000/000/000/0000/front_en.4'

const JPEG = new Uint8Array([0xff, 0xd8, 0xff, 0xe0, 1, 2, 3, 4])

const WEBP = new Uint8Array([0x52, 0x49, 0x46, 0x46, 0, 0, 0, 0, 0x57, 0x45, 0x42, 0x50, 1, 2])

const DETAIL_OBJECT_KEY = `off/detail/${KEY}.jpg`

function fakeBucket(overrides: Partial<FoodImageBucket> = {}) {
  const objects = new Map<string, { bytes: Uint8Array; contentType?: string }>()
  const gets: string[] = []

  const bucket: FoodImageBucket = {
    get: async (key) => {
      gets.push(key)
      const stored = objects.get(key)

      if (stored == null) return null

      return { body: new Blob([new Uint8Array(stored.bytes)]).stream(), httpMetadata: { contentType: stored.contentType } }
    },
    put: async (key, value, options) => {
      objects.set(key, { bytes: new Uint8Array(value), contentType: options.httpMetadata.contentType })

      return { key }
    },
    ...overrides,
  }

  return { bucket, objects, gets }
}

async function captureLogs(run: () => Promise<void>): Promise<string[]> {
  const logged: string[] = []
  const originals = { info: console.info, warn: console.warn, log: console.log }
  const record = (...args: unknown[]) => void logged.push(args.join(' '))
  console.info = record
  console.warn = record
  console.log = record

  try {
    await run()
  } finally {
    Object.assign(console, originals)
  }

  return logged
}

// Failure list W1-W18 in docs/plans/active/food-images-tracker.md.
function harness(overrides: Partial<FoodImageDependencies> = {}, bucketOverrides: Partial<FoodImageBucket> = {}) {
  const { bucket, objects, gets } = fakeBucket(bucketOverrides)
  const upstreamCalls: string[] = []
  const backgroundPromises: Promise<unknown>[] = []

  const dependencies: FoodImageDependencies = {
    bucket,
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
    objects,
    gets,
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
  it('serves an image with immutable headers and stores it in R2 (W10)', async () => {
    const { request, upstreamCalls, objects } = harness()
    const first = await request(`detail/${KEY}`)

    expect(first.status).toBe(200)
    expect(first.headers.get('Content-Type')).toBe('image/jpeg')
    expect(first.headers.get('Cache-Control')).toBe('public, max-age=31536000, immutable')
    expect(first.headers.get('X-Content-Type-Options')).toBe('nosniff')
    expect(new Uint8Array(await first.arrayBuffer())).toEqual(JPEG)
    expect(objects.get(DETAIL_OBJECT_KEY)).toEqual({ bytes: JPEG, contentType: 'image/jpeg' })

    const second = await request(`detail/${KEY}`)

    expect(second.status).toBe(200)
    expect(upstreamCalls).toEqual([
      'https://images.openfoodfacts.org/images/products/000/000/000/0000/front_en.4.400.jpg',
    ])
  })

  it('stores a WebP body with its sniffed content type', async () => {
    const { request, objects } = harness({ fetcher: async () => new Response(WEBP) })
    const response = await request(`detail/${KEY}`)

    expect(response.status).toBe(200)
    expect(response.headers.get('Content-Type')).toBe('image/webp')
    expect(objects.get(DETAIL_OBJECT_KEY)?.contentType).toBe('image/webp')
  })

  it('uses the 200 pixel photo and its own R2 object for thumb', async () => {
    const { request, upstreamCalls, objects } = harness()
    await request(`thumb/${KEY}`)

    expect(upstreamCalls[0]).toEndWith('front_en.4.200.jpg')
    expect([...objects.keys()]).toEqual([`off/thumb/${KEY}.jpg`])
  })

  it('rejects bad keys and sizes with 400 and touches neither R2 nor upstream (W1, W2, W9)', async () => {
    const { request, upstreamCalls, gets } = harness()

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
    expect(gets).toEqual([])
  })

  it('serves an R2 hit without calling OFF or the rate limiter (W13)', async () => {
    const { request, upstreamCalls, objects, gets } = harness({
      limiter: { limit: async () => { throw new Error('limiter must not run on an R2 hit') } },
    })

    objects.set(DETAIL_OBJECT_KEY, { bytes: WEBP, contentType: 'image/webp' })

    const response = await request(`detail/${KEY}`)

    expect(response.status).toBe(200)
    expect(response.headers.get('Content-Type')).toBe('image/webp')
    expect(response.headers.get('Cache-Control')).toBe('public, max-age=31536000, immutable')
    expect(response.headers.get('X-Content-Type-Options')).toBe('nosniff')
    expect(new Uint8Array(await response.arrayBuffer())).toEqual(WEBP)
    expect(gets).toEqual([DETAIL_OBJECT_KEY])
    expect(upstreamCalls).toEqual([])
  })

  it('rate limits misses with Retry-After but still serves R2 hits (W6)', async () => {
    let allowed = true

    const { request, upstreamCalls } = harness({ limiter: { limit: async () => ({ success: allowed }) } })

    expect((await request(`detail/${KEY}`)).status).toBe(200)
    allowed = false
    expect((await request(`detail/${KEY}`)).status).toBe(200)

    const limited = await request('detail/000/000/000/0000/front_fr.1')

    expect(limited.status).toBe(429)
    expect(limited.headers.get('Retry-After')).toBe('60')
    expect(upstreamCalls).toHaveLength(1)
  })

  it('returns 404 with a one day cache for an OFF 404 and stores nothing (W16)', async () => {
    const { request, objects } = harness({ fetcher: async () => new Response('missing', { status: 404 }) })
    const response = await request(`thumb/${KEY}`)

    expect(response.status).toBe(404)
    expect(response.headers.get('Cache-Control')).toBe('public, max-age=86400')
    expect(objects.size).toBe(0)
  })

  it('returns 503 with a five minute cache for hard OFF failures and stores nothing (W15)', async () => {
    const responses = [
      () => new Response('<html></html>', { headers: { 'Content-Type': 'image/jpeg' } }),
      () => new Response(new Uint8Array(MAX_FOOD_IMAGE_BYTES + 1).fill(0xff), { headers: { 'Content-Type': 'image/jpeg' } }),
      () => new Response(JPEG, { headers: { 'Content-Length': String(10 * 1024 * 1024) } }),
      () => new Response(null, { status: 302, headers: { Location: 'https://evil.example/x.jpg' } }),
      () => new Response(JPEG, { status: 500 }),
    ]

    for (const makeResponse of responses) {
      const { request, objects } = harness({ fetcher: async () => makeResponse() })
      const response = await request(`detail/${KEY}`)

      expect(response.status).toBe(503)
      expect(response.headers.get('Cache-Control')).toBe('public, max-age=300')
      expect(objects.size).toBe(0)
    }
  })

  it('answers a briefly edge-cached 503 at the client deadline while the fill finishes and writes R2 (W14)', async () => {
    let resolveUpstream: (response: Response) => void = () => undefined
    let calls = 0

    const { request, backgroundPromises, objects } = harness({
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
    expect(response.headers.get('Cache-Control')).toBe('public, max-age=20')
    expect(Date.now() - started).toBeLessThan(1_000)
    expect(backgroundPromises).toHaveLength(1)
    expect(objects.size).toBe(0)

    resolveUpstream(new Response(JPEG, { headers: { 'Content-Type': 'image/jpeg' } }))
    await backgroundPromises[0]

    expect(objects.get(DETAIL_OBJECT_KEY)?.bytes).toEqual(JPEG)

    const next = await request(`detail/${KEY}`)

    expect(next.status).toBe(200)
    expect(calls).toBe(1)
  })

  it('does not store an upstream timeout and edge-caches it only briefly (W14)', async () => {
    let calls = 0

    const { request, objects, backgroundPromises } = harness({
      clientTimeoutMs: 100,
      timeoutMs: 10,
      fetcher: () => {
        calls += 1

        return new Promise<Response>(() => undefined)
      },
    })

    const response = await request(`detail/${KEY}`)
    const retry = await request(`detail/${KEY}`)
    await Promise.allSettled(backgroundPromises)

    expect(response.status).toBe(503)
    expect(response.headers.get('Cache-Control')).toBe('public, max-age=20')
    expect(retry.status).toBe(503)
    expect(retry.headers.get('Cache-Control')).toBe('public, max-age=20')
    expect(calls).toBe(2)
    expect(objects.size).toBe(0)
  })

  it('stores nothing when a hard failure arrives after the client deadline (W15)', async () => {
    let resolveUpstream: (response: Response) => void = () => undefined

    const { request, backgroundPromises, objects } = harness({
      clientTimeoutMs: 10,
      timeoutMs: 1_000,
      fetcher: (input) => (
        String(input).startsWith('https://images.openfoodfacts.org/')
          ? new Promise<Response>((resolve) => { resolveUpstream = resolve })
          : Promise.resolve(new Response('backup unavailable', { status: 500 }))
      ),
    })

    const first = await request(`detail/${KEY}`)

    expect(first.status).toBe(503)
    expect(first.headers.get('Cache-Control')).toBe('public, max-age=20')

    resolveUpstream(new Response('failure', { status: 500 }))
    await backgroundPromises[0]

    expect(objects.size).toBe(0)
  })

  it('passes the background fill promise to waitUntil', async () => {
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

  it('gives each concurrent request its own readable image body', async () => {
    let releaseUpstream: () => void = () => undefined
    const upstreamGate = new Promise<void>((resolve) => { releaseUpstream = resolve })

    const { request } = harness({
      fetcher: async () => {
        await upstreamGate

        return new Response(JPEG, { headers: { 'Content-Type': 'image/jpeg' } })
      },
    })

    const pending = [request(`detail/${KEY}`), request(`detail/${KEY}`)]
    releaseUpstream()
    const responses = await Promise.all(pending)

    for (const response of responses) {
      expect(response.status).toBe(200)
      expect(new Uint8Array(await response.arrayBuffer())).toEqual(JPEG)
    }
  })

  it('serves from OFF and logs r2-error when the R2 read throws (W17)', async () => {
    const { request, upstreamCalls } = harness({}, { get: async () => { throw new Error('r2 down') } })
    let status = 0

    const logged = await captureLogs(async () => {
      const response = await request(`detail/${KEY}`)
      status = response.status
      expect(new Uint8Array(await response.arrayBuffer())).toEqual(JPEG)
    })

    expect(status).toBe(200)
    expect(upstreamCalls).toHaveLength(1)
    expect(logged).toHaveLength(1)
    expect(JSON.parse(logged[0] ?? '{}').outcome).toBe('r2-error')
  })

  it('still returns the image and logs r2-error when the R2 write throws (W17)', async () => {
    const { request } = harness({}, { put: async () => { throw new Error('r2 down') } })
    let status = 0

    const logged = await captureLogs(async () => {
      const response = await request(`detail/${KEY}`)
      status = response.status
      expect(new Uint8Array(await response.arrayBuffer())).toEqual(JPEG)
    })

    expect(status).toBe(200)
    expect(logged).toHaveLength(1)
    expect(JSON.parse(logged[0] ?? '{}').outcome).toBe('r2-error')
  })

  it('logs one outcome line per request without the key or the client (W8)', async () => {
    const scenarios: { outcome: string; overrides?: Partial<FoodImageDependencies>; stored?: boolean }[] = [
      { outcome: 'upstream-ok' },
      { outcome: 'r2-hit', stored: true },
      { outcome: 'upstream-404', overrides: { fetcher: async () => new Response('x', { status: 404 }) } },
      { outcome: 'backup-failed', overrides: { fetcher: async () => new Response('x', { status: 500 }) } },
      {
        outcome: 'timeout',
        overrides: { timeoutMs: 10, clientTimeoutMs: 100, fetcher: () => new Promise<Response>(() => undefined) },
      },
    ]

    for (const scenario of scenarios) {
      const { request, objects, backgroundPromises } = harness(scenario.overrides)

      if (scenario.stored) objects.set(DETAIL_OBJECT_KEY, { bytes: JPEG, contentType: 'image/jpeg' })

      const logged = await captureLogs(async () => {
        await request(`detail/${KEY}`)
        await Promise.allSettled(backgroundPromises)
      })

      expect(logged).toHaveLength(1)

      const entry = JSON.parse(logged[0] ?? '{}')

      expect(Object.keys(entry).sort()).toEqual(['ms', 'outcome', 'phase'])
      expect(entry.phase).toBe('food-image')
      expect(entry.outcome).toBe(scenario.outcome)
      expect(entry.ms).toBeGreaterThanOrEqual(0)
      expect(logged[0]).not.toContain('000/000')
      expect(logged[0]).not.toContain('203.0.113.9')
    }
  })
})

describe('photo is sent before it is saved (W26-W31)', () => {
  const outcomes = (logged: string[]) => logged.map((line) => JSON.parse(line).outcome)

  function gatedWrites() {
    let release: () => void = () => undefined
    const gate = new Promise<void>((resolve) => { release = resolve })
    const written = new Map<string, Uint8Array>()

    const put: FoodImageBucket['put'] = async (key, value) => {
      await gate
      written.set(key, new Uint8Array(value))

      return { key }
    }

    return { put, release, written }
  }

  it('answers while the R2 write is still pending, then stores and logs once (W26, W27, W29)', async () => {
    const { put, release, written } = gatedWrites()
    const { request, backgroundPromises } = harness({ clientTimeoutMs: 300 }, { put })

    const logged = await captureLogs(async () => {
      const response = await request(`detail/${KEY}`)

      expect(response.status).toBe(200)
      expect(new Uint8Array(await response.arrayBuffer())).toEqual(JPEG)
      expect(written.size).toBe(0)
      expect(backgroundPromises).toHaveLength(1)

      await new Promise((resolve) => setTimeout(resolve, 200))
      release()
      await backgroundPromises[0]
    })

    expect(written.get(DETAIL_OBJECT_KEY)).toEqual(JPEG)
    expect(outcomes(logged)).toEqual(['upstream-ok'])
    expect(JSON.parse(logged[0] ?? '{}').ms).toBeLessThan(150)
  })

  it('keeps the response and logs one r2-error when the write fails after it (W28)', async () => {
    const failures: FoodImageBucket['put'][] = [
      async () => {
        await new Promise((resolve) => setTimeout(resolve, 50))
        throw new Error('r2 down')
      },
      () => { throw new Error('r2 threw') },
    ]

    for (const put of failures) {
      const { request, backgroundPromises } = harness({}, { put })

      const logged = await captureLogs(async () => {
        const response = await request(`detail/${KEY}`)

        expect(response.status).toBe(200)
        expect(response.headers.get('Cache-Control')).toBe('public, max-age=31536000, immutable')
        expect(new Uint8Array(await response.arrayBuffer())).toEqual(JPEG)

        const settled = await Promise.allSettled(backgroundPromises)
        expect(settled.map((result) => result.status)).toEqual(['fulfilled'])
      })

      expect(outcomes(logged)).toEqual(['r2-error'])
    }
  })

  it('stores and logs once when the photo arrives after the client deadline (W27, W29)', async () => {
    for (const standIn of [false, true]) {
      let resolveUpstream: (response: Response) => void = () => undefined

      const { request, objects, backgroundPromises } = harness({
        clientTimeoutMs: 10,
        timeoutMs: 1_000,
        fetcher: () => new Promise<Response>((resolve) => { resolveUpstream = resolve }),
      })

      if (standIn) objects.set(`off/thumb/${KEY}.jpg`, { bytes: WEBP, contentType: 'image/webp' })

      const logged = await captureLogs(async () => {
        const response = await request(`detail/${KEY}`)

        expect(response.status).toBe(standIn ? 200 : 503)
        expect(response.headers.get('Cache-Control')).toBe(standIn ? 'public, max-age=300' : 'public, max-age=20')

        resolveUpstream(new Response(JPEG))
        await Promise.all(backgroundPromises)
      })

      expect(objects.get(DETAIL_OBJECT_KEY)?.bytes).toEqual(JPEG)
      expect(outcomes(logged)).toEqual(['upstream-ok'])
    }
  })

  it('answers concurrent misses in full before either write ends (W31)', async () => {
    const { put, release, written } = gatedWrites()
    const { request, backgroundPromises } = harness({ clientTimeoutMs: 300 }, { put })

    const logged = await captureLogs(async () => {
      const responses = await Promise.all([request(`detail/${KEY}`), request(`detail/${KEY}`)])

      for (const response of responses) {
        expect(response.status).toBe(200)
        expect(new Uint8Array(await response.arrayBuffer())).toEqual(JPEG)
      }

      expect(written.size).toBe(0)
      release()
      await Promise.all(backgroundPromises)
    })

    expect(written.get(DETAIL_OBJECT_KEY)).toEqual(JPEG)
    expect(outcomes(logged)).toEqual(['upstream-ok', 'upstream-ok'])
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

describe('food image deadlines', () => {
  it('keeps the background fill inside waitUntil and the timeout edge cache until the fill ends (W14)', async () => {
    const { FOOD_IMAGE_CLIENT_TIMEOUT_MS, FOOD_IMAGE_UPSTREAM_TIMEOUT_MS } = await import('../src/foodImageRoute')
    const { responsePolicy } = await import('../src/foodImagePolicy')
    const timeoutCacheSeconds = Number(responsePolicy({ kind: 'timeout' }).cacheControl.match(/max-age=(\d+)/)?.[1])

    // Workers keep waitUntil work alive for 30 s after the response; leave 2 s of margin.
    expect(FOOD_IMAGE_UPSTREAM_TIMEOUT_MS - FOOD_IMAGE_CLIENT_TIMEOUT_MS).toBeLessThanOrEqual(28_000)
    // Observed Open Food Facts image times reach 15 to 32 s during slowdowns.
    expect(FOOD_IMAGE_UPSTREAM_TIMEOUT_MS).toBeGreaterThanOrEqual(28_000)
    // A cached timeout must not expire while the original fill can still finish.
    expect(FOOD_IMAGE_CLIENT_TIMEOUT_MS + timeoutCacheSeconds * 1_000).toBeGreaterThanOrEqual(FOOD_IMAGE_UPSTREAM_TIMEOUT_MS)
  })
})
