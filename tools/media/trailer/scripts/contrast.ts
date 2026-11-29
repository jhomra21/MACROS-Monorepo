// Prints WCAG contrast ratios for the trailer's near-black text on each colour field.
import { COLORS } from "../src/shots.ts";
import { INK, STYLE } from "../src/styles.ts";

const channel = (v: number) => (v /= 255) <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4;

const luminance = (hex: string) => {
  const [r, g, b] = [1, 3, 5].map((i) => channel(parseInt(hex.slice(i, i + 2), 16)));

  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
};

const ratio = (a: string, b: string) => {
  const [hi, lo] = [luminance(a), luminance(b)].sort((x, y) => y - x);

  return (hi + 0.05) / (lo + 0.05);
};

for (const [name, color] of Object.entries(COLORS)) {
  console.log(`${name} ${color}: text ${STYLE.text} ${ratio(STYLE.text, color).toFixed(2)}:1, white ${ratio("#FFFFFF", color).toFixed(2)}:1`);
}

const tipFields = {
  "tip orange background": "#FF9F0A",
  "tip protein highlight": "#007AFF",
  "tip carbs highlight": "#FF9F0A",
  "tip fat highlight": "#EF4F87",
};

for (const [name, color] of Object.entries(tipFields)) {
  const contrast = ratio(STYLE.text, color);
  console.log(`${name} ${color}: near-black text ${contrast.toFixed(2)}:1 (AA ${contrast >= 4.5 ? "PASS" : "FAIL"})`);

  if (contrast < 4.5) throw new Error(`${name} fails WCAG AA for normal text`);
}

const darkOutline = ratio("#0A0A0C", "#FFFFFF");

const dimmedLabelPaper = "#757575";

const dimmedLabelText = ratio("#000000", dimmedLabelPaper);

const proteinResult = ratio("#FFFFFF", "#0054AD");

const carbsPillText = ratio("#FFFFFF", "#9C4A00");

console.log(`tip printed black text on dimmed paper ${dimmedLabelPaper}: ${dimmedLabelText.toFixed(2)}:1 (AA ${dimmedLabelText >= 4.5 ? "PASS" : "FAIL"})`);

console.log(`tip white result text on blue ${proteinResult.toFixed(2)}:1 (AA ${proteinResult >= 4.5 ? "PASS" : "FAIL"})`);

console.log(`tip white carbs text on dark orange ${carbsPillText.toFixed(2)}:1 (AA ${carbsPillText >= 4.5 ? "PASS" : "FAIL"})`);

if (dimmedLabelText < 4.5 || proteinResult < 4.5 || carbsPillText < 4.5) throw new Error("Tip text fails WCAG AA");

for (const [name, color] of Object.entries(COLORS)) {
  const highlightText = ratio(STYLE.text, color);
  console.log(`tip ${name} highlight with near-black text ${highlightText.toFixed(2)}:1 (AA ${highlightText >= 4.5 ? "PASS" : "FAIL"})`);

  if (highlightText < 4.5) throw new Error(`Tip ${name} highlight fails text contrast`);
}

console.log(`tip black highlight outline on white label: ${darkOutline.toFixed(2)}:1 (non-text ${darkOutline >= 3 ? "PASS" : "FAIL"})`);

if (darkOutline < 3) throw new Error("Tip highlight outline fails non-text contrast");

for (const [name, color] of Object.entries({ text: INK.text, muted: INK.muted, protein: INK.protein, carbs: INK.carbs, fat: INK.fat })) {
  const onStudio = ratio(color, "#050609");
  const onPanel = ratio(color, INK.panel);
  console.log(`lesson ${name} ${color}: dark studio ${onStudio.toFixed(2)}:1, label panel ${onPanel.toFixed(2)}:1 (AA ${Math.min(onStudio, onPanel) >= 4.5 ? "PASS" : "FAIL"})`);

  if (Math.min(onStudio, onPanel) < 4.5) throw new Error(`Lesson text ${name} fails WCAG AA`);
}

const endCardText = ratio(STYLE.text, "#FF9F0A");

console.log(`lesson end card near-black on #FF9F0A: ${endCardText.toFixed(2)}:1 (AA ${endCardText >= 4.5 ? "PASS" : "FAIL"})`);

if (endCardText < 4.5) throw new Error("Lesson end card text fails WCAG AA");
