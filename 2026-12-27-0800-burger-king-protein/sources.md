# Sources

| Item | Number | Official source |
| --- | --- | --- |
| Whopper Sandwich | 670 cal, 31 g protein | https://bk-use1-prod.sites.rbictg.com/nutrition/nutrition.pdf |
| Bacon Double Cheeseburger | 27 g protein, 440 cal | https://bk-use1-prod.sites.rbictg.com/nutrition/nutrition.pdf |
| Chicken Nuggets, 6 pc | 13 g protein (290 cal) | https://bk-use1-prod.sites.rbictg.com/nutrition/nutrition.pdf |
| The order, protein | 27 + 13 = 40 g (730 cal) | https://bk-use1-prod.sites.rbictg.com/nutrition/nutrition.pdf |
| French Fries, small (shown in the app frame on slide 3) | 300 cal | https://bk-use1-prod.sites.rbictg.com/nutrition/nutrition.pdf |

All values are from Burger King USA Nutrition Information (the PDF bk.com links, dated November 2022, fetched 2026-12-14 from https://bk-use1-prod.sites.rbictg.com/nutrition/nutrition.pdf), the same numbers as MACROS's Burger King menu data (retrieved 2026-11-27): Whopper Sandwich 670 cal and 31 g protein, Bacon Double Cheeseburger 440 cal and 27 g, Chicken Nuggets 6pc 290 cal and 13 g, French Fries small 300 cal. The hook's 40 g is the order on slides 4 and 5 (27 + 13). Slide 6 adds no protein to the 40 g.
Slide 3 is a real MACROS capture (origin/main 02637561, Debug, MACROS_UI_FIXTURE=1 demo data, MACROS_FIXTURE_PRO=1, status bar 9:41, production food search and Meal Photo, read-only), captured 2026-12-14 on the media iPhone 18 Pro Max simulator by a temporary, uncommitted UI test. It opens the camera and taps Choose a Photo; the Debug build's MACROS_FIXTURE_CAMERA_IMAGE hook hands that button the chain's own product image (padded or cropped to the camera's frame, no pixels of the food changed), because the simulator's Photos picker cannot be scripted. Production Meal Photo said "Looks like Burger King French Fries" and listed Burger King's own entries: French Fries - Small, Burger King, 1 item, 300 kcal (slide 6's number) and French Fries - Medium, 370 kcal. The image read is Burger King's Regular Fries image from its menu (https://cdn.sanity.io/images/czqk28jt/prod_bk_us/15e5c87dfb045fffe4fc116a8680e2a01c22e3cd-870x570.png), padded with white to 870 x 1300. Meal Photo on Burger King's Whopper, Double Cheeseburger and nugget images returned generic estimates (651 kcal for the Whopper) with no Burger King match on 2026-12-14, so the fries image is the camera path that lands on a Burger King entry.
Photos are Burger King's own product images from its US menu (owner and URL under Images); the slides name the brand and carry its logo (Wikimedia Commons, Burger King 2020 logo, public domain). Raising Cane's was the first choice for an unused chain, but raisingcanes.com blocks scripted requests and a real browser ("There has been an error accessing the page", 2026-12-14) and the Internet Archive holds only the page shell, so its numbers could not be checked against the chain's page; Subway, Wendy's, Jersey Mike's, KFC, Wingstop and Sweetgreen have no menu in MACROS's restaurant data, so Meal Photo cannot land on their entries.

## Hook candidates (hooks.md)

1. H1: Order with me at Burger King for 40g of protein (chosen: M4 identification, the Burger King customer who wants protein. 2-second test: audience, people ordering at Burger King; tension, protein at a burger chain; specific promise, 40 g; payoff, slides 4 and 5 give 27 g and 13 g, slide 7 totals the order at 40g)
2. H1: Order with me at Burger King on a deficit
3. H11: The lazy way to get 40g of protein at Burger King
4. H19: Don't make this mistake when you order at Burger King
5. H17: Nobody told me this about Burger King nuggets
6. H8: It's 670 calories. This one is 440 at Burger King
7. H21: There's one reason your Burger King order isn't high protein
8. H5: If Burger King is the only stop, order this
9. H20: If you're on a deficit and at Burger King, read this
10. H16: Whopper or bacon double cheeseburger: which has more protein per calorie?

## Images

| File | Owner | Licence | Source page | Image URL | Crop |
| --- | --- | --- | --- | --- | --- |
| bk-whopper.png | Burger King | Burger King's own product image from its site, credited on the card | https://www.bk.com/menu | https://cdn.sanity.io/images/czqk28jt/prod_bk_us/17da7c76013ab0f2fd8ab60cfa711f2a16147526-800x513.png | none |
| bk-bacon-double-cheeseburger.png | Burger King | Burger King's own product image from its site, credited on the card | https://www.bk.com/menu | https://cdn.sanity.io/images/czqk28jt/prod_bk_us/dc2553f840576714b02902e2d11857006629d141-870x570.png | none |
| bk-6-nuggets.png | Burger King | Burger King's own product image from its site, credited on the card | https://www.bk.com/menu | https://cdn.sanity.io/images/czqk28jt/prod_bk_us/92c679cc5342667a7e62ee0b41970601472ea44b-870x570.png | none |
| bk-small-fries.png | Burger King | Burger King's own product image from its site, credited on the card | https://www.bk.com/menu | https://cdn.sanity.io/images/czqk28jt/prod_bk_us/d2837f9c4b1f544219eeba971864e8c99b6eba32-870x570.png | none |

## Logos

Logos identify the brand only; no endorsement or partnership is implied. Each is the current logo, unmodified, on a white chip.

| Brand | File | Source | Source page | Logo URL |
| --- | --- | --- | --- | --- |
| Burger King | burger-king.svg | Wikimedia Commons (Burger King 2020 logo) | https://commons.wikimedia.org/wiki/File:Burger_King_2020.svg | https://upload.wikimedia.org/wikipedia/commons/c/cc/Burger_King_2020.svg |
