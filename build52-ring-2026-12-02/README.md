# Today ring whole-number display

Simulator: iPhone 17 (iOS 27.0), using the MealPhoto UI-test fixture.

- Before logging: Today shows 1,310 calories and whole-number macro totals.
- After logging: the ring shows 1,896 calories and 127 g protein, 206 g carbs, and 64 g fat. The logged salmon and rice rows retain fractional calorie values, confirming the fix is display-only.
- The UI test also confirms the ring and all three macro accessibility summaries announce whole numbers.

![Today before logging the fixture meal](today-before-log.png)

![Today after logging the fixture meal](today-after-log.png)
