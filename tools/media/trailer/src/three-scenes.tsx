import React from "react";
import type { FoodKind } from "./three-foods";
import { FoodHop, hopArrival, type HopSpec } from "./three-flight";
import { FlatPhone, mixScreens, type PhoneBox } from "./flat-phone";
import { HOME_FULL } from "./home-rings";
import { CameraRig, Reflect } from "./three-kit";
import { TABLE_CAMERA, inAir, onTable } from "./stage";
import { bell, pop, ramp, type V3 } from "./three-motion";

const clamp01 = (value: number) => Math.min(1, Math.max(0, value));

// ============================================================ 1. food catch

type Catch = { kind: FoodKind; ring: 0 | 1 | 2; amount: number; side: -1 | 1; start: number; scale: number; seed?: number };

/** One food per second. Each flies in from beside the frame, lands on the table next to the phone, and its ring fills on the phone's screen. */
const CATCH: readonly Catch[] = [
  { kind: "chicken", ring: 0, amount: 0.6, side: -1, start: 6.5, scale: 1.0 },
  { kind: "rice", ring: 1, amount: 0.55, side: 1, start: 7.5, scale: 1.0 },
  { kind: "avocado", ring: 2, amount: 1, side: -1, start: 8.5, scale: 1.0 },
  { kind: "egg", ring: 0, amount: 0.4, side: 1, start: 9.5, scale: 1.2 },
  { kind: "broccoli", ring: 1, amount: 0.45, side: -1, start: 10.5, scale: 1.0, seed: 1 },
];
const FLIGHT_SECONDS = 1.0;
const SPOT_X = { [-1]: 205, 1: 855 } as const;
const SPOT_Y = 1230;
/** Small enough that a landed food stays clear of the phone (x 320-760) and inside TikTok's side margins. */
const FOOD_SCALE = 0.62;
const easeOut = (u: number) => 1 - (1 - u) ** 3;

const catchSpec = (food: Catch): HopSpec => {
  const target = onTable(SPOT_X[food.side], SPOT_Y);
  return { kind: food.kind, seed: food.seed ?? 3, scale: food.scale * FOOD_SCALE, rot: 0.6 * food.side, rest: target, spawn: inAir(food.side < 0 ? -170 : 1250, 520, 5), target,
    appear: food.start, start: food.start, seconds: FLIGHT_SECONDS, stay: 1.0 };
};
const SPECS = CATCH.map(catchSpec);

/** Fill of ring `ring` at time `t`, counting every food that has landed. */
const catchFill = (ring: number, t: number) => CATCH.reduce((sum, food, index) =>
  food.ring === ring ? sum + food.amount * HOME_FULL[ring] * easeOut(clamp01((t - hopArrival(SPECS[index])) / 0.9)) : sum, 0);

export const PHONE_1: PhoneBox = { cx: 540, top: 500, scale: 0.3 };

export const FoodCatchPhone: React.FC<{ t: number }> = ({ t }) => {
  const enter = pop(t, 0.3, { damping: 18, stiffness: 55 });
  const mix = mixScreens(t, [[0, "home"], [3.5, "add"], [5.5, "home"]], 0.5);
  const progress = [0, 1, 2].map((ring) => catchFill(ring, t)) as unknown as V3;
  const pulse = [0, 1, 2].map((ring) => 1 + CATCH.reduce((sum, food, index) => food.ring === ring ? sum + 0.1 * bell(t, hopArrival(SPECS[index]) + 0.15, 0.2) : sum, 0)
    + 0.06 * bell(t, 12.6 + ring * 0.5, 0.25)) as unknown as V3;
  return <FlatPhone box={PHONE_1} offsetY={(1 - enter) * 1500 + Math.sin(t * 1.2) * 7} scale={1 + 0.1 * ramp(t, 14, 16)} wake={ramp(t, 1.0, 1.8)} mix={mix} rings={{ progress, pulse }} />;
};

export const FoodCatchScene: React.FC<{ t: number }> = ({ t }) => <>
  <CameraRig t={t} position={[[0, TABLE_CAMERA.position]]} target={[[0, TABLE_CAMERA.target]]} />
  <Reflect>{SPECS.map((spec, index) => <FoodHop key={index} spec={spec} t={t} />)}</Reflect>
</>;
