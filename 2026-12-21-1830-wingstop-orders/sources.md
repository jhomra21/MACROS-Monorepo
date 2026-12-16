# Sources: fixes of 2026-12-16

## Slide 3 (Meal Photo)

| Item | Number on the card | Official source |
| --- | --- | --- |
| Wingstop Chicken Sandwich, Original Hot | 630 kcal, P 33, C 68, F 25 | Wingstop Nutritional Facts PDF, https://s3.amazonaws.com/wingstop.com/assets/static/WSR18-0009-Corporate-NutritionalGuide-JumboWings-HR_OFFICAL.pdf (linked from https://www.wingstop.com/nutrition), Chicken Sandwich, Original Hot, 1ea (301 g) |

The post's slides 04 and 06 state Chicken Sandwich, Original Hot at 630 cal and 33 g protein.

Capture: real MACROS app from origin/main cb6006f6, Debug build, MACROS_UI_FIXTURE=1 demo data, MACROS_FIXTURE_PRO=1, status bar 9:41, on the MACROS-iPhone-18-Pro-Max-2026-10-30 simulator (D16C3D35), 2026-12-16, driven by a temporary uncommitted UI test. The test opens the camera sheet and taps Choose a Photo; the Debug MACROS_FIXTURE_CAMERA_IMAGE hook hands that button the photo (the simulator's Photos picker cannot be scripted). The Debug simulator build points at 127.0.0.1:8787 by default, so PACKAGED_FOOD_SEARCH_BASE_URL_OVERRIDE sent Meal Photo and food search to the production food Worker. The photo is the chain's own product image, trimmed and centred on a plain background at 1500 x 2000.

The app's restaurant catalog has no Wingstop menu, so before the capture the test entered Chicken Sandwich, Original Hot in Add Food, Manual with Wingstop's numbers above and saved it as a reusable food (logging it once to the fixture's demo Today, which is not shown). Meal Photo read the photo as generic foods ("Chicken sandwich" and "Dipping sauce", 1,452 kcal). In Edit foods both were removed and the saved Wingstop sandwich was added, so the card reads Chicken Sandwich, Original Hot, 630 kcal, P 33.

Slide 3 keeps its headline ("I found an app that reads my ...") and Apple's bezel pixel for pixel; only the screen inside the bezel was replaced (changed pixels stay inside x 316 to 764).

## Images

| File | Owner | Source page | Image URL |
| --- | --- | --- | --- |
| Chicken Sandwich (slide 3 photo) | Wingstop | https://www.wingstop.com/menu/chicken-sandwich | https://cdn.bfldr.com/NDQASMJ1/as/hhbb6w7v86cf986gq36tqt4v/Chicken_Sandwich?format=png&width=1600 |

No logo was added.
