import React from "react";
import { FoodModel, type FoodKind } from "./three-foods";
import { Glow, Ripple } from "./three-kit";
import { bezier, lerp, pop, ramp, type V3 } from "./three-motion";

const clamp01 = (value: number) => Math.min(1, Math.max(0, value));

/** One food that sits on a plate, lights up in its macro colour, then flies into the matching ring. Times are seconds. */
export type FlightSpec = {
  kind: FoodKind;
  seed?: number;
  scale: number;
  rot?: number;
  /** World position of the food's origin while it sits on the plate. */
  rest: V3;
  appear: number;
  light: number;
  start: number;
  seconds: number;
  color: string;
  halo: number;
  target: V3;
};

export const flightArrival = (spec: FlightSpec) => spec.start + spec.seconds - 0.1;

const control = (rest: V3, target: V3): V3 => [lerp(rest[0], target[0], 0.3), Math.max(rest[1] + 0.8, target[1]) + 2.6, lerp(rest[2], target[2], 0.5) + 1.2];

/** `dropFrom` is the height it falls from when it appears; 0 means it rides a plate that moves by `yOffset`. */
export const FoodFlight: React.FC<{ spec: FlightSpec; t: number; yOffset?: number; dropFrom?: number }> = ({ spec, t, yOffset = 0, dropFrom = 7 }) => {
  const { rest, start, seconds, light, appear, target, color } = spec;
  const landing = (t - (start + seconds)) / 0.55;
  if (t < appear) return null;
  const u = clamp01((t - start) / seconds);
  if (u >= 1) return landing < 1 ? <group position={target}><Ripple age={landing} color={color} size={0.4} /></group> : null;
  const e = u * u * (3 - 2 * u);
  const d = dropFrom > 0 ? pop(t, appear, { damping: 9, stiffness: 110 }) : 1;
  const fall = dropFrom * Math.abs(1 - d);
  const lift = ramp(t, start - 0.4, start);
  const lit = ramp(t, light, light + 0.25) * (1 - ramp(t, start + 0.05, start + 0.35));
  const lifted: V3 = [rest[0], rest[1] + 0.8, rest[2]];
  const home: V3 = [rest[0], rest[1] + yOffset + fall + lift * 0.8, rest[2]];
  const ctrl = control(rest, target);
  const position = u > 0 ? bezier(lifted, ctrl, target, e) : home;
  const scale = spec.scale * (dropFrom > 0 ? clamp01(d * 3) : 1) * (1 - 0.85 * ramp(u, 0, 0.5));
  const orb = ramp(u, 0.15, 0.5) * (1 - ramp(u, 0.93, 1));
  return <>
    <group position={position} rotation={[0, (spec.rot ?? 0) + lift * 0.6 + u * 4, 0]} scale={scale}>
      <FoodModel kind={spec.kind} seed={spec.seed} />
    </group>
    {lit > 0.01 && <>
      <mesh position={[rest[0], rest[1] + yOffset - 0.08, rest[2]]} rotation={[-Math.PI / 2, 0, 0]} scale={1 + 0.05 * Math.sin((t - light) * 9)}>
        <torusGeometry args={[spec.halo, 0.07, 8, 72]} />
        <meshBasicMaterial color={color} transparent opacity={lit} toneMapped={false} />
      </mesh>
      <Glow position={[rest[0], rest[1] + yOffset + 0.7, rest[2] - 0.5]} color={color} size={spec.halo * 2.8 * lit} opacity={0.28} />
    </>}
    {orb > 0.01 && [0, 1, 2, 3, 4].map((k) => {
      const p = bezier(lifted, ctrl, target, clamp01(e - k * 0.05));
      return <React.Fragment key={k}>
        <mesh position={p} scale={orb * (1 - k * 0.16)}>
          <sphereGeometry args={[0.22, 24, 16]} />
          <meshBasicMaterial color={color} toneMapped={false} />
        </mesh>
      </React.Fragment>;
    })}
  </>;
};

/** Flat dots flying outward from `centre` when the last ring closes. */
export const Burst: React.FC<{ t: number; at: number; centre: V3; colors: readonly string[]; count?: number; reach?: number }> = ({ t, at, centre, colors, count = 30, reach: spread = 1 }) => {
  const age = (t - at) / 1.1;
  if (age < 0 || age > 1) return null;
  const out = 1 - (1 - age) ** 3;
  return <>{Array.from({ length: count }, (_, k) => {
    const angle = (k / count) * Math.PI * 2 + (k % 2) * 0.1;
    const reach = (3.0 + (k % 3) * 0.7) * spread;
    return <mesh key={k} position={[centre[0] + Math.cos(angle) * reach * out, centre[1] + Math.sin(angle) * reach * out, centre[2] + 0.5]} scale={0.14 * (1 - age) * (1 + (k % 3) * 0.3)}>
      <sphereGeometry args={[1, 12, 8]} />
      <meshBasicMaterial color={colors[k % colors.length]} toneMapped={false} />
    </mesh>;
  })}</>;
};
