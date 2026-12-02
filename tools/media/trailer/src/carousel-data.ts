import type { CarouselFood } from "./carousel-foods";
import type { Accent } from "./carousel-slide";

/** A real app frame for the last slide: `clip` is a recording under public/, `at` the second to grab. */
export type AppFrame = { clip: string; at: number };

export type CarouselSlideData =
  | { kind: "hook"; text: string; size?: number; sub?: string; foods: readonly CarouselFood[] }
  /** One pick or fact: a title, one food (3D) or a product photo, and at most one number in `stat`. */
  | { kind: "item"; kicker?: string; title: string; titleSize?: number; food?: CarouselFood; photo?: string; stat: string; statSize?: number; accent: Accent; note?: string }
  | { kind: "pair"; title: string; titleSize?: number; left: { food: CarouselFood; label: string }; right: { food: CarouselFood; label: string }; stat: string; statSize?: number; accent: Accent; note?: string }
  /** The last slide: a real app screenshot in the bezel and a question for the comments. */
  | { kind: "app"; text: string; screenshot: string; question: string; credit?: string };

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

export const CAROUSELS: readonly Carousel[] = [
  {
    id: "chick-fil-a-protein",
    dir: "2026-12-03-1200",
    slides: [
      { kind: "hook", text: "What should you order at Chick-fil-A?", sub: "High-protein picks that still feel like a treat", foods: ["grilledNuggets", "chickenSandwich", "wrap"] },
      { kind: "item", kicker: "Chick-fil-A", title: "Grilled Nuggets", food: "grilledNuggets", stat: "38 g protein", accent: "protein", note: "Get the big size. The most protein for the fewest calories here." },
      { kind: "item", kicker: "Chick-fil-A", title: "Egg White Grill", food: "sausageSandwich", stat: "27 g protein", accent: "protein", note: "Grilled chicken and egg whites. A breakfast that counts." },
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
];
