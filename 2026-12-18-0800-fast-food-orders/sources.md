# Sources: fixes of 2026-12-16

## Slide 3 (Meal Photo)

| Item | Number on the card | Official source |
| --- | --- | --- |
| McDonald's McDouble | 390 kcal, P 22, C 32, F 20 | https://www.mcdonalds.com/us/en-us/product/mcdouble.html (also the app's McDonald's catalog row) |

The post's slides 07 and 10 state McDouble at 390 cal and 22 g protein.

Capture: real MACROS app from origin/main cb6006f6, Debug build, MACROS_UI_FIXTURE=1 demo data, MACROS_FIXTURE_PRO=1, status bar 9:41, on the MACROS-iPhone-18-Pro-Max-2026-10-30 simulator (D16C3D35), 2026-12-16, driven by a temporary uncommitted UI test. The test opens the camera sheet and taps Choose a Photo; the Debug MACROS_FIXTURE_CAMERA_IMAGE hook hands that button the photo (the simulator's Photos picker cannot be scripted). The Debug simulator build points at 127.0.0.1:8787 by default, so PACKAGED_FOOD_SEARCH_BASE_URL_OVERRIDE sent Meal Photo and food search to the production food Worker. The photo is the chain's own product image, trimmed and centred on a plain background at 1500 x 2000.

Meal Photo read the photo as a generic "Cheeseburger" (503 kcal). In Edit foods that item was removed and McDonald's McDouble was added from food search (the app's McDonald's menu, McDonald's own numbers), so the card reads McDouble, 390 kcal, P 22.

Slide 3 keeps its headline ("I found an app that reads my ...") and Apple's bezel pixel for pixel; only the screen inside the bezel was replaced (changed pixels stay inside x 316 to 764).

## Images

| File | Owner | Source | Crop |
| --- | --- | --- | --- |
| McDouble photo | McDonald's | Cropped from this post's own slide 07 (McDonald's product image already on the item card) | box x 156 to 534, y 497 to 768 of 07.png |

No logo was added.

The caption still credits "App screen meal photo: naotakem, CC BY 2.0." That photo is no longer on slide 3, so the credit line can be dropped the next time the caption is edited (captions were out of scope for this fix).
