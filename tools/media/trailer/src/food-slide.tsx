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

const Product: React.FC<{ product: Extract<FoodSlideData, { kind: "product" }>["product"]; servingFontSize: number }> = ({ product, servingFontSize }) => (
  <>
    <div style={{ position: "absolute", left: SAFE.left, top: 340, width: SAFE.right - SAFE.left, height: 58, textAlign: "center", fontSize: 48, fontWeight: 600, fontVariantNumeric: "tabular-nums" }}>#{product.rank}</div>
    <div style={{ position: "absolute", left: SAFE.left, top: 400, width: SAFE.right - SAFE.left, height: 135, display: "flex", alignItems: "center", justifyContent: "center", textAlign: "center", fontSize: 56, fontWeight: 700, lineHeight: 1.02, letterSpacing: "-0.025em", textWrap: "balance" }}>
      {product.name}
    </div>
    <div style={{ ...cardStyle, left: 230, top: 550, width: 600, height: 600, padding: 28, boxSizing: "border-box" }}>
      <Img src={staticFile(`food/${product.image}`)} style={{ width: "100%", height: "100%", objectFit: "contain" }} />
    </div>
    <div style={{ position: "absolute", left: SAFE.left, top: 1170, width: SAFE.right - SAFE.left, height: 105, display: "flex", alignItems: "center", justifyContent: "center", whiteSpace: "nowrap", textAlign: "center", fontSize: 80, fontWeight: 700, letterSpacing: "-0.035em", fontVariantNumeric: "tabular-nums" }}>{product.numbers}</div>
    <div style={{ position: "absolute", left: SAFE.left, top: 1290, width: SAFE.right - SAFE.left, height: 75, display: "flex", alignItems: "center", justifyContent: "center", textAlign: "center", whiteSpace: "nowrap", fontSize: servingFontSize, fontWeight: 500, lineHeight: 1.05 }}>{product.serving}</div>
  </>
);

const LOGOS = {
  "Chick-fil-A": "chick-fil-a.svg",
  "Starbucks": "starbucks.svg",
  "Chipotle": "chipotle.svg",
  "McDonald's": "mcdonalds.svg",
} as const satisfies Record<string, string>;

const LOGO_BY_CHAIN = new Map<string, string>(Object.entries(LOGOS));

// Every swap frame shares these boxes so crossfades only change content. The stack is centred in SAFE (y 330-1480).
const SWAP = { headerTop: 445, cardTop: 565, card: 360, nameTop: 950, nameHeight: 110, calTop: 1070, resultTop: 1215, resultHeight: 150 };

const centered: React.CSSProperties = { position: "absolute", display: "flex", alignItems: "center", justifyContent: "center", textAlign: "center" };

const signed = (value: number, unit: string) => `${value > 0 ? "+" : value < 0 ? "\u2212" : ""}${Math.abs(value)} ${unit}`;

const SwapColumn: React.FC<{ item: Extract<FoodSlideData, { kind: "swap" }>["usual"]; x: number; muted: boolean }> = ({ item, x, muted }) => (
  <div>
    <div style={{ ...cardStyle, opacity: muted ? 0.6 : 1, left: x, top: SWAP.cardTop, width: SWAP.card, height: SWAP.card, padding: 24, boxSizing: "border-box" }}>
      <Img src={staticFile(`food/${item.image}`)} style={{ width: "100%", height: "100%", objectFit: "contain" }} />
    </div>
    <div style={{ ...centered, left: x - 10, top: SWAP.nameTop, width: SWAP.card + 20, height: SWAP.nameHeight, fontSize: 44, fontWeight: 700, lineHeight: 1.05, textWrap: "balance" }}>{item.name}</div>
    <div style={{ ...centered, left: x, top: SWAP.calTop, width: SWAP.card, height: 80, whiteSpace: "nowrap", fontSize: 60, fontWeight: muted ? 500 : 700, letterSpacing: "-0.02em", fontVariantNumeric: "tabular-nums" }}>{item.calories} cal</div>
  </div>
);

const Swap: React.FC<{ slide: Extract<FoodSlideData, { kind: "swap" }> }> = ({ slide }) => {
  const leftX = SAFE.left;
  const rightX = SAFE.right - SWAP.card;
  const arrowSize = 76;
  const result = `${signed(slide.better.calories - slide.usual.calories, "cal")}, ${signed(slide.better.protein - slide.usual.protein, "g protein")}`;

  return <>
    <div style={{ ...centered, left: SAFE.left, top: SWAP.headerTop, width: SAFE.right - SAFE.left, height: 100, gap: 24 }}>
      <div style={{ width: 100, height: 100, borderRadius: 28, background: "#fff", display: "flex", alignItems: "center", justifyContent: "center" }}>
        <Img src={staticFile(`food/logos/${LOGO_BY_CHAIN.get(slide.chain)}`)} style={{ width: 68, height: 68, objectFit: "contain" }} />
      </div>
      <div style={{ fontSize: 64, fontWeight: 700, letterSpacing: "-0.03em", whiteSpace: "nowrap" }}>{slide.chain}</div>
    </div>
    <SwapColumn item={slide.usual} x={leftX} muted />
    <SwapColumn item={slide.better} x={rightX} muted={false} />
    <div style={{ ...centered, left: 540 - arrowSize / 2, top: SWAP.cardTop + SWAP.card / 2 - arrowSize / 2, width: arrowSize, height: arrowSize, borderRadius: arrowSize / 2, background: STYLE.text, color: "#fff", fontSize: 46, fontWeight: 700, paddingBottom: 6, boxSizing: "border-box" }}>{"\u2192"}</div>
    <div style={{ ...centered, left: SAFE.left, top: SWAP.resultTop, width: SAFE.right - SAFE.left, height: SWAP.resultHeight, borderRadius: 56, background: STYLE.text, color: "#fff", whiteSpace: "nowrap", fontSize: 68, fontWeight: 700, letterSpacing: "-0.03em", fontVariantNumeric: "tabular-nums" }}>{result}</div>
  </>;
};

export const FoodSlide: React.FC<FoodSlideProps> = ({ set, index }) => {
  const foodSet = FOOD_SETS[set - 1];
  const slide = foodSet?.slides[index - 1];

  if (!slide) throw new Error(`Unknown food slide set ${set}, index ${index}`);

  return <AbsoluteFill style={{ background: slide.color, color: STYLE.text, fontFamily }}>
    {slide.kind === "cover" && <Cover slide={slide} />}
    {slide.kind === "product" && <Product product={slide.product} servingFontSize={foodSet.servingFontSize} />}
    {slide.kind === "swap" && <Swap slide={slide} />}
    {slide.kind === "end" && <EndSlide box={{ position: "absolute", textAlign: "center", textWrap: "balance", left: SAFE.left, top: SAFE.top, width: SAFE.right - SAFE.left, height: SAFE.bottom - SAFE.top }} intro={slide.intro} />}
  </AbsoluteFill>;
};
