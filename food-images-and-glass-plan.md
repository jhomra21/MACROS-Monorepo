# Plan: food images, glass ring arcs, and the card rim

Status: plan only. Nothing here is implemented, built, or tested.
Date: 2026-11-27. Code read from `origin/release/1.2` at `0726462`.
Audience: the owner (decisions in section 5) and the implementation workers (sections 1 to 3).

## 0. Read this first

### What the code looks like today

| Fact | Where | Why it matters |
| --- | --- | --- |
| Insights cards are flat. `InsightsCard`, `InsightsStatTile`, `InsightsWeightCard`, `StreakMilestonesCard`, and `HistoryWeekCard` all call `appCardBackground(cornerRadius:)`, which is a plain `PlatformColors.cardBackground` fill with no border. | `App/View+AppGlass.swift:13`, `Features/Insights/InsightsChartComponents.swift:23,78` | There is no custom gradient rim in the code on `release/1.2`, `main`, `feature/pro-cards-paywall`, or `feature/streak-milestones`. The only rim on the Insights screen is the system Liquid Glass edge on real glass elements: the weight notice (`InsightsWeightNoticeStyle`, `InsightsScreen.swift:204`), the range capsule, and the flex day button. Section 3 treats that system glass edge as the reference to copy. Decision D1 asks the owner to confirm. |
| The ring track is real glass: a glassed filled disc, masked to the band. The moving arc is an opaque gradient stroke. | `Shared/MacroRingSetView.swift`, `GoalProgressRing` | Section 2 extends the same disc-and-mask trick to the arc. |
| `MacroRingSetView` defaults to `usesGlassEffect: true`. Widgets, `SharingDashboardScreen`, and `SharingPersonScreen` pass `false`. The 28 pt `WeekdayMacroRingView` in History uses the default, so each week card already holds 21 glass discs. | `Features/Dashboard/MacroRingView.swift`, `CalMacroWidget/DailyMacroWidget.swift:169,228` | Glass arcs must be opt-in per call site, not a new default. |
| Macro colors come from two places. Rings and the legend use the user's palette (`MacroRingColorStorage`, app group defaults). Insights charts, `TargetReviewScreen`, and one widget shape use the fixed `MacroMetric.accentColor` (`.blue`, `.orange`, `.pink`). | `Shared/MacroMetric.swift`, `InsightsChartCards.swift:206-208`, `TargetReviewScreen.swift:155` | Tinted cards that follow the palette will sit next to charts that do not. Section 3 fixes the charts in the same pass. |
| No image field exists anywhere. `NormalizedFood` (Worker), `RemoteSearchResult`, `FoodDraft`, `FoodItem`, and `LogEntry` carry no image data. The Worker requests no image fields from Open Food Facts. | `worker/usda-proxy/src/foodSearchTypes.ts`, `openFoodFacts.ts` `SEARCH_FIELDS`, `Data/Models/*` | Section 1 adds one optional string end to end. |
| SwiftData uses no `VersionedSchema`. Models are shared source between app, widget, and tests. | `Shared/SharedModelContainerFactory.swift` | A new optional property is a lightweight migration, but the widget target compiles the same models and must build. |
| `FoodNutritionRow` is the one row view for search results, logged entries, and meals. | `Shared/FoodNutritionRow.swift`, `AddFoodRows.swift`, `Dashboard/LogEntryRow.swift` | One place to add a thumbnail. |
| The food editor already shows a scan preview image through `previewImageData`. | `Features/AddFood/FoodLogEditorSections.swift:103`, `FoodLogEditorState.swift:22` | The detail hero image goes in the same form, through the existing `leadingSections` slot of `FoodDraftEditorForm`. |
| `feature/restaurant-menus` currently points at the same commit as `release/1.2` locally. I could not read the restaurant source. | `git log feature/restaurant-menus` | The image field must be optional so that source can omit it. |

### Rules that shape every step

- Food logs stay on device. Tracking works offline with no account. Images never block logging.
- Native iOS first: do not restyle system lists, sheets, menus, or pickers.
- This plan was written on Windows. All Swift builds, simulator runs, and screenshots happen on the Mac, following `docs/development/simulator-runbook.md` (existing simulators only, directory lock, never the owner fixture `9843E820-...`).
- No production Worker deploy and no `wrangler.jsonc` binding change goes live without the owner's explicit approval.
- Evidence: raw output in ignored `build/evidence/<date>-<task>/`; tracked evidence is a README plus at most five images, 2 MiB total.
- Tests: write the failure list first (each section has one), then code. Prefer one UI test per feature that leaves screenshots as its artifact.

### Recommended order

1. Cards (section 3). Small, low risk, no data or network change.
2. Rings (section 2). Medium, starts with a prototype gate.
3. Food images (section 1). Large, needs owner decisions and a Worker deploy.

Each is its own branch and pull request. Do not mix them.

### A shared verification tool: the style gallery

Sections 2 and 3 both need to show states that are hard to reach on a simulator (Reduce Transparency, Increase Contrast, 320% ring progress, odd palette colors). Build one DEBUG-only screen for both.

- Add `Features/Settings/StyleGalleryScreen.swift`, reached from `DeveloperSettingsSection` and from a launch environment value `MACROS_FIXTURE_SCREEN=style-gallery` read in `UITestFixture`.
- The gallery renders the style views from explicit inputs, not from live system settings. This works because both sections resolve their look through a pure function (`resolve(colorScheme:contrast:reduceTransparency:...)`), and the gallery calls it with each combination.
- One UI test opens the gallery and writes screenshots to `MACROS_EVIDENCE_DIR`. That gives a repeatable artifact for every variant in one run.
- A real-setting check on a physical iPhone is still required once per feature, because the gallery proves our own fallbacks, not how system glass reacts.

---

## 1. Food images

Size: **L** overall. Worker: M. App storage and rows: M. Detail hero and cutout: M. Placeholders: S.

### 1.1 Recommendation

