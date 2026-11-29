"""Flatten a swap-frame food photo onto white so every card looks the same.

usage: swap-cutout.py SOURCE OUTPUT [--key-green] [--clear-top PX] [--whiten X0 Y0 X1 Y1]
Optionally removes the dark green Starbucks backdrop, a baked-in badge band, or a
baked-in caption (box given as fractions of the trimmed image), then trims to the
food and pads it evenly.
"""
import sys
import numpy as np
from PIL import Image

source, output, *flags = sys.argv[1:]
image = Image.open(source).convert("RGBA")
pixels = np.asarray(image).astype(np.float32)

if "--clear-top" in flags:
    pixels[: int(flags[flags.index("--clear-top") + 1]), :, 3] = 0

if "--key-green" in flags:
    backdrop = np.array([30, 57, 50], dtype=np.float32)
    distance = np.linalg.norm(pixels[..., :3] - backdrop, axis=-1)
    pixels[..., 3] *= np.clip((distance - 22) / 46, 0, 1)

alpha = pixels[..., 3:4] / 255
flat = pixels[..., :3] * alpha + 255 * (1 - alpha)


def trim(rgb):
    food = np.abs(rgb - 255).max(axis=-1) > 14
    rows, cols = np.where(food)
    return rgb[rows.min() : rows.max() + 1, cols.min() : cols.max() + 1]


flat = trim(flat)

if "--whiten" in flags:
    x0, y0, x1, y1 = (float(v) for v in flags[flags.index("--whiten") + 1 : flags.index("--whiten") + 5])
    height, width = flat.shape[:2]
    flat[round(y0 * height) : round(y1 * height), round(x0 * width) : round(x1 * width)] = 255
    flat = trim(flat)

canvas = Image.fromarray(flat.astype(np.uint8))
canvas.thumbnail((1000, 1000), Image.LANCZOS)
pad = round(max(canvas.size) * 0.04)
result = Image.new("RGB", (canvas.width + 2 * pad, canvas.height + 2 * pad), "white")
result.paste(canvas, (pad, pad))
result.save(output)
