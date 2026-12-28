import { genericPortionRows } from './genericPortionData'
import { normalizedSearchText } from '../searchText'

export interface GenericPortion {
  label: string
  grams: number
}

export interface PortionSelection {
  portions: GenericPortion[]
  /** True only when portions[0] is the household unit the model named, so the app may count servings of it. */
  unitMatched: boolean
}

const MAX_RETURNED = 3

const EXACT_RANK = 1

const UNIT_ALIASES = new Map([['tbsp', 'tablespoon'], ['tbs', 'tablespoon'], ['tsp', 'teaspoon'], ['oz', 'ounce'], ['pcs', 'piece']])

// Words that make a label more specific than the bare unit; "medium" and "regular" are the ordinary size.
const ORDINARY_SIZE = new Set(['medium', 'regular'])

// A named size further than this from the photo's weight per item is not the size that was photographed.
const MAX_SIZE_RATIO = 2

const portionsByFood = new Map(genericPortionRows.map(([fdcId, portions]) => [fdcId, portions.map(([label, grams]) => ({ label, grams }))]))

function singular(token: string): string {
  const alias = UNIT_ALIASES.get(token)

  if (alias != null) return alias

  return token.length > 3 && token.endsWith('s') && !token.endsWith('ss') ? token.slice(0, -1) : token
}

function unitTokens(text: string): string[] {
  return normalizedSearchText(text, { removeApostrophes: true })
    .split(' ')
    .filter((word) => word.length > 0 && !/^\d+$/.test(word) && word !== 'of' && word !== 'a')
    .map(singular)
}

/** Lower is better; null when the label does not name the unit. */
function labelRank(label: string, unit: string[]): number | null {
  const tokens = new Set(unitTokens(label))

  if (unit.length === 0 || !unit.every((token) => tokens.has(token))) return null
  const extras = [...tokens].filter((token) => !unit.includes(token))

  if (extras.length === 0) return 0

  if (extras.every((token) => ORDINARY_SIZE.has(token))) return EXACT_RANK

  return extras.some((token) => ORDINARY_SIZE.has(token)) ? 2 : 2 + extras.length
}

function sizeRatio(grams: number, gramsEach: number): number {
  return Math.max(grams / gramsEach, gramsEach / grams)
}

/**
 * Household portions for a food, with the one the model's unit names first. When the table only has sizes of that unit
 * (thin, medium, thick), the photo's weight per item picks one. Never estimates a weight.
 */
export function selectPortions(fdcId: number, unit: string | null, gramsEach: number | null): PortionSelection {
  const all = portionsByFood.get(fdcId) ?? []
  const wanted = unit == null ? [] : unitTokens(unit)

  const ranked = all.flatMap((portion, order) => {
    const rank = labelRank(portion.label, wanted)

    return rank == null ? [] : [{ portion, rank, order }]
  }).sort((a, b) => a.rank - b.rank || a.order - b.order)

  const best = ranked[0]

  if (best != null && best.rank > EXACT_RANK && gramsEach != null && gramsEach > 0) {
    ranked.sort((a, b) => sizeRatio(a.portion.grams, gramsEach) - sizeRatio(b.portion.grams, gramsEach) || a.rank - b.rank)

    if (sizeRatio(ranked[0].portion.grams, gramsEach) > MAX_SIZE_RATIO) ranked.length = 0
  }

  const matched = ranked.map((entry) => entry.portion)
  const rest = all.filter((portion) => !matched.includes(portion))

  return { portions: [...matched, ...rest].slice(0, MAX_RETURNED), unitMatched: matched.length > 0 }
}
