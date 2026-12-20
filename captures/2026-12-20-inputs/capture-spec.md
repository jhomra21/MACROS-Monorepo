# Capture spec: slide 3 for the Dec 25 to Dec 27 carousels

Each post needs its own real MACROS capture saved as `_app/<slot>.png` (1260 x 2736, iPhone 17, stock appearance). Then run `python build.py <slot>` and `python verify.py <slot>`; verify stops reporting slide 3 as PENDING once the file exists. Never manual search, never reuse one capture across posts, no Free/Pro/price UI on screen.

Feature order across the 9 slots: label scan, saved meal, Meal Photo, Today rings, saved meal, label scan, saved meal, Meal Photo, Today rings (no feature repeats back to back).

## 2026-12-25-0800-stocking-candy

Slot: Fri Dec 25, 2026 08:00 CT  
Feature: **Label scan**  
Slide 3 line: "Now I scan the bag before it goes in"  
Output: `_app/2026-12-25-0800-stocking-candy.png`

Product: **York Dark Chocolate Peppermint Patties**  
Product image: `_capture_inputs/2026-12-25-0800-stocking-candy_product.jpg`  
Label image to scan: `_capture_inputs/2026-12-25-0800-stocking-candy_label.jpg`  
Nutrition Facts: Per 2 pieces (27 g): **100 cal, <1 g protein** (Per 2 pieces (27 g), from the Nutrition Facts on the hersheyland.com product page).

Scan the label and capture the review or result screen showing those numbers for one serving.

## 2026-12-25-1200-kroger-meal-prep

Slot: Fri Dec 25, 2026 12:00 CT  
Feature: **Saved meal**  
Slide 3 line: "Now my prepped lunch logs in one tap"  
Output: `_app/2026-12-25-1200-kroger-meal-prep.png`

Build this meal from its ingredients in MACROS with the exact amounts below, save it, then capture it logged in one tap on Today (or the saved meal detail showing the totals).

Saved meal name: **Chicken, Broccoli & Asparagus** (target 301 cal | 42 g protein)

| Ingredient | Amount to enter | Per 100 g or per serving (source) | Gives |
| --- | --- | --- | --- |
| Chicken breast | 170 g | 110 cal, 23 g protein per 4 oz (112 g) (Kroger label) | 167.0 cal, 34.91 g |
| Broccoli | 150 g | 20 cal, 2 g protein per 1 cup (85 g) (Kroger label) | 35.3 cal, 3.53 g |
| Asparagus | 150 g | 20 cal, 2.2 g protein per 100 g (USDA 168389) | 30.0 cal, 3.30 g |
| Olive oil | 1/2 Tbsp | 120 cal, 0 g protein per 1 Tbsp (15 mL) (Kroger label) | 60.0 cal, 0.00 g |
| Garlic | 6 g | 149 cal, 6.36 g protein per 100 g (USDA 169230) | 8.9 cal, 0.38 g |

The capture must show 301 cal and 42 g protein, the same as the recipe card. If the app lands 1 off from per-ingredient rounding, adjust grams and update the card, never the other way.

## 2026-12-25-1830-kfc-orders

Slot: Fri Dec 25, 2026 18:30 CT  
Feature: **Meal Photo**  
Slide 3 line: "Now I snap my tray and get the numbers"  
Output: `_app/2026-12-25-1830-kfc-orders.png`

