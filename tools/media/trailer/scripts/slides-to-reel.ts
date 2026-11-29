import { spawnSync } from "node:child_process";
import { mkdirSync, readdirSync } from "node:fs";
import { resolve } from "node:path";
import { FOOD_SETS } from "../src/food-sets.ts";
import { fromRoot } from "./paths.ts";

const reels = new Map([
  [3, "A-snacks-150"],
  [6, "E-chipotle-protein"],
  [7, "B-fastfood-swaps"],
  [8, "C-target-protein"],
  [9, "D-snacks-100"],
]);

const option = (name: string) => process.argv.find((arg) => arg.startsWith(`--${name}=`))?.slice(name.length + 3);

const setNumber = Number(option("set") ?? process.argv[2]);

const reelName = reels.get(setNumber);

const foodSet = FOOD_SETS[setNumber - 1];

if (!reelName || !foodSet) throw new Error(`Choose one of these sets: ${Object.keys(reels).join(", ")}`);

const slidesRoot = resolve(option("slides") ?? fromRoot("build/marketing/tiktok-food"));

const outputRoot = resolve(option("out") ?? fromRoot("build/marketing/instagram"));

const slidesDir = resolve(slidesRoot, `set-${setNumber}-${foodSet.slug}`);

const outputName = `reel-${reelName}`;

const output = resolve(outputRoot, `${outputName}.mp4`);

const contactSheet = resolve(outputRoot, `${outputName}-contact-sheet.jpg`);

const fadeSeconds = 0.25;

const width = 270;

const height = Math.round(width * 16 / 9);

const slideFiles = readdirSync(slidesDir)
  .filter((file) => /^\d+\.png$/.test(file))
  .sort((a, b) => Number.parseInt(a, 10) - Number.parseInt(b, 10))
  .map((file) => resolve(slidesDir, file));

if (slideFiles.length !== foodSet.slides.length) {
  throw new Error(`Expected ${foodSet.slides.length} slides in ${slidesDir}, found ${slideFiles.length}`);
}

const textLength = (index: number) => {
  const slide = foodSet.slides[index];

  if (!slide) return 0;

  if (slide.kind === "cover") return slide.headline.length;

  if (slide.kind === "product") return Math.max(slide.product.name.length, slide.product.serving.length);

  if (slide.kind === "swap") return Math.max(slide.usual.name.length, slide.better.name.length);

  if (slide.kind === "app") return slide.headline.length;

  return slide.intro.length;
};

const durations = slideFiles.map((_, index) => {
  const slide = foodSet.slides[index];

  if (slide?.kind === "swap") return 2.2;

  return index === 0 ? 1.8 : textLength(index) > 36 ? 3.2 : 2.6;
});

const expectedDuration = durations.reduce((total, duration) => total + duration, 0) - fadeSeconds * (durations.length - 1);

const args: string[] = [];

slideFiles.forEach((file, index) => {
  args.push("-loop", "1", "-framerate", "30", "-t", String(durations[index]), "-i", file);
});

args.push("-f", "lavfi", "-t", String(expectedDuration), "-i", "anullsrc=channel_layout=stereo:sample_rate=48000");

const filters: string[] = [];

let previous = "[0:v]";

let elapsed = durations[0] ?? 0;

for (let index = 1; index < slideFiles.length; index += 1) {
  const next = `[${index}:v]`;
  const outputLabel = `[mix${index}]`;
  const offset = elapsed - fadeSeconds;

  filters.push(`${previous}${next}xfade=transition=fade:duration=${fadeSeconds}:offset=${offset.toFixed(6)}${outputLabel}`);
  previous = outputLabel;
  elapsed += (durations[index] ?? 0) - fadeSeconds;
}

filters.push(`${previous}fps=30,format=yuv420p[outv]`);

mkdirSync(outputRoot, { recursive: true });

const render = spawnSync("ffmpeg", [
  "-hide_banner", "-loglevel", "error", "-y", ...args,
  "-filter_complex", filters.join(";"),
  "-map", "[outv]", "-map", `${slideFiles.length}:a:0`,
  "-t", expectedDuration.toFixed(6),
  "-c:v", "libx264", "-preset", "medium", "-crf", "18", "-pix_fmt", "yuv420p",
  "-c:a", "aac", "-b:a", "128k", "-ar", "48000", "-movflags", "+faststart", output,
], { stdio: "inherit" });

if (render.status !== 0) throw new Error(`FFmpeg render failed with exit code ${render.status}`);

const columns = Math.ceil(Math.sqrt(expectedDuration));

const rows = Math.ceil(expectedDuration / columns);

const sheetFilter = `fps=1,scale=${width}:${height}:flags=lanczos,tile=${columns}x${rows}:padding=12:margin=12:color=white`;

const sheet = spawnSync("ffmpeg", [
  "-hide_banner", "-loglevel", "error", "-y", "-i", output,
  "-vf", sheetFilter, "-frames:v", "1", "-q:v", "2", contactSheet,
], { stdio: "inherit" });

if (sheet.status !== 0) throw new Error(`Contact sheet creation failed with exit code ${sheet.status}`);

console.log(`${output}\n${contactSheet}\nExpected duration: ${expectedDuration.toFixed(2)} s`);
