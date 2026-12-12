# Sources

| Item | Number | Official source |
| --- | --- | --- |
| Cheese, cheddar (FDC 173414), 1 oz (28.35 g; FDC's cubic inch is 17 g) | 403 kcal per 100 g, so 114 cal, shown as 110 | https://fdc.nal.usda.gov/food-details/173414/nutrients |
| Crackers, saltines (FDC 172746), 5 crackers (14.9 g) | 418 kcal per 100 g, so 62 cal, shown as 60 | https://fdc.nal.usda.gov/food-details/172746/nutrients |
| Salami, dry or hard, pork, beef (FDC 174582), 3 slices (27 g) | 378 kcal per 100 g, so 102 cal, shown as 100 | https://fdc.nal.usda.gov/food-details/174582/nutrients |
| 3 servings of each | 342.8 + 186.8 + 306.2 = 836 cal, shown as 840 | https://fdc.nal.usda.gov/food-details/173414/nutrients |

Plain, unbranded foods, so every value is USDA FoodData Central (SR Legacy or FNDDS 2024, per 100 g, read from the FDC bulk CSV downloads on 2026-12-11), scaled by FDC's own portion weights and rounded to the nearest 10 above 100 calories. Photos are Wikimedia Commons photos of each plain food (owner and licence under Images); they show the food, not the exact amount. The total is computed from unrounded values.
Slide 3 is a real MACROS camera capture (origin/main 81deea43, Debug, MACROS_UI_FIXTURE=1 demo data, MACROS_FIXTURE_PRO=1, production Meal Photo and food search, status bar 9:41), captured 2026-12-12 on the media iPhone 18 Pro Max simulator by a temporary, uncommitted UI test. The test opens the camera sheet and taps Choose a Photo; the Debug build's MACROS_FIXTURE_CAMERA_IMAGE hook hands that button the photo, because the simulator's Photos picker cannot be scripted. Photo: wm-saltines.jpg (Images table). Meal Photo matched it to USDA FNDDS Crackers, saltine (418 kcal per 100 g); the amount was set to 14.9 g (5 crackers), and the card reads Saltine crackers, 62 kcal, the FDC value this post shows as 60.

## Hook candidates (hooks.md)

1. H17: Counting calories? Nobody told me this about the cheese board (chosen: audience + gap, 10 words, M1)
2. H15: You're eating a meal if you graze the cheese board
3. H20: If you're hosting this week and on a deficit, read this

## Images

| File | Owner | Licence | Source page | Image URL | Crop |
| --- | --- | --- | --- | --- | --- |
| wm-cheddar-cubes.jpg | Famartin | CC BY-SA 4.0 | https://commons.wikimedia.org/wiki/File:2019-12-03_18_32_46_Cheese_squares_in_the_Dulles_section_of_Sterling,_Loudoun_County,_Virginia.jpg | https://upload.wikimedia.org/wikipedia/commons/b/b5/2019-12-03_18_32_46_Cheese_squares_in_the_Dulles_section_of_Sterling%2C_Loudoun_County%2C_Virginia.jpg | none |
| wm-saltines.jpg | Evan-Amos | Public domain | https://commons.wikimedia.org/wiki/File:Saltine-Crackers.JPG | https://upload.wikimedia.org/wikipedia/commons/9/9f/Saltine-Crackers.JPG | none |
| wm-salami-trio.jpg | Ll1324 | CC0 | https://commons.wikimedia.org/wiki/File:Daniele_delicantessen_Trio.jpg | https://upload.wikimedia.org/wikipedia/commons/9/9b/Daniele_delicantessen_Trio.jpg | none |
