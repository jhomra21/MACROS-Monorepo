# Sources: fixes of 2026-12-16

## Slide 3 (Meal Photo)

| Item | Number on the card | Official source |
| --- | --- | --- |
| Popeyes Classic Chicken Sandwich ("Chicken Sandwich-Classic") | 700 kcal, P 28, C 50, F 42 | Popeyes USA Nutrition Guide, https://plk-use1-prod.sites.rbictg.com/nutrition/PLK_Nutrition.pdf (the app's Popeyes catalog row) |

The post's slides state Classic Chicken Sandwich at 700 cal and 28 g protein.

Capture: real MACROS app from origin/main cb6006f6, Debug build, MACROS_UI_FIXTURE=1 demo data, MACROS_FIXTURE_PRO=1, status bar 9:41, on the MACROS-iPhone-18-Pro-Max-2026-10-30 simulator (D16C3D35), 2026-12-16, driven by a temporary uncommitted UI test. The test opens the camera sheet and taps Choose a Photo; the Debug MACROS_FIXTURE_CAMERA_IMAGE hook hands that button the photo (the simulator's Photos picker cannot be scripted). The Debug simulator build points at 127.0.0.1:8787 by default, so PACKAGED_FOOD_SEARCH_BASE_URL_OVERRIDE sent Meal Photo and food search to the production food Worker. The photo is the chain's own product image, trimmed and centred on a plain background at 1500 x 2000.

Meal Photo read the photo as a generic "Fried Chicken Sandwich" (377 kcal). In Edit foods that item was removed and Popeyes' Chicken Sandwich-Classic was added from food search, so the card reads Chicken Sandwich-Classic, 700 kcal, P 28.

Slide 3 keeps its headline ("I found an app that reads my ...") and Apple's bezel pixel for pixel; only the screen inside the bezel was replaced (changed pixels stay inside x 316 to 764).

## Images

| File | Owner | Source page | Image URL |
| --- | --- | --- | --- |
| Classic Chicken Sandwich | Popeyes | https://www.popeyes.com/menu/picker/a99dfd5a-01ce-478c-a265-0105a0afece2 | https://www.popeyes.com/images/czqk28jt/prod_plk_us/f39c9409309e826af31f3fd98164ed50f6d53dfa-2000x1333.png |

No logo was added.

The caption still credits "App screen meal photo: naotakem, CC BY 2.0." That photo is no longer on slide 3, so the credit line can be dropped the next time the caption is edited (captions were out of scope for this fix).
