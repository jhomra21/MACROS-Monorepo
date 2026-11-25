import { useLayoutEffect, useMemo } from "react";
import * as THREE from "three";
import { fontFamily } from "./font";
import { BAR, WRAPPER, drawWrapper } from "./three-bar";
import { HOME_RINGS } from "./three-screen";
import { lerp, ramp } from "./three-motion";

const { width: W, height: H } = HOME_RINGS;

/** Seconds on the video clock: viewfinder fades in, the reticle locks on, the result card rises, Log is tapped, the screen returns to Today. */
export const SCAN = { in: 3.4, lock: 7.0, card: 7.6, log: 9.4, out: 9.7 } as const;

/** 0 before the viewfinder, 1 while it or the result card is up, 0 again once Today shows. */
export const scanOpacity = (t: number) => ramp(t, SCAN.in, SCAN.in + 0.8) * (1 - ramp(t, SCAN.out, SCAN.out + 0.9));

const easeOut = (u: number) => 1 - (1 - u) ** 3;
const GREEN = "#30D158";
const MACRO = { protein: "#3B82F0", carbs: "#F3962E", fat: "#F25186" } as const;

const roundRect = (ctx: CanvasRenderingContext2D, x: number, y: number, w: number, h: number, r: number) => {
  ctx.beginPath();
  ctx.roundRect(x, y, w, h, r);
};

const statusBar = (ctx: CanvasRenderingContext2D) => {
  ctx.fillStyle = "#fff";
  ctx.textAlign = "center";
  ctx.textBaseline = "middle";
  ctx.font = `700 56px ${fontFamily}`;
  ctx.fillText("9:41", 265, 98);
  for (let i = 0; i < 4; i++) ctx.fillRect(950 + i * 24, 112 - (i + 1) * 12, 14, (i + 1) * 12);
  roundRect(ctx, 1075, 76, 112, 52, 16);
  ctx.fillStyle = GREEN;
  ctx.fill();
};

