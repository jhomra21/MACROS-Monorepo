import React, { useEffect, useMemo } from "react";
import { staticFile } from "remotion";
import * as THREE from "three";
import { useLoader } from "@react-three/fiber";
import { COLORS } from "./shots";
import { slabGeometry, roundedRect, type Pose } from "./three-kit";
import type { V3 } from "./three-motion";

export const LABEL = { w: 4.4, h: 6.63, depth: 0.05 };
const FRONT = LABEL.depth / 2 + 0.0015;

type Strip = { u0: number; u1: number; v0: number; v1: number };
/** Crops of the label image (fractions of its width and height, from the top). */
export const STRIPS = {
  heading: { u0: 0, u1: 1, v0: 0, v1: 0.075 },
  serving: { u0: 0, u1: 1, v0: 0.108, v1: 0.152 },
  calories: { u0: 0, u1: 0.7176, v0: 0.156, v1: 0.256 },
} as const satisfies Record<string, Strip>;

export const stripSize = (strip: Strip): [number, number] => [(strip.u1 - strip.u0) * LABEL.w, (strip.v1 - strip.v0) * LABEL.h];
/** Centre of a strip in the card's local space. */
export const stripCentre = (strip: Strip): V3 => [((strip.u0 + strip.u1) / 2 - 0.5) * LABEL.w, (0.5 - (strip.v0 + strip.v1) / 2) * LABEL.h, 0];

const useDisposed = (resource: { dispose(): void }) => useEffect(() => () => resource.dispose(), [resource]);

const useLabelTexture = () => {
  const texture = useLoader(THREE.TextureLoader, staticFile("food/v-wilde-225-label-panel.jpg"));
  return useMemo(() => { texture.colorSpace = THREE.SRGBColorSpace; texture.anisotropy = 16; return texture; }, [texture]);
};

const useStripTexture = (source: THREE.Texture, strip: Strip) => {
  const texture = useMemo(() => {
    const clone = source.clone();
    clone.repeat.set(strip.u1 - strip.u0, strip.v1 - strip.v0);
    clone.offset.set(strip.u0, 1 - strip.v1);
    clone.needsUpdate = true;
    return clone;
  }, [source, strip]);
  useDisposed(texture);
  return texture;
};

const FocusStrip: React.FC<{ source: THREE.Texture; strip: Strip; amount: number; lift: number; outline?: boolean; opacity?: number }> =
  ({ source, strip, amount, lift, outline = true, opacity = 1 }) => {
    const texture = useStripTexture(source, strip);
    const [w, h] = stripSize(strip);
    const [x, y] = stripCentre(strip);
    const z = FRONT + 0.003 + lift * amount;
    if (amount < 0.003) return null;
    return <group position={[x, y, z]}>
      {outline && <mesh position={[0, 0, -0.002]}>
        <planeGeometry args={[w + 0.16, h + 0.16]} />
        <meshBasicMaterial color={COLORS.protein} transparent opacity={amount * opacity} toneMapped={false} />
      </mesh>}
      <mesh>
        <planeGeometry args={[w, h]} />
        <meshBasicMaterial map={texture} transparent opacity={amount * opacity} toneMapped={false} />
      </mesh>
    </group>;
  };

/** The strip on its own, used while it peels off the card and flies. Local origin is the strip's centre. */
export const FlyingStrip: React.FC<{ pose: Pose; opacity: number }> = ({ pose, opacity }) => {
  const source = useLabelTexture();
  const texture = useStripTexture(source, STRIPS.calories);
  const [w, h] = stripSize(STRIPS.calories);
  return <group position={[...pose.position]} rotation={[pose.rotation[0], pose.rotation[1], pose.rotation[2]]} scale={pose.scale}>
    <mesh position={[0, 0, -0.01]} castShadow>
      <planeGeometry args={[w + 0.16, h + 0.16]} />
      <meshBasicMaterial color={COLORS.protein} transparent opacity={opacity} toneMapped={false} side={THREE.DoubleSide} />
    </mesh>
    <mesh>
      <planeGeometry args={[w, h]} />
      <meshBasicMaterial map={texture} transparent opacity={opacity} toneMapped={false} side={THREE.DoubleSide} />
    </mesh>
  </group>;
};

