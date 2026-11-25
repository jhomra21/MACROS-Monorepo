import React, { useEffect, useLayoutEffect, useMemo } from "react";
import { staticFile } from "remotion";
import * as THREE from "three";
import { useLoader, useThree } from "@react-three/fiber";
import { RoomEnvironment } from "three/examples/jsm/environments/RoomEnvironment.js";
import { COLORS } from "./shots";
import { smooth3, type V3 } from "./three-motion";
import { useScanTexture } from "./three-scan-screen";
import { HOME_RINGS, ringHeadPx, useLiveHomeTexture, type LiveRings } from "./three-screen";

export const roundedRect = (w: number, h: number, r: number) => {
  const shape = new THREE.Shape();
  const x = -w / 2;
  const y = -h / 2;
  shape.moveTo(x + r, y);
  shape.lineTo(x + w - r, y);
  shape.absarc(x + w - r, y + r, r, -Math.PI / 2, 0, false);
  shape.lineTo(x + w, y + h - r);
  shape.absarc(x + w - r, y + h - r, r, 0, Math.PI / 2, false);
  shape.lineTo(x + r, y + h);
  shape.absarc(x + r, y + h - r, r, Math.PI / 2, Math.PI, false);
  shape.lineTo(x, y + r);
  shape.absarc(x + r, y + r, r, Math.PI, Math.PI * 1.5, false);
  return shape;
};

/** A rounded slab centred on the origin, front face at +depth/2. */
export const slabGeometry = (w: number, h: number, depth: number, radius: number, bevel: number) => {
  const geometry = new THREE.ExtrudeGeometry(roundedRect(w - 2 * bevel, h - 2 * bevel, radius - bevel), {
    depth: depth - 2 * bevel, bevelEnabled: true, bevelThickness: bevel, bevelSize: bevel, bevelSegments: 6, curveSegments: 24,
  });
  geometry.translate(0, 0, -(depth - 2 * bevel) / 2);
  return geometry;
};

const flatGeometry = (w: number, h: number, r: number) => {
  const geometry = new THREE.ShapeGeometry(roundedRect(w, h, r), 20);
  const position = geometry.attributes.position;
  const uv = geometry.attributes.uv;
  for (let i = 0; i < position.count; i++) uv.setXY(i, position.getX(i) / w + 0.5, position.getY(i) / h + 0.5);
  return geometry;
};

const useDisposed = (resource: { dispose(): void }) => useEffect(() => () => resource.dispose(), [resource]);

const canvasTexture = (size: [number, number], draw: (ctx: CanvasRenderingContext2D, w: number, h: number) => void) => {
  const canvas = document.createElement("canvas");
  canvas.width = size[0];
  canvas.height = size[1];
  const ctx = canvas.getContext("2d");
  if (!ctx) throw new Error("Unable to create a 2D canvas for a 3D texture");
  draw(ctx, size[0], size[1]);
  const texture = new THREE.CanvasTexture(canvas);
  texture.colorSpace = THREE.SRGBColorSpace;
  return texture;
};

// ---------------------------------------------------------------- studio

const FLOOR_FRONT = 40;
const COVE_START = -7;
const COVE_RADIUS = 9;
const WALL_TOP = 38;

/** An infinite cove: floor, curved sweep, wall. Warm light pool and floor alpha (for the faint reflection) are baked into vertex colours. */
const buildCove = () => {
  const profile: (readonly [number, number])[] = [];
  for (let i = 0; i <= 70; i++) profile.push([0, FLOOR_FRONT + (COVE_START - FLOOR_FRONT) * (i / 70)]);
  for (let i = 1; i <= 28; i++) {
    const angle = (i / 28) * (Math.PI / 2);
    profile.push([COVE_RADIUS - COVE_RADIUS * Math.cos(angle), COVE_START - COVE_RADIUS * Math.sin(angle)]);
  }
  for (let i = 1; i <= 16; i++) profile.push([COVE_RADIUS + (WALL_TOP - COVE_RADIUS) * (i / 16), COVE_START - COVE_RADIUS]);
  const columns = 80;
  const half = 52;
  const positions: number[] = [];
  const colors: number[] = [];
  const indices: number[] = [];
  const deep = new THREE.Color("#E87600");
  const light = new THREE.Color("#FFB838");
  const tint = new THREE.Color();
  for (let r = 0; r < profile.length; r++) {
    for (let c = 0; c <= columns; c++) {
      const x = -half + (2 * half * c) / columns;
      const [y, z] = profile[r];
      positions.push(x, y, z);
      const d2 = x * x + (y - 3) ** 2 + (z + 3) ** 2;
      tint.copy(deep).lerp(light, Math.exp(-d2 / 260));
      const floorAlpha = y === 0 ? 1 - 0.06 * Math.exp(-(x * x / 55 + ((z - 1) ** 2) / 110)) : 1;
      colors.push(tint.r, tint.g, tint.b, floorAlpha);
    }
  }
  for (let r = 0; r < profile.length - 1; r++) {
    for (let c = 0; c < columns; c++) {
      const a = r * (columns + 1) + c;
      const b = a + 1;
      const d = a + columns + 1;
      indices.push(a, d, b, b, d, d + 1);
    }
  }
  const geometry = new THREE.BufferGeometry();
  geometry.setAttribute("position", new THREE.Float32BufferAttribute(positions, 3));
  geometry.setAttribute("color", new THREE.Float32BufferAttribute(colors, 4));
  geometry.setIndex(indices);
  return geometry;
};

