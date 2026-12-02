import React, { Suspense, useEffect, useLayoutEffect } from "react";
import { useThree } from "@react-three/fiber";
import { ThreeCanvas } from "@remotion/three";
import { AbsoluteFill, Freeze, Sequence, useCurrentFrame, useDelayRender, useVideoConfig } from "remotion";
import { BezelClip } from "./bezel-clip";
import { fontFamily } from "./font";
import { LessonEndCard } from "./lesson-end-card";
import { ProteinBarOverlay, ProteinBarScene, SameCaloriesOverlay, SameCaloriesScene, StarbucksOverlay, StarbucksScene } from "./lesson-scenes";
import { TABLE_CAMERA } from "./stage";
import { CameraRig, Studio } from "./three-kit";
import { FPS_3D, pop, ramp } from "./three-motion";

export type ThreeMarketingVideoProps = { video: string };

type Beat = { from: number; to: number; text: string; size: number; /** Fully drawn from the first frame, with no word-by-word reveal. */ instant?: boolean };

type Concept = {
  id: string;
  composition: string;
  /** Total length; at most 15 s. */
  durationSeconds: number;
  /** When the final call-to-action card starts to cross-fade in. It is the last thing on screen. */
  endFrom: number;
  cta: string;
  /** `out` is 1 while the phone is up: the 3D food has left the studio. */
  scene: React.FC<{ t: number; out: number }>;
  overlay: React.FC<{ t: number }>;
  beats: readonly Beat[];
  /** A close-up of a real scan recording in the phone bezel, between the lesson and the call to action. */
  app?: AppShot;
  /** Maps video time to scene and beat time, so the lesson can pause behind the app shot. Defaults to the identity. */
  lessonTime?: (t: number) => number;
};

type AppShot = { from: number; to: number; text: string; size: number; clip: string; /** First frame of the recording to play. */ clipFrame: number };

/** Scan recording (496 x 1078, 30 fps, 4 s): camera until about 1.5 s, product card from 2.0 s, "Logged" from 3.0 s. */
const SCAN_CLIP = "screens/scan/owner-bar-scan.mp4";

const CTA = "MACROS is free on the App Store";

/** Landed bezel box: x 285-795, y 430-1470, inside TikTok's safe area and below a two-line headline. */
const APP_PHONE = { top: 430, height: 1040 };

/** The phone rises this far into place while it fades in, and sinks back the same way when it leaves. */
const PHONE_RISE = 140;

const PHONE_TRANSITION_SECONDS = 0.5;

/** Within the transition the studio clears first (progress 0 to FOOD_CLEAR) and the phone arrives from PHONE_START, so they barely overlap. */
const FOOD_CLEAR = 0.5;

const PHONE_START = 0.3;

/** Video 3 pauses the lesson at 2.4 s while the scan plays, then runs it 10% faster to stay inside 15 s. */
const PROTEIN_BAR_PAUSE = { at: 2.4, until: 5.7, speed: 1.1 } as const;

const proteinBarTime = (t: number) =>
  t < PROTEIN_BAR_PAUSE.at ? t : t < PROTEIN_BAR_PAUSE.until ? PROTEIN_BAR_PAUSE.at : PROTEIN_BAR_PAUSE.at + (t - PROTEIN_BAR_PAUSE.until) * PROTEIN_BAR_PAUSE.speed;

const CROSSFADE_SECONDS = 0.4;

/** Hook in the first second, one lesson, MACROS only at the end. Every beat is on screen for at least 1.5 s. */
export const THREE_MARKETING_VIDEOS: Concept[] = [
  { id: "same-200-calories", composition: "Marketing3D1", durationSeconds: 14.9, endFrom: 13.5, cta: CTA, scene: SameCaloriesScene, overlay: SameCaloriesOverlay,
    beats: [
      { from: 0.0, to: 7.15, text: "Which one is 200 calories?", size: 104, instant: true },
      { from: 7.25, to: 8.6, text: "All of them.", size: 130 },
      { from: 10.1, to: 11.9, text: "Same calories. Very different amounts.", size: 84 },
    ],
    app: { from: 12.0, to: 13.5, text: "Log it in seconds.", size: 96, clip: SCAN_CLIP, clipFrame: 56 } },
  { id: "starbucks-breakfast-protein", composition: "Marketing3D2", durationSeconds: 14.5, endFrom: 12.0, cta: "Track your order in MACROS.", scene: StarbucksScene, overlay: StarbucksOverlay,
    beats: [
      { from: 0.0, to: 2.3, text: "The best Starbucks breakfast for protein", size: 96 },
      { from: 9.8, to: 11.9, text: "Egg bites: most protein per calorie.", size: 84 },
    ] },
  { id: "protein-bar-rule", composition: "Marketing3D3", durationSeconds: 14.9, endFrom: 13.7, cta: CTA, scene: ProteinBarScene, overlay: ProteinBarOverlay,
    lessonTime: proteinBarTime,
    app: { from: PROTEIN_BAR_PAUSE.at, to: PROTEIN_BAR_PAUSE.until, text: "Scan the bar for its numbers.", size: 88, clip: SCAN_CLIP, clipFrame: 8 },
    beats: [
      { from: 0.0, to: 2.3, text: "Is your protein bar actually high protein?", size: 92 },
      { from: 2.5, to: 6.5, text: "Split it by calories.", size: 100 },
      { from: 6.6, to: 8.9, text: "Protein per 100 kcal", size: 100 },
      { from: 9.0, to: 11.2, text: "Rule of thumb: 10 g per 100 kcal.", size: 84 },
    ] },
];

