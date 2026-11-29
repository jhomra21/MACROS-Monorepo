import { copyFileSync, mkdirSync } from "node:fs";
import { fromRoot, run } from "./paths.ts";
import { TIP_VIDEOS } from "../src/tip-videos.ts";
import { tipVideoDuration } from "../src/tip-video.tsx";
import { contactSheet } from "./contact-sheet.ts";

const PICKS = fromRoot("build/marketing/assets/picks");

const PUBLIC = fromRoot("tools/media/trailer/public/food");

const OUT_DIR = fromRoot("build/marketing/tiktok-food");

const FPS = 30;

const SUFFIX = "-v2";

/** Optional comma-separated video ids: `bun run render:tip-videos wrong-column`. */
const selectedVideos = process.argv[2]?.split(",");

mkdirSync(PUBLIC, { recursive: true });

mkdirSync(OUT_DIR, { recursive: true });

for (const video of TIP_VIDEOS) {
  for (const beat of video.beats) {
    if (beat.visual.kind === "label") copyFileSync(`${PICKS}/${beat.visual.image}`, `${PUBLIC}/${beat.visual.image}`);
  }
}

for (const [index, video] of TIP_VIDEOS.entries()) {
  if (selectedVideos && !selectedVideos.includes(video.id)) continue;

  const prefix = `video-${index + 1}-${video.id}${SUFFIX}`;
  const rawPath = `${OUT_DIR}/${prefix}-raw.mp4`;
  const videoPath = `${OUT_DIR}/${prefix}.mp4`;
  const durationFrames = tipVideoDuration(video);

  if (durationFrames / FPS > 15) throw new Error(`${video.id} is longer than 15 seconds`);

  run(["bunx", "remotion", "render", "src/index.ts", `TipVideo${index + 1}`, rawPath, "--overwrite", "--codec=h264", "--crf=18", "--pixel-format=yuv420p"]);
  run([
    "ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", rawPath,
    "-f", "lavfi", "-i", "anullsrc=channel_layout=stereo:sample_rate=44100",
    "-map", "0:v:0", "-map", "1:a:0", "-c:v", "copy", "-c:a", "aac", "-b:a", "128k",
    "-t", (durationFrames / FPS).toFixed(3), "-movflags", "+faststart", videoPath,
  ]);
  contactSheet(videoPath, `${video.id}${SUFFIX}`);
  console.log(`${prefix}: ${(durationFrames / FPS).toFixed(2)} s, ${videoPath}`);
}
