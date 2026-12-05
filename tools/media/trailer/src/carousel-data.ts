import type { CarouselFood } from "./carousel-foods";
import type { Accent } from "./carousel-slide";
import { DEC11_CAROUSELS } from "./carousel-data-dec11";

/** A real app frame for the last slide: `clip` is a recording under public/, `at` the second to grab. */
export type AppFrame = { clip: string; at: number };

export type CarouselSlideData =
  /** Without `foods` the hook is text alone, centred in the safe area. */
  | { kind: "hook"; text: string; size?: number; sub?: string; foods?: readonly CarouselFood[] }
  /** One pick or fact: a title, one food (3D) or a product photo, and at most one number in `stat`. */
  | { kind: "item"; kicker?: string; title: string; titleSize?: number; food?: CarouselFood; photo?: string; stat: string; statSize?: number; accent: Accent; note?: string }
  /** `scale` on a side is in model units, so the two foods keep their true size relation. */
  | { kind: "pair"; title: string; titleSize?: number; left: PairSide; right: PairSide; stat: string; statSize?: number; accent: Accent; note?: string }
  /** A real app screenshot in the bezel, with an optional question for the comments under it. */
  | { kind: "app"; text: string; screenshot: string; question?: string; credit?: string };

type PairSide = { food: CarouselFood; label: string; scale: number };

/** One source line per number shown or written: what it is and the official page or label it came from. */
export type Source = { item: string; value: string; url: string };

export type Carousel = {
  id: string;
  /** Folder under tiktok/, `<date>-<slot>`. */
  dir: string;
  slides: readonly CarouselSlideData[];
  caption: string;
  sources: readonly Source[];
  /** Real app frames the slides use, by screenshot file name. */
  frames: Readonly<Record<string, AppFrame>>;
  /** Open Food Facts product photos (CC BY-SA) by file name, downloaded on render. */
  photos?: Readonly<Record<string, string>>;
  notes?: string;
};

const CFA = "https://www.chick-fil-a.com/menu";

const FDC = "https://fdc.nal.usda.gov/food-details";

const MCD = "https://www.mcdonalds.com/us/en-us/product";

const TB = "https://www.tacobell.com/nutrition/info";

const OFF = "https://world.openfoodfacts.org/product";

