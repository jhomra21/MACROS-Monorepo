import { copyFileSync, mkdirSync, writeFileSync } from "node:fs";
import { FOOD_SETS } from "../src/food-sets.ts";
import { fromRoot, run } from "./paths.ts";

const PICKS_SRC = fromRoot("build/marketing/assets/picks");

const FOOD_DEST = fromRoot("tools/media/trailer/public/food");

const OUT_DIR = fromRoot("build/marketing/tiktok-food");

const FRAME = 30;

mkdirSync(FOOD_DEST, { recursive: true });

for (const image of new Set(FOOD_SETS.flatMap((set) => set.slides.flatMap((slide) =>
  slide.kind === "cover" ? slide.images : slide.kind === "product" ? [slide.product.image] : [])))) {
  if (image.endsWith("-crop.jpg")) continue;
  copyFileSync(`${PICKS_SRC}/${image}`, `${FOOD_DEST}/${image}`);
}

// The source banner places the bowl in the left half. Crop a square centred on the bowl and its shadow.
const cropSource = `${PICKS_SRC}/ff-tb-cantina-chicken-bowl.jpg`;

const cropOutput = `${FOOD_DEST}/ff-tb-cantina-chicken-bowl-crop.jpg`;

const cropScript = `from PIL import Image\nsrc=Image.open(r"${cropSource}")\nw,h=src.size\nside=h\nleft=max(0,min(w-side,round(w*0.18)))\nsrc.crop((left,0,left+side,h)).save(r"${cropOutput}",quality=95)\n`;

const cropFile = `${OUT_DIR}/crop-food-photo.py`;

mkdirSync(OUT_DIR, { recursive: true });

writeFileSync(cropFile, cropScript);

run(["py", cropFile]);

for (const [setIndex, set] of FOOD_SETS.entries()) {
  const setDir = `${OUT_DIR}/set-${setIndex + 1}-${set.slug}`;
  mkdirSync(setDir, { recursive: true });
  set.slides.forEach((_, slideIndex) => run([
    "bunx", "remotion", "still", "src/index.ts", "FoodSlide", `${setDir}/${slideIndex + 1}.png`,
    `--frame=${FRAME}`, "--image-format=png", `--props=${JSON.stringify({ set: setIndex + 1, index: slideIndex + 1 })}`, "--overwrite",
  ]));
}

const captions = FOOD_SETS.map((set, i) => `## Set ${i + 1}: ${set.title}\n\n${set.caption}\nhttps://macrosios.com\n\n${set.hashtags.join(" ")}\n`);

writeFileSync(`${OUT_DIR}/captions.md`, `# TikTok captions\n\n${captions.join("\n")}`);
