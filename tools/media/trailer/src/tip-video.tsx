import React from "react";
import { AbsoluteFill, Easing, Img, Sequence, interpolate, staticFile, useCurrentFrame } from "remotion";
import { EndSlide } from "./slide";
import { fontFamily } from "./font";
import { COLORS } from "./shots";
import { STYLE } from "./styles";
import { BezelClip, BezelFrame } from "./bezel-clip";
import { GoalHome } from "./goal-home";
import { END_SECONDS, TIP_VIDEOS, type Rect, type TipBeat, type TipVideo } from "./tip-videos";

export type TipVideoProps = { video: string };

const FPS = 30;

const CONTENT = { left: 100, width: 840 };

const END_BOX = { position: "absolute", left: 120, top: 330, width: 820, height: 1150 } as const;

const INK = STYLE.text;

const BLUE = COLORS.protein;

const frames = (seconds: number) => Math.round(seconds * FPS);

const ease = Easing.bezier(0.2, 0.8, 0.2, 1);

/** 0 to 1 over `seconds` from `at` seconds, already 1 before it when `at` is negative. */
const grow = (frame: number, at: number, seconds = 0.35) =>
  interpolate(frame, [at * FPS, (at + seconds) * FPS], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing: ease });

const endSeconds = (video: TipVideo) => (video.endCard === false ? 0 : END_SECONDS);

export const tipVideoDuration = (video: TipVideo) => video.beats.reduce((total, beat) => total + frames(beat.duration), 0) + frames(endSeconds(video));

/** Phone height and top for the app beats: the screen fills the lower 1000 px, clear of the headline and of TikTok's caption zone. */
const PHONE = { top: 480, height: 1000 };

/**
 * The hook is fully drawn on frame 0. Later beats cut in: the old text is gone on the frame the new one arrives and the new one only
 * rises 14 px, so two lines never share the screen.
 */
const Headline: React.FC<{ text: string; first: boolean; cta?: TipBeat["cta"] }> = ({ text: headline, first, cta }) => {
  const frame = useCurrentFrame();
  const swapped = cta !== undefined && frame >= cta.at * FPS;
  const text = swapped ? cta.text : headline;
  const rise = first && !swapped ? 0 : (1 - grow(frame, swapped ? cta.at : 0, 0.2)) * 14;
  const size = text.length > 44 ? 80 : text.length > 24 ? 92 : 104;

  return <div style={{
    position: "absolute", left: CONTENT.left, top: 190, width: CONTENT.width, height: 340, display: "flex", alignItems: "center", justifyContent: "center",
    textAlign: "center", fontSize: size, fontWeight: 700, lineHeight: 1.04, letterSpacing: "-0.035em", textWrap: "balance", color: INK, transform: `translateY(${rise}px)`,
  }}>{text}</div>;
};

const Label: React.FC<{ visual: Extract<TipBeat["visual"], { kind: "label" }>; top: number; first: boolean }> = ({ visual, top, first }) => {
  const frame = useCurrentFrame();
  const scale = visual.width / visual.crop.w;
  const height = visual.crop.h * scale;
  const px = (r: Rect) => ({ left: (r.x - visual.crop.x) * scale, top: (r.y - visual.crop.y) * scale, width: r.w * scale, height: r.h * scale });
  // The dimmer stays on across beats so the label never flashes bright at a cut; only the outline settles in.
  const p = grow(frame, 0, 0.2);

  const holes = visual.highlights.map((r) => { const b = px(r);

 return `M${b.left} ${b.top}h${b.width}v${b.height}h${-b.width}Z`; }).join(" ");

  return <div style={{ position: "absolute", left: (1080 - visual.width) / 2, top, width: visual.width, height, overflow: "hidden", background: "#fff", borderRadius: 24, boxShadow: "0 14px 35px rgba(25,22,17,0.18)" }}>
    <Img src={staticFile(`food/${visual.image}`)} style={{ position: "absolute", maxWidth: "none", width: visual.viewWidth * scale, height: visual.viewWidth * scale * visual.aspect, left: -visual.crop.x * scale, top: -visual.crop.y * scale }} />
    <svg width={visual.width} height={height} style={{ position: "absolute", inset: 0 }}>
      <path d={`M0 0H${visual.width}V${height}H0Z ${holes}`} fill="rgba(0,0,0,0.38)" fillRule="evenodd" />
    </svg>
    {visual.highlights.map((r, i) => <div key={i} style={{ position: "absolute", ...px(r), boxSizing: "border-box", border: `7px solid ${BLUE}`, outline: "3px solid #fff", borderRadius: 10, opacity: first ? 1 : p, transform: `scale(${first ? 1 : 0.94 + 0.06 * p})` }} />)}
  </div>;
};

