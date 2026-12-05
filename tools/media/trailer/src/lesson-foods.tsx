import React, { useMemo } from "react";
import * as THREE from "three";
import { FOOD_ENV, Rice, fbm, paint, smoothstep, useDisposed, useNoiseMap } from "./three-foods";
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

/** A dollop of smooth peanut butter standing on the table, about 0.6 units in radius at scale 1. */
export const PeanutButter: React.FC = () => {
  const dollop = useMemo(buildDollop, []);
  useDisposed(dollop);

  return <mesh geometry={dollop} position={[0, 0.16, 0]} scale={[0.5, 0.5, 0.5]} castShadow receiveShadow>
    <meshPhysicalMaterial vertexColors roughness={0.42} clearcoat={0.35} clearcoatRoughness={0.4} envMapIntensity={0.5} />
  </mesh>;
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

export const lathe = (profile: readonly (readonly [number, number])[], colorAt: (y: number, r: number) => THREE.Color) => {
  const geometry = new THREE.LatheGeometry(profile.map(([r, y]) => new THREE.Vector2(r, y)), 56);
  geometry.computeVertexNormals();

  return paint(geometry, (x, y, z) => colorAt(y, Math.hypot(x, z)));
};

/** The domed top bun shared by the sandwiches and the burger. */
const TOP_BUN: readonly (readonly [number, number])[] = [[0.001, 0], [0.9, 0], [0.99, 0.06], [1.0, 0.2], [0.9, 0.42], [0.55, 0.57], [0.001, 0.62]];

/** A breaded chicken fillet: a flattened, lumpy disc a little wider than the bun, golden with darker crumbs. */
const buildFillet = () => {
  const geometry = new THREE.SphereGeometry(1, 64, 32);
  const position = geometry.attributes.position;

  for (let i = 0; i < position.count; i++) {
    const x = position.getX(i);
    const y = position.getY(i);
    const z = position.getZ(i);
    const lump = 1 + (fbm(x * 3 + 7, y * 3, z * 3) - 0.5) * 0.22;
    position.setXYZ(i, x * 1.12 * lump, y * 0.16 * lump, z * 1.02 * lump);
  }

  geometry.computeVertexNormals();

  return paint(geometry, (x, y, z) => new THREE.Color("#d39a45").lerp(new THREE.Color("#8f531d"), smoothstep(0.35, 0.75, fbm(x * 11, y * 11, z * 11))));
};

export const Sandwich: React.FC<{ filling: "sausage" | "bacon" | "chicken" }> = ({ filling }) => {
  const bump = useNoiseMap();

  const { bottom, top } = useMemo(() => ({
    bottom: lathe([[0.001, 0], [0.88, 0], [0.97, 0.06], [0.99, 0.2], [0.93, 0.28], [0.001, 0.29]],
      (y) => new THREE.Color("#e6c487").lerp(new THREE.Color("#c98d45"), smoothstep(0.05, 0.28, y))),
    top: lathe(TOP_BUN,
      (y, r) => new THREE.Color("#c98a40").lerp(new THREE.Color("#e1ad5e"), smoothstep(0.0, 0.6, y) * 0.5).lerp(new THREE.Color("#a96a2a"), 0.3 * smoothstep(0.5, 1, r))),
  }), []);

  const fillet = useMemo(buildFillet, []);
  [bottom, top, fillet].forEach(useDisposed);
  const cheese = filling === "sausage" ? "#f0a128" : "#efd49a";

  if (filling === "chicken") return <group>
    <mesh geometry={bottom} castShadow receiveShadow><meshStandardMaterial vertexColors roughness={0.7} bumpMap={bump} bumpScale={0.8} envMapIntensity={FOOD_ENV} /></mesh>
    <mesh geometry={fillet} position={[0, 0.43, 0]} castShadow><meshStandardMaterial vertexColors roughness={0.85} envMapIntensity={FOOD_ENV} /></mesh>
    {[0.4, 2.3].map((a) => <mesh key={a} position={[Math.cos(a) * 0.86, 0.57, Math.sin(a) * 0.86]} castShadow>
      <cylinderGeometry args={[0.26, 0.26, 0.04, 28]} /><meshStandardMaterial color="#76962f" roughness={0.45} envMapIntensity={FOOD_ENV} /></mesh>)}
    <mesh geometry={top} position={[0, 0.6, 0]} castShadow receiveShadow><meshStandardMaterial vertexColors roughness={0.65} bumpMap={bump} bumpScale={0.8} envMapIntensity={FOOD_ENV} /></mesh>
  </group>;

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

// ---------------------------------------------------------------- oatmeal with banana

export const buildBowl = () => lathe([[0.001, 0], [0.5, 0], [0.56, 0.05], [0.9, 0.42], [1.06, 0.66], [1.03, 0.7], [0.97, 0.66], [0.84, 0.45], [0.5, 0.16], [0.001, 0.13]],
  (y) => new THREE.Color("#f4f1ea").lerp(new THREE.Color("#d9d4ca"), smoothstep(0.4, 0, y) * 0.5));

const buildOats = () => {
  const geometry = new THREE.RingGeometry(0.001, 0.95, 64, 24);
  geometry.rotateX(-Math.PI / 2);
  const position = geometry.attributes.position;

  for (let i = 0; i < position.count; i++) {
    const x = position.getX(i);
    const z = position.getZ(i);
    position.setY(i, 0.58 + 0.06 * (1 - Math.hypot(x, z)) + (fbm(x * 6, 2, z * 6) - 0.5) * 0.06);
  }

  geometry.computeVertexNormals();

  return paint(geometry, (x, _y, z) => new THREE.Color("#d2ad74").lerp(new THREE.Color("#9a7041"), fbm(x * 9, 1, z * 9)));
};

const BANANA_SLICES = [[-0.32, 0.05], [0.02, -0.28], [0.3, 0.12], [-0.05, 0.36], [0.42, -0.25]] as const;

export const Oatmeal: React.FC = () => {
  const { bowl, oats } = useMemo(() => ({ bowl: buildBowl(), oats: buildOats() }), []);
  const bump = useNoiseMap();
  [bowl, oats].forEach(useDisposed);

  return <group>
    <mesh geometry={bowl} castShadow receiveShadow><meshStandardMaterial vertexColors roughness={0.35} side={THREE.DoubleSide} envMapIntensity={FOOD_ENV * 2} /></mesh>
    <mesh geometry={oats} receiveShadow><meshStandardMaterial vertexColors roughness={0.8} bumpMap={bump} bumpScale={2} envMapIntensity={FOOD_ENV} /></mesh>
    {BANANA_SLICES.map(([x, z], i) => <mesh key={i} position={[x, 0.66, z]} rotation={[0.12 * (i % 2 ? 1 : -1), 0, 0.1 * i]} castShadow>
      <cylinderGeometry args={[0.17, 0.17, 0.06, 32]} /><meshStandardMaterial color="#f1d77e" roughness={0.5} envMapIntensity={FOOD_ENV} />
    </mesh>)}
  </group>;
};

// ---------------------------------------------------------------- burger and fries

/** Height of the top bun's dome at radius `r`, read off its profile so seeds sit on the crust. */
const bunHeightAt = (r: number) => {
  const dome = [[0.001, 0.62], [0.55, 0.57], [0.9, 0.42], [1.0, 0.2]] as const;
  const i = Math.max(0, dome.findIndex(([radius]) => radius >= r) - 1);
  const [[r0, y0], [r1, y1]] = [dome[i], dome[Math.min(i + 1, dome.length - 1)]];

  return y0 + (y1 - y0) * Math.min(1, Math.max(0, (r - r0) / (r1 - r0)));
};

/** A seared beef patty: a lumpy disc a little wider than the bun, dark brown with charred spots. */
const buildPatty = () => {
  const geometry = new THREE.SphereGeometry(1, 64, 32);
  const position = geometry.attributes.position;

  for (let i = 0; i < position.count; i++) {
    const x = position.getX(i);
    const y = position.getY(i);
    const z = position.getZ(i);
    const lump = 1 + (fbm(x * 4 + 2, y * 4, z * 4) - 0.5) * 0.2;
    position.setXYZ(i, x * 1.06 * lump, y * 0.17 * lump, z * 1.06 * lump);
  }

  geometry.computeVertexNormals();

  return paint(geometry, (x, y, z) => new THREE.Color("#6b3a1f").lerp(new THREE.Color("#2e170b"), smoothstep(0.4, 0.75, fbm(x * 9, y * 9, z * 9))));
};

/** A ruffled lettuce leaf ring peeking out between the bottom bun and the patty. */
const buildLettuce = () => {
  const geometry = new THREE.RingGeometry(0.5, 1.13, 96, 3);
  geometry.rotateX(-Math.PI / 2);
  const position = geometry.attributes.position;

  for (let i = 0; i < position.count; i++) {
    const x = position.getX(i);
    const z = position.getZ(i);
    const edge = smoothstep(0.85, 1.13, Math.hypot(x, z));
    position.setY(i, edge * (0.05 * Math.sin(Math.atan2(z, x) * 11) - 0.06));
  }

  geometry.computeVertexNormals();

  return paint(geometry, (x, _y, z) => new THREE.Color("#5f9e2c").lerp(new THREE.Color("#a6cf55"), smoothstep(0.8, 1.1, Math.hypot(x, z))));
};

/** A square cheese slice that droops over the patty at its corners. */
const buildCheese = () => {
  const geometry = new THREE.PlaneGeometry(1.75, 1.75, 28, 28);
  geometry.rotateX(-Math.PI / 2);
  const position = geometry.attributes.position;

  for (let i = 0; i < position.count; i++) position.setY(i, -0.24 * smoothstep(0.95, 1.24, Math.hypot(position.getX(i), position.getZ(i))));

  geometry.computeVertexNormals();

  return geometry;
};

const seedMatrices = () => {
  const rand = mulberry32(31);
  const q = new THREE.Quaternion();

  return Array.from({ length: 44 }, (_, i) => {
    const r = 0.12 + 0.68 * Math.sqrt((i + 0.5) / 44);
    const a = i * 2.399963 + rand() * 0.3;
    q.setFromEuler(new THREE.Euler(-0.5 * r, rand() * Math.PI * 2, 0));

    return new THREE.Matrix4().compose(new THREE.Vector3(Math.cos(a) * r, bunHeightAt(r) + 0.005, Math.sin(a) * r), q, new THREE.Vector3(0.032, 0.014, 0.055));
  });
};

export const Burger: React.FC = () => {
  const bump = useNoiseMap();

  const { bottom, top, patty, lettuce, cheese, seed, seeds } = useMemo(() => ({
    bottom: lathe([[0.001, 0], [0.88, 0], [0.97, 0.06], [0.99, 0.2], [0.93, 0.28], [0.001, 0.29]],
      (y) => new THREE.Color("#e8c98d").lerp(new THREE.Color("#c48640"), smoothstep(0.05, 0.28, y))),
    top: lathe(TOP_BUN, (y, r) => new THREE.Color("#b8732e").lerp(new THREE.Color("#d99a4c"), smoothstep(0.0, 0.6, y) * 0.55).lerp(new THREE.Color("#8f531d"), 0.3 * smoothstep(0.5, 1, r))),
    patty: buildPatty(),
    lettuce: buildLettuce(),
    cheese: buildCheese(),
    seed: new THREE.SphereGeometry(1, 10, 8),
    seeds: seedMatrices(),
  }), []);

  [bottom, top, patty, lettuce, cheese, seed].forEach(useDisposed);

  return <group>
    <mesh geometry={bottom} castShadow receiveShadow><meshStandardMaterial vertexColors roughness={0.7} bumpMap={bump} bumpScale={0.8} envMapIntensity={FOOD_ENV} /></mesh>
    <mesh geometry={lettuce} position={[0, 0.31, 0]} castShadow receiveShadow><meshStandardMaterial vertexColors roughness={0.5} side={THREE.DoubleSide} envMapIntensity={FOOD_ENV} /></mesh>
    <mesh geometry={patty} position={[0, 0.44, 0]} castShadow receiveShadow><meshStandardMaterial vertexColors roughness={0.8} bumpMap={bump} bumpScale={2} envMapIntensity={FOOD_ENV} /></mesh>
    <mesh geometry={cheese} position={[0, 0.62, 0]} rotation={[0, Math.PI / 4, 0]} castShadow receiveShadow><meshStandardMaterial color="#f5a623" roughness={0.4} side={THREE.DoubleSide} envMapIntensity={FOOD_ENV} /></mesh>
    <group position={[0, 0.64, 0]}>
      <mesh geometry={top} castShadow receiveShadow><meshPhysicalMaterial vertexColors roughness={0.5} clearcoat={0.3} clearcoatRoughness={0.5} bumpMap={bump} bumpScale={0.6} envMapIntensity={FOOD_ENV} /></mesh>
      <instancedMesh args={[seed, undefined, seeds.length]} ref={instanced(seeds)}><meshStandardMaterial color="#f6e7c1" roughness={0.6} envMapIntensity={FOOD_ENV} /></instancedMesh>
    </group>
  </group>;
};

const fryMatrices = () => {
  const rand = mulberry32(8);
  const q = new THREE.Quaternion();

  return Array.from({ length: 34 }, () => {
    q.setFromEuler(new THREE.Euler((rand() - 0.5) * 0.35, rand() * Math.PI, (rand() - 0.5) * 0.35));
    const length = 1.1 + rand() * 0.45;

    return new THREE.Matrix4().compose(new THREE.Vector3((rand() - 0.5) * 0.66, 0.35 + length / 2, (rand() - 0.5) * 0.3), q, new THREE.Vector3(1, length, 1));
  });
};

/** Golden fries standing in a plain red carton that flares toward its open top. */
export const Fries: React.FC = () => {
  const { carton, fry, fries } = useMemo(() => {
    const box = new THREE.CylinderGeometry(0.62, 0.44, 1.15, 4, 1, true);
    box.rotateY(Math.PI / 4);
    box.scale(1, 1, 0.55);
    box.translate(0, 0.575, 0);
    box.computeVertexNormals();
    const stick = new THREE.BoxGeometry(0.085, 1, 0.085);

    return { carton: box, fry: stick, fries: fryMatrices() };
  }, []);

  [carton, fry].forEach(useDisposed);

  return <group>
    <instancedMesh args={[fry, undefined, fries.length]} castShadow ref={instanced(fries)}><meshStandardMaterial color="#f2bd4f" roughness={0.55} envMapIntensity={FOOD_ENV} /></instancedMesh>
    <mesh geometry={carton} castShadow receiveShadow><meshStandardMaterial color="#d7322a" roughness={0.45} side={THREE.DoubleSide} envMapIntensity={FOOD_ENV * 2} /></mesh>
  </group>;
};

/** An unbranded burger with fries beside and behind it, about 2.6 units wide at scale 1. */
export const BurgerAndFries: React.FC = () => <group>
  <group position={[-0.5, 0, 0.35]}><Burger /></group>
  <group position={[1.05, 0, -0.55]} rotation={[0, -0.35, 0]}><Fries /></group>
</group>;
// ---------------------------------------------------------------- registry

export const SameCalorieModel: React.FC<{ kind: SameCalorieFood["kind"] }> = ({ kind }) =>
  kind === "strawberries" ? <Strawberries /> : kind === "rice" ? <Rice /> : <PeanutButter />;

export const StarbucksModel: React.FC<{ kind: StarbucksItem["kind"] }> = ({ kind }) =>
  kind === "croissant" ? <Croissant /> : kind === "sandwichSausage" ? <Sandwich filling="sausage" /> : kind === "sandwichBacon" ? <Sandwich filling="bacon" /> : kind === "wrap" ? <Wrap /> : <EggBites />;
