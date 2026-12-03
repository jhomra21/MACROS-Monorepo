import React, { useMemo } from "react";
import * as THREE from "three";
import { Fries, buildBowl } from "./lesson-foods";
import { FOOD_ENV, Plate, fbm, paint, smoothstep, useDisposed, useNoiseMap } from "./three-foods";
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

// ---------------------------------------------------------------- holiday table

/** A blueberry muffin: a domed, cracked top over a pleated paper cup. */
export const Muffin: React.FC = () => {
  const cup = useGeometry(() => {
    const geometry = new THREE.CylinderGeometry(0.72, 0.56, 0.75, 48, 1, true);
    const position = geometry.attributes.position;

    for (let i = 0; i < position.count; i++) {
      const angle = Math.atan2(position.getZ(i), position.getX(i));
      const k = 1 + Math.cos(angle * 24) * 0.025;
      position.setXYZ(i, position.getX(i) * k, position.getY(i), position.getZ(i) * k);
    }

    geometry.translate(0, 0.375, 0);
    geometry.computeVertexNormals();

    return geometry;
  });

  const top = useGeometry(() => paint(lumpy(31, 0.12, [0.95, 0.62, 0.95]), (x, y, z) => new THREE.Color("#d9a35b").lerp(new THREE.Color("#a8682c"), smoothstep(0.1, 0.55, y) * 0.7 + fbm(x * 5, y * 5, z * 5) * 0.3)));
  const berry = useGeometry(() => new THREE.SphereGeometry(1, 14, 10));
  const berries = useMemo(() => heap(61, 10, 0.55, 0.18, 0.1, ["#2d2a5c", "#3a2f6b", "#241f4a"], 1.2), []);
  const bump = useNoiseMap();

  return <group>
    <mesh geometry={cup} castShadow receiveShadow><meshStandardMaterial color="#f1ece2" roughness={0.7} side={THREE.DoubleSide} envMapIntensity={FOOD_ENV} /></mesh>
    <mesh geometry={top} position={[0, 0.78, 0]} castShadow receiveShadow><meshStandardMaterial vertexColors roughness={0.75} bumpMap={bump} bumpScale={2.5} envMapIntensity={FOOD_ENV} /></mesh>
    <Pieces geometry={berry} pieces={berries} roughness={0.35} clearcoat={0.5} />
  </group>;
};

/** The pizza wedge: its radius and the angle it spans, centred on the viewer's side. */
const SLICE = { radius: 1.9, start: Math.PI - Math.PI / 8, length: Math.PI / 4 } as const;

const onSlice = (r: number, t: number, y: number) => new THREE.Vector3(r * Math.sin(SLICE.start + t * SLICE.length), y, r * Math.cos(SLICE.start + t * SLICE.length));

/** A slice of cheese pizza: sauce at the edges, browned cheese on top, a raised crust along the far edge, tip toward the viewer. */
export const PizzaSlice: React.FC = () => {
  const bump = useNoiseMap();

  const cheese = useGeometry(() => paint(new THREE.CylinderGeometry(SLICE.radius - 0.16, SLICE.radius - 0.16, 0.06, 48, 6, false, SLICE.start + 0.02, SLICE.length - 0.04),
    (x, _y, z) => new THREE.Color("#f4cf62").lerp(new THREE.Color("#c98a3a"), smoothstep(0.5, 0.62, fbm(x * 6, 3, z * 6)) * 0.8).lerp(new THREE.Color("#c4402a"), smoothstep(0.55, 0.65, fbm(x * 4 + 9, 1, z * 4)) * 0.9)));

  const crust = useGeometry(() => new THREE.TubeGeometry(new THREE.CatmullRomCurve3(Array.from({ length: 9 }, (_, i) => onSlice(SLICE.radius - 0.12, i / 8, 0.17))), 32, 0.17, 12));

  return <group position={[0, 0, SLICE.radius / 2]}>
    <mesh position={[0, 0.07, 0]} castShadow receiveShadow>
      <cylinderGeometry args={[SLICE.radius, SLICE.radius, 0.14, 48, 1, false, SLICE.start, SLICE.length]} />
      <meshStandardMaterial color="#b83a24" roughness={0.6} bumpMap={bump} bumpScale={1.5} envMapIntensity={FOOD_ENV} />
    </mesh>
    <mesh geometry={cheese} position={[0, 0.16, 0]} castShadow receiveShadow>
      <meshPhysicalMaterial vertexColors roughness={0.4} clearcoat={0.5} bumpMap={bump} bumpScale={2} envMapIntensity={FOOD_ENV * 1.3} />
    </mesh>
    <mesh geometry={crust} castShadow receiveShadow><meshStandardMaterial color="#c98a3e" roughness={0.65} bumpMap={bump} bumpScale={1.5} envMapIntensity={FOOD_ENV} /></mesh>
  </group>;
};

