import React from "react";
import { COLORS } from "./shots";
import { Plate } from "./three-foods";
import { Burst, FoodFlight, flightArrival, type FlightSpec } from "./three-flight";
import { BlobShadow, CameraRig, Phone, Reflect, ringCentre, ringHeadLocal, toWorld, mixScreens, type Pose } from "./three-kit";
import { bell, pop, ramp, smooth, type V3 } from "./three-motion";

const clamp01 = (value: number) => Math.min(1, Math.max(0, value));
const RING_COLORS = [COLORS.protein, COLORS.carbs, COLORS.fat] as const;

const PLATE_AT: V3 = [0.2, 0, 3.4];
const PLATE_SCALE = 0.62;

type Dish = { kind: FlightSpec["kind"]; x: number; z: number; s: number; rot?: number; seed?: number; ring: 0 | 1 | 2; halo: number; amount: number; appear: number; light: number; start: number; seconds?: number };
type Meal = { pop: number; exit: [number, number]; dishes: readonly Dish[] };

// A day in three meals. Ring amounts per ring add up to exactly 1: protein 0.15 + 0.25 + 0.6, carbs 0.5 + 0.3 + 0.2, fat 0.4 + 0.45 + 0.15.
const MEALS: readonly Meal[] = [
  { pop: 2.0, exit: [4.9, 5.3], dishes: [
    { kind: "egg", x: -0.9, z: 0.4, s: 1.25, ring: 0, halo: 1.1, amount: 0.15, appear: 2.1, light: 2.55, start: 3.0 },
    { kind: "avocado", x: 1.0, z: -0.3, s: 1.0, rot: 0.8, ring: 2, halo: 1.0, amount: 0.4, appear: 2.3, light: 3.55, start: 4.0 },
  ] },
  { pop: 5.2, exit: [10.0, 10.4], dishes: [
    { kind: "chicken", x: -0.9, z: 0.4, s: 1.0, rot: 0.5, ring: 0, halo: 1.25, amount: 0.25, appear: 5.3, light: 5.55, start: 6.0 },
    { kind: "rice", x: 1.15, z: 0.45, s: 1.05, ring: 1, halo: 1.0, amount: 0.5, appear: 5.4, light: 6.55, start: 7.0 },
    { kind: "broccoli", x: 0.9, z: -1.1, s: 1.2, seed: 1, ring: 1, halo: 0.85, amount: 0.3, appear: 5.5, light: 7.55, start: 8.0 },
    { kind: "avocado", x: -1.1, z: -1.0, s: 1.0, rot: 0.3, ring: 2, halo: 1.0, amount: 0.45, appear: 5.6, light: 8.55, start: 9.0 },
  ] },
  { pop: 12.2, exit: [16.4, 16.8], dishes: [
    { kind: "broccoli", x: 1.0, z: 0.4, s: 1.2, seed: 2, ring: 1, halo: 0.85, amount: 0.2, appear: 12.3, light: 12.55, start: 13.0 },
    { kind: "avocado", x: -1.1, z: -1.0, s: 1.0, rot: 0.6, ring: 2, halo: 1.0, amount: 0.15, appear: 12.5, light: 13.55, start: 14.0 },
    { kind: "chicken", x: -0.7, z: 0.5, s: 1.1, rot: 0.4, ring: 0, halo: 1.25, amount: 0.6, appear: 12.7, light: 14.55, start: 15.0, seconds: 1.2 },
  ] },
];
const CLOSE_AT = 16.3;

const dayPhone = (t: number): Pose => {
  const enter = pop(t, 0.2, { damping: 13, stiffness: 28 });
  const inverse = 1 - enter;
  const yaw = smooth(t, [[0, 0.2], [5, 0.12], [11, 0.2], [16, 0.08], [19, 0.14]]);
  return {
    position: [-5 * inverse, 4.15 + Math.sin(t * 1.4) * 0.06 + 9 * inverse, -1.2 + 4 * inverse],
    rotation: [0.6 * inverse, yaw - 8 * inverse, 0.3 * inverse], scale: 1.12 * (1 + 0.025 * bell(t, CLOSE_AT + 0.1, 0.25)),
  };
};

