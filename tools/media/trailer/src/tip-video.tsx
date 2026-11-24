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

const CONTENT = { left: 120, right: 950 };

const END_FRAMES = 75;

const TRANSITION_FRAMES = 18;

const LABEL = { width: 700, height: 795, top: 525 };

const ZOOM_LABEL = { width: 700, height: 650, top: 470, left: 190 };

const SOURCE = { width: 924, height: 1392 };

const PILL_COLORS = { protein: COLORS.protein, carbs: "#9C4A00", fat: COLORS.fat } as const;
const PILL_TEXT_COLORS = { protein: STYLE.text, carbs: "#FFFFFF", fat: STYLE.text } as const;

const DIMMED_HIGHLIGHTS = {
  serving: { x: 420, y: 222, width: 246, height: 132 },
  package: { x: 675, y: 222, width: 240, height: 132 },
  calories: { x: 420, y: 222, width: 246, height: 132 },
} as const;

const MACRO_ROWS = [
  { x: 0, y: 950, width: 924, height: 80, color: COLORS.protein },
  { x: 0, y: 700, width: 924, height: 80, color: COLORS.carbs },
  { x: 0, y: 390, width: 924, height: 80, color: COLORS.fat },
] as const;

const frames = (seconds: number) => Math.round(seconds * 30);

// Math stages and macro rows share one step so the formula and its highlight stay in sync.
const MATH_STEP_FRAMES = frames(1.45);

const eased = (frame: number, duration: number) =>
  interpolate(frame, [0, duration], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing: Easing.bezier(0.2, 0.8, 0.2, 1) });

const Highlight: React.FC<{ beat: TipBeat; opacity: number }> = ({ beat, opacity }) => {
  const frame = useCurrentFrame();
  const scale = beat.zoom ? ZOOM_LABEL.width / SOURCE.width : LABEL.width / SOURCE.width;
  const imageOffsetY = beat.zoom ? -20 : 0;
  const macroStep = Math.floor(frame / MATH_STEP_FRAMES);

  const box = (x: number, y: number, width: number, height: number, color: string, delay = 12) => {
    const p = eased(frame - delay, 10);

    return <div style={{
      position: "absolute", left: x * scale, top: y * scale + imageOffsetY, width: width * scale, height: height * scale,
      boxSizing: "border-box", border: `${Math.max(6, 7 * scale)}px solid ${color}`,
      borderRadius: 10, opacity: p * opacity, transform: `scale(${0.92 + 0.08 * p})`,
      outline: `${Math.max(3, 4 * scale)}px solid ${color === COLORS.carbs || color === "#101010" ? "#fff" : "#101010"}`,
      boxShadow: color === COLORS.carbs ? `inset 0 0 0 ${Math.max(2, 3 * scale)}px #101010` : "none",
    }} />;
  };

  if (beat.highlight === "macros") {
    const row = MACRO_ROWS[macroStep];
    return row ? box(row.x, row.y, row.width, row.height, row.color, 0) : null;
  }

  if (beat.highlight === "serving") return box(420, 222, 246, 132, COLORS.protein);

  if (beat.highlight === "package") return <>{box(675, 222, 240, 132, COLORS.protein)}<div style={{
    position: "absolute", left: 774 * scale, top: 337 * scale + imageOffsetY, width: 110 * scale,
    height: 7, borderRadius: 8, background: COLORS.protein, opacity: eased(frame - 12, 10) * opacity,
  }} /></>;

  if (beat.highlight === "calories") return box(420, 222, 246, 132, "#101010");

  return null;
};

const LabelDimmer: React.FC<{ beat: TipBeat }> = ({ beat }) => {
  const frame = useCurrentFrame();
  const width = beat.zoom ? ZOOM_LABEL.width : LABEL.width;
  const height = beat.zoom ? ZOOM_LABEL.height : LABEL.height;
  const scale = width / SOURCE.width;
  const imageOffsetY = beat.zoom ? -20 : 0;
  const macroStep = Math.floor(frame / MATH_STEP_FRAMES);
  const highlights = beat.highlight === "macros"
    ? MACRO_ROWS[macroStep] ? [MACRO_ROWS[macroStep]] : []
    : beat.highlight === "serving" || beat.highlight === "package" || beat.highlight === "calories"
      ? [DIMMED_HIGHLIGHTS[beat.highlight]]
      : [];

  const holes = highlights.map(({ x, y, width, height }) => {
    const left = x * scale;
    const top = y * scale + imageOffsetY;
    return `M${left} ${top}H${left + width * scale}V${top + height * scale}H${left}Z`;
  }).join(" ");
  const path = `M0 0H${width}V${height}H0Z ${holes}`;

  return <svg
    aria-hidden="true"
    width="100%"
    height="100%"
    viewBox={`0 0 ${width} ${height}`}
    preserveAspectRatio="none"
    style={{ position: "absolute", inset: 0, pointerEvents: "none" }}
  >
    <path d={path} fill="rgba(0, 0, 0, 0.54)" fillRule="evenodd" />
  </svg>;
};

