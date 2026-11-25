import React from "react";
import { Plate } from "./three-foods";
import { FoodHop, Tray, hopArrival, type HopSpec } from "./three-flight";
import { FlatPhone, mixScreens, type PhoneBox } from "./flat-phone";
import { CameraRig } from "./three-kit";
import { TABLE_CAMERA, onTable } from "./stage";
import { bell, pop, ramp, type V3 } from "./three-motion";

const clamp01 = (value: number) => Math.min(1, Math.max(0, value));

export const PHONE_2: PhoneBox = { cx: 695, top: 470, scale: 0.27 };
const PLATE_PX = [285, 1330] as const;
const TRAY_PX = [695, 1450] as const;
const PLATE_SCALE = 0.43;
const PLATE_AT = onTable(...PLATE_PX, 0);
const TRAY_AT = onTable(...TRAY_PX, 0);
const TRAY_RADIUS = 0.85;

type Dish = { kind: HopSpec["kind"]; x: number; z: number; s: number; rot?: number; seed?: number; ring: 0 | 1 | 2; amount: number; appear: number; start: number };
type Meal = { pop: number; exit: [number, number]; dishes: readonly Dish[] };

// A day in three meals, amounts as fractions of each goal. Protein 0.15 + 0.25 + 0.7, carbs 0.7 + 0.35 + 0.1, fat 0.45 + 0.6 + 0.1: after lunch two rings are past 100% and protein is short; dinner closes all three.
const MEALS: readonly Meal[] = [
  { pop: 2.0, exit: [4.9, 5.3], dishes: [
    { kind: "egg", x: -0.9, z: 0.4, s: 1.25, ring: 0, amount: 0.15, appear: 2.1, start: 3.0 },
    { kind: "avocado", x: 1.0, z: -0.3, s: 1.0, rot: 0.8, ring: 2, amount: 0.45, appear: 2.3, start: 4.0 },
  ] },
  { pop: 5.2, exit: [10.0, 10.4], dishes: [
    { kind: "chicken", x: -0.9, z: 0.4, s: 1.0, rot: 0.5, ring: 0, amount: 0.25, appear: 5.3, start: 6.0 },
    { kind: "rice", x: 1.15, z: 0.45, s: 1.05, ring: 1, amount: 0.7, appear: 5.4, start: 6.6 },
    { kind: "broccoli", x: 0.9, z: -1.1, s: 1.2, seed: 1, ring: 1, amount: 0.35, appear: 5.5, start: 7.2 },
    { kind: "avocado", x: -1.1, z: -1.0, s: 1.0, rot: 0.3, ring: 2, amount: 0.6, appear: 5.6, start: 7.8 },
  ] },
  { pop: 12.2, exit: [16.4, 16.8], dishes: [
    { kind: "broccoli", x: 1.0, z: 0.4, s: 1.2, seed: 2, ring: 1, amount: 0.1, appear: 12.3, start: 12.7 },
    { kind: "avocado", x: -1.1, z: -1.0, s: 1.0, rot: 0.6, ring: 2, amount: 0.1, appear: 12.4, start: 13.3 },
    { kind: "chicken", x: -0.7, z: 0.5, s: 1.1, rot: 0.4, ring: 0, amount: 0.7, appear: 12.5, start: 13.9 },
  ] },
];
const CLOSE_AT = 15.9;
const FLIGHT_SECONDS = 1.0;

const specs: { dish: Dish; spec: HopSpec }[] = MEALS.flatMap((meal) => meal.dishes).map((dish) => ({ dish, spec: {
  kind: dish.kind, seed: dish.seed, scale: dish.s * PLATE_SCALE, rot: dish.rot,
  rest: [PLATE_AT[0] + dish.x * PLATE_SCALE, 0.22 * PLATE_SCALE + 0.02, PLATE_AT[2] + dish.z * PLATE_SCALE] as V3,
  appear: dish.appear, start: dish.start, seconds: FLIGHT_SECONDS, stay: 0.7,
  target: [TRAY_AT[0], 0.08, TRAY_AT[2]] as V3,
} }));

export const DayPhone: React.FC<{ t: number }> = ({ t }) => {
  const enter = pop(t, 0.2, { damping: 18, stiffness: 55 });
  const mix = mixScreens(t, [[0, "home"], [17.8, "history"]]);
  const progress = [0, 1, 2].map((ring) => specs.filter(({ dish }) => dish.ring === ring)
    .reduce((sum, { dish, spec }) => sum + dish.amount * ramp(t, hopArrival(spec), hopArrival(spec) + 0.9), 0)) as unknown as V3;
  const ping = bell(t, 11.2, 0.18) + bell(t, 11.7, 0.18);
  const closed = bell(t, CLOSE_AT + 0.1, 0.22);
  const pulse = [0, 1, 2].map((ring) => 1 + (ring === 0 ? 0.07 * ping : 0) + 0.06 * closed
    + specs.filter(({ dish }) => dish.ring === ring).reduce((sum, { spec }) => sum + 0.05 * bell(t, hopArrival(spec) + 0.1, 0.16), 0)) as unknown as V3;
  return <FlatPhone box={PHONE_2} offsetY={(1 - enter) * 1500 + Math.sin(t * 1.4) * 6} scale={1 + 0.04 * bell(t, CLOSE_AT + 0.1, 0.3)}
    wake={ramp(t, 0.8, 1.4)} mix={mix} rings={{ progress, pulse }} />;
};

export const DayScene: React.FC<{ t: number }> = ({ t }) => <>
  <CameraRig t={t} position={[[0, TABLE_CAMERA.position]]} target={[[0, TABLE_CAMERA.target]]} />
    <Tray position={TRAY_AT} radius={TRAY_RADIUS} appear={2.4} t={t} />
    {MEALS.map((meal, index) => {
      const scale = PLATE_SCALE * clamp01(pop(t, meal.pop, { damping: 12, stiffness: 100 })) * (1 - ramp(t, meal.exit[0], meal.exit[1]));
      return scale > 0.01 && <group key={index} position={PLATE_AT} scale={scale}><Plate /></group>;
    })}
    {specs.map(({ spec }, index) => <FoodHop key={index} spec={spec} t={t} dropFrom={3} />)}
</>;
