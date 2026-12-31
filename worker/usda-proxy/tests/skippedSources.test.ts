import { Database, type SQLQueryBindings } from 'bun:sqlite'
import { afterEach, beforeAll, beforeEach, describe, expect, it, mock, spyOn } from 'bun:test'
import { z } from 'zod'

// Failure modes, written before the code. The real route, sources and budget SQL run; only upstreams and bindings are faked.
//  1. The Durable Object never answers or throws, and that is taken as "no".
//  2. An explicit refusal is overridden by the backup limiter.
//  3. The backup limiter lets a fifth request through, or its own failure lets requests through or fails the search.
//  4. The backup is asked, or an upstream called, after the app cancelled or the deadline passed.
//  5. An OFF 429 while the Durable Object hangs holds the search until the deadline, waiting to store the cooldown.
//  6. OFF 429, 5xx, slow answers and cancellations are logged as the same thing.
//  7. A cache hit is logged as a fetch, or asks a limiter.
//  8. A 503 loses its log line, or a search logs two.
//  9. Query text, barcodes, cursors, IPs or upstream URLs reach a log line.
// 10. An empty list with a skipped source looks like "no results", on page 1 or later, or a true empty becomes a 503.
// 11. One OFF endpoint uses up or cools down another endpoint's budget.
// 12. New code misreads the old row, or old code cannot read what new code stored.
type App = (typeof import('../src/index'))['default']

type BudgetClass = (typeof import('../src/usdaBudget'))['UsdaBudget']

type LimiterMode = 'works' | 'hangs' | 'throws' | 'refuses'

const OLD_TABLE_SQL =
  'CREATE TABLE IF NOT EXISTS food_search_budget (id INTEGER PRIMARY KEY, timestamps TEXT NOT NULL, cooldown_until INTEGER NOT NULL)'

const OLD_READ_SQL = 'SELECT timestamps, cooldown_until FROM food_search_budget WHERE id = 1'

const OLD_WRITE_SQL = `INSERT INTO food_search_budget (id, timestamps, cooldown_until) VALUES (1, ?, 0)
         ON CONFLICT(id) DO UPDATE SET timestamps = excluded.timestamps`

const sourceLogSchema = z.object({
  outcome: z.string(),
  ms: z.number(),
  limiterMs: z.number().optional(),
  endpoint: z.string().optional(),
  limiterFailure: z.string().optional(),
  backup: z.string().optional(),
})

const searchLogSchema = z.object({
  phase: z.literal('unified-food-search'),
  count: z.number(),
  contributions: z.record(z.string(), z.number()),
  skippedSources: z.array(z.string()),
  sources: z.record(z.string(), sourceLogSchema),
  firstPage: z.boolean(),
  totalMs: z.number(),
})

const bodySchema = z.object({ results: z.array(z.object({ id: z.string() })), nextCursor: z.string().nullable() })

let app: App

let prototype: BudgetClass['prototype']

let db: Database

let logLines: string[]

let upstreamURLs: string[]

let backupKeys: string[]

let cached: Map<string, string>

let limiterMode: LimiterMode

let backupMode: 'works' | 'throws'

let answerOFF: (url: string) => Response | Promise<Response>

let answerUSDA: () => Response | Promise<Response>

const spies: Array<{ mockRestore: () => void }> = []

const previousCaches = globalThis.caches

const never = <Value>() => new Promise<Value>(() => undefined)

const offProduct = { code: '1234567890123', product_name: 'QA cereal' }

const offPage = (pageCount = 1) => Response.json({ hits: [offProduct], products: [offProduct], product: offProduct, page_count: pageCount, count: 1 })

const usdaPage = (foods = [{ fdcId: 42, description: 'QA cereal bar' }], totalHits = 1) => Response.json({ foods, totalHits })

const emptyUSDA = () => usdaPage([], 0)

const emptyOFF = () => Response.json({ hits: [], products: [], page_count: 0, count: 0 })

