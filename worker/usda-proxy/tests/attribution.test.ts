import { beforeAll, describe, expect, it, mock, spyOn } from 'bun:test'
import { z } from 'zod'

// Failure modes (written before the code), route and schema level, ledger and limiter stubbed:
// 1. Unknown keys, wrong types, or oversized bodies are accepted.
// 2. Ad IDs are accepted with ads "none", or apple_ads without campaignId.
// 3. The Apple test campaign ID 1234567890 is counted.
// 4. The per-IP limiter is skipped or keyed on something other than the IP.
// 8. The report answers without a token, with a wrong token, or leaks whether a token exists.
// 10. Anything about the request (IP, headers, body) is logged or stored.
// 11. A missing binding returns 204 and silently drops events.
// 13. The report accepts a range wider than 366 days, or a malformed date.
// 14. Retention accepts extra fields, an invalid day, a non-Monday or impossible cohort date.
// 15. Retention counts a day before it could happen, or too late after it happened.
// 16. The retention event shares the purchase cap or purchase event handling changes.
// 17. Reports omit retention rows, or include identifiers and request data.
import type { AttributionEvent } from '../src/attribution/eventSchema'

type App = (typeof import('../src/index'))['default']

type Body = Readonly<Record<string, string | number | null | undefined>>


let app: App

beforeAll(async () => {
  mock.module('cloudflare:workers', () => ({ DurableObject: class {}, WorkerEntrypoint: class {} }))
  app = (await import('../src/index')).default
})

const TOKEN = 'test-report-token-0123456789'

interface Calls {
  recorded: Array<{ event: AttributionEvent; day: string }>
  reports: Array<{ from: string; to: string }>
  retentionReports: Array<{ from: string; to: string }>
  limiterKeys: string[]
}

function makeEnv(options: { cap?: boolean; limiterOpen?: boolean; ledger?: boolean; token?: string; noToken?: boolean; ledgerThrows?: boolean } = {}) {
  const calls: Calls = { recorded: [], reports: [], retentionReports: [], limiterKeys: [] }

  const ledger = {
    idFromName: () => 'global',
    get: () => ({
      record: async (event: AttributionEvent, day: string) => {
        if (options.ledgerThrows) throw new Error('boom')
        calls.recorded.push({ event, day })

        return options.cap ? 'daily_cap' : 'ok'
      },
      report: async (from: string, to: string) => {
        calls.reports.push({ from, to })

        return [{ day: from, event: 'paid', product: 'macros.pro.yearly', ads: 'none', campaignId: null, adGroupId: null, keywordId: null, claim: null, conversion: null, heard: null, count: 1 }]
      },
      reportRetention: async (from: string, to: string) => {
        calls.retentionReports.push({ from, to })

        return []
      },
    }),
  }

  const env: Env = {
    PACKAGED_SEARCH_LIMITER: { limit: async () => ({ success: true }) },
    BARCODE_LIMITER: { limit: async () => ({ success: true }) },
    USDA_SEARCH_LIMITER: { limit: async () => ({ success: true }) },
    MEAL_PHOTO_LIMITER: { limit: async () => ({ success: true }) },
    FOOD_IMAGE_LIMITER: { limit: async () => ({ success: true }) },
    FOOD_SEARCH_BACKUP_LIMITER: { limit: async () => ({ success: true }) },
    ATTRIBUTION_LIMITER: {
      limit: async ({ key }) => {
        calls.limiterKeys.push(key)

        return { success: options.limiterOpen ?? true }
      },
    },
    ATTRIBUTION_REPORT_TOKEN: options.token ?? TOKEN,
    // SAFETY: Attribution requests never touch the image bucket, analytics dataset or the other namespaces.
    FOOD_IMAGES: {} as never,
    MEAL_PHOTO_FEEDBACK: { writeDataPoint: () => undefined },
    USDA_BUDGET_PER_MINUTE: '14',
    USDA_BUDGET_TIMEOUT_MS: '500',
    REQUEST_DEADLINE_MS: '8000',
    USDA_API_KEY: 'test',
    OPEN_FOOD_FACTS_USER_AGENT: 'test',
    GEMINI_API_KEY: 'test',
    GEMINI_BASE_URL: 'https://generativelanguage.googleapis.com',
    // SAFETY: Attribution requests never acquire the USDA budget.
    USDA_BUDGET: {} as never,
    // SAFETY: Attribution requests never touch the meal photo counter.
    MEAL_PHOTO_DAILY: {} as never,
    // SAFETY: The routes only call idFromName and get().record/report on the ledger namespace.
    ATTRIBUTION_LEDGER: ledger as never,
  }

  if (options.ledger === false) Reflect.deleteProperty(env, 'ATTRIBUTION_LEDGER')

  if (options.noToken) Reflect.deleteProperty(env, 'ATTRIBUTION_REPORT_TOKEN')

  return { env, calls }
}