export const DayScene: React.FC<{ t: number }> = ({ t }) => {
  const phone = dayPhone(t);
  const mix = mixScreens(t, [[0, "home"], [17.8, "history"]]);
  const arrival = (spec: FlightSpec) => flightArrival(spec);
  const all = MEALS.flatMap((meal) => meal.dishes);
  const specs: { dish: Dish; spec: FlightSpec }[] = all.map((dish) => {
    const meal = MEALS.find((m) => m.dishes.includes(dish)) as Meal;
    void meal;
    return { dish, spec: {
      kind: dish.kind, seed: dish.seed, scale: dish.s * PLATE_SCALE, rot: dish.rot,
      rest: [PLATE_AT[0] + dish.x * PLATE_SCALE, 0.2 * PLATE_SCALE + 0.02, PLATE_AT[2] + dish.z * PLATE_SCALE] as V3,
      appear: dish.appear, light: dish.light, start: dish.start, seconds: dish.seconds ?? 1.1, color: RING_COLORS[dish.ring], halo: dish.halo * PLATE_SCALE,
      target: [0, 0, 0] as V3,
    } };
  });
  // Each food flies to the head of its ring on the phone's screen, where that ring will stand once this food has landed.
  const withTargets = specs.map(({ dish, spec }) => {
    const fillAfter = clamp01(specs.filter((other) => other.dish.ring === dish.ring && arrival(other.spec) <= arrival(spec)).reduce((sum, other) => sum + other.dish.amount, 0));
    return { dish, spec: { ...spec, target: toWorld(phone, ringHeadLocal(dish.ring, fillAfter, 0.3)) } };
  });
  const progress = [0, 1, 2].map((ring) => clamp01(withTargets.filter(({ dish }) => dish.ring === ring)
    .reduce((sum, { dish, spec }) => sum + dish.amount * ramp(t, arrival(spec), arrival(spec) + 0.9), 0))) as unknown as V3;
  const ping = bell(t, 11.2, 0.18) + bell(t, 11.7, 0.18);
  const closed = bell(t, CLOSE_AT + 0.1, 0.22);
  const pulse = [0, 1, 2].map((ring) => 1 + (ring === 0 ? 0.07 * ping : 0) + 0.06 * closed
    + withTargets.filter(({ dish }) => dish.ring === ring).reduce((sum, { spec }) => sum + 0.05 * bell(t, arrival(spec) + 0.1, 0.16), 0)) as unknown as V3;

  return <>
    <CameraRig t={t}
      position={[[0, [-0.4, 5.0, 28]], [2.5, [0, 4.8, 25.5]], [10, [0.1, 4.8, 25]], [12, [0.2, 4.9, 23]], [13.5, [0.2, 4.9, 23.5]], [16.5, [0.1, 4.8, 24]], [19, [0, 5.0, 27]]]}
      target={[[0, [-0.2, 3.9, 0]], [2.5, [0, 3.6, 0.5]], [10, [0, 3.7, 0.5]], [12, [0, 4.3, 0]], [13.5, [0, 4.0, 0.2]], [19, [0, 3.9, 0]]]} />
    <BlobShadow position={[phone.position[0], 0, phone.position[2]]} size={[2.4, 1.2, 1]} opacity={0.5 * clamp01(pop(t, 0.2, { damping: 13, stiffness: 28 }))} />
    <Reflect>
      <Phone pose={phone} mix={mix} wake={ramp(t, 0.8, 1.4)} rings={{ progress, pulse }} />
      {MEALS.map((meal, index) => {
        const scale = PLATE_SCALE * clamp01(pop(t, meal.pop, { damping: 12, stiffness: 100 })) * (1 - ramp(t, meal.exit[0], meal.exit[1]));
        return scale > 0.01 && <group key={index} position={PLATE_AT} scale={scale}><Plate /></group>;
      })}
      {withTargets.map(({ spec }, index) => <FoodFlight key={index} spec={spec} t={t} dropFrom={4} />)}
      <Burst t={t} at={CLOSE_AT} centre={toWorld(phone, ringCentre())} colors={RING_COLORS} count={24} reach={0.62} />
    </Reflect>
  </>;
};
