# TikTok slide-3 captures, 2026-12-21

Simulator for every PNG in this README: iPhone 17e, UDID `F976E800-DA1F-4F20-B755-DFD964E33975`, iOS 27.0, screenshots 1170 x 2532 (not the preferred 1260 x 2736). The iPhone Air (`844B72D7-...`) and iPhone 17 (`918D29B9-...`) locks in `/tmp/macros-sim-locks/` were held by other tasks, so the 17e was the fallback. PNGs are unmodified simulator screenshots from `tools/captures/run.sh` (Pro fixture, so no Free, Pro, price or upsell UI). Ring goals on Today: 1,800 kcal, 140 g protein, 180 g carbs, 60 g fat. Raw xcodebuild output and the specs are in ignored `build/evidence/2026-12-21-captures/`.

The capture hooks (`CaptureSpec.swift`, `MealPhotoMockFixtures.swift`, `DemoDataSeeder.swift`, `TikTokCaptureUITests.swift`, `tools/captures/run.sh`) come from `origin/transfer/tiktok-captures-2026-12-20` and are not committed here. Local changes, not committed: `DemoDataSeeder` leaves grams empty when a Today item has no grams (the earlier worker's tweak, copied from its worktree); the UI test finds the logged saved meal by its combined accessibility label (the Today row no longer exposes a static text per name), and the render panel uses a smaller font for names over 24 characters.

## Files

| File | Kind | Numbers on screen | Redo / new |
| --- | --- | --- | --- |
| `2026-12-25-0800-stocking-candy.png` | LabelScan, `render` panel | York Dark Chocolate Peppermint Patties, 100 kcal, P 0, C 22, F 2, "2 pieces (27 g) each · 27 g total". No warning. | redo |
| `2026-12-25-1200-kroger-meal-prep.png` | SavedMeal, logged on Today | Chicken, Broccoli & Asparagus: 301 kcal, P 42, C 18, F 12. Today ring 301 of 1800 | redo |
| `2026-12-25-1830-kfc-orders.png` | MealPhoto (KFC jpg), collapsed card | 2 Original Recipe Breasts: 780 kcal, P 78, C 22, F 42. No grams | redo |
| `2026-12-26-0800-dennys-swaps.png` | TodayRings | Fit Slam only: 450 of 1800 kcal, P 27, C 59, F 12 | unchanged |
| `2026-12-26-1200-five-ingredient-meal-prep.png` | SavedMeal, on Today | Steak, Mash & Veggies: 393 kcal, P 38, C 42, F 9 | unchanged |
| `2026-12-26-1830-sams-club-finds.png` | LabelScan, `render` panel | Member's Mark Protein Shake, 160 kcal, P 30, C 5, F 3, "1 carton (11 fl oz) each". Grams warning still shows (see deviations) | redo |
| `2026-12-27-0800-aldi-meal-prep.png` | SavedMeal, on Today | Salmon, Rice & Peas: 446 kcal, P 33, C 39, F 18 | redo |
| `2026-12-27-1200-qdoba-orders.png` | MealPhoto (Qdoba jpg), collapsed card | Chicken Queso Burrito: 1,050 kcal, P 51, C 126, F 40. No grams | redo |
| `2026-12-27-1830-burger-king-swaps.png` | TodayRings | Bacon Double Cheeseburger only: 500 of 1800 kcal, P 30, C 31, F 29 | unchanged |
| `2026-12-28-0800-dunkin-orders.png` | MealPhoto (Dunkin' jpg), collapsed card | Sourdough Breakfast Sandwich: 630 kcal, P 30, C 58, F 31. No grams | new |
| `2026-12-28-1200-whole-foods-snacks.png` | LabelScan, `render` panel | Original Beef Jerky, 80 kcal, P 11, C 7, F 1, "1 oz (28 g) each · 28 g total" | new |
| `2026-12-28-1830-olive-garden-swaps.png` | TodayRings | Shrimp Scampi only: 490 of 1800 kcal, P 29, C 52, F 18 | new |
| `2026-12-23-1830-high-protein-meals.png` | SavedMeal, on Today | Salmon, Asparagus & Rice: 467 kcal, P 34, C 38, F 19. Ring 467 of 1800 | new (Dec 23 trial post) |

Saved meals land exactly on target (301/42, 446/33, 467/34); no rounding deviation. Every PNG was opened and read on 2026-12-21.

## Sources for carbs and fat

- Kroger and Aldi meals: the per-100 g values in the task brief (chicken, broccoli, asparagus, olive oil 7 g, garlic; salmon, brown rice, peas, broccoli). Trial meal: salmon 0 / 13.42, asparagus 3.88 / 0.12, white rice cooked 28.17 / 0.28 per 100 g, as given.
- KFC: guide, 1 breast 390 kcal, 21 g fat, 11 g carbs, 39 g protein; doubled. Qdoba: 1,050 kcal, P 51, C 126, F 40 as given (guide serving weight 569 g, not shown on the collapsed card).
- Dunkin': Dunkin' nutrition guide (DD_W9), row "Sourdough Breakfast Sandwich", 1 sandwich: 630 kcal, fat 31 g, carbs 58 g, protein 30 g.
- York label (real jpg, read by eye): Total Fat 2 g, Total Carb 22 g, Protein <1 g (entered as 0), 100 kcal per 2 pieces (27 g).
- Jerky label (real jpg): 80 kcal, Total Fat 1 g, Total Carbohydrate 7 g, Protein 11 g, 1 oz (28 g).
- Olive Garden Shrimp Scampi: 490 kcal, P 29, C 52, F 18 per the spec (Dinner, page 9).
- Denny's, Burger King, steak meal: unchanged from the earlier pass (Denny's Fall Core Nutrition Guide via Wayback; bk.com menu data; USDA FoodData Central).

## Deviations and open items

- **Device size.** All on iPhone 17e (1170 x 2532), not 1260 x 2736, because the Air and iPhone 17 were locked.
- **Sam's Club still shows a warning.** The card reads "Serving grams were not confidently detected. Gram-based logging will stay disabled until you add them." The serving "1 carton (11 fl oz)" has no gram weight, and the parser only reads grams, so the warning cannot go away without putting an invented gram figure on screen. The name and serving are right and there is no serving-size warning. Decide whether to accept it or approve a gram value.
- **Candy.** Rendered panel as asked, with C 22 and F 2 from the real label. No "not confidently detected" warning.
- **Jerky.** The photo scan of the real Nutrition Facts jpg read 80 kcal, P 11, C 7, F 1, but the card showed "Food name" with a "could not detect the food name" warning, because the jpg has no product name. The PNG is therefore the render-panel fallback with the same numbers. The serving gram figure (28 g) is the label's own.
- **Meal Photo.** The estimate is the DEBUG mock fed by the spec; the AI call is not made. The tool takes grams, so KFC and Dunkin' use a 100 g placeholder internally with per-100 g values scaled to the totals; the collapsed cards show no grams. Do not use the expanded "Edit foods" view for KFC or Dunkin'. Qdoba uses 569 g.
- **Olive oil (Kroger).** 7 g at 857.1 kcal per 100 g, as specified.
- Several PNGs exceed the 2 MiB / five-image tracked guideline (13 files); the task required them.
