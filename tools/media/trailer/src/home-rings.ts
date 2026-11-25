import { fontFamily } from "./font";
import type { V3 } from "./three-motion";

/** Where the Today screen's rings sit in app-home.png (1320 x 2868 px), measured from the screenshot. */
export const HOME_RINGS = { width: 1320, height: 2868, cx: 661.5, cy: 807, outer: 433, thick: 63 } as const;

/** Ring fill and totals the screenshot itself shows (95 of 150 g, 162 of 240 g, 34 of 70 g, 1310 of 2200 kcal). */
export const HOME_FULL: V3 = [95 / 150, 162 / 240, 34 / 70];
const GOALS = [150, 240, 70] as const;
const KCAL_AT_FULL = 1310;

const BG = "#F2F2F7";
const TRACKS = ["#CDDDF5", "#E7CEA7", "#EABECD"] as const;
const GRADIENTS = [["#2668E6", "#66AEFF"], ["#EC820A", "#FFC257"], ["#E73172", "#FF719E"]] as const;
const NUMBER_COLUMNS = [247, 661.5, 1071] as const;
const TAU = Math.PI * 2;
const TOP = -Math.PI / 2;

export type LiveRings = { progress: V3; pulse?: V3 };

const channel = (hex: string, index: number) => Number.parseInt(hex.slice(1 + index * 2, 3 + index * 2), 16);
const mix = (from: string, to: string, u: number) =>
  `rgb(${[0, 1, 2].map((i) => Math.round(channel(from, i) + (channel(to, i) - channel(from, i)) * u)).join(",")})`;

const disc = (ctx: CanvasRenderingContext2D, x: number, y: number, radius: number, fill: string) => {
  ctx.fillStyle = fill;
  ctx.beginPath();
  ctx.arc(x, y, radius, 0, TAU);
  ctx.fill();
};

/**
 * One ring: a light track, then an arc that starts at 12 o'clock with a round cap. The colour ramp is drawn as many butt-capped
 * pieces (no conic gradient, so no seam where it wraps); the two caps are discs. Once the head reaches the start the head cap
 * sits on top of the start cap with a soft shadow on the overlapped side, like Apple's Activity rings.
 */
const drawRing = (ctx: CanvasRenderingContext2D, index: number, progress: number, pulse: number) => {
  const { cx, cy, outer, thick } = HOME_RINGS;
  const radius = outer - thick * (index + 0.5);
  const width = thick * pulse;
  ctx.lineCap = "butt";
  ctx.lineWidth = width;
  ctx.strokeStyle = TRACKS[index];
  ctx.beginPath();
  ctx.arc(cx, cy, radius, 0, TAU);
  ctx.stroke();
  const fill = Math.min(1, progress);
  if (fill < 0.002) return;
  const [dark, light] = GRADIENTS[index];
  const sweep = fill * TAU;
  const steps = Math.max(2, Math.ceil(fill * 240));
  for (let i = 0; i < steps; i++) {
    ctx.strokeStyle = mix(dark, light, (i + 0.5) / steps);
    ctx.beginPath();
    ctx.arc(cx, cy, radius, TOP + (sweep * i) / steps, TOP + (sweep * (i + 1)) / steps + (i < steps - 1 ? 0.012 : 0));
    ctx.stroke();
  }
  disc(ctx, cx, cy - radius, width / 2, dark);
  const headAngle = TOP + sweep;
  const headX = cx + radius * Math.cos(headAngle);
  const headY = cy + radius * Math.sin(headAngle);
  const overlap = Math.min(1, Math.max(0, 1 - (1 - fill) / (width / (TAU * radius))));
  ctx.save();
  if (overlap > 0) {
    ctx.beginPath();
    ctx.arc(cx, cy, radius + width / 2, 0, TAU);
    ctx.arc(cx, cy, radius - width / 2, 0, TAU, true);
    ctx.clip();
    ctx.shadowColor = `rgba(0,0,0,${0.38 * overlap})`;
    ctx.shadowBlur = width * 0.2;
    ctx.shadowOffsetX = Math.cos(headAngle) * width * 0.16;
    ctx.shadowOffsetY = Math.sin(headAngle) * width * 0.16;
  }
  disc(ctx, headX, headY, width / 2, light);
  ctx.restore();
};

/** Redraws only the ring block and the three macro numbers over the untouched screenshot underneath. */
export const drawHomeRings = (ctx: CanvasRenderingContext2D, { progress, pulse = [1, 1, 1] }: LiveRings) => {
  const { cx } = HOME_RINGS;
  ctx.save();
  ctx.fillStyle = BG;
  ctx.fillRect(170, 345, 980, 915);
  ctx.fillRect(110, 1268, 1100, 98);
  for (const index of [0, 1, 2]) drawRing(ctx, index, progress[index], pulse[index]);
  const ratio = (progress[0] / HOME_FULL[0] + progress[1] / HOME_FULL[1] + progress[2] / HOME_FULL[2]) / 3;
  ctx.textAlign = "center";
  ctx.textBaseline = "middle";
  ctx.fillStyle = "#000";
  ctx.font = `700 124px ${fontFamily}`;
  ctx.fillText(String(Math.min(2200, Math.round(KCAL_AT_FULL * ratio))), cx, 768);
  ctx.fillStyle = "#8A8A8E";
  ctx.font = `500 42px ${fontFamily}`;
  ctx.fillText("of 2200 kcal", cx, 893);
  ctx.fillStyle = "#000";
  ctx.font = `700 62px ${fontFamily}`;
  NUMBER_COLUMNS.forEach((x, index) => ctx.fillText(String(Math.round(GOALS[index] * Math.min(1, progress[index]))), x, 1318));
  ctx.restore();
};
