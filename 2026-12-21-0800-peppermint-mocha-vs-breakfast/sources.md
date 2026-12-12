# Sources

| Item | Number | Official source |
| --- | --- | --- |
| Egg, whole, cooked, hard-boiled (FDC 173424), 1 large (50 g) | 155 kcal per 100 g, so 77.5 cal, shown as 78 | https://fdc.nal.usda.gov/food-details/173424/nutrients |
| Bananas, raw (FDC 173944), 1 medium (118 g) | 89 kcal per 100 g, so 105 cal | https://fdc.nal.usda.gov/food-details/173944/nutrients |
| Yogurt, Greek, plain, nonfat (FDC 170894), 1 container (170 g) | 59 kcal per 100 g, so 100 cal | https://fdc.nal.usda.gov/food-details/170894/nutrients |
| Bread, whole-wheat, commercially prepared, toasted (FDC 172689), 1 slice (25 g) | 306 kcal per 100 g, so 76.5 cal, shown as 77 | https://fdc.nal.usda.gov/food-details/172689/nutrients |
| All four | 77.5 + 105 + 100.3 + 76.5 = 359 cal, shown as 360 (the slide numbers 78 + 105 + 100 + 77 also make 360) | https://fdc.nal.usda.gov/food-details/173944/nutrients |
| Starbucks Peppermint Mocha, grande | 440 cal | https://www.starbucks.com/menu/product/496/hot/nutrition |

Plain, unbranded foods, so every value is USDA FoodData Central (SR Legacy or FNDDS 2024, per 100 g, read from the FDC bulk CSV downloads on 2026-12-11), scaled by FDC's own portion weights and rounded to the nearest 10 above 100 calories. Photos are Wikimedia Commons photos of each plain food (owner and licence under Images); they show the food, not the exact amount. Starbucks values are from each product's nutrition data on starbucks.com (the menu API behind the product pages), fetched 2026-12-11; drinks are the standard recipe (2% milk, whipped cream where the recipe has it). Photos are Starbucks' own product images from those pages. F2: the answer is held to the last slide. Small calorie values (under 100) are rounded to whole calories so the four add up on screen.
Slide 3 is a real MACROS camera capture (origin/main 81deea43, Debug, MACROS_UI_FIXTURE=1 demo data, MACROS_FIXTURE_PRO=1, production Meal Photo and food search, status bar 9:41), captured 2026-12-12 on the media iPhone 18 Pro Max simulator by a temporary, uncommitted UI test. The test opens the camera sheet and taps Choose a Photo; the Debug build's MACROS_FIXTURE_CAMERA_IMAGE hook hands that button the photo, because the simulator's Photos picker cannot be scripted. Photo: wm-banana.jpg (Images table). Meal Photo found the banana; in Edit foods its match was changed from the generic USDA entry to MACROS' on-device Banana (1 medium, 118 g), so the card reads Banana, 105 kcal, matching the FDC medium banana.

## Hook candidates (hooks.md)

1. F2: Counting calories? Is a Starbucks Peppermint Mocha more than these? (chosen: the F2 shape of the Dec 13 pecan pie hook, audience named, 10 words, M1)
2. H16: Peppermint Mocha or a full breakfast, which has more calories?
3. H17: Nobody told me this about a grande Peppermint Mocha

## Images

| File | Owner | Licence | Source page | Image URL | Crop |
| --- | --- | --- | --- | --- | --- |
| wm-boiled-egg.jpg | Ramesh NG | CC BY-SA 2.0 | https://commons.wikimedia.org/wiki/File:Boiled_Egg_-_Crossection.jpg | https://upload.wikimedia.org/wikipedia/commons/a/a4/Boiled_Egg_-_Crossection.jpg | none |
| wm-banana.jpg | Evan-Amos | CC BY-SA 3.0 | https://commons.wikimedia.org/wiki/File:Banana-Single.jpg | https://upload.wikimedia.org/wikipedia/commons/8/8a/Banana-Single.jpg | none |
| wm-plain-yogurt.jpg | Alabama Extension | CC0 | https://commons.wikimedia.org/wiki/File:Plain_Yogurt.jpg | https://upload.wikimedia.org/wikipedia/commons/1/1b/Plain_Yogurt.jpg | none |
| wm-wheat-bread-slice.jpg | Famartin | CC BY-SA 4.0 | https://commons.wikimedia.org/wiki/File:2019-02-06_21_05_59_A_single_slice_of_Arnold_Whole_Grain_100%_Wheat_Bread_in_Dunn_Loring,_Fairfax_County,_Virginia.jpg | https://upload.wikimedia.org/wikipedia/commons/f/f2/2019-02-06_21_05_59_A_single_slice_of_Arnold_Whole_Grain_100%25_Wheat_Bread_in_Dunn_Loring%2C_Fairfax_County%2C_Virginia.jpg | none |
| sbux-peppermint-mocha.png | Starbucks | Starbucks's own product image from its site, credited on the card | https://www.starbucks.com/menu/product/496/hot | https://cloudassets.starbucks.com/is/image/sbuxcorp/PeppermintMocha?wid=1500&fmt=png-alpha | 977:977:304:364 |

## Logos

Logos identify the brand only; no endorsement or partnership is implied. Each is the current logo, unmodified, on a white chip.

| Brand | File | Source | Source page | Logo URL |
| --- | --- | --- | --- | --- |
| Starbucks | starbucks.svg | Starbucks website (header Siren logo) | https://www.starbucks.com/ | https://www.starbucks.com/assets/icons/siren.svg |
