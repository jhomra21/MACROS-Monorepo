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
