import React, { useEffect, useMemo } from "react";
import * as THREE from "three";
import { mergeGeometries } from "three/examples/jsm/utils/BufferGeometryUtils.js";
import { mulberry32 } from "./three-motion";

/** Foods and plates sit under a dim environment so the key light and its shadows do the shaping. */
const FOOD_ENV = 0.3;

type V = [number, number, number];

const useDisposed = (resource: { dispose(): void }) => useEffect(() => () => resource.dispose(), [resource]);

const smoothstep = (a: number, b: number, x: number) => {
  const u = Math.min(1, Math.max(0, (x - a) / (b - a)));
  return u * u * (3 - 2 * u);
};

// ---------------------------------------------------------------- procedural noise

const hash3 = (i: number, j: number, k: number) => {
  let h = (Math.imul(i, 374761393) + Math.imul(j, 668265263) + Math.imul(k, 1442695041)) | 0;
  h = Math.imul(h ^ (h >>> 13), 1274126177);
  return ((h ^ (h >>> 16)) >>> 0) / 4294967296;
};

const noise3 = (x: number, y: number, z: number) => {
  const xi = Math.floor(x);
  const yi = Math.floor(y);
  const zi = Math.floor(z);
  const u = smoothstep(0, 1, x - xi);
  const v = smoothstep(0, 1, y - yi);
  const w = smoothstep(0, 1, z - zi);
  const mix = (a: number, b: number, t: number) => a + (b - a) * t;
  const plane = (dz: number) => mix(
    mix(hash3(xi, yi, zi + dz), hash3(xi + 1, yi, zi + dz), u),
    mix(hash3(xi, yi + 1, zi + dz), hash3(xi + 1, yi + 1, zi + dz), u), v);
  return mix(plane(0), plane(1), w);
};

/** Three octaves of value noise, 0..1. */
const fbm = (x: number, y: number, z: number) => noise3(x, y, z) * 0.57 + noise3(x * 2.1, y * 2.1, z * 2.1) * 0.29 + noise3(x * 4.3, y * 4.3, z * 4.3) * 0.14;

let noiseMap: THREE.CanvasTexture | null = null;

/** A tileable soft-noise height map shared by every food: surface bump without a texture file. */
const useNoiseMap = () => useMemo(() => {
  if (noiseMap) return noiseMap;
  const size = 256;
  const canvas = document.createElement("canvas");
  canvas.width = size;
  canvas.height = size;
  const ctx = canvas.getContext("2d");
  if (!ctx) throw new Error("Unable to create a 2D canvas for a food bump map");
  const rand = mulberry32(11);
  ctx.fillStyle = "#808080";
  ctx.fillRect(0, 0, size, size);
  for (const [cells, alpha] of [[16, 1], [48, 0.55], [128, 0.3]] as const) {
    const layer = document.createElement("canvas");
    layer.width = cells;
    layer.height = cells;
    const layerCtx = layer.getContext("2d");
    if (!layerCtx) continue;
    const data = layerCtx.createImageData(cells, cells);
    for (let i = 0; i < cells * cells; i++) { const v = Math.floor(rand() * 255); data.data.set([v, v, v, 255], i * 4); }
    layerCtx.putImageData(data, 0, 0);
    ctx.globalAlpha = alpha * 0.5;
    ctx.imageSmoothingEnabled = true;
    ctx.drawImage(layer, 0, 0, size, size);
  }
  noiseMap = new THREE.CanvasTexture(canvas);
  noiseMap.wrapS = noiseMap.wrapT = THREE.RepeatWrapping;
  return noiseMap;
}, []);

const paint = (geometry: THREE.BufferGeometry, colorAt: (x: number, y: number, z: number, index: number) => THREE.Color) => {
  const position = geometry.attributes.position;
  const colors = new Float32Array(position.count * 3);
  for (let i = 0; i < position.count; i++) {
    const c = colorAt(position.getX(i), position.getY(i), position.getZ(i), i);
    colors.set([c.r, c.g, c.b], i * 3);
  }
  geometry.setAttribute("color", new THREE.BufferAttribute(colors, 3));
  return geometry;
};

// ---------------------------------------------------------------- chicken

