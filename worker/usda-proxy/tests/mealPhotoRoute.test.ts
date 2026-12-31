import { afterEach, beforeAll, describe, expect, it, mock, spyOn } from 'bun:test'
import { readFile } from 'node:fs/promises'
import { z } from 'zod'
import { prompt } from '../src/mealPhoto/prompt'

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
  FOOD_SEARCH_BACKUP_LIMITER: { limit: async () => ({ success: true }) },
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
  hiddenFat?: unknown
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
  mealName: z.string().nullable(),
  foods: z.array(z.object({
    name: z.string(),
    grams: z.number().nullable(),
    hiddenFat: z.object({ kind: z.enum(['oil', 'butter', 'dressing']), teaspoons: z.number() }).nullable(),
    count: z.number().nullable().optional(),
    match: genericMatch.nullable(),
    chain: chainEntry.optional(),
    alternates: z.array(genericMatch).optional(),
  })),
})

async function scan(foods: ModelFood[], extra: Partial<{ mealName: unknown }> = {}) {
  const upstream = JSON.stringify({ candidates: [{ content: { parts: [{ text: JSON.stringify({ status: 'ok', foods, product: null, ...extra }) }] } }] })

  fetchSpies.push(spyOn(globalThis, 'fetch').mockResolvedValue(new Response(upstream, { headers: { 'content-type': 'application/json' } })))

  const response = await app.request('https://worker.test/v1/meal-photo/estimate', {
    method: 'POST',
    headers: { 'Content-Type': 'image/jpeg', 'X-MACROS-Install-ID': '00000000-0000-4000-8000-000000000001' },
    body: new Uint8Array([0xff, 0xd8, 0xff]),
  }, env)

  const raw = await response.text()

  expect(response.status).toBe(200)

  return { result: responseSchema.parse(JSON.parse(raw)), foods: responseSchema.parse(JSON.parse(raw)).foods, raw }
}