const Math_: React.FC<{ visual: Extract<TipBeat["visual"], { kind: "math" }>; top: number }> = ({ visual, top }) => {
  const frame = useCurrentFrame();
  const verdict = visual.verdict;

  return <div style={{ position: "absolute", left: 110, top, width: 860, fontFamily, color: INK }}>
    {visual.rows.map((row, i) => {
      const p = grow(frame, i * 0.12, 0.25);

      return <div key={row.label} style={{
        display: "flex", justifyContent: "space-between", alignItems: "baseline", padding: "22px 36px", marginBottom: 14, borderRadius: 26,
        background: row.strong ? INK : "rgba(255,255,255,0.88)", color: row.strong ? "#fff" : INK, fontSize: row.strong ? 76 : 56, fontWeight: row.strong ? 800 : 700,
        letterSpacing: "-0.02em", opacity: p, transform: `translateY(${(1 - p) * 14}px)`,
      }}><span>{row.label}</span><span style={{ fontVariantNumeric: "tabular-nums" }}>{row.value}</span></div>;
    })}
    {verdict && <div style={{ marginTop: 26, textAlign: "center", fontSize: 84, fontWeight: 800, letterSpacing: "-0.03em", color: INK, opacity: grow(frame, verdict.at, 0.25) }}>{verdict.text}</div>}
  </div>;
};

const Stat: React.FC<{ visual: Extract<TipBeat["visual"], { kind: "stat" }>; top: number }> = ({ visual, top }) => {
  const frame = useCurrentFrame();
  const p = grow(frame, 0, 0.3);

  return <div style={{ position: "absolute", left: 110, top, width: 860, textAlign: "center", color: INK, opacity: p, transform: `scale(${0.94 + 0.06 * p})` }}>
    <div style={{ fontSize: 330, fontWeight: 800, letterSpacing: "-0.05em", lineHeight: 1 }}>{visual.big}</div>
    <div style={{ fontSize: 58, fontWeight: 600, lineHeight: 1.1, marginTop: 10 }}>{visual.caption}</div>
  </div>;
};

/** Grams of protein per pound on a track from 0.4 to 1.2. */
const TRACK = { left: 130, width: 820, min: 0.4, max: 1.2 };

const at = (value: number) => TRACK.left + ((value - TRACK.min) / (TRACK.max - TRACK.min)) * TRACK.width;

