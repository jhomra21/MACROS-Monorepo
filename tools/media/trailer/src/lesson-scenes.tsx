import React from "react";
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

/** `out` goes 0 to 1 as the foods shrink away for the phone, and back as they return. */
type FoodSceneProps = SceneProps & { out: number };

const clamp01 = (v: number) => Math.min(1, Math.max(0, v));

/** Fade in over 0.3 s at `from`, out over 0.25 s ending at `to`. */
const vis = (t: number, from: number, to: number) => ramp(t, from, from + 0.3) * (1 - ramp(t, to - 0.25, to));

/** 1 while `t` is inside [from, to], eased at both ends. */
const active = (t: number, from: number, to: number) => ramp(t, from - 0.1, from + 0.3) * (1 - ramp(t, to - 0.3, to));

/** A food standing on the table: pops in, turns slowly, and lifts a little while `lit` is 1. */
const Stand: React.FC<{ at: V3; t: number; appear: number; scale: number; lit: number; spin?: number; children: React.ReactNode }> = ({ at, t, appear, scale, lit, spin = 0.35, children }) => {
  const grow = Math.max(0, pop(t, appear, { damping: 13, stiffness: 110 }));
  const size = scale * grow * (1 + 0.08 * lit);

  if (size < 0.005) return null;

  return <group position={[at[0], at[1] + 0.22 * lit, at[2]]} rotation={[0, 0.6 + t * spin, 0]} scale={size}>{children}</group>;
};

const Card: React.FC<{ x: number; top: number; width: number; opacity: number; lift?: number; children: React.ReactNode; style?: React.CSSProperties }> = ({ x, top, width, opacity, lift = 18, children, style }) =>
  opacity < 0.01 ? null : <div style={{ position: "absolute", left: x - width / 2, top, width, opacity, transform: `translateY(${(1 - opacity) * lift}px)`, textAlign: "center", color: INK.text, fontFamily, boxSizing: "border-box", ...style }}>{children}</div>;

const panelStyle: React.CSSProperties = { background: "rgba(18,20,27,0.9)", border: "2px solid rgba(255,255,255,0.22)", borderRadius: 28, padding: "16px 12px 18px" };

const Pill: React.FC<{ top: number; opacity: number; children: React.ReactNode; size?: number }> = ({ top, opacity, children, size = 46 }) =>
  <Card x={540} top={top} width={760} opacity={opacity}><span style={{ fontSize: size, fontWeight: 700, letterSpacing: "-0.02em" }}>{children}</span></Card>;

// ============================================================ 1. same 200 calories

/**
 * Sizes follow volume, not just grams. Bulk densities (heaped strawberries ~0.55 g/mL, cooked rice ~0.73, peanut butter ~1.1) put the
 * 625 g, 154 g and 33 g portions at roughly 1130, 210 and 30 mL, so radius goes with the cube root: about 3.4 : 1.8 : 1.
 */
type Slot1 = { x: number; y: number; scale: number; card: { x: number; top: number; width: number } };

const SLOTS_1 = {
  strawberries: { x: 350, y: 790, scale: 1.5, card: { x: 800, top: 650, width: 310 } },
  rice: { x: 330, y: 1175, scale: 1.1, card: { x: 330, top: 1245, width: 380 } },
  peanutButter: { x: 740, y: 1175, scale: 0.75, card: { x: 740, top: 1245, width: 380 } },
} satisfies Record<string, Slot1>;

/** Negative start: the foods are already settled on frame 0, so the quiz question and all three foods are on screen from the first frame. */
const APPEAR_1 = [-3, -3, -3] as const;
/** Each food lifts in turn while the question is up, with no numbers: the grams and the answer wait until CARD_AT. */

const LIT_1 = [1.8, 3.6, 5.4] as const;

const LIT_SECONDS = 1.8;

const CARD_AT = [8.8, 9.3, 9.8] as const;

export const SameCaloriesScene: React.FC<FoodSceneProps> = ({ t, out }) => <>
  {SAME_CALORIE_FOODS.map((food, i) => {
    const slot = SLOTS_1[food.kind];
    const at = onTable(slot.x, slot.y, 0);
    const lit = active(t, LIT_1[i], LIT_1[i] + LIT_SECONDS);

    return <Stand key={food.kind} at={at} t={t} appear={APPEAR_1[i]} scale={slot.scale * (1 - out)} lit={lit} spin={food.kind === "strawberries" ? 0.12 : food.kind === "peanutButter" ? 0 : 0.3}>
      <SameCalorieModel kind={food.kind} />
    </Stand>;
  })}
</>;