const viewfinder = (ctx: CanvasRenderingContext2D, t: number) => {
  const sky = ctx.createLinearGradient(0, 0, 0, H);
  sky.addColorStop(0, "#17120f");
  sky.addColorStop(0.55, "#2c2018");
  sky.addColorStop(1, "#4d3523");
  ctx.fillStyle = sky;
  ctx.fillRect(0, 0, W, H);
  const approach = ramp(t, SCAN.in, SCAN.lock);
  const shake = 1 - ramp(t, SCAN.in + 1.5, SCAN.lock);
  const scale = lerp(0.72, 1.12, approach);
  const labelCx = WRAPPER.label.x + WRAPPER.label.w / 2;
  const target = [W / 2, 1380] as const;
  const wobble = [Math.sin(t * 2.3) * 70 * shake, Math.cos(t * 1.9) * 60 * shake] as const;
  const centre = [lerp(target[0] + 260, target[0], approach) - labelCx * scale + wobble[0], lerp(target[1] + 130, target[1], approach) + wobble[1]] as const;
  ctx.save();
  ctx.translate(centre[0], centre[1]);
  ctx.scale(scale, scale);
  ctx.shadowColor = "rgba(0,0,0,0.55)";
  ctx.shadowBlur = 60;
  ctx.shadowOffsetY = 40;
  drawWrapper(ctx);
  ctx.restore();
  // Reticle: roams wide, then shrinks onto the barcode label and turns green.
  const lx = centre[0] + labelCx * scale;
  const ly = centre[1];
  const lock = easeOut(ramp(t, SCAN.lock - 0.9, SCAN.lock));
  const rw = lerp(760, WRAPPER.label.w * scale + 90, lock);
  const rh = lerp(560, WRAPPER.label.h * scale + 90, lock);
  const cx = lerp(W / 2 + Math.sin(t * 1.7) * 60, lx, lock);
  const cy = lerp(1380 + Math.cos(t * 1.4) * 50, ly, lock);
  const locked = t >= SCAN.lock;
  const color = locked ? GREEN : "#fff";
  ctx.strokeStyle = color;
  ctx.lineWidth = 16;
  ctx.lineCap = "round";
  const arm = 100;
  for (const [sx, sy] of [[-1, -1], [1, -1], [1, 1], [-1, 1]] as const) {
    const px = cx + (sx * rw) / 2;
    const py = cy + (sy * rh) / 2;
    ctx.beginPath();
    ctx.moveTo(px - sx * arm, py);
    ctx.lineTo(px, py);
    ctx.lineTo(px, py - sy * arm);
    ctx.stroke();
  }
  if (!locked && t > SCAN.in + 0.9) {
    const sweep = cy + Math.sin(t * 3.4) * (rh / 2 - 30);
    const line = ctx.createLinearGradient(cx - rw / 2, 0, cx + rw / 2, 0);
    line.addColorStop(0, "rgba(255,255,255,0)");
    line.addColorStop(0.5, "rgba(255,255,255,0.95)");
    line.addColorStop(1, "rgba(255,255,255,0)");
    ctx.fillStyle = line;
    ctx.fillRect(cx - rw / 2, sweep - 5, rw, 10);
  }
  // Beep: an expanding ring and a short white flash.
  const beep = (t - SCAN.lock) / 0.7;
  if (beep > 0 && beep < 1) {
    ctx.strokeStyle = `rgba(48,209,88,${1 - beep})`;
    ctx.lineWidth = 14;
    ctx.beginPath();
    ctx.arc(cx, cy, 120 + beep * 700, 0, Math.PI * 2);
    ctx.stroke();
    ctx.fillStyle = `rgba(255,255,255,${0.32 * (1 - beep) ** 2})`;
    ctx.fillRect(0, 0, W, H);
  }
  // Chrome: close button and hint pill.
  ctx.fillStyle = "rgba(60,60,64,0.75)";
  ctx.beginPath();
  ctx.arc(150, 270, 66, 0, Math.PI * 2);
  ctx.fill();
  ctx.strokeStyle = "#fff";
  ctx.lineWidth = 9;
  ctx.beginPath();
  ctx.moveTo(126, 246); ctx.lineTo(174, 294); ctx.moveTo(174, 246); ctx.lineTo(126, 294);
  ctx.stroke();
  roundRect(ctx, 250, 2420, 820, 140, 70);
  ctx.fillStyle = "rgba(40,40,44,0.8)";
  ctx.fill();
  ctx.fillStyle = "#fff";
  ctx.font = `500 50px ${fontFamily}`;
  ctx.textAlign = "center";
  ctx.textBaseline = "middle";
  ctx.fillText(locked ? "Barcode found" : "Point at a barcode", W / 2, 2492);
  statusBar(ctx);
};

const miniRings = (ctx: CanvasRenderingContext2D, cx: number, cy: number) => {
  [[62, MACRO.protein, 0.7], [44, MACRO.carbs, 0.55], [26, MACRO.fat, 0.45]].forEach(([r, color, fill]) => {
    ctx.lineWidth = 15;
    ctx.lineCap = "round";
    ctx.strokeStyle = "#3a3a3c";
    ctx.beginPath(); ctx.arc(cx, cy, r as number, 0, Math.PI * 2); ctx.stroke();
    ctx.strokeStyle = color as string;
    ctx.beginPath(); ctx.arc(cx, cy, r as number, -Math.PI / 2, -Math.PI / 2 + (fill as number) * Math.PI * 2); ctx.stroke();
  });
};