const backTexture = () => {
  const canvas = document.createElement("canvas");
  canvas.width = 924;
  canvas.height = 1392;
  const ctx = canvas.getContext("2d");
  if (!ctx) throw new Error("Unable to create the label back canvas");
  ctx.fillStyle = "#f4efe5";
  ctx.fillRect(0, 0, canvas.width, canvas.height);
  const cx = 462;
  const cy = 620;
  [[250, COLORS.protein, 0.7], [190, COLORS.carbs, 0.8], [130, COLORS.fat, 0.65]].forEach(([r, color, progress]) => {
    ctx.lineWidth = 46;
    ctx.lineCap = "round";
    ctx.strokeStyle = "rgba(0,0,0,0.06)";
    ctx.beginPath();
    ctx.arc(cx, cy, r as number, 0, Math.PI * 2);
    ctx.stroke();
    ctx.strokeStyle = color as string;
    ctx.beginPath();
    ctx.arc(cx, cy, r as number, -Math.PI / 2, -Math.PI / 2 + (progress as number) * Math.PI * 2);
    ctx.stroke();
  });
  ctx.fillStyle = "#0A0A0C";
  ctx.font = "700 96px Inter, sans-serif";
  ctx.textAlign = "center";
  ctx.fillText("MACROS", cx, 1030);
  const texture = new THREE.CanvasTexture(canvas);
  texture.colorSpace = THREE.SRGBColorSpace;
  return texture;
};

/** Real label image on a thin card. Everything but the focused rows is soft; the heading stays crisp. */
export const LabelCard: React.FC<{ pose: Pose; serving: number; calories: number; showCalories?: boolean }> = ({ pose, serving, calories, showCalories = true }) => {
  const source = useLabelTexture();
  const body = useMemo(() => slabGeometry(LABEL.w, LABEL.h, LABEL.depth, 0.2, 0.012), []);
  const soft = useMemo(() => {
    const image = source.image as CanvasImageSource & { width: number; height: number };
    const canvas = document.createElement("canvas");
    canvas.width = image.width;
    canvas.height = image.height;
    const ctx = canvas.getContext("2d");
    if (!ctx) throw new Error("Unable to create the soft label canvas");
    ctx.filter = "blur(10px)";
    ctx.drawImage(image, 0, 0);
    ctx.filter = "none";
    ctx.fillStyle = "rgba(244,239,229,0.22)";
    ctx.fillRect(0, 0, canvas.width, canvas.height);
    const texture = new THREE.CanvasTexture(canvas);
    texture.colorSpace = THREE.SRGBColorSpace;
    texture.anisotropy = 16;
    return texture;
  }, [source]);
  const back = useMemo(backTexture, []);
  const corners = useMemo(() => new THREE.ShapeGeometry(roundedRect(LABEL.w, LABEL.h, 0.2), 16), []);
  [body, soft, back, corners].forEach(useDisposed);
  return <group position={[...pose.position]} rotation={new THREE.Euler(pose.rotation[0], pose.rotation[1], pose.rotation[2], "YXZ")} scale={pose.scale}>
    <mesh geometry={body} castShadow receiveShadow>
      <meshStandardMaterial color="#f1ecdf" roughness={0.6} />
    </mesh>
    <mesh position={[0, 0, FRONT]}>
      <planeGeometry args={[LABEL.w - 0.02, LABEL.h - 0.02]} />
      <meshStandardMaterial map={soft} roughness={0.55} />
    </mesh>
    <mesh position={[0, 0, -FRONT]} rotation={[0, Math.PI, 0]}>
      <planeGeometry args={[LABEL.w - 0.02, LABEL.h - 0.02]} />
      <meshStandardMaterial map={back} roughness={0.6} />
    </mesh>
    <FocusStrip source={source} strip={STRIPS.heading} amount={1} lift={0} outline={false} />
    <FocusStrip source={source} strip={STRIPS.serving} amount={serving} lift={0.16} />
    {showCalories && <FocusStrip source={source} strip={STRIPS.calories} amount={calories} lift={0.16} />}
  </group>;
};
