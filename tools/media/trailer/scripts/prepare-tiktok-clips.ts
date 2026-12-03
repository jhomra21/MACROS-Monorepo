// Cuts the raw Dec 11-24 TikTok takes into the 30 fps clips the TikTok videos and carousel app frames read.
// Cuts only remove idle frames (typing, waits) and nothing is sped up; the last frame holds to fill each clip.
import { existsSync, mkdirSync } from "node:fs";
import { type Segment, cutClip, duration } from "./clip-cut.ts";
import { fromRoot } from "./paths.ts";

/** Raw iPhone 17e takes (1170 x 2532) from `simctl io recordVideo` while a temporary UI test drove each flow (README, "TikTok Dec 11-24"). */
const RAW = fromRoot("build/marketing/tiktok-dec/sources");

const OUT = fromRoot("tools/media/trailer/public/screens/tiktok-dec");

/** Per take: clip length in seconds and the raw segments, in seconds of the recording. */
const CUTS = {
  // Add Food search for "panera chicken", keyboard dismissed: Panera wraps and salads with calories and protein.
  "panera-search": { seconds: 4, segments: [[26.5, 30.5]] },
  // Add Food search for "popcorn", keyboard dismissed: the generic popcorn results.
  "popcorn-search": { seconds: 4, segments: [[24.7, 28.7]] },
  // A photo of the Friendly Farms Greek yogurt label: the card reads 100 kcal, then Logged as Greek yogurt (typing cut).
  "yogurt-scan": { seconds: 6, segments: [[22.6, 27.4], [35.7, 36.9]] },
  // A photo of the Häagen-Dazs label: 310 kcal a serving, each tap of the servings stepper up to 2.5, then Logged (typing cut).
  "icecream-scan": { seconds: 6, segments: [[23.0, 24.4], [27.7, 28.3], [29.5, 30.1], [31.4, 32.0], [33.3, 33.9], [35.2, 35.8], [37.0, 37.8], [52.2, 53.0]] },
  // Today at 1310, the Bagel result, Log Food by grams at 105 g (one medium bagel), Log Food; Today at 1587. Ends before the streak badge.
  "bagel-log": { seconds: 5.1, segments: [[15.0, 16.2], [23.2, 24.8], [37.0, 38.2], [38.4, 38.9]] },
  // Today at 1310 of 2200, the "cookie" results, the Cookie entry, Log Food; Today at 1546, still under the goal.
  "cookie-log": { seconds: 6, segments: [[13.0, 14.4], [23.4, 24.6], [27.0, 28.6], [30.2, 31.8]] },
  // A photo of the Barilla Thin Spaghetti label: 200 kcal a serving, each tap of the servings stepper up to 2, then Logged (typing cut).
  "pasta-scan": { seconds: 6, segments: [[24.6, 25.4], [25.8, 27.0], [28.4, 29.1], [30.2, 30.9], [32.1, 32.8], [34.0, 34.9], [48.0, 49.0]] },
  // Today at 1310, the "muffin" results, Muffin, Fruit (1 medium), Log Food; Today at 1797.5.
  "muffin-log": { seconds: 5.1, segments: [[12.8, 13.8], [22.0, 23.4], [25.4, 27.2], [29.0, 29.9]] },
  // Today at 1310, the "blackened tenders" results, the Popeyes 5-piece entry at 47 g protein, Log Food; Today at 1590.
  "popeyes-log": { seconds: 6, segments: [[13.0, 14.2], [27.0, 28.8], [31.6, 33.2], [35.6, 37.0]] },
  // Add Food search for "wake-up wrap", keyboard dismissed: Dunkin' wraps with calories and protein.
  "dunkin-search": { seconds: 4, segments: [[27.6, 31.6]] },
  // Add Food search for "popeyes tenders", keyboard dismissed.
  "popeyes-search": { seconds: 4, segments: [[25.0, 29.0]] },
  // Add Food search for "stuffing", keyboard dismissed: the generic stuffing results.
  "stuffing-search": { seconds: 4, segments: [[24.3, 28.3]] },
} satisfies Record<string, { seconds: number; segments: readonly Segment[] }>;

mkdirSync(OUT, { recursive: true });

for (const [id, { seconds, segments }] of Object.entries(CUTS)) {
  const input = `${RAW}/${id}.mov`;

  if (!existsSync(input)) {
    console.log(`Skipping ${id}: missing raw take ${input}`);
    continue;
  }

  cutClip(input, `${OUT}/${id}.mp4`, segments, seconds);
  console.log(`${id}: ${duration(segments).toFixed(2)} s of footage in ${seconds} s`);
}
