export type TipBeat = {
  id: string;
  duration: number;
  headline: string;
  detail?: string;
  image?: string;
  imageHeight?: number;
  highlight?: "serving" | "package";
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
      { id: "hook", duration: 2, headline: "You're reading the wrong column." },
      { id: "label", duration: 2, headline: "One bag. Two calorie totals.", image: "v-wilde-225-label-panel.jpg", imageHeight: 910 },
      { id: "serving", duration: 2, headline: "Per serving: 160 calories", detail: "25 chips · 30 g", image: "v-wilde-225-label-panel.jpg", imageHeight: 760, highlight: "serving" },
      { id: "package", duration: 2.5, headline: "Per bag: 345 calories", detail: "About 2 servings per bag", image: "v-wilde-225-label-panel.jpg", imageHeight: 760, highlight: "package" },
      { id: "takeaway", duration: 2, headline: "Match the column to what you ate." },
    ],
  },
  {
    id: "label-calories-449",
    title: "Why label calories don't add up.",
    beats: [
      { id: "hook", duration: 2, headline: "Why label calories don't add up." },
      { id: "label", duration: 2.5, headline: "A real label, per serving", detail: "10 g protein · 8 g carbs · 10 g fat", image: "v-wilde-225-label-panel.jpg", imageHeight: 790 },
      { id: "math", duration: 2.5, headline: "10 × 4 + 8 × 4 + 10 × 9 = 162", detail: "4-4-9 estimate · calories", image: "v-wilde-225-label-panel.jpg", imageHeight: 590 },
      { id: "printed", duration: 2.5, headline: "Label: 160 calories", detail: "Calories above 50 round to the nearest 10.", image: "v-wilde-225-label-panel.jpg", imageHeight: 590 },
      { id: "takeaway", duration: 2.5, headline: "Log the label's calorie number." },
    ],
  },
  {
    id: "protein-for-muscle",
    title: "How much protein to build muscle?",
    beats: [
      { id: "hook", duration: 2, headline: "How much protein to build muscle?" },
      { id: "range", duration: 3, headline: "1.4–2.0 g/kg each day", detail: "A range for most people who exercise" },
      { id: "example", duration: 3, headline: "Example: 176 lb = 80 kg", detail: "80 × 1.6 = 128 g protein per day" },
      { id: "caveat", duration: 2, headline: "It's a range, not a rule." },
    ],
  },
];
