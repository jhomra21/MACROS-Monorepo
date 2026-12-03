import React, { useMemo } from "react";
import * as THREE from "three";
import { Fries, buildBowl } from "./lesson-foods";
import { FOOD_ENV, fbm, paint, smoothstep, useDisposed, useNoiseMap } from "./three-foods";
import { mulberry32 } from "./three-motion";

/** More generic, unbranded foods for the carousels and videos. Each sits on y = 0 and is about 2 units wide at scale 1. */

type Piece = { matrix: THREE.Matrix4; color: THREE.Color };

/** A sphere pushed out of round by noise, then stretched; the base shape for popcorn, raisins, nuts and lumps. */
const lumpy = (seed: number, amount: number, stretch: readonly [number, number, number] = [1, 1, 1]) => {
  const geometry = new THREE.SphereGeometry(1, 20, 14);
  const position = geometry.attributes.position;

  for (let i = 0; i < position.count; i++) {
    const x = position.getX(i);
    const y = position.getY(i);
    const z = position.getZ(i);
    const k = 1 + (fbm(x * 2 + seed, y * 2, z * 2) - 0.5) * amount * 2;
    position.setXYZ(i, x * k * stretch[0], y * k * stretch[1], z * k * stretch[2]);
  }

  geometry.computeVertexNormals();

  return geometry;
};

/** `count` pieces in a heap of `radius` that peaks `height` above the table, tinted from `palette`. Seeded, so every render matches. */
const heap = (seed: number, count: number, radius: number, height: number, size: number, palette: readonly string[], base = 0): Piece[] => {
  const rand = mulberry32(seed);
  const euler = new THREE.Euler();

  return Array.from({ length: count }, (_, i) => {
    const rho = radius * Math.sqrt((i + 0.5) / count);
    const angle = i * 2.399963 + rand() * 0.5;
    const y = base + size * 0.6 + height * (1 - (rho / radius) ** 2) * (0.7 + rand() * 0.3);
    euler.set(rand() * Math.PI * 2, rand() * Math.PI * 2, rand() * Math.PI * 2);
    const s = size * (0.85 + rand() * 0.3);
    const matrix = new THREE.Matrix4().compose(new THREE.Vector3(Math.cos(angle) * rho, y, Math.sin(angle) * rho), new THREE.Quaternion().setFromEuler(euler), new THREE.Vector3(s, s, s));

    return { matrix, color: new THREE.Color(palette[i % palette.length]) };
  });
};

const place = (pieces: readonly Piece[]) => (mesh: THREE.InstancedMesh | null) => {
  if (!mesh) return;
  pieces.forEach(({ matrix, color }, i) => { mesh.setMatrixAt(i, matrix); mesh.setColorAt(i, color); });
  mesh.instanceMatrix.needsUpdate = true;

  if (mesh.instanceColor) mesh.instanceColor.needsUpdate = true;
};

const Pieces: React.FC<{ geometry: THREE.BufferGeometry; pieces: readonly Piece[]; roughness?: number; clearcoat?: number; side?: THREE.Side }> =
  ({ geometry, pieces, roughness = 0.6, clearcoat = 0, side = THREE.FrontSide }) =>
    <instancedMesh args={[geometry, undefined, pieces.length]} castShadow receiveShadow ref={place(pieces)}>
      <meshPhysicalMaterial roughness={roughness} clearcoat={clearcoat} clearcoatRoughness={0.3} side={side} envMapIntensity={FOOD_ENV * 1.5} />
    </instancedMesh>;

/** Builds geometry once per mount and disposes it on unmount. */
const useGeometry = (build: () => THREE.BufferGeometry) => {
  const geometry = useMemo(build, []);
  useDisposed(geometry);

  return geometry;
};

// ---------------------------------------------------------------- snacks

export const Popcorn: React.FC = () => {
  const kernel = useGeometry(() => lumpy(3, 0.45));
  const pieces = useMemo(() => heap(41, 110, 1.15, 0.95, 0.17, ["#f6ebc9", "#efdcaa", "#fbf3dc", "#e8cf8f"]), []);

  return <Pieces geometry={kernel} pieces={pieces} roughness={0.75} />;
};

