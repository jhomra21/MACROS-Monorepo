import React, { useEffect, useMemo } from "react";
import * as THREE from "three";
import { mulberry32 } from "./three-motion";

/** Foods and plates sit under a dim environment so the key light and its shadows do the shaping. */
const FOOD_ENV = 0.3;

const useDisposed = (resource: { dispose(): void }) => useEffect(() => () => resource.dispose(), [resource]);

const smoothstep = (a: number, b: number, x: number) => {
  const u = Math.min(1, Math.max(0, (x - a) / (b - a)));
  return u * u * (3 - 2 * u);
};

// ---------------------------------------------------------------- chicken

const buildChicken = () => {
  const geometry = new THREE.SphereGeometry(1, 80, 52);
  const position = geometry.attributes.position;
  const colors = new Float32Array(position.count * 3);
  const base = new THREE.Color();
  const gold = new THREE.Color("#e0a860");
  const brown = new THREE.Color("#c4863e");
  const char = new THREE.Color("#6a3715");
  const under = new THREE.Color("#ecc796");
  for (let i = 0; i < position.count; i++) {
    const x = position.getX(i);
    const y = position.getY(i);
    const z = position.getZ(i);
    const taper = 1 - 0.34 * smoothstep(-0.2, 1, x);
    const bump = 0.045 * Math.sin(x * 7 + z * 3) * Math.sin(z * 5 - x * 2) + 0.03 * Math.sin(y * 9 + x * 4);
    const nx = x * 1.2 * (1 + bump);
    const nz = z * 0.8 * taper * (1 + bump);
    const ny = (y > 0 ? y * 0.5 : y * 0.22) * (1 + bump * 1.5);
    position.setXYZ(i, nx, ny, nz);
    base.copy(gold).lerp(brown, 0.5 + 0.5 * Math.sin(x * 3.1 + z * 4.7));
    if (y < -0.05) base.copy(under);
    else if (y > 0.3) {
      const stripe = Math.sin((x * 0.85 + z * 0.55) * 13);
      base.lerp(char, smoothstep(0.62, 0.86, stripe) * 0.85);
    }
    colors.set([base.r, base.g, base.b], i * 3);
  }
  geometry.setAttribute("color", new THREE.BufferAttribute(colors, 3));
  geometry.computeVertexNormals();
  return geometry;
};

export const Chicken: React.FC = () => {
  const geometry = useMemo(buildChicken, []);
  useDisposed(geometry);
  return <mesh geometry={geometry} position={[0, 0.2, 0]} castShadow receiveShadow>
    <meshPhysicalMaterial vertexColors roughness={0.55} clearcoat={0.2} clearcoatRoughness={0.5} envMapIntensity={FOOD_ENV} />
  </mesh>;
};

// ---------------------------------------------------------------- rice

export const Rice: React.FC = () => {
  const { grain, dome, matrices } = useMemo(() => {
    const rand = mulberry32(7);
    const list: THREE.Matrix4[] = [];
    const m = new THREE.Matrix4();
    const q = new THREE.Quaternion();
    for (let i = 0; i < 900; i++) {
      const theta = rand() * Math.PI * 2;
      const phi = Math.acos(rand() * 0.9 + 0.1);
      const radius = 0.78 + rand() * 0.06;
      const p = new THREE.Vector3(Math.sin(phi) * Math.cos(theta), Math.cos(phi) * 0.7, Math.sin(phi) * Math.sin(theta)).multiplyScalar(radius);
      q.setFromEuler(new THREE.Euler(rand() * 6, rand() * 6, rand() * 6));
      m.compose(p, q, new THREE.Vector3(1, 1, 1));
      list.push(m.clone());
    }
    return { grain: new THREE.CapsuleGeometry(0.036, 0.12, 3, 6), dome: new THREE.SphereGeometry(0.78, 40, 24, 0, Math.PI * 2, 0, Math.PI / 2), matrices: list };
  }, []);
  useDisposed(grain);
  useDisposed(dome);
  return <group>
    <mesh geometry={dome} scale={[1, 0.72, 1]} castShadow receiveShadow>
      <meshStandardMaterial color="#d9b872" roughness={0.8} envMapIntensity={FOOD_ENV} />
    </mesh>
    <instancedMesh args={[grain, undefined, matrices.length]} castShadow ref={(mesh) => {
      if (mesh) { matrices.forEach((matrix, i) => mesh.setMatrixAt(i, matrix)); mesh.instanceMatrix.needsUpdate = true; }
    }}>
      <meshStandardMaterial color="#efd9a0" roughness={0.55} envMapIntensity={FOOD_ENV} />
    </instancedMesh>
  </group>;
};

// ---------------------------------------------------------------- broccoli

