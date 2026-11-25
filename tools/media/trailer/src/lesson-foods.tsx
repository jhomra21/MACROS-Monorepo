import React, { useMemo } from "react";
import * as THREE from "three";
import { Avocado, FOOD_ENV, Rice, fbm, paint, smoothstep, useDisposed, useNoiseMap } from "./three-foods";
import { mulberry32 } from "./three-motion";
import type { SameCalorieFood, StarbucksItem } from "./lesson-data";

/** Generic, unbranded food models for the lesson videos. Sizes are in world units; each model sits on y = 0. */

const canvasTexture = (width: number, height: number, draw: (ctx: CanvasRenderingContext2D) => void) => {
  const canvas = document.createElement("canvas");
  canvas.width = width;
  canvas.height = height;
  const ctx = canvas.getContext("2d");
  if (!ctx) throw new Error("Unable to create a 2D canvas for a food texture");
  draw(ctx);
  const texture = new THREE.CanvasTexture(canvas);
  texture.colorSpace = THREE.SRGBColorSpace;
  texture.anisotropy = 8;
  return texture;
};

const instanced = (matrices: readonly THREE.Matrix4[]) => (mesh: THREE.InstancedMesh | null) => {
  if (!mesh) return;
  matrices.forEach((matrix, i) => mesh.setMatrixAt(i, matrix));
  mesh.instanceMatrix.needsUpdate = true;
};

// ---------------------------------------------------------------- strawberries

const berryTexture = () => canvasTexture(512, 256, (ctx) => {
  const rand = mulberry32(5);
  const fill = ctx.createLinearGradient(0, 0, 0, 256);
  fill.addColorStop(0, "#b3101f");
  fill.addColorStop(0.6, "#d8182c");
  fill.addColorStop(1, "#a30d1c");
  ctx.fillStyle = fill;
  ctx.fillRect(0, 0, 512, 256);
  for (let row = 1; row < 11; row++) {
    for (let col = 0; col < 18; col++) {
      const x = (col + (row % 2) * 0.5) * (512 / 18) + (rand() - 0.5) * 4;
      const y = row * (256 / 11);
      ctx.fillStyle = "rgba(110,10,20,0.55)";
      ctx.beginPath(); ctx.ellipse(x, y + 1.5, 6, 8, 0, 0, Math.PI * 2); ctx.fill();
      ctx.fillStyle = "#f1cf63";
      ctx.beginPath(); ctx.ellipse(x, y, 3.2, 5, 0, 0, Math.PI * 2); ctx.fill();
    }
  }
});

const buildBerry = () => {
  const geometry = new THREE.SphereGeometry(1, 36, 26);
  const position = geometry.attributes.position;
  for (let i = 0; i < position.count; i++) {
    const x = position.getX(i);
    const y = position.getY(i);
    const z = position.getZ(i);
    const taper = 1 - 0.58 * smoothstep(0.1, -1, y) ** 1.4;
    const shoulder = 1 + 0.08 * smoothstep(-0.1, 0.8, y);
    position.setXYZ(i, x * taper * shoulder, y * 1.15, z * taper * shoulder);
  }
  geometry.computeVertexNormals();
  return geometry;
};

const buildCalyx = () => {
  const geometry = new THREE.ConeGeometry(0.62, 0.16, 6, 1, true);
  geometry.translate(0, 1.2, 0);
  return geometry;
};

/** A heap of berries, about 1.4 units in radius at scale 1. */
export const Strawberries: React.FC = () => {
  const { berry, calyx, matrices, texture } = useMemo(() => {
    const rand = mulberry32(21);
    const list: THREE.Matrix4[] = [];
    const q = new THREE.Quaternion();
    const e = new THREE.Euler();
    const count = 46;
    for (let i = 0; i < count; i++) {
      const rho = 1.18 * Math.sqrt((i + 0.5) / count);
      const angle = i * 2.399963 + rand() * 0.4;
      const height = 0.2 + 0.78 * (1 - (rho / 1.3) ** 2) ** 0.8 + rand() * 0.12;
      e.set((rand() - 0.5) * 2.2, rand() * Math.PI * 2, (rand() - 0.5) * 2.2);
      q.setFromEuler(e);
      const size = 0.3 + rand() * 0.06;
      list.push(new THREE.Matrix4().compose(new THREE.Vector3(Math.cos(angle) * rho, height, Math.sin(angle) * rho), q, new THREE.Vector3(size, size, size)));
    }
    return { berry: buildBerry(), calyx: buildCalyx(), matrices: list, texture: berryTexture() };
  }, []);
  [berry, calyx, texture].forEach(useDisposed);
  return <group>
    <instancedMesh args={[berry, undefined, matrices.length]} castShadow receiveShadow ref={instanced(matrices)}>
      <meshStandardMaterial map={texture} roughness={0.38} envMapIntensity={0.5} />
    </instancedMesh>
    <instancedMesh args={[calyx, undefined, matrices.length]} castShadow ref={instanced(matrices)}>
      <meshStandardMaterial color="#3f8a2e" roughness={0.6} side={THREE.DoubleSide} envMapIntensity={FOOD_ENV} />
    </instancedMesh>
  </group>;
};

