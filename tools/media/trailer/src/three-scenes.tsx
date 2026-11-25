import React from "react";
import { COLORS } from "./shots";
import { FoodModel, Plate, type FoodKind } from "./three-foods";
import { FoodFlight, flightArrival, type FlightSpec } from "./three-flight";
import { BlobShadow, CameraRig, Phone, Reflect, Ripple, RingsTile, ringRadius, mixScreens, type Pose } from "./three-kit";
import { bell, lerp, lerp3, pop, ramp, smooth, type V3 } from "./three-motion";

const TAU = Math.PI * 2;
const RING_FINAL: V3 = [0.95, 0.9, 0.85];
const clamp01 = (value: number) => Math.min(1, Math.max(0, value));

// ============================================================ 1. food catch

const FOOD_DROPS = [
  { kind: "chicken", x: -2.2, color: COLORS.protein, scale: 1.05 },
  { kind: "rice", x: 2.1, color: COLORS.carbs, scale: 1.0 },
  { kind: "broccoli", x: -1.6, color: COLORS.carbs, scale: 1.25 },
  { kind: "avocado", x: 1.8, color: COLORS.fat, scale: 1.0 },
] as const;
const DROP_START = 3.0;
const DROP_GAP = 0.5;
const DROP_SECONDS = 1;

export const FoodCatchScene: React.FC<{ t: number }> = ({ t }) => {
  const enter = pop(t, 0.1, { damping: 10, stiffness: 42 });
  const inverse = 1 - enter;
  const shift = smooth(t, [[0, 0], [6.7, 0], [7.9, 1], [12.4, 1], [14.3, 0.2]]);
  const yaw = smooth(t, [[0, 0.2], [3, 0.12], [6, -0.12], [8, 0.42], [11, 0.3], [13, 0.12], [15, 0.22]]);
  const bob = Math.sin(t * 1.6) * 0.07;
  const phone: Pose = {
    position: [lerp(0, -1.25, shift) - 8 * inverse, 3.55 + bob + 9 * inverse, lerp(0, -1.0, shift) + 7 * inverse],
    rotation: [0.7 * inverse, yaw - 7.5 * inverse, 0.5 * inverse], scale: 1,
  };
  const mix = mixScreens(t, [[0, "home"], [3.0, "add"], [6.5, "home"]]);

  const tileIn = pop(t, 6.6, { damping: 12, stiffness: 70, mass: 0.9 });
  const tilePos = lerp3([-1.2, 3.6, -1.4], [1.7, 4.1 + Math.sin(t * 1.3) * 0.08, 0.4], tileIn);
  const tile: Pose = { position: tilePos, rotation: [0, smooth(t, [[6.6, -1.4], [8.6, -0.35], [10, 0.4], [11.6, -0.3], [12.8, 0.1], [15, -0.25]]), 0], scale: 0.54 * tileIn };
  const progress = [0, 1, 2].map((i) => ramp(t, 7.0 + i * 0.5, 8.7 + i * 0.5) * RING_FINAL[i]) as unknown as V3;
  const pulse = [0, 1, 2].map((i) => 1 + 0.05 * bell(t, 10 + i * 0.55, 0.3)) as unknown as V3;

  return <>
    <CameraRig t={t}
      position={[[0, [-3, 2.4, 26]], [2.5, [-1, 3.4, 23.5]], [5, [2.5, 3.8, 23]], [8, [3, 4.5, 22]], [9.5, [0.8, 4.3, 22.5]], [11.6, [0.4, 4.3, 23]], [12.6, [0.4, 4.3, 23]], [15, [-0.8, 4.8, 25.5]]]}
      target={[[0, [0, 3.9, 0]], [8, [0.2, 4, 0.2]], [9.5, [0.35, 4.1, 0.3]], [12.6, [0.35, 4.1, 0.3]], [15, [0.2, 3.9, 0]]]} />
    <BlobShadow position={[phone.position[0], 0, phone.position[2]]} size={[2.1, 1.1, 1]} opacity={0.55 * clamp01(1 - Math.abs(phone.position[1] - 3.55) / 6)} />
    <BlobShadow position={[tilePos[0], 0, tilePos[2]]} size={[2.4 * tileIn, 1.2 * tileIn, 1]} opacity={0.35 * tileIn} />
    <Reflect>
      <Phone pose={phone} mix={mix} wake={ramp(t, 0.9, 1.5)} glare={yaw * 0.5}>
        {FOOD_DROPS.map((food, i) => {
          const age = (t - (DROP_START + i * DROP_GAP + DROP_SECONDS)) / 0.7;
          return <group key={food.kind} position={[0, 0.2 - i * 0.05, 0]}><Ripple age={age} color={food.color} size={1.3} /></group>;
        })}
      </Phone>
      {FOOD_DROPS.map((food, i) => {
        const start = DROP_START + i * DROP_GAP;
        const u = clamp01((t - start) / DROP_SECONDS);
        if (u <= 0 || u >= 1) return null;
        const fall = u * u;
        const home = phone.position;
        const scale = food.scale * (0.15 + 0.85 * ramp(u, 0, 0.18)) * (1 - ramp(u, 0.74, 1));
        return <group key={food.kind} position={[lerp(food.x, home[0], ramp(u, 0.2, 1)), lerp(7.6, 3.7, fall), lerp(2.6, home[2] + 0.5, u)]}
          rotation={[u * 3.2, u * 5 + i, u * 1.6]} scale={scale}>
          <group position={[0, -0.4, 0]}><FoodModel kind={food.kind} seed={3} /></group>
        </group>;
      })}
      <RingsTile pose={tile} progress={progress} pulse={pulse} />
    </Reflect>
  </>;
};

