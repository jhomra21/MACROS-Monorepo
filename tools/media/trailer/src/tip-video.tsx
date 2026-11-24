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
const transitionFramesFor = (_video: string) => TRANSITION_FRAMES;

const LABEL = { width: 700, height: 795, top: 525 };

const ZOOM_LABEL = { width: 700, height: 650, top: 470, left: 190 };

const SOURCE = { width: 924, height: 1392 };

const DIMMED_HIGHLIGHTS = {
  serving: { x: 420, y: 222, width: 246, height: 132 },
  package: { x: 675, y: 222, width: 240, height: 132 },
} as const;

const frames = (seconds: number) => Math.round(seconds * 30);

const eased = (frame: number, duration: number) =>
  interpolate(frame, [0, duration], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing: Easing.bezier(0.2, 0.8, 0.2, 1) });

const VisualEntrance: React.FC<{ children: React.ReactNode; duration: number; transitionFrames: number }> = ({ children, duration, transitionFrames }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const progress = spring({ frame: frame - 5, fps, config: { damping: 20, stiffness: 140, mass: 0.7 } });
  const exit = eased(frame - duration + transitionFrames, transitionFrames);
  return <AbsoluteFill style={{
    opacity: Math.min(progress, 1 - exit),
    transform: `translateY(${(1 - progress) * 18 - exit * 18}px) scale(${(0.96 + progress * 0.04) * (1 - exit * 0.04)})`,
  }}>{children}</AbsoluteFill>;
};

const Highlight: React.FC<{ beat: TipBeat; opacity: number }> = ({ beat, opacity }) => {
  const frame = useCurrentFrame();
  const scale = beat.zoom ? ZOOM_LABEL.width / SOURCE.width : LABEL.width / SOURCE.width;
  const imageOffsetY = beat.zoom ? -20 : 0;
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

  if (beat.highlight === "serving") return box(420, 222, 246, 132, COLORS.protein);

  if (beat.highlight === "package") return <>{box(675, 222, 240, 132, COLORS.protein)}<div style={{
    position: "absolute", left: 774 * scale, top: 337 * scale + imageOffsetY, width: 110 * scale,
    height: 7, borderRadius: 8, background: COLORS.protein, opacity: eased(frame - 12, 10) * opacity,
  }} /></>;

  return null;
};

