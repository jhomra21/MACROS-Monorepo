/**
 * Copy and numbers for the three lesson videos that end on the MACROS card (v2, rebuilt after TikTok Studio retention data of 2026-11-27).
 * Every scene is a hard cut: the hook and its visual are on screen at frame 0 and no two texts ever overlap.
 *
 * Sources
 * - wrong-column: the Wilde chips label photo (public/food/v-wilde-225-label-panel.jpg). 160 kcal per serving (25 chips, 30 g), 345 kcal per bag,
 *   "About 2 servings per container" are all read off that label.
 * - label-calories-449: Kirkland Signature protein bar label, Chocolate Brownie (build/marketing/assets/picks/07-kirkland-protein-bar-label.jpg):
 *   190 kcal, fat 6 g, carbs 22 g (fiber 10 g, erythritol 2 g), protein 21 g. Factors 4/4/9 kcal per g, 2 kcal per g for soluble
 *   non-digestible carbohydrate and 0 for erythritol: 21 CFR 101.9(c)(1)(i)(B), (C) and (F). Calories round to the nearest 10 above 50 and
 *   protein, carbs and fat above 5 g round to the nearest gram: 21 CFR 101.9(c)(1), (c)(2), (c)(6)(ii)-(iii), (c)(7).
 *   https://www.ecfr.gov/current/title-21/section-101.9. The label does not say which method the maker used, so the video says "one allowed method".
 * - protein-for-muscle: Morton RW et al., Br J Sports Med 2018;52:376-384, PMID 28698222 (https://pubmed.ncbi.nlm.nih.gov/28698222/).
 *   49 studies, 1863 participants. Break point of the gain in fat-free mass at 1.62 g/kg/day (95% CI 1.03 to 2.20); the authors call about
 *   2.2 g/kg/day a prudent upper figure. 1.62 g/kg = 0.73 g/lb, shown as "about 0.7"; 2.2 g/kg = 1.0 g/lb. 150 lb x 0.7 = 105 g, x 1.0 = 150 g.
 */

export type Rect = { x: number; y: number; w: number; h: number };

export type TipVisual =
  | {
      kind: "label";
      image: string;
      /** Image height divided by width. */
      aspect: number;
      /** Width of the image the rectangles below were measured on. */
      viewWidth: number;
      /** Part of the image to show, in the same units. */
      crop: Rect;
      /** Width on screen in px. */
      width: number;
      /** Rectangles to leave undimmed and outline; everything else on the label is dimmed. */
      highlights: Rect[];
    }
  | { kind: "math"; rows: { label: string; value: string; strong?: boolean }[]; verdict?: { text: string; at: number } }
  | { kind: "scale"; focus: "hook" | "plateau" | "upper" }
  | { kind: "stat"; big: string; caption: string }
  /** A real scan recording (public/, 30 fps) in the phone bezel. */
  | { kind: "app"; clip: string }
  /** The Today screen with the protein ring set to a goal, in the phone bezel. */
  | { kind: "goal"; goal: number };

export type TipBeat = {
  id: string;
  duration: number;
  headline: string;
  visual: TipVisual;
  /** Top of the visual in px. */
  top?: number;
  caption?: string;
  /** Replaces the headline from `at` seconds into the beat: the call to action, only ever the last line on screen. */
  cta?: { at: number; text: string };
};

export type TipVideo = { id: string; title: string; beats: TipBeat[]; /** Defaults to true: the MACROS end card after the last beat. */ endCard?: boolean };

export const CTA_TEXT = "MACROS is free on the App Store";

/** Seconds. The end card stays at or under 2 s. */
export const END_SECONDS = 2;

/** The scan recording starts on the camera 8 frames in (see bezel-clip.tsx) and lasts 3.73 s from there. */
const SCAN_CLIP = "screens/scan/owner-bar-scan.mp4";

const CHIPS = { kind: "label", image: "v-wilde-225-label-panel.jpg", aspect: 1392 / 924, viewWidth: 924, crop: { x: 0, y: 0, w: 924, h: 900 }, width: 760 } as const;

const SERVING_COLUMN: Rect = { x: 420, y: 222, w: 246, h: 132 };

