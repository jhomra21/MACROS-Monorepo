# Typed quantity entry

Status: implemented on branch `delight/logging` for MACROS 1.4, 2026-12-11. Pending: owner device check and merge. Move to completed when it ships.

## Settled rules (as built)

- Servings and Grams values are text fields (`QuantityAmountField`) beside the steppers in `FoodQuantitySection` and on the camera card's Servings row. Steppers stay.
- Valid input is positive and finite: servings 0.01 to 1,000, grams 0.1 to 10,000. Amounts round to two decimals, so the stored value is the value shown.
- Digits and at most one separator. Either `.` or `,` reads as the locale's decimal separator. No minus, no exponent, no grouping.
- Tapping the value clears it and shows the current amount as the prompt; a blank field means unchanged.
- While typing, a valid number applies at once. Anything else applies 0, which keeps Log disabled. When typing ends, an invalid entry is dropped, the amount from before typing returns, and a short message explains.
- A stepper tap or a mode switch ends typing first, then steps from the typed amount (grams and servings convert with the existing math).
- Volume-only foods keep the existing rule: Grams stays closed until the user supplies grams per serving. Nothing infers grams.
- VoiceOver: the field reads "Servings amount" or "Grams amount" and invalid input is announced. At accessibility sizes the row stacks.
- Pure rules live in `QuantityInput` and `QuantityTypedEditor` (`QuantityInputTests`). E2E: `LoggingSpeedUITests`.

Follow-up still open: update the blog draft line on branch `web/blog-drafts` when this ships.

Original proposal, 2026-11-07:

## Problem

Users can't type an exact amount. `cal-macro-tracker/App/FoodQuantitySection.swift` shows the Servings and Grams values as plain text beside a `Stepper`:

- Servings step by 0.25, with a 0.25 minimum (lines 132–142).
- Grams step by 5 g, with a 1 g minimum (lines 144–154).

Someone who weighed 137 g can't log 137 g; the nearest stepper values are 136 g and 141 g. The camera scan card's Servings stepper (`Features/Scan/Camera/FoodCameraResultPanel.swift`) has the same limit. People work around it by changing grams per serving, which corrupts the saved food.

## Goal

Let users tap the Servings or Grams value and type the exact amount, while keeping the steppers for quick changes. This applies everywhere `FoodQuantitySection` is used (log editor, camera Edit details, meal component quantity) and on the camera card's Servings value.

## Requirements to settle before building

- Validation: positive, finite values only; decide the upper bounds; servings allow decimals; grams allow decimals or whole numbers only.
- Locale decimal separators and the number pad's missing minus key.
- What a stepper tap does after a typed value: step from the typed value.
- Keep the deterministic math: servings × per-serving values, or grams ÷ grams per serving. Never infer grams for volume-only servings.
- VoiceOver and Dynamic Type for the editable value.

## Validation

Write the failure modes first, then the code. Run E2E on the media or disposable simulator, covering typed servings, typed grams, invalid input, switching modes after typing, and the camera card.

## Website follow-up

The blog draft "Serving size vs. the whole package" (branch `web/blog-drafts`) tells readers that the steppers may not land on their weighed amount. Update that line when this ships.
