# Sources: fixes of 2026-12-16

All numbers: Chili's interactive nutrition menu on Nutritionix, https://restaurant.nutritionix.com/chilis/landing (linked from https://www.chilis.com/nutrition), read 2026-12-16.

## Slide 2 (problem)

| Item | Calories |
| --- | --- |
| Bacon Cheeseburger (Big Mouth Burgers; the section notes "Burgers exclude side fries") | 1,130 (63 g protein) |
| Homestyle Fries (Sides) | 420 |
| Bacon Cheeseburger with fries | 1,550 |

New line: "A Bacon Cheeseburger with fries: 1,550 calories" (7 words). Chili's own photo of the burger shows it with fries, so the number includes them. Same look as the old slide 2: dark Inter ExtraBold text on white, the photo in the same rounded tile, and the Chili's logo under it left exactly as it was.

## Slide 3 (Meal Photo)

| Item | Number on the card |
| --- | --- |
| Chili's Margarita Grilled Chicken | 640 kcal, P 69, C 61, F 14 |

The post's slides 05 and 06 state Margarita Grilled Chicken at 640 cal and 69 g protein.

Capture: real MACROS app from origin/main cb6006f6, Debug build, MACROS_UI_FIXTURE=1 demo data, MACROS_FIXTURE_PRO=1, status bar 9:41, on the MACROS-iPhone-18-Pro-Max-2026-10-30 simulator (D16C3D35), 2026-12-16, driven by a temporary uncommitted UI test. The test opens the camera sheet and taps Choose a Photo; the Debug MACROS_FIXTURE_CAMERA_IMAGE hook hands that button the photo (the simulator's Photos picker cannot be scripted). The Debug simulator build points at 127.0.0.1:8787 by default, so PACKAGED_FOOD_SEARCH_BASE_URL_OVERRIDE sent Meal Photo and food search to the production food Worker. The photo is the chain's own product image, trimmed and centred on a plain background at 1500 x 2000.

The app's restaurant catalog has no Chili's menu, so before the capture the test entered Margarita Grilled Chicken in Add Food, Manual with Chili's numbers above and saved it as a reusable food (logging it once to the fixture's demo Today, which is not shown). Meal Photo read the photo as generic foods (grilled chicken breast, black beans, rice and tortilla strips, pico de gallo, lime wedge; 782 kcal). In Edit foods all were removed and the saved Margarita Grilled Chicken was added, so the card reads Margarita Grilled Chicken, 640 kcal, P 69.

Slide 3 keeps its headline ("I found an app that reads my plate from a photo") and Apple's bezel pixel for pixel; only the screen inside the bezel was replaced (changed pixels stay inside x 294 to 745).

## Images

Both are Chili's own menu photos from https://www.chilis.com/menu (served by its ordering image host).

| File | Image URL |
| --- | --- |
| Bacon Cheeseburger (slide 2) | https://olo-images-live.imgix.net/6a/6ab26131e18148fa8848a7f9c94bdc6f.jpg?auto=format%2Ccompress&q=60&cs=tinysrgb&w=1200&h=800&fit=fill&fm=png32&bg=transparent&s=547c0a508f8a2b6da9f5dc9de7c2490b |
| Margarita Grilled Chicken (slide 3 photo) | https://olo-images-live.imgix.net/55/552e67611f5345e7bef69dcee1f8ea4c.jpg?auto=format%2Ccompress&q=60&cs=tinysrgb&w=1200&h=800&fit=fill&fm=png32&bg=transparent&s=664ed8633ecb49cd12ca44b8c089c49d |

## Logos

No new logo. The Chili's logo under the photo on slide 2 is the one already on the old slide 2, unchanged.

The caption still credits "App screen meal photo: naotakem, CC BY 2.0." That photo is no longer on slide 3, so the credit line can be dropped the next time the caption is edited (captions were out of scope for this fix).