/** A potato chip: a thin disc saddled so it catches the light. */
const buildChip = () => {
  const geometry = new THREE.CircleGeometry(1, 28);
  geometry.rotateX(-Math.PI / 2);
  const position = geometry.attributes.position;

  for (let i = 0; i < position.count; i++) position.setY(i, 0.22 * (position.getX(i) ** 2 - position.getZ(i) ** 2));

  geometry.computeVertexNormals();

  return geometry;
};

export const Chips: React.FC = () => {
  const chip = useGeometry(buildChip);
  const pieces = useMemo(() => heap(17, 34, 0.95, 0.55, 0.36, ["#eab651", "#e3a83f", "#f0c66a"]), []);

  return <Pieces geometry={chip} pieces={pieces} roughness={0.45} clearcoat={0.4} side={THREE.DoubleSide} />;
};

export const Grapes: React.FC = () => {
  const grape = useGeometry(() => new THREE.SphereGeometry(1, 24, 16).scale(1, 1.12, 1));
  const pieces = useMemo(() => heap(23, 42, 0.95, 1.0, 0.25, ["#5d1f4a", "#73305d", "#4a173b", "#863a6b"]), []);

  return <Pieces geometry={grape} pieces={pieces} roughness={0.28} clearcoat={0.8} />;
};

export const Raisins: React.FC = () => {
  const raisin = useGeometry(() => lumpy(9, 0.6, [1, 0.6, 0.8]));
  const pieces = useMemo(() => heap(29, 46, 0.5, 0.28, 0.1, ["#3a1c15", "#4b2519", "#2f150f"]), []);

  return <Pieces geometry={raisin} pieces={pieces} roughness={0.55} clearcoat={0.3} />;
};

/** Whole almonds: flattened, pointed ovals. */
export const Almonds: React.FC = () => {
  const nut = useGeometry(() => lumpy(13, 0.12, [1.45, 0.55, 0.85]));
  const pieces = useMemo(() => heap(37, 24, 0.62, 0.32, 0.17, ["#a4663b", "#8f5530", "#b07345"]), []);

  return <Pieces geometry={nut} pieces={pieces} roughness={0.7} />;
};

export { Fries };

// ---------------------------------------------------------------- baked goods

/** A ring with a darker, browned top and pale sides; `squash` flattens it. */
const buildRing = (squash: number, top: string, side: string) => {
  const geometry = new THREE.TorusGeometry(0.6, 0.36, 28, 72);
  geometry.rotateX(-Math.PI / 2);
  geometry.scale(1, squash, 1);

  return paint(geometry, (x, y, z) => new THREE.Color(side).lerp(new THREE.Color(top), smoothstep(-0.05, 0.2, y)).lerp(new THREE.Color("#7a4718"), fbm(x * 4, y * 4, z * 4) * 0.25));
};

export const Bagel: React.FC = () => {
  const ring = useGeometry(() => buildRing(0.72, "#b06d2a", "#e0b170"));
  const bump = useNoiseMap();

  return <mesh geometry={ring} position={[0, 0.26, 0]} castShadow receiveShadow>
    <meshPhysicalMaterial vertexColors roughness={0.5} clearcoat={0.35} clearcoatRoughness={0.5} bumpMap={bump} bumpScale={0.8} envMapIntensity={FOOD_ENV} />
  </mesh>;
};

/** A glazed ring: dough below, a glossy glaze over the top half. */
const buildDonut = () => {
  const geometry = new THREE.TorusGeometry(0.6, 0.35, 28, 72);
  geometry.rotateX(-Math.PI / 2);
  geometry.scale(1, 0.78, 1);

  return paint(geometry, (_x, y) => new THREE.Color("#c48638").lerp(new THREE.Color("#f0d7a2"), smoothstep(-0.02, 0.08, y)));
};

export const Donut: React.FC = () => {
  const ring = useGeometry(buildDonut);

  return <mesh geometry={ring} position={[0, 0.28, 0]} castShadow receiveShadow>
    <meshPhysicalMaterial vertexColors roughness={0.3} clearcoat={0.9} clearcoatRoughness={0.15} envMapIntensity={FOOD_ENV * 1.5} />
  </mesh>;
};

