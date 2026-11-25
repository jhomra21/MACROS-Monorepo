import React from "react";
import { ProteinBar } from "./three-bar";
import { BlobShadow, CameraRig, Phone, Reflect, mixScreens, type Pose } from "./three-kit";
import { PersonArm } from "./three-person";
import { scanOpacity } from "./three-scan-screen";
import { HOME_FULL } from "./three-screen";
import { lerp, pop, ramp, type V3 } from "./three-motion";

const SHOULDER: V3 = [-3.0, 2.0, 16.5];
const BAR_AT: V3 = [-0.6, 0, -2.6];
/** Fill the day already has before the scan, as a share of each ring's final fill, and what the bar adds on top (protein 20 g, carbs 22 g, fat 7 g). */
const BEFORE = [0.5, 0.55, 0.45] as const;
const ADDS: V3 = [20 / 150, 22 / 240, 7 / 70];

const scanPhone = (t: number): Pose => {
  const rise = pop(t, 0.4, { damping: 16, stiffness: 24 });
  const lift = ramp(t, 3.0, 6.0);
  const present = ramp(t, 9.8, 11.8);
  const held: V3 = [lerp(1.4, 0.7, lift), lerp(2.6, 3.9, lift), lerp(9.8, 6.8, lift)];
  const shown: V3 = [0.2, 3.5, 9.4];
  const drop = -9 * (1 - rise) + Math.sin(t * 1.3) * 0.04;
  const position: V3 = [lerp(held[0], shown[0], present), lerp(held[1], shown[1], present) + drop, lerp(held[2], shown[2], present)];
  return {
    position,
    rotation: [lerp(lerp(-0.1, -0.55, lift), -0.18, present), lerp(0.18, 0.04, lift) * (1 - present) + 0.03 * present, 0],
    scale: lerp(0.78, 0.9, present),
  };
};

export const ScanBarScene: React.FC<{ t: number }> = ({ t }) => {
  const phone = scanPhone(t);
  const mix = mixScreens(t, [[0, "home"]]);
  const gain = ramp(t, 10.2, 11.8);
  const progress = [0, 1, 2].map((i) => HOME_FULL[i] * BEFORE[i] + ADDS[i] * gain) as unknown as V3;
  const barIn = pop(t, 0.2, { damping: 11, stiffness: 70 });
  const barScale = 1.05 * Math.min(1.05, barIn);
  return <>
    <CameraRig t={t}
      position={[[0, [-2.6, 6.0, 31]], [3, [-2.4, 5.7, 29.5]], [7, [-1.8, 5.2, 28]], [9.5, [-1.2, 4.8, 27]], [12.2, [0.0, 4.1, 25.5]], [14.5, [0.1, 4.0, 25.2]], [17, [0, 4.2, 26.5]]]}
      target={[[0, [0.3, 2.6, 0]], [7, [0.3, 3.0, 2]], [9.5, [0.2, 3.3, 5]], [12.2, [0.2, 3.5, 8.5]], [17, [0.2, 3.6, 8.5]]]} />
    <BlobShadow position={[BAR_AT[0], 0, BAR_AT[2]]} size={[2.8 * barScale, 1.2 * barScale, 1]} opacity={0.5 * Math.min(1, barIn)} />
    <Reflect>
      <group position={BAR_AT as unknown as [number, number, number]} rotation={[0, 0.25, 0]} scale={barScale}><ProteinBar /></group>
      <Phone pose={phone} mix={mix} wake={ramp(t, 0.9, 1.5)} rings={{ progress }} scan={{ t, opacity: scanOpacity(t) }} />
    </Reflect>
    <PersonArm phone={phone} shoulder={SHOULDER} />
  </>;
};