export const SameCaloriesOverlay: React.FC<SceneProps> = ({ t }) => <>
  <Pill top={235} opacity={vis(t, 8.8, 10.0)} size={56}>{SAME_KCAL} kcal each</Pill>
  {SAME_CALORIE_FOODS.map((food, i) => {
    const { grams, protein } = sameCaloriePortion(food);
    const { card } = SLOTS_1[food.kind];

    return <Card key={food.kind} x={card.x} top={card.top} width={card.width} opacity={ramp(t, CARD_AT[i], CARD_AT[i] + 0.4) * (1 - ramp(t, 11.7, 11.95))}
      style={{ ...panelStyle, borderColor: "rgba(255,255,255,0.6)" }}>
      <div style={{ fontSize: 40, fontWeight: 700, lineHeight: 1.1 }}>{food.name}</div>
      <div style={{ fontSize: 78, fontWeight: 700, letterSpacing: "-0.03em", lineHeight: 1.05 }}>{grams} g</div>
      <div style={{ fontSize: 36, fontWeight: 500, color: INK.protein }}>{protein} g protein</div>
    </Card>;
  })}
</>;

// ============================================================ 2. Starbucks breakfast ranked by protein per 100 kcal

const ROW_TOP = 470;

const ROW_PITCH = 195;

const ROW_AT = [2.5, 4.0, 5.5, 7.0, 8.5] as const;

/** Models 2 to 5 stand on the table from the hook on, so the frame is never empty; the first row's model would sit behind the hook text. */
const MODEL_AT = [2.5, 0.3, 0.5, 0.7, 0.9] as const;

const MODEL_SCALE_2 = [0.7, 0.6, 0.6, 0.55, 0.55] as const;

const WINNER_AT = 9.5;

const winnerGlow = (t: number) => ramp(t, WINNER_AT, WINNER_AT + 0.4) * (1 - ramp(t, 11.7, 11.95));

const BAR_MAX = 7.5;

export const StarbucksScene: React.FC<SceneProps> = ({ t }) => <>
  {STARBUCKS_RANKED.map((item, i) => {
    const at = onTable(215, ROW_TOP + ROW_PITCH * i + 125, 0);
    const lit = i === STARBUCKS_RANKED.length - 1 ? Math.max(active(t, ROW_AT[i], ROW_AT[i] + 1.3), winnerGlow(t)) : active(t, ROW_AT[i], ROW_AT[i] + 1.3);
    const drop = MODEL_AT[i];
    const fall = Math.abs(1 - pop(t, drop, { damping: 10, stiffness: 90 })) * 3.2;

    return <Stand key={item.id} at={[at[0], at[1] + fall, at[2]]} t={t} appear={drop} scale={MODEL_SCALE_2[i] * (1 + 0.08 * lit)} lit={lit} spin={0.4}><StarbucksModel kind={item.kind} /></Stand>;
  })}
</>;

export const StarbucksOverlay: React.FC<SceneProps> = ({ t }) => <>
  <Card x={540} top={200} width={780} opacity={vis(t, 2.3, 9.8)}>
    <div style={{ fontSize: 50, fontWeight: 500, color: INK.muted }}>Starbucks breakfast</div>
    <div style={{ fontSize: 84, fontWeight: 700, letterSpacing: "-0.04em", lineHeight: 0.98 }}>Protein per 100 kcal</div>
  </Card>
  {STARBUCKS_RANKED.map((item, i) => {
    const top = ROW_TOP + ROW_PITCH * i;
    const per = proteinPer100(item);
    const winner = i === STARBUCKS_RANKED.length - 1;
    const glow = winner ? winnerGlow(t) : 0;
    const appear = ramp(t, ROW_AT[i] + 0.1, ROW_AT[i] + 0.45);
    // The final value shows at once and pops in; it never counts through other values.
    const pulse = Math.max(0, pop(t, ROW_AT[i] + 0.2, { damping: 11, stiffness: 160 }));
    const accent = glow > 0.5 ? INK.protein : INK.text;

    return <div key={item.id} style={{ position: "absolute", left: 130, top: top - 6, width: 810, height: 188, opacity: appear * (1 - ramp(t, 11.7, 11.95)), fontFamily, color: INK.text, boxSizing: "border-box",
      transform: `translateY(${(1 - appear) * 30}px)`, borderRadius: 26, background: `rgba(100,181,255,${0.16 * glow})`, border: `2px solid rgba(100,181,255,${0.9 * glow})` }}>
      <div style={{ position: "absolute", left: 160, top: 6, width: 190, textAlign: "right" }}>
        <div style={{ fontSize: 84, fontWeight: 700, letterSpacing: "-0.04em", lineHeight: 1, fontVariantNumeric: "tabular-nums", color: accent, transform: `scale(${0.7 + 0.3 * pulse})`, transformOrigin: "100% 60%" }}>{per.toFixed(1)}</div>
        <div style={{ fontSize: 26, fontWeight: 500, color: INK.muted }}>g per 100 kcal</div>
      </div>
      <div style={{ position: "absolute", left: 370, top: 6, width: 440 }}>
        <div style={{ fontSize: 40, fontWeight: 700, lineHeight: 1.1, letterSpacing: "-0.02em" }}>{item.name}</div>
        <div style={{ fontSize: 30, fontWeight: 500, color: INK.muted }}>{item.protein} g protein · {item.kcal} kcal</div>
      </div>
      <div style={{ position: "absolute", left: 160, top: 160, width: 640, height: 12, borderRadius: 6, background: "#2B2F3A" }}>
        <div style={{ width: `${Math.min(1, per / BAR_MAX) * 640 * ramp(t, ROW_AT[i] + 0.2, ROW_AT[i] + 0.7)}px`, height: "100%", borderRadius: 6, background: glow > 0.5 ? INK.protein : "#9AA1B2" }} />
      </div>
    </div>;
  })}
