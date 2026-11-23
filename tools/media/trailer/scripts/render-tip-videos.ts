import { copyFileSync, mkdirSync, rmSync } from "node:fs";
import { fromRoot, run } from "./paths.ts";
import { TIP_VIDEOS } from "../src/tip-videos.ts";
import { tipVideoDuration } from "../src/tip-video.tsx";

const PICKS = fromRoot("build/marketing/assets/picks");

const PUBLIC = fromRoot("tools/media/trailer/public/food");

const OUT_DIR = fromRoot("build/marketing/tiktok-food");

const FPS = 30;

const END_FRAMES = 75;

const selectedVideos = process.argv[2]?.split(",");

const remotion = (args: string[]) => run(["bunx", "remotion", ...args]);

mkdirSync(PUBLIC, { recursive: true });

mkdirSync(OUT_DIR, { recursive: true });

for (const image of new Set(TIP_VIDEOS.flatMap((video) => video.beats.flatMap((beat) => beat.image ? [beat.image] : [])))) {
  copyFileSync(`${PICKS}/${image}`, `${PUBLIC}/${image}`);
}

for (const [index, video] of TIP_VIDEOS.entries()) {
  if (selectedVideos && !selectedVideos.includes(video.id)) continue;

  const prefix = `video-${index + 1}-${video.id}`;
  const videoPath = `${OUT_DIR}/${prefix}.mp4`;
  const framesDir = `${OUT_DIR}/${prefix}/frames`;

  rmSync(framesDir, { recursive: true, force: true });
  mkdirSync(framesDir, { recursive: true });
  remotion([
    "render", "src/index.ts", `TipVideo${index + 1}`, videoPath,
    "--overwrite", "--codec=h264", "--crf=18", "--pixel-format=yuv420p",
  ]);

  let start = 0;

  for (const [beatIndex, beat] of video.beats.entries()) {
    const duration = Math.round(beat.duration * FPS);
    const frame = start + Math.floor(duration / 2);
    const still = `${framesDir}/beat-${String(beatIndex + 1).padStart(2, "0")}-${beat.id}.png`;
    remotion(["still", "src/index.ts", `TipVideo${index + 1}`, still, `--frame=${frame}`, "--image-format=png", "--overwrite"]);
    start += duration - 12;
  }

  const endFrame = start + Math.floor((END_FRAMES + 12) / 2);
  remotion(["still", "src/index.ts", `TipVideo${index + 1}`, `${framesDir}/beat-${String(video.beats.length + 1).padStart(2, "0")}-end-card.png`, `--frame=${endFrame}`, "--image-format=png", "--overwrite"]);

  if (tipVideoDuration(video) / FPS < 12 || tipVideoDuration(video) / FPS > 20) throw new Error(`${video.id} duration must be 12–20 seconds`);
}
