import type { OpenFoodFactsEndpoint } from './foodSearchTypes'

// Row 1 is the only row earlier versions read and write, so typed searches must keep it.
export const FOOD_SEARCH_BUDGETS: Record<OpenFoodFactsEndpoint, { rowID: number; limit: number }> = {
  search: { rowID: 1, limit: 8 },
  legacy: { rowID: 2, limit: 8 },
  product: { rowID: 3, limit: 12 },
}

export function decideFoodSearchBudget(
  timestamps: number[],
  cooldownUntil: number,
  now: number,
  limit = FOOD_SEARCH_BUDGETS.search.limit,
) {
  const active = timestamps.filter((time) => time > now - 60000)
  const allowed = now >= cooldownUntil && active.length < limit

  return { allowed, timestamps: allowed ? [...active, now] : active }
}
