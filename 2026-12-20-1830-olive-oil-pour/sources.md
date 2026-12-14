# Sources

| Item | Number | Official source |
| --- | --- | --- |
| Bertolli Extra Virgin Olive Oil (barcode 0041790002256): serving size, from the label photo | 1 Tbsp (15 mL), 120 calories, 14 g fat (shown in the app frames) | https://world.openfoodfacts.org/product/0041790002256 |
| Same, 2 tablespoons (2 servings, the app's servings stepper at 2) | 2 x 120 = 240 cal (shown in the app frames) | https://world.openfoodfacts.org/product/0041790002256 |

Product and label photos: Open Food Facts contributors, CC BY-SA 4.0 (https://creativecommons.org/licenses/by-sa/4.0/). Numbers were read off the Nutrition Facts label photo. Remade 2026-12-14 into formats.md F7 (serving size vs what you eat), replacing "Is cooking spray really zero calories?", which named no audience, used no hooks.md pattern and ended on an olive oil number with no cooking-spray number. The cooking spray is dropped: the promise is about the olive oil pour. Every number is on the Bertolli label (Open Food Facts product 0041790002256, label photo image 1, https://images.openfoodfacts.org/images/products/004/179/000/2256/1.jpg, and nutrition_en.31): serving size 1 Tbsp (15 mL), calories 120, total fat 14 g. A pour is not sourced as a fixed amount, so the hook names the 2-tablespoon pour rather than claiming every free pour is 2 tablespoons; 2 tablespoons is 2 servings by the label's own serving, 2 x 120 = 240.

The app frames show real MACROS (origin/main 02637561 Debug, MACROS_UI_FIXTURE=1 demo data, MACROS_FIXTURE_PRO=1, production food search read-only through PACKAGED_FOOD_SEARCH_BASE_URL_OVERRIDE, status bar 9:41) on the media iPhone 18 Pro Max simulator, recorded 2026-12-14 by a temporary, uncommitted UI test: Today at 1310, then the camera's Choose a Photo reading the barcode on that Open Food Facts photo of the bottle's label (the Debug MACROS_FIXTURE_CAMERA_IMAGE hook hands the button the file, because the simulator's Photos picker cannot be scripted). The card reads Extra Virgin Olive Oil, Bertolli, 120 kcal for 1 serving (1 portion, 15 mL, the label's 1 Tbsp); four taps of the servings stepper (0.25 each) take it to 2 servings, 240 kcal; Log, then Logged. The camera opening, the lookup wait and idle holds are cut; nothing is sped up. The card's last 0.4 s at 1 serving (no taps, no motion) plays twice so the 120 stays readable under its caption. Label OCR on the same label photos misread the calories (25.5 kcal on the Colavita panel, nothing on Bertolli's and Great Value's single-line labels), so the barcode path is used; it returns the label's own values.

## Hook candidates (hooks.md)

1. H15: Counting calories? You're eating 2 servings in a 2-tbsp pour (chosen: M3 loss aversion, counting one serving when you poured two. 2-second test: audience, people counting calories, first two words; tension, a pour that is double what you think; specific promise, 2 servings; payoff, the app reads 120 a serving, steps to 2, and the last line says 240)
2. H15: You're eating 2 servings if you free-pour olive oil (the brief's line; dropped because no source fixes a free pour at 2 tablespoons)
3. H17: Counting calories? Nobody told me this about olive oil
4. H6: I don't care how healthy it is, measure the olive oil
5. H19: Don't make this mistake when you cook with olive oil
6. H21: There's one reason your home-cooked meals run high: the oil
7. H5: If your pan gets a splash of olive oil, watch this
8. H13: My trainer showed me how to read an olive oil label
9. H20: If you're on a deficit and cook with oil, read this
10. H16: One tablespoon or your pour: which has more calories?

## Images

| File | Owner | Licence | Source page | Image URL | Crop |
| --- | --- | --- | --- | --- | --- |
| off-0041790002256.jpg | Open Food Facts contributors | CC BY-SA 4.0 | https://world.openfoodfacts.org/product/0041790002256 | https://images.openfoodfacts.org/images/products/004/179/000/2256/front_en.29.full.jpg | none |
