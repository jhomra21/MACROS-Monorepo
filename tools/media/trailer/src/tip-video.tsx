import React from "react";
import { AbsoluteFill, Easing, Img, Sequence, interpolate, spring, staticFile, useCurrentFrame, useVideoConfig } from "remotion";
import { EndSlide } from "./slide";
import { fontFamily } from "./font";
import { COLORS } from "./shots";
import { STYLE } from "./styles";
import { Reveal } from "./text";
import { TIP_VIDEOS, type TipBeat } from "./tip-videos";

export type TipVideoProps = { video: string };

const SAFE = { left: 120, right: 940, top: 330, bottom: 1480 };

const END_FRAMES = 60;

const TRANSITION_FRAMES = 12;

const LABEL = { width: 610, height: 800, top: 510 };

const ZOOM_LABEL = { width: 796, height: 650, top: 590, left: 142 };

const SOURCE = { width: 924, height: 1392 };

const PILL_COLORS = { protein: "#0054AD", carbs: "#994B00", fat: "#B1295A" } as const;

const DIMMED_HIGHLIGHTS = {
  serving: { x: 420, y: 222, width: 246, height: 132 },
  package: { x: 675, y: 222, width: 240, height: 132 },
  protein: { x: 18, y: 950, width: 890, height: 77 },
  carbs: { x: 18, y: 700, width: 890, height: 76 },
  fat: { x: 18, y: 390, width: 890, height: 74 },
  calories: { x: 420, y: 222, width: 246, height: 132 },
} as const;

const frames = (seconds: number) => Math.round(seconds * 30);

const eased = (frame: number, duration: number) =>
  interpolate(frame, [0, duration], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing: Easing.bezier(0.2, 0.8, 0.2, 1) });

const Highlight: React.FC<{ beat: TipBeat; opacity: number }> = ({ beat, opacity }) => {
  const frame = useCurrentFrame();
  const scale = beat.zoom ? ZOOM_LABEL.width / SOURCE.width : LABEL.width / SOURCE.width;
  const imageOffsetY = beat.zoom ? -20 : 0;

  const box = (x: number, y: number, width: number, height: number, color: string, delay = 12) => {
    const p = eased(frame - delay, 10);

    return <div style={{
      position: "absolute", left: x * scale, top: y * scale + imageOffsetY, width: width * scale, height: height * scale,
      boxSizing: "border-box", border: `${Math.max(4, 5 * scale)}px solid ${color}`,
      borderRadius: 10, opacity: p * opacity, transform: `scale(${0.92 + 0.08 * p})`,
      boxShadow: `0 0 0 ${Math.max(3, 5 * scale)}px #fff`,
    }} />;
  };

  if (beat.highlight === "serving") return <>{box(420, 222, 246, 132, COLORS.protein)}<div style={{
    position: "absolute", left: 685 * scale, top: 265 * scale + imageOffsetY, color: COLORS.protein,
    fontSize: 60, fontWeight: 800, textShadow: "0 2px 0 white, 2px 0 0 white, -2px 0 0 white",
    opacity: eased(frame - 12, 10) * opacity,
  }}>←</div></>;

  if (beat.highlight === "package") return <>{box(675, 222, 240, 132, COLORS.protein)}<div style={{
    position: "absolute", left: 774 * scale, top: 337 * scale + imageOffsetY, width: 110 * scale,
    height: 7, borderRadius: 8, background: COLORS.protein, opacity: eased(frame - 12, 10) * opacity,
  }} /></>;

  if (beat.highlight === "protein") return box(18, 950, 890, 77, COLORS.protein);

  if (beat.highlight === "carbs") return box(18, 700, 890, 76, COLORS.carbs);

  if (beat.highlight === "fat") return box(18, 390, 890, 74, COLORS.fat);

  if (beat.highlight === "calories") return box(420, 222, 246, 132, COLORS.protein);

  return null;
};

