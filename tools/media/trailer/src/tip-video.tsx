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

const END_FRAMES = 75;

const TRANSITION_FRAMES = 18;

const LABEL = { width: 610, height: 800, top: 510 };

const ZOOM_LABEL = { width: 796, height: 650, top: 590, left: 142 };

const SOURCE = { width: 924, height: 1392 };

const PILL_COLORS = { protein: COLORS.protein, carbs: "#9C4A00", fat: COLORS.fat } as const;
const PILL_TEXT_COLORS = { protein: STYLE.text, carbs: "#FFFFFF", fat: STYLE.text } as const;

const DIMMED_HIGHLIGHTS = {
  serving: { x: 420, y: 222, width: 246, height: 132 },
  package: { x: 675, y: 222, width: 240, height: 132 },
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
      boxSizing: "border-box", border: `${Math.max(7, 9 * scale)}px solid ${STYLE.text}`,
      borderRadius: 10, opacity: p * opacity, transform: `scale(${0.92 + 0.08 * p})`,
      outline: `${Math.max(3, 4 * scale)}px solid ${STYLE.text}`,
      boxShadow: `0 0 0 ${Math.max(6, 8 * scale)}px #fff, inset 0 0 0 ${Math.max(3, 4 * scale)}px ${color}`,
    }} />;
  };

  if (beat.highlight === "macros") return <>
    {box(18, 950, 890, 77, COLORS.protein, 0)}
    {box(18, 700, 890, 76, COLORS.carbs, 4)}
    {box(18, 390, 890, 74, COLORS.fat, 8)}
  </>;

  if (beat.highlight === "serving") return <>{box(420, 222, 246, 132, COLORS.protein)}<div style={{
    position: "absolute", left: 685 * scale, top: 265 * scale + imageOffsetY, color: COLORS.protein,
    fontSize: 60, fontWeight: 800, textShadow: "0 2px 0 white, 2px 0 0 white, -2px 0 0 white",
    opacity: eased(frame - 12, 10) * opacity,
  }}>←</div></>;

  if (beat.highlight === "package") return <>{box(675, 222, 240, 132, COLORS.protein)}<div style={{
    position: "absolute", left: 774 * scale, top: 337 * scale + imageOffsetY, width: 110 * scale,
    height: 7, borderRadius: 8, background: COLORS.protein, opacity: eased(frame - 12, 10) * opacity,
  }} /></>;

  if (beat.highlight === "calories") return box(420, 222, 246, 132, COLORS.protein);

  return null;
};

const LabelDimmer: React.FC<{ beat: TipBeat }> = ({ beat }) => {
  const scale = ZOOM_LABEL.width / SOURCE.width;
  const highlights = beat.highlight === "macros"
    ? [
        { x: 18, y: 950, width: 890, height: 77 },
        { x: 18, y: 700, width: 890, height: 76 },
        { x: 18, y: 390, width: 890, height: 74 },
      ]
    : beat.highlight === "serving" || beat.highlight === "package" || beat.highlight === "calories"
      ? [DIMMED_HIGHLIGHTS[beat.highlight]]
      : [];

  const holes = highlights.map(({ x, y, width, height }) => {
    const left = x * scale;
    const top = y * scale - 20;
    return `M${left} ${top}H${left + width * scale}V${top + height * scale}H${left}Z`;
  }).join(" ");
  const path = `M0 0H${ZOOM_LABEL.width}V${ZOOM_LABEL.height}H0Z ${holes}`;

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

const MathHeadline: React.FC<{ beat: TipBeat }> = ({ beat }) => {
  const focus = beat.highlight;

  if (focus === "calories") return <div style={{ display: "flex", flexWrap: "wrap", justifyContent: "center", gap: 10 }}>
    <span>Estimate: 162 kcal</span>
    <span style={{ padding: "5px 12px", borderRadius: 14, background: COLORS.protein, color: STYLE.text }}>Label: 160 kcal</span>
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
        color: macro ? PILL_TEXT_COLORS[kind as keyof typeof PILL_TEXT_COLORS] : color,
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
  const travel = 18;
  const shiftY = (1 - fadeIn) * travel - (1 - fadeOut) * travel + (1 - enter) * 4;
  const baseHeadlineSize = beat.headline.length > 31 ? 64 : beat.headline.length > 22 ? 70 : 78;

  const headlineSize = beat.id === "math" ? 68 : beat.id === "printed" ? 68 : baseHeadlineSize;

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
  const isMath = beat.highlight === "macros" || beat.highlight === "calories";

  if (isMath) return <MathHeadline beat={beat} />;

  return <>{beat.headline}</>;
};

const TextBeat: React.FC<{ beat: TipBeat; headline: React.ReactNode; headlineSize: number; shiftY: number }> = ({ beat, headline, headlineSize, shiftY }) => (
  <>
    <div style={{
      position: "absolute", left: SAFE.left, top: 410, width: SAFE.right - SAFE.left, height: 270,
      display: "flex", alignItems: "center", justifyContent: "center", textAlign: "center",
      fontSize: headlineSize, fontWeight: 700, lineHeight: 1.05, letterSpacing: "-0.035em",
      textWrap: "balance", transform: `translateY(${shiftY}px)`,
    }}><Reveal at={0} rise={16}>{headline}</Reveal></div>
    {beat.id === "range" && <RangeBeat />}
    {beat.id === "example" && <ExampleBeat />}
  </>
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
      position: "absolute", left: SAFE.left, top: 280, width: SAFE.right - SAFE.left,
      height: 230, display: "flex", alignItems: "center", justifyContent: "center",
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
      position: "absolute", left: SAFE.left, top: 1400, width: SAFE.right - SAFE.left, height: 100,
      display: "flex", alignItems: "center", justifyContent: "center", textAlign: "center",
      fontSize: 42, fontWeight: 600, lineHeight: 1.05, textWrap: "balance", opacity,
    }}>{beat.detail}</div>}
  </>
);

