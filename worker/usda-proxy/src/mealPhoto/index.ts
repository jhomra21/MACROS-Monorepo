import type { Hono } from 'hono'
import { z } from 'zod'
import { prompt } from './prompt'
import responseSchema from './schema.json'
import { clientKey } from '../rateLimit'
import { groupChainItems } from './chainMatch'
import { matchGenericFood, type GenericMatch } from './genericMatch'
import { directFatFoodKind, genericRowHasIncludedAddedFat } from './hiddenFat'
import { selectPortions } from './portions'

const MODEL = 'gemini-3.5-flash-lite'

const MAX_IMAGE_BYTES = 1_572_864

const GEMINI_TIMEOUT_MS = 20_000

const mealNameBoundarySchema = z.string().trim().refine((name) => name.length > 0 && name.length <= 60).nullable().catch(null)

const productBoundarySchema = z.object({
  brand: z.string().nullable().optional(),
  name: z.string().nullable().optional(),
  variant: z.string().nullable().optional(),
  size: z.string().nullable().optional(),
}).nullable().optional()

const estimateBoundarySchema = z.object({
  status: z.enum(['ok', 'not_food', 'unclear', 'packaged']),
  foods: z.array(z.unknown()),
  product: productBoundarySchema,
  mealName: z.unknown().optional(),
})

const foodBoundarySchema = z.object({
  name: z.string().trim().min(1).transform((name) => name.slice(0, 120)),
  hiddenFatLikely: z.boolean(),
  hiddenFat: z.object({
    kind: z.enum(['oil', 'butter', 'dressing']),
    teaspoons: z.number().finite().positive(),
  }).strict().nullable().optional().catch(null),
  grams: z.number().finite().nonnegative().nullable().catch(null),
  lowGrams: z.number().finite().nonnegative().nullable().catch(null),
  highGrams: z.number().finite().nonnegative().nullable().catch(null),
  volumeMl: z.number().finite().nonnegative().nullable().catch(null),
  genericName: z.string().trim().min(1).transform((name) => name.slice(0, 120)).nullable().catch(null),
  count: z.number().finite().positive().nullable().catch(null),
  unit: z.string().trim().min(1).transform((unit) => unit.slice(0, 40)).nullable().catch(null),
  restaurant: z.string().trim().min(1).transform((name) => name.slice(0, 80)).nullable().catch(null),
  menuItem: z.string().trim().min(1).transform((name) => name.slice(0, 120)).nullable().catch(null),
  preparation: z.string().transform((preparation) => preparation.slice(0, 120)).nullable(),
})

const geminiTextSchema = z.object({
  candidates: z.array(z.object({
    content: z.object({ parts: z.array(z.object({ text: z.string() })) }),
  })),
})

const feedbackSchema = z.object({
  requestId: z.string().uuid(),
  model: z.literal(MODEL),
  suggested: z.number().int().min(0).max(100),
  keptUnchanged: z.number().int().min(0).max(100),
  gramsEdited: z.number().int().min(0).max(100),
  medianGramChangePct: z.number().finite().min(-1000).max(1000).nullable(),
  removed: z.number().int().min(0).max(100),
  added: z.number().int().min(0).max(100),
  hiddenFatAnswer: z.enum(['yes', 'no', 'skipped']),
}).strict()

type MealPhotoApp = Hono<{ Bindings: Env }>

