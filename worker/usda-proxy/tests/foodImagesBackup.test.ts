import { describe, expect, it } from 'bun:test'
import { Hono } from 'hono'
import { createFoodImageApp, MAX_FOOD_IMAGE_BYTES } from '../src/foodImageRoute'
import type { FoodImageBucket, FoodImageDependencies } from '../src/foodImageRoute'

// Failure list W19-W25 in docs/plans/active/food-images-tracker.md.
const KEY = '085/007/577/8805/front_en.4'

const BARCODE = '0850075778805'

const CDN_HOST = 'https://images.openfoodfacts.org/'

const PRODUCT_HOST = 'https://world.openfoodfacts.org/'

const S3_HOST = 'https://openfoodfacts-images.s3.eu-west-3.amazonaws.com/'

const CDN_DETAIL = 'https://images.openfoodfacts.org/images/products/085/007/577/8805/front_en.4.400.jpg'

const PRODUCT_URL = `https://world.openfoodfacts.org/api/v2/product/${BARCODE}.json?fields=images`

const S3_URL = 'https://openfoodfacts-images.s3.eu-west-3.amazonaws.com/data/085/007/577/8805/1.400.jpg'

const JPEG = new Uint8Array([0xff, 0xd8, 0xff, 0xe0, 1, 2, 3, 4])

const OTHER_JPEG = new Uint8Array([0xff, 0xd8, 0xff, 0xe0, 9, 9, 9, 9])

const BACKUP_MARKER = { source: 'aws-backup' }

interface StoredObject {
  bytes: Uint8Array
  contentType?: string
  customMetadata?: Record<string, string>
}

interface Call {
  url: string
  init: RequestInit | undefined
}

function fakeBucket() {
  const objects = new Map<string, StoredObject>()
  const gets: string[] = []

  const bucket: FoodImageBucket = {
    get: async (key) => {
      gets.push(key)
      const stored = objects.get(key)

      if (stored == null) return null

      return {
        body: new Blob([new Uint8Array(stored.bytes)]).stream(),
        httpMetadata: { contentType: stored.contentType },
        customMetadata: stored.customMetadata,
      }
    },
    put: async (key, value, options) => {
      objects.set(key, {
        bytes: new Uint8Array(value),
        contentType: options.httpMetadata.contentType,
        customMetadata: options.customMetadata,
      })

      return { key }
    },
  }

  return { bucket, objects, gets }
}

type Handler = (call: Call) => Response | Promise<Response>

const hang = (): Promise<Response> => new Promise<Response>(() => undefined)

const jpegResponse = (bytes: Uint8Array = JPEG) => new Response(new Uint8Array(bytes), { headers: { 'Content-Type': 'image/jpeg' } })

const productJSON = (images: Record<string, { imgid: number | string; rev: number }>) => Response.json({ code: BARCODE, product: { images }, status: 1 })

const frontEn = (rev: number, imgid: number | string = 1) => productJSON({ front_en: { imgid, rev } })

const serverError = () => new Response('boom', { status: 500 })

const redirect = () => new Response(null, { status: 302, headers: { Location: 'https://evil.example/x' } })

function harness(handlers: { cdn: Handler; product?: Handler; s3?: Handler }, overrides: Partial<FoodImageDependencies> = {}) {
  const { bucket, objects, gets } = fakeBucket()
  const calls: Call[] = []
  const backgroundPromises: Promise<unknown>[] = []

  const dependencies: FoodImageDependencies = {
    bucket,
    fetcher: async (input, init) => {
      const call = { url: String(input), init }
      calls.push(call)

      if (call.url.startsWith(CDN_HOST)) return handlers.cdn(call)

      if (call.url.startsWith(PRODUCT_HOST)) return (handlers.product ?? serverError)(call)

      if (call.url.startsWith(S3_HOST)) return (handlers.s3 ?? serverError)(call)

      throw new Error(`Unexpected host: ${call.url}`)
    },
    userAgent: 'test-agent',
    clientKey: '203.0.113.9',
    waitUntil: (promise) => backgroundPromises.push(promise),
    backupDelayMs: 20,
    backupTimeoutMs: 500,
    timeoutMs: 400,
    clientTimeoutMs: 1_000,
    ...overrides,
  }

  const app = new Hono<{ Bindings: Env }>()
  app.route('/v2/foods/images', createFoodImageApp(async () => dependencies))

  return {
    request: (path: string) => app.request(`/v2/foods/images/${path}`),
    calls,
    backgroundPromises,
    objects,
    gets,
    callsTo: (prefix: string) => calls.filter((call) => call.url.startsWith(prefix)),
  }
}

