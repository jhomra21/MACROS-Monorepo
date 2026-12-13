import type { Carousel } from "./carousel-data";
import { OFF_LABEL_CREDIT } from "./carousel-notes";

/** Dec 26 third-slot carousels: slide 3 is the real MACROS app reading the post's sourced number. */

const FDC = "https://fdc.nal.usda.gov/food-details";

const OFF = "https://world.openfoodfacts.org/product";

const PANDA = "https://www.pandaexpress.com/nutritioninformation";

const PANDA_LOGO = { brand: "pandaExpress" } as const;

/** Captions: the search phrase first, one plain line, 5 hashtags, then a question for the comments. */
const caption = (search: string, line: string, hashtags: string, question: string) => [search, line, hashtags, question].join("\n");

/** Slide 3's source line: a still from the real MACROS app, captured for these posts. */
const APP_CAPTURE = (what: string) =>
  `Slide 3 is a real MACROS capture (origin/main 108c9326, Debug, MACROS_UI_FIXTURE=1 demo data, MACROS_FIXTURE_PRO=1, status bar 9:41, production food search and Meal Photo), captured 2026-12-13 on the iPhone 17e simulator by a temporary, uncommitted UI test. ${what}`;

const EGGNOG_LABEL = "https://images.openfoodfacts.org/images/products/004/122/010/3959/nutrition_en.5.full.jpg";

