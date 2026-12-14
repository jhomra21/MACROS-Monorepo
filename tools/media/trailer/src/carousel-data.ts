import type { CarouselFood } from "./carousel-foods";
import type { Accent } from "./carousel-slide";
import { DEC11_CAROUSELS } from "./carousel-data-dec11";
import { DEC25_CAROUSELS } from "./carousel-data-dec25";
import { DEC26_CAROUSELS } from "./carousel-data-dec26";
import { DEC27_CAROUSELS } from "./carousel-data-dec27";
import { F8_CAROUSELS, type Meal } from "./carousel-data-f8";
import type { Brand, BrandMark } from "./brand-logos";
import type { CardFace, ImageFile } from "./product-images";
import { APP_STILL, OFF_CREDIT, OFF_LABEL_CREDIT, hookCandidates } from "./carousel-notes";

/** A real app frame for the app slide: `clip` is a recording under public/, `at` the second to grab. */
export type AppFrame = { clip: string; at: number };

export type CarouselSlideData =
  /** Without `foods` (3D) or `images` (product photos) the hook is text alone, centred in the safe area. `brand` puts the logo of a brand the text names in the line. */
  | { kind: "hook"; text: string; size?: number; sub?: string; foods?: readonly CarouselFood[]; images?: readonly CardFace[]; brand?: BrandMark }
  /** One pick or fact: a title, a product photo (or a 3D food on older posts), and at most one number in `stat`. `brand` puts the item's brand logo by the title. */
  | { kind: "item"; kicker?: string; title: string; titleSize?: number; food?: CarouselFood; photo?: CardFace; stat: string; statSize?: number; accent: Accent; note?: string; brand?: BrandMark }
  /** Both sides are product photos, or both 3D foods (older posts). */
  | { kind: "pair"; title: string; titleSize?: number; left: PairSide; right: PairSide; stat: string; statSize?: number; accent: Accent; note?: string }
  /** A real app screenshot in the bezel, with an optional question for the comments under it. */
  | { kind: "app"; text: string; screenshot: string; question?: string; credit?: string }
  /** One F8 recipe card on white: name, macros, the dish and a row of its ingredients with grams (formats.md F8). */
  | { kind: "meal"; meal: Meal }
  /** The MACROS end card (rings mark, name, call to action), the same card the videos end on. */
  | { kind: "end"; cta: string };

/** A 3D side's `scale` is in model units, so the two foods keep their true size relation; a photo side's `scale` (default 1) sizes its card. `brand` puts its logo after the label. */
export type PairSide = ({ food: CarouselFood; label: string; scale: number } | { image: ImageFile; label: string; scale?: number }) & { brand?: Brand; total?: string };

/** One source line per number shown or written: what it is and the official page or label it came from. */
export type Source = { item: string; value: string; url: string };

export type Carousel = {
  id: string;
  /** Folder under tiktok/, `<date>-<slot>`. */
  dir: string;
  slides: readonly CarouselSlideData[];
  caption: string;
  sources: readonly Source[];
  /** App frames cut from a recording on render, by screenshot file name. Stills already under public/carousel/ need no entry. */
  frames?: Readonly<Record<string, AppFrame>>;
  notes?: string;
};

const CFA = "https://www.chick-fil-a.com/menu";

const FDC = "https://fdc.nal.usda.gov/food-details";

const MCD = "https://www.mcdonalds.com/us/en-us/product";

const TB = "https://www.tacobell.com/nutrition/info";

const OFF = "https://world.openfoodfacts.org/product";