1. **Source.** Use Open Food Facts front photos for packaged products. USDA foods, restaurant chain foods, custom foods, and meals get a generated placeholder tile (1.5). Do not use official chain images. Treat FatSecret as "no image" until its terms are read.
2. **Transport.** The Worker returns an opaque `imageKey` per food, never a third-party URL. The app fetches bytes from a new Worker image route. The user's IP never reaches the Open Food Facts image CDN.
3. **Storage.** Images are files on device. Images that belong to a saved food or a logged entry live in Application Support and are never purged by the system, so logged entries render offline. Search-only thumbnails live in Caches.
4. **Rows.** Search results and logged entries show a 44 pt rounded thumbnail with the original photo, scaled to fill. Every row gets a tile (photo or placeholder), so text stays aligned.
5. **Detail screen.** Show the image large. Run on-device subject lifting once, cache the cutout, and show it on a neutral stage that looks the same in light and dark. If the cutout fails a quality gate, show the original photo in a rounded tile instead.

On the owner's question, "is keeping original backgrounds good enough": for row thumbnails, yes. At 44 pt the background is barely visible and cutting out every search result would cost battery for no gain. For the big detail image, no: Open Food Facts photos are taken on kitchen counters, shelves, and hands, and they look inconsistent at 200 pt. The cutout is worth it there, with the original as the fallback.

### 1.2 Alternatives considered

| Option | Good | Bad | Verdict |
| --- | --- | --- | --- |
| App loads Open Food Facts image URLs directly (`AsyncImage`) | Smallest change | Sends the user's IP and viewed products to a third party; no offline; `AsyncImage` has no disk control | Rejected on privacy and offline rules |
| Worker proxy with an opaque key (recommended) | No new party sees the user; edge cache cuts load on Open Food Facts; key is validated so the route is not an open proxy | New route, rate limiter, deploy | Recommended |
| Worker copies images into R2 | Durable, survives upstream outages | New binding and storage cost; we become a host of CC BY-SA images | Later, only if cache hit rate is poor |
| Cutout on the server (Cloudflare Images background removal, or a model in the Worker) | Same result on every device, works on the simulator, cached once for all users | Paid product, new binding, we redistribute an adapted CC BY-SA work; feature availability must be verified in Cloudflare docs | Fallback if on-device quality disappoints |
| Cutout on device with Vision (recommended) | Free, private, no server work | Quality varies by photo; likely unsupported on the simulator (verify), so UI tests cannot prove it | Recommended, with quality gate and fallback |
| No cutout, originals everywhere on a white plate | Simplest; honest about the source | Mixed look on the detail screen, which the owner asked to avoid | Acceptable as phase 1 while the cutout is built |
| Placeholder: SF Symbols | Native, tintable | Very few food symbols; most foods would share one glyph | Use only as the last fallback (`fork.knife`) |
| Placeholder: emoji tile from a keyword map (recommended) | About 120 food emoji, no licensing work, no bundle weight, consistent in light and dark | Looks casual; a few foods map poorly | Recommended for version 1 |
| Placeholder: bundled illustration set | Best look, fully owned | 150+ illustrations to commission or generate, review, and bundle | Later upgrade behind the same tile view |
| User's own photo for custom foods | Solves foods no API covers | Not re-downloadable, so it affects backup size and privacy copy; overlaps the meal photo branches | Out of scope here; decision D7 |

### 1.3 Licensing and privacy

This is engineering advice, not legal advice. The owner should confirm the licensing points.

- **Open Food Facts photos** are CC BY-SA. Required: credit, license name, and a note when the image is changed. The food screen already shows "Source: Open Food Facts" and a "View Source" link (`FoodDraftSourceSection`). Add one footnote line under the image on the detail screen: "Photo: Open Food Facts contributors, CC BY-SA 4.0" and, when the cutout is shown, "Background removed". Add the same credit to the Settings acknowledgements and the website's data sources page.
- **Share-alike.** A cutout is an adapted work. It is made and shown on the user's device and not redistributed by us, which keeps the obligation small. Keep food photos out of the daily share card, widgets, and the Sharing feature in version 1, so adapted images do not leave the device (decision D6).
- **Packaging artwork and trademarks.** Product photos show brand packaging. Showing them to identify the product the user searched for is common practice in food apps, but it is the owner's risk to accept (decision D2).
- **Restaurant chains.** Official menu photos are copyrighted. Use the placeholder tile. Do not use chain logos either.
- **FatSecret.** Its image access and caching rules depend on the plan tier. Read the terms before adding an `imageKey` for that source. Default: no image.
- **Privacy.** Image requests go to our Worker only. The Worker already sees search queries and barcodes from the same IP, so no new party and no new data category is added. The route must not log the key together with any client identifier. Open Food Facts sees only the Worker. Check whether the privacy policy and `PrivacyInfo.xcprivacy` wording about "product lookups" needs one added sentence about images.
- **On-device files** contain only public product photos keyed by product, not by user. They are still a record of what the user viewed, so store them with the default iOS file protection and exclude them from iCloud backup (they can be downloaded again).

### 1.4 Data design

One optional string travels end to end.

```
Worker NormalizedFood.imageKey?        "off/073/762/806/4502/front_en.4"
  -> RemoteSearchResult.imageKey?
  -> FoodDraftImportedData.imageKey? / FoodDraft.imageKey
  -> FoodItem.imageKey?  and  LogEntry.imageKey?   (SwiftData, optional)
  -> BackupFood.imageKey? and BackupLogEntry.imageKey?
```

- The key is the validated path stem of the upstream image, without size or extension. The Worker builds it from `image_front_url` or `image_front_small_url` after checking the host is `images.openfoodfacts.org` and the path matches a strict pattern. Verify the exact URL scheme and the available sizes (100, 200, 400, full) against the Open Food Facts image documentation before coding.
- A key, not a URL, because it is short, stable, validated on both ends, and survives a change of Worker hostname.
- The revision number is part of the key, so an image never changes for a given key. That makes every response cacheable forever.
- A food with no key renders the placeholder. `imageKey` is never required anywhere.
- `LogEntry` gets its own copy, like every other snapshot field, so a logged entry keeps its picture after the saved food is edited or deleted.
- Meals: `Meal`, `MealComponent`, and `LoggedMealComponentSnapshot` are unchanged in version 1. Meal rows use a meal placeholder tile.
- Backup: the key is a few bytes per item. Image bytes are not in the backup. After a restore, images download again when the device is online; until then rows show placeholders.