const LabelDimmer: React.FC<{ beat: TipBeat }> = ({ beat }) => {
  const highlight = beat.highlight ? DIMMED_HIGHLIGHTS[beat.highlight] : null;
  const scale = ZOOM_LABEL.width / SOURCE.width;

  const hole = highlight && {
    x: highlight.x * scale,
    y: highlight.y * scale - 20,
    width: highlight.width * scale,
    height: highlight.height * scale,
  };

  const path = hole
    ? `M0 0H${ZOOM_LABEL.width}V${ZOOM_LABEL.height}H0Z M${hole.x} ${hole.y}H${hole.x + hole.width}V${hole.y + hole.height}H${hole.x}Z`
    : `M0 0H${ZOOM_LABEL.width}V${ZOOM_LABEL.height}H0Z`;

  return <svg
    aria-hidden="true"
    width="100%"
    height="100%"
    viewBox={`0 0 ${ZOOM_LABEL.width} ${ZOOM_LABEL.height}`}
    preserveAspectRatio="none"
    style={{ position: "absolute", inset: 0, pointerEvents: "none" }}
  >
    <path d={path} fill="rgba(16, 14, 12, 0.34)" fillRule="evenodd" />
  </svg>;
};

const Count: React.FC<{ from: number; to: number }> = ({ from, to }) => {
  const frame = useCurrentFrame();

  const value = interpolate(frame, [8, 34], [from, to], {
    extrapolateLeft: "clamp", extrapolateRight: "clamp", easing: Easing.bezier(0.2, 0.8, 0.2, 1),
  });

  return <>{Math.round(value)}</>;
};

const RangeBar: React.FC = () => {
  const frame = useCurrentFrame();
  const progress = eased(frame - 12, 12);

  return <div style={{ width: 800, marginTop: 40, color: STYLE.text }}>
    <div style={{ display: "flex", justifyContent: "space-between", fontSize: 46, fontWeight: 700 }}>
      <span>1.4 g/kg</span><span>2.0 g/kg</span>
    </div>
    <div style={{ position: "relative", height: 30, marginTop: 14, borderRadius: 16, background: "rgba(20,20,20,0.22)" }}>
      <div style={{ width: `${progress * 100}%`, height: "100%", borderRadius: 12, background: "#fff" }} />
      <div style={{
        position: "absolute", left: `${(1.6 - 1.4) / (2.0 - 1.4) * 100}%`, top: "50%", width: 42, height: 42,
        borderRadius: "50%", background: COLORS.protein, border: "4px solid white",
        transform: `translate(-50%, -50%) scale(${progress})`,
      }} />
    </div>
    <div style={{ textAlign: "center", fontSize: 34, fontWeight: 700, marginTop: 14, opacity: progress }}>1.6 g/kg example</div>
  </div>;
};

const MathHeadline: React.FC<{ beat: TipBeat }> = ({ beat }) => {
  const focus = beat.highlight;

  if (focus === "calories") return <div style={{ display: "flex", flexWrap: "wrap", justifyContent: "center", gap: 10 }}>
    <span>Estimate: 162 kcal</span>
    <span style={{ padding: "5px 12px", borderRadius: 14, background: COLORS.protein, color: "#fff" }}>Label: 160 kcal</span>
  </div>;

  const pieces = [
    { text: "10 × 4", color: COLORS.protein, kind: "protein" },
    { text: " + ", color: STYLE.text, kind: "" },
    { text: "8 × 4", color: COLORS.carbs, kind: "carbs" },
    { text: " + ", color: STYLE.text, kind: "" },
    { text: "10 × 9", color: COLORS.fat, kind: "fat" },
    { text: " = 162", color: STYLE.text, kind: "result" },
  ];

  return <div style={{ display: "flex", flexWrap: "wrap", justifyContent: "center", alignItems: "center", gap: 8 }}>
    {pieces.map(({ text, color, kind }) => {
      const selected = kind === focus;
      const macro = kind === "protein" || kind === "carbs" || kind === "fat";
      const pillColor = macro ? PILL_COLORS[kind] : color;

      return <span key={kind + text} style={{
        padding: macro || selected ? "5px 12px" : 0, borderRadius: 14,
        background: macro || selected ? pillColor : "transparent",
        color: macro ? "#fff" : color,
        boxShadow: selected ? "0 0 0 4px rgba(10, 10, 12, 0.18)" : "none",
      }}>{text}</span>;
    })}
  </div>;
};