export const DEC26_CAROUSELS: readonly Carousel[] = [
  {
    id: "eggnog-serving",
    dir: "2026-12-26-0800-eggnog-serving",
    slides: [
      { kind: "hook", text: "You're drinking 2 servings in one mug of eggnog", size: 116 },
      { kind: "hook", text: "The label counts half a cup. Nobody pours that.", size: 100, images: [{ image: "off-0041220103959.jpg" }, { image: "wm-eggnog.jpg" }] },
      { kind: "app", text: "Scan the carton before you pour", screenshot: "eggnog-label-scan.png", credit: OFF_LABEL_CREDIT },
      { kind: "item", kicker: "The label's serving", title: "1/2 cup", photo: { image: "off-0041220103959.jpg" }, stat: "220 calories", accent: "carbs", note: "A small glass." },
      { kind: "item", kicker: "A small mug", title: "1 cup", photo: { image: "wm-eggnog.jpg" }, stat: "440 calories", accent: "carbs", note: "Already double." },
      { kind: "item", kicker: "A big mug", title: "1 1/2 cups", photo: { image: "wm-eggnog.jpg" }, stat: "660 calories", accent: "fat" },
      { kind: "item", kicker: "Two small mugs", title: "2 cups", photo: { image: "wm-eggnog.jpg" }, stat: "880 calories", accent: "fat" },
      { kind: "hook", text: "Enjoy the eggnog. Just count the mug.", size: 104, images: [{ image: "off-0041220103959.jpg" }, { image: "wm-eggnog.jpg" }] },
    ],
    caption: caption(
      "eggnog serving size",
      "The H-E-B Eggnog label's serving is 1/2 cup (120 mL) for 220 calories. A 1 cup mug is 440, a 1 1/2 cup mug is 660 and 2 cups are 880. Numbers are from the carton's Nutrition Facts label.",
      "#Eggnog #ChristmasDrinks #CalorieDeficit #ServingSize #MACROSapp",
      "How big is your eggnog mug?",
    ),
    sources: [
      { item: "H-E-B Eggnog, 1/2 cup (120 mL), label photo", value: "220 cal per serving, 16 servings per container", url: `${OFF}/0041220103959` },
      { item: "Same, 1 cup (a small mug, 2 servings)", value: "2 x 220 = 440 cal", url: `${OFF}/0041220103959` },
      { item: "Same, 1 1/2 cups (a big 12 fl oz mug, 3 servings)", value: "3 x 220 = 660 cal", url: `${OFF}/0041220103959` },
      { item: "Same, 2 cups (two small mugs, 4 servings)", value: "4 x 220 = 880 cal", url: `${OFF}/0041220103959` },
    ],
    notes: [
      `Every number comes from one H-E-B Eggnog Nutrition Facts label photo on Open Food Facts (barcode 0041220103959, image nutrition_en.5, ${EGGNOG_LABEL}, Open Food Facts contributors, CC BY-SA): 16 servings per container, serving size 1/2 cup (120 mL), 220 calories, total fat 10 g, total carbohydrate 26 g, protein 6 g. Each mug is a whole number of 1/2 cup servings, so each number is 220 times the servings: a small mug holds 1 cup (8 fl oz, 2 servings), a big mug 1 1/2 cups (12 fl oz, 3 servings). The hook's "2 servings in one mug" is the small mug; a bigger mug holds more. The brand is named in the caption only, so the slides show no logo; the carton in the photo carries it. The mug slides show a Wikimedia Commons photo of eggnog, not the exact amount (owner and licence under Images).`,
      APP_CAPTURE(`It opens the camera, taps the shutter, and the Debug build's MACROS_FIXTURE_CAMERA_CAPTURE_IMAGE hook hands the shutter that label photo (the original upload, ${"https://images.openfoodfacts.org/images/products/004/122/010/3959/2.jpg"}), because the simulator has no camera. The label scan read 220 kcal, P 6, C 26, F 10 and 1/2 cup (120 mL) each. The test typed the name (Eggnog), which OCR had not read, and set Servings to 2: the card reads Eggnog, 440 kcal, the small mug on slide 5.`),
    ].join("\n"),
  },
  {
    id: "panda-express-protein",
    dir: "2026-12-26-1200-panda-express-protein",
    slides: [
      { kind: "hook", text: "Order with me at Panda Express for 38g of protein", size: 116, brand: PANDA_LOGO },
      { kind: "item", kicker: "The usual", title: "The Original Orange Chicken", brand: PANDA_LOGO, photo: { image: "wm-panda-orange-chicken.jpg", caption: "Portion may differ" }, stat: "560 calories", accent: "carbs" },
      { kind: "app", text: "Look it up before you order", screenshot: "panda-teriyaki-search.png" },
      { kind: "item", title: "Grilled Teriyaki Chicken", brand: PANDA_LOGO, photo: { image: "wm-teriyaki-chicken.jpg", caption: "Similar dish shown" }, stat: "38 g protein", accent: "protein" },
      { kind: "item", title: "Kung Pao Chicken", brand: PANDA_LOGO, photo: { name: "Kung Pao Chicken", brand: "pandaExpress" }, stat: "20 g protein", accent: "protein" },
      { kind: "item", title: "Broccoli Beef", brand: PANDA_LOGO, photo: { image: "wm-panda-broccoli-beef.jpg" }, stat: "17 g protein", accent: "protein", note: "Light, too." },
      { kind: "item", title: "Super Greens", brand: PANDA_LOGO, photo: { name: "Super Greens", brand: "pandaExpress" }, stat: "180 calories", accent: "carbs", note: "Skip the chow mein." },
      { kind: "hook", text: "Teriyaki chicken with Super Greens. Easy order.", size: 104, images: [{ image: "wm-teriyaki-chicken.jpg", caption: "Similar dish shown" }, { image: "wm-panda-broccoli-beef.jpg" }] },
    ],
    caption: caption(
      "panda express high protein order",
      "Grilled Teriyaki Chicken has 38 g of protein, Kung Pao Chicken 20 g and Broccoli Beef 17 g. A Super Greens side is 180 calories; The Original Orange Chicken is 560. Numbers are from Panda Express's nutrition information.",
      "#PandaExpress #HighProtein #FastFood #WeightLoss #MACROSapp",
      "Where should I order next?",
    ),
    sources: [
      { item: "The Original Orange Chicken (6.2 oz entree)", value: "560 cal", url: PANDA },
      { item: "Grilled Teriyaki Chicken (6.1 oz entree)", value: "38 g protein (280 cal)", url: PANDA },
      { item: "Kung Pao Chicken (6.7 oz entree)", value: "20 g protein (270 cal)", url: PANDA },
      { item: "Broccoli Beef (6.3 oz entree)", value: "17 g protein (190 cal)", url: PANDA },
      { item: "Super Greens (10 oz side)", value: "180 cal", url: PANDA },
      { item: "Chow Mein (12 oz side, for \"skip the chow mein\")", value: "520 cal", url: PANDA },
    ],
    notes: [
      "Values are from Panda Express's Nutrition & Allergen information table (US). pandaexpress.com answers scripted requests and a real Helium browser with a DataDome block (\"Access is temporarily restricted\", checked 2026-12-13), so the table was read from the Internet Archive's capture of Panda's own page (https://web.archive.org/web/20261209003726/https://www.pandaexpress.com/nutritioninformation, captured 2026-12-09); the same numbers are in the app's Panda Express data (retrieved 2026-11-27). The hook's 38 g is the most protein of any entree on that table: Grilled Teriyaki Chicken 38 g, then Kung Pao Chicken 20 g, Broccoli Beef and Black Pepper Sirloin Steak 17 g. \"Light, too\": Broccoli Beef is 190 calories, among the lowest entrees.",
      "Photos: Panda's own product images sit behind the same block, so the orange chicken and broccoli beef cards are Wikimedia Commons photos of real Panda Express food (the broccoli beef is cropped from a Panda plate; the orange chicken photo is a side portion, so its card says \"Portion may differ\" next to the 6.2 oz entree's 560). Commons has no photo of Panda's Grilled Teriyaki Chicken, so its card shows a photo of grilled teriyaki chicken from elsewhere, captioned \"Similar dish shown\", and Kung Pao Chicken and Super Greens show name cards with the Panda Express logo. Owner, licence and crop are under Images.",
      APP_CAPTURE("It shows the food search for \"panda express teriyaki\" and Panda Express Grilled Teriyaki Chicken (6.1 oz): 280 kcal, P 38, C 13, F 9, matching Panda's table. Slide 3 stays on search: Panda's own product images could not be fetched (see above), and Meal Photo on three Commons photos of real Panda Express meals never reached a Panda entry on 2026-12-13 (the orange chicken side matched a generic breaded chicken, the fried rice plate found \"Panda Express Fried Rice\" with no match, and a two-entree plate matched generic chow mein and mixed vegetables); restaurant items have no barcode or label."),
    ].join("\n"),
  },
  {
    id: "christmas-leftovers-same-calories",
    dir: "2026-12-26-1830-christmas-leftovers-same-calories",
    slides: [
      { kind: "hook", text: "Christmas leftovers: same calories, way more food", size: 124 },
      { kind: "hook", text: "Leftovers vanish one small scoop at a time.", size: 104, images: [{ image: "wm-pecan-pie-slice.jpg" }, { image: "wm-fudge-squares.jpg" }, { image: "wm-stuffing.jpg" }] },
      { kind: "app", text: "Snap the leftovers. See the number.", screenshot: "pecan-meal-photo.png" },
      { kind: "pair", title: "Which fills you up?", stat: "Same calories.", accent: "carbs",
        left: { image: "wm-pecan-pie-slice.jpg", label: "Pecan pie", scale: 0.62, total: "337" },
        right: { image: "wm-mashed-potatoes.jpg", label: "Mashed potatoes", total: "337" } },
      { kind: "pair", title: "Which fills you up?", stat: "Same calories.", accent: "protein",
        left: { image: "wm-fudge-squares.jpg", label: "Fudge", scale: 0.62, total: "238" },
        right: { image: "wm-turkey-breast.jpg", label: "Turkey breast", total: "238" } },
      { kind: "pair", title: "Which fills you up?", stat: "Same calories.", accent: "carbs",
        left: { image: "wm-stuffing.jpg", label: "Stuffing", scale: 0.62, total: "354" },
        right: { image: "wm-roasted-sweet-potato.jpg", label: "Sweet potatoes", total: "354" } },
      { kind: "hook", text: "Same calories. Pick the bigger plate.", size: 104, images: [{ image: "wm-mashed-potatoes.jpg" }, { image: "wm-turkey-breast.jpg" }, { image: "wm-roasted-sweet-potato.jpg" }] },
    ],
    caption: caption(
      "christmas leftovers low calorie",
      "A small slice of pecan pie (75 g) or 296 g of mashed potatoes, both 337. Two pieces of fudge (60 g) or 171 g of turkey breast, both 238. A cup of stuffing (200 g) or 432 g of baked sweet potato, both 354. Numbers are from USDA FoodData Central.",
      "#ChristmasLeftovers #VolumeEating #CalorieDeficit #HolidayEating #MACROSapp",
      "Which side are you picking?",
    ),
    sources: [
      { item: "Pie, pecan (FNDDS, FDC 2708015), 1 mini/small slice (75 g, FDC portion)", value: "449 kcal per 100 g, so 336.75 cal, shown as 337", url: `${FDC}/2708015/nutrients` },
      { item: "Potato, mashed, NFS (FNDDS, FDC 2709492), 296 g", value: "114 kcal per 100 g, so 337.44 cal, shown as 337", url: `${FDC}/2709492/nutrients` },
      { item: "Chocolate candy, fudge (FNDDS, FDC 2710340), 2 pieces (2 x 30 g, FDC portion)", value: "396 kcal per 100 g, so 237.6 cal, shown as 238", url: `${FDC}/2710340/nutrients` },
      { item: "Turkey, light meat, roasted, skin not eaten (FNDDS, FDC 2706109), 171 g", value: "139 kcal per 100 g, so 237.69 cal, shown as 238", url: `${FDC}/2706109/nutrients` },
      { item: "Bread stuffing (FNDDS, FDC 2707687), 1 cup (200 g, FDC portion)", value: "177 kcal per 100 g, so 354 cal", url: `${FDC}/2707687/nutrients` },
      { item: "Sweet potato, baked, no added fat (FNDDS, FDC 2709699), 432 g", value: "82 kcal per 100 g, so 354.24 cal, shown as 354", url: `${FDC}/2709699/nutrients` },
    ],
    notes: [
      "Home leftovers are unbranded, so every value is USDA FoodData Central FNDDS 2021-2023 (published 2024-10-31, per 100 g, read from the FDC survey-food bulk CSV on 2026-12-13). Each red side is an FDC portion of the treat; each green side is the gram amount of the other food with the same calories, rounded to the nearest calorie. The pairs (337, 238, 354) differ from the Dec 24 noon Christmas plate pairs (140, 240, 370) in foods and numbers. The small side's card is drawn at 62% of the big side's; photos are Wikimedia Commons photos of each food and show the food, not the exact amount (owner and licence under Images).",
      APP_CAPTURE("It opens the camera and taps Choose a Photo; the Debug build's MACROS_FIXTURE_CAMERA_IMAGE hook hands that button the pecan pie photo (wm-pecan-pie-slice.jpg, Stu Spivack, CC BY-SA 2.0, under Images), because the simulator's Photos picker cannot be scripted. Production Meal Photo named it Pecan pie and matched it to USDA FNDDS Pie, pecan (449 kcal per 100 g); the amount was set to 75 g (FDC's mini/small slice), and the card reads Pecan pie, 337 kcal, the number on slide 4."),
    ].join("\n"),
  },
];
