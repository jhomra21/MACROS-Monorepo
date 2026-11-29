import React from "react";
import { AbsoluteFill, Img, staticFile } from "remotion";
import { fontFamily } from "./font";
import { FOOD_SETS, type FoodSlideData } from "./food-sets";
import { Phone } from "./media";
import { EndSlide } from "./slide";
import { STYLE } from "./styles";

export type FoodSlideProps = { set: number; index: number };

const SAFE = { left: 120, right: 940, top: 330, bottom: 1480 };

const cardStyle: React.CSSProperties = {
  position: "absolute", background: "#fff", borderRadius: 40, overflow: "hidden",
  display: "flex", alignItems: "center", justifyContent: "center",
};

const LOGOS = {
  "Chick-fil-A": "chick-fil-a.svg",
  "Starbucks": "starbucks.svg",
  "Chipotle": "chipotle.svg",
  "McDonald's": "mcdonalds.svg",
} as const satisfies Record<string, string>;

const LOGO_BY_CHAIN = new Map<string, string>(Object.entries(LOGOS));

const LogoBadge: React.FC<{ chain: string; size: number; style?: React.CSSProperties }> = ({ chain, size, style }) => (
  <div style={{ width: size, height: size, borderRadius: size * 0.28, background: "#fff", display: "flex", alignItems: "center", justifyContent: "center", boxShadow: "0 6px 18px rgba(0,0,0,0.18)", ...style }}>
    <Img src={staticFile(`food/logos/${LOGO_BY_CHAIN.get(chain)}`)} style={{ width: size * 0.68, height: size * 0.68, objectFit: "contain" }} />
  </div>
);

const COVER_CARD = 390;

