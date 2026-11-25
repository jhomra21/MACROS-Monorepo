import React from "react";
import * as THREE from "three";
import { fontFamily } from "./font";
import { COLORS } from "./shots";
import { INK } from "./styles";
import { TABLE, onTable, unitsPerPixel } from "./stage";
import { ProteinBar, rounded } from "./three-bar";
import { bell, pop, ramp, type V3 } from "./three-motion";
import { SameCalorieModel, StarbucksModel } from "./lesson-foods";
import {
  BAR_PROTEIN_PER_100, BAR_SOURCES, HIGH_PROTEIN_PER_100, PEAK_BAR, SAME_CALORIE_FOODS, SAME_KCAL, STARBUCKS_RANKED,
  proteinPer100, sameCaloriePortion, sourceKcal,
} from "./lesson-data";

type SceneProps = { t: number };
const clamp01 = (v: number) => Math.min(1, Math.max(0, v));
/** Fade in over 0.3 s at `from`, out over 0.25 s ending at `to`. */
const vis = (t: number, from: number, to: number) => ramp(t, from, from + 0.3) * (1 - ramp(t, to - 0.25, to));
/** 1 while `t` is inside [from, to], eased at both ends. */
const active = (t: number, from: number, to: number) => ramp(t, from - 0.1, from + 0.3) * (1 - ramp(t, to - 0.3, to));

/** A food standing on the table: pops in, turns slowly, and lifts a little while `lit` is 1. */
const Stand: React.FC<{ at: V3; t: number; appear: number; scale: number; lit: number; spin?: number; children: React.ReactNode }> = ({ at, t, appear, scale, lit, spin = 0.35, children }) => {
  const grow = Math.max(0, pop(t, appear, { damping: 13, stiffness: 110 }));
  if (grow < 0.005) return null;
  const size = scale * grow * (1 + 0.05 * lit);
  return <group position={[at[0], at[1] + 0.22 * lit, at[2]]} rotation={[0, 0.6 + t * spin, 0]} scale={size}>{children}</group>;
};

/** A white floor ring under the food being discussed. */
const Spot: React.FC<{ at: V3; radius: number; lit: number }> = ({ at, radius, lit }) => lit < 0.01 ? null :
  <mesh position={[at[0], 0.015, at[2]]} rotation={[-Math.PI / 2, 0, 0]} renderOrder={-5}>
    <ringGeometry args={[radius, radius + 0.05, 96]} />
    <meshBasicMaterial color="#FFFFFF" transparent opacity={0.55 * lit} depthWrite={false} toneMapped={false} />
  </mesh>;

const Card: React.FC<{ x: number; top: number; width: number; opacity: number; lift?: number; children: React.ReactNode; style?: React.CSSProperties }> = ({ x, top, width, opacity, lift = 18, children, style }) =>
  opacity < 0.01 ? null : <div style={{ position: "absolute", left: x - width / 2, top, width, opacity, transform: `translateY(${(1 - opacity) * lift}px)`, textAlign: "center", color: INK.text, fontFamily, boxSizing: "border-box", ...style }}>{children}</div>;

const panelStyle: React.CSSProperties = { background: "rgba(18,20,27,0.9)", border: "2px solid rgba(255,255,255,0.22)", borderRadius: 28, padding: "16px 12px 18px" };

const Pill: React.FC<{ top: number; opacity: number; children: React.ReactNode; size?: number }> = ({ top, opacity, children, size = 46 }) =>
  <Card x={540} top={top} width={760} opacity={opacity}><span style={{ fontSize: size, fontWeight: 700, letterSpacing: "-0.02em" }}>{children}</span></Card>;

// ============================================================ 1. same 200 calories

const SLOTS_1 = [{ x: 330, y: 725 }, { x: 730, y: 725 }, { x: 330, y: 1265 }, { x: 730, y: 1265 }] as const;
const APPEAR_1 = [0.15, 0.4, 0.65, 0.9] as const;
const LIT_1 = [2.7, 4.6, 6.5, 8.4] as const;
const LIT_SECONDS = 1.9;
const SCALE_1 = [1.4, 1.55, 1.3, 1.3] as const;
const RADIUS_1 = [2.15, 1.45, 1.5, 1.5] as const;

