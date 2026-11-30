export type Beat = { from: number; to: number; text: string; size: number };

export type FeatureVideo = {
  id: string;
  composition: string;
  durationSeconds: number;
  caption: string;
  hook: Beat;
  answer: Beat;
  app: { from: number; to: number; clip: string; label: string; access: "Free" | "Pro" };
};

/** All feature-video copy, captions, clip slots, and timings live here. */
export const FEATURE_VIDEOS: readonly FeatureVideo[] = [
  {
    id: "restaurant-menus",
    composition: "FeatureVideo1",
    durationSeconds: 14.9,
    caption: "Is this Chick-fil-A sandwich high protein?\nChick-fil-A lists 29 g of protein for its Chicken Sandwich (chick-fil-a.com/nutrition-allergens).\nMACROS is free on the App Store\n#MACROSapp #nutrition #protein #foodtracking",
    hook: { from: 0, to: 2.8, text: "Is this Chick-fil-A sandwich high protein?", size: 88 },
    app: { from: 3, to: 7.7, clip: "screens/feature-videos/restaurant-menus.mp4", label: "Restaurant menus", access: "Free" },
    answer: { from: 8.15, to: 12.25, text: "29 g protein.", size: 112 },
  },
  {
    id: "recent-foods",
    composition: "FeatureVideo2",
    durationSeconds: 14.9,
    caption: "Typing the same breakfast every day?\nSave a repeat log for a quick add next time.\nMACROS is free on the App Store\n#MACROSapp #mealprep #nutrition #foodtracking",
    hook: { from: 0, to: 2.8, text: "Typing the same breakfast every day?", size: 92 },
    app: { from: 3, to: 7.7, clip: "screens/feature-videos/recent-foods.mp4", label: "Recent foods", access: "Free" },
    answer: { from: 8.15, to: 12.25, text: "One tap.", size: 120 },
  },
  {
    id: "home-screen-widgets",
    composition: "FeatureVideo3",
    durationSeconds: 14.9,
    caption: "Check your protein without opening an app?\nA Home Screen widget keeps your progress in view.\nMACROS is free on the App Store\n#MACROSapp #widgets #protein #nutrition",
    hook: { from: 0, to: 2.8, text: "Check your protein without opening an app?", size: 84 },
    app: { from: 3, to: 7.7, clip: "screens/feature-videos/home-screen-widgets.mp4", label: "Home Screen widgets", access: "Free" },
    answer: { from: 8.15, to: 12.25, text: "Calories and protein, at a glance.", size: 90 },
  },
  {
    id: "nutrition-insights",
    composition: "FeatureVideo4",
    durationSeconds: 14.9,
    caption: "Are you actually hitting your protein?\nWeekly insights help you spot the bigger pattern.\nMACROS is free on the App Store\n#MACROSapp #protein #nutrition #health",
    hook: { from: 0, to: 2.8, text: "Are you actually hitting your protein?", size: 92 },
    app: { from: 3, to: 7.7, clip: "screens/feature-videos/nutrition-insights.mp4", label: "Nutrition insights", access: "Pro" },
    answer: { from: 8.15, to: 12.25, text: "See your weekly protein trend.", size: 92 },
  },
  {
    id: "weight-trends",
    composition: "FeatureVideo5",
    durationSeconds: 14.9,
    caption: "Is the scale going up, or is it just water?\nA longer view makes day to day changes easier to understand.\nMACROS is free on the App Store\n#MACROSapp #weighttrend #nutrition #wellness",
    hook: { from: 0, to: 2.8, text: "Is the scale going up, or is it just water?", size: 82 },
    app: { from: 3, to: 7.7, clip: "screens/feature-videos/weight-trends.mp4", label: "Weight trends", access: "Pro" },
    answer: { from: 8.15, to: 12.25, text: "Look at the trend, not one weigh-in.", size: 82 },
  },
  {
    id: "meal-photo-scanning",
    composition: "FeatureVideo6",
    durationSeconds: 14.9,
    caption: "How many calories are on this plate?\nReview a meal photo estimate before you log it.\nMACROS is free on the App Store\n#MACROSapp #mealtracking #nutrition #food",
    hook: { from: 0, to: 2.8, text: "How many calories are on this plate?", size: 92 },
    app: { from: 3, to: 7.7, clip: "screens/owner/meal-photo.mp4", label: "Meal photo scanning", access: "Pro" },
    answer: { from: 8.15, to: 12.25, text: "Review the estimate before you log it.", size: 82 },
  },
  {
    id: "streaks",
    composition: "FeatureVideo7",
    durationSeconds: 14.9,
    caption: "Do you keep losing your streak?\nA flex day can help keep your routine moving.\nMACROS is free on the App Store\n#MACROSapp #habits #nutrition #consistency",
    hook: { from: 0, to: 2.8, text: "Do you keep losing your streak?", size: 96 },
    app: { from: 3, to: 7.7, clip: "screens/feature-videos/streaks.mp4", label: "Streaks", access: "Free" },
    answer: { from: 8.15, to: 12.25, text: "A flex day keeps your streak going.", size: 86 },
  },
  {
    id: "sharing",
    composition: "FeatureVideo8",
    durationSeconds: 14.9,
    caption: "Can friends see your progress without seeing your food?\nShare the progress you choose while keeping your food private.\nMACROS is free on the App Store\n#MACROSapp #nutrition #accountability #wellness",
    hook: { from: 0, to: 2.8, text: "Can friends see your progress without seeing your food?", size: 76 },
    app: { from: 3, to: 7.7, clip: "screens/feature-videos/sharing.mp4", label: "Sharing", access: "Pro" },
    answer: { from: 8.15, to: 12.25, text: "Share your progress, keep food private.", size: 84 },
  },
];
