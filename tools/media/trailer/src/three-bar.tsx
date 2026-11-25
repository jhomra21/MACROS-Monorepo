import React, { useEffect, useMemo } from "react";
import * as THREE from "three";
import { fontFamily } from "./font";
import { mulberry32 } from "./three-motion";

/** A made-up brand: flat navy wrapper, sun-yellow band, cream type. */
export const BAR = { navy: "#16295E", yellow: "#FFC83D", cream: "#FFF3D6", coral: "#FF5A4E", name: "PEAK BAR" } as const;

/** Local layout (px) of the wrapper face the barcode label sits on; shared by the 3D wrapper texture and the phone's viewfinder. */
export const WRAPPER = { width: 1100, height: 420, label: { x: -520, y: -150, w: 330, h: 300 } } as const;

export const drawBarcode = (ctx: CanvasRenderingContext2D, x: number, y: number, w: number, h: number) => {
  const rand = mulberry32(2026);
  ctx.fillStyle = "#fff";
  ctx.fillRect(x, y, w, h);
  ctx.fillStyle = "#0A0A0C";
  const pad = w * 0.1;
  let cursor = x + pad;
  const end = x + w - pad;
  while (cursor < end) {
    const bar = (1 + Math.floor(rand() * 3)) * (w / 150);
    if (cursor + bar > end) break;
    ctx.fillRect(cursor, y + h * 0.12, bar, h * 0.76);
    cursor += bar + (1 + Math.floor(rand() * 3)) * (w / 150);
  }
};

/** The bar's wrapper face as seen by the phone's camera: origin at the wrapper's centre. */
export const drawWrapper = (ctx: CanvasRenderingContext2D) => {
  const { width, height, label } = WRAPPER;
  const x = -width / 2;
  const y = -height / 2;
  ctx.fillStyle = BAR.navy;
  ctx.fillRect(x, y, width, height);
  // Art is mirrored so the barcode label sits at the left end; the name stays readable at the right.
  ctx.save();
  ctx.scale(-1, 1);
  ctx.fillStyle = BAR.yellow;
  ctx.beginPath();
  ctx.moveTo(x, y + height * 0.62);
  ctx.lineTo(x + width * 0.46, y + height * 0.62);
  ctx.lineTo(x + width * 0.41, y + height);
  ctx.lineTo(x, y + height);
  ctx.closePath();
  ctx.fill();
  ctx.fillStyle = BAR.coral;
  ctx.beginPath();
  ctx.moveTo(x + width * 0.04, y + height * 0.52);
  ctx.lineTo(x + width * 0.17, y + height * 0.14);
  ctx.lineTo(x + width * 0.3, y + height * 0.52);
  ctx.closePath();
  ctx.fill();
  ctx.fillStyle = BAR.cream;
  ctx.beginPath();
  ctx.moveTo(x + width * 0.2, y + height * 0.52);
  ctx.lineTo(x + width * 0.31, y + height * 0.24);
  ctx.lineTo(x + width * 0.42, y + height * 0.52);
  ctx.closePath();
  ctx.fill();
  ctx.restore();
  ctx.fillStyle = BAR.navy;
  ctx.font = `700 92px ${fontFamily}`;
  ctx.textAlign = "right";
  ctx.textBaseline = "alphabetic";
  ctx.fillText(BAR.name, width / 2 - 40, height / 2 - 40);
  drawBarcode(ctx, label.x, label.y, label.w, label.h);
};

const useDisposed = (resource: { dispose(): void }) => useEffect(() => () => resource.dispose(), [resource]);

const faceTexture = () => {
  const { width, height } = WRAPPER;
  const canvas = document.createElement("canvas");
  canvas.width = 2200;
  canvas.height = 840;
  const ctx = canvas.getContext("2d");
  if (!ctx) throw new Error("Unable to create a 2D canvas for the bar wrapper");
  ctx.scale(canvas.width / width, canvas.height / height);
  ctx.translate(width / 2, height / 2);
  drawWrapper(ctx);
  const texture = new THREE.CanvasTexture(canvas);
  texture.colorSpace = THREE.SRGBColorSpace;
  texture.anisotropy = 8;
  return texture;
};