const DEC3_CAROUSELS: readonly Carousel[] = [
  {
    id: "chick-fil-a-protein",
    dir: "2026-12-03-1200",
    slides: [
      { kind: "hook", text: "What should you order at Chick-fil-A?", sub: "High-protein picks that still feel like a treat", foods: ["grilledNuggets", "chickenSandwich", "wrap"] },
      { kind: "item", kicker: "Chick-fil-A", title: "Grilled Nuggets", food: "grilledNuggets", stat: "38 g protein", accent: "protein", note: "Get the big size. The most protein for the fewest calories here." },
      { kind: "item", kicker: "Chick-fil-A", title: "Egg White Grill", food: "chickenSandwich", stat: "27 g protein", accent: "protein", note: "Grilled chicken and egg whites. A breakfast that counts." },
      { kind: "item", kicker: "Chick-fil-A", title: "Grilled Chicken Sandwich", food: "chickenSandwich", stat: "28 g protein", accent: "protein", note: "Still a chicken sandwich. Just grilled, not fried." },
      { kind: "item", kicker: "Chick-fil-A", title: "Cool Wrap", food: "wrap", stat: "43 g protein", accent: "protein", note: "The most protein of these four." },
      { kind: "item", kicker: "One thing to watch", title: "The sauce", food: "sauceCup", stat: "140 calories", accent: "carbs", note: "That's one cup of Chick-fil-A Sauce. Count it too." },
      { kind: "app", text: "Log it before you order", screenshot: "cfa-search.png", question: "What's your go-to Chick-fil-A order?" },
    ],
    caption: [
      "Chick-fil-A high protein order ideas",
      "Grilled Nuggets (12 count), Egg White Grill, Grilled Chicken Sandwich and the Cool Wrap. The sauce adds up fast, so count it too. Numbers are from Chick-fil-A's own nutrition pages.",
      "#ChickFilA #HighProtein #WeightLoss #FastFood #MACROSapp",
      "What's your go-to order?",
    ].join("\n"),
    sources: [
      { item: "Grilled Nuggets, 12 count", value: "38 g protein (200 cal)", url: `${CFA}/catering-entrees/12-ct-grilled-nuggets` },
      { item: "Egg White Grill", value: "27 g protein (300 cal)", url: `${CFA}/breakfast/egg-white-grill` },
      { item: "Grilled Chicken Sandwich", value: "28 g protein (390 cal)", url: `${CFA}/entrees/grilled-chicken-sandwich` },
      { item: "Chick-fil-A Cool Wrap", value: "43 g protein (660 cal)", url: `${CFA}/entrees/chick-fil-a-cool-wrap` },
      { item: "Chick-fil-A Sauce, 1 container", value: "140 cal", url: `${CFA}/sauces/chick-fil-a-sauce` },
    ],
    frames: { "cfa-search.png": { clip: "screens/feature-videos/restaurant-menus.mp4", at: 4.0 } },
    notes: "\"Most protein for the fewest calories here\" compares the four picks on this post: 12-count Grilled Nuggets 200 cal / 38 g, Egg White Grill 300 / 27, Grilled Chicken Sandwich 390 / 28, Cool Wrap 660 / 43. Food visuals are our own unbranded 3D renders; no brand photos. The last slide is a real frame of the MACROS food search for \"chick fil a sandwich\" (restaurant-menus take, 4.0 s).",
  },
  {
    id: "same-calories",
    dir: "2026-12-04-1200",
    slides: [
      { kind: "hook", text: "Same calories. Which would you pick?", foods: ["rice", "strawberries", "peanutButter"] },
      { kind: "pair", title: "Which would you pick?", left: { food: "strawberries", label: "Strawberries", scale: 1.5 }, right: { food: "peanutButter", label: "Peanut butter", scale: 0.75 }, stat: "200 calories each", accent: "carbs", note: "One fills a bowl. One fills a spoon." },
      { kind: "pair", title: "Which would you pick?", left: { food: "broccoli", label: "Broccoli", scale: 2.4 }, right: { food: "rice", label: "White rice", scale: 1.3 }, stat: "200 calories each", accent: "carbs", note: "Way more food on one side." },
      { kind: "pair", title: "Which would you pick?", left: { food: "chicken", label: "Chicken breast", scale: 1.3 }, right: { food: "croissant", label: "Croissant", scale: 1.2 }, stat: "200 calories each", accent: "protein", note: "The chicken has way more protein." },
      { kind: "pair", title: "Which would you pick?", left: { food: "egg", label: "Fried eggs", scale: 1.6 }, right: { food: "avocado", label: "Avocado", scale: 1.6 }, stat: "200 calories each", accent: "protein", note: "The eggs bring more protein." },
      { kind: "app", text: "Fill up for the same calories", screenshot: "same-cal-log.png", question: "Which side do you usually pick?" },
    ],
    caption: [
      "same calories different foods",
      "Each pair is the same 200 calories. Picking the side that fills you up or brings more protein makes a calorie deficit easier to stick with.",
      "#CalorieDeficit #WeightLoss #VolumeEating #HighProtein #MACROSapp",
      "Which side do you usually pick?",
    ].join("\n"),
    sources: [
      { item: "Strawberries, raw (FDC 167762)", value: "32 kcal per 100 g, so 200 cal is about 625 g", url: `${FDC}/167762/nutrients` },
      { item: "Peanut butter, smooth (FDC 172470)", value: "598 kcal per 100 g, so 200 cal is about 33 g (about 2 tbsp)", url: `${FDC}/172470/nutrients` },
      { item: "Broccoli, cooked (FDC 169967)", value: "35 kcal per 100 g, so 200 cal is about 571 g", url: `${FDC}/169967/nutrients` },
      { item: "White rice, cooked (FDC 168878)", value: "130 kcal per 100 g, so 200 cal is about 154 g (about 1 cup)", url: `${FDC}/168878/nutrients` },
      { item: "Chicken breast, roasted (FDC 171477)", value: "165 kcal, 31 g protein per 100 g, so 200 cal is about 121 g with 38 g protein", url: `${FDC}/171477/nutrients` },
      { item: "Croissant, butter (FDC 174987)", value: "406 kcal, 8.2 g protein per 100 g, so 200 cal is about 49 g with 4 g protein", url: `${FDC}/174987/nutrients` },
      { item: "Egg, whole, fried (FDC 173423)", value: "196 kcal, 13.6 g protein per 100 g, so 200 cal is about 102 g (about 2 eggs) with 14 g protein", url: `${FDC}/173423/nutrients` },
      { item: "Avocado, raw (FDC 171705)", value: "160 kcal, 2 g protein per 100 g, so 200 cal is about 125 g with 2.5 g protein", url: `${FDC}/171705/nutrients` },
    ],
    frames: { "same-cal-log.png": { clip: "screens/feature-videos/recent-foods.mp4", at: 5.0 } },
    notes: "Plain, unbranded foods, so every value is from USDA FoodData Central (SR Legacy, per 100 g, fetched 2026-12-02 from the FDC API). Each pair is computed as 200 kcal / (kcal per 100 g) x 100. The 3D foods are our own unbranded renders, sized roughly by volume. The last slide is a real frame of the MACROS Today screen after logging (recent-foods take, 5.0 s).",
  },  {
    id: "mcdonalds-breakfast",
    dir: "2026-12-05-1200",
    slides: [
      { kind: "hook", text: "The lazy way to eat high protein at McDonald's", size: 140 },
      { kind: "item", kicker: "The problem", title: "Big Breakfast with Hotcakes", food: "breakfastPlatter", stat: "1,340 calories", statSize: 124, accent: "carbs", note: "One breakfast." },
      { kind: "app", text: "Log it before you order", screenshot: "mcmuffin-log.png" },
      { kind: "item", title: "Steak, Egg & Cheese McMuffin", food: "breakfastSandwich", stat: "28 g protein", accent: "protein", note: "Most protein." },
      { kind: "item", title: "Sausage McMuffin with Egg", food: "sausageSandwich", stat: "20 g protein", accent: "protein", note: "Close second." },
      { kind: "item", title: "Egg McMuffin", food: "breakfastSandwich", stat: "310 calories", accent: "carbs", note: "Fewest calories." },
      { kind: "hook", text: "Steak for protein. Egg McMuffin for fewer calories.", size: 100, foods: ["breakfastSandwich", "sausageSandwich", "breakfastSandwich"] },
    ],
    caption: [
      "McDonald's high protein breakfast",
      "Steak, Egg & Cheese McMuffin, Sausage McMuffin with Egg or an Egg McMuffin. Numbers are from McDonald's own nutrition pages.",
      "#McDonalds #HighProtein #HighProteinBreakfast #WeightLoss #MACROSapp",
      "Which one are you ordering?",
    ].join("\n"),
    sources: [
      { item: "Steak, Egg & Cheese McMuffin", value: "28 g protein (450 cal)", url: `${MCD}/steak-egg-cheese-mcmuffin.html` },
      { item: "Egg McMuffin", value: "17 g protein (310 cal)", url: `${MCD}/egg-mcmuffin.html` },
      { item: "Sausage McMuffin with Egg", value: "20 g protein (480 cal)", url: `${MCD}/sausage-mcmuffin-with-egg.html` },
      { item: "Sausage McMuffin (for the comparison)", value: "14 g protein (400 cal)", url: `${MCD}/sausage-mcmuffin.html` },
      { item: "Big Breakfast with Hotcakes", value: "1,340 cal", url: `${MCD}/big-breakfast-with-hotcakes.html` },
    ],
    frames: { "mcmuffin-log.png": { clip: "screens/tiktok-dec/mcmuffin-log.mp4", at: 3.5 } },
    notes: [
      "Values are from each product page's Nutrition Summary on mcdonalds.com (US), fetched 2026-12-02 and re-checked 2026-12-04. \"Most protein\", \"close second\" and \"fewest calories\" compare the three picks: 28 g / 450 cal, 20 g / 480 cal and 17 g / 310 cal. The 3D foods are our own unbranded renders; the Big Breakfast slide shows a generic breakfast platter.",
      "Slide 3 is a real frame of MACROS (release/1.3 Debug, MACROS_FIXTURE_PRO=1, demo day): after searching \"egg mcmuffin\" and logging McDonald's Egg McMuffin (310 kcal, from McDonald's US nutrition page), Today reads 1620 of 2200 kcal with the McMuffin at the top of the list.",
      "",
      "## Hook candidates (hooks.md)",
      "",
      "1. H11: The lazy way to eat high protein at McDonald's (chosen: \"lazy\" beat \"easiest\" in the study, 9 words, speaks to the viewer's wish)",
      "2. H1: Order with me at McDonald's for 28g of protein",
      "3. H1: Order with me at McDonald's on a deficit",
      "4. H3: McDonald's breakfast redo: more protein, fewer calories",
      "5. H16: Which McDonald's breakfast has the most protein?",
      "6. H5: If McDonald's is your breakfast, order this",
      "7. H6: I don't care how busy you are, get the protein",
      "8. H15: You're skipping protein if you order the platter",
      "9. H2: So I wanted protein and got told to skip McDonald's?",
      "10. H8: It's 1,340 calories. This one is 310 at McDonald's",
    ].join("\n"),
  },
  {
    id: "walmart-protein-snacks",
    dir: "2026-12-06-0900",
    slides: [
      { kind: "hook", text: "High-protein snacks to grab at Walmart", sub: "Easy picks for your next run", foods: ["proteinBar", "egg", "chicken"] },
      { kind: "item", kicker: "Walmart find", title: "Oikos Pro Plain", photo: "off-0036632042590.jpg", stat: "25 g protein", accent: "protein", note: "per 3/4 cup. The most protein here." },
      { kind: "item", kicker: "Walmart find", title: "Quest Nacho Cheese Protein Chips", photo: "off-0888849006632.jpg", stat: "18 g protein", accent: "protein", note: "per bag. For when you want chips." },
      { kind: "item", kicker: "Walmart find", title: "Great Value Greek Plain Yogurt", photo: "off-0078742016856.jpg", stat: "17 g protein", accent: "protein", note: "per 3/4 cup. Store brand, still solid." },
      { kind: "item", kicker: "Walmart find", title: "Great Value String Cheese", photo: "off-0078742158792.jpg", stat: "7 g protein", accent: "protein", note: "per stick. Easy to keep in your bag." },
      { kind: "app", text: "Scan it, log it, done", screenshot: "scan-card.png", question: "What's your favorite Walmart snack?", credit: "Photos: Open Food Facts contributors, CC BY-SA" },
    ],
    caption: [
      "high protein snacks at Walmart",
      "Oikos Pro, Quest protein chips, Great Value Greek yogurt and string cheese. Numbers are from each package's Nutrition Facts label. Check yours, sizes and flavors can differ.",
      "#Walmart #WalmartFinds #HighProteinSnacks #HighProtein #MACROSapp",
      "What's your favorite Walmart snack?",
    ].join("\n"),
    sources: [
      { item: "Oikos Pro Plain, 3/4 cup (170 g)", value: "25 g protein (160 cal), from the label photo", url: `${OFF}/0036632042590` },
      { item: "Quest Tortilla Style Protein Chips, Nacho Cheese, 1 bag (32 g)", value: "18 g protein (150 cal), from the label photo", url: `${OFF}/0888849006632` },
      { item: "Great Value Greek Plain nonfat yogurt, 3/4 cup (170 g)", value: "17 g protein (100 cal), from the label photo", url: `${OFF}/0078742016856` },
      { item: "Great Value Low-Moisture Part-Skim Mozzarella String Cheese, 1 stick (28 g)", value: "7 g protein (80 cal), from the label photo", url: `${OFF}/0078742158792` },
    ],
    photos: {
      "off-0036632042590.jpg": "https://images.openfoodfacts.org/images/products/003/663/204/2590/front_en.164.full.jpg",
      "off-0888849006632.jpg": "https://images.openfoodfacts.org/images/products/088/884/900/6632/front_en.530.full.jpg",
      "off-0078742016856.jpg": "https://images.openfoodfacts.org/images/products/007/874/201/6856/front_en.312.full.jpg",
      "off-0078742158792.jpg": "https://images.openfoodfacts.org/images/products/007/874/215/8792/front_en.4.full.jpg",
    },
    frames: { "scan-card.png": { clip: "screens/scan/owner-bar-scan.mp4", at: 2.4 } },
    notes: "Product photos: Open Food Facts contributors, CC BY-SA 4.0 (https://creativecommons.org/licenses/by-sa/4.0/). Each product page links its photos and the Nutrition Facts label photo; the numbers were read off the label photo, not the database fields. All four are sold at Walmart (Great Value is Walmart's store brand). The hook slide's 3D foods are our own unbranded renders. The last slide is a real frame of the owner's MACROS barcode scan.",
  },
  {
    id: "taco-bell-protein",
    dir: "2026-12-07-1200",
    slides: [
      { kind: "hook", text: "What should you order at Taco Bell?", sub: "High-protein picks that still hit the craving", foods: ["taco", "wrap", "rice"] },
      { kind: "item", kicker: "Taco Bell", title: "Cantina Chicken Rolled Quesadilla", food: "wrap", stat: "33 g protein", accent: "protein", note: "The most protein of these four." },
      { kind: "item", kicker: "Taco Bell", title: "Chicken Quesadilla", food: "wrap", stat: "26 g protein", accent: "protein", note: "An old favorite that holds up." },
      { kind: "item", kicker: "Taco Bell", title: "Cantina Chicken Bowl", food: "rice", stat: "26 g protein", accent: "protein", note: "Rice, beans and chicken in one bowl." },
      { kind: "item", kicker: "Taco Bell", title: "Chicken Soft Taco", food: "taco", stat: "12 g protein", accent: "protein", note: "The fewest calories here. Get two." },
      { kind: "app", text: "Know your order before you go", screenshot: "today-after.png", question: "What's your Taco Bell order?" },
    ],
    caption: [
      "Taco Bell high protein order",
      "Cantina Chicken Rolled Quesadilla, Chicken Quesadilla, Cantina Chicken Bowl and the Chicken Soft Taco. Numbers are from Taco Bell's nutrition info page.",
      "#TacoBell #HighProtein #FastFood #WeightLoss #MACROSapp",
      "What's your Taco Bell order?",
    ].join("\n"),
    sources: [
      { item: "Cantina Chicken Rolled Quesadilla", value: "33 g protein (570 cal)", url: TB },
      { item: "Quesadilla - Chicken", value: "26 g protein (490 cal)", url: TB },
      { item: "Cantina Chicken Bowl", value: "26 g protein (580 cal)", url: TB },
      { item: "Soft Taco - Chicken", value: "12 g protein (160 cal)", url: TB },
    ],
    frames: { "today-after.png": { clip: "screens/feature-videos/big-mac.mp4", at: 5.5 } },
    notes: "All values are from Taco Bell's official nutrition table at tacobell.com/nutrition/info (US), fetched 2026-12-02. \"Fewest calories here\" compares the four picks: 570, 490, 580 and 160. The 3D foods are our own unbranded renders; The last slide is a real frame of the MACROS Today screen after logging (big-mac take, 5.5 s).",
  },
  {
    id: "hidden-calories",
    dir: "2026-12-08-1200",
    slides: [
      { kind: "hook", text: "Foods that cost more calories than you think", size: 112, foods: ["avocado", "peanutButter", "croissant"] },
      { kind: "item", kicker: "One whole avocado", title: "Avocado", food: "avocado", stat: "320 calories", accent: "fat", note: "Still a great food. Just count the whole thing." },
      { kind: "item", kicker: "Two tablespoons", title: "Peanut butter", food: "peanutButter", stat: "190 calories", accent: "fat", note: "A real two tablespoons, not a heaping spoon." },
      { kind: "item", kicker: "One cup of the dip", title: "Chick-fil-A Sauce", food: "sauceCup", stat: "140 calories", accent: "carbs", note: "Two cups add up fast." },
      { kind: "item", kicker: "Starbucks", title: "Butter Croissant", food: "croissant", stat: "250 calories", accent: "carbs", note: "Small, light, and not so light." },
      { kind: "item", kicker: "Panda Express", title: "Fried Rice side", food: "rice", stat: "610 calories", accent: "carbs", note: "More than any Panda entree." },
      { kind: "app", text: "Log the real amount", screenshot: "search-results.png", question: "Which one surprised you?" },
    ],
    caption: [
      "foods with more calories than you think",
      "Avocado, peanut butter, Chick-fil-A Sauce, a Starbucks butter croissant and Panda Express fried rice. None of them are bad. They just count more than they look.",
      "#CalorieDeficit #WeightLoss #CalorieCounting #NutritionTips #MACROSapp",
      "Which one surprised you?",
    ].join("\n"),
    sources: [
      { item: "Avocado, raw, one whole (201 g), FDC 171705", value: "160 kcal per 100 g, so about 320 cal", url: `${FDC}/171705/nutrients` },
      { item: "Peanut butter, smooth, 2 tbsp (32 g), FDC 172470", value: "598 kcal per 100 g, so about 190 cal", url: `${FDC}/172470/nutrients` },
      { item: "Chick-fil-A Sauce, 1 container", value: "140 cal", url: `${CFA}/sauces/chick-fil-a-sauce` },
      { item: "Starbucks Butter Croissant", value: "250 cal", url: "https://www.starbucks.com/menu/product/1033/single/nutrition" },
      { item: "Panda Express Fried Rice, 12 oz side", value: "610 cal", url: "https://www.pandaexpress.com/nutritioninformation" },
    ],
    frames: { "search-results.png": { clip: "screens/feature-videos/big-mac.mp4", at: 2.6 } },
    notes: "USDA values are FoodData Central SR Legacy per 100 g, scaled by FDC's own portion weights (one avocado 201 g, 2 tbsp peanut butter 32 g): 321.6 and 191.4 kcal, rounded to 320 and 190. \"More than any Panda entree\": the same page lists every entree between 180 cal (Mushroom Chicken) and 560 cal (The Original Orange Chicken). Chain values fetched 2026-12-02. The 3D foods are our own unbranded renders. The last slide is a real frame of the MACROS food search (big-mac take, 2.6 s).",
  },
  {
    id: "airport-picks",
    dir: "2026-12-09-1200",
    slides: [
      { kind: "hook", text: "Flying for the holidays? Eat this at the airport", size: 108, foods: ["grilledNuggets", "eggBites", "chicken"] },
      { kind: "item", kicker: "Chick-fil-A", title: "Grilled Nuggets", food: "grilledNuggets", stat: "38 g protein", accent: "protein", note: "Get the 12 count. Light and filling." },
      { kind: "item", kicker: "Panda Express", title: "Grilled Teriyaki Chicken", food: "chicken", stat: "38 g protein", accent: "protein", note: "Pair it with Super Greens, not fried rice." },
      { kind: "item", kicker: "McDonald's", title: "Egg McMuffin", food: "breakfastSandwich", stat: "17 g protein", accent: "protein", note: "The early-flight classic." },
      { kind: "item", kicker: "Starbucks", title: "Egg White & Roasted Red Pepper Egg Bites", titleSize: 80, food: "eggBites", stat: "12 g protein", accent: "protein", note: "The lightest pick here." },
      { kind: "app", text: "Log it at the gate. Works offline.", screenshot: "cfa-log.png", question: "Which airport food do you always get?" },
    ],
    caption: [
      "healthy airport food options",
      "Chick-fil-A Grilled Nuggets, Panda Express Grilled Teriyaki Chicken, an Egg McMuffin or Starbucks egg bites. Numbers are from each chain's own nutrition pages.",
      "#TravelTips #HolidayTravel #HighProtein #HealthyEating #MACROSapp",
      "Which airport food do you always get?",
    ].join("\n"),
    sources: [
      { item: "Chick-fil-A Grilled Nuggets, 12 count", value: "38 g protein (200 cal)", url: `${CFA}/catering-entrees/12-ct-grilled-nuggets` },
      { item: "Panda Express Grilled Teriyaki Chicken (6.1 oz)", value: "38 g protein (280 cal)", url: "https://www.pandaexpress.com/nutritioninformation" },
      { item: "Panda Express Super Greens (for the pairing)", value: "180 cal", url: "https://www.pandaexpress.com/nutritioninformation" },
      { item: "McDonald's Egg McMuffin", value: "17 g protein (310 cal)", url: `${MCD}/egg-mcmuffin.html` },
      { item: "Starbucks Egg White & Roasted Red Pepper Egg Bites", value: "12 g protein (170 cal)", url: "https://www.starbucks.com/menu/product/2122117/single/nutrition" },
    ],
    frames: { "cfa-log.png": { clip: "screens/feature-videos/restaurant-menus.mp4", at: 5.5 } },
    notes: "\"The lightest pick here\" compares the four picks: 200, 280, 310 and 170 cal. Values fetched 2026-12-02. \"Works offline\" refers to logging in MACROS (on-device log); restaurant search needs a connection. The 3D foods are our own unbranded renders. The last slide is a real frame of MACROS logging a Chick-fil-A item (restaurant-menus take, 5.5 s).",
  },
  {
    id: "holiday-snack-servings",
    dir: "2026-12-10-1200",
    slides: [
      { kind: "hook", text: "What one serving of holiday snacks looks like", size: 104, foods: ["croissant", "eggnog", "eggBites"] },
      { kind: "item", kicker: "One serving is 7 pieces", title: "Hershey's Kisses", photo: "off-0034000122967.jpg", stat: "160 calories", accent: "carbs", note: "Count them out once. You'll be surprised." },
      { kind: "item", kicker: "One serving is 3 balls", title: "Lindor Milk Chocolate Truffles", photo: "off-0037466015842.jpg", stat: "220 calories", accent: "carbs", note: "Rich, so three goes a long way." },
      { kind: "item", kicker: "One serving is 1 tree", title: "Reese's Peanut Butter Trees", photo: "off-0034000473038.jpg", stat: "170 calories", accent: "carbs", note: "Easy to have two. Log both." },
      { kind: "item", kicker: "One serving is 1 cup", title: "Eggnog", food: "eggnog", stat: "220 calories", accent: "fat", note: "A small mug, not the whole carton." },
      { kind: "app", text: "Enjoy it. Log it. Keep going.", screenshot: "recent-search.png", question: "Which holiday treat is your weakness?", credit: "Photos: Open Food Facts contributors, CC BY-SA" },
    ],
    caption: [
      "holiday snacks serving size",
      "Hershey's Kisses, Lindor truffles, Reese's Trees and eggnog. You don't have to skip them. Just know what one serving looks like. Numbers are from the package labels and USDA.",
      "#HolidaySnacks #HolidayWeightLoss #CalorieDeficit #ServingSize #MACROSapp",
      "Which holiday treat is your weakness?",
    ].join("\n"),
    sources: [
      { item: "Hershey's Kisses Milk Chocolate, 7 pieces (32 g)", value: "160 cal, from the label photo", url: `${OFF}/0034000122967` },
      { item: "Lindt Lindor Milk Chocolate Truffles, 3 balls (36 g)", value: "220 cal, from the label photo", url: `${OFF}/0037466015842` },
      { item: "Reese's Peanut Butter Trees, 1 piece (34 g)", value: "170 cal, from the label photo", url: `${OFF}/0034000473038` },
      { item: "Eggnog, 1 cup (254 g), FDC 171258", value: "88 kcal per 100 g, so about 220 cal", url: `${FDC}/171258/nutrients` },
    ],
    photos: {
      "off-0034000122967.jpg": "https://images.openfoodfacts.org/images/products/003/400/012/2967/front_en.26.full.jpg",
      "off-0037466015842.jpg": "https://images.openfoodfacts.org/images/products/003/746/601/5842/front_en.5.full.jpg",
      "off-0034000473038.jpg": "https://images.openfoodfacts.org/images/products/003/400/047/3038/front_en.21.full.jpg",
    },
    frames: { "recent-search.png": { clip: "screens/feature-videos/recent-foods.mp4", at: 2.5 } },
    notes: "Product photos: Open Food Facts contributors, CC BY-SA 4.0 (https://creativecommons.org/licenses/by-sa/4.0/). Numbers were read off each product's Nutrition Facts label photo on Open Food Facts. Eggnog is unbranded, so it uses USDA FoodData Central SR Legacy with FDC's cup weight (254 g): 223.5 kcal, rounded to 220. The 3D foods are our own unbranded renders. The last slide is a real frame of MACROS's Add Food screen with recent foods (recent-foods take, 2.5 s).",
  },
];

export const CAROUSELS: readonly Carousel[] = [...DEC3_CAROUSELS, ...DEC11_CAROUSELS];
