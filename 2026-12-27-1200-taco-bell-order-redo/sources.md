# Sources

| Item | Number | Official source |
| --- | --- | --- |
| Crunchwrap Supreme (shown in the app frame on slide 3) | 530 cal | https://www.tacobell.com/nutrition/info |
| Nachos BellGrande, beef | 730 cal | https://www.tacobell.com/nutrition/info |
| The usual, total | 530 + 730 = 1,260 cal | https://www.tacobell.com/nutrition/info |
| Crunchy Taco, 2 | 2 x 170 = 340 cal | https://www.tacobell.com/nutrition/info |
| Chips and Nacho Cheese Sauce | 220 cal | https://www.tacobell.com/nutrition/info |
| The redo, total | 340 + 220 = 560 cal | https://www.tacobell.com/nutrition/info |

Values are from Taco Bell's nutrition information: tacobell.com/nutrition/info embeds Taco Bell's Nutritionix calculator (https://www.nutritionix.com/taco-bell/menu/premium, read 2026-12-14): Crunchwrap Supreme 530 cal, Nachos BellGrande - Beef 730, Crunchy Taco 170, Chips and Nacho Cheese Sauce 220. Each tacobell.com product page lists the same calories (https://www.tacobell.com/food/specialties/crunchwrap-supreme 530, /food/nachos/nachos-bellgrande 730, /food/tacos/crunchy-taco 170, /food/nachos/chips-and-nacho-cheese-sauce 220, read 2026-12-14), and MACROS's Taco Bell menu data (retrieved 2026-11-27) carries the same four values. The redo keeps the same cravings (crunchy beef taco, chips with cheese) at the same chain.
Slide 3 is a real MACROS capture (origin/main 02637561, Debug, MACROS_UI_FIXTURE=1 demo data, MACROS_FIXTURE_PRO=1, status bar 9:41, production food search and Meal Photo, read-only), captured 2026-12-14 on the media iPhone 18 Pro Max simulator by a temporary, uncommitted UI test. It opens the camera and taps Choose a Photo; the Debug build's MACROS_FIXTURE_CAMERA_IMAGE hook hands that button the chain's own product image (padded or cropped to the camera's frame, no pixels of the food changed), because the simulator's Photos picker cannot be scripted. Production Meal Photo matched it to Taco Bell Crunchwrap Supreme: 530 kcal, P 15, C 74, F 20 (slide 4's number). The image read is Taco Bell's own Crunchwrap Supreme image from tacobell.com (https://www.tacobell.com/images/22362_crunchwrap_supreme_1400x800.jpg), cropped to its centre 900 x 800. Meal Photo on Taco Bell's Nachos BellGrande, Chicken Quesadilla, Cantina Chicken Soft Taco and Cantina Chicken Bowl images returned generic estimates on 2026-12-14, so slide 3 shows the Crunchwrap.
Photos are Taco Bell's own product images from tacobell.com (owner and URL under Images), with the Taco Bell logo beside each item name. The hook and recap slides keep one number each.

## Hook candidates (hooks.md)

1. H3: Counting calories? Taco Bell order redo: same place, fewer calories (chosen: M1 curiosity gap, the redo's total is hidden until slide 9. 2-second test: audience, people counting calories, in the first two words; tension, their usual Taco Bell run; specific promise, the same place for fewer calories; payoff, 1,260 against 560)
2. H3: Taco Bell order redo: same cravings, half the calories
3. H8: It's 1,260 calories. This one is 560 at Taco Bell
4. H19: Don't make this mistake when you order at Taco Bell
5. H17: Nobody told me this about a Crunchwrap Supreme
6. H6: I don't care how small it looks, count the nachos
7. H21: There's one reason your Taco Bell run blows your day
8. H5: If Taco Bell is tonight's plan, order this
9. H11: The lazy way to eat Taco Bell on a deficit
10. H20: If you're on a deficit and love Taco Bell, read this

## Images

| File | Owner | Licence | Source page | Image URL | Crop |
| --- | --- | --- | --- | --- | --- |
| tb-crunchwrap-supreme.jpg | Taco Bell | Taco Bell's own product image from its site, credited on the card | https://www.tacobell.com/food/specialties/crunchwrap-supreme | https://www.tacobell.com/images/22362_crunchwrap_supreme_1400x800.jpg | none |
| tb-nachos-bellgrande.jpg | Taco Bell | Taco Bell's own product image from its site, credited on the card | https://www.tacobell.com/food/nachos/nachos-bellgrande | https://www.tacobell.com/images/22502_nachos_bellgrande_1400x800.jpg | none |
| tb-crunchy-taco.jpg | Taco Bell | Taco Bell's own product image from its site, credited on the card | https://www.tacobell.com/food/tacos/crunchy-taco | https://www.tacobell.com/images/22100_crunchy_taco_1400x800.jpg | none |
| tb-chips-nacho-cheese.jpg | Taco Bell | Taco Bell's own product image from its site, credited on the card | https://www.tacobell.com/food/nachos/chips-and-nacho-cheese-sauce | https://www.tacobell.com/images/22500_chips_and_nacho_cheese_sauce_1400x800.jpg | none |

## Logos

Logos identify the brand only; no endorsement or partnership is implied. Each is the current logo, unmodified, on a white chip.

| Brand | File | Source | Source page | Logo URL |
| --- | --- | --- | --- | --- |
| Taco Bell | taco-bell.svg | Taco Bell website (header icon sprite, symbol logo-tacobell, saved as its own SVG) | https://www.tacobell.com/ | https://www.tacobell.com/_static/web/icons/icons.svg#logo-tacobell |