export const MashedPotatoes: React.FC = () => {
  const mound = useGeometry(() => lumpy(71, 0.14, [0.85, 0.45, 0.85]));

  return <InBowl>
    <Surface y={0.6} color="#f1e6c8" roughness={0.7} />
    <mesh geometry={mound} position={[0, 0.62, 0]} castShadow receiveShadow><meshStandardMaterial color="#f3e9cc" roughness={0.7} envMapIntensity={FOOD_ENV * 1.4} /></mesh>
    <mesh position={[0.05, 1.08, 0.05]} rotation={[0.2, 0.5, 0.1]} castShadow><boxGeometry args={[0.24, 0.12, 0.24]} /><meshPhysicalMaterial color="#f6d76b" roughness={0.3} clearcoat={0.6} envMapIntensity={FOOD_ENV * 1.4} /></mesh>
  </InBowl>;
};

export const Stuffing: React.FC = () => {
  const cube = useGeometry(() => lumpy(73, 0.18, [1, 1, 1]).scale(0.8, 0.8, 0.8));
  const herb = useGeometry(() => buildChip());
  const cubes = useMemo(() => heap(79, 46, 0.86, 0.5, 0.16, ["#b7783a", "#9a5f2a", "#cf9550", "#8a5224"], 0.5), []);
  const herbs = useMemo(() => heap(83, 12, 0.7, 0.45, 0.07, ["#4f7d2a", "#3e6b22"], 0.7), []);
  const bump = useNoiseMap();

  return <InBowl>
    <Surface y={0.55} color="#8a5224" roughness={0.8} />
    <instancedMesh args={[cube, undefined, cubes.length]} castShadow receiveShadow ref={place(cubes)}>
      <meshStandardMaterial roughness={0.8} bumpMap={bump} bumpScale={2} envMapIntensity={FOOD_ENV * 1.4} />
    </instancedMesh>
    <Pieces geometry={herb} pieces={herbs} roughness={0.5} side={THREE.DoubleSide} />
  </InBowl>;
};

export const DinnerRoll: React.FC = () => {
  const roll = useGeometry(() => paint(lumpy(89, 0.06, [1, 0.72, 0.9]), (x, y, z) => new THREE.Color("#ead3a0").lerp(new THREE.Color("#b5732f"), smoothstep(-0.2, 0.5, y) * 0.85 + fbm(x * 4, y * 4, z * 4) * 0.15)));
  const bump = useNoiseMap();

  return <mesh geometry={roll} position={[0, 0.62, 0]} castShadow receiveShadow>
    <meshPhysicalMaterial vertexColors roughness={0.45} clearcoat={0.5} clearcoatRoughness={0.4} bumpMap={bump} bumpScale={0.8} envMapIntensity={FOOD_ENV} />
  </mesh>;
};