/** A bagel sandwich: two flat bagel halves around grilled chicken, tomato and greens. */
export const BagelSandwich: React.FC = () => {
  const half = useGeometry(() => buildRing(0.42, "#b06d2a", "#efd39d"));
  const bump = useNoiseMap();
  const bread = <meshPhysicalMaterial vertexColors roughness={0.5} clearcoat={0.3} bumpMap={bump} bumpScale={0.8} envMapIntensity={FOOD_ENV} />;

  return <group>
    <mesh geometry={half} position={[0, 0.15, 0]} castShadow receiveShadow>{bread}</mesh>
    <mesh position={[0, 0.36, 0]} castShadow><cylinderGeometry args={[1.0, 1.0, 0.08, 40]} /><meshStandardMaterial color="#6f9e34" roughness={0.5} envMapIntensity={FOOD_ENV} /></mesh>
    <mesh position={[0, 0.46, 0]} castShadow><cylinderGeometry args={[0.92, 0.94, 0.14, 40]} /><meshStandardMaterial color="#d39a5a" roughness={0.7} bumpMap={bump} bumpScale={1.5} envMapIntensity={FOOD_ENV} /></mesh>
    <mesh position={[0, 0.56, 0]} castShadow><cylinderGeometry args={[0.85, 0.85, 0.06, 40]} /><meshStandardMaterial color="#c7372a" roughness={0.4} envMapIntensity={FOOD_ENV} /></mesh>
    <mesh geometry={half} position={[0, 0.74, 0]} castShadow receiveShadow>{bread}</mesh>
  </group>;
};

/** A chocolate chip cookie: a low, lumpy disc studded with chips. */
const buildCookie = () => {
  const geometry = new THREE.CylinderGeometry(0.9, 0.95, 0.24, 64, 3);
  const position = geometry.attributes.position;

  for (let i = 0; i < position.count; i++) {
    const x = position.getX(i);
    const y = position.getY(i);
    const z = position.getZ(i);
    const k = 1 + (fbm(x * 3, 1, z * 3) - 0.5) * 0.12;
    position.setXYZ(i, x * k, y > 0 ? y + (fbm(x * 4, 2, z * 4) - 0.4) * 0.12 : y, z * k);
  }

  geometry.translate(0, 0.12, 0);
  geometry.computeVertexNormals();

  return paint(geometry, (x, y, z) => new THREE.Color("#c98b45").lerp(new THREE.Color("#9c6026"), smoothstep(0.45, 0.75, fbm(x * 6, y * 6, z * 6))));
};

export const Cookie: React.FC = () => {
  const cookie = useGeometry(buildCookie);
  const chip = useGeometry(() => lumpy(5, 0.3, [1, 0.7, 1]));
  const chips = useMemo(() => heap(19, 16, 0.75, 0, 0.09, ["#3b2014", "#2c160d"], 0.2), []);
  const bump = useNoiseMap();

  return <group>
    <mesh geometry={cookie} castShadow receiveShadow><meshStandardMaterial vertexColors roughness={0.8} bumpMap={bump} bumpScale={2} envMapIntensity={FOOD_ENV} /></mesh>
    <Pieces geometry={chip} pieces={chips} roughness={0.5} />
  </group>;
};

// ---------------------------------------------------------------- bowls

/** The shared white bowl with something in it; `fill` is drawn with the bowl's rim at y 0.7. */
const InBowl: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const bowl = useGeometry(buildBowl);

  return <group>
    <mesh geometry={bowl} castShadow receiveShadow><meshStandardMaterial vertexColors roughness={0.35} side={THREE.DoubleSide} envMapIntensity={FOOD_ENV * 2} /></mesh>
    {children}
  </group>;
};

/** A flat surface filling the bowl at `y`, with a little noise so it reads as food. */
const Surface: React.FC<{ y: number; color: string; roughness?: number; clearcoat?: number }> = ({ y, color, roughness = 0.5, clearcoat = 0 }) =>
  <mesh position={[0, y, 0]} rotation={[-Math.PI / 2, 0, 0]} receiveShadow>
    <circleGeometry args={[0.93, 56]} />
    <meshPhysicalMaterial color={color} roughness={roughness} clearcoat={clearcoat} envMapIntensity={FOOD_ENV * 1.5} />
  </mesh>;

