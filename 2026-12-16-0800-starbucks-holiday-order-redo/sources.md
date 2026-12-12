# Sources

| Item | Number | Official source |
| --- | --- | --- |
| Peppermint White Chocolate Mocha, grande | 480 cal | https://www.starbucks.com/menu/product/497/hot/nutrition |
| Cranberry Bliss Bar | 290 cal | https://www.starbucks.com/menu/product/506/single/nutrition |
| Caffè Latte, grande | 190 cal | https://www.starbucks.com/menu/product/407/hot/nutrition |
| Egg White & Roasted Red Pepper Egg Bites | 170 cal | https://www.starbucks.com/menu/product/2122117/single/nutrition |

Starbucks values are from each product's nutrition data on starbucks.com (the menu API behind the product pages), fetched 2026-12-11; drinks are the standard recipe (2% milk, whipped cream where the recipe has it). Photos are Starbucks' own product images from those pages. Totals: 480 + 290 = 770 and 190 + 170 = 360. Second remake of the Nov 28 swaps winner, F3.
Slide 3 is a real MACROS camera capture (origin/main 81deea43, Debug, MACROS_UI_FIXTURE=1 demo data, MACROS_FIXTURE_PRO=1, production Meal Photo and food search, status bar 9:41), captured 2026-12-12 on the media iPhone 18 Pro Max simulator by a temporary, uncommitted UI test. The test opens the camera sheet and taps Choose a Photo; the Debug build's MACROS_FIXTURE_CAMERA_IMAGE hook hands that button the photo, because the simulator's Photos picker cannot be scripted. Photo: sbux-caffe-latte.png, Starbucks' own product image (Images table). Meal Photo read it as a generic latte with no amount; in Edit foods that was removed and Starbucks' Caffè Latte (Grande 16 fl oz) added from the food search, so the card reads Caffè Latte, 190 kcal, matching the grande on starbucks.com.

## Hook candidates (hooks.md)

1. H3: Starbucks holiday order redo: same place, fewer calories (chosen: H3, 8 words, M1)
2. H8: It's 770 calories. This one is 360 at Starbucks
3. H9: New at Starbucks for the holidays: the lighter order
4. H19: Don't make this mistake with your holiday Starbucks run

## Images

| File | Owner | Licence | Source page | Image URL | Crop |
| --- | --- | --- | --- | --- | --- |
| sbux-pw-chocolate-mocha.png | Starbucks | Starbucks's own product image from its site, credited on the card | https://www.starbucks.com/menu/product/497/hot | https://cloudassets.starbucks.com/is/image/sbuxcorp/PeppermintWhiteChocolateMocha?wid=1500&fmt=png-alpha | 1058:1058:263:357 |
| sbux-cranberry-bliss-bar.png | Starbucks | Starbucks's own product image from its site, credited on the card | https://www.starbucks.com/menu/product/506/single | https://cloudassets.starbucks.com/is/image/sbuxcorp/CranberryBlissBar?wid=1500&fmt=png-alpha | 708:708:438:382 |
| sbux-caffe-latte.png | Starbucks | Starbucks's own product image from its site, credited on the card | https://www.starbucks.com/menu/product/407/hot | https://cloudassets.starbucks.com/is/image/sbuxcorp/CaffeLatte?wid=1500&fmt=png-alpha | 870:870:361:456 |
| sbux-egg-white-egg-bites.png | Starbucks | Starbucks's own product image from its site, credited on the card | https://www.starbucks.com/menu/product/2122117/single | https://cloudassets.starbucks.com/is/image/sbuxcorp/EggWhiteRoastedRedPepperEggBites?wid=1500&fmt=png-alpha | 760:760:394:378 |

## Logos

Logos identify the brand only; no endorsement or partnership is implied. Each is the current logo, unmodified, on a white chip.

| Brand | File | Source | Source page | Logo URL |
| --- | --- | --- | --- | --- |
| Starbucks | starbucks.svg | Starbucks website (header Siren logo) | https://www.starbucks.com/ | https://www.starbucks.com/assets/icons/siren.svg |
