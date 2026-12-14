// Cuts the raw Dec 11-24 TikTok takes into the 30 fps clips the TikTok videos and carousel app frames read.
// Cuts only remove idle frames (typing, waits) and nothing is sped up; the last frame holds to fill each clip.
import { existsSync, mkdirSync } from "node:fs";
import { type Segment, cutClip, duration } from "./clip-cut.ts";
import { fromRoot } from "./paths.ts";

/** Raw iPhone 17e takes (1170 x 2532) from `simctl io recordVideo` while a temporary UI test drove each flow (README, "TikTok Dec 11-24"). */
const RAW = fromRoot("build/marketing/tiktok-dec/sources");

const OUT = fromRoot("tools/media/trailer/public/screens/tiktok-dec");

/** Per take: clip length in seconds and the raw segments, in seconds of the recording. */
const CUTS = {
  // Add Food search for "panera chicken", keyboard dismissed: Panera wraps and salads with calories and protein.
  "panera-search": { seconds: 4, segments: [[26.5, 30.5]] },
  // Add Food search for "popcorn", keyboard dismissed: the generic popcorn results.
  "popcorn-search": { seconds: 4, segments: [[24.7, 28.7]] },
  // A photo of the Friendly Farms Greek yogurt label: the card reads 100 kcal, then Logged as Greek yogurt (typing cut).
  "yogurt-scan": { seconds: 6, segments: [[22.6, 27.4], [35.7, 36.9]] },
  // A photo of the Häagen-Dazs label: 310 kcal a serving, each tap of the servings stepper up to 2.5, then Logged (typing cut).
  "icecream-scan": { seconds: 6, segments: [[23.0, 24.4], [27.7, 28.3], [29.5, 30.1], [31.4, 32.0], [33.3, 33.9], [35.2, 35.8], [37.0, 37.8], [52.2, 53.0]] },
  // Recorded 2026-12-12 on the iPhone 17e: Today at 1310, the camera reading the Commons bagel photo (Choose a Photo, Meal Photo),
  // the Bagel match set to 105 g (one medium bagel) at 277 kcal, the card at 277 kcal, then Today at 1587. The first 85 g
  // estimate, typing and the oil prompt are cut.
  "bagel-log": { seconds: 5.1, segments: [[19.8, 20.8], [33.5, 34.8], [48.6, 49.4], [52.3, 53.3], [59.3, 60.3]] },
  // Recorded on the iPhone 17 (1206 x 2622; the 17e was claimed by another task). Today cleared to 0, then each food's Log Food tap
  // into Today: Banana 105, Apple 200, Greek Yogurt 300, White Rice 505, then Pie, Pecan at 150 g, Today 1179. Searching is cut.
  "pie-run-log": { seconds: 7.6, segments: [[43.7, 44.2], [58.1, 59.5], [76.7, 78.0], [95.2, 96.5], [114.0, 115.3], [149.7, 151.5]] },
  // A photo of the Barilla Thin Spaghetti label: 200 kcal a serving, each tap of the servings stepper up to 2, then Logged (typing cut).
  "pasta-scan": { seconds: 6, segments: [[24.6, 25.4], [25.8, 27.0], [28.4, 29.1], [30.2, 30.9], [32.1, 32.8], [34.0, 34.9], [48.0, 49.0]] },
  // Today at 1310, the "muffin" results, Muffin, Fruit (1 medium), Log Food; Today at 1797.5.
  "muffin-log": { seconds: 5.1, segments: [[12.8, 13.8], [22.0, 23.4], [25.4, 27.2], [29.0, 29.9]] },
  // Recorded on the iPhone Air (1260 x 2736) from a cleared Today. The "popeyes classic tenders" results, the 5-piece Log Food
  // tap, Today 650; the "popeyes cajun fries" results, the Large Log Food tap, Today 1390. Typing and searching are cut.
  "popeyes-usual-log": { seconds: 3.2, segments: [[38.4, 39.0], [45.0, 45.9], [55.2, 55.8], [61.8, 62.8]] },
  // Same device and start. The "blackened tenders" results, the 5-piece Log Food tap, Today 280; the "popeyes mashed potatoes"
  // results, the Regular Log Food tap, Today 390. Typing and searching are cut.
  "popeyes-redo-log": { seconds: 3, segments: [[34.0, 34.5], [40.4, 41.3], [51.6, 52.1], [57.2, 58.3]] },
  // Add Food search for "wake-up wrap", keyboard dismissed: Dunkin' wraps with calories and protein.
  "dunkin-search": { seconds: 4, segments: [[27.6, 31.6]] },
  // Add Food search for "popeyes tenders", keyboard dismissed.
  "popeyes-search": { seconds: 4, segments: [[25.0, 29.0]] },
  // Add Food search for "stuffing", keyboard dismissed: the generic stuffing results.
  "stuffing-search": { seconds: 4, segments: [[24.3, 28.3]] },
  // Today at 1310, the "greek yogurt" results, Greek Yogurt (3/4 cup, 17 g protein), Log Food; Today at 1410.
  "greek-log": { seconds: 6, segments: [[30.5, 31.6], [41.1, 42.9], [45.2, 47.1], [48.8, 50.0]] },
  // Today at 1310, the "almonds" results, Almonds, Salted (1 oz), Log Food; Today at 1480.4.
  "almonds-log": { seconds: 5.1, segments: [[12.7, 13.7], [21.8, 23.2], [25.3, 27.1], [28.7, 29.6]] },
  // Today at 1310, the "chipotle chicken" results, Chipotle's Chicken (4 oz, 32 g protein), Log Food; Today at 1490.
  "chipotle-log": { seconds: 5.1, segments: [[13.5, 14.6], [28.9, 30.5], [33.0, 34.4], [36.5, 37.5]] },
  // Today at 1310, the "stuffing" results, Bread Stuffing (1 cup), Log Food; Today at 1664, still under the goal.
  "stuffing-log": { seconds: 6, segments: [[15.8, 16.9], [25.2, 27.0], [29.4, 31.3], [33.0, 34.2]] },
  // Today at 1310, the "pizza" results, Pizza (1 piece), Log Food; Today at 1686.
  "pizza-log": { seconds: 6, segments: [[12.6, 13.7], [22.0, 23.8], [25.9, 27.8], [29.4, 30.6]] },
  // Today at 1310, the "olive oil" results, Olive Oil (1 tablespoon), Log Food; Today at 1436.
  "oil-log": { seconds: 6, segments: [[12.8, 13.9], [22.5, 24.3], [26.3, 28.2], [29.8, 31.0]] },
  // Today, then Insights: the logging streak, weight and calorie trends, scrolled once.
  "insights": { seconds: 6, segments: [[15.2, 16.0], [17.5, 21.5], [22.6, 23.8]] },
  // Today, Add Food, then the "eggnog" results with the keyboard dismissed.
  "eggnog-search": { seconds: 5.1, segments: [[12.0, 13.1], [19.8, 20.8], [24.4, 27.4]] },
  // Add Food search for "dominos chicken", keyboard dismissed: Domino's chicken items.
  "dominos-search": { seconds: 4, segments: [[26.0, 30.0]] },
  // Add Food search for "five guys", keyboard dismissed: Five Guys fries and burgers.
  "fiveguys-search": { seconds: 4, segments: [[25.3, 29.3]] },
  // Add Food search for "original hot chocolate", keyboard dismissed: Dunkin's Original Hot Chocolate sizes.
  "dunkin-cocoa-search": { seconds: 4, segments: [[46.3, 50.3]] },
  // Add Food search for "dominos sandwich", keyboard dismissed: Domino's sandwiches, matching the nutrition guide.
  "dominos-sandwich": { seconds: 4, segments: [[30.1, 34.1]] },
  // Today at 1310, the "turkey" results, Turkey, Light Meat (1 medium slice, 17.3 g protein), Log Food; Today at 1393.4.
  // The take leaves the app for the Home Screen at 30.9 s, so the cut ends there and Today holds.
  "turkey-log": { seconds: 5.1, segments: [[13.5, 14.6], [23.2, 24.8], [27.0, 28.4], [30.4, 30.9]] },
  // The "egg mcmuffin" results, McDonald's Egg McMuffin (310 kcal), Log Food, then Today at 1620. Carousel app frame.
  "mcmuffin-log": { seconds: 4, segments: [[149.5, 150.5], [154.0, 155.0], [158.0, 160.0]] },
  // Today at 1310, Add Food, the McDonald's Cheeseburger (300 kcal), Log Food, Today at 1610; then Medium World Famous Fries
  // (320 kcal), Log Food, Today at 1930. Typing and searching are cut.
  "burger-fries-log": { seconds: 7.6, segments: [[26.8, 27.8], [34.6, 35.6], [41.2, 43.2], [56.2, 57.2], [63.2, 65.8]] },
  // Today at 1310, the "skinnypop" results, SkinnyPop Popcorn (150 kcal), Log Food, Today at 1460; then the Lay's results,
  // Lay's Classic Potato Chips (160 kcal), Log Food, Today at 1620. Typing and searching are cut.
  "popcorn-chips-log": { seconds: 7.6, segments: [[54.5, 55.5], [65.6, 66.6], [69.6, 71.6], [82.5, 83.5], [89.4, 92.0]] },
  // Today at 1310, the "chalupa supreme" results (Beef 350 kcal at the top), then the Crunchy Taco Supreme results, Log Food,
  // Today at 1500. Typing and searching are cut.
  "taco-swap-log": { seconds: 7.6, segments: [[21.0, 22.0], [30.2, 32.6], [36.4, 37.8], [41.0, 42.0], [45.4, 47.2]] },
  // A photo of the Nutella label: finding foods, the card at 200 kcal (renaming cut), each tap of the servings stepper to 2
  // (400 kcal), then Logged.
  "nutella-scan": { seconds: 6, segments: [[27.6, 28.6], [40.0, 40.8], [45.7, 46.3], [46.9, 47.5], [48.1, 48.7], [50.7, 51.7], [55.7, 57.1]] },
  // Today at 1310, the Chick-fil-A Chicken Sandwich (420 kcal), Log Food, Today at 1730; then the Cobb Salad (830 kcal),
  // Log Food, Today at 2560. Typing and searching are cut.
  "cobb-sandwich-log": { seconds: 7.6, segments: [[19.0, 19.9], [28.5, 29.7], [32.5, 33.4], [37.3, 38.3], [47.5, 48.7], [51.5, 52.4], [55.3, 56.8]] },
  // Today at 1310, the Mitten Shaped Shortbread cookie (410 kcal), Log Food, Today at 1720; then the 20 fl oz Signature
  // Hot Chocolate (420 kcal), Log Food, Today at 2140. Typing and searching are cut.
  "cookie-cocoa-log": { seconds: 7.6, segments: [[13.0, 13.9], [23.3, 24.5], [26.0, 26.9], [30.3, 31.3], [41.3, 42.5], [45.5, 46.4], [50.3, 51.8]] },
  // Dec 19-23 remakes: real Open Food Facts label photos read by the camera sheet's Choose a Photo path (iPhone Air, 1260 x 2736,
  // release/1.3 Debug, MACROS_FIXTURE_PRO=1). Each scan keeps the photo landing and "Finding foods in your photo", then the result
  // card landing; the wait while it reads, the typing of the name and the idle holds are cut. Nothing is sped up.
  // DiGiorno Three Meat label: 310 kcal, renamed "Three meat pizza"; SkinnyPop label: 150 kcal, renamed "Popcorn"; Sargento
  // string cheese label: 80 kcal, then four taps of the servings stepper to 2 (160 kcal).
  "pizza-pile-scan": { seconds: 7.5, segments: [[30.15, 30.9], [43.7, 45.1], [53.7, 54.05], [54.8, 55.5], [68.0, 68.6],
    [77.75, 78.35], [79.1, 79.9], [82.75, 83.15], [83.85, 84.25], [84.9, 85.3], [86.0, 86.7]] },
  // Knudsen Low Fat Eggnog 120 kcal, Hershey's Kisses Candy Cane 140 kcal, Drizzilicious Gingerbread Bites 120 kcal (renamed),
  // Swiss Miss Reduced Calorie Hot Cocoa 35 kcal (renamed): 2.5 s per product.
  "holiday-finds-scan": { seconds: 10, segments: [[44.4, 45.1], [45.7, 47.5], [57.0, 57.7], [58.3, 60.1], [69.15, 69.85], [70.45, 71.25],
    [85.5, 86.5], [95.9, 96.6], [97.2, 98.0], [110.9, 111.9]] },
  // Member's Mark Pumpkin Pie 370 kcal (renamed), then SkinnyPop 150, Sargento string cheese 80, Cal-Organic baby carrots 35
  // and Swiss Miss Reduced Calorie Hot Cocoa 35 (renamed where the label has no name).
  "pumpkin-pie-scan": { seconds: 7.7, segments: [[30.8, 31.5], [32.1, 32.7], [45.9, 46.4], [52.1, 52.7], [62.0, 62.5], [74.15, 75.4],
    [85.9, 86.5], [99.0, 99.9], [110.8, 111.3], [123.0, 124.4]] },
  // Camera takes below were recorded on the media iPhone 18 Pro Max (1320 x 2868), each photo picked from Photos in the camera sheet.
  // Carousel stills: one second around the frame each carousel reads at 0.5 s.
  // The Ocean Spray Whole Berry Cranberry Sauce label photo, named "Cranberry sauce": 110 kcal, 1/4 cup (70 g).
  "cranberry-scan": { seconds: 1, segments: [[30.5, 31.5]] },
  // The Great Value Plain Greek yogurt label photo, named "Greek yogurt": 100 kcal, P 17, 3/4 cup (170 g).
  "greek-scan": { seconds: 1, segments: [[24.8, 25.8]] },
  // The same take after four taps of the servings stepper to 2: 200 kcal, 340 g total.
  "greek-scan-2": { seconds: 1, segments: [[32.6, 33.2]] },
  // Meal Photo on Dunkin's own Hot Chocolate image: "Looks like Dunkin' Hot Chocolate" with Dunkin's Large, Medium (330 kcal) and Small.
  "dunkin-cocoa-scan": { seconds: 1, segments: [[21.5, 22.5]] },
  // Meal Photo on Popeyes' own Cajun Fries image, then Cajun Fries (Large), Popeyes, 740 kcal.
  "popeyes-fries-scan": { seconds: 1, segments: [[24.5, 25.5]] },
  // Today at 1310, Camera, the muffin photo picked, the Meal Photo card (Blueberry muffin, Muffin, NFS), the amount set to 130 g
  // (488 kcal), then Today at 1798. The photo picker, the estimate wait, the typing and the hidden-fat question (No) are cut.
  "muffin-scan": { seconds: 5.1, segments: [[2.2, 3.4], [14.5, 15.3], [17.2, 18.2], [24.4, 25.4], [29.8, 30.88]] },
  // Today at 1310, Camera, the almond label photo picked, its barcode read as Wellsley Farms Whole Salted & Roasted Almonds
  // (1 portion, 28 g, 170 kcal), Log, Logged, then Today at 1480. The photo picker and the lookup wait are cut.
  "almonds-scan": { seconds: 5.1, segments: [[2.2, 3.3], [14.4, 15.0], [15.8, 16.8], [18.3, 19.6], [22.0, 23.1]] },
  // Today at 1310, Camera, the olive oil photo picked, Meal Photo finds olive oil and asks for an amount, 14 g (one tablespoon)
  // entered (126 kcal), Log Meal, then Today at 1436. The photo picker, the estimate wait and the hidden-fat question are cut.
  "oil-scan": { seconds: 6, segments: [[2.2, 3.3], [14.0, 14.7], [17.2, 18.0], [19.8, 21.4], [22.6, 23.4], [28.3, 29.1]] },
  // Dec 20 and Dec 27 label videos, recorded 2026-12-14 on the media iPhone 18 Pro Max (1320 x 2868): Today at 1310, the camera's
  // Choose a Photo reading the barcode on an Open Food Facts photo, the card at 1 serving, each tap of the servings stepper to 2,
  // then Logged. The camera opening, the lookup wait and the idle holds are cut; nothing is sped up. The card's last 0.4 s at
  // 1 serving (no taps, no motion) plays twice so the label's number stays readable under its caption.
  // Bertolli Extra Virgin Olive Oil (barcode 0041790002256): 120 kcal a serving, then 240 kcal at 2 servings.
  "olive-pour-scan": { seconds: 6, segments: [[18.5, 18.9], [29.9, 31.6], [31.2, 31.6], [48.15, 48.55], [49.65, 50.05], [50.9, 51.3], [52.4, 53.4], [56.1, 57.3]] },
  // Honey Nut Cheerios (barcode 0016000124950): 140 kcal for 1 cup (37 g), then 280 kcal at 2 servings.
  "cheerios-scan": { seconds: 6, segments: [[21.5, 21.9], [33.5, 35.2], [34.8, 35.2], [48.65, 49.05], [50.15, 50.55], [51.65, 52.05], [52.9, 53.9], [56.85, 58.05]] },
} satisfies Record<string, { seconds: number; segments: readonly Segment[] }>;

mkdirSync(OUT, { recursive: true });

for (const [id, { seconds, segments }] of Object.entries(CUTS)) {
  const input = `${RAW}/${id.replace(/-2$/, "")}.mov`;

  if (!existsSync(input)) {
    console.log(`Skipping ${id}: missing raw take ${input}`);
    continue;
  }

  cutClip(input, `${OUT}/${id}.mp4`, segments, seconds);
  console.log(`${id}: ${duration(segments).toFixed(2)} s of footage in ${seconds} s`);
}
