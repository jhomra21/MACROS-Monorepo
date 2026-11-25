import React, { Suspense, useCallback, useMemo, useRef, useState } from "react";
import { ThreeCanvas } from "@remotion/three";
import { Video } from "@remotion/media";
import { AbsoluteFill, interpolate, Sequence, spring, staticFile, useCurrentFrame, useRemotionEnvironment, useVideoConfig } from "remotion";
import { EndCard } from "./end-card";
import { COLORS } from "./shots";
import { fontFamily } from "./font";
import { RoundedBoxGeometry } from "three/examples/jsm/geometries/RoundedBoxGeometry.js";
import * as THREE from "three";
import { useFrame, useThree } from "@react-three/fiber";
import { CanvasTexture } from "three";

export type ThreeMarketingVideoProps = { video: string };

type Concept = {
  id: string;
  composition: string;
  durationSeconds: number;
  storySeconds: number;
  headline: string;
  scene: "phone-food" | "label-flip" | "plate-rings";
};

export const THREE_MARKETING_VIDEOS: Concept[] = [
  { id: "food-catch", composition: "Marketing3D1", durationSeconds: 20, storySeconds: 17.5,
    headline: "Your day, in one glance.", scene: "phone-food" },
  { id: "label-flip", composition: "Marketing3D2", durationSeconds: 17.5, storySeconds: 15,
    headline: "Read the serving first.", scene: "label-flip" },
  { id: "plate-to-rings", composition: "Marketing3D3", durationSeconds: 20, storySeconds: 17.5,
    headline: "One plate. Your food log.", scene: "plate-rings" },
];

const PHONE_W = 4.1;
const PHONE_H = 8;
const SCREEN_W = 3.45;
const SCREEN_H = 7.55;
const fps = 30;
const clamp = { extrapolateLeft: "clamp" as const, extrapolateRight: "clamp" as const };

const ScreenMaterial: React.FC = () => {
  const [canvasStuff] = useState(() => {
    const canvas = new OffscreenCanvas(720, 1280);
    const context = canvas.getContext("2d");
    if (!context) throw new Error("Unable to create the 3D phone video texture canvas");
    return { canvas, context, texture: new CanvasTexture(canvas) };
  });
  const { advance, invalidate } = useThree();
  const { isRendering } = useRemotionEnvironment();
  const onVideoFrame = useCallback((frameImage: CanvasImageSource) => {
    canvasStuff.context.clearRect(0, 0, 720, 1280);
    canvasStuff.context.filter = "blur(22px)";
    canvasStuff.context.drawImage(frameImage, 99, 146, 522, 1134, 0, 0, 720, 1280);
    canvasStuff.context.filter = "none";
    canvasStuff.texture.needsUpdate = true;
    if (isRendering) advance(performance.now());
    else invalidate();
  }, [advance, canvasStuff.context, canvasStuff.texture, invalidate, isRendering]);
  return <>
    <Video src={staticFile("sources/macros-demo.mp4")} onVideoFrame={onVideoFrame} muted headless />
    <meshBasicMaterial map={canvasStuff.texture} toneMapped={false} />
  </>;
};

const Phone: React.FC<{ frame: number; scene: Concept["scene"] }> = ({ frame, scene }) => {
  const phone = useRef<THREE.Group>(null);
  const { fps: videoFps } = useVideoConfig();
  const land = spring({ frame: frame - 4, fps: videoFps, config: { damping: 17, stiffness: 92, mass: 0.8 } });

  useFrame(() => {
    if (!phone.current) return;
    const turn = frame / videoFps;
    const spin = scene === "phone-food" ? interpolate(turn, [0, 5.8, 12, 17.5], [-0.36, 0.28, -0.2, -0.36], clamp) :
      scene === "label-flip" ? interpolate(turn, [0, 4, 9, 15], [0.26, -0.2, 0.24, 0.06], clamp) :
        interpolate(turn, [0, 7, 12, 17.5], [-0.12, 0.16, -0.22, -0.12], clamp);
    phone.current.rotation.y = spin;
    phone.current.rotation.x = interpolate(land, [0, 1], [0.12, -0.08], clamp);
    phone.current.position.x = scene === "plate-rings" ? 1.05 : 0;
    phone.current.position.y = interpolate(land, [0, 1], [-0.5, 0], clamp);
    phone.current.position.z = scene === "label-flip" ? 0.15 : -0.25;
  });

  const body = useMemo(() => new RoundedBoxGeometry(PHONE_W, PHONE_H, 0.26, 5, 0.24), []);

  return <group ref={phone} scale={scene === "plate-rings" ? 0.64 : 0.66}>
    <mesh geometry={body} castShadow receiveShadow>
      <meshStandardMaterial color="#101116" metalness={0.78} roughness={0.22} />
    </mesh>
    <mesh position={[0, 0, 0.145]} castShadow>
      <boxGeometry args={[PHONE_W * 0.89, PHONE_H * 0.96, 0.025]} />
      <meshStandardMaterial color="#242832" metalness={0.72} roughness={0.28} />
    </mesh>
    <mesh position={[0, 0, 0.164]}>
      <planeGeometry args={[SCREEN_W, SCREEN_H]} />
      <ScreenMaterial />
    </mesh>
    <mesh position={[0, PHONE_H * 0.455, 0.18]}>
      <capsuleGeometry args={[0.14, 0.26, 4, 8]} />
      <meshStandardMaterial color="#08090c" roughness={0.4} />
    </mesh>
  </group>;
};