const Environment: React.FC = () => {
  const { gl, scene } = useThree();
  useEffect(() => {
    const generator = new THREE.PMREMGenerator(gl);
    const target = generator.fromScene(new RoomEnvironment(), 0.04);
    scene.environment = target.texture;
    scene.environmentIntensity = 0.75;
    // Phone and screens opt out of tone mapping (toneMapped={false}) so they stay as designed; foods, plate and tile get a filmic, lower-exposure look.
    gl.toneMapping = THREE.ACESFilmicToneMapping;
    gl.toneMappingExposure = 0.78;
    return () => { scene.environment = null; target.dispose(); generator.dispose(); };
  }, [gl, scene]);
  return null;
};

export const Studio: React.FC = () => {
  const cove = useMemo(buildCove, []);
  useDisposed(cove);
  return <>
    <Environment />
    <hemisphereLight args={["#fff1dc", "#ff9a2a", 0.22]} />
    <directionalLight position={[6, 15, 8]} intensity={2.6} castShadow shadow-mapSize-width={2048} shadow-mapSize-height={2048}
      shadow-camera-left={-12} shadow-camera-right={12} shadow-camera-top={14} shadow-camera-bottom={-10} shadow-camera-near={1} shadow-camera-far={45}
      shadow-bias={-0.0004} shadow-normalBias={0.03} shadow-radius={3} />
    <pointLight position={[-7, 5, -3]} color="#ffb04a" intensity={30} distance={30} />
    <pointLight position={[7, 3, 6]} color="#ffe4c4" intensity={10} distance={30} />
    <mesh geometry={cove} renderOrder={-10}>
      <meshBasicMaterial vertexColors transparent side={THREE.DoubleSide} toneMapped={false} />
    </mesh>
    <mesh rotation={[-Math.PI / 2, 0, 0]} position={[0, 0.004, 0]} receiveShadow renderOrder={-9}>
      <planeGeometry args={[70, 70]} />
      <shadowMaterial color="#4a1c00" opacity={0.35} transparent depthWrite={false} />
    </mesh>
  </>;
};

/** Renders the hero objects again mirrored under the floor; the floor's baked alpha lets a faint copy through. */
export const Reflect: React.FC<{ children: React.ReactNode }> = ({ children }) => <>
  {children}
  <group scale={[1, -1, 1]}>{children}</group>
</>;

const radial = (inner: string, outer: string) => canvasTexture([256, 256], (ctx, w, h) => {
  const gradient = ctx.createRadialGradient(w / 2, h / 2, 0, w / 2, h / 2, w / 2);
  gradient.addColorStop(0, inner);
  gradient.addColorStop(1, outer);
  ctx.fillStyle = gradient;
  ctx.fillRect(0, 0, w, h);
});

export const BlobShadow: React.FC<{ position: V3; size: V3 | [number, number, number]; opacity: number }> = ({ position, size, opacity }) => {
  const map = useMemo(() => radial("rgba(60,20,0,0.9)", "rgba(60,20,0,0)"), []);
  useDisposed(map);
  if (opacity <= 0.002) return null;
  return <mesh position={[position[0], 0.02, position[2]]} rotation={[-Math.PI / 2, 0, 0]} scale={[size[0], size[1], 1]} renderOrder={-8}>
    <planeGeometry args={[2, 2]} />
    <meshBasicMaterial map={map} transparent opacity={opacity} depthWrite={false} toneMapped={false} />
  </mesh>;
};