const Cover: React.FC<{ slide: Extract<FoodSlideData, { kind: "cover" }> }> = ({ slide }) => (
  <>
    <div style={{ position: "absolute", left: SAFE.left, top: 340, width: SAFE.right - SAFE.left, height: 280, textAlign: "center", display: "flex", alignItems: "center", justifyContent: "center", fontSize: slide.headlineSize ?? 104, fontWeight: 700, lineHeight: 1.03, letterSpacing: "-0.03em", textWrap: "balance" }}>
      {slide.headline}
    </div>
    {slide.images.map((image, i) => {
      const left = SAFE.left + (i % 2) * (SAFE.right - SAFE.left - COVER_CARD);
      const top = 650 + Math.floor(i / 2) * (COVER_CARD + 40);
      const chain = slide.chains?.[i];

      return <React.Fragment key={image}>
        <div style={{ ...cardStyle, left, top, width: COVER_CARD, height: COVER_CARD, padding: 24, boxSizing: "border-box" }}>
          <Img src={staticFile(`food/${image}`)} style={{ width: "100%", height: "100%", objectFit: "contain" }} />
        </div>
        {chain && <LogoBadge chain={chain} size={104} style={{ position: "absolute", left: left - 16, top: top - 16 }} />}
      </React.Fragment>;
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

// Every swap frame shares these boxes so crossfades only change content. The stack (y 400-1410) is centred in SAFE (y 330-1480).
const SWAP = { headerTop: 400, cardTop: 560, card: 390, nameTop: 975, nameHeight: 120, calTop: 1100, resultTop: 1225, resultHeight: 185 };

const centered: React.CSSProperties = { position: "absolute", display: "flex", alignItems: "center", justifyContent: "center", textAlign: "center" };

const signed = (value: number, unit: string) => `${value > 0 ? "+" : value < 0 ? "\u2212" : ""}${Math.abs(value)} ${unit}`;

const proteinDelta = (change: number) => change === 0 ? "same protein" : signed(change, "g protein");

const SwapColumn: React.FC<{ item: Extract<FoodSlideData, { kind: "swap" }>["usual"]; x: number; better: boolean }> = ({ item, x, better }) => (
  <div>
    <div style={{ ...cardStyle, left: x, top: SWAP.cardTop, width: SWAP.card, height: SWAP.card, padding: 26, boxSizing: "border-box", border: `8px solid ${better ? STYLE.text : "transparent"}` }}>
      <Img src={staticFile(`food/${item.image}`)} style={{ width: "100%", height: "100%", objectFit: "contain" }} />
    </div>
    <div style={{ ...centered, opacity: better ? 1 : 0.7, left: x - 10, top: SWAP.nameTop, width: SWAP.card + 20, height: SWAP.nameHeight, fontSize: 50, fontWeight: 700, lineHeight: 1.04, letterSpacing: "-0.02em", textWrap: "balance" }}>{item.name}</div>
    <div style={{ ...centered, opacity: better ? 1 : 0.7, left: x, top: SWAP.calTop, width: SWAP.card, height: 100, whiteSpace: "nowrap", fontSize: 76, fontWeight: better ? 700 : 500, letterSpacing: "-0.03em", fontVariantNumeric: "tabular-nums" }}>{item.calories} cal</div>
  </div>
);

const Swap: React.FC<{ slide: Extract<FoodSlideData, { kind: "swap" }> }> = ({ slide }) => {
  const rightX = SAFE.right - SWAP.card;
  const arrowSize = 92;

  return <>
    <div style={{ ...centered, left: SAFE.left, top: SWAP.headerTop, width: SAFE.right - SAFE.left, height: 120, gap: 28 }}>
      <LogoBadge chain={slide.chain} size={120} />
      <div style={{ fontSize: 76, fontWeight: 700, letterSpacing: "-0.03em", whiteSpace: "nowrap" }}>{slide.chain}</div>
    </div>
    <SwapColumn item={slide.usual} x={SAFE.left} better={false} />
    <SwapColumn item={slide.better} x={rightX} better />
    <div style={{ ...centered, left: 540 - arrowSize / 2, top: SWAP.cardTop + SWAP.card / 2 - arrowSize / 2, width: arrowSize, height: arrowSize, borderRadius: arrowSize / 2, background: STYLE.text, color: "#fff", fontSize: 56, fontWeight: 700, paddingBottom: 8, boxSizing: "border-box", border: "6px solid #fff" }}>{"\u2192"}</div>
    <div style={{ ...centered, flexDirection: "column", left: SAFE.left, top: SWAP.resultTop, width: SAFE.right - SAFE.left, height: SWAP.resultHeight, borderRadius: 60, background: STYLE.text, color: "#fff", whiteSpace: "nowrap", fontVariantNumeric: "tabular-nums" }}>
      <div style={{ fontSize: 96, fontWeight: 700, letterSpacing: "-0.035em", lineHeight: 1 }}>{signed(slide.better.calories - slide.usual.calories, "cal")}</div>
      <div style={{ fontSize: 50, fontWeight: 600, lineHeight: 1.25, opacity: 0.9 }}>{proteinDelta(slide.better.protein - slide.usual.protein)}</div>
    </div>
  </>;
};

/** Phone height is 3000 x PHONE_SCALE px; the window shows its top part, where the product card sits. */
const PHONE_SCALE = 0.42;

const PHONE_WINDOW = { top: 510, height: 790 };

const AppShot: React.FC<{ slide: Extract<FoodSlideData, { kind: "app" }> }> = ({ slide }) => (
  <>
    <div style={{ ...centered, left: SAFE.left, top: SAFE.top, width: SAFE.right - SAFE.left, height: 170, fontSize: 80, fontWeight: 700, lineHeight: 1.03, letterSpacing: "-0.03em", textWrap: "balance" }}>{slide.headline}</div>
    <div style={{ position: "absolute", left: 0, top: PHONE_WINDOW.top, width: 1080, height: PHONE_WINDOW.height, overflow: "hidden" }}>
      <Phone top={0} scale={PHONE_SCALE}>
        <Img src={staticFile(`food/${slide.image}`)} style={{ width: "100%", height: "100%", objectFit: "cover" }} />
      </Phone>
    </div>
    <div style={{ ...centered, left: SAFE.left, top: PHONE_WINDOW.top + PHONE_WINDOW.height + 50, width: SAFE.right - SAFE.left, height: 130, fontSize: 64, fontWeight: 700, lineHeight: 1.05, letterSpacing: "-0.025em", textWrap: "balance" }}>{slide.cta}</div>
  </>
);

export const FoodSlide: React.FC<FoodSlideProps> = ({ set, index }) => {
  const foodSet = FOOD_SETS[set - 1];
  const slide = foodSet?.slides[index - 1];

  if (!slide) throw new Error(`Unknown food slide set ${set}, index ${index}`);

  return <AbsoluteFill style={{ background: slide.color, color: STYLE.text, fontFamily }}>
    {slide.kind === "cover" && <Cover slide={slide} />}
    {slide.kind === "product" && <Product product={slide.product} servingFontSize={foodSet.servingFontSize} />}
    {slide.kind === "swap" && <Swap slide={slide} />}
    {slide.kind === "app" && <AppShot slide={slide} />}
    {slide.kind === "end" && <EndSlide box={{ position: "absolute", textAlign: "center", textWrap: "balance", left: SAFE.left, top: SAFE.top, width: SAFE.right - SAFE.left, height: SAFE.bottom - SAFE.top }} intro={slide.intro} />}
  </AbsoluteFill>;
};
