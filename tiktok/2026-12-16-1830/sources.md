# Sources

| Item | Number | Official source |
| --- | --- | --- |
| Popeyes Tenders, Classic or Spicy, 5 pieces | 650 cal (shown in the app frames) | https://plk-use1-prod.sites.rbictg.com/nutrition/PLK_Nutrition.pdf |
| Popeyes Cajun Fries, large | 740 cal (shown in the app frames) | https://plk-use1-prod.sites.rbictg.com/nutrition/PLK_Nutrition.pdf |
| The usual, total | 1,390 cal (650 + 740) | https://plk-use1-prod.sites.rbictg.com/nutrition/PLK_Nutrition.pdf |
| Popeyes Tenders, Blackened, 5 pieces | 280 cal (shown in the app frames) | https://plk-use1-prod.sites.rbictg.com/nutrition/PLK_Nutrition.pdf |
| Popeyes Mashed Potatoes with Cajun Gravy, regular | 110 cal (shown in the app frames) | https://plk-use1-prod.sites.rbictg.com/nutrition/PLK_Nutrition.pdf |
| The redo, total | 390 cal (280 + 110) | https://plk-use1-prod.sites.rbictg.com/nutrition/PLK_Nutrition.pdf |

Remade into formats.md F3 (snack haul swap): the usual order and its total, then a lower-calorie order at the same chain and its total. Hook H3 ("[Order] redo: same place, fewer calories"), mechanism M1 (curiosity gap: the redo's total is hidden until the last beat).

All four values are Popeyes' US nutrition PDF as MACROS's Popeyes menu carries it (worker/usda-proxy/src/foodSources/restaurantMenuData/popeyes.ts, retrieved 2026-11-27): Tenders - Classic Or Spicy (5 Pieces) 650, Cajun Fries (Large) 740, Tenders - Blackened (5 Pieces) 280, Mashed Potatoes With Cajun Gravy (Regular) 110. On 2026-12-10 the production food search (read-only) returned each of these exact Popeyes entries. On screen: "1,390 calories" (650 + 740) and "390 calories" (280 + 110), one number per beat; the app frames show Today going 650, 1390 for the usual and 280, 390 for the redo.

The app frames show MACROS (release/1.3 build 55 Debug, MACROS_UI_FIXTURE=1, MACROS_FIXTURE_PRO=1, MACROS_FIXTURE_BADGE_DAYS=90 so clearing the demo day does not bring back the streak badge sheet, status bar 9:41, production food search read-only) on the iPhone Air simulator, in two takes that each start from the demo day with its entries swiped away. Each clip keeps the search results, the item's Log Food screen and the Log Food tap into Today; typing and searching are cut and nothing is sped up. The app frames stay on search (checked 2026-12-12): Meal Photo on the Classic Tenders image returned generic fried tenders, popeyes.com has no Blackened Tenders image, and the Cajun Fries image reached Popeyes' entries on only some runs, so no camera take could log every food of either order in turn. The Classic Tenders, Cajun Fries and mashed potatoes show Popeyes' own images from popeyes.com (owner and licence under Images); popeyes.com has no image of the 5-piece Blackened Tenders, so that item shows a name card with the Popeyes logo.

## Hook candidates (hooks.md)

1. H3: Counting calories? Popeyes order redo: same place, fewer calories (chosen: H3 with the audience up front, M1. 2-second test: audience, people counting calories; tension, their usual Popeyes order; specific promise, the same place for fewer calories; payoff, 1,390 against 390)
2. H3: Popeyes order redo: same place, a third of the calories
3. H8: It's 1,390 calories. This one is 390 at Popeyes
4. H1: Order with me at Popeyes on a deficit
5. H3: Your usual Popeyes order, redone for a deficit

## Images

| File | Owner | Licence | Source page | Image URL | Crop |
| --- | --- | --- | --- | --- | --- |
| plk-tenders-5.png | Popeyes | Popeyes's own product image from its site, credited on the card | https://www.popeyes.com/menu/section/de1f2fe4-5e1c-47b4-a296-cad722c16a60 | https://www.popeyes.com/images/czqk28jt/prod_plk_us/7790e348c481011f399a42d43f76bea922cabbcf-800x521.png | none |
| plk-cajun-fries.png | Popeyes | Popeyes's own product image from its site, credited on the card | https://www.popeyes.com/menu/section/de1f2fe4-5e1c-47b4-a296-cad722c16a60 | https://www.popeyes.com/images/czqk28jt/prod_plk_us/98753edc87425e1d86d027997bd0e181d85d8da9-870x570.png | 490:570:242:0 |
| plk-mashed-potatoes.png | Popeyes | Popeyes's own product image from its site, credited on the card | https://www.popeyes.com/menu/section/9ffe8588-17fe-471f-88f2-eceba2e6b5a7 | https://www.popeyes.com/images/czqk28jt/prod_plk_us/b983b449efae051e4e0ed9a7a3a2938d7a8f6487-2000x1333.png | 1300:1100:340:60 |

## Logos

Logos identify the brand only; no endorsement or partnership is implied. Each is the current logo, unmodified, on a white chip.

| Brand | File | Source | Source page | Logo URL |
| --- | --- | --- | --- | --- |
| Popeyes | popeyes.svg | Wikimedia Commons (Popeyes wordmark) | https://commons.wikimedia.org/wiki/File:Logo_of_Popeyes_Louisiana_Kitchen.svg | https://upload.wikimedia.org/wikipedia/commons/2/24/Logo_of_Popeyes_Louisiana_Kitchen.svg |
