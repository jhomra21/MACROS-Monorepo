import React, { Suspense } from "react";
import { ThreeCanvas } from "@remotion/three";
import { AbsoluteFill, Composition, OffthreadVideo, Sequence, staticFile, useCurrentFrame } from "remotion";
import { BezelFrame } from "./bezel-clip";
import { fontFamily } from "./font";
import { LessonEndCard } from "./lesson-end-card";
import { Oatmeal, Sandwich } from "./lesson-foods";
import { FEATURE_VIDEOS, type Beat, type FeatureVideo, type HookFood } from "./feature-video-data";
import { TABLE_CAMERA, onTable } from "./stage";
import { CameraRig, Studio } from "./three-kit";
import { AssetHold, AssetsReady } from "./three-marketing-video";
import { FPS_3D, pop, ramp } from "./three-motion";

const CTA = "MACROS is free on the App Store";

/** TikTok's safe area for text and the phone: x 120-940, y 200-1480. The text column is centred on x 540 inside it. */
const SAFE = { left: 150, width: 780, top: 200, bottom: 1480 };

/** The feature pill sits at the top of the safe area and the phone fills the rest of it. */
const PILL_TOP = 205;

const PHONE = { top: 315, height: SAFE.bottom - 315 };

const ACCESS_COLOR = { Free: "#30D158", Pro: "#BF5AF2" } as const;

const FOOD_AT = onTable(540, 1130, 0);

const FOODS: Record<HookFood, { model: React.ReactNode; scale: number }> = {
  chickenSandwich: { model: <Sandwich filling="chicken" />, scale: 1.9 },
  oatmeal: { model: <Oatmeal />, scale: 2.2 },
};

/** Big centred type. With a food under it the text sits at the top of the safe area, otherwise in its middle. */
const TextBeat: React.FC<{ beat: Beat; t: number; atTop?: boolean }> = ({ beat, t, atTop = false }) => {
  if (t < beat.from || t >= beat.to) return null;
  const exit = ramp(t, beat.to - 0.25, beat.to);

  return (
    <div style={{ position: "absolute", left: SAFE.left, top: SAFE.top + (atTop ? 30 : 0), width: SAFE.width, height: atTop ? undefined : SAFE.bottom - SAFE.top,
      display: "flex", alignItems: "center", justifyContent: "center", opacity: 1 - exit, transform: `translateY(${-exit * 22}px)` }}>
      <div style={{ textAlign: "center", textWrap: "balance", color: "#fff", fontFamily, fontSize: beat.size, lineHeight: 1.02, letterSpacing: "-0.045em", fontWeight: 700 }}>
        {beat.text.split(" ").map((word, index) => {
          const p = beat.instant ? 1 : Math.min(1, pop(t, beat.from + index * 0.06, { damping: 16, stiffness: 190 }));

          return <span key={index} style={{ display: "inline-block", marginRight: "0.24em", opacity: p, transform: `translateY(${(1 - p) * 40}px)` }}>{word}</span>;
        })}
      </div>
    </div>
  );
};

/** The hook's food on the studio table, turning slowly; it pops in with the question and stays until the cut. */
const HookFoodScene: React.FC<{ food: HookFood; t: number }> = ({ food, t }) => {
  const { model, scale } = FOODS[food];
  const grow = Math.max(0, pop(t, 0.15, { damping: 13, stiffness: 110 }));

  return <group position={FOOD_AT} rotation={[0, 0.5 + t * 0.35, 0]} scale={scale * grow}>{model}</group>;
};

const HookFoodCanvas: React.FC<{ food: HookFood; t: number }> = ({ food, t }) =>
  <ThreeCanvas width={1080} height={1920} camera={{ position: TABLE_CAMERA.position, fov: TABLE_CAMERA.fov }} gl={{ alpha: true, antialias: true }} shadows>
    <Suspense fallback={<AssetHold />}>
      <Studio />
      <CameraRig t={t} position={[[0, TABLE_CAMERA.position]]} target={[[0, TABLE_CAMERA.target]]} />
      <HookFoodScene food={food} t={t} />
      <AssetsReady />
    </Suspense>
  </ThreeCanvas>;

const FeaturePill: React.FC<{ app: FeatureVideo["app"]; t: number }> = ({ app, t }) => {
  const p = Math.min(1, pop(t, app.from + 0.1, { damping: 15, stiffness: 170 }));

  return (
    <div style={{ position: "absolute", top: PILL_TOP, left: SAFE.left, width: SAFE.width, display: "flex", justifyContent: "center", opacity: p, transform: `scale(${0.9 + 0.1 * p})` }}>
      <div style={{ display: "flex", alignItems: "center", gap: 22, height: 92, padding: "0 16px 0 36px", borderRadius: 999, boxSizing: "border-box",
        background: "#1C1E25", border: "2px solid rgba(255,255,255,0.16)", color: "#fff", fontFamily, fontWeight: 700, fontSize: 50, letterSpacing: "-0.03em" }}>
        <span>{app.label}</span>
        <span style={{ height: 62, display: "flex", alignItems: "center", padding: "0 22px", borderRadius: 999, background: ACCESS_COLOR[app.access],
          color: "#06070A", fontSize: 34, fontWeight: 800, letterSpacing: "0.06em" }}>{app.access.toUpperCase()}</span>
      </div>
    </div>
  );
};

const FeatureAppShot: React.FC<{ video: FeatureVideo; t: number }> = ({ video, t }) => {
  if (t < video.app.from || t >= video.app.to) return null;

  return (
    <Sequence from={Math.round(video.app.from * FPS_3D)} durationInFrames={Math.round((video.app.to - video.app.from) * FPS_3D)} layout="none">
      <AbsoluteFill style={{ background: "#050609" }}>
        <FeaturePill app={video.app} t={t} />
        <BezelFrame top={PHONE.top} height={PHONE.height}>
          <OffthreadVideo src={staticFile(video.app.clip)} muted style={{ width: "100%", height: "100%", objectFit: "cover" }} />
        </BezelFrame>
      </AbsoluteFill>
    </Sequence>
  );
};

const FeatureVideoComposition: React.FC<{ video: string }> = ({ video: id }) => {
  const frame = useCurrentFrame();
  const video = FEATURE_VIDEOS.find((item) => item.id === id);

  if (!video) throw new Error(`Unknown feature video: ${id}`);

  const t = frame / FPS_3D;
  const endFrom = video.durationSeconds - 2.5;
  const { food } = video.hook;

  return (
    <AbsoluteFill style={{ background: "#050609", overflow: "hidden", fontFamily }}>
      {food && t < video.hook.to && <HookFoodCanvas food={food} t={t} />}
      <TextBeat beat={video.hook} t={t} atTop={food !== undefined} />
      <FeatureAppShot video={video} t={t} />
      <TextBeat beat={video.answer} t={t} />
      <Sequence from={Math.round(endFrom * FPS_3D)} durationInFrames={Math.round((video.durationSeconds - endFrom) * FPS_3D)} layout="none">
        <AbsoluteFill style={{ background: "#FF9F0A", opacity: ramp((frame - endFrom * FPS_3D) / FPS_3D, 0, 0.4) }}>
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