export function registerMealPhotoRoutes(app: MealPhotoApp): void {
  app.post('/v1/meal-photo/estimate', async (c) => {
    const noStore = { 'Cache-Control': 'no-store' }
    const installID = c.req.header('X-MACROS-Install-ID')?.trim()

    if (installID == null || !/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(installID)) {
      return errorResponse('missing_install_id', 400)
    }

    if (c.req.header('Content-Type')?.split(';')[0]?.trim().toLowerCase() !== 'image/jpeg') {
      return errorResponse('unsupported_type', 415)
    }

    const declaredLength = Number(c.req.header('Content-Length') ?? 0)

    if (declaredLength > MAX_IMAGE_BYTES) return errorResponse('too_large', 413)

    const limiterResponse = await enforceMealPhotoRateLimit(c.env.MEAL_PHOTO_LIMITER, clientKey(c.req.raw))

    if (limiterResponse != null) return limiterResponse

    const image = await readBoundedBody(c.req.raw)

    if (image instanceof Response) return image
    const day = new Date().toISOString().slice(0, 10)
    const daily = c.env.MEAL_PHOTO_DAILY

    if (daily == null) return errorResponse('upstream_failed', 502)
    const counter = daily.get(daily.idFromName(installID))

    if (!await counter.canScan(installID, day)) {
      const retry = secondsUntilUtcMidnight()

      return errorResponse('daily_limit', 429, { 'Retry-After': String(retry) })
    }

    const started = Date.now()

    try {
      const result = await callGemini(c.env, image)
      await counter.recordSuccess(installID, day)
      const duration = Date.now() - started
      console.info(JSON.stringify({ status: 200, durationMs: duration, model: MODEL }))
      const foods = resolveFoods(result.foods)
      const mealName = result.status === 'ok' && foods.length > 1 ? result.mealName : null

      return Response.json({ requestId: crypto.randomUUID(), model: MODEL, status: result.status, mealName, foods, product: result.product }, { headers: noStore })
    } catch (error) {
      const duration = Date.now() - started
      const code = error instanceof GeminiTimeoutError ? 'upstream_timeout' : 'upstream_failed'
      console.warn(JSON.stringify({ status: code === 'upstream_timeout' ? 504 : 502, durationMs: duration, model: MODEL }))

      return errorResponse(code, code === 'upstream_timeout' ? 504 : 502)
    }
  })

  app.post('/v1/meal-photo/feedback', async (c) => {
    const limited = await enforceMealPhotoRateLimit(c.env.MEAL_PHOTO_LIMITER, clientKey(c.req.raw))

    if (limited != null) return limited
    let body: unknown

    try {
      body = await c.req.json()
    } catch {
      return errorResponse('bad_input', 400)
    }

    const parsed = feedbackSchema.safeParse(body)

    if (!parsed.success) return errorResponse('bad_input', 400)
    const analytics = c.env.MEAL_PHOTO_FEEDBACK

    if (analytics == null) return errorResponse('upstream_failed', 502)
    const data = parsed.data

    try {
      analytics.writeDataPoint({
        blobs: [data.model, data.hiddenFatAnswer],
        doubles: [data.suggested, data.keptUnchanged, data.gramsEdited, data.medianGramChangePct ?? 0, data.removed, data.added],
        indexes: [data.requestId],
      })
    } catch {
      return errorResponse('upstream_failed', 502)
    }

    return new Response(null, { status: 204, headers: { 'Cache-Control': 'no-store' } })
  })
}

type ResolvedMatch = GenericMatch & { portions?: Array<{ label: string; grams: number }>; portionUnitMatched?: boolean }

function gramsPerItem(food: Food): number | null {
  return food.grams == null ? null : food.grams / (food.count || 1)
}

function genericMatchFor(food: Food): ResolvedMatch | null {
  const generic = matchGenericFood({ genericName: food.genericName, name: food.name, preparation: food.preparation })

  if (generic == null) return null
  const { portions, unitMatched } = selectPortions(generic.fdcId, food.unit, gramsPerItem(food))

  const resolved: ResolvedMatch = { ...generic }

  if (portions.length > 0) resolved.portions = portions

  if (unitMatched) resolved.portionUnitMatched = true

  return resolved
}

// Restaurant and menu item only select a row from the bundled tables; they never reach the app.
function resolveFoods(foods: Food[]) {
  const matches = new Map(foods.map((food) => [food, genericMatchFor(food)]))

  return groupChainItems(foods).map((group) => {
    if (group.kind === 'food') {
      const { genericName: _name, restaurant: _restaurant, menuItem: _menuItem, ...visible } = group.member
      const match = matches.get(group.member) ?? null

      return {
        ...visible,
        hiddenFat: hiddenFatFor(group.member, match, matches),
        match,
      }
    }

    const alternates = group.members.flatMap((member) => genericMatchFor(member) ?? [])

    return {
      name: group.entry.name,
      grams: group.entry.gramsPerServing ?? null,
      lowGrams: null,
      highGrams: null,
      preparation: null,
      hiddenFatLikely: false,
      hiddenFat: null,
      volumeMl: null,
      count: null,
      unit: null,
      match: null,
      chain: group.entry,
      alternates: alternates.filter((match, index) => alternates.findIndex((other) => other.fdcId === match.fdcId) === index).slice(0, 8),
    }
  })
}

