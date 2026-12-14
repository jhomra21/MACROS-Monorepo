import React, { Suspense } from "react";
import { ThreeCanvas } from "@remotion/three";
import { AbsoluteFill, Composition, Easing, Freeze, Img, OffthreadVideo, Sequence, interpolate, staticFile, useCurrentFrame } from "remotion";
import { BezelFrame } from "./bezel-clip";
import { BrandLogo, withLogo } from "./brand-logo";
import { logoWords } from "./brand-logos";
import { fontFamily } from "./font";
import { LessonEndCard } from "./lesson-end-card";
import { CAROUSEL_FOODS } from "./carousel-foods";
import { FEATURE_VIDEOS, type AppShot, type Beat, type Caption, type CardBeat, type CardLayout, type FeatureVideo, type HookFood, type HookImage } from "./feature-video-data";
import { FaceCard, type CardBox } from "./photo-card";
import { TIKTOK_VIDEOS } from "./tiktok-video-data";
import { TABLE_CAMERA, onTable } from "./stage";
import { CameraRig, Studio } from "./three-kit";
import { AssetHold, AssetsReady } from "./three-marketing-video";
import { FPS_3D, pop } from "./three-motion";

const CTA = "Now on the App Store";

const linear = (u: number) => u;

/** Arrivals ease out (fast, then settle); exits ease in and out, matching the trailer's text exits. */
const enterEase = Easing.bezier(0.16, 1, 0.3, 1);

const exitEase = Easing.bezier(0.4, 0, 0.2, 1);

/** 0 to 1 between `from` and `to` seconds. */
const progress = (t: number, from: number, to: number, easing: (u: number) => number) =>
  interpolate(t, [from, to], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing });

/** TikTok's safe area for text and the phone: x 120-940, y 200-1480. The text column is centred on x 540 inside it. */
const SAFE = { left: 150, width: 780, top: 200, bottom: 1480 };

/** The phone fills the safe area's height. */
const PHONE = { top: SAFE.top, height: SAFE.bottom - SAFE.top };

/** A compact phone sits under a caption block (y 200-520) and ends on the safe area's bottom edge. */
const PHONE_COMPACT = { top: 540, height: SAFE.bottom - 540 };

/** F1 totals: red over the small side, green over the big one, as in the formats.md proof posts. */
const TOTAL_COLORS = ["#FF5A4F", "#34D96B"] as const;

/** Where a single food sits on the table unless the video places it. */
const FOOD_AT = [540, 1130] as const;

/** Seconds a beat's text takes to fade and drift up before `beat.to`. */
const TEXT_EXIT = 0.4;

/** Every video the FeatureVideo compositions can render: the outcome videos and the Dec 11-24 TikTok posts. */
const ALL_VIDEOS: readonly FeatureVideo[] = [...FEATURE_VIDEOS, ...TIKTOK_VIDEOS];

/** A product or label photo on a white card under the beat's text, inside the safe area (y 620-1440), credited as CC BY-SA asks. */
const BeatPhoto: React.FC<{ src: string }> = ({ src }) =>
  <div style={{ position: "absolute", left: 200, top: 620, width: 680, height: 820, borderRadius: 40, background: "#fff", padding: "24px 24px 56px", boxSizing: "border-box" }}>
    <Img src={staticFile(src)} style={{ width: "100%", height: "100%", objectFit: "contain", borderRadius: 20 }} />
    <div style={{ position: "absolute", left: 0, right: 0, bottom: 16, textAlign: "center", color: "#6b6b6b", fontFamily, fontSize: 22, fontWeight: 500 }}>Photo: Open Food Facts contributors, CC BY-SA</div>
  </div>;

