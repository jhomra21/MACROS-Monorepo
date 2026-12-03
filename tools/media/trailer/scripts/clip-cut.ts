import { run } from "./paths.ts";

export type Segment = readonly [from: number, to: number];

const ENCODE = ["-an", "-c:v", "libx264", "-crf", "12", "-preset", "fast", "-r", "30", "-g", "30", "-pix_fmt", "yuv420p"];

export const duration = (segments: readonly Segment[]) => segments.reduce((sum, [from, to]) => sum + to - from, 0);

/**
 * Joins `segments` (seconds of the raw take) into a 30 fps clip of exactly `seconds`, holding the last frame for the rest.
 * Simulator recordings are variable frame rate, so fps=30 runs before trimming by frame. Nothing is sped up.
 */
export function cutClip(input: string, output: string, segments: readonly Segment[], seconds: number) {
  const hold = Number((seconds - duration(segments)).toFixed(3));

  if (hold < 0) throw new Error(`${output}: segments exceed ${seconds} s`);
  const parts = segments.map(([from, to], i) => `[0:v]fps=30,trim=start_frame=${Math.round(from * 30)}:end_frame=${Math.round(to * 30)},setpts=PTS-STARTPTS[s${i}]`);
  const joined = segments.map((_, i) => `[s${i}]`).join("");
  const graph = `${parts.join(";")};${joined}concat=n=${segments.length}:v=1:a=0,tpad=stop_mode=clone:stop_duration=${hold},trim=end_frame=${Math.round(seconds * 30)}`;
  run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-i", input, "-filter_complex", graph, ...ENCODE, "-y", output]);
}