Point Meal Photo at `_capture_inputs/2026-12-25-1830-kfc-orders_meal-photo.jpg` (the chain's own image of **2 Original Recipe Breasts**), confirm the item, and capture the result.

The result must show **780 cal | 78 g protein** (Sum of the KFC guide values: 2 x Original Recipe Breast (390 cal, 39 g)). Correct the item in review if the estimate differs.

## 2026-12-26-0800-dennys-swaps

Slot: Sat Dec 26, 2026 08:00 CT  
Feature: **Today rings**  
Slide 3 line: "Now I check what's left in my day first"  
Output: `_app/2026-12-26-0800-dennys-swaps.png`

Log the swap **Fit Slam** (450 cal, 27 g protein; 1 item as served, guide row "Fit Slam") on Today and capture the Today rings with the calories left after it.
The usual order it replaces is All-American Slam (1200 cal, 55 g). Use a day with only this entry so the rings read clearly.

## 2026-12-26-1200-five-ingredient-meal-prep

Slot: Sat Dec 26, 2026 12:00 CT  
Feature: **Saved meal**  
Slide 3 line: "I saved each prep once, now it's one tap"  
Output: `_app/2026-12-26-1200-five-ingredient-meal-prep.png`

Build this meal from its ingredients in MACROS with the exact amounts below, save it, then capture it logged in one tap on Today (or the saved meal detail showing the totals).

Saved meal name: **Steak, Mash & Veggies** (target 393 cal | 38 g protein)

| Ingredient | Amount to enter | Per 100 g or per serving (source) | Gives |
| --- | --- | --- | --- |
| Sirloin steak | 150 g | 140.144 cal, 21.975 g protein per 100 g (USDA 2727574) | 210.2 cal, 32.96 g |
| Potato | 150 g | 79 cal, 2.14 g protein per 100 g (USDA 170027) | 118.5 cal, 3.21 g |
| Carrot | 80 g | 41 cal, 0.93 g protein per 100 g (USDA 170393) | 32.8 cal, 0.74 g |
| Bok choy | 80 g | 20.259 cal, 1.02375 g protein per 100 g (USDA 2685572) | 16.2 cal, 0.82 g |
| Red pepper | 60 g | 26 cal, 0.99 g protein per 100 g (USDA 170108) | 15.6 cal, 0.59 g |

The capture must show 393 cal and 38 g protein, the same as the recipe card. If the app lands 1 off from per-ingredient rounding, adjust grams and update the card, never the other way.

## 2026-12-26-1830-sams-club-finds

Slot: Sat Dec 26, 2026 18:30 CT  
Feature: **Label scan**  
Slide 3 line: "Now I scan the label right in the aisle"  
Output: `_app/2026-12-26-1830-sams-club-finds.png`

Product: **Member's Mark 30g High Protein Nutritional Shake, Chocolate**  
Product image: `_capture_inputs/2026-12-26-1830-sams-club-finds_product.jpg`  
Label image to scan: `_capture_inputs/2026-12-26-1830-sams-club-finds_label.jpg`  
Nutrition Facts: Per 11 fl oz carton: **160 cal, 30 g protein** (Per 11 fl oz carton, samsclub.com Highlights and Specifications ("Calories per serving: 160", "Protein per serving: 30 g")).

Scan the label and capture the review or result screen showing those numbers for one serving.

## 2026-12-27-0800-aldi-meal-prep

Slot: Sun Dec 27, 2026 08:00 CT  
Feature: **Saved meal**  
Slide 3 line: "Now Sunday prep logs all week in one tap"  
Output: `_app/2026-12-27-0800-aldi-meal-prep.png`

Build this meal from its ingredients in MACROS with the exact amounts below, save it, then capture it logged in one tap on Today (or the saved meal detail showing the totals).

Saved meal name: **Salmon, Rice & Peas** (target 446 cal | 33 g protein)

| Ingredient | Amount to enter | Per 100 g or per serving (source) | Gives |
| --- | --- | --- | --- |
| Atlantic salmon | 120 g | 208 cal, 20.42 g protein per 100 g (USDA 175167) | 249.6 cal, 24.50 g |
| Brown rice (cooked) | 100 g | 123 cal, 2.74 g protein per 100 g (USDA 169704) | 123.0 cal, 2.74 g |
| Peas | 60 g | 77 cal, 5.22 g protein per 100 g (USDA 170016) | 46.2 cal, 3.13 g |
| Broccoli | 80 g | 34 cal, 2.82 g protein per 100 g (USDA 170379) | 27.2 cal, 2.26 g |

The capture must show 446 cal and 33 g protein, the same as the recipe card. If the app lands 1 off from per-ingredient rounding, adjust grams and update the card, never the other way.

## 2026-12-27-1200-qdoba-orders

Slot: Sun Dec 27, 2026 12:00 CT  
Feature: **Meal Photo**  
Slide 3 line: "Now I snap my bowl and see the numbers"  
Output: `_app/2026-12-27-1200-qdoba-orders.png`

Point Meal Photo at `_capture_inputs/2026-12-27-1200-qdoba-orders_meal-photo.jpg` (the chain's own image of **Chicken Queso Burrito**), confirm the item, and capture the result.

The result must show **1050 cal | 51 g protein** (1 entree as served, guide row "Chicken Queso Burrito"). Correct the item in review if the estimate differs.

## 2026-12-27-1830-burger-king-swaps

Slot: Sun Dec 27, 2026 18:30 CT  
Feature: **Today rings**  
Slide 3 line: "Now I just check what I have left today"  
Output: `_app/2026-12-27-1830-burger-king-swaps.png`

Log the swap **Bacon Double Cheeseburger** (500 cal, 30 g protein; 1 item as listed in the bk.com nutrition explorer) on Today and capture the Today rings with the calories left after it.
The usual order it replaces is Bacon King (1260 cal, 69 g). Use a day with only this entry so the rings read clearly.

