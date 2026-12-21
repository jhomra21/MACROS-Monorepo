# Capture spec: slide 3 for the Dec 23 trial carousel

Needs one real MACROS capture saved as `trial/_app/2026-12-23-1830-high-protein-meals.png` (1260 x 2736, iPhone 17, stock appearance). Then run `python build_trial.py` and `python verify_trial.py` in `build/evidence/2026-12-21-tiktok/trial/`; verify stops reporting slide 3 as PENDING once the file exists. Never manual search, never reuse a capture from another post, no Free/Pro/price UI on screen.

## 2026-12-23-1830-high-protein-meals

Slot: Wed Dec 23, 2026 18:30 CT  
Feature: **Saved meal**  
Slide 3 line: "Now each dinner I saved logs in one tap"  
Output: `_app/2026-12-23-1830-high-protein-meals.png`

Build this meal from its ingredients in MACROS with the exact amounts below, save it, then capture it logged in one tap on Today (or the saved meal detail showing the totals).

Saved meal name: **Salmon, Asparagus & Rice** (target 467 cal | 34 g protein)

| Ingredient | Amount to enter | Per 100 g (source) | Gives |
| --- | --- | --- | --- |
| Atlantic salmon | 140 g | 208 cal, 20.42 g protein per 100 g (USDA 175167) | 291.2 cal, 28.59 g |
| Asparagus | 100 g | 20 cal, 2.2 g protein per 100 g (USDA 168389) | 20.0 cal, 2.20 g |
| Rice (cooked) | 120 g | 130 cal, 2.69 g protein per 100 g (USDA 168878) | 156.0 cal, 3.23 g |

The capture must show 467 cal and 34 g protein, the same as the meal slide. If the app lands 1 off from per-ingredient rounding, adjust grams and update the slide, never the other way.
