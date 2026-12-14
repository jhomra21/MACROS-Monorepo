import type { Carousel } from "./carousel-data";
import { hookCandidates } from "./carousel-notes";

/** Dec 27 carousels: slide 3 is MACROS Meal Photo reading the chain's own product image and landing on that chain's menu entry. */

const BK = "https://bk-use1-prod.sites.rbictg.com/nutrition/nutrition.pdf";

/** tacobell.com/nutrition/info embeds Taco Bell's Nutritionix calculator; each product page lists the same calories. */
const TB = "https://www.tacobell.com/nutrition/info";

const TB_TABLE = "https://www.nutritionix.com/taco-bell/menu/premium";

const BURGER_KING = { brand: "burgerKing" } as const;

const TACO_BELL = { brand: "tacoBell" } as const;

const END = { kind: "end", cta: "MACROS is free on the App Store" } as const;

/** Captions: the hook-style title first, one plain line with the numbers and source, 5 hashtags, then a question for the comments. */
const caption = (title: string, line: string, hashtags: string, question: string) => [title, line, hashtags, question].join("\n");

/** Slide 3's source line: Meal Photo on the chain's own image, captured for these posts. */
const MEAL_PHOTO = (what: string) =>
  `Slide 3 is a real MACROS capture (origin/main 02637561, Debug, MACROS_UI_FIXTURE=1 demo data, MACROS_FIXTURE_PRO=1, status bar 9:41, production food search and Meal Photo, read-only), captured 2026-12-14 on the media iPhone 18 Pro Max simulator by a temporary, uncommitted UI test. It opens the camera and taps Choose a Photo; the Debug build's MACROS_FIXTURE_CAMERA_IMAGE hook hands that button the chain's own product image (padded or cropped to the camera's frame, no pixels of the food changed), because the simulator's Photos picker cannot be scripted. ${what}`;

