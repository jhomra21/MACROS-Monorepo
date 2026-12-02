import type { CarouselFood } from "./carousel-foods";
import type { Accent } from "./carousel-slide";

/** A real app frame for the last slide: `clip` is a recording under public/, `at` the second to grab. */
export type AppFrame = { clip: string; at: number };

export type CarouselSlideData =
  | { kind: "hook"; text: string; size?: number; sub?: string; foods: readonly CarouselFood[] }
  /** One pick or fact: a title, one food (3D) or a product photo, and at most one number in `stat`. */
  | { kind: "item"; kicker?: string; title: string; titleSize?: number; food?: CarouselFood; photo?: string; stat: string; statSize?: number; accent: Accent; note?: string }
  /** `scale` on a side is in model units, so the two foods keep their true size relation. */
  | { kind: "pair"; title: string; titleSize?: number; left: PairSide; right: PairSide; stat: string; statSize?: number; accent: Accent; note?: string }
  /** The last slide: a real app screenshot in the bezel and a question for the comments. */
  | { kind: "app"; text: string; screenshot: string; question: string; credit?: string };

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
  notes?: string;
};

const CFA = "https://www.chick-fil-a.com/menu";

const FDC = "https://fdc.nal.usda.gov/food-details";

export const CAROUSELS: readonly Carousel[] = [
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
  },];
