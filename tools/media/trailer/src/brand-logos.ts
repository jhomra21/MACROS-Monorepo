/**
 * Brand logos, keyed by brand, as unmodified files under public/logos/ (tracked). Each comes from the brand's own site (header, sprite or press
 * page) or its Wikimedia Commons file, never from search results, stock or delivery apps. A logo only names the brand; it implies no endorsement.
 */
export type LogoSource = {
  /** The brand as on-screen text names it; a logo sits after this name when the text includes it. */
  name: string;
  /** The file under public/logos/. */
  file: string;
  /** Where the logo came from: "<brand> website" or "Wikimedia Commons". */
  source: string;
  /** The page the logo was taken from. */
  page: string;
  /** The logo file itself (for a symbol in a sprite, the sprite and the symbol id). */
  url: string;
};

export const BRAND_LOGOS = {
  tacoBell: {
    name: "Taco Bell",
    file: "taco-bell.svg",
    source: "Taco Bell website (header icon sprite, symbol logo-tacobell, saved as its own SVG)",
    page: "https://www.tacobell.com/",
    url: "https://www.tacobell.com/_static/web/icons/icons.svg#logo-tacobell",
  },
  pandaExpress: {
    name: "Panda Express",
    file: "panda-express.svg",
    source: "Panda Express website (header logo)",
    page: "https://www.pandaexpress.com/",
    url: "https://www.pandaexpress.com/themes/custom/panda/images/logo.svg",
  },
  chickFilA: {
    name: "Chick-fil-A",
    file: "chick-fil-a.svg",
    source: "Chick-fil-A website (header logo)",
    page: "https://www.chick-fil-a.com/",
    url: "https://www.chick-fil-a.com/wp-content/uploads/sites/2/2025/04/Chick-fil-A-header-logo.svg",
  },
  starbucks: {
    name: "Starbucks",
    file: "starbucks.svg",
    source: "Starbucks website (header Siren logo)",
    page: "https://www.starbucks.com/",
    url: "https://www.starbucks.com/assets/icons/siren.svg",
  },
  mcdonalds: {
    name: "McDonald's",
    file: "mcdonalds.svg",
    source: "Wikimedia Commons (McDonald's Golden Arches)",
    page: "https://commons.wikimedia.org/wiki/File:McDonald%27s_Golden_Arches.svg",
    url: "https://upload.wikimedia.org/wikipedia/commons/3/36/McDonald%27s_Golden_Arches.svg",
  },
  hersheysKisses: {
    name: "Hershey's Kisses",
    file: "hersheys-kisses.png",
    source: "Wikimedia Commons (Hershey's Kisses logo)",
    page: "https://commons.wikimedia.org/wiki/File:Hershey_kisses_logo.png",
    url: "https://upload.wikimedia.org/wikipedia/commons/5/5d/Hershey_kisses_logo.png",
  },
  lindt: {
    name: "Lindt",
    file: "lindt.png",
    source: "Lindt USA website (header logo)",
    page: "https://www.lindtusa.com/",
    url: "https://www.lindtusa.com/static/version1795439880/frontend/Lsna/lindtus/en_US/images/logo-lindt-small.png",
  },
  reeses: {
    name: "Reese's",
    file: "reeses.svg",
    source: "Wikimedia Commons (Reese's logo)",
    page: "https://commons.wikimedia.org/wiki/File:Reese%27s_logo.svg",
    url: "https://upload.wikimedia.org/wikipedia/commons/5/53/Reese%27s_logo.svg",
  },
  panera: {
    name: "Panera",
    file: "panera.svg",
    source: "Wikimedia Commons (Panera Bread wordmark)",
    page: "https://commons.wikimedia.org/wiki/File:Panera_Bread_wordmark.svg",
    url: "https://upload.wikimedia.org/wikipedia/commons/4/49/Panera_Bread_wordmark.svg",
  },
  aldi: {
    name: "Aldi",
    file: "aldi.svg",
    source: "Wikimedia Commons (ALDI logo used by ALDI Sud and ALDI US)",
    page: "https://commons.wikimedia.org/wiki/File:ALDI_SUD.svg",
    url: "https://upload.wikimedia.org/wikipedia/commons/e/e7/ALDI_SUD.svg",
  },
  dunkin: {
    name: "Dunkin'",
    file: "dunkin.svg",
    source: "Wikimedia Commons (Dunkin' 2022 wordmark)",
    page: "https://commons.wikimedia.org/wiki/File:Dunkin%27_2022.svg",
    url: "https://upload.wikimedia.org/wikipedia/commons/1/14/Dunkin%27_2022.svg",
  },
  popeyes: {
    name: "Popeyes",
    file: "popeyes.svg",
    source: "Wikimedia Commons (Popeyes wordmark)",
    page: "https://commons.wikimedia.org/wiki/File:Logo_of_Popeyes_Louisiana_Kitchen.svg",
    url: "https://upload.wikimedia.org/wikipedia/commons/2/24/Logo_of_Popeyes_Louisiana_Kitchen.svg",
  },
  costco: {
    name: "Costco",
    file: "costco.svg",
    source: "Wikimedia Commons (Costco Wholesale logo)",
    page: "https://commons.wikimedia.org/wiki/File:Costco_Wholesale_logo_2010-10-26.svg",
    url: "https://upload.wikimedia.org/wikipedia/commons/5/59/Costco_Wholesale_logo_2010-10-26.svg",
  },
  kirklandSignature: {
    name: "Kirkland Signature",
    file: "kirkland-signature.svg",
    source: "Wikimedia Commons (Kirkland Signature logo)",
    page: "https://commons.wikimedia.org/wiki/File:Kirkland_Signature_logo.svg",
    url: "https://upload.wikimedia.org/wikipedia/commons/9/9f/Kirkland_Signature_logo.svg",
  },
  fiveGuys: {
    name: "Five Guys",
    file: "five-guys.svg",
    source: "Five Guys website (header logo)",
    page: "https://www.fiveguys.com/",
    url: "https://www.fiveguys.com/wp-content/themes/five-guys/assets/svg/static/branding/logo-five-guys.svg",
  },
  chipotle: {
    name: "Chipotle",
    file: "chipotle.svg",
    source: "Chipotle website (header medallion logo)",
    page: "https://www.chipotle.com/",
    url: "https://www.chipotle.com/content/dam/chipotle/global-ui/header/cmg-medallion-logo.svg",
  },
  dominos: {
    name: "Domino's",
    file: "dominos.svg",
    source: "Wikimedia Commons (Domino's 2025 logo)",
    page: "https://commons.wikimedia.org/wiki/File:Domino%27s_2025.svg",
    url: "https://upload.wikimedia.org/wikipedia/commons/6/64/Domino%27s_2025.svg",
  },
  ferreroRocher: {
    name: "Ferrero Rocher",
    file: "ferrero-rocher.png",
    source: "Wikimedia Commons (Ferrero Rocher brand logo)",
    page: "https://commons.wikimedia.org/wiki/File:Ferrerorocher_brand_logo.png",
    url: "https://upload.wikimedia.org/wikipedia/commons/8/87/Ferrerorocher_brand_logo.png",
  },
  mms: {
    name: "M&M's",
    file: "mms.svg",
    source: "Wikimedia Commons (M&M's 2022 logo)",
    page: "https://commons.wikimedia.org/wiki/File:M%26M%27s_2022.svg",
    url: "https://upload.wikimedia.org/wikipedia/commons/4/45/M%26M%27s_2022.svg",
  },
  burgerKing: {
    name: "Burger King",
    file: "burger-king.svg",
    source: "Wikimedia Commons (Burger King 2020 logo)",
    page: "https://commons.wikimedia.org/wiki/File:Burger_King_2020.svg",
    url: "https://upload.wikimedia.org/wikipedia/commons/c/cc/Burger_King_2020.svg",
  },
  twizzlers: {
    name: "Twizzlers",
    file: "twizzlers.png",
    source: "Wikimedia Commons (Twizzlers brand logo)",
    page: "https://commons.wikimedia.org/wiki/File:Twizzlers_brand_logo.png",
    url: "https://upload.wikimedia.org/wikipedia/commons/f/f9/Twizzlers_brand_logo.png",
  },
} satisfies Record<string, LogoSource>;

