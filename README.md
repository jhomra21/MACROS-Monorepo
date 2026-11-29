# Food images evidence

Feature commit: `3d49e58c`

## Validation

- Worker: 115 tests passed across 8 files.
- `FoodImageTests`: 23 tests passed.
- `FoodImagesUITests`: 3 tests passed on iPhone 17e, iOS 27.0.
- `make quality-format-check`: passed.
- Vision subject lifting did not produce a cutout on the simulator. The app displayed the original photo as designed.

The screenshots below show search results, the photo detail and credit, offline saved-photo rendering, offline search, and the no-photo fallback. They contain no raw image keys.

## Worker deployment requirements

The Worker has not been deployed. After owner approval:

- Deploy the existing `cal-macro-tracker-usda-proxy` Worker with the Hono `/v2/foods/images/:size/*` route and its `/v2/foods` search route. Keep its existing external Worker route/hostname; the change adds no separate host route.
- Publish the `FOOD_IMAGE_LIMITER` rate-limit binding from `worker/usda-proxy/wrangler.jsonc`: namespace `1105`, limit 240 requests per 60 seconds.
- Keep the existing `nodejs_compat` flag, `2026-04-06` compatibility date, other bindings, vars, and required secrets. No new secrets are required.

No production deployment or configuration change was made.

## Open release risks

- Validate Vision cutout quality on a real iPhone with about 20 products. Simulator testing only verified the original-photo fallback.
- Update the privacy page to explain that Open Food Facts product photos are fetched and cached through the Worker, and that requests include the user's IP address.
- Do not deploy the Worker until the owner approves.

## Screenshots

![Food search results](search-results.png)

![Food detail photo and credit](detail-photo.png)

![Logged photo while offline](today-offline.png)

![Offline search placeholders](search-offline.png)

![Food detail without a photo](detail-placeholder.png)
