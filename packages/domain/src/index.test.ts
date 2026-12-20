import { expect, it } from 'vitest'
import { formatCollectionSize } from './index'

it.each([[0, '0 products'], [1, '1 product'], [12, '12 products']] as const)(
  'formats %i', (count, label) => {
    expect(formatCollectionSize(count)).toBe(label)
  }
)

it.each([-1, 0.5, NaN, Infinity, Number.MAX_SAFE_INTEGER + 1])(
  'rejects invalid count %s', count => {
    expect(() => formatCollectionSize(count)).toThrow(RangeError)
  }
)
