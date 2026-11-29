import { mkdirSync } from "node:fs";
import { fromRoot, run } from "./paths.ts";
import { THREE_MARKETING_VIDEOS } from "../src/three-marketing-video.tsx";

const outputDir = fromRoot("build/marketing/3d-videos");

const reviewDir = `${outputDir}/review-v6b`;

const silentDir = `${outputDir}/.silent`;

const remotion = (args: string[]) => run(["bunx", "remotion", ...args]);

mkdirSync(reviewDir, { recursive: true });

/** Optional comma-separated concept ids: `bun run render:3d-videos same-200-calories`. */
const selected = process.argv[2]?.split(",");

/** `-v2` is appended to the file name when set by the second argument, so a rework never overwrites the queued video. */
const suffix = process.argv[3] ?? "";

for (const [index, video] of THREE_MARKETING_VIDEOS.entries()) {
  if (selected && !selected.includes(video.id)) continue;
  const slug = video.id;
  const name = `video-3d-${index + 1}-${slug}${suffix}`;
  const rawVideo = `${silentDir}/${name}-raw.mp4`;
  const output = `${outputDir}/${name}.mp4`;
  const frames = `${reviewDir}/${name}-contact-sheet.png`;

  mkdirSync(silentDir, { recursive: true });
  remotion([
    "render", "src/index.ts", video.composition, rawVideo,
    "--overwrite", "--codec=h264", "--crf=18", "--pixel-format=yuv420p",
    "--gl=angle",
  ]);
  run([
    "ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", rawVideo,
    "-f", "lavfi", "-i", "anullsrc=channel_layout=stereo:sample_rate=44100",
    "-map", "0:v:0", "-map", "1:a:0", "-c:v", "copy", "-c:a", "aac", "-b:a", "128k",
    "-t", String(video.durationSeconds), "-shortest", "-movflags", "+faststart", output,
  ]);
  run([
    "ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", output,
    "-vf", "fps=1,scale=180:320,tile=8x2:padding=8:margin=8",
    "-frames:v", "1", frames,
  ]);
  console.log(`${name}: ${video.durationSeconds}s, ${output}, ${frames}`);
}
