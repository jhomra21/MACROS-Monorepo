import { z } from 'zod'

export const PRODUCT_IDS = ['macros.pro.yearly', 'macros.pro.monthly', 'macros.pro.lifetime'] as const

export const HEARD_ANSWERS = ['tiktok', 'instagram', 'youtube', 'app_store', 'friend', 'other'] as const

/** Apple returns this campaign ID in developer mode, so it can never be a real campaign. */
export const APPLE_TEST_CAMPAIGN_ID = 1_234_567_890

// The app omits fields it does not have, so a missing key means null.
const absentIsNull = <Schema extends z.ZodType>(schema: Schema) => schema.nullish().transform((value) => value ?? null)

const adID = absentIsNull(z.number().int().positive())

export const attributionEventSchema = z.strictObject({
  v: z.literal(1),
  event: z.enum(['trial_started', 'paid']),
  product: z.enum(PRODUCT_IDS),
  ads: z.enum(['apple_ads', 'none', 'unknown']),
  campaignId: adID,
  adGroupId: adID,
  keywordId: adID,
  claim: absentIsNull(z.enum(['click', 'impression'])),
  conversion: absentIsNull(z.enum(['download', 'redownload', 'preorder'])),
  heard: absentIsNull(z.enum(HEARD_ANSWERS)),
}).superRefine((event, context) => {
  if (event.ads === 'apple_ads') {
    if (event.campaignId == null) context.addIssue({ code: 'custom', message: 'campaignId is required for apple_ads', path: ['campaignId'] })

    if (event.campaignId === APPLE_TEST_CAMPAIGN_ID) context.addIssue({ code: 'custom', message: 'test campaign', path: ['campaignId'] })

    return
  }

  for (const key of ['campaignId', 'adGroupId', 'keywordId', 'claim', 'conversion'] as const) {
    if (event[key] != null) context.addIssue({ code: 'custom', message: `${key} must be null unless ads is apple_ads`, path: [key] })
  }
})

const DAY_MS = 86_400_000

function parseUtcDay(value: string): number | null {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(value)) return null
  const time = Date.parse(`${value}T00:00:00Z`)

  return Number.isFinite(time) && new Date(time).toISOString().slice(0, 10) === value ? time : null
}

export const activeDayEventSchema = z.strictObject({
  v: z.literal(1),
  event: z.literal('active_day'),
  day: z.union([z.literal(0), z.literal(1), z.literal(7), z.literal(30)]),
  cohortWeek: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
}).superRefine((event, context) => {
  const cohortTime = parseUtcDay(event.cohortWeek)

  if (cohortTime == null) {
    context.addIssue({ code: 'custom', message: 'cohortWeek must be a real date', path: ['cohortWeek'] })

    return
  }

  if (new Date(cohortTime).getUTCDay() !== 1) context.addIssue({ code: 'custom', message: 'cohortWeek must be a Monday', path: ['cohortWeek'] })
})

export type PurchaseAttributionEvent = z.infer<typeof attributionEventSchema>

export type ActiveDayEvent = z.infer<typeof activeDayEventSchema>

export type AttributionEvent = PurchaseAttributionEvent | ActiveDayEvent

export function isPlausibleActiveDay(event: ActiveDayEvent, receiptDay: string): boolean {
  const cohortTime = parseUtcDay(event.cohortWeek)
  const receiptTime = parseUtcDay(receiptDay)

  if (cohortTime == null || receiptTime == null || cohortTime > receiptTime || receiptTime - cohortTime > 400 * DAY_MS) return false

  const eventTime = cohortTime + event.day * DAY_MS

  return receiptTime >= eventTime - 6 * DAY_MS && receiptTime <= eventTime + 37 * DAY_MS
}

/** Parses the raw request text, so callers never hold an unparsed value. */
export function parseAttributionEvent(text: string, receiptDay = new Date().toISOString().slice(0, 10)): AttributionEvent | null {
  try {
    const body: unknown = JSON.parse(text)
    const parsed = z.union([attributionEventSchema, activeDayEventSchema]).safeParse(body)

    if (parsed.success && parsed.data.event === 'active_day' && !isPlausibleActiveDay(parsed.data, receiptDay)) return null

    return parsed.success ? parsed.data : null
  } catch {
    return null
  }
}
