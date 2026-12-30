# TikTok slide 3: saved-meal screenshots

- Device: iPhone 17 simulator, iOS 27.0, UDID 918D29B9-97D3-42C0-9C47-00605E01E8DB
- Size: 1206x2622 raw PNG from `xcrun simctl io screenshot`, not edited
- App: MACROS 1.6 (80), Debug build of commit c6d2139f (same app code as origin/main at push time; only the build number differs)
- Data: UI test fixture (MACROS_UI_FIXTURE=1, in-memory store, no account, not Pro). The ingredients were added as custom foods
  and saved as meals by a seed step added only to a /tmp copy of the source. A UI test (also /tmp only) opened each meal.
  Nothing was logged. No product UI changed.
- Status bar: 9:41, full signal and battery (the battery icon shows the charging bolt). Light mode, English.

Use the first view of each meal (name, total, first ingredients). The -2 view shows the rest of the ingredients, without the total.
Rows are in alphabetical order, as the app sorts them.

## chili-saved-meal.png
Beef & Bean Chili, 1 meal, 418.6 kcal, P 41.4, C 36.6, F 10.9.
Rows: 93% lean beef 150 g 228, Diced tomatoes 121 g 25, Frozen corn 40 g 37.2.
-2 view: 93% lean beef, Diced tomatoes, Frozen corn, Green pepper 40 g 8, Kidney beans 130 g 110, Red pepper 40 g 10.4.

## burrito-saved-meal.png
Bacon Kale Breakfast Burrito, 1 meal, 421.3 kcal, P 31.2, C 26.4, F 20.5.
Rows: Bacon 12 g 65.8, Egg 50 g 71.5, Egg whites 100 g 52.
-2 view: Bacon (partly under the title bar), Egg, Egg whites, Flour tortilla 48 g 146.9, Kale 30 g 10.5, Monterey cheese 20 g 74.6.

## Notes
- The request said 421.2 kcal for the burrito. Its six values add up to 421.3, which the app shows. Rounded it is still 421.
- The app draws a green pepper icon for "Red pepper", and a generic fork icon for tomatoes, tortilla and kale.
