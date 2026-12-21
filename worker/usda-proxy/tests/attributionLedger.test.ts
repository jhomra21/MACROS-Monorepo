import { Database, type SQLQueryBindings } from 'bun:sqlite'
import { beforeAll, beforeEach, describe, expect, it, mock } from 'bun:test'

// Failure modes (written before the code), real SQL on bun:sqlite standing in for Durable Object storage:
// 5. The daily cap is off by one or counts the wrong day.
// 6. Two identical events make two rows instead of one row with count 2.
// 7. Rows older than 365 days survive a write.
// 9. The report returns days outside the requested range.
// 10. Anything about the request (IP, headers, body) is stored: the table has only the schema columns.
// 11. Active-day counts share the purchase cap, merge incorrectly, or miss the 365-day prune.
// 12. Retention rows expose anything beyond receipt day, install week, active day and count.
// The class is exercised through its prototype: other test files replace the shared cloudflare:workers mock, so
// constructing a DurableObject subclass here would depend on file order. The constructor runs in the runtime QA group.
type LedgerClass = (typeof import('../src/attribution/ledger'))['AttributionLedger']

type Ledger = Pick<InstanceType<LedgerClass>, 'record' | 'report' | 'reportRetention'>

let schemaSQL: string

let retentionSchemaSQL: string

let prototype: LedgerClass['prototype']

let db: Database

function storage(database: Database) {
  return {
    sql: {
      exec(query: string, ...bindings: SQLQueryBindings[]) {
        const statement = database.prepare(query)
        const rows = statement.columnNames.length > 0 ? statement.all(...bindings) : (statement.run(...bindings), [])

        return { toArray: () => rows, one: () => rows[0] }
      },
    },
    transactionSync<Result>(closure: () => Result): Result {
      return database.transaction(closure)()
    },
  }
}

beforeAll(async () => {
  mock.module('cloudflare:workers', () => ({ DurableObject: class {}, WorkerEntrypoint: class {} }))
  const module = await import('../src/attribution/ledger')

  prototype = module.AttributionLedger.prototype
  schemaSQL = module.ATTRIBUTION_SCHEMA_SQL
  retentionSchemaSQL = module.RETENTION_SCHEMA_SQL
})

let ledger: Ledger

beforeEach(() => {
  db = new Database(':memory:')
  db.exec(schemaSQL)
  db.exec(retentionSchemaSQL)
  // SAFETY: The ledger only reads storage.sql.exec and storage.transactionSync from its context.
  const context = { ctx: { storage: storage(db) } }

  // SAFETY: record and report read only this.ctx.storage, which the stand-in provides.
  const asLedger = () => context as never

  ledger = {
    record: (event, day) => prototype.record.call(asLedger(), event, day),
    report: (from, to) => prototype.report.call(asLedger(), from, to),
    reportRetention: (from, to) => prototype.reportRetention.call(asLedger(), from, to),
  }
})

const base = {
  v: 1 as const, event: 'trial_started' as const, product: 'macros.pro.yearly' as const, ads: 'apple_ads' as const,
  campaignId: 542370539, adGroupId: 542317095, keywordId: 87675432, claim: 'click' as const, conversion: 'download' as const, heard: 'tiktok' as const,
}

const activeDay = { v: 1 as const, event: 'active_day' as const, day: 7 as const, cohortWeek: '2026-12-14' }