export const SameCaloriesScene: React.FC<SceneProps> = ({ t }) => <>
  {SAME_CALORIE_FOODS.map((food, i) => {
    const at = onTable(SLOTS_1[i].x, SLOTS_1[i].y, 0);
    const lit = active(t, LIT_1[i], LIT_1[i] + LIT_SECONDS);
    return <React.Fragment key={food.kind}>
      <Spot at={at} radius={RADIUS_1[i]} lit={lit} />
      <Stand at={at} t={t} appear={APPEAR_1[i]} scale={SCALE_1[i]} lit={lit} spin={food.kind === "strawberries" ? 0.12 : food.kind === "peanutButter" ? 0 : 0.3}><SameCalorieModel kind={food.kind} /></Stand>
    </React.Fragment>;
  })}
</>;

export const SameCaloriesOverlay: React.FC<SceneProps> = ({ t }) => <>
  <Pill top={230} opacity={vis(t, 2.3, 10.0)} size={54}>{SAME_KCAL} kcal each</Pill>
  {SAME_CALORIE_FOODS.map((food, i) => {
    const { grams, protein } = sameCaloriePortion(food);
    const lit = active(t, LIT_1[i], LIT_1[i] + LIT_SECONDS);
    return <Card key={food.kind} x={SLOTS_1[i].x} top={SLOTS_1[i].y + 52} width={380} opacity={ramp(t, LIT_1[i], LIT_1[i] + 0.4) * (1 - ramp(t, 11.7, 11.95))}
      style={{ ...panelStyle, borderColor: `rgba(255,255,255,${0.22 + 0.5 * lit})` }}>
      <div style={{ fontSize: 34, fontWeight: 700 }}>{food.name}</div>
      <div style={{ fontSize: 70, fontWeight: 700, letterSpacing: "-0.03em", lineHeight: 1.05 }}>{grams} g</div>
      <div style={{ fontSize: 34, fontWeight: 500, color: INK.protein }}>{protein} g protein</div>
    </Card>;
  })}
</>;

// ============================================================ 2. Starbucks breakfast ranked by protein per 100 kcal

const ROW_TOP = 430;
const ROW_PITCH = 195;
const ROW_AT = [2.5, 4.0, 5.5, 7.0, 8.5] as const;
const MODEL_SCALE_2 = [0.95, 0.8, 0.8, 0.7, 0.7] as const;
const winnerGlow = (t: number) => ramp(t, 9.5, 9.9) * (1 - ramp(t, 11.7, 11.95));

export const StarbucksScene: React.FC<SceneProps> = ({ t }) => <>
  {STARBUCKS_RANKED.map((item, i) => {
    const at = onTable(190, ROW_TOP + ROW_PITCH * i + 130, 0);
    const lit = i === STARBUCKS_RANKED.length - 1 ? winnerGlow(t) : 0;
    const drop = ROW_AT[i];
    const fall = Math.abs(1 - pop(t, drop, { damping: 10, stiffness: 90 })) * 3.2;
    return <React.Fragment key={item.id}>
      <Spot at={at} radius={0.95} lit={lit} />
      <Stand at={[at[0], at[1] + fall, at[2]]} t={t} appear={drop} scale={MODEL_SCALE_2[i] * (1 + 0.18 * lit)} lit={lit} spin={0.4}><StarbucksModel kind={item.kind} /></Stand>
    </React.Fragment>;
  })}
</>;

export const StarbucksOverlay: React.FC<SceneProps> = ({ t }) => <>
  <Card x={540} top={200} width={780} opacity={vis(t, 2.3, 9.8)}>
    <div style={{ fontSize: 44, fontWeight: 500, color: INK.muted }}>Starbucks breakfast</div>
    <div style={{ fontSize: 68, fontWeight: 700, letterSpacing: "-0.03em", lineHeight: 1.05 }}>Protein per 100 kcal</div>
  </Card>
  {STARBUCKS_RANKED.map((item, i) => {
    const top = ROW_TOP + ROW_PITCH * i;
    const per = proteinPer100(item);
    const count = per * ramp(t, ROW_AT[i] + 0.3, ROW_AT[i] + 1.2);
    const winner = i === STARBUCKS_RANKED.length - 1;
    const glow = winner ? winnerGlow(t) : 0;
    return <Card key={item.id} x={640} top={top} width={560} opacity={ramp(t, ROW_AT[i] + 0.1, ROW_AT[i] + 0.45) * (1 - ramp(t, 11.7, 11.95))} lift={30} style={{ textAlign: "left" }}>
      <div style={{ display: "flex", alignItems: "baseline", gap: 12 }}>
        <span style={{ fontSize: 76, fontWeight: 700, letterSpacing: "-0.03em", fontVariantNumeric: "tabular-nums", color: winner && glow > 0.5 ? INK.protein : INK.text }}>{count.toFixed(1)}</span>
        <span style={{ fontSize: 30, fontWeight: 500 }}>g protein / 100 kcal</span>
      </div>
      <div style={{ fontSize: 30, fontWeight: 700, lineHeight: 1.12 }}>{item.name}</div>
      <div style={{ fontSize: 28, fontWeight: 500, color: INK.muted }}>{item.protein} g protein · {item.kcal} kcal</div>
    </Card>;
  })}
