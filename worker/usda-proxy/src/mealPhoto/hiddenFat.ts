import { genericFoodRows, type GenericFoodRow } from './genericFoodData'

export type HiddenFatKind = 'oil' | 'butter' | 'dressing'

const rowsByDescription = new Map(genericFoodRows.map((row) => [row[1].toLowerCase(), row]))

const rowsById = new Map(genericFoodRows.map((row) => [row[0], row]))

const addedFatFdcIds = new Set<number>()

const dressingFdcIds = new Set<number>()

function hasNoAddedFat(description: string): boolean {
  return /\bno added fat\b/.test(description)
}

function hasNoDressing(description: string): boolean {
  return /\bno dressing\b/.test(description)
}

function hasAddedFat(row: GenericFoodRow): boolean {
  const description = row[1].toLowerCase()

  if (hasNoAddedFat(description) || /\bnot fried\b/.test(description)) return false

  if (/\bns as to fat (?:eaten|content)\b/.test(description)) return false

  if (/\bfat free\b.*\b(?:dressing|mayonnaise)\b|\b(?:dressing|mayonnaise)\b.*\bfat free\b/.test(description)) return false

  if (/\b(?:fried|french fries|home fries|hash browns?|potato tots?|onion rings?|chips|nuggets|breaded|battered|coated|tempura|sauteed|fat added|with oil|with butter|made with oil|made with butter)\b/.test(description)) {
    return true
  }

  if (!hasNoDressing(description) && /\b(?:dressing|mayonnaise|vinaigrette)\b/.test(description)) return true

  if (!/\bns as to fat(?: type)?\b/.test(description)) return false

  const siblingDescription = description.replace(/,\s*ns as to fat(?: type)?\s*$/, ', no added fat')
  const sibling = rowsByDescription.get(siblingDescription)

  return sibling == null || row[6] - sibling[6] > 0.5
}

for (const row of genericFoodRows) {
  if (hasAddedFat(row)) addedFatFdcIds.add(row[0])
  const description = row[1].toLowerCase()

  if (!hasNoAddedFat(description) && !hasNoDressing(description) && /\b(?:dressing|mayonnaise|vinaigrette)\b/.test(description)) {
    dressingFdcIds.add(row[0])
  }
}

export function genericRowHasIncludedAddedFat(fdcId: number, kind: HiddenFatKind): boolean {
  return kind === 'dressing' ? dressingFdcIds.has(fdcId) : addedFatFdcIds.has(fdcId)
}

export function directFatFoodKind(fdcId: number): HiddenFatKind | null {
  const row = rowsById.get(fdcId)

  if (row == null) return null
  const category = row[2]
  const description = row[1].toLowerCase()

  if (category === 8002) return 'butter'

  if (category === 8004) return description.startsWith('oil or table fat') ? 'oil' : 'butter'

  if (category === 8010) return 'dressing'

  if (category !== 8012) return null

  if (/\bdressing\b/.test(description)) return 'dressing'

  if (/^(?:oil\b|(?:vegetable|almond|coconut|corn|cottonseed|flaxseed|olive|peanut|canola|safflower|sesame|soybean|sunflower|walnut|wheat germ) oil\b)/.test(description)) return 'oil'

  return null
}

export const genericFoodFatAudit = {
  oilOrButter: addedFatFdcIds.size,
  dressing: dressingFdcIds.size,
} as const