const valid = {
  v: 1, event: 'trial_started', product: 'macros.pro.yearly', ads: 'apple_ads',
  campaignId: 542370539, adGroupId: 542317095, keywordId: 87675432, claim: 'click', conversion: 'download', heard: 'tiktok',
} as const

const none = { v: 1, event: 'paid', product: 'macros.pro.lifetime', ads: 'none', campaignId: null, adGroupId: null, keywordId: null, claim: null, conversion: null, heard: null }

function currentCohortWeek(): string {
  const day = new Date()
  day.setUTCHours(0, 0, 0, 0)
  day.setUTCDate(day.getUTCDate() - ((day.getUTCDay() + 6) % 7))
  day.setUTCDate(day.getUTCDate() - 28)

  return day.toISOString().slice(0, 10)
}

function postText(text: string, env: Env, headers: Record<string, string> = {}) {
  return app.request('https://worker.test/v1/attribution/events', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', 'cf-connecting-ip': '203.0.113.9', ...headers },
    body: text,
  }, env)
}

function post(body: Body, env: Env, headers: Record<string, string> = {}) {
  return postText(JSON.stringify(body), env, headers)
}

function report(query: string, env: Env, token?: string) {
  return app.request(`https://worker.test/v1/attribution/report${query}`, {
    headers: token == null ? { 'cf-connecting-ip': '203.0.113.9' } : { Authorization: `Bearer ${token}`, 'cf-connecting-ip': '203.0.113.9' },
  }, env)
}

