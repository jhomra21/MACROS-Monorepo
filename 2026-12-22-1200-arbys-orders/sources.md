# Sources: fixes of 2026-12-16

All numbers: Arby's Nutrition & Allergen Information (U.S.), November 2026, https://assets.ctfassets.net/30q5w5l98nbx/6CplhZeKpu7X9ts2pSE3Lg/624b24407875e1dbdf6f07f0da28897e/Arbys_Nutritional_and_Allergen_NOV_2026.pdf (linked from https://www.arbys.com/nutrition/).

## Slide 2 (problem)

| Item | Calories |
| --- | --- |
| Classic Beef 'n Cheddar | 450 |
| Curly Fries, Large | 550 |
| Coca-Cola, Large | 260 |
| Large Classic Beef 'n Cheddar meal | 1,260 |

New line: "LARGE BEEF 'N CHEDDAR MEAL: 1,260 CALORIES" (6 words). Same look as the old slide 2: Arby's logo chip (reused from the old slide 2, unchanged), white Inter Display Black headline, blurred photo background. The photo groups Arby's own images of the three items.

## Slide 3 (Meal Photo)

| Item | Number on the card |
| --- | --- |
| Arby's Half Pound Roast Beef | 610 kcal, P 48, C 38, F 30 |

The post's slides 04 and 06 state Half Pound Roast Beef at 610 cal and 48 g protein.

Capture: real MACROS app from origin/main cb6006f6, Debug build, MACROS_UI_FIXTURE=1 demo data, MACROS_FIXTURE_PRO=1, status bar 9:41, on the MACROS-iPhone-18-Pro-Max-2026-10-30 simulator (D16C3D35), 2026-12-16, driven by a temporary uncommitted UI test. The test opens the camera sheet and taps Choose a Photo; the Debug MACROS_FIXTURE_CAMERA_IMAGE hook hands that button the photo (the simulator's Photos picker cannot be scripted). The Debug simulator build points at 127.0.0.1:8787 by default, so PACKAGED_FOOD_SEARCH_BASE_URL_OVERRIDE sent Meal Photo and food search to the production food Worker. The photo is the chain's own product image, trimmed and centred on a plain background at 1500 x 2000.

The app's restaurant catalog has no Arby's menu, so before the capture the test entered Half Pound Roast Beef in Add Food, Manual with Arby's numbers above and saved it as a reusable food (logging it once to the fixture's demo Today, which is not shown). Meal Photo read the photo as a generic "Roast Beef Sandwich" (679 kcal). In Edit foods that item was removed and the saved Half Pound Roast Beef was added, so the card reads Half Pound Roast Beef, 610 kcal, P 48.

Slide 3 keeps its headline ("I found an app that reads my ...") and Apple's bezel pixel for pixel; only the screen inside the bezel was replaced (changed pixels stay inside x 316 to 764).

## Images

All are Arby's own menu images, served from Arby's image CDN on arbys.com menu pages.

| File | Source page | Image URL |
| --- | --- | --- |
| Half Pound Roast Beef (slide 3 photo) | https://www.arbys.com/menu/categories/slow-roasted-beef/half-pound-roast-beef/ | https://imagedelivery.net/cyuZzWywsYlsu7DPQZIgOg/b958da1a-008a-4cb4-8023-c439f3785600/f=png,w=1600 |
| Classic Beef 'n Cheddar (slide 2) | https://www.arbys.com/menu/categories/slow-roasted-beef/classic-beef-n-cheddar/ | https://imagedelivery.net/cyuZzWywsYlsu7DPQZIgOg/e51564fb-9529-4fbb-6fcd-160da484e300/f=png,w=1600 |
| Curly Fries (slide 2) | https://www.arbys.com/menu/categories/sides-snacks/curly-fries/ | https://imagedelivery.net/cyuZzWywsYlsu7DPQZIgOg/arbys-menu/fa7c95e7-8693-4810-978a-a5fa1c705500/f=png,w=1600 |
| Coca-Cola glass (slide 2) | https://www.arbys.com/menu/categories/beverages/soft-drink/ | https://imagedelivery.net/cyuZzWywsYlsu7DPQZIgOg/arbys-menu/f87f8a62-6098-428a-7777-81e913772900/f=png,w=1600, cropped to the middle Coca-Cola glass (x 613 to 994) |

## Logos

No new logo. Slide 2 reuses the Arby's logo chip already on the post's old slide 2, unmodified.
