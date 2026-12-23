"""Paints the tiling quilted cloth of the quilted jacket (GearVisuals):
assets/characters/quilted_jacket.png and its normal map, four pads a side.

    python3 tools/character/quilt_texture.py
"""
import os

import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "characters")
N, PADS = 512, 4
rng = np.random.default_rng(7)
y, x = np.mgrid[0:N, 0:N] / N
u, v = np.abs(np.sin(np.pi * x * PADS)), np.abs(np.sin(np.pi * y * PADS))
pad = (u * v) ** 0.35


def blotches(cells: int) -> np.ndarray:
    small = rng.random((cells, cells)).astype(np.float32)
    tiled = Image.fromarray(np.tile(small, (3, 3))).resize((N * 3, N * 3), Image.BICUBIC)
    return np.asarray(tiled)[N:2 * N, N:2 * N]


weave = 0.5 + 0.25 * np.sin(2 * np.pi * x * 128) + 0.25 * np.sin(2 * np.pi * y * 128)
shade = (0.45 + 0.55 * pad) * (0.9 + 0.1 * weave) * (0.72 + 0.4 * blotches(7)) * (0.9 + 0.2 * blotches(23))
# The stitches: pale dashes down the middle of each seam.
line = np.minimum(np.abs((x * PADS + 0.5) % 1 - 0.5), 1.0) * N / PADS
row = np.minimum(np.abs((y * PADS + 0.5) % 1 - 0.5), 1.0) * N / PADS
stitch = ((line < 1.6) & ((y * 64) % 1 < 0.6)) | ((row < 1.6) & ((x * 64) % 1 < 0.6))
rgb = shade[..., None] * np.array([98, 110, 68]) * 1.15
rgb[stitch] = [128, 124, 92]
Image.fromarray(rgb.clip(0, 255).astype(np.uint8)).save(os.path.join(OUT, "quilted_jacket.png"))
height = pad * 26 + weave * 0.5 + blotches(9) * 5
dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) / 2
dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) / 2
n = np.dstack([-dx, dy, np.ones_like(dx)])
n /= np.linalg.norm(n, axis=2, keepdims=True)
Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8)).save(os.path.join(OUT, "quilted_jacket_normal.png"))