export type Brand = keyof typeof BRAND_LOGOS;

/** Where a logo goes in a line of text: after `after` when given, else after the brand's name when the text says it, else at the end. */
export type BrandMark = { brand: Brand; after?: string };

/** The words of `text` (split on spaces) that stay on one line with the logo: the anchor (`after` or the brand's name), or else the last word. */
export const logoWords = (text: string, { brand, after }: BrandMark) => {
  const anchor = after ?? BRAND_LOGOS[brand].name;
  const at = text.indexOf(anchor);

  if (after !== undefined && at < 0) throw new Error(`"${after}" is not in "${text}"`);
  const wordsTo = (end: number) => text.slice(0, end).trim().split(" ").length - 1;

  const last = wordsTo(at < 0 ? text.length : at + anchor.length);

  return { first: at < 0 ? last : wordsTo(at + 1), last };
};

/** The "## Logos" section of sources.md: every logo a post shows, with where it came from. */
export const logosSection = (brands: readonly Brand[]) => {
  const unique = [...new Set(brands)];

  if (unique.length === 0) return [];

  return ["## Logos", "", "Logos identify the brand only; no endorsement or partnership is implied. Each is the current logo, unmodified, on a white chip.", "",
    "| Brand | File | Source | Source page | Logo URL |", "| --- | --- | --- | --- | --- |",
    ...unique.map((brand) => `| ${BRAND_LOGOS[brand].name} | ${BRAND_LOGOS[brand].file} | ${BRAND_LOGOS[brand].source} | ${BRAND_LOGOS[brand].page} | ${BRAND_LOGOS[brand].url} |`), ""];
};