</>;

// ============================================================ 3. protein bar

const BAR_FLOOR = { x: 540, y: 880 } as const;

const PX_PER_KCAL = 5.5;

const SLAB_LEFT = 140;

const ROW_Y = [580, 880, 1180] as const;

const CARD_TOP = [475, 775, 1075] as const;

const SPLIT_AT = 2.7;

const SOURCE_AT = [3.5, 4.6, 5.7] as const;

const SOURCE_COLOR = { protein: COLORS.protein, carbs: COLORS.carbs, fat: COLORS.fat } as const;

const SOURCE_INK = { protein: INK.protein, carbs: INK.carbs, fat: INK.fat } as const;

/** From 7.0 s only the protein slab stays; the other two leave to make room for the maths. */
const OTHERS_OUT = 6.9;

const slabs = BAR_SOURCES.map((source, i) => {
  const lengthPx = sourceKcal(source) * PX_PER_KCAL;
  const at = onTable(SLAB_LEFT + lengthPx / 2, ROW_Y[i], 0);

  return { at, length: lengthPx * unitsPerPixel(TABLE, onTable(SLAB_LEFT + lengthPx / 2, ROW_Y[i], 0.5)) };
});

const Slab: React.FC<{ length: number; color: string; lit: number }> = ({ length, color, lit }) => {
  const geometry = React.useMemo(() => rounded(length, 1.6, 0.9), [length]);
  React.useEffect(() => () => geometry.dispose(), [geometry]);

  return <mesh geometry={geometry} rotation={[-Math.PI / 2, 0, 0]} position={[0, 0.55 + 0.15 * lit, 0]} castShadow receiveShadow>
    <meshStandardMaterial color={color} roughness={0.5} emissive={color} emissiveIntensity={0.03 + 0.1 * lit} envMapIntensity={0.2} />
  </mesh>;
};

export const ProteinBarScene: React.FC<FoodSceneProps> = ({ t, out }) => {
  const at = onTable(BAR_FLOOR.x, BAR_FLOOR.y, 0);
  const barIn = Math.min(1.04, pop(t, 0.1, { damping: 11, stiffness: 70 }));
  const barSize = 1.12 * barIn * (1 - ramp(t, SPLIT_AT - 0.1, SPLIT_AT + 0.4)) * (1 - out);

  return <>
    {barSize > 0.01 && <group position={at} rotation={[0, 0.2 + 0.1 * Math.sin(t * 0.8), 0]} scale={barSize}><ProteinBar /></group>}
    {BAR_SOURCES.map((source, i) => {
      const grow = Math.max(0, pop(t, SPLIT_AT + 0.15 + i * 0.12, { damping: 14, stiffness: 120 })) * (i === 0 ? 1 - ramp(t, 10.9, 11.3) : 1 - ramp(t, OTHERS_OUT, OTHERS_OUT + 0.4)) * (1 - out);

      if (grow < 0.01) return null;
      const lit = bell(t, SOURCE_AT[i] + 0.5, 0.7);

      return <group key={source.key} position={slabs[i].at} scale={[grow, grow, grow]}>
        <Slab length={slabs[i].length} color={SOURCE_COLOR[source.key]} lit={clamp01(lit)} />
      </group>;
    })}
  </>;
};

/** The gauge track inside its 760 px card: 0 to 12 g per 100 kcal across 700 px. */
const GAUGE = { left: 28, width: 700, max: 12, top: 150, height: 40 } as const;