const FoodPiece: React.FC<{ index: number; frame: number }> = ({ index, frame }) => {
  const ref = useRef<THREE.Group>(null);
  const color = [COLORS.protein, COLORS.carbs, COLORS.fat][index % 3];
  const begin = 40 + index * 35;
  const progress = spring({ frame: frame - begin, fps, config: { damping: 11 + index, stiffness: 105, mass: 0.62 } });
  const angle = (index / 6) * Math.PI * 2;
  const finalX = Math.cos(angle) * 3.1;
  const finalZ = Math.sin(angle) * 1.8;
  const geometry = useMemo(() => index % 3 === 0 ? new RoundedBoxGeometry(0.95, 0.55, 0.4, 4, 0.12) :
    index % 3 === 1 ? new THREE.CylinderGeometry(0.35, 0.35, 0.9, 24) : new THREE.DodecahedronGeometry(0.52, 1), [index]);
  useFrame(() => {
    if (!ref.current) return;
    ref.current.position.set(interpolate(progress, [0, 1], [finalX * 0.15, finalX], clamp),
      interpolate(progress, [0, 1], [7 - index * 0.2, -1.1 + (index % 2) * 0.65], clamp),
      interpolate(progress, [0, 1], [finalZ - 0.5, finalZ], clamp));
    ref.current.rotation.set(frame / fps * 0.7, frame / fps * 0.9 + index, frame / fps * 0.35);
    ref.current.scale.setScalar(interpolate(progress, [0, 0.12, 1], [0.01, 0.9, 0.72], clamp));
  });
  return <group ref={ref}>
    <mesh geometry={geometry} castShadow>
      <meshStandardMaterial color={color} roughness={0.3} metalness={0.18} />
    </mesh>
  </group>;
};

const RingArc: React.FC<{ index: number; frame: number; radius: number }> = ({ index, frame, radius }) => {
  const ref = useRef<THREE.Mesh>(null);
  const color = [COLORS.protein, COLORS.carbs, COLORS.fat][index];
  const progress = spring({ frame: frame - (150 + index * 22), fps, config: { damping: 16, stiffness: 85 } });
  useFrame(() => {
    if (!ref.current) return;
    ref.current.rotation.z = interpolate(progress, [0, 1], [-Math.PI * 0.78, 0], clamp);
    ref.current.scale.setScalar(interpolate(progress, [0, 1], [0.82, 1], clamp));
  });
  return <mesh ref={ref} position={[index * 1.45 - 1.45, 1.5, -0.9]}>
    <torusGeometry args={[radius, 0.13, 16, 120, Math.PI * 1.88]} />
    <meshStandardMaterial color={color} metalness={0.23} roughness={0.24} emissive={color} emissiveIntensity={0.1} />
  </mesh>;
};

