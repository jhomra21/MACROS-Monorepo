import { COLORS } from "./shots";

export type FoodProduct = {
  rank: number;
  name: string;
  image: string;
  numbers: string;
  serving: string;
};

export type FoodSwapItem = { chain: string; name: string; image: string; calories: number; protein: number };

export type FoodSlideData =
  | { kind: "cover"; headline: string; headlineSize?: number; images: string[]; chains?: string[]; color: string }
  | { kind: "product"; product: FoodProduct; color: string }
  | { kind: "swap"; chain: string; usual: FoodSwapItem; better: FoodSwapItem; color: string }
  | { kind: "end"; intro: string; color: string }
  /** The last slide of a carousel that shows a real app capture, then the call to action as its last line. */
  | { kind: "app"; headline: string; cta: string; image: string; color: string };

export type FoodSet = {
  slug: string;
  title: string;
  slides: FoodSlideData[];
  caption: string;
  hashtags: string[];
  servingFontSize: number;
};

const ring = [COLORS.protein, COLORS.carbs, COLORS.fat];

const swap = (chain: string, name: string, image: string, calories: number, protein: number): FoodSwapItem =>
  ({ chain, name, image, calories, protein });

const swapSlides = (items: [FoodSwapItem, FoodSwapItem][], colorAt: number): FoodSlideData[] =>
  items.map(([usual, better], index) => {
    if (usual.chain !== better.chain) throw new Error(`Swap must stay within one chain: ${usual.name} / ${better.name}`);

    return { kind: "swap", chain: usual.chain, usual, better, color: ring[(colorAt + index) % ring.length] };
  });

function makeSwapSet(n: number, slug: string, title: string, headline: string, pairs: [FoodSwapItem, FoodSwapItem][], intro: string, caption: string, hashtags: string[]): FoodSet {
  const slides: FoodSlideData[] = [
    { kind: "cover", headline, images: pairs.slice(0, 4).map(([usual]) => usual.image), chains: pairs.slice(0, 4).map(([usual]) => usual.chain), color: ring[(n - 1) % ring.length] },
    ...swapSlides(pairs, n),
    { kind: "end", intro, color: ring[(n + pairs.length) % ring.length] },
  ];

  return { slug, title, slides, caption, hashtags, servingFontSize: 34 };
}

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

const targetFinds = [
  product(1, "Chobani Zero Sugar Vanilla Greek Yogurt", "tg-chobani-zero-sugar.png", "60 cal · 12 g protein", "per 5.3 oz (150 g) cup · 20 g protein per 100 cal"),
  product(2, "Premier Protein Vanilla Shake", "tg-premier-vanilla.png", "160 cal · 30 g protein", "per 11 fl oz shake · 18.8 g protein per 100 cal"),
  product(3, "Good Culture Simply Cottage Cheese, 2%", "tg-goodculture-cottage-cheese.png", "90 cal · 14 g protein", "per 1/2 cup (110 g) · 15.6 g protein per 100 cal"),
  product(4, "siggi's Vanilla Nonfat Skyr", "tg-siggis-vanilla.png", "110 cal · 16 g protein", "per 5.3 oz (150 g) cup · 14.5 g protein per 100 cal"),
  product(5, "Quest BBQ Protein Chips", "tg-quest-bbq.png", "140 cal · 19 g protein", "per 1 bag (32 g) · 13.6 g protein per 100 cal"),
  product(6, "Kodiak Maple & Brown Sugar Oatmeal Power Cup", "tg-kodiak-oatmeal.png", "230 cal · 14 g protein", "per 1 cup · 6.1 g protein per 100 cal"),
];