const BAG_COLUMN: Rect = { x: 675, y: 222, w: 240, h: 132 };

const SERVINGS_LINE: Rect = { x: 20, y: 108, w: 490, h: 50 };

const BAR = { kind: "label", image: "07-kirkland-protein-bar-label.jpg", aspect: 1, viewWidth: 1200, crop: { x: 125, y: 45, w: 440, h: 740 }, width: 540 } as const;

export const TIP_VIDEOS: TipVideo[] = [
  {
    id: "wrong-column",
    title: "This bag isn't 160 calories.",
    beats: [
      { id: "hook", duration: 2.6, headline: "This bag isn't 160 calories.", top: 570, visual: { ...CHIPS, highlights: [SERVING_COLUMN] } },
      { id: "serving", duration: 3.0, headline: "160 is one serving: 25 chips.", top: 570, visual: { ...CHIPS, highlights: [SERVING_COLUMN] } },
      { id: "bag", duration: 3.0, headline: "Whole bag: 345 calories.", top: 570, visual: { ...CHIPS, highlights: [BAG_COLUMN] } },
      { id: "check", duration: 2.8, headline: "Check servings per container first.", top: 570, visual: { ...CHIPS, highlights: [SERVINGS_LINE] } },
    ],
  },
  {
    id: "label-calories-449",
    title: "Your protein bar's calories don't add up",
    endCard: false,
    beats: [
      { id: "hook", duration: 2.6, headline: "Your protein bar's calories don't add up", top: 600,
        visual: { ...BAR, highlights: [{ x: 140, y: 270, w: 400, h: 85 }] } },
      { id: "add", duration: 2.8, headline: "Add it up: 4 × protein + 4 × carbs + 9 × fat.", top: 700,
        visual: { kind: "math", rows: [
          { label: "Protein 21 g × 4", value: "84" },
          { label: "Carbs 22 g × 4", value: "88" },
          { label: "Fat 6 g × 9", value: "54" },
          { label: "Total", value: "226", strong: true },
        ], verdict: { text: "Label says 190", at: 1.2 } } },
      { id: "fiber", duration: 3.0, headline: "Fiber counts half. Erythritol counts zero.", top: 700,
        visual: { kind: "math", rows: [
          { label: "Protein 21 g × 4", value: "84" },
          { label: "Digestible carbs 10 g × 4", value: "40" },
          { label: "Fiber 10 g × 2", value: "20" },
          { label: "Erythritol 2 g × 0", value: "0" },
          { label: "Fat 6 g × 9", value: "54" },
          { label: "Total", value: "198", strong: true },
        ] } },
      { id: "rounding", duration: 2.4, headline: "Labels round, so a few percent off is normal.", top: 700,
        visual: { kind: "stat", big: "4%", caption: "198 by the math, 190 on the label" } },
      { id: "scan", duration: 3.7, headline: "Scan a bar. MACROS logs it.", cta: { at: 2.5, text: CTA_TEXT }, visual: { kind: "app", clip: SCAN_CLIP } },
    ],
  },
  {
    id: "protein-for-muscle",
    title: "Do you really need 1 g of protein per pound?",
    endCard: false,
    beats: [
      { id: "hook", duration: 2.8, headline: "Do you really need 1 g of protein per pound?", top: 760, visual: { kind: "scale", focus: "hook" } },
      { id: "plateau", duration: 3.2, headline: "In 49 trials, muscle gain leveled off near 0.7 g per lb.", top: 760,
        caption: "Morton et al., 2018, Br J Sports Med", visual: { kind: "scale", focus: "plateau" } },
      { id: "upper", duration: 2.4, headline: "1 g per lb is the top of the range.", top: 760, visual: { kind: "scale", focus: "upper" } },
      { id: "example", duration: 3.2, headline: "A 150 lb person: about 105 g a day.", top: 700,
        visual: { kind: "math", rows: [
          { label: "150 lb × 0.7 g", value: "105 g", strong: true },
          { label: "150 lb × 1.0 g (top)", value: "150 g" },
        ] } },
      { id: "goal", duration: 3.2, headline: "Set 105 g as your daily goal.", cta: { at: 1.9, text: CTA_TEXT }, visual: { kind: "goal", goal: 105 } },
    ],
  },
];
