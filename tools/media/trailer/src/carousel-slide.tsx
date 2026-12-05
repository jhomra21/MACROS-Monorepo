import React, { Suspense } from "react";
import { ThreeCanvas } from "@remotion/three";
import { AbsoluteFill, Img, staticFile } from "remotion";
import { BezelFrame } from "./bezel-clip";
import { CAROUSEL_FOODS, type CarouselFood } from "./carousel-foods";
import { CAROUSELS, type CarouselSlideData } from "./carousel-data";
import { fontFamily } from "./font";
import { TABLE_CAMERA, onTable } from "./stage";
import { INK } from "./styles";
import { CameraRig, Studio } from "./three-kit";
import { AssetHold, AssetsReady } from "./three-marketing-video";

export type CarouselSlideProps = { post: string; index: number };

/** TikTok's photo-mode safe area: x 120-940, y 200-1480. The text column (x 140-940) stays inside it. */
const SAFE = { left: 140, width: 800, top: 200, bottom: 1480 };

/** Where each food sits on the table, as a screen point, for one, two or three foods on a slide. */
const FOOD_SPOTS = new Map<number, readonly (readonly [number, number])[]>([
  [1, [[540, 960]]],
  [2, [[340, 880], [740, 880]]],
  [3, [[300, 1150], [560, 980], [810, 1150]]],
]);

const spotsFor = (count: number) => {
  const spots = FOOD_SPOTS.get(count);

  if (!spots) throw new Error(`No table layout for ${count} foods`);

  return spots;
};

const ACCENT = { protein: INK.protein, carbs: INK.carbs, fat: INK.fat, white: INK.text } as const;

export type Accent = keyof typeof ACCENT;

/** Hyphenated names such as Chick-fil-A never break across lines. */
const keepHyphenated = (text: string) => text.replace(/(\w)-(\w)/g, "$1\u2011$2");

const Text: React.FC<{ top: number; height: number; size: number; weight?: 500 | 700; color?: string; children: string; align?: "center" | "flex-start" | "flex-end"; nowrap?: boolean }> =
  ({ top, height, size, weight = 700, color = INK.text, children, align = "center", nowrap = false }) =>
    <div style={{ position: "absolute", left: SAFE.left, top, width: SAFE.width, height, display: "flex", alignItems: align, justifyContent: "center",
      textAlign: "center", textWrap: "balance", whiteSpace: nowrap ? "nowrap" : undefined, color, fontSize: size, fontWeight: weight, lineHeight: 1.04, letterSpacing: size > 70 ? "-0.035em" : "-0.01em" }}>
      <div>{keepHyphenated(children)}</div>
    </div>;

/** The dark studio with up to three unbranded foods on the table, turned slightly so they read as 3D. */
const FoodStage: React.FC<{ foods: readonly CarouselFood[]; scales?: readonly number[]; spots?: readonly (readonly [number, number])[]; size?: number }> = ({ foods, scales, spots = spotsFor(foods.length), size = 1 }) =>
  <AbsoluteFill>
    <ThreeCanvas width={1080} height={1920} camera={{ position: TABLE_CAMERA.position, fov: TABLE_CAMERA.fov }} gl={{ alpha: true, antialias: true }} shadows>
      <Suspense fallback={<AssetHold />}>
        <Studio />
        <CameraRig t={0} position={[[0, TABLE_CAMERA.position]]} target={[[0, TABLE_CAMERA.target]]} />
        {foods.map((food, i) => {
          const [x, y] = spots[i];
          const { model, scale } = CAROUSEL_FOODS[food];

          return <group key={`${food}${i}`} position={onTable(x, y, 0)} rotation={[0, 0.5, 0]} scale={scales?.[i] ?? scale * size * (foods.length > 1 ? 0.78 : 1)}>{model}</group>;
        })}
        <AssetsReady />
      </Suspense>
    </ThreeCanvas>
  </AbsoluteFill>;

const muted = INK.muted;

/** Pair foods keep their relative scale; this sets how large both read on the slide. */
const PAIR_SIZE = 1.05;