// ---------------------------------------------------------------- peanut butter on a spoon

const buildDollop = () => {
  const geometry = new THREE.SphereGeometry(1, 64, 40);
  const position = geometry.attributes.position;
  for (let i = 0; i < position.count; i++) {
    const x = position.getX(i);
    const y = position.getY(i);
    const z = position.getZ(i);
    const lump = 1 + (fbm(x * 2.4, y * 2.4, z * 2.4) - 0.5) * 0.18;
    const up = Math.max(0, y);
    const peak = 1 + 0.55 * up ** 6;
    position.setXYZ(i, x * lump * 1.12, (y > 0 ? y * peak : y * 0.3) * lump * 0.78, z * lump * 1.25);
  }
  geometry.computeVertexNormals();
  return paint(geometry, (x, y, z) => new THREE.Color("#b97a3d").lerp(new THREE.Color("#d79a58"), smoothstep(-0.2, 0.9, y) * 0.7 + fbm(x * 3, y * 3, z * 3) * 0.2));
};

/** A tablespoon of smooth peanut butter lying on the table, about 2.6 units long. */
export const PeanutButter: React.FC = () => {
  const dollop = useMemo(buildDollop, []);
  const bowl = useMemo(() => new THREE.SphereGeometry(1, 48, 24, 0, Math.PI * 2, Math.PI / 2, Math.PI / 2), []);
  [dollop, bowl].forEach(useDisposed);
  const steel = <meshStandardMaterial color="#cfd3da" metalness={0.9} roughness={0.28} side={THREE.DoubleSide} envMapIntensity={0.9} />;
  return <group rotation={[0, 0.3, 0]}>
    <mesh geometry={bowl} position={[0, 0.2, 0.55]} scale={[0.56, 0.2, 0.78]} castShadow receiveShadow>{steel}</mesh>
    <mesh position={[0, 0.2, -0.95]} rotation={[-0.08, 0, 0]} castShadow>
      <boxGeometry args={[0.15, 0.05, 1.3]} />{steel}
    </mesh>
    <mesh geometry={dollop} position={[0, 0.26, 0.52]} scale={[0.5, 0.5, 0.5]} castShadow receiveShadow>
      <meshPhysicalMaterial vertexColors roughness={0.42} clearcoat={0.35} clearcoatRoughness={0.4} envMapIntensity={0.5} />
    </mesh>
  </group>;
};

// ---------------------------------------------------------------- croissant

const buildCroissant = () => {
  const segments = 72;
  const ring = 26;
  const positions: number[] = [];
  const colors: number[] = [];
  const indices: number[] = [];
  const tint = new THREE.Color();
  for (let i = 0; i <= segments; i++) {
    const u = i / segments;
    const theta = (u - 0.5) * 2.6;
    const centre = new THREE.Vector3(1.15 * Math.sin(theta), 0, 1.15 * (1 - Math.cos(theta)) * 0.9);
    const outward = new THREE.Vector3(Math.sin(theta), 0, -Math.cos(theta));
    const ridge = Math.cos(u * Math.PI * 2 * 6);
    const radius = (0.06 + 0.46 * Math.sin(Math.PI * u) ** 0.7) * (1 + 0.07 * ridge);
    for (let j = 0; j <= ring; j++) {
      const phi = (j / ring) * Math.PI * 2;
      const p = centre.clone().addScaledVector(outward, radius * Math.cos(phi) * 1.05);
      p.y = radius * 0.8 + radius * 0.8 * Math.sin(phi);
      positions.push(p.x, p.y, p.z);
      const top = Math.sin(phi);
      tint.set("#c98235").lerp(new THREE.Color("#e8b865"), 0.45 * (1 - ridge) / 2 + 0.2 * top).lerp(new THREE.Color("#efd29a"), smoothstep(0.1, -0.9, top));
      colors.push(tint.r, tint.g, tint.b);
    }
  }
  for (let i = 0; i < segments; i++) {
    for (let j = 0; j < ring; j++) {
      const a = i * (ring + 1) + j;
      const b = a + 1;
      const c = a + ring + 1;
      indices.push(a, b, c, b, c + 1, c);
    }
  }
  const geometry = new THREE.BufferGeometry();
  geometry.setAttribute("position", new THREE.Float32BufferAttribute(positions, 3));
  geometry.setAttribute("color", new THREE.Float32BufferAttribute(colors, 3));
  geometry.setIndex(indices);
  geometry.computeVertexNormals();
  return geometry;
};

