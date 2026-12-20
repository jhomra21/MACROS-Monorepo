// Reads the daily attribution totals from the deployed worker and prints three small tables.
// Usage: ATTRIBUTION_REPORT_TOKEN=... bun scripts/attributionReport.ts --url https://<worker host> --from 2026-12-01 --to 2026-12-31 [--spend 155.00]
// The worker host can also come from ATTRIBUTION_WORKER_URL.
// The token comes from the environment only and is never printed.
import { z } from 'zod'
import { costPerPayer, summarizeRows, type ReportSummary } from '../src/attribution/ledgerLogic'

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

const responseSchema = z.object({ rows: z.array(rowSchema) })

function flag(name: string): string | null {
  const index = process.argv.indexOf(`--${name}`)

  return index === -1 ? null : (process.argv[index + 1] ?? null)
}

function table(title: string, rows: ReportSummary['byAds']): string {
  const lines = Object.entries(rows).map(([key, tally]) => `  ${key.padEnd(16)} trials ${String(tally.trials).padStart(5)}   paid ${String(tally.paid).padStart(5)}`)

  return [title, ...(lines.length > 0 ? lines : ['  (none)'])].join('\n')
}

const token = process.env.ATTRIBUTION_REPORT_TOKEN

const from = flag('from')

const to = flag('to')

const base = flag('url') ?? process.env.ATTRIBUTION_WORKER_URL

if (token == null || token.length === 0 || from == null || to == null || base == null) {
  console.error('Set ATTRIBUTION_REPORT_TOKEN and pass --url <worker host> (or set ATTRIBUTION_WORKER_URL) --from YYYY-MM-DD --to YYYY-MM-DD (optional: --spend 155.00).')
  process.exit(2)
}

const spend = flag('spend') == null ? null : Number(flag('spend'))

const response = await fetch(`${base}/v1/attribution/report?from=${from}&to=${to}`, { headers: { Authorization: `Bearer ${token}` } })

if (!response.ok) {
  console.error(`Report request failed with status ${response.status}.`)
  process.exit(1)
}

const { rows } = responseSchema.parse(await response.json())

const summary = summarizeRows(rows)

console.log(`Attribution totals ${from} to ${to}\n`)

console.log(table('By Apple Ads answer', summary.byAds))

console.log(`\n${table('By "How did you hear" answer', summary.byHeard)}`)

console.log(`\n${table('Apple Ads by keyword ID (match keyword text in the Apple Ads dashboard)', summary.byKeyword)}`)

if (spend != null && Number.isFinite(spend)) {
  const cost = costPerPayer(rows, spend)
  const money = (value: number | null) => (value == null ? 'n/a' : `$${value.toFixed(2)}`)

  console.log(`\nSpend ${money(spend)}`)
  console.log(`  per trial (Apple Ads click)           ${money(cost.perTrialClick)}`)
  console.log(`  per paying user (Apple Ads click)     ${money(cost.perPayerClick)}`)
  console.log(`  per paying user (clicks and views)    ${money(cost.perPayerWithViews)}`)
  console.log('  Yearly plans pay 7 days after the trial starts: use windows of 30 days or more.')
}