const LabelCard: React.FC<{ frame: number }> = ({ frame }) => {
  const ref = useRef<THREE.Group>(null);
  const enter = spring({ frame: frame - 1, fps, config: { damping: 14, stiffness: 100, mass: 0.7 } });
  useFrame(() => {
    if (!ref.current) return;
    const t = frame / fps;
    ref.current.rotation.y = interpolate(t, [0, 2, 5.5, 9, 15], [0.85, 0.02, -0.95, 0.4, 0.85], clamp);
    ref.current.position.y = interpolate(enter, [0, 1], [1.5, 0.8], clamp);
    ref.current.position.x = interpolate(t, [0, 4, 7, 12, 15], [0, -1.5, 1.35, -1, 0], clamp);
    ref.current.position.z = 1.2;
  });
  const bars = [0.7, 1.1, 0.82, 1.35, 0.62];
  return <group ref={ref}>
    <mesh castShadow receiveShadow>
      <boxGeometry args={[4.4, 3.1, 0.12]} />
      <meshStandardMaterial color="#fffdf8" roughness={0.44} />
    </mesh>
    <mesh position={[-0.05, 0.92, 0.08]}>
      <boxGeometry args={[3.8, 0.14, 0.015]} />
      <meshBasicMaterial color="#121212" />
    </mesh>
    {bars.map((width, index) => <mesh key={index} position={[-1.75 + width / 2, 0.55 - index * 0.37, 0.085]}>
      <boxGeometry args={[width, 0.045, 0.02]} />
      <meshBasicMaterial color={index % 2 ? "#818181" : "#222222"} />
    </mesh>)}
    <mesh position={[0.55, -0.7, 0.09]}>
      <boxGeometry args={[1.8, 0.12, 0.02]} />
      <meshBasicMaterial color="#111111" />
    </mesh>
  </group>;
};

const Plate: React.FC<{ frame: number }> = ({ frame }) => {
  const ref = useRef<THREE.Group>(null);
  const drop = spring({ frame: frame - 2, fps, config: { damping: 8, stiffness: 116, mass: 0.75 } });
  useFrame(() => {
    if (!ref.current) return;
    const t = frame / fps;
    const angle = interpolate(t, [0, 2.8, 8, 13.5, 15, 17.5], [0, -0.26, 0.22, 0.08, -0.12, 0], clamp);
    const scale = interpolate(t, [0, 8, 13.5, 15, 17.5], [0.72, 0.72, 0.16, 0, 0.72], clamp);
    ref.current.rotation.x = interpolate(drop, [0, 1], [0.32, 0.02], clamp) + angle;
    ref.current.rotation.z = interpolate(t, [0, 2.8, 8, 13.5, 15, 17.5], [0, 0.1, -0.18, 0.05, 0.1, 0], clamp);
    ref.current.position.x = -1.48;
    ref.current.position.y = interpolate(drop, [0, 0.82, 1], [5.3, -1.9, -2.1], clamp);
    ref.current.position.z = 0.35;
    ref.current.scale.setScalar(scale);
  });
  return <group ref={ref}>
    <mesh receiveShadow castShadow>
      <cylinderGeometry args={[2.8, 2.8, 0.24, 96]} />
      <meshStandardMaterial color="#f9f7f1" roughness={0.28} />
    </mesh>
    <mesh position={[0, 0.16, 0]}>
      <cylinderGeometry args={[2.3, 2.3, 0.06, 96]} />
      <meshStandardMaterial color="#e6e2d9" roughness={0.34} />
    </mesh>
  </group>;
};

const PlateFoods: React.FC<{ frame: number }> = ({ frame }) => {
  const pieces = [
    { color: COLORS.protein, startX: -0.45, startZ: 0.25 },
    { color: COLORS.carbs, startX: 0.35, startZ: 0.4 },
    { color: COLORS.fat, startX: 0.1, startZ: -0.55 },
  ];
  return <group>
    {pieces.map((piece, index) => <PlateFood key={index} frame={frame} index={index} {...piece} />)}
  </group>;
};

const PlateFood: React.FC<{ frame: number; index: number; color: string; startX: number; startZ: number }> =
  ({ frame, index, color, startX, startZ }) => {
    const ref = useRef<THREE.Mesh>(null);
    const geometry = useMemo(() => index === 0 ? new RoundedBoxGeometry(0.95, 0.5, 0.45, 4, 0.12) :
      index === 1 ? new THREE.CylinderGeometry(0.34, 0.34, 0.8, 24) : new THREE.DodecahedronGeometry(0.48, 1), [index]);
    useFrame(() => {
      if (!ref.current) return;
      const t = frame / fps;
      const fly = interpolate(t, [0, 4.2, 7.5, 14.2, 17.5], [0, 0, 1, 1, 0], clamp);
      const visibility = interpolate(t, [0, 1.2, 4.2, 7.5, 14.2, 17.5], [0, 0.9, 0.9, 0.78, 0.78, 0], clamp);
      const targetX = (index - 1) * 1.42;
      ref.current.position.set(
        interpolate(fly, [0, 1], [-1.48 + startX, targetX], clamp),
        interpolate(fly, [0, 1], [-1.74, 1.52 + index * 0.12], clamp),
        interpolate(fly, [0, 1], [startZ + 0.5, -0.3], clamp),
      );
      ref.current.rotation.set(frame / fps * (1 - fly), frame / fps * 0.7 * (1 - fly), fly * (index - 1) * 0.4);
      ref.current.scale.setScalar(visibility);
    });
    return <mesh ref={ref} geometry={geometry} castShadow>
      <meshStandardMaterial color={color} roughness={0.3} metalness={0.18} />
    </mesh>;
  };

