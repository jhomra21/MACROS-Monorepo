import type { Context } from 'hono'
import type { FoodSearchDependencies, SourcePage } from './foodSearchTypes'
import { createOpenFoodFactsSource } from './foodSources/openFoodFacts'
import { createRestaurantMenusSource } from './foodSources/restaurantMenus'
import { createUSDASource } from './foodSources/usda'
import { allowSourceRequest, withinLimiterTimeout } from './foodSearchLimiter'
import type { HTTPFetcher } from './types'

export async function foodSearchDependencies(
  c: Context<{ Bindings: Env }>,
): Promise<FoodSearchDependencies> {
  const milliseconds = Number.parseInt(c.env.REQUEST_DEADLINE_MS, 10) || 8000
  // The request signal fires on a disconnect only with the enable_request_signal compatibility flag.
  const signal = AbortSignal.any([AbortSignal.timeout(milliseconds), c.req.raw.signal])
  const deadline = { signal, expiresAt: Date.now() + milliseconds }
  const cache = await caches.open('food-search-v3')
  const budget = c.env.USDA_BUDGET
  const upstreamCalls: Record<string, number> = {}

  const sourceFetcher =
    (source: string): HTTPFetcher =>
    async (input, init) => {
      upstreamCalls[source] = (upstreamCalls[source] ?? 0) + 1
      c.header('X-MACROS-Upstream-Calls', JSON.stringify(upstreamCalls))

      return fetch(input, init)
    }

  const offBudget = () => budget.get(budget.idFromName('food-search-off-v2'))

  const askBackup = (upstream: 'off' | 'usda') => () =>
    c.env.FOOD_SEARCH_BACKUP_LIMITER.limit({ key: upstream })

  return {
    deadline,
    // This is the only registry: add/remove adapters here, never in the app.
    sources: [
      createRestaurantMenusSource(),
      createOpenFoodFactsSource({
        userAgent: c.env.OPEN_FOOD_FACTS_USER_AGENT,
        fetcher: sourceFetcher('openFoodFacts'),
        allowRequest: (endpoint, trace) =>
          allowSourceRequest(
            trace,
            signal,
            () => offBudget().acquireFoodSearch(endpoint),
            askBackup('off'),
          ),
        cooldown: async (ms, endpoint) => {
          try {
            await withinLimiterTimeout(() => offBudget().cooldownFoodSearch(ms, endpoint), signal)
          } catch {
            // The upstream already refused; a broken limiter must not hold the search until its deadline.
          }
        },
      }),
      createUSDASource({
        apiKey: c.env.USDA_API_KEY,
        fetcher: sourceFetcher('usda'),
        allowRequest: (trace) =>
          allowSourceRequest(
            trace,
            signal,
            () => budget.get(budget.idFromName('usda')).acquire(),
            askBackup('usda'),
          ),
      }),
    ],
    cache: {
      async read(key) {
        const request = sourceCacheRequest(c.req.url, key)

        try {
          const response = await cache.match(request)

          return response == null ? undefined : await response.json<SourcePage>()
        } catch {
          return undefined
        }
      },
      async write(key, page, ttlSeconds) {
        c.executionCtx.waitUntil(
          cache
            .put(
              sourceCacheRequest(c.req.url, key),
              new Response(JSON.stringify(page), {
                headers: {
                  'Content-Type': 'application/json',
                  'Cache-Control': `public, max-age=${ttlSeconds}`,
                },
              }),
            )
            .catch(() => console.warn('Food source cache write unavailable')),
        )
      },
    },
  }
}

function sourceCacheRequest(requestURL: string, key: string): Request {
  const url = new URL('/v2/foods/source-page', requestURL)
  url.searchParams.set('key', key)

  return new Request(url)
}
