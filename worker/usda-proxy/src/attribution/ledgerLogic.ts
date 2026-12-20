import type { AttributionEvent } from './eventSchema'

export const DAILY_CAP = 500

export const RETENTION_DAYS = 365

export const MAX_REPORT_DAYS = 366

const DAY_MS = 86_400_000

export interface AttributionRow {
  day: string
  event: AttributionEvent['event']
  product: AttributionEvent['product']
  ads: AttributionEvent['ads']
  campaignId: number | null
  adGroupId: number | null
  keywordId: number | null
  claim: AttributionEvent['claim']
  conversion: AttributionEvent['conversion']
  heard: AttributionEvent['heard']
  count: number
}

export function utcDay(date: Date): string {
  return date.toISOString().slice(0, 10)
}

/** The oldest day that is still kept; anything before it is deleted on the next write. */
export function retentionCutoffDay(today: string): string {
  return utcDay(new Date(Date.parse(`${today}T00:00:00Z`) - RETENTION_DAYS * DAY_MS))
}

export function isWithinRetention(day: string, today: string): boolean {
  return day >= retentionCutoffDay(today)
}

function parseDay(value: string | null | undefined): number | null {
  if (value == null || !/^\d{4}-\d{2}-\d{2}$/.test(value)) return null
  const time = Date.parse(`${value}T00:00:00Z`)

  return Number.isNaN(time) || utcDay(new Date(time)) !== value ? null : time
}

export function parseReportRange(from: string | null | undefined, to: string | null | undefined): { from: string; to: string } | null {
  const start = parseDay(from)
  const end = parseDay(to)

  if (start == null || end == null || from == null || to == null || end < start) return null

  return (end - start) / DAY_MS + 1 > MAX_REPORT_DAYS ? null : { from, to }
}

interface Tally {
  trials: number
  paid: number
}

export interface ReportSummary {
  byAds: Record<string, Tally>
  byHeard: Record<string, Tally>
  byKeyword: Record<string, Tally>
}

function add(table: Record<string, Tally>, key: string, row: AttributionRow): void {
  const tally = table[key] ?? { trials: 0, paid: 0 }

  if (row.event === 'trial_started') tally.trials += row.count
  else tally.paid += row.count

  table[key] = tally
}

export function summarizeRows(rows: AttributionRow[]): ReportSummary {
  const summary: ReportSummary = { byAds: {}, byHeard: {}, byKeyword: {} }

  for (const row of rows) {
    add(summary.byAds, row.ads, row)
    add(summary.byHeard, row.heard ?? 'none_given', row)

    if (row.ads === 'apple_ads') add(summary.byKeyword, row.keywordId == null ? 'none_given' : String(row.keywordId), row)
  }

  return summary
}

export interface CostPerPayer {
  perTrialClick: number | null
  perPayerClick: number | null
  perPayerWithViews: number | null
}

function divide(spend: number, count: number): number | null {
  return count > 0 ? spend / count : null
}

export function costPerPayer(rows: AttributionRow[], spend: number): CostPerPayer {
  let trialsClick = 0
  let paidClick = 0
  let paidAny = 0

  for (const row of rows) {
    if (row.ads !== 'apple_ads') continue

    if (row.event === 'paid') paidAny += row.count

    if (row.claim !== 'click') continue

    if (row.event === 'trial_started') trialsClick += row.count
    else paidClick += row.count
  }

  return { perTrialClick: divide(spend, trialsClick), perPayerClick: divide(spend, paidClick), perPayerWithViews: divide(spend, paidAny) }
}
