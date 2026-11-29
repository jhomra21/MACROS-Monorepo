import React, { useEffect, useRef } from "react";
import { Easing, interpolate, staticFile, useCurrentFrame, useDelayRender } from "remotion";
import { fontFamily } from "./font";
import { HOME_RINGS, drawRings } from "./home-rings";

const BG = "#F2F2F7";
/** What the real Today screenshot (screens/app-home.png) shows: 95 g protein, 162 g carbs, 34 g fat, 1310 of 2200 kcal. */

const EATEN = { protein: 95, carbs: 162, fat: 34, kcal: 1310 } as const;

const GOALS = { carbs: 240, fat: 70 } as const;

const COLUMNS = [247, 661.5, 1071] as const;

const SWEEP_SECONDS = 0.9;

/**
 * The real Today screenshot with only the protein goal changed: the goal line reads "of {goal} g" and the protein ring is
 * redrawn to 95 of {goal}. Everything else on the screen is the screenshot's own pixels or the same numbers redrawn.
 */
export const GoalHome: React.FC<{ goal: number }> = ({ goal }) => {
  const frame = useCurrentFrame();
  const ref = useRef<HTMLCanvasElement>(null);
  const image = useRef<HTMLImageElement | null>(null);
  const { delayRender, continueRender } = useDelayRender();
  const sweep = interpolate(frame, [0, SWEEP_SECONDS * 30], [0, 1], { extrapolateRight: "clamp", easing: Easing.bezier(0.2, 0.8, 0.2, 1) });

  useEffect(() => {
    const canvas = ref.current;

    if (!canvas) return;
    const handle = delayRender("Drawing the goal screen");

    const draw = (img: HTMLImageElement) => {
      const ctx = canvas.getContext("2d");

      if (!ctx) return;
      const { width, height, cx } = HOME_RINGS;
      ctx.clearRect(0, 0, width, height);
      ctx.drawImage(img, 0, 0, width, height);
      ctx.fillStyle = BG;
      ctx.fillRect(170, 345, 980, 915);
      ctx.fillRect(110, 1268, 1100, 98);
      ctx.fillRect(120, 1362, 260, 56);
      drawRings(ctx, [(EATEN.protein / goal) * sweep, (EATEN.carbs / GOALS.carbs) * sweep, (EATEN.fat / GOALS.fat) * sweep]);
      ctx.textAlign = "center";
      ctx.textBaseline = "middle";
      ctx.fillStyle = "#000";
      ctx.font = `700 124px ${fontFamily}`;
      ctx.fillText(String(EATEN.kcal), cx, 768);
      ctx.fillStyle = "#8A8A8E";
      ctx.font = `500 42px ${fontFamily}`;
      ctx.fillText("of 2200 kcal", cx, 893);
      ctx.fillText(`of ${goal} g`, COLUMNS[0], 1386);
      ctx.fillStyle = "#000";
      ctx.font = `700 62px ${fontFamily}`;
      [EATEN.protein, EATEN.carbs, EATEN.fat].forEach((grams, i) => ctx.fillText(String(grams), COLUMNS[i], 1318));
    };

    if (image.current) {
      draw(image.current);
      continueRender(handle);

      return;
    }

    const img = new Image();
    img.onload = () => { image.current = img; draw(img); continueRender(handle); };

    img.onerror = () => { throw new Error("app-home.png failed to load"); };

    img.src = staticFile("screens/app-home.png");
  }, [goal, sweep, delayRender, continueRender]);

  return <canvas ref={ref} width={HOME_RINGS.width} height={HOME_RINGS.height} style={{ width: "100%", height: "100%", display: "block" }} />;
};
