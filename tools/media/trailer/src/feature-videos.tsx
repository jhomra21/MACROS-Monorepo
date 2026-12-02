import React, { Suspense } from "react";
import { ThreeCanvas } from "@remotion/three";
import { AbsoluteFill, Composition, Easing, Freeze, OffthreadVideo, Sequence, interpolate, staticFile, useCurrentFrame } from "remotion";
import { BezelFrame } from "./bezel-clip";
import { fontFamily } from "./font";
import { LessonEndCard } from "./lesson-end-card";
import { CAROUSEL_FOODS } from "./carousel-foods";
import { FEATURE_VIDEOS, type Beat, type FeatureVideo, type HookFood } from "./feature-video-data";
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

/** Where a single food sits on the table unless the video places it. */
const FOOD_AT = [540, 1130] as const;

/** Seconds a beat's text takes to fade and drift up before `beat.to`. */
const TEXT_EXIT = 0.4;

/** Big centred type. With a food under it the text sits at the top of the safe area, otherwise in its middle. */
const TextBeat: React.FC<{ beat: Beat; t: number; atTop?: boolean }> = ({ beat, t, atTop = false }) => {
  if (t < beat.from || t >= beat.to) return null;
  const exit = progress(t, beat.to - TEXT_EXIT, beat.to, exitEase);

  return (
    <div style={{ position: "absolute", left: SAFE.left, top: SAFE.top + (atTop ? 30 : 0), width: SAFE.width, height: atTop ? undefined : SAFE.bottom - SAFE.top,
      display: "flex", alignItems: "center", justifyContent: "center", opacity: 1 - exit, transform: `translateY(${-exit * 40}px)` }}>
      <div style={{ textAlign: "center", textWrap: "balance", color: "#fff", fontFamily, fontSize: beat.size, lineHeight: 1.02, letterSpacing: "-0.045em", fontWeight: 700 }}>
        {beat.text.split(" ").map((word, index) => {
          const p = beat.instant ? 1 : Math.min(1, pop(t, beat.from + index * 0.06, { damping: 16, stiffness: 190 }));

          return <span key={index} style={{ display: "inline-block", marginRight: "0.24em", opacity: p, transform: `translateY(${(1 - p) * 40}px)` }}>{word}</span>;
        })}
      </div>
    </div>
  );
};

/** A hook food on the studio table, turning slowly; it pops in with the question and shrinks into the table as the foods leave (`exit` 0 to 1). */
const HookFoodScene: React.FC<{ food: HookFood; t: number; exit: number }> = ({ food: { food, scale, at = FOOD_AT }, t, exit }) => {
  const grow = Math.max(0, pop(t, 0.15, { damping: 13, stiffness: 110 }));

  return <group position={onTable(at[0], at[1], 0)} rotation={[0, 0.5 + t * 0.35, 0]} scale={scale * grow * (1 - exit * 0.4)}>{CAROUSEL_FOODS[food].model}</group>;
};

/** Over the last text's exit before the phone the foods shrink into the table and the whole studio fades to the page colour, while the phone rises over it. */
const HookFoodCanvas: React.FC<{ foods: readonly HookFood[]; t: number; exitAt: number }> = ({ foods, t, exitAt }) => {
  const exit = progress(t, exitAt - TEXT_EXIT, exitAt, exitEase);

  return (
    <AbsoluteFill style={{ opacity: 1 - exit }}>
      <ThreeCanvas width={1080} height={1920} camera={{ position: TABLE_CAMERA.position, fov: TABLE_CAMERA.fov }} gl={{ alpha: true, antialias: true }} shadows>
        <Suspense fallback={<AssetHold />}>
          <Studio />
          <CameraRig t={t} position={[[0, TABLE_CAMERA.position]]} target={[[0, TABLE_CAMERA.target]]} />
          {foods.map((food) => <HookFoodScene key={food.food} food={food} t={t} exit={exit} />)}
          <AssetsReady />
        </Suspense>
      </ThreeCanvas>
    </AbsoluteFill>
  );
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
const FeatureAppShot: React.FC<{ video: FeatureVideo; t: number }> = ({ video, t }) => {
  const { from, to, clip, start = 0 } = video.app;

  if (t < from - PHONE_IN || t >= to + PHONE_OUT) return null;
  const rise = 1 - progress(t, from - PHONE_IN, from, enterEase);
  const sink = progress(t, to, to + PHONE_OUT, exitEase);
  const opacity = progress(t, from - PHONE_IN, from - PHONE_IN / 2, linear) * (1 - progress(t, to, to + PHONE_OUT, linear));
  const clipFrames = Math.round((to - from) * FPS_3D);
  const clipFrame = Math.round(start * FPS_3D) + Math.min(Math.max(Math.round((t - from) * FPS_3D), 0), clipFrames - 1);

  return (
    <AbsoluteFill style={{ opacity, transform: `translateY(${rise * PHONE_RISE + sink * PHONE_RISE * 0.6}px)` }}>
      <BezelFrame top={PHONE.top} height={PHONE.height}>
        <Freeze frame={clipFrame}>
          <OffthreadVideo src={staticFile(clip)} muted style={{ width: "100%", height: "100%", objectFit: "cover" }} />
        </Freeze>
      </BezelFrame>
    </AbsoluteFill>
  );
};

const FeatureVideoComposition: React.FC<{ video: string }> = ({ video: id }) => {
  const frame = useCurrentFrame();
  const video = FEATURE_VIDEOS.find((item) => item.id === id);

  if (!video) throw new Error(`Unknown feature video: ${id}`);

  const t = frame / FPS_3D;
  const endFrom = video.durationSeconds - 2.5;
  const { foods } = video.hook;
  const foodsLeaveAt = (video.setup ?? video.hook).to;

  return (
    <AbsoluteFill style={{ background: "#050609", overflow: "hidden", fontFamily }}>
      {foods && t < foodsLeaveAt && <HookFoodCanvas foods={foods} t={t} exitAt={foodsLeaveAt} />}
      <TextBeat beat={video.hook} t={t} atTop={foods !== undefined} />
      {video.setup && <TextBeat beat={video.setup} t={t} atTop={foods !== undefined} />}
      <FeatureAppShot video={video} t={t} />
      <TextBeat beat={video.answer} t={t} />
      <Sequence from={Math.round(endFrom * FPS_3D)} durationInFrames={Math.round((video.durationSeconds - endFrom) * FPS_3D)} layout="none">
        <AbsoluteFill style={{ background: "#FF9F0A", opacity: progress(t, endFrom, endFrom + TEXT_EXIT, exitEase) }}>
          <LessonEndCard cta={CTA} />
        </AbsoluteFill>
      </Sequence>
    </AbsoluteFill>
  );
};

export const FeatureVideoCompositions = () => FEATURE_VIDEOS.map((video) => (
  <Composition key={video.id} id={video.composition} component={FeatureVideoComposition} width={1080} height={1920}
    fps={FPS_3D} durationInFrames={Math.round(video.durationSeconds * FPS_3D)} defaultProps={{ video: video.id }} />
));