/** Textures load through Suspense, which R3F's per-frame hold does not cover: hold the render while they load, then draw once. */
export const AssetHold: React.FC = () => {
  const { delayRender, continueRender } = useDelayRender();
  useLayoutEffect(() => {
    const handle = delayRender("Loading 3D textures");

    return () => { setTimeout(() => continueRender(handle), 150); };
  }, [delayRender, continueRender]);

  return null;
};

export const AssetsReady: React.FC = () => {
  const { advance } = useThree();
  useEffect(() => { advance(performance.now()); }, [advance]);

  return null;
};

// Centred on x = 540; the 780 px column ends at x = 930, inside the right-hand strip that TikTok covers from about x = 940.
const HEADLINE = { left: 150, width: 780, top: 200 };

const Headline: React.FC<{ beat: Beat; t: number }> = ({ beat, t }) => {
  if (t < beat.from - 0.05 || t > beat.to + 0.05) return null;
  const exit = ramp(t, beat.to - 0.22, beat.to);

  return <div style={{ position: "absolute", left: HEADLINE.left, top: HEADLINE.top, width: HEADLINE.width, textAlign: "center", textWrap: "balance", fontFamily,
    fontSize: beat.size, lineHeight: 1.04, fontWeight: 700, letterSpacing: "-0.04em", color: "#FFFFFF", opacity: 1 - exit, transform: `translateY(${-exit * 22}px)` }}>
    {beat.text.split(" ").map((word, index) => {
      const p = beat.instant ? 1 : Math.min(1, pop(t, beat.from + index * 0.06, { damping: 16, stiffness: 190 }));

      return <span key={index} style={{ display: "inline-block", marginRight: "0.26em", opacity: p, transform: `translateY(${(1 - p) * 40}px)`, filter: `blur(${(1 - p) * 8}px)` }}>{word}</span>;
    })}
  </div>;
};

/**
 * Linear 0..1 progress of the phone into place over PHONE_TRANSITION_SECONDS from `shot.from`, and back out over the same time ending at
 * `shot.to`. When the end card starts at `shot.to` the phone stays up and the card fades in over it instead.
 */
const phoneProgress = (shot: AppShot, endFrom: number, t: number) => {
  const enter = (t - shot.from) / PHONE_TRANSITION_SECONDS;
  const leave = endFrom <= shot.to ? 1 : (shot.to - t) / PHONE_TRANSITION_SECONDS;

  return Math.min(1, Math.max(0, Math.min(enter, leave)));
};

/**
 * The phone over the studio: it rises with an ease-out and fades in, then holds. The recording rests on its first frame until the phone
 * has landed and only then plays. Time is the video's own, not the lesson's.
 */
const AppShotView: React.FC<{ shot: AppShot; t: number; progress: number; until: number }> = ({ shot, t, progress, until }) => {
  if (progress <= PHONE_START) return null;
  const arrive = (progress - PHONE_START) / (1 - PHONE_START);
  const land = Math.round((shot.from + PHONE_TRANSITION_SECONDS) * FPS_3D);
  const frame = Math.round(t * FPS_3D);

  return <>
    <Headline beat={{ from: shot.from, to: shot.to, text: shot.text, size: shot.size }} t={t} />
    <AbsoluteFill style={{ opacity: ramp(arrive, 0, 0.7), transform: `translateY(${(1 - arrive) ** 3 * PHONE_RISE}px)` }}>
      <Freeze frame={land} active={frame < land}>
        <Sequence from={land} durationInFrames={Math.round(until * FPS_3D) - land} layout="none">
          <BezelClip src={shot.clip} top={APP_PHONE.top} height={APP_PHONE.height} startFrame={shot.clipFrame} />
        </Sequence>
      </Freeze>
    </AbsoluteFill>
  </>;
};

export const ThreeMarketingVideo: React.FC<ThreeMarketingVideoProps> = ({ video }) => {
  const frame = useCurrentFrame();
  const { width, height } = useVideoConfig();
  const concept = THREE_MARKETING_VIDEOS.find((item) => item.id === video);

  if (!concept) throw new Error(`Unknown 3D marketing video: ${video}`);
  const videoT = frame / FPS_3D;
  const t = (concept.lessonTime ?? ((time: number) => time))(videoT);
  const Scene = concept.scene;
  const Overlay = concept.overlay;
  const endFrom = concept.endFrom * FPS_3D;
  const total = concept.durationSeconds * FPS_3D;
  const phone = concept.app ? phoneProgress(concept.app, concept.endFrom, videoT) : 0;
  const out = ramp(phone, 0, FOOD_CLEAR);

  return <AbsoluteFill style={{ background: "#050609", overflow: "hidden", fontFamily }}>
    <ThreeCanvas width={width} height={height} camera={{ position: [0, 14, 23], fov: 30 }} gl={{ alpha: true, antialias: true }} shadows>
      <Suspense fallback={<AssetHold />}><Studio /><CameraRig t={t} position={[[0, TABLE_CAMERA.position]]} target={[[0, TABLE_CAMERA.target]]} /><Scene t={t} out={out} /><AssetsReady /></Suspense>
    </ThreeCanvas>
    <AbsoluteFill style={{ opacity: 1 - out }}>
      <Overlay t={t} />
      {concept.beats.map((beat) => <Headline key={beat.text} beat={beat} t={t} />)}
    </AbsoluteFill>
    {concept.app && <AppShotView shot={concept.app} t={videoT} progress={phone} until={concept.endFrom <= concept.app.to ? concept.endFrom + CROSSFADE_SECONDS : concept.app.to} />}
    <Sequence from={endFrom} durationInFrames={total - endFrom} layout="none">
      <AbsoluteFill style={{ background: "#FF9F0A", opacity: ramp((frame - endFrom) / FPS_3D, 0, CROSSFADE_SECONDS) }}>
        <LessonEndCard cta={concept.cta} />
      </AbsoluteFill>
    </Sequence>
  </AbsoluteFill>;
};
