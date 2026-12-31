"""Bakes the lumps kings_surface.gdshader breaks its paint, plaster and lino up
with, so it reads a texture instead of working noise out for every pixel.

    python3 tools/world/kings_noise.py      # needs numpy and Pillow

Writes assets/kit/textures/kings_noise.png: red is rough() and green is
lumps(), each over 32 x 32 lumps and joining up at the edges.
"""
import os

import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "kit", "textures", "kings_noise.png")
N = 1024
ACROSS = 32
rng = np.random.default_rng(77)


def lumps(cells):
    """Random heights on a grid, eased between."""
    grid = rng.random((cells, cells))
    at = (np.arange(N) + .5) / N * cells
    low = np.floor(at).astype(int)
    ease = at - low
    ease = ease * ease * (3 - 2 * ease)
    low %= cells
    high = (low + 1) % cells
    fx, fy = ease[None, :], ease[:, None]
    top = grid[np.ix_(low, low)] * (1 - fx) + grid[np.ix_(low, high)] * fx
    bottom = grid[np.ix_(high, low)] * (1 - fx) + grid[np.ix_(high, high)] * fx
    return top * (1 - fy) + bottom * fy


rough = lumps(ACROSS) * .5 + lumps(ACROSS * 2) * .28 + lumps(ACROSS * 6) * .15 + lumps(ACROSS * 14) * .07
Image.fromarray((np.dstack([rough, lumps(ACROSS), np.zeros((N, N))]) * 255 + .5).astype(np.uint8), "RGB").save(OUT)
