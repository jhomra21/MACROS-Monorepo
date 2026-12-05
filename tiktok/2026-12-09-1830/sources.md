# Sources

| Item | Number | Official source |
| --- | --- | --- |
| Chick-fil-A Chicken Sandwich | 420 cal (shown in the app frames) | https://www.chick-fil-a.com/menu/entrees/chick-fil-a-chicken-sandwich |
| Chick-fil-A Cobb Salad (nuggets, toppings and dressing) | 830 cal | https://www.chick-fil-a.com/menu/salads/cobb-salad |

Values are from each item's page on chick-fil-a.com, checked 2026-12-04; the Cobb Salad page says its values are per salad and include toppings and dressing. The app frames show MACROS (release/1.3 Debug, MACROS_FIXTURE_PRO=1, demo day, production food search read-only) logging the Chick-fil-A Chicken Sandwich (420 kcal, Today 1310 to 1730) and then the Chick-fil-A Cobb Salad (830 kcal, Today 1730 to 2560). Typing and search waits are cut; nothing is sped up. The 3D foods are our own unbranded renders. The Dec 9 carousel uses Chick-fil-A's Grilled Nuggets, not these items.

## Hook candidates (hooks.md)

1. H16: Salad or chicken sandwich. Which has more calories? (chosen: the salad looks like the safe pick, the guess holds until the app logs both)
2. H16: Trying to lose weight? Which has more calories?
3. H16: Which Chick-fil-A order has more calories?
4. H15: You're eating more if you order the salad
5. H5: If you're grabbing Chick-fil-A at the airport, watch this
6. H6: I don't care how healthy it looks, guess this one
7. H1: Order with me at Chick-fil-A on a deficit
8. H16: Cobb salad or sandwich? Lock in your guess
9. H2: So I wanted to eat light and ordered the salad?
10. H11: The lazy way to eat Chick-fil-A at the airport
