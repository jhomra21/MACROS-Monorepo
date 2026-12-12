import type { Carousel, Source } from "./carousel-data";
import { hookCandidates } from "./carousel-notes";
import type { ImageFile } from "./product-images";

/**
 * F8 "meals for the week": seven home meals from one grocery run. Every macro on screen is computed here from USDA FoodData Central
 * SR Legacy values per 100 g, times the grams listed, divided by 100, summed and rounded to whole numbers (the app's math).
 */

const FDC = "https://fdc.nal.usda.gov/food-details";

type Macros = { kcal: number; protein: number; carbs: number; fat: number };

/**
 * One USDA food: its FDC id and description, values per 100 g, the chip's short name, and a real photo (none: the chip shows the name alone).
 * `cooked` marks entries FDC describes as cooked or baked, so their grams are cooked weights.
 */
type Food = { fdc: number; usda: string; per100: Macros; name: string; photo?: ImageFile; cooked: boolean };

const food = (fdc: number, usda: string, [kcal, protein, carbs, fat]: readonly [number, number, number, number], name: string, photo?: ImageFile): Food =>
  ({ fdc, usda, per100: { kcal, protein, carbs, fat }, name, photo, cooked: /cooked|baked/i.test(usda) });

const FOODS = {
  chicken: food(171477, "Chicken, broilers or fryers, breast, meat only, cooked, roasted", [165, 31.02, 0, 3.57], "Chicken breast", "wm-raw-chicken-slices.jpg"),
  rice: food(168878, "Rice, white, long-grain, regular, enriched, cooked", [130, 2.69, 28.17, 0.28], "White rice", "wm-bowl-of-rice.jpg"),
  broccoli: food(169969, "Broccoli, frozen, chopped, cooked, boiled, drained, without salt", [28, 3.1, 5.35, 0.12], "Broccoli", "wm-broccoli-florets.jpg"),
  oliveOil: food(171413, "Oil, olive, salad or cooking", [884, 0, 0, 100], "Olive oil", "wm-olive-oil-bottle.jpg"),
  turkey: food(171506, "Turkey, Ground, cooked", [203, 27.37, 0, 10.4], "Ground turkey", "wm-ground-turkey.jpg"),
  blackBeans: food(173735, "Beans, black, mature seeds, cooked, boiled, without salt", [132, 8.86, 23.71, 0.54], "Black beans", "wm-black-beans.jpg"),
  salsa: food(174524, "Sauce, salsa, ready-to-serve", [29, 1.52, 6.64, 0.17], "Salsa", "wm-salsa.jpg"),
  cheddar: food(173414, "Cheese, cheddar", [403, 22.87, 3.37, 33.31], "Cheddar", "wm-cheddar.jpg"),
  beef: food(174755, "Beef, ground, 93% lean meat / 7% fat, crumbles, cooked, pan-browned", [209, 28.88, 0, 9.51], "93% lean beef", "wm-ground-beef.jpg"),
  soySauce: food(174277, "Soy sauce made from soy and wheat (shoyu)", [53, 8.14, 4.93, 0.57], "Soy sauce", "wm-soy-sauce.jpg"),
  salmon: food(175168, "Fish, salmon, Atlantic, farmed, cooked, dry heat", [206, 22.1, 0, 12.35], "Salmon", "wm-salmon-fillet.jpg"),
  potato: food(170093, "Potatoes, baked, flesh and skin, without salt", [93, 2.5, 21.15, 0.13], "Potato", "wm-russet-potato.jpg"),
  greenBeans: food(169963, "Beans, snap, green, frozen, cooked, boiled, drained without salt", [28, 1.49, 6.45, 0.17], "Green beans", "wm-green-beans.jpg"),
  tuna: food(173709, "Fish, tuna, light, canned in water, drained solids", [86, 19.44, 0, 0.96], "Canned tuna", "wm-canned-tuna.jpg"),
  pasta: food(169737, "Pasta, cooked, enriched, without added salt", [158, 5.8, 30.86, 0.93], "Pasta", "wm-penne.jpg"),
  peas: food(170017, "Peas, green, frozen, cooked, boiled, drained, without salt", [78, 5.15, 14.26, 0.27], "Peas", "wm-frozen-peas.jpg"),
  greekYogurt: food(170894, "Yogurt, Greek, plain, nonfat", [59, 10.19, 3.6, 0.39], "Greek yogurt", "wm-plain-yogurt.jpg"),
  eggs: food(171287, "Egg, whole, raw, fresh", [143, 12.56, 0.72, 9.51], "Eggs", "wm-eggs-carton.jpg"),
  eggWhites: food(172183, "Egg, white, raw, fresh", [52, 10.9, 0.73, 0.17], "Egg whites"),
  spinach: food(168462, "Spinach, raw", [23, 2.86, 3.63, 0.39], "Spinach", "wm-spinach-leaves.jpg"),
  bread: food(172688, "Bread, whole-wheat, commercially prepared", [252, 12.45, 42.71, 3.5], "Wheat bread", "wm-wheat-bread-slice.jpg"),
  tortilla: food(175037, "Tortillas, ready-to-bake or -fry, flour, refrigerated", [306, 8.2, 49.38, 7.99], "Flour tortilla", "wm-flour-tortillas.jpg"),
  mozzarella: food(170847, "Cheese, mozzarella, part skim milk", [254, 24.26, 2.77, 15.92], "Mozzarella", "wm-mozzarella.jpg"),
  redPepper: food(170108, "Peppers, sweet, red, raw", [26, 0.99, 6.03, 0.3], "Red pepper", "wm-red-bell-pepper.jpg"),
} satisfies Record<string, Food>;

