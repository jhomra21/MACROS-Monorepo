// Prints the app's DEBUG mock responses (MealPhotoMockFixtures.swift) by running real worker code on stubbed model output,
// so the fixtures can never drift from what the worker returns. Usage: bun scripts/printMealPhotoFixtures.ts > fixtures.txt
import { mock, spyOn } from 'bun:test'

mock.module('cloudflare:workers', () => ({ DurableObject: class {} }))

const { default: app } = await import('../src/index')

interface ModelFood {
  name: string
  genericName: string | null
  grams: number | null
  preparation: string | null
  hiddenFatLikely: boolean
  volumeMl: number | null
  count: number | null
  unit: string | null
  restaurant: string | null
  menuItem: string | null
}

const food = (name: string, genericName: string | null, extra: Partial<ModelFood> = {}): ModelFood => (
  { name, genericName, grams: 100, preparation: null, hiddenFatLikely: false, volumeMl: null, count: null, unit: null, restaurant: null, menuItem: null, ...extra }
)

const chain = (name: string, genericName: string, extra: Partial<ModelFood> = {}) =>
  food(name, genericName, { restaurant: 'Chick-fil-A', menuItem: 'Egg White Grill', ...extra })

const scenarios: Array<[string, ModelFood[]]> = [
  ['chain-egg-white-grill', [
    chain('English muffin', 'Muffin, English, toasted', { grams: 57, preparation: 'toasted' }),
    chain('Egg white', 'Egg white, cooked', { grams: 33 }),
    chain('Cheese slice', 'Cheese, American', { grams: 21 }),
    chain('Grilled chicken', 'Chicken breast, grilled', { grams: 85, preparation: 'grilled' }),
  ]],
  ['chain-caffe-latte', [food('Latte', 'Coffee, Latte', { grams: null, volumeMl: 350, preparation: 'steamed with milk and foam', restaurant: 'Starbucks', menuItem: 'Caffè Latte' })]],
  ['pancakes-prepared', [food('Pancakes', 'Pancakes, plain', { grams: 120, preparation: 'cooked', count: 3, unit: 'pancake' })]],
  ['creamer-tbsp', [food('Coffee creamer', 'Coffee creamer, liquid, flavored', { grams: 15, count: 1, unit: 'tbsp' })]],
  ['generic-latte', [food('Latte', 'Coffee, Latte', { grams: null, volumeMl: 350, preparation: 'steamed with milk and foam' })]],
  ['everyday-foods', [
    food('Dried cranberries', 'Cranberries, dried', { grams: 40 }),
    food('Banana', 'Banana, raw', { grams: 118 }),
    food('Saltine crackers', 'Crackers, saltine', { grams: 15 }),
    food('Greek yogurt', 'Yogurt, Greek, plain', { grams: 170 }),
    food('Cinnamon roll', 'Cinnamon roll', { grams: 90 }),
  ]],
]

// SAFETY: The meal-photo route only calls these members of its bindings; the rest of Env is unused here.
const env = {
  MEAL_PHOTO_LIMITER: { limit: async () => ({ success: true }) },
  GEMINI_API_KEY: 'fixture',
  GEMINI_BASE_URL: 'https://generativelanguage.googleapis.com',
  MEAL_PHOTO_DAILY: { idFromName: () => 'id', get: () => ({ canScan: async () => true, recordSuccess: async () => undefined }) },
} as never

for (const [name, foods] of scenarios) {
  const upstream = JSON.stringify({ candidates: [{ content: { parts: [{ text: JSON.stringify({ status: 'ok', foods, product: null }) }] } }] })
  const spy = spyOn(globalThis, 'fetch').mockResolvedValue(new Response(upstream))

  const response = await app.request('https://worker.test/v1/meal-photo/estimate', {
    method: 'POST',
    headers: { 'Content-Type': 'image/jpeg', 'X-MACROS-Install-ID': '00000000-0000-4000-8000-000000000001' },
    body: new Uint8Array([0xff, 0xd8, 0xff]),
  }, env)

  spy.mockRestore()

  const body: { requestId: string } = await response.json()

  console.log(name)
  console.log(JSON.stringify({ ...body, requestId: `mock-${name}` }))
}
