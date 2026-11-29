import { copyFileSync, mkdirSync, writeFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { APP_SCAN_FRAME, FOOD_SETS } from "../src/food-sets.ts";
import { fromRoot, run } from "./paths.ts";

const PICKS_SRC = fromRoot("build/marketing/assets/picks");

const FOOD_DEST = fromRoot("tools/media/trailer/public/food");

const OUT_DIR = fromRoot("build/marketing/tiktok-food");

const FRAME = 30;

const requestedSets = process.argv[2]?.split(",").map(Number);

const crops = [
  { source: "sw-tb-cantina-burrito.jpg", output: "sw-tb-cantina-burrito-crop.jpg", focalX: 0.2 },
  { source: "sw-tb-cantina-soft-taco.jpg", output: "sw-tb-cantina-soft-taco-crop.jpg", focalX: 0.2 },
  { source: "ff-tb-cantina-chicken-bowl.jpg", output: "ff-tb-cantina-chicken-bowl-crop.jpg", focalX: 0.18 },
  { source: "cp-chicken-cup.png", output: "cp-chicken-cup-crop.png", focalX: 0.25 },
  { source: "cp-double-protein-bowl.png", output: "cp-double-protein-bowl-crop.png", focalX: 0.25 },
  { source: "cp-high-fiber-bowl.png", output: "cp-high-fiber-bowl-crop.png", focalX: 0.25 },
  { source: "cp-low-calorie-bowl.png", output: "cp-low-calorie-bowl-crop.png", focalX: 0.25 },
  { source: "cp-double-protein-burrito.png", output: "cp-double-protein-burrito-crop.png", focalX: 0.25 },
  { source: "cp-high-protein-taco.png", output: "cp-high-protein-taco-crop.png", focalX: 0.25 },
];

const cutouts = [
  { source: "sw-cfa-original-sandwich.png", flags: [] },
  { source: "sw-cfa-grilled-nuggets.png", flags: [] },
  { source: "sw-cfa-spicy-sandwich.png", flags: [] },
  { source: "sw-cfa-grilled-sandwich.png", flags: [] },
  { source: "sw-starbucks-bacon-sausage-wrap.jpg", flags: ["--key-green"] },
  { source: "sw-starbucks-breakfast-combo.jpg", flags: ["--key-green"] },
  // The Chipotle photos carry a baked-in "NNg PROTEIN" caption in the upper right.
  { source: "cp-double-protein-burrito.png", flags: ["--whiten", "0.75", "0", "1", "0.3"] },
  { source: "cp-double-protein-bowl.png", flags: ["--whiten", "0.78", "0", "1", "0.29"] },
  { source: "tg-mcd-mcchicken.png", flags: [] },
  // The source photo carries a "Protein 15g" badge in its top 300 px.
  { source: "tg-mcd-cheeseburger.png", flags: ["--clear-top", "300"] },
].map((entry) => ({ ...entry, output: `cut-${entry.source.replace(/\.[^.]+$/, "")}.png` }));

mkdirSync(FOOD_DEST, { recursive: true });

mkdirSync(OUT_DIR, { recursive: true });

for (const image of new Set(FOOD_SETS.flatMap((set) => set.slides.flatMap((slide) =>
  slide.kind === "cover" ? slide.images
    : slide.kind === "product" ? [slide.product.image]
      : slide.kind === "swap" ? [slide.usual.image, slide.better.image]
        : [])))) {
  if (crops.some(({ output }) => output === image) || cutouts.some(({ output }) => output === image)) continue;
  copyFileSync(`${PICKS_SRC}/${image}`, `${FOOD_DEST}/${image}`);
}

const cropScript = `import sys\nfrom PIL import Image\nsource, output, focal_x = sys.argv[1], sys.argv[2], float(sys.argv[3])\nimage = Image.open(source)\nw, h = image.size\nside = min(w, h)\nleft = max(0, min(w - side, round((w - side) * focal_x)))\ntop = (h - side) // 2\nimage = image.crop((left, top, left + side, top + side))\nif output.lower().endswith((".jpg", ".jpeg")):\n    image.convert("RGB").save(output, quality=95)\nelse:\n    image.save(output)\n`;

const cropFile = `${OUT_DIR}/crop-food-photo.py`;

writeFileSync(cropFile, cropScript);

for (const { source, output, focalX } of crops) {
  run(["py", cropFile, `${PICKS_SRC}/${source}`, `${FOOD_DEST}/${output}`, String(focalX)]);
}

/** 2.4 s into the real scan recording: the product card over the camera view. The recording is a local, untracked asset. */
run([
  "ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-ss", "2.4", "-i", fromRoot("tools/media/trailer/public/screens/scan/owner-bar-scan.mp4"),
  "-frames:v", "1", `${FOOD_DEST}/${APP_SCAN_FRAME}`,
]);

for (const { source, output, flags } of cutouts) {
  run(["py", fileURLToPath(new URL("swap-cutout.py", import.meta.url)), `${PICKS_SRC}/${source}`, `${FOOD_DEST}/${output}`, ...flags]);
}

for (const [setIndex, set] of FOOD_SETS.entries()) {
  const setNumber = setIndex + 1;

  if (requestedSets && !requestedSets.includes(setNumber)) continue;

  const setDir = `${OUT_DIR}/set-${setNumber}-${set.slug}`;
  mkdirSync(setDir, { recursive: true });
  set.slides.forEach((_, slideIndex) => run([
    "bunx", "remotion", "still", "src/index.ts", "FoodSlide", `${setDir}/${slideIndex + 1}.png`,
    `--frame=${FRAME}`, "--image-format=png", `--props=${JSON.stringify({ set: setNumber, index: slideIndex + 1 })}`, "--overwrite",
  ]));
}

const captions = FOOD_SETS.map((set, i) => `## Set ${i + 1}: ${set.title}\n\n${set.caption}\nhttps://macrosios.com\n\n${set.hashtags.join(" ")}\n`);

writeFileSync(`${OUT_DIR}/captions.md`, `# TikTok captions\n\n${captions.join("\n")}`);
