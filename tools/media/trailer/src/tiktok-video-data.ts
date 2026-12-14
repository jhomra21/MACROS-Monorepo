import { CAMERA_TAKE } from "./carousel-notes";
import type { FeatureVideo } from "./feature-video-data";

/**
 * Dec 11-24 TikTok videos, all 14.9 s on the FeatureVideo layout. Each opens on the outcome the viewer wants as a question,
 * then real app use. At most one plain number per beat. Clips are cut by scripts/prepare-tiktok-clips.ts.
 */

const FDC = "https://fdc.nal.usda.gov/food-details";

const OFF = "https://world.openfoodfacts.org/product";

const OFF_NOTE = "Product and label photos: Open Food Facts contributors, CC BY-SA 4.0 (https://creativecommons.org/licenses/by-sa/4.0/). Numbers were read off the Nutrition Facts label photo.";

/** Captions: the search phrase first, one plain line, 3 to 5 hashtags, then a question for the comments. No links, no price. */
const caption = (search: string, line: string, hashtags: string, question: string) => [search, line, hashtags, question].join("\n");

const LENGTH = 14.9;

const PLK_NUTRITION = "https://plk-use1-prod.sites.rbictg.com/nutrition/PLK_Nutrition.pdf";

/** The F3 Popeyes usual order, on Popeyes' own images from popeyes.com. */
const POPEYES_USUAL = [{ image: "plk-tenders-5.png", label: "Classic Tenders" }, { image: "plk-cajun-fries.png", label: "Cajun Fries" }] as const;

/** Guess cards, shown under the hook and again under the answer. */
const BAGEL_DONUT = [{ image: "wm-plain-bagel.jpg", label: "Bagel" }, { image: "wm-glazed-donut.jpg", label: "Glazed donut" }] as const;

const MUFFIN_PIZZA = [{ image: "wm-blueberry-muffin.jpg", label: "Muffin" }, { image: "wm-cheese-pizza-slice.jpg", label: "Pizza slice" }] as const;

const ALMONDS_EGG = [{ image: "wm-almonds.jpg", label: "Almonds" }, { image: "wm-boiled-egg.jpg", label: "Boiled egg" }] as const;

const CHIPOTLE_PROTEIN = [{ image: "cmg-chicken.png", label: "Chicken", brand: "chipotle" }, { image: "cmg-steak.png", label: "Steak", brand: "chipotle" }] as const;

const TURKEY_STUFFING = [{ image: "wm-turkey-breast.jpg", label: "Turkey" }, { image: "wm-stuffing.jpg", label: "Stuffing" }] as const;

/** Label videos: the hook over the product photo, a setup line over its label, then the scan from 5.35 s. */
const LABEL_HOOK = { from: 0, to: 2.5, instant: true } as const;

const LABEL_SETUP = { from: 2.5, to: 5.2 } as const;

const LABEL_APP_FROM = 5.35;

/**
 * Dec 20 and later label videos: the hook over the product photo, then the phone rises (2.3-2.8 s) so the app is up by 2.8 s.
 * Two caption beats over the compact phone (the label's serving, then the pour), the payoff line over the product, then the end card.
 */
const LABEL_SCAN_APP = { from: 2.8, to: 8.8 } as const;

const LABEL_SCAN_STEP = 5.3;

const LABEL_SCAN_ANSWER = { from: 9.0, to: 12.4 } as const;

const END_CTA = "MACROS is free on the App Store";

/** Guess videos: the question over two foods, "comment your guess", the phone, then the answer held to the end. */
const GUESS_HOOK = { from: 0, to: 2.2, instant: true } as const;

const GUESS_SETUP = { from: 2.2, to: 4.0, text: "Comment your guess.", size: 116 } as const;

/**
 * The answer is held to the end (hooks.md H16): the cards leave with "comment your guess" (3.6-4.0 s) while the phone
 * rises (3.7-4.2 s), the clip plays 4.2-9.3 s, then the answer over the same cards until the end card starts at 12.4 s.
 */
const GUESS_LATE_APP = { from: 4.2, to: 9.3 } as const;

const GUESS_LATE_ANSWER = { from: 9.5, to: 12.4 } as const;

