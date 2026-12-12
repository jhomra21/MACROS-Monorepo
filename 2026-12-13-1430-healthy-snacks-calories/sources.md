# Sources

| Item | Number | Official source |
| --- | --- | --- |
| Snacks, trail mix, regular (FDC 167561), 1 cup (150 g) | 462 kcal per 100 g, so 693 cal, shown as 690 | https://fdc.nal.usda.gov/food-details/167561/nutrients |
| Nuts, mixed nuts, dry roasted, with peanuts, with salt (FDC 168599), 1 cup (137 g) | 594 kcal per 100 g, so 814 cal, shown as 810 | https://fdc.nal.usda.gov/food-details/168599/nutrients |
| Snacks, banana chips (FDC 168849), 3 oz (85 g) | 519 kcal per 100 g, so 441 cal, shown as 440 | https://fdc.nal.usda.gov/food-details/168849/nutrients |
| Cranberries, dried, sweetened (FDC 171723), 1/4 cup (40 g) | 308 kcal per 100 g, so 123 cal, shown as 120 | https://fdc.nal.usda.gov/food-details/171723/nutrients |

Plain, unbranded foods, so every value is USDA FoodData Central (SR Legacy or FNDDS 2024, per 100 g, read from the FDC bulk CSV downloads on 2026-12-11), scaled by FDC's own portion weights and rounded to the nearest 10 above 100 calories. Photos are Wikimedia Commons photos of each plain food (owner and licence under Images); they show the food, not the exact amount. FDC describes its banana chips entry as the fried snack (fat 33.6 g per 100 g), hence "usually fried". Remake of the Dec 8 hidden-calories carousel hook shape (M1).
Slide 3 is a real MACROS camera capture (origin/main 81deea43, Debug, MACROS_UI_FIXTURE=1 demo data, MACROS_FIXTURE_PRO=1, production Meal Photo and food search, status bar 9:41), captured 2026-12-12 on the media iPhone 18 Pro Max simulator by a temporary, uncommitted UI test. The test opens the camera sheet and taps Choose a Photo; the Debug build's MACROS_FIXTURE_CAMERA_IMAGE hook hands that button the photo, because the simulator's Photos picker cannot be scripted. Photo: wm-dried-cranberries.jpg (Images table). Meal Photo matched it to USDA FNDDS Cranberries, dried (308 kcal per 100 g); the amount was set to 40 g (1/4 cup), and the card reads Dried cranberries, 123 kcal, the FDC 1/4 cup value this post shows as 120.

## Hook candidates (hooks.md)

1. M1: Counting calories? 4 healthy snacks that aren't so light (chosen: names the viewer, opens a look-versus-real gap, 9 words, slides 4 to 7 deliver exactly 4)
2. H15: You're eating 690 calories if you finish the trail mix cup
3. H6: I don't care how healthy it is, measure the cup
4. H17: Nobody told me this about a cup of trail mix

## Images

| File | Owner | Licence | Source page | Image URL | Crop |
| --- | --- | --- | --- | --- | --- |
| wm-trail-mix.jpg | Evan-Amos | CC0 | https://commons.wikimedia.org/wiki/File:Planters-Trail-Mix.jpg | https://upload.wikimedia.org/wikipedia/commons/7/71/Planters-Trail-Mix.jpg | none |
| wm-banana-chips.jpg | Kpsudeep | CC BY-SA 4.0 | https://commons.wikimedia.org/wiki/File:Homemade_4_Cut_Banana_Chips.jpg | https://upload.wikimedia.org/wikipedia/commons/8/87/Homemade_4_Cut_Banana_Chips.jpg | none |
| wm-dried-cranberries.jpg | Fumikas Sagisavas | CC0 | https://commons.wikimedia.org/wiki/File:Dried_cranberries_(2).jpg | https://upload.wikimedia.org/wikipedia/commons/3/32/Dried_cranberries_%282%29.jpg | none |
| wm-mixed-nuts.jpg | Melchoir | CC BY-SA 3.0 | https://commons.wikimedia.org/wiki/File:Mixed_nuts_bowl.jpg | https://upload.wikimedia.org/wikipedia/commons/1/1e/Mixed_nuts_bowl.jpg | none |
