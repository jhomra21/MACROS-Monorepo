import type { Carousel } from "./carousel-data";
import { OFF_LABEL_CREDIT } from "./carousel-notes";

/** Dec 25 third-slot carousels: slide 3 is the real MACROS camera reading a real photo and landing on the post's sourced number. */

const FDC = "https://fdc.nal.usda.gov/food-details";

const OFF = "https://world.openfoodfacts.org/product";

const FERRERO_LOGO = { brand: "ferreroRocher" } as const;

const TWIZZLERS_LOGO = { brand: "twizzlers" } as const;

/** Captions: the search phrase first, one plain line, 3 to 5 hashtags, then a question for the comments. */
const caption = (search: string, line: string, hashtags: string, question: string) => [search, line, hashtags, question].join("\n");

/** Slide 3's source line: a still from the real MACROS camera, captured for these posts. */
const CAMERA_STILL = (what: string) =>
  `Slide 3 is a real MACROS camera capture (origin/main c179cb7f, Debug, MACROS_UI_FIXTURE=1 demo data, MACROS_FIXTURE_PRO=1, status bar 9:41), captured 2026-12-12 on the iPhone 17e simulator by a temporary, uncommitted UI test. ${what}`;

export const DEC25_CAROUSELS: readonly Carousel[] = [
  {
    id: "ferrero-rocher-serving",
    dir: "2026-12-25-0800-ferrero-rocher-serving",
    slides: [
      { kind: "hook", text: "Counting calories? Read the Ferrero Rocher serving size first", size: 104, brand: FERRERO_LOGO },
      { kind: "hook", text: "The gold box goes around. Nobody counts.", size: 104, images: [{ image: "off-0009800120246.jpg" }, { image: "wm-ferrero-rocher-pair.jpg" }] },
      { kind: "app", text: "Scan the label before the box opens", screenshot: "ferrero-label-scan.png", credit: OFF_LABEL_CREDIT },
      { kind: "item", kicker: "The label's serving", title: "2 pieces", photo: { image: "wm-ferrero-rocher-single.jpg" }, stat: "150 calories", accent: "carbs", note: "That's the whole serving." },
      { kind: "item", kicker: "A small handful", title: "4 pieces", photo: { image: "wm-ferrero-rocher-pair.jpg" }, stat: "300 calories", accent: "carbs", note: "Easy to grab without thinking." },
      { kind: "item", kicker: "Half a 12-piece box", title: "6 pieces", photo: { image: "off-0009800120246.jpg", caption: "A bigger box shown" }, stat: "450 calories", accent: "fat", note: "One Christmas movie's worth." },
      { kind: "item", kicker: "The whole 12-piece box", title: "12 pieces", photo: { image: "off-0009800120246.jpg", caption: "A bigger box shown" }, stat: "900 calories", accent: "fat", note: "Over a whole day, it adds up quietly." },
      { kind: "hook", text: "Enjoy them. Just count every piece.", size: 104, images: [{ image: "wm-ferrero-rocher-single.jpg" }, { image: "wm-ferrero-rocher-pair.jpg" }] },
    ],
    caption: caption(
      "Ferrero Rocher serving size",
      "The label's serving is 2 pieces (25 g) for 150 calories. 4 pieces is 300, 6 is 450 and 12 is 900. Numbers are from the Ferrero Rocher Nutrition Facts label.",
      "#FerreroRocher #ChristmasCandy #CalorieDeficit #ServingSize #MACROSapp",
      "How many do you usually have?",
    ),
    sources: [
      { item: "Ferrero Rocher Fine Hazelnut Chocolates, 2 pieces (25 g), label photo", value: "150 cal per serving, 6 servings per container", url: `${OFF}/0009800120635` },
      { item: "Same, 4 pieces (2 servings)", value: "2 x 150 = 300 cal", url: `${OFF}/0009800120635` },
      { item: "Same, 6 pieces (3 servings)", value: "3 x 150 = 450 cal", url: `${OFF}/0009800120635` },
      { item: "Same, 12 pieces (6 servings)", value: "6 x 150 = 900 cal", url: `${OFF}/0009800120635` },
    ],
    notes: [
      "Every number comes from one Ferrero Rocher Nutrition Facts label photo on Open Food Facts (barcode 0009800120635, image nutrition_en.5, https://images.openfoodfacts.org/images/products/000/980/012/0635/nutrition_en.5.full.jpg, Open Food Facts contributors, CC BY-SA): 6 servings, serving size 2 pieces (25 g), 150 calories, total fat 11 g, total carb. 12 g, protein 2 g. Piece counts are whole servings (2 pieces each), so each number is 150 times the servings; the labelled box holds 6 servings, so 12 pieces, which slides 6 and 7 call the 12-piece box. The box photo (barcode 0009800120246) is a bigger box and its card says so. Product photos are Open Food Facts and Wikimedia Commons (owner and licence under Images).",
      CAMERA_STILL("It opens the camera, taps the shutter, and the Debug build's MACROS_FIXTURE_CAMERA_CAPTURE_IMAGE hook hands the shutter that label photo, because the simulator has no camera. The label scan read 150 kcal and fat 11 g. The test typed the name (Ferrero Rocher) and, in Edit details, the label's own serving (2 pieces, 25 g), carbs (12 g) and protein (2 g), which the scan had not read from the two-column label. The card reads Ferrero Rocher, 150 kcal, 1 serving of 2 pieces (25 g), the label's number."),
    ].join("\n"),
  },
  {
    id: "movie-night-snack-redo",
    dir: "2026-12-25-1200-movie-night-snack-redo",
    slides: [
      { kind: "hook", text: "Christmas movie night snack redo: same couch, fewer calories", size: 116 },
      { kind: "hook", text: "Christmas movies on repeat. Snacks on repeat too.", size: 100, images: [{ image: "off-0027000623176.jpg" }, { image: "off-0040000004325.jpg" }] },
      { kind: "app", text: "Scan the box before the movie", screenshot: "popcorn-label-scan.png", credit: OFF_LABEL_CREDIT },
      { kind: "pair", title: "The usual run", left: { image: "off-0027000623176.jpg", label: "Movie theater butter popcorn" }, right: { image: "off-0040000004325.jpg", label: "Peanut M&M's share bag", brand: "mms" }, stat: "690 calories", accent: "fat", note: "One mini bag and the whole share bag." },
      { kind: "item", kicker: "Swap 1", title: "Light butter popcorn", photo: { image: "off-0027000623183.jpg" }, stat: "100 calories", accent: "protein", note: "Still a whole bag of popcorn." },
      { kind: "item", kicker: "Swap 2: three twists", title: "Twizzlers", brand: TWIZZLERS_LOGO, photo: { image: "off-0034000560028.jpg" }, stat: "110 calories", accent: "protein", note: "Something sweet that lasts a while." },
      { kind: "pair", title: "The redo run", left: { image: "off-0027000623183.jpg", label: "Light butter popcorn" }, right: { image: "off-0034000560028.jpg", label: "Twizzlers twists", brand: "twizzlers" }, stat: "210 calories", accent: "protein", note: "Same as the old popcorn alone." },
      { kind: "hook", text: "Same couch. Same movie. Lighter snacks.", size: 104, images: [{ image: "off-0027000623183.jpg" }, { image: "off-0034000560028.jpg" }] },
    ],
    caption: caption(
      "movie night snacks low calorie",
      "The usual: a mini bag of movie theater butter popcorn (210) and a share bag of Peanut M&M's (480), 690 calories. The redo: a light butter popcorn mini bag (100) and 3 Twizzlers twists (110), 210 calories. Numbers are from each package's Nutrition Facts label.",
      "#MovieNight #ChristmasMovies #HealthySnacks #CalorieDeficit #MACROSapp",
      "What's your movie night snack?",
    ),
    sources: [
      { item: "Orville Redenbacher's Movie Theater Butter mini bags, 1 bag (42.5 g) unpopped, label photo", value: "210 cal", url: `${OFF}/0027000623176` },
      { item: "Peanut M&M's share size (3.27 oz), 1/3 pack (31 g), 3 servings, label photo", value: "160 cal per serving, so the whole pack is 3 x 160 = 480 cal", url: `${OFF}/0040000004325` },
      { item: "The usual run: 1 popcorn mini bag + 1 Peanut M&M's share bag", value: "210 + 480 = 690 cal", url: `${OFF}/0040000004325` },
      { item: "Orville Redenbacher's SmartPop! Butter mini bags, 1 bag (33 g) unpopped, label photo", value: "100 cal", url: `${OFF}/0027000623183` },
      { item: "Twizzlers Twists (strawberry), 3 pieces (34 g), label photo", value: "110 cal", url: `${OFF}/0034000560028` },
      { item: "The redo run: 1 SmartPop! mini bag + 3 Twizzlers twists", value: "100 + 110 = 210 cal", url: `${OFF}/0034000560028` },
    ],
    notes: [
      "Every number was read off each product's Nutrition Facts label photo on Open Food Facts, not the database fields: Movie Theater Butter mini bag nutrition_en.33 (210 per bag; the database field says 200, the label photo says 210), Peanut M&M's share size nutrition_en.25 (3 servings, 160 per 1/3 pack), SmartPop! Butter mini bag nutrition_en.53 (100 per bag), Twizzlers nutrition_en.34 (110 per 3 pieces). Product photos are each product's Open Food Facts front photo (owner and licence under Images). The slides call the popcorn \"movie theater butter popcorn\" and \"light butter popcorn\" without the Orville Redenbacher's name, because no current Orville Redenbacher's logo from the brand's site (orville.com returns 403 to scripted requests) or Wikimedia Commons was available; the packages in the photos carry the brand. \"Same as the old popcorn alone\": the redo run (210) equals the usual popcorn mini bag (210).",
      CAMERA_STILL("It opens the camera, taps the shutter, and the Debug build's MACROS_FIXTURE_CAMERA_CAPTURE_IMAGE hook hands the shutter the SmartPop! Butter label photo (Open Food Facts barcode 0027000623183, nutrition_en.53, https://images.openfoodfacts.org/images/products/002/700/062/3183/nutrition_en.53.full.jpg, Open Food Facts contributors, CC BY-SA), because the simulator has no camera. The label scan read 100 kcal per serving. The test typed the name (Light butter popcorn) and, in Edit details, the label's own serving (1 bag, 33 g), protein (3 g), carbs (22 g) and fat (2 g), which the scan had not read from the two-column label. The card reads Light butter popcorn, 100 kcal, 1 bag (33 g), the label's number."),
    ].join("\n"),
  },
  {
    id: "christmas-cookies-calories",
    dir: "2026-12-25-1830-christmas-cookies-calories",
    slides: [
      { kind: "hook", text: "On a deficit? Christmas cookies cost more than you think", size: 116 },
      { kind: "hook", text: "The cookie tray never seems to empty.", size: 104, images: [{ image: "wm-iced-tree-cookies.jpg" }, { image: "wm-molasses-cookie.jpg" }, { image: "wm-shortbread-fingers.jpg" }] },
      { kind: "app", text: "Snap the cookie. See the number.", screenshot: "cookie-meal-photo.png" },
      { kind: "item", kicker: "One large iced cookie", title: "Iced sugar cookie", photo: { image: "wm-iced-tree-cookies.jpg" }, stat: "273 calories", accent: "carbs", note: "The icing adds up." },
      { kind: "item", kicker: "One large cookie", title: "Molasses cookie", photo: { image: "wm-molasses-cookie.jpg" }, stat: "194 calories", accent: "carbs", note: "Spiced and chewy, not light." },
      { kind: "item", kicker: "One large cookie", title: "Peanut butter blossom", photo: { image: "wm-pb-blossom.jpg" }, stat: "214 calories", accent: "fat", note: "The chocolate on top counts too." },
      { kind: "item", kicker: "One large cookie", title: "Shortbread", photo: { image: "wm-shortbread-fingers.jpg" }, stat: "231 calories", accent: "fat", note: "Mostly butter, so it's dense." },
      { kind: "hook", text: "Enjoy the cookies. Just count each one.", size: 104, images: [{ image: "wm-pb-blossom.jpg" }, { image: "wm-iced-tree-cookies.jpg" }, { image: "wm-molasses-cookie.jpg" }] },
    ],
    caption: caption(
      "christmas cookies calories",
      "One large cookie each: an iced sugar cookie is 273 calories, a molasses cookie 194, a peanut butter blossom 214 and shortbread 231. Numbers are from USDA FoodData Central for its large cookie size.",
      "#ChristmasCookies #HolidayBaking #CalorieDeficit #WeightLoss #MACROSapp",
      "Which cookie is your favorite?",
    ),
    sources: [
      { item: "Cookie, butter or sugar, with icing or filling other than chocolate (FNDDS, FDC 2707979), 1 large (63 g, FDC portion)", value: "433 kcal per 100 g, so 272.8 cal, shown as 273", url: `${FDC}/2707979/nutrients` },
      { item: "Cookie, molasses (FNDDS, FDC 2707942), 1 large (45 g, FDC portion)", value: "430 kcal per 100 g, so 193.5 cal, shown as 194", url: `${FDC}/2707942/nutrients` },
      { item: "Cookie, peanut butter, with chocolate (FNDDS, FDC 2707953), 1 large (45 g, FDC portion)", value: "475 kcal per 100 g, so 213.75 cal, shown as 214", url: `${FDC}/2707953/nutrients` },
      { item: "Cookie, shortbread (FNDDS, FDC 2707964), 1 large (45 g, FDC portion)", value: "514 kcal per 100 g, so 231.3 cal, shown as 231", url: `${FDC}/2707964/nutrients` },
    ],
    notes: [
      "Home-baked cookies are unbranded, so every value is USDA FoodData Central FNDDS 2021-2023 (published 2024-10-31, per 100 g, read from the FDC survey-food bulk CSV download on 2026-12-12), scaled by FDC's own \"1 large\" portion for that food and rounded to the nearest calorie. A peanut butter blossom is FNDDS's peanut butter cookie with chocolate; the iced sugar cookie is FNDDS's butter or sugar cookie with non-chocolate icing (its large portion is 63 g, the others' 45 g). Photos are Wikimedia Commons photos of each cookie (owner and licence under Images); they show the food, not the exact size.",
      CAMERA_STILL("It opens the camera and taps Choose a Photo; the Debug build's MACROS_FIXTURE_CAMERA_IMAGE hook hands that button the peanut butter blossom photo (wm-pb-blossom.jpg, Famartin, CC BY-SA 4.0, under Images), because the simulator's Photos picker cannot be scripted. Production Meal Photo named it Peanut butter blossom cookie and matched it to USDA FNDDS Cookie, peanut butter, with chocolate (475 kcal per 100 g); the amount was set to 45 g (FDC's large cookie), and the card reads 214 kcal, the number on slide 6."),
    ].join("\n"),
  },
];