const backupHandlers = { product: () => frontEn(4), s3: () => jpegResponse(OTHER_JPEG) }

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

const outcomes = (logged: string[]) => logged.map((line) => JSON.parse(line).outcome)

describe('hedged backup source (W19)', () => {
  it('starts the backup after the delay when the CDN stalls and serves the S3 copy', async () => {
    const { request, calls, objects, callsTo } = harness({ cdn: hang, ...backupHandlers })
    const response = await request(`detail/${KEY}`)

    expect(response.status).toBe(200)
    expect(new Uint8Array(await response.arrayBuffer())).toEqual(OTHER_JPEG)
    expect(calls.map((call) => call.url)).toEqual([CDN_DETAIL, PRODUCT_URL, S3_URL])
    expect(callsTo(CDN_HOST)[0]?.init?.signal?.aborted).toBe(true)
    expect(objects.get(`off/detail/${KEY}.jpg`)?.bytes).toEqual(OTHER_JPEG)
  })

  it('waits for the hedge delay before starting the backup while the CDN is still pending', async () => {
    const { request, callsTo } = harness({ cdn: hang, ...backupHandlers }, { backupDelayMs: 150 })
    const pending = request(`detail/${KEY}`)

    await new Promise((resolve) => setTimeout(resolve, 60))
    expect(callsTo(PRODUCT_HOST)).toHaveLength(0)

    expect((await pending).status).toBe(200)
    expect(callsTo(PRODUCT_HOST)).toHaveLength(1)
  })

  it('starts the backup at once when the CDN fails before the delay', async () => {
    const cases: Handler[] = [
      serverError,
      () => new Response('<html></html>', { headers: { 'Content-Type': 'image/jpeg' } }),
      redirect,
      () => { throw new Error('connect failed') },
    ]

    for (const cdn of cases) {
      const { request, callsTo } = harness({ cdn, ...backupHandlers }, { backupDelayMs: 10_000 })
      const response = await request(`detail/${KEY}`)

      expect(response.status).toBe(200)
      expect(new Uint8Array(await response.arrayBuffer())).toEqual(OTHER_JPEG)
      expect(callsTo(S3_HOST)).toHaveLength(1)
    }
  })

  it('never starts the backup after an OFF 404 (W16 stays)', async () => {
    const { request, calls, objects } = harness({ cdn: () => new Response('missing', { status: 404 }), ...backupHandlers })
    const response = await request(`detail/${KEY}`)

    expect(response.status).toBe(404)
    expect(response.headers.get('Cache-Control')).toBe('public, max-age=86400')
    expect(calls).toHaveLength(1)
    expect(objects.size).toBe(0)
  })

  it('lets a CDN image that arrives after the backup started win and aborts the backup', async () => {
    let releaseCDN: () => void = () => undefined
    const cdnGate = new Promise<void>((resolve) => { releaseCDN = resolve })

    const { request, objects, callsTo } = harness({
      cdn: async () => {
        await cdnGate

        return jpegResponse(JPEG)
      },
      product: () => frontEn(4),
      s3: () => hang(),
    })

    const pending = request(`detail/${KEY}`)

    await new Promise((resolve) => setTimeout(resolve, 80))
    releaseCDN()

    const response = await pending

    expect(response.status).toBe(200)
    expect(response.headers.get('Cache-Control')).toBe('public, max-age=31536000, immutable')
    expect(new Uint8Array(await response.arrayBuffer())).toEqual(JPEG)
    expect(callsTo(S3_HOST)[0]?.init?.signal?.aborted).toBe(true)
    expect(objects.get(`off/detail/${KEY}.jpg`)).toEqual({ bytes: JPEG, contentType: 'image/jpeg', customMetadata: undefined })
  })

  it('sends the fixed hosts, user agent and manual redirects, and rebuilds the barcode from the key', async () => {
    const { request, callsTo } = harness({ cdn: hang, ...backupHandlers })
    await request(`detail/${KEY}`)

    const [product] = callsTo(PRODUCT_HOST)
    const [s3] = callsTo(S3_HOST)

    expect(product?.url).toBe(PRODUCT_URL)
    expect(new Headers(product?.init?.headers).get('User-Agent')).toBe('test-agent')
    expect(product?.init?.redirect).toBe('manual')
    expect(s3?.init?.redirect).toBe('manual')
    expect(s3?.url).toBe(S3_URL)
  })

  it('uses the 400 copy for thumb too, keeps long barcodes whole and reads front without a language', async () => {
    const longKey = '012/345/678/901234/front.3'

    const { request, calls } = harness({
      cdn: hang,
      product: () => productJSON({ front: { imgid: '12', rev: 3 } }),
      s3: () => jpegResponse(OTHER_JPEG),
    })

    const response = await request(`thumb/${longKey}`)

    expect(response.status).toBe(200)
    expect(calls.map((call) => call.url)).toEqual([
      'https://images.openfoodfacts.org/images/products/012/345/678/901234/front.3.200.jpg',
      'https://world.openfoodfacts.org/api/v2/product/012345678901234.json?fields=images',
      'https://openfoodfacts-images.s3.eu-west-3.amazonaws.com/data/012/345/678/901234/12.400.jpg',
    ])
  })
})

