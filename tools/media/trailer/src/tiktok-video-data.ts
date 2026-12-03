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
];
