# Sources: fixes of 2026-12-16

## Slide 2 (problem)

| Item | Number | Official source |
| --- | --- | --- |
| Wendy's Baconator | 890 cal (59 g protein, 36 g carbs, 58 g fat) | Wendy's ordering site nutrition panel, https://order.wendys.com/us/en/national/menu/hamburgers/baconator, read 2026-12-16 |

New line: "USUAL BACONATOR: 890 CALORIES" (4 words). Same look as the old slide 2: Wendy's logo chip (reused from the old slide 2, unchanged), white Inter Display Black headline, blurred photo background, product on a white rounded tile.

## Slide 3 (Meal Photo)

| Item | Number on the card | Official source |
| --- | --- | --- |
| Wendy's Dave's Single | 560 kcal, P 31, C 37, F 34 | https://order.wendys.com/us/en/national/menu/hamburgers/daves-single, read 2026-12-16 |

The post's slides 04 and 07 state Dave's Single at 560 cal and 31 g protein.

Capture: real MACROS app from origin/main cb6006f6, Debug build, MACROS_UI_FIXTURE=1 demo data, MACROS_FIXTURE_PRO=1, status bar 9:41, on the MACROS-iPhone-18-Pro-Max-2026-10-30 simulator (D16C3D35), 2026-12-16, driven by a temporary uncommitted UI test. The test opens the camera sheet and taps Choose a Photo; the Debug MACROS_FIXTURE_CAMERA_IMAGE hook hands that button the photo (the simulator's Photos picker cannot be scripted). The Debug simulator build points at 127.0.0.1:8787 by default, so PACKAGED_FOOD_SEARCH_BASE_URL_OVERRIDE sent Meal Photo and food search to the production food Worker. The photo is the chain's own product image, trimmed and centred on a plain background at 1500 x 2000.

The app's restaurant catalog has no Wendy's menu, so before the capture the test entered Dave's Single in Add Food, Manual with Wendy's numbers above and saved it as a reusable food (logging it once to the fixture's demo Today, which is not shown). Meal Photo read the photo as a generic "Cheeseburger" (740 kcal). In Edit foods that item was removed and the saved Dave's Single was added, so the card reads Dave's Single, 560 kcal, P 31.

Slide 3 keeps its headline ("I found an app that reads my ...") and Apple's bezel pixel for pixel; only the screen inside the bezel was replaced (changed pixels stay inside x 316 to 764).

## Images

| File | Owner | Source page | Image URL |
| --- | --- | --- | --- |
| Baconator (slide 2) | Wendy's | https://order.wendys.com/us/en/national/menu/hamburgers/baconator | https://app.wendys.com/unified/assets/menu/cropped/3838_large_US_en.png |
| Dave's Single (slide 3 photo) | Wendy's | https://order.wendys.com/us/en/national/menu/hamburgers/daves-single | https://app.wendys.com/unified/assets/menu/cropped/3835_large_US_en.png |

## Logos

No new logo. Slide 2 reuses the Wendy's logo chip already on the post's old slide 2, unmodified.
