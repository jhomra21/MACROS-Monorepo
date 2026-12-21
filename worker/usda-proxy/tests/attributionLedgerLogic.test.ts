import { describe, expect, it } from 'bun:test'
import {
  costPerPayer,
  DAILY_CAP,
  isWithinRetention,
  parseReportRange,
  retentionCutoffDay,
  summarizeRetentionRows,
  summarizeRows,
  utcDay,
  type AttributionRow,
} from '../src/attribution/ledgerLogic'

// Failure modes (written before the code), pure helpers only. Route, schema and SQL cases are in attribution.test.ts and attributionLedger.test.ts.
// 5. The daily cap is off by one, or the day rolls over at the wrong moment (UTC midnight, not local time).
// 7. Rows older than 365 days survive a write, or rows exactly on the boundary are deleted early.
// 9. The report range accepts bad dates, a reversed range, or more than 366 days.
// 12. Cost per payer divides by zero, or counts view-through payers in the click figure.
// 14. Retention totals mix cohorts or days, calculate a share against the wrong D0 denominator, or divide by zero.
// 15. A young cohort's missing later-day count is misrepresented as a measured zero.

function row(partial: Partial<AttributionRow>): AttributionRow {
  return {
    day: '2026-12-01', event: 'paid', product: 'macros.pro.yearly', ads: 'none',
    campaignId: null, adGroupId: null, keywordId: null, claim: null, conversion: null, heard: null, count: 1,
    ...partial,
  }
}

describe('utcDay', () => {
  it('uses the UTC date, not the local one', () => {
    expect(utcDay(new Date('2026-12-31T23:59:59.999Z'))).toBe('2026-12-31')
    expect(utcDay(new Date('2027-01-01T00:00:00.000Z'))).toBe('2027-01-01')
  })
})

describe('daily cap', () => {
  it('is 500', () => {
    expect(DAILY_CAP).toBe(500)
  })
})

describe('retention', () => {
  it('keeps exactly 365 days and drops the day before', () => {
    expect(retentionCutoffDay('2026-12-20')).toBe('2025-12-20')
    expect(isWithinRetention('2025-12-20', '2026-12-20')).toBe(true)
    expect(isWithinRetention('2025-12-19', '2026-12-20')).toBe(false)
  })

  it('handles a leap year boundary', () => {
    expect(retentionCutoffDay('2028-12-31')).toBe('2028-01-01')
  })
})

describe('report range', () => {
  it('accepts a valid range, inclusive of both ends', () => {
    expect(parseReportRange('2026-12-01', '2026-12-31')).toEqual({ from: '2026-12-01', to: '2026-12-31' })
    expect(parseReportRange('2026-12-01', '2026-12-01')).toEqual({ from: '2026-12-01', to: '2026-12-01' })
  })

  it('rejects missing, malformed, impossible, reversed and oversized ranges', () => {
    expect(parseReportRange(null, '2026-12-31')).toBeNull()
    expect(parseReportRange('2026-12-01', null)).toBeNull()
    expect(parseReportRange('2026-1-1', '2026-12-31')).toBeNull()
    expect(parseReportRange('2026-02-30', '2026-03-01')).toBeNull()
    expect(parseReportRange('2026-12-31', '2026-12-01')).toBeNull()
    expect(parseReportRange('2025-01-01', '2026-01-02')).toBeNull()
  })

  it('allows 366 days and no more', () => {
    expect(parseReportRange('2026-01-01', '2027-01-01')).not.toBeNull()
    expect(parseReportRange('2026-01-01', '2027-01-02')).toBeNull()
  })
})

