"""Paints what Jakob's armour is made of: thick black plate that's been hit
with most things. A tile half a metre across that repeats both ways: dents,
hammer marks, scratches down to steel, rust round the chips and running down
from them, and soot.

    /tmp/bpyvenv/bin/python tools/character/battered_plate.py

Writes assets/characters/armour/battered_{albedo,normal,orm}.jpg, which
SecurityArmour lays on the plate cut to his body, and a height map for
mechanicators.py, which bakes the same tile into the rest of it (paths()).
"""

from __future__ import annotations

import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "assets", "characters", "armour")
HEIGHT = "/tmp/battered_height.png"
SIZE = 1024


def clouds(rng, cells, octaves=5, fall=.55, stretch=1):
    """Tileable noise, 0 to 1. `stretch` makes it longer up and down."""
    total, weight, out = 0.0, 1.0, np.zeros((SIZE, SIZE), np.float32)
    for k in range(octaves):
        across, down = cells * 2 ** k, max(1, cells * 2 ** k // stretch)
        grid = rng.random((down, across)).astype(np.float32)
        grid = np.pad(grid, 2, mode="wrap")
        wide, tall = SIZE // across, SIZE // down
        if wide < 1:
            break
        img = Image.fromarray(grid).resize((grid.shape[1] * wide, grid.shape[0] * tall), Image.BICUBIC)
        out += np.asarray(img)[2 * tall:2 * tall + SIZE, 2 * wide:2 * wide + SIZE] * weight
        total += weight
        weight *= fall
    out /= total
    low, high = np.percentile(out, (1, 99))
    return np.clip((out - low) / (high - low), 0, 1)


def step(value, low, high):
    t = np.clip((value - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def blur(value, radius):
    pad = int(radius * 3) + 1
    img = Image.fromarray((np.pad(np.clip(value, 0, 1), pad, mode="wrap") * 255).astype(np.uint8))
    return np.asarray(img.filter(ImageFilter.GaussianBlur(radius)), np.float32)[pad:-pad, pad:-pad] / 255


def dents(rng, count, small, big, deep):
    out = np.zeros((SIZE, SIZE), np.float32)
    y, x = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32)
    for _ in range(count):
        cx, cy, r = rng.random() * SIZE, rng.random() * SIZE, small + (big - small) * rng.random() ** 2
        dx = (x - cx + SIZE / 2) % SIZE - SIZE / 2
        dy = (y - cy + SIZE / 2) % SIZE - SIZE / 2
        turn, long = rng.random() * np.pi, 1 + rng.random() * .8
        u, v = (dx * np.cos(turn) + dy * np.sin(turn)) / long, -dx * np.sin(turn) + dy * np.cos(turn)
        d = np.sqrt(u * u + v * v) / r
        # Pushed in, with a lip thrown up round it.
        out += deep * r / big * (-np.exp(-(d ** 2) * 2.2) + .28 * np.exp(-((d - 1.15) ** 2) * 14))
    return out


def scratches(rng, count, shortest, longest, width):
    img = Image.new("L", (SIZE * 2, SIZE * 2), 0)
    draw = ImageDraw.Draw(img)
    for _ in range(count):
        a = rng.normal(.6, .7) if rng.random() < .7 else rng.random() * np.pi
        long = shortest + (longest - shortest) * rng.random() ** 2
        x, y, bend = rng.random() * SIZE, rng.random() * SIZE, rng.normal(0, .25)
        line = [(x + np.cos(a + bend * t) * long * t, y + np.sin(a + bend * t) * long * t) for t in np.linspace(0, 1, 7)]
        for ox in (-SIZE, 0, SIZE):
            for oy in (-SIZE, 0, SIZE):
                draw.line([((px + ox) * 2, (py + oy) * 2) for px, py in line], fill=int(rng.integers(120, 256)), width=max(1, int(width * 2 * (.4 + rng.random() * .8))))
    return np.asarray(img.resize((SIZE, SIZE), Image.LANCZOS), np.float32) / 255


def mix(a, b, t):
    return a * (1 - t[..., None]) + np.asarray(b, np.float32) * t[..., None]


def main():
    rng = np.random.default_rng(4471)
    big, fine, blotch = clouds(rng, 4), clouds(rng, 32, 5, .7), clouds(rng, 2, 6)
    hair, gouge = scratches(rng, 260, 20, 220, .7), scratches(rng, 26, 40, 260, 2.6)
    # Where the paint's gone: in patches, and along anything deep.
    chipped = np.clip(step(clouds(rng, 8, 6, .62) * .8 + big * .28 + blur(gouge, 5) * .25, .83, .86) + step(gouge, .3, .6), 0, 1)
    near = np.clip(blur(chipped, 7) * 2.4, 0, 1)
    runs = clouds(rng, 64, 3, .5, 16)
    bled = np.zeros_like(chipped)
    trail = chipped.copy()
    for _ in range(150):
        trail = np.roll(trail, 1, 0) * .975
        bled = np.maximum(bled, trail)
    bled = blur(bled, 1.5) * step(runs, .45, .8)
    rust = np.clip(step(near * fine, .42, .78) * .85 + bled * .4, 0, 1)

    lumps = dents(rng, 34, 10, 58, 1.0) + dents(rng, 90, 4, 12, .5)
    height = lumps * .5 + clouds(rng, 16, 2) * .16 + fine * .05 - chipped * .11 - gouge * .22 - hair * .07 + rust * fine * .1
    height = (height - height.min()) / (height.max() - height.min())

    coat = np.zeros((SIZE, SIZE, 3), np.float32) + np.array((33, 33, 36), np.float32)
    coat *= (.72 + .5 * big + .22 * fine)[..., None]
    coat = mix(coat, (72, 66, 58), step(blotch, .5, .95) * (.35 + .3 * fine))  # dust
    coat = mix(coat, (9, 9, 10), step(1 - blotch, .62, .95) * .75)  # soot
    coat = mix(coat, (110, 108, 104), hair * .55)
    bare = np.array((120, 118, 114), np.float32) * (.62 + .55 * fine)[..., None]
    colour = mix(coat, (0, 0, 0), np.clip(near - chipped, 0, 1) * .35)
    colour = colour * (1 - chipped[..., None]) + bare * chipped[..., None]
    rusty = np.array((92, 50, 28), np.float32) * (.45 + .8 * fine)[..., None]
    colour = colour * (1 - rust[..., None] * .8) + rusty * rust[..., None] * .8
    hollow = blur(height, 22) - height
    colour *= np.clip(1 - hollow * 1.6, .55, 1.25)[..., None]

    rough = np.clip(.5 + .22 * blotch + .1 * fine - .16 * step(big, .6, .9) - chipped * .2 - hair * .1 + rust * .35, .28, .95)
    metal = np.clip(.25 + chipped * .65 - rust * .5, 0, 1)
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * 26
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * 26
    normal = np.stack((-dx, dy, np.ones_like(dx)), -1)
    normal /= np.linalg.norm(normal, axis=-1, keepdims=True)

    def save(name, values):
        Image.fromarray(np.clip(values, 0, 255).astype(np.uint8)).save(os.path.join(OUT, "battered_%s.jpg" % name), quality=90)
    save("albedo", colour)
    save("normal", (normal * .5 + .5) * 255)
    save("orm", np.stack((np.clip(1 - hollow * 2, .5, 1), rough, metal), -1) * 255)
    Image.fromarray((height * 255).astype(np.uint8)).save(HEIGHT)


if __name__ == "__main__":
    main()
