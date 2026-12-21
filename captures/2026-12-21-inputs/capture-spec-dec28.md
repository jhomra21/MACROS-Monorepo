# Capture spec: slide 3 for the Dec 28 carousels

Each post needs its own real MACROS capture saved as `_app/<slot>.png` (1260 x 2736, iPhone 17, stock appearance) in the toolchain folder build/evidence/2026-12-20-tiktok/new. Then run `python build.py <slot>` and `python verify.py <slot>`. Never manual search, never reuse one capture across posts, no Free/Pro/price UI on screen.

Inputs are in captures/2026-12-21-inputs/ on branch transfer/tiktok-capture-inputs-2026-12-21 (and in build/evidence/2026-12-21-tiktok/inputs/ here).

## 2026-12-28-0800-dunkin-orders

Slot: Mon Dec 28, 2026 08:00 CT  
Feature: **Meal Photo**  
Slide 3 line: "Now I snap my order and get the numbers"  

Point Meal Photo at `dunkin-sourdough-breakfast-sandwich.jpg` (Dunkin's own image of the **Sourdough Breakfast Sandwich**), confirm the item, and capture the result.

The result must show **630 cal | 30 g protein** (Dunkin' nutrition guide, row "Sourdough Breakfast Sandwich", 1 sandwich; source https://assets.ctfassets.net/ubkcphxhphh0/6eWteuQMjRtyQjxnYls5a1/978d4208c77de257455362434eb59b90/DD_W9_nutrition_guide.pdf). The sandwich alone, not the latte. Correct the item in review if the estimate differs.

## 2026-12-28-1200-whole-foods-snacks

Slot: Mon Dec 28, 2026 12:00 CT  
Feature: **Label scan**  
Slide 3 line: "Now I scan the label right in the aisle"  

Product: **365 by Whole Foods Market Original Family Size Beef Jerky**  
Product image: `whole-foods-beef-jerky-product.jpg`  
Label image to scan: `whole-foods-beef-jerky-nutrition-facts.jpg`  
Nutrition Facts: 1 oz (28 g): **80 cal, 11 g protein** (8 servings per container; source https://www.wholefoodsmarket.com/grocery/product/365-by-whole-foods-market-original-family-size-beef-jerky-8-ounce-b07qg4k8k6).

Scan the label and capture the review or result screen showing those numbers for one serving.

## 2026-12-28-1830-olive-garden-swaps

Slot: Mon Dec 28, 2026 18:30 CT  
Feature: **Today rings**  
Slide 3 line: "Now I check what's left in my day first"  

Log the swap **Shrimp Scampi** (Dinner menu) on Today and capture the Today rings with the calories left after it. Use a day with only this entry so the rings read clearly.

| Item | Calories | Protein | Carbs | Fat |
| --- | --- | --- | --- | --- |
| Shrimp Scampi (logged swap) | 490 cal | 29 g | 52 g | 18 g |

Source: https://media.olivegarden.com/en_us/pdf/olive_garden_nutrition.pdf (Olive Garden US nutrition guide, file code US_112326), Dinner section, page 9, row "Shrimp Scampi" (Calories 490, Total Fat 18 g, Total Carbs 52 g, Protein 29 g).

The usual order it replaces is Shrimp Alfredo (1390 cal, 60 g protein; same PDF, Dinner page 9). The slide 4 chip reads -900 cal, -31 g protein.

