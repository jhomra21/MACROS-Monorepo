import { describe, expect, it } from 'bun:test'
import { sanitizeProduct } from '../src/mealPhoto/index'

describe('meal photo product extraction', () => {
  it('keeps visible product fields for packaged status', () => {
    expect(
      sanitizeProduct('packaged', {
        brand: ' High Noon ',
        name: 'Vodka Seltzer',
        variant: 'Peach',
        size: '12 fl oz',
      }),
    ).toEqual({
      brand: 'High Noon',
      name: 'Vodka Seltzer',
      variant: 'Peach',
      size: '12 fl oz',
    })
  })

  it('returns null when a packaged response has no readable product text', () => {
    expect(sanitizeProduct('packaged', undefined)).toBeNull()
    expect(sanitizeProduct('packaged', null)).toBeNull()
  })

  it('ignores product fields for ordinary meal photos', () => {
    expect(
      sanitizeProduct('ok', {
        brand: 'High Noon',
        name: 'Vodka Seltzer',
        variant: 'Peach',
        size: '12 fl oz',
      }),
    ).toBeNull()
  })
})
