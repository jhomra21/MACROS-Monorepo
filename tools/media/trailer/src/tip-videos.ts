export type TipBeat = {
  id: string;
  duration: number;
  headline: string;
  detail?: string;
  image?: string;
  zoom?: boolean;
  highlight?: "serving" | "package" | "macros" | "calories";
};

export type TipVideo = {
  id: string;
  title: string;
  beats: TipBeat[];
};

export const TIP_VIDEOS: TipVideo[] = [
  {
    id: "wrong-column",
    title: "You're reading the wrong column.",
    beats: [
      { id: "hook", duration: 1.7, headline: "You're reading the wrong column." },
      { id: "label", duration: 2.2, headline: "One bag. Two calorie totals.", image: "v-wilde-225-label-panel.jpg", zoom: true },
      { id: "serving", duration: 3.25, headline: "Per serving: 160 calories", detail: "25 chips · 30 g", image: "v-wilde-225-label-panel.jpg", zoom: true, highlight: "serving" },
      { id: "package", duration: 4.05, headline: "Per bag: 345 calories", detail: "About 2 servings per bag", image: "v-wilde-225-label-panel.jpg", zoom: true, highlight: "package" },
      { id: "takeaway", duration: 2.1, headline: "Match the column to what you ate." },
    ],
  },
  {
    id: "label-calories-449",
    title: "Why label calories don't add up.",
    beats: [
      { id: "hook", duration: 1.7, headline: "Why label calories don't add up." },
      { id: "label", duration: 4.45, headline: "Per serving", detail: "10 g protein · 8 g carbs · 10 g fat", image: "v-wilde-225-label-panel.jpg" },
      { id: "math", duration: 5.8, headline: "10 × 4 + 8 × 4 + 10 × 9 = 162", detail: "4-4-9 estimate", image: "v-wilde-225-label-panel.jpg", highlight: "macros" },
      { id: "printed", duration: 5.65, headline: "Estimate: 162 kcal. Label: 160 kcal.", detail: "Above 50, calories round to nearest 10.", image: "v-wilde-225-label-panel.jpg", highlight: "calories" },
      { id: "takeaway", duration: 1.7, headline: "Log the label's calorie number." },
    ],
  },
  {
    id: "protein-for-muscle",
    title: "How much protein to build muscle?",
    beats: [
      { id: "hook", duration: 2.1, headline: "How much protein to build muscle?" },
      { id: "range", duration: 6.2, headline: "Exercise protein range" },
      { id: "example", duration: 7.65, headline: "Example" },
      { id: "caveat", duration: 1.7, headline: "It's a range, not a rule." },
    ],
  },
];
