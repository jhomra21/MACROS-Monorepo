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

const Swap: React.FC<{ slide: Extract<FoodSlideData, { kind: "swap" }> }> = ({ slide }) => {
  const column = (item: typeof slide.usual, x: number, label: string) => <>
    <div style={{ position: "absolute", left: x, top: 390, width: 350, textAlign: "center", fontSize: 38, fontWeight: 700 }}>{label}</div>
    <div style={{ ...cardStyle, left: x + 20, top: 445, width: 310, height: 290, padding: 16, boxSizing: "border-box" }}>
      <Img src={staticFile(`food/${item.image}`)} style={{ width: "100%", height: "100%", objectFit: "contain" }} />
    </div>
    <div style={{ position: "absolute", left: x, top: 755, width: 350, height: 120, display: "flex", alignItems: "center", justifyContent: "center", textAlign: "center", fontSize: 44, fontWeight: 700, lineHeight: 1.02, textWrap: "balance" }}>{item.name}</div>
    <div style={{ position: "absolute", left: x, top: 880, width: 350, height: 60, display: "flex", alignItems: "center", justifyContent: "center", textAlign: "center", whiteSpace: "nowrap", fontSize: 44, fontWeight: 650, fontVariantNumeric: "tabular-nums" }}>{item.calories} cal</div>
    <div style={{ position: "absolute", left: x, top: 940, width: 350, height: 60, display: "flex", alignItems: "center", justifyContent: "center", textAlign: "center", whiteSpace: "nowrap", fontSize: 44, fontWeight: 650, fontVariantNumeric: "tabular-nums" }}>{item.protein} g protein</div>
  </>;

  const calories = slide.better.calories - slide.usual.calories;
  const protein = slide.better.protein - slide.usual.protein;
  const difference = (value: number, unit: string) => `${value > 0 ? "+" : value < 0 ? "−" : ""}${Math.abs(value)} ${unit}`;

  return <>
    <div style={{ position: "absolute", left: SAFE.left, top: 338, width: SAFE.right - SAFE.left, height: 44, textAlign: "center", fontSize: 38, fontWeight: 600 }}>{slide.chain} · per order</div>
    {column(slide.usual, 125, "USUAL")}
    {column(slide.better, 585, "SWAP")}
    <div style={{ position: "absolute", left: 510, top: 770, width: 60, textAlign: "center", fontSize: 58, fontWeight: 700, color: STYLE.text }}>→</div>
    <div style={{ position: "absolute", left: SAFE.left, top: 1040, width: SAFE.right - SAFE.left, height: 120, display: "flex", alignItems: "center", justifyContent: "center", textAlign: "center", fontSize: 50, fontWeight: 700, lineHeight: 1.05, fontVariantNumeric: "tabular-nums" }}>
      {difference(calories, "cal")} · {difference(protein, "g protein")}
    </div>
    <div style={{ position: "absolute", left: SAFE.left, top: 1180, width: SAFE.right - SAFE.left, height: 100, display: "flex", alignItems: "center", justifyContent: "center", textAlign: "center", fontSize: 40, fontWeight: 500 }}>Per listed order · values may vary</div>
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
