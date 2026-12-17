import { beforeAll, describe, expect, it, mock, spyOn } from 'bun:test'
import { readFileSync } from 'node:fs'

const KEY = '000/000/000/0000/front_en.4'

const JPEG = new Uint8Array([0xff, 0xd8, 0xff, 0xe0, 1, 2, 3, 4])

type Module = typeof import('../src/index')

let app: Module['default']

let FoodImages: Module['FoodImages']

let serveFoodImages: typeof import('../src/foodImageEntrypoint')['serveFoodImages']


beforeAll(async () => {
  mock.module('cloudflare:workers', () => ({
    DurableObject: class {},
    WorkerEntrypoint: class {
      ctx: ExecutionContext
      env: Env

      constructor(ctx: ExecutionContext, env: Env) {
        this.ctx = ctx
        this.env = env
      }
    },
  }))

  const module = await import('../src/index')
  app = module.default
  FoodImages = module.FoodImages
  serveFoodImages = (await import('../src/foodImageEntrypoint')).serveFoodImages
})

interface WranglerConfig {
  cache?: { enabled?: boolean; cross_version_cache?: boolean }
  exports?: Record<string, { type?: string; cache?: { enabled?: boolean } }>
  r2_buckets?: { binding: string; bucket_name: string }[]
}

function wranglerConfig(): WranglerConfig {
  // SAFETY: wrangler.jsonc is a repo file this test pins; unexpected shapes fail the assertions below.
  return JSON.parse(readFileSync(new URL('../wrangler.jsonc', import.meta.url), 'utf8')) as WranglerConfig
}

function cacheEnabled(config: WranglerConfig, entrypoint: string): boolean {
  return config.exports?.[entrypoint]?.cache?.enabled ?? config.cache?.enabled ?? false
}

function loopbackContext(forwarded: Request[]) {
  return {
    waitUntil: () => undefined,
    passThroughOnException: () => undefined,
    props: {},
    exports: {
      FoodImages: {
        fetch: async (request: Request) => {
          forwarded.push(request)

          return new Response('from FoodImages', { status: 200 })
        },
      },
    },
  }
}

describe('Workers Cache configuration (W11, W12, W18)', () => {
  it('caches only the FoodImages entrypoint, never the default one', () => {
    const config = wranglerConfig()

    expect(cacheEnabled(config, 'FoodImages')).toBe(true)
    expect(cacheEnabled(config, 'default')).toBe(false)
  })

  it('keeps cached photos across deploys because a key never changes', () => {
    expect(wranglerConfig().cache?.cross_version_cache).toBe(true)
  })

  it('binds the FOOD_IMAGES R2 bucket', () => {
    expect(wranglerConfig().r2_buckets).toEqual([{ binding: 'FOOD_IMAGES', bucket_name: 'macros-food-images' }])
  })
})

describe('default entrypoint routing (W11, W18)', () => {
  it('forwards only the image path prefix to the cached FoodImages entrypoint', async () => {
    const forwarded: Request[] = []
    const context = loopbackContext(forwarded)

    const response = await app.request(`/v2/foods/images/thumb/${KEY}`, {}, {}, context)

    expect(response.status).toBe(200)
    expect(await response.text()).toBe('from FoodImages')
    expect(forwarded).toHaveLength(1)
    expect(new URL(forwarded[0]?.url ?? '').pathname).toBe(`/v2/foods/images/thumb/${KEY}`)
  })

  it('never routes search, barcode, USDA, meal photo or look-alike paths through FoodImages', async () => {
    const forwarded: Request[] = []
    const context = loopbackContext(forwarded)

    const paths = [
      '/v1/usda/search?q=a',
      '/v1/packaged-foods/search?q=a',
      '/v1/packaged-foods/barcodes/abc',
      '/v1/usda/foods/abc',
      '/v2/foods/search?q=a',
      '/v2/foods/imagesX/thumb/' + KEY,
      '/v2/foods/meal-photo',
      '/unknown',
    ]

    for (const path of paths) await app.request(path, {}, {}, context)

    expect(forwarded).toEqual([])
  })
})

describe('FoodImages entrypoint (W11, W13)', () => {
  it('serves an R2 hit from the FOOD_IMAGES binding without calling Open Food Facts', async () => {
    const requested: string[] = []

    const bucket = {
      get: async (key: string) => {
        requested.push(key)

        return { body: new Blob([JPEG]).stream(), httpMetadata: { contentType: 'image/jpeg' } }
      },
      put: async (key: string) => ({ key }),
    }

    const fetchMock = spyOn(globalThis, 'fetch').mockRejectedValue(new Error('OFF must not be called on an R2 hit'))

    try {
      // SAFETY: Only waitUntil from ctx and the FOOD_IMAGES binding from env are read on this path.
      const response = await serveFoodImages(
        new Request(`https://worker.test/v2/foods/images/detail/${KEY}`),
        { FOOD_IMAGES: bucket } as never,
        { waitUntil: () => undefined } as never,
      )

      expect(response.status).toBe(200)
      expect(new Uint8Array(await response.arrayBuffer())).toEqual(JPEG)
      expect(requested).toEqual([`off/detail/${KEY}.jpg`])
      expect(fetchMock).not.toHaveBeenCalled()
    } finally {
      fetchMock.mockRestore()
    }
  })

  it('exports FoodImages with a fetch handler for ctx.exports', () => {
    expect(FoodImages.prototype.fetch).toBeInstanceOf(Function)
  })
})
