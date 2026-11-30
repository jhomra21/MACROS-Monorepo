import React from "react";
import { ThreeCanvas } from "@remotion/three";
import { AbsoluteFill, Composition, OffthreadVideo, Sequence, staticFile, useCurrentFrame, useVideoConfig } from "remotion";
import { BezelFrame } from "./bezel-clip";
import { fontFamily } from "./font";
import { LessonEndCard } from "./lesson-end-card";
import { ProteinBarScene } from "./lesson-scenes";
import { FEATURE_VIDEOS, type Beat, type FeatureVideo } from "./feature-video-data";
import { TABLE_CAMERA } from "./stage";
import { CameraRig, Studio } from "./three-kit";
import { FPS_3D, ramp } from "./three-motion";

const CTA = "MACROS is free on the App Store";

const PHONE = { top: 470, height: 1010 };

const TextBeat: React.FC<{ beat: Beat; t: number }> = ({ beat, t }) => {
  if (t < beat.from || t >= beat.to) return null;

  const opacity = 1 - ramp(t, beat.to - 0.25, beat.to);

  return (
    <div style={{ position: "absolute", left: 150, top: 210, width: 780, textAlign: "center", textWrap: "balance",
      color: "#fff", fontFamily, fontSize: beat.size, lineHeight: 1.04, letterSpacing: "-0.04em", fontWeight: 700, opacity }}>
      {beat.text}
    </div>
  );
};

const FeatureAppShot: React.FC<{ video: FeatureVideo; t: number }> = ({ video, t }) => {
  if (t < video.app.from || t >= video.app.to) return null;

  return (
    <Sequence from={Math.round(video.app.from * FPS_3D)} durationInFrames={Math.round((video.app.to - video.app.from) * FPS_3D)} layout="none">
      <AbsoluteFill style={{ background: "#050609" }}>
        <div style={{ position: "absolute", top: 215, width: "100%", color: "#fff", fontFamily, fontWeight: 700,
          fontSize: 52, textAlign: "center", letterSpacing: "-0.03em" }}>{video.app.label}  {video.app.access}</div>
        <BezelFrame top={PHONE.top} height={PHONE.height}>
          <OffthreadVideo src={staticFile(video.app.clip)} muted style={{ width: "100%", height: "100%", objectFit: "cover" }} />
        </BezelFrame>
      </AbsoluteFill>
    </Sequence>
  );
};

const FeatureVideoComposition: React.FC<{ video: string }> = ({ video: id }) => {
  const frame = useCurrentFrame();
  const { width, height } = useVideoConfig();
  const video = FEATURE_VIDEOS.find((item) => item.id === id);

  if (!video) throw new Error(`Unknown feature video: ${id}`);

  const t = frame / FPS_3D;
  const endFrom = video.durationSeconds - 2.5;

  return (
    <AbsoluteFill style={{ background: "#050609", overflow: "hidden", fontFamily }}>
      <ThreeCanvas width={width} height={height} camera={{ position: [0, 14, 23], fov: 30 }} gl={{ alpha: true, antialias: true }} shadows>
        <Studio />
        <CameraRig t={t} position={[[0, TABLE_CAMERA.position]]} target={[[0, TABLE_CAMERA.target]]} />
        <ProteinBarScene t={t} />
      </ThreeCanvas>
      <TextBeat beat={video.hook} t={t} />
      <TextBeat beat={video.answer} t={t} />
      <FeatureAppShot video={video} t={t} />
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
