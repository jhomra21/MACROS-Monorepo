import React from "react";
import { COLORS } from "./shots";
import { Avocado, Broccoli, Chicken, Plate, Rice } from "./three-foods";
import { BlobShadow, CameraRig, Glow, Phone, Reflect, Ripple, RingsTile, ringRadius, TILE, mixScreens, type Pose } from "./three-kit";
import { FlyingStrip, LabelCard, LABEL, STRIPS, stripCentre } from "./three-label";
import { bell, bezier, lerp, lerp3, pop, ramp, smooth, smooth3, type V3 } from "./three-motion";

const TAU = Math.PI * 2;
const RING_FINAL: V3 = [0.95, 0.9, 0.85];
const clamp01 = (value: number) => Math.min(1, Math.max(0, value));

type FoodKind = "chicken" | "rice" | "broccoli" | "avocado";
const FoodModel: React.FC<{ kind: FoodKind; seed?: number }> = ({ kind, seed }) =>
  kind === "chicken" ? <Chicken /> : kind === "rice" ? <Rice /> : kind === "broccoli" ? <Broccoli seed={seed} /> : <Avocado />;

// ============================================================ 1. food catch

const FOOD_DROPS = [
  { kind: "chicken", x: -2.2, color: COLORS.protein, scale: 1.05 },
  { kind: "rice", x: 2.1, color: COLORS.carbs, scale: 1.0 },
  { kind: "broccoli", x: -1.6, color: COLORS.carbs, scale: 1.25 },
  { kind: "avocado", x: 1.8, color: COLORS.fat, scale: 1.0 },
] as const;
const DROP_START = 3.2;
const DROP_GAP = 0.75;
const DROP_SECONDS = 1.05;

