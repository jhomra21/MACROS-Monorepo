import { copyFileSync, mkdirSync, renameSync, rmSync } from "node:fs";
import { fromRoot, run } from "./paths.ts";
import { TIP_VIDEOS } from "../src/tip-videos.ts";
import { tipVideoDuration } from "../src/tip-video.tsx";

const PICKS = fromRoot("build/marketing/assets/picks");

const PUBLIC = fromRoot("tools/media/trailer/public/food");

const OUT_DIR = fromRoot("build/marketing/tiktok-food");
const REVIEW_DIR = fromRoot("build/marketing/tiktok-food/review-v5");

const FPS = 30;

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
  const transitionFrames = 18;

  rmSync(framesDir, { recursive: true, force: true });
  mkdirSync(framesDir, { recursive: true });
  remotion([
    "render", "src/index.ts", `TipVideo${index + 1}`, videoPath,
    "--overwrite", "--codec=h264", "--crf=18", "--pixel-format=yuv420p",
  ]);

  const durationFrames = tipVideoDuration(video);
  const audioVideoPath = `${OUT_DIR}/${prefix}-silent.mp4`;
  run([
    "ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", videoPath,
    "-f", "lavfi", "-i", "anullsrc=channel_layout=stereo:sample_rate=44100",
    "-map", "0:v:0", "-map", "1:a:0", "-c:v", "copy", "-c:a", "aac", "-b:a", "128k",
    "-shortest", "-movflags", "+faststart", audioVideoPath,
  ]);
  renameSync(audioVideoPath, videoPath);

  run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", videoPath, "-vf", "fps=4", `${framesDir}/sample-%04d.png`]);
  run([
    "ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", videoPath,
    "-vf", "fps=1,scale=216:384,tile=5x4:padding=8:margin=8", "-frames:v", "1",
    `${OUT_DIR}/${prefix}/contact-sheet.png`,
  ]);

  let cut = 0;

  const reviewDir = `${REVIEW_DIR}/${video.id}`;
  mkdirSync(reviewDir, { recursive: true });
  copyFileSync(`${OUT_DIR}/${prefix}/contact-sheet.png`, `${reviewDir}/contact-sheet.png`);
  let boundaryFrame = 0;
  for (const [boundaryIndex, beat] of video.beats.entries()) {
    boundaryFrame += Math.round(beat.duration * FPS) - transitionFrames;
    const startSeconds = Math.max(0, boundaryFrame / FPS - 0.6);
    const boundaryPath = `${reviewDir}/boundary-${boundaryIndex + 1}.png`;
    run([
      "ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-ss", startSeconds.toFixed(3), "-i", videoPath,
      "-t", "1.2", "-vf", "fps=10,scale=180:320,tile=12x1:padding=6:margin=6",
      "-frames:v", "1", boundaryPath,
    ]);
  }
  let beatStart = 0;

  for (const [beatIndex, beat] of video.beats.entries()) {
    const duration = Math.round(beat.duration * FPS);
    const frame = beatStart + Math.floor(duration / 2);
    remotion(["still", "src/index.ts", `TipVideo${index + 1}`, `${reviewDir}/beat-${beatIndex + 1}.png`, `--frame=${frame}`, "--image-format=png", "--overwrite"]);
    beatStart += duration - transitionFrames;
  }

  for (const beat of video.beats.slice(0, -1)) {
    cut += Math.round(beat.duration * FPS) - transitionFrames;
    const frame = cut + Math.floor(transitionFrames / 2);
    const still = `${framesDir}/transition-${String(frame).padStart(4, "0")}-${(frame / FPS).toFixed(2)}s.png`;
    remotion(["still", "src/index.ts", `TipVideo${index + 1}`, still, `--frame=${frame}`, "--image-format=png", "--overwrite"]);
  }

  const finalBeat = video.beats[video.beats.length - 1];
  const endTransitionFrame = cut + Math.round(finalBeat.duration * FPS) - transitionFrames + Math.floor(transitionFrames / 2);
  const endTransitionStill = `${framesDir}/transition-${String(endTransitionFrame).padStart(4, "0")}-${(endTransitionFrame / FPS).toFixed(2)}s.png`;
  remotion(["still", "src/index.ts", `TipVideo${index + 1}`, endTransitionStill, `--frame=${endTransitionFrame}`, "--image-format=png", "--overwrite"]);
  remotion(["still", "src/index.ts", `TipVideo${index + 1}`, `${reviewDir}/beat-${video.beats.length + 1}.png`, `--frame=${beatStart + Math.floor(75 / 2)}`, "--image-format=png", "--overwrite"]);

  if (durationFrames / FPS > 25) throw new Error(`${video.id} exceeds the 25 second limit`);
}
