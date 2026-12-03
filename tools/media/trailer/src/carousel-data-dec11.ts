import type { Carousel } from "./carousel-data";

/** Dec 11-24 carousels. Same rules as Dec 3-10: one plain number per slide, no ratios, the last slide is a real app frame. */

const PANERA = "https://www.panerabread.com/en-us/menu/products";

const PANERA_CONTENT = "https://www.panerabread.com/content/panerabread_com/en-us/menu/products";

const FDC = "https://fdc.nal.usda.gov/food-details";

const DUNKIN = "https://assets.ctfassets.net/ubkcphxhphh0/6eWteuQMjRtyQjxnYls5a1/978d4208c77de257455362434eb59b90/DD_W9_nutrition_guide.pdf";

const POPEYES = "https://plk-use1-prod.sites.rbictg.com/nutrition/PLK_Nutrition.pdf";

const FIVE_GUYS = "https://www.fiveguys.com/wp-content/uploads/2026/09/Five-Guys-US-Nutrition-Allergen-Guide-English-September-2026.pdf";

const CHIPOTLE = "https://www.chipotle.com/content/dam/chipotle/menu/nutrition/US-Nutrition-Facts-Paper-Menu-3-2025.pdf";

const DOMINOS = "https://www.dominos.com/cms/assets/7d2e19df-e360-41eb-a367-5ab794ab2ebc";

const OFF = "https://world.openfoodfacts.org/product";

/** Open Food Facts photo URL for a product image id, as the product page lists it. */
const offImage = (code: string, image: string) =>
  `https://images.openfoodfacts.org/images/products/${code.slice(0, 3)}/${code.slice(3, 6)}/${code.slice(6, 9)}/${code.slice(9)}/${image}.full.jpg`;

const OFF_CREDIT = "Photos: Open Food Facts contributors, CC BY-SA";

const OFF_NOTE = "Product photos: Open Food Facts contributors, CC BY-SA 4.0 (https://creativecommons.org/licenses/by-sa/4.0/). Each number was read off the product's Nutrition Facts label photo on its Open Food Facts page, not the database fields.";

/** Captions: the search phrase first, one plain line, 3 to 5 hashtags, then a question for the comments. */
const caption = (search: string, line: string, hashtags: string, question: string) => [search, line, hashtags, question].join("\n");

