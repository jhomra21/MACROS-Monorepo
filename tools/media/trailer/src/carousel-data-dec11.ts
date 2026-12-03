import type { Carousel } from "./carousel-data";

/** Dec 11-24 carousels. Same rules as Dec 3-10: one plain number per slide, no ratios, the last slide is a real app frame. */

const PANERA = "https://www.panerabread.com/en-us/menu/products";

const PANERA_CONTENT = "https://www.panerabread.com/content/panerabread_com/en-us/menu/products";

const FDC = "https://fdc.nal.usda.gov/food-details";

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
];
