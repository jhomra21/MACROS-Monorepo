import React from "react";
import { Img, staticFile } from "remotion";
import { BRAND_LOGOS, logoWords, type Brand, type BrandMark } from "./brand-logos";

/** A brand's logo on a small white chip, sized to the surrounding text so it reads as part of the line. Long wordmarks are capped in width (scaled down whole, never squeezed) so a name and its logo fit one line. */
export const BrandLogo: React.FC<{ brand: Brand; style?: React.CSSProperties }> = ({ brand, style }) =>
  <span style={{ display: "inline-flex", verticalAlign: "-0.08em", height: "0.82em", marginLeft: "0.24em", padding: "0.07em 0.12em", boxSizing: "border-box",
    background: "#fff", borderRadius: "0.16em", ...style }}>
    <Img src={staticFile(`logos/${BRAND_LOGOS[brand].file}`)} style={{ height: "100%", width: "auto", maxWidth: "2.6em", objectFit: "contain" }} />
  </span>;

/** `text` with the brand's logo after the words `logoWords` picks, kept on one line with them. `format` applies to every text piece. */
export const withLogo = (text: string, mark: BrandMark | undefined, format: (piece: string) => string = (piece) => piece): React.ReactNode => {
  if (!mark) return format(text);
  const words = text.split(" ");
  const { first, last } = logoWords(text, mark);
  const before = words.slice(0, first).join(" ");
  const after = words.slice(last + 1).join(" ");

  return <>
    {before && `${format(before)} `}
    <span style={{ whiteSpace: "nowrap" }}>{format(words.slice(first, last + 1).join(" "))}<BrandLogo brand={mark.brand} /></span>
    {after && ` ${format(after)}`}
  </>;
};
