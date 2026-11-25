import React from "react";
import { ProteinBar } from "./three-bar";
import { FlatPhone, mixScreens, type PhoneBox } from "./flat-phone";
import { HOME_FULL } from "./home-rings";
import { CameraRig, Reflect } from "./three-kit";
import { TABLE_CAMERA, onTable } from "./stage";
import { pop, ramp, type V3 } from "./three-motion";

export const PHONE_3: PhoneBox = { cx: 540, top: 440, scale: 0.26 };
const BAR_AT = onTable(540, 1400, 0);
/** Fill the day already has before the scan, as a share of each ring's final fill, and what the bar adds on top (protein 20 g, carbs 22 g, fat 7 g). */
const BEFORE = [0.5, 0.55, 0.45] as const;
const ADDS: V3 = [20 / 150, 22 / 240, 7 / 70];

/** Scan sequence on the phone's screen: Today, the scan screen, then Today again with the bar added. */
const SCAN_AT = 3.4;
const BACK_AT = 9.7;

export const ScanBarPhone: React.FC<{ t: number }> = ({ t }) => {
  const enter = pop(t, 0.4, { damping: 18, stiffness: 55 });
  const mix = mixScreens(t, [[0, "home"], [SCAN_AT, "scan"], [BACK_AT, "home"]], 0.6);
  const gain = ramp(t, 10.2, 11.8);
  const progress = [0, 1, 2].map((i) => HOME_FULL[i] * BEFORE[i] + ADDS[i] * gain) as unknown as V3;
  return <FlatPhone box={PHONE_3} offsetY={(1 - enter) * 1500 + Math.sin(t * 1.3) * 7} scale={1 + 0.1 * ramp(t, 11.8, 13.5)} wake={ramp(t, 0.9, 1.5)} mix={mix} rings={{ progress }} />;
};

export const ScanBarScene: React.FC<{ t: number }> = ({ t }) => {
  const barIn = Math.min(1.04, pop(t, 0.2, { damping: 11, stiffness: 70 }));
  return <>
    <CameraRig t={t} position={[[0, TABLE_CAMERA.position]]} target={[[0, TABLE_CAMERA.target]]} />
    <Reflect>
      <group position={[BAR_AT[0], 0, BAR_AT[2]]} rotation={[0, 0.2, 0]} scale={0.62 * barIn}><ProteinBar /></group>
    </Reflect>
  </>;
};
