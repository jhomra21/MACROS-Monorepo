import { afterEach, beforeAll, describe, expect, it, mock, spyOn } from 'bun:test'
import { z } from 'zod'

// Route-level checks with a stubbed model reply: the worker, matcher, portion data and restaurant tables all run for real; only Gemini is faked.
type App = (typeof import('../src/index'))['default']

let app: App

beforeAll(async () => {
  mock.module('cloudflare:workers', () => ({ DurableObject: class {}, WorkerEntrypoint: class {} }))
  app = (await import('../src/index')).default
})

// SAFETY: The meal-photo route only calls idFromName and get().canScan/recordSuccess on its counter; the USDA budget is never reached.
const dailyCounter = { idFromName: () => 'id', get: () => ({ canScan: async () => true, recordSuccess: async () => undefined }) } as never

// SAFETY: Meal photo requests never acquire the USDA budget.
const unusedBudget = {} as never

const env: Env = {
  PACKAGED_SEARCH_LIMITER: { limit: async () => ({ success: true }) },
  BARCODE_LIMITER: { limit: async () => ({ success: true }) },
  USDA_SEARCH_LIMITER: { limit: async () => ({ success: true }) },
  MEAL_PHOTO_LIMITER: { limit: async () => ({ success: true }) },
  FOOD_IMAGE_LIMITER: { limit: async () => ({ success: true }) },
  ATTRIBUTION_LIMITER: { limit: async () => ({ success: true }) },
  ATTRIBUTION_REPORT_TOKEN: 'test',
  // SAFETY: These requests never reach the attribution ledger.
  ATTRIBUTION_LEDGER: {} as never,
  // SAFETY: Meal photo requests never touch the image bucket.
  FOOD_IMAGES: {} as never,
  MEAL_PHOTO_FEEDBACK: { writeDataPoint: () => undefined },
  USDA_BUDGET_PER_MINUTE: '14',
  USDA_BUDGET_TIMEOUT_MS: '500',
  REQUEST_DEADLINE_MS: '8000',
  USDA_API_KEY: 'test',
  OPEN_FOOD_FACTS_USER_AGENT: 'test',
  GEMINI_API_KEY: 'test',
  GEMINI_BASE_URL: 'https://generativelanguage.googleapis.com',
  USDA_BUDGET: unusedBudget,
  MEAL_PHOTO_DAILY: dailyCounter,
}

const fetchSpies: Array<{ mockRestore: () => void }> = []

afterEach(() => {
  for (const spy of fetchSpies.splice(0)) spy.mockRestore()
})

interface ModelFood {
  name: string
  genericName: string | null
  grams: number | null
  lowGrams: null
  highGrams: null
  preparation: string | null
  hiddenFatLikely: boolean
  volumeMl: number | null
  foodKey: null
  count?: number
  unit?: string
  restaurant?: string
  menuItem?: string
  calories?: number
}

function food(name: string, genericName: string | null, extra: Partial<ModelFood> = {}): ModelFood {
  return { name, genericName, grams: 100, lowGrams: null, highGrams: null, preparation: null, hiddenFatLikely: false, volumeMl: null, foodKey: null, ...extra }
}

const genericMatch = z.object({
  description: z.string(),
  per100g: z.object({ calories: z.number() }),
  portions: z.array(z.object({ label: z.string(), grams: z.number() })).optional(),
  portionUnitMatched: z.boolean().optional(),
})

const chainEntry = z.object({
  name: z.string(),
  servingDescription: z.string(),
  gramsPerServing: z.number().optional(),
  nutrition: z.object({ calories: z.number() }),
})

const responseSchema = z.object({
  foods: z.array(z.object({
    name: z.string(),
    grams: z.number().nullable(),
    count: z.number().nullable().optional(),
    match: genericMatch.nullable(),
    chain: chainEntry.optional(),
    alternates: z.array(genericMatch).optional(),
  })),
})

async function scan(foods: ModelFood[]) {
  const upstream = JSON.stringify({ candidates: [{ content: { parts: [{ text: JSON.stringify({ status: 'ok', foods, product: null }) }] } }] })

  fetchSpies.push(spyOn(globalThis, 'fetch').mockResolvedValue(new Response(upstream, { headers: { 'content-type': 'application/json' } })))

  const response = await app.request('https://worker.test/v1/meal-photo/estimate', {
    method: 'POST',
    headers: { 'Content-Type': 'image/jpeg', 'X-MACROS-Install-ID': '00000000-0000-4000-8000-000000000001' },
    body: new Uint8Array([0xff, 0xd8, 0xff]),
  }, env)

  const raw = await response.text()

  expect(response.status).toBe(200)

  return { foods: responseSchema.parse(JSON.parse(raw)).foods, raw }
}

describe('Fix 1: prepared, not frozen', () => {
  it('matches cooked pancakes to the plain row', async () => {
    const { foods } = await scan([food('Pancakes', 'Pancakes, plain', { grams: 120, preparation: 'cooked' })])

    expect(foods[0]?.match?.description).toBe('Pancakes, plain')
    expect(foods[0]?.match?.per100g.calories).toBe(282)
  })
})

