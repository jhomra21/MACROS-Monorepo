import React from "react";
import { COLORS } from "./shots";
import { FoodModel, type FoodKind } from "./three-foods";
import { BlobShadow, CameraRig, Glow, Phone, Reflect, Ripple, ringHeadLocal, toWorld, mixScreens, type Pose } from "./three-kit";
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
