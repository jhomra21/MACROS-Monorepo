import React, { Suspense } from "react";
import { ThreeCanvas } from "@remotion/three";
import { AbsoluteFill, Freeze, Img, staticFile } from "remotion";
import { BezelFrame } from "./bezel-clip";
import { withLogo } from "./brand-logo";
import type { BrandMark } from "./brand-logos";
import { CAROUSEL_FOODS, type CarouselFood } from "./carousel-foods";
import { CAROUSELS, type CarouselSlideData, type PairSide } from "./carousel-data";
import { fontFamily } from "./font";
import { TABLE_CAMERA, onTable } from "./stage";
import { FaceCard, type CardBox } from "./photo-card";
import { LessonEndCard } from "./lesson-end-card";
import type { CardFace } from "./product-images";
import { MEAL_BACKGROUND, MealSlide } from "./meal-slide";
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

const Text: React.FC<{ top: number; height: number; size: number; weight?: 500 | 700; color?: string; children: string; align?: "center" | "flex-start" | "flex-end"; nowrap?: boolean; logo?: BrandMark }> =
  ({ top, height, size, weight = 700, color = INK.text, children, align = "center", nowrap = false, logo }) =>
    <div style={{ position: "absolute", left: SAFE.left, top, width: SAFE.width, height, display: "flex", alignItems: align, justifyContent: "center",
      textAlign: "center", textWrap: "balance", whiteSpace: nowrap ? "nowrap" : undefined, color, fontSize: size, fontWeight: weight, lineHeight: 1.04, letterSpacing: size > 70 ? "-0.035em" : "-0.01em" }}>
      <div>{withLogo(children, logo, keepHyphenated)}</div>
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

/** Product photo cards under a hook's text: two side by side, or two over one. */
const HOOK_CARDS = new Map<number, readonly CardBox[]>([
  [2, [{ left: 140, top: 800, width: 390, height: 560 }, { left: 550, top: 800, width: 390, height: 560 }]],
  [3, [{ left: 170, top: 710, width: 360, height: 370 }, { left: 550, top: 710, width: 360, height: 370 }, { left: 360, top: 1100, width: 360, height: 370 }]],
]);

const FaceCards: React.FC<{ faces: readonly CardFace[]; boxes: readonly CardBox[] }> = ({ faces, boxes }) =>
  <>{faces.map((face, i) => <FaceCard key={i} face={face} box={boxes[i]} />)}</>;

const hookCards = (count: number) => {
  const boxes = HOOK_CARDS.get(count);

  if (!boxes) throw new Error(`No hook layout for ${count} photos`);

  return boxes;
};

const ITEM_CARD: CardBox = { left: 290, top: 540, width: 500, height: 560 };

const PAIR_CARDS: readonly CardBox[] = [{ left: 140, top: 520, width: 390, height: 490 }, { left: 550, top: 520, width: 390, height: 490 }];

/** A photo side's `scale` shrinks its card about the bottom centre of its slot, so both cards stand on one line. */
const scaledCard = ({ left, top, width, height }: CardBox, scale: number): CardBox =>
  ({ left: left + width * (1 - scale) / 2, top: top + height * (1 - scale), width: width * scale, height: height * scale });

/** A pair shows either two product photos or two 3D foods at their true relative scale; sides are never mixed. */
const PairVisual: React.FC<{ sides: readonly PairSide[] }> = ({ sides }) => {
  const images = sides.flatMap((side, i) => "image" in side ? [{ ...side, box: scaledCard(PAIR_CARDS[i], side.scale ?? 1) }] : []);
  const foods = sides.flatMap((side) => "food" in side ? [side] : []);

  return images.length > 0
    ? <>{images.map(({ image, box }, i) => <FaceCard key={i} face={{ image }} box={box} />)}</>
    : <FoodStage foods={foods.map((side) => side.food)} scales={foods.map((side) => side.scale * PAIR_SIZE)} />;
};

const muted = INK.muted;

/** F1 pair totals: red over the small side, green over the big one. */
const PAIR_TOTAL_COLORS = ["#FF5A4F", "#34D96B"] as const;

/** Pair foods keep their relative scale; this sets how large both read on the slide. */
const PAIR_SIZE = 1.05;

/** A hook with foods puts its text above the table; a text-only hook centres it in the safe area. */
const HookSlide: React.FC<{ slide: Extract<CarouselSlideData, { kind: "hook" }> }> = ({ slide }) => <>
  {slide.foods && <FoodStage foods={slide.foods} size={1.3} />}
  {slide.images && <FaceCards faces={slide.images} boxes={hookCards(slide.images.length)} />}
  <Text top={SAFE.top + 20} height={slide.images ? 470 : slide.foods ? 520 : SAFE.bottom - SAFE.top - 40} size={slide.size ?? 124} logo={slide.brand}>{slide.text}</Text>
  {slide.sub && <Text top={1300} height={170} size={58} weight={500} color={muted}>{slide.sub}</Text>}