describe('summary', () => {
  const rows = [
    row({ event: 'trial_started', ads: 'apple_ads', campaignId: 5, adGroupId: 6, keywordId: 7, claim: 'click', conversion: 'download', heard: 'tiktok', count: 4 }),
    row({ event: 'paid', ads: 'apple_ads', campaignId: 5, adGroupId: 6, keywordId: 7, claim: 'click', conversion: 'download', heard: 'tiktok', count: 2 }),
    row({ event: 'paid', ads: 'apple_ads', campaignId: 5, adGroupId: 6, keywordId: null, claim: 'impression', conversion: 'download', count: 1 }),
    row({ event: 'trial_started', ads: 'none', heard: 'friend', count: 3 }),
    row({ event: 'paid', ads: 'unknown', count: 5 }),
  ]

  it('splits trials and payers by Apple Ads answer, heard answer and keyword', () => {
    const summary = summarizeRows(rows)

    expect(summary.byAds).toEqual({ apple_ads: { trials: 4, paid: 3 }, none: { trials: 3, paid: 0 }, unknown: { trials: 0, paid: 5 } })
    expect(summary.byHeard).toEqual({ tiktok: { trials: 4, paid: 2 }, friend: { trials: 3, paid: 0 }, none_given: { trials: 0, paid: 6 } })
    expect(summary.byKeyword).toEqual({ '7': { trials: 4, paid: 2 }, none_given: { trials: 0, paid: 1 } })
  })
})

describe('retention summary', () => {
  it('groups by install week and computes each day share against that cohort D0', () => {
    expect(summarizeRetentionRows([
      { day: '2026-12-14', cohortWeek: '2026-12-14', activeDay: 0, count: 20 },
      { day: '2026-12-15', cohortWeek: '2026-12-14', activeDay: 1, count: 10 },
      { day: '2026-12-21', cohortWeek: '2026-12-14', activeDay: 7, count: 5 },
      { day: '2026-12-21', cohortWeek: '2026-12-21', activeDay: 0, count: 4 },
      { day: '2026-12-21', cohortWeek: '2026-12-21', activeDay: 1, count: 3 },
    ])).toEqual([
      { cohortWeek: '2026-12-14', d0: 20, d1: 10, d7: 5, d30: 0, d1Share: 0.5, d7Share: 0.25, d30Share: 0 },
      { cohortWeek: '2026-12-21', d0: 4, d1: 3, d7: 0, d30: 0, d1Share: 0.75, d7Share: 0, d30Share: 0 },
    ])
  })

  it('calculates shares when D0 exists and handles a zero denominator', () => {
    expect(summarizeRetentionRows([
      { day: '2026-12-14', cohortWeek: '2026-12-14', activeDay: 0, count: 20 },
      { day: '2026-12-15', cohortWeek: '2026-12-14', activeDay: 1, count: 10 },
      { day: '2026-12-21', cohortWeek: '2026-12-14', activeDay: 7, count: 5 },
      { day: '2026-12-14', cohortWeek: '2026-12-07', activeDay: 0, count: 0 },
    ])).toMatchObject([
      { cohortWeek: '2026-12-07', d1Share: null, d7Share: null, d30Share: null },
      { cohortWeek: '2026-12-14', d1Share: 0.5, d7Share: 0.25, d30Share: 0 },
    ])
  })
})

describe('cost per payer', () => {
  const rows = [
    row({ event: 'trial_started', ads: 'apple_ads', campaignId: 5, claim: 'click', count: 10 }),
    row({ event: 'paid', ads: 'apple_ads', campaignId: 5, claim: 'click', count: 4 }),
    row({ event: 'paid', ads: 'apple_ads', campaignId: 5, claim: 'impression', count: 1 }),
    row({ event: 'paid', ads: 'none', count: 9 }),
  ]

  it('divides spend by Apple Ads click payers, and also reports the view-through figure', () => {
    expect(costPerPayer(rows, 40)).toEqual({ perTrialClick: 4, perPayerClick: 10, perPayerWithViews: 8 })
  })

  it('returns null instead of dividing by zero', () => {
    expect(costPerPayer([], 40)).toEqual({ perTrialClick: null, perPayerClick: null, perPayerWithViews: null })
  })
})
