# Sources

| Item | Number | Official source |
| --- | --- | --- |
| Cereals ready-to-eat, granola, homemade (FDC 171646), 1/4 cup (30.5 g, a quarter of FDC's 122 g cup) | 489 kcal per 100 g, so 149 cal, shown as 150 | https://fdc.nal.usda.gov/food-details/171646/nutrients |
| Same, 1 cup (122 g) | 597 cal, shown as 600 | https://fdc.nal.usda.gov/food-details/171646/nutrients |
| Yogurt, Greek, plain, nonfat (FDC 170894), 1 container (170 g) | 59 kcal per 100 g, so 100 cal; with 1/4 cup granola 249, shown as 250 | https://fdc.nal.usda.gov/food-details/170894/nutrients |

Plain, unbranded foods, so every value is USDA FoodData Central (SR Legacy or FNDDS 2024, per 100 g, read from the FDC bulk CSV downloads on 2026-12-11), scaled by FDC's own portion weights and rounded to the nearest 10 above 100 calories. Photos are Wikimedia Commons photos of each plain food (owner and licence under Images); they show the food, not the exact amount. The granola photo shows a bowl with milk; the numbers are for granola alone.
Slide 3 is a real MACROS camera capture (origin/main 81deea43, Debug, MACROS_UI_FIXTURE=1 demo data, MACROS_FIXTURE_PRO=1, production Meal Photo and food search, status bar 9:41), captured 2026-12-12 on the media iPhone 18 Pro Max simulator by a temporary, uncommitted UI test. The test opens the camera sheet and taps Choose a Photo; the Debug build's MACROS_FIXTURE_CAMERA_IMAGE hook hands that button the photo, because the simulator's Photos picker cannot be scripted. Photo: wm-plain-yogurt.jpg (Images table). Meal Photo matched it to a generic plain yogurt; in Edit foods the match was changed to MACROS' on-device Greek Yogurt (170 g), so the card reads Greek Yogurt, 100 kcal, the FDC nonfat Greek yogurt container value in this post.

## Hook candidates (hooks.md)

1. H19: Counting calories? Don't make this mistake with granola (chosen: the H19 shape that passed for the Dec 14 pasta video, 8 words, M3)
2. H17: Nobody told me this about a bowl of granola
3. H15: You're eating 600 calories if you pour granola like cereal

## Images

| File | Owner | Licence | Source page | Image URL | Crop |
| --- | --- | --- | --- | --- | --- |
| wm-granola-bowl.jpg | Famartin | CC BY-SA 4.0 | https://commons.wikimedia.org/wiki/File:2019-07-20_07_49_51_A_bowl_of_granola_in_milk_at_the_Marriott_Residence_Inn_on_Katy_Mills_Parkway_in_Katy,_Fort_Bend_County,_Texas.jpg | https://upload.wikimedia.org/wikipedia/commons/3/31/2019-07-20_07_49_51_A_bowl_of_granola_in_milk_at_the_Marriott_Residence_Inn_on_Katy_Mills_Parkway_in_Katy%2C_Fort_Bend_County%2C_Texas.jpg | none |
| wm-plain-yogurt.jpg | Alabama Extension | CC0 | https://commons.wikimedia.org/wiki/File:Plain_Yogurt.jpg | https://upload.wikimedia.org/wikipedia/commons/1/1b/Plain_Yogurt.jpg | none |
