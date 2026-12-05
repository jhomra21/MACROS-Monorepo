import React from "react";
import { Img, staticFile } from "remotion";
import { fontFamily } from "./font";
import { IMAGES, type ImageFile } from "./product-images";

export type CardBox = { left: number; top: number; width: number; height: number };

/**
 * A real product photo on a white rounded card, with its credit on the card's bottom strip. The photo keeps its aspect ratio:
 * packshots sit whole (`contain`), scene photos fill the card (`cover`). `style` carries a video's motion.
 */
export const PhotoCard: React.FC<{ file: ImageFile; box: CardBox; style?: React.CSSProperties }> = ({ file, box, style }) => {
  const { fit, credit } = IMAGES[file];
  const creditSize = box.width < 420 ? 18 : 22;

  return <div style={{ position: "absolute", ...box, borderRadius: 36, background: "#fff", padding: "18px 18px 0", boxSizing: "border-box", display: "flex", flexDirection: "column", ...style }}>
    <div style={{ flex: 1, minHeight: 0, borderRadius: 22, overflow: "hidden" }}>
      <Img src={staticFile(`carousel/${file}`)} style={{ width: "100%", height: "100%", objectFit: fit }} />
    </div>
    <div style={{ height: creditSize * 2.9, display: "flex", alignItems: "center", justifyContent: "center", textAlign: "center", textWrap: "balance",
      color: "#6b6b6b", fontFamily, fontSize: creditSize, fontWeight: 500, lineHeight: 1.15, padding: "0 6px" }}>{credit}</div>
  </div>;
};