export const SaladBowl: React.FC = () => {
  const leaf = useGeometry(() => buildChip().scale(1, 2.2, 1));
  const lump = useGeometry(() => lumpy(7, 0.25, [1.3, 0.6, 0.8]));
  const leaves = useMemo(() => heap(43, 40, 0.88, 0.45, 0.3, ["#5f9c2e", "#7bb540", "#4b8126", "#9cc95a"], 0.45), []);
  const toppings = useMemo(() => heap(47, 14, 0.62, 0.3, 0.17, ["#d49a58", "#c98a48", "#c7372a", "#f6f0dc", "#f2c14a"], 0.78), []);

  return <InBowl>
    <Pieces geometry={leaf} pieces={leaves} roughness={0.5} side={THREE.DoubleSide} />
    <Pieces geometry={lump} pieces={toppings} roughness={0.6} />
  </InBowl>;
};

export const SoupBowl: React.FC = () => {
  const noodle = useGeometry(() => new THREE.CapsuleGeometry(0.05, 0.6, 4, 8).rotateZ(Math.PI / 2));
  const bit = useGeometry(() => lumpy(11, 0.2, [1, 0.6, 1]));

  const noodles = useMemo(() => heap(53, 18, 0.75, 0, 1, ["#f1dfae", "#ead39a"], 0.55).map(({ matrix, color }) => {
    const p = new THREE.Vector3();
    const q = new THREE.Quaternion();
    matrix.decompose(p, q, new THREE.Vector3());
    q.setFromEuler(new THREE.Euler(0, p.x * 7, 0));

    return { matrix: new THREE.Matrix4().compose(new THREE.Vector3(p.x, 0.6, p.z), q, new THREE.Vector3(1, 1, 1)), color };
  }), []);

  const bits = useMemo(() => heap(59, 16, 0.7, 0, 0.11, ["#e8732a", "#f0dcb4", "#e8732a", "#d8b07a"], 0.55), []);

  return <InBowl>
    <Surface y={0.58} color="#d6a441" roughness={0.15} clearcoat={1} />
    <Pieces geometry={noodle} pieces={noodles} roughness={0.5} />
    <Pieces geometry={bit} pieces={bits} roughness={0.55} />
  </InBowl>;
};

export const YogurtBowl: React.FC = () => {
  const dollop = useGeometry(() => lumpy(15, 0.15, [1, 0.35, 1]));

  return <InBowl>
    <Surface y={0.6} color="#f7f4ec" roughness={0.45} />
    <mesh geometry={dollop} position={[0, 0.62, 0]} scale={0.55} castShadow><meshPhysicalMaterial color="#f8f6f0" roughness={0.4} envMapIntensity={FOOD_ENV * 1.5} /></mesh>
  </InBowl>;
};

export const IceCream: React.FC = () => {
  const scoop = useGeometry(() => lumpy(21, 0.12, [1, 0.85, 1]));

  return <InBowl>
    {([[-0.28, 0.08], [0.3, -0.05]] as const).map(([x, z]) => <mesh key={x} geometry={scoop} position={[x, 0.78, z]} scale={0.42} castShadow receiveShadow>
      <meshPhysicalMaterial color="#f4e7c6" roughness={0.55} envMapIntensity={FOOD_ENV * 1.5} />
    </mesh>)}
  </InBowl>;
};

export const BakedPotato: React.FC = () => {
  const potato = useGeometry(() => paint(lumpy(25, 0.1, [1.3, 0.62, 0.82]), (x, y, z) => new THREE.Color("#a26f3e").lerp(new THREE.Color("#7a4f29"), fbm(x * 5, y * 5, z * 5))));
  const bump = useNoiseMap();

  return <mesh geometry={potato} position={[0, 0.5, 0]} castShadow receiveShadow>
    <meshStandardMaterial vertexColors roughness={0.8} bumpMap={bump} bumpScale={2.5} envMapIntensity={FOOD_ENV} />
  </mesh>;
};
