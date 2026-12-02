import React, { useMemo } from "react";
import * as THREE from "three";
import { BurgerAndFries, Croissant, EggBites, Oatmeal, PeanutButter, Sandwich, Strawberries, Wrap } from "./lesson-foods";
import { ProteinBar } from "./three-bar";
import { Avocado, Broccoli, Chicken, Egg, FOOD_ENV, Rice, useDisposed } from "./three-foods";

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

/** Every unbranded 3D food a carousel slide can show, with the scale that makes it read at about the same size. */
export const CAROUSEL_FOODS = {
  grilledNuggets: { model: <GrilledNuggets />, scale: 1.3 },
  chickenSandwich: { model: <Sandwich filling="chicken" />, scale: 1.25 },
  breakfastSandwich: { model: <Sandwich filling="bacon" />, scale: 1.25 },
  sausageSandwich: { model: <Sandwich filling="sausage" />, scale: 1.25 },
  wrap: { model: <Wrap />, scale: 1.5 },
  sauceCup: { model: <SauceCup />, scale: 1.6 },
  burgerFries: { model: <BurgerAndFries />, scale: 1.05 },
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
} satisfies Record<string, { model: React.ReactNode; scale: number }>;

export type CarouselFood = keyof typeof CAROUSEL_FOODS;