export const Glow: React.FC<{ position: V3; color: string; size: number; opacity: number }> = ({ position, color, size, opacity }) => {
  const map = useMemo(() => radial("rgba(255,255,255,1)", "rgba(255,255,255,0)"), []);
  useDisposed(map);
  if (opacity <= 0.003) return null;
  return <sprite position={position} scale={[size, size, 1]}>
    <spriteMaterial map={map} color={color} transparent opacity={opacity} blending={THREE.AdditiveBlending} depthWrite={false} toneMapped={false} />
  </sprite>;
};

export const CameraRig: React.FC<{ t: number; position: readonly (readonly [number, V3])[]; target: readonly (readonly [number, V3])[]; fov?: number }> =
  ({ t, position, target, fov = 30 }) => {
    const { camera } = useThree();
    useLayoutEffect(() => {
      const perspective = camera as THREE.PerspectiveCamera;
      perspective.fov = fov;
      perspective.position.set(...smooth3(t, position));
      perspective.lookAt(...smooth3(t, target));
      perspective.updateProjectionMatrix();
    });
    return null;
  };

// ---------------------------------------------------------------- phone

export const PHONE = { w: 2.96, h: 6.24, d: 0.36, sw: 2.8, sh: 6.08 };
const ZF = PHONE.d / 2;

export const SCREEN_FILES = {
  home: "screens/app-home.png",
  add: "screens/app-add-food.png",
  scan: "screens/app-scan-details.png",
  history: "screens/app-history.png",
} as const;
export type ScreenKey = keyof typeof SCREEN_FILES;
const SCREEN_ORDER: ScreenKey[] = ["home", "add", "scan", "history"];
export type ScreenMix = Record<ScreenKey, number>;

/** Opacity weights for a cross-fade timeline: the incoming screen fades over the outgoing one (or the outgoing fades off a stacked-lower incoming one). */
export const mixScreens = (t: number, timeline: readonly (readonly [number, ScreenKey])[], fade = 0.45): ScreenMix => {
  const mix: ScreenMix = { home: 0, add: 0, scan: 0, history: 0 };
  let current = timeline[0][1];
  mix[current] = 1;
  for (let i = 1; i < timeline.length; i++) {
    const [at, next] = timeline[i];
    if (t < at) break;
    const u = Math.min(1, (t - at) / fade);
    const e = u * u * (3 - 2 * u);
    if (u >= 1) { mix[current] = 0; mix[next] = 1; current = next; continue; }
    if (SCREEN_ORDER.indexOf(next) > SCREEN_ORDER.indexOf(current)) mix[next] = e;
    else { mix[next] = 1; mix[current] = 1 - e; }
    break;
  }
  return mix;
};

export type Pose = { position: V3; rotation: V3; scale: number };

export const euler = (rotation: V3) => new THREE.Euler(rotation[0], rotation[1], rotation[2], "YXZ");

const useScreenTextures = () => {
  const { gl } = useThree();
  const textures = useLoader(THREE.TextureLoader, SCREEN_ORDER.map((key) => staticFile(SCREEN_FILES[key])));
  return useMemo(() => {
    textures.forEach((texture) => {
      texture.colorSpace = THREE.SRGBColorSpace;
      texture.anisotropy = gl.capabilities.getMaxAnisotropy();
      texture.minFilter = THREE.LinearMipmapLinearFilter;
      texture.magFilter = THREE.LinearFilter;
    });
    return textures;
  }, [textures, gl]);
};

/** A point on the glass in the phone's local space, from a pixel of the 1320 x 2868 screenshot; lifted by `lift` off the surface. */
export const screenLocal = (px: number, py: number, lift = 0.03): V3 =>
  [(px / HOME_RINGS.width - 0.5) * PHONE.sw, (0.5 - py / HOME_RINGS.height) * PHONE.sh, ZF + lift];

/** Local space of where ring `index`'s arc head sits on the Today screen at fill `p`. */
export const ringHeadLocal = (index: number, p: number, lift = 0.03): V3 => screenLocal(...ringHeadPx(index, p), lift);

export const ringCentre = (lift = 0.3): V3 => screenLocal(HOME_RINGS.cx, HOME_RINGS.cy, lift);

export const toWorld = (pose: Pose, local: V3): V3 => {
  const point = new THREE.Vector3(...local).multiplyScalar(pose.scale).applyEuler(euler(pose.rotation));
  return [point.x + pose.position[0], point.y + pose.position[1], point.z + pose.position[2]];
};