const TACO_BELL = { brand: "tacoBell" } as const;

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
      { kind: "hook", text: "The lazy way to hit your protein at Walmart", size: 132 },
      { kind: "hook", text: "You want a snack. You also want protein.", size: 100, images: [{ image: "wm-potato-chips.jpg" }, { image: "wm-chocolate-chip-cookie.jpg" }, { image: "wm-glazed-donut.jpg" }] },
      { kind: "app", text: "Scan the label. Log it.", screenshot: "oikos-scan.png", credit: OFF_LABEL_CREDIT },
      { kind: "item", title: "Oikos Pro Plain", photo: { image: "off-0036632042590.jpg" }, stat: "25 g protein", accent: "protein", note: "One serving. Most protein here." },
      { kind: "item", title: "Quest Nacho Cheese Protein Chips", photo: { image: "off-0888849006632.jpg" }, stat: "18 g protein", accent: "protein", note: "For when you want chips." },
      { kind: "item", title: "Great Value Greek Plain Yogurt", photo: { image: "off-0078742016856.jpg" }, stat: "17 g protein", accent: "protein", note: "Store brand. Still solid." },
      { kind: "item", title: "Great Value String Cheese", photo: { image: "off-0078742158792.jpg" }, stat: "7 g protein", accent: "protein", note: "Easy to keep in your bag." },
      { kind: "hook", text: "Yogurt for the most protein. Quest chips for the crunch.", size: 96, images: [{ image: "off-0036632042590.jpg" }, { image: "off-0888849006632.jpg" }, { image: "off-0078742158792.jpg" }] },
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
    notes: [
      "Product photos: Open Food Facts contributors, CC BY-SA 4.0 (https://creativecommons.org/licenses/by-sa/4.0/). Each product page links its photos and the Nutrition Facts label photo; the numbers were read off the label photo, not the database fields. All four are sold at Walmart (Great Value is Walmart's store brand). \"Most protein here\" compares the four picks per listed serving: 25, 18, 17 and 7 g. The problem slide shows plain chips, a cookie and a donut (Wikimedia Commons photos); the recap shows Oikos Pro, the Quest chips and the string cheese again. Every image, its owner and licence are under Images.",
      APP_STILL("Oikos Pro Plain's Nutrition Facts label photo (Open Food Facts, nutrition_en.166) scanned, then named \"Oikos Pro Plain\": the card reads 160 kcal, P 25, 3/4 cup (170 g)"),
      hookCandidates([
        "H11: The lazy way to hit your protein at Walmart (chosen: \"lazy\" beat \"easiest\" in the study, 9 words, the viewer's wish)",
        "H1: Shop with me at Walmart for 25g of protein",
        "H4: Build my high-protein snack run at Walmart",
        "H16: Which Walmart snack has the most protein?",
        "H3: Walmart snack redo: same craving, more protein",
        "H5: If the snack aisle wins every time, grab these",
        "H6: I don't care how busy you are, grab these",
        "H15: You're skipping protein if you only grab chips",
        "H2: So I wanted protein and got told to skip snacks?",
        "H14: Regular chips or 18g of protein chips?",
      ]),
    ].join("\n"),
  },
  {
    id: "taco-bell-protein",
    dir: "2026-12-07-1200",
    slides: [
      { kind: "hook", text: "Order with me at Taco Bell for 33g of protein", size: 128, brand: TACO_BELL },
      { kind: "hook", text: "Taco Bell on a deficit feels impossible.", size: 108, brand: TACO_BELL, images: [{ image: "tb-nachos-bellgrande.jpg" }, { image: "tb-crunchwrap-supreme.jpg" }, { image: "tb-chalupa-supreme.jpg" }] },
      { kind: "app", text: "Look it up before you order", screenshot: "tacobell-search.png" },
      { kind: "item", title: "Cantina Chicken Rolled Quesadilla", brand: TACO_BELL, photo: { image: "tb-cantina-chicken-rolled-quesadilla.jpg" }, stat: "33 g protein", accent: "protein", note: "Most protein." },
      { kind: "item", title: "Chicken Quesadilla", brand: TACO_BELL, photo: { image: "tb-chicken-quesadilla.jpg" }, stat: "26 g protein", accent: "protein", note: "An old favorite that holds up." },
      { kind: "item", title: "Cantina Chicken Bowl", brand: TACO_BELL, photo: { image: "tb-cantina-chicken-bowl.jpg" }, stat: "26 g protein", accent: "protein", note: "Rice, beans and chicken." },
      { kind: "item", title: "Chicken Soft Taco", brand: TACO_BELL, photo: { image: "tb-cantina-chicken-soft-taco.jpg" }, stat: "160 calories", accent: "carbs", note: "Fewest calories. Get two." },
      { kind: "hook", text: "Rolled quesadilla for protein. Soft tacos for fewer calories.", size: 96, images: [{ image: "tb-cantina-chicken-rolled-quesadilla.jpg" }, { image: "tb-cantina-chicken-soft-taco.jpg" }, { image: "tb-cantina-chicken-bowl.jpg" }] },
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
    notes: [
      "All values are from Taco Bell's official nutrition table at tacobell.com/nutrition/info (US), fetched 2026-12-02. \"Most protein\" and \"fewest calories\" compare the four picks: 570 cal / 33 g, 490 / 26, 580 / 26 and 160 / 12. Photos are Taco Bell's own product images from each item's tacobell.com page (the problem slide shows Nachos BellGrande, the Crunchwrap Supreme and the Chalupa Supreme). The Chicken Soft Taco slide uses the Cantina Chicken Soft Taco image, Taco Bell's current chicken soft taco. Every image is listed under Images.",
      APP_STILL("the food search for \"taco bell cantina chicken\": Cantina Chicken Bowl 580 kcal P 26 and Cantina Chicken Rolled Quesadilla 570 kcal P 33, matching Taco Bell's table"),
      hookCandidates([
        "H1: Order with me at Taco Bell for 33g of protein (chosen: H1 is the restaurant format our best posts use, 10 words, one number)",
        "H11: The lazy way to eat high protein at Taco Bell",
        "H1: Order with me at Taco Bell on a deficit",
        "H3: Taco Bell order redo: more protein, same craving",
        "H16: Which Taco Bell order has the most protein?",
        "H5: If Taco Bell is calling, order this",
        "H6: I don't care how late it is, order this",
        "H15: You're skipping protein if you only get tacos",
        "H2: So I wanted Taco Bell and got told to skip it?",
        "H8: It's a quesadilla. This one has 33g of protein",
      ]),
    ].join("\n"),
  },
  {
    id: "hidden-calories",
    dir: "2026-12-08-1200",
    slides: [
      { kind: "hook", text: "Counting calories? 5 foods that cost more than they look", size: 112 },
      { kind: "item", kicker: "The problem", title: "Panda Express Fried Rice", brand: { brand: "pandaExpress" }, photo: { image: "wm-panda-fried-rice.jpg" }, stat: "610 calories", statSize: 124, accent: "carbs", note: "One side. More than any Panda entree." },
      { kind: "app", text: "Log the real amount", screenshot: "panda-rice-sheet.png" },
      { kind: "item", kicker: "One whole avocado", title: "Avocado", photo: { image: "wm-avocado.jpg" }, stat: "320 calories", accent: "fat", note: "Still a great food." },
      { kind: "item", kicker: "Two tablespoons", title: "Peanut butter", photo: { image: "wm-peanut-butter.jpg" }, stat: "190 calories", accent: "fat", note: "Level, not heaping." },
      { kind: "item", kicker: "One cup of the dip", title: "Chick-fil-A Sauce", brand: { brand: "chickFilA" }, photo: { image: "cfa-sauce.png" }, stat: "140 calories", accent: "carbs", note: "Two cups add up fast." },
      { kind: "item", kicker: "Starbucks", title: "Butter Croissant", brand: { brand: "starbucks" }, photo: { image: "sbux-butter-croissant.png" }, stat: "250 calories", accent: "carbs", note: "Small, and not so light." },
      { kind: "hook", text: "None of them are bad. Just count the real amount.", size: 96, images: [{ image: "wm-avocado.jpg" }, { image: "wm-peanut-butter.jpg" }, { image: "sbux-butter-croissant.png" }] },
    ],
    caption: [
      "foods with more calories than you think",
      "Panda Express fried rice, avocado, peanut butter, Chick-fil-A Sauce and a Starbucks butter croissant. None of them are bad. They just count more than they look.",
      "#CalorieDeficit #WeightLoss #CalorieCounting #NutritionTips #MACROSapp",
      "Which one surprised you?",
    ].join("\n"),
    sources: [
      { item: "Panda Express Fried Rice, 12 oz side", value: "610 cal", url: "https://www.pandaexpress.com/nutritioninformation" },
      { item: "Avocado, raw, one whole (201 g), FDC 171705", value: "160 kcal per 100 g, so about 320 cal", url: `${FDC}/171705/nutrients` },
      { item: "Peanut butter, smooth, 2 tbsp (32 g), FDC 172470", value: "598 kcal per 100 g, so about 190 cal", url: `${FDC}/172470/nutrients` },
      { item: "Chick-fil-A Sauce, 1 container", value: "140 cal", url: `${CFA}/sauces/chick-fil-a-sauce` },
      { item: "Starbucks Butter Croissant", value: "250 cal", url: "https://www.starbucks.com/menu/product/1033/single/nutrition" },
    ],
    notes: [
      "USDA values are FoodData Central SR Legacy per 100 g, scaled by FDC's own portion weights (one avocado 201 g, 2 tbsp peanut butter 32 g): 321.6 and 191.4 kcal, rounded to 320 and 190. \"More than any Panda entree\": the same page lists every entree between 180 cal (Mushroom Chicken) and 560 cal (The Original Orange Chicken). Chain values fetched 2026-12-02. Photos: Chick-fil-A's and Starbucks' own product images from their sites; avocado and peanut butter from Wikimedia Commons. pandaexpress.com blocks automated requests, so the fried rice is a Wikimedia Commons photo of a Panda Express meal, cropped to its fried rice. Every image, owner, licence and crop is under Images.",
      APP_STILL("Panda Express Fried Rice (12 oz) from the food search, before logging: 610 kcal, matching Panda's page"),
      hookCandidates([
        "M1: Counting calories? 5 foods that cost more than they look (chosen in the 2026-12-06 hook pass: names the viewer, opens a look-versus-real gap, and slides 2 and 4 to 7 show exactly 5 foods; replaced \"You're eating more than you think if you eyeball these\", whose foods are mostly fixed portions)",
        "H15: You're eating more than you think with these 5 foods",
        "H6: I don't care how healthy it looks, count these",
        "H17: Nobody told me this about a side of fried rice",
        "H8: It's a side of rice. It's more than the entree",
      ]),
    ].join("\n"),
  },
  {
    id: "airport-picks",
    dir: "2026-12-09-1200",
    slides: [
      { kind: "hook", text: "If you're stuck at the airport, eat this", size: 132 },
      { kind: "hook", text: "Delayed flight. Food court. Starving.", size: 108, images: [{ image: "wm-fries.jpg" }, { image: "wm-cheese-pizza-slice.jpg" }, { image: "wm-glazed-donut.jpg" }] },
      { kind: "app", text: "Look it up at the gate", screenshot: "nuggets-search.png" },
      { kind: "item", kicker: "Chick-fil-A", title: "Grilled Nuggets, 12 count", brand: { brand: "chickFilA" }, photo: { image: "cfa-grilled-nuggets-12.png" }, stat: "38 g protein", accent: "protein", note: "Light and filling." },
      { kind: "item", kicker: "Panda Express", title: "Grilled Teriyaki Chicken", brand: { brand: "pandaExpress" }, photo: { image: "wm-teriyaki-chicken.jpg", caption: "Similar dish shown" }, stat: "38 g protein", accent: "protein", note: "Pair it with Super Greens." },
      { kind: "item", kicker: "McDonald's", title: "Egg McMuffin", brand: { brand: "mcdonalds" }, photo: { image: "mcd-egg-mcmuffin.png" }, stat: "17 g protein", accent: "protein", note: "The early-flight classic." },
      { kind: "item", kicker: "Starbucks", title: "Egg White & Roasted Red Pepper Egg Bites", titleSize: 80, brand: { brand: "starbucks" }, photo: { image: "sbux-egg-white-egg-bites.png" }, stat: "170 calories", accent: "carbs", note: "The lightest pick here." },
      { kind: "hook", text: "Grilled nuggets or teriyaki chicken. Skip the fried stuff.", size: 96, images: [{ image: "cfa-grilled-nuggets-12.png" }, { image: "wm-teriyaki-chicken.jpg", caption: "Similar dish shown" }, { image: "sbux-egg-white-egg-bites.png" }] },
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
    notes: [
      "\"The lightest pick here\" compares the four picks: 200, 280, 310 and 170 cal. Values fetched 2026-12-02. Photos: Chick-fil-A's, McDonald's and Starbucks' own product images from their sites. pandaexpress.com blocks automated requests and, on 2026-12-05, a real browser too (\"Access is temporarily restricted\"), so the teriyaki chicken slide and the recap show a Wikimedia Commons photo of grilled teriyaki chicken (not Panda's), captioned \"Similar dish shown\". The problem slide's fries, pizza and donut are Wikimedia Commons photos. Every image, owner and licence is under Images.",
      APP_STILL("the food search for \"grilled nuggets\": Chick-fil-A's 12 ct Grilled Nuggets at 200 kcal, P 38, matching Chick-fil-A's page"),
      hookCandidates([
        "H5: If you're stuck at the airport, eat this (chosen: a panic moment every holiday flyer knows, 8 words)",
        "Flying for the holidays? Eat this at the airport",
        "H11: The lazy way to eat well at the airport",
        "H1: Order with me at the airport for 38g of protein",
        "H16: Which airport food has the most protein?",
        "H6: I don't care how delayed you are, skip the pretzel",
        "H2: So my flight got delayed and I'm starving?",
        "H4: Build my airport day: 4 chains, all high protein",
        "H15: You're overeating if the food court picks for you",
        "H9: New for holiday travel: the airport protein list",
      ]),
    ].join("\n"),
  },
  {
    id: "holiday-snack-servings",
    dir: "2026-12-10-1200",
    slides: [
      { kind: "hook", text: "What one serving of holiday snacks really looks like", size: 124 },
      { kind: "hook", text: "Holiday snacks are everywhere. Nobody counts them.", size: 104, images: [{ image: "off-0034000122967.jpg" }, { image: "wm-eggnog.jpg" }, { image: "off-0034000473038.jpg" }] },
      { kind: "app", text: "Count them out. Log them.", screenshot: "kisses-log.png", credit: OFF_CREDIT },
      { kind: "item", kicker: "One serving is 7 pieces", title: "Hershey's Kisses", brand: { brand: "hersheysKisses", after: "Kisses" }, photo: { image: "off-0034000122967.jpg" }, stat: "160 calories", accent: "carbs", note: "Count them out once." },
      { kind: "item", kicker: "One serving is 3 balls", title: "Lindor Milk Chocolate Truffles", brand: { brand: "lindt" }, photo: { image: "off-0037466015842.jpg" }, stat: "220 calories", accent: "carbs", note: "Rich, so three goes far." },
      { kind: "item", kicker: "One serving is 1 tree", title: "Reese's Peanut Butter Trees", brand: { brand: "reeses" }, photo: { image: "off-0034000473038.jpg" }, stat: "170 calories", accent: "carbs", note: "Easy to have two. Log both." },
      { kind: "item", kicker: "One serving is 1 cup", title: "Eggnog", photo: { image: "wm-eggnog.jpg" }, stat: "220 calories", accent: "fat", note: "A small mug, not the carton." },
      { kind: "hook", text: "Enjoy them. Just know what one serving looks like.", size: 96, images: [{ image: "off-0034000122967.jpg" }, { image: "off-0037466015842.jpg" }, { image: "wm-eggnog.jpg" }] },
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
    notes: [
      "Product photos: Open Food Facts contributors, CC BY-SA 4.0 (https://creativecommons.org/licenses/by-sa/4.0/). Numbers were read off each product's Nutrition Facts label photo on Open Food Facts. Eggnog is unbranded, so it uses USDA FoodData Central SR Legacy with FDC's cup weight (254 g): 223.5 kcal, rounded to 220. The eggnog photo is from Wikimedia Commons; the problem and recap slides reuse the Kisses, Reese's Trees, Lindor and eggnog photos. Every image, owner and licence is under Images.",
      APP_STILL("Hershey kisses (7 pieces, 32 g, 160 kcal) logged from the food search: Today reads 1470 of 2200 kcal with the Kisses at the top of the list"),
      hookCandidates([
        "What one serving of holiday snacks really looks like (chosen: the viewer's question in their words, 9 words, payoff on every slide)",
        "H15: You're eating 3 servings if you finish the bowl",
        "H6: I don't care how festive it is, count the Kisses",
        "H16: Kisses or truffles, which has more calories?",
        "H5: If the snack table wins every party, do this",
        "H11: The lazy way to enjoy holiday snacks on a deficit",
        "H2: So I want holiday treats and got told to skip them?",
        "H9: New for the holidays: what one serving looks like",
        "H13: My friend showed me how to count Kisses",
        "H8: It's one handful. It's 160 calories",
      ]),
    ].join("\n"),
  },];

export const CAROUSELS: readonly Carousel[] = [...DEC3_CAROUSELS, ...DEC11_CAROUSELS, ...F8_CAROUSELS, ...DEC25_CAROUSELS, ...DEC26_CAROUSELS, ...DEC27_CAROUSELS];