function storage(database: Database) {
  return {
    sql: {
      exec(query: string, ...bindings: SQLQueryBindings[]) {
        const statement = database.prepare(query)
        const rows = statement.columnNames.length > 0 ? statement.all(...bindings) : (statement.run(...bindings), [])

        return { toArray: () => rows }
      },
    },
    transactionSync: <Result>(closure: () => Result): Result => database.transaction(closure)(),
  }
}

// Other test files replace the shared cloudflare:workers mock, so the class is used through its prototype, not constructed.
const realBudget = (): BudgetClass['prototype'] =>
  Object.assign(Object.create(prototype), { ctx: { storage: storage(db) }, env: { USDA_BUDGET_PER_MINUTE: '14' } })

beforeAll(async () => {
  mock.module('cloudflare:workers', () => ({ DurableObject: class {}, WorkerEntrypoint: class {} }))
  app = (await import('../src/index')).default
  prototype = (await import('../src/usdaBudget')).UsdaBudget.prototype
})

beforeEach(() => {
  db = new Database(':memory:')
  db.exec('CREATE TABLE usda_budget (id INTEGER PRIMARY KEY, window_start INTEGER NOT NULL, count INTEGER NOT NULL)')
  logLines = []
  upstreamURLs = []
  backupKeys = []
  cached = new Map()
  limiterMode = 'works'
  backupMode = 'works'
  answerOFF = () => offPage()
  answerUSDA = () => usdaPage()

  for (const level of ['info', 'warn', 'error', 'log'] as const) {
    spies.push(spyOn(console, level).mockImplementation((...values) => void logLines.push(values.map(String).join(' '))))
  }

  spies.push(spyOn(globalThis, 'fetch').mockImplementation(Object.assign(async (input: string | URL | Request) => {
    const url = input instanceof Request ? input.url : String(input)
    upstreamURLs.push(url)

    return url.includes('usda') ? answerUSDA() : answerOFF(url)
  }, { preconnect: () => undefined })))

  const cache = {
    match: async (request: Request) => {
      const body = cached.get(request.url)

      return body == null ? undefined : new Response(body)
    },
    put: async (request: Request, response: Response) => void cached.set(request.url, await response.text()),
  }

  Object.defineProperty(globalThis, 'caches', { configurable: true, value: { open: async () => cache } })
})

afterEach(() => {
  for (const spy of spies.splice(0)) spy.mockRestore()

  Object.defineProperty(globalThis, 'caches', { configurable: true, value: previousCaches })
})

function budgetNamespace() {
  const guarded = <Value>(real: () => Promise<Value>, refused: Value): Promise<Value> => {
    if (limiterMode === 'hangs') return never<Value>()

    if (limiterMode === 'throws') return Promise.reject(new Error('synthetic budget outage'))

    return limiterMode === 'refuses' ? Promise.resolve(refused) : real()
  }

  return {
    idFromName: (name: string) => name,
    get: () => ({
      acquire: () => guarded(() => realBudget().acquire(), { allowed: false, retryAfterSeconds: 60 }),
      acquireFoodSearch: (...input: Parameters<BudgetClass['prototype']['acquireFoodSearch']>) =>
        guarded(() => realBudget().acquireFoodSearch(...input), { allowed: false }),
      cooldownFoodSearch: (...input: Parameters<BudgetClass['prototype']['cooldownFoodSearch']>) =>
        guarded(() => realBudget().cooldownFoodSearch(...input), undefined),
    }),
  }
}

