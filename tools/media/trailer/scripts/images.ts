import { existsSync, rmSync } from "node:fs";
import { IMAGES, type ImageFile, type ImageSource } from "../src/product-images.ts";
import { fromRoot, run } from "./paths.ts";

const DIR = fromRoot("tools/media/trailer/public/carousel");

/** Wikimedia and Open Food Facts ask for a descriptive user agent; some brand sites refuse anything but a browser's. */
const userAgent = (url: string) => /wikimedia\.org|openfoodfacts\.org/.test(url)
  ? "MACROS-media/1.0 (https://macrosios.com; jhonra@icloud.com)"
  : "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0 Safari/537.36";

const scaleDown = (edge = 1600) => `scale='min(${edge},iw)':'min(${edge},ih)':force_original_aspect_ratio=decrease`;

/** Downloads every listed image that is not under public/carousel/ yet, scaled down to its `maxEdge` (1600 px by default) on its long edge, never up. */
export const ensureImages = (files: readonly ImageFile[]) => {
  for (const file of new Set(files)) {
    const out = `${DIR}/${file}`;

    if (existsSync(out)) continue;
    const raw = `${out}.download`;
    const { url, crop, maxEdge }: ImageSource = IMAGES[file];
    const filters = crop ? [`crop=${crop}`, scaleDown(maxEdge)] : [scaleDown(maxEdge)];

    // Sites that refuse curl (Panera) are saved to `<file>.download` from a browser first; the crop and scale still apply.
    if (!existsSync(raw)) run(["curl", "-sSfL", "--max-time", "90", "-A", userAgent(url), "-o", raw, url]);
    run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", raw, "-vf", filters.join(","), "-frames:v", "1",
      ...(file.endsWith(".png") ? [] : ["-q:v", "2"]), out]);
    rmSync(raw);
  }
};