export const CranberrySauce: React.FC = () => {
  const berry = useGeometry(() => new THREE.SphereGeometry(1, 16, 12));
  const berries = useMemo(() => heap(97, 26, 0.8, 0.12, 0.12, ["#8e1020", "#a3172a", "#7a0c1a"], 0.52), []);

  return <InBowl>
    <Surface y={0.58} color="#7d0f1e" roughness={0.12} clearcoat={1} />
    <Pieces geometry={berry} pieces={berries} roughness={0.2} clearcoat={0.9} />
  </InBowl>;
};

/** Three slices of roast turkey breast fanned out, pale inside with a browned edge. */
export const TurkeySlices: React.FC = () => {
  const slice = useGeometry(() => paint(lumpy(101, 0.05, [0.95, 0.08, 0.58]), (x, y, z) => new THREE.Color("#e2c69a").lerp(new THREE.Color("#9a5a26"), smoothstep(0.75, 0.95, Math.hypot(x / 0.95, z / 0.58)) + fbm(x * 6, y * 6, z * 6) * 0.12)));

  return <group>
    <group scale={0.7}><Plate /></group>
    {([[-0.55, 0.16, 0.35, 0.45], [0, 0.25, 0, 0.05], [0.55, 0.34, -0.35, -0.35]] as const).map(([x, y, z, turn]) => <mesh key={x} geometry={slice} position={[x, y, z]} rotation={[0.08, turn, 0.12]} castShadow receiveShadow>
      <meshStandardMaterial vertexColors roughness={0.6} envMapIntensity={FOOD_ENV * 1.3} />
    </mesh>)}
  </group>;
};

const MUG = [[0.001, 0], [0.5, 0], [0.56, 0.05], [0.6, 1.2], [0.62, 1.25], [0.55, 1.25], [0.53, 0.12], [0.001, 0.12]] as const;

/** A white mug of hot cocoa with marshmallows on top. */
export const Cocoa: React.FC = () => {
  const mug = useGeometry(() => new THREE.LatheGeometry(MUG.map(([r, y]) => new THREE.Vector2(r, y)), 64));
  const mallow = useGeometry(() => new THREE.BoxGeometry(1, 1, 1));
  const mallows = useMemo(() => heap(103, 7, 0.38, 0.05, 0.14, ["#fbf8f1", "#f4efe4"], 1.03), []);

  return <group>
    <mesh geometry={mug} castShadow receiveShadow><meshPhysicalMaterial color="#f7f3ec" roughness={0.25} clearcoat={0.6} side={THREE.DoubleSide} envMapIntensity={FOOD_ENV * 2} /></mesh>
    <mesh position={[0, 1.08, 0]} rotation={[-Math.PI / 2, 0, 0]}><circleGeometry args={[0.56, 48]} /><meshPhysicalMaterial color="#5a3220" roughness={0.3} clearcoat={0.7} envMapIntensity={FOOD_ENV * 1.5} /></mesh>
    <Pieces geometry={mallow} pieces={mallows} roughness={0.8} />
    <mesh position={[0.6, 0.62, 0]} rotation={[Math.PI / 2, 0, 0]} castShadow>
      <torusGeometry args={[0.28, 0.07, 12, 32, Math.PI]} />
      <meshPhysicalMaterial color="#f7f3ec" roughness={0.25} clearcoat={0.6} envMapIntensity={FOOD_ENV * 2} />
    </mesh>
  </group>;
};

const GLASS = [[0.001, 0], [0.48, 0], [0.5, 0.06], [0.56, 1.45], [0.52, 1.45], [0.47, 0.1], [0.001, 0.1]] as const;

