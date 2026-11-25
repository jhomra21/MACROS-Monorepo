import React from "react";
import { COLORS } from "./shots";
import { Plate } from "./three-foods";
import { Burst, FoodFlight, flightArrival, type FlightSpec } from "./three-flight";
import { BlobShadow, CameraRig, Phone, Reflect, RingsTile, ringRadius, mixScreens, type Pose } from "./three-kit";
import { bell, pop, ramp, smooth, type V3 } from "./three-motion";

const clamp01 = (value: number) => Math.min(1, Math.max(0, value));
const RING_COLORS = [COLORS.protein, COLORS.carbs, COLORS.fat] as const;

const PLATE_AT: V3 = [0.3, 0, 2.2];
const PLATE_SCALE = 0.7;
const TILE_SCALE = 0.56;

type Dish = { kind: FlightSpec["kind"]; x: number; z: number; s: number; rot?: number; seed?: number; ring: 0 | 1 | 2; halo: number; amount: number; appear: number; light: number; start: number; seconds?: number };
type Meal = { pop: number; exit: [number, number]; dishes: readonly Dish[] };

// A day in three meals. Ring amounts per ring add up to exactly 1: protein 0.15 + 0.25 + 0.6, carbs 0.5 + 0.3 + 0.2, fat 0.4 + 0.45 + 0.15.
const MEALS: readonly Meal[] = [
  { pop: 2.5, exit: [4.3, 4.7], dishes: [
    { kind: "egg", x: -0.9, z: 0.4, s: 1.25, ring: 0, halo: 1.1, amount: 0.15, appear: 2.6, light: 3.0, start: 3.5 },
    { kind: "avocado", x: 1.0, z: -0.3, s: 1.0, rot: 0.8, ring: 2, halo: 1.0, amount: 0.4, appear: 2.8, light: 3.25, start: 4.0 },
  ] },
  { pop: 4.7, exit: [7.2, 7.7], dishes: [
    { kind: "chicken", x: -0.9, z: 0.4, s: 1.0, rot: 0.5, ring: 0, halo: 1.25, amount: 0.25, appear: 4.8, light: 5.2, start: 5.5 },
    { kind: "rice", x: 1.15, z: 0.45, s: 1.05, ring: 1, halo: 1.0, amount: 0.5, appear: 4.9, light: 5.35, start: 6.0 },
    { kind: "broccoli", x: 0.9, z: -1.1, s: 1.2, seed: 1, ring: 1, halo: 0.85, amount: 0.3, appear: 5.0, light: 5.5, start: 6.5 },
    { kind: "avocado", x: -1.1, z: -1.0, s: 1.0, rot: 0.3, ring: 2, halo: 1.0, amount: 0.45, appear: 5.1, light: 5.65, start: 7.0 },
  ] },
  { pop: 9.2, exit: [12.6, 13.0], dishes: [
    { kind: "broccoli", x: 1.0, z: 0.4, s: 1.2, seed: 2, ring: 1, halo: 0.85, amount: 0.2, appear: 9.3, light: 9.9, start: 10.5 },
    { kind: "avocado", x: -1.1, z: -1.0, s: 1.0, rot: 0.6, ring: 2, halo: 1.0, amount: 0.15, appear: 9.5, light: 10.1, start: 11.0 },
    { kind: "chicken", x: -0.7, z: 0.5, s: 1.1, rot: 0.4, ring: 0, halo: 1.25, amount: 0.6, appear: 9.7, light: 10.3, start: 11.5, seconds: 1.2 },
  ] },
];
const CLOSE_AT = 13.4;

