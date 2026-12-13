import type { FoodNutrition } from '../foodSearchTypes'
import { findMenuItem } from '../foodSources/restaurantMenus'

/** The same shape as a restaurant row in /v2/foods/search, so the app reads it like any remote food. */
export interface ChainEntry {
  source: 'restaurantMenus'
  id: string
  externalProductID: string
  name: string
  brand?: string
  servingDescription: string
  /** Absent when the menu publishes no weight, for example "Grande 16 fl oz". */
  gramsPerServing?: number
  nutrition: FoodNutrition
  requiredReviewNutrients: string[]
  sourceName?: string
  sourceURL?: string
  retrievedAt?: string
}

export type ChainGroup<T> = { kind: 'chain'; entry: ChainEntry; members: T[] } | { kind: 'food'; member: T }

interface Taggable {
  restaurant: string | null
  menuItem: string | null
}

function chainEntry(restaurant: string, menuItem: string): ChainEntry | null {
  const found = findMenuItem(restaurant, menuItem)

  if (found == null) return null
  const { food, chainName } = found
  const name = food.name.toLowerCase().includes(chainName.toLowerCase()) ? food.name : `${chainName} ${food.name}`

  const entry: ChainEntry = {
    source: 'restaurantMenus',
    id: food.id,
    externalProductID: food.externalProductID,
    name,
    servingDescription: food.servingDescription,
    nutrition: food.nutrition,
    requiredReviewNutrients: food.requiredReviewNutrients,
  }

  if (food.brand != null) entry.brand = food.brand

  if (food.gramsPerServing != null) entry.gramsPerServing = food.gramsPerServing

  if (food.sourceName != null) entry.sourceName = food.sourceName

  if (food.sourceURL != null) entry.sourceURL = food.sourceURL

  if (food.retrievedAt != null) entry.retrievedAt = food.retrievedAt

  return entry
}

/**
 * Foods the model tagged with the same chain item become one group. A group the menu table cannot answer exactly
 * stays as separate generic foods, so a wrong tag costs nothing.
 */
export function groupChainItems<T extends Taggable>(foods: T[]): ChainGroup<T>[] {
  const tagged = new Map<string, T[]>()

  for (const food of foods) {
    if (food.restaurant == null || food.menuItem == null) continue
    const key = `${food.restaurant.toLowerCase()}|${food.menuItem.toLowerCase()}`
    tagged.set(key, [...(tagged.get(key) ?? []), food])
  }

  const entries = new Map<string, ChainEntry | null>()

  for (const [key, members] of tagged) entries.set(key, chainEntry(members[0]!.restaurant!, members[0]!.menuItem!))
  const emitted = new Set<string>()
  const groups: ChainGroup<T>[] = []

  for (const food of foods) {
    const key = food.restaurant == null || food.menuItem == null ? null : `${food.restaurant.toLowerCase()}|${food.menuItem.toLowerCase()}`
    const entry = key == null ? null : entries.get(key) ?? null

    if (key == null || entry == null) groups.push({ kind: 'food', member: food })
    else if (!emitted.has(key)) {
      emitted.add(key)
      groups.push({ kind: 'chain', entry, members: tagged.get(key)! })
    }
  }

  return groups
}