// ============================================================ 3. plate to rings

const PLATE_Z = 1.2;
const TILE_POS: V3 = [0, 3.6, -1.6];
const TILE_SCALE = 0.72;
const RING_COLORS = [COLORS.protein, COLORS.carbs, COLORS.fat] as const;

type Dish = { kind: FoodKind; x: number; z: number; s: number; rot?: number; seed?: number; ring: 0 | 1 | 2; halo: number; amount: number; light: number; start: number; seconds: number };

// Round one: every food lights up in its macro colour on the beat, then they fly out one at a time, one per second.
const ROUND_ONE: readonly Dish[] = [
  { kind: "chicken", x: -0.9, z: 0.4, s: 1.0, rot: 0.5, ring: 0, halo: 1.25, amount: 0.5, light: 3.0, start: 5.0, seconds: 1.2 },
  { kind: "rice", x: 1.15, z: 0.45, s: 1.05, ring: 1, halo: 1.0, amount: 0.3, light: 3.5, start: 6.0, seconds: 1.2 },
  { kind: "broccoli", x: 0.9, z: -1.1, s: 1.2, seed: 1, ring: 1, halo: 0.85, amount: 0.25, light: 4.0, start: 7.0, seconds: 1.2 },
  { kind: "avocado", x: -1.1, z: -1.0, s: 1.0, rot: 0.8, ring: 2, halo: 1.0, amount: 0.4, light: 4.5, start: 8.0, seconds: 1.2 },
];
// Round two: a new plate, faster, half a second apart.
const ROUND_TWO: readonly Dish[] = [
  { kind: "egg", x: -0.9, z: 0.4, s: 1.25, ring: 0, halo: 1.1, amount: 0.45, light: 10.0, start: 10.5, seconds: 1.0 },
  { kind: "rice", x: 0.9, z: -1.1, s: 1.05, rot: 1.2, ring: 1, halo: 1.0, amount: 0.15, light: 10.5, start: 11.0, seconds: 1.0 },
  { kind: "broccoli", x: 1.15, z: 0.45, s: 1.2, seed: 2, ring: 1, halo: 0.85, amount: 0.2, light: 11.0, start: 11.5, seconds: 1.0 },
  { kind: "avocado", x: -1.1, z: -1.0, s: 1.0, rot: 0.3, ring: 2, halo: 1.0, amount: 0.45, light: 11.5, start: 12.0, seconds: 1.0 },
];
const PLATE_TWO_POP = 9.3;

