// Cuts the raw feature-video takes into the 6 s, 30 fps clips the FeatureVideo compositions read.
// Cuts only remove idle frames and nothing is sped up; `hold` rests the last frame.
import { existsSync, mkdirSync } from "node:fs";
import { FEATURE_VIDEOS } from "../src/feature-video-data";
import { fromRoot, run } from "./paths.ts";

type Segment = readonly [from: number, to: number];

/** Raw simulator takes (1170 x 2532; the widget take is 1320 x 2868) recorded with `simctl io recordVideo` while a UI test drove each flow (README, "Feature videos"). */
const RAW = fromRoot("build/marketing/feature-videos/sources/v2");

const OUT = fromRoot("tools/media/trailer/public/screens/feature-videos");

const ENCODE = ["-an", "-c:v", "libx264", "-crf", "12", "-preset", "fast", "-r", "30", "-g", "30", "-pix_fmt", "yuv420p"];

const CLIP_SECONDS = FEATURE_VIDEOS[0].app.to - FEATURE_VIDEOS[0].app.from;

/** Segments per take, in seconds of the raw recording. Each list totals at most CLIP_SECONDS; the last frame holds for the rest. */
const CUTS = {
  // Today, Add Food opens; "chick fil a sandwich" typed; the menu list; tap Chick-fil-A Chicken Sandwich; Log Food with 29 g protein.
  "restaurant-menus": [[18.4, 19.2], [23.6, 25.6], [26.4, 27.0], [30.4, 33.0]],
  // Today at 960 kcal, Add Food with recent foods; tap the Oatmeal with banana chip; Log Food; Today fills to 1310 kcal.
  "recent-foods": [[26.2, 27.9], [33.9, 35.4], [38.3, 41.0]],
  // Today, the MACROS widgets on the Home Screen (the launch trailer's b3 take, 1320 x 2868); the widgets hold.
  "home-screen-widgets": [[1.7, 4.5]],
  // Today, tap Insights, scroll down to the Macros card and its protein average, stopping with the protein bars centred.
  "nutrition-insights": [[14.2, 15.4], [16.9, 21.55]],
  // Today, tap Insights; the 30-day weight card shows each weigh-in as a dot under the trend line. The range menu is cut out.
  "weight-trends": [[15.6, 20.4], [23.2, 24.4]],
  // Pro unlocked: Today's 90-day streak line opens Insights; the streak card; Plan a flex day; Saturday becomes the flex day.
  streaks: [[17.9, 20.7], [23.4, 25.0], [28.2, 29.8]],
  // Share menu, Live sharing, the people list, Alex's rings with what Alex sees from you.
  sharing: [[13.2, 14.2], [17.6, 19.6], [22.8, 25.8]],
  // Today at 1310 of 2200 kcal, Add Food opens; "big mac" typed; McDonald's Big Mac at 580 kcal; tap it, Log Food; Today at 1890, under the goal.
  "big-mac": [[52.8, 54.4], [60.5, 61.1], [62.4, 63.4], [67.4, 68.4], [72.6, 74.4]],
} satisfies Record<string, readonly Segment[]>;

const duration = (segments: readonly Segment[]) => segments.reduce((sum, [from, to]) => sum + to - from, 0);

/** Simulator recordings are variable frame rate, so fps=30 runs before trimming by frame. */
function cut(input: string, output: string, segments: readonly Segment[]) {
  const hold = Number((CLIP_SECONDS - duration(segments)).toFixed(3));

  if (hold < 0) throw new Error(`${output}: segments exceed ${CLIP_SECONDS} s`);
  const parts = segments.map(([from, to], i) => `[0:v]fps=30,trim=start_frame=${Math.round(from * 30)}:end_frame=${Math.round(to * 30)},setpts=PTS-STARTPTS[s${i}]`);
  const joined = segments.map((_, i) => `[s${i}]`).join("");
  const graph = `${parts.join(";")};${joined}concat=n=${segments.length}:v=1:a=0,tpad=stop_mode=clone:stop_duration=${hold},trim=end_frame=${Math.round(CLIP_SECONDS * 30)}`;
  run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-i", input, "-filter_complex", graph, ...ENCODE, "-y", output]);
}

mkdirSync(OUT, { recursive: true });

for (const [id, segments] of Object.entries(CUTS)) {
  const input = `${RAW}/${id}.mov`;

  if (!existsSync(input)) {
    console.log(`Skipping ${id}: missing raw take ${input}`);
    continue;
  }

  cut(input, `${OUT}/${id}.mp4`, segments);
  console.log(`${id}: ${duration(segments).toFixed(2)} s of footage`);
}