/** A hook with foods puts its text above the table; a text-only hook centres it in the safe area. */
const HookSlide: React.FC<{ slide: Extract<CarouselSlideData, { kind: "hook" }> }> = ({ slide }) => <>
  {slide.foods && <FoodStage foods={slide.foods} size={1.3} />}
  <Text top={SAFE.top + 20} height={slide.foods ? 520 : SAFE.bottom - SAFE.top - 40} size={slide.size ?? 124}>{slide.text}</Text>
  {slide.sub && <Text top={1300} height={170} size={58} weight={500} color={muted}>{slide.sub}</Text>}
</>;

const Slide: React.FC<{ slide: CarouselSlideData }> = ({ slide }) => {
  switch (slide.kind) {
    case "hook":
      return <HookSlide slide={slide} />;
    case "item":
      return <>
        {slide.food && <FoodStage foods={[slide.food]} size={2} />}
        {slide.photo && <div style={{ position: "absolute", left: 290, top: 540, width: 500, height: 520, borderRadius: 36, background: "#fff", padding: 28, boxSizing: "border-box" }}>
          <Img src={staticFile(`carousel/${slide.photo}`)} style={{ width: "100%", height: "100%", objectFit: "contain" }} />
        </div>}
        {slide.credit && <Text top={1064} height={40} size={26} weight={500} color={muted}>{slide.credit}</Text>}
        {slide.kicker && <Text top={SAFE.top + 10} height={70} size={46} weight={500} color={muted}>{slide.kicker}</Text>}
        <Text top={290} height={220} size={slide.titleSize ?? (slide.title.length > 22 ? 76 : 96)} align="flex-start">{slide.title}</Text>
        <Text top={1110} height={170} size={slide.statSize ?? 136} color={ACCENT[slide.accent]} nowrap>{slide.stat}</Text>
        {slide.note && <Text top={1290} height={180} size={52} weight={500} color={muted} align="flex-start">{slide.note}</Text>}
      </>;
    case "pair":
      return <>
        <FoodStage foods={[slide.left.food, slide.right.food]} scales={[slide.left.scale * PAIR_SIZE, slide.right.scale * PAIR_SIZE]} />
        <Text top={SAFE.top + 10} height={300} size={slide.titleSize ?? 96}>{slide.title}</Text>
        {[slide.left, slide.right].map((side, i) =>
          <div key={side.label} style={{ position: "absolute", left: i === 0 ? SAFE.left : 540 + 10, top: 1040, width: SAFE.width / 2 - 10, height: 140, display: "flex", alignItems: "flex-start", justifyContent: "center",
            textAlign: "center", textWrap: "balance", color: INK.text, fontSize: 54, fontWeight: 700, lineHeight: 1.04, letterSpacing: "-0.02em" }}>{side.label}</div>)}
        <Text top={1200} height={130} size={slide.statSize ?? 92} color={ACCENT[slide.accent]} nowrap>{slide.stat}</Text>
        {slide.note && <Text top={1330} height={140} size={50} weight={500} color={muted} align="flex-start">{slide.note}</Text>}
      </>;
    case "app":
      return <>
        <Text top={SAFE.top + 10} height={170} size={78}>{slide.text}</Text>
        <BezelFrame top={390} height={880}>
          <Img src={staticFile(`carousel/${slide.screenshot}`)} style={{ width: "100%", height: "100%", objectFit: "cover" }} />
        </BezelFrame>
        {slide.question && <Text top={1290} height={130} size={66}>{slide.question}</Text>}
        {slide.credit && <Text top={1420} height={50} size={28} weight={500} color={muted}>{slide.credit}</Text>}
      </>;
  }
};

export const CarouselSlide: React.FC<CarouselSlideProps> = ({ post, index }) => {
  const slide = CAROUSELS.find((item) => item.id === post)?.slides[index - 1];

  if (!slide) throw new Error(`Unknown carousel slide ${post} #${index}`);

  // Slides without the 3D studio (the app shot, product photos) get a soft glow in place of its light pool.
  const studio = (slide.kind === "hook" && slide.foods !== undefined) || slide.kind === "pair" || (slide.kind === "item" && slide.food !== undefined);
  const background = studio ? "#050609" : "radial-gradient(circle at 50% 45%, #1B1F2B 0%, #050609 70%)";

  return <AbsoluteFill style={{ background, fontFamily }}><Slide slide={slide} /></AbsoluteFill>;
};