export const FoodCatchScene: React.FC<{ t: number }> = ({ t }) => {
  const enter = pop(t, 0.1, { damping: 10, stiffness: 42 });
  const inverse = 1 - enter;
  const shift = smooth(t, [[0, 0], [6.7, 0], [7.9, 1], [12.4, 1], [14.3, 0.2]]);
  const yaw = smooth(t, [[0, 0.2], [3, 0.12], [6, -0.12], [8, 0.42], [11, 0.3], [13, 0.12], [15, 0.22]]);
  const bob = Math.sin(t * 1.6) * 0.07;
  const phone: Pose = {
    position: [lerp(0, -1.3, shift) - 8 * inverse, 3.55 + bob + 9 * inverse, lerp(0, -1.3, shift) + 7 * inverse],
    rotation: [0.7 * inverse, yaw - 7.5 * inverse, 0.5 * inverse], scale: 1,
  };
  const mix = mixScreens(t, [[0, "home"], [3.2, "add"], [6.8, "home"]]);

  const tileIn = pop(t, 6.6, { damping: 12, stiffness: 70, mass: 0.9 });
  const tilePos = lerp3([-1.2, 3.6, -1.4], [1.05, 4.35 + Math.sin(t * 1.3) * 0.08, 1.2], tileIn);
  const tile: Pose = { position: tilePos, rotation: [0, smooth(t, [[6.6, -1.4], [8.6, -0.35], [10, 0.4], [11.6, -0.3], [12.8, 0.1], [15, -0.25]]), 0], scale: 0.78 * tileIn };
  const progress = [0, 1, 2].map((i) => ramp(t, 7.0 + i * 0.5, 8.7 + i * 0.5) * RING_FINAL[i]) as unknown as V3;
  const pulse = [0, 1, 2].map((i) => 1 + 0.05 * bell(t, 10 + i * 0.55, 0.3)) as unknown as V3;

  return <>
    <CameraRig t={t}
      position={[[0, [-3, 2.4, 26]], [2.5, [-1, 3.4, 23.5]], [5, [2.5, 3.8, 23]], [8, [3, 4.5, 21]], [9.5, [1.9, 4.2, 17]], [11.6, [1.2, 4.2, 13.6]], [12.6, [1.1, 4.2, 14]], [15, [-0.8, 4.8, 25.5]]]}
      target={[[0, [0, 3.9, 0]], [8, [0.4, 4, 0.4]], [9.5, [1, 4.2, 1]], [12.6, [1, 4.2, 1]], [15, [0.2, 3.9, 0]]]} />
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

// ============================================================ 2. label flip

const CARD_Y = 3.9;

export const LabelFlipScene: React.FC<{ t: number }> = ({ t }) => {
  const enter = pop(t, 0.1, { damping: 11, stiffness: 45 });
  const inverse = 1 - enter;
  const shrink = ramp(t, 8.9, 9.9);
  const leave = ramp(t, 12.0, 12.8);
  const flipOne = ramp(t, 6.4, 7.3);
  const flipTwo = ramp(t, 7.7, 8.6);
  const yaw = smooth(t, [[1.8, 0], [3.4, 0.2], [5.2, -0.18], [6.2, 0.06]]) * (1 - flipOne) + Math.PI * (flipOne - flipTwo) * 1 + (t > 8.6 ? 0 : 0);
  const cardScale = lerp(1, 0.62, shrink) * (1 - leave);
  const card: Pose = {
    position: [lerp(0, -1.55, shrink) + 5 * inverse, lerp(CARD_Y, 3.55, shrink) + Math.sin(t * 1.5) * 0.06 + 9 * inverse, 7 * inverse],
    rotation: [0.6 * inverse + smooth(t, [[3, 0], [4.5, -0.08], [6, 0.04]]), yaw + 9.4 * inverse, 0.3 * inverse], scale: cardScale,
  };
  const serving = ramp(t, 2.9, 3.5) * (1 - ramp(t, 5.9, 6.4));
  const calories = ramp(t, 5.9, 6.5);

  const peelStart = 9.0;
  const flight = ramp(t, 9.5, 10.7);
  const phoneIn = pop(t, 8.8, { damping: 11, stiffness: 55 });
  const phoneInverse = 1 - phoneIn;
  const settle = ramp(t, 12.2, 13.6);
  const phone: Pose = {
    position: [lerp(1.25, 0, settle) + 3 * phoneInverse, 3.55 + Math.sin(t * 1.4) * 0.06 - 9 * phoneInverse, lerp(0, 0.3, settle) + 4 * phoneInverse],
    rotation: [0, smooth(t, [[8.8, -0.2], [10.6, -0.28], [13, 0.2], [15, -0.12]]) + 3.2 * phoneInverse, 0], scale: lerp(0.92, 1.06, settle) * clamp01(phoneIn * 4),
  };
  const mix = mixScreens(t, [[0, "home"], [10.75, "history"]], 0.5);

  // The Calories strip: sits on the card until it peels, then flies to the phone's screen.
  const centre = stripCentre(STRIPS.calories);
  const onCard: V3 = [card.position[0] + centre[0] * cardScale, card.position[1] + centre[1] * cardScale, card.position[2] + 0.2];
  const landing: V3 = [phone.position[0], phone.position[1] + 0.5, phone.position[2] + 0.4];
  const peel = ramp(t, peelStart, 9.5);
  const flightPos = bezier(lerp3(onCard, [onCard[0] + 0.3, onCard[1] + 0.2, onCard[2] + 1.4], peel), [onCard[0] + 1.5, onCard[1] + 2.8, 3.4], landing, flight);
  const strip: Pose = { position: flightPos, rotation: [lerp(0, -0.25, peel) * (1 - flight), lerp(0, 0.4, peel) * (1 - flight) + flight * phone.rotation[1], lerp(0, 0.2, peel) * (1 - flight)], scale: lerp(cardScale, 0.5, ramp(t, 9.3, 10.7)) };
  const stripVisible = t >= peelStart && t < 10.85;

  return <>
    <CameraRig t={t}
      position={[[0, [0, 3.8, 27]], [2.5, [0.5, 3.8, 24]], [3.3, [0, 5.0, 18.5]], [5.6, [0, 5.2, 18]], [6.6, [-0.6, 4.6, 19]], [8.2, [-3, 4.2, 22]], [9.4, [0.5, 4.3, 22]], [12, [-0.5, 4.2, 20.5]], [15, [0.5, 4.6, 26]]]}
      target={[[0, [0, 3.9, 0]], [3.3, [0, 5.7, 0]], [5.6, [0, 5.7, 0]], [6.6, [0, 4.6, 0]], [9.4, [0, 3.9, 0]], [15, [0, 3.9, 0]]]} />
    <BlobShadow position={[card.position[0], 0, card.position[2]]} size={[2.6 * cardScale, 1.0 * cardScale, 1]} opacity={0.4 * clamp01(enter)} />
    <BlobShadow position={[phone.position[0], 0, phone.position[2]]} size={[2.1, 1.1, 1]} opacity={0.5 * clamp01(phoneIn)} />
    <Reflect>
      <LabelCard pose={card} serving={serving} calories={calories} showCalories={t < peelStart} />
      <Phone pose={phone} mix={mix} glare={phone.rotation[1] * 0.5}>
        <group position={[0, 0.5, 0]}><Ripple age={(t - 10.7) / 0.7} color={COLORS.protein} size={1.4} /></group>
      </Phone>
      {stripVisible && <FlyingStrip pose={strip} opacity={1 - ramp(t, 10.6, 10.85)} />}
    </Reflect>
  </>;
};

export const LABEL_SIZE = LABEL;

// ============================================================ 3. plate to rings

const PLATE_Z = 1.2;
const TILE_POS: V3 = [0, 3.6, -1.6];
const TILE_SCALE = 0.72;

type Item = { kind: FoodKind; p: V3; s: number; rot?: number; seed?: number };
const GROUPS: readonly { color: string; items: readonly Item[] }[] = [
  { color: COLORS.protein, items: [{ kind: "chicken", p: [-0.85, 0.2, 0.5], s: 1.0, rot: 0.5 }] },
  { color: COLORS.carbs, items: [{ kind: "rice", p: [1.2, 0.2, 0.45], s: 1.05 }, { kind: "broccoli", p: [-0.2, 0.2, -1.25], s: 1.1, seed: 1 }, { kind: "broccoli", p: [0.9, 0.2, -1.2], s: 0.95, seed: 2 }] },
  { color: COLORS.fat, items: [{ kind: "avocado", p: [-1.6, 0.2, -0.95], s: 0.95, rot: 0.8 }] },
];

const centreOf = (items: readonly Item[]): V3 => {
  const sum = items.reduce((acc, item) => [acc[0] + item.p[0], acc[1] + item.p[1], acc[2] + item.p[2]], [0, 0, 0]);
  return [sum[0] / items.length, sum[1] / items.length, sum[2] / items.length];
};

const FLIGHT_SECONDS = 1.5;
const flightStart = (index: number) => 6.1 + index * 0.65;

export const PlateRingsScene: React.FC<{ t: number }> = ({ t }) => {
  const drop = pop(t, 0.2, { damping: 9, stiffness: 100 });
  const plateScale = 1 - ramp(t, 10.0, 11.0);
  const plateY = Math.abs(9 * (1 - drop)) * (t < 2 ? 1 : 0);
  const plate: Pose = { position: [0, plateY, PLATE_Z], rotation: [0.3 * (1 - drop), 0, 0.12 * (1 - drop)], scale: plateScale };

  const tileIn = pop(t, 3.4, { damping: 12, stiffness: 75 });
  const slide = ramp(t, 12.2, 13.5);
  const tileSway = smooth(t, [[3.4, -0.5], [5, 0], [9.8, 0], [11.5, 0.3], [13.5, 0.35], [15, 0.25]]);
  const tilePos: V3 = [lerp(TILE_POS[0], -1.6, slide), lerp(TILE_POS[1] - (1 - tileIn) * 0.8, 3.5, slide) + Math.sin(t * 1.3) * 0.05, lerp(TILE_POS[2], 0, slide)];
  const tile: Pose = { position: tilePos, rotation: [0, tileSway, 0], scale: lerp(TILE_SCALE, 0.7, slide) * tileIn };
  const progress = [0, 1, 2].map((i) => ramp(t, flightStart(i) + 1.35, flightStart(i) + 3.0) * RING_FINAL[i]) as unknown as V3;
  const pulse = [0, 1, 2].map((i) => 1 + 0.07 * bell(t, flightStart(i) + 1.45, 0.2) + 0.04 * bell(t, 10.3 + i * 0.4, 0.25)) as unknown as V3;

  const phoneIn = pop(t, 12.2, { damping: 11, stiffness: 55 });
  const phoneInverse = 1 - phoneIn;
  const phone: Pose = {
    position: [1.6 + 3.4 * phoneInverse, 3.5 + Math.sin(t * 1.4 + 1) * 0.06 - 9 * phoneInverse, 0 + 2 * phoneInverse],
    rotation: [0, -0.3 + 3.4 * phoneInverse + smooth(t, [[13, 0], [15, 0.2]]), 0], scale: 0.8 * clamp01(phoneIn * 4),
  };
  const mix = mixScreens(t, [[0, "home"]]);

  const ringTarget = (index: number): V3 => [tilePos[0], tilePos[1] + ringRadius(index) * TILE_SCALE, tilePos[2] + 0.34];

  return <>
    <CameraRig t={t}
      position={[[0, [0, 12, 19]], [3, [-3, 8.2, 21]], [6, [-4, 6, 20]], [8.5, [3.5, 6, 20]], [9.6, [0.8, 4.6, 13]], [12, [0.4, 4.4, 12.5]], [13.2, [0.2, 4.6, 20]], [15, [0, 4.6, 24.5]]]}
      target={[[0, [0, 2, 0]], [3, [0, 2.4, 0]], [8.5, [0, 3, -0.5]], [9.6, [0, 3.8, -1.6]], [12, [0, 3.8, -1.2]], [13.2, [0, 3.7, 0]], [15, [0, 3.6, 0]]]} />
    <BlobShadow position={[0, 0, PLATE_Z]} size={[3.3 * plateScale, 2.4 * plateScale, 1]} opacity={0.5 * plateScale * (plateY < 0.3 ? 1 : 0.4)} />
    <BlobShadow position={[tilePos[0], 0, tilePos[2]]} size={[2.4 * tileIn, 1.2 * tileIn, 1]} opacity={0.3 * tileIn} />
    <BlobShadow position={[phone.position[0], 0, phone.position[2]]} size={[2.1, 1.1, 1]} opacity={0.5 * clamp01(phoneIn)} />
    <Reflect>
      <group position={[...plate.position]} rotation={[plate.rotation[0], 0, plate.rotation[2]]} scale={plateScale}><Plate /></group>
      {GROUPS.map((group, index) => {
        const centre = centreOf(group.items);
        const lift = ramp(t, 3.3 + index * 0.5, 4.1 + index * 0.5);
        const start = flightStart(index);
        const u = clamp01((t - start) / FLIGHT_SECONDS);
        const e = u * u * (3 - 2 * u);
        const home: V3 = [centre[0], plate.position[1] + centre[1] + lift * 0.9 + Math.sin(t * 2 + index) * 0.05 * lift, PLATE_Z + centre[2]];
        const lifted: V3 = [centre[0], 0.2 + centre[1] + 0.9, PLATE_Z + centre[2]];
        const end = ringTarget(index);
        const position = u > 0 ? bezier(lifted, [lerp(centre[0], end[0], 0.3), Math.max(lifted[1], end[1]) + 2.6, lerp(lifted[2], end[2], 0.5) + 1.2], end, e) : home;
        const foodScale = (1 - 0.85 * ramp(u, 0, 0.5)) * (1 - plateScale * 0 ) * (u >= 1 ? 0 : 1) * (1 + 0.1 * lift) * (t < 0.2 ? 0 : 1);
        const orb = ramp(u, 0.15, 0.5) * (1 - ramp(u, 0.93, 1));
        return <React.Fragment key={index}>
          <group position={position} rotation={[0, lift * 0.6 + u * 4 + t * 0.2 * lift, 0]} scale={foodScale * (plateScale > 0.01 ? 1 : 1)}>
            {group.items.map((item, i) => <group key={i} position={[item.p[0] - centre[0], item.p[1] - centre[1], item.p[2] - centre[2]]} rotation={[0, item.rot ?? 0, 0]} scale={item.s}>
              <FoodModel kind={item.kind} seed={item.seed} />
            </group>)}
          </group>
          <Glow position={[home[0], home[1] + 0.5, home[2] - 0.6]} color={group.color} size={3.2 * lift * (1 - ramp(u, 0, 0.3))} opacity={0.7} />
          {orb > 0.01 && [0, 1, 2, 3, 4].map((k) => {
            const trail = clamp01(e - k * 0.05);
            const p = bezier(lifted, [lerp(centre[0], end[0], 0.3), Math.max(lifted[1], end[1]) + 2.6, lerp(lifted[2], end[2], 0.5) + 1.2], end, trail);
            return <React.Fragment key={k}>
              <mesh position={p} scale={orb * (1 - k * 0.16)}>
                <sphereGeometry args={[0.3, 24, 16]} />
                <meshBasicMaterial color={group.color} toneMapped={false} />
              </mesh>
              {k === 0 && <Glow position={p} color={group.color} size={2.2 * orb} opacity={0.9} />}
            </React.Fragment>;
          })}
        </React.Fragment>;
      })}
      <RingsTile pose={tile} progress={progress} pulse={pulse} />
      <Phone pose={phone} mix={mix} glare={phone.rotation[1] * 0.5} />
    </Reflect>
  </>;
};
