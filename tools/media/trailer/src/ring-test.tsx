import React, { useLayoutEffect, useRef } from "react";
import { HOME_RINGS, drawRings } from "./home-rings";
import type { V3 } from "./three-motion";

const CASES = [0, 0.03, 0.4, 0.99, 1, 1.3] as const;

const CELL = 960;

/** Developer still: one ring set per cell at 0%, 3%, 40%, 99%, 100% and 130%, to check start and end caps by eye. */
export const RingTest: React.FC = () => {
  const canvas = useRef<HTMLCanvasElement>(null);
  useLayoutEffect(() => {
    const ctx = canvas.current?.getContext("2d");

    if (!ctx) return;
    ctx.fillStyle = "#F2F2F7";
    ctx.fillRect(0, 0, CELL * 3, CELL * 2);
    CASES.forEach((value, i) => {
      ctx.save();
      ctx.translate((i % 3) * CELL + CELL / 2 - HOME_RINGS.cx, Math.floor(i / 3) * CELL + CELL / 2 - HOME_RINGS.cy);
      const progress: V3 = [value, value, value];
      drawRings(ctx, progress);
      ctx.restore();
    });
  });

  return <canvas ref={canvas} width={CELL * 3} height={CELL * 2} />;
};