const MathHeadline: React.FC<{ beat: TipBeat }> = ({ beat }) => {
  const frame = useCurrentFrame();
  const focus = beat.highlight;

  if (focus === "calories") return <div style={{
    display: "flex", flexDirection: "column", alignItems: "center", gap: 0,
    width: "100%", fontSize: 116, lineHeight: 1.05, whiteSpace: "nowrap",
    transform: "scaleX(0.82)",
  }}>
    <span>Estimate: 162 kcal</span>
    <span style={{ padding: "5px 12px", borderRadius: 14, background: "#101010", color: "#fff" }}>Label: 160 kcal</span>
  </div>;

  const step = Math.min(3, Math.floor(frame / MATH_STEP_FRAMES));
  const pieces = [
    { text: "10 × 4", color: COLORS.protein, kind: "protein", stage: 0 },
    { text: " + ", color: STYLE.text, kind: "", stage: 1 },
    { text: "8 × 4", color: COLORS.carbs, kind: "carbs", stage: 1 },
    { text: " + ", color: STYLE.text, kind: "", stage: 2 },
    { text: "10 × 9", color: COLORS.fat, kind: "fat", stage: 2 },
    { text: " = 162", color: STYLE.text, kind: "result", stage: 3 },
  ];

  return <div style={{ display: "flex", flexWrap: "wrap", justifyContent: "center", alignItems: "center", gap: 8 }}>
    {pieces.map(({ text, color, kind, stage }) => {
      const selected = kind === focus;
      const macro = kind === "protein" || kind === "carbs" || kind === "fat";
      const pillColor = macro ? PILL_COLORS[kind] : color;

      return <span key={kind + text} style={{
        padding: macro || selected ? "5px 12px" : 0, borderRadius: 14,
        background: macro || selected ? pillColor : "transparent",
        color: macro ? PILL_TEXT_COLORS[kind as keyof typeof PILL_TEXT_COLORS] : color,
        opacity: stage === undefined || stage <= step ? 1 : 0,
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
  const baseHeadlineSize = beat.headline.length > 31 ? 88 : beat.headline.length > 22 ? 92 : 100;

  const headlineSize = beat.id === "math" ? 88 : beat.id === "printed" ? 88 : baseHeadlineSize;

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
      position: "absolute", left: CONTENT.left, top: beat.id === "range" || beat.id === "example" ? 270 : 675, width: CONTENT.right - CONTENT.left, height: 270,
      display: "flex", alignItems: "center", justifyContent: "center", textAlign: "center",
      fontSize: Math.max(124, headlineSize), fontWeight: 700, lineHeight: 1.05, letterSpacing: "-0.035em",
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
      position: "absolute", left: CONTENT.left, top: beat.zoom ? 130 : 120, width: CONTENT.right - CONTENT.left,
      height: beat.zoom ? 260 : 390, display: "flex", alignItems: "center", justifyContent: "center",
      textAlign: "center", fontSize: Math.max(124, headlineSize), fontWeight: 700, lineHeight: 1.05,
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
      {beat.highlight && <LabelDimmer beat={beat} />}
      <Highlight beat={beat} opacity={opacity} />
    </div>
    {beat.detail && <div style={{
      position: "absolute", left: CONTENT.left, top: beat.zoom ? 1140 : 1325, width: CONTENT.right - CONTENT.left, height: 160,
      display: "flex", alignItems: "center", justifyContent: "center", textAlign: "center",
      fontSize: 76, fontWeight: 600, lineHeight: 1.05, textWrap: "balance", opacity,
    }}>{beat.detail}</div>}
  </>
);

const RangeBeat: React.FC = () => {
  const frame = useCurrentFrame();
  const reveal = eased(frame, 14);

  return <div style={{ position: "absolute", left: 120, top: 730, width: 840, height: 390, textAlign: "center", color: STYLE.text }}>
    <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", height: 92, fontSize: 88, fontWeight: 800, fontVariantNumeric: "tabular-nums", opacity: reveal, transform: `translateY(${(1 - reveal) * 8}px)` }}>
      <span>1.4</span><span>2.0</span>
    </div>
    <div style={{ position: "relative", height: 34, margin: "16px 24px 0", borderRadius: 18, background: "rgba(10, 10, 12, 0.22)" }}>
      <div style={{ position: "absolute", inset: 0, borderRadius: 18, background: STYLE.text, transform: `scaleX(${reveal})`, transformOrigin: "left" }} />
      <div style={{ position: "absolute", left: "33.333%", top: "50%", width: 8, height: 48, background: "#0054AD", transform: `translate(-50%, -50%) scaleY(${reveal})` }} />
      <div style={{ position: "absolute", left: "33.333%", top: 42, fontSize: 66, fontWeight: 800, color: "#0054AD", whiteSpace: "nowrap", transform: "translateX(-50%)", opacity: reveal }}>1.6 (example)</div>
    </div>
    <div style={{ marginTop: 86, fontSize: 76, fontWeight: 700, lineHeight: 1.2, opacity: reveal, transform: `translateY(${(1 - reveal) * 8}px)` }}>g per kg per day</div>
  </div>;
};

const ExampleBeat: React.FC = () => {
  const frame = useCurrentFrame();
  const lineOpacity = (delay: number) => eased(frame - delay, 12);
  const lineStyle = (delay: number): React.CSSProperties => ({
    position: "absolute", left: 0, width: "100%", height: 100, display: "flex",
    alignItems: "center", justifyContent: "center", fontSize: 60, fontWeight: 650,
    fontVariantNumeric: "tabular-nums", opacity: lineOpacity(delay),
    transform: `translateY(${(1 - lineOpacity(delay)) * 10}px)`,
  });

  return <div style={{ position: "absolute", left: 120, top: 700, width: 840, height: 460, color: STYLE.text }}>
    <div style={{ ...lineStyle(0), fontSize: 76 }}>176 lb → 80 kg</div>
    <div style={{ ...lineStyle(16), top: 120, fontSize: 76 }}>80 kg × <span style={{ color: "#0054AD" }}>1.6</span> g = 128 g</div>
    <div style={{
      ...lineStyle(32), top: 260, height: 120, fontSize: 76, fontWeight: 800,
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