describe('backup failures keep the existing outcome (W20)', () => {
  const failures: [string, { product?: Handler; s3?: Handler }][] = [
    ['a revision mismatch', { product: () => frontEn(5), s3: () => jpegResponse(OTHER_JPEG) }],
    ['a missing front entry', { product: () => productJSON({ front_fr: { imgid: 1, rev: 4 } }), s3: () => jpegResponse(OTHER_JPEG) }],
    ['a non numeric image id', { product: () => frontEn(4, '../etc'), s3: () => jpegResponse(OTHER_JPEG) }],
    ['a product JSON error', { product: serverError, s3: () => jpegResponse(OTHER_JPEG) }],
    ['a product JSON redirect', { product: redirect }],
    ['broken product JSON', { product: () => new Response('{nope', { status: 200 }), s3: () => jpegResponse(OTHER_JPEG) }],
    ['an S3 404', { product: () => frontEn(4), s3: () => new Response('no', { status: 404 }) }],
    ['an S3 HTML body', { product: () => frontEn(4), s3: () => new Response('<html></html>') }],
    ['an oversize S3 body', { product: () => frontEn(4), s3: () => jpegResponse(new Uint8Array(MAX_FOOD_IMAGE_BYTES + 1).fill(0xff)) }],
    ['an S3 redirect', { product: () => frontEn(4), s3: redirect }],
  ]

  for (const [name, handlers] of failures) {
    it(`answers 503 cached 300 s after a hard CDN failure and ${name}`, async () => {
      const { request, objects, calls } = harness({ cdn: serverError, ...handlers })
      const response = await request(`detail/${KEY}`)

      expect(response.status).toBe(503)
      expect(response.headers.get('Cache-Control')).toBe('public, max-age=300')
      expect(objects.size).toBe(0)
      expect(calls.length).toBeLessThanOrEqual(3)
    })

    it(`answers 503 cached 20 s after a CDN timeout and ${name}`, async () => {
      const { request, objects, backgroundPromises } = harness({ cdn: hang, ...handlers }, { timeoutMs: 150, clientTimeoutMs: 600 })
      const response = await request(`detail/${KEY}`)

      await Promise.allSettled(backgroundPromises)
      expect(response.status).toBe(503)
      expect(response.headers.get('Cache-Control')).toBe('public, max-age=20')
      expect(objects.size).toBe(0)
    })
  }
})

