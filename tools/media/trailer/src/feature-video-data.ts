import type { CarouselFood } from "./carousel-foods";
import type { Source } from "./carousel-data";
import type { Brand, BrandMark } from "./brand-logos";
import type { CardFace } from "./product-images";

/**
 * `instant` beats are fully drawn on their first frame instead of revealing word by word. `photo` (under public/) is a product or label photo shown under the text.
 * `brand` puts the logo of a brand or branded item the text names in the line.
 */
export type Beat = { from: number; to: number; text: string; size: number; instant?: boolean; photo?: string; brand?: BrandMark };

/** A 3D food on the studio table under the opening text, only when it is the food the video is about. `scale` is in model units; `at` is a screen point on the table; `label` names it under the food. */
export type HookFood = { food: CarouselFood; scale: number; at?: readonly [number, number]; label?: string };

/** A real product photo on a card under the opening text, in place of 3D foods; `label` names it under the card. `brand`'s logo follows the label, or the name on a name card. */
export type HookImage = CardFace & { label?: string; brand?: Brand };

/**
 * How cards sit when the count alone does not say: `versus` puts the first card on the left against a column of the rest
 * (formats.md F1, one food against a pile); `grid` sets four cards two by two.
 */
export type CardLayout = "versus" | "grid";

/** A beat over photo or name cards, laid out as the hook's. `totals` (versus only) puts a red number over the left side and a green one over the right. */
export type CardBeat = Beat & { images?: readonly HookImage[]; layout?: CardLayout; totals?: readonly [string, string] };

/** `start` skips that many seconds at the head of the recording. `compact` sets the phone under a caption block instead of filling the safe area. */
export type AppShot = { from: number; to: number; clip: string; start?: number; compact?: boolean };

/** Three centred lines over a compact phone (formats.md F4: name, calories, protein), one product per caption. */
export type Caption = { from: number; to: number; lines: readonly [string, string, string] };

export type FeatureVideo = {
  /** The outcome the video sells; output files are `outcome-<n>-<id>`. */
  id: string;
  composition: string;
  durationSeconds: number;
  caption: string;
  hook: Beat & { foods?: readonly HookFood[]; images?: readonly HookImage[]; layout?: CardLayout };
  /** A second line over the same foods, after the hook and before the phone rises. */
  setup?: Beat;
  /** Guess videos: the answer over the same foods or photos; hook food or photo `winner` lifts while the others shrink back. */
  reveal?: Beat & { winner: number };
  /** F3 videos: a line between two app shots, over its own photo cards. */
  interlude?: CardBeat;
  /** `winner` (guess videos that hold the answer to the end): over the hook's cards, that card lifts while the others shrink back and dim. */
  answer?: CardBeat & { winner?: number };
  /** TikTok posts: the folder under tiktok/ (`<date>-<slot>`), and every number on screen or in the caption with its official source. */
  dir?: string;
  sources?: readonly Source[];
  notes?: string;
  app: AppShot;
  /** A second app shot after the interlude. */
  app2?: AppShot;
  /** F4 videos: one caption per product over the compact app shot. */
  captions?: readonly Caption[];
  /** The end card's call to action; older videos keep the default. */
  cta?: string;
};

/** The hook question is whole on frame 1; it (and any food) leaves over the 0.4 s before `to` while the phone rises (2.6-3.1 s). */
const HOOK = { from: 0, to: 2.95, instant: true } as const;

/** Every clip is 6 s; `scripts/prepare-feature-clips.ts` cuts them to this length. It plays once the phone has landed, before the phone leaves (9.1-9.5 s). */
const APP = { from: 3.1, to: 9.1 } as const;

/** The answer starts as the phone sinks and leaves exactly while the end card fades in over it (12.4-12.8 s; the card starts 2.5 s before the end). */
const ANSWER = { from: 9.3, to: 12.8 } as const;

/** Lesson videos: a shorter hook, then a setup line over the same foods until 5.2 s, so the phone lands at 5.35 s. */
const LESSON_HOOK = { from: 0, to: 2.5, instant: true } as const;

const LESSON_SETUP = { from: 2.5, to: 5.2 } as const;

const LESSON_APP_FROM = 5.35;