const BODY = { w: 4.4, h: 1.7, d: 0.5 };

export const rounded = (w: number, h: number, d: number) => {
  const shape = new THREE.Shape();
  const r = 0.16;
  shape.moveTo(-w / 2 + r, -h / 2);
  shape.lineTo(w / 2 - r, -h / 2);
  shape.quadraticCurveTo(w / 2, -h / 2, w / 2, -h / 2 + r);
  shape.lineTo(w / 2, h / 2 - r);
  shape.quadraticCurveTo(w / 2, h / 2, w / 2 - r, h / 2);
  shape.lineTo(-w / 2 + r, h / 2);
  shape.quadraticCurveTo(-w / 2, h / 2, -w / 2, h / 2 - r);
  shape.lineTo(-w / 2, -h / 2 + r);
  shape.quadraticCurveTo(-w / 2, -h / 2, -w / 2 + r, -h / 2);
  const g = new THREE.ExtrudeGeometry(shape, { depth: d, bevelEnabled: true, bevelThickness: 0.1, bevelSize: 0.08, bevelSegments: 5, curveSegments: 10 });
  g.translate(0, 0, -d / 2);
  return g;
};

/** A crimped wrapper fin: ridges across the bar's width, tapering to the free edge. */
const fin = (side: 1 | -1) => {
  const g = new THREE.PlaneGeometry(0.46, BODY.h * 0.9, 40, 6);
  const p = g.attributes.position;
  for (let i = 0; i < p.count; i++) {
    const u = (p.getX(i) + 0.23) / 0.46;
    const along = side === 1 ? u : 1 - u;
    p.setZ(i, 0.045 * Math.sin(u * 46) * (0.4 + 0.6 * along) - 0.04 * along * along);
    p.setY(i, p.getY(i) * (1 - 0.1 * along) + 0.03 * Math.sin(p.getY(i) * 9 + u * 7));
  }
  g.computeVertexNormals();
  return g;
};

/** A procedural protein bar lying flat: wrapper face up (barcode label on it), crimped fins at both ends. */
export const ProteinBar: React.FC = () => {
  const body = useMemo(() => rounded(BODY.w, BODY.h, BODY.d), []);
  const face = useMemo(faceTexture, []);
  const finA = useMemo(() => fin(1), []);
  const finB = useMemo(() => fin(-1), []);
  [body, face, finA, finB].forEach(useDisposed);
  const top = BODY.d / 2 + 0.1 + 0.004;
  return <group rotation={[-Math.PI / 2, 0, 0]} position={[0, BODY.d / 2 + 0.1, 0]}>
    <mesh geometry={body} castShadow receiveShadow>
      <meshStandardMaterial color={BAR.navy} roughness={0.42} metalness={0.25} envMapIntensity={0.5} />
    </mesh>
    <mesh position={[0, 0, top]} castShadow>
      <planeGeometry args={[BODY.w - 0.1, BODY.h - 0.1]} />
      <meshStandardMaterial map={face} roughness={0.5} metalness={0.1} envMapIntensity={0.4} />
    </mesh>
    <mesh geometry={finA} position={[BODY.w / 2 + 0.2, 0, 0]} castShadow receiveShadow>
      <meshStandardMaterial color="#C9CEDD" roughness={0.38} metalness={0.5} side={THREE.DoubleSide} envMapIntensity={0.6} />
    </mesh>
    <mesh geometry={finB} position={[-BODY.w / 2 - 0.2, 0, 0]} castShadow receiveShadow>
      <meshStandardMaterial color="#C9CEDD" roughness={0.38} metalness={0.5} side={THREE.DoubleSide} envMapIntensity={0.6} />
    </mesh>
  </group>;
};