describe('Fix 2: household portions', () => {
  it('returns the portion for the unit the model named, with the visible count', async () => {
    const { foods } = await scan([food('Pancakes', 'Pancakes, plain', { grams: 120, preparation: 'cooked', count: 3, unit: 'pancakes' })])

    expect(foods[0]?.count).toBe(3)
    expect(foods[0]?.match?.portions?.[0]).toEqual({ label: '1 medium pancake', grams: 50 })
    expect(foods[0]?.match?.portionUnitMatched).toBe(true)
    expect(foods[0]?.match?.portions?.length).toBeLessThanOrEqual(3)
  })

  it('derives a tablespoon from the fluid-ounce weight in the table', async () => {
    const { foods } = await scan([food('Creamer', 'Coffee creamer, liquid, flavored', { grams: 15, count: 1, unit: 'tbsp' })])

    expect(foods[0]?.match?.portions?.[0]).toEqual({ label: '1 tablespoon', grams: 15 })
    expect(foods[0]?.match?.portionUnitMatched).toBe(true)
  })

  it('does not claim a unit match when the model gave no unit or the table has no such portion', async () => {
    const { foods } = await scan([
      food('Latte', 'Coffee, Latte', { grams: null, volumeMl: 350 }),
      food('Pancakes', 'Pancakes, plain', { count: 3, unit: 'bowl' }),
    ])

    expect(foods[0]?.match?.portionUnitMatched).not.toBe(true)
    expect(foods[1]?.match?.portionUnitMatched).not.toBe(true)
  })

  it('keeps accepting old model output without count or unit, and bounds a silly count', async () => {
    const { foods } = await scan([food('Rice', 'Rice, white, cooked'), food('Toast', 'Bread, white, toasted', { count: 4000, unit: 'slice' })])

    expect(foods[0]?.count ?? null).toBeNull()
    expect(foods[1]?.count).toBe(100)
  })
})

describe('Fix 3: chain items', () => {
  const component = (name: string, genericName: string, extra: Partial<ModelFood> = {}) =>
    food(name, genericName, { restaurant: 'Chick-fil-A', menuItem: 'Egg White Grill', ...extra })

  it('collapses a chain item to one official entry and keeps the components as alternates', async () => {
    const { foods, raw } = await scan([
      component('English muffin', 'Muffin, English, toasted', { preparation: 'toasted' }),
      component('Egg white', 'Egg white, cooked'),
      component('Cheese slice', 'Cheese, American'),
      component('Grilled chicken', 'Chicken breast, grilled', { preparation: 'grilled' }),
    ])

    expect(foods).toHaveLength(1)
    expect(foods[0]?.chain?.name).toBe('Chick-fil-A Egg White Grill')
    expect(foods[0]?.chain?.nutrition.calories).toBe(300)
    expect(foods[0]?.chain?.servingDescription).toBe('1 serving (172 g)')
    expect(foods[0]?.chain?.gramsPerServing).toBe(172)
    expect(foods[0]?.alternates?.length).toBeGreaterThanOrEqual(3)
    expect(raw).not.toContain('menuItem')
    expect(raw).not.toContain('genericName')
  })

  it('returns a Starbucks drink as one serving with no gram claim', async () => {
    const { foods } = await scan([food('Latte', 'Coffee, Latte', { grams: null, volumeMl: 350, restaurant: 'Starbucks', menuItem: 'Caffè Latte' })])

    expect(foods[0]?.chain?.name).toBe('Starbucks Caffè Latte')
    expect(foods[0]?.chain?.nutrition.calories).toBe(190)
    expect(foods[0]?.chain?.servingDescription).toBe('Grande 16 fl oz')
    expect(foods[0]?.chain?.gramsPerServing).toBeUndefined()
    expect(foods[0]?.grams).toBeNull()
    expect(foods[0]?.alternates?.[0]?.description).toBe('Coffee, Latte')
  })

  it('ignores a chain that is not bundled, an item that is not on the menu, and an ambiguous item', async () => {
    const { foods } = await scan([
      food('Latte', 'Coffee, Latte', { grams: null, volumeMl: 350, restaurant: "Joe's Diner", menuItem: 'Caffè Latte' }),
      food('Waffle', 'Waffle, plain', { restaurant: 'Chick-fil-A', menuItem: 'Quantum Waffle Deluxe' }),
      food('Chicken', 'Chicken breast, grilled', { restaurant: 'Chick-fil-A', menuItem: 'Grilled Chicken' }),
      food('Latte', 'Coffee, Latte', { grams: null, volumeMl: 350, restaurant: 'Chick-fil-A', menuItem: 'Caffè Latte' }),
    ])

    expect(foods).toHaveLength(4)
    expect(foods.every((entry) => entry.chain == null)).toBe(true)
    expect(foods[0]?.match?.description).toBe('Coffee, Latte')
  })

  it('never lets the model supply nutrients', async () => {
    const { foods } = await scan([food('Latte', 'Coffee, Latte', { restaurant: 'Starbucks', menuItem: 'Caffè Latte', calories: 9999 })])

    expect(foods[0]?.chain?.nutrition.calories).toBe(190)
  })
})