const gaugeX = (value: number) => GAUGE.left + (GAUGE.width * value) / GAUGE.max;

const PANEL_TOP = 790;

export const ProteinBarOverlay: React.FC<SceneProps> = ({ t }) => {
  // Values appear whole: the bar is 10.0 g per 100 kcal from the first frame the number is visible.
  const pulse = Math.max(0, pop(t, 7.2, { damping: 11, stiffness: 150 }));
  const fill = ramp(t, 9.3, 9.8) * BAR_PROTEIN_PER_100;

  return <>
    <Card x={540} top={1090} width={780} opacity={vis(t, 0.8, 2.7)} style={panelStyle}>
      <div style={{ fontSize: 38, fontWeight: 700, color: INK.muted, letterSpacing: "0.06em" }}>PROTEIN BAR</div>
      <div style={{ fontSize: 54, fontWeight: 700, whiteSpace: "nowrap" }}>{PEAK_BAR.kcal} kcal · {PEAK_BAR.protein} g protein</div>
    </Card>
    {BAR_SOURCES.map((source, i) => <Card key={source.key} x={765} top={CARD_TOP[i]} width={330}
      opacity={ramp(t, SOURCE_AT[i], SOURCE_AT[i] + 0.4) * (i === 0 ? 1 - ramp(t, 11.0, 11.25) : 1 - ramp(t, 6.4, 6.65))} style={{ ...panelStyle, padding: "12px 6px 14px" }}>
      <div style={{ fontSize: 40, fontWeight: 700, color: SOURCE_INK[source.key], lineHeight: 1.1 }}>{source.label}</div>
      <div style={{ fontSize: 36, fontWeight: 500, lineHeight: 1.1 }}>{source.grams} g × {source.factor}</div>
      <div style={{ fontSize: 74, fontWeight: 700, lineHeight: 1.05, whiteSpace: "nowrap", letterSpacing: "-0.03em" }}>{sourceKcal(source)} kcal</div>
    </Card>)}
    <Card x={540} top={1330} width={800} opacity={vis(t, 5.9, 7.0)}><span style={{ fontSize: 38, fontWeight: 500, color: INK.muted }}>Labels round, so parts add to 223</span></Card>
    <Card x={540} top={PANEL_TOP} width={780} opacity={vis(t, 7.0, 8.95)} style={{ ...panelStyle, padding: "24px 12px 28px" }}>
      <div style={{ fontSize: 48, fontWeight: 500 }}>{PEAK_BAR.protein} g per {PEAK_BAR.kcal} kcal</div>
      <div style={{ fontSize: 150, fontWeight: 700, letterSpacing: "-0.05em", fontVariantNumeric: "tabular-nums", color: INK.protein, lineHeight: 1.05, transform: `scale(${0.7 + 0.3 * pulse})` }}>{BAR_PROTEIN_PER_100.toFixed(1)}</div>
      <div style={{ fontSize: 48, fontWeight: 500 }}>g protein per 100 kcal</div>
    </Card>
    <Card x={540} top={PANEL_TOP} width={780} opacity={vis(t, 9.0, 11.2)} style={{ ...panelStyle, height: 320 }}>
      <div style={{ position: "absolute", right: 30, top: 26, fontSize: 46, fontWeight: 700 }}>{HIGH_PROTEIN_PER_100} g = high protein</div>
      <div style={{ position: "absolute", left: GAUGE.left, top: GAUGE.top, width: GAUGE.width, height: GAUGE.height, borderRadius: 20, background: "#2B2F3A" }}>
        <div style={{ position: "absolute", left: 0, top: 0, bottom: 0, width: gaugeX(fill) - GAUGE.left, borderRadius: 20, background: COLORS.protein }} />
      </div>
      <div style={{ position: "absolute", left: gaugeX(HIGH_PROTEIN_PER_100) - 3, top: GAUGE.top - 34, width: 6, height: GAUGE.height + 68, background: "#FFFFFF", borderRadius: 3 }} />
      <div style={{ position: "absolute", right: 30, top: GAUGE.top + GAUGE.height + 42, fontSize: 48, fontWeight: 700, color: INK.protein, opacity: ramp(t, 9.8, 10.1) }}>This bar: {BAR_PROTEIN_PER_100.toFixed(1)}. Meets it.</div>
    </Card>
    <Card x={540} top={PANEL_TOP + 350} width={800} opacity={vis(t, 9.6, 11.2)}><span style={{ fontSize: 38, fontWeight: 500, color: INK.muted }}>Rule of thumb, not a label claim</span></Card>
  </>;
};
