/** `instant` beats are fully drawn on their first frame instead of revealing word by word. */
export type Beat = { from: number; to: number; text: string; size: number; instant?: boolean };

/** A 3D food under the hook question, only when it is the food the video is about. */
export type HookFood = "chickenSandwich" | "oatmeal";

export type FeatureVideo = {
  id: string;
  composition: string;
  durationSeconds: number;
  caption: string;
  hook: Beat & { food?: HookFood };
  answer: Beat;
  app: { from: number; to: number; clip: string; label: string; access: "Free" | "Pro" };
};

/** The hook question is whole on frame 1. */
const HOOK = { from: 0, to: 2.9, instant: true } as const;

/** Every clip is 6 s; `scripts/prepare-feature-clips.ts` cuts them to this length. */
const APP = { from: 3, to: 9 } as const;

/** The answer stays up until the end card has faded in over it (the card starts 2.5 s before the end). */
const ANSWER = { from: 9.15, to: 12.9 } as const;

/** All feature-video copy, captions, clip slots, and timings live here. */
export const FEATURE_VIDEOS: readonly FeatureVideo[] = [
  {
    id: "restaurant-menus",
    composition: "FeatureVideo1",
    durationSeconds: 14.9,
    caption: "Is this Chick-fil-A sandwich high protein?\nChick-fil-A lists 29 g of protein for its Chicken Sandwich (chick-fil-a.com/nutrition-allergens).\nMACROS is free on the App Store\n#MACROSapp #nutrition #protein #foodtracking",
    hook: { ...HOOK, text: "Is this Chick-fil-A sandwich high protein?", size: 96, food: "chickenSandwich" },
    app: { ...APP, clip: "screens/feature-videos/restaurant-menus.mp4", label: "Restaurant menus", access: "Free" },
    answer: { ...ANSWER, text: "29 g protein.", size: 150 },
  },
  {
    id: "recent-foods",
    composition: "FeatureVideo2",
    durationSeconds: 14.9,
    caption: "Typing the same breakfast every day?\nYour recent foods are one tap away.\nMACROS is free on the App Store\n#MACROSapp #mealprep #nutrition #foodtracking",
    hook: { ...HOOK, text: "Typing the same breakfast every day?", size: 100, food: "oatmeal" },
    app: { ...APP, clip: "screens/feature-videos/recent-foods.mp4", label: "Recent foods", access: "Free" },
    answer: { ...ANSWER, text: "One tap.", size: 170 },
  },
  {
    id: "home-screen-widgets",
    composition: "FeatureVideo3",
    durationSeconds: 14.9,
    caption: "Check your protein without opening an app?\nA Home Screen widget keeps your progress in view.\nMACROS is free on the App Store\n#MACROSapp #widgets #protein #nutrition",
    hook: { ...HOOK, text: "Check your protein without opening an app?", size: 112 },
    app: { ...APP, clip: "screens/feature-videos/home-screen-widgets.mp4", label: "Home Screen widgets", access: "Free" },
    answer: { ...ANSWER, text: "Calories and protein, at a glance.", size: 112 },
  },
  {
    id: "nutrition-insights",
    composition: "FeatureVideo4",
    durationSeconds: 14.9,
    caption: "Are you actually hitting your protein?\nSee your weekly protein.\nMACROS is free on the App Store\n#MACROSapp #protein #nutrition #health",
    hook: { ...HOOK, text: "Are you actually hitting your protein?", size: 116 },
    app: { ...APP, clip: "screens/feature-videos/nutrition-insights.mp4", label: "Nutrition insights", access: "Pro" },
    answer: { ...ANSWER, text: "See your weekly protein.", size: 128 },
  },
  {
    id: "weight-trends",
    composition: "FeatureVideo5",
    durationSeconds: 14.9,
    caption: "Is the scale going up, or is it just water?\nWatch the trend, not one weigh-in.\nMACROS is free on the App Store\n#MACROSapp #weighttrend #nutrition #wellness",
    hook: { ...HOOK, text: "Is the scale going up, or is it just water?", size: 108 },
    app: { ...APP, clip: "screens/feature-videos/weight-trends.mp4", label: "Weight trends", access: "Pro" },
    answer: { ...ANSWER, text: "Watch the trend, not one weigh-in.", size: 108 },
  },
  {
    id: "meal-photo-scanning",
    composition: "FeatureVideo6",
    durationSeconds: 14.9,
    caption: "How many calories are on this plate?\nReview a meal photo estimate before you log it.\nMACROS is free on the App Store\n#MACROSapp #mealtracking #nutrition #food",
    hook: { ...HOOK, text: "How many calories are on this plate?", size: 116 },
    app: { ...APP, clip: "screens/owner/meal-photo.mp4", label: "Meal photo scanning", access: "Pro" },
    answer: { ...ANSWER, text: "Review the estimate before you log it.", size: 104 },
  },
  {
    id: "streaks",
    composition: "FeatureVideo7",
    durationSeconds: 14.9,
    caption: "Do you keep losing your streak?\nA flex day keeps it going.\nMACROS is free on the App Store\n#MACROSapp #habits #nutrition #consistency",
    hook: { ...HOOK, text: "Do you keep losing your streak?", size: 124 },
    app: { ...APP, clip: "screens/feature-videos/streaks.mp4", label: "Streaks", access: "Free" },
    answer: { ...ANSWER, text: "A flex day keeps it going.", size: 124 },
  },
  {
    id: "sharing",
    composition: "FeatureVideo8",
    durationSeconds: 14.9,
    caption: "Can friends see your progress without seeing your food?\nShare progress. Keep food private.\nMACROS is free on the App Store\n#MACROSapp #nutrition #accountability #wellness",
    hook: { ...HOOK, text: "Can friends see your progress without seeing your food?", size: 100 },
    app: { ...APP, clip: "screens/feature-videos/sharing.mp4", label: "Sharing", access: "Pro" },
    answer: { ...ANSWER, text: "Share progress. Keep food private.", size: 112 },
  },
];