/** Captions: the search phrase first, one plain line, 3 to 5 hashtags, then a question for the comments. No links, no price. */
const caption = (search: string, line: string, hashtags: string, question: string) => [search, line, hashtags, question].join("\n");

/** All feature-video copy, captions, clip slots, and timings live here. Each opens on the outcome the viewer wants, then shows the app getting them there. */
export const FEATURE_VIDEOS: readonly FeatureVideo[] = [
  {
    id: "eating-out",
    composition: "FeatureVideo1",
    durationSeconds: 14.9,
    caption: caption("how to lose weight while eating out", "Look up your restaurant order before you go and see if it fits your day.", "#WeightLoss #CalorieDeficit #EatingOut #MACROSapp", "Where do you eat out the most?"),
    hook: { ...HOOK, text: "Want to lose weight and still eat out?", size: 104, foods: [{ food: "chickenSandwich", scale: 1.9 }] },
    app: { ...APP, clip: "screens/feature-videos/restaurant-menus.mp4" },
    answer: { ...ANSWER, text: "Check your order before you go.", size: 120 },
  },
  {
    id: "one-tap",
    composition: "FeatureVideo2",
    durationSeconds: 14.9,
    caption: caption("how to stick with calorie counting", "The meals you eat all the time are right there, so logging one takes a tap.", "#HealthyHabits #WeightLoss #CalorieCounting #MACROSapp", "What do you eat almost every day?"),
    hook: { ...HOOK, text: "Want to finally stick with tracking?", size: 112, foods: [{ food: "oatmeal", scale: 2.2 }] },
    app: { ...APP, clip: "screens/feature-videos/recent-foods.mp4" },
    answer: { ...ANSWER, text: "Your usual meals log in one tap.", size: 120 },
  },
  {
    id: "widgets",
    composition: "FeatureVideo3",
    durationSeconds: 14.9,
    caption: caption("how to stay in a calorie deficit", "See what's left for the day right on your Home Screen, before you plan dinner.", "#CalorieDeficit #WeightLoss #HealthyHabits #MACROSapp", "What's the hardest meal of the day for you?"),
    hook: { ...HOOK, text: "Want to stop guessing what's left for dinner?", size: 108 },
    app: { ...APP, clip: "screens/feature-videos/home-screen-widgets.mp4" },
    answer: { ...ANSWER, text: "Your day, right on your Home Screen.", size: 116 },
  },
  {
    id: "macros",
    composition: "FeatureVideo4",
    durationSeconds: 14.9,
    caption: caption("how to hit your protein goal", "Watch your protein add up across the week and see which days fall short.", "#HighProtein #FitnessJourney #Macros #MACROSapp", "Which meal is your biggest protein hit?"),
    hook: { ...HOOK, text: "Want to hit your protein every day?", size: 116, foods: [{ food: "chicken", scale: 1.5 }] },
    app: { ...APP, clip: "screens/feature-videos/nutrition-insights.mp4" },
    answer: { ...ANSWER, text: "Watch your protein add up all week.", size: 116 },
  },
  {
    id: "weight-trend",
    composition: "FeatureVideo5",
    durationSeconds: 14.9,
    caption: caption("how to track weight loss progress", "One weigh-in jumps around. The trend line shows where you're really heading.", "#WeightLoss #WeightLossProgress #FitnessJourney #MACROSapp", "How often do you weigh in?"),
    hook: { ...HOOK, text: "Want to know if you're really losing weight?", size: 108 },
    app: { ...APP, clip: "screens/feature-videos/weight-trends.mp4" },
    answer: { ...ANSWER, text: "The trend shows your real progress.", size: 116 },
  },
  {
    id: "meal-photo",
    composition: "FeatureVideo6",
    durationSeconds: 14.9,
    caption: caption("how to track calories without weighing food", "Snap a photo of your plate, check it, and log it.", "#WeightLoss #HealthyHabits #CalorieDeficit #MACROSapp", "Do you weigh your food?"),
    hook: { ...HOOK, text: "Don't want to weigh every meal?", size: 120 },
    app: { ...APP, clip: "screens/owner/meal-photo.mp4" },
    answer: { ...ANSWER, text: "Snap your plate and log it.", size: 124 },
  },
  {
    id: "flex-day",
    composition: "FeatureVideo7",
    durationSeconds: 14.9,
    caption: caption("how to stay on track during the holidays", "Plan a flex day for the party and your streak keeps going, so you do too.", "#HolidayWeightLoss #HealthyHabits #WeightLoss #MACROSapp", "Which holiday meal is your flex day?"),
    hook: { ...HOOK, text: "Want to stick with it through the holidays?", size: 108 },
    app: { ...APP, clip: "screens/feature-videos/streaks.mp4" },
    answer: { ...ANSWER, text: "Plan a flex day. Keep your streak.", size: 120 },
  },
  {
    id: "friends",
    composition: "FeatureVideo8",
    durationSeconds: 14.9,
    caption: caption("accountability partner for weight loss", "Share your progress with a friend while your food log stays private.", "#FitnessJourney #HealthyHabits #WeightLoss #MACROSapp", "Who keeps you on track?"),
    hook: { ...HOOK, text: "Want a friend to keep you on track?", size: 112 },
    app: { ...APP, clip: "screens/feature-videos/sharing.mp4" },
    answer: { ...ANSWER, text: "Share progress. Keep your food private.", size: 112 },
  },
  {
    id: "can-i-eat-this",
    composition: "FeatureVideo9",
    durationSeconds: 14.9,
    caption: caption("can I eat fast food and lose weight", "Check it against your day before you decide.", "#WeightLoss #CalorieDeficit #FastFood #MACROSapp", "What would you order?"),
    hook: { ...HOOK, text: "Can I eat this?", size: 150, foods: [{ food: "burgerFries", scale: 1.6 }] },
    app: { ...APP, clip: "screens/feature-videos/big-mac.mp4" },
    answer: { ...ANSWER, text: "If it fits your day, yes.", size: 128 },
  },
  {
    id: "fuller-plates",
    composition: "FeatureVideo10",
    durationSeconds: 14.9,
    caption: caption("how to lose weight without being hungry", "Strawberries, rice and peanut butter: 200 calories each, very different amounts. Pick the plate that fills you up, then log it.", "#WeightLoss #CalorieDeficit #VolumeEating #MACROSapp", "Which one would you pick?"),
    hook: { ...LESSON_HOOK, text: "Want to lose weight without feeling hungry?", size: 100, foods: [
      // Relative sizes follow volume, as in the 3D lesson: about 625 g strawberries, 154 g cooked rice, 33 g peanut butter.
      { food: "strawberries", scale: 1.5, at: [540, 930] },
      { food: "rice", scale: 1.1, at: [310, 1290] },
      { food: "peanutButter", scale: 0.75, at: [770, 1290] },
    ] },
    setup: { ...LESSON_SETUP, text: "Each of these is 200 calories.", size: 100 },
    // The first 4.5 s of the recent-foods take: Add Food, the Oatmeal with banana chip, Log Food, Today fills.
    app: { from: LESSON_APP_FROM, to: LESSON_APP_FROM + 4.5, clip: "screens/feature-videos/recent-foods.mp4" },
    answer: { from: LESSON_APP_FROM + 4.7, to: ANSWER.to, text: "Fill up on more food. Log it in a tap.", size: 112 },
  },
  {
    id: "snack-check",
    composition: "FeatureVideo11",
    durationSeconds: 14.9,
    caption: caption("high protein snacks for weight loss", "Scan the bar before you eat it and see how it fits your calories and protein for the day.", "#WeightLoss #HighProtein #ProteinBar #HealthySnacks #MACROSapp", "What's your go-to snack?"),
    hook: { ...LESSON_HOOK, text: "Want to lose weight without giving up snacks?", size: 100, foods: [{ food: "proteinBar", scale: 1.1, at: [540, 1060] }] },
    setup: { ...LESSON_SETUP, text: "Not every protein bar is a good snack.", size: 104 },
    // The owner's real scan from the live camera view (0.3 s in): the bar's card at 200 kcal, then Logged.
    app: { from: LESSON_APP_FROM, to: LESSON_APP_FROM + 3.7, clip: "screens/scan/owner-bar-scan.mp4", start: 0.3 },
    answer: { from: LESSON_APP_FROM + 3.9, to: ANSWER.to, text: "Scan it. See if it fits your day.", size: 120 },
  },
];
