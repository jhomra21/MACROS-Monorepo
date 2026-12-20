import { DurableObject } from 'cloudflare:workers'
import type { AttributionEvent } from './eventSchema'
import { DAILY_CAP, retentionCutoffDay, type AttributionRow } from './ledgerLogic'

type StoredRow = {
  day: string
  event: AttributionRow['event']
  product: AttributionRow['product']
  ads: AttributionRow['ads']
  campaign_id: number
  ad_group_id: number
  keyword_id: number
  claim: NonNullable<AttributionRow['claim']> | ''
  conversion: NonNullable<AttributionRow['conversion']> | ''
  heard: NonNullable<AttributionRow['heard']> | ''
  count: number
}

const orNull = <Value extends string>(value: Value | ''): Value | null => (value === '' ? null : value)

const idOrNull = (value: number): number | null => (value === 0 ? null : value)

export const ATTRIBUTION_SCHEMA_SQL = `CREATE TABLE IF NOT EXISTS attribution_daily (
  day TEXT NOT NULL, event TEXT NOT NULL, product TEXT NOT NULL,
  ads TEXT NOT NULL, campaign_id INTEGER NOT NULL, ad_group_id INTEGER NOT NULL, keyword_id INTEGER NOT NULL,
  claim TEXT NOT NULL, conversion TEXT NOT NULL, heard TEXT NOT NULL,
  count INTEGER NOT NULL,
  PRIMARY KEY (day, event, product, ads, campaign_id, ad_group_id, keyword_id, claim, conversion, heard)
)`

/** Daily sums only: one row per distinct combination per day, no identifier of any kind. Missing values are 0 or '' so the primary key works. */
export class AttributionLedger extends DurableObject<Env> {
  constructor(ctx: DurableObjectState, env: Env) {
    super(ctx, env)
    this.ctx.storage.sql.exec(ATTRIBUTION_SCHEMA_SQL)
  }

  record(event: AttributionEvent, utcDay: string): 'ok' | 'daily_cap' {
    return this.ctx.storage.transactionSync(() => {
      const sql = this.ctx.storage.sql
      const total = sql.exec<{ total: number }>('SELECT COALESCE(SUM(count), 0) AS total FROM attribution_daily WHERE day = ?', utcDay).one().total

      if (total >= DAILY_CAP) return 'daily_cap'

      sql.exec(
        `INSERT INTO attribution_daily (day, event, product, ads, campaign_id, ad_group_id, keyword_id, claim, conversion, heard, count)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1)
         ON CONFLICT DO UPDATE SET count = count + 1`,
        utcDay, event.event, event.product, event.ads,
        event.campaignId ?? 0, event.adGroupId ?? 0, event.keywordId ?? 0,
        event.claim ?? '', event.conversion ?? '', event.heard ?? '',
      )
      // Pruned on write, so no timer or alarm is needed.
      sql.exec('DELETE FROM attribution_daily WHERE day < ?', retentionCutoffDay(utcDay))

      return 'ok'
    })
  }

  report(fromDay: string, toDay: string): AttributionRow[] {
    const rows = this.ctx.storage.sql.exec<StoredRow>(
      'SELECT * FROM attribution_daily WHERE day >= ? AND day <= ? ORDER BY day, event, product, ads, campaign_id, ad_group_id, keyword_id, claim, conversion, heard',
      fromDay,
      toDay,
    ).toArray()

    return rows.map((row) => ({
      day: row.day,
      event: row.event,
      product: row.product,
      ads: row.ads,
      campaignId: idOrNull(row.campaign_id),
      adGroupId: idOrNull(row.ad_group_id),
      keywordId: idOrNull(row.keyword_id),
      claim: orNull(row.claim),
      conversion: orNull(row.conversion),
      heard: orNull(row.heard),
      count: row.count,
    }))
  }
}