</>;

// ============================================================ 3. protein bar

const BAR_FLOOR = { x: 540, y: 930 } as const;
const KCAL_UNIT = 0.0215;
const GAP = 0.12;
const SPLIT_AT = 2.7;
const SOURCE_AT = [3.5, 4.6, 5.7] as const;
const SOURCE_COLOR = { protein: COLORS.protein, carbs: COLORS.carbs, fat: COLORS.fat } as const;
const SOURCE_INK = { protein: INK.protein, carbs: INK.carbs, fat: INK.fat } as const;

/** Slab x-centres (world units from the bar's middle) for the three calorie sources laid end to end. */
const slabLayout = () => {
  const lengths = BAR_SOURCES.map((source) => sourceKcal(source) * KCAL_UNIT);
  const total = lengths.reduce((sum, length) => sum + length, 0) + GAP * (lengths.length - 1);
  let cursor = -total / 2;
  return lengths.map((length) => { const centre = cursor + length / 2; cursor += length + GAP; return { length, centre }; });
};
const SLABS = slabLayout();

const Slab: React.FC<{ length: number; color: string; lit: number }> = ({ length, color, lit }) => {
  const geometry = React.useMemo(() => rounded(length, 1.3, 0.55), [length]);
  React.useEffect(() => () => geometry.dispose(), [geometry]);
  return <mesh geometry={geometry} rotation={[-Math.PI / 2, 0, 0]} position={[0, 0.375 + 0.2 * lit, 0]} castShadow receiveShadow>
    <meshStandardMaterial color={color} roughness={0.5} emissive={color} emissiveIntensity={0.03 + 0.1 * lit} envMapIntensity={0.2} />
  </mesh>;
};

export const ProteinBarScene: React.FC<SceneProps> = ({ t }) => {
  const at = onTable(BAR_FLOOR.x, BAR_FLOOR.y, 0);
  const barIn = Math.min(1.04, pop(t, 0.1, { damping: 11, stiffness: 70 }));
  const barSize = 1.12 * barIn * (1 - ramp(t, SPLIT_AT - 0.1, SPLIT_AT + 0.4));
  return <>
    {barSize > 0.01 && <group position={at} rotation={[0, 0.2 + 0.1 * Math.sin(t * 0.8), 0]} scale={barSize}><ProteinBar /></group>}
    {BAR_SOURCES.map((source, i) => {
      const grow = Math.max(0, pop(t, SPLIT_AT + 0.15 + i * 0.12, { damping: 14, stiffness: 120 }));
      if (grow < 0.01) return null;
      const lit = source.key === "protein" ? 0.4 + 0.6 * bell(t, SOURCE_AT[0] + 0.5, 0.7) + ramp(t, 7.0, 7.5) * 0.6 : bell(t, SOURCE_AT[i] + 0.5, 0.7);
      return <group key={source.key} position={[at[0] + SLABS[i].centre, 0, at[2]]} scale={[grow, grow, grow]}>
        <Slab length={SLABS[i].length} color={SOURCE_COLOR[source.key]} lit={clamp01(lit)} />
      </group>;
    })}
  </>;
};

/** The gauge track inside its 760 px card: 0 to 12 g per 100 kcal across 700 px. */
const GAUGE = { left: 28, width: 700, max: 12, top: 118, height: 34 } as const;
const gaugeX = (value: number) => GAUGE.left + (GAUGE.width * value) / GAUGE.max;

const PX_PER_UNIT = 1 / unitsPerPixel(TABLE, onTable(BAR_FLOOR.x, BAR_FLOOR.y, 0.4));

