import React, { Suspense, useEffect, useLayoutEffect } from "react";
import { useThree } from "@react-three/fiber";
import { ThreeCanvas } from "@remotion/three";
import { AbsoluteFill, Sequence, useCurrentFrame, useDelayRender, useVideoConfig } from "remotion";
import { EndCard } from "./end-card";
import { fontFamily } from "./font";
import { DayPhone, DayScene } from "./three-day-scene";
import { FoodCatchPhone, FoodCatchScene } from "./three-scenes";
import { ScanBarPhone, ScanBarScene } from "./three-scan-scene";
import { Studio } from "./three-kit";
import { FPS_3D, pop, ramp } from "./three-motion";

export type ThreeMarketingVideoProps = { video: string };

type Beat = { from: number; to: number; text: string };

type Concept = {
  id: string;
  composition: string;
  /** Story length; the end card cross-fades in over its last 0.5 s and then holds for 2.5 s. */
  storySeconds: number;
  durationSeconds: number;
  /** Table, foods and props around the phone. */
  scene: React.FC<{ t: number }>;
  /** The flat iPhone bezel layer, drawn above the 3D scene. */
  phone: React.FC<{ t: number }>;
  beats: readonly Beat[];
};

const END_SECONDS = 2.5;
const CROSSFADE_SECONDS = 0.5;

export const THREE_MARKETING_VIDEOS: Concept[] = [
  { id: "food-catch", composition: "Marketing3D1", storySeconds: 17.5, durationSeconds: 17.5 + END_SECONDS, scene: FoodCatchScene, phone: FoodCatchPhone,
    beats: [
      { from: 0.5, to: 3.5, text: "Where does lunch go?" },
      { from: 3.5, to: 6.0, text: "Search it. Log it." },
      { from: 6.0, to: 9.0, text: "Three rings fill." },
      { from: 9.0, to: 12.0, text: "Bite by bite." },
      { from: 12.0, to: 14.5, text: "Your whole day." },
      { from: 14.5, to: 16.9, text: "One glance." },
    ] },
  { id: "day-in-three-meals", composition: "Marketing3D2", storySeconds: 19, durationSeconds: 19 + END_SECONDS, scene: DayScene, phone: DayPhone,
    beats: [
      { from: 0.2, to: 2.0, text: "Morning. Rings empty." },
      { from: 2.0, to: 5.0, text: "Breakfast." },
      { from: 5.0, to: 10.0, text: "Lunch." },
      { from: 10.0, to: 12.0, text: "Evening. One ring short." },
      { from: 12.0, to: 16.0, text: "Dinner." },
      { from: 16.0, to: 18.4, text: "Closed. Every ring." },
    ] },
  { id: "scan-bar", composition: "Marketing3D3", storySeconds: 17, durationSeconds: 17 + END_SECONDS, scene: ScanBarScene, phone: ScanBarPhone,
    beats: [
      { from: 0.5, to: 3.5, text: "Scan it." },
      { from: 3.5, to: 6.5, text: "Aim at the barcode." },
      { from: 6.5, to: 9.5, text: "Beep. Got it." },
      { from: 9.5, to: 13.0, text: "Rings move." },
      { from: 13.0, to: 16.4, text: "Logged." },
    ] },
];

/** Textures load through Suspense, which R3F's per-frame hold does not cover: hold the render while they load, then draw once. */
const AssetHold: React.FC = () => {
  const { delayRender, continueRender } = useDelayRender();
  useLayoutEffect(() => {
    const handle = delayRender("Loading 3D textures");
    return () => { setTimeout(() => continueRender(handle), 150); };
  }, [delayRender, continueRender]);
  return null;
};

const AssetsReady: React.FC = () => {
  const { advance } = useThree();
  useEffect(() => { advance(performance.now()); }, [advance]);
  return null;
};

// Centred on x = 540; the 760 px column ends at x = 920, just inside the right-hand 15 % that TikTok covers.
const HEADLINE = { size: 120, left: 160, width: 760, top: 170 };

const Headline: React.FC<{ beat: Beat; t: number }> = ({ beat, t }) => {
  if (t < beat.from - 0.05 || t > beat.to + 0.05) return null;
  const exit = ramp(t, beat.to - 0.22, beat.to);
  const words = beat.text.split(" ");
  return <div style={{ position: "absolute", left: HEADLINE.left, top: HEADLINE.top, width: HEADLINE.width, textAlign: "center", textWrap: "balance", fontFamily,
    fontSize: HEADLINE.size, lineHeight: 1.02, fontWeight: 700, letterSpacing: "-0.045em", color: "#0A0A0C", opacity: 1 - exit,
    transform: `translateY(${-exit * 22}px)` }}>
    {words.map((word, index) => {
      const p = Math.min(1, pop(t, beat.from + index * 0.07, { damping: 16, stiffness: 160 }));
      return <span key={index} style={{ display: "inline-block", marginRight: "0.26em", opacity: p, transform: `translateY(${(1 - p) * 46}px)`, filter: `blur(${(1 - p) * 8}px)` }}>{word}</span>;
    })}
  </div>;
};

export const ThreeMarketingVideo: React.FC<ThreeMarketingVideoProps> = ({ video }) => {
  const frame = useCurrentFrame();
  const { width, height } = useVideoConfig();
  const concept = THREE_MARKETING_VIDEOS.find((item) => item.id === video);
  if (!concept) throw new Error(`Unknown 3D marketing video: ${video}`);
  const storyFrames = concept.storySeconds * FPS_3D;
  const t = Math.min(frame, storyFrames - 1) / FPS_3D;
  const Scene = concept.scene;
  const PhoneLayer = concept.phone;
  const endFrom = storyFrames - CROSSFADE_SECONDS * FPS_3D;
  const toOrange = ramp(frame / FPS_3D, concept.storySeconds - 0.6, concept.storySeconds - 0.05);
  return <AbsoluteFill style={{ background: "#F58A00", overflow: "hidden", fontFamily }}>
    <Sequence from={0} durationInFrames={storyFrames} layout="none">
      <ThreeCanvas width={width} height={height} camera={{ position: [0, 14, 23], fov: 30 }} gl={{ alpha: true, antialias: true }} shadows>
        <Suspense fallback={<AssetHold />}><Studio /><Scene t={t} /><AssetsReady /></Suspense>
      </ThreeCanvas>
      <PhoneLayer t={t} />
      {concept.beats.map((beat) => <Headline key={beat.text} beat={beat} t={t} />)}
    </Sequence>
    <AbsoluteFill style={{ background: "#FF9F0A", opacity: toOrange }} />
    <Sequence from={endFrom} durationInFrames={END_SECONDS * FPS_3D + CROSSFADE_SECONDS * FPS_3D} layout="none">
      <AbsoluteFill style={{ opacity: ramp((frame - endFrom) / FPS_3D, 0, CROSSFADE_SECONDS) }}><EndCard /></AbsoluteFill>
    </Sequence>
  </AbsoluteFill>;
};