const Beat: React.FC<{ beat: TipBeat; duration: number; sameImageBefore: boolean; sameImageAfter: boolean }> = ({ beat, duration, sameImageBefore, sameImageAfter }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const enter = spring({ frame, fps, config: { damping: 24, stiffness: 150, mass: 0.7 } });
  const fadeIn = eased(frame, TRANSITION_FRAMES);
  const fadeOut = 1 - eased(frame - duration + TRANSITION_FRAMES, TRANSITION_FRAMES);
  const transitionOpacity = Math.min(fadeIn, fadeOut);
  const travel = beat.image ? 18 : 250;
  const shiftY = (1 - fadeIn) * travel - (1 - fadeOut) * travel + (1 - enter) * 4;
  const baseHeadlineSize = beat.headline.length > 31 ? 64 : beat.headline.length > 22 ? 70 : 78;

  const headlineSize = beat.id === "range" || beat.id === "example" || beat.id === "caveat"
    ? Math.max(78, baseHeadlineSize)
    : baseHeadlineSize;

  const imageTop = beat.zoom ? ZOOM_LABEL.top : LABEL.top;
  const imageWidth = beat.zoom ? ZOOM_LABEL.width : LABEL.width;
  const imageHeight = beat.zoom ? ZOOM_LABEL.height : LABEL.height;
  const imageLeft = beat.zoom ? ZOOM_LABEL.left : (1080 - LABEL.width) / 2;
  const headline = <BeatHeadline beat={beat} />;
  const imageOpacity = sameImageBefore && sameImageAfter ? 1 : sameImageBefore ? fadeOut : sameImageAfter ? fadeIn : Math.min(fadeIn, fadeOut);
  const zoomProgress = beat.zoom && !sameImageBefore ? eased(frame, TRANSITION_FRAMES) : 1;

  return <AbsoluteFill style={{ color: STYLE.text, fontFamily, opacity: beat.image ? 1 : transitionOpacity }}>
    {beat.image
      ? <ImageBeat beat={beat} headline={headline} headlineSize={headlineSize} opacity={transitionOpacity} imageOpacity={imageOpacity} shiftY={shiftY} zoomProgress={zoomProgress} imageLeft={imageLeft} imageTop={imageTop} imageWidth={imageWidth} imageHeight={imageHeight} />
      : <TextBeat beat={beat} headline={headline} headlineSize={headlineSize} shiftY={shiftY} />}
  </AbsoluteFill>;
};

const BeatHeadline: React.FC<{ beat: TipBeat }> = ({ beat }) => {
  const isMath = beat.highlight === "protein" || beat.highlight === "carbs" || beat.highlight === "fat" || beat.highlight === "calories";

  if (isMath) return <MathHeadline beat={beat} />;

  if (beat.id !== "example") return <>{beat.headline}</>;

  return <>Example: <Count from={100} to={176} /> lb = <Count from={45} to={80} /> kg</>;
};

const TextBeat: React.FC<{ beat: TipBeat; headline: React.ReactNode; headlineSize: number; shiftY: number }> = ({ beat, headline, headlineSize, shiftY }) => (
  <div style={{
    position: "absolute", left: SAFE.left, top: SAFE.top, width: SAFE.right - SAFE.left,
    height: SAFE.bottom - SAFE.top, display: "flex", flexDirection: "column",
    alignItems: "center", justifyContent: "center", gap: beat.detail ? 28 : 0, textAlign: "center",
    transform: `translateY(${shiftY}px)`,
  }}>
    <Reveal at={0} rise={20} style={{ width: "100%", fontSize: headlineSize, fontWeight: 700, lineHeight: 1.05, letterSpacing: "-0.035em", textWrap: "balance" }}>{headline}</Reveal>
    {beat.detail && beat.id !== "example" && <div style={{ width: "100%", fontSize: 44, fontWeight: 500, lineHeight: 1.1, textWrap: "balance" }}>{beat.detail}</div>}
    {beat.id === "range" && <RangeBar />}
    {beat.id === "example" && <div style={{ fontSize: 72, fontWeight: 600, lineHeight: 1.1, textWrap: "balance" }}>
      80 × 1.6 = 128 g protein per day
    </div>}
  </div>
);