/** The result sheet: name, one hero number (protein), the rest small and dim, then Log. */
const resultCard = (ctx: CanvasRenderingContext2D, t: number) => {
  const rise = easeOut(ramp(t, SCAN.card, SCAN.card + 0.9));
  if (rise <= 0) return;
  ctx.fillStyle = `rgba(0,0,0,${0.5 * rise})`;
  ctx.fillRect(0, 0, W, H);
  const y0 = lerp(H + 40, 560, rise);
  roundRect(ctx, 40, y0, 1240, 1340, 110);
  ctx.fillStyle = "#1C1C1E";
  ctx.fill();
  ctx.strokeStyle = "#2c2c2e";
  ctx.lineWidth = 4;
  ctx.stroke();
  miniRings(ctx, 190, y0 + 170);
  ctx.textAlign = "left";
  ctx.textBaseline = "alphabetic";
  ctx.fillStyle = "#fff";
  ctx.font = `700 76px ${fontFamily}`;
  ctx.fillText(BAR.name, 300, y0 + 168);
  ctx.fillStyle = "#8E8E93";
  ctx.font = `500 46px ${fontFamily}`;
  ctx.fillText("1 bar", 300, y0 + 240);
  ctx.fillStyle = "#38383A";
  ctx.fillRect(100, y0 + 320, 1120, 3);
  // Hero number counts up as the card settles.
  const count = Math.round(20 * ramp(t, SCAN.card + 0.5, SCAN.card + 1.5));
  ctx.fillStyle = MACRO.protein;
  ctx.font = `700 280px ${fontFamily}`;
  ctx.fillText(`${count} g`, 100, y0 + 640);
  ctx.fillStyle = "#8E8E93";
  ctx.font = `500 70px ${fontFamily}`;
  ctx.fillText("protein", 100, y0 + 730);
  ctx.fillStyle = "#636366";
  ctx.font = `500 46px ${fontFamily}`;
  ctx.fillText("Carbs 22 g", 100, y0 + 850);
  ctx.fillText("Fat 7 g", 520, y0 + 850);
  ctx.fillText("210 kcal", 860, y0 + 850);
  ctx.fillStyle = "#EBEBF5";
  ctx.font = `500 54px ${fontFamily}`;
  ctx.fillText("Servings", 100, y0 + 985);
  roundRect(ctx, 830, y0 + 920, 390, 100, 50);
  ctx.fillStyle = "#2c2c2e";
  ctx.fill();
  ctx.fillStyle = "#8E8E93";
  ctx.textAlign = "center";
  ctx.font = `500 58px ${fontFamily}`;
  ctx.fillText("\u2212", 900, y0 + 990);
  ctx.fillStyle = "#fff";
  ctx.fillText("1", 1025, y0 + 990);
  ctx.fillStyle = "#8E8E93";
  ctx.fillText("+", 1150, y0 + 990);
  const press = Math.max(0, 1 - Math.abs(t - SCAN.log - 0.1) / 0.18);
  const s = 1 - 0.04 * press;
  const done = t >= SCAN.log + 0.15;
  ctx.save();
  ctx.translate(660, y0 + 1170);
  ctx.scale(s, s);
  roundRect(ctx, -560, -85, 1120, 170, 85);
  ctx.fillStyle = done ? GREEN : press > 0 ? "#0A62D6" : "#007AFF";
  ctx.fill();
  ctx.fillStyle = "#fff";
  ctx.font = `600 64px ${fontFamily}`;
  ctx.textBaseline = "middle";
  ctx.fillText(done ? "Logged" : "Log", 0, 4);
  ctx.restore();
};

export const drawScan = (ctx: CanvasRenderingContext2D, t: number) => {
  ctx.clearRect(0, 0, W, H);
  viewfinder(ctx, t);
  resultCard(ctx, t);
};

/** A canvas texture redrawn from the clock; null when `enabled` is false. */
export const useScanTexture = (t: number | undefined, anisotropy: number): THREE.Texture | null => {
  const live = useMemo(() => {
    if (t === undefined) return null;
    const canvas = document.createElement("canvas");
    canvas.width = W;
    canvas.height = H;
    const ctx = canvas.getContext("2d");
    if (!ctx) throw new Error("Unable to create a 2D canvas for the scan screen");
    const texture = new THREE.CanvasTexture(canvas);
    texture.colorSpace = THREE.SRGBColorSpace;
    texture.anisotropy = anisotropy;
    return { ctx, texture };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [t === undefined, anisotropy]);
  useLayoutEffect(() => () => live?.texture.dispose(), [live]);
  useLayoutEffect(() => {
    if (!live || t === undefined) return;
    drawScan(live.ctx, t);
    live.texture.needsUpdate = true;
  });
  return live?.texture ?? null;
};