const buildChicken = () => {
  const geometry = new THREE.SphereGeometry(1, 96, 60);
  const position = geometry.attributes.position;
  const marks: number[] = [];
  for (let i = 0; i < position.count; i++) {
    const x = position.getX(i);
    const y = position.getY(i);
    const z = position.getZ(i);
    const taper = 1 - 0.34 * smoothstep(-0.2, 1, x);
    const lump = (fbm(x * 2.4 + 3, y * 2.4, z * 2.4) - 0.5) * 0.16 + 0.025 * Math.sin(y * 9 + x * 4);
    // Diagonal sear bars that cut into the top and fade out before the edge.
    const across = Math.sin((x * 0.85 + z * 0.55) * 12.5 + 0.7);
    const mask = (1 - smoothstep(0.55, 0.88, Math.hypot(x, z))) * smoothstep(0.25, 0.5, y);
    const bar = smoothstep(0.62, 0.84, across) * mask;
    marks.push(bar);
    const dent = 1 + lump - bar * 0.05;
    position.setXYZ(i, x * 1.2 * dent, (y > 0 ? y * 0.5 : y * 0.22) * dent, z * 0.8 * taper * dent);
  }
  paint(geometry, (x, y, z, i) => {
    const n = fbm(x * 3.2, y * 3.2 + 5, z * 3.2);
    const c = new THREE.Color("#d89d55").lerp(new THREE.Color("#a96a2c"), n);
    if (y < -0.05) return c.set("#efd2a2").lerp(new THREE.Color("#dcb57b"), n * 0.6);
    c.lerp(new THREE.Color("#8f5426"), smoothstep(0.2, 0.9, y) * 0.5);
    return c.lerp(new THREE.Color("#4e2610"), marks[i] * 0.92);
  });
  geometry.computeVertexNormals();
  return geometry;
};

export const Chicken: React.FC = () => {
  const geometry = useMemo(buildChicken, []);
  const bump = useNoiseMap();
  useDisposed(geometry);
  return <mesh geometry={geometry} position={[0, 0.2, 0]} castShadow receiveShadow>
    <meshStandardMaterial vertexColors roughness={0.72} bumpMap={bump} bumpScale={1.6} envMapIntensity={FOOD_ENV} />
  </mesh>;
};

// ---------------------------------------------------------------- rice

const MOUND = 0.78;

/** Mound height at (x, z): a low dome plus a few soft clumps. */
const moundHeight = (x: number, z: number, clumps: readonly V[]) => {
  const rho = Math.hypot(x, z);
  const dome = 0.56 * Math.sqrt(Math.max(0, 1 - (rho / MOUND) ** 2));
  return dome + clumps.reduce((sum, [cx, cz, h]) => sum + h * Math.exp(-((x - cx) ** 2 + (z - cz) ** 2) / 0.05), 0);
};

