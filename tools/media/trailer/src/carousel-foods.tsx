import React, { useMemo } from "react";
import * as THREE from "three";
import { Burger, BurgerAndFries, Croissant, EggBites, Oatmeal, PeanutButter, Sandwich, Strawberries, Wrap } from "./lesson-foods";
import { ProteinBar } from "./three-bar";
import { Almonds, AppleJuice, Bagel, BoiledEggs, HotDog, Jerky, MacAndCheese, PieSlice, StringCheese, BagelSandwich, BakedPotato, Chips, Cocoa, Cookie, CranberrySauce, DinnerRoll, Donut, Fries, Grapes, IceCream, MashedPotatoes, Muffin, PizzaSlice, Popcorn, Raisins, SaladBowl, SoupBowl, Stuffing, TurkeySlices, YogurtBowl } from "./dec-foods";
import { Avocado, Broccoli, Chicken, Egg, FOOD_ENV, Plate, Rice, useDisposed, useNoiseMap } from "./three-foods";

/** Grilled chicken bites: the grilled breast model at nugget size, heaped loosely. Each entry is x, z and a turn. */
const NUGGETS = [[-0.55, 0.3, 0.4], [0.5, 0.25, 2.1], [0, -0.45, 1.2], [-0.1, 0.75, 2.8], [0.7, -0.5, 0.7], [-0.75, -0.4, 1.9]] as const;

const GrilledNuggets: React.FC = () => <group>
  {NUGGETS.map(([x, z, turn]) => <group key={`${x}${z}`} position={[x, 0, z]} rotation={[0, turn, 0]} scale={0.4}><Chicken /></group>)}
</group>;

/** A small clear dipping cup with an amber sauce, about 1 unit wide at scale 1. */
const SauceCup: React.FC = () => {
  const cup = useMemo(() => new THREE.LatheGeometry([[0.001, 0], [0.4, 0], [0.5, 0.42], [0.54, 0.44], [0.52, 0.46]].map(([r, y]) => new THREE.Vector2(r, y)), 64), []);
  useDisposed(cup);

  return <group>
    <mesh geometry={cup} castShadow receiveShadow>
      <meshPhysicalMaterial color="#f4f1ea" roughness={0.25} transmission={0.2} side={THREE.DoubleSide} envMapIntensity={FOOD_ENV * 2} />
    </mesh>
    <mesh position={[0, 0.36, 0]} rotation={[-Math.PI / 2, 0, 0]}>
      <circleGeometry args={[0.475, 64]} />
      <meshPhysicalMaterial color="#d98a2b" roughness={0.25} clearcoat={0.8} clearcoatRoughness={0.2} envMapIntensity={FOOD_ENV * 2} />
    </mesh>
  </group>;
};

/** A soft taco seen from the side: a folded tortilla shell with lettuce, chicken and pico along the top. */
const Taco: React.FC = () => {
  const bump = useNoiseMap();

  // The half-cylinder's axis lies along x with the open side up; z is squeezed so it reads as a folded tortilla.
  return <group position={[0, 0.78, 0]} scale={[1, 1, 0.6]}>
    <mesh rotation={[0, 0, Math.PI / 2]} castShadow receiveShadow>
      <cylinderGeometry args={[0.78, 0.78, 1.9, 48, 1, true, Math.PI, Math.PI]} />
      <meshStandardMaterial color="#ecd6a4" roughness={0.8} bumpMap={bump} bumpScale={1.2} side={THREE.DoubleSide} envMapIntensity={FOOD_ENV} />
    </mesh>
    {FILLING.map(([x, z, color, size], i) => <mesh key={i} position={[x, 0, z]} castShadow>
      <sphereGeometry args={[size, 14, 10]} /><meshStandardMaterial color={color} roughness={0.6} envMapIntensity={FOOD_ENV} />
    </mesh>)}
  </group>;
};

/** Lettuce, chicken and pico pieces along the taco's opening: x along the fold, z across it, colour, radius. */
const FILLING = [
  [-0.7, 0.1, "#7fae3a", 0.2], [-0.35, -0.12, "#c98d4a", 0.22], [0, 0.12, "#7fae3a", 0.22], [0.35, -0.1, "#c98d4a", 0.22],
  [0.7, 0.08, "#7fae3a", 0.2], [-0.5, 0.05, "#d6402e", 0.1], [0.15, -0.02, "#d6402e", 0.1], [0.55, -0.05, "#f3efe2", 0.12],
] as const;

/** A full breakfast platter: a plate with a biscuit sandwich, a fried egg and a croissant. */
const BreakfastPlatter: React.FC = () => <group>
  <group scale={0.62}><Plate /></group>
  <group position={[-0.55, 0.12, 0.3]} scale={0.6}><Sandwich filling="sausage" /></group>
  <group position={[0.65, 0.12, 0.35]} scale={0.55}><Egg /></group>
  <group position={[0.1, 0.12, -0.75]} scale={0.5} rotation={[0, 0.4, 0]}><Croissant /></group>
</group>;