const Scale: React.FC<{ focus: "hook" | "plateau" | "upper"; top: number; first: boolean }> = ({ focus, top, first }) => {
  const frame = useCurrentFrame();
  const p = first ? 1 : grow(frame, 0, 0.25);
  const upperOn = focus === "upper" || focus === "hook";
  const plateauOn = focus === "plateau" || focus === "hook";

  const marker = (value: number, label: string, on: boolean) => <div style={{ position: "absolute", left: at(value) - 150, top: 0, width: 300, textAlign: "center", opacity: on ? 1 : 0.35 }}>
    <div style={{ fontSize: 110, fontWeight: 800, letterSpacing: "-0.04em", lineHeight: 1 }}>{value.toFixed(1)}</div>
    <div style={{ fontSize: 40, fontWeight: 600 }}>{label}</div>
  </div>;

  return <div style={{ position: "absolute", left: 0, top, width: 1080, height: 520, color: INK, fontFamily }}>
    {marker(0.7, "gains level off", plateauOn)}
    {marker(1.0, "top of range", upperOn)}
    <div style={{ position: "absolute", left: TRACK.left, top: 250, width: TRACK.width, height: 64, borderRadius: 32, background: "rgba(10,10,12,0.16)", overflow: "hidden" }}>
      <div style={{ position: "absolute", left: 0, top: 0, bottom: 0, width: (at(0.7) - TRACK.left) * p, background: BLUE, opacity: plateauOn ? 1 : 0.4 }} />
      <div style={{ position: "absolute", left: at(0.7) - TRACK.left, top: 0, bottom: 0, width: (at(1.0) - at(0.7)) * p, background: "repeating-linear-gradient(135deg, rgba(10,10,12,0.55) 0 14px, rgba(10,10,12,0.25) 14px 28px)", opacity: upperOn ? 1 : 0.4 }} />
    </div>
    {[0.7, 1.0].map((v) => <div key={v} style={{ position: "absolute", left: at(v) - 4, top: 226, width: 8, height: 112, borderRadius: 4, background: INK }} />)}
    <div style={{ position: "absolute", left: TRACK.left, top: 340, width: TRACK.width, fontSize: 38, fontWeight: 600, display: "flex", justifyContent: "space-between" }}>
      <span>0.4</span><span>1.2</span>
    </div>
    <div style={{ position: "absolute", left: 0, top: 400, width: 1080, textAlign: "center", fontSize: 42, fontWeight: 600 }}>grams of protein per lb per day</div>
  </div>;
};

const Visual: React.FC<{ beat: TipBeat; first: boolean }> = ({ beat, first }) => {
  const { visual } = beat;
  const top = beat.top ?? 600;
  const caption = beat.caption && <div style={{ position: "absolute", left: CONTENT.left, top: top + 470, width: CONTENT.width, textAlign: "center", fontSize: 44, fontWeight: 600, color: INK }}>{beat.caption}</div>;

  return <>
    {visual.kind === "label" && <Label visual={visual} top={top} first={first} />}
    {visual.kind === "math" && <Math_ visual={visual} top={top} />}
    {visual.kind === "stat" && <Stat visual={visual} top={top} />}
    {visual.kind === "app" && <BezelClip src={visual.clip} top={PHONE.top} height={PHONE.height} />}
    {visual.kind === "goal" && <BezelFrame top={PHONE.top} height={PHONE.height}><GoalHome goal={visual.goal} /></BezelFrame>}
    {visual.kind === "scale" && <Scale focus={visual.focus} top={top} first={first} />}
    {caption}
  </>;
};

export const TipVideoComposition: React.FC<TipVideoProps> = ({ video: videoId }) => {
  const video = TIP_VIDEOS.find(({ id }) => id === videoId);

  if (!video) throw new Error(`Unknown tip video: ${videoId}`);
  let start = 0;

  const beats = video.beats.map((beat, index) => {
    const from = start;
    start += frames(beat.duration);

    return { beat, from, index };
  });

  return <AbsoluteFill style={{ background: COLORS.carbs, color: INK, fontFamily, overflow: "hidden" }}>
    {beats.map(({ beat, from, index }) => <Sequence key={beat.id} from={from} durationInFrames={frames(beat.duration)}>
      <Headline text={beat.headline} first={index === 0} cta={beat.cta} />
      <Visual beat={beat} first={index === 0} />
    </Sequence>)}
    {video.endCard !== false && <Sequence from={start} durationInFrames={frames(END_SECONDS)}>
      <EndSlide box={END_BOX} />
    </Sequence>}
  </AbsoluteFill>;
};