/** A clear glass of apple juice. */
export const AppleJuice: React.FC = () => {
  const glass = useGeometry(() => new THREE.LatheGeometry(GLASS.map(([r, y]) => new THREE.Vector2(r, y)), 64));

  return <group>
    <mesh position={[0, 0.62, 0]} castShadow><cylinderGeometry args={[0.52, 0.48, 1.04, 48]} /><meshPhysicalMaterial color="#e3a33a" roughness={0.1} clearcoat={1} envMapIntensity={FOOD_ENV * 2} /></mesh>
    <mesh geometry={glass} castShadow receiveShadow>
      <meshPhysicalMaterial color="#ffffff" roughness={0.08} transmission={0.85} thickness={0.1} transparent opacity={0.35} side={THREE.DoubleSide} envMapIntensity={1} />
    </mesh>
  </group>;
};

// ---------------------------------------------------------------- grab-and-go

/** Two peeled hard-boiled eggs, one cut in half to show the yolk. */
export const BoiledEggs: React.FC = () => {
  const egg = useGeometry(() => new THREE.SphereGeometry(0.42, 32, 20).scale(1, 1.3, 1));
  const half = useGeometry(() => new THREE.SphereGeometry(0.42, 32, 20, 0, Math.PI * 2, 0, Math.PI / 2).scale(1, 1.3, 1));
  const white = <meshPhysicalMaterial color="#f8f5ee" roughness={0.3} clearcoat={0.6} envMapIntensity={FOOD_ENV * 1.5} />;

  return <group>
    <mesh geometry={egg} position={[-0.5, 0.42, -0.1]} rotation={[0, 0, Math.PI / 2]} castShadow receiveShadow>{white}</mesh>
    <group position={[0.5, 0.55, 0.25]} rotation={[0.35, 0, 0]}>
      <mesh geometry={half} rotation={[Math.PI, 0, 0]} castShadow receiveShadow>{white}</mesh>
      <mesh position={[0, 0.002, 0]} rotation={[-Math.PI / 2, 0, 0]} scale={[1, 1.3, 1]}><circleGeometry args={[0.41, 32]} /><meshStandardMaterial color="#f8f5ee" roughness={0.4} envMapIntensity={FOOD_ENV} /></mesh>
      <mesh position={[0, 0.01, 0]} scale={[1, 0.3, 1.25]}><sphereGeometry args={[0.21, 24, 16]} /><meshStandardMaterial color="#f2b632" roughness={0.6} envMapIntensity={FOOD_ENV} /></mesh>
    </group>
  </group>;
};

/** Two sticks of string cheese. */
export const StringCheese: React.FC = () => <group>
  {([[-0.22, 0.25], [0.22, -0.2]] as const).map(([x, turn]) => <mesh key={x} position={[x, 0.18, 0]} rotation={[Math.PI / 2, 0, turn]} castShadow receiveShadow>
    <capsuleGeometry args={[0.17, 1.4, 8, 24]} />
    <meshPhysicalMaterial color="#f6f1e2" roughness={0.45} clearcoat={0.3} envMapIntensity={FOOD_ENV * 1.4} />
  </mesh>)}
</group>;

/** A few strips of beef jerky. */
export const Jerky: React.FC = () => {
  const strip = useGeometry(() => paint(lumpy(107, 0.1, [0.95, 0.07, 0.3]), (x, y, z) => new THREE.Color("#5a2c18").lerp(new THREE.Color("#3a1a0e"), fbm(x * 6, y * 6, z * 6))));
  const bump = useNoiseMap();

  return <group>
    {([[-0.15, 0.05, 0.3, 0.3], [0.1, 0.12, -0.05, -0.2], [0, 0.19, -0.35, 0.5]] as const).map(([x, y, z, turn]) => <mesh key={z} geometry={strip} position={[x, y, z]} rotation={[0.05, turn, 0.04]} castShadow receiveShadow>
      <meshPhysicalMaterial vertexColors roughness={0.55} clearcoat={0.3} bumpMap={bump} bumpScale={2} envMapIntensity={FOOD_ENV} />
    </mesh>)}
  </group>;
};

