import { mkdirSync, writeFileSync } from "node:fs";
import { logosSection, type Brand } from "../src/brand-logos.ts";
import { CAROUSELS, type CarouselSlideData } from "../src/carousel-data.ts";
import { faceBrands, faceImages, imagesSection, type ImageFile } from "../src/product-images.ts";
import { ensureImages } from "./images.ts";
import { fromRoot, run } from "./paths.ts";

const OUT_DIR = fromRoot("build/marketing/tiktok-dec");

const FRAMES_DIR = fromRoot("tools/media/trailer/public/carousel");

const requested = process.argv[2]?.split(",");

/** Every product photo a slide shows. */
const slideImages = (slide: CarouselSlideData): readonly ImageFile[] => {
  switch (slide.kind) {
    case "hook":
      return (slide.images ?? []).flatMap(faceImages);
    case "item":
      return slide.photo ? faceImages(slide.photo) : [];
    case "pair":
      return [slide.left, slide.right].flatMap((side) => "image" in side ? [side.image] : []);
    case "meal":
      return slide.meal.ingredients.flatMap(({ food }) => food.photo ? [food.photo] : []);
    case "app":
    case "end":
      return [];
  }
};

/** Every brand logo a slide shows. */
const slideBrands = (slide: CarouselSlideData): readonly Brand[] => {
  switch (slide.kind) {
    case "hook":
      return [...(slide.brand ? [slide.brand.brand] : []), ...(slide.images ?? []).flatMap(faceBrands)];
    case "item":
      return [...(slide.brand ? [slide.brand.brand] : []), ...(slide.photo ? faceBrands(slide.photo) : [])];
    case "pair":
      return [slide.left, slide.right].flatMap((side) => side.brand ? [side.brand] : []);
    case "meal":
    case "app":
    case "end":
      return [];
  }
};

mkdirSync(FRAMES_DIR, { recursive: true });

for (const post of CAROUSELS) {
  if (requested && !requested.includes(post.id)) continue;

  const dir = `${OUT_DIR}/${post.dir}`;
  mkdirSync(dir, { recursive: true });

  for (const [file, { clip, at }] of Object.entries(post.frames ?? {})) {
    run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-ss", String(at), "-i", fromRoot(`tools/media/trailer/public/${clip}`), "-frames:v", "1", `${FRAMES_DIR}/${file}`]);
  }

  const images = post.slides.flatMap(slideImages);
  ensureImages(images);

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
  writeFileSync(`${dir}/sources.md`, ["# Sources", "", "| Item | Number | Official source |", "| --- | --- | --- |", ...lines, "", ...(post.notes ? [post.notes, ""] : []), ...imagesSection(images), ...logosSection(post.slides.flatMap(slideBrands))].join("\n"));

  const inputs = post.slides.flatMap((_, i) => ["-i", `${dir}/${i + 1}.png`]);
  run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", ...inputs, "-filter_complex",
    `${post.slides.map((_, i) => `[${i}]scale=360:640[s${i}]`).join(";")};${post.slides.map((_, i) => `[s${i}]`).join("")}hstack=${post.slides.length}`,
    `${OUT_DIR}/${post.dir}-sheet.jpg`]);
  console.log(`${post.dir}: ${post.slides.length} slides`);
}
