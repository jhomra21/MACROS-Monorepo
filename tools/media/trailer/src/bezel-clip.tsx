import React from "react";
import { Img, OffthreadVideo, staticFile } from "remotion";
import { BEZEL } from "./media";

/** The recording opens on the app's home screen; the live camera view is up from 0.27 s (8 frames at 30 fps), so playback starts there. */
const CLIP_START_FRAMES = 8;

/**
 * Apple's unmodified bezel at a fixed size, face-on, with a recording behind its opening. The recording is clipped to the opening's
 * radius and the bezel image is drawn over it, so nothing crosses the screen edge. `height` is the bezel's height in px.
 */
export const BezelClip: React.FC<{ src: string; top: number; height: number }> = ({ src, top, height }) => {
  const k = height / BEZEL.h;
  return <div style={{ position: "absolute", left: 540 - (BEZEL.w * k) / 2, top, width: BEZEL.w * k, height }}>
    <div style={{ position: "absolute", left: BEZEL.screenX * k, top: BEZEL.screenY * k, width: BEZEL.screenW * k, height: BEZEL.screenH * k,
      borderRadius: BEZEL.openingRadius * k, overflow: "hidden", background: "#000" }}>
      <OffthreadVideo src={staticFile(src)} trimBefore={CLIP_START_FRAMES} muted style={{ width: "100%", height: "100%", objectFit: "cover" }} />
    </div>
    <Img src={staticFile("bezel.png")} style={{ position: "absolute", inset: 0, width: "100%", height: "100%" }} />
  </div>;
};
