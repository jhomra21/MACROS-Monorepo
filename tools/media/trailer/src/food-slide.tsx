import React from "react";
import { AbsoluteFill, Img, staticFile } from "remotion";
import { fontFamily } from "./font";
import { FOOD_SETS, type FoodSlideData } from "./food-sets";
import { EndSlide } from "./slide";
import { STYLE } from "./styles";

export type FoodSlideProps = { set: number; index: number };

const SAFE = { left: 120, right: 940, top: 330, bottom: 1480 };

const cardStyle: React.CSSProperties = {
  position: "absolute", background: "#fff", borderRadius: 40, overflow: "hidden",
  display: "flex", alignItems: "center", justifyContent: "center",
};

const Cover: React.FC<{ slide: Extract<FoodSlideData, { kind: "cover" }> }> = ({ slide }) => (
  <>
    <div style={{ position: "absolute", left: SAFE.left, top: 340, width: SAFE.right - SAFE.left, height: 300, textAlign: "center", display: "flex", alignItems: "center", justifyContent: "center", fontSize: 96, fontWeight: 700, lineHeight: 1.04, letterSpacing: "-0.03em", textWrap: "balance" }}>
      {slide.headline}
    </div>
    {slide.images.map((image, i) => {
      const left = i % 2 === 0 ? 140 : 560;
      const top = i < 2 ? 680 : 1090;

      return <div key={image} style={{ ...cardStyle, left, top, width: 360, height: 360, padding: 20, boxSizing: "border-box" }}>
        <Img src={staticFile(`food/${image}`)} style={{ width: "100%", height: "100%", objectFit: "contain" }} />
      </div>;
    })}
  </>
);

const Product: React.FC<{ product: Extract<FoodSlideData, { kind: "product" }>["product"]; set: number }> = ({ product, set }) => (
  <>
    <div style={{ position: "absolute", left: SAFE.left, top: 340, width: SAFE.right - SAFE.left, height: 58, textAlign: "center", fontSize: 48, fontWeight: 600, fontVariantNumeric: "tabular-nums" }}>#{product.rank}</div>
    <div style={{ position: "absolute", left: SAFE.left, top: 400, width: SAFE.right - SAFE.left, height: 135, display: "flex", alignItems: "center", justifyContent: "center", textAlign: "center", fontSize: 56, fontWeight: 700, lineHeight: 1.02, letterSpacing: "-0.025em", textWrap: "balance" }}>
      {product.name === "Starbucks Egg White & Roasted Red Pepper Egg Bites" ? <>Starbucks Egg White &amp;<br />Roasted Red Pepper Egg Bites</> : product.name}
    </div>
    <div style={{ ...cardStyle, left: 230, top: 550, width: 600, height: 600, padding: 28, boxSizing: "border-box" }}>
      <Img src={staticFile(`food/${product.image}`)} style={{ width: "100%", height: "100%", objectFit: "contain" }} />
    </div>
    <div style={{ position: "absolute", left: SAFE.left, top: 1170, width: SAFE.right - SAFE.left, height: 105, display: "flex", alignItems: "center", justifyContent: "center", whiteSpace: "nowrap", textAlign: "center", fontSize: 80, fontWeight: 700, letterSpacing: "-0.035em", fontVariantNumeric: "tabular-nums" }}>{product.numbers}</div>
    <div style={{ position: "absolute", left: SAFE.left, top: 1290, width: SAFE.right - SAFE.left, height: 75, display: "flex", alignItems: "center", justifyContent: "center", textAlign: "center", whiteSpace: "nowrap", fontSize: set === 1 ? 34 : 40, fontWeight: 500, lineHeight: 1.05 }}>{product.serving}</div>
  </>
);

export const FoodSlide: React.FC<FoodSlideProps> = ({ set, index }) => {
  const slide = FOOD_SETS[set - 1]?.slides[index - 1];

  if (!slide) throw new Error(`Unknown food slide set ${set}, index ${index}`);

  return <AbsoluteFill style={{ background: slide.color, color: STYLE.text, fontFamily }}>
    {slide.kind === "cover" && <Cover slide={slide} />}
    {slide.kind === "product" && <Product product={slide.product} set={set} />}
    {slide.kind === "end" && <EndSlide box={{ position: "absolute", left: SAFE.left, top: SAFE.top, width: SAFE.right - SAFE.left, height: SAFE.bottom - SAFE.top }} intro={slide.intro} />}
  </AbsoluteFill>;
};
