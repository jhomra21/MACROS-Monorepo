import React from "react";
import { COLORS } from "./shots";
import { FoodModel, Plate, type FoodKind } from "./three-foods";
import { FoodFlight, flightArrival, type FlightSpec } from "./three-flight";
import { BlobShadow, CameraRig, Glow, Phone, Reflect, Ripple, RingsTile, ringHeadLocal, ringRadius, toWorld, mixScreens, type Pose } from "./three-kit";
import { HOME_FULL } from "./three-screen";
import { bell, bezier, lerp, pop, ramp, smooth, type V3 } from "./three-motion";

const clamp01 = (value: number) => Math.min(1, Math.max(0, value));

// ============================================================ 1. food catch

type Catch = { kind: FoodKind; ring: 0 | 1 | 2; amount: number; from: V3; start: number; scale: number; seed?: number };

/** One food per second, each landing on the head of its own ring on the phone's Today screen. `amount` is the share of that ring's final fill. */
const CATCH: readonly Catch[] = [
  { kind: "chicken", ring: 0, amount: 0.6, from: [-4.6, 7.4, 2.6], start: 6.5, scale: 1.0 },
  { kind: "rice", ring: 1, amount: 0.55, from: [4.6, 7.0, 2.6], start: 7.5, scale: 1.0 },
  { kind: "avocado", ring: 2, amount: 1, from: [-4.6, 6.6, 2.6], start: 8.5, scale: 1.0 },
  { kind: "egg", ring: 0, amount: 0.4, from: [4.6, 7.2, 2.6], start: 9.5, scale: 1.2 },
  { kind: "broccoli", ring: 1, amount: 0.45, from: [-4.6, 6.8, 2.6], start: 10.5, scale: 1.0, seed: 1 },
];
const CATCH_SECONDS = 1.1;
const RING_COLOR_LIST = [COLORS.protein, COLORS.carbs, COLORS.fat] as const;
const catchArrival = (food: Catch) => food.start + CATCH_SECONDS - 0.1;
const easeOut = (u: number) => 1 - (1 - u) ** 3;

const catchPhone = (t: number): Pose => {
  const inverse = 1 - pop(t, 0.3, { damping: 13, stiffness: 28 });
  const yaw = smooth(t, [[0, 0.2], [4, 0.08], [8, -0.1], [12, 0.3], [15, 0.14], [17.5, 0.2]]);
  return {
    position: [-6 * inverse, 4.15 + Math.sin(t * 1.2) * 0.06 + 9 * inverse, 5 * inverse],
    rotation: [0.7 * inverse, yaw - 9 * inverse, 0.4 * inverse], scale: 1.3,
  };
};

/** Fill of ring `ring` at time `t` counting only foods that landed by `until`. */
const catchFill = (ring: number, t: number, until = Infinity) => CATCH.filter((food) => food.ring === ring && catchArrival(food) <= until)
  .reduce((sum, food) => sum + food.amount * HOME_FULL[ring] * easeOut(clamp01((t - catchArrival(food)) / 0.9)), 0);

