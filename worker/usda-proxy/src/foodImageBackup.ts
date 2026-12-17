import { z } from 'zod'

// Open Food Facts mirrors raw uploads on AWS Open Data (https://openfoodfacts-images.s3.eu-west-3.amazonaws.com/data/<folder>/<imgid>.400.jpg).
// The mirror is the uncropped upload, so it only backs up the image CDN. The product API maps a key's language and revision to the upload id.
const BACKUP_KEY_PATTERN = /^(\d{3})\/(\d{3})\/(\d{3})\/(\d{1,14})\/(front(?:_[a-z]{2,3})?)\.(\d{1,10})$/

const PRODUCT_HOST = 'world.openfoodfacts.org'

const BACKUP_IMAGE_HOST = 'openfoodfacts-images.s3.eu-west-3.amazonaws.com'

export interface BackupLocation {
  folder: string
  barcode: string
  imagesField: string
  rev: number
}

const imageEntrySchema = z.object({
  imgid: z.union([z.int().positive().max(9_999_999_999), z.string().regex(/^[1-9]\d{0,9}$/)]),
  rev: z.union([z.int(), z.string().regex(/^\d{1,10}$/)]),
})

// The product API wraps the product: { code, product: { images }, status }.
const productSchema = z.object({ product: z.object({ images: z.record(z.string(), z.unknown()) }) })

// The folder is the barcode padded to 13 digits and split xxx/xxx/xxx/rest, so removing the slashes gives the barcode back.
export function backupLocationForKey(key: string): BackupLocation | undefined {
  const match = BACKUP_KEY_PATTERN.exec(key)

  if (match == null) return undefined

  const [, a, b, c, rest, imagesField, rev] = match

  if (a == null || b == null || c == null || rest == null || imagesField == null || rev == null) return undefined

  return { folder: `${a}/${b}/${c}/${rest}`, barcode: `${a}${b}${c}${rest}`, imagesField, rev: Number(rev) }
}

export function backupProductURL(location: BackupLocation): string {
  return `https://${PRODUCT_HOST}/api/v2/product/${location.barcode}.json?fields=images`
}

export function backupImageURL(location: BackupLocation, imgid: string): string {
  return `https://${BACKUP_IMAGE_HOST}/data/${location.folder}/${imgid}.400.jpg`
}

// Only the upload that produced this exact revision may be used; a newer selected photo is a different image.
export function backupImageId(productJSON: string, location: BackupLocation): string | undefined {
  let payload: object

  try {
    payload = JSON.parse(productJSON)
  } catch {
    return undefined
  }

  const product = productSchema.safeParse(payload)

  if (!product.success) return undefined

  const entry = imageEntrySchema.safeParse(product.data.product.images[location.imagesField])

  if (!entry.success || Number(entry.data.rev) !== location.rev) return undefined

  return String(entry.data.imgid)
}
