"""Paints the filth over Floor 2's walls, floors and ceilings (FloorGrime).

One sheet, 2 x 2 cells: two walls (soot from above, damp from below, runs,
mould and greasy hands at shoulder height), a floor (trodden black, spills,
wear) and a ceiling (soot, and brown rings where it's come through). They go
on as see-through coats over the concrete.

    python3 tools/world/kings_grime.py      # needs numpy and Pillow

Writes assets/kit/decals/kings_grime.png.
"""
import os

import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "kit", "decals")
N = 1024
rng = np.random.default_rng(4200)


def noise(cell, stretch=1.0):
    """Smooth, 0 to 1, lumps `cell` px across, `stretch` times as tall. The
    far edges match, so stretches of wall and floor run into each other."""
    h, w = max(2, round(N / (cell * stretch))), max(2, round(N / cell))
    small = np.pad(rng.random((h, w)).astype(np.float32), 2, mode="wrap")
    box = (2, 2, 2 + w, 2 + h)
    return np.asarray(Image.fromarray(small, "F").resize((N, N), Image.BICUBIC, box=box)).clip(0, 1)


def cloud(cell, stretch=1.0, octaves=4):
    total, weight = np.zeros((N, N), np.float32), 0.0
    for k in range(octaves):
        total += noise(max(cell / 2 ** k, 2), stretch) / 1.7 ** k
        weight += 1 / 1.7 ** k
    total /= weight
    return ((total - .5) * 1.9 + .5).clip(0, 1)


def step(a, b, x):
    t = ((x - a) / (b - a)).clip(0, 1)
    return t * t * (3 - 2 * t)


class Coat:
    def __init__(self):
        self.rgb = np.zeros((N, N, 3), np.float32)
        self.a = np.zeros((N, N), np.float32)

    def add(self, amount, color):
        amount = np.clip(amount, 0, 1)
        over = amount + self.a * (1 - amount)
        self.rgb = (np.array(color, np.float32) * amount[..., None] + self.rgb * (self.a * (1 - amount))[..., None]) / np.maximum(over, 1e-4)[..., None]
        self.a = over

    def image(self):
        tone = (.8 + .4 * cloud(40))[..., None]
        return np.dstack([(self.rgb * tone).clip(0, 255), self.a * 255]).astype(np.uint8)


Y, X = np.mgrid[0:N, 0:N].astype(np.float32) / N


def away(x, y):
    """How far every pixel is from a point, going round the edges."""
    dx, dy = np.abs(X - x), np.abs(Y - y)
    return np.hypot(np.minimum(dx, 1 - dx), np.minimum(dy, 1 - dy))


def runs(count, top, longest, width):
    """Streaks down from about `top`."""
    out = np.zeros((N, N), np.float32)
    for _ in range(count):
        x, y0 = rng.random(), max(0.0, top + rng.normal(0, .05))
        fall, w = longest * rng.uniform(.2, 1), width * rng.uniform(.3, 1.4)
        wander = .004 * np.sin(Y * rng.uniform(10, 30) + rng.random() * 6)
        line = np.exp(-((X - x - wander) / w) ** 2) * (Y > y0) * (1 - ((Y - y0) / fall)).clip(0, 1) ** .7
        out = np.maximum(out, line * rng.uniform(.4, 1))
    return out * (.55 + .6 * noise(26, 6))


def specks(cell, share, where):
    return step(1 - share, 1 - share * .5, noise(cell)) * where


def wall(damp):
    c = Coat()
    patch = cloud(230)
    c.add(.5 * step(.3, .8, cloud(340)), (38, 30, 22))
    # Soot under the ceiling, and it's come down the wall.
    edge = .2 + .22 * (patch - .5)
    c.add(.9 * step(edge + .16, edge - .16, Y), (14, 12, 11))
    c.add(.8 * runs(34, .12, .6, .008), (20, 16, 12))
    c.add(.75 * runs(9, .02, .95, .016), (74, 38, 16))
    # Damp up from the floor, with a tide line.
    tide = .74 - damp + .2 * (cloud(280) - .5)
    c.add(.72 * step(tide - .02, tide + .2, Y), (32, 33, 20))
    c.add(.5 * np.exp(-((Y - tide) / .012) ** 2) * noise(60), (120, 104, 70))
    c.add(.85 * specks(9, .5, step(tide - .08, tide + .16, Y) * step(.45, .7, cloud(120))), (18, 26, 14))
    # Where they lean, and put their hands.
    grease = np.exp(-((Y - .52) / .1) ** 2) * step(.4, .75, cloud(200))
    c.add(.6 * grease, (22, 17, 13))
    c.add(.95 * step(.93, .99, Y + .04 * noise(20)), (10, 9, 8))
    # Things thrown at it.
    for _ in range(4):
        x, y, r = rng.random(), rng.uniform(.3, .7), rng.uniform(.03, .08)
        d = away(x, y) / r + 1.1 * (noise(18) - .5) + .8 * (noise(50) - .5)
        c.add(.55 * step(1.1, .3, d), (30, 19, 13))
    return c.image()


def floor():
    c = Coat()
    c.add(.45, (26, 21, 16))
    c.add(.55 * step(.2, .8, cloud(300)), (24, 19, 14))
    c.add(.65 * step(.4, .95, cloud(150, octaves=6)), (13, 11, 10))
    c.add(.6 * specks(7, .35, step(.35, .7, cloud(160))), (12, 11, 9))
    for color, count, r0 in [((11, 9, 8), 9, .12), ((38, 23, 13), 4, .09), ((36, 29, 17), 3, .07)]:
        for _ in range(count):
            x, y, r = rng.random(), rng.random(), r0 * rng.uniform(.4, 1.2)
            d = away(x, y) / r + 1.0 * (noise(40) - .5) + .6 * (noise(12) - .5)
            c.add(.6 * step(1.15, .55, d), color)
            c.add(.3 * np.exp(-((d - .85) / .1) ** 2), tuple(v * .5 for v in color))
    return c.image()


def ceiling():
    c = Coat()
    c.add(.6 * step(.25, .75, cloud(300)), (20, 16, 13))
    c.add(.6 * step(.55, .85, cloud(150)), (10, 9, 9))
    for _ in range(7):
        x, y, r = rng.random(), rng.random(), rng.uniform(.06, .2)
        d = away(x, y) / r + .9 * (noise(90) - .5) + .3 * (noise(25) - .5)
        c.add(.4 * step(1.0, .5, d), (40, 29, 17))
        for ring in (1.0, .78):
            c.add(.4 * np.exp(-((d - ring) / .05) ** 2), (48, 31, 16))
    c.add(.7 * specks(10, .45, step(.55, .75, cloud(120))), (14, 20, 12))
    return c.image()


sheet = np.vstack([np.hstack([wall(.0), wall(.16)]), np.hstack([floor(), ceiling()])])
Image.fromarray(sheet, "RGBA").resize((1536, 1536), Image.LANCZOS).save(os.path.join(OUT, "kings_grime.png"))
