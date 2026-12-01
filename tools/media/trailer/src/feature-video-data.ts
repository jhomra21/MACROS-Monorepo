/** `instant` beats are fully drawn on their first frame instead of revealing word by word. */
export type Beat = { from: number; to: number; text: string; size: number; instant?: boolean };

/** A 3D food under the hook question, only when it is the food the video is about. */
export type HookFood = "chickenSandwich" | "oatmeal" | "burgerFries";

export type FeatureVideo = {
  /** The outcome the video sells; output files are `outcome-<n>-<id>`. */
  id: string;
  composition: string;
  durationSeconds: number;
  caption: string;
  hook: Beat & { food?: HookFood };
  answer: Beat;
  app: { from: number; to: number; clip: string };
};

/** The hook question is whole on frame 1; it (and any food) leaves over the 0.4 s before `to` while the phone rises (2.6-3.1 s). */
const HOOK = { from: 0, to: 2.95, instant: true } as const;

/** Every clip is 6 s; `scripts/prepare-feature-clips.ts` cuts them to this length. It plays once the phone has landed, before the phone leaves (9.1-9.5 s). */
const APP = { from: 3.1, to: 9.1 } as const;

/** The answer starts as the phone sinks and leaves exactly while the end card fades in over it (12.4-12.8 s; the card starts 2.5 s before the end). */
const ANSWER = { from: 9.3, to: 12.8 } as const;

/** All feature-video copy, captions, clip slots, and timings live here. */
export const FEATURE_VIDEOS: readonly FeatureVideo[] = [
  {
    id: "eating-out",
    composition: "FeatureVideo1",
    durationSeconds: 14.9,
    caption: "Losing weight but still eating out?\nLook up the restaurant meal and see its calories and protein before you order.\nMACROS is free on the App Store\n#WeightLoss #CalorieDeficit #HighProtein #Macros #MACROSapp",
    hook: { ...HOOK, text: "Losing weight but still eating out?", size: 104, food: "chickenSandwich" },
    app: { ...APP, clip: "screens/feature-videos/restaurant-menus.mp4" },
    answer: { ...ANSWER, text: "See calories and protein before you order.", size: 108 },
  },
  {
    id: "one-tap",
    composition: "FeatureVideo2",
    durationSeconds: 14.9,
    caption: "Tracking takes too long to stick with?\nThe meals you eat all the time are waiting, so logging one is a single tap.\nMACROS is free on the App Store\n#HealthyHabits #WeightLoss #FitnessJourney #Macros #MACROSapp",
    hook: { ...HOOK, text: "Tracking takes too long to stick with?", size: 104, food: "oatmeal" },
    app: { ...APP, clip: "screens/feature-videos/recent-foods.mp4" },
    answer: { ...ANSWER, text: "Log your usual meals in one tap.", size: 120 },
  },
  {
    id: "widgets",
    composition: "FeatureVideo3",
    durationSeconds: 14.9,
    caption: "Want to know where you stand before dinner?\nYour calories and macros sit on your Home Screen, no need to open the app.\nMACROS is free on the App Store\n#WeightLoss #CalorieDeficit #HealthyHabits #Macros #MACROSapp",
    hook: { ...HOOK, text: "Want to know where you stand before dinner?", size: 112 },
    app: { ...APP, clip: "screens/feature-videos/home-screen-widgets.mp4" },
    answer: { ...ANSWER, text: "Calories and macros on your Home Screen.", size: 112 },
  },
  {
    id: "macros",
    composition: "FeatureVideo4",
    durationSeconds: 14.9,
    caption: "Hitting your calories but not your macros?\nSee how your protein, carbs and fat really add up across the week.\nMACROS is free on the App Store\n#FitnessJourney #HighProtein #Macros #CalorieDeficit #MACROSapp",
    hook: { ...HOOK, text: "Hitting your calories but not your macros?", size: 112 },
    app: { ...APP, clip: "screens/feature-videos/nutrition-insights.mp4" },
    answer: { ...ANSWER, text: "See protein, carbs and fat every week.", size: 112 },
  },
  {
    id: "weight-trend",
    composition: "FeatureVideo5",
    durationSeconds: 14.9,
    caption: "Scale went up overnight?\nOne weigh-in jumps around, but the trend line shows your real progress.\nMACROS is free on the App Store\n#WeightLoss #FitnessJourney #CalorieDeficit #HealthyHabits #MACROSapp",
    hook: { ...HOOK, text: "Scale went up overnight?", size: 136 },
    app: { ...APP, clip: "screens/feature-videos/weight-trends.mp4" },
    answer: { ...ANSWER, text: "The trend shows your real progress.", size: 116 },
  },
  {
    id: "meal-photo",
    composition: "FeatureVideo6",
    durationSeconds: 14.9,
    caption: "Don't want to weigh every meal?\nSnap a photo of your plate, check it, and log it.\nMACROS is free on the App Store\n#WeightLoss #HealthyHabits #Macros #CalorieDeficit #MACROSapp",
    hook: { ...HOOK, text: "Don't want to weigh every meal?", size: 120 },
    app: { ...APP, clip: "screens/owner/meal-photo.mp4" },
    answer: { ...ANSWER, text: "Snap your plate and log it.", size: 124 },
  },
  {
    id: "flex-day",
    composition: "FeatureVideo7",
    durationSeconds: 14.9,
    caption: "Fell off after one bad day?\nPlan a flex day and your streak keeps going, so you do too.\nMACROS is free on the App Store\n#HealthyHabits #FitnessJourney #WeightLoss #Macros #MACROSapp",
    hook: { ...HOOK, text: "Fell off after one bad day?", size: 128 },
    app: { ...APP, clip: "screens/feature-videos/streaks.mp4" },
    answer: { ...ANSWER, text: "A flex day keeps you going.", size: 124 },
  },
  {
    id: "friends",
    composition: "FeatureVideo8",
    durationSeconds: 14.9,
    caption: "Want a friend to keep you on track?\nShare your progress with a friend while your food log stays private.\nMACROS is free on the App Store\n#FitnessJourney #HealthyHabits #WeightLoss #Macros #MACROSapp",
    hook: { ...HOOK, text: "Want a friend to keep you on track?", size: 112 },
    app: { ...APP, clip: "screens/feature-videos/sharing.mp4" },
    answer: { ...ANSWER, text: "Share progress. Keep your food private.", size: 112 },
  },
  {
    id: "can-i-eat-this",
    composition: "FeatureVideo9",
    durationSeconds: 14.9,
    caption: "Can I eat this?\nCheck it against your day before you decide.\nMACROS is free on the App Store\n#WeightLoss #CalorieDeficit #HealthyHabits #FastFood #MACROSapp",
    hook: { ...HOOK, text: "Can I eat this?", size: 150, food: "burgerFries" },
    app: { ...APP, clip: "screens/feature-videos/big-mac.mp4" },
    answer: { ...ANSWER, text: "If it fits your day, yes.", size: 128 },
  },
];
