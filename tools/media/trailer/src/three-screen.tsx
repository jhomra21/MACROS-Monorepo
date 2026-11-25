import { useLayoutEffect, useMemo } from "react";
import * as THREE from "three";
import { fontFamily } from "./font";
import type { V3 } from "./three-motion";

/** Where the Today screen's rings sit in app-home.png (1320 x 2868 px), measured from the screenshot. */
export const HOME_RINGS = { width: 1320, height: 2868, cx: 661.5, cy: 807, outer: 433, thick: 63 } as const;

/** Ring fill and totals the screenshot itself shows (95 of 150 g, 162 of 240 g, 34 of 70 g, 1310 of 2200 kcal). */
export const HOME_FULL: V3 = [95 / 150, 162 / 240, 34 / 70];
const GOALS = [150, 240, 70] as const;
const KCAL_AT_FULL = 1310;

const BG = "#F2F2F7";
const TRACKS = ["#CDDDF5", "#E7CEA7", "#EABECD"] as const;
const GRADIENTS = [["#2668E6", "#66AEFF"], ["#EC820A", "#FFC257"], ["#E73172", "#FF719E"]] as const;
const NUMBER_COLUMNS = [247, 661.5, 1071] as const;

export type LiveRings = { progress: V3; pulse?: V3 };

/** Centre of ring `index`'s stroke at fill `p`, in screenshot pixels: where the arc's head is. */
export const ringHeadPx = (index: number, p: number): [number, number] => {
  const radius = HOME_RINGS.outer - HOME_RINGS.thick * (index + 0.5);
  const angle = Math.min(1, p) * Math.PI * 2;
  return [HOME_RINGS.cx + radius * Math.sin(angle), HOME_RINGS.cy - radius * Math.cos(angle)];
};

const drawRing = (ctx: CanvasRenderingContext2D, index: number, p: number, pulse: number) => {
  const { cx, cy, outer, thick } = HOME_RINGS;
  const radius = outer - thick * (index + 0.5);
  const fill = Math.min(1, p);
  ctx.lineCap = "round";
  ctx.lineWidth = thick * pulse;
  ctx.strokeStyle = TRACKS[index];
  ctx.beginPath();
  ctx.arc(cx, cy, radius, 0, Math.PI * 2);
  ctx.stroke();
  if (fill < 0.004) return;
  const gradient = ctx.createConicGradient(-Math.PI / 2, cx, cy);
  gradient.addColorStop(0, GRADIENTS[index][0]);
  gradient.addColorStop(fill, GRADIENTS[index][1]);
  gradient.addColorStop(1, GRADIENTS[index][1]);
  ctx.strokeStyle = gradient;
  ctx.beginPath();
  ctx.arc(cx, cy, radius, -Math.PI / 2, -Math.PI / 2 + fill * Math.PI * 2, false);
  ctx.stroke();
};

/** Redraws only the ring block and the three macro numbers over the untouched screenshot underneath. */
export const drawHomeRings = (ctx: CanvasRenderingContext2D, { progress, pulse = [1, 1, 1] }: LiveRings) => {
  const { cx, cy } = HOME_RINGS;
  ctx.save();
  ctx.fillStyle = BG;
  ctx.fillRect(170, 345, 980, 915);
  ctx.fillRect(110, 1268, 1100, 98);
  for (const index of [0, 1, 2]) drawRing(ctx, index, progress[index], pulse[index]);
  const ratio = (progress[0] / HOME_FULL[0] + progress[1] / HOME_FULL[1] + progress[2] / HOME_FULL[2]) / 3;
  ctx.textAlign = "center";
  ctx.textBaseline = "middle";
  ctx.fillStyle = "#000";
  ctx.font = `700 124px ${fontFamily}`;
  ctx.fillText(String(Math.min(2200, Math.round(KCAL_AT_FULL * ratio))), cx, 768);
  ctx.fillStyle = "#8A8A8E";
  ctx.font = `500 42px ${fontFamily}`;
  ctx.fillText("of 2200 kcal", cx, 893);
  ctx.fillStyle = "#000";
  ctx.font = `700 62px ${fontFamily}`;
  NUMBER_COLUMNS.forEach((x, index) => ctx.fillText(String(Math.round(GOALS[index] * Math.min(1, progress[index]))), x, 1318));
  ctx.restore();
};

/** The Today screenshot with its rings redrawn live. Returns the base texture untouched when no rings are given. */
export const useLiveHomeTexture = (base: THREE.Texture, rings: LiveRings | undefined, anisotropy: number): THREE.Texture => {
  const enabled = rings !== undefined;
  const live = useMemo(() => {
    if (!enabled) return null;
    const canvas = document.createElement("canvas");
    canvas.width = HOME_RINGS.width;
    canvas.height = HOME_RINGS.height;
    const ctx = canvas.getContext("2d");
    if (!ctx) throw new Error("Unable to create a 2D canvas for the live screen");
    ctx.drawImage(base.image as CanvasImageSource, 0, 0, canvas.width, canvas.height);
    const texture = new THREE.CanvasTexture(canvas);
    texture.colorSpace = THREE.SRGBColorSpace;
    texture.anisotropy = anisotropy;
    texture.minFilter = THREE.LinearMipmapLinearFilter;
    return { ctx, texture };
  }, [enabled, base, anisotropy]);
  useLayoutEffect(() => () => live?.texture.dispose(), [live]);
  useLayoutEffect(() => {
    if (!live || !rings) return;
    drawHomeRings(live.ctx, rings);
    live.texture.needsUpdate = true;
  });
  return live?.texture ?? base;
};
