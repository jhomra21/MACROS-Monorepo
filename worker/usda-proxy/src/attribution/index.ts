import type { Hono } from 'hono'
import { clientKey, enforceRateLimit } from '../rateLimit'
import { parseAttributionEvent } from './eventSchema'
import { parseReportRange } from './ledgerLogic'

const MAX_BODY_CHARS = 1_024

type AttributionApp = Hono<{ Bindings: Env }>

// Deliberately no console output anywhere in this file: the request must leave no trace beyond the daily sum.
export function registerAttributionRoutes(app: AttributionApp): void {
  app.post('/v1/attribution/events', async (c) => {
    const limited = await enforceRateLimit(c.env.ATTRIBUTION_LIMITER, clientKey(c.req.raw))

    if (limited != null) return limited

    const declared = Number(c.req.header('Content-Length') ?? 0)

    if (declared > MAX_BODY_CHARS) return errorResponse('bad_input', 400)

    const text = await c.req.text()
    const receiptDay = new Date().toISOString().slice(0, 10)
    const event = text.length > MAX_BODY_CHARS ? null : parseAttributionEvent(text, receiptDay)

    if (event == null) return errorResponse('bad_input', 400)

    const ledger = c.env.ATTRIBUTION_LEDGER

    if (ledger == null) return errorResponse('upstream_failed', 502)

    try {
      const now = new Date()
      const result = await ledger.get(ledger.idFromName('global')).record(event, receiptDay)

      if (result !== 'ok') {
        const error = result === 'daily_cap' ? 'daily_cap' : 'retention_daily_cap'

        return errorResponse(error, 429, { 'Retry-After': String(secondsUntilUtcMidnight(now)) })
      }
    } catch {
      return errorResponse('upstream_failed', 502)
    }

    return new Response(null, { status: 204, headers: { 'Cache-Control': 'no-store' } })
  })

  app.get('/v1/attribution/report', async (c) => {
    const limited = await enforceRateLimit(c.env.ATTRIBUTION_LIMITER, clientKey(c.req.raw))

    if (limited != null) return limited

    const presented = c.req.header('Authorization')?.match(/^Bearer (.+)$/)?.[1] ?? ''

    // 404, not 401, so the route does not advertise itself.
    if (!await tokenMatches(presented, c.env.ATTRIBUTION_REPORT_TOKEN)) return c.notFound()

    const range = parseReportRange(c.req.query('from'), c.req.query('to'))

    if (range == null) return errorResponse('bad_input', 400)

    const ledger = c.env.ATTRIBUTION_LEDGER

    if (ledger == null) return errorResponse('upstream_failed', 502)

    try {
      const attributionLedger = ledger.get(ledger.idFromName('global'))
      const rows = await attributionLedger.report(range.from, range.to)
      const retention = await attributionLedger.reportRetention(range.from, range.to)

      return Response.json({ rows, retention }, { headers: { 'Cache-Control': 'no-store' } })
    } catch {
      return errorResponse('upstream_failed', 502)
    }
  })
}

async function digest(value: string): Promise<Uint8Array> {
  return new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(value)))
}

/** Compares fixed-length hashes with no early exit, so neither the token nor its length leaks through timing. */
async function tokenMatches(presented: string, expected: string | undefined): Promise<boolean> {
  const [left, right] = await Promise.all([digest(presented), digest(expected ?? '')])
  let difference = 0

  for (let index = 0; index < left.length; index += 1) difference |= (left[index] ?? 0) ^ (right[index] ?? 0)

  return difference === 0 && presented.length > 0 && expected != null && expected.length > 0
}

function secondsUntilUtcMidnight(now: Date): number {
  const midnight = Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate() + 1)

  return Math.ceil((midnight - now.getTime()) / 1000)
}

function errorResponse(code: string, status: number, extraHeaders: Record<string, string> = {}): Response {
  return Response.json({ error: code }, { status, headers: { 'Cache-Control': 'no-store', ...extraHeaders } })
}