function environment(deadlineMs: number): Env {
  const open = { limit: async () => ({ success: true }) }
  // SAFETY: Food searches never touch the ledger, image bucket or meal photo counter.
  const unused = {} as never

  const env: Env = {
    PACKAGED_SEARCH_LIMITER: open,
    BARCODE_LIMITER: open,
    USDA_SEARCH_LIMITER: open,
    MEAL_PHOTO_LIMITER: open,
    FOOD_IMAGE_LIMITER: open,
    ATTRIBUTION_LIMITER: open,
    FOOD_SEARCH_BACKUP_LIMITER: {
      limit: async ({ key }) => {
        if (backupMode === 'throws') throw new Error('synthetic backup outage')
        backupKeys.push(key)

        return { success: backupKeys.filter((used) => used === key).length <= 4 }
      },
    },
    ATTRIBUTION_REPORT_TOKEN: 'test',
    ATTRIBUTION_LEDGER: unused,
    FOOD_IMAGES: unused,
    MEAL_PHOTO_DAILY: unused,
    MEAL_PHOTO_FEEDBACK: { writeDataPoint: () => undefined },
    USDA_BUDGET_PER_MINUTE: '14',
    USDA_BUDGET_TIMEOUT_MS: '500',
    REQUEST_DEADLINE_MS: '8000',
    USDA_API_KEY: 'test',
    OPEN_FOOD_FACTS_USER_AGENT: 'test',
    GEMINI_API_KEY: 'test',
    GEMINI_BASE_URL: 'https://generativelanguage.googleapis.com',
    // SAFETY: The search route only calls idFromName and the three budget methods above.
    USDA_BUDGET: budgetNamespace() as never,
  }

  Object.defineProperty(env, 'REQUEST_DEADLINE_MS', { value: String(deadlineMs) })

  return env
}

async function search(query: string, options: { cursor?: string; deadlineMs?: number; signal?: AbortSignal } = {}) {
  const url = new URL('https://example.test/v2/foods/search')
  url.searchParams.set('q', query)

  if (options.cursor != null) url.searchParams.set('cursor', options.cursor)
  const pending: Promise<unknown>[] = []

  // SAFETY: The search route only registers cache writes with waitUntil.
  const context = { waitUntil: (promise: Promise<unknown>) => void pending.push(promise), passThroughOnException: () => undefined } as never
  const linesBefore = searchLogs().length

  const response = await app.request(
    url.toString(),
    { headers: { 'cf-connecting-ip': '203.0.113.77' }, signal: options.signal },
    environment(options.deadlineMs ?? 8000),
    context,
  )

  await Promise.all(pending)
  const lines = searchLogs().slice(linesBefore)
  expect(lines).toHaveLength(1)

  return { response, log: searchLogSchema.parse(JSON.parse(lines[0]!)) }
}

const searchLogs = () => logLines.filter((line) => line.includes('"unified-food-search"'))

const results = async (response: Response) => bodySchema.parse(await response.json())

async function expectTryAgain(response: Response) {
  expect(response.status).toBe(503)
  expect(response.headers.get('cache-control')).toBe('no-store')
  expect(await response.json()).toEqual({ error: 'Try again' })
}