export const Broccoli: React.FC<{ seed?: number }> = ({ seed = 1 }) => {
  const florets = useMemo(() => {
    const rand = mulberry32(seed * 31);
    const green = ["#25692c", "#2f7a35", "#1d5a26", "#3b8a3d"];
    const list: { p: V; r: number; color: string }[] = [];
    for (let i = 0; i < 26; i++) {
      const theta = rand() * Math.PI * 2;
      const phi = rand() * Math.PI * 0.46;
      const radius = 0.4 * (0.6 + rand() * 0.4);
      list.push({ p: [Math.sin(phi) * Math.cos(theta) * radius, 0.55 + Math.cos(phi) * 0.3 * (0.6 + rand() * 0.4), Math.sin(phi) * Math.sin(theta) * radius],
        r: 0.1 + rand() * 0.07, color: green[Math.floor(rand() * green.length)] });
    }
    return list;
  }, [seed]);
  return <group>
    <mesh position={[0, 0.28, 0]} castShadow receiveShadow>
      <cylinderGeometry args={[0.1, 0.16, 0.56, 14]} />
      <meshStandardMaterial color="#7fae4c" roughness={0.7} envMapIntensity={FOOD_ENV} />
    </mesh>
    {florets.map((floret, index) => <mesh key={index} position={floret.p} castShadow receiveShadow>
      <icosahedronGeometry args={[floret.r, 2]} />
      <meshStandardMaterial color={floret.color} roughness={0.8} envMapIntensity={FOOD_ENV} />
    </mesh>)}
  </group>;
};
type V = [number, number, number];

// ---------------------------------------------------------------- avocado

export const Avocado: React.FC = () => {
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
    return {
      skin: pear(new THREE.SphereGeometry(1, 48, 28, 0, Math.PI * 2, Math.PI / 2, Math.PI / 2).scale(1, 0.5, 1)),
      flesh: pear(new THREE.CircleGeometry(0.97, 48).rotateX(-Math.PI / 2)),
      ring: pear(new THREE.CircleGeometry(1.0, 48).rotateX(-Math.PI / 2)),
    };
  }, []);
  [skin, flesh, ring].forEach(useDisposed);
  return <group position={[0, 0.52, 0]}>
    <mesh geometry={skin} castShadow receiveShadow>
      <meshStandardMaterial color="#1f3a1a" roughness={0.6} side={THREE.DoubleSide} envMapIntensity={FOOD_ENV} />
    </mesh>
    <mesh geometry={ring} position={[0, 0.002, 0]}>
      <meshStandardMaterial color="#5f9a1e" roughness={0.6} envMapIntensity={FOOD_ENV} />
    </mesh>
    <mesh geometry={flesh} position={[0, 0.006, 0]} scale={[0.86, 1, 0.86]}>
      <meshStandardMaterial color="#b6d24a" roughness={0.5} envMapIntensity={FOOD_ENV} />
    </mesh>
    <mesh position={[0, 0.06, -0.2]} scale={[1, 0.9, 1]} castShadow>
      <sphereGeometry args={[0.34, 32, 24]} />
      <meshPhysicalMaterial color="#4a2a14" roughness={0.35} clearcoat={0.6} envMapIntensity={FOOD_ENV} />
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
  const white = useMemo(() => {
    const geometry = new THREE.SphereGeometry(1, 56, 24);
    const position = geometry.attributes.position;
    for (let i = 0; i < position.count; i++) {
      const x = position.getX(i);
      const y = position.getY(i);
      const z = position.getZ(i);
      const angle = Math.atan2(z, x);
      const wobble = 1 + 0.1 * Math.sin(angle * 3 + 1) + 0.06 * Math.sin(angle * 5);
      position.setXYZ(i, x * wobble, y > 0 ? y * 0.12 : y * 0.04, z * wobble * 0.88);
    }
    geometry.computeVertexNormals();
    return geometry;
  }, []);
  useDisposed(white);
  return <group position={[0, 0.06, 0]}>
    <mesh geometry={white} castShadow receiveShadow>
      <meshStandardMaterial color="#f7f2e6" roughness={0.45} envMapIntensity={FOOD_ENV} />
    </mesh>
    <mesh position={[0.1, 0.1, -0.05]} scale={[1, 0.75, 1]} castShadow>
      <sphereGeometry args={[0.34, 32, 20]} />
      <meshPhysicalMaterial color="#f0a312" roughness={0.3} clearcoat={0.5} envMapIntensity={FOOD_ENV} />
    </mesh>
  </group>;
};

export type FoodKind = "chicken" | "rice" | "broccoli" | "avocado" | "egg";

export const FoodModel: React.FC<{ kind: FoodKind; seed?: number }> = ({ kind, seed }) =>
  kind === "chicken" ? <Chicken /> : kind === "rice" ? <Rice /> : kind === "broccoli" ? <Broccoli seed={seed} /> : kind === "egg" ? <Egg /> : <Avocado />;