### 1.5 Placeholder tile

- `FoodPlaceholder.resolve(name:brand:source:isMeal:) -> FoodPlaceholder` is a pure function. Output: an emoji or SF Symbol name, plus a tint index.
- Lookup: tokenize the name with the existing `FoodItemSearchQuery.tokenize`, look each token up in a dictionary (about 120 entries: "banana", "rice", "chicken", "egg", "milk", ...). First match wins. No match: category fallback, then `fork.knife`.
- Tile: rounded rectangle, `PlatformColors.cardBackground` mixed with a soft neutral, emoji centered. Same in light and dark.
- The dictionary is O(1) per token. Do not scan the 3,283 common foods at render time.

### 1.6 Files

Worker (`worker/usda-proxy`):

| File | Change |
| --- | --- |
| `src/foodSearchTypes.ts` | Add `imageKey?: string` to `NormalizedFood`. |
| `src/types.ts`, `src/openFoodFacts.ts` | Add `image_front_url`, `image_front_small_url` to `SEARCH_FIELDS`, the zod schema, and `OpenFoodFactsProxyProduct`. Verify Search-a-licious returns these fields. |
| `src/foodImageKey.ts` (new) | Pure functions: `imageKeyFromOpenFoodFactsURL(url)`, `upstreamURLForImageKey(key, size)`, both with strict validation. |
| `src/normalizedFood.ts` | Set `imageKey` in `normalizeOpenFoodFactsFood`. USDA stays without. |
| `src/foodImageRoute.ts` (new) | `GET /v2/foods/images/:size/*key`. Sizes `thumb` (200) and `detail` (400). Validates key, checks Cache API, rate limits on a miss, fetches upstream with the existing user agent and a timeout, accepts only `image/jpeg` or `image/webp` under 2 MB, responds with `Cache-Control: public, max-age=31536000, immutable`. Errors: 400 bad key, 404 missing, 503 upstream. |
| `src/index.ts` | Mount the route. Also pass `imageKey` through the v1 barcode route used by the scanner, if that route returns its own shape. |
| `wrangler.jsonc` | New rate limiter `FOOD_IMAGE_LIMITER` (start at 240 per minute: a result page is 12 thumbnails). Owner approval needed before deploy. |
| `tools/runtime-qa` | New cases for the image route and the new field (mocked upstream). |
| `cal-macro-trackerTests/Fixtures/UnifiedFoodSearchParity.json` | Add `imageKey` to keep the app and Worker fixtures in step. |

App (`cal-macro-tracker`):