/** Big centred type. With a food or photo under it the text sits at the top of the safe area, otherwise in its middle. */
const TextBeat: React.FC<{ beat: Beat; t: number; atTop?: boolean }> = ({ beat, t, atTop = false }) => {
  if (t < beat.from || t >= beat.to) return null;
  const exit = progress(t, beat.to - TEXT_EXIT, beat.to, exitEase);
  const top = atTop || beat.photo !== undefined;
  const enter = beat.instant ? 1 : progress(t, beat.from, beat.from + 0.4, enterEase);
  const logo = beat.brand && { ...logoWords(beat.text, beat.brand), brand: beat.brand.brand };

  const words = beat.text.split(" ").map((word, index) => {
    const p = beat.instant ? 1 : Math.min(1, pop(t, beat.from + index * 0.06, { damping: 16, stiffness: 190 }));

    return <span key={index} style={{ display: "inline-block", marginRight: "0.24em", opacity: p, transform: `translateY(${(1 - p) * 40}px)` }}>{word}{index === logo?.last && <BrandLogo brand={logo.brand} />}</span>;
  });

  return (<>
    {beat.photo && <AbsoluteFill style={{ opacity: (1 - exit) * enter, transform: `translateY(${(1 - enter) * 60 - exit * 40}px)` }}>
      <BeatPhoto src={beat.photo} />
    </AbsoluteFill>}
    <div style={{ position: "absolute", left: SAFE.left, top: SAFE.top + (top ? 30 : 0), width: SAFE.width, height: top ? undefined : SAFE.bottom - SAFE.top,
      display: "flex", alignItems: "center", justifyContent: "center", opacity: 1 - exit, transform: `translateY(${-exit * 40}px)` }}>
      <div style={{ textAlign: "center", textWrap: "balance", color: "#fff", fontFamily, fontSize: beat.size, lineHeight: 1.02, letterSpacing: "-0.045em", fontWeight: 700 }}>
        {logo
          ? [...words.slice(0, logo.first), <span key="logo" style={{ whiteSpace: "nowrap" }}>{words.slice(logo.first, logo.last + 1)}</span>, ...words.slice(logo.last + 1)]
          : words}
      </div>
    </div>
  </>);
};

/** How a guess video's foods answer: from `at` the winner grows and lifts, the others shrink back. 0 before, 1 once settled. */
type Reveal = { at: number; winner: number };

/** A hook food on the studio table, turning slowly; it pops in with the question and shrinks into the table as the foods leave (`exit` 0 to 1). */
const HookFoodScene: React.FC<{ food: HookFood; index: number; t: number; exit: number; reveal?: Reveal }> = ({ food: { food, scale, at = FOOD_AT }, index, t, exit, reveal }) => {
  const grow = Math.max(0, pop(t, 0.15, { damping: 13, stiffness: 110 }));
  const answered = reveal ? Math.min(1, Math.max(0, pop(t, reveal.at, { damping: 14, stiffness: 120 }))) : 0;
  const won = reveal?.winner === index;
  const [x, y, z] = onTable(at[0], at[1], 0);

  return <group position={[x, y + (won ? answered * 0.9 : 0), z]} rotation={[0, 0.5 + t * 0.35, 0]}
    scale={scale * grow * (1 - exit * 0.4) * (won ? 1 + answered * 0.2 : 1 - answered * 0.3)}>{CAROUSEL_FOODS[food].model}</group>;
};

/** Names under guess-video foods, faded with them; a loser's name dims once the answer is in. */
const FoodLabels: React.FC<{ foods: readonly HookFood[]; t: number; exitAt: number; reveal?: Reveal }> = ({ foods, t, exitAt, reveal }) => {
  const exit = progress(t, exitAt - TEXT_EXIT, exitAt, exitEase);
  const answered = reveal ? progress(t, reveal.at, reveal.at + 0.4, exitEase) : 0;

  return <AbsoluteFill style={{ opacity: (1 - exit) * progress(t, 0.3, 0.6, linear) }}>
    {foods.map(({ label, at = FOOD_AT }, i) => label && <div key={label} style={{ position: "absolute", left: at[0] - 200, top: at[1] + 150, width: 400, textAlign: "center",
      color: "#fff", fontFamily, fontSize: 64, fontWeight: 700, letterSpacing: "-0.02em", opacity: reveal && reveal.winner !== i ? 1 - answered * 0.6 : 1 }}>{label}</div>)}
  </AbsoluteFill>;
};