describe('slow or broken shared limiter', () => {
  it.each([['hangs', 'limiter-timeout'], ['throws', 'limiter-error']] as const)('asks the backup when the Durable Object %s and records why', async (mode, failure) => {
    limiterMode = mode
    const { response, log } = await search('qa cereal')

    expect(response.status).toBe(200)
    expect(response.headers.get('x-macros-skipped-sources')).toBeNull()
    expect((await results(response)).results).toHaveLength(2)
    expect(log.sources.openFoodFacts).toMatchObject({ outcome: 'fetched', limiterFailure: failure, backup: 'allowed' })
    expect(log.sources.usda).toMatchObject({ outcome: 'fetched', limiterFailure: failure, backup: 'allowed' })
    expect(backupKeys.sort()).toEqual(['off', 'usda'])

    if (mode === 'hangs') expect(log.sources.usda!.limiterMs).toBeWithin(450, 1000)
  })

  it('allows four backup requests per upstream and skips the fifth', async () => {
    limiterMode = 'throws'

    for (let index = 0; index < 4; index += 1) {
      cached.clear()
      expect((await search('qa cereal')).log.skippedSources).toEqual([])
    }

    expect(upstreamURLs).toHaveLength(8)
    cached.clear()
    const { response, log } = await search('qa cereal')

    await expectTryAgain(response)
    expect(upstreamURLs).toHaveLength(8)
    expect(log.skippedSources).toEqual(['openFoodFacts', 'usda'])
    expect(log.sources.openFoodFacts).toMatchObject({ outcome: 'backup-refused', limiterFailure: 'limiter-error', backup: 'refused' })
  })

  it('skips the source when the backup throws too', async () => {
    limiterMode = 'throws'
    backupMode = 'throws'
    const { response, log } = await search('qa cereal')

    await expectTryAgain(response)
    expect(upstreamURLs).toEqual([])
    expect(log.sources.usda).toMatchObject({ outcome: 'limiter-error', limiterFailure: 'limiter-error', backup: 'error' })
  })

  it('treats an explicit refusal as final', async () => {
    limiterMode = 'refuses'
    const { response, log } = await search('qa cereal')

    await expectTryAgain(response)
    expect(backupKeys).toEqual([])
    expect(upstreamURLs).toEqual([])
    expect(log.sources.openFoodFacts!.outcome).toBe('budget')
    expect(log.sources.usda!.outcome).toBe('budget')
    expect(log.sources.usda!.limiterFailure).toBeUndefined()
  })

  it('does not ask the backup once the deadline passed', async () => {
    limiterMode = 'hangs'
    const { response, log } = await search('qa cereal', { deadlineMs: 60 })

    await expectTryAgain(response)
    expect(backupKeys).toEqual([])
    expect(upstreamURLs).toEqual([])
    expect(log.sources.openFoodFacts!.outcome).toBe('deadline')
  })

  it('does not ask the backup once the app cancelled', async () => {
    limiterMode = 'hangs'
    const { log } = await search('qa cereal', { signal: abortAfter(30) })

    expect(backupKeys).toEqual([])
    expect(upstreamURLs).toEqual([])
    expect(log.sources.openFoodFacts!.outcome).toBe('cancelled')
    expect(log.sources.usda!.outcome).toBe('cancelled')
  })

  it('does not wait for the deadline to store a cooldown the Durable Object never accepts', async () => {
    limiterMode = 'hangs'
    answerOFF = () => new Response('', { status: 429, headers: { 'Retry-After': '120' } })
    const startedAt = Date.now()
    const { response, log } = await search('qa cereal', { deadlineMs: 4000 })

    expect(response.status).toBe(200)
    expect(log.sources.openFoodFacts!.outcome).toBe('upstream')
    expect(Date.now() - startedAt).toBeLessThan(2500)
  })
})

function abortAfter(milliseconds: number): AbortSignal {
  const controller = new AbortController()
  setTimeout(() => controller.abort(), milliseconds)

  return controller.signal
}