/** A clear glass mug of eggnog with a dusting of nutmeg on top. */
const Eggnog: React.FC = () => {
  const glass = useMemo(() => new THREE.LatheGeometry([[0.001, 0], [0.55, 0], [0.6, 0.06], [0.62, 1.35], [0.66, 1.4], [0.58, 1.4], [0.56, 0.1], [0.001, 0.1]].map(([r, y]) => new THREE.Vector2(r, y)), 64), []);
  useDisposed(glass);

  return <group>
    <mesh position={[0, 0.62, 0]} castShadow>
      <cylinderGeometry args={[0.56, 0.55, 1.05, 48]} />
      <meshStandardMaterial color="#f4e2b0" roughness={0.35} envMapIntensity={FOOD_ENV * 2} />
    </mesh>
    <mesh position={[0, 1.15, 0]} rotation={[-Math.PI / 2, 0, 0]}>
      <circleGeometry args={[0.56, 48]} /><meshStandardMaterial color="#e9cf93" roughness={0.6} envMapIntensity={FOOD_ENV} />
    </mesh>
    <mesh geometry={glass} castShadow receiveShadow>
      <meshPhysicalMaterial color="#ffffff" roughness={0.08} transmission={0.85} thickness={0.1} transparent opacity={0.35} side={THREE.DoubleSide} envMapIntensity={1} />
    </mesh>
    <mesh position={[0.6, 0.75, 0]} rotation={[Math.PI / 2, 0, 0]} castShadow>
      <torusGeometry args={[0.3, 0.06, 12, 32, Math.PI]} />
      <meshPhysicalMaterial color="#ffffff" roughness={0.08} transparent opacity={0.4} envMapIntensity={1} />
    </mesh>
  </group>;
};

/** Every unbranded 3D food a carousel slide can show, with the scale that makes it read at about the same size. */
export const CAROUSEL_FOODS = {
  grilledNuggets: { model: <GrilledNuggets />, scale: 1.3 },
  chickenSandwich: { model: <Sandwich filling="chicken" />, scale: 1.25 },
  breakfastSandwich: { model: <Sandwich filling="bacon" />, scale: 1.25 },
  sausageSandwich: { model: <Sandwich filling="sausage" />, scale: 1.25 },
  wrap: { model: <Wrap />, scale: 1.5 },
  sauceCup: { model: <SauceCup />, scale: 1.6 },
  burgerFries: { model: <BurgerAndFries />, scale: 1.05 },
  burger: { model: <Burger />, scale: 1.2 },
  croissant: { model: <Croissant />, scale: 1.3 },
  eggBites: { model: <EggBites />, scale: 1.3 },
  oatmeal: { model: <Oatmeal />, scale: 1.3 },
  peanutButter: { model: <PeanutButter />, scale: 1.3 },
  strawberries: { model: <Strawberries />, scale: 1.1 },
  chicken: { model: <Chicken />, scale: 1.1 },
  rice: { model: <Rice />, scale: 1.4 },
  egg: { model: <Egg />, scale: 1.2 },
  avocado: { model: <Avocado />, scale: 1.2 },
  broccoli: { model: <Broccoli />, scale: 1.4 },
  proteinBar: { model: <ProteinBar />, scale: 0.6 },
  taco: { model: <Taco />, scale: 1.1 },
  eggnog: { model: <Eggnog />, scale: 1.2 },
  breakfastPlatter: { model: <BreakfastPlatter />, scale: 1.1 },
  saladBowl: { model: <SaladBowl />, scale: 1.3 },
  soupBowl: { model: <SoupBowl />, scale: 1.3 },
  yogurtBowl: { model: <YogurtBowl />, scale: 1.3 },
  iceCream: { model: <IceCream />, scale: 1.3 },
  bagel: { model: <Bagel />, scale: 1.3 },
  bagelSandwich: { model: <BagelSandwich />, scale: 1.2 },
  donut: { model: <Donut />, scale: 1.3 },
  cookie: { model: <Cookie />, scale: 1.3 },
  popcorn: { model: <Popcorn />, scale: 1.2 },
  chips: { model: <Chips />, scale: 1.2 },
  grapes: { model: <Grapes />, scale: 1.2 },
  raisins: { model: <Raisins />, scale: 1.4 },
  almonds: { model: <Almonds />, scale: 1.4 },
  fries: { model: <Fries />, scale: 1.2 },
  bakedPotato: { model: <BakedPotato />, scale: 1.2 },
  muffin: { model: <Muffin />, scale: 1.3 },
  pizzaSlice: { model: <PizzaSlice />, scale: 1.1 },
  mashedPotatoes: { model: <MashedPotatoes />, scale: 1.3 },
  stuffing: { model: <Stuffing />, scale: 1.3 },
  dinnerRoll: { model: <DinnerRoll />, scale: 1.2 },
  cranberrySauce: { model: <CranberrySauce />, scale: 1.3 },
  turkey: { model: <TurkeySlices />, scale: 0.95 },
  cocoa: { model: <Cocoa />, scale: 1.2 },
  appleJuice: { model: <AppleJuice />, scale: 1.2 },
  boiledEggs: { model: <BoiledEggs />, scale: 1.4 },
  stringCheese: { model: <StringCheese />, scale: 1.3 },
  jerky: { model: <Jerky />, scale: 1.3 },
  hotDog: { model: <HotDog />, scale: 1.2 },
  macAndCheese: { model: <MacAndCheese />, scale: 1.3 },
  pumpkinPie: { model: <PieSlice filling="#c9772f" />, scale: 1.2 },
} satisfies Record<string, { model: React.ReactNode; scale: number }>;

export type CarouselFood = keyof typeof CAROUSEL_FOODS;
