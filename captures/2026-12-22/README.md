# TikTok slide-3 captures, 2026-12-22

All five: iPhone Air, UDID `844B72D7-D128-4607-AB2E-6C14B024618F`, iOS 27.0, 1260 x 2736, unmodified simulator screenshots from `tools/captures/run.sh`. Pro fixture, so no Free, Pro, price or upsell UI. Goals: 1,800 kcal, 140 g protein, 180 g carbs, 60 g fat. Every PNG was opened and read on 2026-12-22.

| File | Kind | Numbers on screen | Carbs and fat from |
| --- | --- | --- | --- |
| `2026-12-26-1830-sams-club-finds.png` | LabelScan, render panel | Member's Mark Plain Nonfat Greek Yogurt, 100 kcal, P 18, C 6, F 0, "3/4 cup (170 g) each · 170 g total" | [Sam's Club label photo](https://i5.samsclubimages.com/asr/8f89c7f4-a0e2-4955-8841-ef778ebf6810.846cb07fb493959fec3ff6eaa6694728.jpeg) |
| `2026-12-23-0800-whataburger-swaps.png` | TodayRings | Grilled Chicken Melt, 1 sandwich: 390 of 1800 kcal, P 33, C 39, F 11. No grams | [Whataburger Nutrition.pdf](https://wbimageserver.whataburger.com/Nutrition.pdf), dated March 29, 2021 |
| `2026-12-23-1200-protein-bars.png` | LabelScan, render panel | Quest Chocolate Chip Cookie Dough Bar, 190 kcal, P 21, C 22, F 9, "1 bar (60 g) each · 60 g total" | [Walmart label photo](https://i5.walmartimages.com/asr/c8f0e651-d331-423d-9941-6abfedde875f.00d7ff92154b5f7358a1dc672ad9a9e9.jpeg) |
| `2026-12-24-1200-jack-in-the-box-swaps.png` | TodayRings | Double Jack, "1 burger (313 g)": 830 of 1800 kcal, P 46, C 33, F 58 | [Jack in the Box 2026 nutrition facts PDF](https://cdn.sanity.io/files/j2jr32rk/content-production/5cbdb27f7f3cd5978732e01d566d4e11e064f0e4.pdf), dated November 2026 |
| `2026-12-29-1200-frozen-breakfast-sandwiches.png` | LabelScan, render panel | Kodiak Turkey Sausage, Egg & Cheddar Sandwich, 270 kcal, P 20, C 26, F 10, "1 sandwich (148 g) each · 148 g total" | [Kodiak label image](https://kodiakcakes.com/cdn/shop/files/705599012211_English-Muffin-Sandwich_Turkey-Sausage-Egg-and-Cheddar-Cheese_4_Believe-NFP-LOI.png) |

Calories and protein on every source match the brief.

## Deviations

- The three label shots use the render panel (a plain Nutrition Facts panel drawn from the label's numbers), not the real photo. On the real photos: Sam's read all numbers but no product name (warning); Quest read the net-carbs banner as the name; Kodiak found no name and read carbs as 0 (warnings).
- On the rendered panel behind each card, the app's Retake button covers the middle of the product name. The result card shows the full name.
- Whataburger's linked PDF is from March 2021. Check the current menu before relying on it.
- The serving gram figure for Double Jack (313 g) is the PDF's own.
- Capture hooks come from `origin/transfer/tiktok-captures-2026-12-20` plus uncommitted local fixes in the 2026-12-21 redo worktree, including a smaller render-panel font for names over 32 characters. No app code is on this branch.