export const Phone: React.FC<{ pose: Pose; mix: ScreenMix; wake?: number; rings?: LiveRings; scan?: { t: number; opacity: number }; children?: React.ReactNode }> =
  ({ pose, mix, wake = 1, rings, scan, children }) => {
    const { gl } = useThree();
    const sourceTextures = useScreenTextures();
    const homeTexture = useLiveHomeTexture(sourceTextures[0], rings, gl.capabilities.getMaxAnisotropy());
    const scanTexture = useScanTexture(scan?.t, gl.capabilities.getMaxAnisotropy());
    const textures = useMemo(() => [homeTexture, ...sourceTextures.slice(1)], [homeTexture, sourceTextures]);
    const body = useMemo(() => slabGeometry(PHONE.w, PHONE.h, PHONE.d, 0.46, 0.05), []);
    const bezel = useMemo(() => flatGeometry(PHONE.sw + 0.1, PHONE.sh + 0.1, 0.43), []);
    const screen = useMemo(() => flatGeometry(PHONE.sw, PHONE.sh, 0.4), []);
    const island = useMemo(() => flatGeometry(0.86, 0.25, 0.125), []);
    const glareMap = useMemo(() => canvasTexture([64, 512], (ctx, w, h) => {
      ctx.clearRect(0, 0, w, h);
      const gradient = ctx.createLinearGradient(0, 0, w, 0);
      gradient.addColorStop(0, "rgba(255,255,255,1)");
      gradient.addColorStop(1, "rgba(255,255,255,0)");
      ctx.fillStyle = gradient;
      ctx.fillRect(0, 0, w, h);
    }), []);
    [body, bezel, screen, island, glareMap].forEach(useDisposed);
    const bumpLens = useMemo(() => [[-0.3, 0.3], [-0.3, -0.3], [0.3, 0]] as const, []);
    return <group position={[...pose.position]} rotation={euler(pose.rotation)} scale={pose.scale}>
      <mesh geometry={body} castShadow receiveShadow>
        <meshPhysicalMaterial toneMapped={false} color="#8b8a86" metalness={1} roughness={0.3} clearcoat={0.3} clearcoatRoughness={0.25} envMapIntensity={1.5} />
      </mesh>
      {[[-1, 0.9, 0.5], [-1, 0.2, 0.5], [-1, -0.45, 0.5], [1, 0.55, 0.7]].map(([side, y, len], index) =>
        <mesh key={index} position={[side * (PHONE.w / 2 + 0.012), y + 0.4, 0]}>
          <boxGeometry args={[0.06, len, 0.14]} />
          <meshPhysicalMaterial toneMapped={false} color="#77767a" metalness={1} roughness={0.35} envMapIntensity={1.4} />
        </mesh>)}
      <mesh geometry={bezel} position={[0, 0, ZF + 0.002]}>
        <meshPhysicalMaterial toneMapped={false} color="#050506" roughness={0.18} metalness={0.2} />
      </mesh>
      {SCREEN_ORDER.map((key, index) => mix[key] > 0.002 && <mesh key={key} geometry={screen} position={[0, 0, ZF + 0.006 + index * 0.0007]} renderOrder={index}>
        <meshBasicMaterial map={textures[index]} toneMapped={false} transparent opacity={mix[key] * wake} depthWrite={false} />
      </mesh>)}
      {scan && scanTexture && scan.opacity > 0.002 && <mesh geometry={screen} position={[0, 0, ZF + 0.012]} renderOrder={6}>
        <meshBasicMaterial map={scanTexture} toneMapped={false} transparent opacity={scan.opacity * wake} depthWrite={false} />
      </mesh>}
      <mesh geometry={island} position={[0, PHONE.sh / 2 - 0.22, ZF + 0.012]} renderOrder={10}>
        <meshBasicMaterial color="#020203" toneMapped={false} />
      </mesh>
      <mesh position={[0.28, PHONE.sh / 2 - 0.22, ZF + 0.014]} renderOrder={11}>
        <circleGeometry args={[0.045, 24]} />
        <meshBasicMaterial color="#141a2a" toneMapped={false} />
      </mesh>
      <mesh geometry={screen} position={[0, 0, ZF + 0.02]} renderOrder={12}>
        <meshBasicMaterial map={glareMap} transparent opacity={0.07} blending={THREE.AdditiveBlending} depthWrite={false} toneMapped={false} />
      </mesh>
      <group position={[0, 0, ZF + 0.03]} renderOrder={13}>{children}</group>
      <mesh position={[0, 0, -ZF - 0.004]} rotation={[0, Math.PI, 0]}>
        <planeGeometry args={[PHONE.w - 0.12, PHONE.h - 0.12]} />
        <meshPhysicalMaterial toneMapped={false} color="#2b2c31" roughness={0.15} metalness={0.3} clearcoat={1} />
      </mesh>
      <group position={[-0.55, PHONE.h / 2 - 0.95, -ZF - 0.04]} rotation={[0, Math.PI, 0]}>
        <mesh>
          <boxGeometry args={[1.15, 1.15, 0.07]} />
          <meshPhysicalMaterial toneMapped={false} color="#3a3b41" roughness={0.2} metalness={0.4} clearcoat={0.8} />
        </mesh>
        {bumpLens.map(([x, y], index) => <mesh key={index} position={[x * 0.9, y * 0.9, 0.05]} rotation={[Math.PI / 2, 0, 0]}>
          <cylinderGeometry args={[0.19, 0.19, 0.06, 32]} />
          <meshPhysicalMaterial toneMapped={false} color="#0b0c10" roughness={0.1} metalness={0.9} clearcoat={1} />
        </mesh>)}
      </group>
    </group>;
  };

