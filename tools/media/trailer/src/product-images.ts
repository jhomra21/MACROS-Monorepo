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
  /** An ffmpeg crop (w:h:x:y) applied on download, to trim empty backdrop or a badge printed on the brand's image. Recorded in sources.md. */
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
const commons = (file: string, url: string, owner: string, license: string, fit: ImageSource["fit"] = "contain", crop?: string): ImageSource => ({
  url,
  page: `https://commons.wikimedia.org/wiki/File:${file.replaceAll(" ", "_")}`,
  owner,
  license,
  credit: license === "Public domain" ? `Photo: ${owner}, public domain, Wikimedia Commons` : `Photo: ${owner}, ${license}, Wikimedia Commons`,
  fit,
  crop,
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
  "wm-avocado.jpg": commons("Avocado Hass - single and halved.jpg", "https://upload.wikimedia.org/wikipedia/commons/c/c9/Avocado_Hass_-_single_and_halved.jpg", "Ivar Leidus", "CC BY-SA 4.0", "cover"),
  "wm-peanut-butter.jpg": commons("Peanut butter glass 3.jpg", "https://upload.wikimedia.org/wikipedia/commons/b/b0/Peanut_butter_glass_3.jpg", "Shisma", "CC BY 4.0", "cover"),
  "wm-panda-fried-rice.jpg": commons("Panda Express - 9426393542.jpg", "https://upload.wikimedia.org/wikipedia/commons/e/ea/Panda_Express_-_9426393542.jpg", "vagueonthehow", "CC BY 2.0", "cover", "3500:2100:1450:1400"),
  "wm-teriyaki-chicken.jpg": commons("Chicken teriyaki.jpg", "https://upload.wikimedia.org/wikipedia/commons/c/c3/Chicken_teriyaki.jpg", "Blue Lotus (Flickr)", "CC BY 2.0", "cover"),
  "wm-fries.jpg": commons("BK-French-Fries.jpg", "https://upload.wikimedia.org/wikipedia/commons/5/56/BK-French-Fries.jpg", "Evan-Amos", "CC0", "cover"),
  "wm-cheese-pizza-slice.jpg": commons("Slice of cheese pizza.jpg", "https://upload.wikimedia.org/wikipedia/commons/9/95/Slice_of_cheese_pizza.jpg", "ShakataGaNai", "CC BY 3.0", "cover"),
  "wm-eggnog.jpg": commons("Eggnog at Patrona - December 2023 - Sarah Stierch 01.jpg", "https://upload.wikimedia.org/wikipedia/commons/0/0d/Eggnog_at_Patrona_-_December_2023_-_Sarah_Stierch_01.jpg", "Sarah Stierch (Missvain)", "CC BY 4.0", "cover", "2600:2600:212:500"),
  "wm-glazed-donut.jpg": commons("Pastry-Donut-Cake-Glazed.jpg", "https://upload.wikimedia.org/wikipedia/commons/4/41/Pastry-Donut-Cake-Glazed.jpg", "Evan-Amos", "Public domain"),
  // Taco Bell (tacobell.com product pages, og:image)
  "tb-cantina-chicken-rolled-quesadilla.jpg": brand("Taco Bell", "https://www.tacobell.com/images/29158_new_cantina_chicken_rolled_quesadilla_1400x800.jpg", "https://www.tacobell.com/food/deals-and-combos/cantina-chicken-rolled-quesadilla", "cover"),
  "tb-chicken-quesadilla.jpg": brand("Taco Bell", "https://www.tacobell.com/images/22321_quesadilla_1400x800.jpg", "https://www.tacobell.com/food/quesadillas/chicken-quesadilla", "cover", "640:560:375:130"),
  "tb-cantina-chicken-bowl.jpg": brand("Taco Bell", "https://www.tacobell.com/images/23473_new_cantina_chicken_bowl_1400x800.jpg", "https://www.tacobell.com/food/deals-and-combos/cantina-chicken-bowl", "cover"),
  "tb-cantina-chicken-soft-taco.jpg": brand("Taco Bell", "https://www.tacobell.com/images/23470_new_cantina_chicken_soft_taco_1400x800.jpg", "https://www.tacobell.com/food/deals-and-combos/cantina-chicken-soft-taco", "cover"),
  "tb-chalupa-supreme.jpg": brand("Taco Bell", "https://www.tacobell.com/images/22850_chalupa_supreme_1400x800.jpg", "https://www.tacobell.com/food/specialties/chalupa-supreme", "cover"),
  "tb-crunchwrap-supreme.jpg": brand("Taco Bell", "https://www.tacobell.com/images/22362_crunchwrap_supreme_1400x800.jpg", "https://www.tacobell.com/food/specialties/crunchwrap-supreme", "cover"),
  "tb-nachos-bellgrande.jpg": brand("Taco Bell", "https://www.tacobell.com/images/22502_nachos_bellgrande_1400x800.jpg", "https://www.tacobell.com/food/nachos/nachos-bellgrande", "cover"),
  // Chick-fil-A (chick-fil-a.com menu pages, og:image)
  "cfa-grilled-nuggets-12.png": brand("Chick-fil-A", "https://www.chick-fil-a.com/wp-content/uploads/sites/2/2025/06/0003s_0041_5BFeed5D_0001s_0001_Entrees_Grilled-Nuggets_12ct.png", "https://www.chick-fil-a.com/menu/catering-entrees/12-ct-grilled-nuggets", "contain", "560:400:120:220"),
  "cfa-cobb-salad.png": brand("Chick-fil-A", "https://www.chick-fil-a.com/wp-content/uploads/sites/2/2025/06/cobb_friedNug_nodressing_deskv2.png", "https://www.chick-fil-a.com/menu/salads/cobb-salad", "contain", "700:480:62:228"),
  "cfa-sauce.png": brand("Chick-fil-A", "https://www.chick-fil-a.com/wp-content/uploads/sites/2/2025/06/Sauce_CFA-Sauce_Desk.png", "https://www.chick-fil-a.com/menu/sauces/chick-fil-a-sauce", "contain", "400:480:206:145"),
  "cfa-chicken-sandwich.png": brand("Chick-fil-A", "https://www.chick-fil-a.com/wp-content/uploads/sites/2/2025/06/Jul19_CFASandwich_desktop800.png", "https://www.chick-fil-a.com/menu/entrees/chick-fil-a-chicken-sandwich", "contain", "760:460:40:210"),
  // Starbucks (starbucks.com product pages; image URL from the page's product data)
  "sbux-butter-croissant.png": brand("Starbucks", "https://cloudassets.starbucks.com/is/image/sbuxcorp/SBX20210915_Croissant-onGreen?wid=1500&fmt=png-alpha", "https://www.starbucks.com/menu/product/1033/single", "cover", "760:760:386:387"),
  "sbux-egg-white-egg-bites.png": brand("Starbucks", "https://cloudassets.starbucks.com/is/image/sbuxcorp/EggWhiteRoastedRedPepperEggBites?wid=1500&fmt=png-alpha", "https://www.starbucks.com/menu/product/2122117/single", "cover", "760:760:394:378"),
  // McDonald's (mcdonalds.com product page)
  "mcd-egg-mcmuffin.png": brand("McDonald's", "https://s7d1.scene7.com/is/image/mcdonalds/DC_202602_0046_EggMcMuffin_Protein_1564x1564?wid=1564&hei=1564&fmt=png-alpha", "https://www.mcdonalds.com/us/en-us/product/egg-mcmuffin.html", "contain", "1300:1000:140:540"),
  // Panera (panerabread.com product pages; the original of each page's hero image, saved through a browser)
  "panera-mitten-cookie.jpg": brand("Panera Bread", "https://www.panerabread.com/content/dam/panerabread/menu-omni/integrated-web/detail/mitten-cookie-bt.jpg", "https://www.panerabread.com/en-us/menu/products/mitten-cookie.html", "cover", "1400:1400:150:80"),
  "panera-signature-hot-chocolate.jpg": brand("Panera Bread", "https://www.panerabread.com/content/dam/panerabread/menu-omni/integrated-web/detail/signature-hot-chocolate-medium.jpg", "https://www.panerabread.com/en-us/menu/products/signature-hot-chocolate.html", "cover", "1500:1500:274:76"),
  "panera-green-goddess-cobb.jpg": brand("Panera Bread", "https://www.panerabread.com/content/dam/panerabread/menu-omni/integrated-web/detail/green-goddess-chicken-cobb-salad-sliced-chicken-whole.jpg", "https://www.panerabread.com/en-us/menu/products/green-goddess-chicken-cobb-salad.html", "cover", "1500:1500:274:38"),
  "panera-chicken-roma-asiago-bagel-stack.jpg": brand("Panera Bread", "https://www.panerabread.com/content/dam/panerabread/menu-omni/integrated-web/detail/chicken-roma-asiago-bagel-melt-whole.jpg", "https://www.panerabread.com/en-us/menu/products/chicken-roma-asiago-bagel-stack.html", "cover", "1500:1500:274:38"),
  "panera-homestyle-chicken-noodle-soup.jpg": brand("Panera Bread", "https://www.panerabread.com/content/dam/panerabread/menu-omni/integrated-web/detail/homestyle-chicken-noodle-soup-bowl.jpg", "https://www.panerabread.com/en-us/menu/products/homestyle-chicken-noodle-soup.html", "cover", "1500:1500:0:38"),
  "panera-chipotle-chicken-avo-melt.jpg": brand("Panera Bread", "https://www.panerabread.com/content/dam/panerabread/menu-omni/integrated-web/detail/chipotle-chicken-avo-melt-whole-bt.jpg", "https://www.panerabread.com/en-us/menu/products/chipotle-chicken-avo-melt.html", "cover", "1500:1500:274:38"),
  "panera-steak-and-wake.jpg": brand("Panera Bread", "https://www.panerabread.com/content/dam/panerabread/menu-omni/integrated-web/detail/ciabatta-steak-egg-and-cheese.jpg", "https://www.panerabread.com/content/panerabread_com/en-us/menu/products/steak-and-wake.html", "cover", "1500:1500:274:38"),
} satisfies Record<string, ImageSource>;

export type ImageFile = keyof typeof IMAGES;

/** The "## Images" section of sources.md: every image a post shows, with its owner, licence and source. */
export const imagesSection = (files: readonly ImageFile[]) => {
  const unique = [...new Set(files)];

  if (unique.length === 0) return [];

  return ["## Images", "", "| File | Owner | Licence | Source page | Image URL | Crop |", "| --- | --- | --- | --- | --- | --- |",
    ...unique.map((file) => `| ${file} | ${IMAGES[file].owner} | ${IMAGES[file].license} | ${IMAGES[file].page} | ${IMAGES[file].url} | ${IMAGES[file].crop ?? "none"} |`), ""];
};