export const DEC27_CAROUSELS: readonly Carousel[] = [
  {
    id: "burger-king-protein",
    dir: "2026-12-27-0800-burger-king-protein",
    slides: [
      { kind: "hook", text: "Order with me at Burger King for 40g of protein", size: 116, brand: BURGER_KING },
      { kind: "item", kicker: "The usual", title: "Whopper", brand: BURGER_KING, photo: { image: "bk-whopper.png" }, stat: "670 calories", accent: "carbs" },
      { kind: "app", text: "Snap it before you order", screenshot: "bk-fries-meal-photo.jpg", credit: "Photo read by the app: Image: Burger King" },
      { kind: "item", title: "Bacon Double Cheeseburger", brand: BURGER_KING, photo: { image: "bk-bacon-double-cheeseburger.png" }, stat: "27 g protein", accent: "protein" },
      { kind: "item", title: "Chicken Nuggets", brand: BURGER_KING, photo: { image: "bk-6-nuggets.png" }, stat: "13 g protein", accent: "protein", note: "The six-piece." },
      { kind: "item", title: "Small Fries", brand: BURGER_KING, photo: { image: "bk-small-fries.png" }, stat: "300 calories", accent: "carbs", note: "Want fries? Go small." },
      { kind: "hook", text: "The order: 40g of protein.", size: 112, images: [{ image: "bk-bacon-double-cheeseburger.png" }, { image: "bk-6-nuggets.png" }] },
      END,
    ],
    caption: caption(
      "Order with me at Burger King for 40g of protein",
      "Bacon Double Cheeseburger 27 g of protein (440 calories) plus 6-piece Chicken Nuggets 13 g (290 calories): 40 g. A Whopper is 670 calories with 31 g; small fries are 300 calories. Numbers are from Burger King's USA nutrition information.",
      "#BurgerKing #HighProtein #FastFood #WeightLoss #MACROSapp",
      "Where should I order next?",
    ),
    sources: [
      { item: "Whopper Sandwich", value: "670 cal, 31 g protein", url: BK },
      { item: "Bacon Double Cheeseburger", value: "27 g protein, 440 cal", url: BK },
      { item: "Chicken Nuggets, 6 pc", value: "13 g protein (290 cal)", url: BK },
      { item: "The order, protein", value: "27 + 13 = 40 g (730 cal)", url: BK },
      { item: "French Fries, small (shown in the app frame on slide 3)", value: "300 cal", url: BK },
    ],
    notes: [
      "All values are from Burger King USA Nutrition Information (the PDF bk.com links, dated November 2022, fetched 2026-12-14 from https://bk-use1-prod.sites.rbictg.com/nutrition/nutrition.pdf), the same numbers as MACROS's Burger King menu data (retrieved 2026-11-27): Whopper Sandwich 670 cal and 31 g protein, Bacon Double Cheeseburger 440 cal and 27 g, Chicken Nuggets 6pc 290 cal and 13 g, French Fries small 300 cal. The hook's 40 g is the order on slides 4 and 5 (27 + 13). Slide 6 adds no protein to the 40 g.",
      MEAL_PHOTO("Production Meal Photo said \"Looks like Burger King French Fries\" and listed Burger King's own entries: French Fries - Small, Burger King, 1 item, 300 kcal (slide 6's number) and French Fries - Medium, 370 kcal. The image read is Burger King's Regular Fries image from its menu (https://cdn.sanity.io/images/czqk28jt/prod_bk_us/15e5c87dfb045fffe4fc116a8680e2a01c22e3cd-870x570.png), padded with white to 870 x 1300. Meal Photo on Burger King's Whopper, Double Cheeseburger and nugget images returned generic estimates (651 kcal for the Whopper) with no Burger King match on 2026-12-14, so the fries image is the camera path that lands on a Burger King entry."),
      "Photos are Burger King's own product images from its US menu (owner and URL under Images); the slides name the brand and carry its logo (Wikimedia Commons, Burger King 2020 logo, public domain). Raising Cane's was the first choice for an unused chain, but raisingcanes.com blocks scripted requests and a real browser (\"There has been an error accessing the page\", 2026-12-14) and the Internet Archive holds only the page shell, so its numbers could not be checked against the chain's page; Subway, Wendy's, Jersey Mike's, KFC, Wingstop and Sweetgreen have no menu in MACROS's restaurant data, so Meal Photo cannot land on their entries.",
      hookCandidates([
        "H1: Order with me at Burger King for 40g of protein (chosen: M4 identification, the Burger King customer who wants protein. 2-second test: audience, people ordering at Burger King; tension, protein at a burger chain; specific promise, 40 g; payoff, slides 4 and 5 give 27 g and 13 g, slide 7 totals the order at 40g)",
        "H1: Order with me at Burger King on a deficit",
        "H11: The lazy way to get 40g of protein at Burger King",
        "H19: Don't make this mistake when you order at Burger King",
        "H17: Nobody told me this about Burger King nuggets",
        "H8: It's 670 calories. This one is 440 at Burger King",
        "H21: There's one reason your Burger King order isn't high protein",
        "H5: If Burger King is the only stop, order this",
        "H20: If you're on a deficit and at Burger King, read this",
        "H16: Whopper or bacon double cheeseburger: which has more protein per calorie?",
      ]),
    ].join("\n"),
  },
  {
    id: "taco-bell-order-redo",
    dir: "2026-12-27-1200-taco-bell-order-redo",
    slides: [
      { kind: "hook", text: "Counting calories? Taco Bell order redo: same place, fewer calories", size: 92, brand: TACO_BELL },
      { kind: "hook", text: "A Crunchwrap and nachos feel like a snack. They aren't.", size: 96, images: [{ image: "tb-crunchwrap-supreme.jpg" }, { image: "tb-nachos-bellgrande.jpg" }] },
      { kind: "app", text: "Snap your usual before you order", screenshot: "tb-crunchwrap-meal-photo.jpg", credit: "Photo read by the app: Image: Taco Bell" },
      { kind: "item", kicker: "The usual", title: "Crunchwrap Supreme", brand: TACO_BELL, photo: { image: "tb-crunchwrap-supreme.jpg" }, stat: "530 calories", accent: "fat" },
      { kind: "item", kicker: "The usual", title: "Nachos BellGrande", brand: TACO_BELL, photo: { image: "tb-nachos-bellgrande.jpg" }, stat: "730 calories", accent: "fat", note: "With beef." },
      { kind: "hook", text: "The usual: 1,260 calories.", size: 112, images: [{ image: "tb-crunchwrap-supreme.jpg" }, { image: "tb-nachos-bellgrande.jpg" }] },
      { kind: "item", kicker: "The redo", title: "Crunchy Tacos", brand: TACO_BELL, photo: { image: "tb-crunchy-taco.jpg" }, stat: "340 calories", accent: "protein", note: "Two of them." },
      { kind: "item", kicker: "The redo", title: "Chips and Nacho Cheese Sauce", brand: TACO_BELL, photo: { image: "tb-chips-nacho-cheese.jpg" }, stat: "220 calories", accent: "protein", note: "Still nachos." },
      { kind: "hook", text: "The redo: 560 calories.", size: 112, images: [{ image: "tb-crunchy-taco.jpg" }, { image: "tb-chips-nacho-cheese.jpg" }] },
      END,
    ],
    caption: caption(
      "Counting calories? Taco Bell order redo: same place, fewer calories",
      "The usual: Crunchwrap Supreme (530) and Nachos BellGrande with beef (730), 1,260 calories. The redo: 2 Crunchy Tacos (170 each) and Chips and Nacho Cheese Sauce (220), 560 calories. Numbers are from Taco Bell's nutrition information.",
      "#TacoBell #CalorieDeficit #FastFood #WeightLoss #MACROSapp",
      "What's your usual Taco Bell order?",
    ),
    sources: [
      { item: "Crunchwrap Supreme (shown in the app frame on slide 3)", value: "530 cal", url: TB },
      { item: "Nachos BellGrande, beef", value: "730 cal", url: TB },
      { item: "The usual, total", value: "530 + 730 = 1,260 cal", url: TB },
      { item: "Crunchy Taco, 2", value: "2 x 170 = 340 cal", url: TB },
      { item: "Chips and Nacho Cheese Sauce", value: "220 cal", url: TB },
      { item: "The redo, total", value: "340 + 220 = 560 cal", url: TB },
    ],
    notes: [
      `Values are from Taco Bell's nutrition information: tacobell.com/nutrition/info embeds Taco Bell's Nutritionix calculator (${TB_TABLE}, read 2026-12-14): Crunchwrap Supreme 530 cal, Nachos BellGrande - Beef 730, Crunchy Taco 170, Chips and Nacho Cheese Sauce 220. Each tacobell.com product page lists the same calories (https://www.tacobell.com/food/specialties/crunchwrap-supreme 530, /food/nachos/nachos-bellgrande 730, /food/tacos/crunchy-taco 170, /food/nachos/chips-and-nacho-cheese-sauce 220, read 2026-12-14), and MACROS's Taco Bell menu data (retrieved 2026-11-27) carries the same four values. The redo keeps the same cravings (crunchy beef taco, chips with cheese) at the same chain.`,
      MEAL_PHOTO("Production Meal Photo matched it to Taco Bell Crunchwrap Supreme: 530 kcal, P 15, C 74, F 20 (slide 4's number). The image read is Taco Bell's own Crunchwrap Supreme image from tacobell.com (https://www.tacobell.com/images/22362_crunchwrap_supreme_1400x800.jpg), cropped to its centre 900 x 800. Meal Photo on Taco Bell's Nachos BellGrande, Chicken Quesadilla, Cantina Chicken Soft Taco and Cantina Chicken Bowl images returned generic estimates on 2026-12-14, so slide 3 shows the Crunchwrap."),
      "Photos are Taco Bell's own product images from tacobell.com (owner and URL under Images), with the Taco Bell logo beside each item name. The hook and recap slides keep one number each.",
      hookCandidates([
        "H3: Counting calories? Taco Bell order redo: same place, fewer calories (chosen: M1 curiosity gap, the redo's total is hidden until slide 9. 2-second test: audience, people counting calories, in the first two words; tension, their usual Taco Bell run; specific promise, the same place for fewer calories; payoff, 1,260 against 560)",
        "H3: Taco Bell order redo: same cravings, half the calories",
        "H8: It's 1,260 calories. This one is 560 at Taco Bell",
        "H19: Don't make this mistake when you order at Taco Bell",
        "H17: Nobody told me this about a Crunchwrap Supreme",
        "H6: I don't care how small it looks, count the nachos",
        "H21: There's one reason your Taco Bell run blows your day",
        "H5: If Taco Bell is tonight's plan, order this",
        "H11: The lazy way to eat Taco Bell on a deficit",
        "H20: If you're on a deficit and love Taco Bell, read this",
      ]),
    ].join("\n"),
  },
];