// ---------------------------------------------------------------- rings

const RING_D = 3;
const LINE = RING_D * 0.08;
const OVERLAP = RING_D * 0.004;
export const ringRadius = (index: number) => (RING_D - index * (LINE * 2 - OVERLAP)) / 2;
export const TILE = 4.2;
const RING_COLORS = [COLORS.protein, COLORS.carbs, COLORS.fat] as const;
const TRACK_COLOR = "#D4D4DA";

const RingArc: React.FC<{ index: number; progress: number; pulse: number }> = ({ index, progress, pulse }) => {
  const radius = ringRadius(index);
  const tube = LINE / 2;
  const arc = Math.max(0.0001, Math.min(1, progress)) * Math.PI * 2;
  const geometry = useMemo(() => new THREE.TorusGeometry(radius, tube * 1.03, 24, Math.max(4, Math.ceil(110 * Math.min(1, progress))), arc), [radius, tube, arc, progress]);
  const track = useMemo(() => new THREE.TorusGeometry(radius, tube, 24, 120), [radius, tube]);
  useDisposed(geometry);
  useDisposed(track);
  const color = RING_COLORS[index];
  // Flat like the app's rings: unlit, exact brand colours, no gloss and no glow.
  const material = <meshBasicMaterial color={color} toneMapped={false} />;
  return <group position={[0, 0, 0.1]} scale={[-pulse, pulse, pulse]} rotation={[0, 0, -Math.PI / 2]}>
    <mesh geometry={track}>
      <meshBasicMaterial color={TRACK_COLOR} toneMapped={false} />
    </mesh>
    {progress > 0.001 && <>
      <mesh geometry={geometry} position={[0, 0, 0.012]}>{material}</mesh>
      <mesh position={[radius, 0, 0.012]}><sphereGeometry args={[tube * 1.03, 24, 16]} />{material}</mesh>
      <mesh position={[radius * Math.cos(arc), radius * Math.sin(arc), 0.012]}><sphereGeometry args={[tube * 1.03, 24, 16]} />{material}</mesh>
    </>}
  </group>;
};

/** The app icon: three concentric thick rings on a light track, on a white rounded tile. */
export const RingsTile: React.FC<{ pose: Pose; progress: V3; pulse?: V3 }> = ({ pose, progress, pulse = [1, 1, 1] }) => {
  const tile = useMemo(() => slabGeometry(TILE, TILE, 0.3, TILE * 0.225, 0.06), []);
  useDisposed(tile);
  return <group position={[...pose.position]} rotation={euler(pose.rotation)} scale={pose.scale}>
    <mesh geometry={tile} castShadow receiveShadow>
      <meshStandardMaterial color="#ececf0" roughness={0.9} metalness={0} envMapIntensity={0.3} toneMapped={false} />
    </mesh>
    <group position={[0, 0, 0.15]}>
      {[0, 1, 2].map((index) => <RingArc key={index} index={index} progress={progress[index]} pulse={pulse[index]} />)}
    </group>
  </group>;
};

/** Where ring `index` has its top (start) point, in the tile's local space. */
export const ringTop = (index: number): V3 => [0, ringRadius(index), 0.32];

export const Ripple: React.FC<{ age: number; color: string; size?: number }> = ({ age, color, size = 1 }) => {
  if (age < 0 || age > 1) return null;
  const scale = (0.15 + age * 1.5) * size;
  return <mesh scale={[scale, scale, 1]}>
    <ringGeometry args={[0.86, 1, 64]} />
    <meshBasicMaterial color={color} transparent opacity={(1 - age) * 0.9} depthWrite={false} toneMapped={false} />
  </mesh>;
};
