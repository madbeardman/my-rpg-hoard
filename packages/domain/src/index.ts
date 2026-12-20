export const appName = 'My RPG Hoard'
export const version = '0.1.0'

export function formatCollectionSize(count: number): string {
  if (!Number.isSafeInteger(count) || count < 0) {
    throw new RangeError('Expected a non-negative whole number of products')
  }
  return `${count} ${count === 1 ? 'product' : 'products'}`
}
