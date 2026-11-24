export type TipBeat = {
  id: string;
  duration: number;
  headline: string;
  detail?: string;
  image?: string;
  zoom?: boolean;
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
      { id: "makeup", duration: 4.1, headline: "Protein, carbs and fat make the calories." },
      { id: "rounding", duration: 2.2, headline: "Labels round. A few calories off is normal." },
      { id: "scan", duration: 3.3, headline: "Scan the label. MACROS logs it." },
      { id: "close-enough", duration: 1.7, headline: "Close enough is the point." },
    ],
  },
  {
    id: "protein-for-muscle",
    title: "How much protein to build muscle?",
    beats: [
      { id: "hook", duration: 1.9, headline: "How much protein to build muscle?" },
      { id: "depends", duration: 4.1, headline: "It depends on your body and how much you move." },
      { id: "training", duration: 2.4, headline: "Training can change your protein needs." },
      { id: "target", duration: 3.2, headline: "MACROS sets your target for you." },
      { id: "caveat", duration: 1.6, headline: "It's a range, not a rule." },
    ],
  },
];
