import { COLORS } from "./shots";

export type FoodProduct = {
  rank: number;
  name: string;
  image: string;
  numbers: string;
  serving: string;
};

export type FoodSlideData =
  | { kind: "cover"; headline: string; images: string[]; color: string }
  | { kind: "product"; product: FoodProduct; color: string }
  | { kind: "end"; intro: string; color: string };

export type FoodSet = {
  slug: string;
  title: string;
  slides: FoodSlideData[];
  caption: string;
  hashtags: string[];
};

const ring = [COLORS.protein, COLORS.carbs, COLORS.fat];

const product = (rank: number, name: string, image: string, numbers: string, serving: string): FoodProduct =>
  ({ rank, name, image, numbers, serving });

const kirklandChicken = product(2, "Kirkland Signature Chunk Chicken Breast", "01-kirkland-canned-chicken-front.jpg", "60 cal · 13 g protein", "per 2 oz · 21.7 g protein per 100 cal");

const tuna = product(1, "Kirkland Signature Albacore Tuna", "02-kirkland-albacore-tuna-front.jpg", "190 cal · 42 g protein", "per 1 can, drained · 22.1 g protein per 100 cal");

const davidBar = product(3, "David Protein Bar", "03-david-protein-bar-front.jpg", "150 cal · 28 g protein", "per 1 bar · 18.7 g protein per 100 cal");

const oikosShake = product(4, "Oikos Pro 30g Protein Shake", "04-oikos-pro-30g-shake-front.jpg", "170 cal · 30 g protein", "per 1 bottle · 17.6 g protein per 100 cal");

const oikosYogurt = product(5, "Oikos Triple Zero Greek Yogurt", "05-oikos-triple-zero-front.jpg", "90 cal · 15 g protein", "per 150 g cup · 16.7 g protein per 100 cal");

const edamame = product(6, "The Only Bean Roasted Edamame", "06-only-bean-edamame-front.jpg", "120 cal · 14 g protein", "per 1/3 cup · 11.7 g protein per 100 cal");

const proteinBar = product(7, "Kirkland Signature Protein Bar", "07-kirkland-protein-bar-front.jpg", "190 cal · 21 g protein", "per 1 bar · 11.1 g protein per 100 cal");

const beefStick = product(8, "Kirkland Signature Grass-Fed Beef Stick", "08-kirkland-beef-stick-front.jpg", "100 cal · 10 g protein", "per 1 stick · 10 g protein per 100 cal");

const fastFood = [
  product(1, "Chick-fil-A Grilled Nuggets, 8 count", "ff-cfa-grilled-nuggets-8ct.jpg", "130 cal · 25 g protein", "no sauce · 19.2 g protein per 100 cal"),
  product(2, "Chick-fil-A Grilled Chicken Sandwich", "ff-cfa-grilled-chicken-sandwich.jpg", "390 cal · 28 g protein", "as served · 7.2 g protein per 100 cal"),
  product(3, "Starbucks Egg White & Roasted Red Pepper Egg Bites", "ff-sbux-egg-white-bites.jpg", "170 cal · 12 g protein", "2 bites · 7.1 g protein per 100 cal"),
  product(4, "Taco Bell Cantina Chicken Bowl", "ff-tb-cantina-chicken-bowl-crop.jpg", "580 cal · 26 g protein", "as served · 4.5 g protein per 100 cal"),
];

const snacks = [
  product(1, "Kirkland Signature Chunk Chicken Breast", "01-kirkland-canned-chicken-front.jpg", "60 cal · 13 g protein", "per 2 oz"),
  product(2, "Oikos Triple Zero Greek Yogurt", "05-oikos-triple-zero-front.jpg", "90 cal · 15 g protein", "per 150 g cup"),
  product(3, "Kirkland Signature Grass-Fed Beef Stick", "08-kirkland-beef-stick-front.jpg", "100 cal · 10 g protein", "per 1 stick"),
  product(4, "The Only Bean Roasted Edamame", "06-only-bean-edamame-front.jpg", "120 cal · 14 g protein", "per 1/3 cup"),
  product(5, "David Protein Bar", "03-david-protein-bar-front.jpg", "150 cal · 28 g protein", "per 1 bar"),
];

function makeSet(n: number, slug: string, title: string, headline: string, products: FoodProduct[], intro: string, caption: string, hashtags: string[]): FoodSet {
  const slides: FoodSlideData[] = [
    { kind: "cover", headline, images: products.slice(0, 4).map(({ image }) => image), color: ring[(n - 1) % ring.length] },
    ...products.map((item, i): FoodSlideData => ({ kind: "product", product: item, color: ring[(n + i) % ring.length] })),
    { kind: "end", intro, color: ring[(n + products.length) % ring.length] },
  ];

  return { slug, title, slides, caption, hashtags };
}

export const FOOD_SETS: FoodSet[] = [
  makeSet(1, "costco-protein-finds", "Costco protein finds", "8 Costco finds with the most protein per calorie",
    [tuna, kirklandChicken, davidBar, oikosShake, oikosYogurt, edamame, proteinBar, beefStick],
    "Scan any label. MACROS does the math.",
    "8 Costco finds ranked by protein per 100 calories. Every number is per serving, from the package's Nutrition Facts label. Save this for your next Costco run.",
    ["#Costco", "#CostcoFinds", "#HighProtein", "#ProteinSnacks", "#MACROSapp"]),
  makeSet(2, "fast-food-protein", "Fast-food protein orders", "4 fast-food orders ranked by protein per calorie", fastFood,
    "Log your order in seconds. Works offline.",
    "4 fast-food orders ranked by protein per 100 calories, from each chain's own nutrition info. Sauces and drinks not included. Save this for your next drive-thru.",
    ["#FastFood", "#HighProtein", "#CalorieDeficit", "#ChickFilA", "#MACROSapp"]),
  makeSet(3, "snacks-150-cal", "Snacks 150 cal or less", "5 snacks, 150 cal or less, with 10 g+ protein", snacks,
    "Weigh it, log it, done.",
    "5 snacks with 10 g or more protein for 150 calories or less. Numbers are per serving, from each package's Nutrition Facts label. Save this for later.",
    ["#HighProteinSnacks", "#LowCalorieSnacks", "#CalorieDeficit", "#ProteinSnacks", "#MACROSapp"]),
];