describe('search summary log', () => {
  it.each([429, 500])('records an OFF %i as upstream and keeps the other source', async (status) => {
    answerOFF = () => new Response('private-provider-detail', { status })
    const { response, log } = await search('qa cereal')

    expect(response.status).toBe(200)
    expect(response.headers.get('x-macros-skipped-sources')).toBe('openFoodFacts')
    expect(log).toMatchObject({ count: 1, contributions: { usda: 1 }, skippedSources: ['openFoodFacts'], firstPage: true })
    expect(log.sources.openFoodFacts).toMatchObject({ outcome: 'upstream', endpoint: 'search' })
    expect(log.sources.usda!.outcome).toBe('fetched')
    expect(log.sources.usda!.endpoint).toBeUndefined()
  })

  it.each(['qa cereal', '1234567890123'])('records OFF slower than the deadline as deadline for %s', async (query) => {
    answerOFF = () => never()
    const { log } = await search(query, { deadlineMs: 80 })

    expect(log.sources.openFoodFacts!.outcome).toBe('deadline')
    expect(log.sources.openFoodFacts!.ms).toBeWithin(60, 500)
    expect(log.totalMs).toBeWithin(60, 500)
    expect(log.sources.usda!.outcome).toBe('fetched')
  })

  it('records a search the app cancelled as cancelled, not upstream', async () => {
    answerOFF = () => never()
    answerUSDA = () => never()
    const { log } = await search('qa cereal', { signal: abortAfter(30) })

    expect(log.sources.openFoodFacts!.outcome).toBe('cancelled')
    expect(log.sources.usda!.outcome).toBe('cancelled')
  })

  it('keeps an earlier upstream failure apart from a later deadline', async () => {
    answerOFF = () => new Response('', { status: 500 })
    answerUSDA = () => never()
    const { response, log } = await search('qa cereal', { deadlineMs: 80 })

    await expectTryAgain(response)
    expect(log.sources.openFoodFacts!.outcome).toBe('upstream')
    expect(log.sources.usda!.outcome).toBe('deadline')
  })

  it('records a cache hit without asking any limiter', async () => {
    await search('qa cereal')
    limiterMode = 'throws'
    const calls = upstreamURLs.length
    const { log } = await search('qa cereal')

    expect(upstreamURLs).toHaveLength(calls)
    expect(backupKeys).toEqual([])
    expect(log.sources.openFoodFacts!.outcome).toBe('cache')
    expect(log.sources.usda!.outcome).toBe('cache')
    expect(log.sources.usda!.limiterMs).toBeUndefined()
  })

  it.each([['qa cereal', 'search'], ['wingstop wings', 'legacy'], ['1234567890123', 'product']])('names the OFF endpoint for %s', async (query, endpoint) => {
    const { log } = await search(query)

    expect(log.sources.openFoodFacts).toMatchObject({ outcome: 'fetched', endpoint })
    expect(log.sources.openFoodFacts!.limiterMs).toBeNumber()
  })

  it('never logs query text, barcodes, cursors, addresses or upstream URLs', async () => {
    answerOFF = () => offPage(3)
    const first = await search('zebraword cereal')
    const { nextCursor } = await results(first.response)
    await search('zebraword cereal', { cursor: nextCursor! })
    limiterMode = 'throws'
    answerOFF = (url) => Promise.reject(new TypeError(`could not reach ${url}`))
    answerUSDA = () => new Response('private-provider-detail', { status: 500 })
    await search('zebraword cereal two')
    await search('4099999999991')

    expect(logLines).toHaveLength(4)

    for (const secret of ['zebraword', '4099999999991', nextCursor!, '203.0.113.77', 'http', 'private-provider-detail'])
      expect(logLines.join('\n')).not.toContain(secret)
  })
})

describe('empty lists', () => {
  it('answers 503 on page 1 when a source was skipped and nothing came back', async () => {
    answerOFF = () => new Response('', { status: 500 })
    answerUSDA = emptyUSDA
    const { response, log } = await search('qa cereal')

    await expectTryAgain(response)
    expect(log).toMatchObject({ count: 0, skippedSources: ['openFoodFacts'], firstPage: true })
  })

  it('stays 200 on page 1 when every source answered with nothing', async () => {
    answerOFF = emptyOFF
    answerUSDA = emptyUSDA
    const { response, log } = await search('qa cereal')

    expect(response.status).toBe(200)
    expect(await response.json()).toEqual({ query: 'qa cereal', results: [], nextCursor: null })
    expect(log.skippedSources).toEqual([])
  })

  it('answers 503 on page 2 when only already shown foods came back, and the same cursor works on retry', async () => {
    answerOFF = () => offPage(3)
    answerUSDA = () => usdaPage(undefined, 100)
    const { nextCursor } = await results((await search('qa cereal')).response)
    answerUSDA = () => new Response('', { status: 500 })
    const failed = await search('qa cereal', { cursor: nextCursor! })

    await expectTryAgain(failed.response)
    expect(failed.log).toMatchObject({ count: 0, skippedSources: ['usda'], firstPage: false })
    answerUSDA = () => usdaPage([{ fdcId: 43, description: 'QA cereal flakes' }], 100)
    const retried = await search('qa cereal', { cursor: nextCursor! })

    expect(retried.response.status).toBe(200)
    expect((await results(retried.response)).results.map((food) => food.id)).toEqual(['usda:43'])
  })

  it('stays 200 on page 2 when only already shown foods came back and no source was skipped', async () => {
    answerOFF = () => offPage(3)
    const { nextCursor } = await results((await search('qa cereal')).response)
    const { response, log } = await search('qa cereal', { cursor: nextCursor! })

    expect(response.status).toBe(200)
    expect((await results(response)).results).toEqual([])
    expect(log).toMatchObject({ skippedSources: [], firstPage: false })
  })

  it('stays 200 for an unknown barcode that OFF answers with 404', async () => {
    answerOFF = () => Response.json({ status: 0, status_verbose: 'product not found' }, { status: 404 })
    const { response, log } = await search('4099999999991')

    expect(response.status).toBe(200)
    expect((await results(response)).results).toEqual([])
    expect(log.sources.openFoodFacts).toMatchObject({ outcome: 'fetched', endpoint: 'product' })
  })

  it('logs a 503 that no source caused', async () => {
    Object.defineProperty(globalThis, 'caches', { configurable: true, value: { open: () => Promise.reject(new Error('cache outage')) } })
    const { response, log } = await search('qa cereal')

    await expectTryAgain(response)
    expect(log).toMatchObject({ count: 0, skippedSources: [], sources: {} })
  })
})

