export type ReviewNutrient = 'calories' | 'protein' | 'fat' | 'carbs'

export type FoodNutrition = Partial<
  Record<
    ReviewNutrient | 'saturatedFat' | 'fiber' | 'sugars' | 'addedSugars' | 'sodium' | 'cholesterol',
    number
  >
>

export interface NormalizedFood {
  id: string
  source: string
  externalProductID: string
  sourceName?: string
  sourceURL?: string
  retrievedAt?: string
  name: string
  brand?: string
  barcode?: string
  servingDescription: string
  gramsPerServing?: number
  nutrition: FoodNutrition
  /** Opaque Open Food Facts front-photo key; the app fetches bytes through /v2/foods/images. */
  imageKey?: string
  requiredReviewNutrients: ReviewNutrient[]
}

export interface SearchDeadline {
  signal: AbortSignal
  expiresAt: number
}

export interface SourcePage {
  items: NormalizedFood[]
  nextCursor: string | null
}

export type OpenFoodFactsEndpoint = 'search' | 'legacy' | 'product'

export type LimiterFailure = 'limiter-timeout' | 'limiter-error'

export type SourceOutcome =
  | 'cache'
  | 'fetched'
  | 'budget'
  | LimiterFailure
  | 'backup-refused'
  | 'upstream'
  | 'deadline'
  | 'cancelled'

/** Mutable on purpose: a source abandoned at the deadline returns nothing, but the log still needs its timings. */
export interface SourceTrace {
  outcome?: SourceOutcome
  ms?: number
  endpoint?: OpenFoodFactsEndpoint
  limiterMs?: number
  limiterFailure?: LimiterFailure
  backup?: 'allowed' | 'refused' | 'error'
}

export type SourceTraces = Record<string, SourceTrace>

export interface FoodSource {
  id: string
  /** False for sources answered from bundled data: a cached page could only serve stale results. */
  cacheable?: boolean
  search(
    query: string,
    cursor: string | null,
    deadline: SearchDeadline,
    trace?: SourceTrace,
  ): Promise<SourcePage>
}

export interface SourcePageCache {
  read(key: string): Promise<SourcePage | undefined>
  write(key: string, page: SourcePage, ttlSeconds: number): Promise<void>
}

export interface FoodSearchDependencies {
  sources: FoodSource[]
  deadline: SearchDeadline
  cache?: SourcePageCache
}
