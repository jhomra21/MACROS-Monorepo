import React from "react";
import { AbsoluteFill, Img, Sequence, spring, staticFile, useCurrentFrame, useVideoConfig } from "remotion";
import { EndSlide } from "./slide";
import { fontFamily } from "./font";
import { COLORS } from "./shots";
import { STYLE } from "./styles";
import { TIP_VIDEOS, type TipBeat } from "./tip-videos";

export type TipVideoProps = { video: string };

const SAFE = { left: 120, right: 940, top: 330, bottom: 1480 };

const END_FRAMES = 75;

const frames = (seconds: number) => Math.round(seconds * 30);

const imageGeometry = { left: 160, top: 530, width: 760, height: 760 };

const Highlight: React.FC<{ column: "serving" | "package" }> = ({ column }) => {
  const left = column === "serving" ? 379 : 498;

  return <div style={{
    position: "absolute", left: left - imageGeometry.left, top: 154, width: 118, height: 62,
    border: `6px solid ${COLORS.protein}`, borderRadius: 12,
    boxSizing: "border-box", boxShadow: "0 0 0 5px #ffffff",
  }} />;
};

const Beat: React.FC<{ beat: TipBeat }> = ({ beat }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const enter = spring({ frame, fps, config: { damping: 24, stiffness: 150, mass: 0.7 } });
  const headlineSize = beat.headline.length > 31 ? 64 : beat.headline.length > 22 ? 70 : 78;
  const detailTop = beat.image ? imageGeometry.top + (beat.imageHeight ?? imageGeometry.height) + 18 : 680;

  return <AbsoluteFill style={{ color: STYLE.text, fontFamily }}>
    <div style={{
      position: "absolute", left: SAFE.left, top: 340, width: SAFE.right - SAFE.left,
      minHeight: 175, display: "flex", alignItems: "center", justifyContent: "center",
      textAlign: "center", fontSize: headlineSize, fontWeight: 700, lineHeight: 1.05,
      letterSpacing: "-0.035em", textWrap: "balance",
      transform: `translateY(${(1 - enter) * 20}px)`,
    }}>{beat.headline}</div>
    {beat.image && <div style={{
      position: "absolute", ...imageGeometry, height: beat.imageHeight ?? imageGeometry.height,
      display: "flex", alignItems: "center", justifyContent: "center",
      background: "#fff", borderRadius: 34, overflow: "hidden",
      transform: `translateY(${(1 - enter) * 12}px)`,
    }}>
      <Img src={staticFile(`food/${beat.image}`)} style={{ width: "100%", height: "100%", objectFit: "contain" }} />
      {beat.highlight && <Highlight column={beat.highlight} />}
    </div>}
    {beat.detail && <div style={{
      position: "absolute", left: SAFE.left, top: detailTop, width: SAFE.right - SAFE.left, height: 90,
      display: "flex", alignItems: "center", justifyContent: "center", textAlign: "center",
      fontSize: 44, fontWeight: 500, lineHeight: 1.05, textWrap: "balance",
      transform: `translateY(${(1 - enter) * 12}px)`,
    }}>{beat.detail}</div>}
  </AbsoluteFill>;
};

export const tipVideoDuration = (video: (typeof TIP_VIDEOS)[number]) =>
  video.beats.reduce((total, beat) => total + frames(beat.duration), END_FRAMES);

export const TipVideoComposition: React.FC<TipVideoProps> = ({ video: videoId }) => {
  const video = TIP_VIDEOS.find(({ id }) => id === videoId);

  if (!video) throw new Error(`Unknown tip video: ${videoId}`);

  let start = 0;

  const beats = video.beats.map((beat) => {
    const duration = frames(beat.duration);
    const from = start;
    start += duration;

    return { beat, duration, from };
  });

  return <AbsoluteFill style={{ background: COLORS.carbs, color: STYLE.text, fontFamily, overflow: "hidden" }}>
    {beats.map(({ beat, duration, from }) => <Sequence key={beat.id} from={from} durationInFrames={duration}>
      <Beat beat={beat} />
    </Sequence>)}
    <Sequence from={start} durationInFrames={END_FRAMES}>
      <EndSlide box={{
        position: "absolute", left: SAFE.left, top: SAFE.top,
        width: SAFE.right - SAFE.left, height: SAFE.bottom - SAFE.top,
      }} />
    </Sequence>
  </AbsoluteFill>;
};