describe('backup storage and upgrade (W21, W22)', () => {
  it('stores a backup image with the aws-backup marker and serves it for one day, not immutable (W21)', async () => {
    const { request, objects } = harness({ cdn: hang, ...backupHandlers })
    const response = await request(`detail/${KEY}`)

    expect(response.headers.get('Cache-Control')).toBe('public, max-age=86400')
    expect(response.headers.get('Content-Type')).toBe('image/jpeg')
    expect(response.headers.get('X-Content-Type-Options')).toBe('nosniff')
    expect(objects.get(`off/detail/${KEY}.jpg`)).toEqual({ bytes: OTHER_JPEG, contentType: 'image/jpeg', customMetadata: BACKUP_MARKER })
  })

  it('serves a stored backup for one day and upgrades it from the CDN in waitUntil (W22)', async () => {
    const { request, objects, calls, backgroundPromises } = harness({ cdn: () => jpegResponse(JPEG) })
    objects.set(`off/detail/${KEY}.jpg`, { bytes: OTHER_JPEG, contentType: 'image/jpeg', customMetadata: BACKUP_MARKER })

    const response = await request(`detail/${KEY}`)

    expect(response.status).toBe(200)
    expect(response.headers.get('Cache-Control')).toBe('public, max-age=86400')
    expect(new Uint8Array(await response.arrayBuffer())).toEqual(OTHER_JPEG)
    expect(backgroundPromises).toHaveLength(1)

    await Promise.allSettled(backgroundPromises)
    expect(calls.map((call) => call.url)).toEqual([CDN_DETAIL])
    expect(objects.get(`off/detail/${KEY}.jpg`)).toEqual({ bytes: JPEG, contentType: 'image/jpeg', customMetadata: undefined })

    const next = await request(`detail/${KEY}`)

    expect(next.headers.get('Cache-Control')).toBe('public, max-age=31536000, immutable')
    expect(backgroundPromises).toHaveLength(1)
  })

  it('leaves the backup in place and tries the CDN once when the upgrade fails (W22)', async () => {
    const failures: Handler[] = [serverError, () => new Response('missing', { status: 404 }), () => new Response('<html></html>'), hang]

    for (const cdn of failures) {
      const { request, objects, calls, backgroundPromises } = harness({ cdn }, { upgradeTimeoutMs: 50 })
      objects.set(`off/detail/${KEY}.jpg`, { bytes: OTHER_JPEG, contentType: 'image/jpeg', customMetadata: BACKUP_MARKER })

      const response = await request(`detail/${KEY}`)
      await Promise.allSettled(backgroundPromises)

      expect(response.status).toBe(200)
      expect(calls).toHaveLength(1)
      expect(objects.get(`off/detail/${KEY}.jpg`)?.bytes).toEqual(OTHER_JPEG)
      expect(objects.get(`off/detail/${KEY}.jpg`)?.customMetadata).toEqual(BACKUP_MARKER)
    }
  })

  it('does not upgrade CDN objects or objects with another marker (W22)', async () => {
    const markers: (Record<string, string> | undefined)[] = [undefined, { source: 'other' }, {}]

    for (const customMetadata of markers) {
      const { request, objects, calls, backgroundPromises } = harness({ cdn: () => jpegResponse(JPEG) })
      objects.set(`off/detail/${KEY}.jpg`, { bytes: OTHER_JPEG, contentType: 'image/jpeg', customMetadata })

      const response = await request(`detail/${KEY}`)

      expect(response.headers.get('Cache-Control')).toBe('public, max-age=31536000, immutable')
      expect(backgroundPromises).toHaveLength(0)
      expect(calls).toHaveLength(0)
    }
  })

  it('does not start the backup path for an upgrade attempt (W22, W24)', async () => {
    const { request, objects, callsTo, backgroundPromises } = harness({ cdn: serverError, ...backupHandlers })
    objects.set(`off/detail/${KEY}.jpg`, { bytes: OTHER_JPEG, contentType: 'image/jpeg', customMetadata: BACKUP_MARKER })

    await request(`detail/${KEY}`)
    await Promise.allSettled(backgroundPromises)

    expect(callsTo(PRODUCT_HOST)).toHaveLength(0)
    expect(callsTo(S3_HOST)).toHaveLength(0)
  })
})

