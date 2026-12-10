import { existsSync, mkdirSync, writeFileSync } from "node:fs";
import { logosSection } from "../src/brand-logos.ts";
import { faceBrands, faceImages, imagesSection } from "../src/product-images.ts";
import { TIKTOK_VIDEOS } from "../src/tiktok-video-data.ts";
import { ensureImages } from "./images.ts";
import { fromRoot, run } from "./paths.ts";

/** Renders the Dec 11-24 TikTok videos to build/marketing/tiktok-dec/<dir>/video.mp4 with caption.txt, sources.md and a frame sheet. */
const OUT_DIR = fromRoot("build/marketing/tiktok-dec");

const PUBLIC_DIR = fromRoot("tools/media/trailer/public");

const requested = process.argv[2]?.split(",");

for (const video of TIKTOK_VIDEOS) {
  if (requested && !requested.includes(video.id)) continue;

  if (!video.dir) throw new Error(`${video.id} has no dir`);

  // Photos (tracked under public/carousel/) and the app clip must exist before a render, or Remotion fails mid-way.
  for (const file of [video.hook.photo, video.setup?.photo, video.app.clip, video.app2?.clip]) {
    if (file && !existsSync(`${PUBLIC_DIR}/${file}`)) throw new Error(`${video.id}: missing ${file}`);
  }

  const cards = [video.hook, video.interlude, video.answer].flatMap((beat) => beat?.images ?? []);
  const images = [...new Set(cards.flatMap(faceImages))];

  const brands = [...new Set([
    ...[video.hook, video.setup, video.reveal, video.interlude, video.answer].flatMap((beat) => beat?.brand ? [beat.brand.brand] : []),
    ...cards.flatMap((image) => [...(image.brand ? [image.brand] : []), ...faceBrands(image)]),
  ])];

  ensureImages(images);
  const dir = `${OUT_DIR}/${video.dir}`;
  mkdirSync(dir, { recursive: true });
  const raw = `${dir}/.video-raw.mp4`;
  run(["bunx", "remotion", "render", "src/index.ts", video.composition, raw, "--overwrite", "--codec=h264", "--crf=18", "--pixel-format=yuv420p", "--gl=angle"]);
  run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", raw, "-f", "lavfi", "-i", "anullsrc=channel_layout=stereo:sample_rate=44100",
    "-map", "0:v:0", "-map", "1:a:0", "-c:v", "copy", "-c:a", "aac", "-b:a", "128k", "-t", String(video.durationSeconds), "-shortest", "-movflags", "+faststart", `${dir}/video.mp4`]);
  run(["rm", "-f", raw]);
  run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", `${dir}/video.mp4`, "-vf", "fps=2,scale=180:-1,tile=10x3", "-frames:v", "1", `${OUT_DIR}/${video.dir}-sheet.jpg`]);

  writeFileSync(`${dir}/caption.txt`, `${video.caption}\n`);
  const lines = (video.sources ?? []).map(({ item, value, url }) => `| ${item} | ${value} | ${url} |`);
  writeFileSync(`${dir}/sources.md`, ["# Sources", "", ...(lines.length ? ["| Item | Number | Official source |", "| --- | --- | --- |", ...lines, ""] : []), ...(video.notes ? [video.notes, ""] : []), ...imagesSection(images), ...logosSection(brands)].join("\n"));
  console.log(`${video.dir}: ${video.id} rendered`);
}
