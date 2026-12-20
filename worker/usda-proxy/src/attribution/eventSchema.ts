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

export type AttributionEvent = z.infer<typeof attributionEventSchema>

/** Parses the raw request text, so callers never hold an unparsed value. */
export function parseAttributionEvent(text: string): AttributionEvent | null {
  try {
    const parsed = attributionEventSchema.safeParse(JSON.parse(text))

    return parsed.success ? parsed.data : null
  } catch {
    return null
  }
}
