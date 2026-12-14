# Sources

| Item | Number | Official source |
| --- | --- | --- |
| Honey Nut Cheerios, 27.2 oz box (barcode 0016000124950): serving size, from the label photo | 1 cup (37 g), 140 calories (shown in the app frames) | https://world.openfoodfacts.org/product/0016000124950 |
| Same, 2 cups (2 servings, the app's servings stepper at 2) | 2 x 140 = 280 cal, cereal only (shown in the app frames) | https://world.openfoodfacts.org/product/0016000124950 |

Product and label photos: Open Food Facts contributors, CC BY-SA 4.0 (https://creativecommons.org/licenses/by-sa/4.0/). Numbers were read off the Nutrition Facts label photo. formats.md F7 (serving size vs what you eat), the label-truth format of the 535-view chip-bag video. Every number is on the General Mills Honey Nut Cheerios label (Open Food Facts product 0016000124950, nutrition_en.46, https://images.openfoodfacts.org/images/products/001/600/012/4950/nutrition_en.46.full.jpg): about 21 servings per container, serving size 1 cup (37 g), 140 calories (210 with 3/4 cup skim milk, not used). A normal bowl is not sourced as a fixed amount, so the hook names the 2-cup bowl; 2 cups is 2 servings by the label's serving, 2 x 140 = 280, cereal only. The brand is named only in the caption, so no logo is shown; the box in the photo carries it.

The app frames show real MACROS (origin/main 02637561 Debug, MACROS_UI_FIXTURE=1 demo data, MACROS_FIXTURE_PRO=1, production food search read-only through PACKAGED_FOOD_SEARCH_BASE_URL_OVERRIDE, status bar 9:41) on the media iPhone 18 Pro Max simulator, recorded 2026-12-14 by a temporary, uncommitted UI test: Today at 1310, then the camera's Choose a Photo reading the barcode on an Open Food Facts photo of the same box (image 5, https://images.openfoodfacts.org/images/products/001/600/012/4950/5.jpg, Open Food Facts contributors, CC BY-SA 4.0; the Debug MACROS_FIXTURE_CAMERA_IMAGE hook hands the button the file). The card reads Honey Nut Cheerios, 140 kcal, 1 cup (37 g) each; four taps of the servings stepper take it to 2 servings, 74 g, 280 kcal; Log, then Logged (2 servings, 280 kcal). The camera opening, the lookup wait and idle holds are cut; nothing is sped up. The card's last 0.4 s at 1 serving (no taps, no motion) plays twice so the 140 stays readable under its caption. The payoff line holds the 280 to the end; the app frames show it as the logged total, as the format asks.

## Hook candidates (hooks.md)

1. H15: Counting calories? You're eating 2 servings in a 2-cup bowl (chosen: M3 loss aversion, logging one serving for a bowl of two. 2-second test: audience, people counting calories, first two words; tension, a bowl that is double the label; specific promise, 2 servings; payoff, the app reads 140 a cup, steps to 2, and the last line says 280)
2. H17: Counting calories? Nobody told me this about a cereal bowl
3. H6: I don't care how healthy the box looks, measure the cereal
4. H19: Don't make this mistake when you pour cereal
5. H21: There's one reason your breakfast runs over: the bowl
6. H13: My trainer showed me how to read a cereal serving
7. H5: If cereal is your quick breakfast, watch this
8. H20: If you're on a deficit and eat cereal, read this
9. H16: One cup or your bowl: which has more calories?
10. H12: Years of pouring cereal and I just checked the serving

## Images

| File | Owner | Licence | Source page | Image URL | Crop |
| --- | --- | --- | --- | --- | --- |
| off-0016000124950.jpg | Open Food Facts contributors | CC BY-SA 4.0 | https://world.openfoodfacts.org/product/0016000124950 | https://images.openfoodfacts.org/images/products/001/600/012/4950/front_en.44.full.jpg | none |
