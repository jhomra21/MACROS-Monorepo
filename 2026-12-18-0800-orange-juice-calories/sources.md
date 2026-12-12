# Sources

| Item | Number | Official source |
| --- | --- | --- |
| Orange juice, raw (FDC 169098), 1 cup (248 g) | 45 kcal per 100 g, so 112 cal, shown as 110 | https://fdc.nal.usda.gov/food-details/169098/nutrients |
| Same, 16 oz (2 cups, 496 g) | 223 cal, shown as 220 | https://fdc.nal.usda.gov/food-details/169098/nutrients |
| Oranges, raw, all commercial varieties (FDC 169097), 1 fruit (131 g) | 47 kcal per 100 g, so 62 cal, shown as 60 | https://fdc.nal.usda.gov/food-details/169097/nutrients |

Plain, unbranded foods, so every value is USDA FoodData Central (SR Legacy or FNDDS 2024, per 100 g, read from the FDC bulk CSV downloads on 2026-12-11), scaled by FDC's own portion weights and rounded to the nearest 10 above 100 calories. Photos are Wikimedia Commons photos of each plain food (owner and licence under Images); they show the food, not the exact amount.
Slide 3 is a real MACROS camera capture (origin/main 81deea43, Debug, MACROS_UI_FIXTURE=1 demo data, MACROS_FIXTURE_PRO=1, status bar 9:41), captured 2026-12-12 on the media iPhone 18 Pro Max simulator by a temporary, uncommitted UI test: a nutrition label scan. The test taps the shutter; the Debug build's MACROS_FIXTURE_CAMERA_CAPTURE_IMAGE hook hands the shutter the label photo, because the simulator has no camera. Label photo: Open Food Facts, Tropicana Pure Premium Orange Juice Original No Pulp, barcode 0048500202746 (https://world.openfoodfacts.org/product/0048500202746), image https://images.openfoodfacts.org/images/products/004/850/020/2746/nutrition_en.9.full.jpg, Open Food Facts contributors, CC BY-SA 3.0, credited on the slide. The scan reads 110 kcal per 8 fl oz (240 mL); only the name field was typed. That equals the 1 cup value this post shows as 110 (FDC raw orange juice, 112 cal).

## Hook candidates (hooks.md)

1. H17: Counting calories? Nobody told me this about orange juice (chosen: H17 with the audience prefix the Dec 8 to 10 hook passes added, 9 words, M1)
2. H15: You're drinking 2 servings if you fill the tall glass
3. H14: A glass of juice or a whole orange?

## Images

| File | Owner | Licence | Source page | Image URL | Crop |
| --- | --- | --- | --- | --- | --- |
| wm-orange-juice.jpg | USDA (edit by Arad) | Public domain | https://commons.wikimedia.org/wiki/File:Orange_juice_1_edit1.jpg | https://upload.wikimedia.org/wikipedia/commons/6/67/Orange_juice_1_edit1.jpg | none |
| wm-oranges.jpg | Ivar Leidus | CC BY-SA 4.0 | https://commons.wikimedia.org/wiki/File:Oranges_-_whole-halved-segment.jpg | https://upload.wikimedia.org/wikipedia/commons/e/e3/Oranges_-_whole-halved-segment.jpg | none |