const FoodBurst: React.FC<{ frame: number }> = ({ frame }) => <group>
  {Array.from({ length: 6 }, (_, index) => <FoodPiece key={index} index={index} frame={frame} />)}
</group>;

const Scene: React.FC<{ concept: Concept; frame: number }> = ({ concept, frame }) => {
  const { camera } = useThree();
  useFrame(() => {
    const t = frame / fps;
    camera.position.x = interpolate(t, [0, 7, 13, concept.storySeconds], [0, 0.46, -0.24, 0], clamp);
    camera.position.y = interpolate(t, [0, 6, 12, concept.storySeconds], [0.2, -0.18, 0.25, 0.2], clamp);
    camera.lookAt(0, 0, 0);
  });
  return <>
    <ambientLight intensity={1.05} />
    <directionalLight position={[4, 8, 7]} intensity={2.4} castShadow shadow-mapSize-width={1024} shadow-mapSize-height={1024} />
    <pointLight position={[-5, 2, -4]} color="#ffb34c" intensity={3.8} />
    <pointLight position={[5, -1, 3]} color="#eab8ff" intensity={2.2} />
    <mesh rotation={[-Math.PI / 2, 0, 0]} position={[0, -4.55, 0]} receiveShadow>
      <planeGeometry args={[30, 30]} />
      <meshStandardMaterial color="#c76b16" roughness={0.46} metalness={0.05} />
    </mesh>
    {concept.scene === "phone-food" && <>
      {[0, 1, 2].map((index) => <RingArc key={index} index={index} frame={frame} radius={1.0} />)}
      <Phone frame={frame} scene={concept.scene} />
      <FoodBurst frame={frame} />
    </>}
    {concept.scene === "label-flip" && <>
      <LabelCard frame={frame} />
      <Phone frame={frame} scene={concept.scene} />
    </>}
    {concept.scene === "plate-rings" && <>
      {[0, 1, 2].map((index) => <RingArc key={index} index={index} frame={frame} radius={0.82} />)}
      <Plate frame={frame} />
      <PlateFoods frame={frame} />
      <Phone frame={frame} scene={concept.scene} />
    </>}
  </>;
};

const CopyOverlay: React.FC<{ concept: Concept; frame: number }> = ({ concept, frame }) => {
  const beat = frame / fps;
  const emphasis = interpolate(beat, [0, 0.2, 0.8], [0.88, 1.02, 1], clamp);
  return <AbsoluteFill style={{ pointerEvents: "none", alignItems: "center", color: "#0A0A0C" }}>
    <div style={{ position: "absolute", top: 178, left: 120, width: 780, fontFamily, fontSize: 86, lineHeight: 1.05, fontWeight: 700,
      letterSpacing: "-0.045em", textShadow: "0 2px 12px #ffffff99", transform: `scale(${emphasis})`, transformOrigin: "top center" }}>
      {concept.headline}
    </div>
  </AbsoluteFill>;
};

export const ThreeMarketingVideo: React.FC<ThreeMarketingVideoProps> = ({ video }) => {
  const frame = useCurrentFrame();
  const { width, height } = useVideoConfig();
  const concept = THREE_MARKETING_VIDEOS.find((item) => item.id === video);
  if (!concept) throw new Error(`Unknown 3D marketing video: ${video}`);
  const storyFrames = concept.storySeconds * fps;
  const localFrame = Math.min(frame, storyFrames - 1);
  return <AbsoluteFill style={{ background: "radial-gradient(ellipse at 52% 45%, #ffb72e 0%, #ff9f0a 55%, #ed8200 100%)", overflow: "hidden", fontFamily }}>
    <Sequence from={0} durationInFrames={storyFrames} layout="none">
      <ThreeCanvas width={width} height={height} camera={{ position: [0, 0, 18], fov: 38 }} gl={{ alpha: true, antialias: true }} shadows>
        <Suspense fallback={null}><Scene concept={concept} frame={localFrame} /></Suspense>
      </ThreeCanvas>
      <CopyOverlay concept={concept} frame={localFrame} />
    </Sequence>
    <Sequence from={storyFrames} durationInFrames={2.5 * fps} layout="none">
      <EndCard />
    </Sequence>
  </AbsoluteFill>;
};