export const PlateRingsScene: React.FC<{ t: number }> = ({ t }) => {
  const drop = pop(t, 0.2, { damping: 9, stiffness: 100 });
  const plateOneScale = 1 - ramp(t, 8.7, 9.2);
  const plateTwoScale = clamp01(pop(t, PLATE_TWO_POP, { damping: 12, stiffness: 90 })) * (1 - ramp(t, 12.6, 13.1));
  const plateScale = t < 9.2 ? plateOneScale : plateTwoScale;
  const plateY = Math.abs(9 * (1 - drop)) * (t < 2 ? 1 : 0);
  const plate: Pose = { position: [0, plateY, PLATE_Z], rotation: [0.3 * (1 - drop), 0, 0.12 * (1 - drop)], scale: plateScale };

  const tileIn = pop(t, 3.0, { damping: 12, stiffness: 75 });
  const slide = ramp(t, 13.0, 14.0);
  const tileSway = smooth(t, [[3.0, -0.5], [4.6, 0], [13.0, 0], [14.5, 0.25]]);
  const tilePos: V3 = [lerp(TILE_POS[0], -1.6, slide), lerp(TILE_POS[1] - (1 - tileIn) * 0.8, 3.5, slide) + Math.sin(t * 1.3) * 0.05, lerp(TILE_POS[2], 0, slide)];
  const tile: Pose = { position: tilePos, rotation: [0, tileSway, 0], scale: lerp(TILE_SCALE, 0.7, slide) * tileIn };
  const target = (ring: number): V3 => [tilePos[0], tilePos[1] + ringRadius(ring) * TILE_SCALE, tilePos[2] + 0.34 * TILE_SCALE + 0.2];

  const flights = [...ROUND_ONE.map((dish) => ({ dish, appear: 0.2, dropFrom: 0 })), ...ROUND_TWO.map((dish, i) => ({ dish, appear: PLATE_TWO_POP + 0.25 + i * 0.1, dropFrom: 6 }))]
    .map(({ dish, appear, dropFrom }) => ({ dropFrom, dish, spec: {
      kind: dish.kind, seed: dish.seed, scale: dish.s, rot: dish.rot, rest: [dish.x, 0.2, PLATE_Z + dish.z] as V3, appear, light: dish.light, start: dish.start,
      seconds: dish.seconds, color: RING_COLORS[dish.ring], halo: dish.halo, target: target(dish.ring),
    } satisfies FlightSpec }));
  const progress = [0, 1, 2].map((ring) => clamp01(flights.filter(({ dish }) => dish.ring === ring)
    .reduce((sum, { dish, spec }) => sum + dish.amount * ramp(t, flightArrival(spec), flightArrival(spec) + 0.9), 0))) as unknown as V3;
  const pulse = [0, 1, 2].map((ring) => 1 + flights.filter(({ dish }) => dish.ring === ring)
    .reduce((sum, { spec }) => sum + 0.06 * bell(t, flightArrival(spec) + 0.1, 0.16), 0)) as unknown as V3;

  const phoneIn = pop(t, 13.0, { damping: 11, stiffness: 55 });
  const phoneInverse = 1 - phoneIn;
  const phone: Pose = {
    position: [1.6 + 3.4 * phoneInverse, 3.5 + Math.sin(t * 1.4 + 1) * 0.06 - 9 * phoneInverse, 2 * phoneInverse],
    rotation: [0, -0.3 + 3.4 * phoneInverse + smooth(t, [[14, 0], [15, 0.2]]), 0], scale: 0.8 * clamp01(phoneIn * 4),
  };
  const mix = mixScreens(t, [[0, "home"]]);

  return <>
    <CameraRig t={t}
      position={[[0, [0, 12, 19]], [3, [-2.5, 8.5, 21.5]], [5, [-3, 6.8, 21.5]], [8.5, [3, 6.8, 21.5]], [10, [0.5, 6.2, 22]], [12.5, [0, 5.4, 21.5]], [13.8, [0.2, 4.8, 21]], [15, [0, 4.6, 24.5]]]}
      target={[[0, [0, 2, 0]], [3, [0, 2.2, 0]], [8.5, [0, 2.6, -0.4]], [12.5, [0, 2.8, -0.4]], [13.8, [0, 3.7, 0]], [15, [0, 3.6, 0]]]} />
    <BlobShadow position={[0, 0, PLATE_Z]} size={[3.3 * plateScale, 2.4 * plateScale, 1]} opacity={0.5 * plateScale * (plateY < 0.3 ? 1 : 0.4)} />
    <BlobShadow position={[tilePos[0], 0, tilePos[2]]} size={[2.4 * tileIn, 1.2 * tileIn, 1]} opacity={0.3 * tileIn} />
    <BlobShadow position={[phone.position[0], 0, phone.position[2]]} size={[2.1, 1.1, 1]} opacity={0.5 * clamp01(phoneIn)} />
    <Reflect>
      <group position={[...plate.position]} rotation={[plate.rotation[0], 0, plate.rotation[2]]} scale={plateScale}><Plate /></group>
      {flights.map(({ spec, dropFrom }, index) => <FoodFlight key={index} spec={spec} t={t} yOffset={dropFrom === 0 ? plateY : 0} dropFrom={dropFrom} />)}
      <RingsTile pose={tile} progress={progress} pulse={pulse} />
      <Phone pose={phone} mix={mix} glare={phone.rotation[1] * 0.5} />
    </Reflect>
  </>;
};