function hiddenFatFor(food: Food, match: ResolvedMatch | null, matches: Map<Food, ResolvedMatch | null>): HiddenFat | null {
  const estimate = food.hiddenFat

  if (estimate == null || food.restaurant != null || food.menuItem != null) return null

  if (directFatFoodKind(match?.fdcId ?? -1) != null) return null

  if (match != null && genericRowHasIncludedAddedFat(match.fdcId, estimate.kind)) return null

  const visibleFat = [...matches].some(([candidate, candidateMatch]) => {
    if (candidate === food) return false

    return directFatFoodKind(candidateMatch?.fdcId ?? -1) === estimate.kind
  })

  return visibleFat ? null : estimate
}

async function callGemini(env: Env, image: ArrayBuffer): Promise<Estimate> {
  if (env.GEMINI_API_KEY == null || env.GEMINI_API_KEY.length === 0) throw new Error('Missing Gemini configuration')
  const baseURL = env.GEMINI_BASE_URL || 'https://generativelanguage.googleapis.com'
  const endpoint = `${baseURL.replace(/\/$/, '')}/v1beta/models/${MODEL}:generateContent`
  const deadline = Date.now() + GEMINI_TIMEOUT_MS

  const payload = {
    contents: [{ parts: [{ text: prompt }, { inline_data: { mime_type: 'image/jpeg', data: toBase64(new Uint8Array(image)) } }] }],
    generationConfig: { responseMimeType: 'application/json', responseJsonSchema: responseSchema },
  }

  for (let attempt = 0; attempt < 2; attempt += 1) {
    const remainingMs = deadline - Date.now()

    if (remainingMs <= 0) throw new GeminiTimeoutError()
    const controller = new AbortController()
    const timeout = setTimeout(() => controller.abort(), remainingMs)

    try {
      const response = await fetch(endpoint, {
        method: 'POST',
        // Header, not a ?key= query, so the key never appears in request URLs or logs.
        headers: { 'Content-Type': 'application/json', 'x-goog-api-key': env.GEMINI_API_KEY },
        body: JSON.stringify(payload),
        signal: controller.signal,
      })

      if ((response.status === 429 || response.status === 503) && attempt === 0) continue

      if (!response.ok) throw new Error(`Gemini status ${response.status}`)
      const body: unknown = await response.json()
      const parsedBody = geminiTextSchema.safeParse(body)

      if (!parsedBody.success) throw new Error('Malformed Gemini response')
      const text = parsedBody.data.candidates[0]?.content.parts[0]?.text

      if (text == null) throw new Error('Malformed Gemini response')
      const parsedEstimate = estimateBoundarySchema.safeParse(JSON.parse(text))

      if (!parsedEstimate.success) throw new Error('Malformed Gemini output')

      return sanitize(parsedEstimate.data)
    } catch (error) {
      if (controller.signal.aborted) throw new GeminiTimeoutError()

      if (attempt === 1 || !(error instanceof Error && error.message.startsWith('Gemini status 429'))) throw error
    } finally {
      clearTimeout(timeout)
    }
  }

  throw new Error('Gemini failed')
}

type Estimate = { status: 'ok' | 'not_food' | 'unclear' | 'packaged'; foods: Food[]; product: Product | null; mealName: string | null }

type HiddenFat = { kind: 'oil' | 'butter' | 'dressing'; teaspoons: number }

type Food = {
  name: string
  genericName: string | null
  grams: number | null
  lowGrams: number | null
  highGrams: number | null
  preparation: string | null
  hiddenFatLikely: boolean
  hiddenFat: HiddenFat | null
  volumeMl: number | null
  count: number | null
  unit: string | null
  restaurant: string | null
  menuItem: string | null
}

type Product = { brand: string | null; name: string | null; variant: string | null; size: string | null }