describe('size stand-in (W23)', () => {
  const failingSources = { cdn: serverError, product: () => frontEn(5) }

  it('serves the other stored size for five minutes and never copies it to the requested key', async () => {
    const pairs: [string, string][] = [['thumb', 'detail'], ['detail', 'thumb']]

    for (const [requested, other] of pairs) {
      const { request, objects } = harness(failingSources)
      objects.set(`off/${other}/${KEY}.jpg`, { bytes: OTHER_JPEG, contentType: 'image/jpeg' })

      const response = await request(`${requested}/${KEY}`)

      expect(response.status).toBe(200)
      expect(response.headers.get('Cache-Control')).toBe('public, max-age=300')
      expect(response.headers.get('X-Content-Type-Options')).toBe('nosniff')
      expect(new Uint8Array(await response.arrayBuffer())).toEqual(OTHER_JPEG)
      expect([...objects.keys()]).toEqual([`off/${other}/${KEY}.jpg`])
    }
  })

  it('serves the stand-in at the client deadline while the fill keeps running', async () => {
    const { request, objects, backgroundPromises } = harness(
      { cdn: hang, product: () => frontEn(5) },
      { backupDelayMs: 2_500, timeoutMs: 300, clientTimeoutMs: 40 },
    )

    objects.set(`off/detail/${KEY}.jpg`, { bytes: OTHER_JPEG, contentType: 'image/jpeg' })

    const response = await request(`thumb/${KEY}`)

    expect(response.status).toBe(200)
    expect(response.headers.get('Cache-Control')).toBe('public, max-age=300')
    expect(backgroundPromises).toHaveLength(1)

    await Promise.allSettled(backgroundPromises)
    expect(objects.has(`off/thumb/${KEY}.jpg`)).toBe(false)
  })

  it('does not stand in after an OFF 404 or when the other size is missing', async () => {
    const missing = harness({ cdn: () => new Response('missing', { status: 404 }) })
    missing.objects.set(`off/detail/${KEY}.jpg`, { bytes: OTHER_JPEG, contentType: 'image/jpeg' })

    expect((await missing.request(`thumb/${KEY}`)).status).toBe(404)

    const empty = harness(failingSources)
    const response = await empty.request(`thumb/${KEY}`)

    expect(response.status).toBe(503)
    expect(response.headers.get('Cache-Control')).toBe('public, max-age=300')
    expect(empty.objects.size).toBe(0)
  })

  it('prefers a real source image over the stand-in', async () => {
    const { request, objects } = harness({ cdn: () => jpegResponse(JPEG) })
    objects.set(`off/detail/${KEY}.jpg`, { bytes: OTHER_JPEG, contentType: 'image/jpeg' })

    const response = await request(`thumb/${KEY}`)

    expect(new Uint8Array(await response.arrayBuffer())).toEqual(JPEG)
    expect(response.headers.get('Cache-Control')).toBe('public, max-age=31536000, immutable')
  })
})

describe('budgets (W24)', () => {
  it('answers inside the client wait when the CDN stalls and the backup works', async () => {
    const { request } = harness({ cdn: hang, ...backupHandlers }, { clientTimeoutMs: 400, backupDelayMs: 20 })
    const started = Date.now()
    const response = await request(`detail/${KEY}`)

    expect(response.status).toBe(200)
    expect(Date.now() - started).toBeLessThan(300)
  })

  it('makes at most two backup requests per fill', async () => {
    const scenarios: { product?: Handler; s3?: Handler; expected: number }[] = [
      { product: serverError, expected: 1 },
      { product: () => frontEn(9), expected: 1 },
      { product: () => frontEn(4), s3: serverError, expected: 2 },
      { ...backupHandlers, expected: 2 },
    ]

    for (const scenario of scenarios) {
      const { request, calls } = harness({ cdn: hang, ...scenario }, { timeoutMs: 150, clientTimeoutMs: 600 })
      await request(`detail/${KEY}`)

      expect(calls.filter((call) => !call.url.startsWith(CDN_HOST))).toHaveLength(scenario.expected)
    }
  })

  it('keeps the whole backup path inside the background fill budget', async () => {
    const route = await import('../src/foodImageRoute')

    expect(route.FOOD_IMAGE_BACKUP_DELAY_MS).toBe(2_500)
    expect(route.FOOD_IMAGE_BACKUP_TIMEOUT_MS).toBe(5_000)
    expect(route.FOOD_IMAGE_UPGRADE_TIMEOUT_MS).toBe(8_000)
    expect(route.FOOD_IMAGE_BACKUP_DELAY_MS + 2 * route.FOOD_IMAGE_BACKUP_TIMEOUT_MS).toBeLessThanOrEqual(route.FOOD_IMAGE_UPSTREAM_TIMEOUT_MS)
    expect(route.FOOD_IMAGE_BACKUP_DELAY_MS).toBeLessThan(route.FOOD_IMAGE_CLIENT_TIMEOUT_MS)
  })
})

