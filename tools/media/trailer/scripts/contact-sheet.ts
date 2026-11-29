import { mkdirSync } from "node:fs";
import { fromRoot, run } from "./paths.ts";

const REVIEW_DIR = fromRoot("build/marketing/review-1127");

/** Frames 0, 0.5, 1, 2, 4, 7, 10 and 13 s at 30 fps. */
const FRAMES = [0, 15, 30, 60, 120, 210, 300, 390];

/** One 8 x 1 sheet of the review frames to `build/marketing/review-1127/<name>.png`. */
export function contactSheet(video: string, name: string) {
  mkdirSync(REVIEW_DIR, { recursive: true });
  const select = FRAMES.map((frame) => `eq(n\\,${frame})`).join("+");
  run([
    "ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", video,
    "-vf", `select='${select}',scale=270:480,tile=8x1:padding=6:margin=6`, "-fps_mode", "vfr", "-frames:v", "1", `${REVIEW_DIR}/${name}.png`,
  ]);
}
