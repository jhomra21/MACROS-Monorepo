import { existsSync, mkdirSync, writeFileSync } from "node:fs";
import { FEATURE_VIDEOS } from "../src/feature-video-data";
import { fromRoot, run } from "./paths.ts";

const output = fromRoot("build/marketing/feature-videos");

const publicDir = fromRoot("tools/media/trailer/public");

const requested = process.argv[2]?.split(",").map(Number);

mkdirSync(output, { recursive: true });

for (const [index, video] of FEATURE_VIDEOS.entries()) {
  const number = index + 1;

  if (requested && !requested.includes(number)) continue;

  if (number === 6) {
    console.log("Skipping feature-6-meal-photo-scanning until the owner recording is supplied.");
    continue;
  }

  if (!existsSync(`${publicDir}/${video.app.clip}`)) {
    console.log(`Skipping feature-${number}-${video.id}: missing real app recording ${video.app.clip}`);
    continue;
  }

  const stem = `feature-${number}-${video.id}`;
  const raw = `${output}/.${stem}-raw.mp4`;

  const mp4 = `${output}/${stem}.mp4`;

  run(["bunx", "remotion", "render", "src/index.ts", video.composition, raw, "--overwrite", "--codec=h264", "--crf=18", "--pixel-format=yuv420p", "--gl=angle"]);

  run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", raw, "-f", "lavfi", "-i", "anullsrc=channel_layout=stereo:sample_rate=44100",
    "-map", "0:v:0", "-map", "1:a:0", "-c:v", "copy", "-c:a", "aac", "-b:a", "128k", "-t", String(video.durationSeconds), "-shortest", "-movflags", "+faststart", mp4]);
  run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", mp4, "-vf", "fps=1,scale=180:-1,tile=8x2:padding=8:margin=8", "-frames:v", "1", `${output}/${stem}-sheet.jpg`]);

  console.log(`${stem}: rendered ${video.durationSeconds}s`);
}

const captions = FEATURE_VIDEOS.map((video, index) => `## Video ${index + 1}\n\n${video.caption}`).join("\n\n");

writeFileSync(`${output}/captions.md`, `# MACROS feature video captions\n\n${captions}\n`);