const lowCalSnacks = [
  product(1, "Kirkland Signature Chunk Chicken Breast", "01-kirkland-canned-chicken-front.jpg", "60 cal · 13 g protein", "per 2 oz · 21.7 g protein per 100 cal"),
  product(2, "Chomps Original Turkey Stick", "sn-chomps-turkey.jpg", "80 cal · 12 g protein", "per 1 stick (1.15 oz) · 15 g protein per 100 cal"),
  product(3, "Chomps Chomplings Original Turkey Mini Stick", "sn-chomplings-turkey.jpg", "35 cal · 5 g protein", "per 1 mini stick (0.5 oz) · 14.3 g protein per 100 cal"),
  product(4, "Frigo Cheese Heads Light String Cheese", "sn-frigo-light-string-cheese.png", "50 cal · 6 g protein", "per 1 stick · 12 g protein per 100 cal"),
  product(5, "Mini Babybel Reduced Fat Cheese", "sn-babybel-light.png", "50 cal · 5 g protein", "per 1 piece (20 g) · 10 g protein per 100 cal"),
];

function makeSet(n: number, slug: string, title: string, headline: string, products: FoodProduct[], intro: string, caption: string, hashtags: string[], servingFontSize = 40): FoodSet {
  const slides: FoodSlideData[] = [
    { kind: "cover", headline, images: products.slice(0, 4).map(({ image }) => image), color: ring[(n - 1) % ring.length] },
    ...products.map((item, i): FoodSlideData => ({ kind: "product", product: item, color: ring[(n + i) % ring.length] })),
    { kind: "end", intro, color: ring[(n + products.length) % ring.length] },
  ];

  return { slug, title, slides, caption, hashtags, servingFontSize };
}

/** A frame of the real scan recording (the product card over the camera view), cut by render-food-slides.ts. */
export const APP_SCAN_FRAME = "app-scan-frame.png";

const APP_CTA = "MACROS is free on the App Store";

/** Speaks to the viewer on the cover and swaps the closing ad slide for the app scanning a snack, with the call to action last. */
function viewerFirst(set: FoodSet, coverHeadline: string, appHeadline: string): FoodSet {
  const [cover, ...rest] = set.slides;
  const last = rest[rest.length - 1];

  if (cover.kind !== "cover" || last.kind !== "end") throw new Error(`Unexpected slide order in ${set.slug}`);

  return {
    ...set,
    slides: [
      { ...cover, headline: coverHeadline, headlineSize: 88 },
      ...rest.slice(0, -1),
      { kind: "app", headline: appHeadline, cta: APP_CTA, image: APP_SCAN_FRAME, color: last.color },
    ],
  };
}