</>;

/** A real app screenshot in the bezel under its line, with an optional question and credit below. */
const AppSlide: React.FC<{ slide: Extract<CarouselSlideData, { kind: "app" }> }> = ({ slide }) => <>
  <Text top={SAFE.top + 10} height={170} size={78}>{slide.text}</Text>
  <BezelFrame top={390} height={880}>
    <Img src={staticFile(`carousel/${slide.screenshot}`)} style={{ width: "100%", height: "100%", objectFit: "cover" }} />
  </BezelFrame>
  {slide.question && <Text top={1290} height={130} size={66}>{slide.question}</Text>}
  {slide.credit && <Text top={1420} height={50} size={28} weight={500} color={muted}>{slide.credit}</Text>}
</>;

const Slide: React.FC<{ slide: CarouselSlideData }> = ({ slide }) => {
  switch (slide.kind) {
    case "hook":
      return <HookSlide slide={slide} />;
    case "item":
      return <>
        {slide.food && <FoodStage foods={[slide.food]} size={2} />}
        {slide.photo && <FaceCard face={slide.photo} box={ITEM_CARD} />}
        {slide.kicker && <Text top={SAFE.top + 10} height={70} size={46} weight={500} color={muted}>{slide.kicker}</Text>}
        <Text top={290} height={220} size={slide.titleSize ?? (slide.title.length > 22 ? 76 : 96)} align="flex-start" logo={slide.brand}>{slide.title}</Text>
        <Text top={1110} height={170} size={slide.statSize ?? 136} color={ACCENT[slide.accent]} nowrap>{slide.stat}</Text>
        {slide.note && <Text top={1290} height={180} size={52} weight={500} color={muted} align="flex-start">{slide.note}</Text>}
      </>;
    case "pair": {
      const totals = slide.left.total !== undefined;

      return <>
        <PairVisual sides={[slide.left, slide.right]} />
        <Text top={SAFE.top + 10} height={totals ? 180 : 300} size={slide.titleSize ?? 96}>{slide.title}</Text>
        {totals && [slide.left, slide.right].map((side, i) =>
          <div key={i} style={{ position: "absolute", left: PAIR_CARDS[i].left, top: 395, width: PAIR_CARDS[i].width, height: 120, display: "flex", alignItems: "center", justifyContent: "center",
            color: PAIR_TOTAL_COLORS[i], fontSize: 112, fontWeight: 700, letterSpacing: "-0.04em" }}>{side.total}</div>)}
        {[slide.left, slide.right].map((side, i) =>
          <div key={side.label} style={{ position: "absolute", left: i === 0 ? SAFE.left : 540 + 10, top: 1040, width: SAFE.width / 2 - 10, height: 140, display: "flex", alignItems: "flex-start", justifyContent: "center",
            textAlign: "center", textWrap: "balance", color: INK.text, fontSize: side.brand ? 46 : 54, fontWeight: 700, lineHeight: 1.04, letterSpacing: "-0.02em" }}><span>{withLogo(side.label, side.brand && { brand: side.brand })}</span></div>)}
        <Text top={1200} height={130} size={slide.statSize ?? 92} color={ACCENT[slide.accent]} nowrap>{slide.stat}</Text>
        {slide.note && <Text top={1330} height={140} size={50} weight={500} color={muted} align="flex-start">{slide.note}</Text>}
      </>;
    }

    case "app":
      return <AppSlide slide={slide} />;
    case "meal":
      return <MealSlide meal={slide.meal} />;
    case "end":
      // The card reveals over its first second; a still shows it settled.
      return <AbsoluteFill style={{ background: END_CARD_BACKGROUND }}><Freeze frame={END_CARD_SETTLED_FRAME}><LessonEndCard cta={slide.cta} /></Freeze></AbsoluteFill>;
  }
};

/** The videos' end card colour. */
const END_CARD_BACKGROUND = "#FF9F0A";

/** Remotion clamps every frame (frozen ones too) to the composition's length, so Root gives CarouselSlide this frame plus one. */
export const END_CARD_SETTLED_FRAME = 60;

export const CarouselSlide: React.FC<CarouselSlideProps> = ({ post, index }) => {
  const slide = CAROUSELS.find((item) => item.id === post)?.slides[index - 1];

  if (!slide) throw new Error(`Unknown carousel slide ${post} #${index}`);

  // Slides without the 3D studio (the app shot, product photos) get a soft glow in place of its light pool.
  const studio = (slide.kind === "hook" && slide.foods !== undefined) || (slide.kind === "pair" && "food" in slide.left) || (slide.kind === "item" && slide.food !== undefined);
  const background = slide.kind === "meal" ? MEAL_BACKGROUND : studio ? "#050609" : "radial-gradient(circle at 50% 45%, #1B1F2B 0%, #050609 70%)";

  return <AbsoluteFill style={{ background, fontFamily }}><Slide slide={slide} /></AbsoluteFill>;
};
