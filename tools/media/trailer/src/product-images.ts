/**
 * Real product photos for carousel slides and video hooks, keyed by file name under public/carousel/ (tracked).
 * `scripts/images.ts` downloads a missing file from `url`, scaled down to 1600 px on its long edge, never up.
 * Every render writes the images it used, with owner and licence, into the post's sources.md.
 */
export type ImageSource = {
  /** The original file the copy under public/carousel/ came from. */
  url: string;
  /** The page that names the owner and the licence. */
  page: string;
  owner: string;
  license: string;
  /** The small line on the card. */
  credit: string;
  /** Packshots and photos on white sit whole on the white card; scene photos fill it. */
  fit: "contain" | "cover";
  /** An ffmpeg crop applied on download, to trim empty backdrop or a badge printed on the brand's image. Recorded in sources.md. */
  crop?: string;
};

const OFF_CREDIT = "Photo: Open Food Facts contributors, CC BY-SA";

/** An Open Food Facts product photo by barcode and image id (as the product page lists it). */
const off = (code: string, image: string): ImageSource => ({
  url: `https://images.openfoodfacts.org/images/products/${code.slice(0, 3)}/${code.slice(3, 6)}/${code.slice(6, 9)}/${code.slice(9)}/${image}.full.jpg`,
  page: `https://world.openfoodfacts.org/product/${code}`,
  owner: "Open Food Facts contributors",
  license: "CC BY-SA 4.0",
  credit: OFF_CREDIT,
  fit: "contain",
});

/** A restaurant's own product image from its own site (never a delivery app), credited to the brand. */
const brand = (owner: string, url: string, page: string, fit: ImageSource["fit"] = "contain", crop?: string): ImageSource => ({
  url,
  page,
  owner,
  license: `${owner}'s own product image from its site, credited on the card`,
  credit: `Image: ${owner}`,
  fit,
  crop,
});

/** A Wikimedia Commons photo: `file` is the name after File:, `url` the original upload. */
const commons = (file: string, url: string, owner: string, license: string, fit: ImageSource["fit"] = "contain"): ImageSource => ({
  url,
  page: `https://commons.wikimedia.org/wiki/File:${file.replaceAll(" ", "_")}`,
  owner,
  license,
  credit: license === "Public domain" ? `Photo: ${owner}, public domain, Wikimedia Commons` : `Photo: ${owner}, ${license}, Wikimedia Commons`,
  fit,
});

export const IMAGES = {
  // Open Food Facts packshots
  "off-0036632042590.jpg": off("0036632042590", "front_en.164"),
  "off-0888849006632.jpg": off("0888849006632", "front_en.530"),
  "off-0078742016856.jpg": off("0078742016856", "front_en.312"),
  "off-0078742158792.jpg": off("0078742158792", "front_en.4"),
  "off-0034000122967.jpg": off("0034000122967", "front_en.26"),
  "off-0037466015842.jpg": off("0037466015842", "front_en.5"),
  "off-0034000473038.jpg": off("0034000473038", "front_en.21"),
  "off-4099100116366.jpg": off("4099100116366", "front_en.122"),
  "off-0041498146566.jpg": off("0041498146566", "front_en.13"),
  "off-4099100131871.jpg": off("4099100131871", "front_en.64"),
  "off-4099100133554.jpg": off("4099100133554", "front_en.3"),
  "off-0096619335237.jpg": off("0096619335237", "front_en.3"),
  "off-0096619356270.jpg": off("0096619356270", "front_en.3"),
  "off-0000019667553.jpg": off("0000019667553", "front_en.3"),
  "off-0096619637058.jpg": off("0096619637058", "front_en.3"),
  "off-0850251004087.jpg": off("0850251004087", "front_en.16"),
  "off-0028400160148.jpg": off("0028400160148", "front_en.17"),
  // Wikimedia Commons
  "wm-potato-chips.jpg": commons("Potato-Chips.jpg", "https://upload.wikimedia.org/wikipedia/commons/6/69/Potato-Chips.jpg", "Evan-Amos", "Public domain", "cover"),
  "wm-chocolate-chip-cookie.jpg": commons("Choc-Chip-Cookie.jpg", "https://upload.wikimedia.org/wikipedia/commons/1/16/Choc-Chip-Cookie.jpg", "Evan-Amos", "Public domain"),
  "wm-glazed-donut.jpg": commons("Pastry-Donut-Cake-Glazed.jpg", "https://upload.wikimedia.org/wikipedia/commons/4/41/Pastry-Donut-Cake-Glazed.jpg", "Evan-Amos", "Public domain"),
  // Taco Bell (tacobell.com product pages, og:image)
  "tb-cantina-chicken-rolled-quesadilla.jpg": brand("Taco Bell", "https://www.tacobell.com/images/29158_new_cantina_chicken_rolled_quesadilla_1400x800.jpg", "https://www.tacobell.com/food/deals-and-combos/cantina-chicken-rolled-quesadilla", "cover"),
  "tb-chicken-quesadilla.jpg": brand("Taco Bell", "https://www.tacobell.com/images/22321_quesadilla_1400x800.jpg", "https://www.tacobell.com/food/quesadillas/chicken-quesadilla", "cover", "640:560:375:130"),
  "tb-cantina-chicken-bowl.jpg": brand("Taco Bell", "https://www.tacobell.com/images/23473_new_cantina_chicken_bowl_1400x800.jpg", "https://www.tacobell.com/food/deals-and-combos/cantina-chicken-bowl", "cover"),
  "tb-cantina-chicken-soft-taco.jpg": brand("Taco Bell", "https://www.tacobell.com/images/23470_new_cantina_chicken_soft_taco_1400x800.jpg", "https://www.tacobell.com/food/deals-and-combos/cantina-chicken-soft-taco", "cover"),
  "tb-chalupa-supreme.jpg": brand("Taco Bell", "https://www.tacobell.com/images/22850_chalupa_supreme_1400x800.jpg", "https://www.tacobell.com/food/specialties/chalupa-supreme", "cover"),
  "tb-crunchwrap-supreme.jpg": brand("Taco Bell", "https://www.tacobell.com/images/22362_crunchwrap_supreme_1400x800.jpg", "https://www.tacobell.com/food/specialties/crunchwrap-supreme", "cover"),
  "tb-nachos-bellgrande.jpg": brand("Taco Bell", "https://www.tacobell.com/images/22502_nachos_bellgrande_1400x800.jpg", "https://www.tacobell.com/food/nachos/nachos-bellgrande", "cover"),
} satisfies Record<string, ImageSource>;

export type ImageFile = keyof typeof IMAGES;

/** The "## Images" section of sources.md: every image a post shows, with its owner, licence and source. */
export const imagesSection = (files: readonly ImageFile[]) => {
  const unique = [...new Set(files)];

  if (unique.length === 0) return [];

  return ["## Images", "", "| File | Owner | Licence | Source page | Image URL | Crop |", "| --- | --- | --- | --- | --- | --- |",
    ...unique.map((file) => `| ${file} | ${IMAGES[file].owner} | ${IMAGES[file].license} | ${IMAGES[file].page} | ${IMAGES[file].url} | ${IMAGES[file].crop ?? "none"} |`), ""];
};