export const Rice: React.FC = () => {
  const { grain, dome, matrices, tints } = useMemo(() => {
    const rand = mulberry32(7);
    const clumps: V[] = Array.from({ length: 7 }, () => {
      const a = rand() * Math.PI * 2;
      const r = Math.sqrt(rand()) * 0.5;
      return [Math.cos(a) * r, Math.sin(a) * r, 0.05 + rand() * 0.07] as V;
    });
    const list: THREE.Matrix4[] = [];
    const colors: THREE.Color[] = [];
    const q = new THREE.Quaternion();
    const e = new THREE.Euler();
    const ivory = new THREE.Color("#f6e9c0");
    const cream = new THREE.Color("#e4c98c");
    const place = (x: number, y: number, size: number) => {
      // Grains lie mostly flat along the surface, with a loose spread.
      e.set((rand() - 0.5) * 1.1, rand() * Math.PI * 2, Math.PI / 2 + (rand() - 0.5) * 1.1);
      q.setFromEuler(e);
      list.push(new THREE.Matrix4().compose(new THREE.Vector3(x, y, z0), q, new THREE.Vector3(size, size * (0.9 + rand() * 0.25), size)));
      colors.push(ivory.clone().lerp(cream, rand() ** 1.5));
    };
    let z0 = 0;
    for (let i = 0; i < 1700; i++) {
      const a = rand() * Math.PI * 2;
      const r = Math.sqrt(rand()) * (MOUND - 0.03);
      const x = Math.cos(a) * r;
      z0 = Math.sin(a) * r;
      place(x, moundHeight(x, z0, clumps) * 0.72 + 0.02, 0.85 + rand() * 0.4);
    }
    for (let i = 0; i < 70; i++) {
      const a = rand() * Math.PI * 2;
      const r = MOUND * (0.95 + rand() * 0.3);
      z0 = Math.sin(a) * r;
      place(Math.cos(a) * r, 0.03, 0.9 + rand() * 0.3);
    }
    return {
      grain: new THREE.CapsuleGeometry(0.03, 0.1, 3, 6),
      dome: new THREE.SphereGeometry(MOUND, 40, 24, 0, Math.PI * 2, 0, Math.PI / 2),
      matrices: list,
      tints: colors,
    };
  }, []);
  useDisposed(grain);
  useDisposed(dome);
  return <group>
    <mesh geometry={dome} scale={[1, 0.66, 1]} castShadow receiveShadow>
      <meshStandardMaterial color="#b99a5e" roughness={0.85} envMapIntensity={FOOD_ENV} />
    </mesh>
    <instancedMesh args={[grain, undefined, matrices.length]} castShadow receiveShadow ref={(mesh) => {
      if (!mesh) return;
      matrices.forEach((matrix, i) => { mesh.setMatrixAt(i, matrix); mesh.setColorAt(i, tints[i]); });
      mesh.instanceMatrix.needsUpdate = true;
      if (mesh.instanceColor) mesh.instanceColor.needsUpdate = true;
    }}>
      <meshStandardMaterial roughness={0.62} envMapIntensity={FOOD_ENV} />
    </instancedMesh>
  </group>;
};

// ---------------------------------------------------------------- broccoli

const between = (a: THREE.Vector3, b: THREE.Vector3, radiusA: number, radiusB: number) => {
  const length = a.distanceTo(b);
  const geometry = new THREE.CylinderGeometry(radiusB, radiusA, length, 12, 1);
  const q = new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), b.clone().sub(a).normalize());
  geometry.applyMatrix4(new THREE.Matrix4().compose(a.clone().add(b).multiplyScalar(0.5), q, new THREE.Vector3(1, 1, 1)));
  return paint(geometry, (x, y) => new THREE.Color("#6a9a40").lerp(new THREE.Color("#8db95c"), smoothstep(0, 0.8, 0.8 - y)));
};

/** A bumpy dome of florets: lighter in the crevices, darker green on the tips. */
const floret = (centre: THREE.Vector3, radius: number, seed: number) => {
  const geometry = new THREE.SphereGeometry(1, 26, 18);
  const position = geometry.attributes.position;
  const tip: number[] = [];
  for (let i = 0; i < position.count; i++) {
    const p = new THREE.Vector3(position.getX(i), position.getY(i), position.getZ(i));
    const n = fbm(p.x * 4.2 + seed * 7, p.y * 4.2, p.z * 4.2);
    tip.push(n);
    p.multiplyScalar(radius * (0.82 + n * 0.4)).add(centre);
    position.setXYZ(i, p.x, p.y, p.z);
  }
  return paint(geometry, (x, y, z, i) => new THREE.Color("#4f9a45").lerp(new THREE.Color("#173f1d"), smoothstep(0.38, 0.68, tip[i]))
    .lerp(new THREE.Color("#2c6f32"), 0.25 * (1 - smoothstep(0.1, 0.9, y))));
};

const buildBroccoli = (seed: number) => {
  const rand = mulberry32(seed * 31);
  const parts: THREE.BufferGeometry[] = [];
  const base = new THREE.Vector3(0, 0, 0);
  const fork = new THREE.Vector3(0, 0.42, 0);
  parts.push(between(base, fork, 0.2, 0.13));
  const branches = 5;
  for (let b = 0; b < branches; b++) {
    const angle = (b / branches) * Math.PI * 2 + rand() * 0.5;
    const out = 0.2 + rand() * 0.14;
    const tipPoint = new THREE.Vector3(Math.cos(angle) * out, 0.62 + rand() * 0.14, Math.sin(angle) * out);
    parts.push(between(fork, tipPoint, 0.07, 0.04));
    const radius = 0.2 + rand() * 0.05;
    parts.push(floret(tipPoint.clone().add(new THREE.Vector3(Math.cos(angle) * 0.07, 0.1, Math.sin(angle) * 0.07)), radius, seed + b));
    for (let k = 0; k < 3; k++) {
      const spread = new THREE.Vector3((rand() - 0.5) * 0.3, 0.12 + rand() * 0.14, (rand() - 0.5) * 0.3);
      parts.push(floret(tipPoint.clone().add(spread), 0.1 + rand() * 0.06, seed * 3 + b * 5 + k));
    }
  }
  parts.push(floret(new THREE.Vector3(0, 0.83, 0), 0.24, seed + 40));
  const merged = mergeGeometries(parts, false);
  parts.forEach((part) => part.dispose());
  merged.computeVertexNormals();
  return merged;
};