describe('meal name and hidden fat response fields', () => {
  it('returns a short meal name and a rounded fat estimate for a multi-food plate', async () => {
    const { result, foods } = await scan([
      food('Spaghetti', 'Pasta, spaghetti, cooked', { hiddenFat: { kind: 'oil', teaspoons: 1.24 } }),
      food('Meatballs', 'Beef, meatballs', { hiddenFat: null }),
      food('Tomato sauce', 'Tomato sauce', { hiddenFat: null }),
    ], { mealName: 'Spaghetti and meatballs' })

    expect(result.mealName).toBe('Spaghetti and meatballs')
    expect(foods[0]?.hiddenFat).toEqual({ kind: 'oil', teaspoons: 1 })
  })

  it('keeps old or malformed model additions valid and returns nulls', async () => {
    const { result, foods } = await scan([
      food('Rice', 'Rice, white, cooked', { hiddenFat: { kind: 'lard', teaspoons: 2 } }),
      food('Beans', 'Beans, cooked', { hiddenFat: { kind: 'oil', teaspoons: 0 } }),
    ], { mealName: 42 })

    expect(result.mealName).toBeNull()
    expect(foods.map((entry) => entry.hiddenFat)).toEqual([null, null])
  })

  it('clamps and rounds positive finite hidden-fat amounts to half teaspoons', async () => {
    const { foods } = await scan([
      food('Rice', 'Rice, white, cooked, no added fat', { hiddenFat: { kind: 'oil', teaspoons: 0.1 } }),
      food('Beans', 'Beans, cooked', { hiddenFat: { kind: 'butter', teaspoons: 2.26 } }),
      food('Potatoes', 'Potato, baked', { hiddenFat: { kind: 'oil', teaspoons: 9 } }),
    ])

    expect(foods.map((entry) => entry.hiddenFat)).toEqual([
      { kind: 'oil', teaspoons: 0.5 },
      { kind: 'butter', teaspoons: 2.5 },
      { kind: 'oil', teaspoons: 6 },
    ])
  })

  it('suppresses suggestions already represented by USDA fat wording or a visible fat food', async () => {
    const { foods } = await scan([
      food('Egg', 'Egg, whole, fried with oil', { hiddenFat: { kind: 'oil', teaspoons: 2 } }),
      food('Salad', 'Mozzarella cheese, tomato, and basil, with oil and vinegar dressing', { hiddenFat: { kind: 'dressing', teaspoons: 1 } }),
      food('Rice', 'Rice, white, cooked, no added fat', { hiddenFat: { kind: 'oil', teaspoons: 1 } }),
      food('Pasta', 'Pasta, spaghetti, cooked, no added fat', { hiddenFat: { kind: 'dressing', teaspoons: 1 } }),
      food('Olive oil', 'Oil, olive', { hiddenFat: null }),
      food('Ranch dressing', 'Salad dressing, ranch', { hiddenFat: null }),
    ])

    expect(foods[0]?.hiddenFat).toBeNull()
    expect(foods[2]?.hiddenFat).toBeNull()
    expect(foods[3]?.hiddenFat).toBeNull()
    expect(foods[4]?.hiddenFat).toBeNull()
  })

  it('suppresses hidden fat for chain items and only names multi-food ok plates', async () => {
    const { result, foods } = await scan([
      food('Chicken', 'Chicken breast, grilled', { restaurant: 'Chick-fil-A', menuItem: 'Grilled Chicken' }),
      food('Rice', 'Rice, white, cooked'),
    ], { mealName: 'Chicken and rice' })

    expect(result.mealName).toBe('Chicken and rice')
    expect(foods[0]?.chain).toBeUndefined()
    expect(foods[0]?.hiddenFat).toBeNull()
    const single = await scan([food('Rice', 'Rice, white, cooked')], { mealName: 'Rice' })

    expect(single.result.mealName).toBeNull()
  })

  it('keeps non-meal statuses from returning names or foods', async () => {
    for (const status of ['not_food', 'unclear', 'packaged'] as const) {
      const upstream = JSON.stringify({ candidates: [{ content: { parts: [{ text: JSON.stringify({ status, foods: [food('Rice', 'Rice, white, cooked')], product: null, mealName: 'Rice plate' }) }] } }] })
      fetchSpies.push(spyOn(globalThis, 'fetch').mockResolvedValue(new Response(upstream, { headers: { 'content-type': 'application/json' } })))

      const response = await app.request('https://worker.test/v1/meal-photo/estimate', {
        method: 'POST',
        headers: { 'Content-Type': 'image/jpeg', 'X-MACROS-Install-ID': '00000000-0000-4000-8000-000000000001' },
        body: new Uint8Array([0xff, 0xd8, 0xff]),
      }, env)

      const body = responseSchema.extend({ status: z.string() }).parse(await response.json())

      expect(body.status).toBe(status)
      expect(body.mealName).toBeNull()
      expect(body.foods).toEqual([])
    }
  })

  it('applies row-specific fat decisions to the actual matched FNDDS rows', async () => {
    const cases = [
      ['Rice, white, cooked, NS as to fat', 'oil', { kind: 'oil', teaspoons: 1 }],
      ['Rice, brown, cooked, NS as to fat', 'butter', { kind: 'butter', teaspoons: 1 }],
      ['Yellow rice, cooked, NS as to fat', 'oil', { kind: 'oil', teaspoons: 1 }],
      ['Bulgur, NS as to fat', 'butter', { kind: 'butter', teaspoons: 1 }],
      ['Quinoa, NS as to fat', 'oil', null],
      ['Egg, whole, fried, NS as to fat', 'butter', null],
      ['Potato, roasted, from fresh, peel eaten, NS as to fat', 'oil', null],
      ['Beef, steak, ribeye, NS as to fat eaten', 'oil', { kind: 'oil', teaspoons: 1 }],
      ['Milk, evaporated, NS as to fat content', 'butter', { kind: 'butter', teaspoons: 1 }],
      ['Egg, whole, fried no added fat', 'oil', { kind: 'oil', teaspoons: 1 }],
      ['Egg white omelet, scrambled, or fried, no added fat', 'oil', { kind: 'oil', teaspoons: 1 }],
      ['Roll with meat and/or shrimp, vegetables and rice paper, not fried', 'oil', { kind: 'oil', teaspoons: 1 }],
      ['Potato, french fries, from fresh, fried', 'oil', null],
      ['Potato tots, NFS', 'butter', null],
      ['Potato, home fries, NFS', 'oil', null],
      ['Potato, hash brown, NFS', 'oil', null],
      ['Fried onion rings', 'butter', null],
      ['Potato chips, plain', 'oil', null],
      ['Chicken nuggets, NFS', 'butter', null],
      ['Chicken patty, breaded', 'oil', null],
      ['Fish, catfish, baked or broiled, coated', 'butter', null],
      ['Vegetable tempura', 'butter', null],
      ['Chicken breast, sauteed, skin eaten', 'oil', null],
      ['Egg omelet or scrambled egg, made with margarine', 'butter', null],
      ['Shrimp scampi', 'butter', null],
      ['Fish in lemon-butter sauce with starch item, vegetable, frozen meal', 'butter', null],
      ['Doughnut, yeast type', 'oil', null],
      ['Fritter, plain', 'oil', null],
      ['Peanut butter sandwich, NFS', 'butter', { kind: 'butter', teaspoons: 1 }],
      ['Chicken or turkey salad, made with mayonnaise', 'oil', null],
      ['Chicken or turkey salad, made with Italian dressing', 'butter', null],
      ['Chicken or turkey salad, made with any type of fat free dressing', 'oil', { kind: 'oil', teaspoons: 1 }],
      ['Chicken or turkey salad, made with any type of fat free dressing', 'dressing', null],
      ['Chicken or turkey salad, made with mayonnaise', 'dressing', null],
      ['Chicken or turkey salad, made with Italian dressing', 'dressing', null],
      ['Chicken or turkey salad, made with creamy dressing', 'dressing', null],
      ['Tortellini, cheese-filled, meatless, with vinaigrette dressing', 'dressing', null],
      ['Chicken or turkey caesar garden salad, chicken and/or turkey, lettuce, tomato, cheese, no dressing', 'dressing', { kind: 'dressing', teaspoons: 1 }],
      ['Chicken or turkey caesar garden salad, chicken and/or turkey, lettuce, tomato, cheese, no dressing', 'oil', { kind: 'oil', teaspoons: 1 }],
    ] as const

    for (const [description, kind, expected] of cases) {
      const { foods } = await scan([food(description, description, { hiddenFat: { kind, teaspoons: 1 } })])

      expect(foods[0]?.match?.description).toBe(description)
      expect(foods[0]?.hiddenFat).toEqual(expected)
    }
  })

  it('only treats direct oil, butter, margarine, mayonnaise, and dressing foods as visible fat', async () => {
    const cases = [
      ['Peanut butter', 'Peanut butter', 'butter'],
      ['Almond butter', 'Almond butter', 'butter'],
      ['Butter beans', 'Lima beans, NFS', 'butter'],
      ['Butter lettuce', 'Lettuce, raw', 'butter'],
      ['Butter chicken', 'Chicken curry', 'butter'],
      ['Caesar salad', 'Chicken or turkey caesar garden salad, chicken and/or turkey, lettuce, tomato, cheese, no dressing', 'dressing'],
    ] as const

    for (const [foodName, description, kind] of cases) {
      const { foods } = await scan([
        food('Rice', 'Rice, white, cooked, no added fat', { hiddenFat: { kind, teaspoons: 1 } }),
        food(foodName, description, { hiddenFat: null }),
      ])

      expect(foods[1]?.match?.description).toBe(description)
      expect(foods[0]?.hiddenFat).toEqual({ kind, teaspoons: 1 })
    }
  })

  it('never assigns hidden fat to a food that is itself a fat or dressing', async () => {
    const descriptions = [
      'Olive oil',
      'Oil or table fat, NFS',
      'Butter, stick',
      'Margarine, stick',
      'Mayonnaise, regular',
      'Ranch dressing',
    ]

    for (const description of descriptions) {
      const { foods } = await scan([food(description, description, { hiddenFat: { kind: 'oil', teaspoons: 1 } })])

      expect(foods[0]?.match?.description).toBe(description)
      expect(foods[0]?.hiddenFat).toBeNull()
    }
  })

  it('returns null for blank and overlong meal names instead of truncating', async () => {
    for (const mealName of ['   ', 'x'.repeat(61)]) {
      const { result } = await scan([
        food('Rice', 'Rice, white, cooked'),
        food('Beans', 'Beans, from dried, NS as to type, no added fat'),
      ], { mealName })

      expect(result.mealName).toBeNull()
    }
  })

  it('keeps the worker prompt and its Markdown source synchronized', async () => {
    const documented = await readFile(new URL('../src/mealPhoto/prompt.md', import.meta.url), 'utf8')

    expect(prompt.trimEnd()).toBe(documented.trimEnd())
  })

  it('omits unsupported Gemini maxLength while keeping supported numeric bounds', async () => {
    const schema = z.object({
      properties: z.object({
        mealName: z.object({ maxLength: z.number().optional() }),
        foods: z.object({
          items: z.object({
            properties: z.object({
              hiddenFat: z.object({
                properties: z.object({
                  teaspoons: z.object({ minimum: z.number(), maximum: z.number() }),
                }),
              }),
            }),
          }),
        }),
      }),
    }).parse(JSON.parse(await readFile(new URL('../src/mealPhoto/schema.json', import.meta.url), 'utf8')))

    expect(schema.properties.mealName.maxLength).toBeUndefined()
    expect(schema.properties.foods.items.properties.hiddenFat.properties.teaspoons).toMatchObject({ minimum: 0.5, maximum: 6 })
  })
})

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

  it.each([
    ['toast', 'Bread, white, toasted', 'slice', 56, 2, { label: '1 medium or regular slice', grams: 25 }],
    ['thick toast', 'Bread, white, toasted', 'slice', 80, 2, { label: '1 large or thick slice', grams: 39 }],
    ['toast without a weight', 'Bread, white, toasted', 'slice', null, 2, { label: '1 medium or regular slice', grams: 25 }],
    ['bacon', 'Bacon, NS as to type of meat, cooked', 'slice', 24, 3, { label: '1 medium slice (yield after cooking)', grams: 8 }],
    ['large thigh', 'Chicken thigh, baked, broiled, or roasted, skin eaten, from raw', 'thigh', 130, 1, { label: '1 large thigh', grams: 105 }],
    ['pie', 'Pie, NFS', 'pie', 140, 1, { label: '1 individual pie', grams: 150 }],
    ['cheese, exact label', 'Cheese, American', 'slice', 60, 2, { label: '1 slice', grams: 21 }],
  ])('picks the size of the unit that the photo showed: %s', async (_case, genericName, unit, grams, count, portion) => {
    const { foods } = await scan([food('Food', genericName, { grams, count, unit })])

    expect(foods[0]?.match?.description).toBe(genericName)
    expect(foods[0]?.match?.portions?.[0]).toEqual(portion)
    expect(foods[0]?.match?.portionUnitMatched).toBe(true)
  })

  it('keeps the photo weight when every size of the unit is far from it', async () => {
    const { foods } = await scan([food('Cinnamon roll', 'Roll, sweet, cinnamon bun, frosted', { grams: 90, count: 1, unit: 'roll' })])

    expect(foods[0]?.match?.description).toBe('Roll, sweet, cinnamon bun, frosted')
    expect(foods[0]?.match?.portionUnitMatched).not.toBe(true)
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
