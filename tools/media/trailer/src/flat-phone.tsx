import React, { useLayoutEffect, useRef, useState } from "react";
import { Img, cancelRender, staticFile, useDelayRender } from "remotion";
import { BEZEL } from "./media";
import { HOME_RINGS, drawHomeRings, type LiveRings } from "./home-rings";

export const SCREEN_FILES = {
  home: "screens/app-home.png",
  add: "screens/app-add-food.png",
  // Stand-in until the real scan captures (public/screens/scan/) arrive: the app's own scan details screenshot.
  scan: "screens/app-scan-details.png",
  history: "screens/app-history.png",
} as const;
export type ScreenKey = keyof typeof SCREEN_FILES;
const SCREEN_ORDER: ScreenKey[] = ["home", "add", "scan", "history"];
export type ScreenMix = Record<ScreenKey, number>;

/** Opacity weights for a cross-fade timeline: the incoming screen fades over the outgoing one (or the outgoing fades off a stacked-lower incoming one). */
export const mixScreens = (t: number, timeline: readonly (readonly [number, ScreenKey])[], fade = 0.45): ScreenMix => {
  const mix: ScreenMix = { home: 0, add: 0, scan: 0, history: 0 };
  let current = timeline[0][1];
  mix[current] = 1;
  for (let i = 1; i < timeline.length; i++) {
    const [at, next] = timeline[i];
    if (t < at) break;
    const u = Math.min(1, (t - at) / fade);
    const e = u * u * (3 - 2 * u);
    if (u >= 1) { mix[current] = 0; mix[next] = 1; current = next; continue; }
    if (SCREEN_ORDER.indexOf(next) > SCREEN_ORDER.indexOf(current)) mix[next] = e;
    else { mix[next] = 1; mix[current] = 1 - e; }
    break;
  }
  return mix;
};

/** The Today screenshot with its rings redrawn live; the canvas is the app screen, drawn inside the screen opening only. */
const HomeScreen: React.FC<{ rings?: LiveRings }> = ({ rings }) => {
  const { delayRender, continueRender } = useDelayRender();
  const canvas = useRef<HTMLCanvasElement>(null);
  const [image, setImage] = useState<HTMLImageElement | null>(null);
  useLayoutEffect(() => {
    const handle = delayRender("Loading the Today screenshot");
    const next = new Image();
    next.onload = () => { setImage(next); continueRender(handle); };
    next.onerror = () => cancelRender(new Error("Unable to load screens/app-home.png"));
    next.src = staticFile(SCREEN_FILES.home);
  }, [delayRender, continueRender]);
  useLayoutEffect(() => {
    const ctx = canvas.current?.getContext("2d");
    if (!ctx || !image) return;
    ctx.clearRect(0, 0, HOME_RINGS.width, HOME_RINGS.height);
    ctx.drawImage(image, 0, 0, HOME_RINGS.width, HOME_RINGS.height);
    if (rings) drawHomeRings(ctx, rings);
  });
  return <canvas ref={canvas} width={HOME_RINGS.width} height={HOME_RINGS.height} style={{ position: "absolute", inset: 0, width: "100%", height: "100%" }} />;
};

export type PhoneBox = { cx: number; top: number; scale: number };

/**
 * Apple's unmodified iPhone 18 Pro Max bezel, face-on and flat: it only translates and scales. No tilt, shadow, glow or reflection,
 * and nothing is drawn over it. The app screen sits behind the bezel, clipped to the radius of the bezel's own screen opening.
 */
export const FlatPhone: React.FC<{ box: PhoneBox; offsetY?: number; scale?: number; wake?: number; mix: ScreenMix; rings?: LiveRings }> =
  ({ box, offsetY = 0, scale = 1, wake = 1, mix, rings }) => {
    const k = box.scale;
    return <div style={{ position: "absolute", left: box.cx - (BEZEL.w * k) / 2, top: box.top, width: BEZEL.w * k, height: BEZEL.h * k,
      transform: `translateY(${offsetY}px) scale(${scale})`, transformOrigin: "50% 50%" }}>
      <div style={{ position: "absolute", left: BEZEL.screenX * k, top: BEZEL.screenY * k, width: BEZEL.screenW * k, height: BEZEL.screenH * k,
        borderRadius: BEZEL.openingRadius * k, overflow: "hidden", background: "#000" }}>
        {SCREEN_ORDER.map((key, index) => mix[key] > 0.002 && <div key={key} style={{ position: "absolute", inset: 0, opacity: mix[key] * wake, zIndex: index }}>
          {key === "home" ? <HomeScreen rings={rings} /> : <Img src={staticFile(SCREEN_FILES[key])} style={{ width: "100%", height: "100%" }} />}
        </div>)}
      </div>
      <Img src={staticFile("bezel.png")} style={{ position: "absolute", inset: 0, width: "100%", height: "100%" }} />
    </div>;
  };
