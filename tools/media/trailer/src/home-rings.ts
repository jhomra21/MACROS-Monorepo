import { fontFamily } from "./font";
import type { V3 } from "./three-motion";

/** Where the Today screen's rings sit in app-home.png (1320 x 2868 px), measured from the screenshot. */
export const HOME_RINGS = { width: 1320, height: 2868, cx: 661.5, cy: 807, outer: 433, thick: 63 } as const;

/** Ring fill and totals the screenshot itself shows (95 of 150 g, 162 of 240 g, 34 of 70 g). */
export const HOME_FULL: V3 = [95 / 150, 162 / 240, 34 / 70];

const GOALS = [150, 240, 70] as const;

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
 * One ring: a light track, then an arc from 12 o'clock with a round start cap and a round end cap. `progress` is a fraction of the goal
 * and may pass 1. The colour ramp is drawn as many butt-capped pieces (no conic gradient, so no seam where it wraps); both caps are discs,
 * so nothing is clipped at 12 o'clock. Past 100% the ramp spans the full circle and the overflow's end cap sits on top of the ring with a
 * soft shadow, like Apple's Activity rings. Just under 100% the end cap gets the same shadow where it meets the start cap.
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

  if (progress < 0.002) return;
  const [dark, light] = GRADIENTS[index];
  const wraps = progress >= 1;
  const covered = Math.min(1, progress);
  const over = wraps ? progress - Math.floor(progress) : 0;
  const rampAt = (u: number) => mix(dark, light, wraps ? u : u / covered);
  const steps = Math.max(2, Math.ceil(covered * 240));

  for (let i = 0; i < steps; i++) {
    const from = (covered * i) / steps;
    const to = (covered * (i + 1)) / steps;
    ctx.strokeStyle = rampAt((from + to) / 2);
    ctx.beginPath();
    ctx.arc(cx, cy, radius, TOP + from * TAU, TOP + to * TAU + (i < steps - 1 ? 0.012 : 0));
    ctx.stroke();
  }

  disc(ctx, cx, cy - radius, width / 2, dark);
  const headFraction = wraps ? over : covered;
  const headAngle = TOP + headFraction * TAU;
  const capTurn = width / (TAU * radius);
  const overlap = wraps ? Math.min(1, 0.4 + (over / capTurn) * 0.6) : Math.min(1, Math.max(0, 1 - (1 - covered) / capTurn));
  const headColor = wraps ? rampAt(headFraction) : light;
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

  disc(ctx, cx + radius * Math.cos(headAngle), cy + radius * Math.sin(headAngle), width / 2, headColor);
  ctx.restore();
};

/** The three rings on the Today screen, drawn in their own coordinates (the caller positions the canvas). */
export const drawRings = (ctx: CanvasRenderingContext2D, progress: V3, pulse: V3 = [1, 1, 1]) => {
  for (const index of [0, 1, 2]) drawRing(ctx, index, progress[index], pulse[index]);
};

/** Every number on screen comes from the ring fractions: grams are goal x fraction, kcal is 4 P + 4 C + 9 F. */
export const readout = (progress: V3) => {
  const grams = [0, 1, 2].map((i) => Math.round(GOALS[i] * progress[i]));

  return { grams, kcal: 4 * grams[0] + 4 * grams[1] + 9 * grams[2] };
};

/** Redraws only the ring block and the three macro numbers over the untouched screenshot underneath. */
export const drawHomeRings = (ctx: CanvasRenderingContext2D, { progress, pulse = [1, 1, 1] }: LiveRings) => {
  const { cx } = HOME_RINGS;
  ctx.save();
  ctx.fillStyle = BG;
  ctx.fillRect(170, 345, 980, 915);
  ctx.fillRect(110, 1268, 1100, 98);
  drawRings(ctx, progress, pulse);
  const { grams, kcal } = readout(progress);
  ctx.textAlign = "center";
  ctx.textBaseline = "middle";
  ctx.fillStyle = "#000";
  ctx.font = `700 124px ${fontFamily}`;
  ctx.fillText(String(kcal), cx, 768);
  ctx.fillStyle = "#8A8A8E";
  ctx.font = `500 42px ${fontFamily}`;
  ctx.fillText("of 2200 kcal", cx, 893);
  ctx.fillStyle = "#000";
  ctx.font = `700 62px ${fontFamily}`;
  NUMBER_COLUMNS.forEach((x, index) => ctx.fillText(String(grams[index]), x, 1318));
  ctx.restore();
};