const LabelDimmer: React.FC<{ beat: TipBeat }> = ({ beat }) => {
  const frame = useCurrentFrame();
  const width = beat.zoom ? ZOOM_LABEL.width : LABEL.width;
  const height = beat.zoom ? ZOOM_LABEL.height : LABEL.height;
  const scale = width / SOURCE.width;
  const imageOffsetY = beat.zoom ? -20 : 0;
  const highlights = beat.highlight ? [DIMMED_HIGHLIGHTS[beat.highlight]] : [];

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

const hasVisual = (beat: TipBeat | undefined) => Boolean(beat && (beat.image || ["makeup", "rounding", "depends", "training", "scan", "target"].includes(beat.id)));

const Beat: React.FC<{ beat: TipBeat; duration: number; transitionFrames: number; legacyLayout: boolean; sameImageBefore: boolean; sameImageAfter: boolean; visualBefore: boolean; visualAfter: boolean }> = ({ beat, duration, transitionFrames, legacyLayout, sameImageBefore, sameImageAfter, visualBefore, visualAfter }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const enter = spring({ frame, fps, config: { damping: 24, stiffness: 150, mass: 0.7 } });
  const fadeIn = eased(frame, transitionFrames);
  const fadeOut = 1 - eased(frame - duration + transitionFrames, transitionFrames);
  const transitionOpacity = Math.min(fadeIn, fadeOut);
  const travel = 18;
  const shiftY = (1 - fadeIn) * travel - (1 - fadeOut) * travel + (1 - enter) * 4;
  const baseHeadlineSize = beat.headline.length > 31 ? 88 : beat.headline.length > 22 ? 92 : 100;

  const headlineSize = baseHeadlineSize;

  const imageTop = beat.zoom ? ZOOM_LABEL.top : LABEL.top;
  const imageWidth = beat.zoom ? ZOOM_LABEL.width : LABEL.width;
  const imageHeight = beat.zoom ? ZOOM_LABEL.height : LABEL.height;
  const imageLeft = beat.zoom ? ZOOM_LABEL.left : (1080 - LABEL.width) / 2;
  const headline = <BeatHeadline beat={beat} />;
  const imageOpacity = sameImageBefore && sameImageAfter ? 1 : sameImageBefore ? fadeOut : sameImageAfter ? fadeIn : Math.min(fadeIn, fadeOut);
  const zoomProgress = beat.zoom && !sameImageBefore ? eased(frame, TRANSITION_FRAMES) : 1;
  const visualTop = legacyLayout ? (beat.image ? 130 : 220) : 220;
  const textTop = legacyLayout ? 675 : 810;
  const currentTop = hasVisual(beat) ? visualTop : textTop;
  const previousTop = visualBefore ? visualTop : textTop;
  const nextTop = visualAfter ? visualTop : textTop;
  const enterLayout = previousTop + (currentTop - previousTop) * spring({ frame: frame - 2, fps, config: { damping: 24, stiffness: 145, mass: 0.75 } });
  const exitProgress = spring({ frame: frame - duration + transitionFrames, fps, config: { damping: 24, stiffness: 145, mass: 0.75 } });
  const exitLayout = currentTop + (nextTop - currentTop) * exitProgress;
  const headlineTop = frame < transitionFrames ? enterLayout : frame >= duration - transitionFrames ? exitLayout : currentTop;

  return <AbsoluteFill style={{ color: STYLE.text, fontFamily, opacity: beat.image ? 1 : transitionOpacity }}>
    {beat.image
      ? <ImageBeat beat={beat} headline={headline} headlineSize={headlineSize} opacity={transitionOpacity} imageOpacity={imageOpacity} fadeIn={sameImageBefore ? 1 : fadeIn} fadeOut={sameImageAfter ? 1 : fadeOut} shiftY={shiftY} zoomProgress={zoomProgress} imageLeft={imageLeft} imageTop={imageTop} imageWidth={imageWidth} imageHeight={imageHeight} headlineTop={headlineTop} />
      : <TextBeat beat={beat} headline={headline} headlineSize={headlineSize} shiftY={shiftY} legacyLayout={legacyLayout} headlineTop={headlineTop} duration={duration} transitionFrames={transitionFrames} />}
  </AbsoluteFill>;
};

const BeatHeadline: React.FC<{ beat: TipBeat }> = ({ beat }) => {
  return <>{beat.headline}</>;
};

const TextBeat: React.FC<{ beat: TipBeat; headline: React.ReactNode; headlineSize: number; shiftY: number; legacyLayout: boolean; headlineTop: number; duration: number; transitionFrames: number }> = ({ beat, headline, headlineSize, shiftY, legacyLayout, headlineTop, duration, transitionFrames }) => (
  <>
    <div style={{
      position: "absolute", left: CONTENT.left, top: headlineTop,
      width: CONTENT.right - CONTENT.left, height: legacyLayout ? 270 : 300,
      display: "flex", alignItems: "center", justifyContent: "center", textAlign: "center",
      fontSize: legacyLayout ? Math.max(124, headlineSize) : Math.max(96, headlineSize), fontWeight: 700, lineHeight: 1.05, letterSpacing: "-0.035em",
      textWrap: "balance", transform: `translateY(${shiftY}px)`,
    }}><Reveal at={0} rise={16}>{headline}</Reveal></div>
    {beat.id === "makeup" && <VisualEntrance duration={duration} transitionFrames={transitionFrames}><MacroVisual /></VisualEntrance>}
    {beat.id === "rounding" && <VisualEntrance duration={duration} transitionFrames={transitionFrames}><RoundingVisual /></VisualEntrance>}
    {beat.id === "depends" && <VisualEntrance duration={duration} transitionFrames={transitionFrames}><ActivityVisual /></VisualEntrance>}
    {beat.id === "training" && <VisualEntrance duration={duration} transitionFrames={transitionFrames}><TrainingVisual /></VisualEntrance>}
    {(beat.id === "scan" || beat.id === "target") && <VisualEntrance duration={duration} transitionFrames={transitionFrames}><AppMoment kind={beat.id === "scan" ? "scan" : "targets"} /></VisualEntrance>}
  </>
);

const ImageBeat: React.FC<{
  beat: TipBeat;
  headline: React.ReactNode;
  headlineSize: number;
  opacity: number;
  imageOpacity: number;
  fadeIn: number;
  fadeOut: number;
  shiftY: number;
  zoomProgress: number;
  imageLeft: number;
  imageTop: number;
  imageWidth: number;
  imageHeight: number;
  headlineTop: number;
}> = ({ beat, headline, headlineSize, opacity, imageOpacity, fadeIn, fadeOut, shiftY, zoomProgress, imageLeft, imageTop, imageWidth, imageHeight, headlineTop }) => (
  <>
    <div style={{
      position: "absolute", left: CONTENT.left, top: headlineTop, width: CONTENT.right - CONTENT.left,
      height: beat.zoom ? 260 : 390, display: "flex", alignItems: "center", justifyContent: "center",
      textAlign: "center", fontSize: Math.max(124, headlineSize), fontWeight: 700, lineHeight: 1.05,
      letterSpacing: "-0.035em", textWrap: "balance", opacity,
      transform: `translateY(${shiftY}px)`,
    }}><Reveal at={0} rise={20}>{headline}</Reveal></div>
    <div style={{
      position: "absolute", left: imageLeft, top: imageTop, width: imageWidth, height: imageHeight,
      overflow: "hidden", background: "#fff", borderRadius: 28, opacity: imageOpacity,
      transform: `translateY(${(1 - zoomProgress) * 12 + (1 - fadeIn) * 18 - (1 - fadeOut) * 18}px) scale(${(0.96 + fadeIn * 0.04) * (1 - (1 - fadeOut) * 0.04) * (0.88 + zoomProgress * 0.12)})`,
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

const MacroVisual: React.FC = () => {
  const frame = useCurrentFrame();
  const appear = (delay: number) => spring({ frame: frame - delay, fps: 30, config: { damping: 18, stiffness: 105, mass: 0.8 } });
  return <div style={{ position: "absolute", left: 130, top: 690, width: 820, height: 570, display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "space-between" }}>
    <div style={{ width: "100%", display: "flex", justifyContent: "center", gap: 18 }}>
      {[["Protein", COLORS.protein], ["Carbs", COLORS.carbs], ["Fat", COLORS.fat]].map(([name, color], index) => {
        const progress = appear(index * 7);
        const pillColor = name === "Carbs" ? "#9C4A00" : color;
        const textColor = name === "Carbs" ? "#FFFFFF" : STYLE.text;
        return <div key={name} style={{ padding: "22px 30px", borderRadius: 30, background: pillColor, color: textColor, fontSize: 48, fontWeight: 700, opacity: progress, transform: `translateY(${(1 - progress) * 24}px) scale(${0.94 + progress * 0.06})` }}>{name}</div>;
      })}
    </div>
    <div style={{ position: "relative", width: 320, height: 320, borderRadius: "50%", background: `conic-gradient(${COLORS.protein} 0deg 145deg, ${COLORS.carbs} 145deg 260deg, ${COLORS.fat} 260deg 350deg, rgba(10,10,12,.16) 350deg 360deg)`, transform: `scale(${0.82 + appear(8) * 0.18})` }}>
      <div style={{ position: "absolute", inset: 34, borderRadius: "50%", background: "#FFB638" }} />
      <div style={{ position: "absolute", inset: 0, display: "flex", alignItems: "center", justifyContent: "center", fontSize: 45, fontWeight: 800 }}>Calories</div>
    </div>
  </div>;
};

const RoundingVisual: React.FC = () => {
  const frame = useCurrentFrame();
  const pulse = 1 + Math.sin(frame * 0.14) * 0.025;
  const highlightOpacity = 0.72 + (Math.sin(frame * 0.18) + 1) * 0.14;
  const reveal = spring({ frame, fps: 30, config: { damping: 19, stiffness: 100 } });
  return <div style={{ position: "absolute", left: 250, top: 710, width: 580, height: 390, display: "flex", alignItems: "center", justifyContent: "center" }}>
    <div style={{ position: "relative", width: 330, height: 330, borderRadius: "50%", background: `conic-gradient(from -280deg, ${COLORS.protein} 0deg 280deg, rgba(239,79,135,${highlightOpacity}) 280deg 283deg, rgba(10,10,12,.14) 283deg 360deg)`, transform: `scale(${pulse * (0.92 + reveal * 0.08)})` }}>
      <div style={{ position: "absolute", inset: 26, borderRadius: "50%", background: "#FFB638" }} />
      <div style={{ position: "absolute", top: 8, left: "50%", width: 7, height: 28, borderRadius: 5, background: STYLE.text, transform: "translateX(-50%)" }} />
      <div style={{ position: "absolute", top: 108, left: "50%", transform: "translateX(-50%)", fontSize: 66, fontWeight: 800 }}>160</div>
      <div style={{ position: "absolute", top: 186, left: 0, right: 0, textAlign: "center", fontSize: 30, fontWeight: 700 }}>label calories</div>
    </div>
  </div>;
};

const Figure: React.FC<{ active: boolean }> = ({ active }) =>
  <svg width="180" height="230" viewBox="0 0 180 230" aria-hidden="true" style={{ overflow: "visible" }}>
    <circle cx="90" cy="30" r="20" fill={COLORS.protein} />
    <path d="M90 56 L90 130 M90 130 L62 202 M90 130 L120 202" fill="none" stroke={active ? "#0054AD" : "#3675BD"} strokeWidth="16" strokeLinecap="round" />
    <path d={active ? "M90 78 L54 54 L54 34 M90 78 L126 54 L126 34" : "M90 76 L52 106 M90 76 L128 105"}
      fill="none" stroke={active ? "#0054AD" : "#3675BD"} strokeWidth="16" strokeLinecap="round" strokeLinejoin="round" />
    {active && <path d="M38 32 H142 M54 23 V41 M126 23 V41" fill="none" stroke={COLORS.fat} strokeWidth="8" strokeLinecap="round" />}
  </svg>;

const ActivityVisual: React.FC = () => {
  const frame = useCurrentFrame();
  const slide = spring({ frame, fps: 30, config: { damping: 20, stiffness: 85, mass: 1 } });
  const ringEnd = slide * 300;
  return <div style={{ position: "absolute", left: 120, top: 650, width: 840, height: 610, color: STYLE.text }}>
    <div style={{ display: "flex", justifyContent: "space-around", alignItems: "end", height: 250 }}>
      {[false, true].map((active, index) => {
        const progress = spring({ frame: frame - index * 5, fps: 30, config: { damping: 19, stiffness: 120 } });
        return <div key={String(active)} style={{ opacity: progress, transform: `translateY(${(1 - progress) * 22}px) scale(${0.92 + progress * 0.08})` }}><Figure active={active} /></div>;
      })}
    </div>
    <div style={{ position: "relative", margin: "28px 50px", height: 34, borderRadius: 20, background: "linear-gradient(90deg, #9CCBFF, #0054AD)", opacity: spring({ frame: frame - 7, fps: 30, config: { damping: 19, stiffness: 120 } }) }}>
      <div style={{ position: "absolute", left: `${20 + slide * 60}%`, top: "50%", width: 44, height: 58, border: `8px solid ${STYLE.text}`, borderRadius: "50%", background: "#fff", transform: "translate(-50%,-50%)" }} />
    </div>
    <div style={{ position: "relative", margin: "auto", width: 205, height: 205, borderRadius: "50%", background: `conic-gradient(${COLORS.protein} 0deg ${ringEnd}deg, rgba(10,10,12,.16) ${ringEnd}deg 360deg)`, opacity: spring({ frame: frame - 11, fps: 30, config: { damping: 19, stiffness: 120 } }), transform: `scale(${0.9 + slide * 0.1})` }}>
      <div style={{ position: "absolute", inset: 25, borderRadius: "50%", background: "#FFB638" }} />
      <div style={{ position: "absolute", inset: 0, display: "grid", placeItems: "center", fontSize: 33, fontWeight: 800 }}>Protein</div>
    </div>
  </div>;
};

const TrainingVisual: React.FC = () => {
  const frame = useCurrentFrame();
  const grow = spring({ frame, fps: 30, config: { damping: 17, stiffness: 115 } });
  const ringEnd = grow * 310;
  return <div style={{ position: "absolute", left: 260, top: 710, width: 560, height: 430, display: "flex", alignItems: "center", justifyContent: "center" }}>
    <div style={{ width: 300, height: 300, borderRadius: "50%", background: `conic-gradient(${COLORS.protein} 0deg ${ringEnd}deg, rgba(10,10,12,.16) ${ringEnd}deg 360deg)`, transform: `scale(${0.75 + grow * 0.25})` }}>
      <div style={{ margin: 28, width: 244, height: 244, borderRadius: "50%", background: "#FFB638", display: "grid", placeItems: "center", fontSize: 42, fontWeight: 800 }}>Protein</div>
    </div>
  </div>;
};

const AppMoment: React.FC<{ kind: "scan" | "targets" }> = ({ kind }) => {
  const frame = useCurrentFrame();
  const scale = 0.23;
  const width = 1470 * scale;
  const height = 3000 * scale;
  return <div style={{
    position: "absolute", left: (1080 - width) / 2, top: 570, width, height,
    borderRadius: 76, background: "linear-gradient(135deg, #39393D, #080809 14%, #161619 86%, #444448)",
    padding: 12, boxSizing: "border-box", boxShadow: "0 22px 52px rgba(25,22,17,.25)",
  }}>
    <div style={{ position: "absolute", inset: 23, borderRadius: 60, overflow: "hidden", background: "#000" }}>
      {kind === "targets" ? <>
        <Img src={staticFile("screens/app-home.png")} style={{ width: "100%", height: "100%", objectFit: "cover" }} />
        <div style={{ position: "absolute", left: 0, right: 0, top: "52%", bottom: 0, background: "#F2F2F7" }} />
      </> : <div style={{
          position: "absolute", inset: 0, background: "#F5F5F8", color: STYLE.text, fontFamily, fontWeight: 700,
        }}>
        <div style={{ position: "absolute", top: 42, left: 30, fontSize: 21 }}>Nutrition Facts</div>
        <div style={{ position: "absolute", left: 26, right: 26, top: 125, padding: 20, background: "#fff", borderRadius: 18 }}>
          <div style={{ fontSize: 18 }}>Nutrition Facts</div>
          <div style={{ height: 7, marginTop: 16, background: STYLE.text }} />
          {["Calories", "Protein", "Carbohydrates", "Fat"].map((label, index) => <div key={label} style={{
            display: "flex", alignItems: "center", height: 48, borderBottom: "2px solid #D7D9DE", fontSize: 14,
          }}><span>{label}</span><span style={{ marginLeft: "auto", width: `${34 + index * 7}px`, height: 8, borderRadius: 6, background: [STYLE.text, COLORS.protein, COLORS.carbs, COLORS.fat][index] }} /></div>)}
        </div>
        <div style={{
          position: "absolute", left: 28, right: 28, top: `${22 + (frame % 90) / 90 * 56}%`,
          height: 6, borderRadius: 8, background: COLORS.protein, boxShadow: `0 0 18px ${COLORS.protein}`,
        }} />
      </div>}
    </div>
    <div style={{ position: "absolute", top: 8, left: "50%", width: 100, height: 22, borderRadius: 16, background: "#060607", transform: "translateX(-50%)" }} />
  </div>;
};

export const tipVideoDuration = (video: (typeof TIP_VIDEOS)[number]) =>
  video.beats.reduce((total, beat) => total + frames(beat.duration), END_FRAMES) -
  Math.max(0, video.beats.length - 1) * transitionFramesFor(video.id);

export const TipVideoComposition: React.FC<TipVideoProps> = ({ video: videoId }) => {
  const video = TIP_VIDEOS.find(({ id }) => id === videoId);

  if (!video) throw new Error(`Unknown tip video: ${videoId}`);

  const transitionFrames = transitionFramesFor(videoId);
  let start = 0;

  const beats = video.beats.map((beat, index) => {
    const duration = frames(beat.duration);
    const from = start;
    start += duration - transitionFrames;

    const previousImage = video.beats[index - 1]?.image;
    const nextImage = video.beats[index + 1]?.image;

    const previousBeat = video.beats[index - 1];
    const nextBeat = video.beats[index + 1];

    return {
      beat, duration, from,
      sameImageBefore: Boolean(beat.image && previousImage === beat.image),
      sameImageAfter: Boolean(beat.image && nextImage === beat.image),
      visualBefore: hasVisual(previousBeat),
      visualAfter: hasVisual(nextBeat),
    };
  });

  return <AbsoluteFill style={{ background: COLORS.carbs, color: STYLE.text, fontFamily, overflow: "hidden" }}>
    {beats.map(({ beat, duration, from, sameImageBefore, sameImageAfter, visualBefore, visualAfter }) => <Sequence key={beat.id} from={from} durationInFrames={duration}>
      <Beat beat={beat} duration={duration} transitionFrames={transitionFrames} legacyLayout={videoId === "wrong-column"} sameImageBefore={sameImageBefore} sameImageAfter={sameImageAfter} visualBefore={visualBefore} visualAfter={visualAfter} />
    </Sequence>)}
    <Sequence from={start} durationInFrames={END_FRAMES + transitionFrames}>
      <EndBeat />
    </Sequence>
  </AbsoluteFill>;
};

const EndBeat: React.FC = () => {
  const frame = useCurrentFrame();

  const progress = eased(frame, TRANSITION_FRAMES);

  return <AbsoluteFill style={{ opacity: progress, transform: `translateY(${(1 - progress) * 18}px)` }}>
    <EndSlide box={{
      position: "absolute", left: SAFE.left, top: SAFE.top,
      width: SAFE.right - SAFE.left, height: SAFE.bottom - SAFE.top,
    }} />
  </AbsoluteFill>;
};
