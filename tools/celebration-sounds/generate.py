#!/usr/bin/env python3
"""Generates the two celebration sounds as small AAC files (no samples, no third-party audio).

Usage: python3 tools/celebration-sounds/generate.py
Writes cal-macro-tracker/Sounds/celebration-streak.m4a and celebration-badge.m4a. Needs macOS afconvert.

Streak: a soft two-note chime (C5 then G5). Badge: a brighter rising C major arpeggio with a high shimmer.
Both sounds are cut to LENGTH (0.9 s) and fade to silence. Each note is a sine plus quiet 2nd and 3rd harmonics with a fast attack and an exponential decay, then a short
feedback echo gives a little room. Peak level is kept near 0.5 so the sound stays gentle next to the user's music.
"""

import math
import struct
import subprocess
import sys
import tempfile
import wave
from pathlib import Path

RATE = 44100
LENGTH = 0.9  # seconds; both sounds must stay under 1.0 s once AAC padding is added
FADE = 0.2
OUT = Path(__file__).resolve().parents[2] / "cal-macro-tracker" / "Sounds"


def note(freq, length, gain, brightness=0.25):
    count = int(RATE * length)
    attack = int(RATE * 0.008)
    samples = []
    for i in range(count):
        t = i / RATE
        env = min(1.0, i / attack) * math.exp(-t * 5.5)
        tone = (
            math.sin(2 * math.pi * freq * t)
            + brightness * math.sin(2 * math.pi * freq * 2 * t)
            + brightness * 0.4 * math.sin(2 * math.pi * freq * 3 * t)
        )
        samples.append(gain * env * tone)
    return samples


def mix(parts, total):
    buffer = [0.0] * int(RATE * total)
    for start, samples in parts:
        offset = int(RATE * start)
        for i, value in enumerate(samples):
            if offset + i < len(buffer):
                buffer[offset + i] += value
    return buffer


def echo(buffer, delay=0.12, feedback=0.28, repeats=2):
    out = list(buffer)
    step = int(RATE * delay)
    for r in range(1, repeats + 1):
        level = feedback**r
        for i, value in enumerate(buffer):
            j = i + step * r
            if j < len(out):
                out[j] += value * level
    return out


def normalize(buffer, peak=0.5):
    """Cuts to LENGTH, fades the last FADE seconds to silence with a cosine, and scales to peak."""
    buffer = buffer[: int(RATE * LENGTH)]
    top = max(abs(v) for v in buffer) or 1.0
    fade = int(RATE * FADE)
    scaled = [v * peak / top for v in buffer]
    for i in range(fade):
        scaled[-1 - i] *= 0.5 * (1 - math.cos(math.pi * i / fade))
    scaled[-1] = 0.0
    return scaled


def write(name, buffer):
    OUT.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        wav = Path(tmp) / f"{name}.wav"
        with wave.open(str(wav), "wb") as handle:
            handle.setnchannels(1)
            handle.setsampwidth(2)
            handle.setframerate(RATE)
            handle.writeframes(b"".join(struct.pack("<h", int(v * 32767)) for v in buffer))
        target = OUT / f"{name}.m4a"
        subprocess.run(
            ["afconvert", "-f", "m4af", "-d", "aac", "-b", "64000", str(wav), str(target)], check=True
        )
        print(f"{target.name}: {target.stat().st_size} bytes")


def main():
    streak = mix([(0.0, note(523.25, 0.9, 0.6)), (0.16, note(783.99, 0.9, 0.5))], 1.2)
    write("celebration-streak", normalize(echo(streak)))

    badge = mix(
        [
            (0.0, note(523.25, 0.8, 0.5, 0.3)),
            (0.09, note(659.25, 0.8, 0.5, 0.3)),
            (0.18, note(783.99, 0.8, 0.5, 0.3)),
            (0.28, note(1046.5, 0.8, 0.45, 0.35)),
            (0.34, note(2093.0, 0.6, 0.12, 0.1)),
        ],
        1.2,
    )
    write("celebration-badge", normalize(echo(badge)))


if __name__ == "__main__":
    sys.exit(main())
