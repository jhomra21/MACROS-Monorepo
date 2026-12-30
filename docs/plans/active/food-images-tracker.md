# Food images

Status: in progress, 2026-11-29. Branch `feature/food-images` from `release/1.3` (6a120ce, build 48). Source plan: `food-images-and-glass-plan.md` section 1 on `origin/transfer/food-images-plan-2026-11-29` (written against 1.2; every claim re-checked on this base).

## Owner decisions

- D2: Open Food Facts front photos, credit "Photo: Open Food Facts contributors, CC BY-SA 4.0" on the detail screen, plus "Background removed" when the cutout shows, plus Settings acknowledgements.
- D3: on-device Vision cutout, quality gate, original-photo fallback.
- D4: emoji placeholder tile on every row.
- D5: keep images for all logged entries (no cap).
- D6: no food photos in the share card, widgets, or Sharing.
- D7: no user photos.
- D14: new Worker image route and rate limiter, prepared and tested locally only. Production deploy waits for the owner.
- Restaurant chains and FatSecret: placeholder, no image.

## Open Food Facts URL scheme (verified 2026-11-29)

Source: openfoodfacts.github.io "How to download product images", and live API responses for an Open Food Facts product and a Search-a-licious "nutella" query.

- Images live at `https://images.openfoodfacts.org/images/products/<barcode folder>/<name>.<rev>.<size>.jpg`.
- Barcode folder: barcode left-padded to 13 digits, split `xxx/xxx/xxx/rest`. The last group is 4 digits for 13-digit codes and may differ for other lengths.
- Selected front image name: `front_<lang>.<rev>`. Sizes in the API: `.100.jpg`, `.200.jpg`, `.400.jpg`, plus `.full.jpg`. `image_front_url` is the 400 size, `image_front_small_url` is 200, `image_front_thumb_url` is 100.
- Search-a-licious and the v2 product API both return these fields when requested.
- Key: `*****************************` (folder, name, revision; no size, no extension). Revision is part of the key, so a key's bytes never change.
- Route sizes: `thumb` = 200, `detail` = 400. The app never asks for `full`.
- OFF asks clients to fetch the right size and not the full image: the route only requests 200 or 400.

## Failure list

Worker (W):
- W1. Key with `..`, a full URL, another host, a query string, encoded slashes, or wrong shape: 400, never fetched.
- W2. Unknown size: 400.
- W3. Upstream 404: 404, cached briefly (negative cache). Superseded by W16.
- W4. Upstream returns HTML, a non-image type, or a body over 2 MB: 503, nothing cached. Superseded by W15.
- W5. Upstream stalls: 503 before the deadline, no hang.
- W6. Rate limit hit on a cache miss: 429 with Retry-After; cache hits still serve.
- W7. Product with no front image has no `imageKey`; every other field is unchanged. A hostile or malformed upstream URL yields no key. USDA, restaurant results never carry a key.
- W8. Route never logs the key together with a client identifier (it logs neither).
- W9. Upstream URL is built only from the validated key, and only on images.openfoodfacts.org (no redirect to another host is followed).
- W10. Success: immutable cache headers, correct content type, `nosniff`.
- W11. A Workers Cache hit never runs image code: only the `FoodImages` entrypoint has cache on; the default entrypoint forwards `/v2/foods/images/` to it. Config test; live check is `cf-cache-status: HIT`.
- W12. Concurrent misses for one key: one OFF fetch per location (platform request collapsing). Verified on a preview deploy, not in unit tests.
- W13. R2 hit serves without calling OFF or the rate limiter.
- W14. OFF slower than 8 s: 503 `public, max-age=20` (cacheable so Workers Cache collapses waiting requests); the fill continues in `waitUntil` (up to 28 s, inside the 30 s waitUntil allowance) and writes R2; the next request is an R2 hit. A timed-out fill writes nothing.
- W15. OFF hard failure (non-200/404, HTML, oversize, redirect): 503 `public, max-age=300`; nothing in R2.
- W16. OFF 404: 404 `public, max-age=86400`; nothing in R2.
- W17. R2 get or put throws: the request is still served from OFF; one `r2-error` line is logged.
- W18. Search, barcode, USDA and meal photo routes are never cached by Workers Cache (default entrypoint cache off).
- W19. Hedged backup: on an R2 miss the OFF CDN fetch starts as before. If it has no complete valid image after 1.2 s, or fails earlier with anything but 404, the backup starts in parallel: product JSON on `world.openfoodfacts.org` (key's barcode, `images[front_<lang>]`, `rev` must equal the key's rev) then `openfoodfacts-images.s3.eu-west-3.amazonaws.com/data/<folder>/<imgid>.400.jpg` (400 for both sizes; no 200 exists). Same 2 MB cap and magic-byte sniff, `redirect: 'manual'`, 5 s each. First valid image wins, the loser is aborted. No backup after an OFF 404. A CDN deadline (no response in 28 s) does not start a backup. 2026-12-30: 2.5 s became 1.2 s because production CDN headers took 517 ms p50 and 937 ms at most, plus about 240 ms for the body, while photos from the backup took 3.6 to 4.7 s. Not lower: Open Food Facts allows 15 product reads a minute per IP.
- W20. Rev mismatch, missing `images` entry, non numeric image id, JSON or S3 failure: no backup image, existing outcome stands (timeout 503 cached 20 s, hard failure 503 cached 300 s).
- W21. CDN image stored as before (immutable). Backup image stored under the requested size key with customMetadata `{source: 'aws-backup'}`, served `public, max-age=86400`.
- W22. R2 hit marked `aws-backup`: served with max-age=86400 and, in `waitUntil`, one OFF CDN attempt (8 s). Success overwrites the object without the marker; failure only logs. No rate limiter on the hit path.
- W23. Neither source gives an image (CDN failed or timed out, not 404) and R2 holds the other size: serve it with `max-age=300`, never copy it to the requested key. Also served at the 8 s client deadline while the fill continues.
- W24. Client answer inside the existing 8 s wait, fill inside the 28 s budget (1.2 s + 2 x 5 s), at most 2 backup requests per fill.
- W25. New log outcomes `backup-ok`, `backup-failed` (backup tried, no image, not a 404), `stand-in`, `upgrade-ok`, `upgrade-failed`; same one-line shape, no key, barcode or client. An R2 hit that upgrades logs `r2-hit` then the upgrade line.
- W26. Slow or hanging R2 write: the photo is sent as soon as it is resolved. The write never delays it, on the CDN or the backup path.
- W27. Write lost after the response: resolve plus write are in `waitUntil` from the start, so R2 holds the object once that promise settles, also when the client deadline passed first.
- W28. R2 write rejects or throws after the response: the response is intact, nothing is unhandled, and the one line is `r2-error`.
- W29. Double or missing log line: each fill logs once, after the write, also after the client deadline and with a stand-in served there. `ms` stops when the answer is ready, before the write.
- W30. Same bytes used twice: the response and the R2 object are both complete and equal in workerd (runtime QA).
- W31. Concurrent misses before the first write ends: each request gets a full photo and logs one line; the writes hold the same photo.

