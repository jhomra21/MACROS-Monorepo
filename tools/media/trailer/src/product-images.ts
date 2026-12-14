import type { Brand } from "./brand-logos";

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
  /** Long-edge cap on download in px (default 1600), for large brand originals the cards never need in full. */
  maxEdge?: number;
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
  license: `${owner.endsWith("'s") ? owner : `${owner}'s`} own product image from its site, credited on the card`,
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
  "off-0009800120246.jpg": off("0009800120246", "front_en.3"),
  "off-0027000623176.jpg": off("0027000623176", "front_en.31"),
  "off-0027000623183.jpg": off("0027000623183", "front_en.58"),
  "off-0040000004325.jpg": off("0040000004325", "front_en.46"),
  "off-0034000560028.jpg": off("0034000560028", "front_en.32"),
  "off-0041498146566.jpg": off("0041498146566", "front_en.13"),
  "off-4099100131871.jpg": off("4099100131871", "front_en.64"),
  "off-4099100133554.jpg": off("4099100133554", "front_en.3"),
  "off-0096619335237.jpg": off("0096619335237", "front_en.3"),
  "off-0096619356270.jpg": off("0096619356270", "front_en.3"),
  "off-0000019667553.jpg": off("0000019667553", "front_en.3"),
  "off-0096619637058.jpg": off("0096619637058", "front_en.3"),
  "off-0850251004087.jpg": off("0850251004087", "front_en.16"),
  "off-0028400160148.jpg": off("0028400160148", "front_en.17"),
  "off-0071921232986.jpg": off("0071921232986", "front_en.30"),
  "off-0816925020272.jpg": off("0816925020272", "front_en.7"),
  "off-0046100007150.jpg": off("0046100007150", "front_en.47"),
  "off-0049900200011.jpg": off("0049900200011", "front_en.3"),
  "off-0034000122486.jpg": off("0034000122486", "front_en.19"),
  "off-0853762002894.jpg": off("0853762002894", "front_en.22"),
  "off-0070920476568.jpg": off("0070920476568", "front_en.22"),
  "off-0041220103959.jpg": off("0041220103959", "front_en.3"),
  "off-0193968901394.jpg": off("0193968901394", "front_en.4"),
  "off-0078783000418.jpg": off("0078783000418", "front_en.35"),
  "off-0041790002256.jpg": off("0041790002256", "front_en.29"),
  "off-0016000124950.jpg": off("0016000124950", "front_en.44"),
  // Wikimedia Commons
  "wm-ferrero-rocher-single.jpg": commons("Ferrero Rocher 1pcs 20141224.jpg", "https://upload.wikimedia.org/wikipedia/commons/2/2f/Ferrero_Rocher_1pcs_20141224.jpg", "Solomon203", "CC BY-SA 4.0", "cover"),
  "wm-ferrero-rocher-pair.jpg": commons("HK food 金莎朱古力 Ferrero Rocher chocolate balls January 2024 R12S 01.jpg", "https://upload.wikimedia.org/wikipedia/commons/f/f2/HK_food_%E9%87%91%E8%8E%8E%E6%9C%B1%E5%8F%A4%E5%8A%9B_Ferrero_Rocher_chocolate_balls_January_2024_R12S_01.jpg", "MOK Min WRAKEI", "CC0", "cover"),
  "wm-iced-tree-cookies.jpg": commons("Christmas tree sugar cookies, December 2008.jpg", "https://upload.wikimedia.org/wikipedia/commons/2/21/Christmas_tree_sugar_cookies%2C_December_2008.jpg", "Kristin Ausk", "CC BY-SA 2.0", "cover"),
  "wm-molasses-cookie.jpg": commons("2026-01-06 22 09 32 Molasses cookie in Westampton Township, Burlington County, New Jersey.jpg", "https://upload.wikimedia.org/wikipedia/commons/1/16/2026-01-06_22_09_32_Molasses_cookie_in_Westampton_Township%2C_Burlington_County%2C_New_Jersey.jpg", "Famartin", "CC BY-SA 4.0", "cover"),
  "wm-pb-blossom.jpg": commons("2022-01-01 00 57 47 A Hershey Kiss cookies in the Dulles section of Sterling, Loudoun County, Virginia.jpg", "https://upload.wikimedia.org/wikipedia/commons/e/ea/2022-01-01_00_57_47_A_Hershey_Kiss_cookies_in_the_Dulles_section_of_Sterling%2C_Loudoun_County%2C_Virginia.jpg", "Famartin", "CC BY-SA 4.0", "cover"),
  "wm-shortbread-fingers.jpg": commons("Scottisch Shortbread.jpg", "https://upload.wikimedia.org/wikipedia/commons/0/08/Scottisch_Shortbread.jpg", "Thorsten Alge", "Public domain", "cover"),
  "wm-potato-chips.jpg": commons("Potato-Chips.jpg", "https://upload.wikimedia.org/wikipedia/commons/6/69/Potato-Chips.jpg", "Evan-Amos", "Public domain", "cover"),
  "wm-chocolate-chip-cookie.jpg": commons("Choc-Chip-Cookie.jpg", "https://upload.wikimedia.org/wikipedia/commons/1/16/Choc-Chip-Cookie.jpg", "Evan-Amos", "Public domain"),
  "wm-avocado.jpg": commons("Avocado Hass - single and halved.jpg", "https://upload.wikimedia.org/wikipedia/commons/c/c9/Avocado_Hass_-_single_and_halved.jpg", "Ivar Leidus", "CC BY-SA 4.0", "cover"),
  "wm-peanut-butter.jpg": commons("Peanut butter glass 3.jpg", "https://upload.wikimedia.org/wikipedia/commons/b/b0/Peanut_butter_glass_3.jpg", "Shisma", "CC BY 4.0", "cover"),
  "wm-panda-fried-rice.jpg": commons("Panda Express - 9426393542.jpg", "https://upload.wikimedia.org/wikipedia/commons/e/ea/Panda_Express_-_9426393542.jpg", "vagueonthehow", "CC BY 2.0", "cover", "3500:2100:1450:1400"),
  "wm-teriyaki-chicken.jpg": commons("Chicken teriyaki.jpg", "https://upload.wikimedia.org/wikipedia/commons/c/c3/Chicken_teriyaki.jpg", "Blue Lotus (Flickr)", "CC BY 2.0", "cover"),
  "wm-fries.jpg": commons("BK-French-Fries.jpg", "https://upload.wikimedia.org/wikipedia/commons/5/56/BK-French-Fries.jpg", "Evan-Amos", "CC0", "cover"),
  "wm-cheese-pizza-slice.jpg": commons("Slice of cheese pizza.jpg", "https://upload.wikimedia.org/wikipedia/commons/9/95/Slice_of_cheese_pizza.jpg", "ShakataGaNai", "CC BY 3.0", "cover"),
  "wm-eggnog.jpg": commons("Eggnog at Patrona - December 2023 - Sarah Stierch 01.jpg", "https://upload.wikimedia.org/wikipedia/commons/0/0d/Eggnog_at_Patrona_-_December_2023_-_Sarah_Stierch_01.jpg", "Sarah Stierch", "CC BY 4.0", "cover", "2600:2600:212:500"),
  "wm-popcorn.jpg": commons("Popcorn in a bowl.jpg", "https://upload.wikimedia.org/wikipedia/commons/c/c0/Popcorn_in_a_bowl.jpg", "Ziongarage", "CC0", "cover"),
  "wm-grapes.png": commons("Grapes bunch green.png", "https://upload.wikimedia.org/wikipedia/commons/1/1e/Grapes_bunch_green.png", "Andrikkos", "Public domain", "contain"),
  "wm-raisins.jpg": commons("Sunmaid-Raisin-Pile.jpg", "https://upload.wikimedia.org/wikipedia/commons/5/5d/Sunmaid-Raisin-Pile.jpg", "Evan-Amos", "CC0", "cover"),
  "wm-baked-potato.jpg": commons("BakedPotatoWithButter.jpg", "https://upload.wikimedia.org/wikipedia/commons/9/93/BakedPotatoWithButter.jpg", "Renee Comet", "Public domain", "cover"),
  "wm-plain-yogurt.jpg": commons("Plain Yogurt.jpg", "https://upload.wikimedia.org/wikipedia/commons/1/1b/Plain_Yogurt.jpg", "Alabama Extension", "CC0", "cover"),
  "wm-vanilla-ice-cream.jpg": commons("Vanilla bean ice cream (3086700978).jpg", "https://upload.wikimedia.org/wikipedia/commons/2/24/Vanilla_bean_ice_cream_%283086700978%29.jpg", "a.pasquier", "CC BY-SA 2.0", "cover"),
  "wm-stuffing.jpg": commons("Stuffing for Thanksgiving Dinner.jpg", "https://upload.wikimedia.org/wikipedia/commons/b/b4/Stuffing_for_Thanksgiving_Dinner.jpg", "Dorevabelfiore", "CC BY-SA 4.0", "cover"),
  "wm-mashed-potatoes.jpg": commons("MashedPotatoes.jpg", "https://upload.wikimedia.org/wikipedia/commons/3/39/MashedPotatoes.jpg", "Renee Comet", "Public domain", "cover"),
  "wm-dinner-rolls.jpg": commons("Hawaiian sweet bread rolls.jpg", "https://upload.wikimedia.org/wikipedia/commons/1/17/Hawaiian_sweet_bread_rolls.jpg", "hawaiianfoodrecipe", "CC BY 2.0", "cover"),
  "wm-cranberry-sauce.jpg": commons("Cranberry sauce for roast turkey.jpg", "https://upload.wikimedia.org/wikipedia/commons/6/6b/Cranberry_sauce_for_roast_turkey.jpg", "Burkhard Mücke", "CC BY-SA 4.0", "cover"),
  "wm-hot-cocoa.jpg": commons("Dark Hot Chocolate, San Churro Leederville, 2026 (02).jpg", "https://upload.wikimedia.org/wikipedia/commons/7/76/Dark_Hot_Chocolate%2C_San_Churro_Leederville%2C_2026_%2802%29.jpg", "Bahnfrend", "CC BY-SA 4.0", "cover"),
  "wm-apple-juice.jpg": commons("EmiMa-068.jpg", "https://upload.wikimedia.org/wikipedia/commons/7/7b/EmiMa-068.jpg", "Emanuel Jöbstl, Martin Thoma", "CC0", "cover"),
  "wm-turkey-breast.jpg": commons("Cooked turkey breast - November 2023 - Sarah Stierch.jpg", "https://upload.wikimedia.org/wikipedia/commons/f/f5/Cooked_turkey_breast_-_November_2023_-_Sarah_Stierch.jpg", "Sarah Stierch", "CC BY 4.0", "cover"),
  "wm-blueberry-muffin.jpg": commons("Muffin NIH.jpg", "https://upload.wikimedia.org/wikipedia/commons/8/8a/Muffin_NIH.jpg", "Renee Comet", "Public domain", "contain"),
  "wm-croissant.jpg": commons("Croissant 3.jpg", "https://upload.wikimedia.org/wikipedia/commons/a/a6/Croissant_3.jpg", "Maffeth.opiana", "CC BY-SA 4.0", "cover"),
  "wm-fried-eggs.jpg": commons("Two fried eggs.jpg", "https://upload.wikimedia.org/wikipedia/commons/b/b1/Two_fried_eggs.jpg", "Balise42", "CC BY-SA 4.0", "cover"),
  "wm-boiled-egg.jpg": commons("Boiled Egg - Crossection.jpg", "https://upload.wikimedia.org/wikipedia/commons/a/a4/Boiled_Egg_-_Crossection.jpg", "Ramesh NG", "CC BY-SA 2.0", "cover"),
  "wm-beef-jerky.jpg": commons("Jerky (1).jpg", "https://upload.wikimedia.org/wikipedia/commons/6/64/Jerky_%281%29.jpg", "Larry Jacobsen", "CC BY 2.0", "cover"),
  "wm-string-cheese.jpg": commons("String cheese.jpg", "https://upload.wikimedia.org/wikipedia/commons/3/38/String_cheese.jpg", "Lee Dong-won", "CC0", "cover"),
  "wm-hot-dog.jpg": commons("Hot dog 01.jpg", "https://upload.wikimedia.org/wikipedia/commons/a/ad/Hot_dog_01.jpg", "stu_spivack", "CC BY-SA 2.0", "cover"),
  "wm-pumpkin-pie.jpg": commons("Pumpkin-Pie-Slice.jpg", "https://upload.wikimedia.org/wikipedia/commons/8/84/Pumpkin-Pie-Slice.jpg", "Evan-Amos", "CC BY-SA 3.0", "contain"),
  "wm-plain-bagel.jpg": commons("Bagel-Plain-Alt.jpg", "https://upload.wikimedia.org/wikipedia/commons/1/1d/Bagel-Plain-Alt.jpg", "Evan-Amos", "Public domain", "contain"),
  "wm-almonds.jpg": commons("Almonds 1.jpg", "https://upload.wikimedia.org/wikipedia/commons/0/06/Almonds_1.jpg", "David R. Tribble", "CC BY-SA 3.0", "cover"),
  "wm-fried-chicken-leg.jpg": commons("Fried-Chicken-Set.jpg", "https://upload.wikimedia.org/wikipedia/commons/2/2c/Fried-Chicken-Set.jpg", "Evan-Amos", "CC0", "contain", "2215:1440:320:2120"),
  "wm-glazed-donut.jpg": commons("Pastry-Donut-Cake-Glazed.jpg", "https://upload.wikimedia.org/wikipedia/commons/4/41/Pastry-Donut-Cake-Glazed.jpg", "Evan-Amos", "Public domain"),
  "wm-panda-orange-chicken.jpg": commons("Panda Express side of Orange Chicken (27627715120).jpg", "https://upload.wikimedia.org/wikipedia/commons/6/68/Panda_Express_side_of_Orange_Chicken_%2827627715120%29.jpg", "Willis Lam", "CC BY-SA 2.0", "cover"),
  "wm-panda-broccoli-beef.jpg": commons("Panda Express (5332488770).jpg", "https://upload.wikimedia.org/wikipedia/commons/9/9c/Panda_Express_%285332488770%29.jpg", "Michael Ocampo", "CC BY 2.0", "cover", "1400:1150:430:420"),
  "wm-fudge-squares.jpg": commons("Quick fudge - six squares.jpg", "https://upload.wikimedia.org/wikipedia/commons/c/c5/Quick_fudge_-_six_squares.jpg", "Simon Cousins", "CC BY 2.0", "cover"),
  "wm-roasted-sweet-potato.jpg": commons("Roasted sweet potato.jpg", "https://upload.wikimedia.org/wikipedia/commons/7/78/Roasted_sweet_potato.jpg", "Silentpilot", "CC0", "cover"),
  "wm-pecan-pie-slice.jpg": commons("Pecan pie slice (cropped).jpg", "https://upload.wikimedia.org/wikipedia/commons/4/48/Pecan_pie_slice_%28cropped%29.jpg", "Stu Spivack", "CC BY-SA 2.0"),
  "wm-banana.jpg": commons("Banana-Single.jpg", "https://upload.wikimedia.org/wikipedia/commons/8/8a/Banana-Single.jpg", "Evan-Amos", "CC BY-SA 3.0"),
  "wm-apple.jpg": commons("Apple (1).jpg", "https://upload.wikimedia.org/wikipedia/commons/b/b1/Apple_%281%29.jpg", "Renee Comet", "Public domain"),
  // F8 meal ingredients (Wikimedia Commons)
  "wm-raw-chicken-slices.jpg": commons("Raw chicken slices.jpg", "https://upload.wikimedia.org/wikipedia/commons/b/b8/Raw_chicken_slices.jpg", "kakyusei", "CC0", "cover"),
  "wm-bowl-of-rice.jpg": commons("A bowl of rice.jpg", "https://upload.wikimedia.org/wikipedia/commons/d/d6/A_bowl_of_rice.jpg", "Douglas Perkins", "CC0", "cover"),
  "wm-broccoli-florets.jpg": commons("Broccoli florets on ice.jpg", "https://upload.wikimedia.org/wikipedia/commons/4/48/Broccoli_florets_on_ice.jpg", "Jeffery Martin", "CC0", "cover"),
  "wm-olive-oil-bottle.jpg": commons("Bottle of olive oil.jpg", "https://upload.wikimedia.org/wikipedia/commons/1/13/Bottle_of_olive_oil.jpg", "margenauer from Pixabay", "CC0", "cover"),
  "wm-ground-turkey.jpg": commons("Ground turkey (4515834437).jpg", "https://upload.wikimedia.org/wikipedia/commons/c/c4/Ground_turkey_%284515834437%29.jpg", "Michael Coté", "CC BY 2.0", "cover"),
  "wm-black-beans.jpg": commons("Black Beans 2.JPG", "https://upload.wikimedia.org/wikipedia/commons/b/b4/Black_Beans_2.JPG", "Wilfredo Rodríguez", "CC BY-SA 3.0", "cover"),
  "wm-salsa.jpg": commons("Bowl of salsa.jpg", "https://upload.wikimedia.org/wikipedia/commons/e/e5/Bowl_of_salsa.jpg", "debaird", "CC BY-SA 2.0", "cover"),
  "wm-cheddar.jpg": commons("Somerset-Cheddar.jpg", "https://upload.wikimedia.org/wikipedia/commons/1/18/Somerset-Cheddar.jpg", "J.P.Lon", "CC BY-SA 3.0", "cover"),
  "wm-ground-beef.jpg": commons("Hakket-oksekoed.jpg", "https://upload.wikimedia.org/wikipedia/commons/6/65/Hakket-oksekoed.jpg", "Gajda-13", "CC BY-SA 3.0", "cover"),
  "wm-soy-sauce.jpg": commons("Soy sauce 2.jpg", "https://upload.wikimedia.org/wikipedia/commons/6/63/Soy_sauce_2.jpg", "National Institute of Korean Language", "CC BY-SA 2.0 KR", "cover"),
  "wm-salmon-fillet.jpg": commons("Salmon2.jpg", "https://upload.wikimedia.org/wikipedia/commons/9/98/Salmon2.jpg", "Tiia Monto", "CC BY-SA 3.0", "cover"),
  "wm-russet-potato.jpg": commons("Russet Potato (20692852716).jpg", "https://upload.wikimedia.org/wikipedia/commons/3/31/Russet_Potato_%2820692852716%29.jpg", "Willis Lam", "CC BY-SA 2.0", "cover"),
  "wm-green-beans.jpg": commons("Macro of Fresh Green Beans Buncis.jpg", "https://upload.wikimedia.org/wikipedia/commons/8/83/Macro_of_Fresh_Green_Beans_Buncis.jpg", "Undeka 11", "CC BY-SA 4.0", "cover"),
  "wm-canned-tuna.jpg": commons("Lata de atún-Albo.jpg", "https://upload.wikimedia.org/wikipedia/commons/a/a7/Lata_de_at%C3%BAn-Albo.jpg", "Tamorlan", "CC BY 3.0", "cover"),
  "wm-penne.jpg": commons("Penne rigate.jpg", "https://upload.wikimedia.org/wikipedia/commons/6/61/Penne_rigate.jpg", "Stilfehler", "CC BY-SA 3.0", "cover"),
  "wm-frozen-peas.jpg": commons("Frozen Peas (8042519481).jpg", "https://upload.wikimedia.org/wikipedia/commons/7/7b/Frozen_Peas_%288042519481%29.jpg", "Paul Wilkinson", "CC BY 2.0", "cover"),
  "wm-eggs-carton.jpg": commons("6-Pack-Chicken-Eggs.jpg", "https://upload.wikimedia.org/wikipedia/commons/1/12/6-Pack-Chicken-Eggs.jpg", "Evan-Amos", "Public domain", "cover"),
  "wm-spinach-leaves.jpg": commons("774Spinach leaves 02.jpg", "https://upload.wikimedia.org/wikipedia/commons/6/6f/774Spinach_leaves_02.jpg", "Judgefloro", "CC0", "cover"),
  "wm-wheat-bread-slice.jpg": commons("2019-02-06 21 05 59 A single slice of Arnold Whole Grain 100% Wheat Bread in Dunn Loring, Fairfax County, Virginia.jpg", "https://upload.wikimedia.org/wikipedia/commons/f/f2/2019-02-06_21_05_59_A_single_slice_of_Arnold_Whole_Grain_100%25_Wheat_Bread_in_Dunn_Loring%2C_Fairfax_County%2C_Virginia.jpg", "Famartin", "CC BY-SA 4.0", "cover"),
  "wm-flour-tortillas.jpg": commons("NCI flour tortillas.jpg", "https://upload.wikimedia.org/wikipedia/commons/5/56/NCI_flour_tortillas.jpg", "National Cancer Institute", "Public domain", "cover"),
  "wm-mozzarella.jpg": commons("Mozzarella cheese.jpg", "https://upload.wikimedia.org/wikipedia/commons/5/50/Mozzarella_cheese.jpg", "Jon Sullivan", "Public domain", "cover"),
  "wm-red-bell-pepper.jpg": commons("Red bell pepper.jpg", "https://upload.wikimedia.org/wikipedia/commons/5/5c/Red_bell_pepper.jpg", "AntanO", "CC BY-SA 4.0", "cover"),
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
  "mcd-cheeseburger.png": brand("McDonald's", "https://s7d1.scene7.com/is/image/mcdonalds/DC_202302_0003-999_CheeseburgerAlt_Protein_1564x1564?wid=1564&hei=1564&fmt=png-alpha", "https://www.mcdonalds.com/us/en-us/product/cheeseburger.html", "contain", "1360:900:110:600"),
  "mcd-medium-fries.png": brand("McDonald's", "https://s7d1.scene7.com/is/image/mcdonalds/DC_202002_8932_MediumFries_1564x1564-1?wid=1564&hei=1564&fmt=png-alpha", "https://www.mcdonalds.com/us/en-us/product/medium-french-fries.html", "contain", "1340:1360:190:180"),
  // Panera (panerabread.com product pages; the original of each page's hero image, saved through a browser)
  "panera-mitten-cookie.jpg": brand("Panera Bread", "https://www.panerabread.com/content/dam/panerabread/menu-omni/integrated-web/detail/mitten-cookie-bt.jpg", "https://www.panerabread.com/en-us/menu/products/mitten-cookie.html", "cover", "1400:1400:150:80"),
  "panera-signature-hot-chocolate.jpg": brand("Panera Bread", "https://www.panerabread.com/content/dam/panerabread/menu-omni/integrated-web/detail/signature-hot-chocolate-medium.jpg", "https://www.panerabread.com/en-us/menu/products/signature-hot-chocolate.html", "cover", "1500:1500:274:76"),
  "panera-green-goddess-cobb.jpg": brand("Panera Bread", "https://www.panerabread.com/content/dam/panerabread/menu-omni/integrated-web/detail/green-goddess-chicken-cobb-salad-sliced-chicken-whole.jpg", "https://www.panerabread.com/en-us/menu/products/green-goddess-chicken-cobb-salad.html", "cover", "1500:1500:274:38"),
  "panera-chicken-roma-asiago-bagel-stack.jpg": brand("Panera Bread", "https://www.panerabread.com/content/dam/panerabread/menu-omni/integrated-web/detail/chicken-roma-asiago-bagel-melt-whole.jpg", "https://www.panerabread.com/en-us/menu/products/chicken-roma-asiago-bagel-stack.html", "cover", "1500:1500:274:38"),
  "panera-homestyle-chicken-noodle-soup.jpg": brand("Panera Bread", "https://www.panerabread.com/content/dam/panerabread/menu-omni/integrated-web/detail/homestyle-chicken-noodle-soup-bowl.jpg", "https://www.panerabread.com/en-us/menu/products/homestyle-chicken-noodle-soup.html", "cover", "1500:1500:0:38"),
  "panera-chipotle-chicken-avo-melt.jpg": brand("Panera Bread", "https://www.panerabread.com/content/dam/panerabread/menu-omni/integrated-web/detail/chipotle-chicken-avo-melt-whole-bt.jpg", "https://www.panerabread.com/en-us/menu/products/chipotle-chicken-avo-melt.html", "cover", "1500:1500:274:38"),
  "panera-steak-and-wake.jpg": brand("Panera Bread", "https://www.panerabread.com/content/dam/panerabread/menu-omni/integrated-web/detail/ciabatta-steak-egg-and-cheese.jpg", "https://www.panerabread.com/content/panerabread_com/en-us/menu/products/steak-and-wake.html", "cover", "1500:1500:274:38"),
  // Dunkin' (dunkindonuts.com menu category pages; image URLs from the pages)
  "dunkin-pm-coffee-chiller.jpg": brand("Dunkin'", "https://thevault.inspirebrands.com/transform/1d494cde-ffe9-4369-9494-515e88c7a0d3/26_DKN_3196900_T1_OD_W9-App-Product-Imagery_Peppermint-Mocha-Coffee-Chiller_MBDP_4000x3000", "https://www.dunkindonuts.com/menu/categories/holiday-lattes-more", "contain", "1026:1940:984:128"),
  "dunkin-sourdough-breakfast-sandwich.png": brand("Dunkin'", "https://imagedelivery.net/cyuZzWywsYlsu7DPQZIgOg/dunkin-menu/6a95dcad-b37b-4cfa-e89e-35099a72b700/f=png,w=1500", "https://www.dunkindonuts.com/menu/categories/sandwiches-wraps", "contain", "1456:692:42:202"),
  "dunkin-turkey-sausage-egg-cheese.png": brand("Dunkin'", "https://imagedelivery.net/cyuZzWywsYlsu7DPQZIgOg/dunkin-menu/e40860c7-6d7f-4587-0d99-4ed964eeab00/f=png,w=1500", "https://www.dunkindonuts.com/menu/categories/sandwiches-wraps", "contain", "1362:946:100:78"),
  "dunkin-omelet-bites.png": brand("Dunkin'", "https://imagedelivery.net/cyuZzWywsYlsu7DPQZIgOg/dunkin-menu/dc0ac3b8-e44c-4092-61cb-747dc0f49b00/f=png,w=1500", "https://www.dunkindonuts.com/menu/categories/savory-bites", "contain", "1463:798:37:167"),
  "dunkin-turkey-sausage-wake-up-wrap.jpg": brand("Dunkin'", "https://imagedelivery.net/cyuZzWywsYlsu7DPQZIgOg/dunkin-menu/6b251d3e-a7d5-44cd-41a1-e173dd9f6300/f=png,w=1500", "https://www.dunkindonuts.com/menu/categories/sandwiches-wraps", "contain", "1364:614:70:22"),
  "dunkin-hot-chocolate.png": brand("Dunkin'", "https://imagedelivery.net/cyuZzWywsYlsu7DPQZIgOg/dunkin-menu/ff16e65b-6319-4d79-640b-a0d78bab1400/f=png,w=1500", "https://www.dunkindonuts.com/menu/categories/hot-drinks", "contain", "690:1014:398:86"),
  "dunkin-pm-signature-latte.jpg": brand("Dunkin'", "https://thevault.inspirebrands.com/transform/2531d0b6-d022-4422-a25b-0a753ba05465/26_DKN_3196900_T1_OD_W9-App-Product-Imagery_Peppermint-Mocha-Signature-Latte_MBDP_4000x3000", "https://www.dunkindonuts.com/menu/categories/hot-drinks", "contain", "1034:1932:982:144"),
  "dunkin-cookie-butter-hot-chocolate.jpg": brand("Dunkin'", "https://thevault.inspirebrands.com/transform/f85156aa-ec16-4503-b2d0-c86aa6d34b4c/26_DKN_3117045_T1_OD_W8-App-Product-Imagery-MBDP_Cookie-Butter-Hot-Chocolate", "https://www.dunkindonuts.com/menu/categories/holiday-lattes-more", "contain", "1122:2068:938:88"),
  "dunkin-twc-signature-latte.jpg": brand("Dunkin'", "https://thevault.inspirebrands.com/transform/0c6e8b54-122d-4374-a63f-97bcd615b65f/26_DKN_3117045_T1_OD_W8-App-Product-Imagery-MBDP_Toasted-White-Chocolate-Signature-Latte", "https://www.dunkindonuts.com/menu/categories/hot-drinks", "contain", "1084:2016:938:50"),
  // Popeyes (popeyes.com menu sections)
  "plk-cajun-fries.png": brand("Popeyes", "https://www.popeyes.com/images/czqk28jt/prod_plk_us/98753edc87425e1d86d027997bd0e181d85d8da9-870x570.png", "https://www.popeyes.com/menu/section/de1f2fe4-5e1c-47b4-a296-cad722c16a60", "contain", "490:570:242:0"),
  "plk-tenders-5.png": brand("Popeyes", "https://www.popeyes.com/images/czqk28jt/prod_plk_us/7790e348c481011f399a42d43f76bea922cabbcf-800x521.png", "https://www.popeyes.com/menu/section/de1f2fe4-5e1c-47b4-a296-cad722c16a60", "contain"),
  "plk-tenders-3.png": brand("Popeyes", "https://www.popeyes.com/images/czqk28jt/prod_plk_us/47bde75d4494e8632f6218b876ff6759e26b3772-2000x1333.png", "https://www.popeyes.com/menu/section/de1f2fe4-5e1c-47b4-a296-cad722c16a60", "contain", "1947:1154:53:39"),
  "plk-chicken-wrap.png": brand("Popeyes", "https://www.popeyes.com/images/czqk28jt/prod_plk_us/454338028ecf0cbd4c9eef1e4aa29e7c07d30f98-831x572.png", "https://www.popeyes.com/menu/section/c17aefeb-aabe-4c21-ae57-137eb724f565", "contain", "794:556:14:14"),
  "plk-signature-chicken-2pc.png": brand("Popeyes", "https://www.popeyes.com/images/czqk28jt/prod_plk_us/54d262c2df954b452eaaa38d7c97ac7fe24454e4-2000x1333.png", "https://www.popeyes.com/menu/section/b6d2ad62-af9c-4dfb-8d6d-5f8b642d8f0e", "contain", "1560:1333:287:0"),
  "plk-mashed-potatoes.png": brand("Popeyes", "https://www.popeyes.com/images/czqk28jt/prod_plk_us/b983b449efae051e4e0ed9a7a3a2938d7a8f6487-2000x1333.png", "https://www.popeyes.com/menu/section/9ffe8588-17fe-471f-88f2-eceba2e6b5a7", "contain", "1300:1100:340:60"),
  // Taco Bell, Dec 27 redo (tacobell.com product pages, og:image)
  "tb-crunchy-taco.jpg": brand("Taco Bell", "https://www.tacobell.com/images/22100_crunchy_taco_1400x800.jpg", "https://www.tacobell.com/food/tacos/crunchy-taco", "cover"),
  "tb-chips-nacho-cheese.jpg": brand("Taco Bell", "https://www.tacobell.com/images/22500_chips_and_nacho_cheese_sauce_1400x800.jpg", "https://www.tacobell.com/food/nachos/chips-and-nacho-cheese-sauce", "cover"),
  // Burger King (bk.com menu; images from the menu's own image CDN, Sanity project czqk28jt, dataset prod_bk_us)
  "bk-whopper.png": brand("Burger King", "https://cdn.sanity.io/images/czqk28jt/prod_bk_us/17da7c76013ab0f2fd8ab60cfa711f2a16147526-800x513.png", "https://www.bk.com/menu", "contain"),
  "bk-bacon-double-cheeseburger.png": brand("Burger King", "https://cdn.sanity.io/images/czqk28jt/prod_bk_us/dc2553f840576714b02902e2d11857006629d141-870x570.png", "https://www.bk.com/menu", "contain"),
  "bk-6-nuggets.png": brand("Burger King", "https://cdn.sanity.io/images/czqk28jt/prod_bk_us/92c679cc5342667a7e62ee0b41970601472ea44b-870x570.png", "https://www.bk.com/menu", "contain"),
  "bk-small-fries.png": brand("Burger King", "https://cdn.sanity.io/images/czqk28jt/prod_bk_us/d2837f9c4b1f544219eeba971864e8c99b6eba32-870x570.png", "https://www.bk.com/menu", "contain"),
  // Five Guys (fiveguys.com menu pages)
  "fg-fries.jpg": brand("Five Guys", "https://www.fiveguys.com/wp-content/uploads/2025/06/FG-Web-Regular-Fry-Menu-Item.jpg", "https://www.fiveguys.com/menu/fries/", "cover"),
  "fg-hamburger.jpg": brand("Five Guys", "https://www.fiveguys.com/wp-content/uploads/2024/12/Hamburger.jpg", "https://www.fiveguys.com/menu/burgers/", "cover"),
  "fg-little-hamburger.jpg": brand("Five Guys", "https://www.fiveguys.com/wp-content/uploads/2025/02/Little-Burger.jpg", "https://www.fiveguys.com/menu/burgers/", "cover"),
  "fg-hot-dog.jpg": brand("Five Guys", "https://www.fiveguys.com/wp-content/uploads/2025/06/Hot-Dog.jpg", "https://www.fiveguys.com/menu/dogs/", "cover"),
  "fg-lettuce.jpg": brand("Five Guys", "https://www.fiveguys.com/wp-content/uploads/2025/02/Lettuce.jpg", "https://www.fiveguys.com/menu/toppings/", "cover"),
  // Chipotle (chipotle.com order page images)
  "cmg-chips.png": brand("Chipotle", "https://www.chipotle.com/content/dam/chipotle/menu/menu-items/cmg-1002-chips/web-desktop/chips.png", "https://www.chipotle.com/order/build/burrito-bowl", "contain", "438:388:34:50"),
  "cmg-chicken.png": brand("Chipotle", "https://www.chipotle.com/content/dam/chipotle/menu/menu-items/cmg-6601-chicken/web-desktop/order.png", "https://www.chipotle.com/order/build/burrito-bowl", "contain", "386:422:51:39"),
  "cmg-steak.png": brand("Chipotle", "https://www.chipotle.com/content/dam/chipotle/menu/menu-items/cmg-6602-steak/web-desktop/order.png", "https://www.chipotle.com/order/build/burrito-bowl", "contain", "400:434:46:44"),
  "cmg-barbacoa.png": brand("Chipotle", "https://www.chipotle.com/content/dam/chipotle/menu/menu-items/cmg-6604-barbacoa/web-desktop/order.png", "https://www.chipotle.com/order/build/burrito-bowl", "contain", "416:412:53:55"),
  "cmg-black-beans.png": brand("Chipotle", "https://www.chipotle.com/content/dam/chipotle/menu/menu-items/cmg-5051--black-beans/web-desktop/order.png", "https://www.chipotle.com/order/build/burrito-bowl", "contain", "462:452:29:33"),
  "cmg-burrito-bowl.png": brand("Chipotle", "https://www.chipotle.com/content/dam/chipotle/menu/meal-types/burrito-bowl/web-desktop/order.png", "https://www.chipotle.com/order/build/burrito-bowl", "contain", "644:476:103:71"),
  // Domino's (dominos.com menu pages)
  "dpz-5-cheese-mac.png": { ...brand("Domino's", "https://www.dominos.com/cms/assets/281d4d36-ca81-4789-b3c2-91a1deeaeb01", "https://www.dominos.com/menu/pasta", "contain", "5000:4326:0:674"), maxEdge: 900 },
  "dpz-chicken-parm.png": { ...brand("Domino's", "https://www.dominos.com/cms/assets/e36abdda-8939-4ace-a4c0-0143b7b31120", "https://www.dominos.com/menu/sandwich", "contain", "4360:2514:304:1420"), maxEdge: 900 },
  "dpz-chicken-bacon-ranch.png": { ...brand("Domino's", "https://www.dominos.com/cms/assets/409e3875-7647-41b9-86b1-4ba3ef231f0a", "https://www.dominos.com/menu/sandwich", "contain", "4576:2702:166:1212"), maxEdge: 900 },
  "dpz-hot-buffalo-wings.png": { ...brand("Domino's", "https://www.dominos.com/cms/assets/bef7d005-195c-45eb-935d-ac9ec462dd34", "https://www.dominos.com/menu/wings", "contain", "5000:3710:0:854"), maxEdge: 900 },
  "dpz-plain-wings.png": { ...brand("Domino's", "https://www.dominos.com/cms/assets/3f0c7768-c606-49b8-889a-190c20181536", "https://www.dominos.com/menu/wings", "contain", "5000:3772:0:820"), maxEdge: 900 },
} satisfies Record<string, ImageSource>;

export type ImageFile = keyof typeof IMAGES;

/**
 * What a card shows: a photo; a photo with a short line under it saying how it differs from the item named (a whole sandwich for a half);
 * or, where no accurate photo exists, the item's name alone, so a card never shows the wrong food.
 */
export type CardFace = { image: ImageFile; caption?: string } | { name: string; brand?: Brand };

export const faceImages = (face: CardFace): readonly ImageFile[] => "image" in face ? [face.image] : [];

export const faceBrands = (face: CardFace): readonly Brand[] => "name" in face && face.brand ? [face.brand] : [];

/** The "## Images" section of sources.md: every image a post shows, with its owner, licence and source. */
export const imagesSection = (files: readonly ImageFile[]) => {
  const unique = [...new Set(files)];

  if (unique.length === 0) return [];

  return ["## Images", "", "| File | Owner | Licence | Source page | Image URL | Crop |", "| --- | --- | --- | --- | --- | --- |",
    ...unique.map((file) => `| ${file} | ${IMAGES[file].owner} | ${IMAGES[file].license} | ${IMAGES[file].page} | ${IMAGES[file].url} | ${IMAGES[file].crop ?? "none"} |`), ""];
};
