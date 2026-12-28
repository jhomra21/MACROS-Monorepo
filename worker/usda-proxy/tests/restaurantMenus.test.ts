import { describe, expect, it } from 'bun:test'
import { mergeFoodResults } from '../src/foodSearchMerge'
import type { NormalizedFood } from '../src/foodSearchTypes'
import { createRestaurantMenusSource, findMenuItem } from '../src/foodSources/restaurantMenus'
import { chainEntries } from '../src/foodSources/restaurantMenuData'
import { normalizedSearchText } from '../src/searchText'

const deadline = () => ({ signal: new AbortController().signal, expiresAt: Date.now() + 1_000 })

async function allResults(query: string): Promise<NormalizedFood[]> {
  const source = createRestaurantMenusSource()
  const items: NormalizedFood[] = []
  let cursor: string | null = null

  do {
    const page = await source.search(query, cursor, deadline())
    items.push(...page.items)
    cursor = page.nextCursor ?? null
  } while (cursor != null)

  return items
}

describe('restaurant menu rows reach the app', () => {
  it('names every row of a chain differently, because the app merges results by name and brand', () => {
    const repeated = chainEntries.flatMap(({ menu }) => {
      const names = menu.items.map((row) => normalizedSearchText(row[0]))
      const seen = new Set<string>()

      return names.filter((name) => seen.size === seen.add(name).size).map((name) => `${menu.chain}: ${name}`)
    })

    expect(repeated).toEqual([])
  })

  it('keeps every size of a drink through the merge', async () => {
    const found = await allResults('dutch bros 911 hot')
    const { results } = await mergeFoodResults(found, 'dutch bros 911 hot', [])

    expect(results).toHaveLength(found.length)

    for (const calories of [350, 490, 630]) {
      expect(results.some((item) => item.name.startsWith('911 Hot') && item.nutrition.calories === calories)).toBe(true)
    }
  })

  it('picks a sized drink only when the size is named', () => {
    expect(findMenuItem('Dutch Bros', 'Golden Eagle Iced')).toBeNull()
    expect(findMenuItem('Dutch Bros', '911 Hot')).toBeNull()
    expect(findMenuItem('Dutch Bros', '911 Hot Small')?.food).toMatchObject({
      servingDescription: '12 fl oz',
      nutrition: { calories: 350 },
    })
  })

  it('keeps a named-only chain out of searches that do not name it', async () => {
    for (const query of ['green tea', 'vanilla latte', 'banana bread']) {
      const found = await allResults(query)

      expect(found.filter((item) => item.brand === 'Dutch Bros').map((item) => `${query}: ${item.name}`)).toEqual([])
    }
  })
})

describe('restaurant menu search', () => {
  it('returns an exact chain menu in stable pages', async () => {
    const source = createRestaurantMenusSource()
    const first = await source.search('chick fil a', null, deadline())

    expect(first.items).toHaveLength(20)
    expect(first.items[0]).toMatchObject({
      source: 'restaurantMenus',
      name: 'Chick-fil-A Chick-n-Minis',
      brand: 'Chick-fil-A',
    })
    expect(first.nextCursor).toBe('20')

    const second = await source.search('chick fil a', first.nextCursor, deadline())
    expect(second.items.length).toBeGreaterThan(0)
    expect(second.items.some((item) => first.items.some((firstItem) => firstItem.id === item.id))).toBe(false)
    expect(second.nextCursor).not.toBeNull()
  })

  it('accepts exact chain aliases without matching unrelated generic searches', async () => {
    const source = createRestaurantMenusSource()

    const alias = await source.search('cfa', null, deadline())
    expect(alias.items).toHaveLength(20)
    expect(alias.items.every((item) => item.source === 'restaurantMenus')).toBe(true)

    for (const query of ['food', 'a', 'chick']) {
      const page = await source.search(query, null, deadline())
      expect(page.items).toHaveLength(0)
      expect(page.nextCursor).toBeNull()
    }
  })

  it('keeps item-specific searches filtered to the requested menu entries', async () => {
    const page = await createRestaurantMenusSource().search('chick fil a nuggets', null, deadline())

    expect(page.items.length).toBeGreaterThan(0)
    expect(page.items.every((item) => item.name.toLowerCase().includes('nugget'))).toBe(true)
  })
})
