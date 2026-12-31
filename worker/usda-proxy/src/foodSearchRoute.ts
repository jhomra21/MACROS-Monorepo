import { Hono } from 'hono'
import type { Context } from 'hono'
import type { FoodSearchDependencies, NormalizedFood, SourceTraces } from './foodSearchTypes'
import { searchUnifiedFoods, UnifiedSearchError } from './unifiedFoods'
import { normalizedFoodQuery } from './foodSearchCursor'

export function createFoodSearchApp(
  dependencies: (c: Context<{ Bindings: Env }>) => Promise<FoodSearchDependencies>,
  rateLimit?: (c: Context<{ Bindings: Env }>) => Promise<Response | null>,
) {
  const app = new Hono<{ Bindings: Env }>()
  app.get('/search', async (c) => {
    c.header('Cache-Control', 'no-store')
    const startedAt = Date.now()
    const sources: SourceTraces = {}

    const log = (results: NormalizedFood[]) =>
      logSearch(results, sources, c.req.query('cursor') == null, Date.now() - startedAt)

    try {
      const url = new URL(c.req.url)

      if ([...url.searchParams.keys()].some((key) => key !== 'q' && key !== 'cursor'))
        throw new UnifiedSearchError(400)
      normalizedFoodQuery(c.req.query('q') ?? '')
      const limited = await rateLimit?.(c)

      if (limited != null)
        return new Response(JSON.stringify({ error: 'Try again' }), {
          status: limited.status,
          headers: {
            'Content-Type': 'application/json',
            'Cache-Control': 'no-store',
            'Retry-After': limited.headers.get('Retry-After') ?? '60',
          },
        })

      const result = await searchUnifiedFoods(
        { query: c.req.query('q') ?? '', cursor: c.req.query('cursor') },
        await dependencies(c),
        sources,
      )

      if (result.degradedSources.length > 0)
        c.header('X-MACROS-Skipped-Sources', result.degradedSources.join(','))
      log(result.results)

      return c.json({ query: result.query, results: result.results, nextCursor: result.nextCursor })
    } catch (error) {
      const status = error instanceof UnifiedSearchError ? error.status : 503

      if (status === 503) log([])

      return new Response(JSON.stringify({ error: 'Try again' }), {
        status,
        headers: { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' },
      })
    }
  })

  return app
}

// Counts, reasons and times only: never query text, barcodes, cursors, addresses or upstream URLs.
function logSearch(
  results: NormalizedFood[],
  sources: SourceTraces,
  firstPage: boolean,
  totalMs: number,
) {
  console.info(
    JSON.stringify({
      phase: 'unified-food-search',
      count: results.length,
      contributions: results.reduce<Record<string, number>>((counts, item) => {
        counts[item.source] = (counts[item.source] ?? 0) + 1

        return counts
      }, {}),
      skippedSources: Object.entries(sources).flatMap(([id, { outcome }]) =>
        outcome === 'cache' || outcome === 'fetched' ? [] : [id],
      ),
      sources,
      firstPage,
      totalMs,
    }),
  )
}