export const DEC11_CAROUSELS: readonly Carousel[] = [
  {
    id: "panera-protein",
    dir: "2026-12-11-1200",
    slides: [
      { kind: "hook", text: "What should you order at Panera?", sub: "High-protein picks for lunch", foods: ["soupBowl", "saladBowl", "bagelSandwich"] },
      { kind: "item", kicker: "Panera", title: "Green Goddess Chicken Cobb Salad", food: "saladBowl", stat: "40 g protein", accent: "protein", note: "The most protein of these four." },
      { kind: "item", kicker: "Panera", title: "Steak & Wake", food: "breakfastSandwich", stat: "32 g protein", accent: "protein", note: "Steak and egg on ciabatta. A breakfast that holds you." },
      { kind: "item", kicker: "Panera", title: "Chicken Roma Asiago Bagel Stack", food: "bagelSandwich", stat: "31 g protein", accent: "protein", note: "A bagel sandwich that pulls its weight." },
      { kind: "item", kicker: "Panera", title: "Homestyle Chicken Noodle Soup", food: "soupBowl", stat: "14 g protein", accent: "protein", note: "The fewest calories of these four." },
      { kind: "item", kicker: "One thing to watch", title: "Chipotle Chicken Avo Melt", food: "chickenSandwich", stat: "1,000 calories", statSize: 124, accent: "carbs", note: "That's the whole sandwich. Plan for it." },
      { kind: "app", text: "Look it up before you order", screenshot: "panera-search.png", question: "What's your go-to Panera order?" },
    ],
    caption: caption(
      "Panera high protein order ideas",
      "Green Goddess Chicken Cobb Salad, Steak & Wake, Chicken Roma Asiago Bagel Stack and Homestyle Chicken Noodle Soup. Numbers are from Panera's own nutrition pages.",
      "#Panera #PaneraBread #HighProtein #WeightLoss #MACROSapp",
      "What's your go-to Panera order?",
    ),
    sources: [
      { item: "Green Goddess Chicken Cobb Salad, whole", value: "40 g protein (580 cal)", url: `${PANERA}/green-goddess-chicken-cobb-salad.html` },
      { item: "Steak & Wake", value: "32 g protein (520 cal)", url: `${PANERA_CONTENT}/steak-and-wake.html` },
      { item: "Chicken Roma Asiago Bagel Stack", value: "31 g protein (610 cal)", url: `${PANERA_CONTENT}/chicken-roma-asiago-bagel-stack.html` },
      { item: "Homestyle Chicken Noodle Soup, bowl", value: "14 g protein (180 cal)", url: `${PANERA}/homestyle-chicken-noodle-soup.html` },
      { item: "Chipotle Chicken Avo Melt, whole", value: "1,000 cal", url: `${PANERA}/chipotle-chicken-avo-melt.html` },
    ],
    frames: { "panera-search.png": { clip: "screens/tiktok-dec/panera-search.mp4", at: 3.0 } },
    notes: "Values are from the Nutrition & Allergens table on each Panera product page (US), fetched 2026-12-02. \"Most protein\" and \"fewest calories\" compare the four picks: 580 cal / 40 g, 520 / 32, 610 / 31 and 180 / 14. The 3D foods are our own unbranded renders. The last slide is a real frame of the MACROS food search for \"panera chicken\".",
  },
  {
    id: "same-calories-snacks",
    dir: "2026-12-12-1100",
    slides: [
      { kind: "hook", text: "Same calories. Which would you pick?", foods: ["chips", "popcorn", "grapes"] },
      { kind: "pair", title: "Which would you pick?", left: { food: "popcorn", label: "Popcorn", scale: 1.55 }, right: { food: "chips", label: "Potato chips", scale: 0.95 }, stat: "150 calories each", accent: "carbs", note: "One is a big bowl. One is a handful." },
      { kind: "pair", title: "Which would you pick?", left: { food: "grapes", label: "Grapes", scale: 1.4 }, right: { food: "raisins", label: "Raisins", scale: 0.85 }, stat: "150 calories each", accent: "carbs", note: "Same fruit. Way more to eat on one side." },
      { kind: "pair", title: "Which would you pick?", left: { food: "bakedPotato", label: "Baked potato", scale: 1.25 }, right: { food: "fries", label: "Fries", scale: 0.85 }, stat: "150 calories each", accent: "carbs", note: "A whole potato or a few fries." },
      { kind: "pair", title: "Which would you pick?", left: { food: "yogurtBowl", label: "Greek yogurt", scale: 1.35 }, right: { food: "iceCream", label: "Ice cream", scale: 0.95 }, stat: "150 calories each", accent: "protein", note: "The yogurt brings way more protein." },
      { kind: "app", text: "Log what fills you up", screenshot: "popcorn-search.png", question: "Which side do you usually pick?" },
    ],
    caption: caption(
      "same calories different snacks",
      "Popcorn or chips, grapes or raisins, a baked potato or fries, Greek yogurt or ice cream. Each pair is the same calories. Numbers are from USDA FoodData Central.",
      "#CalorieDeficit #VolumeEating #HealthySnacks #WeightLoss #MACROSapp",
      "Which side do you usually pick?",
    ),
    sources: [
      { item: "Popcorn, air-popped (FDC 167959)", value: "387 kcal per 100 g, so 150 cal is about 39 g (about 5 cups at 8 g a cup)", url: `${FDC}/167959/nutrients` },
      { item: "Potato chips, plain, salted (FDC 169677)", value: "532 kcal per 100 g, so 150 cal is about 28 g (about 1 oz)", url: `${FDC}/169677/nutrients` },
      { item: "Grapes, red or green, raw (FDC 174683)", value: "69 kcal per 100 g, so 150 cal is about 217 g (about 1.4 cups)", url: `${FDC}/174683/nutrients` },
      { item: "Raisins, dark, seedless (FDC 168165)", value: "299 kcal per 100 g, so 150 cal is about 50 g (about 1/3 cup)", url: `${FDC}/168165/nutrients` },
      { item: "Potato, baked, flesh and skin (FDC 170093)", value: "93 kcal per 100 g, so 150 cal is about 161 g (about one medium potato, 173 g)", url: `${FDC}/170093/nutrients` },
      { item: "French fries, fast food (FDC 170698)", value: "312 kcal per 100 g, so 150 cal is about 48 g (less than a small serving, 71 g)", url: `${FDC}/170698/nutrients` },
      { item: "Greek yogurt, plain, nonfat (FDC 170894)", value: "59 kcal, 10.2 g protein per 100 g, so 150 cal is about 254 g with 26 g protein", url: `${FDC}/170894/nutrients` },
      { item: "Ice cream, vanilla (FDC 167575)", value: "207 kcal, 3.5 g protein per 100 g, so 150 cal is about 72 g (about 1/2 cup) with 2.5 g protein", url: `${FDC}/167575/nutrients` },
    ],
    frames: { "popcorn-search.png": { clip: "screens/tiktok-dec/popcorn-search.mp4", at: 3.0 } },
    notes: "Plain, unbranded foods, so every value is USDA FoodData Central SR Legacy per 100 g. Each amount is 150 kcal / (kcal per 100 g) x 100, with FDC's own portion weights for the plain-language sizes. The 3D foods are our own unbranded renders, sized roughly by volume. The last slide is a real frame of the MACROS food search for \"popcorn\".",
  },
  {
    id: "aldi-protein",
    dir: "2026-12-13-0900",
    slides: [
      { kind: "hook", text: "What should you grab at Aldi for protein?", size: 112, sub: "Easy picks for your next run", foods: ["proteinBar", "yogurtBowl", "chicken"] },
      { kind: "item", kicker: "Aldi find", title: "Elevation High Protein Bar", photo: "off-4099100116366.jpg", stat: "20 g protein", accent: "protein", note: "per bar. The most protein here." },
      { kind: "item", kicker: "Aldi find", title: "Friendly Farms Nonfat Greek Yogurt", photo: "off-0041498146566.jpg", stat: "18 g protein", accent: "protein", note: "per 3/4 cup. Plain, so it goes with anything." },
      { kind: "item", kicker: "Aldi find", title: "Friendly Farms Lowfat Cottage Cheese", photo: "off-4099100131871.jpg", stat: "12 g protein", accent: "protein", note: "per 1/2 cup. Easy with fruit." },
      { kind: "item", kicker: "Aldi find", title: "Simms Original Beef Jerky", photo: "off-4099100133554.jpg", stat: "12 g protein", accent: "protein", note: "per ounce. The fewest calories here." },
      { kind: "app", text: "Scan the label. Log it.", screenshot: "yogurt-scan.png", question: "What's your favorite Aldi find?", credit: OFF_CREDIT },
    ],
    caption: caption(
      "Aldi high protein finds",
      "Elevation protein bars, Friendly Farms Greek yogurt and cottage cheese, and Simms beef jerky. Numbers are from each package's Nutrition Facts label. Save this for your next run.",
      "#Aldi #AldiFinds #HighProtein #ProteinSnacks #MACROSapp",
      "What's your favorite Aldi find?",
    ),
    sources: [
      { item: "Elevation High Protein Bar, Chocolate Peanut Butter, 1 bar (68 g)", value: "20 g protein (250 cal), from the label photo", url: `${OFF}/4099100116366` },
      { item: "Friendly Farms Nonfat Greek Yogurt Plain, 3/4 cup (170 g)", value: "18 g protein (100 cal), from the label photo", url: `${OFF}/0041498146566` },
      { item: "Friendly Farms Lowfat Cottage Cheese, 2% milkfat, 1/2 cup (114 g)", value: "12 g protein (90 cal), from the label photo", url: `${OFF}/4099100131871` },
      { item: "Simms Original Beef Jerky, 1 oz (28 g)", value: "12 g protein (80 cal), from the label photo", url: `${OFF}/4099100133554` },
    ],
    photos: {
      "off-4099100116366.jpg": offImage("4099100116366", "front_en.122"),
      "off-0041498146566.jpg": offImage("0041498146566", "front_en.13"),
      "off-4099100131871.jpg": offImage("4099100131871", "front_en.64"),
      "off-4099100133554.jpg": offImage("4099100133554", "front_en.3"),
    },
    frames: { "yogurt-scan.png": { clip: "screens/tiktok-dec/yogurt-scan.mp4", at: 2.5 } },
    notes: `${OFF_NOTE} All four are Aldi brands (Elevation, Friendly Farms, Simms). "The most protein here" and "the fewest calories here" compare the four picks per listed serving: 250 cal / 20 g, 100 / 18, 90 / 12 and 80 / 12. The hook slide's 3D foods are our own unbranded renders. The last slide is a real frame of MACROS scanning the Friendly Farms Greek yogurt's Nutrition Facts label photo (the card reads 100 kcal).`,
  },
  {
    id: "dunkin-breakfast",
    dir: "2026-12-14-1200",
    slides: [
      { kind: "hook", text: "What should you get at Dunkin' for breakfast?", size: 112, sub: "Protein picks for the drive-thru", foods: ["breakfastSandwich", "eggBites", "wrap"] },
      { kind: "item", kicker: "Dunkin'", title: "Sourdough Breakfast Sandwich", food: "breakfastSandwich", stat: "30 g protein", accent: "protein", note: "The most protein of these four." },
      { kind: "item", kicker: "Dunkin'", title: "Turkey Sausage Sandwich on English Muffin", titleSize: 72, food: "sausageSandwich", stat: "22 g protein", accent: "protein", note: "Egg, cheese and turkey sausage. Lighter than the sourdough." },
      { kind: "item", kicker: "Dunkin'", title: "Bacon & Cheddar Omelet Bites", food: "eggBites", stat: "17 g protein", accent: "protein", note: "Two bites. Easy to eat in the car." },
      { kind: "item", kicker: "Dunkin'", title: "Turkey Sausage Wake-Up Wrap", food: "wrap", stat: "11 g protein", accent: "protein", note: "The fewest calories of these four." },
      { kind: "item", kicker: "One thing to watch", title: "Peppermint Mocha Coffee Chiller", food: "eggnog", stat: "790 calories", statSize: 124, accent: "carbs", note: "That's a medium. Count your drink too." },
      { kind: "app", text: "Look it up before you order", screenshot: "dunkin-search.png", question: "What's your usual Dunkin' order?" },
    ],
    caption: caption(
      "Dunkin high protein breakfast",
      "Sourdough Breakfast Sandwich, Turkey Sausage Sandwich on English Muffin, Bacon & Cheddar Omelet Bites and the Turkey Sausage Wake-Up Wrap. Numbers are from Dunkin's own nutrition guide.",
      "#Dunkin #HighProtein #HighProteinBreakfast #WeightLoss #MACROSapp",
      "What's your usual Dunkin' order?",
    ),
    sources: [
      { item: "Sourdough Breakfast Sandwich, 1 sandwich", value: "30 g protein (630 cal)", url: DUNKIN },
      { item: "Turkey Sausage Sandwich on English Muffin, 1 sandwich", value: "22 g protein (460 cal)", url: DUNKIN },
      { item: "Bacon & Cheddar Omelet Bites, 2 bites", value: "17 g protein (280 cal)", url: DUNKIN },
      { item: "Turkey Sausage Wake Up Wrap, 1 wrap", value: "11 g protein (230 cal)", url: DUNKIN },
      { item: "Peppermint Mocha Coffee Chiller, medium", value: "790 cal", url: DUNKIN },
    ],
    frames: { "dunkin-search.png": { clip: "screens/tiktok-dec/dunkin-search.mp4", at: 3.0 } },
    notes: "Values are from Dunkin's US Nutrition Guide PDF (dated 11-19-2026), fetched 2026-12-02. \"Most protein\" and \"fewest calories\" compare the four picks: 630 cal / 30 g, 460 / 22, 280 / 17 and 230 / 11. The 3D foods are our own unbranded renders (the drink is our generic creamy drink in a glass). The last slide is a real frame of the MACROS food search for \"wake-up wrap\", which lists Dunkin' wraps.",
  },
  {
    id: "holiday-sides-cost",
    dir: "2026-12-15-1200",
    slides: [
      { kind: "hook", text: "Which holiday side costs you more calories?", size: 108, sub: "Guess before you swipe", foods: ["stuffing", "turkey", "cranberrySauce"] },
      { kind: "pair", title: "Which costs more?", left: { food: "stuffing", label: "Stuffing", scale: 1.3 }, right: { food: "mashedPotatoes", label: "Mashed potatoes", scale: 1.3 }, stat: "390 calories", accent: "carbs", note: "That's the stuffing, one cup. The same cup of mashed potatoes has a lot less." },
      { kind: "pair", title: "Which costs more?", left: { food: "dinnerRoll", label: "Dinner roll", scale: 0.95 }, right: { food: "cranberrySauce", label: "Cranberry sauce", scale: 0.85 }, stat: "110 calories", accent: "carbs", note: "That's the cranberry sauce, a 1/4 cup scoop. More than the roll." },
      { kind: "pair", title: "Which costs more?", left: { food: "cocoa", label: "Hot cocoa", scale: 1.1 }, right: { food: "appleJuice", label: "Apple juice", scale: 1.1 }, stat: "190 calories", accent: "carbs", note: "That's the hot cocoa, one cup made with milk. More than the juice." },
      { kind: "item", kicker: "The easy win", title: "Turkey breast", food: "turkey", stat: "26 g protein", accent: "protein", note: "A 3 oz serving. The most protein on the table." },
      { kind: "app", text: "Look up every side", screenshot: "stuffing-search.png", question: "Which side do you never skip?" },
    ],
    caption: caption(
      "holiday side dishes calories",
      "Stuffing or mashed potatoes, a dinner roll or cranberry sauce, hot cocoa or apple juice. Guess which costs more, then swipe. Numbers are from USDA FoodData Central.",
      "#HolidayEating #CalorieDeficit #Christmas #WeightLoss #MACROSapp",
      "Which side do you never skip?",
    ),
    sources: [
      { item: "Bread stuffing, from dry mix, prepared (FDC 174931), 1 cup (2 x the FDC 1/2 cup portion of 100 g)", value: "195 kcal per 100 g, so 390 cal", url: `${FDC}/174931/nutrients` },
      { item: "Potatoes, mashed, home-prepared, whole milk and butter (FDC 168555), 1 cup (210 g)", value: "113 kcal per 100 g, so 237 cal (not shown)", url: `${FDC}/168555/nutrients` },
      { item: "Cranberry sauce, canned, sweetened (FDC 173961), 1/4 cup (1/4 of the FDC cup of 277 g, 69 g)", value: "159 kcal per 100 g, so 110 cal", url: `${FDC}/173961/nutrients` },
      { item: "Rolls, dinner, plain (FDC 172793), 1 roll (1 oz, 28 g)", value: "310 kcal per 100 g, so 87 cal (not shown)", url: `${FDC}/172793/nutrients` },
      { item: "Hot cocoa, homemade (FDC 171277), 1 cup (250 g)", value: "77 kcal per 100 g, so 193 cal, shown as 190", url: `${FDC}/171277/nutrients` },
      { item: "Apple juice, unsweetened (FDC 167771), 1 cup (248 g)", value: "46 kcal per 100 g, so 114 cal (not shown)", url: `${FDC}/167771/nutrients` },
      { item: "Turkey, whole, breast, meat only, roasted (FDC 171496), 3 oz (85 g)", value: "30.13 g protein per 100 g, so 25.6 g, shown as 26 g", url: `${FDC}/171496/nutrients` },
    ],
    frames: { "stuffing-search.png": { clip: "screens/tiktok-dec/stuffing-search.mp4", at: 3.0 } },
    notes: "Plain, unbranded foods, so every value is USDA FoodData Central SR Legacy per 100 g, scaled by FDC's own portion weights. One number per slide: only the side that costs more is written on screen; the other side's value is in this file. The 3D foods are our own unbranded renders. The last slide is a real frame of the MACROS food search for \"stuffing\".",
  },
  {
    id: "popeyes-protein",
    dir: "2026-12-16-1200",
    slides: [
      { kind: "hook", text: "What should you order at Popeyes?", sub: "High-protein picks that still taste like Popeyes", foods: ["grilledNuggets", "wrap", "fries"] },
      { kind: "item", kicker: "Popeyes", title: "Blackened Tenders, 5 pieces", food: "grilledNuggets", stat: "47 g protein", accent: "protein", note: "Not breaded. The most protein for the fewest calories here." },
      { kind: "item", kicker: "Popeyes", title: "Classic Tenders, 3 pieces", food: "grilledNuggets", stat: "35 g protein", accent: "protein", note: "If you want them crispy, keep it to three." },
      { kind: "item", kicker: "Popeyes", title: "Classic Tender Blackened Ranch Wrap", titleSize: 76, food: "wrap", stat: "19 g protein", accent: "protein", note: "A wrap that still feels like a meal." },
      { kind: "item", kicker: "Popeyes", title: "Chicken leg", food: "chicken", stat: "15 g protein", accent: "protein", note: "One piece of bone-in chicken. Easy to fit." },
      { kind: "item", kicker: "One thing to watch", title: "Large Cajun Fries", food: "fries", stat: "740 calories", statSize: 124, accent: "carbs", note: "That's the large. A regular is a lot less." },
      { kind: "app", text: "Look it up before you order", screenshot: "popeyes-search.png", question: "What's your go-to Popeyes order?" },
    ],
    caption: caption(
      "Popeyes high protein order",
      "Blackened Tenders, Classic Tenders, the Blackened Ranch Tender Wrap and a chicken leg. Watch the large fries. Numbers are from Popeyes' own nutrition guide.",
      "#Popeyes #HighProtein #FastFood #WeightLoss #MACROSapp",
      "What's your go-to Popeyes order?",
    ),
    sources: [
      { item: "Tenders, Blackened, 5 pieces", value: "47 g protein (280 cal)", url: POPEYES },
      { item: "Tenders, Classic or Spicy, 3 pieces", value: "35 g protein (390 cal)", url: POPEYES },
      { item: "Classic Tender Blackened Ranch Wrap", value: "19 g protein (430 cal)", url: POPEYES },
      { item: "Leg (each)", value: "15 g protein (200 cal)", url: POPEYES },
      { item: "Cajun Fries, large", value: "740 cal (regular 270 cal, not shown)", url: POPEYES },
    ],
    frames: { "popeyes-search.png": { clip: "screens/tiktok-dec/popeyes-search.mp4", at: 3.0 } },
    notes: "Values are from Popeyes' US nutrition PDF (November 2026), fetched 2026-12-02. \"Most protein for the fewest calories here\" compares the four picks: 280 cal / 47 g, 390 / 35, 430 / 19 and 200 / 15. The 3D foods are our own unbranded renders. The last slide is a real frame of the MACROS food search for \"popeyes tenders\".",
  },
  {
    id: "costco-protein",
    dir: "2026-12-17-1200",
    slides: [
      { kind: "hook", text: "What should you grab at Costco for protein?", size: 108, sub: "Easy picks for your next run", foods: ["proteinBar", "yogurtBowl", "chicken"] },
      { kind: "item", kicker: "Costco find", title: "Kirkland Signature Albacore Tuna", photo: "off-0096619335237.jpg", stat: "42 g protein", accent: "protein", note: "per can, drained. The most protein here." },
      { kind: "item", kicker: "Costco find", title: "Kirkland Signature Protein Bar", photo: "off-0096619356270.jpg", stat: "21 g protein", accent: "protein", note: "per bar. Easy to keep in your bag." },
      { kind: "item", kicker: "Costco find", title: "Kirkland Signature Greek Yogurt", photo: "off-0000019667553.jpg", stat: "18 g protein", accent: "protein", note: "per 2/3 cup. Plain, so it goes with anything." },
      { kind: "item", kicker: "Costco find", title: "Kirkland Signature Organic Egg Whites", photo: "off-0096619637058.jpg", stat: "5 g protein", accent: "protein", note: "per 3 tablespoons. The fewest calories here." },
      { kind: "app", text: "Log it in seconds", screenshot: "greek-sheet.png", question: "What's in your Costco cart?", credit: OFF_CREDIT },
    ],
    caption: caption(
      "Costco high protein finds",
      "Kirkland Signature albacore tuna, protein bars, plain Greek yogurt and organic egg whites. Numbers are from each package's Nutrition Facts label. Save this for your next run.",
      "#Costco #CostcoFinds #HighProtein #Kirkland #MACROSapp",
      "What's in your Costco cart?",
    ),
    sources: [
      { item: "Kirkland Signature Solid White Albacore Tuna in Water, 1 can drained (153 g)", value: "42 g protein (180 cal), from the label photo", url: `${OFF}/0096619335237` },
      { item: "Kirkland Signature Protein Bar, Chocolate Peanut Butter Chunk, 1 bar", value: "21 g protein (180 cal), from the label photo", url: `${OFF}/0096619356270` },
      { item: "Kirkland Signature Plain Greek Yogurt, 0% milkfat, 2/3 cup (170 g)", value: "18 g protein (100 cal), from the label photo", url: `${OFF}/19667553` },
      { item: "Kirkland Signature Organic Egg Whites, 3 Tbsp (46 g)", value: "5 g protein (25 cal), from the label photo", url: `${OFF}/0096619637058` },
    ],
    photos: {
      "off-0096619335237.jpg": offImage("0096619335237", "front_en.3"),
      "off-0096619356270.jpg": offImage("0096619356270", "front_en.3"),
      "off-0000019667553.jpg": offImage("0000019667553", "front_en.3"),
      "off-0096619637058.jpg": offImage("0096619637058", "front_en.3"),
    },
    frames: { "greek-sheet.png": { clip: "screens/tiktok-dec/greek-log.mp4", at: 3.8 } },
    notes: `${OFF_NOTE} "The most protein here" and "the fewest calories here" compare the four picks per listed serving: 180 cal / 42 g, 180 / 21, 100 / 18 and 25 / 5. Open Food Facts' database field for the bar (and the app's search entry for it) differs from the label photo; the slide uses the label. The hook slide's 3D foods are our own unbranded renders. The last slide is a real frame of MACROS's generic Greek Yogurt entry (3/4 cup) before logging.`,
  },
  {
    id: "five-guys-protein",
    dir: "2026-12-18-1200",
    slides: [
      { kind: "hook", text: "What should you order at Five Guys?", sub: "Protein picks without skipping the burger", foods: ["sausageSandwich", "hotDog", "fries"] },
      { kind: "item", kicker: "Five Guys", title: "Hamburger", food: "sausageSandwich", stat: "39 g protein", accent: "protein", note: "Two patties on a bun. The most protein here." },
      { kind: "item", kicker: "Five Guys", title: "Little Hamburger", food: "sausageSandwich", stat: "23 g protein", accent: "protein", note: "One patty. Still a real burger." },
      { kind: "item", kicker: "Five Guys", title: "Hot Dog", food: "hotDog", stat: "17 g protein", accent: "protein", note: "A beef hot dog on a bun." },
      { kind: "item", kicker: "Five Guys", title: "Little Hamburger, lettuce wrap", titleSize: 80, food: "saladBowl", stat: "16 g protein", accent: "protein", note: "Skip the bun. The fewest calories here." },
      { kind: "item", kicker: "One thing to watch", title: "Regular Five Guys Style Fries", titleSize: 80, food: "fries", stat: "953 calories", statSize: 124, accent: "carbs", note: "That's the regular size. Share it or go little." },
      { kind: "app", text: "Look it up before you order", screenshot: "fiveguys-search.png", question: "What's your go-to Five Guys order?" },
    ],
    caption: caption(
      "Five Guys high protein order",
      "The Hamburger, Little Hamburger, Hot Dog and a lettuce wrap. The fries add up fast. Numbers are from Five Guys' own nutrition guide.",
      "#FiveGuys #HighProtein #FastFood #WeightLoss #MACROSapp",
      "What's your go-to Five Guys order?",
    ),
    sources: [
      { item: "Hamburger: 2 Hamburger Patties + Hamburger Bun", value: "16 + 16 + 7 = 39 g protein (302 + 302 + 240 = 844 cal)", url: FIVE_GUYS },
      { item: "Little Hamburger: 1 Hamburger Patty + Hamburger Bun", value: "16 + 7 = 23 g protein (302 + 240 = 542 cal)", url: FIVE_GUYS },
      { item: "Hot Dog: Hot Dog (Supplier H) + Hot Dog Bun", value: "11 + 6 = 17 g protein (280 + 220 = 500 cal)", url: FIVE_GUYS },
      { item: "Little Hamburger in a lettuce wrap: 1 Hamburger Patty + Lettuce", value: "16 + 0 = 16 g protein (302 + 3 = 305 cal for one 30 g lettuce serving)", url: FIVE_GUYS },
      { item: "Regular Five Guys Style Fries", value: "953 cal", url: FIVE_GUYS },
    ],
    frames: { "fiveguys-search.png": { clip: "screens/tiktok-dec/fiveguys-search.mp4", at: 3.0 } },
    notes: "Five Guys' US Nutrition & Allergen Guide (September 2026) lists burgers and hot dogs by part, so each pick is the sum of its parts as shown above. The guide gives no weight for a lettuce wrap, so its calories assume one listed lettuce serving; the protein is the patty's. \"Most protein\" and \"fewest calories\" compare the four picks. The 3D foods are our own unbranded renders (the lettuce wrap is shown as a salad bowl). The last slide is a real frame of the MACROS food search for \"five guys\".",
  },
  {
    id: "chipotle-protein",
    dir: "2026-12-19-1100",
    slides: [
      { kind: "hook", text: "How do you build a high-protein Chipotle bowl?", size: 104, sub: "Start with the protein", foods: ["saladBowl", "chicken", "rice"] },
      { kind: "item", kicker: "Chipotle", title: "Chicken", food: "chicken", stat: "32 g protein", accent: "protein", note: "One scoop. The most protein of any meat." },
      { kind: "item", kicker: "Chipotle", title: "Barbacoa", food: "grilledNuggets", stat: "24 g protein", accent: "protein", note: "Shredded beef. One scoop." },
      { kind: "item", kicker: "Chipotle", title: "Steak", food: "grilledNuggets", stat: "21 g protein", accent: "protein", note: "The fewest calories of these three meats." },
      { kind: "item", kicker: "Add to any bowl", title: "Black beans", food: "rice", stat: "8 g protein", accent: "protein", note: "Extra protein and fiber in one scoop." },
      { kind: "item", kicker: "One thing to watch", title: "Chips", food: "chips", stat: "540 calories", statSize: 124, accent: "carbs", note: "That's the regular bag. It's meant for two." },
      { kind: "app", text: "Log your bowl one scoop at a time", screenshot: "chipotle-sheet.png", question: "What's in your usual bowl?" },
    ],
    caption: caption(
      "Chipotle high protein bowl",
      "Chicken, barbacoa or steak, then add black beans. Watch the chips. Numbers are from Chipotle's own nutrition facts.",
      "#Chipotle #HighProtein #ChipotleBowl #WeightLoss #MACROSapp",
      "What's in your usual bowl?",
    ),
    sources: [
      { item: "Chicken, 4 oz", value: "32 g protein (180 cal)", url: CHIPOTLE },
      { item: "Barbacoa, 4 oz", value: "24 g protein (170 cal)", url: CHIPOTLE },
      { item: "Steak, 4 oz", value: "21 g protein (150 cal)", url: CHIPOTLE },
      { item: "Black Beans, 4 oz", value: "8 g protein (130 cal)", url: CHIPOTLE },
      { item: "Chips (regular), 4 oz, serves 2", value: "540 cal", url: CHIPOTLE },
    ],
    frames: { "chipotle-sheet.png": { clip: "screens/tiktok-dec/chipotle-log.mp4", at: 3.4 } },
    notes: "Values are from Chipotle's US Nutrition Facts PDF (the nutrition table on its reverse side), fetched 2026-12-02. \"The most protein of any meat\" compares the 4 oz meats in that table (chicken 32 g, barbacoa 24, carnitas 23, steak 21, sofritas 8). \"Fewest calories of these three\" compares chicken 180, barbacoa 170 and steak 150. The 3D foods are our own unbranded renders. The last slide is a real frame of MACROS showing Chipotle's Chicken (4 oz, 180 kcal, 32 g protein) before logging.",
  },
  {
    id: "gas-station-protein",
    dir: "2026-12-20-0900",
    slides: [
      { kind: "hook", text: "What should you grab at a gas station for protein?", size: 100, sub: "Road trip snacks that keep you full", foods: ["jerky", "boiledEggs", "stringCheese"] },
      { kind: "item", kicker: "Grab and go", title: "Plain Greek yogurt cup", food: "yogurtBowl", stat: "17 g protein", accent: "protein", note: "Nonfat. The most protein for the fewest calories here." },
      { kind: "item", kicker: "Grab and go", title: "Hard-boiled eggs, two", food: "boiledEggs", stat: "13 g protein", accent: "protein", note: "Usually by the sandwiches." },
      { kind: "item", kicker: "Grab and go", title: "Beef jerky, one ounce", food: "jerky", stat: "9 g protein", accent: "protein", note: "Check the bag. Most hold more than one ounce." },
      { kind: "item", kicker: "Grab and go", title: "String cheese, one stick", food: "stringCheese", stat: "7 g protein", accent: "protein", note: "Easy to eat while you drive." },
      { kind: "item", kicker: "Grab and go", title: "Almonds, one ounce", food: "almonds", stat: "6 g protein", accent: "protein", note: "A small handful. The most calories here." },
      { kind: "app", text: "Log it before you pull away", screenshot: "greek-sheet-2.png", question: "What's your go-to road trip snack?" },
    ],
    caption: caption(
      "high protein gas station snacks",
      "Greek yogurt, hard-boiled eggs, beef jerky, string cheese and almonds. Numbers are from USDA FoodData Central.",
      "#RoadTrip #HighProtein #HealthySnacks #WeightLoss #MACROSapp",
      "What's your go-to road trip snack?",
    ),
    sources: [
      { item: "Yogurt, Greek, plain, nonfat (FDC 170894), 1 container (170 g)", value: "10.19 g protein, 59 kcal per 100 g, so 17 g protein (100 cal)", url: `${FDC}/170894/nutrients` },
      { item: "Egg, whole, hard-boiled (FDC 173424), 2 large (2 x 50 g)", value: "12.58 g protein, 155 kcal per 100 g, so 13 g protein (155 cal)", url: `${FDC}/173424/nutrients` },
      { item: "Snacks, beef jerky (FDC 167536), 1 oz (28.35 g)", value: "33.2 g protein, 410 kcal per 100 g, so 9.4 g protein (116 cal)", url: `${FDC}/167536/nutrients` },
      { item: "Cheese, mozzarella, low moisture, part-skim (FDC 171244), 1 oz slice (28 g), a typical string cheese stick", value: "23.75 g protein, 295 kcal per 100 g, so 6.7 g protein (83 cal)", url: `${FDC}/171244/nutrients` },
      { item: "Nuts, almonds (FDC 170567), 1 oz (28.35 g)", value: "21.15 g protein, 579 kcal per 100 g, so 6.0 g protein (164 cal)", url: `${FDC}/170567/nutrients` },
    ],
    frames: { "greek-sheet-2.png": { clip: "screens/tiktok-dec/greek-log.mp4", at: 4.4 } },
    notes: "Plain, unbranded foods, so every value is USDA FoodData Central SR Legacy per 100 g, scaled by FDC's own portion weights. \"The most protein for the fewest calories\" and \"the most calories\" compare the five picks above. The 3D foods are our own unbranded renders. The last slide is a real frame of MACROS's generic Greek Yogurt entry (3/4 cup, 17 g protein) before logging.",
  },
  {
    id: "dunkin-drinks-cost",
    dir: "2026-12-21-1200",
    slides: [
      { kind: "hook", text: "Which holiday drink costs you more calories?", size: 108, sub: "Dunkin' edition. Guess, then swipe.", foods: ["cocoa", "eggnog"] },
      { kind: "pair", title: "Which costs more?", left: { food: "eggnog", label: "Peppermint mocha latte", scale: 1.1 }, right: { food: "cocoa", label: "Hot chocolate", scale: 1.1 }, stat: "410 calories", accent: "carbs", note: "That's the latte, medium. The hot chocolate has less." },
      { kind: "pair", title: "Which costs more?", left: { food: "cocoa", label: "Cookie butter hot chocolate", scale: 1.1 }, right: { food: "eggnog", label: "White chocolate latte", scale: 1.1 }, stat: "520 calories", accent: "carbs", note: "That's the cookie butter hot chocolate, medium." },
      { kind: "pair", title: "Which costs more?", left: { food: "cocoa", label: "Small hot chocolate", scale: 0.85 }, right: { food: "cocoa", label: "Large hot chocolate", scale: 1.25 }, stat: "460 calories", accent: "carbs", note: "That's the large. Same drink, just more of it." },
      { kind: "item", kicker: "The easy win", title: "Order the small", food: "cocoa", stat: "220 calories", statSize: 124, accent: "protein", note: "A small Original Hot Chocolate. Still a treat." },
      { kind: "app", text: "Look up your drink first", screenshot: "dunkin-cocoa-search.png", question: "What's your holiday drink order?" },
    ],
    caption: caption(
      "Dunkin holiday drinks calories",
      "Peppermint Mocha Signature Latte, Cookie Butter Hot Chocolate, Toasted White Chocolate Signature Latte and Original Hot Chocolate. Guess which costs more, then swipe. Numbers are from Dunkin's own nutrition guide.",
      "#Dunkin #HolidayDrinks #Calories #WeightLoss #MACROSapp",
      "What's your holiday drink order?",
    ),
    sources: [
      { item: "Peppermint Mocha Signature Hot Latte, medium", value: "410 cal", url: DUNKIN },
      { item: "Original Hot Chocolate, medium", value: "330 cal (not shown)", url: DUNKIN },
      { item: "Cookie Butter Hot Chocolate, medium", value: "520 cal", url: DUNKIN },
      { item: "Toasted White Chocolate Signature Latte, medium", value: "400 cal (not shown)", url: DUNKIN },
      { item: "Original Hot Chocolate, large", value: "460 cal", url: DUNKIN },
      { item: "Original Hot Chocolate, small", value: "220 cal", url: DUNKIN },
    ],
    frames: { "dunkin-cocoa-search.png": { clip: "screens/tiktok-dec/dunkin-cocoa-search.mp4", at: 3.0 } },
    notes: "Values are from Dunkin's US Nutrition Guide PDF (dated 11-19-2026), fetched 2026-12-02. One number per slide: only the drink that costs more is written on screen; the other is in this file. The 3D drinks are our own unbranded renders (a mug for hot chocolate, a glass for lattes). The last slide is a real frame of the MACROS food search for \"original hot chocolate\", which lists Dunkin's sizes (medium 330 kcal).",
  },
  {
    id: "same-calories-fuller",
    dir: "2026-12-22-1200",
    slides: [
      { kind: "hook", text: "Same calories. Which keeps you fuller?", foods: ["yogurtBowl", "muffin", "donut"] },
      { kind: "pair", title: "Which keeps you fuller?", left: { food: "yogurtBowl", label: "Greek yogurt", scale: 1.5 }, right: { food: "muffin", label: "Blueberry muffin", scale: 0.85 }, stat: "200 calories each", accent: "protein", note: "Two cups of yogurt or about half a muffin." },
      { kind: "pair", title: "Which keeps you fuller?", left: { food: "egg", label: "Fried eggs", scale: 1.5 }, right: { food: "donut", label: "Glazed donut", scale: 1.0 }, stat: "200 calories each", accent: "protein", note: "About two eggs or less than one donut." },
      { kind: "pair", title: "Which keeps you fuller?", left: { food: "turkey", label: "Turkey breast", scale: 1.3 }, right: { food: "croissant", label: "Croissant", scale: 1.0 }, stat: "200 calories each", accent: "protein", note: "The turkey brings way more protein." },
      { kind: "pair", title: "Which keeps you fuller?", left: { food: "grapes", label: "Grapes", scale: 1.5 }, right: { food: "cookie", label: "Cookies", scale: 0.9 }, stat: "200 calories each", accent: "carbs", note: "A big bowl, or a few cookies." },
      { kind: "app", text: "Log what fills you up", screenshot: "turkey-sheet.png", question: "Which side do you usually pick?" },
    ],
    caption: caption(
      "same calories more food",
      "Greek yogurt or a muffin, eggs or a donut, turkey or a croissant, grapes or cookies. Each pair is the same calories. Numbers are from USDA FoodData Central.",
      "#CalorieDeficit #VolumeEating #HighProtein #WeightLoss #MACROSapp",
      "Which side do you usually pick?",
    ),
    sources: [
      { item: "Yogurt, Greek, plain, nonfat (FDC 170894)", value: "59 kcal per 100 g, so 200 cal is about 339 g (two 170 g cups) with 35 g protein", url: `${FDC}/170894/nutrients` },
      { item: "Muffins, blueberry, commercially prepared (FDC 172765)", value: "375 kcal per 100 g, so 200 cal is about 53 g (about half of a medium 113 g muffin)", url: `${FDC}/172765/nutrients` },
      { item: "Egg, whole, cooked, fried (FDC 173423)", value: "196 kcal per 100 g, so 200 cal is about 102 g (about two large eggs at 46 g each)", url: `${FDC}/173423/nutrients` },
      { item: "Doughnuts, yeast-leavened, glazed (FDC 175062)", value: "403 kcal per 100 g, so 200 cal is about 50 g (less than one medium 60 g donut)", url: `${FDC}/175062/nutrients` },
      { item: "Turkey, whole, breast, meat only, roasted (FDC 171496)", value: "147 kcal, 30.13 g protein per 100 g, so 200 cal is about 136 g with 41 g protein", url: `${FDC}/171496/nutrients` },
      { item: "Croissants, butter (FDC 174987)", value: "406 kcal, 8.2 g protein per 100 g, so 200 cal is about 49 g (less than one medium 57 g croissant) with 4 g protein", url: `${FDC}/174987/nutrients` },
      { item: "Grapes, red or green, raw (FDC 174683)", value: "69 kcal per 100 g, so 200 cal is about 290 g", url: `${FDC}/174683/nutrients` },
      { item: "Cookies, chocolate chip, commercially prepared (FDC 172716)", value: "492 kcal per 100 g, so 200 cal is about 41 g (about three 12.9 g cookies)", url: `${FDC}/172716/nutrients` },
    ],
    frames: { "turkey-sheet.png": { clip: "screens/tiktok-dec/turkey-log.mp4", at: 3.4 } },
    notes: "Plain, unbranded foods, so every value is USDA FoodData Central SR Legacy per 100 g. Each amount is 200 kcal / (kcal per 100 g) x 100, with FDC's own portion weights for the plain-language sizes. The 3D foods are our own unbranded renders, sized roughly by volume. The last slide is a real frame of MACROS's generic turkey breast entry before logging.",
  },
  {
    id: "dominos-protein",
    dir: "2026-12-23-1200",
    slides: [
      { kind: "hook", text: "What should you order at Domino's?", sub: "Protein picks for pizza night", foods: ["chickenSandwich", "grilledNuggets", "pizzaSlice"] },
      { kind: "item", kicker: "Domino's", title: "Chicken Parm Sandwich, half", food: "chickenSandwich", stat: "24 g protein", accent: "protein", note: "The most protein of these four." },
      { kind: "item", kicker: "Domino's", title: "Chicken Bacon Ranch Sandwich, half", titleSize: 76, food: "chickenSandwich", stat: "23 g protein", accent: "protein", note: "Share the other half." },
      { kind: "item", kicker: "Domino's", title: "Hot Buffalo Wings, 4 pieces", food: "grilledNuggets", stat: "15 g protein", accent: "protein", note: "Bone-in wings with the sauce on." },
      { kind: "item", kicker: "Domino's", title: "Plain Wings, 4 pieces", food: "grilledNuggets", stat: "14 g protein", accent: "protein", note: "No sauce. The fewest calories of these four." },
      { kind: "item", kicker: "One thing to watch", title: "5-Cheese Mac & Cheese", food: "macAndCheese", stat: "830 calories", statSize: 124, accent: "carbs", note: "That's one dish. Plan for it." },
      { kind: "app", text: "Look it up before you order", screenshot: "dominos-search.png", question: "What's your Domino's order?" },
    ],
    caption: caption(
      "Dominos high protein order",
      "Half a Chicken Parm or Chicken Bacon Ranch sandwich, Hot Buffalo Wings or Plain Wings. Watch the mac and cheese. Numbers are from Domino's own nutrition guide.",
      "#Dominos #HighProtein #PizzaNight #WeightLoss #MACROSapp",
      "What's your Domino's order?",
    ),
    sources: [
      { item: "Chicken Parm, 1/2 sandwich", value: "24 g protein (400 cal)", url: DOMINOS },
      { item: "Chicken Bacon Ranch, 1/2 sandwich", value: "23 g protein (450 cal)", url: DOMINOS },
      { item: "Hot Buffalo Wings, 4 pieces", value: "15 g protein (260 cal)", url: DOMINOS },
      { item: "Plain Wings (no sauce), 4 pieces", value: "14 g protein (250 cal)", url: DOMINOS },
      { item: "5-Cheese Mac & Cheese, 1 dish", value: "830 cal", url: DOMINOS },
    ],
    frames: { "dominos-search.png": { clip: "screens/tiktok-dec/dominos-sandwich.mp4", at: 3.0 } },
    notes: "Values are from Domino's US Nutrition Guide (January 2026 table, \"Sandwiches, Pasta, Chicken & Sides\"), fetched 2026-12-02. The guide lists sandwiches per 1/2 sandwich. \"Most protein\" and \"fewest calories\" compare the four picks: 400 cal / 24 g, 450 / 23, 260 / 15 and 250 / 14. The 3D foods are our own unbranded renders. The last slide is a real frame of the MACROS food search for \"dominos sandwich\" (its values match the guide).",
  },
  {
    id: "holiday-plate-log",
    dir: "2026-12-24-1200",
    slides: [
      { kind: "hook", text: "How do you log a holiday dinner?", sub: "One food at a time. It takes a minute.", foods: ["turkey", "mashedPotatoes", "cranberrySauce"] },
      { kind: "item", kicker: "Step 1", title: "Start with the turkey", food: "turkey", stat: "3 oz", accent: "protein", note: "Weigh it once so you know what it looks like." },
      { kind: "item", kicker: "Step 2", title: "Scoop the sides", food: "mashedPotatoes", stat: "1 cup", accent: "carbs", note: "Use a measuring cup the first time, then eyeball it." },
      { kind: "item", kicker: "Step 3", title: "Count the extras", food: "cranberrySauce", stat: "1/4 cup", accent: "carbs", note: "Sauce, gravy and butter add up. Log them too." },
      { kind: "item", kicker: "Step 4", title: "Log dessert, then enjoy it", food: "pumpkinPie", stat: "1 slice", accent: "fat", note: "One slice is part of the plan, not a slip." },
      { kind: "app", text: "Log it. Then enjoy dinner.", screenshot: "stuffing-sheet.png", question: "What's on your plate this year?" },
    ],
    caption: caption(
      "how to track calories on Christmas",
      "Log the plate one food at a time: the turkey, each side, the extras and dessert. Then enjoy dinner.",
      "#Christmas #HolidayEating #CalorieCounting #HealthyHabits #MACROSapp",
      "What's on your plate this year?",
    ),
    sources: [
      { item: "Turkey breast, roasted, a 3 oz serving (FDC 171496 lists 3 oz = 85 g)", value: "Portion only, no nutrition number shown", url: `${FDC}/171496/nutrients` },
      { item: "Potatoes, mashed, home-prepared (FDC 168555 lists 1 cup = 210 g)", value: "Portion only, no nutrition number shown", url: `${FDC}/168555/nutrients` },
      { item: "Cranberry sauce, whole, canned (FDC 167803 lists 1/4 cup = 70 g)", value: "Portion only, no nutrition number shown", url: `${FDC}/167803/nutrients` },
      { item: "Pie, pumpkin (FDC 172787 lists 1 slice = 133 g)", value: "Portion only, no nutrition number shown", url: `${FDC}/172787/nutrients` },
    ],
    frames: { "stuffing-sheet.png": { clip: "screens/tiktok-dec/stuffing-log.mp4", at: 3.8 } },
    notes: "A how-to post: the only numbers on screen are portion sizes, each one a portion USDA FoodData Central lists for that food. No calories are shown. The 3D foods are our own unbranded renders. The last slide is a real frame of MACROS's generic Bread Stuffing entry (1 cup) before logging.",
  },
];