type ProductInput = NonNullable<z.infer<typeof productBoundarySchema>>

function sanitize(value: z.infer<typeof estimateBoundarySchema>): Estimate {
  const foods = value.foods.slice(0, 15).flatMap((raw): Food[] => {
    const parsed = foodBoundarySchema.safeParse(raw)

    if (!parsed.success) return []
    const food = parsed.data

    const amount = (candidate: number | null, max: number) => {
      return candidate == null ? null : clamp(candidate, 0, max)
    }

    return [{
      name: food.name,
      genericName: food.genericName,
      grams: amount(food.grams, 3000),
      lowGrams: amount(food.lowGrams, 3000),
      highGrams: amount(food.highGrams, 3000),
      preparation: food.preparation,
      hiddenFatLikely: food.hiddenFatLikely,
      hiddenFat: sanitizeHiddenFat(food.hiddenFat),
      volumeMl: amount(food.volumeMl, 10000),
      count: food.count == null ? null : Math.round(clamp(food.count, 0, 100) * 100) / 100,
      unit: food.unit,
      restaurant: food.restaurant,
      menuItem: food.menuItem,
    }]
  })

  return {
    status: value.status,
    foods: value.status === 'not_food' || value.status === 'unclear' || value.status === 'packaged' ? [] : foods,
    product: sanitizeProduct(value.status, value.product),
    mealName: mealNameBoundarySchema.parse(value.mealName),
  }
}

function sanitizeHiddenFat(value: HiddenFat | null | undefined): HiddenFat | null {
  if (value == null) return null

  return { kind: value.kind, teaspoons: Math.round(clamp(value.teaspoons, 0.5, 6) * 2) / 2 }
}

export function sanitizeProduct(status: Estimate['status'], value: ProductInput | null | undefined): Product | null {
  if (status !== 'packaged' || value == null) return null

  return {
    brand: cleanProductText(value.brand),
    name: cleanProductText(value.name),
    variant: cleanProductText(value.variant),
    size: cleanProductText(value.size),
  }
}

function cleanProductText(value: string | null | undefined): string | null {
  return value?.trim().slice(0, 120) || null
}

function clamp(value: number, min: number, max: number): number {
  return Math.min(max, Math.max(min, value))
}

function toBase64(bytes: Uint8Array): string {
  let binary = ''

  for (let index = 0; index < bytes.length; index += 0x8000) {
    binary += String.fromCharCode(...bytes.subarray(index, index + 0x8000))
  }

  return btoa(binary)
}

function secondsUntilUtcMidnight(): number {
  const now = new Date()
  const midnight = Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate() + 1)

  return Math.ceil((midnight - now.getTime()) / 1000)
}

class GeminiTimeoutError extends Error {}

function errorResponse(code: string, status: number, extraHeaders: Record<string, string> = {}): Response {
  return Response.json({ error: code }, { status, headers: { 'Cache-Control': 'no-store', ...extraHeaders } })
}

async function readBoundedBody(request: Request): Promise<ArrayBuffer | Response> {
  const reader = request.body?.getReader()

  if (reader == null) return errorResponse('empty_body', 400)
  const chunks: Uint8Array[] = []
  let size = 0

  try {
    while (true) {
      const { done, value } = await reader.read()

      if (done) break
      size += value.byteLength

      if (size > MAX_IMAGE_BYTES) {
        await reader.cancel()

        return errorResponse('too_large', 413)
      }

      chunks.push(value)
    }
  } catch {
    return errorResponse('upstream_failed', 502)
  }

  if (size === 0) return errorResponse('empty_body', 400)
  const bytes = new Uint8Array(size)
  let offset = 0

  for (const chunk of chunks) {
    bytes.set(chunk, offset)
    offset += chunk.byteLength
  }

  return bytes.buffer
}

async function enforceMealPhotoRateLimit(limiter: Env['MEAL_PHOTO_LIMITER'] | undefined, key: string): Promise<Response | null> {
  if (limiter == null) return null
  const { success } = await limiter.limit({ key })

  return success ? null : errorResponse('rate_limited', 429, { 'Retry-After': '60' })
}