| File | Change |
| --- | --- |
| `Features/AddFood/RemoteSearchResult.swift` | `let imageKey: String?`; pass into `makeDraft()`. |
| `Data/Models/FoodDraftImportedData.swift`, `FoodDraft.swift`, `FoodDraftPersistence.swift`, `FoodItemImportedData.swift` | Carry `imageKey`. |
| `Data/Models/FoodItem.swift`, `LogEntry.swift` | `var imageKey: String?`. |
| `Data/Services/LogEntryRepositoryEntryMapping.swift`, `FoodItemRepositoryPersistence.swift` | Copy the key on save and log. |
| `Features/Backup/BackupDocument.swift`, `BackupImporter.swift`, `BackupExporter.swift` | Optional `imageKey` on `BackupFood` and `BackupLogEntry`. Old backups must still import. |
| `Features/Scan/Barcode/BarcodeLookupMapper.swift`, `OpenFoodFactsClient.swift`, `Data/Services/USDAProxyFood.swift` | Map the key for the barcode path. |
| `Features/FoodImages/FoodImageStore.swift` (new) | An actor. `image(for:key size:)`, `pin(key)`, `unpin`, `removeOrphans(referencedKeys:)`. Memory cache (`NSCache`), then disk, then network. One in-flight task per key. |
| `Features/FoodImages/FoodImageClient.swift` (new) | Builds the Worker URL from `RemoteFoodSearchConfiguration`; uses a `URLSession` with `urlCache = nil` so the file store is the only cache. |
| `Features/FoodImages/FoodCutoutGenerator.swift` (new) | Vision foreground mask, quality gate, HEIC-with-alpha encode. Runs off the main actor. |
| `Features/FoodImages/FoodPlaceholder.swift` (new) | Section 1.5. |
| `Features/FoodImages/FoodThumbnailView.swift`, `FoodHeroImageView.swift` (new) | The two views. Fixed frame so nothing shifts when the image arrives. |
| `Shared/FoodNutritionRow.swift` | Optional leading view slot. Check widget target membership: `Shared/` compiles into the widget, so the slot must be a generic view, and the image store must stay out of `Shared/`. |
| `Features/AddFood/AddFoodRows.swift`, `Features/Dashboard/LogEntryRow.swift` | Pass a `FoodThumbnailView`. |
| `Features/AddFood/FoodLogEditorSections.swift`, `Features/Dashboard/EditLogEntryScreen.swift`, `Features/Settings/ReusableFoodEditorScreen.swift`, `Features/AddFood/RemoteSearchSelectionScreen.swift` | Hero image as the first section through `leadingSections`, with the credit line. When `previewImageData` (the user's scan photo) exists, keep showing that instead. |
| `Data/Services/AppWarmupCoordinator.swift` | Call `removeOrphans` once per launch, after first frame, as a single event-driven task. No timer. |
| `App/UITestFixture.swift` | `MACROS_FIXTURE_FOOD_IMAGE_DIR`: a folder of images named by key, standing in for the network, following the `cameraImagePath` pattern. `MACROS_FIXTURE_FOOD_IMAGES=offline` makes the client fail. Fixture images live in `cal-macro-trackerUITests/Fixtures`, not the app bundle. |
| `cal-macro-trackerUITests/FoodImagesUITests.swift` (new) | Section 1.8. |
| Docs | `changes-log.md`, privacy wording, acknowledgements, and a short evidence README. |

### 1.7 Storage rules

- Transient: `Caches/FoodImages/thumb/<hash>.jpg`. Capped at about 50 MB, oldest first.
- Pinned: `Application Support/FoodImages/<hash>/thumb.jpg`, `detail.jpg`, `cutout.heic`. `isExcludedFromBackup = true`.
- Pin when a food is saved or an entry is logged. If the bytes are already cached, move them. If not, start a background download. The log action returns before either finishes.
- If a pinned download fails (offline), record nothing. The next time a row for that key appears while online, the store tries again. That is event-driven, not polling.
- Orphan removal: collect the set of keys referenced by any `FoodItem` or `LogEntry` (one fetch of the key column each), delete pinned folders not in the set.
- Rough size: thumbnail 10 to 15 KB, detail 30 to 60 KB, cutout 60 to 150 KB. A heavy user with 1,000 distinct products stays under about 200 MB worst case, typically far less because cutouts are only made for foods whose detail screen was opened. Decision D5 asks whether to cap this.

### 1.8 Failure list (write tests against these before the code)

Worker:
1. Key with `..`, a full URL, another host, or a query string is rejected with 400 and never fetched.
2. Unknown size is 400.
3. Upstream 404 gives 404 and is cached briefly (negative cache) so a missing image is not re-fetched on every scroll.
4. Upstream returns HTML or a 10 MB body: rejected, 503, nothing cached.
5. Upstream timeout: 503, no hang past the deadline.
6. Rate limit hit: 429 with `Retry-After`; cached images still serve.
7. A product with no front image has no `imageKey`; search results are otherwise unchanged.
8. Logs contain no key next to a client identifier.

App:
1. Search works and rows render with placeholders when the image client fails or is offline.
2. Logging a food while its thumbnail is still loading succeeds at once.
3. A logged entry shows its photo after the network is turned off.
4. Old backup without `imageKey` imports. New backup round-trips the key.
5. Store upgraded from 1.2 opens (lightweight migration) in app and widget.
6. Corrupt or zero-byte image file: treated as missing, deleted, placeholder shown.
7. Cutout mask covers almost nothing or almost everything, or Vision throws (simulator): original photo shown in a tile, no error surfaced.
8. Very tall or very wide photo: fits the hero frame without stretching.
9. Fast scrolling does not start a second request for a key already in flight.
10. Accessibility text sizes: the thumbnail does not push the food name off screen; the row still stacks.
11. VoiceOver: thumbnails are hidden; row labels are unchanged.
12. Reduce Motion: image appears without a crossfade.

### 1.9 Steps

| # | Step | Verify |
| --- | --- | --- |
| 1 | Owner answers D2 to D7. Read the Open Food Facts image docs and FatSecret terms; record URL scheme and sizes in the branch notes. | Notes cite the primary docs. |
| 2 | Worker: `foodImageKey.ts`, field in `NormalizedFood`, Open Food Facts fields. | `bun run check` in `worker/usda-proxy`; runtime QA shows `imageKey` on mocked products and none on USDA. |
| 3 | Worker: image route, cache, limiter. | Runtime QA cases for failure list items 1 to 8. `make lint-js`, `make qa-network`. |
| 4 | Owner approves; deploy to a non-production Worker environment or preview first. | `curl.exe` a known key twice; second response is a cache hit; a bad key is 400. |
| 5 | App: carry `imageKey` through models, drafts, backup, barcode path. No UI yet. | Existing unit suite passes (migration, backup round trip, search parity). Widget target builds. |
| 6 | App: `FoodPlaceholder`, `FoodThumbnailView`, row slot. Rows show placeholders only. | UI test screenshot of search and Today in light, dark, AX5. |
| 7 | App: `FoodImageClient`, `FoodImageStore`, pin on log and save, orphan removal, fixture hooks. | `FoodImagesUITests`: search shows fixture photos; log one; switch fixture to offline; Today still shows the photo. Screenshots are the artifact. |
| 8 | App: `FoodHeroImageView` with the original photo and credit line on the four editor screens. | UI test screenshot of the detail screen, light and dark. |
| 9 | App: `FoodCutoutGenerator` with quality gate and cache; hero shows the cutout when present. | Simulator: fixture supplies a pre-made cutout file to prove the layout. Real iPhone: owner or a device run checks 20 real products and records how many passed the gate. |
| 10 | Docs, privacy wording, acknowledgements, `changes-log.md`. `make quality-format-check`, `make quality-build`, full unit and UI suites. | Counts reported separately for unit and UI suites. |

Steps 2 to 4 can ship before the app work. Steps 5 to 8 give a complete feature without the cutout, so step 9 can slip without blocking a release.

### 1.10 Risks

- Open Food Facts photo quality is uneven. Some front photos are blurry or show the wrong side. The fallback and placeholder limit the damage; a "wrong photo" report path is out of scope.
- Cutout quality on flat or cluttered photos. The gate must be tuned on real photos, and the simulator probably cannot run the request.
- Open Food Facts may throttle image fetches from the Worker. Long edge caching and negative caching reduce this; R2 is the next step if needed.
- App Review and licensing: packaging artwork and the CC BY-SA credit must be visible. Keep the credit on the detail screen.
- Disk growth for heavy users (D5).
- Overlap with `feature/meal-photo-worker` and `privacy/meal-photo-ai`. Agree on one image store before either lands user photos.
- `feature/restaurant-menus` and a FatSecret source will add `NormalizedFood` producers. `imageKey` stays optional so they need no change.

---

## 2. Glass progress arc on the rings

Size: **M**. About half of it is the prototype and measurement.

### 2.1 Recommendation

Build the arc from three layers that share one arc shape, and make the bottom layer real glass.

1. **Glass underlay.** A second glassed disc per ring, tinted with the arc color, masked to the arc (trimmed stroke, round caps). This is the same disc-and-mask technique the track uses, so it avoids the edge lines that glass on a stroked path draws.
2. **Gradient wash.** The existing angular gradient stroke, drawn over the glass at reduced opacity (start near 0.6 light, 0.7 dark). Glass tint accepts one color, so the wash is what carries the user's gradient from start color to end color.
3. **Highlight.** A thin lighter stroke along the outer edge of the arc and a soft highlight on the leading cap, because the mask cuts away the glass's own edge everywhere except the ring's outer rim.

Also cut the arc out of the track's mask, so track glass and arc glass never stack. Stacked glass layers do not sample each other and look muddy.

Make it opt-in: add `progressStyle: .solid | .glass` to `MacroRingSetView`, default `.solid`. Only the dashboard hero ring passes `.glass` at first (decision D8). Small rings (64 pt compact, 28 pt weekday) keep the solid arc: a 2 to 5 pt band cannot show glass, and History would otherwise hold dozens of extra glass layers.

Why this and not a painted imitation alone: on the dashboard the rings sit on a plain background, so most of what reads as "glass" is the tint translucency, the rim highlight, and the way the material answers light and dark. Layers 2 and 3 already give most of that. The real glass underlay adds the correct material response and the system's own handling of accessibility settings. The steps below build layers 2 and 3 first, so if the glass underlay fails the performance gate, the painted version is already finished and can ship alone.

### 2.2 Alternatives

| Option | Good | Bad | Verdict |
| --- | --- | --- | --- |
| Painted arc only (translucent gradient plus highlights over the existing glass track) | Three glass layers, as today; works in `ImageRenderer`; simple | Not real material; arc and track glass overlap, so the arc color shifts with the track tint | Fallback, and the first build step |
| Real glass arc, split bands (recommended) | Real material; no stacked glass; system handles some accessibility | Six glass layers on the hero; needs measuring; highlight still hand-drawn | Recommended behind the gate |
| `glassEffect` on a trimmed stroke shape directly | Least code | Known to draw edge lines along the path and at seams (the comment in `MacroRingSetView`) | Rejected |
| One `GlassEffectContainer` around all rings | May batch rendering | Containers blend nearby glass shapes; adjacent ring bands could merge visually | Try as an experiment in step 3 with spacing 0; keep only if it measures better and looks identical |
| Metal or `Canvas` shader imitation | Full control | Custom rendering loop, far from native, high cost | Rejected |

### 2.3 Behaviour details

- **Shape.** Extract one `RingArc` shape (`trim` plus round-cap stroke, with `progress` as animatable data). Use it for the arc mask, the track's cut-out, the wash, and the highlight, so all four animate in step.
- **Animation.** `MacroDashboardRingPanel` already applies `.smooth(duration: 0.45)` on `totals` and nothing when Reduce Motion is on. Keep that. The glass discs do not change shape while the arc moves; only masks change. The discs do resize when the panel expands (269 to 321 pt), as the track does today.
- **Round caps.** They come from the stroke style in the mask. Near zero progress the arc is a dot, as today.
- **Over 100%.** Keep the current geometry (`overlapFraction`, 15% tail, head position). Lap one becomes a full glass band with the full wash. The overlapping head segment is drawn with a denser wash (about 0.9) so it reads as a second layer of the same glass, and the black head shadow drops to a soft shadow (about 0.25 opacity) because a hard black dot looks dirty under a translucent arc. The switch between the single-lap and overlap renderers at exactly 100% is already a hard switch; keep it.
- **Selected metric.** When another macro is selected, the ring's colors become secondary greys. The glass tint and wash take those greys with no extra logic.
- **Widgets, Sharing screens, share card.** `usesGlassEffect: false` call sites take the existing non-glass branch and ignore `progressStyle`. `DailyShareCardView` renders through `ImageRenderer`; confirm it stays on the solid path and its exported PNG is unchanged (the share UI test already writes that PNG).
- **Reduce Transparency or Increase Contrast.** Resolve to the current opaque arc. The track keeps its current behaviour. This is one pure function: `RingArcAppearance.resolve(style:usesGlassEffect:reduceTransparency:contrast:)`.
- **Contrast between arc and track.** A translucent arc is paler than today's solid one, most of all in dark mode. Keep the track tint clearly weaker than the arc, and compare both against today's screenshots. If the arc no longer reads at a glance, raise the wash opacity before anything else.
- **Custom palettes.** A user can pick near-white or near-black. Check both in the gallery: the highlight must not vanish on a white arc, and a black arc must still look like glass rather than a hole.

### 2.4 Files

| File | Change |
| --- | --- |
| `Shared/GoalProgressRing.swift` (new, moved out of `MacroRingSetView.swift`) | `GoalProgressRing`, `RingArc`, `RingArcAppearance`. The move keeps `MacroRingSetView.swift` readable. This file compiles into the widget too, so every glass call stays behind `#available` and `usesGlassEffect`. |
| `Shared/MacroRingSetView.swift` | New `progressStyle` parameter, default `.solid`, passed down. |
| `Features/Dashboard/MacroRingView.swift` | `MacroRingView` and `MacroDashboardRingPanel` pass `.glass`. |
| `Features/Settings/StyleGalleryScreen.swift` (new, DEBUG) | Ring states: 0, 3%, 50%, 97%, 100%, 140%, 200%, 320%; default and two custom palettes (near-white, near-black); light and dark; each fallback. |
| `App/UITestFixture.swift` | Gallery launch hook. |
| `cal-macro-trackerUITests/StyleGalleryUITests.swift` (new) | Screenshots of the gallery and of the dashboard before and after logging a food. |
| No change | `CalMacroWidget/*`, `SharingDashboardScreen`, `SharingPersonScreen`, `DailyShareCardView`. |

### 2.5 Failure list

1. Edge lines or seams appear on the arc or at the arc and track boundary.
2. Arc and track glass overlap under the round caps and show a darker lens shape.
3. Mask and wash drift apart during animation (a sliver of untinted glass at the head).
4. At 100% and at exact multiples, a seam shows at 12 o'clock.
5. Over 100%, the head overlap is invisible, so 140% looks like 100%.
6. Expanding the panel drops frames or the glass lags behind the layout.
7. Logging a food drops frames while three arcs animate.
8. Widget, Sharing screens, or the share card change appearance, or the widget fails to build.
9. Reduce Transparency or Increase Contrast leaves a pale, low-contrast arc.
10. Near-white or near-black palette colors make the arc disappear into the track.
11. The dashboard tutorial highlight (`tutorialTarget(.ringPanel)`) clips or mis-frames the new layers.
12. Tapping the ring flashes (the reason `UndimmedButtonStyle` exists).

### 2.6 Steps

| # | Step | Verify |
| --- | --- | --- |
| 1 | Move `GoalProgressRing` to its own file with no behaviour change. Add the gallery with today's look. | Gallery screenshots equal the dashboard's current look. Widget builds. Share card PNG unchanged. |
| 2 | Add `RingArc`, `progressStyle`, and the painted arc (wash plus highlight) over the existing track. | Gallery screenshots for all states. Failure items 3, 4, 5, 10. |
| 3 | Add the glass underlay and cut the arc out of the track mask. Try the container experiment. | Gallery and dashboard screenshots. Failure items 1, 2. |
| 4 | Fallbacks through `RingArcAppearance.resolve`. | Gallery shows each fallback from explicit inputs. |
| 5 | Performance gate on a real iPhone (ProMotion): record hitches with Instruments while logging a food and while expanding and collapsing the panel 10 times, for today's build, step 2, and step 3. | Step 3 ships only if it adds no visible hitching over today's build. Otherwise ship step 2 and record the numbers. Simulator frame rates are not evidence. |
| 6 | Owner review of side-by-side screenshots (today, painted, glass) in light and dark, then decide D8 and D9. | Owner picks. |
| 7 | `make quality-format-check`, `make quality-build`, unit and UI suites, real-device check with Reduce Transparency and Increase Contrast switched on in Settings. | Evidence README with at most five images. |

### 2.7 Risks

- Six glass layers that resize together during the expand animation may cost frames on older phones. The gate in step 5 decides.
- A translucent arc may make progress harder to read at a glance than today's solid arc. That is a product trade-off, not a bug; the owner should see the comparison (D9).
- Masked glass has no rim of its own, so the highlight is hand-drawn and needs tuning by eye in both modes.
- `Shared/` code compiles into the widget. A missing availability check breaks the widget build.
- iOS point releases can change how glass renders under a mask. The gallery screenshots give a quick regression check.

---

## 3. One card rim everywhere, with a macro tint

Size: **S to M**. The modifier is small; the work is migration and screenshots.

### 3.1 What "the rim" means here

As section 0 says, the Insights cards have no custom rim today. The rim the owner sees on Insights is the system glass edge on the weight notice, the range capsule, and the flex day button. This plan draws a matching rim on the opaque cards: a hairline gradient stroke that is bright where light would catch the top-left edge and fades toward the bottom-right. If the owner meant something else, D1 changes the target values but not the structure.

### 3.2 Recommendation

One modifier, one pure appearance function, same name as today so most call sites do not change.

```swift
// App/AppCardStyle.swift
func appCardBackground(cornerRadius: CGFloat, macroTint: MacroMetric? = nil) -> some View
```

- **Fill.** `PlatformColors.cardBackground`, as today. Opaque, so content stays legible and scrolling stays cheap.
- **Rim.** `RoundedRectangle(cornerRadius:style: .continuous).strokeBorder(LinearGradient(...), lineWidth: 1)`, top-leading to bottom-trailing. Starting values, to tune against a crop of the real glass notice: light mode, white at full opacity to black at 6%; dark mode, white at 28% to white at 6%. In light mode a white card on a light grey page needs the darker lower edge to show at all, and it may need a very soft shadow as well; decide that from the first screenshot.
- **Tint.** When `macroTint` is set, add a linear gradient of the palette color over the fill, top-leading to bottom-trailing: about 8% to 0% in light mode, about 12% to 2% in dark mode. Low enough that secondary text keeps its contrast for any color the user picks.
- **Accessibility.** Increase Contrast: rim becomes a solid separator-colored stroke and the tint is removed. Reduce Transparency: nothing in the card is translucent to the content behind it, so the look stays; confirm on device. Dynamic Type: the style adds no padding and no fixed sizes, so layout is untouched.
- **Palette.** Put the resolved palette in the environment once (`\.macroRingPalette`, set in `AppRootView` from the three existing `@AppStorage` keys in the app group defaults) so cards, charts, and the existing `StreakPaletteReader` users read one value and update when the user changes a color. The modifier reads the palette from the environment; call sites pass only the metric.
- **Charts.** Replace `MacroMetric.accentColor` with the palette color in `InsightsMacrosCard` (`chartForegroundStyleScale`) and `TargetReviewScreen`, so a tinted protein tile matches the protein series next to it. The widget's use at `DailyMacroWidget.swift:323` is out of scope unless the owner wants it.

The appearance is resolved by a pure function, `AppCardAppearance.resolve(colorScheme:contrast:tint:)`, which returns the rim stops and tint stops. The gallery from section 0 calls it with every combination.

### 3.3 Alternatives

| Option | Good | Bad | Verdict |
| --- | --- | --- | --- |
| Make every card real glass (`appGlassRoundedRect(interactive: false)`) | The true system rim for free | Glass belongs to the control layer in Apple's guidance, not to scrolling content; charts and text over glass lose contrast; many glass layers in long scroll views | Rejected. The owner also said the glass fill is not required |
| Keep `appCardBackground` and add a second `appCardRim` modifier | Explicit | Two calls at every site; easy to forget one | Rejected |
| A `Card { }` container view | Could own padding too | Every call site changes; padding differs per card today (12, 16, system) | Rejected for now |
| Change `appCardBackground` in place and add `macroTint` (recommended) | 14 existing call sites pick up the rim with no edit; small diff | The name says "background" while it also draws a rim; acceptable, or rename in a follow-up | Recommended |
| Tint the rim as well as the fill | Stronger macro identity | The rim stops being "the same border everywhere" | Not in version 1; easy to add later |

### 3.4 Cards to migrate

Already using `appCardBackground` (rim arrives with no call-site edit):

| Card | File | Tint |
| --- | --- | --- |
| `InsightsCard` (Calories, Macros, Nutrients) | `Features/Insights/InsightsChartComponents.swift:23` | None. The Macros card covers all three macros (D10). |
| `InsightsStatTile` (Avg Calories, Avg Protein, Avg Carbs, Avg Fat, others) | `InsightsChartComponents.swift:78`, built in `InsightsSummaryTiles`, `InsightsScreen.swift:377-416` | Protein, carbs, fat tiles get their tint. Add an optional `metric` to `InsightsSummaryTileModel` and `InsightsStatTile`. |
| `InsightsWeightCard` | `Features/Insights/InsightsWeightCard.swift:106` | None |
| `StreakMilestonesCard` | `Features/Streaks/StreakMilestonesCard.swift:30` | None |
| `HistoryWeekCard` | `Features/History/HistoryScreen.swift:94` | None |
| Onboarding cards | `BodyProfileFormScreen.swift:295,328,349,375`, `GoalSetupScreen.swift:128`, `OnboardingFlow.swift:207,359,426`, `OnboardingStreaksScreen.swift:77` | None, unless a card is a single-macro goal card: check `GoalSetupScreen` and `TargetReviewScreen` rows. |

Hand-built cards to move onto the modifier:

| Card | File | Note |
| --- | --- | --- |
| Empty log state | `App/LogEntryListSection.swift:120-121` | Replace the background plus clip with the modifier. |
| Insights locked or placeholder block | `Features/Insights/InsightsScreen.swift:369` | Uses `groupedBackground`; read the surrounding code before changing. |
| Share preview | `Features/Dashboard/ShareScreen.swift:87-88` | Has a plain `.separator` border around an image preview. Probably leave: it frames an image, not a card (D11). |
| Paywall feature and plan cards | `Features/Purchases/ProPaywallSheet.swift:249-253,433,501-506` | The accent-colored border marks the selected plan. Keep that selection border; give only unselected cards the rim (D11). |
| Dashboard macro legend columns | `Shared/MacroSummaryColumnStyles.swift` (`.dashboardCard`), `Features/Dashboard/MacroRingView.swift:274` | Read the style first. If each column has its own card background, these are the clearest single-macro cards on the main screen and should get the tint. |
| Logged entry rows in the stacked layout | `App/LogEntryListSection.swift` `interactiveEntryRow`, `Features/Dashboard/View+DashboardRows.swift` | Read first; migrate only if they draw their own card. |

Leave alone:

- Real glass surfaces, which already have the system rim: `CompactMacroSummaryView`, the dashboard control at `DashboardScreen.swift:167`, `SavedFoodDeletion.swift:143`, the tutorial panel, camera controls, bottom action bars, `InsightsWeightNoticeStyle`.
- System grouped lists and forms (Settings, the food editor's `listRowBackground`). The native-first rule says not to restyle them (D12).
- Widgets and the share card image.

### 3.5 Files

| File | Change |
| --- | --- |
| `App/AppCardStyle.swift` (new) | `AppCardAppearance`, the `ViewModifier`, and `appCardBackground(cornerRadius:macroTint:)` moved here from `View+AppGlass.swift`. |
| `App/View+AppGlass.swift` | Remove the old `appCardBackground`. The pre-iOS 26 branch of `appGlassRoundedRect` keeps its plain fill. |
| `Shared/MacroRingPalette.swift` or `App/MacroRingPaletteEnvironment.swift` (new) | Environment key. Keep it in `App/` if the widget does not need it. |
| `App/AppRootView.swift` | Inject the palette. |
| `Features/Streaks/*` (`StreakPaletteReader`) | Read from the environment instead of its own storage, if that is a clean swap; otherwise leave and note it. |
| `Features/Insights/InsightsChartComponents.swift`, `InsightsScreen.swift` | `metric` on the stat tile and its model. |
| `Features/Insights/InsightsChartCards.swift`, `Features/Onboarding/TargetReviewScreen.swift` | Palette colors instead of `accentColor`. |
| `App/LogEntryListSection.swift`, others from 3.4 | Migrate hand-built cards. |
| `Features/Settings/StyleGalleryScreen.swift` | Card section: no tint and each macro tint; default palette and two extreme palettes (near-white, near-black, strong yellow); light and dark; Increase Contrast. |
| `App/UITestFixture.swift` | `MACROS_FIXTURE_RING_COLORS=#RRGGBB,#RRGGBB,#RRGGBB` overrides the environment palette without writing to any defaults. |
| `cal-macro-trackerUITests/CardStyleUITests.swift` (new) | Screenshots below. |

### 3.6 Failure list

1. Rim invisible on white cards in light mode, or too bright and "outlined" in dark mode.
2. Rim drawn outside the card bounds and clipped by a parent, or doubled where a card is inside a clipped container.
3. Corner mismatch: the rim uses a circular corner while the fill uses a continuous one.
4. Tint with a near-black, near-white, or saturated yellow palette makes secondary text hard to read.
5. Tint does not update after the user changes a ring color in Settings, until relaunch.
6. Tinted tile color and chart series color disagree.
7. AX5 text: a card grows and the rim or tint gradient stretches oddly; text truncates where it did not before.
8. Increase Contrast still shows the faint gradient rim.
9. Nested cards (stat tiles inside a locked overlay, cards inside the paywall) get two rims.
10. Scrolling Insights or History is slower than before (each card adds one stroke and at most one gradient; it should not be).
11. Onboarding screens over a non-grouped background look wrong with the light-mode dark edge.

### 3.7 Steps

| # | Step | Verify |
| --- | --- | --- |
| 1 | Owner confirms D1 with a mock: build the gallery card section first, with three rim strengths, next to a real glass element. | Owner picks a strength from one screenshot. |
| 2 | `AppCardStyle.swift` with rim only; move the modifier. | UI test screenshots: Insights, History, Today, onboarding, in light and dark. Compare with `release/1.2` screenshots. |
| 3 | Palette environment and fixture override. Charts and `TargetReviewScreen` use the palette. | Screenshot with a custom fixture palette: chart series match the rings. |
| 4 | `macroTint` on the stat tiles, and on the legend columns if they are cards. | Screenshots with the default palette and the three extreme palettes, light and dark. |
| 5 | Migrate the hand-built cards agreed in D11. | Screenshots of each migrated screen. |
| 6 | Accessibility pass: AX5 via the content size launch argument; Increase Contrast and Reduce Transparency through the gallery's explicit inputs. | Gallery screenshots; AX5 screenshots of Insights and Today. |
| 7 | Real iPhone check with Increase Contrast, Reduce Transparency, and the largest text size set in Settings; change a ring color and confirm cards update live. | Short note in the evidence README. |
| 8 | `make quality-format-check`, `make quality-build`, unit and UI suites, `changes-log.md`. | Counts reported separately. |

### 3.8 Risks

- The target is a look the owner has in mind, and the code has no existing example of it. Step 1 exists to settle that with a screenshot before any migration.
- A rim on every card can make dense screens (four stat tiles, onboarding lists) look busy. If so, lower the rim strength globally rather than removing it per screen.
- Changing chart colors to the palette is a visible behaviour change on Insights. It is in scope because the request says cards must always follow the chosen colors, but the owner should see it called out in the pull request.
- `StreakPaletteReader` and three `@AppStorage` sites already read the palette. Moving them to the environment is optional cleanup; do not widen the diff if it is not a clean swap.

---

## 4. Shared notes for implementers

- Base branch: ask the owner (D13). `release/1.2` is at build 43 in TestFlight; these are new features and probably belong to the next version.
- Simulator work follows the runbook: lock at `/tmp/macros-sim-locks/<UDID>`, existing devices only, serial runs, UI test allowances 60 and 90 seconds.
- Dark mode in UI tests: `xcrun simctl ui <UDID> appearance dark` while holding the lock, and restore it after. Do not change other simulator accessibility settings; use the gallery's explicit inputs instead.
- Text size in UI tests: launch argument `-UIPreferredContentSizeCategoryName UICTContentSizeCategoryAccessibilityXXXL`.
- New Markdown or fixture files must not enter the app or widget bundle. Check target membership after adding files under synchronized groups.
- Project `SWIFT_VERSION` stays 5.0. Do not change concurrency settings.
- Items marked "verify" in this plan are things I could not confirm from the repository: the Open Food Facts image URL scheme and Search-a-licious image fields, Vision foreground masks on the simulator, Cloudflare server-side background removal, FatSecret image terms, and how `GlassEffectContainer` treats masked glass. Check primary docs before coding against them.

## 5. Decisions for the owner

| # | Decision | Recommendation |
| --- | --- | --- |
| D1 | Which rim do you mean? The code has no custom gradient border on Insights cards. Is the reference the system glass edge on the weight notice, range capsule, and flex day button? | Yes; confirm with the three-strength mock in section 3, step 1. |
| D2 | Accept showing Open Food Facts packaging photos, with a visible CC BY-SA credit and a "Background removed" note? | Yes, with the credit on the detail screen and in acknowledgements. |
| D3 | Detail image: on-device cutout with original as fallback, or originals only for the first release? | Cutout with fallback; ship originals first if the cutout slips. |
| D4 | Foods with no photo (USDA, restaurants, custom, meals): emoji tile now, illustration set later? Or no tile at all for those rows? | Emoji tile on every row now. |
| D5 | Keep images for every logged entry forever, or cap storage (for example, keep photos for the last 12 months of entries)? | Keep all; revisit if real usage shows large folders. |
| D6 | Keep food photos out of the share card, widgets, and the Sharing feature in version 1? | Yes. |
| D7 | Let users attach their own photo to a custom food? This overlaps the meal photo branches. | Not in this work. |
| D8 | Which rings get the glass arc: dashboard hero only, or also the compact summary, onboarding, and Sharing rings? | Hero only. |
| D9 | If the translucent arc is harder to read than today's solid arc, which wins: the glass look or legibility? | Legibility; raise the wash opacity until it reads. |
| D10 | Insights Macros card (all three macros): no tint, or a faint three-color blend? | No tint. |
| D11 | Paywall plan cards and the share preview: get the rim, or keep their current borders? | Paywall: rim on unselected cards, keep the accent border for the selected plan. Share preview: leave. |
| D12 | Do system list sections (Settings, food editor forms) count as "every card"? | No. Leave system lists native. |
| D13 | Target version and base branch for the three pull requests. | Next version, branched from the release line after 1.2 ships. |
| D14 | Approve a new Worker image route, a new rate limiter binding, and its production deploy when ready? | Approve after the preview check in section 1, step 4. |
| D15 | Should the widget's macro shapes and other fixed `accentColor` uses also follow the palette? | Separate small follow-up. |


## Owner decisions (2026-11-27)

- Card border: native iOS Liquid Glass only, no custom-drawn gradient rim and no glass fill on card backgrounds. Approach: native glassEffect masked to a thin band along the card edge (same masking technique as the ring track). Fallback if the band does not show the native edge: .glassEffect(.clear) on the card shape, reviewed with the owner before rollout. No "three strengths" mock; strength follows the system and the user's Liquid Glass setting.
- Ring arc: glass look wins over contrast (owner choice), still Today rings first and checked on a real iPhone for speed.
- Images: Open Food Facts photos OK with a visible credit line.
- Timing: next build after 44.
- Remaining questions: plan recommendations accepted by default.
