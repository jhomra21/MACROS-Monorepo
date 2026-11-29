import { describe, expect, it } from 'bun:test'
import { createRestaurantMenusSource } from '../src/foodSources/restaurantMenus'

const deadline = () => ({ signal: new AbortController().signal, expiresAt: Date.now() + 1_000 })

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