export const DayScene: React.FC<{ t: number }> = ({ t }) => {
  const enter = pop(t, 0.2, { damping: 11, stiffness: 50 });
  const inverse = 1 - enter;
  const yaw = smooth(t, [[0, 0.3], [4, 0.26], [9, 0.3], [15, 0.2]]);
  const phone: Pose = {
    position: [-1.3 - 6 * inverse, 3.5 + Math.sin(t * 1.6) * 0.07 + 9 * inverse, -0.3 + 5 * inverse],
    rotation: [0.6 * inverse, yaw - 6 * inverse, 0.4 * inverse], scale: 0.8,
  };
  const mix = mixScreens(t, [[0, "home"], [2.9, "add"], [7.8, "home"], [9.3, "add"], [12.9, "history"]]);

  const tileIn = pop(t, 0.7, { damping: 11, stiffness: 55 });
  const tileInverse = 1 - tileIn;
  const tilePos: V3 = [1.5 + 6 * tileInverse, 4.0 + Math.sin(t * 1.3) * 0.07 + 8 * tileInverse, 0.2 + 3 * tileInverse];
  const specs: { meal: Meal; dish: Dish; spec: FlightSpec }[] = MEALS.flatMap((meal) => meal.dishes.map((dish) => ({
    meal, dish, spec: {
      kind: dish.kind, seed: dish.seed, scale: dish.s * PLATE_SCALE, rot: dish.rot,
      rest: [PLATE_AT[0] + dish.x * PLATE_SCALE, 0.2 * PLATE_SCALE + 0.02, PLATE_AT[2] + dish.z * PLATE_SCALE] as V3,
      appear: dish.appear, light: dish.light, start: dish.start, seconds: dish.seconds ?? 1.0, color: RING_COLORS[dish.ring], halo: dish.halo * PLATE_SCALE,
      target: [tilePos[0], tilePos[1] + ringRadius(dish.ring) * TILE_SCALE, tilePos[2] + 0.34 * TILE_SCALE + 0.2] as V3,
    },
  })));
  const progress = [0, 1, 2].map((ring) => clamp01(specs.filter(({ dish }) => dish.ring === ring)
    .reduce((sum, { dish, spec }) => sum + dish.amount * ramp(t, flightArrival(spec), flightArrival(spec) + 0.9), 0))) as unknown as V3;
  const ping = bell(t, 8.9, 0.16) + bell(t, 9.15, 0.16);
  const closed = bell(t, CLOSE_AT + 0.1, 0.22);
  const pulse = [0, 1, 2].map((ring) => 1 + (ring === 0 ? 0.07 * ping : 0) + 0.06 * closed
    + specs.filter(({ dish }) => dish.ring === ring).reduce((sum, { spec }) => sum + 0.05 * bell(t, flightArrival(spec) + 0.1, 0.16), 0)) as unknown as V3;
  const tile: Pose = { position: tilePos, rotation: [0, -0.2 + 5 * tileInverse, 0], scale: TILE_SCALE * clamp01(tileIn * 3) * (1 + 0.04 * closed) };

  return <>
    <CameraRig t={t}
      position={[[0, [-0.4, 4.2, 28]], [2.2, [0, 4.2, 24.5]], [7, [0.1, 4.2, 24]], [8.6, [0.3, 4.4, 23]], [9.8, [0.3, 4.3, 23.5]], [12.5, [0.2, 4.2, 23]], [15, [0, 4.4, 26]]]}
      target={[[0, [-0.2, 3.2, 0]], [2.2, [0, 3.0, 0.5]], [8.6, [0.4, 3.6, 0.5]], [9.8, [0.4, 3.2, 0.5]], [15, [0, 3.5, 0]]]} />
    <BlobShadow position={[phone.position[0], 0, phone.position[2]]} size={[2.1, 1.1, 1]} opacity={0.5 * clamp01(enter)} />
    <BlobShadow position={[tilePos[0], 0, tilePos[2]]} size={[1.8 * tileIn, 0.9 * tileIn, 1]} opacity={0.3 * clamp01(tileIn)} />
    <Reflect>
      <Phone pose={phone} mix={mix} wake={ramp(t, 0.8, 1.4)} glare={yaw * 0.5} />
      {MEALS.map((meal, index) => {
        const scale = PLATE_SCALE * clamp01(pop(t, meal.pop, { damping: 12, stiffness: 100 })) * (1 - ramp(t, meal.exit[0], meal.exit[1]));
        return scale > 0.01 && <group key={index} position={PLATE_AT} scale={scale}><Plate /></group>;
      })}
      {specs.map(({ spec }, index) => <FoodFlight key={index} spec={spec} t={t} dropFrom={4} />)}
      <RingsTile pose={tile} progress={progress} pulse={pulse} />
      <Burst t={t} at={CLOSE_AT} centre={[tilePos[0], tilePos[1], tilePos[2]]} colors={RING_COLORS} />
    </Reflect>
  </>;
};
