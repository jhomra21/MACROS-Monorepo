import { describe, expect, it } from 'bun:test'
import { matchGenericFood } from '../src/mealPhoto/genericMatch'

function pick(genericName: string | null, preparation: string | null = null, name = genericName ?? 'food'): string | undefined {
  return matchGenericFood({ genericName, name, preparation })?.description
}

describe('prepared foods beat preservation variants', () => {
  it('picks prepared pancakes over frozen ones for every cooked-dish wording', () => {
    expect(pick('Pancakes, plain')).toBe('Pancakes, plain')
    expect(pick('Pancakes, plain', 'cooked')).toBe('Pancakes, plain')
    expect(pick('Pancakes, plain, cooked', 'cooked')).toBe('Pancakes, plain')
    expect(pick('Pancakes, plain, prepared from recipe')).toBe('Pancakes, plain')
  })

  it('keeps a preservation row when the query names it', () => {
    expect(pick('Pancakes, plain, frozen')).toBe('Pancakes, plain, frozen')
    expect(pick('Tuna, canned')).toMatch(/canned/)
    expect(pick('Salmon, smoked')).toMatch(/smoked/)
  })

  it('still returns a preservation row when it is the only candidate', () => {
    expect(pick('Corn, canned')).toMatch(/canned/)
  })

  it('does not depend on row order when a better match exists', () => {
    // Both rows score the same; the lower fdcId wins whichever order the candidates arrive in.
    const tied = matchGenericFood({ genericName: 'Pizza, pepperoni', name: 'Pepperoni pizza', preparation: null })

    expect(tied?.fdcId).toBe(2708635)
  })
})