export type Ingredient = { food: Food; grams: number };

/** `dish` is the AI-generated photo of the finished meal under public/carousel/ (owner exception, playbook.md). */
export type Meal = { title: string; dish: string; ingredients: readonly Ingredient[] };

const meal = (title: string, dish: string, ingredients: readonly (readonly [keyof typeof FOODS, number])[]): Meal =>
  ({ title, dish, ingredients: ingredients.map(([key, grams]) => ({ food: FOODS[key], grams })) });

export const MEALS: readonly Meal[] = [
  meal("Chicken rice bowl", "f8-dish-1-chicken-rice-bowl.jpg", [["chicken", 130], ["rice", 150], ["broccoli", 100], ["oliveOil", 5]]),
  meal("Turkey taco bowl", "f8-dish-2-turkey-taco-bowl.jpg", [["turkey", 110], ["blackBeans", 100], ["rice", 100], ["salsa", 60], ["cheddar", 20]]),
  meal("Beef and broccoli", "f8-dish-3-beef-broccoli.jpg", [["beef", 120], ["rice", 150], ["broccoli", 120], ["soySauce", 15]]),
  meal("Salmon and potatoes", "f8-dish-4-salmon-potatoes.jpg", [["salmon", 150], ["potato", 200], ["greenBeans", 100], ["oliveOil", 5]]),
  meal("Tuna pasta salad", "f8-dish-5-tuna-pasta-salad.jpg", [["tuna", 140], ["pasta", 140], ["peas", 80], ["greekYogurt", 100]]),
  meal("Egg scramble and toast", "f8-dish-6-egg-scramble-toast.jpg", [["eggs", 150], ["eggWhites", 150], ["spinach", 30], ["cheddar", 20], ["bread", 64]]),
  meal("Chicken quesadilla", "f8-dish-7-chicken-quesadilla.jpg", [["tortilla", 70], ["chicken", 100], ["mozzarella", 30], ["redPepper", 50], ["salsa", 60]]),
];

/** Unrounded totals: per-100 g value x grams / 100, summed over the ingredients. */
export const exactTotals = ({ ingredients }: Meal): Macros => ingredients.reduce<Macros>((sum, { food: { per100 }, grams }) => ({
  kcal: sum.kcal + per100.kcal * grams / 100,
  protein: sum.protein + per100.protein * grams / 100,
  carbs: sum.carbs + per100.carbs * grams / 100,
  fat: sum.fat + per100.fat * grams / 100,
}), { kcal: 0, protein: 0, carbs: 0, fat: 0 });

/** The whole numbers on the slide. */
export const mealTotals = (meal: Meal): Macros => {
  const { kcal, protein, carbs, fat } = exactTotals(meal);

  return { kcal: Math.round(kcal), protein: Math.round(protein), carbs: Math.round(carbs), fat: Math.round(fat) };
};

const fixed = (value: number) => value.toFixed(2);

