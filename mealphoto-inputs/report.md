# Meal Photo investigation: brand/chain items, portions, frozen-vs-prepared

Base: origin/main 864537c2 (worktree, detached). Date 2026-12-12. No app/worker code changed, nothing deployed, no simulator used. Production was called read-only (Meal Photo estimate with fresh random install IDs, ~10 scans; food search GETs). Raw responses: build/evidence/2026-12-12-mealphoto-investigation/{raw,search,jpg}/ (scripts: call.sh, search.sh, prep.swift, scratch/run.ts).

## TL;DR

1. **Brand is dropped by design, in three places.** (a) The Gemini prompt tells the model "Never infer a branded product nutrition profile from packaging" and the per-food schema has no brand/restaurant field (worker/usda-proxy/src/mealPhoto/prompt.md:1, schema.json:20-37). (b) The only brand-bearing field, product, is returned only when status is "packaged", and then foods is forced to [] (index.ts:232-236, 239-248). (c) The server resolves every food only against the bundled FNDDS generic table (index.ts:101 -> genericMatch.ts:292); the app falls back to on-device generic search (MealPhotoMatcher.swift:19-29). Restaurant menu data is only reachable through /v2/foods/search, and Meal Photo never calls it for foods with status ok.
2. **The model does not even recognise the chain item.** For the Chick-fil-A and Starbucks product images it returned status ok, product null, and generic components (English muffin / egg / cheese / grilled chicken; "Latte" 350 ml). There is nothing to key a restaurant lookup on today.
3. **491 kcal / 133 kcal creamer rows are not Meal Photo food math.** The creamer photo returns status packaged with product {brand "For Your Coffee", name "Half & Half"}; the app then runs the packaged text search (FoodCameraSheet.swift:889-927). The first two queries return 0 results; the third, "Half", returns branded USDA rows with mixed servings. The wider results include Open Food Facts rows whose serving is "100 g" (133 kcal for half & half, 200/267/500 for creamers). Those are per-100 g values shown as one portion.
4. **Frozen beats prepared by a tie-break bug in genericMatch.ts.** "frozen" is in COOKING_WORDS, so extraPenalty (genericMatch.ts:194-204) does not penalise it, and cookingAdjustment gives 0 to both candidates. Pool order then decides ("lowest fdcId on ties", :264), and "Pancakes, plain, frozen" (2708295) precedes "Pancakes, plain" (2708304). Reproduced locally, with a one-line fix verified in a scratch copy.
5. **Portions are the model's grams times a 100 g food.** The bundled FNDDS table has no portion data (genericFoodData.ts:6), the matcher always creates a "100 g" draft (MealPhotoMatcher.swift:45-46), and the amount is the model's gram estimate (120 g pancakes). The expected FDC 173453 and 175009 are SR Legacy ids. They are not in the bundled FNDDS table, and the worker's USDA search only requests Branded data (usda.ts:179).

## A. Pipeline trace

### App
| Step | Where | In -> out |
|---|---|---|
| Entry | Features/Scan/Camera/FoodCameraSheet.swift:939-957 (estimateMeal) | photo -> MealPhotoSession.scan |
| Image prep | MealPhotoImagePreparer.swift:9-27 | UIImage -> JPEG, longest side 1024, opaque (transparent PNG pixels become black), q 0.8..0.25, <= 1.5 MB |
| Request | MealPhotoClient.swift:32-68 | POST {base}/v1/meal-photo/estimate, Content-Type image/jpeg, X-MACROS-Install-ID (random UUID per install, :89-94). Debug builds on the simulator point at http://127.0.0.1:8787 unless PACKAGED_FOOD_SEARCH_BASE_URL_OVERRIDE is set (project.pbxproj:613-614). MealPhotoMockResponse launch arg short-circuits to MealPhotoMockFixtures (:33-40) |
| Parse | MealPhotoEstimate.swift:73-141 | JSON -> MealPhotoEstimate; foods only if status ok; product only if packaged. RawFood drops lowGrams/highGrams, keeps name, grams, preparation, hiddenFatLikely, volumeMl, match |
| Status routing | MealPhotoSession.swift:86-115 | non-ok -> message; packaged -> FoodCameraSheet.showPackagedSearch (:952-953) |
| Packaged search | FoodCameraSheet.swift:889-927, PackagedPhotoSearchQuery.swift:23-29, PackagedSearchRanking.swift:8 | product -> candidate queries (brand+variant+name, brand+name, name, shorter names) -> GET /v2/foods/search?q= until one returns rows; ranking puts rows with nutrition first; shows prefix(3) |
| Resolve foods | MealPhotoSession.present :142-148 | each suggestion -> serverMatch(match) ?? localMatch(name) |
| serverMatch | MealPhotoMatcher.swift:31-58 | usdaFNDDS match -> FoodDraft with servingDescription "100 g", gramsPerServing 100, per-100 g macros, cached by "usda-fndds:<id>" |
| localMatch | MealPhotoMatcher.swift:13-29 | name -> progressively shorter word suffixes against local SwiftData food search (staples) |
| Amount | MealPhotoItem.swift:50-55, 72-81 | replaceFood carries suggestion.grams (or edited grams) when the food is gram-loggable; volume-only (grams nil) leaves amount nil, so the review asks the user (MealPhotoItemSection.swift:119-123) |
| Math | MealPhotoItem.swift:40-43 -> NutritionMath.consumedNutrients | deterministic per-100 g x grams |