/** A hot dog in a bun. */
export const HotDog: React.FC = () => {
  const bump = useNoiseMap();

  return <group position={[0, 0.3, 0]}>
    {[-0.2, 0.2].map((z) => <mesh key={z} position={[0, 0, z]} rotation={[0, 0, Math.PI / 2]} scale={[1, 1, 0.75]} castShadow receiveShadow>
      <capsuleGeometry args={[0.26, 1.5, 8, 24]} />
      <meshStandardMaterial color="#d9a35b" roughness={0.6} bumpMap={bump} bumpScale={0.8} envMapIntensity={FOOD_ENV} />
    </mesh>)}
    <mesh position={[0, 0.16, 0]} rotation={[0, 0, Math.PI / 2]} castShadow>
      <capsuleGeometry args={[0.17, 1.75, 8, 24]} />
      <meshPhysicalMaterial color="#a8452a" roughness={0.35} clearcoat={0.6} envMapIntensity={FOOD_ENV * 1.3} />
    </mesh>
  </group>;
};

export const MacAndCheese: React.FC = () => {
  const noodle = useGeometry(() => new THREE.TorusGeometry(0.06, 0.03, 8, 16, Math.PI));
  const pieces = useMemo(() => heap(109, 70, 0.82, 0.18, 1, ["#f0b93a", "#e9a92a", "#f4c652"], 0.5), []);

  return <InBowl>
    <Surface y={0.58} color="#eaa62c" roughness={0.35} clearcoat={0.4} />
    <Pieces geometry={noodle} pieces={pieces} roughness={0.35} clearcoat={0.5} />
  </InBowl>;
};

/** A solid wedge (a partial cylinder has no cut faces): `radius`, `height`, centred on the viewer's side, `length` radians wide. */
const buildWedge = (radius: number, height: number, length: number) => {
  const outline = new THREE.Shape();
  outline.moveTo(0, 0);
  outline.absarc(0, 0, radius, Math.PI / 2 - length / 2, Math.PI / 2 + length / 2, false);
  outline.lineTo(0, 0);

  const geometry = new THREE.ExtrudeGeometry(outline, { depth: height, bevelEnabled: false, curveSegments: 24 });

  return geometry.rotateX(Math.PI / 2).translate(0, height, 0);
};

/** A slice of pie: a solid wedge of filling on a crust base with a rolled crust along the far edge; `filling` sets the colour. */
export const PieSlice: React.FC<{ filling: string }> = ({ filling }) => {
  const bump = useNoiseMap();
  const radius = 1.5;
  const length = Math.PI / 4;
  const base = useGeometry(() => buildWedge(radius, 0.1, length));
  const body = useGeometry(() => buildWedge(radius - 0.04, 0.34, length - 0.02));

  const crust = useGeometry(() => new THREE.TubeGeometry(new THREE.CatmullRomCurve3(Array.from({ length: 9 }, (_, i) => {
    const angle = Math.PI / 2 - length / 2 + (i / 8) * length;

    return new THREE.Vector3((radius - 0.05) * Math.cos(angle), 0.44, (radius - 0.05) * Math.sin(angle));
  })), 32, 0.13, 12));

  return <group position={[0, 0, radius / 2]} rotation={[0, Math.PI, 0]}>
    <mesh geometry={base} castShadow receiveShadow><meshStandardMaterial color="#d9a35b" roughness={0.6} envMapIntensity={FOOD_ENV} /></mesh>
    <mesh geometry={body} position={[0, 0.1, 0]} castShadow receiveShadow>
      <meshPhysicalMaterial color={filling} roughness={0.4} clearcoat={0.4} bumpMap={bump} bumpScale={1} envMapIntensity={FOOD_ENV * 1.2} />
    </mesh>
    <mesh geometry={crust} castShadow receiveShadow><meshStandardMaterial color="#c98a3e" roughness={0.6} bumpMap={bump} bumpScale={1.5} envMapIntensity={FOOD_ENV} /></mesh>
  </group>;
};