const mealSource = (meal: Meal): Source => {
  const exact = exactTotals(meal);
  const shown = mealTotals(meal);

  return {
    item: `${meal.title}: ${meal.ingredients.map(({ food: { name, fdc }, grams }) => `${name} ${grams} g (FDC ${fdc})`).join(", ")}`,
    value: `${shown.kcal} kcal, P ${shown.protein} g, C ${shown.carbs} g, F ${shown.fat} g (exact ${fixed(exact.kcal)} / ${fixed(exact.protein)} / ${fixed(exact.carbs)} / ${fixed(exact.fat)})`,
    url: "Sum of the FDC rows below, per 100 g x grams / 100",
  };
};

const foodSources = (): readonly Source[] => [...new Set(MEALS.flatMap(({ ingredients }) => ingredients.map(({ food }) => food)))].map(({ fdc, usda, per100 }) => ({
  item: `${usda} (FDC ${fdc}), per 100 g`,
  value: `${per100.kcal} kcal, P ${per100.protein} g, C ${per100.carbs} g, F ${per100.fat} g`,
  url: `${FDC}/${fdc}/nutrients`,
}));

const [firstMealCard, ...otherMeals] = MEALS;

const firstMeal = mealTotals(firstMealCard);

export const F8_CAROUSELS: readonly Carousel[] = [
  {
    id: "meals-for-the-week",
    dir: "2026-12-17-1830",
    slides: [
      { kind: "hook", text: "7 high protein meals from a single grocery run", size: 116, images: [{ image: "wm-raw-chicken-slices.jpg" }, { image: "wm-bowl-of-rice.jpg" }, { image: "wm-broccoli-florets.jpg" }] },
      { kind: "meal", meal: firstMealCard },
      // The app is slide 3 (playbook slideshow structure): it shows the first meal logged.
      { kind: "app", text: "Log it once. Done.", screenshot: "f8-chicken-rice-bowl-log.png", credit: "Real MACROS screen" },
      ...otherMeals.map((item) => ({ kind: "meal" as const, meal: item })),
    ],
    caption: [
      "high protein meals for the week",
      "One grocery run, seven meals, with macros from USDA FoodData Central.",
      "Save this for your next grocery run.",
      "#MealPrep #HighProtein #MealPrepIdeas #MACROSapp",
      "Which meal would you make first?",
    ].join("\n"),
    sources: [...MEALS.map(mealSource), ...foodSources()],
    notes: [
      "Every meal's numbers are computed in tools/media/trailer/src/carousel-data-f8.ts: USDA FoodData Central SR Legacy per 100 g x grams / 100, summed, then rounded to whole numbers. Grams are cooked weights for the FDC entries described as cooked or baked (chicken, turkey, beef, salmon, rice, pasta, beans, potato, frozen vegetables), and as bought for the rest; each slide names its cooked ingredients.",
      "Dish photos (slides 2 and 4 to 9, f8-dish-*.jpg): AI-generated with Google Gemini, 2026-12-06 (Google SynthID watermark), owner-approved F8 exception in playbook.md. Each carries an \"AI image\" note on the slide. Ingredient photos are real Wikimedia Commons photos (owner and licence under Images); egg whites had no usable free photo, so that chip shows its name and grams only.",
      `Slide 3 is a real screenshot of MACROS (release/1.3 Debug, MACROS_FIXTURE_PRO=1, demo day, captured 2026-12-06 on an iPhone 17 simulator by a temporary UI test): "Chicken rice bowl" entered manually (1 bowl, 385 g, ${firstMeal.kcal} kcal, P ${firstMeal.protein}, C ${firstMeal.carbs}, F ${firstMeal.fat}) and logged; Today shows it at the top of the list. It stays a manual entry: the bowl's numbers are summed here from USDA values for weighed ingredients, a home meal has no barcode or label, and Meal Photo estimates grams from the photo, so no camera path can show this exact total (checked 2026-12-12).`,
      hookCandidates([
        "M1: 7 high protein meals from a single grocery run (chosen in the 2026-12-06 hook pass: a specific count and a gap, how one run covers a week; replaced \"High protein meals for the whole week\", a topic with no tension)",
        "H20: If you meal prep on Sunday, save this",
        "H11: The lazy way to eat high protein all week",
        "H6: I don't care how busy your week is, make these",
        "H4: Build my high-protein week from one grocery run",
      ]),
    ].join("\n"),
  },
];