export const Croissant: React.FC = () => {
  const geometry = useMemo(buildCroissant, []);
  const bump = useNoiseMap();
  useDisposed(geometry);
  return <group position={[0, 0, -0.45]}>
    <mesh geometry={geometry} castShadow receiveShadow>
      <meshStandardMaterial vertexColors roughness={0.55} bumpMap={bump} bumpScale={1.2} side={THREE.DoubleSide} envMapIntensity={FOOD_ENV} />
    </mesh>
  </group>;
};

// ---------------------------------------------------------------- breakfast sandwich

const lathe = (profile: readonly (readonly [number, number])[], colorAt: (y: number, r: number) => THREE.Color) => {
  const geometry = new THREE.LatheGeometry(profile.map(([r, y]) => new THREE.Vector2(r, y)), 56);
  geometry.computeVertexNormals();
  return paint(geometry, (x, y, z) => colorAt(y, Math.hypot(x, z)));
};

export const Sandwich: React.FC<{ filling: "sausage" | "bacon" }> = ({ filling }) => {
  const bump = useNoiseMap();
  const { bottom, top } = useMemo(() => ({
    bottom: lathe([[0.001, 0], [0.88, 0], [0.97, 0.06], [0.99, 0.2], [0.93, 0.28], [0.001, 0.29]],
      (y) => new THREE.Color("#e6c487").lerp(new THREE.Color("#c98d45"), smoothstep(0.05, 0.28, y))),
    top: lathe([[0.001, 0], [0.9, 0], [0.99, 0.06], [1.0, 0.2], [0.9, 0.42], [0.55, 0.57], [0.001, 0.62]],
      (y, r) => new THREE.Color("#c98a40").lerp(new THREE.Color("#e1ad5e"), smoothstep(0.0, 0.6, y) * 0.5).lerp(new THREE.Color("#a96a2a"), 0.3 * smoothstep(0.5, 1, r))),
  }), []);
  [bottom, top].forEach(useDisposed);
  const cheese = filling === "sausage" ? "#f0a128" : "#efd49a";
  return <group>
    <mesh geometry={bottom} castShadow receiveShadow><meshStandardMaterial vertexColors roughness={0.7} bumpMap={bump} bumpScale={0.8} envMapIntensity={FOOD_ENV} /></mesh>
    {filling === "sausage"
      ? <mesh position={[0, 0.37, 0]} castShadow><cylinderGeometry args={[0.84, 0.86, 0.15, 48]} /><meshStandardMaterial color="#8a4a2b" roughness={0.65} bumpMap={bump} bumpScale={1.5} envMapIntensity={FOOD_ENV} /></mesh>
      : [-0.42, 0, 0.42].map((z) => <mesh key={z} position={[0.05 * (z > 0 ? 1 : -1), 0.34, z]} rotation={[0, 0.08, 0]} castShadow>
        <boxGeometry args={[1.75, 0.07, 0.3]} /><meshStandardMaterial color="#a03a2b" roughness={0.55} envMapIntensity={FOOD_ENV} /></mesh>)}
    <mesh position={[0, 0.5, 0]} castShadow><cylinderGeometry args={[0.8, 0.84, 0.13, 48]} /><meshStandardMaterial color="#f7ecc2" roughness={0.6} envMapIntensity={FOOD_ENV} /></mesh>
    <mesh position={[0, 0.595, 0]} rotation={[0, Math.PI / 4, 0]} castShadow><boxGeometry args={[1.45, 0.05, 1.45]} /><meshStandardMaterial color={cheese} roughness={0.5} envMapIntensity={FOOD_ENV} /></mesh>
    <mesh geometry={top} position={[0, 0.62, 0]} castShadow receiveShadow><meshStandardMaterial vertexColors roughness={0.65} bumpMap={bump} bumpScale={0.8} envMapIntensity={FOOD_ENV} /></mesh>
  </group>;
};

// ---------------------------------------------------------------- wrap