export const TIKTOK_VIDEOS: readonly FeatureVideo[] = [
  {
    id: "icecream-pint",
    composition: "TikTokIcecreamPint",
    dir: "2026-12-11-1830",
    durationSeconds: LENGTH,
    caption: caption(
      "is a pint of ice cream one serving",
      "One tub of ice cream is often more than one serving. Check servings per container, then scan the label and log what you really eat.",
      "#NutritionLabel #ServingSize #IceCream #CalorieCounting #MACROSapp",
      "Have you been caught by this one?",
    ),
    hook: { ...LABEL_HOOK, text: "Nobody told me this about a tub of ice cream", size: 104, photo: "carousel/off-0074570014002.jpg" },
    setup: { ...LABEL_SETUP, text: "This one tub is about 2.5 servings.", size: 100, photo: "carousel/label-0074570014002.jpg" },
    app: { from: LABEL_APP_FROM, to: LABEL_APP_FROM + 6, clip: "screens/tiktok-dec/icecream-scan.mp4" },
    answer: { from: LABEL_APP_FROM + 6.2, to: 12.8, text: "Log what you really eat.", size: 112 },
    sources: [
      { item: "Häagen-Dazs Chocolate ice cream, 14 fl oz container: servings per container", value: "About 2.5, serving 2/3 cup (129 g), from the label photo", url: `${OFF}/0074570014002` },
      { item: "Same label, per serving (shown by the app scan)", value: "310 cal; 820 cal per container", url: `${OFF}/0074570014002` },
    ],
    notes: `${OFF_NOTE} On screen: "about 2.5 servings" only. The app frames show the real label scan of that photo: 310 kcal a serving, six taps of the servings stepper to 2.5 (the app shows 775 kcal, its own 2.5 x 310; the label rounds the container to 820). The typing of the food name is cut out of the clip; nothing is sped up. Recorded on release/1.3 with MACROS_FIXTURE_PRO=1.`,
  },
  {
    id: "guess-bagel-donut",
    composition: "TikTokGuessBagelDonut",
    dir: "2026-12-12-1700",
    durationSeconds: LENGTH,
    caption: caption(
      "bagel or donut which has more calories",
      "A plain medium bagel or a medium glazed donut. Guess before the answer. Numbers are from USDA FoodData Central.",
      "#Calories #GuessTheCalories #CalorieCounting #Breakfast #MACROSapp",
      "Did you get it right?",
    ),
    hook: { ...GUESS_HOOK, text: "Trying to lose weight? Which has more calories?", size: 92, images: BAGEL_DONUT },
    setup: GUESS_SETUP,
    app: { ...GUESS_LATE_APP, clip: "screens/tiktok-dec/bagel-log.mp4" },
    answer: { ...GUESS_LATE_ANSWER, text: "The bagel. 277 calories.", size: 108, images: BAGEL_DONUT, winner: 0 },
    sources: [
      { item: "Bagel, plain, enriched (FDC 174899), one medium bagel (105 g, FDC portion)", value: "264 kcal per 100 g, so 277 cal", url: `${FDC}/174899/nutrients` },
      { item: "Doughnut, yeast-leavened, glazed (FDC 175062), one medium doughnut (60 g, FDC portion)", value: "403 kcal per 100 g, so 242 cal (not shown on screen)", url: `${FDC}/175062/nutrients` },
    ],
    notes: "Both foods are unbranded, so both values are USDA FoodData Central SR Legacy with FDC's own \"medium\" portion weights: 264 x 1.05 = 277.2 and 403 x 0.60 = 241.8. The app frames show the MACROS camera reading the same Commons bagel photo the video opens on (Choose a Photo, Meal Photo): it matched the bagel to MACROS's generic Bagel (264 kcal per 100 g), the amount was set to 105 g, the card reads 277 kcal, and Today goes from 1310 to 1587. The opening frames show Wikimedia Commons photos of a plain bagel and a glazed donut (owner and licence under Images). Recorded 2026-12-12 on origin/main c179cb7f (Debug, MACROS_UI_FIXTURE=1 demo data, MACROS_FIXTURE_PRO=1, production Meal Photo, status bar 9:41) on the iPhone 17e simulator by a temporary, uncommitted UI test; the Debug build's MACROS_FIXTURE_CAMERA_IMAGE hook hands Choose a Photo the photo, because the simulator's Photos picker cannot be scripted.",
  },
  {
    id: "pie-vs-foods",
    composition: "TikTokPieVsFoods",
    dir: "2026-12-13-1830",
    durationSeconds: LENGTH,
    caption: caption(
      "pecan pie calories",
      "One regular slice of pecan pie against a banana, an apple, a Greek yogurt and a cup of white rice. Numbers are from USDA FoodData Central.",
      "#Calories #PecanPie #HolidayEating #CalorieCounting #MACROSapp",
      "Did you get it right?",
    ),
    // F2: the treat over the four everyday foods on frame 1; the app logs the four, then the slice, so the answer holds until the end.
    hook: { from: 0, to: 2.95, instant: true, text: "Counting calories? Is this pie slice more than all four?", size: 88,
      images: [{ image: "wm-pecan-pie-slice.jpg" }, { image: "wm-banana.jpg", label: "Banana" }, { image: "wm-apple.jpg", label: "Apple" },
        { image: "wm-plain-yogurt.jpg", label: "Yogurt" }, { image: "wm-bowl-of-rice.jpg", label: "Rice" }] },
    app: { from: 3.1, to: 10.7, clip: "screens/tiktok-dec/pie-run-log.mp4" },
    answer: { from: 10.9, to: 12.8, text: "Yes. One slice is 674 calories.", size: 108 },
    sources: [
      { item: "Banana, raw (FDC 173944), 1 medium (118 g, FDC portion)", value: "89 kcal per 100 g, so 105 cal (shown in the app frames)", url: `${FDC}/173944/nutrients` },
      { item: "Apple, raw, with skin (FDC 171688), 1 medium (182 g, FDC portion)", value: "52 kcal per 100 g, so 94.6, shown as 95 cal in the app frames", url: `${FDC}/171688/nutrients` },
      { item: "Yogurt, Greek, plain, nonfat (FDC 170894), 1 container (170 g, FDC portion)", value: "59 kcal per 100 g, so 100.3, shown as 100 cal in the app frames", url: `${FDC}/170894/nutrients` },
      { item: "Rice, white, long-grain, regular, enriched, cooked (FDC 168878), 1 cup (158 g, FDC portion)", value: "130 kcal per 100 g, so 205.4, shown as 205 cal in the app frames", url: `${FDC}/168878/nutrients` },
      { item: "Pie, pecan (FNDDS 53385000, FDC 2708015), 1 regular slice (150 g, FNDDS portion)", value: "449 kcal per 100 g, so 673.5, shown as 674 cal", url: `${FDC}/2708015/nutrients` },
    ],
    notes: [
      "Remade into formats.md F2 (\"Does X have more calories than these?\"). The brief asked for a Crumbl cookie, but MACROS's food search does not return one: on 2026-12-07 the production food search (read-only) gave no Crumbl cookie for \"crumbl\", \"crumbl cookie\", \"crumbl chocolate chip cookie\" or \"crumbl pink sugar\" (only Kellogg's Crumbl cereal and unrelated crumbles), and its restaurant catalog has no Crumbl menu. Crumbl's own nutrition data for the store page crumblcookies.com/nutrition/tx114th lists the Chocolate Chip Cookie at 540 cal per whole cookie (its public api.crumbl.com nutrition query, checked 2026-12-07), so the app could not show a matching number. The F2 fallbacks were then checked: no Starbucks holiday drink (Peppermint Mocha and others) is in the app's Starbucks menu, so the treat is a pie slice, which the app's generic foods carry (Pie, Pecan, FNDDS 53385000).",
      "",
      "All values are USDA FoodData Central, checked 2026-12-07, with FDC's own portion weights, the same data the app's generic entries use: banana 89 x 1.18 = 105.02, apple 52 x 1.82 = 94.64, Greek yogurt 59 x 1.70 = 100.3, white rice 130 x 1.58 = 205.4, pecan pie 449 x 1.50 = 673.5. The app shows them as 105, 95, 100, 205 and 674 kcal; the answer line uses 674, the app's whole-number display of 673.5. The four foods total 505 (105 + 95 + 100 + 205), which Today shows before the pie; the slice alone adds 674, so Today ends at 1179 (505 + 673.5 = 1178.5). Every number on screen is in the app frames except the answer line.",
      "",
      "The app frames show MACROS (release/1.3 Debug, MACROS_UI_FIXTURE=1, MACROS_FIXTURE_PRO=1, demo day with Today's four demo entries swiped away first, status bar 9:41, production food search read-only) logging Banana (1 medium), Apple (1 medium), Greek Yogurt (3/4 cup, 170 g), White Rice (1 cup cooked, 158 g) and then Pie, Pecan at 150 g (one regular slice); Today goes 0, 105, 200, 300, 505, 1179. Recorded on the iPhone 17 simulator because the iPhone 17e was claimed by another task. Searching, typing and the gram stepper taps are cut; nothing is sped up. The app frames stay on search (checked 2026-12-12): Meal Photo on the banana and apple photos matches FNDDS Banana, raw (97 kcal per 100 g) and Apple, raw (61), so it would show 114 and 111 kcal, not the 105 and 95 sourced here, and plain produce has no barcode or label. The opening frames show Wikimedia Commons photos of a pecan pie slice, a banana, an apple, plain yogurt and a bowl of rice (owner and licence under Images). No brand is named, so no logo is shown.",
      "",
      "## Hook candidates (hooks.md)",
      "",
      "1. H16: Counting calories? Is this pie slice more than all four? (chosen, replacing \"Does one slice of pecan pie have more calories than these?\", which named no audience: M1 curiosity gap. 2-second test: audience, people counting calories, named in the first two words; tension, a guess against four foods on screen; specific promise, one slice against these four; payoff, Today shows the four at 505, then the slice alone adds 674, and the answer line says it)",
      "2. H16: One slice of pecan pie or all four of these?",
      "3. H16: Trying to lose weight this December? Pie or these four?",
      "4. H14: Same calories? One slice of pie or a whole day of snacks",
      "5. H17: Nobody told me this about a slice of pecan pie",
      "6. H15: You're eating a whole day of snacks if you have this slice",
      "7. H6: I don't care how small the slice looks, guess this one",
      "8. H5: If pie is on the table this week, watch this",
      "9. H16: Banana, apple, yogurt and rice, or one slice of pie?",
      "10. H21: There's one dessert that outweighs four foods",
    ].join("\n"),
  },
  {
    id: "pasta-label",
    composition: "TikTokPastaLabel",
    dir: "2026-12-14-1830",
    durationSeconds: LENGTH,
    caption: caption(
      "how much pasta is one serving",
      "A box of pasta lists one serving as 2 oz of dry pasta. Most plates are more than that. Scan the label and log what you really eat.",
      "#NutritionLabel #ServingSize #Pasta #CalorieCounting #MACROSapp",
      "How many servings is your usual plate?",
    ),
    hook: { ...LABEL_HOOK, text: "Counting calories? Don't make this mistake with pasta", size: 86, photo: "carousel/off-0076808008890.jpg" },
    setup: { ...LABEL_SETUP, text: "One serving is 2 oz of dry pasta.", size: 100, photo: "carousel/label-0076808008890.jpg" },
    app: { from: LABEL_APP_FROM, to: LABEL_APP_FROM + 6, clip: "screens/tiktok-dec/pasta-scan.mp4" },
    answer: { from: LABEL_APP_FROM + 6.2, to: 12.8, text: "Weigh it dry. Log what you eat.", size: 112 },
    sources: [
      { item: "Barilla Thin Spaghetti: serving size", value: "2 oz (56 g) dry, 200 cal a serving, from the label photo", url: `${OFF}/0076808008890` },
    ],
    notes: `${OFF_NOTE} On screen: "2 oz of dry pasta" only. The app frames show the real label scan of that photo: 200 kcal a serving, four taps of the servings stepper to 2, then Logged as Thin spaghetti (2 servings, 112 g, 400 kcal). The label photo given to the scanner was cropped to the panel and contrast-stretched (no values changed); the slide shows the plain crop. The typing of the food name is cut out of the clip; nothing is sped up. Recorded on release/1.3 with MACROS_FIXTURE_PRO=1.`,
  },
  {
    id: "guess-muffin-pizza",
    composition: "TikTokGuessMuffinPizza",
    dir: "2026-12-15-1830",
    durationSeconds: LENGTH,
    caption: caption(
      "muffin or pizza which has more calories",
      "A medium fruit muffin or a slice of cheese pizza. Guess before the answer. Numbers are from USDA FoodData Central.",
      "#Calories #GuessTheCalories #CalorieCounting #Breakfast #MACROSapp",
      "Did you get it right?",
    ),
    hook: { ...GUESS_HOOK, text: "Trying to lose weight? Which has more calories?", size: 92, images: MUFFIN_PIZZA },
    setup: GUESS_SETUP,
    app: { ...GUESS_LATE_APP, clip: "screens/tiktok-dec/muffin-scan.mp4" },
    answer: { ...GUESS_LATE_ANSWER, text: "The muffin. About 490 calories.", size: 100, images: MUFFIN_PIZZA, winner: 0 },
    sources: [
      { item: "Muffin, fruit (FNDDS 52302010, FDC 2707830), 1 medium (130 g, FNDDS portion)", value: "375 kcal per 100 g, so 487.5 cal, shown as about 490", url: `${FDC}/2707830/nutrients` },
      { item: "Pizza chain 14\" pizza, cheese topping, regular crust (FDC 173292), 1 slice (107 g, FDC portion)", value: "266 kcal per 100 g, so 285 cal (not shown on screen)", url: `${FDC}/173292/nutrients` },
    ],
    notes: `Both foods are unbranded, so both values are USDA FoodData Central. The muffin uses FNDDS with its 1 medium portion of 130 g: 375 x 1.3 = 487.5. The pizza uses SR Legacy's pizza-chain cheese slice of 107 g: 266 x 1.07 = 284.6. The app frames show MACROS Meal Photo on the blueberry muffin photo from the opening frames (Renee Comet, NIH, public domain, Wikimedia Commons "Muffin NIH.jpg"): it finds a blueberry muffin matched to FNDDS Muffin, NFS (375 kcal per 100 g, the same values as Muffin, fruit), the amount is set to 130 g (488 kcal, the app's whole-number 487.5), Log Meal, and Today goes from 1310 to 1798. The photo picker, the estimate wait, the typing and the hidden-fat question (answered No) are cut; nothing is sped up. The opening frames show Wikimedia Commons photos of a blueberry muffin and a cheese pizza slice (owner and licence under Images). ${CAMERA_TAKE}`,
  },
  {
    id: "popeyes-order-redo",
    composition: "TikTokPopeyesOrderRedo",
    dir: "2026-12-16-1830",
    durationSeconds: LENGTH,
    caption: caption(
      "popeyes order redo",
      "The usual: 5 Classic Tenders and large Cajun Fries, 1,390 calories. The redo: 5 Blackened Tenders and regular mashed potatoes with Cajun gravy, 390 calories. Numbers are from Popeyes' nutrition guide.",
      "#Popeyes #HighProtein #FastFood #WeightLoss #MACROSapp",
      "What's your usual Popeyes order?",
    ),
    // F3: the usual order and its total, then the redo at the same chain; the redo's total holds until the last beat.
    hook: { from: 0, to: 2.5, instant: true, text: "Counting calories? Popeyes order redo: same place, fewer calories", size: 84, brand: { brand: "popeyes" }, images: POPEYES_USUAL },
    app: { from: 2.5, to: 5.7, clip: "screens/tiktok-dec/popeyes-usual-log.mp4" },
    interlude: { from: 5.9, to: 7.5, text: "The usual. 1,390 calories.", size: 112, images: POPEYES_USUAL },
    app2: { from: 7.7, to: 10.7, clip: "screens/tiktok-dec/popeyes-redo-log.mp4" },
    answer: { from: 10.9, to: 12.8, text: "The redo. 390 calories.", size: 112,
      images: [{ name: "Blackened Tenders", brand: "popeyes" }, { image: "plk-mashed-potatoes.png", label: "Mashed Potatoes" }] },
    sources: [
      { item: "Popeyes Tenders, Classic or Spicy, 5 pieces", value: "650 cal (shown in the app frames)", url: PLK_NUTRITION },
      { item: "Popeyes Cajun Fries, large", value: "740 cal (shown in the app frames)", url: PLK_NUTRITION },
      { item: "The usual, total", value: "1,390 cal (650 + 740)", url: PLK_NUTRITION },
      { item: "Popeyes Tenders, Blackened, 5 pieces", value: "280 cal (shown in the app frames)", url: PLK_NUTRITION },
      { item: "Popeyes Mashed Potatoes with Cajun Gravy, regular", value: "110 cal (shown in the app frames)", url: PLK_NUTRITION },
      { item: "The redo, total", value: "390 cal (280 + 110)", url: PLK_NUTRITION },
    ],
    notes: [
      "Remade into formats.md F3 (snack haul swap): the usual order and its total, then a lower-calorie order at the same chain and its total. Hook H3 (\"[Order] redo: same place, fewer calories\"), mechanism M1 (curiosity gap: the redo's total is hidden until the last beat).",
      "",
      "All four values are Popeyes' US nutrition PDF as MACROS's Popeyes menu carries it (worker/usda-proxy/src/foodSources/restaurantMenuData/popeyes.ts, retrieved 2026-11-27): Tenders - Classic Or Spicy (5 Pieces) 650, Cajun Fries (Large) 740, Tenders - Blackened (5 Pieces) 280, Mashed Potatoes With Cajun Gravy (Regular) 110. On 2026-12-10 the production food search (read-only) returned each of these exact Popeyes entries. On screen: \"1,390 calories\" (650 + 740) and \"390 calories\" (280 + 110), one number per beat; the app frames show Today going 650, 1390 for the usual and 280, 390 for the redo.",
      "",
      "The app frames show MACROS (release/1.3 build 55 Debug, MACROS_UI_FIXTURE=1, MACROS_FIXTURE_PRO=1, MACROS_FIXTURE_BADGE_DAYS=90 so clearing the demo day does not bring back the streak badge sheet, status bar 9:41, production food search read-only) on the iPhone Air simulator, in two takes that each start from the demo day with its entries swiped away. Each clip keeps the search results, the item's Log Food screen and the Log Food tap into Today; typing and searching are cut and nothing is sped up. The app frames stay on search (checked 2026-12-12): Meal Photo on the Classic Tenders image returned generic fried tenders, popeyes.com has no Blackened Tenders image, and the Cajun Fries image reached Popeyes' entries on only some runs, so no camera take could log every food of either order in turn. The Classic Tenders, Cajun Fries and mashed potatoes show Popeyes' own images from popeyes.com (owner and licence under Images); popeyes.com has no image of the 5-piece Blackened Tenders, so that item shows a name card with the Popeyes logo.",
      "",
      "## Hook candidates (hooks.md)",
      "",
      "1. H3: Counting calories? Popeyes order redo: same place, fewer calories (chosen: H3 with the audience up front, M1. 2-second test: audience, people counting calories; tension, their usual Popeyes order; specific promise, the same place for fewer calories; payoff, 1,390 against 390)",
      "2. H3: Popeyes order redo: same place, a third of the calories",
      "3. H8: It's 1,390 calories. This one is 390 at Popeyes",
      "4. H1: Order with me at Popeyes on a deficit",
      "5. H3: Your usual Popeyes order, redone for a deficit",
    ].join("\n"),
  },  {
    id: "greek-protein",
    composition: "TikTokGreekProtein",
    dir: "2026-12-17-1830",
    durationSeconds: LENGTH,
    caption: caption(
      "easy ways to eat more protein",
      "Swap one snack for a cup of plain Greek yogurt and watch your protein for the day go up.",
      "#HighProtein #ProteinSnacks #WeightLoss #HealthyHabits #MACROSapp",
      "What's your easiest protein swap?",
    ),
    hook: { from: 0, to: 2.95, instant: true, text: "Want more protein without trying hard?", size: 104, images: [{ image: "wm-plain-yogurt.jpg" }] },
    app: { from: 3.1, to: 9.1, clip: "screens/tiktok-dec/greek-log.mp4" },
    answer: { from: 9.3, to: 12.8, text: "Start with one easy swap.", size: 120 },
    sources: [],
    notes: "No nutrition number is written on screen or in the caption. The app frames show MACROS logging its generic Greek Yogurt entry (3/4 cup, 100 kcal, 17 g protein); Today goes from 1310 to 1410. The opening frames show a Wikimedia Commons photo of plain yogurt (owner and licence under Images). Recorded on release/1.3 with MACROS_FIXTURE_PRO=1.",
  },
  {
    id: "guess-almonds-egg",
    composition: "TikTokGuessAlmondsEgg",
    dir: "2026-12-18-1830",
    durationSeconds: LENGTH,
    caption: caption(
      "almonds or egg which has more calories",
      "A handful of almonds (1 oz) or one hard-boiled egg. Guess before the answer. Numbers are from USDA FoodData Central.",
      "#Calories #GuessTheCalories #HealthySnacks #CalorieCounting #MACROSapp",
      "Did you get it right?",
    ),
    hook: { ...GUESS_HOOK, text: "Trying to lose weight? Which has more calories?", size: 92, images: ALMONDS_EGG },
    setup: GUESS_SETUP,
    app: { ...GUESS_LATE_APP, clip: "screens/tiktok-dec/almonds-scan.mp4" },
    answer: { ...GUESS_LATE_ANSWER, text: "The almonds. About 170 calories.", size: 100, images: ALMONDS_EGG, winner: 0 },
    sources: [
      { item: "Almonds, salted (FNDDS 42101110, FDC 2707487), 1 oz (28.35 g)", value: "601 kcal per 100 g, so 170 cal", url: `${FDC}/2707487/nutrients` },
      { item: "Egg, whole, hard-boiled (FDC 173424), 1 large (50 g)", value: "155 kcal per 100 g, so 78 cal (not shown on screen)", url: `${FDC}/173424/nutrients` },
      { item: "Wellsley Farms Whole Salted & Roasted Almonds, 1 portion (28 g), scanned in the app frames", value: "170 cal, from its Nutrition Facts label and barcode 0888670173831", url: `${OFF}/0888670173831` },
    ],
    notes: `Both foods are unbranded, so both values are USDA FoodData Central with FDC's own portions. The almonds use FNDDS (Almonds, Salted), 1 oz: 601 x 0.2835 = 170.4. The egg uses SR Legacy, 1 large: 155 x 0.5 = 77.5. The app frames show MACROS reading the barcode on the Nutrition Facts label photo of a bag of Wellsley Farms Whole Salted & Roasted Almonds (Open Food Facts product 0888670173831, image nutrition_en.5, Open Food Facts contributors, CC BY-SA 4.0): the card reads 170 kcal for 1 portion (28 g, 1 oz), the answer's 170 calories; Log, then Today goes from 1310 to 1480. The photo picker and the lookup wait are cut; nothing is sped up. Meal Photo on the almond photo read it as candy-coated nuts, so the label path is used. The opening frames show Wikimedia Commons photos of almonds and a halved boiled egg (owner and licence under Images). ${CAMERA_TAKE}`,
  },
  {
    id: "pizza-pile",
    composition: "TikTokPizzaPile",
    dir: "2026-12-19-1700",
    durationSeconds: LENGTH,
    caption: caption(
      "pizza slice calories",
      "One serving of DiGiorno Three Meat Rising Crust (1/6 pizza) is 310 calories. So are 3 3/4 cups of SkinnyPop (150) plus 2 Sargento string cheese sticks (160). Numbers are from each Nutrition Facts label.",
      "#Pizza #VolumeEating #CalorieDeficit #SameCalories #MACROSapp",
      "Which side would you pick?",
    ),
    // F1: one slice's box against the bigger pile on frame 1, MACROS reads each label, and both totals land only at the end.
    hook: { from: 0, to: 2.3, instant: true, text: "Counting calories? One slice of pizza or all of this?", size: 92, layout: "versus",
      images: [{ image: "off-0071921232986.jpg" }, { image: "off-0816925020272.jpg" }, { image: "off-0046100007150.jpg" }] },
    app: { from: 2.5, to: 10.0, clip: "screens/tiktok-dec/pizza-pile-scan.mp4" },
    answer: { from: 10.2, to: 12.4, text: "Same calories.", size: 112, layout: "versus", totals: ["310", "310"],
      images: [{ image: "off-0071921232986.jpg" }, { image: "off-0816925020272.jpg" }, { image: "off-0046100007150.jpg" }] },
    sources: [
      { item: "DiGiorno Three Meat Rising Crust Pizza, 1/6 pizza (128 g), the label scanned in the app frames", value: "310 cal, 14 g protein", url: `${OFF}/0071921232986` },
      { item: "SkinnyPop Original Popcorn, about 3 3/4 cups (28 g), the label scanned in the app frames", value: "150 cal", url: `${OFF}/0816925020272` },
      { item: "Sargento String Cheese, 1 piece (28 g), the label scanned in the app frames", value: "80 cal; 2 pieces 160 cal (the app's servings stepper at 2)", url: `${OFF}/0046100007150` },
      { item: "The pile, total", value: "310 cal (150 + 160)", url: `${OFF}/0816925020272` },
    ],
    notes: [
      `${OFF_NOTE} Remade into formats.md F1 (same calories, two piles), replacing "can you eat pizza and lose weight". The red and green totals appear only in the last beat, after the app.`,
      "",
      "The app frames show real MACROS (release/1.3 Debug, MACROS_UI_FIXTURE=1, MACROS_FIXTURE_PRO=1, iPhone Air simulator, status bar 9:41) reading three real Nutrition Facts label photos from Open Food Facts through the camera sheet's Choose a Photo path (the Debug fixture MACROS_FIXTURE_CAMERA_IMAGE hands the picked file to the same import the Photos picker uses), so the on-device label reader does the work: DiGiorno 310 kcal, SkinnyPop 150 kcal, Sargento 80 kcal and then 160 kcal after four taps of the servings stepper (0.25 a tap) to 2. The scanner reads no product name from these labels, so the first two were named \"Three meat pizza\" and \"Popcorn\" by typing; the typing, the reading wait and idle holds are cut, nothing is sped up. The DiGiorno label photo is a wide strip, so it was padded with a plain band above and below (no pixels of the label changed) so the camera's crop keeps the whole panel; the label photos are committed as public/carousel/scan-<barcode>.jpg (scaled to 1600 px) and listed below.",
      "",
      "Label photos read by the scanner (Open Food Facts contributors, CC BY-SA 4.0): https://images.openfoodfacts.org/images/products/007/192/123/2986/3.jpg (DiGiorno), https://images.openfoodfacts.org/images/products/081/692/502/0272/4.jpg (SkinnyPop), https://images.openfoodfacts.org/images/products/004/610/000/7150/5.jpg (Sargento).",
      "",
      "## Hook candidates (hooks.md)",
      "",
      "1. H14: Counting calories? One slice of pizza or all of this? (chosen: M1 curiosity gap. 2-second test: audience, people counting calories, in the first two words; tension, one slice against a visibly bigger pile; specific promise, which side costs more; payoff, the app reads each label and the last beat shows 310 against 310)",
      "2. H14: Same calories, way more food: one slice of pizza or this?",
      "3. H16: Pizza slice or this whole pile. Which has more calories?",
      "4. H17: Nobody told me this about one slice of frozen pizza",
      "5. H15: You're eating a whole snack pile if you have this slice",
      "6. H6: I don't care how thin the slice looks, guess this one",
      "7. H5: If pizza night is tonight, watch this first",
      "8. H20: If you're on a deficit and love pizza, watch this",
      "9. H14: 310 calories of pizza or 310 calories of this?",
      "10. H21: There's one reason a slice of pizza never fills you up",
    ].join("\n"),
  },
  {
    id: "olive-oil-pour",
    composition: "TikTokOliveOilPour",
    dir: "2026-12-20-1830",
    durationSeconds: LENGTH,
    cta: END_CTA,
    caption: caption(
      "Counting calories? You're eating 2 servings in a 2-tbsp pour",
      "Bertolli Extra Virgin Olive Oil: one serving is 1 tablespoon (15 mL), 120 calories. Pour 2 tablespoons and that is 2 servings, 240 calories. Numbers are from the bottle's Nutrition Facts label.",
      "#OliveOil #ServingSize #CalorieCounting #NutritionLabel #MACROSapp",
      "How much oil goes in your pan?",
    ),
    // F7: the bottle on frame 1, the phone by 2.8 s reading its barcode (one serving, then 2), the total held for the payoff line.
    hook: { from: 0, to: 2.3, instant: true, text: "Counting calories? You're eating 2 servings in a 2-tbsp pour", size: 92, photo: "carousel/off-0041790002256.jpg" },
    app: { from: LABEL_SCAN_APP.from, to: LABEL_SCAN_APP.to, clip: "screens/tiktok-dec/olive-pour-scan.mp4", compact: true },
    captions: [
      { from: LABEL_SCAN_APP.from, to: LABEL_SCAN_STEP, lines: ["The label's serving: one tablespoon", "120 calories", ""] },
      { from: LABEL_SCAN_STEP, to: LABEL_SCAN_APP.to, lines: ["Pour 2 tablespoons?", "2 servings", ""] },
    ],
    answer: { ...LABEL_SCAN_ANSWER, text: "That pour is 240 calories.", size: 104, images: [{ image: "off-0041790002256.jpg" }] },
    sources: [
      { item: "Bertolli Extra Virgin Olive Oil (barcode 0041790002256): serving size, from the label photo", value: "1 Tbsp (15 mL), 120 calories, 14 g fat (shown in the app frames)", url: `${OFF}/0041790002256` },
      { item: "Same, 2 tablespoons (2 servings, the app's servings stepper at 2)", value: "2 x 120 = 240 cal (shown in the app frames)", url: `${OFF}/0041790002256` },
    ],
    notes: [
      `${OFF_NOTE} Remade 2026-12-14 into formats.md F7 (serving size vs what you eat), replacing "Is cooking spray really zero calories?", which named no audience, used no hooks.md pattern and ended on an olive oil number with no cooking-spray number. The cooking spray is dropped: the promise is about the olive oil pour. Every number is on the Bertolli label (Open Food Facts product 0041790002256, label photo image 1, https://images.openfoodfacts.org/images/products/004/179/000/2256/1.jpg, and nutrition_en.31): serving size 1 Tbsp (15 mL), calories 120, total fat 14 g. A pour is not sourced as a fixed amount, so the hook names the 2-tablespoon pour rather than claiming every free pour is 2 tablespoons; 2 tablespoons is 2 servings by the label's own serving, 2 x 120 = 240.`,
      "",
      `The app frames show real MACROS (origin/main 02637561 Debug, MACROS_UI_FIXTURE=1 demo data, MACROS_FIXTURE_PRO=1, production food search read-only through PACKAGED_FOOD_SEARCH_BASE_URL_OVERRIDE, status bar 9:41) on the media iPhone 18 Pro Max simulator, recorded 2026-12-14 by a temporary, uncommitted UI test: Today at 1310, then the camera's Choose a Photo reading the barcode on that Open Food Facts photo of the bottle's label (the Debug MACROS_FIXTURE_CAMERA_IMAGE hook hands the button the file, because the simulator's Photos picker cannot be scripted). The card reads Extra Virgin Olive Oil, Bertolli, 120 kcal for 1 serving (1 portion, 15 mL, the label's 1 Tbsp); four taps of the servings stepper (0.25 each) take it to 2 servings, 240 kcal; Log, then Logged. The camera opening, the lookup wait and idle holds are cut; nothing is sped up. The card's last 0.4 s at 1 serving (no taps, no motion) plays twice so the 120 stays readable under its caption. Label OCR on the same label photos misread the calories (25.5 kcal on the Colavita panel, nothing on Bertolli's and Great Value's single-line labels), so the barcode path is used; it returns the label's own values.`,
      "",
      "## Hook candidates (hooks.md)",
      "",
      "1. H15: Counting calories? You're eating 2 servings in a 2-tbsp pour (chosen: M3 loss aversion, counting one serving when you poured two. 2-second test: audience, people counting calories, first two words; tension, a pour that is double what you think; specific promise, 2 servings; payoff, the app reads 120 a serving, steps to 2, and the last line says 240)",
      "2. H15: You're eating 2 servings if you free-pour olive oil (the brief's line; dropped because no source fixes a free pour at 2 tablespoons)",
      "3. H17: Counting calories? Nobody told me this about olive oil",
      "4. H6: I don't care how healthy it is, measure the olive oil",
      "5. H19: Don't make this mistake when you cook with olive oil",
      "6. H21: There's one reason your home-cooked meals run high: the oil",
      "7. H5: If your pan gets a splash of olive oil, watch this",
      "8. H13: My trainer showed me how to read an olive oil label",
      "9. H20: If you're on a deficit and cook with oil, read this",
      "10. H16: One tablespoon or your pour: which has more calories?",
    ].join("\n"),
  },
  {
    id: "cheerios-serving",
    composition: "TikTokCheeriosServing",
    dir: "2026-12-27-1830",
    durationSeconds: LENGTH,
    cta: END_CTA,
    caption: caption(
      "Counting calories? You're eating 2 servings in a 2-cup bowl",
      "Honey Nut Cheerios: one serving is 1 cup (37 g), 140 calories. A 2-cup bowl is 2 servings, 280 calories, before milk. Numbers are from the box's Nutrition Facts label.",
      "#Cereal #ServingSize #CalorieCounting #NutritionLabel #MACROSapp",
      "How many cups does your bowl hold?",
    ),
    // F7: the box on frame 1, the phone by 2.8 s reading its barcode (one serving, then 2), the total held for the payoff line.
    hook: { from: 0, to: 2.3, instant: true, text: "Counting calories? You're eating 2 servings in a 2-cup bowl", size: 92, photo: "carousel/off-0016000124950.jpg" },
    app: { from: LABEL_SCAN_APP.from, to: LABEL_SCAN_APP.to, clip: "screens/tiktok-dec/cheerios-scan.mp4", compact: true },
    captions: [
      { from: LABEL_SCAN_APP.from, to: LABEL_SCAN_STEP, lines: ["The label's serving: one cup", "140 calories", ""] },
      { from: LABEL_SCAN_STEP, to: LABEL_SCAN_APP.to, lines: ["Pour 2 cups?", "2 servings", ""] },
    ],
    answer: { ...LABEL_SCAN_ANSWER, text: "That bowl is 280 calories.", size: 104, images: [{ image: "off-0016000124950.jpg" }] },
    sources: [
      { item: "Honey Nut Cheerios, 27.2 oz box (barcode 0016000124950): serving size, from the label photo", value: "1 cup (37 g), 140 calories (shown in the app frames)", url: `${OFF}/0016000124950` },
      { item: "Same, 2 cups (2 servings, the app's servings stepper at 2)", value: "2 x 140 = 280 cal, cereal only (shown in the app frames)", url: `${OFF}/0016000124950` },
    ],
    notes: [
      `${OFF_NOTE} formats.md F7 (serving size vs what you eat), the label-truth format of the 535-view chip-bag video. Every number is on the General Mills Honey Nut Cheerios label (Open Food Facts product 0016000124950, nutrition_en.46, https://images.openfoodfacts.org/images/products/001/600/012/4950/nutrition_en.46.full.jpg): about 21 servings per container, serving size 1 cup (37 g), 140 calories (210 with 3/4 cup skim milk, not used). A normal bowl is not sourced as a fixed amount, so the hook names the 2-cup bowl; 2 cups is 2 servings by the label's serving, 2 x 140 = 280, cereal only. The brand is named only in the caption, so no logo is shown; the box in the photo carries it.`,
      "",
      `The app frames show real MACROS (origin/main 02637561 Debug, MACROS_UI_FIXTURE=1 demo data, MACROS_FIXTURE_PRO=1, production food search read-only through PACKAGED_FOOD_SEARCH_BASE_URL_OVERRIDE, status bar 9:41) on the media iPhone 18 Pro Max simulator, recorded 2026-12-14 by a temporary, uncommitted UI test: Today at 1310, then the camera's Choose a Photo reading the barcode on an Open Food Facts photo of the same box (image 5, https://images.openfoodfacts.org/images/products/001/600/012/4950/5.jpg, Open Food Facts contributors, CC BY-SA 4.0; the Debug MACROS_FIXTURE_CAMERA_IMAGE hook hands the button the file). The card reads Honey Nut Cheerios, 140 kcal, 1 cup (37 g) each; four taps of the servings stepper take it to 2 servings, 74 g, 280 kcal; Log, then Logged (2 servings, 280 kcal). The camera opening, the lookup wait and idle holds are cut; nothing is sped up. The card's last 0.4 s at 1 serving (no taps, no motion) plays twice so the 140 stays readable under its caption. The payoff line holds the 280 to the end; the app frames show it as the logged total, as the format asks.`,
      "",
      "## Hook candidates (hooks.md)",
      "",
      "1. H15: Counting calories? You're eating 2 servings in a 2-cup bowl (chosen: M3 loss aversion, logging one serving for a bowl of two. 2-second test: audience, people counting calories, first two words; tension, a bowl that is double the label; specific promise, 2 servings; payoff, the app reads 140 a cup, steps to 2, and the last line says 280)",
      "2. H17: Counting calories? Nobody told me this about a cereal bowl",
      "3. H6: I don't care how healthy the box looks, measure the cereal",
      "4. H19: Don't make this mistake when you pour cereal",
      "5. H21: There's one reason your breakfast runs over: the bowl",
      "6. H13: My trainer showed me how to read a cereal serving",
      "7. H5: If cereal is your quick breakfast, watch this",
      "8. H20: If you're on a deficit and eat cereal, read this",
      "9. H16: One cup or your bowl: which has more calories?",
      "10. H12: Years of pouring cereal and I just checked the serving",
    ].join("\n"),
  },
  {
    id: "holiday-finds",
    composition: "TikTokHolidayFinds",
    dir: "2026-12-21-1830",
    durationSeconds: LENGTH,
    caption: caption(
      "low calorie christmas snacks",
      "Knudsen Low Fat Eggnog 120 cal (1/2 cup), Hershey's Kisses Candy Cane 140 cal (6 pieces), Drizzilicious Gingerbread Bites 120 cal (1 oz), Swiss Miss Reduced Calorie Hot Cocoa 35 cal (1 envelope). Numbers are from each Nutrition Facts label.",
      "#ChristmasSnacks #LowCalorie #HolidayEating #CalorieDeficit #MACROSapp",
      "Which one is going in your cart?",
    ),
    // F4: one product per 2.5 s beat; the phone is up from 2.0 s and each label is read in it under the product's name, calories and protein.
    hook: { from: 0, to: 2.0, instant: true, text: "On a deficit this Christmas? 4 treats under 150 calories", size: 88, layout: "grid",
      images: [{ image: "off-0049900200011.jpg" }, { image: "off-0034000122486.jpg" }, { image: "off-0853762002894.jpg" }, { image: "off-0070920476568.jpg" }] },
    app: { from: 2.0, to: 12.0, clip: "screens/tiktok-dec/holiday-finds-scan.mp4", compact: true },
    captions: [
      { from: 2.0, to: 4.5, lines: ["Low fat eggnog", "120 calories", "5 g protein"] },
      { from: 4.5, to: 7.0, lines: ["Candy cane chocolates", "140 calories", "1 g protein"] },
      { from: 7.0, to: 9.5, lines: ["Gingerbread bites", "120 calories", "1 g protein"] },
      { from: 9.5, to: 12.0, lines: ["Light hot cocoa", "35 calories", "3 g protein"] },
    ],
    sources: [
      { item: "Knudsen Low Fat Eggnog, 1/2 cup (120 mL), the label scanned in the app frames", value: "120 cal, 5 g protein", url: `${OFF}/0049900200011` },
      { item: "Hershey's Kisses Candy Cane, 6 pieces (28 g), the label scanned in the app frames", value: "140 cal, 1 g protein", url: `${OFF}/0034000122486` },
      { item: "Drizzilicious Gingerbread Bites, 1 oz (28 g, about 28 pieces), the label scanned in the app frames", value: "120 cal, 1 g protein", url: `${OFF}/0853762002894` },
      { item: "Swiss Miss Reduced Calorie Hot Cocoa Mix (\"Light\" on screen), 1 envelope (11 g), the label scanned in the app frames", value: "35 cal, 3 g protein", url: `${OFF}/0070920476568` },
    ],
    notes: [
      `${OFF_NOTE} Remade into formats.md F4 (store finds), replacing "how to stay on track during the holidays". Every product is under 150 calories a serving on its own label.`,
      "",
      "The app frames show real MACROS (release/1.3 Debug, MACROS_UI_FIXTURE=1, MACROS_FIXTURE_PRO=1, iPhone Air simulator, status bar 9:41) reading each real Nutrition Facts label photo from Open Food Facts through the camera sheet's Choose a Photo path (MACROS_FIXTURE_CAMERA_IMAGE hands the picked file to the same import the Photos picker uses): eggnog 120 kcal, Kisses 140 kcal, Gingerbread Bites 120 kcal and the cocoa 35 kcal. The last two labels carry no product name, so the names were typed (\"Gingerbread Bites\", \"Light hot cocoa\"); the typing, the reading wait and idle holds are cut, nothing is sped up. Open Food Facts' database lists the Swiss Miss envelope at 40 kcal; the label photo, which the app read, says 35, so 35 is used. On screen the products go by plain names (\"Low fat eggnog\", \"Candy cane chocolates\", \"Gingerbread bites\", \"Light hot cocoa\", short for the box's \"Reduced Calorie\") because none of these brands has a logo in brand-logos.ts; the brands are named in the caption and here.",
      "",
      "Label photos read by the scanner (Open Food Facts contributors, CC BY-SA 4.0): https://images.openfoodfacts.org/images/products/004/990/020/0011/nutrition_en.7.full.jpg (Knudsen), https://images.openfoodfacts.org/images/products/003/400/012/2486/3.jpg (Hershey's), https://images.openfoodfacts.org/images/products/085/376/200/2894/nutrition_en.26.full.jpg (Drizzilicious), https://images.openfoodfacts.org/images/products/007/092/047/6568/1.jpg (Swiss Miss). Committed copies: public/carousel/scan-<barcode>.jpg (scaled to 1600 px).",
      "",
      "## Hook candidates (hooks.md)",
      "",
      "1. H20: On a deficit this Christmas? 4 treats under 150 calories (chosen: M4 identification. 2-second test: audience, people on a deficit, named first; tension, holiday treats feel off limits; specific promise, four treats under 150 calories; payoff, four labels read in the app, each under 150 with its protein)",
      "2. H9: New for the holidays: 4 treats under 150 calories",
      "3. H11: The lazy way to do Christmas snacks on a deficit",
      "4. H4: Build my Christmas snack run under 150 calories each",
      "5. H5: If the holidays wrecked your calories, grab these 4",
      "6. H17: Nobody told me these holiday treats were under 150",
      "7. H13: My trainer showed me 4 holiday treats under 150",
      "8. H6: I don't care how strict your diet is, these 4 fit",
      "9. H19: Don't make this mistake on your holiday grocery run",
      "10. H12: Years of skipping holiday treats and I just found these 4",
    ].join("\n"),
  },
  {
    id: "guess-chipotle-protein",
    composition: "TikTokGuessChipotleProtein",
    dir: "2026-12-22-1830",
    durationSeconds: LENGTH,
    caption: caption(
      "Chipotle chicken or steak more protein",
      "One scoop of chicken or one scoop of steak at Chipotle. Guess before the answer. Numbers are from Chipotle's own nutrition facts.",
      "#Chipotle #HighProtein #GuessTheProtein #WeightLoss #MACROSapp",
      "Did you get it right?",
    ),
    hook: { ...GUESS_HOOK, text: "Want more protein? Which one has more?", size: 100, images: CHIPOTLE_PROTEIN },
    setup: GUESS_SETUP,
    app: { ...GUESS_LATE_APP, clip: "screens/tiktok-dec/chipotle-log.mp4" },
    answer: { ...GUESS_LATE_ANSWER, text: "The chicken. 32 g protein.", size: 108, images: CHIPOTLE_PROTEIN, winner: 0 },
    sources: [
      { item: "Chipotle Chicken, 4 oz", value: "32 g protein (180 cal)", url: "https://www.chipotle.com/content/dam/chipotle/menu/nutrition/US-Nutrition-Facts-Paper-Menu-3-2025.pdf" },
      { item: "Chipotle Steak, 4 oz", value: "21 g protein (150 cal), not shown on screen", url: "https://www.chipotle.com/content/dam/chipotle/menu/nutrition/US-Nutrition-Facts-Paper-Menu-3-2025.pdf" },
    ],
    notes: "Values are from Chipotle's US Nutrition Facts PDF. The app frames show MACROS logging Chipotle's Chicken (4 oz, 180 kcal, 32 g protein), matching the PDF; Today goes from 1310 to 1490. The opening frames show Chipotle's own Chicken and Steak images from chipotle.com (listed under Images). Recorded on release/1.3 with MACROS_FIXTURE_PRO=1 and the production food search (read-only). The app frames stay on search (checked 2026-12-12): Meal Photo on Chipotle's own chicken image returned generic diced chicken breast, never Chipotle's Chicken, and restaurant items have no barcode or label.",
  },
  {
    id: "pumpkin-pie-vs-foods",
    composition: "TikTokPumpkinPieVsFoods",
    dir: "2026-12-23-1830",
    durationSeconds: LENGTH,
    caption: caption(
      "pumpkin pie calories",
      "One slice (1/12 pie) of Member's Mark Pumpkin Pie is 370 calories. SkinnyPop (150), a Sargento string cheese (80), baby carrots (35) and Swiss Miss light cocoa (35) add up to 300. Numbers are from each Nutrition Facts label.",
      "#PumpkinPie #HolidayEating #Calories #CalorieCounting #MACROSapp",
      "Did you guess right?",
    ),
    // F2: the pie over four everyday foods on frame 1; the app reads the pie label, then the four, and the answer holds until after the app.
    hook: { from: 0, to: 2.4, instant: true, text: "Counting calories? Is one slice of pumpkin pie more than these?", size: 84,
      images: [{ image: "off-0193968901394.jpg" }, { image: "off-0816925020272.jpg", label: "Popcorn" }, { image: "off-0046100007150.jpg", label: "Cheese" },
        { image: "off-0078783000418.jpg", label: "Carrots" }, { image: "off-0070920476568.jpg", label: "Cocoa" }] },
    app: { from: 2.6, to: 10.3, clip: "screens/tiktok-dec/pumpkin-pie-scan.mp4" },
    answer: { from: 10.5, to: 12.4, text: "Yes. One slice is 370 calories.", size: 108 },
    sources: [
      { item: "Member's Mark Pumpkin Pie, 1/12 pie (137 g), the label scanned in the app frames", value: "370 cal", url: `${OFF}/0193968901394` },
      { item: "SkinnyPop Original Popcorn, about 3 3/4 cups (28 g), the label scanned in the app frames", value: "150 cal", url: `${OFF}/0816925020272` },
      { item: "Sargento String Cheese, 1 piece (28 g), the label scanned in the app frames", value: "80 cal", url: `${OFF}/0046100007150` },
      { item: "Cal-Organic Cut & Peeled Baby Carrots, 3 oz (85 g), the label scanned in the app frames", value: "35 cal", url: `${OFF}/0078783000418` },
      { item: "Swiss Miss Reduced Calorie Hot Cocoa Mix, 1 envelope (11 g), the label scanned in the app frames", value: "35 cal", url: `${OFF}/0070920476568` },
      { item: "The four foods, total (caption only)", value: "300 cal (150 + 80 + 35 + 35)", url: `${OFF}/0816925020272` },
    ],
    notes: [
      `${OFF_NOTE} Remade into formats.md F2 ("Does X have more calories than these?"), replacing "big holiday dinner"; pumpkin, not the pecan pie the Dec 13 video used. The answer line comes after the app.`,
      "",
      "The app frames show real MACROS (release/1.3 Debug, MACROS_UI_FIXTURE=1, MACROS_FIXTURE_PRO=1, iPhone Air simulator, status bar 9:41) reading five real Nutrition Facts label photos from Open Food Facts through the camera sheet's Choose a Photo path (MACROS_FIXTURE_CAMERA_IMAGE hands the picked file to the same import the Photos picker uses): the pie at 370 kcal a slice, then SkinnyPop 150, Sargento 80, baby carrots 35 and the cocoa 35. Open Food Facts' database lists the carrots at 30 kcal; the label photo, which the app read, says 35. Labels that carry no product name were named by typing (\"Pumpkin pie\", \"Popcorn\", \"Baby carrots\", \"Light hot cocoa\"); the typing, the reading wait and idle holds are cut, nothing is sped up.",
      "",
      "Label photos read by the scanner (Open Food Facts contributors, CC BY-SA 4.0): https://images.openfoodfacts.org/images/products/019/396/890/1394/3.jpg (Member's Mark), https://images.openfoodfacts.org/images/products/081/692/502/0272/4.jpg (SkinnyPop), https://images.openfoodfacts.org/images/products/004/610/000/7150/5.jpg (Sargento), https://images.openfoodfacts.org/images/products/007/878/300/0418/8.jpg (Cal-Organic), https://images.openfoodfacts.org/images/products/007/092/047/6568/1.jpg (Swiss Miss). Committed copies: public/carousel/scan-<barcode>.jpg (scaled to 1600 px).",
      "",
      "## Hook candidates (hooks.md)",
      "",
      "1. H16: Counting calories? Is one slice of pumpkin pie more than these? (chosen: M1 curiosity gap. 2-second test: audience, people counting calories, first; tension, one slice against four foods on screen; specific promise, the slice against these four; payoff, the app reads all five labels and the last line says the slice is 370, the caption adds that the four are 300)",
      "2. H16: One slice of pumpkin pie or all four of these?",
      "3. H14: Same calories? A slice of pie or a whole snack plate",
      "4. H17: Nobody told me this about store-bought pumpkin pie",
      "5. H15: You're eating four snacks' worth if you take this slice",
      "6. H6: I don't care how thin the slice is, guess this one",
      "7. H5: If pumpkin pie is on the table this week, watch this",
      "8. H20: If you're on a deficit at Christmas dinner, read this label",
      "9. H16: Popcorn, cheese, carrots and cocoa, or one slice of pie?",
      "10. H21: There's one dessert that outweighs four snacks",
    ].join("\n"),
  },
  {
    id: "guess-turkey-stuffing",
    composition: "TikTokGuessTurkeyStuffing",
    dir: "2026-12-24-1830",
    durationSeconds: LENGTH,
    caption: caption(
      "turkey or stuffing which has more protein",
      "A slice of turkey or a cup of stuffing. Guess before the answer. Numbers are from USDA FoodData Central.",
      "#Christmas #HighProtein #GuessTheProtein #HolidayEating #MACROSapp",
      "Did you get it right?",
    ),
    hook: { ...GUESS_HOOK, text: "Want more protein at dinner? Which has more?", size: 96, images: TURKEY_STUFFING },
    setup: GUESS_SETUP,
    app: { ...GUESS_LATE_APP, clip: "screens/tiktok-dec/turkey-log.mp4" },
    answer: { ...GUESS_LATE_ANSWER, text: "The turkey. By a lot.", size: 116, images: TURKEY_STUFFING, winner: 0 },
    sources: [
      { item: "Turkey, light meat, roasted, skin not eaten (FNDDS 24201120), 1 medium slice (60 g)", value: "17.3 g protein, shown in the app frames only", url: `${FDC}/2705795/nutrients` },
      { item: "Bread stuffing (FNDDS 51182010), 1 cup (200 g)", value: "6.3 g protein, not shown", url: `${FDC}/2707962/nutrients` },
    ],
    notes: "No number is written on screen; \"by a lot\" compares one medium slice of turkey (17.3 g protein) with one cup of stuffing (6.28 g), both the app's generic FNDDS entries with their own portions. The app frames show MACROS logging the turkey slice (83.4 kcal, 17.3 g protein). They stay on search (checked 2026-12-12): Meal Photo on the sliced turkey breast photo matched a roasted turkey drumstick on every run, not turkey light meat, and plain turkey has no barcode or label. The opening frames show Wikimedia Commons photos of sliced turkey breast and stuffing (owner and licence under Images). Recorded on release/1.3 with MACROS_FIXTURE_PRO=1.",
  },
  {
    id: "guess-burger-fries",
    composition: "TikTokGuessBurgerFries",
    dir: "2026-12-05-1830",
    durationSeconds: LENGTH,
    caption: caption(
      "mcdonalds cheeseburger or fries calories",
      "A McDonald's Cheeseburger or a medium order of fries. Guess before the app shows it. Numbers are from McDonald's own nutrition pages.",
      "#McDonalds #GuessTheCalories #FastFood #CalorieCounting #MACROSapp",
      "Did you get it right?",
    ),
    // The answer stays hidden until the app logs both: the phone holds the whole 7.6 s take, then the answer line.
    hook: { from: 0, to: 2.95, instant: true, text: "Cheeseburger or medium fries. Which has more calories?", size: 100,
      images: [{ image: "mcd-cheeseburger.png", label: "Cheeseburger" }, { image: "mcd-medium-fries.png", label: "Fries" }] },
    app: { from: 3.1, to: 10.7, clip: "screens/tiktok-dec/burger-fries-log.mp4" },
    answer: { from: 10.9, to: 12.8, text: "The fries. 320 calories.", size: 120 },
    sources: [
      { item: "McDonald's Cheeseburger", value: "300 cal (shown in the app frames)", url: "https://www.mcdonalds.com/us/en-us/product/cheeseburger.html" },
      { item: "McDonald's World Famous Fries, medium", value: "320 cal", url: "https://www.mcdonalds.com/us/en-us/product/medium-french-fries.html" },
    ],
    notes: [
      "Values are from each product page's Nutrition Summary on mcdonalds.com (US), checked 2026-12-04. The app frames show MACROS (release/1.3 Debug, MACROS_FIXTURE_PRO=1, demo day, production food search read-only) logging the McDonald's Cheeseburger (300 kcal, Today 1310 to 1610) and then Medium World Famous Fries (320 kcal, Today 1610 to 1930); both entries come from McDonald's US nutrition pages. Typing and search waits are cut; nothing is sped up. The opening frames show McDonald's own Cheeseburger and medium World Famous Fries images from mcdonalds.com (listed under Images).",
      "",
      "## Hook candidates (hooks.md)",
      "",
      "1. H16: Cheeseburger or medium fries. Which has more calories? (chosen: names both foods on frame 1, the guess holds until the app logs both)",
      "2. H16: Which has more calories at McDonald's, burger or fries?",
      "3. H16: Trying to lose weight? Which has more calories?",
      "4. H14: Same tray, two picks. Which costs you more?",
      "5. H1: Order with me at McDonald's on a deficit",
      "6. H15: You're eating more calories if you pick this side",
      "7. H6: I don't care how hungry you are, guess this one",
      "8. H16: Fries or cheeseburger? Lock in your guess",
      "9. H5: If you're on a deficit at McDonald's, watch this",
      "10. H16: Burger or fries, which one costs more calories?",
    ].join("\n"),
  },
  {
    id: "guess-popcorn-chips",
    composition: "TikTokGuessPopcornChips",
    dir: "2026-12-06-1830",
    durationSeconds: LENGTH,
    caption: caption(
      "popcorn or chips which has more calories",
      "SkinnyPop Original, 3 cups (28 g), or Lay's Classic, about 15 chips (28 g). Guess before the app shows it. Numbers are from each brand's Nutrition Facts.",
      "#SnackSwap #GuessTheCalories #HealthySnacks #CalorieCounting #MACROSapp",
      "Did you get it right?",
    ),
    // The answer stays hidden until the app logs both: the phone holds the whole 7.6 s take, then the answer line.
    hook: { from: 0, to: 2.95, instant: true, text: "Big bowl of popcorn or 15\u00a0chips. Which has more calories?", size: 96,
      images: [{ image: "off-0850251004087.jpg", label: "Popcorn" }, { image: "off-0028400160148.jpg", label: "Chips" }] },
    app: { from: 3.1, to: 10.7, clip: "screens/tiktok-dec/popcorn-chips-log.mp4" },
    answer: { from: 10.9, to: 12.8, text: "The chips. 160 calories.", size: 120 },
    sources: [
      { item: "SkinnyPop Original Popcorn, 3 cups (28 g)", value: "150 cal (shown in the app frames)", url: "https://www.hersheyland.com/products/skinnypop-original-popcorn-4-4-oz-bag.html" },
      { item: "Lay's Classic Potato Chips, about 15 chips (28 g)", value: "160 cal", url: "https://www.lays.com/products/lays-classic-potato-chips" },
    ],
    notes: [
      "Values are from each brand's own Nutrition Facts panel (SkinnyPop on hersheyland.com, Lay's SmartLabel on lays.com), checked 2026-12-04. Both servings weigh 28 g. The app frames show MACROS (release/1.3 Debug, MACROS_FIXTURE_PRO=1, demo day, production food search read-only) logging SkinnyPop Popcorn (150 kcal, Today 1310 to 1460) and then Lay's Classic Potato Chips (160 kcal, Today 1460 to 1620). The app's SkinnyPop entry is USDA Branded Foods data that still lists the older 3.75 cup serving; the current bag says 3 cups for the same 28 g and the same 150 calories. Typing and search waits are cut; nothing is sped up. The opening frames show the SkinnyPop Original and Lay's Classic bags (Open Food Facts photos); every image, its owner and licence are under Images.",
      "",
      "## Hook candidates (hooks.md)",
      "",
      "1. H16: Big bowl of popcorn or 15 chips. Which has more calories? (chosen: the big bowl looks like more, the guess holds until the app logs both)",
      "2. H16: Popcorn or chips. Which has more calories?",
      "3. H16: Trying to lose weight? Which snack has more calories?",
      "4. H14: Same 28 g. Popcorn or chips?",
      "5. H15: You're eating more than you think if you pick this snack",
      "6. H6: I don't care how small the bag is, guess this one",
      "7. H11: The lazy way to snack on a deficit",
      "8. H16: Movie night snack: which one costs you more?",
      "9. H5: If you snack every night, watch this",
      "10. H16: 3 cups of popcorn or a handful of chips?",
    ].join("\n"),
  },
  {
    id: "swap-taco-bell",
    composition: "TikTokSwapTacoBell",
    dir: "2026-12-07-1830",
    durationSeconds: LENGTH,
    caption: caption(
      "taco bell low calorie swap",
      "Same toppings, different shell: a Chalupa Supreme or a Crunchy Taco Supreme at Taco Bell. Numbers are from Taco Bell's nutrition page.",
      "#TacoBell #LowCalorie #FastFood #WeightLoss #MACROSapp",
      "What's your Taco Bell swap?",
    ),
    // The swap stays hidden until the app logs it: the phone holds the whole 7.6 s take, then the answer line.
    hook: { from: 0, to: 2.95, instant: true, text: "Chalupa Supreme redo: same place, fewer calories", size: 96, brand: { brand: "tacoBell", after: "Supreme" }, images: [{ image: "tb-chalupa-supreme.jpg" }] },
    app: { from: 3.1, to: 10.7, clip: "screens/tiktok-dec/taco-swap-log.mp4" },
    answer: { from: 10.9, to: 12.8, text: "Crunchy Taco Supreme. 190 calories.", size: 108, brand: { brand: "tacoBell", after: "Supreme" } },
    sources: [
      { item: "Taco Bell Chalupa Supreme, Beef", value: "350 cal (shown in the app frames)", url: "https://www.tacobell.com/nutrition/info" },
      { item: "Taco Bell Crunchy Taco Supreme", value: "190 cal", url: "https://www.tacobell.com/nutrition/info" },
    ],
    notes: [
      "Values are from Taco Bell's official nutrition table at tacobell.com/nutrition/info (US), checked 2026-12-04. The app frames show MACROS (release/1.3 Debug, MACROS_FIXTURE_PRO=1, demo day, production food search read-only) searching \"chalupa supreme\" (Beef 350 kcal at the top), then logging the Crunchy Taco Supreme (190 kcal; Today 1310 to 1500). Typing and search waits are cut; nothing is sped up. The opening frames show Taco Bell's own Chalupa Supreme image from its tacobell.com page (listed under Images). The Dec 7 carousel covers different Taco Bell items (quesadillas, Cantina bowl, chicken soft taco).",
      "",
      "## Hook candidates (hooks.md)",
      "",
      "1. H3: Chalupa Supreme redo: same place, fewer calories (chosen: names the order people already get, the swap holds until the app logs it)",
      "2. H8: It's 350 calories. This one is 190 at Taco Bell",
      "3. H3: Taco Bell redo: same toppings, fewer calories",
      "4. H1: Order with me at Taco Bell on a deficit",
      "5. H11: The lazy way to eat Taco Bell on a deficit",
      "6. H16: Chalupa or crunchy taco. Which has more calories?",
      "7. H5: If Taco Bell is dinner tonight, order this",
      "8. H6: I don't care how hungry you are, swap the shell",
      "9. H15: You're eating extra calories if you pick this shell",
      "10. H7: 1 word that cuts your Taco Bell order (the shell)",
    ].join("\n"),
  },
  {
    id: "label-nutella",
    composition: "TikTokLabelNutella",
    dir: "2026-12-08-1830",
    durationSeconds: LENGTH,
    caption: caption(
      "how much nutella is one serving",
      "One serving of Nutella is 2 tbsp (37 g), and the jar holds about 20 of them. Scan the label and log what you really spread.",
      "#NutritionLabel #ServingSize #Nutella #CalorieCounting #MACROSapp",
      "How many spoons is your usual?",
    ),
    hook: { ...LABEL_HOOK, text: "You're eating more than you think if you eyeball this", size: 84, photo: "carousel/off-0009800895250.jpg" },
    setup: { ...LABEL_SETUP, text: "One serving is just 2 tbsp.", size: 108, photo: "carousel/label-0009800895250.jpg" },
    app: { from: LABEL_APP_FROM, to: LABEL_APP_FROM + 6, clip: "screens/tiktok-dec/nutella-scan.mp4" },
    answer: { from: LABEL_APP_FROM + 6.2, to: 12.8, text: "Measure the spoon. Log what you eat.", size: 108 },
    sources: [
      { item: "Nutella Hazelnut Spread with Cocoa: serving size", value: "2 tbsp (37 g), 200 cal a serving, about 20 servings per jar, from the label photo", url: `${OFF}/0009800895250` },
      { item: "Same values on Nutella's own product page", value: "Serving size 2 Tbsp. (37g), 200 calories", url: "https://www.nutella.com/us/en/products/spread/nutella" },
    ],
    notes: [
      `${OFF_NOTE} On screen: "2 tbsp" only. The label photo reads "about 20 servings", "Serv. size 2 tbsp (37g)" and "Calories 200". The app frames show the real label scan of that photo: 200 kcal a serving, four taps of the servings stepper to 2 (400 kcal), then Logged as Nutella. The scan read the name as unreadable text, so the name was typed as Nutella; that typing is cut out of the clip, and nothing is sped up. Recorded on release/1.3 with MACROS_FIXTURE_PRO=1.`,
      "",
      "## Hook candidates (hooks.md)",
      "",
      "1. H15: You're eating more than you think if you eyeball this (chosen: the viewer's fear in the first words, the serving size holds until the label)",
      "2. H15: You're eating 2 servings if you skip the spoon",
      "3. H6: I don't care how small your toast is, measure the Nutella",
      "4. H13: My trainer showed me what one serving of Nutella looks like",
      "5. H16: How much Nutella is one serving? Guess first",
      "6. H5: If you spread Nutella every morning, watch this",
      "7. H12: Years of eyeballing Nutella and I just checked the label",
      "8. H15: You're not eating one serving if you use a butter knife",
      "9. H11: The lazy way to fit Nutella into a deficit",
      "10. H2: So I wanted Nutella and got told to quit sugar?",
    ].join("\n"),
  },
  {
    id: "guess-cobb-sandwich",
    composition: "TikTokGuessCobbSandwich",
    dir: "2026-12-09-1830",
    durationSeconds: LENGTH,
    caption: caption(
      "chick fil a cobb salad calories",
      "The Chick-fil-A Cobb Salad (with nuggets and dressing) or the original Chick-fil-A Chicken Sandwich. Guess before the app shows it. Numbers are from Chick-fil-A's own menu pages.",
      "#ChickfilA #AirportFood #GuessTheCalories #CalorieCounting #MACROSapp",
      "Did you get it right?",
    ),
    // The answer stays hidden until the app logs both: the phone holds the whole 7.6 s take, then the answer line.
    hook: { from: 0, to: 2.95, instant: true, text: "Counting calories? Nobody told me this about the Cobb salad", size: 88,
      images: [{ image: "cfa-cobb-salad.png", label: "Cobb salad", brand: "chickFilA" }, { image: "cfa-chicken-sandwich.png", label: "Sandwich", brand: "chickFilA" }] },
    app: { from: 3.1, to: 10.7, clip: "screens/tiktok-dec/cobb-sandwich-log.mp4" },
    answer: { from: 10.9, to: 12.8, text: "The salad. 830 calories.", size: 120 },
    sources: [
      { item: "Chick-fil-A Chicken Sandwich", value: "420 cal (shown in the app frames)", url: "https://www.chick-fil-a.com/menu/entrees/chick-fil-a-chicken-sandwich" },
      { item: "Chick-fil-A Cobb Salad (nuggets, toppings and dressing)", value: "830 cal", url: "https://www.chick-fil-a.com/menu/salads/cobb-salad" },
    ],
    notes: [
      "Values are from each item's page on chick-fil-a.com, checked 2026-12-04; the Cobb Salad page says its values are per salad and include toppings and dressing. The app frames show MACROS (release/1.3 Debug, MACROS_FIXTURE_PRO=1, demo day, production food search read-only) logging the Chick-fil-A Chicken Sandwich (420 kcal, Today 1310 to 1730) and then the Chick-fil-A Cobb Salad (830 kcal, Today 1730 to 2560). Typing and search waits are cut; nothing is sped up. The opening frames show Chick-fil-A's own Cobb Salad and Chicken Sandwich images from chick-fil-a.com (listed under Images). The Dec 9 carousel uses Chick-fil-A's Grilled Nuggets, not these items.",
      "",
      "## Hook candidates (hooks.md)",
      "",
      "1. H16: Salad or chicken sandwich. Which has more calories? (chosen: the salad looks like the safe pick, the guess holds until the app logs both)",
      "2. H16: Trying to lose weight? Which has more calories?",
      "3. H16: Which Chick-fil-A order has more calories?",
      "4. H15: You're eating more if you order the salad",
      "5. H5: If you're grabbing Chick-fil-A at the airport, watch this",
      "6. H6: I don't care how healthy it looks, guess this one",
      "7. H1: Order with me at Chick-fil-A on a deficit",
      "8. H16: Cobb salad or sandwich? Lock in your guess",
      "9. H2: So I wanted to eat light and ordered the salad?",
      "10. H11: The lazy way to eat Chick-fil-A at the airport",
    ].join("\n"),
  },
  {
    id: "guess-cookie-cocoa",
    composition: "TikTokGuessCookieCocoa",
    dir: "2026-12-10-1830",
    durationSeconds: LENGTH,
    caption: caption(
      "holiday cookie or hot chocolate calories",
      "A Panera Mitten Shaped Shortbread cookie or a 20 oz Signature Hot Chocolate. Guess before the app shows it. Numbers are from Panera's nutrition guide.",
      "#HolidaySnacks #Panera #GuessTheCalories #CalorieCounting #MACROSapp",
      "Did you get it right?",
    ),
    // The answer stays hidden until the app logs both: the phone holds the whole 7.6 s take, then the answer line.
    hook: { from: 0, to: 2.95, instant: true, text: "Counting calories? Nobody told me this about holiday hot chocolate", size: 94,
      images: [{ image: "panera-mitten-cookie.jpg", label: "Cookie", brand: "panera" }, { image: "panera-signature-hot-chocolate.jpg", label: "Hot chocolate", brand: "panera" }] },
    app: { from: 3.1, to: 10.7, clip: "screens/tiktok-dec/cookie-cocoa-log.mp4" },
    answer: { from: 10.9, to: 12.8, text: "The hot chocolate. 420 calories.", size: 108 },
    sources: [
      { item: "Panera Cookie, Mitten Shaped Shortbread", value: "410 cal (shown in the app frames)", url: "https://www.panerabread.com/content/dam/panerabread/documents/c10-26-nutrition-guide.pdf" },
      { item: "Panera Signature Hot Chocolate, 20 fl oz", value: "420 cal", url: "https://www.panerabread.com/content/dam/panerabread/documents/c10-26-nutrition-guide.pdf" },
    ],
    notes: [
      "Values are from Panera's US Nutrition Guide (effective 11/4/2026), checked 2026-12-04. The app frames show MACROS (release/1.3 Debug, MACROS_FIXTURE_PRO=1, demo day, production food search read-only) logging the Mitten Shaped Shortbread cookie (410 kcal, Today 1310 to 1720) and then the 20 fl oz Signature Hot Chocolate (420 kcal, Today 1720 to 2140). The search results also list the 16 fl oz size (340 kcal). Typing and search waits are cut; nothing is sped up. The opening frames show Panera's own Mitten Shaped Shortbread cookie and Signature Hot Chocolate images from panerabread.com (listed under Images). The Dec 10 carousel covers packaged candy and eggnog, not these items.",
      "",
      "## Hook candidates (hooks.md)",
      "",
      "1. H17: Counting calories? Nobody told me this about holiday hot chocolate (chosen, replacing H16 \"Holiday cookie or large hot chocolate. Which has more calories?\", which named no audience: M1 curiosity gap. 2-second test: audience, people counting calories, named in the first two words; tension, the cookie looks like the treat to worry about; specific promise, one fact about the hot chocolate; payoff, the app logs both and the answer line says the hot chocolate is 420 calories)",
      "2. H16: Trying to lose weight this December? Which has more calories?",
      "3. H16: One cookie or a whole hot chocolate?",
      "4. H14: Same calories? Cookie or cocoa",
      "5. H9: New at Panera for the holidays: which costs you more?",
      "6. H6: I don't care how small it looks, guess this one",
      "7. H5: If you're grabbing a holiday treat, watch this",
      "8. H15: You're drinking a cookie if you order this size",
      "9. H11: The lazy way to do holiday treats on a deficit",
      "10. H16: Shortbread or hot chocolate? Lock in your guess",
    ].join("\n"),
  },
];
