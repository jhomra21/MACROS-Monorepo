import React, { useMemo } from "react";
import * as THREE from "three";
import { PHONE, euler, toWorld, type Pose } from "./three-kit";
import type { V3 } from "./three-motion";

const SLEEVE = "#6c6d74";
const SKIN = "#b8b0a8";

const Limb: React.FC<{ from: V3; to: V3; radius: number; color: string }> = ({ from, to, radius, color }) => {
  const { position, quaternion, length } = useMemo(() => {
    const a = new THREE.Vector3(...from);
    const b = new THREE.Vector3(...to);
    const direction = b.clone().sub(a);
    return {
      position: a.clone().add(b).multiplyScalar(0.5),
      quaternion: new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), direction.clone().normalize()),
      length: direction.length(),
    };
  }, [from, to]);
  return <mesh position={position} quaternion={quaternion} castShadow receiveShadow>
    <capsuleGeometry args={[radius, Math.max(0.01, length - radius * 2), 10, 24]} />
    <meshStandardMaterial color={color} roughness={0.95} envMapIntensity={0.25} />
  </mesh>;
};

const Finger: React.FC<{ y: number; side: 1 | -1 }> = ({ y, side }) => <Limb from={[side * 1.78, y, -0.1]} to={[side * 1.4, y - 0.02, 0.14]} radius={0.15} color={SKIN} />;

/** A bland stand-in for the person: a shoulder and sleeved upper arm in the foreground, a bare forearm and a hand that grips the phone. No face. */
export const PersonArm: React.FC<{ phone: Pose; shoulder: V3 }> = ({ phone, shoulder }) => {
  const wrist = toWorld(phone, [0.4, -3.5, -0.9]);
  const elbow: V3 = [shoulder[0] + 2.4, 0.7, shoulder[2] - 3.8];
  const joint: V3 = [shoulder[0] + 0.1, shoulder[1] + 0.2, shoulder[2] - 0.2];
  const torso = useMemo(() => new THREE.SphereGeometry(1, 40, 28), []);
  return <>
    <mesh geometry={torso} position={[shoulder[0] - 2.2, shoulder[1] - 1.4, shoulder[2] + 1.4]} scale={[2.6, 3.7, 1.8]} castShadow receiveShadow>
      <meshStandardMaterial color={SLEEVE} roughness={0.97} envMapIntensity={0.25} />
    </mesh>
    <mesh geometry={torso} position={joint} scale={[0.75, 0.75, 0.75]} castShadow>
      <meshStandardMaterial color={SLEEVE} roughness={0.97} envMapIntensity={0.25} />
    </mesh>
    <Limb from={joint} to={elbow} radius={0.6} color={SLEEVE} />
    <Limb from={elbow} to={wrist} radius={0.36} color={SKIN} />
    <group position={[...phone.position]} rotation={euler(phone.rotation)} scale={phone.scale}>
      {[-0.35, -0.95, -1.55, -2.15].map((y) => <Finger key={y} y={y} side={1} />)}
      <Limb from={[-1.85, -2.5, -0.25]} to={[-1.3, -1.95, 0.22]} radius={0.19} color={SKIN} />
      <Limb from={[-0.9, -3.0, -0.6]} to={[1.5, -3.0, -0.6]} radius={0.45} color={SKIN} />
    </group>
  </>;
};

export const PHONE_HALF = PHONE.w / 2;
