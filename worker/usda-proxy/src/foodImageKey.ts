// Open Food Facts stores photos at
// https://images.openfoodfacts.org/images/products/<barcode folder>/<name>.<rev>.<size>.jpg
// (https://openfoodfacts.github.io/openfoodfacts-server/api/how-to-download-images/).
// The key is "<barcode folder>/<name>.<rev>": the folder is the barcode padded to 13 digits and split xxx/xxx/xxx/rest,
// the revision never changes for a given key, and size and extension are chosen by the route.
const KEY_PATTERN = /^\d{3}\/\d{3}\/\d{3}\/\d{1,14}\/front(?:_[a-z]{2,3})?\.\d{1,10}$/

const UPSTREAM_PATH_PATTERN = /^\/images\/products\/(.+)\.(?:100|200|400|full)\.jpg$/

const UPSTREAM_HOST = 'images.openfoodfacts.org'

export const IMAGE_SIZE_PIXELS = { thumb: 200, detail: 400 } as const

export type FoodImageSize = keyof typeof IMAGE_SIZE_PIXELS

export function isFoodImageSize(value: string): value is FoodImageSize {
  return Object.hasOwn(IMAGE_SIZE_PIXELS, value)
}

export function isFoodImageKey(value: string): boolean {
  return KEY_PATTERN.test(value)
}

export function imageKeyFromOpenFoodFactsURL(value: string | undefined): string | undefined {
  if (value == null) return undefined

  let url: URL

  try {
    url = new URL(value)
  } catch {
    return undefined
  }

  const hasExtras = url.port !== '' || url.username !== '' || url.password !== '' || url.search !== '' || url.hash !== ''

  if (url.protocol !== 'https:' || url.hostname !== UPSTREAM_HOST || hasExtras) return undefined

  const key = UPSTREAM_PATH_PATTERN.exec(url.pathname)?.[1]

  return key != null && isFoodImageKey(key) ? key : undefined
}

export function upstreamURLForImageKey(key: string, size: FoodImageSize): string {
  if (!isFoodImageKey(key)) throw new Error('Invalid food image key.')

  return `https://${UPSTREAM_HOST}/images/products/${key}.${IMAGE_SIZE_PIXELS[size]}.jpg`
}
