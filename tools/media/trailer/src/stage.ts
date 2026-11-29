import * as THREE from "three";
import type { V3 } from "./three-motion";

export const FRAME = { width: 1080, height: 1920 } as const;

/** One fixed camera per video, so screen pixels and table positions map one to one and the flat phone layer never overlaps a food. */
export type StageCamera = { position: V3; target: V3; fov: number };

export const buildCamera = ({ position, target, fov }: StageCamera) => {
  const camera = new THREE.PerspectiveCamera(fov, FRAME.width / FRAME.height, 0.1, 200);
  camera.position.set(...position);
  camera.lookAt(...target);
  camera.updateMatrixWorld();
  camera.updateProjectionMatrix();

  return camera;
};

/** The world point on the horizontal plane `planeY` that appears at screen pixel (px, py). */
export const pixelOnPlane = (camera: THREE.PerspectiveCamera, px: number, py: number, planeY: number): V3 => {
  const ray = new THREE.Vector3((px / FRAME.width) * 2 - 1, 1 - (py / FRAME.height) * 2, 0.5).unproject(camera).sub(camera.position).normalize();
  const distance = (planeY - camera.position.y) / ray.y;

  return [camera.position.x + ray.x * distance, planeY, camera.position.z + ray.z * distance];
};

/** World units covered by one screen pixel at `point`. */
export const unitsPerPixel = (camera: THREE.PerspectiveCamera, point: V3) =>
  (camera.position.distanceTo(new THREE.Vector3(...point)) * 2 * Math.tan(THREE.MathUtils.degToRad(camera.fov / 2))) / FRAME.height;

/** Looking down at the table from the front: the floor fills the lower two thirds of the frame, so foods can land on it beside the phone. */
export const TABLE_CAMERA: StageCamera = { position: [0, 14, 23], target: [0, 2, 2], fov: 30 };

export const TABLE = buildCamera(TABLE_CAMERA);

/** Table-top point under screen pixel (px, py). */
export const onTable = (px: number, py: number, height = 0.02): V3 => pixelOnPlane(TABLE, px, py, height);

/** A point in the air at world height `planeY` that appears at pixel (px, py); used for where foods enter from outside the frame. */
export const inAir = (px: number, py: number, planeY: number): V3 => pixelOnPlane(TABLE, px, py, planeY);
