# Meal photo error messages, 1.5.1 (build 79)

Evidence for the clearer meal photo error messages shipped in MACROS 1.5.1 build 79. Source commit `0406f3f0` on `fix/meal-photo-errors-1.5.1`.

The four screenshots come from the new `MealPhotoUITests` error tests, which ran on the iPhone 17e simulator (iOS 27.0). They were resized to 600 px wide and saved as JPEG.

| File | Message shown |
| --- | --- |
| `meal-error-offline.jpg` | "You're offline. Enter foods manually, or try the photo again when you're connected." |
| `meal-error-daily-limit.jpg` | "You've reached today's meal photo limit. Enter foods manually or try again tomorrow." |
| `meal-error-rate-limited.jpg` | "Too many scans right now. Wait a minute and try again, or enter foods manually." |
| `meal-error-timeout.jpg` | "The scan took too long. Try again or enter foods manually." |

In each screenshot the message is fully visible, does not overlap other controls, and "Search", "Enter manually" and "Retake" are present.

Raw run output (logs, `.xcresult` bundles, and the full screenshot set) stays in the ignored `build/evidence/2026-12-27-b79/` folder and is not tracked.
