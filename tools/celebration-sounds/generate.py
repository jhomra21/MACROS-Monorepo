#!/usr/bin/env python3
"""Generates the two celebration sounds as small AAC files (no samples, no third-party audio).

Usage: python3 tools/celebration-sounds/generate.py
Writes cal-macro-tracker/Sounds/celebration-streak.m4a and celebration-badge.m4a. Needs macOS afconvert.

Streak: a soft two-note chime (C5 then G5). Badge: a brighter rising C major arpeggio with a high shimmer.
Each note is a sine plus quiet 2nd and 3rd harmonics with a fast attack and an exponential decay, then a short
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
OUT = Path(__file__).resolve().parents[2] / "cal-macro-tracker" / "Sounds"


def note(freq, length, gain, brightness=0.25):
    count = int(RATE * length)
    attack = int(RATE * 0.008)
    samples = []
    for i in range(count):
        t = i / RATE
        env = min(1.0, i / attack) * math.exp(-t * 4.2)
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


def echo(buffer, delay=0.17, feedback=0.28, repeats=3):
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
    top = max(abs(v) for v in buffer) or 1.0
    fade = int(RATE * 0.05)
    scaled = [v * peak / top for v in buffer]
    for i in range(fade):
        scaled[-1 - i] *= i / fade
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
    streak = mix([(0.0, note(523.25, 0.9, 0.6)), (0.16, note(783.99, 1.1, 0.5))], 1.5)
    write("celebration-streak", normalize(echo(streak)))

    badge = mix(
        [
            (0.0, note(523.25, 0.8, 0.5, 0.3)),
            (0.13, note(659.25, 0.8, 0.5, 0.3)),
            (0.26, note(783.99, 0.9, 0.5, 0.3)),
            (0.42, note(1046.5, 1.2, 0.45, 0.35)),
            (0.5, note(2093.0, 0.9, 0.12, 0.1)),
        ],
        2.0,
    )
    write("celebration-badge", normalize(echo(badge)))


if __name__ == "__main__":
    sys.exit(main())
