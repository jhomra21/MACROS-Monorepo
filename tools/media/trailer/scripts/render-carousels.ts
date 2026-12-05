import { existsSync, mkdirSync, writeFileSync } from "node:fs";
import { CAROUSELS } from "../src/carousel-data.ts";
import { fromRoot, run } from "./paths.ts";

const OUT_DIR = fromRoot("build/marketing/tiktok-dec");

const FRAMES_DIR = fromRoot("tools/media/trailer/public/carousel");

const requested = process.argv[2]?.split(",");

mkdirSync(FRAMES_DIR, { recursive: true });

for (const post of CAROUSELS) {
  if (requested && !requested.includes(post.id)) continue;

  const dir = `${OUT_DIR}/${post.dir}`;
  mkdirSync(dir, { recursive: true });

  for (const [file, { clip, at }] of Object.entries(post.frames ?? {})) {
    run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-ss", String(at), "-i", fromRoot(`tools/media/trailer/public/${clip}`), "-frames:v", "1", `${FRAMES_DIR}/${file}`]);
  }

  for (const [file, url] of Object.entries(post.photos ?? {})) {
    if (!existsSync(`${FRAMES_DIR}/${file}`)) run(["curl", "-sSfL", "--max-time", "60", "-A", "MACROS-media/1.0", "-o", `${FRAMES_DIR}/${file}`, url]);
  }

  post.slides.forEach((_, i) => {
    run([
      "bunx", "remotion", "still", "src/index.ts", "CarouselSlide", `${dir}/${i + 1}.png`, "--frame=0", "--image-format=png", "--gl=angle",
      `--props=${JSON.stringify({ post: post.id, index: i + 1 })}`, "--overwrite",
    ]);
    // TikTok photo posts take JPEG only.
    run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", `${dir}/${i + 1}.png`, "-q:v", "2", `${dir}/${i + 1}.jpg`]);
  });

  writeFileSync(`${dir}/caption.txt`, `${post.caption}\n`);
  const lines = post.sources.map(({ item, value, url }) => `| ${item} | ${value} | ${url} |`);
  writeFileSync(`${dir}/sources.md`, ["# Sources", "", "| Item | Number | Official source |", "| --- | --- | --- |", ...lines, "", ...(post.notes ? [post.notes, ""] : [])].join("\n"));

  const inputs = post.slides.flatMap((_, i) => ["-i", `${dir}/${i + 1}.png`]);
  run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", ...inputs, "-filter_complex",
    `${post.slides.map((_, i) => `[${i}]scale=360:640[s${i}]`).join(";")};${post.slides.map((_, i) => `[s${i}]`).join("")}hstack=${post.slides.length}`,
    `${OUT_DIR}/${post.dir}-sheet.jpg`]);
  console.log(`${post.dir}: ${post.slides.length} slides`);
}
