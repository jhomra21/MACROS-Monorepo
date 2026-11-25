import { copyFileSync, mkdirSync } from "node:fs";
import { fromRoot, run } from "./paths.ts";
import { THREE_MARKETING_VIDEOS } from "../src/three-marketing-video.tsx";

const publicDir = fromRoot("tools/media/trailer/public/sources");
const outputDir = fromRoot("build/marketing/3d-videos");
const reviewDir = `${outputDir}/review`;
const recording = fromRoot("web/public/media/macros-demo.d72c87d2.mp4");
const silentDir = `${outputDir}/.silent`;
const remotion = (args: string[]) => run(["bunx", "remotion", ...args]);

mkdirSync(publicDir, { recursive: true });
mkdirSync(reviewDir, { recursive: true });
copyFileSync(recording, `${publicDir}/macros-demo.mp4`);

for (const [index, video] of THREE_MARKETING_VIDEOS.entries()) {
  const slug = video.id;
  const name = `video-3d-${index + 1}-${slug}`;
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
    "-shortest", "-movflags", "+faststart", output,
  ]);
  run([
    "ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", output,
    "-vf", "fps=2,scale=144:256,tile=6x7:padding=8:margin=8",
    "-frames:v", "1", frames,
  ]);
  console.log(`${name}: ${video.durationSeconds}s, ${output}, ${frames}`);
}