/** Over the last text's exit before the phone the foods shrink into the table and the whole studio fades to the page colour, while the phone rises over it. */
const HookFoodCanvas: React.FC<{ foods: readonly HookFood[]; t: number; exitAt: number; reveal?: Reveal }> = ({ foods, t, exitAt, reveal }) => {
  const exit = progress(t, exitAt - TEXT_EXIT, exitAt, exitEase);

  return (
    <AbsoluteFill style={{ opacity: 1 - exit }}>
      <ThreeCanvas width={1080} height={1920} camera={{ position: TABLE_CAMERA.position, fov: TABLE_CAMERA.fov }} gl={{ alpha: true, antialias: true }} shadows>
        <Suspense fallback={<AssetHold />}>
          <Studio />
          <CameraRig t={t} position={[[0, TABLE_CAMERA.position]]} target={[[0, TABLE_CAMERA.target]]} />
          {foods.map((food, index) => <HookFoodScene key={food.food} food={food} index={index} t={t} exit={exit} reveal={reveal} />)}
          <AssetsReady />
        </Suspense>
      </ThreeCanvas>
    </AbsoluteFill>
  );
};

/** Where hook photo cards sit under the hook text, inside the safe area: one large card, two side by side, or one treat over a row of four foods. */
const HOOK_CARD_BOXES = new Map<number, readonly CardBox[]>([
  [1, [{ left: 260, top: 740, width: 560, height: 640 }]],
  [2, [{ left: 140, top: 790, width: 390, height: 490 }, { left: 550, top: 790, width: 390, height: 490 }]],
  [5, [{ left: 240, top: 620, width: 600, height: 440 }, ...[120, 330, 540, 750].map((left) => ({ left, top: 1110, width: 190, height: 260 }))]],
]);

/** `versus`: one card on the left (y 760-1440) against the rest stacked in a column on the right, 20 px apart. */
const versusBoxes = (count: number): readonly CardBox[] => {
  const rest = count - 1;
  const height = (680 - 20 * (rest - 1)) / rest;

  return [{ left: 130, top: 760, width: 400, height: 680 }, ...Array.from({ length: rest }, (_, i) => ({ left: 550, top: 760 + i * (height + 20), width: 400, height }))];
};

/** `grid`: four cards two by two under the text. */
const GRID_BOXES: readonly CardBox[] = [{ left: 150, top: 620, width: 380, height: 400 }, { left: 550, top: 620, width: 380, height: 400 }, { left: 150, top: 1040, width: 380, height: 400 }, { left: 550, top: 1040, width: 380, height: 400 }];

const layoutBoxes = (layout: CardLayout, count: number) => layout === "versus" ? versusBoxes(count) : GRID_BOXES;

/** The versus totals sit over each side, between the beat's text and the cards. */
const TOTAL_BOXES = [{ left: 130, width: 400 }, { left: 550, width: 400 }] as const;

const Totals: React.FC<{ totals: readonly [string, string] }> = ({ totals }) =>
  <>{totals.map((total, i) => <div key={i} style={{ position: "absolute", left: TOTAL_BOXES[i].left, width: TOTAL_BOXES[i].width, top: 630, height: 120, display: "flex", alignItems: "center", justifyContent: "center",
    color: TOTAL_COLORS[i], fontFamily, fontSize: 104, fontWeight: 700, letterSpacing: "-0.04em" }}>{total}</div>)}</>;

/**
 * Real product photos on cards under the hook. Each card is whole on frame 1 and scales in gently (0.92 to 1, staggered 0.08 s); on a reveal
 * the winner lifts 30 px and grows 6% while the other shrinks back and dims; the cards fade and shrink as the hook leaves.
 */
