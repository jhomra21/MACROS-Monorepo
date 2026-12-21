// Reads the daily attribution totals from the deployed worker and prints three small tables.
// Usage: bun scripts/attributionReport.ts --from 2026-12-01 --to 2026-12-31 [--spend 155.00] [--url https://<worker host>]
// The worker host defaults to production; --url or ATTRIBUTION_WORKER_URL overrides it.
// The token comes from ATTRIBUTION_REPORT_TOKEN, else ~/.macros/attribution-report-token.txt, and is never printed.
import { existsSync, readFileSync } from 'node:fs'
import { homedir } from 'node:os'
import { join } from 'node:path'
import { z } from 'zod'
import { costPerPayer, summarizeRetentionRows, summarizeRows, type ReportSummary } from '../src/attribution/ledgerLogic'

const PRODUCTION_WORKER_URL = 'https://cal-macro-tracker-usda-proxy.jhonra121.workers.dev'

const TOKEN_FILE = join(homedir(), '.macros', 'attribution-report-token.txt')

const rowSchema = z.object({
  day: z.string(),
  event: z.enum(['trial_started', 'paid']),
  product: z.enum(['macros.pro.yearly', 'macros.pro.monthly', 'macros.pro.lifetime']),
  ads: z.enum(['apple_ads', 'none', 'unknown']),
  campaignId: z.number().nullable(),
  adGroupId: z.number().nullable(),
  keywordId: z.number().nullable(),
  claim: z.enum(['click', 'impression']).nullable(),
  conversion: z.enum(['download', 'redownload', 'preorder']).nullable(),
  heard: z.enum(['tiktok', 'instagram', 'youtube', 'app_store', 'friend', 'other']).nullable(),
  count: z.number(),
})

const retentionRowSchema = z.strictObject({
  day: z.string(),
  cohortWeek: z.string(),
  activeDay: z.union([z.literal(0), z.literal(1), z.literal(7), z.literal(30)]),
  count: z.number(),
})

// A worker deployed before retention counts has no `retention` field.
const fullResponseSchema = z.object({ rows: z.array(rowSchema), retention: z.array(retentionRowSchema).default([]) })

function flag(name: string): string | null {
  const index = process.argv.indexOf(`--${name}`)

  return index === -1 ? null : (process.argv[index + 1] ?? null)
}

function table(title: string, rows: ReportSummary['byAds']): string {
  const lines = Object.entries(rows).map(([key, tally]) => `  ${key.padEnd(16)} trials ${String(tally.trials).padStart(5)}   paid ${String(tally.paid).padStart(5)}`)

  return [title, ...(lines.length > 0 ? lines : ['  (none)'])].join('\n')
}

function readToken(): string | null {
  const fromEnv = process.env.ATTRIBUTION_REPORT_TOKEN?.trim()

  if (fromEnv != null && fromEnv.length > 0) return fromEnv

  return existsSync(TOKEN_FILE) ? readFileSync(TOKEN_FILE, 'utf8').trim() : null
}

const token = readToken()

const from = flag('from')

const to = flag('to')

const base = flag('url') ?? process.env.ATTRIBUTION_WORKER_URL ?? PRODUCTION_WORKER_URL

if (token == null || token.length === 0 || from == null || to == null) {
  console.error(`Pass --from YYYY-MM-DD --to YYYY-MM-DD (optional: --spend 155.00, --url <worker host>). The token comes from ATTRIBUTION_REPORT_TOKEN or ${TOKEN_FILE}.`)
  process.exit(2)
}

const spend = flag('spend') == null ? null : Number(flag('spend'))

const response = await fetch(`${base}/v1/attribution/report?from=${from}&to=${to}`, { headers: { Authorization: `Bearer ${token}` } })

if (!response.ok) {
  console.error(`Report request failed with status ${response.status}.`)
  process.exit(1)
}

const parsed = fullResponseSchema.parse(await response.json())

const { rows, retention } = parsed

const summary = summarizeRows(rows)

console.log(`Attribution totals ${from} to ${to}\n`)

console.log(table('By Apple Ads answer', summary.byAds))

console.log(`\n${table('By "How did you hear" answer', summary.byHeard)}`)

console.log(`\n${table('Apple Ads by keyword ID (match keyword text in the Apple Ads dashboard)', summary.byKeyword)}`)

const retentionRows = summarizeRetentionRows(retention)

const retentionTable = [
  'Retention by install week',
  '  Week        D0     D1     D7    D30   Share of D0 (D1 / D7 / D30)',
  ...retentionRows.map((row) => {
    const percent = (value: number | null) => value == null ? 'n/a' : `${(value * 100).toFixed(1)}%`

    return `  ${row.cohortWeek}  ${String(row.d0).padStart(5)}  ${String(row.d1).padStart(5)}  ${String(row.d7).padStart(5)}  ${String(row.d30).padStart(5)}   ${percent(row.d1Share)} / ${percent(row.d7Share)} / ${percent(row.d30Share)}`
  }),
  '  Note: young cohorts have no D1, D7 or D30 yet; missing observations are not zero retention.',
]

console.log(`\n${retentionTable.join('\n')}`)

if (spend != null && Number.isFinite(spend)) {
  const cost = costPerPayer(rows, spend)
  const money = (value: number | null) => (value == null ? 'n/a' : `$${value.toFixed(2)}`)

  console.log(`\nSpend ${money(spend)}`)
  console.log(`  per trial (Apple Ads click)           ${money(cost.perTrialClick)}`)
  console.log(`  per paying user (Apple Ads click)     ${money(cost.perPayerClick)}`)
  console.log(`  per paying user (clicks and views)    ${money(cost.perPayerWithViews)}`)
  console.log('  Yearly plans pay 7 days after the trial starts: use windows of 30 days or more.')
}
