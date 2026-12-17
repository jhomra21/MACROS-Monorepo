import type { FoodImageSize } from './foodImageKey'

export type ImageType = 'image/jpeg' | 'image/webp'

export type UpstreamResult =
  | { kind: 'image'; bytes: ArrayBuffer; type: ImageType }
  | { kind: 'missing' }
  | { kind: 'failed' }
  | { kind: 'timeout' }

export type FoodImageOutcome = 'r2-hit' | 'upstream-ok' | 'upstream-404' | 'upstream-error' | 'timeout' | 'r2-error'

export interface ResponsePolicy {
  status: number
  cacheControl: string
  outcome: FoodImageOutcome
  message?: string
}

export const IMMUTABLE_CACHE_CONTROL = 'public, max-age=31536000, immutable'

const POLICIES: Record<UpstreamResult['kind'], ResponsePolicy> = {
  image: { status: 200, cacheControl: IMMUTABLE_CACHE_CONTROL, outcome: 'upstream-ok' },
  missing: { status: 404, cacheControl: 'public, max-age=86400', outcome: 'upstream-404', message: 'Image not found.' },
  failed: {
    status: 503,
    cacheControl: 'public, max-age=300',
    outcome: 'upstream-error',
    message: 'Food image is unavailable right now.',
  },
  timeout: {
    status: 503,
    // Cacheable so Workers Cache collapses waiting requests; shorter than the background fill's lifetime.
    cacheControl: 'public, max-age=20',
    outcome: 'timeout',
    message: 'Food image is unavailable right now.',
  },
}

export function responsePolicy(result: UpstreamResult): ResponsePolicy {
  return POLICIES[result.kind]
}

export function r2ObjectKey(size: FoodImageSize, key: string): string {
  return `off/${size}/${key}.jpg`
}

export function isImageType(value: string | undefined): value is ImageType {
  return value === 'image/jpeg' || value === 'image/webp'
}

export function sniffImageType(bytes: Uint8Array): ImageType | null {
  if (bytes.length > 3 && bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff) return 'image/jpeg'

  const isRiff = bytes.length > 12 && String.fromCharCode(...bytes.slice(0, 4)) === 'RIFF'

  if (isRiff && String.fromCharCode(...bytes.slice(8, 12)) === 'WEBP') return 'image/webp'

  return null
}
