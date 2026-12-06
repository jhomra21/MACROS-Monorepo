import React from "react";
import { Img, staticFile } from "remotion";
import { mealTotals, type Ingredient, type Meal } from "./carousel-data-f8";
import { IMAGES } from "./product-images";

/** The F8 recipe card's light field, sampled from the dish photos' backdrop so each dish sits on it without a seam. */
export const MEAL_BACKGROUND = "#F5F8F9";

const TEXT = "#111317";

const MUTED = "#5F6670";

/** The app's macro hues, darkened to read on white. */
const MACRO_INK = { protein: "#1570E0", carbs: "#C96F00", fat: "#D02E66" } as const;

/** TikTok's photo-mode safe area: x 120-940, y 200-1480; the card uses x 140-940. */
const COLUMN = { left: 140, width: 800 };

const DISH = { size: 640, top: 470 };

/** Chip photos keep one height whatever the chip count, so four or five chips end above the credit line. */
const ROW = { top: 1130, gap: 12, photoHeight: 136 };

const Macro: React.FC<{ letter: string; grams: number; color: string }> = ({ letter, grams, color }) =>
  <span style={{ marginLeft: 34 }}><span style={{ color, fontWeight: 700 }}>{letter}</span> {grams} g</span>;

/** A white chip with the ingredient's real photo (or its name, where no free photo shows it), its name and its grams. */
const IngredientChip: React.FC<{ ingredient: Ingredient; width: number }> = ({ ingredient: { food, grams }, width }) => {
  const photo = { width: width - 24, height: ROW.photoHeight };

  return <div style={{ width, background: "#fff", borderRadius: 26, padding: 12, boxSizing: "border-box", display: "flex", flexDirection: "column", alignItems: "center",
    boxShadow: "0 6px 18px rgba(17, 19, 23, 0.10)" }}>
    {food.photo
      ? <Img src={staticFile(`carousel/${food.photo}`)} style={{ ...photo, borderRadius: 16, objectFit: "cover" }} />
      : <div style={{ ...photo, borderRadius: 16, background: "#EEF1F4", display: "flex", alignItems: "center", justifyContent: "center",
        textAlign: "center", fontSize: 34, fontWeight: 700, lineHeight: 1.05, color: TEXT, padding: 8, boxSizing: "border-box" }}>{food.name}</div>}
    <div style={{ marginTop: 10, height: 56, display: "flex", alignItems: "center", textAlign: "center", fontSize: 25, fontWeight: 700, lineHeight: 1.08, color: TEXT }}>{food.photo && food.name}</div>
    <div style={{ fontSize: 30, fontWeight: 700, color: MACRO_INK.protein }}>{grams} g</div>
  </div>;
};

/** The photo credits under the row; sources.md has the full table. */
const credits = (ingredients: readonly Ingredient[]) => [...new Set(ingredients.flatMap(({ food }) => food.photo ? [food.photo] : []))]
  .map((file) => `${IMAGES[file].owner} (${IMAGES[file].license})`).join(", ");

/** FDC's cooked entries are weighed cooked; the rest as bought. */
const cookedNote = (ingredients: readonly Ingredient[]) => {
  const cooked = ingredients.flatMap(({ food }) => food.cooked ? [food.name.toLowerCase()] : []);

  return cooked.length > 0 ? `Weighed cooked: ${cooked.join(", ")}. ` : "";
};

/** One meal: name in caps, its macros on one line, the dish centred, then a row of its ingredients with grams (formats.md F8). */
export const MealSlide: React.FC<{ meal: Meal }> = ({ meal }) => {
  const { kcal, protein, carbs, fat } = mealTotals(meal);
  const count = meal.ingredients.length;
  const chip = (COLUMN.width - ROW.gap * (count - 1)) / count;

  return <>
    <div style={{ position: "absolute", left: COLUMN.left, top: 215, width: COLUMN.width, height: 170, display: "flex", alignItems: "flex-end", justifyContent: "center",
      textAlign: "center", textWrap: "balance", fontSize: meal.title.length > 18 ? 74 : 88, fontWeight: 700, lineHeight: 1, letterSpacing: "-0.02em", color: TEXT, textTransform: "uppercase" }}>
      {meal.title}
    </div>
    <div style={{ position: "absolute", left: COLUMN.left, top: 400, width: COLUMN.width, textAlign: "center", fontSize: 44, fontWeight: 500, color: TEXT, whiteSpace: "nowrap" }}>
      <span style={{ fontWeight: 700 }}>{kcal} kcal</span>
      <Macro letter="P" grams={protein} color={MACRO_INK.protein} />
      <Macro letter="C" grams={carbs} color={MACRO_INK.carbs} />
      <Macro letter="F" grams={fat} color={MACRO_INK.fat} />
    </div>
    <div style={{ position: "absolute", left: 540 - DISH.size / 2, top: DISH.top, width: DISH.size, height: DISH.size }}>
      <Img src={staticFile(`carousel/${meal.dish}`)} style={{ width: "100%", height: "100%", objectFit: "cover",
        maskImage: "radial-gradient(circle at 50% 50%, #000 62%, transparent 71%)" }} />
      <div style={{ position: "absolute", right: 18, bottom: 22, padding: "5px 12px", borderRadius: 999, background: "rgba(17, 19, 23, 0.55)", color: "#fff", fontSize: 20, fontWeight: 500 }}>AI image</div>
    </div>
    <div style={{ position: "absolute", left: COLUMN.left, top: ROW.top, width: COLUMN.width, display: "flex", gap: ROW.gap, alignItems: "stretch" }}>
      {meal.ingredients.map((ingredient) => <IngredientChip key={ingredient.food.fdc} ingredient={ingredient} width={chip} />)}
    </div>
    <div style={{ position: "absolute", left: COLUMN.left, top: 1405, width: COLUMN.width, height: 72, display: "flex", alignItems: "flex-end", justifyContent: "center",
      textAlign: "center", textWrap: "balance", fontSize: 17, fontWeight: 500, lineHeight: 1.25, color: MUTED }}>
      {cookedNote(meal.ingredients)}Macros: USDA FoodData Central. Ingredient photos, Wikimedia Commons: {credits(meal.ingredients)}
    </div>
  </>;
};
