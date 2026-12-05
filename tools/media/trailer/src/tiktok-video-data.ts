import type { FeatureVideo, HookFood } from "./feature-video-data";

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

/** Label videos: the hook over the product photo, a setup line over its label, then the scan from 5.35 s. */
const LABEL_HOOK = { from: 0, to: 2.5, instant: true } as const;

const LABEL_SETUP = { from: 2.5, to: 5.2 } as const;

const LABEL_APP_FROM = 5.35;

/** Guess videos: the question over two foods, "comment your guess", the answer, then the phone from 6.9 s until 12 s. */
const GUESS_HOOK = { from: 0, to: 2.2, instant: true } as const;

const GUESS_SETUP = { from: 2.2, to: 4.0, text: "Comment your guess.", size: 116 } as const;

const GUESS_REVEAL = { from: 4.0, to: 6.4 } as const;

const GUESS_APP = { from: 6.9, to: 12.0 } as const; // 5.1 s, the length of each guess clip

/** Two foods side by side on the table for a guess. */
const pair = (left: Omit<HookFood, "at">, right: Omit<HookFood, "at">): readonly HookFood[] => [{ ...left, at: [320, 1060] }, { ...right, at: [760, 1060] }];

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
    hook: { ...LABEL_HOOK, text: "Want ice cream and still lose weight?", size: 104, photo: "carousel/off-0074570014002.jpg" },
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
    hook: { ...GUESS_HOOK, text: "Trying to lose weight? Which has more calories?", size: 92, foods: pair({ food: "bagel", scale: 1.35, label: "Bagel" }, { food: "donut", scale: 1.2, label: "Glazed donut" }) },
    setup: GUESS_SETUP,
    reveal: { ...GUESS_REVEAL, text: "The bagel. 277 calories.", size: 108, winner: 0 },
    app: { ...GUESS_APP, clip: "screens/tiktok-dec/bagel-log.mp4" },
    sources: [
      { item: "Bagel, plain, enriched (FDC 174899), one medium bagel (105 g, FDC portion)", value: "264 kcal per 100 g, so 277 cal", url: `${FDC}/174899/nutrients` },
      { item: "Doughnut, yeast-leavened, glazed (FDC 175062), one medium doughnut (60 g, FDC portion)", value: "403 kcal per 100 g, so 242 cal (not shown on screen)", url: `${FDC}/175062/nutrients` },
    ],
    notes: "Both foods are unbranded, so both values are USDA FoodData Central SR Legacy with FDC's own \"medium\" portion weights: 264 x 1.05 = 277.2 and 403 x 0.60 = 241.8. The app frames show MACROS logging its generic Bagel (264 kcal per 100 g) at 105 g, which adds 277 kcal to Today. The 3D foods are our own unbranded renders. Recorded on release/1.3 with MACROS_FIXTURE_PRO=1.",
  },
  {
    id: "cookie-fits",
    composition: "TikTokCookieFits",
    dir: "2026-12-13-1830",
    durationSeconds: LENGTH,
    caption: caption(
      "can you eat cookies and lose weight",
      "Add the cookie and see what's left for your day before you decide.",
      "#CalorieDeficit #WeightLoss #ChristmasCookies #HealthyHabits #MACROSapp",
      "What would you check first?",
    ),
    hook: { from: 0, to: 2.95, instant: true, text: "Want cookies and still lose weight?", size: 108, foods: [{ food: "cookie", scale: 1.9 }] },
    app: { from: 3.1, to: 9.1, clip: "screens/tiktok-dec/cookie-log.mp4" },
    answer: { from: 9.3, to: 12.8, text: "Check your day. Then enjoy it.", size: 120 },
    sources: [],
    notes: "No nutrition number is written on screen or in the caption. The app frames show MACROS logging its generic Cookie entry (236 kcal) on the demo day: Today goes from 1310 to 1546 of a 2200 kcal goal. The 3D cookie is our own unbranded render. Recorded on release/1.3 with MACROS_FIXTURE_PRO=1.",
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
    hook: { ...LABEL_HOOK, text: "Want pasta and still lose weight?", size: 108, photo: "carousel/off-0076808008890.jpg" },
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
    hook: { ...GUESS_HOOK, text: "Trying to lose weight? Which has more calories?", size: 92, foods: pair({ food: "muffin", scale: 1.3, label: "Muffin" }, { food: "pizzaSlice", scale: 1.4, label: "Pizza slice" }) },
    setup: GUESS_SETUP,
    reveal: { ...GUESS_REVEAL, text: "The muffin. About 490 calories.", size: 100, winner: 0 },
    app: { ...GUESS_APP, clip: "screens/tiktok-dec/muffin-log.mp4" },
    sources: [
      { item: "Muffin, fruit (FNDDS 52302010, FDC 2707830), 1 medium (130 g, FNDDS portion)", value: "375 kcal per 100 g, so 487.5 cal, shown as about 490", url: `${FDC}/2707830/nutrients` },
      { item: "Pizza chain 14\" pizza, cheese topping, regular crust (FDC 173292), 1 slice (107 g, FDC portion)", value: "266 kcal per 100 g, so 285 cal (not shown on screen)", url: `${FDC}/173292/nutrients` },
    ],
    notes: "Both foods are unbranded, so both values are USDA FoodData Central. The muffin uses FNDDS (the dataset the app's generic Muffin, Fruit comes from) with its 1 medium portion of 130 g: 375 x 1.3 = 487.5. The pizza uses SR Legacy's pizza-chain cheese slice of 107 g: 266 x 1.07 = 284.6. The app frames show MACROS logging its generic Muffin, Fruit (1 medium, 487.5 kcal); Today goes from 1310 to 1797.5. The 3D foods are our own unbranded renders. Recorded on release/1.3 with MACROS_FIXTURE_PRO=1.",
  },
  {
    id: "popeyes-protein-log",
    composition: "TikTokPopeyesProtein",
    dir: "2026-12-16-1830",
    durationSeconds: LENGTH,
    caption: caption(
      "high protein fast food",
      "Look up the order before you get to the window. Blackened Tenders are one of the best protein picks at Popeyes.",
      "#HighProtein #FastFood #Popeyes #WeightLoss #MACROSapp",
      "What's your go-to protein order?",
    ),
    hook: { from: 0, to: 2.95, instant: true, text: "Want fast food and still hit your protein?", size: 100, foods: [{ food: "grilledNuggets", scale: 1.6 }] },
    app: { from: 3.1, to: 9.1, clip: "screens/tiktok-dec/popeyes-log.mp4" },
    answer: { from: 9.3, to: 12.8, text: "Look it up before you order.", size: 120 },
    sources: [
      { item: "Popeyes Tenders, Blackened, 5 pieces (shown in the app frames)", value: "47 g protein (280 cal)", url: "https://plk-use1-prod.sites.rbictg.com/nutrition/PLK_Nutrition.pdf" },
    ],
    notes: "No nutrition number is written on screen or in the caption; the app frames show the Popeyes entry as the app lists it (280 kcal, 47 g protein), which matches Popeyes' November 2026 nutrition PDF. Today goes from 1310 to 1590. The 3D food is our own unbranded render. Recorded on release/1.3 with MACROS_FIXTURE_PRO=1 and the production food search (read-only).",
  },
  {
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
    hook: { from: 0, to: 2.95, instant: true, text: "Want more protein without trying hard?", size: 104, foods: [{ food: "yogurtBowl", scale: 1.7 }] },
    app: { from: 3.1, to: 9.1, clip: "screens/tiktok-dec/greek-log.mp4" },
    answer: { from: 9.3, to: 12.8, text: "Start with one easy swap.", size: 120 },
    sources: [],
    notes: "No nutrition number is written on screen or in the caption. The app frames show MACROS logging its generic Greek Yogurt entry (3/4 cup, 100 kcal, 17 g protein); Today goes from 1310 to 1410. The 3D food is our own unbranded render. Recorded on release/1.3 with MACROS_FIXTURE_PRO=1.",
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
    hook: { ...GUESS_HOOK, text: "Trying to lose weight? Which has more calories?", size: 92, foods: pair({ food: "almonds", scale: 1.5, label: "Almonds" }, { food: "boiledEggs", scale: 1.3, label: "Boiled egg" }) },
    setup: GUESS_SETUP,
    reveal: { ...GUESS_REVEAL, text: "The almonds. About 170 calories.", size: 100, winner: 0 },
    app: { ...GUESS_APP, clip: "screens/tiktok-dec/almonds-log.mp4" },
    sources: [
      { item: "Almonds, salted (FNDDS 42101110, FDC 2707487), 1 oz (28.35 g)", value: "601 kcal per 100 g, so 170 cal", url: `${FDC}/2707487/nutrients` },
      { item: "Egg, whole, hard-boiled (FDC 173424), 1 large (50 g)", value: "155 kcal per 100 g, so 78 cal (not shown on screen)", url: `${FDC}/173424/nutrients` },
    ],
    notes: "Both foods are unbranded, so both values are USDA FoodData Central with FDC's own portions. The almonds use FNDDS (the dataset the app's generic Almonds, Salted entry comes from), 1 oz: 601 x 0.2835 = 170.4. The egg uses SR Legacy, 1 large: 155 x 0.5 = 77.5. The hook shows two eggs on the table for the model's look; the caption and comparison are one egg. The app frames show MACROS logging Almonds, Salted (1 oz, 170.38 kcal). The 3D foods are our own unbranded renders. Recorded on release/1.3 with MACROS_FIXTURE_PRO=1.",
  },
  {
    id: "pizza-night",
    composition: "TikTokPizzaNight",
    dir: "2026-12-19-1700",
    durationSeconds: LENGTH,
    caption: caption(
      "can you eat pizza and lose weight",
      "Log the slice and see what's left for your day. Pizza night can still fit.",
      "#CalorieDeficit #WeightLoss #PizzaNight #HealthyHabits #MACROSapp",
      "How many slices is your usual?",
    ),
    hook: { from: 0, to: 2.95, instant: true, text: "Want pizza night and still lose weight?", size: 104, foods: [{ food: "pizzaSlice", scale: 1.6 }] },
    app: { from: 3.1, to: 9.1, clip: "screens/tiktok-dec/pizza-log.mp4" },
    answer: { from: 9.3, to: 12.8, text: "Log the slice. Keep the night.", size: 116 },
    sources: [],
    notes: "No nutrition number is written on screen or in the caption. The app frames show MACROS logging its generic Pizza entry (1 piece, 376 kcal) on the demo day: Today goes from 1310 to 1686 of a 2200 kcal goal. The 3D pizza is our own unbranded render. Recorded on release/1.3 with MACROS_FIXTURE_PRO=1.",
  },
  {
    id: "spray-label",
    composition: "TikTokSprayLabel",
    dir: "2026-12-20-1830",
    durationSeconds: LENGTH,
    caption: caption(
      "is cooking spray zero calories",
      "The label says zero because one serving is a quarter-second spray. A real pour of oil is not zero. Log the oil you use.",
      "#NutritionLabel #CookingSpray #CalorieCounting #LabelMyths #MACROSapp",
      "Did you know this one?",
    ),
    hook: { ...LABEL_HOOK, text: "Is cooking spray really zero calories?", size: 104, photo: "carousel/off-0064144030941.jpg" },
    setup: { ...LABEL_SETUP, text: "One serving is a quarter-second spray.", size: 100, photo: "carousel/label-0064144030941.jpg" },
    app: { from: LABEL_APP_FROM, to: LABEL_APP_FROM + 6, clip: "screens/tiktok-dec/oil-log.mp4" },
    answer: { from: LABEL_APP_FROM + 6.2, to: 12.8, text: "Oil still counts. Log what you pour.", size: 108 },
    sources: [
      { item: "PAM Original No-Stick Cooking Spray: serving size", value: "1/4 second spray (0.25 g), 0 calories, from the label photo", url: `${OFF}/0064144030941` },
      { item: "Olive oil, 1 tablespoon (14 g), the app's generic entry (FNDDS 82104000)", value: "126 kcal, shown in the app frames only", url: `${FDC}/2710177/nutrients` },
    ],
    notes: `${OFF_NOTE} On screen: "a quarter-second spray" only. Labels may round a serving under 5 calories down to zero, which is why a tiny serving can read 0. The app frames show MACROS logging its generic Olive Oil entry (1 tablespoon, 126 kcal); Today goes from 1310 to 1436. Recorded on release/1.3 with MACROS_FIXTURE_PRO=1.`,
  },
  {
    id: "holiday-streak",
    composition: "TikTokHolidayStreak",
    dir: "2026-12-21-1830",
    durationSeconds: LENGTH,
    caption: caption(
      "how to stay on track during the holidays",
      "You don't need a perfect week. Keep logging, even on the big days, and watch the trend instead of one meal.",
      "#HolidayEating #WeightLoss #HealthyHabits #CalorieDeficit #MACROSapp",
      "What's your plan for the holidays?",
    ),
    hook: { from: 0, to: 2.95, instant: true, text: "Want to stay on track through the holidays?", size: 100, foods: [{ food: "cocoa", scale: 1.6 }] },
    app: { from: 3.1, to: 9.1, clip: "screens/tiktok-dec/insights.mp4" },
    answer: { from: 9.3, to: 12.8, text: "Just keep logging. Watch the trend.", size: 112 },
    sources: [],
    notes: "No nutrition number is written on screen or in the caption. The app frames show MACROS's Insights screen on the demo data (logging streak and trends). The 3D mug is our own unbranded render. Recorded on release/1.3 with MACROS_FIXTURE_PRO=1.",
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
    hook: { ...GUESS_HOOK, text: "Want more protein? Which one has more?", size: 100, foods: pair({ food: "chicken", scale: 1.3, label: "Chicken" }, { food: "grilledNuggets", scale: 1.1, label: "Steak" }) },
    setup: GUESS_SETUP,
    reveal: { ...GUESS_REVEAL, text: "The chicken. 32 g protein.", size: 108, winner: 0 },
    app: { ...GUESS_APP, clip: "screens/tiktok-dec/chipotle-log.mp4" },
    sources: [
      { item: "Chipotle Chicken, 4 oz", value: "32 g protein (180 cal)", url: "https://www.chipotle.com/content/dam/chipotle/menu/nutrition/US-Nutrition-Facts-Paper-Menu-3-2025.pdf" },
      { item: "Chipotle Steak, 4 oz", value: "21 g protein (150 cal), not shown on screen", url: "https://www.chipotle.com/content/dam/chipotle/menu/nutrition/US-Nutrition-Facts-Paper-Menu-3-2025.pdf" },
    ],
    notes: "Values are from Chipotle's US Nutrition Facts PDF. The app frames show MACROS logging Chipotle's Chicken (4 oz, 180 kcal, 32 g protein), matching the PDF; Today goes from 1310 to 1490. The 3D foods are our own unbranded renders. Recorded on release/1.3 with MACROS_FIXTURE_PRO=1 and the production food search (read-only).",
  },
  {
    id: "big-dinner",
    composition: "TikTokBigDinner",
    dir: "2026-12-23-1830",
    durationSeconds: LENGTH,
    caption: caption(
      "how to eat a big holiday dinner and still lose weight",
      "Log the plate, see what's left for your day, and enjoy dinner. One big meal doesn't undo a good week.",
      "#HolidayEating #CalorieDeficit #Christmas #WeightLoss #MACROSapp",
      "What's the one dish you can't skip?",
    ),
    hook: { from: 0, to: 2.95, instant: true, text: "Big holiday dinner and still losing weight?", size: 100, foods: [{ food: "stuffing", scale: 1.6 }] },
    app: { from: 3.1, to: 9.1, clip: "screens/tiktok-dec/stuffing-log.mp4" },
    answer: { from: 9.3, to: 12.8, text: "Check your day. Then enjoy dinner.", size: 112 },
    sources: [],
    notes: "No nutrition number is written on screen or in the caption. The app frames show MACROS logging its generic Bread Stuffing entry (1 cup, 354 kcal) on the demo day: Today goes from 1310 to 1664, still under the 2200 kcal goal. The 3D food is our own unbranded render. Recorded on release/1.3 with MACROS_FIXTURE_PRO=1.",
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
    hook: { ...GUESS_HOOK, text: "Want more protein at dinner? Which has more?", size: 96, foods: pair({ food: "turkey", scale: 0.62, label: "Turkey" }, { food: "stuffing", scale: 1.1, label: "Stuffing" }) },
    setup: GUESS_SETUP,
    reveal: { ...GUESS_REVEAL, text: "The turkey. By a lot.", size: 116, winner: 0 },
    app: { ...GUESS_APP, clip: "screens/tiktok-dec/turkey-log.mp4" },
    sources: [
      { item: "Turkey, light meat, roasted, skin not eaten (FNDDS 24201120), 1 medium slice (60 g)", value: "17.3 g protein, shown in the app frames only", url: `${FDC}/2705795/nutrients` },
      { item: "Bread stuffing (FNDDS 51182010), 1 cup (200 g)", value: "6.3 g protein, not shown", url: `${FDC}/2707962/nutrients` },
    ],
    notes: "No number is written on screen; \"by a lot\" compares one medium slice of turkey (17.3 g protein) with one cup of stuffing (6.28 g), both the app's generic FNDDS entries with their own portions. The app frames show MACROS logging the turkey slice (83.4 kcal, 17.3 g protein). The 3D foods are our own unbranded renders. Recorded on release/1.3 with MACROS_FIXTURE_PRO=1.",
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
      foods: pair({ food: "burger", scale: 1.15, label: "Cheeseburger" }, { food: "fries", scale: 1.25, label: "Fries" }) },
    app: { from: 3.1, to: 10.7, clip: "screens/tiktok-dec/burger-fries-log.mp4" },
    answer: { from: 10.9, to: 12.8, text: "The fries. 320 calories.", size: 120 },
    sources: [
      { item: "McDonald's Cheeseburger", value: "300 cal (shown in the app frames)", url: "https://www.mcdonalds.com/us/en-us/product/cheeseburger.html" },
      { item: "McDonald's World Famous Fries, medium", value: "320 cal", url: "https://www.mcdonalds.com/us/en-us/product/medium-french-fries.html" },
    ],
    notes: [
      "Values are from each product page's Nutrition Summary on mcdonalds.com (US), checked 2026-12-04. The app frames show MACROS (release/1.3 Debug, MACROS_FIXTURE_PRO=1, demo day, production food search read-only) logging the McDonald's Cheeseburger (300 kcal, Today 1310 to 1610) and then Medium World Famous Fries (320 kcal, Today 1610 to 1930); both entries come from McDonald's US nutrition pages. Typing and search waits are cut; nothing is sped up. The 3D foods are our own unbranded renders.",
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
      foods: pair({ food: "popcorn", scale: 1.3, label: "Popcorn" }, { food: "chips", scale: 1.2, label: "Chips" }) },
    app: { from: 3.1, to: 10.7, clip: "screens/tiktok-dec/popcorn-chips-log.mp4" },
    answer: { from: 10.9, to: 12.8, text: "The chips. 160 calories.", size: 120 },
    sources: [
      { item: "SkinnyPop Original Popcorn, 3 cups (28 g)", value: "150 cal (shown in the app frames)", url: "https://www.hersheyland.com/products/skinnypop-original-popcorn-4-4-oz-bag.html" },
      { item: "Lay's Classic Potato Chips, about 15 chips (28 g)", value: "160 cal", url: "https://www.lays.com/products/lays-classic-potato-chips" },
    ],
    notes: [
      "Values are from each brand's own Nutrition Facts panel (SkinnyPop on hersheyland.com, Lay's SmartLabel on lays.com), checked 2026-12-04. Both servings weigh 28 g. The app frames show MACROS (release/1.3 Debug, MACROS_FIXTURE_PRO=1, demo day, production food search read-only) logging SkinnyPop Popcorn (150 kcal, Today 1310 to 1460) and then Lay's Classic Potato Chips (160 kcal, Today 1460 to 1620). The app's SkinnyPop entry is USDA Branded Foods data that still lists the older 3.75 cup serving; the current bag says 3 cups for the same 28 g and the same 150 calories. Typing and search waits are cut; nothing is sped up. The 3D foods are our own unbranded renders.",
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
];
