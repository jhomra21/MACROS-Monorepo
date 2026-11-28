# Camera meal-photo evidence

Captured on the iPhone 17e simulator (iOS 27.0) on 2026-11-28. Screenshots are 900 px wide.

The simulator does not provide a live camera feed. The camera screenshot shows the app's simulator fallback hint; photo selection uses the existing DEBUG library fixture.

## Screenshots

| State | Capture |
| --- | --- |
| Add Food without a separate meal-scan row | ![Add Food](assets/add-food-no-meal-row.png) |
| Camera hint | ![Camera hint](assets/camera-hint.png) |
| Estimating a meal | ![Estimating](assets/estimating-meal.png) |
| Meal-photo review | ![Review](assets/review.png) |
| Not-food fallback with manual entry | ![Fallback](assets/fallback.png) |

The E2E run also exercised review edits, the oil prompt, logging, a volume-only drink, packaged and unclear replies, estimate failure, free-trial eligibility, and the exhausted-trial paywall. Full UI suite: 30/30 passed.