describe('logging (W25)', () => {
  type Requester = (path: string) => Response | Promise<Response>

  async function logsFor(request: Requester, backgroundPromises: Promise<unknown>[], path: string): Promise<string[]> {
    return captureLogs(async () => {
      await request(path)
      await Promise.allSettled(backgroundPromises)
    })
  }

  function expectSafe(logged: string[]) {
    for (const line of logged) {
      expect(Object.keys(JSON.parse(line)).sort()).toEqual(['ms', 'outcome', 'phase'])
      expect(line).not.toContain('085/007')
      expect(line).not.toContain(BARCODE)
      expect(line).not.toContain('203.0.113.9')
    }
  }

  it('logs backup-ok for a backup image', async () => {
    const { request, backgroundPromises } = harness({ cdn: hang, ...backupHandlers })
    const logged = await logsFor(request, backgroundPromises, `detail/${KEY}`)

    expect(outcomes(logged)).toEqual(['backup-ok'])
    expectSafe(logged)
  })

  it('logs backup-failed when the backup was tried and nothing came back', async () => {
    const { request, backgroundPromises } = harness({ cdn: serverError, product: () => frontEn(5) })
    const logged = await logsFor(request, backgroundPromises, `detail/${KEY}`)

    expect(outcomes(logged)).toEqual(['backup-failed'])
    expectSafe(logged)
  })

  it('logs stand-in when the other size is served', async () => {
    const { request, objects, backgroundPromises } = harness({ cdn: serverError, product: () => frontEn(5) })
    objects.set(`off/detail/${KEY}.jpg`, { bytes: OTHER_JPEG, contentType: 'image/jpeg' })

    const logged = await logsFor(request, backgroundPromises, `thumb/${KEY}`)

    expect(outcomes(logged)).toEqual(['stand-in'])
    expectSafe(logged)
  })

  it('logs upgrade-ok and upgrade-failed after the r2-hit line', async () => {
    const scenarios: [Handler, string][] = [
      [() => jpegResponse(JPEG), 'upgrade-ok'],
      [serverError, 'upgrade-failed'],
    ]

    for (const [cdn, expected] of scenarios) {
      const { request, objects, backgroundPromises } = harness({ cdn })
      objects.set(`off/detail/${KEY}.jpg`, { bytes: OTHER_JPEG, contentType: 'image/jpeg', customMetadata: BACKUP_MARKER })

      const logged = await logsFor(request, backgroundPromises, `detail/${KEY}`)

      expect(outcomes(logged)).toEqual(['r2-hit', expected])
      expectSafe(logged)
    }
  })
})

describe('backup image id from the real product API payload', () => {
  it('reads images.front_en from the product wrapper returned by world.openfoodfacts.org', async () => {
    const { backupImageId, backupLocationForKey } = await import('../src/foodImageBackup')
    // Captured 2026-12-17 from https://world.openfoodfacts.org/api/v2/product/0850075778805.json?fields=images
    const payload = '{"code":"0850075778805","product":{"images":{"1":{"sizes":{"100":{"h":100,"w":46},"400":{"h":400,"w":185},"full":{"h":1280,"w":592}},"uploaded_t":1794779285,"uploader":"municorn-calorie-counter-app"},"2":{"sizes":{"100":{"h":100,"w":46},"400":{"h":400,"w":185},"full":{"h":1280,"w":592}},"uploaded_t":1794779286,"uploader":"municorn-calorie-counter-app"},"front_en":{"imgid":1,"rev":4,"sizes":{"100":{"h":100,"w":46},"200":{"h":200,"w":93},"400":{"h":400,"w":185},"full":{"h":1280,"w":592}}},"nutrition_en":{"imgid":2,"rev":6,"sizes":{"100":{"h":100,"w":46},"200":{"h":200,"w":93},"400":{"h":400,"w":185},"full":{"h":1280,"w":592}}}}},"status":1,"status_verbose":"product found"}'
    const location = backupLocationForKey('085/007/577/8805/front_en.4')

    expect(location).toBeDefined()
    expect(backupImageId(payload, location!)).toBe('1')
  })
})
