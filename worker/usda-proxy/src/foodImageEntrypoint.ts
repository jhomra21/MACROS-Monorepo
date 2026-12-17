import { Hono } from 'hono'
import { WorkerEntrypoint } from 'cloudflare:workers'
import { createFoodImageApp } from './foodImageRoute'
import { clientKey } from './rateLimit'

const app = new Hono<{ Bindings: Env }>()

app.route('/v2/foods/images', createFoodImageApp(async (c) => ({
  bucket: c.env.FOOD_IMAGES,
  // Workers throw "Illegal invocation" when fetch is called as a method of another object.
  fetcher: (input, init) => fetch(input, init),
  waitUntil: (promise) => c.executionCtx.waitUntil(promise),
  limiter: c.env.FOOD_IMAGE_LIMITER,
  userAgent: c.env.OPEN_FOOD_FACTS_USER_AGENT,
  clientKey: clientKey(c.req.raw),
})))

export function serveFoodImages(request: Request, env: Env, ctx: ExecutionContext): Promise<Response> {
  return Promise.resolve(app.fetch(request, env, ctx))
}

// Workers Cache is enabled for this entrypoint only (wrangler.jsonc "exports"), so a cache hit never runs this code.
export class FoodImages extends WorkerEntrypoint<Env> {
  fetch(request: Request): Promise<Response> {
    return serveFoodImages(request, this.env, this.ctx)
  }
}
