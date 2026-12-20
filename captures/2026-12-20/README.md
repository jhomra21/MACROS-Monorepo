# TikTok capture samples, 2026-12-20

Simulator: iPhone Air, UDID `844B72D7-D128-4607-AB2E-6C14B024618F`, iOS 27.0, Xcode 27.0. PNGs are the unmodified 1260 x 2736 simulator screenshots (six files exceed the 2 MiB tracked-image guideline because they are full-resolution marketing assets). All run with a Pro fixture entitlement, so no Free, Pro, price or upsell UI shows.

## Samples

| File | Kind |
| --- | --- |
| `saved-meal-detail.png` | 1. Saved meal "Chicken rice bowl" (chicken breast cooked 150 g, white rice cooked 150 g, broccoli 85 g, olive oil 5 g): name, 515.6 kcal, P 52.9, with grams per ingredient |
| `saved-meal-today.png` | 1. Same meal logged on Today in one tap of Log Meal |
| `meal-photo-result.png` | 2. Meal Photo estimate card for the plate photo (collapsed card, as first shown) |
| `meal-photo-result-expanded.png` | 2. Same card after editing salmon to 150 g through the card's own amount field: 309 kcal |
| `label-scan-result.png` | 3. Label scan: real Vision OCR of a rendered Nutrition Facts image, 190 kcal, P 4 |
| `today-rings.png` | 4. Today rings with three specified foods logged (830 kcal) |

## Rerun

1. Take the simulator lock: `mkdir /tmp/macros-sim-locks/844B72D7-D128-4607-AB2E-6C14B024618F` (stop if it exists). Release with `rmdir` when done. Never use the owner simulator 9843E820-....
2. Write a spec (format below), then from the repo root:

```sh
tools/captures/run.sh <spec.json> <out-dir> 844B72D7-D128-4607-AB2E-6C14B024618F [SavedMeal] [MealPhoto] [LabelScan] [TodayRings]
```

No kinds listed means all four. The first run builds (about 10 minutes cold); later runs take about 20 to 50 seconds per kind. It runs the UI tests in `cal-macro-trackerUITests/TikTokCaptureUITests.swift` and writes the PNGs to `<out-dir>`. Raw output belongs under ignored `build/evidence/`.

## Spec format (see spec.sample.json)

- `savedMeal`: `{name, components:[{name, grams, per100g:{kcal,protein,carbs,fat}}]}`. Seeded as foods plus a saved meal; the test opens it from Add Food recents (scrolling, no search) and taps Log Meal.
- `today`: list of `{name, serving?, grams?, kcal, protein, carbs, fat, servings?}` (nutrition per serving) logged today, replacing the demo day. `goals`: `{kcal, protein, carbs, fat}` sets the ring goals. Today history is one day, so no streak data.
- `mealPhoto`: `[{name, grams, per100g}]` is the estimate returned by the DEBUG mock; `mealPhotoImage`: absolute path of the photo shown (default: bundled plate). `mealPhotoEdits`: `[{name, grams}]` types an amount into the result card, the app's own edit path, so the card shows the post's number. Per-100 g values should be the post's sourced values.
- `label`: `{image: "/abs/label.png"}` for a real label photo, or `{render:{name, serving, calories, protein, carbs, fat}}` to draw a plain panel. The app runs its real OCR on it.

## Limits, said plainly

- The Meal Photo estimate is the DEBUG mock fed by the spec. The photo picker and live camera cannot be scripted in the simulator, so the app's UI-test hook feeds the image straight to the camera sheet (`simctl addmedia` is not used). The AI model call is not made.
- Barcode scans are not captured: the app resolves barcodes over the network (production lookup) and there is no offline fixture. Use the label route for a packaged product, or add a barcode fixture first.
- Label scan: the sample uses a rendered panel, not a photo of a real product.
- Home Screen and widget capture remain impossible (missing SimulatorKit.framework).
