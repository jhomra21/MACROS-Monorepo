import React, { useEffect, useLayoutEffect, useMemo } from "react";
import * as THREE from "three";
import { useThree } from "@react-three/fiber";
import { RoomEnvironment } from "three/examples/jsm/environments/RoomEnvironment.js";
import { smooth3, type V3 } from "./three-motion";

const useDisposed = (resource: { dispose(): void }) => useEffect(() => () => resource.dispose(), [resource]);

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
