# TikTok slide-3 captures, 2026-12-21

Simulator: iPhone 17e, UDID `F976E800-DA1F-4F20-B755-DFD964E33975`, iOS 27.0. The owner chose the 17e because the Air and iPhone 17 locks were held by other tasks. Its screen is 1170 x 2532, not 1260 x 2736 (nearly the same aspect ratio). PNGs are unmodified simulator screenshots from `tools/captures/run.sh` (Pro fixture, so no Free, Pro, price or upsell UI). Ring goals on Today: 1,800 kcal, 140 g protein, 180 g carbs, 60 g fat. Raw xcodebuild output is in ignored `build/evidence/2026-12-21-captures/`.

The capture hooks (`CaptureSpec.swift`, `MealPhotoMockFixtures.swift`, `DemoDataSeeder.swift`, `TikTokCaptureUITests.swift`) come from `origin/transfer/tiktok-captures-2026-12-20`. One local change, not committed: `DemoDataSeeder` leaves grams empty when a Today item has no grams, so Fit Slam and Bacon Double Cheeseburger show no invented gram weight.

| File | Kind | Numbers on screen |
| --- | --- | --- |
| `2026-12-25-0800-stocking-candy.png` | LabelScan (real label jpg) | York, 100 kcal, P 0 (see deviations) |
| `2026-12-25-1200-kroger-meal-prep.png` | SavedMeal, logged on Today | Chicken, Broccoli & Asparagus: 301 kcal, P 42, C 0, F 0 |
| `2026-12-25-1830-kfc-orders.png` | MealPhoto (kfc jpg) | 2 Original Recipe Breasts: 780 kcal, P 78, C 0, F 0 |
| `2026-12-26-0800-dennys-swaps.png` | TodayRings | Fit Slam only: 450 of 1800 kcal, P 27, C 59, F 12 |
| `2026-12-26-1200-five-ingredient-meal-prep.png` | SavedMeal, logged on Today | Steak, Mash & Veggies: 393 kcal, P 38, C 42, F 9 |
| `2026-12-26-1830-sams-club-finds.png` | LabelScan (real label jpg, cropped to the panel) | 160 kcal, P 30, C 5, F 3 |
| `2026-12-27-0800-aldi-meal-prep.png` | SavedMeal, logged on Today | Salmon, Rice & Peas: 446 kcal, P 33, C 0, F 0 |
| `2026-12-27-1200-qdoba-orders.png` | MealPhoto (qdoba jpg) | Chicken Queso Burrito: 1,050 kcal, P 51, C 0, F 0 |
| `2026-12-27-1830-burger-king-swaps.png` | TodayRings | Bacon Double Cheeseburger only: 500 of 1800 kcal, P 30, C 31, F 29 |

Saved meals land exactly on target (301/42, 393/38, 446/33); no rounding deviation.

## Sources for carbs and fat

- Denny's Fit Slam: Denny's Fall Core Nutrition Guide (OCT26), row "Fit Slam" 15 oz: 450 kcal, 59 g carbs, 12 g fat, 27 g protein. Read from the 2026-11-11 Wayback copy of dennys.com/sites/default/files/2026-11/OCT26FallCoreNutritionGuide.pdf, because dennys.com blocks scripted access.
- Bacon Double Cheeseburger: bk.com's own menu data (the data behind the site): 500 kcal, 31 g carbs, 29 g fat, 30 g protein. The bk.com nutrition-explorer page itself returned 404 on 2026-12-21.
- Steak meal: USDA FoodData Central values for the five ingredients, carbs and fat per 100 g from the API.

## Deviations and open items

- **Carbs and fat show 0 on Kroger, Aldi, KFC and Qdoba.** The capture spec lists only calories and protein, and the Kroger label, KFC and Qdoba guides could not be fetched (Cloudflare blocks, USDA API rate limit for broccoli, chicken and olive oil). The zeros are not real values. Do not post these four until the carbs and fat are filled in or the zeros are accepted.
- **Meal Photo weight.** The tool takes grams only. The mock estimate used 100 g internally for one combined item, with per-100 g values set so the totals are 780 and 1,050 kcal. The collapsed card in these PNGs shows no gram weight. The expanded "Edit foods" view would show 100 g, which is not the chain's serving weight (unavailable). Do not use the expanded view.
- **Olive oil (Kroger).** 1/2 Tbsp has no gram entry in the tool. I used 7 g with 857 kcal per 100 g so it adds 60 kcal.
- **Candy.** OCR on the full-bag photo reads 100 kcal, protein 0, name "York". The card also warns "Protein and Carbs were not confidently detected" because the label says <1 g. Tighter crops read worse (no calories).
- **Sam's Club.** The full photo did not parse reliably, so the scanned image is a crop of the Nutrition Facts panel from the supplied jpg. OCR names the product "Supplement you" and warns the serving size was not detected, so the card does not say "per carton".
- Nine PNGs exceed the 2 MiB / five-image tracked guideline; the task required nine.