export const FOOD_SETS: FoodSet[] = [
  makeSet(1, "costco-protein-finds", "Costco protein finds", "8 Costco finds with the most protein per calorie",
    [tuna, kirklandChicken, davidBar, oikosShake, oikosYogurt, edamame, proteinBar, beefStick],
    "Scan any label. MACROS does the math.",
    "8 Costco finds ranked by protein per 100 calories. Every number is per serving, from the package's Nutrition Facts label. Save this for your next Costco run.",
    ["#Costco", "#CostcoFinds", "#HighProtein", "#ProteinSnacks", "#MACROSapp"], 34),
  makeSet(2, "fast-food-protein", "Fast-food protein orders", "4 fast-food orders ranked by protein per calorie", fastFood,
    "Log your order in seconds. Works offline.",
    "4 fast-food orders ranked by protein per 100 calories, from each chain's own nutrition info. Sauces and drinks not included. Save this for your next drive-thru.",
    ["#FastFood", "#HighProtein", "#CalorieDeficit", "#ChickFilA", "#MACROSapp"]),
  makeSet(3, "snacks-150-cal", "Snacks 150 cal or less", "5 snacks, 150 cal or less, with 10 g+ protein", snacks,
    "Weigh it, log it, done.",
    "5 snacks with 10 g or more protein for 150 calories or less. Numbers are per serving, from each package's Nutrition Facts label. Save this for later.",
    ["#HighProteinSnacks", "#LowCalorieSnacks", "#CalorieDeficit", "#ProteinSnacks", "#MACROSapp"]),
  makeSet(4, "costco-protein-finds-2", "Costco protein finds, part 2", "6 Costco finds with best protein per calorie", [
    product(1, "Core Power Chocolate Protein Shake", "c2-core-power-costco-1.jpg", "230 cal · 42 g protein", "14 fl oz · 18.3 g protein per 100 cal"),
    product(2, "Prevail Original Turkey Jerky", "c2-prevail-turkey-front.jpg", "80 cal · 12 g protein", "1 oz · 15 g protein per 100 cal"),
    product(3, "Chomps Chomplings Turkey Mini Stick", "c2-chomplings-turkey-1.jpg", "35 cal · 5 g protein", "1 mini stick · 14.3 g protein per 100 cal"),
    product(4, "Chomps Original Beef Stick", "c2-chomps-beef-front.jpg", "100 cal · 10 g protein", "1 stick · 10 g protein per 100 cal"),
    product(5, "Catalina Crunch Cinnamon Toast Cereal", "c2-catalina-costco-1.jpg", "150 cal · 11 g protein", "1/2 cup · 7.3 g protein per 100 cal"),
    product(6, "Wilde Buffalo Chicken Protein Chips", "c2-wilde-costco-1.jpg", "160 cal · 10 g protein", "25 chips · 6.3 g protein per 100 cal"),
  ], "Scan a label or barcode. No account needed.",
  "6 Costco finds ranked by protein per 100 calories. Nutrition comes from package labels or the brands' own nutrition pages. Save this for your next Costco run.",
  ["#Costco", "#CostcoFinds", "#HighProtein", "#CostcoSnacks", "#MACROSapp"], 34),
  makeSet(5, "starbucks-protein", "Starbucks protein orders", "6 Starbucks picks by protein per calorie", [
    product(1, "Vanilla Protein Latte", "sb-vanilla-protein-latte.jpg", "310 cal · 27 g protein", "Grande, 16 fl oz · 8.7 g per 100 cal"),
    product(2, "Egg White & Roasted Red Pepper Egg Bites", "sb-egg-white-pepper-bites.jpg", "170 cal · 12 g protein", "1 serving, 130 g · 7.1 g per 100 cal"),
    product(3, "Spinach, Feta & Egg White Wrap", "sb-spinach-feta-wrap.jpg", "290 cal · 20 g protein", "1 wrap, 159 g · 6.9 g per 100 cal"),
    product(4, "Turkey Bacon, Cheddar & Egg White Sandwich", "sb-turkey-bacon-sandwich.jpg", "260 cal · 17 g protein", "1 sandwich, 142 g · 6.5 g per 100 cal"),
    product(5, "Bacon & Gruyère Egg Bites", "sb-bacon-gruyere-bites.jpg", "300 cal · 19 g protein", "1 serving, 130 g · 6.3 g per 100 cal"),
    product(6, "Potato, Cheddar & Chive Bakes", "sb-potato-cheddar-bakes.jpg", "240 cal · 12 g protein", "1 serving, 130 g · 5 g per 100 cal"),
  ], "No account needed. Your food log stays on device.",
  "6 Starbucks orders ranked by protein per 100 calories. Numbers are from Starbucks' official nutrition pages for the stated serving or drink size. Save this for your next coffee run.",
  ["#Starbucks", "#StarbucksOrders", "#HighProtein", "#CoffeeRun", "#MACROSapp"], 34),
  makeSet(6, "chipotle-protein", "Chipotle protein orders", "6 Chipotle orders ranked by protein per calorie", [
    product(1, "High Protein Cup, Chicken", "cp-chicken-cup-crop.png", "180 cal · 32 g protein", "1 cup · 17.8 g protein per 100 cal"),
    product(2, "Double High Protein Bowl", "cp-double-protein-bowl-crop.png", "760 cal · 81 g protein", "as listed · 10.7 g protein per 100 cal"),
    product(3, "Double High Protein Burrito", "cp-double-protein-burrito-crop.png", "840 cal · 79 g protein", "as listed · 9.4 g protein per 100 cal"),
    product(4, "High Protein-High Fiber Bowl", "cp-high-fiber-bowl-crop.png", "540 cal · 46 g protein", "as listed · 8.5 g protein per 100 cal"),
    product(5, "High Protein Taco", "cp-high-protein-taco-crop.png", "190 cal · 15 g protein", "1 taco · 7.9 g protein per 100 cal"),
    product(6, "High Protein-Low Calorie Bowl", "cp-low-calorie-bowl-crop.png", "470 cal · 36 g protein", "as listed · 7.7 g protein per 100 cal"),
  ], "Log your meal offline. Your food stays on device.",
  "6 Chipotle High Protein Menu picks ranked by protein per 100 calories. Calories and protein are listed on Chipotle's official menu page. Save this for your next order.",
  ["#Chipotle", "#ChipotleOrder", "#HighProtein", "#FastFood", "#MACROSapp"], 34),
  makeSwapSet(7, "fast-food-swaps", "Fast-food swaps", "Same chain, fewer calories", [
    [swap("Chick-fil-A", "Chicken Sandwich", "cut-sw-cfa-original-sandwich.png", 420, 29), swap("Chick-fil-A", "12-ct Grilled Nuggets", "cut-sw-cfa-grilled-nuggets.png", 200, 38)],
    [swap("Starbucks", "Bacon Sausage Egg Wrap", "cut-sw-starbucks-bacon-sausage-wrap.png", 640, 27), swap("Starbucks", "Egg Bites + Protein Latte", "cut-sw-starbucks-breakfast-combo.png", 480, 39)],
    [swap("Chipotle", "Double Protein Burrito", "cut-cp-double-protein-burrito.png", 840, 79), swap("Chipotle", "Double Protein Bowl", "cut-cp-double-protein-bowl.png", 760, 81)],
    [swap("McDonald's", "McChicken", "cut-tg-mcd-mcchicken.png", 390, 14), swap("McDonald's", "Cheeseburger", "cut-tg-mcd-cheeseburger.png", 300, 15)],
    [swap("Chick-fil-A", "Spicy Chicken Sandwich", "cut-sw-cfa-spicy-sandwich.png", 450, 28), swap("Chick-fil-A", "Grilled Chicken Sandwich", "cut-sw-cfa-grilled-sandwich.png", 390, 28)],
  ], "Compare the full order, then log what you chose.",
  "Five chain-official swaps across four chains, each with fewer calories and at least as much protein. Starbucks compares one wrap with two egg bites plus one Grande Vanilla Protein Latte; all other comparisons are per entrée. Values use each chain's published nutrition info.",
  ["#FastFood", "#FastFoodSwaps", "#FoodSwaps", "#NutritionFacts", "#MACROSapp"]),
  viewerFirst(makeSet(8, "target-protein-finds", "Target protein finds", "6 Target finds ranked by protein per 100 calories", targetFinds, "Scan the label, then log the serving you actually ate.",
  "6 protein finds to look for at Target, ranked by protein per 100 calories. Nutrition and product photos come from official brand pages; Target search links are included for availability checks. Save this for your next Target run.",
  ["#TargetFinds", "#TargetHaul", "#HighProtein", "#ProteinSnacks", "#MACROSapp"], 34),
  "Your Target run is missing these protein snacks", "Scan any snack. Log it in seconds."),
  viewerFirst(makeSet(9, "snacks-100-cal", "Protein snacks under 100 calories", "5 snacks, 100 calories or less, ranked by protein", lowCalSnacks, "Keep the serving on screen. Log what you ate.",
  "5 snacks at 100 calories or less, ranked by protein per 100 calories. Numbers are for the stated serving; check your package because flavors and sizes can differ.",
  ["#LowCalorieSnacks", "#HighProteinSnacks", "#ProteinPerCalorie", "#SnackIdeas", "#MACROSapp"], 34),
  "Hungry at 3 pm? These are under 100 calories", "Scan any snack. Log it in seconds."),
];