const HookCards: React.FC<{ images: readonly HookImage[]; t: number; exitAt: number; reveal?: Reveal; layout?: CardLayout }> = ({ images, t, exitAt, reveal, layout }) => {
  const boxes = layout ? layoutBoxes(layout, images.length) : HOOK_CARD_BOXES.get(images.length);

  if (!boxes) throw new Error(`No hook card layout for ${images.length} photos`);
  const exit = progress(t, exitAt - TEXT_EXIT, exitAt, exitEase);
  const answered = reveal ? progress(t, reveal.at, reveal.at + 0.45, enterEase) : 0;

  return <AbsoluteFill style={{ opacity: 1 - exit }}>
    {images.map(({ label, ...face }, i) => {
      const enter = progress(t, i * 0.08, 0.5 + i * 0.08, enterEase);
      const won = reveal?.winner === i;
      const lost = reveal !== undefined && !won;
      const scale = (0.92 + 0.08 * enter) * (1 - exit * 0.08) * (won ? 1 + answered * 0.06 : lost ? 1 - answered * 0.08 : 1);
      const box = boxes[i];

      return <React.Fragment key={i}>
        <FaceCard face={face} box={box} style={{ opacity: lost ? 1 - answered * 0.5 : 1, transform: `translateY(${won ? -answered * 30 : 0}px) scale(${scale})` }} />
        {/* A label with a logo, or under a small card, runs smaller so it stays inside the card's width. */}
        {label && <div style={{ position: "absolute", left: box.left, top: box.top + box.height + 24, width: box.width, textAlign: "center", color: "#fff", fontFamily, fontSize: box.width < 220 ? 34 : face.brand ? 50 : 64,
          fontWeight: 700, letterSpacing: "-0.02em", opacity: lost ? 1 - answered * 0.6 : 1 }}>{withLogo(label, face.brand && { brand: face.brand })}</div>}
      </React.Fragment>;
    })}
  </AbsoluteFill>;
};

/** A later beat's cards, laid out and animated as the hook's on the beat's own clock, fading in with its text; a `winner` is revealed as the beat starts. */
const BeatCards: React.FC<{ beat: CardBeat & { winner?: number }; t: number }> = ({ beat, t }) => {
  if (!beat.images || t < beat.from || t >= beat.to) return null;
  const reveal = beat.winner === undefined ? undefined : { at: 0, winner: beat.winner };

  return <AbsoluteFill style={{ opacity: progress(t, beat.from, beat.from + TEXT_EXIT, enterEase) }}>
    <HookCards images={beat.images} t={t - beat.from} exitAt={beat.to - beat.from} reveal={reveal} layout={beat.layout} />
    {beat.totals && <div style={{ opacity: 1 - progress(t, beat.to - TEXT_EXIT, beat.to, exitEase) }}><Totals totals={beat.totals} /></div>}
  </AbsoluteFill>;
};

/** Seconds the phone takes to rise into place before its recording plays, and to sink away after it. */
const PHONE_IN = 0.5;

const PHONE_OUT = 0.4;

/** How far below its landed place the phone starts, in px; it sinks 60% of that on the way out. */
const PHONE_RISE = 480;

/**
 * The phone rises from below with an ease-out and fades in, lands as the recording starts, and sinks and fades once it ends.
 * The recording is frozen on its first frame while the phone rises and on its last while it leaves, so all 6 s play on a still phone.
 */
const FeatureAppShot: React.FC<{ app: AppShot; t: number }> = ({ app, t }) => {
  const { from, to, clip, start = 0, compact = false } = app;
  const phone = compact ? PHONE_COMPACT : PHONE;

  if (t < from - PHONE_IN || t >= to + PHONE_OUT) return null;
  const rise = 1 - progress(t, from - PHONE_IN, from, enterEase);
  const sink = progress(t, to, to + PHONE_OUT, exitEase);
  const opacity = progress(t, from - PHONE_IN, from - PHONE_IN / 2, linear) * (1 - progress(t, to, to + PHONE_OUT, linear));
  const clipFrames = Math.round((to - from) * FPS_3D);
  const clipFrame = Math.round(start * FPS_3D) + Math.min(Math.max(Math.round((t - from) * FPS_3D), 0), clipFrames - 1);

  return (
    <AbsoluteFill style={{ opacity, transform: `translateY(${rise * PHONE_RISE + sink * PHONE_RISE * 0.6}px)` }}>
      <BezelFrame top={phone.top} height={phone.height}>
        <Freeze frame={clipFrame}>
          <OffthreadVideo src={staticFile(clip)} muted style={{ width: "100%", height: "100%", objectFit: "cover" }} />
        </Freeze>
      </BezelFrame>
    </AbsoluteFill>
  );
};