### Worker (worker/usda-proxy)
| Step | Where | Notes |
|---|---|---|
| Route | src/mealPhoto/index.ts:59-111 | validates install ID, JPEG, size, rate limit (MEAL_PHOTO_LIMITER 20/min), daily cap 100/install (dailyCounter.ts:3) |
| Model call | index.ts:147-199 | gemini-3.5-flash-lite, responseMimeType JSON + responseJsonSchema (schema.json), 20 s deadline, one retry on 429/503 |
| Prompt | src/mealPhoto/prompt.md:1 (compiled by prompt.ts) | asks for name, grams, low/high, preparation, hiddenFat, volumeMl, genericName (USDA FNDDS style); status packaged "when a packaged item is identifiable"; "Never infer a branded product nutrition profile from packaging" |
| Schema | schema.json:20-37 | per food: name, grams, lowGrams, highGrams, preparation, hiddenFatLikely, volumeMl, foodKey, genericName. Top level: status, product {brand,name,variant,size}. No brand/restaurant/count/serving fields per food |
| Sanitize | index.ts:209-248 | foods capped 15, grams clamped 3000; packaged/not_food/unclear force foods []; product kept only for packaged. genericName is consumed then stripped from the response (index.ts:101) |
| Generic match | src/mealPhoto/genericMatch.ts:241-301, data genericFoodData.ts (5186 FNDDS rows, per 100 g, no portions) | tries genericName, then name; head-noun pool, token coverage >= 0.5, score = 8*coverage - 0.3*extras + bigrams + head bonus + cooking adjustment; strict ">" so first row in pool wins ties |
| Food search (separate, not used by Meal Photo) | foodSearchRoute.ts:12-60 -> unifiedFoods.ts -> foodSourceRegistry.ts:41-59 (restaurantMenus, Open Food Facts, USDA Branded) -> foodSearchMerge.ts:12-34 | restaurant rows are boosted only when the query names a chain (foodSearchMerge.ts:38, restaurantMenus.ts:107-123). Without a chain name a restaurant hit needs >= 2 specific tokens (restaurantMenus.ts:157-160), so "latte" returns none and "egg white grill" works |
| Restaurant data | foodSources/restaurantMenuData/*.ts (13 chains), row = [name, serving, grams, kcal, P, C, F, ...]. Chick-fil-A "Egg White Grill" 172 g 300 kcal P27 (chickFilA.ts:61); Starbucks "Caff\u00E8 Latte" "Grande 16 fl oz" grams null 190 kcal (starbucks.ts:14) | |

## B. Where the brand is dropped (evidence)

Request shape identical to the app (call.sh): POST image/jpeg + X-MACROS-Install-ID to production. Images prepared like MealPhotoImagePreparer (prep.swift). The Wikimedia images were fetched from the URLs in each sources.md; CFA and Starbucks PNGs from the listed chick-fil-a.com / cloudassets.starbucks.com URLs. The original fixture files are not on the branch, so inputs are equivalent, not byte-identical.

Case 1, cfa-egg-white-grill.png (raw/cfa-black.run1.json, cfa-white.run1.json, cfa-black.run2.json). status ok, product null.
- Run 1 (black background, as the app draws): English muffin 57 g toasted -> "Muffin, plain" (2707841, 374 kcal/100 g, wrong: a sweet muffin); Grilled chicken breast 85 g -> "Chicken breast, grilled without sauce, skin eaten"; Egg white 33 g; Cheese slice 21 g -> "Cheese, Cheddar".
- White background and run 2 vary (Muffin, English; Egg whole fried; American cheese). Output is not stable between runs. Black vs white backgrounds from transparent PNGs also changes results, so the preparer's opaque black fill matters for product shots.
- No brand/restaurant anywhere; no restaurant lookup is attempted. The restaurant row exists and is returned by GET /v2/foods/search?q=egg white grill as item 1 (restaurantMenus | Egg White Grill | Chick-fil-A | 1 serving (172 g) | 300 kcal) (search/q0.json).

Case 2, sbux-caffe-latte.png (cropped and full; raw/sbux-*.json). status ok, product null. One food: "Latte", grams null, volumeMl 350, preparation "steamed with milk and foam", matched "Coffee, Latte" (2710386, 43 kcal/100 g). Because grams is null, the item has no amount (MealPhotoItem.swift:50-55, ItemSection note "About 350 ml. Enter how much you had."). That matches the report. Food search: "caffe latte" and "starbucks caffe latte" return Starbucks "Caff\u00E8 Latte | Grande 16 fl oz | 190 kcal" as item 1; "latte" returns none (needs 2 tokens or a chain).

Case 3, creamer cups photo (raw/creamer.run1.json). status packaged, foods [], product {brand "For Your Coffee", name "Half & Half", variant "Grade A, Ultra-Pasteurized, Homogenized, 10.5% Butterfat"}. The app builds queries via PackagedPhotoSearchQuery.candidates and tries them in order (search/q6, q7, q8):
- "For Your Coffee Half Grade A Ultra-Pasteurized Homogenized 10.5 Butterfat": 0 results (the worker needs every word to match).
- "For Your Coffee Half": 0 results.
- "Half": 12 results, all USDA Branded, e.g. Land O'Lakes "1 Creamer" 10 kcal, Big Y "2 Tbsp" 40, Anderson Dairy "1 cup" 310.
- Related searches show the 133/100/491-type values: "half half" returns Open Food Facts rows "Half & Half | 100 g | 133 kcal" (Kroger, Borden, Lucerne, Fresh Market...) and "creamer" returns "Creamer | 100 g | 200/500/267/133". These per-100 g rows (serving "100 g", gramsPerServing 100) are presented as a single portion. I could not reproduce the exact 491 (it depends on which packet photo and query returned which page; the packet photo was not available), but each number of this type is a 100 g OFF row or a "1 cup" USDA row. The sources.md note confirms the creamer photos took the packaged route, not the food route.

Case 4, pancake photos (raw/pancake-stack.*, pancake-syrup.run1.json). status ok. "Pancakes" 120 g (range 100-140), preparation "cooked", matched "Pancakes, plain, frozen" (2708295, 233 kcal/100 g) -> 280 kcal. Reproduced on both runs and both photos. Other items fine (strawberries, blueberries, syrup "Syrup, NFS", butter).

Matcher ties (scratch/run.ts, runs the repo's genericMatch.ts):
    genericName "Pancakes, plain"              -> Pancakes, plain, frozen 233   (plain = 2708304, 282 kcal exists)
    genericName "Pancakes, plain, cooked"      -> Pancakes, plain, frozen 233
    genericName "Pancakes, plain, prepared from recipe" -> Pancakes, plain, frozen 233
    genericName "Pancakes" / null              -> Pancakes, NFS 282
The response strips genericName, so I cannot see the model's exact genericName; any "Pancakes, plain..." variant gives frozen.

## C. Portions

- Meal Photo: amount = model grams (index.ts:223) -> app carries it into a "100 g" draft (MealPhotoMatcher.swift:45-46, MealPhotoItem.swift:72-81). The model estimates a whole-stack mass (120 g) with no count; there is no household unit. 120 g x 2.33 = 280 kcal. The expected 77 g / 175 kcal (SR Legacy 175009, 1 pancake 6") is a household portion that the bundled data does not have. FNDDS itself ships food_portion.csv, but generateGenericFoods.ts reads only food.csv, survey_fndds_food.csv, food_nutrient.csv and drops portions.
- Volume-only drinks keep no amount by design (never invent grams for a volume-only serving). That is correct for generic FNDDS, but a chain row with its own serving ("Grande 16 fl oz", grams null) could be logged as 1 serving without any grams claim.
- Packaged flow: PackagedSearchRanking (:8) puts rows with nutrition first, and nothing penalises "100 g" servings or a mismatched unit scale; prefix(3) shows them as the options. OFF rows are per 100 g with serving "100 g" and gramsPerServing 100; the user logs 1 serving = 100 g = 133 kcal of half & half instead of 1 tbsp.
- Frozen vs prepared: see tie bug above. Root cause genericMatch.ts:197-200 (extraPenalty skips every COOKING_WORDS entry, including PRESERVATION_WORDS) plus cookingAdjustment :206-217 only handles "processed" for produce. Scratch fix: count preservation words as extras unless requested (change the skip condition to COOKING_WORDS.has(token) && !PRESERVATION_WORDS.has(token)). Results: Pancakes, plain -> 282 (plain, prepared); rice, chicken, corn, canned tuna unchanged (scratch/run.ts output).

## D. Proposed fix

Order by value/risk: (3) first (tiny, deterministic), (2), then (1).

### D3. Prepared over frozen (worker, tiny)
- genericMatch.ts: in extraPenalty, do not skip PRESERVATION_WORDS unless the query contains them (query.has already handles that). One-line change, plus extend cookingAdjustment so a cooked/grilled/baked/prepared query penalises processed candidates for non-produce too (-1) so "frozen"/"canned"/"dried" lose when the photo shows a cooked dish. Also add "prepared" and "homemade" to ACCEPTED_COOKING mapping to ["cooked", "prepared", "from recipe"] so FNDDS "Pancakes, plain" style rows score. Check FNDDS naming: plain rows have no cooking token, so the preservation penalty is what decides.
- Prompt: add one sentence: "Describe the food as eaten, not as sold: do not use frozen, canned or dried unless the package or food is clearly that."
- Tests: bun test cases in worker/usda-proxy/tests (new genericMatch test file) with the table above; golden tests across a sample of ~200 genericNames comparing old/new picks (diff report) to catch regressions.
- Size: ~20 lines + tests. Server deploy required.

### D2. Portions: one visible item, household serving, no per-100 g singles
1. Data: extend scripts/generateGenericFoods.ts to read food_portion.csv (FNDDS) and emit per-food portions [{label, grams}] (e.g. "1 pancake (6 in)", 77 g; "1 tbsp", 15 g). Keep the existing row layout and add a separate portions map (genericPortionData.ts) so genericFoodData.ts stays unchanged. Missing portions stay missing.
2. Response: add match.portions (up to 3, labelled, with grams from FDC only) to the Meal Photo match. Add model fields count (number of distinct countable items visible, null if not countable) and unit hint (e.g. "pancake", "tbsp"), optional. Keep "grams" for mass.
3. App: MealPhotoMatcher.serverMatch builds the draft with the first portion as servingDescription/gramsPerServing (not "100 g") and MealPhotoItem sets amount = count (servings) when a portion exists and count is known, else the model's grams for weighable foods. No portion and no count: unchanged behaviour (grams from model, user editable). Volume-only with no portion: keep amount nil and ask (invariant).
4. Packaged search: in showPackagedSearch/PackagedSearchRanking, demote rows whose serving is "100 g"/"100 ml" or whose servingDescription equals the per-100 basis when another row has a household serving; never show per-100 g as the default portion; prefer rows whose calories-per-serving is plausible vs gramsPerServing. For product names the model labelled as a creamer/half & half, also add a generic fallback query (e.g. name only plus "Half" fixes already work); the main failure is ranking, not recall. 
5. Do not use SR Legacy ids from the sources doc; they are not in FNDDS. If those exact SR values are wanted (173453, 175009), bundle an SR Legacy subset with portions in the same generator (public domain) instead of calling USDA live.
- Size: generator + data ~medium (data file +~3-5k lines or a compact JSON), worker ~60 lines, app ~80 lines + tests. Server data change needs deploy; app needs a release for the amount/serving change, but old apps keep working because new fields are optional.

### D1. Chain/brand items resolve to restaurant menu data first
1. Model: add optional per-food field restaurant (chain name or null) and menuItem (the item's menu name or null), and tell the model to fill them only when the chain is visible in the photo (logo, packaging, distinctive product) or the item is a recognisable menu item. For chain product shots like the two photos, the model may also need a top-level hint; test both with the prompt (see Risks).
2. Server: new step in mealPhoto/index.ts after sanitize: if restaurant or menuItem is present, query the existing restaurantMenus source in-process (createRestaurantMenusSource().search(query)) with "<chain> <menuItem>" first, then menuItem alone (>= 2 tokens). Do not call Open Food Facts or USDA from this endpoint. Return match.source "restaurantMenus" with servingDescription, gramsPerServing (if the menu gives grams), per-serving macros, and keep the FNDDS match as an alternative (alternates: [..]). Deterministic ranking: reuse rankMatches (restaurantMenus.ts:188) and require every query token to match.
3. Multi-component chain items (muffin + chicken + egg + cheese, which is one Egg White Grill): when a menuItem is found, the server should collapse the food list into one entry named by the chain item and mark the generic components as alternates, otherwise the user sees four rows plus the chain row. If the chain item score is below threshold, do not collapse.
4. App: MealPhotoSuggestedFood gains match.source restaurantMenus / servings; MealPhotoMatcher.serverMatch builds a draft from per-serving values (servingDescription "1 serving (172 g)" or "Grande 16 fl oz", gramsPerServing may be nil) and MealPhotoItem sets amount = 1 serving when the match is a chain row (deterministic: per-serving x servings). The item title shows the chain name ("Chick-fil-A Egg White Grill") with the generic row available through the existing "Change food" button (alternates list). A grams-null chain row is a servings-only food; the existing note ("No gram weight for this food. Choose servings.") is replaced for chain rows by the menu serving text.
5. Alternative cheaper app-only variant: after a scan, if the model sets restaurant/menuItem, the app calls the existing /v2/foods/search with "<chain> <menuItem>" and puts the first restaurantMenus result first. Keeps the Meal Photo response small but adds a second request and a failure path (offline: fall back to the generic rows, which is already the behaviour). I prefer the server step (one request, deterministic, testable) but the app-only variant avoids a worker deploy for the matching part (the model fields still need a deploy).
- Size: prompt+schema+zod ~30 lines; server lookup ~80 lines; app model/matcher/section ~120 lines; tests below.

### Risks
- Model hallucinating a chain: require chain visible (logo, branded packaging) in the prompt; require exact menu row match on all tokens; otherwise ignore; show chain row as an editable suggestion with the generic alternative one tap away.
- Prompt change affects all scans; evaluate on the existing worked set (cranberries, banana, saltines, yogurt, cinnamon roll, label scans) before and after.
- Model non-determinism: the same CFA image gave different foods across runs, so a prompt change must be evaluated on several runs per image.
- The "never infer branded nutrition from packaging" rule: the chain row comes from the bundled official menu table, not from the model; keep this boundary and update the prompt text/docs/privacy copy accordingly.
- Black background for transparent PNG product shots (preparer): consider white fill so product images look like photos to the model.
- Per-100 g demotion could hide the only available result; keep it as a sort key, not a filter.
- Portion data adds licence/size questions: FNDDS is public domain; keep file size small.
- Old app versions ignore new fields; the server must remain backward compatible (it is, if match stays shape-compatible: new fields optional).

### Tests
- Worker (bun test, tests/mealPhoto.test.ts and new genericMatch/portion tests): preservation tie-break table; restaurant lookup with stubbed Gemini JSON (egg white grill, caff\u00E8 latte, no chain, wrong chain); portions mapping; schema acceptance of old and new model output. No network.
- App E2E (existing pattern, MealPhotoUITests.swift with MealPhotoMockResponse + MACROS_FIXTURE_CAMERA_IMAGE and the MealPhotoMockFixtures dictionary): add fixtures chain-egg-white-grill (restaurantMenus match with alternate), chain-caffe-latte (Grande, grams null, 1 serving), pancakes-prepared-one-serving (portion 1 pancake 77 g), creamer-tbsp. Assert the primary row title, the kcal (300, 190, 175, 38), that the alternate appears behind Change food, and that a volume-only generic latte still asks for a quantity. Produce screenshots in build/evidence per the evidence policy.
- Packaged-search ranking: a Swift unit-level case is not needed; cover it via the existing "packaged store brand" UI test pattern with stubbed search page (MACROS_FIXTURE_FOOD_SEARCH) containing a 100 g row and a 2 Tbsp row.
- Final check against production only after owner-approved deploy: the 4 photos via call.sh.

### Server vs app
- Server (needs owner-approved deploy): D3 entirely; D1 steps 1-3; D2 steps 1-2 data/schema and the packaged ranking inputs.
- App: D1 steps 4-5 (draft/section), D2 steps 3-4 (serving/amount, packaged ranking demotion).
- Order: D3 (worker only) -> D2 data+response -> D1 server+app together. Old apps keep working throughout.

### Rough size
D3: 0.5 day. D2: 2 days (data generation + app). D1: 2-3 days (prompt evaluation dominates).

## Notes
- I did not run the simulator, so no app log was captured; evidence is production HTTP plus a local run of the repo's matcher.
- Photos for slide 3 on origin/transfer/tiktok-third-slot are not committed (only 01-08.jpg slides), so equivalent source images were refetched.
- genericName is stripped from the response (index.ts:101), so the model's USDA-style name cannot be seen from outside; add it to a debug/feedback field (or log) before tuning.
