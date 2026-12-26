"""Paints every kind of wound for scripts/character/wounds.gd: a sheet of 4 x 4
cells, laid over whoever's hurt by shaders/wounds.gdshader. Made from nothing
but noise, so there's no licence to mind.

    pip install numpy scipy pillow
    python3 wound_maps.py ../../assets/characters/wounds

Each cell is seen looking at the skin, with down the body downwards. They're
measurements, not colours, so that a wound can change with time:

    red    bruising, 0 to 1
    green  blood: when it gets there. 1 is wet at once, less is later (the end
           of a run), 0 is never
    blue   how far the skin's broken; over half, it's open flesh

floor_blood.png has four splashes for floors and walls, as see-through white.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

SIZE = 512  # Painted at twice the size they're kept at.
KEPT = 256
rng = np.random.default_rng(97)
Y, X = np.mgrid[0:SIZE, 0:SIZE] / SIZE  # 0 to 1 across the cell


def noise(scale, octaves=4):
    """Smooth noise, 0 to 1, with `scale` lumps across the cell."""
    out, amount, total = np.zeros((SIZE, SIZE)), 1.0, 0.0
    for _ in range(octaves):
        n = int(scale) + 3
        layer = ndimage.zoom(rng.random((n, n)), SIZE / (n - 3) + 1, order=3)[:SIZE, :SIZE]
        out += layer * amount
        total += amount
        amount *= 0.5
        scale *= 2
    out /= total
    return np.clip((out - 0.5) * 1.7 + 0.5, 0, 1)


def step(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def blob(cx, cy, rx, ry, rough=0.35, lumps=4, soft=0.5):
    """A ragged patch: 1 in the middle, 0 outside."""
    d = np.hypot((X - cx) / rx, (Y - cy) / ry) + (noise(lumps) - 0.5) * rough * 2
    return 1 - step(1 - soft, 1, d)


def segment(points, widths, rough=0.0, lumps=24):
    """How far inside a thick line each pixel is (1 on it, 0 at its edge and
    beyond), and how far along it."""
    best = np.full((SIZE, SIZE), -9.0)
    along = np.zeros((SIZE, SIZE))
    ragged = (noise(lumps, 3) - 0.5) * rough if rough else 0.0
    count = len(points) - 1
    for i in range(count):
        a, b = np.array(points[i]), np.array(points[i + 1])
        ab = b - a
        t = np.clip(((X - a[0]) * ab[0] + (Y - a[1]) * ab[1]) / max(ab @ ab, 1e-9), 0, 1)
        d = np.hypot(X - a[0] - ab[0] * t, Y - a[1] - ab[1] * t)
        w = widths[i] + (widths[i + 1] - widths[i]) * t
        inside = 1 - d / np.maximum(w, 1e-6) + ragged
        along = np.where(inside > best, (i + t) / count, along)
        best = np.maximum(best, inside)
    return np.clip(best, 0, 1), along


def run(x, y, length, width, first=0.85, wander=0.0045):
    """Blood running down from (x, y): thin, wandering, a bead at the end."""
    n = 9
    xs = x + np.cumsum(rng.normal(0, wander, n))
    pts = [(xs[i], y + length * i / (n - 1)) for i in range(n)]
    w = [width * (1.15 - 0.55 * i / (n - 1)) for i in range(n)]
    w[-1] = width * 1.15
    inside, along = segment(pts, w, 0.25, 40)
    return step(0.0, 0.25, inside) * (first - (first - 0.12) * along)


def drops(count, cx, cy, spread, size, level=(0.5, 0.95)):
    out = np.zeros((SIZE, SIZE))
    for _ in range(count):
        a, r = rng.random() * 2 * np.pi, spread * rng.random() ** 0.6
        x, y = cx + np.cos(a) * r, cy + np.sin(a) * r
        s = size * (0.25 + rng.random() ** 3)
        d = np.hypot((X - x) / s, (Y - y) / (s * rng.uniform(1, 1.6)))
        out = np.maximum(out, (1 - step(0.75, 1.0, d)) * rng.uniform(*level))
    return out


def bruise(cx, cy, rx, ry, strength=1.0):
    """Mottled, darker in patches, with specks at the edge."""
    b = blob(cx, cy, rx, ry, 0.34, 4, 0.75) * (0.5 + 0.75 * noise(9)) * (0.7 + 0.5 * noise(30, 2))
    specks = (noise(70, 2) > 0.68) * blob(cx, cy, rx * 1.15, ry * 1.15, 0.3, 5, 0.5) * 0.4
    return np.clip(np.maximum(b, specks) * strength, 0, 1)


def split(points, widths, rough=0.7):
    """Torn skin: open in the middle, raw round it."""
    inside, _ = segment(points, widths, rough, 26)
    raw, _ = segment(points, [w * 2.3 for w in widths], rough, 18)
    return np.maximum(step(0.05, 0.5, inside), step(0.0, 0.8, raw) * 0.42)


def seep(points, widths, wide=1.8):
    """Blood gathered round a cut."""
    inside, _ = segment(points, [w * wide + 0.006 for w in widths], 0.7, 14)
    return step(0.0, 0.3, inside) * (0.72 + 0.28 * inside)


def cell(bruising=0, blood=0, flesh=0):
    zero = np.zeros((SIZE, SIZE))
    rgb = np.stack([zero + bruising, zero + blood, zero + flesh], -1)
    edge = np.minimum.reduce([X, Y, 1 - X, 1 - Y])  # Nothing leaks into the next cell.
    return np.clip(rgb, 0, 1) * step(0.015, 0.05, edge)[..., None]


def most(*layers):
    return np.maximum.reduce(layers)


def cells():
    # 0, 1: bruises.
    yield cell(bruise(0.5, 0.5, 0.42, 0.36))
    yield cell(most(bruise(0.42, 0.45, 0.32, 0.3), bruise(0.62, 0.58, 0.26, 0.24, 0.8)))
    # 2: four knuckles, grazed.
    k = [(0.27, 0.46), (0.42, 0.41), (0.58, 0.42), (0.72, 0.48)]
    yield cell(most(bruise(0.5, 0.47, 0.42, 0.3, 0.75), *[bruise(x, y, 0.12, 0.12) for x, y in k]),
               most(*[drops(5, x, y, 0.04, 0.018, (0.6, 0.9)) for x, y in k]),
               most(*[blob(x, y, 0.055, 0.045, 0.6, 14, 0.8) * 0.45 for x, y in k]))
    # 3, 4: skin split by something blunt.
    p, w = [(0.36, 0.36), (0.44, 0.33), (0.52, 0.35), (0.62, 0.31)], [0.006, 0.024, 0.027, 0.005]
    yield cell(bruise(0.5, 0.36, 0.4, 0.28), most(seep(p, w), run(0.45, 0.35, 0.5, 0.017), run(0.52, 0.36, 0.33, 0.013, 0.7), drops(9, 0.5, 0.42, 0.2, 0.012)), split(p, w))
    p, w = [(0.4, 0.27), (0.47, 0.34), (0.5, 0.41), (0.59, 0.45)], [0.005, 0.021, 0.026, 0.005]
    q, v = [(0.5, 0.4), (0.44, 0.44), (0.4, 0.46)], [0.018, 0.011, 0.003]
    yield cell(bruise(0.48, 0.38, 0.38, 0.3), most(seep(p, w), seep(q, v), run(0.5, 0.42, 0.48, 0.018), run(0.41, 0.46, 0.25, 0.011, 0.65)), most(split(p, w), split(q, v)))
    # 5, 6: slashes, a long one and a short deep one.
    p, w = [(0.08, 0.25), (0.3, 0.3), (0.6, 0.38), (0.92, 0.5)], [0.002, 0.013, 0.016, 0.002]
    runs = [run(x, 0.24 + x * 0.27, *how) for x, *how in [(0.2, 0.14, 0.008, 0.6), (0.37, 0.52, 0.015, 0.85, 0.008), (0.45, 0.2, 0.01, 0.7), (0.66, 0.36, 0.013, 0.8, 0.008), (0.79, 0.1, 0.008, 0.5)]]
    yield cell(bruise(0.5, 0.36, 0.45, 0.14, 0.3), most(seep(p, w, 1.7), *runs), split(p, w, 0.3))
    p, w = [(0.36, 0.3), (0.5, 0.33), (0.64, 0.38)], [0.002, 0.03, 0.002]
    yield cell(bruise(0.5, 0.34, 0.26, 0.17, 0.6), most(seep(p, w, 1.9), run(0.48, 0.35, 0.6, 0.022), run(0.55, 0.36, 0.42, 0.015, 0.75), run(0.42, 0.33, 0.25, 0.01, 0.6)), split(p, w, 0.25))
    # 7: a bullet's hole.
    hole = most(1 - step(0.035, 0.05, np.hypot(X - 0.5, Y - 0.36) + (noise(30) - 0.5) * 0.018), blob(0.5, 0.36, 0.085, 0.085, 0.4, 16, 0.6) * 0.42)
    yield cell(bruise(0.5, 0.36, 0.23, 0.21, 0.8), most(blob(0.5, 0.375, 0.1, 0.11, 0.4, 9, 0.4), run(0.5, 0.4, 0.52, 0.02), run(0.46, 0.4, 0.3, 0.012, 0.65), drops(16, 0.5, 0.38, 0.26, 0.012)), hole)
    # 8: shot.
    spots = [(rng.normal(0.5, 0.15), rng.normal(0.4, 0.13)) for _ in range(12)]
    yield cell(bruise(0.5, 0.42, 0.4, 0.34, 0.7),
               most(*[blob(x, y, 0.045, 0.05, 0.4, 14, 0.4) for x, y in spots], *[run(x, y, rng.uniform(0.12, 0.36), 0.011, 0.75) for x, y in spots[:7]]),
               most(*[most(1 - step(0.016, 0.026, np.hypot(X - x, Y - y)), blob(x, y, 0.045, 0.045, 0.4, 16, 0.7) * 0.42) for x, y in spots]))
    # 9: a shock's burn: ferns of red from where it went in.
    fern = np.zeros((SIZE, SIZE))

    def grow(x, y, angle, length, width, depth):
        nonlocal fern
        pts = [(x, y)]
        for _ in range(5):
            angle += rng.normal(0, 0.22)
            x, y = x + np.cos(angle) * length / 5, y + np.sin(angle) * length / 5
            pts.append((x, y))
            if depth and rng.random() < 0.85:
                grow(x, y, angle + rng.choice([-1, 1]) * rng.uniform(0.5, 1.0), length * 0.5, width * 0.6, depth - 1)
        inside, _ = segment(pts, list(np.linspace(width, width * 0.3, 6)))
        fern = np.maximum(fern, step(0, 0.8, inside) * (0.55 + 0.15 * depth))

    for i in range(6):
        grow(0.5, 0.5, i * np.pi / 3 + rng.normal(0, 0.2), 0.36, 0.008, 2)
    char = blob(0.5, 0.5, 0.07, 0.07, 0.5, 14, 0.5)
    yield cell(np.clip(ndimage.gaussian_filter(fern, 2) * 1.1 + bruise(0.5, 0.5, 0.2, 0.2, 0.5), 0, 1), 0, char * 0.48)
    # 10: teeth, two rows of them.
    teeth = [(0.5 + np.sin(a) * 0.17, 0.4 + s * (np.cos(a) * 0.13)) for s in (-1, 1) for a in np.linspace(-1.05, 1.05, 6)]
    yield cell(bruise(0.5, 0.4, 0.3, 0.26, 0.7),
               most(*[blob(x, y, 0.03, 0.035, 0.4, 16, 0.4) for x, y in teeth], *[run(x, y, rng.uniform(0.15, 0.4), 0.011, 0.75) for x, y in teeth[6:]]),
               most(*[most(blob(x, y, 0.014, 0.024, 0.4, 24, 0.4), blob(x, y, 0.03, 0.04, 0.3, 16, 0.7) * 0.42) for x, y in teeth]))
    # 11: a graze: skin dragged off in stripes.
    slant = (X * 0.3 + Y) * 1.0
    stripes = ndimage.zoom(rng.random((90, 5)), (SIZE / 90 * 1.0, SIZE / 5), order=1)[:SIZE, :SIZE]
    stripes = ndimage.map_coordinates(stripes, [np.clip(slant * SIZE * 0.75, 0, SIZE - 1), X * (SIZE - 1)], order=1)
    patch = blob(0.5, 0.45, 0.42, 0.3, 0.5, 6, 0.6)
    graze = patch * step(0.38, 0.8, stripes)
    yield cell(bruise(0.5, 0.45, 0.42, 0.32, 0.6), graze * (noise(40, 2) > 0.52) * 0.8, graze * 0.47)
    # 12: a nosebleed. The nostrils are at the top, the mouth half way down.
    yield cell(bruise(0.5, 0.2, 0.2, 0.12, 0.45), most(run(0.44, 0.2, 0.28, 0.034, 1.0, 0.009), run(0.42, 0.42, 0.4, 0.022, 0.7, 0.012), run(0.565, 0.2, 0.17, 0.02, 0.9, 0.008), blob(0.47, 0.44, 0.12, 0.035, 0.7, 9, 0.4) * 0.75,
               blob(0.44, 0.205, 0.04, 0.03, 0.3, 9, 0.4), blob(0.56, 0.205, 0.04, 0.03, 0.3, 9, 0.4), drops(8, 0.5, 0.4, 0.2, 0.01)))
    # 13: a black eye: darkest under it and in the corner, the eye itself clear.
    d = np.hypot((X - 0.5) / 0.4, (Y - 0.5) / 0.33) + (noise(5) - 0.5) * 0.3
    ring = (1 - step(0.45, 1.0, d)) * (0.72 + 0.4 * noise(9)) * (0.75 + 0.4 * step(0.4, 0.75, Y))
    yield cell(np.clip(ring, 0, 1), 0, blob(0.7, 0.33, 0.05, 0.012, 0.5, 20, 0.8) * 0.45)
    # 14: a split lip.
    p, w = [(0.47, 0.33), (0.49, 0.4), (0.48, 0.47)], [0.008, 0.024, 0.006]
    yield cell(bruise(0.49, 0.42, 0.28, 0.17, 0.7), most(seep(p, w, 1.7), run(0.485, 0.45, 0.28, 0.026, 0.8, 0.009)), split(p, w))
    # 15: somebody's blood, thrown on.
    streaks = [segment([(x, y), (x + dx, y + 0.1)], [0.012, 0.003])[0] for x, y, dx in [(0.3, 0.3, 0.12), (0.6, 0.25, 0.1), (0.45, 0.5, 0.14)]]
    yield cell(0, most(blob(0.46, 0.42, 0.13, 0.1, 0.8, 9, 0.25) * 0.95, drops(75, 0.5, 0.48, 0.42, 0.032, (0.7, 0.98)), *[step(0, 0.3, s) * 0.9 for s in streaks], run(0.45, 0.45, 0.3, 0.013, 0.7)))


def floor_blood():
    """Four splashes: a drip, spots, a splash thrown one way (up), a pool."""
    drip = most(1 - step(0.13, 0.15, np.hypot(X - 0.5, Y - 0.5) + (noise(18) - 0.5) * 0.05), drops(14, 0.5, 0.5, 0.3, 0.022, (1, 1)))
    spots = most(drops(60, 0.5, 0.5, 0.42, 0.045, (1, 1)), drops(60, 0.5, 0.5, 0.45, 0.015, (1, 1)))
    thrown = blob(0.5, 0.8, 0.14, 0.12, 0.7, 9, 0.2)
    for _ in range(46):
        a, far = rng.normal(0, 0.36), rng.random() ** 0.8 * 0.68 + 0.05
        x, y = 0.5 + np.sin(a) * far, 0.82 - np.cos(a) * far
        long = 0.012 + 0.035 * far * rng.random()
        s = segment([(x, y), (x + np.sin(a) * long, y - np.cos(a) * long)], [0.004 + 0.011 * rng.random(), 0.002])[0]
        thrown = np.maximum(thrown, step(0, 0.35, s))
    d = np.hypot(X - 0.5, Y - 0.5) / 0.4 + (noise(3, 3) - 0.5) * 0.7
    pool = 1 - step(0.86, 0.98, d)
    edge = step(0.0, 0.03, np.minimum.reduce([X, Y, 1 - X, 1 - Y]))
    return [np.clip(p, 0, 1) * edge for p in (drip, spots, thrown, pool)]


def sheet(parts, across):
    small = [np.asarray(ndimage.zoom(p, (0.5, 0.5) + (1,) * (p.ndim - 2), order=1)) for p in parts]
    rows = [np.concatenate(small[i:i + across], 1) for i in range(0, len(small), across)]
    return np.round(np.clip(np.concatenate(rows, 0), 0, 1) * 255).astype(np.uint8)


if __name__ == "__main__":
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    Image.fromarray(sheet([ndimage.gaussian_filter(c, (0.8, 0.8, 0)) for c in cells()], 4)).save(out / "wounds.png", optimize=True)
    alpha = sheet(floor_blood(), 2)
    white = np.full(alpha.shape, 255, np.uint8)
    Image.fromarray(np.stack([white, white, white, alpha], -1)).save(out / "floor_blood.png", optimize=True)