const ImageBeat: React.FC<{
  beat: TipBeat;
  headline: React.ReactNode;
  headlineSize: number;
  opacity: number;
  imageOpacity: number;
  shiftY: number;
  zoomProgress: number;
  imageLeft: number;
  imageTop: number;
  imageWidth: number;
  imageHeight: number;
}> = ({ beat, headline, headlineSize, opacity, imageOpacity, shiftY, zoomProgress, imageLeft, imageTop, imageWidth, imageHeight }) => (
  <>
    <div style={{
      position: "absolute", left: SAFE.left, top: 360, width: SAFE.right - SAFE.left,
      height: 138, display: "flex", alignItems: "center", justifyContent: "center",
      textAlign: "center", fontSize: headlineSize, fontWeight: 700, lineHeight: 1.05,
      letterSpacing: "-0.035em", textWrap: "balance", opacity,
      transform: `translateY(${shiftY}px)`,
    }}><Reveal at={0} rise={20}>{headline}</Reveal></div>
    <div style={{
      position: "absolute", left: imageLeft, top: imageTop, width: imageWidth, height: imageHeight,
      overflow: "hidden", background: "#fff", borderRadius: 28, opacity: imageOpacity,
      transform: `translateY(${(1 - zoomProgress) * 12}px) scale(${0.88 + zoomProgress * 0.12})`,
      transformOrigin: "center center",
      boxShadow: "0 14px 35px rgba(25, 22, 17, 0.15)",
    }}>
      <Img src={staticFile(`food/${beat.image}`)} style={{
        position: "absolute", width: imageWidth, height: imageWidth * SOURCE.height / SOURCE.width,
        maxWidth: "none", left: 0, top: beat.zoom ? -20 : 0, objectFit: "fill",
      }} />
      {beat.zoom && <LabelDimmer beat={beat} />}
      <Highlight beat={beat} opacity={opacity} />
    </div>
    {beat.detail && <div style={{
      position: "absolute", left: SAFE.left, top: 1400, width: SAFE.right - SAFE.left, height: 60,
      display: "flex", alignItems: "center", justifyContent: "center", textAlign: "center",
      fontSize: 44, fontWeight: 600, lineHeight: 1.05, textWrap: "balance", opacity,
    }}>{beat.detail}</div>}
  </>
);

export const tipVideoDuration = (video: (typeof TIP_VIDEOS)[number]) =>
  video.beats.reduce((total, beat) => total + frames(beat.duration), END_FRAMES) -
  Math.max(0, video.beats.length - 1) * TRANSITION_FRAMES;

export const TipVideoComposition: React.FC<TipVideoProps> = ({ video: videoId }) => {
  const video = TIP_VIDEOS.find(({ id }) => id === videoId);

  if (!video) throw new Error(`Unknown tip video: ${videoId}`);

  let start = 0;

  const beats = video.beats.map((beat, index) => {
    const duration = frames(beat.duration);
    const from = start;
    start += duration - TRANSITION_FRAMES;

    const previousImage = video.beats[index - 1]?.image;
    const nextImage = video.beats[index + 1]?.image;

    return {
      beat, duration, from,
      sameImageBefore: Boolean(beat.image && previousImage === beat.image),
      sameImageAfter: Boolean(beat.image && nextImage === beat.image),
    };
  });

  return <AbsoluteFill style={{ background: COLORS.carbs, color: STYLE.text, fontFamily, overflow: "hidden" }}>
    {beats.map(({ beat, duration, from, sameImageBefore, sameImageAfter }) => <Sequence key={beat.id} from={from} durationInFrames={duration}>
      <Beat beat={beat} duration={duration} sameImageBefore={sameImageBefore} sameImageAfter={sameImageAfter} />
    </Sequence>)}
    <Sequence from={start} durationInFrames={END_FRAMES + TRANSITION_FRAMES}>
      <EndBeat />
    </Sequence>
  </AbsoluteFill>;
};

const EndBeat: React.FC = () => {
  const frame = useCurrentFrame();

  const progress = eased(frame, TRANSITION_FRAMES);

  return <AbsoluteFill style={{ opacity: progress, transform: `translateY(${(1 - progress) * 12}px)` }}>
    <EndSlide box={{
      position: "absolute", left: SAFE.left, top: SAFE.top,
      width: SAFE.right - SAFE.left, height: SAFE.bottom - SAFE.top,
    }} />
  </AbsoluteFill>;
};