describe('record', () => {
  it('merges identical events into one row with a count', () => {
    expect(ledger.record(base, '2026-12-20')).toBe('ok')
    expect(ledger.record(base, '2026-12-20')).toBe('ok')

    const rows = ledger.report('2026-12-20', '2026-12-20')

    expect(rows).toEqual([{ day: '2026-12-20', event: 'trial_started', product: 'macros.pro.yearly', ads: 'apple_ads', campaignId: 542370539, adGroupId: 542317095, keywordId: 87675432, claim: 'click', conversion: 'download', heard: 'tiktok', count: 2 }])
  })

  it('stores missing values and returns them as null', () => {
    ledger.record({ ...base, ads: 'none', campaignId: null, adGroupId: null, keywordId: null, claim: null, conversion: null, heard: null }, '2026-12-20')

    expect(ledger.report('2026-12-20', '2026-12-20')[0]).toMatchObject({ ads: 'none', campaignId: null, adGroupId: null, keywordId: null, claim: null, conversion: null, heard: null, count: 1 })
  })

  it('keeps a null keyword apart from a real keyword', () => {
    ledger.record(base, '2026-12-20')
    ledger.record({ ...base, keywordId: null }, '2026-12-20')

    expect(ledger.report('2026-12-20', '2026-12-20')).toHaveLength(2)
  })

  it('refuses the 501st event of a day and accepts the 500th', () => {
    for (let index = 0; index < 499; index += 1) ledger.record(base, '2026-12-20')

    expect(ledger.record(base, '2026-12-20')).toBe('ok')
    expect(ledger.record(base, '2026-12-20')).toBe('daily_cap')
    expect(ledger.report('2026-12-20', '2026-12-20')[0]?.count).toBe(500)
  })

  it('counts the cap per day', () => {
    for (let index = 0; index < 500; index += 1) ledger.record(base, '2026-12-20')

    expect(ledger.record(base, '2026-12-21')).toBe('ok')
  })

  it('deletes rows older than 365 days on write and keeps the boundary day', () => {
    ledger.record(base, '2025-12-19')
    ledger.record(base, '2025-12-20')
    ledger.record(base, '2026-12-20')

    const days = ledger.report('2000-01-01', '2100-01-01').map((row) => row.day)

    expect(days).toEqual(['2025-12-20', '2026-12-20'])
  })

  it('has only the schema columns', () => {
    const columns = db.query<{ name: string }, []>('PRAGMA table_info(attribution_daily)').all().map((column) => column.name)

    expect(columns).toEqual(['day', 'event', 'product', 'ads', 'campaign_id', 'ad_group_id', 'keyword_id', 'claim', 'conversion', 'heard', 'count'])
  })

  it('keeps retention in its own table and enforces an independent 2000-event daily cap', () => {
    for (let index = 0; index < 2000; index += 1) expect(ledger.record(activeDay, '2026-12-21')).toBe('ok')
    expect(ledger.record(activeDay, '2026-12-21')).toBe('retention_daily_cap')
    expect(ledger.record(base, '2026-12-21')).toBe('ok')
    expect(ledger.reportRetention('2026-12-21', '2026-12-21')).toEqual([{ day: '2026-12-21', cohortWeek: '2026-12-14', activeDay: 7, count: 2000 }])
  })

  it('prunes retention rows on write using the same 365-day cutoff', () => {
    ledger.record({ ...activeDay, day: 0, cohortWeek: '2024-12-16' }, '2025-12-19')
    ledger.record({ ...activeDay, day: 0, cohortWeek: '2024-12-16' }, '2025-12-20')
    ledger.record(activeDay, '2026-12-20')

    expect(ledger.reportRetention('2000-01-01', '2100-01-01').map((row) => row.day)).toEqual(['2025-12-20', '2026-12-20'])
  })

  it('creates only the minimal retention table columns', () => {
    expect(db.query<{ name: string }, []>('PRAGMA table_info(retention_daily)').all().map((column) => column.name))
      .toEqual(['day', 'cohort_week', 'active_day', 'count'])
  })
})

describe('report', () => {
  it('returns only the requested days, ends included', () => {
    for (const day of ['2026-12-01', '2026-12-02', '2026-12-03', '2026-12-04']) ledger.record(base, day)

    expect(ledger.report('2026-12-02', '2026-12-03').map((row) => row.day)).toEqual(['2026-12-02', '2026-12-03'])
  })

  it('returns retention sums for only the requested receipt days', () => {
    ledger.record({ ...activeDay, day: 0, cohortWeek: '2026-12-14' }, '2026-12-14')
    ledger.record(activeDay, '2026-12-21')

    expect(ledger.reportRetention('2026-12-21', '2026-12-21')).toEqual([{ day: '2026-12-21', cohortWeek: '2026-12-14', activeDay: 7, count: 1 }])
  })
})
