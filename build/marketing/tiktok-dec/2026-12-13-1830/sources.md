# Sources

| Item | Number | Official source |
| --- | --- | --- |
| Banana, raw (FDC 173944), 1 medium (118 g, FDC portion) | 89 kcal per 100 g, so 105 cal (shown in the app frames) | https://fdc.nal.usda.gov/food-details/173944/nutrients |
| Apple, raw, with skin (FDC 171688), 1 medium (182 g, FDC portion) | 52 kcal per 100 g, so 94.6, shown as 95 cal in the app frames | https://fdc.nal.usda.gov/food-details/171688/nutrients |
| Yogurt, Greek, plain, nonfat (FDC 170894), 1 container (170 g, FDC portion) | 59 kcal per 100 g, so 100.3, shown as 100 cal in the app frames | https://fdc.nal.usda.gov/food-details/170894/nutrients |
| Rice, white, long-grain, regular, enriched, cooked (FDC 168878), 1 cup (158 g, FDC portion) | 130 kcal per 100 g, so 205.4, shown as 205 cal in the app frames | https://fdc.nal.usda.gov/food-details/168878/nutrients |
| Pie, pecan (FNDDS 53385000, FDC 2708015), 1 regular slice (150 g, FNDDS portion) | 449 kcal per 100 g, so 673.5, shown as 674 cal | https://fdc.nal.usda.gov/food-details/2708015/nutrients |

Remade into formats.md F2 ("Does X have more calories than these?"). The brief asked for a Crumbl cookie, but MACROS's food search does not return one: on 2026-12-07 the production food search (read-only) gave no Crumbl cookie for "crumbl", "crumbl cookie", "crumbl chocolate chip cookie" or "crumbl pink sugar" (only Kellogg's Crumbl cereal and unrelated crumbles), and its restaurant catalog has no Crumbl menu. Crumbl's own nutrition data for the store page crumblcookies.com/nutrition/tx114th lists the Chocolate Chip Cookie at 540 cal per whole cookie (its public api.crumbl.com nutrition query, checked 2026-12-07), so the app could not show a matching number. The F2 fallbacks were then checked: no Starbucks holiday drink (Peppermint Mocha and others) is in the app's Starbucks menu, so the treat is a pie slice, which the app's generic foods carry (Pie, Pecan, FNDDS 53385000).

All values are USDA FoodData Central, checked 2026-12-07, with FDC's own portion weights, the same data the app's generic entries use: banana 89 x 1.18 = 105.02, apple 52 x 1.82 = 94.64, Greek yogurt 59 x 1.70 = 100.3, white rice 130 x 1.58 = 205.4, pecan pie 449 x 1.50 = 673.5. The app shows them as 105, 95, 100, 205 and 674 kcal; the answer line uses 674, the app's whole-number display of 673.5. The four foods total 505 (105 + 95 + 100 + 205), which Today shows before the pie; the slice alone adds 674, so Today ends at 1179 (505 + 673.5 = 1178.5). Every number on screen is in the app frames except the answer line.

The app frames show MACROS (release/1.3 Debug, MACROS_UI_FIXTURE=1, MACROS_FIXTURE_PRO=1, demo day with Today's four demo entries swiped away first, status bar 9:41, production food search read-only) logging Banana (1 medium), Apple (1 medium), Greek Yogurt (3/4 cup, 170 g), White Rice (1 cup cooked, 158 g) and then Pie, Pecan at 150 g (one regular slice); Today goes 0, 105, 200, 300, 505, 1179. Recorded on the iPhone 17 simulator because the iPhone 17e was claimed by another task. Searching, typing and the gram stepper taps are cut; nothing is sped up. The opening frames show Wikimedia Commons photos of a pecan pie slice, a banana, an apple, plain yogurt and a bowl of rice (owner and licence under Images). No brand is named, so no logo is shown.

On 2026-12-09 the frame 1 hook text changed to "Counting calories? Is this pie slice more than all four?" (the audience named, M1); the numbers are unchanged.

## Hook candidates (hooks.md)

1. H16: Does one slice of pecan pie have more calories than these? (chosen: M1 curiosity gap. 2-second test: audience, people eating holiday dessert while watching calories, named by the pie; tension, a guess against four foods on screen; specific promise, one slice against these four; payoff, Today shows the four at 505, then the slice alone adds 674, and the answer line says it)
2. H16: One slice of pecan pie or all four of these?
3. H16: Trying to lose weight this December? Pie or these four?
4. H14: Same calories? One slice of pie or a whole day of snacks
5. H17: Nobody told me this about a slice of pecan pie
6. H15: You're eating a whole day of snacks if you have this slice
7. H6: I don't care how small the slice looks, guess this one
8. H5: If pie is on the table this week, watch this
9. H16: Banana, apple, yogurt and rice, or one slice of pie?
10. H21: There's one dessert that outweighs four foods

## Images

| File | Owner | Licence | Source page | Image URL | Crop |
| --- | --- | --- | --- | --- | --- |
| wm-pecan-pie-slice.jpg | Stu Spivack | CC BY-SA 2.0 | https://commons.wikimedia.org/wiki/File:Pecan_pie_slice_(cropped).jpg | https://upload.wikimedia.org/wikipedia/commons/4/48/Pecan_pie_slice_%28cropped%29.jpg | none |
| wm-banana.jpg | Evan-Amos | CC BY-SA 3.0 | https://commons.wikimedia.org/wiki/File:Banana-Single.jpg | https://upload.wikimedia.org/wikipedia/commons/8/8a/Banana-Single.jpg | none |
| wm-apple.jpg | Renee Comet | Public domain | https://commons.wikimedia.org/wiki/File:Apple_(1).jpg | https://upload.wikimedia.org/wikipedia/commons/b/b1/Apple_%281%29.jpg | none |
| wm-plain-yogurt.jpg | Alabama Extension | CC0 | https://commons.wikimedia.org/wiki/File:Plain_Yogurt.jpg | https://upload.wikimedia.org/wikipedia/commons/1/1b/Plain_Yogurt.jpg | none |
| wm-bowl-of-rice.jpg | Douglas Perkins | CC0 | https://commons.wikimedia.org/wiki/File:A_bowl_of_rice.jpg | https://upload.wikimedia.org/wikipedia/commons/d/d6/A_bowl_of_rice.jpg | none |