/** A product's name, calories and protein, centred over the compact phone; whole on its first frame, fading out over its last 0.25 s. */
const CaptionBlock: React.FC<{ caption: Caption; t: number }> = ({ caption: { from, to, lines }, t }) => {
  if (t < from || t >= to) return null;
  const exit = progress(t, to - 0.25, to, exitEase);
  const [name, calories, protein] = lines;

  return <div style={{ position: "absolute", left: SAFE.left, top: SAFE.top, width: SAFE.width, height: 320, display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center",
    textAlign: "center", textWrap: "balance", color: "#fff", fontFamily, fontWeight: 700, opacity: 1 - exit, lineHeight: 1.02 }}>
    <div style={{ fontSize: 64, letterSpacing: "-0.03em" }}>{name}</div>
    <div style={{ fontSize: 108, letterSpacing: "-0.045em", marginTop: 8 }}>{calories}</div>
    {protein && <div style={{ fontSize: 64, letterSpacing: "-0.03em", color: "#64B5FF", marginTop: 4 }}>{protein}</div>}
  </div>;
};

const CaptionBlocks: React.FC<{ captions?: readonly Caption[]; t: number }> = ({ captions = [], t }) =>
  <>{captions.map((caption) => <CaptionBlock key={caption.from} caption={caption} t={t} />)}</>;

/** The orange end card over the last 2.5 s, fading in over the answer. */
const VideoEndCard: React.FC<{ video: FeatureVideo; t: number; endFrom: number }> = ({ video, t, endFrom }) =>
  <Sequence from={Math.round(endFrom * FPS_3D)} durationInFrames={Math.round((video.durationSeconds - endFrom) * FPS_3D)} layout="none">
    <AbsoluteFill style={{ background: "#FF9F0A", opacity: progress(t, endFrom, endFrom + TEXT_EXIT, exitEase) }}>
      <LessonEndCard cta={video.cta ?? CTA} />
    </AbsoluteFill>
  </Sequence>;

const FeatureVideoComposition: React.FC<{ video: string }> = ({ video: id }) => {
  const frame = useCurrentFrame();
  const video = ALL_VIDEOS.find((item) => item.id === id);

  if (!video) throw new Error(`Unknown feature video: ${id}`);

  const t = frame / FPS_3D;
  const endFrom = video.durationSeconds - 2.5;
  const { foods, images } = video.hook;
  const foodsLeaveAt = (video.reveal ?? video.setup ?? video.hook).to;
  const reveal = video.reveal && { at: video.reveal.from, winner: video.reveal.winner };

  return (
    <AbsoluteFill style={{ background: "#050609", overflow: "hidden", fontFamily }}>
      {foods && t < foodsLeaveAt && <HookFoodCanvas foods={foods} t={t} exitAt={foodsLeaveAt} reveal={reveal} />}
      {foods && t < foodsLeaveAt && <FoodLabels foods={foods} t={t} exitAt={foodsLeaveAt} reveal={reveal} />}
      {images && t < foodsLeaveAt && <HookCards images={images} t={t} exitAt={foodsLeaveAt} reveal={reveal} layout={video.hook.layout} />}
      <TextBeat beat={video.hook} t={t} atTop={foods !== undefined || images !== undefined} />
      {video.setup && <TextBeat beat={video.setup} t={t} atTop={foods !== undefined || images !== undefined} />}
      {video.reveal && <TextBeat beat={video.reveal} t={t} atTop />}
      <FeatureAppShot app={video.app} t={t} />
      <CaptionBlocks captions={video.captions} t={t} />
      {video.interlude && <BeatCards beat={video.interlude} t={t} />}
      {video.interlude && <TextBeat beat={video.interlude} t={t} atTop={video.interlude.images !== undefined} />}
      {video.app2 && <FeatureAppShot app={video.app2} t={t} />}
      {video.answer && <BeatCards beat={video.answer} t={t} />}
      {video.answer && <TextBeat beat={video.answer} t={t} atTop={video.answer.images !== undefined} />}
      <VideoEndCard video={video} t={t} endFrom={endFrom} />
    </AbsoluteFill>
  );
};

export const FeatureVideoCompositions = () => ALL_VIDEOS.map((video) => (
  <Composition key={video.id} id={video.composition} component={FeatureVideoComposition} width={1080} height={1920}
    fps={FPS_3D} durationInFrames={Math.round(video.durationSeconds * FPS_3D)} defaultProps={{ video: video.id }} />
));
