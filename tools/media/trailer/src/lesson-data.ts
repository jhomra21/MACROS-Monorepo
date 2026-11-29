/**
 * Every number in the 15-second lesson videos. Foods come from USDA FoodData Central (SR Legacy, per 100 g, as returned by the
 * FDC API on 2026-11-25); menu items come from the product nutrition pages on starbucks.com (US menu, fetched 2026-11-25).
 * Nothing here is estimated: grams per 200 kcal and protein per 100 kcal are derived below with plain arithmetic.
 */

// ---------------------------------------------------------------- video 1: same 200 calories

export type SameCalorieFood = {
  kind: "strawberries" | "rice" | "peanutButter";
  name: string;
  /** Per 100 g from FDC. */
  kcal100: number;
  protein100: number;
  /** FoodData Central ID and page: https://fdc.nal.usda.gov/food-details/<fdcId>/nutrients */
  fdcId: number;
};

export const SAME_KCAL = 200;

/** Strawberries, rice and peanut butter only: three shapes keep the size gap readable. */
export const SAME_CALORIE_FOODS: readonly SameCalorieFood[] = [
  { kind: "strawberries", name: "Strawberries", kcal100: 32, protein100: 0.67, fdcId: 167762 },
  { kind: "rice", name: "Cooked white rice", kcal100: 130, protein100: 2.69, fdcId: 168878 },
  { kind: "peanutButter", name: "Peanut butter", kcal100: 598, protein100: 22.2, fdcId: 172470 },
];

/** Grams that give 200 kcal, and the protein in that portion. */
export const sameCaloriePortion = (food: SameCalorieFood) => {
  const grams = (SAME_KCAL / food.kcal100) * 100;

  return { grams: Math.round(grams), protein: Math.round(((food.protein100 * grams) / 100) * 10) / 10 };
};

// ---------------------------------------------------------------- video 2: Starbucks breakfast

export type StarbucksItem = {
  kind: "croissant" | "sandwichSausage" | "sandwichBacon" | "wrap" | "eggBites";
  /** Official menu name. */
  name: string;
  kcal: number;
  protein: number;
  /** Product id: https://www.starbucks.com/menu/product/<id>/single/nutrition */
  id: number;
};

/** Ranked worst to best by protein per 100 kcal. The best of the 23 US breakfast-menu items checked is the egg bites (7.1). */
export const STARBUCKS_RANKED: readonly StarbucksItem[] = [
  { kind: "croissant", name: "Butter Croissant", kcal: 250, protein: 5, id: 1033 },
  { kind: "sandwichSausage", name: "Sausage, Cheddar & Egg Sandwich", kcal: 480, protein: 18, id: 367 },
  { kind: "sandwichBacon", name: "Bacon, Gouda & Egg Sandwich", kcal: 360, protein: 18, id: 369 },
  { kind: "wrap", name: "Spinach, Feta & Egg White Wrap", kcal: 290, protein: 20, id: 371 },
  { kind: "eggBites", name: "Egg White & Roasted Red Pepper Egg Bites", kcal: 170, protein: 12, id: 2122117 },
];

export const proteinPer100 = (item: { kcal: number; protein: number }) => (item.protein / item.kcal) * 100;

// ---------------------------------------------------------------- video 3: protein bar

/** A generic protein bar with the label values logged in the scan recording. Atwater factors: protein 4, carbs 4, fat 9 kcal per gram. */
export const PEAK_BAR = { kcal: 200, protein: 20, carbs: 20, fat: 7 } as const;

export const BAR_SOURCES = [
  { key: "protein", label: "Protein", grams: PEAK_BAR.protein, factor: 4 },
  { key: "carbs", label: "Carbs", grams: PEAK_BAR.carbs, factor: 4 },
  { key: "fat", label: "Fat", grams: PEAK_BAR.fat, factor: 9 },
] as const;

export const sourceKcal = (source: (typeof BAR_SOURCES)[number]) => source.grams * source.factor;

/** 20 g per 200 kcal. */
export const BAR_PROTEIN_PER_100 = (PEAK_BAR.protein / PEAK_BAR.kcal) * 100;

export const HIGH_PROTEIN_PER_100 = 10;
