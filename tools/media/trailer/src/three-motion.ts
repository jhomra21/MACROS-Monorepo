import { spring } from "remotion";

export type V3 = readonly [number, number, number];

export type Key = readonly [number, number];

export const FPS_3D = 30;

const clamp01 = (value: number) => Math.min(1, Math.max(0, value));

/** Smoothstep ramp from 0 at `from` to 1 at `to` (seconds). */
export const ramp = (t: number, from: number, to: number) => {
  const u = clamp01((t - from) / (to - from));

  return u * u * (3 - 2 * u);
};

export const lerp = (a: number, b: number, u: number) => a + (b - a) * u;

export const lerp3 = (a: V3, b: V3, u: number): V3 => [lerp(a[0], b[0], u), lerp(a[1], b[1], u), lerp(a[2], b[2], u)];

/** Hermite spline through keyframes with finite-difference tangents: continuous velocity, eased at both ends. */
export const smooth = (t: number, keys: readonly Key[]) => {
  const last = keys.length - 1;

  if (t <= keys[0][0]) return keys[0][1];

  if (t >= keys[last][0]) return keys[last][1];
  let i = 0;

  while (t > keys[i + 1][0]) i++;
  const [t0, v0] = keys[i];
  const [t1, v1] = keys[i + 1];
  const h = t1 - t0;
  const u = (t - t0) / h;

  const tangent = (index: number) => index === 0 || index === last ? 0 :
    (keys[index + 1][1] - keys[index - 1][1]) / (keys[index + 1][0] - keys[index - 1][0]);

  const m0 = tangent(i) * h;
  const m1 = tangent(i + 1) * h;
  const u2 = u * u;
  const u3 = u2 * u;

  return (2 * u3 - 3 * u2 + 1) * v0 + (u3 - 2 * u2 + u) * m0 + (-2 * u3 + 3 * u2) * v1 + (u3 - u2) * m1;
};

export const smooth3 = (t: number, keys: readonly (readonly [number, V3])[]): V3 => [
  smooth(t, keys.map(([time, value]) => [time, value[0]] as const)),
  smooth(t, keys.map(([time, value]) => [time, value[1]] as const)),
  smooth(t, keys.map(([time, value]) => [time, value[2]] as const)),
];

/** A spring that starts at `start` seconds and settles at 1 (it may overshoot). */
export const pop = (t: number, start: number, config: { damping: number; stiffness: number; mass?: number } = { damping: 12, stiffness: 80 }) =>
  spring({ frame: (t - start) * FPS_3D, fps: FPS_3D, config });

/** Quadratic Bezier through a lifted control point. */
export const bezier = (a: V3, control: V3, b: V3, u: number): V3 => {
  const inverse = 1 - u;

  const coordinate = (index: 0 | 1 | 2) =>
    inverse * inverse * a[index] + 2 * inverse * u * control[index] + u * u * b[index];

  return [coordinate(0), coordinate(1), coordinate(2)];
};

/** A 0..1..0 bump centred on `centre`. */
export const bell = (t: number, centre: number, width: number) => Math.exp(-(((t - centre) / width) ** 2));

export const mulberry32 = (seed: number) => () => {
  seed |= 0;
  seed = (seed + 0x6d2b79f5) | 0;
  let x = Math.imul(seed ^ (seed >>> 15), 1 | seed);
  x = (x + Math.imul(x ^ (x >>> 7), 61 | x)) ^ x;

  return ((x ^ (x >>> 14)) >>> 0) / 4294967296;
};
