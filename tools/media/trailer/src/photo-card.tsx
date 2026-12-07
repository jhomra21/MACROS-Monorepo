import React from "react";
import { Img, staticFile } from "remotion";
import { BrandLogo } from "./brand-logo";
import { fontFamily } from "./font";
import { IMAGES, type CardFace, type ImageFile } from "./product-images";

export type CardBox = { left: number; top: number; width: number; height: number };

type CardProps = { box: CardBox; style?: React.CSSProperties };

const cardStyle = (box: CardBox, style?: React.CSSProperties): React.CSSProperties =>
  ({ position: "absolute", ...box, borderRadius: 36, background: "#fff", padding: "18px 18px 0", boxSizing: "border-box", display: "flex", flexDirection: "column", ...style });

/**
 * A real product photo on a white rounded card, with its credit on the card's bottom strip and an optional caption line above it. The photo keeps its
 * aspect ratio: packshots sit whole (`contain`), scene photos fill the card (`cover`). `style` carries a video's motion.
 */
const PhotoCard: React.FC<CardProps & { file: ImageFile; caption?: string }> = ({ file, caption, box, style }) => {
  const { fit, credit } = IMAGES[file];
  const creditSize = box.width < 220 ? 13 : box.width < 420 ? 18 : 22;

  return <div style={cardStyle(box, style)}>
    <div style={{ flex: 1, minHeight: 0, borderRadius: 22, overflow: "hidden" }}>
      <Img src={staticFile(`carousel/${file}`)} style={{ width: "100%", height: "100%", objectFit: fit }} />
    </div>
    {caption && <div style={{ paddingTop: 10, textAlign: "center", color: "#2b2b2b", fontFamily, fontSize: creditSize + 6, fontWeight: 700, lineHeight: 1.1 }}>{caption}</div>}
    <div style={{ height: creditSize * (box.width < 220 ? 4 : 2.9), display: "flex", alignItems: "center", justifyContent: "center", textAlign: "center", textWrap: "balance",
      color: "#6b6b6b", fontFamily, fontSize: creditSize, fontWeight: 500, lineHeight: 1.15, padding: "0 6px" }}>{credit}</div>
  </div>;
};

/** The same card with the item's name in large type and no photo, for items no source shows; a brand's logo sits on its own line under the name. */
const NameCard: React.FC<CardProps & Extract<CardFace, { name: string }>> = ({ name, brand, box, style }) =>
  <div style={{ ...cardStyle(box, style), padding: 32, alignItems: "center", justifyContent: "center", textAlign: "center", textWrap: "balance",
    color: "#111", fontFamily, fontSize: Math.round(box.width * 0.15), fontWeight: 700, lineHeight: 1.02, letterSpacing: "-0.03em" }}><div>{name}</div>{brand && <BrandLogo brand={brand} style={{ marginLeft: 0, marginTop: "0.2em" }} />}</div>;

export const FaceCard: React.FC<CardProps & { face: CardFace }> = ({ face, ...card }) =>
  "image" in face ? <PhotoCard file={face.image} caption={face.caption} {...card} /> : <NameCard {...face} {...card} />;
