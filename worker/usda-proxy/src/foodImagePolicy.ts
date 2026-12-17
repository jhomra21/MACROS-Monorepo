import type { FoodImageSize } from './foodImageKey'

export type ImageType = 'image/jpeg' | 'image/webp'

export type UpstreamResult =
  | { kind: 'image'; bytes: ArrayBuffer; type: ImageType }
  | { kind: 'missing' }
  | { kind: 'failed' }
  | { kind: 'timeout' }

export type FoodImageOutcome =
  | 'r2-hit'
  | 'upstream-ok'
  | 'upstream-404'
  | 'upstream-error'
  | 'timeout'
  | 'r2-error'
  | 'backup-ok'
  | 'backup-failed'
  | 'stand-in'
  | 'upgrade-ok'
  | 'upgrade-failed'

export type ImageSource = 'cdn' | 'backup'

export interface ResponsePolicy {
  status: number
  cacheControl: string
  outcome: FoodImageOutcome
  message?: string
}

export const IMMUTABLE_CACHE_CONTROL = 'public, max-age=31536000, immutable'

// A backup copy is the uncropped upload and a CDN image may replace it, so it must not be cached forever.
export const BACKUP_CACHE_CONTROL = 'public, max-age=86400'

export const STAND_IN_CACHE_CONTROL = 'public, max-age=300'

const BACKUP_SOURCE = 'aws-backup'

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

export function backupObjectMetadata() {
  return { source: BACKUP_SOURCE }
}

export function isBackupObject(customMetadata: Record<string, string> | undefined): boolean {
  return customMetadata?.source === BACKUP_SOURCE
}

export function imageCacheControl(source: ImageSource): string {
  return source === 'backup' ? BACKUP_CACHE_CONTROL : IMMUTABLE_CACHE_CONTROL
}

export function otherSize(size: FoodImageSize): FoodImageSize {
  return size === 'thumb' ? 'detail' : 'thumb'
}

// A CDN deadline is not an early failure: the backup would have started at the hedge delay, long before it.
export function failedBeforeHedge(result: UpstreamResult, deadlineReached: boolean): boolean {
  return result.kind === 'failed' || (result.kind === 'timeout' && !deadlineReached)
}

export function fillOutcome(result: UpstreamResult, source: ImageSource, backupTried: boolean): FoodImageOutcome {
  if (result.kind === 'image') return source === 'backup' ? 'backup-ok' : 'upstream-ok'

  return backupTried && result.kind !== 'missing' ? 'backup-failed' : responsePolicy(result).outcome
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