App (A):
- A1. Search works and rows render placeholders when the image client fails or is offline.
- A2. Logging a food while its thumbnail is loading succeeds at once.
- A3. A logged entry shows its photo after the network is off.
- A4. Old backup without `imageKey` imports; a new backup round-trips the key; the key from a hostile backup is validated before it names a file.
- A5. A 1.3 store opens with the new optional fields (lightweight migration), in app and widget.
- A6. Corrupt or zero-byte image file: treated as missing, deleted, placeholder shown.
- A7. Cutout covers almost nothing or almost everything, or Vision throws (simulator): original photo in a tile, no error.
- A8. Very tall or wide photo fits the hero frame without stretching.
- A9. Fast scrolling starts one request per key.
- A10. Accessibility text sizes: thumbnail does not push the name off screen.
- A11. VoiceOver: thumbnails hidden; row labels unchanged.
- A12. Reduce Motion: image appears without a crossfade.
- A13. Image keys map to file names by hash, never by raw path, so a key cannot escape the image directory.
- A14. Saved or logged keys survive orphan removal; unreferenced pinned images are deleted; search-only cache is bounded.
- A15. Barcode scan path carries the key too.
- A16. Meals and restaurant/USDA foods show an emoji placeholder, never a blank tile; text stays aligned.
- A17. Image files are excluded from iCloud backup.
- A18. No food photo reaches the share card, widgets, or Sharing.

## Status

Built on `feature/food-images`, not deployed. Every row above (W1 to W10, A1 to A18) has a Worker test, a unit test or a UI test; the Worker, app unit and UI results are in the evidence README on `transfer/food-images-2026-11-29`.

## Workers Cache + R2 status (2026-12-17)

Deployed 2026-12-17 (usda-proxy version 365528e4, main fe68a05c). The Cache API is gone from the image route. `FoodImages` (Workers Cache on, `cross_version_cache`) serves `/v2/foods/images/{thumb|detail}/{key}` from R2 bucket `macros-food-images` (binding `FOOD_IMAGES`, object key `off/<size>/<key>.jpg`), falling back to OFF on a miss. W11 to W18 have Worker tests; W12 (request collapsing) was checked on a temporary staging worker, since Workers with Durable Objects get no preview URLs. A 24 h check of the 503 rate and OFF image subrequests is scheduled. Rollback is version 84447a3b.

2026-12-17 client scaling (`feat/food-photo-client-scale`): photos decode with ImageIO at the display pixel size off the main actor (A6, A8 unchanged), thumbnails sit in a 16 MB byte-bounded cache keyed by size, failed fetches wait 60 s before a retry (A9 holds), and cutouts are stored as HEIC with alpha because PNG averaged 5.9x the source photo. See [evidence](../../evidence/food-photo-client/README.md).

## Backup source (2026-12-17)

Branch `feat/food-images-backup-source`, not deployed. `images.openfoodfacts.org` was unreachable for hours (connect timeout about 21 s) while `world.openfoodfacts.org` stayed up (about 0.6 s). W19 to W25 add the AWS Open Data mirror as a hedged backup; tests are in `worker/usda-proxy/tests/foodImagesBackup.test.ts`. The S3 copy is the uncropped raw upload, so it is a backup and a CDN image replaces it. W8 and W15 tests changed: the W8 hard-failure line is now `backup-failed` (the backup was tried), and the W15 late-failure test answers the backup hosts with 500. Verify on a preview deploy before release by blocking the image host.

Open before release:
- Owner approves the Worker deploy. It needs the new `FOOD_IMAGE_LIMITER` ratelimit binding (already in `wrangler.jsonc`, namespace_id 1105, 240 per 60 s) and no new secrets.
- Vision subject lifting returned no cutout on the simulator (original photo shown). Check cutout quality on a real iPhone with about 20 products.
- The privacy page (`web/src/pages/privacy.astro`) says nothing about product photos fetched through the Worker. Suggested sentence for the food search section: "Product photos for Open Food Facts results are fetched through the same Worker, which caches them; photo requests include your IP address like other food search requests."