describe('one budget per OFF endpoint', () => {
  const uses = async (bucket: 'search' | 'legacy' | 'product', count: number) => {
    const allowed: boolean[] = []

    for (let index = 0; index < count; index += 1) allowed.push((await realBudget().acquireFoodSearch(bucket)).allowed)

    return allowed.filter(Boolean).length
  }

  it('allows 8 searches, 8 legacy searches and 12 product reads a minute', async () => {
    expect([await uses('search', 15), await uses('legacy', 15), await uses('product', 15)]).toEqual([8, 8, 12])
  })

  it('answers a typed search and a barcode after eight legacy searches', async () => {
    for (let index = 1; index <= 9; index += 1) {
      const { log } = await search(`wingstop wings ${index}`)

      expect(log.sources.openFoodFacts!.outcome).toBe(index <= 8 ? 'fetched' : 'budget')
    }

    expect((await search('qa cereal')).log.sources.openFoodFacts!.outcome).toBe('fetched')
    expect((await search('1234567890123')).log.sources.openFoodFacts!.outcome).toBe('fetched')
  })

  it('cools down only the endpoint that answered 429', async () => {
    answerOFF = () => new Response('', { status: 429, headers: { 'Retry-After': '120' } })
    expect((await search('wingstop wings')).log.sources.openFoodFacts!.outcome).toBe('upstream')
    answerOFF = () => offPage()

    expect((await search('wingstop fries')).log.sources.openFoodFacts!.outcome).toBe('budget')
    expect((await search('qa cereal')).log.sources.openFoodFacts!.outcome).toBe('fetched')
    expect((await search('1234567890123')).log.sources.openFoodFacts!.outcome).toBe('fetched')
  })

  it('counts and cools down from the row the previous version stored', async () => {
    const now = Date.now()
    db.exec(OLD_TABLE_SQL)
    db.prepare(OLD_WRITE_SQL).run(JSON.stringify(Array.from({ length: 7 }, () => now)))
    expect(await uses('search', 3)).toBe(1)
    expect(await uses('legacy', 1)).toBe(1)

    db.exec("UPDATE food_search_budget SET timestamps = '[]' WHERE id = 1")
    db.prepare('UPDATE food_search_budget SET cooldown_until = ? WHERE id = 1').run(now + 60000)
    expect(await uses('search', 1)).toBe(0)
    expect(await uses('product', 1)).toBe(1)
  })

  it('leaves a table the previous version can read and write, and treats its calls as typed searches', async () => {
    await uses('search', 2)
    await uses('legacy', 3)
    await realBudget().cooldownFoodSearch(60000, 'product')
    const row = z.object({ timestamps: z.string(), cooldown_until: z.number() }).parse(db.prepare(OLD_READ_SQL).get())

    expect(z.array(z.number()).parse(JSON.parse(row.timestamps))).toHaveLength(2)
    expect(row.cooldown_until).toBe(0)
    db.exec(OLD_TABLE_SQL)
    db.prepare(OLD_WRITE_SQL).run('[]')

    // During a gradual rollout the previous Worker version calls this object without naming a bucket.
    for (let index = 0; index < 8; index += 1) await realBudget().acquireFoodSearch()
    expect(await uses('search', 1)).toBe(0)
    expect(await uses('legacy', 1)).toBe(1)
  })
})
