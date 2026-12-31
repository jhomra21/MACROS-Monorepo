import type { LimiterFailure, SourceTrace } from './foodSearchTypes'
import { awaitWithAbort } from './http'

const LIMITER_TIMEOUT_MS = 500

/** The shared limiter's own answer is final; the backup is asked only when it is slow or broken. */
export async function allowSourceRequest(
  trace: SourceTrace,
  signal: AbortSignal,
  shared: () => Promise<{ allowed: boolean }>,
  backup: () => Promise<{ success: boolean }>,
): Promise<boolean> {
  const startedAt = Date.now()
  const timeout = AbortSignal.timeout(LIMITER_TIMEOUT_MS)

  try {
    const { allowed } = await awaitWithAbort(shared(), AbortSignal.any([signal, timeout]))

    if (!allowed) trace.outcome = 'budget'

    return allowed
  } catch {
    // A cancelled or expired search says nothing about the limiter, so it must not reach the backup.
    signal.throwIfAborted()
    trace.limiterFailure = timeout.aborted ? 'limiter-timeout' : 'limiter-error'

    return await allowedByBackup(trace, trace.limiterFailure, signal, backup)
  } finally {
    trace.limiterMs = Date.now() - startedAt
  }
}

async function allowedByBackup(
  trace: SourceTrace,
  limiterFailure: LimiterFailure,
  signal: AbortSignal,
  backup: () => Promise<{ success: boolean }>,
): Promise<boolean> {
  try {
    const { success } = await withinLimiterTimeout(backup, signal)
    trace.backup = success ? 'allowed' : 'refused'

    if (!success) trace.outcome = 'backup-refused'

    return success
  } catch {
    signal.throwIfAborted()
    trace.backup = 'error'
    trace.outcome = limiterFailure

    return false
  }
}

export function withinLimiterTimeout<Value>(
  operation: () => Promise<Value>,
  signal: AbortSignal,
): Promise<Value> {
  return awaitWithAbort(
    operation(),
    AbortSignal.any([signal, AbortSignal.timeout(LIMITER_TIMEOUT_MS)]),
  )
}