describe('POST /v1/attribution/events', () => {
  it('counts a valid event, stamps the UTC day itself, and answers 204 with no-store', async () => {
    const { env, calls } = makeEnv()
    const response = await post(valid, env)

    expect(response.status).toBe(204)
    expect(response.headers.get('Cache-Control')).toBe('no-store')
    expect(calls.recorded).toHaveLength(1)
    expect<unknown>(calls.recorded[0]?.event).toEqual(valid)
    expect(calls.recorded[0]?.day).toBe(new Date().toISOString().slice(0, 10))
  })

  it('accepts ads none and unknown with all ad fields null, and a null keyword for search match', async () => {
    const { env } = makeEnv()

    expect((await post(none, env)).status).toBe(204)
    expect((await post({ ...none, ads: 'unknown' }, env)).status).toBe(204)
    expect((await post({ ...valid, keywordId: null }, env)).status).toBe(204)
  })

  it('treats omitted optional keys as null, the way the app encodes them', async () => {
    const { env } = makeEnv()

    expect((await post({ v: 1, event: 'paid', product: 'macros.pro.monthly', ads: 'unknown' }, env)).status).toBe(204)
    expect((await post({ v: 1, event: 'paid', product: 'macros.pro.yearly', ads: 'apple_ads', campaignId: 5, claim: 'click' }, env)).status).toBe(204)
  })

  it('rejects unknown keys, wrong types, other versions and bad enums with 400 bad_input', async () => {
    const { env, calls } = makeEnv()

    const bad = [
      { ...valid, installId: 'abc' },
      { ...valid, date: '2026-12-20' },
      { ...valid, country: 'US' },
      { ...valid, v: 2 },
      { ...valid, event: 'install' },
      { ...valid, product: 'macros.pro.weekly' },
      { ...valid, campaignId: '542370539' },
      { ...valid, campaignId: 0 },
      { ...valid, campaignId: -4 },
      { ...valid, campaignId: 1.5 },
      { ...valid, campaignId: Number.MAX_SAFE_INTEGER + 2 },
      { ...valid, heard: 'billboard' },
      { ...valid, claim: 'tap' },
      { ...valid, conversion: 'install' },
      { ...valid, ads: 'google' },
      { ...valid, campaignId: undefined },
    ]

    for (const body of bad) {
      const response = await post(body, env)

      expect(response.status).toBe(400)
      expect(await response.json()).toEqual({ error: 'bad_input' })
    }

    expect(calls.recorded).toHaveLength(0)
  })

  it('rejects non-JSON, arrays, null and oversized bodies', async () => {
    const { env, calls } = makeEnv()

    expect((await postText('not json', env)).status).toBe(400)
    expect((await postText('[]', env)).status).toBe(400)
    expect((await postText('null', env)).status).toBe(400)
    expect((await postText(JSON.stringify({ ...valid, heard: 'x'.repeat(5000) }), env)).status).toBe(400)
    expect((await postText('', env)).status).toBe(400)
    expect(calls.recorded).toHaveLength(0)
  })

  it('rejects ad IDs, claim and conversion unless ads is apple_ads, and requires campaignId for apple_ads', async () => {
    const { env, calls } = makeEnv()

    for (const ads of ['none', 'unknown']) {
      for (const extra of [{ campaignId: 5 }, { adGroupId: 5 }, { keywordId: 5 }, { claim: 'click' }, { conversion: 'download' }]) {
        expect((await post({ ...none, ads, ...extra }, env)).status).toBe(400)
      }
    }

    expect((await post({ ...valid, campaignId: null }, env)).status).toBe(400)
    expect(calls.recorded).toHaveLength(0)
  })

  it("never counts Apple's developer-mode test campaign", async () => {
    const { env, calls } = makeEnv()

    expect((await post({ ...valid, campaignId: 1234567890 }, env)).status).toBe(400)
    expect(calls.recorded).toHaveLength(0)
  })

  it('accepts a strict active-day event on the shared route and sends only event and receipt day to the ledger', async () => {
    const { env, calls } = makeEnv()
    const event = { v: 1, event: 'active_day', day: 0, cohortWeek: currentCohortWeek() } as const
    const response = await post(event, env, { 'User-Agent': 'secret-agent' })

    expect(response.status).toBe(204)
    expect(calls.recorded).toEqual([{ event, day: new Date().toISOString().slice(0, 10) }])
    expect(JSON.stringify(calls.recorded)).not.toContain('secret-agent')
  })

  it('rejects malformed retention days, extra fields, invalid Mondays, future and implausible receipt dates', async () => {
    const { env, calls } = makeEnv()
    const monday = currentCohortWeek()

    const bad = [
      { v: 1, event: 'active_day', day: 2, cohortWeek: monday },
      { v: 1, event: 'active_day', day: 7, cohortWeek: monday, installId: 'id' },
      { v: 1, event: 'active_day', day: 1, cohortWeek: '2026-12-20' },
      { v: 1, event: 'active_day', day: 1, cohortWeek: '2026-02-30' },
      { v: 1, event: 'active_day', day: 1, cohortWeek: '2999-01-05' },
      { v: 1, event: 'active_day', day: 30, cohortWeek: '2025-01-06' },
    ]

    for (const event of bad) expect((await post(event, env)).status).toBe(400)
    expect(calls.recorded).toHaveLength(0)
  })

  it('supports all planned active days without changing the existing purchase event path', async () => {
    const { env, calls } = makeEnv()
    const cohortWeek = currentCohortWeek()

    for (const day of [0, 1, 7, 30] as const) {
      const response = await post({ v: 1, event: 'active_day', day, cohortWeek }, env)
      expect(response.status).toBe(204)
    }

    expect((await post(valid, env)).status).toBe(204)
    expect(calls.recorded).toHaveLength(5)
    expect(calls.recorded.at(-1)?.event).toEqual(valid)
  })

  it('limits per client IP and returns 429 with Retry-After', async () => {
    const { env, calls } = makeEnv({ limiterOpen: false })
    const response = await post(valid, env)

    expect(response.status).toBe(429)
    expect(response.headers.get('Retry-After')).toBe('60')
    expect(calls.limiterKeys).toEqual(['203.0.113.9'])
    expect(calls.recorded).toHaveLength(0)
  })

  it('limits before reading the body', async () => {
    const { env, calls } = makeEnv({ limiterOpen: false })

    await postText('not json', env)

    expect(calls.limiterKeys).toHaveLength(1)
  })

  it('returns 429 daily_cap with a Retry-After to UTC midnight when the ledger is full', async () => {
    const { env } = makeEnv({ cap: true })
    const response = await post(valid, env)
    const retry = Number(response.headers.get('Retry-After'))

    expect(response.status).toBe(429)
    expect(await response.json()).toEqual({ error: 'daily_cap' })
    expect(retry).toBeGreaterThan(0)
    expect(retry).toBeLessThanOrEqual(86_400)
  })

  it('answers 502 upstream_failed when the ledger binding is missing or throws, never 204', async () => {
    for (const options of [{ ledger: false }, { ledgerThrows: true }]) {
      const { env } = makeEnv(options)
      const response = await post(valid, env)

      expect(response.status).toBe(502)
      expect(await response.json()).toEqual({ error: 'upstream_failed' })
    }
  })

  it('logs nothing and passes only the event and a day to the ledger', async () => {
    const spies = (['log', 'info', 'warn', 'error', 'debug'] as const).map((method) => spyOn(console, method))
    const { env, calls } = makeEnv()

    await post(valid, env, { 'User-Agent': 'secret-agent', 'X-Forwarded-For': '198.51.100.7' })
    await post({ ...valid, bogus: 1 }, env)
    await post(valid, makeEnv({ ledgerThrows: true }).env)

    for (const spy of spies) {
      expect(spy).not.toHaveBeenCalled()
      spy.mockRestore()
    }

    expect(JSON.stringify(calls.recorded)).not.toContain('203.0.113.9')
    expect(JSON.stringify(calls.recorded)).not.toContain('secret-agent')
    expect(Object.keys(calls.recorded[0] ?? {}).sort()).toEqual(['day', 'event'])
  })
})