export const FoodCatchScene: React.FC<{ t: number }> = ({ t }) => {
  const phone = catchPhone(t);
  const mix = mixScreens(t, [[0, "home"], [3.5, "add"], [5.5, "home"]], 0.5);
  const progress = [0, 1, 2].map((ring) => catchFill(ring, t)) as unknown as V3;
  const pulse = [0, 1, 2].map((ring) => 1 + CATCH.filter((food) => food.ring === ring).reduce((sum, food) => sum + 0.1 * bell(t, catchArrival(food) + 0.15, 0.2), 0)
    + 0.06 * bell(t, 12.6 + ring * 0.5, 0.25)) as unknown as V3;
  
  return <>
    <CameraRig t={t}
      position={[[0, [-2.5, 5.4, 27]], [5, [1, 5.4, 24]], [10, [1.6, 5.3, 22.5]], [14, [0.2, 5.2, 20.8]], [17.5, [-0.6, 5.4, 23.5]]]}
      target={[[0, [0, 4.9, 0]], [10, [0, 5.0, 0]], [14, [0, 5.1, 0]], [17.5, [0, 4.9, 0]]]} />
    <BlobShadow position={[phone.position[0], 0, phone.position[2]]} size={[2.4, 1.2, 1]} opacity={0.55 * clamp01(1 - Math.abs(phone.position[1] - 4.2) / 6)} />
    <Reflect>
      <Phone pose={phone} mix={mix} wake={ramp(t, 1.0, 1.8)} rings={{ progress, pulse }}>
        {CATCH.map((food) => {
          const p = catchFill(food.ring, Infinity, catchArrival(food));
          const [x, y] = ringHeadLocal(food.ring, p, 0);
          return <group key={food.kind} position={[x, y, 0]}><Ripple age={(t - catchArrival(food)) / 0.8} color={RING_COLOR_LIST[food.ring]} size={0.45} /></group>;
        })}
      </Phone>
      {CATCH.map((food) => {
        const u = clamp01((t - food.start) / CATCH_SECONDS);
        if (u <= 0 || u >= 1) return null;
        const landed = toWorld(catchPhone(catchArrival(food)), ringHeadLocal(food.ring, catchFill(food.ring, Infinity, catchArrival(food)), 0.3));
        const mid: V3 = [lerp(food.from[0], landed[0], 0.5), Math.max(food.from[1], landed[1]) + 2.4, lerp(food.from[2], landed[2], 0.5) + 1.2];
        const e = u * u * (3 - 2 * u);
        const position = bezier(food.from, mid, landed, e);
        const scale = food.scale * (0.25 + 0.75 * ramp(u, 0, 0.22)) * (1 - 0.8 * ramp(u, 0.6, 1));
        return <React.Fragment key={food.kind}>
          <group position={position} rotation={[e * 0.7, e * 2.4 + 1, e * 0.4]} scale={scale}>
            <group position={[0, -0.4, 0]}><FoodModel kind={food.kind} seed={food.seed ?? 3} /></group>
          </group>
          <Glow position={position} color={RING_COLOR_LIST[food.ring]} size={2.6 * scale} opacity={0.35 * ramp(u, 0, 0.2)} />
        </React.Fragment>;
      })}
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
// Round two: a new plate, one food per second again.
const ROUND_TWO: readonly Dish[] = [
  { kind: "egg", x: -0.9, z: 0.4, s: 1.25, ring: 0, halo: 1.1, amount: 0.45, light: 10.0, start: 10.5, seconds: 1.1 },
  { kind: "rice", x: 0.9, z: -1.1, s: 1.05, rot: 1.2, ring: 1, halo: 1.0, amount: 0.15, light: 11.0, start: 11.5, seconds: 1.1 },
  { kind: "broccoli", x: 1.15, z: 0.45, s: 1.2, seed: 2, ring: 1, halo: 0.85, amount: 0.2, light: 12.0, start: 12.5, seconds: 1.1 },
  { kind: "avocado", x: -1.1, z: -1.0, s: 1.0, rot: 0.3, ring: 2, halo: 1.0, amount: 0.45, light: 13.0, start: 13.5, seconds: 1.1 },
];
const PLATE_TWO_POP = 9.3;

export const PlateRingsScene: React.FC<{ t: number }> = ({ t }) => {
  const drop = pop(t, 0.2, { damping: 9, stiffness: 100 });
  const plateOneScale = 1 - ramp(t, 8.7, 9.2);
  const plateTwoScale = clamp01(pop(t, PLATE_TWO_POP, { damping: 12, stiffness: 90 })) * (1 - ramp(t, 14.6, 15.1));
  const plateScale = t < 9.2 ? plateOneScale : plateTwoScale;
  const plateY = Math.abs(9 * (1 - drop)) * (t < 2 ? 1 : 0);
  const plate: Pose = { position: [0, plateY, PLATE_Z], rotation: [0.3 * (1 - drop), 0, 0.12 * (1 - drop)], scale: plateScale };

  const tileIn = pop(t, 3.0, { damping: 12, stiffness: 75 });
  const slide = ramp(t, 15.0, 16.0);
  const tileSway = smooth(t, [[3.0, -0.5], [4.6, 0], [15.0, 0], [16.5, 0.25]]);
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

  const phoneIn = pop(t, 15.0, { damping: 11, stiffness: 55 });
  const phoneInverse = 1 - phoneIn;
  const phone: Pose = {
    position: [1.6 + 3.4 * phoneInverse, 3.5 + Math.sin(t * 1.4 + 1) * 0.06 - 9 * phoneInverse, 2 * phoneInverse],
    rotation: [0, -0.3 + 3.4 * phoneInverse + smooth(t, [[16, 0], [17, 0.2]]), 0], scale: 0.8 * clamp01(phoneIn * 4),
  };
  const mix = mixScreens(t, [[0, "home"]]);

  return <>
    <CameraRig t={t}
      position={[[0, [0, 12, 19]], [3, [-2.5, 8.5, 21.5]], [5, [-3, 6.8, 21.5]], [8.5, [3, 6.8, 21.5]], [10.5, [0.5, 6.2, 22]], [14.5, [0, 5.4, 21.5]], [15.8, [0.2, 4.8, 21]], [18, [0, 4.6, 24.5]]]}
      target={[[0, [0, 2, 0]], [3, [0, 2.2, 0]], [8.5, [0, 2.6, -0.4]], [14.5, [0, 2.8, -0.4]], [15.8, [0, 3.7, 0]], [18, [0, 3.6, 0]]]} />
    <BlobShadow position={[0, 0, PLATE_Z]} size={[3.3 * plateScale, 2.4 * plateScale, 1]} opacity={0.5 * plateScale * (plateY < 0.3 ? 1 : 0.4)} />
    <BlobShadow position={[tilePos[0], 0, tilePos[2]]} size={[2.4 * tileIn, 1.2 * tileIn, 1]} opacity={0.3 * tileIn} />
    <BlobShadow position={[phone.position[0], 0, phone.position[2]]} size={[2.1, 1.1, 1]} opacity={0.5 * clamp01(phoneIn)} />
    <Reflect>
      <group position={[...plate.position]} rotation={[plate.rotation[0], 0, plate.rotation[2]]} scale={plateScale}><Plate /></group>
      {flights.map(({ spec, dropFrom }, index) => <FoodFlight key={index} spec={spec} t={t} yOffset={dropFrom === 0 ? plateY : 0} dropFrom={dropFrom} />)}
      <RingsTile pose={tile} progress={progress} pulse={pulse} />
      <Phone pose={phone} mix={mix} rings={{ progress, pulse }} />
    </Reflect>
  </>;
};