export const ProteinBarOverlay: React.FC<SceneProps> = ({ t }) => {
  const per = BAR_PROTEIN_PER_100 * ramp(t, 7.1, 7.9);
  const fill = ramp(t, 9.3, 10.2) * BAR_PROTEIN_PER_100;
    return <>
    <Card x={540} top={1090} width={640} opacity={vis(t, 0.8, 2.7)} style={panelStyle}>
      <div style={{ fontSize: 34, fontWeight: 700, color: INK.muted, letterSpacing: "0.06em" }}>PEAK BAR</div>
      <div style={{ fontSize: 56, fontWeight: 700 }}>{PEAK_BAR.kcal} kcal · {PEAK_BAR.protein} g protein</div>
    </Card>
    {BAR_SOURCES.map((source, i) => {
      const w = Math.max(SLABS[i].length * PX_PER_UNIT - 8, 190);
      const x = 540 + SLABS[i].centre * PX_PER_UNIT;
      return <Card key={source.key} x={x} top={590} width={w} opacity={ramp(t, SOURCE_AT[i], SOURCE_AT[i] + 0.4) * (1 - ramp(t, 6.4, 6.65))}
        style={{ ...panelStyle, padding: "12px 6px 14px" }}>
        <div style={{ fontSize: 34, fontWeight: 700, color: SOURCE_INK[source.key] }}>{source.label}</div>
        <div style={{ fontSize: 30, fontWeight: 500 }}>{source.grams} g × {source.factor}</div>
        <div style={{ fontSize: 44, fontWeight: 700, lineHeight: 1.05, whiteSpace: "nowrap" }}>{sourceKcal(source)} kcal</div>
      </Card>;
    })}
    <Card x={540} top={1080} width={760} opacity={vis(t, 5.9, 7.0)}><span style={{ fontSize: 34, fontWeight: 500, color: INK.muted }}>Labels round, so parts add to 231</span></Card>
    <Card x={540} top={1130} width={760} opacity={vis(t, 7.0, 8.95)} style={panelStyle}>
      <div style={{ fontSize: 40, fontWeight: 500 }}>{PEAK_BAR.protein} g per {PEAK_BAR.kcal} kcal</div>
      <div style={{ display: "flex", justifyContent: "center", alignItems: "baseline", gap: 14 }}>
        <span style={{ fontSize: 40, fontWeight: 500 }}>≈</span>
        <span style={{ fontSize: 112, fontWeight: 700, letterSpacing: "-0.04em", fontVariantNumeric: "tabular-nums", color: INK.protein, lineHeight: 1 }}>{per.toFixed(1)}</span>
        <span style={{ fontSize: 40, fontWeight: 500 }}>g per 100 kcal</span>
      </div>
    </Card>
    <Card x={540} top={1130} width={760} opacity={vis(t, 9.0, 11.0)} style={{ ...panelStyle, height: 262 }}>
      <div style={{ position: "absolute", right: 28, top: 22, fontSize: 38, fontWeight: 700 }}>{HIGH_PROTEIN_PER_100} g = high protein</div>
      <div style={{ position: "absolute", left: GAUGE.left, top: GAUGE.top, width: GAUGE.width, height: GAUGE.height, borderRadius: 18, background: "#2B2F3A" }}>
        <div style={{ position: "absolute", left: 0, top: 0, bottom: 0, width: gaugeX(fill) - GAUGE.left, borderRadius: 18, background: COLORS.protein }} />
      </div>
      <div style={{ position: "absolute", left: gaugeX(HIGH_PROTEIN_PER_100) - 2.5, top: GAUGE.top - 30, width: 5, height: GAUGE.height + 60, background: "#FFFFFF", borderRadius: 3 }} />
      <div style={{ position: "absolute", left: gaugeX(BAR_PROTEIN_PER_100) - 150, top: GAUGE.top + GAUGE.height + 38, width: 300, textAlign: "center", fontSize: 38, fontWeight: 700, color: INK.protein, opacity: ramp(t, 10.0, 10.3) }}>This bar: {BAR_PROTEIN_PER_100.toFixed(1)}</div>
    </Card>
    <Card x={540} top={1425} width={760} opacity={vis(t, 9.6, 11.0)}><span style={{ fontSize: 32, fontWeight: 500, color: INK.muted }}>Rule of thumb, not a label claim</span></Card>
  </>;
};