describe('GET /v1/attribution/report', () => {
  it('answers 404 without a token, with a wrong token, with a different-length token, and when no token is configured', async () => {
    const { env } = makeEnv()

    expect((await report('?from=2026-12-01&to=2026-12-31', env)).status).toBe(404)
    expect((await report('?from=2026-12-01&to=2026-12-31', env, 'wrong')).status).toBe(404)
    expect((await report('?from=2026-12-01&to=2026-12-31', env, TOKEN.slice(0, -1) + 'x')).status).toBe(404)
    expect((await report('?from=2026-12-01&to=2026-12-31', env, TOKEN + 'x')).status).toBe(404)
    expect((await report('?from=2026-12-01&to=2026-12-31', makeEnv({ noToken: true }).env, '')).status).toBe(404)
    expect((await report('?from=2026-12-01&to=2026-12-31', makeEnv({ token: '' }).env, '')).status).toBe(404)
  })

  it('does not call the ledger for a bad token, and gives the same body as an unknown route', async () => {
    const { env, calls } = makeEnv()
    const denied = await report('?from=2026-12-01&to=2026-12-31', env, 'wrong')
    const unknown = await app.request('https://worker.test/v1/attribution/nothing', {}, env)

    expect(calls.reports).toHaveLength(0)
    expect(await denied.text()).toBe(await unknown.text())
  })

  it('returns the rows for the requested range with the right token, no-store', async () => {
    const { env, calls } = makeEnv()
    const response = await report('?from=2026-12-01&to=2026-12-31', env, TOKEN)

    expect(response.status).toBe(200)
    expect(response.headers.get('Cache-Control')).toBe('no-store')
    expect(calls.reports).toEqual([{ from: '2026-12-01', to: '2026-12-31' }])
    expect(z.object({ rows: z.array(z.unknown()) }).parse(await response.json()).rows).toHaveLength(1)
  })

  it('returns purchase and retention rows additively', async () => {
    const { env } = makeEnv()
    const response = await report('?from=2026-12-01&to=2026-12-31', env, TOKEN)
    const body = z.object({ rows: z.array(z.unknown()), retention: z.array(z.unknown()) }).parse(await response.json())

    expect(response.status).toBe(200)
    expect(body.rows).toHaveLength(1)
    expect(body.retention).toEqual([])
  })

  it('rejects malformed, reversed and over-366-day ranges with 400', async () => {
    const { env, calls } = makeEnv()

    for (const query of ['', '?from=2026-12-01', '?from=2026-13-01&to=2026-13-02', '?from=2026-12-31&to=2026-12-01', '?from=2025-01-01&to=2026-06-01']) {
      expect((await report(query, env, TOKEN)).status).toBe(400)
    }

    expect(calls.reports).toHaveLength(0)
  })

  it('uses the same per-IP limiter', async () => {
    const { env, calls } = makeEnv({ limiterOpen: false })
    const response = await report('?from=2026-12-01&to=2026-12-31', env, TOKEN)

    expect(response.status).toBe(429)
    expect(calls.limiterKeys).toEqual(['203.0.113.9'])
  })
})