export const Broccoli: React.FC<{ seed?: number }> = ({ seed = 1 }) => {
  const geometry = useMemo(() => buildBroccoli(seed), [seed]);
  useDisposed(geometry);
  return <mesh geometry={geometry} castShadow receiveShadow>
    <meshStandardMaterial vertexColors roughness={0.78} envMapIntensity={FOOD_ENV} />
  </mesh>;
};

// ---------------------------------------------------------------- avocado

export const Avocado: React.FC = () => {
  const bump = useNoiseMap();
  const { skin, flesh, ring } = useMemo(() => {
    const pear = (geometry: THREE.BufferGeometry) => {
      const position = geometry.attributes.position;
      for (let i = 0; i < position.count; i++) {
        const z = position.getZ(i);
        const narrow = 1 - 0.42 * smoothstep(-0.1, 1, z);
        position.setXYZ(i, position.getX(i) * narrow * 0.78, position.getY(i), z * 1.05);
      }
      geometry.computeVertexNormals();
      return geometry;
    };
    const skinGeometry = new THREE.SphereGeometry(1, 56, 32, 0, Math.PI * 2, Math.PI / 2, Math.PI / 2).scale(1, 0.5, 1);
    paint(skinGeometry, (x, y, z) => new THREE.Color("#1c3516").lerp(new THREE.Color("#2f5222"), fbm(x * 3, y * 3, z * 3)));
    const fleshGeometry = new THREE.RingGeometry(0.0001, 0.97, 56, 10).rotateX(-Math.PI / 2);
    // Pale butter-yellow at the pit grading to green under the skin.
    paint(fleshGeometry, (x, _y, z) => {
      const r = Math.hypot(x, z) / 0.97;
      return new THREE.Color("#f4ec9a").lerp(new THREE.Color("#c7dc6e"), smoothstep(0.25, 0.75, r)).lerp(new THREE.Color("#86b039"), smoothstep(0.78, 1, r));
    });
    return { skin: pear(skinGeometry), flesh: pear(fleshGeometry), ring: pear(new THREE.CircleGeometry(1.0, 56).rotateX(-Math.PI / 2)) };
  }, []);
  [skin, flesh, ring].forEach(useDisposed);
  return <group position={[0, 0.52, 0]}>
    <mesh geometry={skin} castShadow receiveShadow>
      <meshStandardMaterial vertexColors roughness={0.7} bumpMap={bump} bumpScale={2.2} side={THREE.DoubleSide} envMapIntensity={FOOD_ENV} />
    </mesh>
    <mesh geometry={ring} position={[0, 0.002, 0]}>
      <meshStandardMaterial color="#4f7f1c" roughness={0.65} envMapIntensity={FOOD_ENV} />
    </mesh>
    <mesh geometry={flesh} position={[0, 0.006, 0]} scale={[0.9, 1, 0.9]} receiveShadow>
      <meshStandardMaterial vertexColors roughness={0.6} envMapIntensity={FOOD_ENV} />
    </mesh>
    <mesh position={[0, 0.07, -0.2]} scale={[1, 0.92, 1]} castShadow>
      <sphereGeometry args={[0.34, 40, 28]} />
      <meshPhysicalMaterial color="#5c3418" roughness={0.3} clearcoat={0.85} clearcoatRoughness={0.2} envMapIntensity={0.6} />
    </mesh>
  </group>;
};

// ---------------------------------------------------------------- plate

export const PLATE_RADIUS = 2.7;

