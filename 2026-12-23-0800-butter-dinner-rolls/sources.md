# Sources

| Item | Number | Official source |
| --- | --- | --- |
| Rolls, dinner, plain, commercially prepared (FDC 172793), 1 roll (28 g) | 310 kcal per 100 g, so 87 cal | https://fdc.nal.usda.gov/food-details/172793/nutrients |
| Butter, salted (FDC 173410), 1 pat (5 g) | 717 kcal per 100 g, so 36 cal | https://fdc.nal.usda.gov/food-details/173410/nutrients |
| Same, 1 tbsp (14.2 g) | 102 cal, shown as 100 | https://fdc.nal.usda.gov/food-details/173410/nutrients |
| 1 roll + 2 tbsp butter | 86.8 + 203.6 = 290 cal | https://fdc.nal.usda.gov/food-details/173410/nutrients |

Plain, unbranded foods, so every value is USDA FoodData Central (SR Legacy or FNDDS 2024, per 100 g, read from the FDC bulk CSV downloads on 2026-12-11), scaled by FDC's own portion weights and rounded to the nearest 10 above 100 calories. Photos are Wikimedia Commons photos of each plain food (owner and licence under Images); they show the food, not the exact amount. The roll photo shows Hawaiian sweet rolls (also used on the Dec 15 sides carousel); the number is FDC's plain dinner roll.
Slide 3 is a real MACROS camera capture (origin/main 81deea43, Debug, MACROS_UI_FIXTURE=1 demo data, MACROS_FIXTURE_PRO=1, status bar 9:41), captured 2026-12-12 on the media iPhone 18 Pro Max simulator by a temporary, uncommitted UI test: a nutrition label scan. The test taps the shutter; the Debug build's MACROS_FIXTURE_CAMERA_CAPTURE_IMAGE hook hands the shutter the label photo, because the simulator has no camera. Label photo: Open Food Facts, Land O'Lakes Salted Butter, barcode 034500151368 (https://world.openfoodfacts.org/product/034500151368), image https://images.openfoodfacts.org/images/products/003/450/015/1368/nutrition_en.34.full.jpg, Open Food Facts contributors, CC BY-SA 3.0, credited on the slide. The scan reads 100 kcal per 1 tbsp (14 g); only the name field was typed. That equals the 1 tbsp value this post shows as 100 (FDC salted butter, 102 cal).

## Hook candidates (hooks.md)

1. H19: Counting calories? Don't make this mistake with butter (chosen: audience, loss, 8 words, M3)
2. H15: You're eating 290 calories if you butter rolls like this
3. H17: Nobody told me this about butter on a dinner roll

## Images

| File | Owner | Licence | Source page | Image URL | Crop |
| --- | --- | --- | --- | --- | --- |
| wm-dinner-rolls.jpg | hawaiianfoodrecipe | CC BY 2.0 | https://commons.wikimedia.org/wiki/File:Hawaiian_sweet_bread_rolls.jpg | https://upload.wikimedia.org/wikipedia/commons/1/17/Hawaiian_sweet_bread_rolls.jpg | none |
| wm-butter-stick.jpg | photos-public-domain.com | CC0 | https://commons.wikimedia.org/wiki/File:Stick-of-butter-salted.jpg | https://upload.wikimedia.org/wikipedia/commons/f/f9/Stick-of-butter-salted.jpg | none |