const wrapCap = () => canvasTexture(256, 256, (ctx) => {
  const rand = mulberry32(9);
  ctx.fillStyle = "#d9b27a";
  ctx.fillRect(0, 0, 256, 256);
  ctx.fillStyle = "#f6f1de";
  ctx.beginPath(); ctx.arc(128, 128, 104, 0, Math.PI * 2); ctx.fill();
  for (let i = 0; i < 26; i++) {
    const a = rand() * Math.PI * 2;
    const r = rand() * 84;
    ctx.fillStyle = i % 3 === 0 ? "#fffdf6" : "#3f8a2e";
    ctx.beginPath(); ctx.ellipse(128 + Math.cos(a) * r, 128 + Math.sin(a) * r, 14 + rand() * 10, 9 + rand() * 7, rand() * 3, 0, Math.PI * 2); ctx.fill();
  }
});

export const Wrap: React.FC = () => {
  const cap = useMemo(wrapCap, []);
  const bump = useNoiseMap();
  useDisposed(cap);
  return <group rotation={[0, -1.0, 0]} position={[0, 0.4, 0]}>
    <mesh rotation={[0, 0, Math.PI / 2]} castShadow receiveShadow>
      <cylinderGeometry args={[0.4, 0.4, 1.6, 48]} />
      <meshStandardMaterial color="#d8b074" roughness={0.75} bumpMap={bump} bumpScale={1.4} envMapIntensity={FOOD_ENV} />
    </mesh>
    <mesh position={[0.802, 0, 0]} rotation={[0, Math.PI / 2, 0]}><circleGeometry args={[0.4, 40]} /><meshStandardMaterial map={cap} roughness={0.7} envMapIntensity={FOOD_ENV} /></mesh>
    <mesh position={[-0.802, 0, 0]} rotation={[0, -Math.PI / 2, 0]}><circleGeometry args={[0.4, 40]} /><meshStandardMaterial color="#c9a062" roughness={0.8} envMapIntensity={FOOD_ENV} /></mesh>
  </group>;
};

// ---------------------------------------------------------------- egg bites

const buildPuck = () => lathe([[0.001, 0], [0.5, 0], [0.56, 0.06], [0.58, 0.28], [0.52, 0.45], [0.3, 0.53], [0.001, 0.55]],
  (y, r) => new THREE.Color("#f6ecc6").lerp(new THREE.Color("#e9d49a"), smoothstep(0.35, 0.55, y) * 0.6 + fbm(r * 3, y * 4, 1) * 0.25));

export const EggBites: React.FC = () => {
  const puck = useMemo(buildPuck, []);
  const flecks = useMemo(() => {
    const rand = mulberry32(14);
    return Array.from({ length: 16 }, (_, i) => ({ a: rand() * Math.PI * 2, r: 0.08 + rand() * 0.36, red: i % 2 === 0, size: 0.04 + rand() * 0.03 }));
  }, []);
  const bump = useNoiseMap();
  useDisposed(puck);
  return <group>
    {([[-0.62, 0.15], [0.62, -0.12]] as const).map(([x, z], index) => <group key={index} position={[x, 0, z]}>
      <mesh geometry={puck} castShadow receiveShadow><meshStandardMaterial vertexColors roughness={0.55} bumpMap={bump} bumpScale={0.9} envMapIntensity={FOOD_ENV} /></mesh>
      {flecks.map((fleck, i) => <mesh key={i} position={[Math.cos(fleck.a + index) * fleck.r, 0.5 + 0.04 * (1 - fleck.r), Math.sin(fleck.a + index) * fleck.r]} scale={[1, 0.45, 1]}>
        <sphereGeometry args={[fleck.size, 10, 8]} /><meshStandardMaterial color={fleck.red ? "#c4281f" : "#3f8a2e"} roughness={0.6} />
      </mesh>)}
    </group>)}
  </group>;
};

// ---------------------------------------------------------------- registry

export const SameCalorieModel: React.FC<{ kind: SameCalorieFood["kind"] }> = ({ kind }) =>
  kind === "strawberries" ? <Strawberries /> : kind === "rice" ? <group scale={1.1}><Rice /></group> : kind === "avocado" ? <group scale={0.8}><Avocado /></group> : <PeanutButter />;

export const StarbucksModel: React.FC<{ kind: StarbucksItem["kind"] }> = ({ kind }) =>
  kind === "croissant" ? <Croissant /> : kind === "sandwichSausage" ? <Sandwich filling="sausage" /> : kind === "sandwichBacon" ? <Sandwich filling="bacon" /> : kind === "wrap" ? <Wrap /> : <EggBites />;