export const Plate: React.FC = () => {
  const geometry = useMemo(() => {
    const points: THREE.Vector2[] = [];
    const add = (r: number, y: number) => points.push(new THREE.Vector2(r, y));
    add(0.0001, 0.05);
    add(1.2, 0.05);
    for (let i = 1; i <= 8; i++) { const u = i / 8; add(1.2 + 0.95 * u, 0.05 + 0.2 * u * u); }
    for (let i = 1; i <= 8; i++) { const u = i / 8; add(2.15 + 0.5 * u, 0.22 + 0.1 * Math.sin(u * Math.PI * 0.5) ); }
    add(PLATE_RADIUS + 0.06, 0.3);
    add(PLATE_RADIUS + 0.08, 0.26);
    add(PLATE_RADIUS, 0.2);
    add(2.2, 0.08);
    add(1.3, 0.0);
    add(0.0001, 0.0);
    const lathe = new THREE.LatheGeometry(points, 128);
    lathe.computeVertexNormals();
    return lathe;
  }, []);
  useDisposed(geometry);
  return <group>
    <mesh geometry={geometry} castShadow receiveShadow>
      <meshPhysicalMaterial color="#2d333c" roughness={0.38} clearcoat={0.5} clearcoatRoughness={0.3} side={THREE.DoubleSide} envMapIntensity={0.5} />
    </mesh>
    <mesh position={[0, 0.235, 0]} rotation={[Math.PI / 2, 0, 0]}>
      <torusGeometry args={[2.27, 0.012, 8, 160]} />
      <meshStandardMaterial color="#4b5461" roughness={0.5} envMapIntensity={FOOD_ENV} />
    </mesh>
  </group>;
};

// ---------------------------------------------------------------- egg

export const Egg: React.FC = () => {
  const { white, yolk } = useMemo(() => {
    const whiteGeometry = new THREE.SphereGeometry(1, 72, 28);
    const position = whiteGeometry.attributes.position;
    for (let i = 0; i < position.count; i++) {
      const x = position.getX(i);
      const y = position.getY(i);
      const z = position.getZ(i);
      const angle = Math.atan2(z, x);
      const wobble = 1 + 0.1 * Math.sin(angle * 3 + 1) + 0.06 * Math.sin(angle * 5) + 0.04 * Math.sin(angle * 8 + 2);
      // A raised puddle around the yolk that thins to a flat edge.
      const rho = Math.hypot(x, z);
      const puddle = 0.06 + 0.08 * (1 - smoothstep(0.1, 0.9, rho));
      position.setXYZ(i, x * wobble, y > 0 ? y * puddle : y * 0.04, z * wobble * 0.88);
    }
    whiteGeometry.computeVertexNormals();
    paint(whiteGeometry, (x, _y, z) => {
      const rho = Math.hypot(x, z);
      return new THREE.Color("#fdfaf2").lerp(new THREE.Color("#f0e1b8"), smoothstep(0.82, 1, rho) * 0.8);
    });
    const yolkGeometry = new THREE.SphereGeometry(0.34, 40, 28);
    paint(yolkGeometry, (_x, y) => new THREE.Color("#f08d00").lerp(new THREE.Color("#ffc21e"), smoothstep(-0.1, 0.32, y)));
    return { white: whiteGeometry, yolk: yolkGeometry };
  }, []);
  [white, yolk].forEach(useDisposed);
  return <group position={[0, 0.06, 0]}>
    <mesh geometry={white} castShadow receiveShadow>
      <meshStandardMaterial vertexColors roughness={0.5} envMapIntensity={FOOD_ENV} />
    </mesh>
    <mesh geometry={yolk} position={[0.1, 0.09, -0.05]} scale={[1, 0.78, 1]} castShadow>
      <meshPhysicalMaterial vertexColors roughness={0.42} clearcoat={0.35} clearcoatRoughness={0.35} envMapIntensity={0.5} />
    </mesh>
  </group>;
};

export type FoodKind = "chicken" | "rice" | "broccoli" | "avocado" | "egg";

export const FoodModel: React.FC<{ kind: FoodKind; seed?: number }> = ({ kind, seed }) =>
  kind === "chicken" ? <Chicken /> : kind === "rice" ? <Rice /> : kind === "broccoli" ? <Broccoli seed={seed} /> : kind === "egg" ? <Egg /> : <Avocado />;
