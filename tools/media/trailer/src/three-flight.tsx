import React from "react";
import { FoodModel, type FoodKind } from "./three-foods";
import { bezier, lerp, pop, ramp, type V3 } from "./three-motion";

const clamp01 = (value: number) => Math.min(1, Math.max(0, value));

/** One food that waits at `rest`, lifts, hops to `target` on the table beside the phone, settles, then shrinks away. Times are seconds. */
export type HopSpec = {
  kind: FoodKind;
  seed?: number;
  scale: number;
  rot?: number;
  /** Where it sits (world, table height) until it hops; `spawn` is where it comes from instead when it flies in from off-screen. */
  rest: V3;
  /** Set when the food flies in from outside the frame rather than starting at rest. */
  spawn?: V3;
  appear: number;
  start: number;
  seconds: number;
  target: V3;
  /** Seconds it stays at `target` before it shrinks away (0.25 s shrink). */
  stay: number;
};

export const hopArrival = (spec: HopSpec) => spec.start + spec.seconds;
export const hopGone = (spec: HopSpec) => hopArrival(spec) + spec.stay + 0.25;

const arc = (from: V3, to: V3, rise: number): V3 => [lerp(from[0], to[0], 0.5), Math.max(from[1], to[1]) + rise, lerp(from[2], to[2], 0.5)];

/** Food is only ever drawn on the table or in the air around it, never in front of or inside the phone's screen. */
export const FoodHop: React.FC<{ spec: HopSpec; t: number; dropFrom?: number }> = ({ spec, t, dropFrom = 0 }) => {
  const { rest, spawn, start, seconds, appear, target, stay } = spec;
  if (t < appear || t > hopGone(spec)) return null;
  const u = clamp01((t - start) / seconds);
  const e = u * u * (3 - 2 * u);
  const origin = spawn ?? rest;
  const lifted: V3 = spawn ? origin : [rest[0], rest[1] + 0.5 * ramp(t, start - 0.35, start), rest[2]];
  const rise = spawn ? 4.2 : 2.4;
  const position: V3 = u > 0 ? bezier(lifted, arc(lifted, target, rise), target, e) : [rest[0], rest[1] + dropFrom * Math.abs(1 - pop(t, appear, { damping: 9, stiffness: 110 })) + 0.5 * ramp(t, start - 0.35, start), rest[2]];
  const flying = spawn !== undefined && u === 0;
  if (flying) return null;
  const since = t - hopArrival(spec);
  const squash = since > 0 ? 1 - 0.1 * Math.exp(-7 * since) * Math.cos(16 * since) : 1;
  const away = 1 - ramp(t, hopArrival(spec) + stay, hopGone(spec));
  const grow = spawn ? 0.3 + 0.7 * ramp(u, 0, 0.3) : clamp01(pop(t, appear, { damping: 12, stiffness: 120 }) * 2);
  const size = spec.scale * grow * away;
  return <group position={position} rotation={[0, (spec.rot ?? 0) + (u < 1 ? e * (spawn ? 2.6 : 1.2) : 0), 0]} scale={[size, size * squash, size]}>
    <FoodModel kind={spec.kind} seed={spec.seed} />
  </group>;
};

/** A plain cream coaster the foods land on. It carries no colour of the rings. */
export const Tray: React.FC<{ position: V3; radius: number; appear: number; t: number }> = ({ position, radius, appear, t }) => {
  const s = clamp01(pop(t, appear, { damping: 14, stiffness: 120 }));
  if (s < 0.01) return null;
  return <mesh position={[position[0], position[1] + 0.03, position[2]]} scale={[radius * s, 1, radius * s]} receiveShadow>
    <cylinderGeometry args={[1, 1.04, 0.06, 64]} />
    <meshStandardMaterial color="#F4EEE4" roughness={0.6} envMapIntensity={0.4} />
  </mesh>;
};