const RangeBeat: React.FC = () => {
  const frame = useCurrentFrame();
  const reveal = eased(frame, 14);

  return <div style={{ position: "absolute", left: 140, top: 760, width: 800, height: 390, textAlign: "center", color: STYLE.text }}>
    <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", height: 100, fontSize: 52, fontWeight: 800, fontVariantNumeric: "tabular-nums", opacity: reveal, transform: `translateY(${(1 - reveal) * 8}px)` }}>
      <span>1.4 g/kg/day</span><span>2.0 g/kg/day</span>
    </div>
    <div style={{ position: "relative", height: 34, margin: "16px 24px 0", borderRadius: 18, background: "rgba(10, 10, 12, 0.22)" }}>
      <div style={{ position: "absolute", inset: 0, borderRadius: 18, background: STYLE.text, transform: `scaleX(${reveal})`, transformOrigin: "left" }} />
      <div style={{ position: "absolute", left: "50%", top: "50%", width: 42, height: 42, border: `5px solid ${STYLE.text}`, borderRadius: "50%", background: "#007AFF", transform: `translate(-50%, -50%) scale(${reveal})` }} />
    </div>
    <div style={{ position: "absolute", top: 174, left: "50%", width: 4, height: 38, background: STYLE.text, transform: "translateX(-50%)" }} />
    <div style={{ marginTop: 56, fontSize: 39, fontWeight: 700, lineHeight: 1.2, opacity: reveal, transform: `translateY(${(1 - reveal) * 8}px)` }}>per kg of body weight, per day</div>
  </div>;
};

const ExampleBeat: React.FC = () => {
  const frame = useCurrentFrame();
  const lineOpacity = (delay: number) => eased(frame - delay, 12);
  const lineStyle = (delay: number): React.CSSProperties => ({
    position: "absolute", left: 0, width: "100%", height: 100, display: "flex",
    alignItems: "center", justifyContent: "center", fontSize: 56, fontWeight: 650,
    fontVariantNumeric: "tabular-nums", opacity: lineOpacity(delay),
    transform: `translateY(${(1 - lineOpacity(delay)) * 10}px)`,
  });

  return <div style={{ position: "absolute", left: 120, top: 740, width: 840, height: 460, color: STYLE.text }}>
    <div style={lineStyle(0)}>176 lb → 80 kg</div>
    <div style={{ ...lineStyle(16), top: 120 }}>80 kg × 1.6 g = 128 g</div>
    <div style={{
      ...lineStyle(32), top: 260, height: 120, fontSize: 66, fontWeight: 800,
      color: "#fff", background: "#0054AD", borderRadius: 30,
      boxShadow: "0 8px 0 rgba(10, 10, 12, 0.16)",
    }}>128 g protein a day</div>
  </div>;
};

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
