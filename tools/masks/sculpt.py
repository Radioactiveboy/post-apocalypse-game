#!/usr/bin/env python3
"""Carves the masks at Men-ya (scripts/masks/): a height field for each, in
millimetres, worked over with gouges and curves, then painted.

    pip install numpy scipy pillow
    python3 tools/masks/sculpt.py [name ...]      # all of them, or just these

For each it writes to assets/masks/:
  <name>.glb            the shell, its back and any horns, beard or filters,
                        in the survivor's rest pose (metres, facing +Z)
  <name>_normal.jpg     what the shell's too coarse to show
  <name>_orm.jpg        occlusion, roughness, metal
  <name>_<finish>.jpg   its paint, one for each finish

MaskKit puts them together. Everything here is made from scratch.
"""
import json
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.interpolate import PchipInterpolator, RegularGridInterpolator
from scipy.ndimage import gaussian_filter, minimum_filter

OUT = Path(__file__).resolve().parents[2] / "assets/masks"
W, H = 512, 640  # Two pixels to the millimetre.
X0, X1, Y0, Y1 = -128.0, 128.0, -148.0, 172.0
# Where the middle of the mask is on the survivor in his rest pose (m).
HEIGHT = 1.735
X, Y = np.meshgrid(np.linspace(X0, X1, W), np.linspace(Y1, Y0, H))
AX = np.abs(X)
RIM = 13.0  # How deep the edge is turned back.


# --- Tools ------------------------------------------------------------------

def step(a, b, v):
    t = np.clip((v - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def bump(cx, cy, sx, sy, turn=0.0, x=None):
    x = X if x is None else x
    c, s = np.cos(turn), np.sin(turn)
    u, v = (x - cx) * c + (Y - cy) * s, -(x - cx) * s + (Y - cy) * c
    return np.exp(-(u / sx) ** 2 - (v / sy) ** 2)


def along(points, x=None):
    """(distance to a smooth curve through `points`, how far along it 0 to 1)."""
    x = X if x is None else x
    p = np.array(points, float)
    t = np.r_[0.0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]
    t /= t[-1]
    fine = np.linspace(0.0, 1.0, 28)
    q = np.c_[PchipInterpolator(t, p[:, 0])(fine), PchipInterpolator(t, p[:, 1])(fine)] if len(p) > 2 else np.array([p[0] + (p[1] - p[0]) * f for f in fine])
    best, where = np.full(X.shape, 1e9), np.zeros(X.shape)
    for i in range(len(q) - 1):
        a, d = q[i], q[i + 1] - q[i]
        k = np.clip(((x - a[0]) * d[0] + (Y - a[1]) * d[1]) / (d @ d), 0.0, 1.0)
        dist = np.hypot(x - a[0] - d[0] * k, Y - a[1] - d[1] * k)
        near = dist < best
        best[near], where[near] = dist[near], ((i + k) / (len(q) - 1))[near]
    return best, where


def ridge(points, width, taper=True, x=None):
    """A ridge 1 high along a curve, dying away toward its ends."""
    d, t = along(points, x)
    return np.exp(-(d / width) ** 2) * (0.12 + 0.88 * np.sin(np.pi * np.clip(t, 0.0, 1.0)) ** 0.7 if taper else 1.0)


def stroke(points, width, x=None, soft=0.7, ends=0.12):
    """A brush stroke: hard-edged, swelling in the middle."""
    d, t = along(points, x)
    w = width * (ends + (1.0 - ends) * np.sin(np.pi * np.clip(t, 0.0, 1.0)) ** 0.7)
    return step(soft, -soft, d - w)


def almond(cx, cy, length, up, down, tilt=0.0, bend=0.0, x=None):
    """Millimetres inside an eye (or mouth) shape, negative outside."""
    x = AX if x is None else x
    c, s = np.cos(tilt), np.sin(tilt)
    u, v = (x - cx) * c + (Y - cy) * s, -(x - cx) * s + (Y - cy) * c
    curve = 1.0 - (u / length) ** 2
    v = v - bend * curve
    return np.where(np.abs(u) < length, np.minimum(up * curve - v, v + down * curve), -np.hypot(np.abs(u) - length, v) - 0.5)


def fang(up, size):
    """Half the width of a tooth, `up` from its point (0) to its root (1)."""
    return np.where(up > 0.0, size * np.clip(up, 0.0, 1.0) ** 0.75, -3.0)


def noise(seed, scale, squash=1.0):
    rng = np.random.default_rng(seed)
    n = gaussian_filter(rng.standard_normal((H, W)), (scale * 2.0 * squash, scale * 2.0), mode="wrap")
    return n / n.std()


def blend(image, color, mask):
    return image + (np.array(color) - image) * np.clip(mask, 0.0, 1.0)[..., None]


def width_at(points):
    """Half the width of the mask at each height, from [(y, half width)...]."""
    p = np.array(sorted(points), float)
    f = PchipInterpolator(p[:, 0], p[:, 1], extrapolate=False)
    return np.nan_to_num(f(Y), nan=-40.0)


def shell():
    """The curve of a face, clear of the survivor's own."""
    z = 100.0 + 84.0 * np.sqrt(np.clip(1.0 - (X / 106.0) ** 2, 0.02, 1.0))
    return z - 0.0016 * np.maximum(Y, 0.0) ** 2 - 0.0013 * np.minimum(Y, 0.0) ** 2


OVAL = [(-122, 0), (-119, 22), (-110, 42), (-92, 60), (-65, 75), (-30, 86), (10, 91), (50, 89), (80, 80), (100, 64), (113, 42), (119, 20), (121, 0)]


class Mask:
    """What a carver function hands back."""

    def __init__(self, inside, carve):
        self.inside = inside          # mm inside the outline
        self.z = carve                # mm
        self.fine = np.zeros(X.shape)  # detail only the normal map gets
        self.rough = np.full(X.shape, 0.42)
        self.metal = np.zeros(X.shape)
        self.finishes = {}            # name -> paint
        self.holes = np.zeros(X.shape)  # eye holes and the like, 0 to 1
        self.parts = []               # (material, vertices, normals, triangles)
        self.grille = np.zeros(X.shape)  # where the filter shows


GRILLE = np.array([0.085, 0.082, 0.078])


def fit_filter(m, mouth):
    """Woven steel behind the teeth, wherever `mouth` is open."""
    weave = 0.5 + 0.5 * np.cos(X * 2.1) * np.cos(Y * 2.1)
    m.grille = np.maximum(m.grille, mouth)
    m.fine += mouth * weave * 0.9
    m.metal = np.maximum(m.metal, mouth * 0.7)
    m.rough = m.rough * (1 - mouth) + 0.45 * mouth


# --- Little solids --------------------------------------------------------------

def tube(path, radii, sides=10, squash=1.0):
    """A bent tapering rod through `path` (mm)."""
    p = np.array(path, float)
    r = np.array(radii, float)
    v, n, tri = [], [], []
    t = np.gradient(p, axis=0)
    t /= np.linalg.norm(t, axis=1)[:, None]
    side = np.cross(t[0], [0.3, 0.2, 1.0])
    for i in range(len(p)):
        side = side - t[i] * (side @ t[i])
        side /= np.linalg.norm(side)
        up = np.cross(t[i], side)
        for k in range(sides):
            a = 2 * np.pi * k / sides
            out = side * np.cos(a) + up * np.sin(a) * squash
            v.append(p[i] + out * r[i])
            n.append(out / np.linalg.norm(out))
    for i in range(len(p) - 1):
        for k in range(sides):
            a, b = i * sides + k, i * sides + (k + 1) % sides
            tri += [(a, b, b + sides), (a, b + sides, a + sides)]
    return np.array(v), np.array(n), np.array(tri)


def disc_stack(centre, axis, rings, sides=20):
    """A turned shape: rings of (along the axis, radius), hard-edged."""
    axis = np.array(axis, float) / np.linalg.norm(axis)
    side = np.cross(axis, [0.0, 1.0, 0.13])
    side /= np.linalg.norm(side)
    up = np.cross(axis, side)
    v, n, tri = [], [], []
    for (h0, r0), (h1, r1) in zip(rings, rings[1:]):
        slope = np.array([r0 - r1, h1 - h0])
        slope = slope / max(np.linalg.norm(slope), 1e-6)
        base = len(v)
        for h, r in ((h0, r0), (h1, r1)):
            for k in range(sides):
                a = 2 * np.pi * k / sides
                out = side * np.cos(a) + up * np.sin(a)
                v.append(np.array(centre) + axis * h + out * r)
                n.append(out * slope[1] + axis * slope[0])
        for k in range(sides):
            a, b = base + k, base + (k + 1) % sides
            tri += [(a, b, b + sides), (a, b + sides, a + sides)]
    return np.array(v), np.array(n), np.array(tri)


def canisters(m, x, y, z, radius=15.0):
    """A pair of screw-in filters low on the cheeks."""
    for s in (-1.0, 1.0):
        axis = (s * 0.62, -0.42, 0.66)
        at = (s * x, y, z)
        m.parts.append(("steel", *disc_stack(at, axis, [(-8, radius * 0.8), (6, radius * 0.8), (6, radius), (15, radius), (17, radius * 0.88), (17, radius * 0.7), (14.5, radius * 0.66), (14.5, 0.0)])))
        m.parts.append(("band", *disc_stack(at, axis, [(8.5, radius), (8.5, radius + 0.9), (12.0, radius + 0.9), (12.0, radius)])))


def tuft(root, out, length, count, spread, seed, droop=0.6, thick=1.7):
    """A bunch of horsehair."""
    rng = np.random.default_rng(seed)
    vs, ns, ts, base = [], [], [], 0
    for _ in range(count):
        d = np.array(out, float) + rng.normal(0, spread, 3)
        d /= np.linalg.norm(d)
        at = np.array(root, float) + rng.normal(0, 1.0, 3) * np.array([4.0, 2.0, 1.0])
        size = length * rng.uniform(0.7, 1.1)
        path = [at + d * size * t + np.array([0.0, -droop * size * t * t, 0.0]) for t in np.linspace(0, 1, 5)]
        v, n, t = tube(path, np.array([1.0, 1.0, 0.85, 0.6, 0.1]) * thick, 4)
        vs.append(v); ns.append(n); ts.append(t + base)
        base += len(v)
    return np.concatenate(vs), np.concatenate(ns), np.concatenate(ts)


# --- Paint ---------------------------------------------------------------------

def crazed(seed, scale=5.5):
    """Hairline cracks in old lacquer, 0 to 1."""
    rng = np.random.default_rng(seed)
    pts = rng.uniform([X0, Y0], [X1, Y1], (int((256 * 320) / (scale * scale * 4)), 2))
    from scipy.spatial import cKDTree
    d, _ = cKDTree(pts).query(np.c_[(X + noise(seed + 1, 3) * 0.8).ravel(), (Y + noise(seed + 2, 3) * 0.8).ravel()], k=2)
    gap = (d[:, 1] - d[:, 0]).reshape(X.shape)
    return step(0.32, 0.0, gap) * step(-0.3, 1.0, noise(seed + 3, 16))


def lacquer(m, color, seed, wear=0.5):
    """Old lacquer over gesso over wood: uneven, crazed, rubbed at the high places."""
    base = np.ones((*X.shape, 3)) * np.array(color)
    base *= (1.0 + 0.06 * noise(seed, 14) + 0.03 * noise(seed + 5, 2.5))[..., None]
    cracks = crazed(seed)
    base = blend(base, np.array(color) * 0.38, cracks * 0.55)
    chips = step(2.75 - wear * 0.5, 2.95 - wear * 0.5, noise(seed + 9, 2.2) + 0.55 * noise(seed + 10, 9) + 1.5 * step(8.0, 0.0, m.inside))
    base = blend(base, (0.40, 0.27, 0.17), chips * 0.9)
    m.fine = m.fine - cracks * 0.12 - chips * 0.35 if not m.finishes else m.fine
    return base


def timber(m, seed, color=(0.60, 0.41, 0.24)):
    """Bare cypress, straight off the knife."""
    warp = noise(seed, 30) * 5.0
    grain = np.sin((X + warp + m.z * 0.6) * 0.85) * 0.5 + 0.5
    fibre = noise(seed + 2, 0.5, 14.0)
    base = np.ones((*X.shape, 3)) * np.array(color)
    return base * (0.78 + 0.26 * grain + 0.05 * fibre)[..., None]


def finish(m, name, paint, dirt=0.75, eyes=True):
    """Shades the hollows and lays the grime in, then it's done."""
    height = m.z + m.fine
    hollow = np.clip((gaussian_filter(height, 7) - height) / 3.2, 0.0, 1.0) * 0.6 + np.clip((gaussian_filter(height, 22) - height) / 10.0, 0.0, 1.0) * 0.6
    paint = blend(paint, GRILLE * (0.7 + 0.7 * (0.5 + 0.5 * np.cos(X * 2.1) * np.cos(Y * 2.1)))[..., None], m.grille)
    paint = paint * (1.0 - dirt * np.clip(hollow, 0, 1))[..., None]
    grime = step(0.2, 1.6, noise(77, 12) + 0.8 * step(16.0, 0.0, m.inside) - 0.4)
    paint = blend(paint, paint * np.array([0.55, 0.47, 0.38]), grime * 0.55 * dirt)
    if eyes:
        paint = blend(paint, (0.012, 0.01, 0.01), m.holes)
    m.finishes[name] = np.clip(paint, 0.0, 1.0)


GOLD = (0.80, 0.56, 0.20)


def gild(m, mask):
    m.metal = np.maximum(m.metal, mask * 0.85)
    m.rough = m.rough * (1 - mask) + 0.33 * mask


# --- The masks --------------------------------------------------------------------

def blank():
    m = Mask(width_at(OVAL) - AX, shell())
    m.z += 15 * bump(0, -28, 11, 26) + 9 * bump(0, -44, 14, 10) - 5 * bump(38, 14, 24, 13, x=AX) + 3 * bump(0, -100, 30, 16) + 4 * bump(46, -22, 26, 22, x=AX)
    m.z += 4 * ridge([(12, 24), (34, 34), (64, 26)], 9, x=AX)
    eye = almond(37, 11, 19, 2.6, 2.6, tilt=-0.05, bend=-2.4)
    m.holes = step(-0.4, 0.7, eye)
    m.z -= 4 * step(-3, 2, eye)
    m.rough[:] = 0.3
    # It's been dropped, and mended with gold.
    break_line = np.maximum.reduce([stroke(p, 1.0, soft=0.5, ends=0.6) for p in (
        [(30, 121), (24, 84), (38, 58), (30, 30), (44, 4), (38, -26), (56, -52), (74, -58)], [(38, 58), (62, 64), (88, 52)], [(38, -26), (20, -46), (14, -78)])])
    m.fine += break_line * 0.5
    gild(m, break_line)
    for name, color in (("white", (0.80, 0.77, 0.70)), ("black", (0.045, 0.04, 0.045))):
        finish(m, name, blend(lacquer(m, color, 11, 0.35), GOLD, break_line), 0.6)
    finish(m, "wood", timber(m, 3), 0.7)
    return m


def fox():
    face = width_at([(-116, 0), (-112, 15), (-98, 28), (-70, 45), (-38, 68), (-5, 85), (30, 90), (62, 84), (88, 66), (104, 40), (110, 0)]) - AX
    # Ears: up from the brow to a point, a little out.
    t = np.clip((Y - 60.0) / 106.0, 0.0, 1.0)
    ear_mid, ear_half = 57.0 + 7.0 * t, 33.0 * (1.0 - t) ** 0.8
    ear = np.where((Y > 60) & (Y < 166), ear_half - np.abs(AX - ear_mid), -40.0)
    m = Mask(np.maximum(face, ear), shell())
    m.z += 0.0013 * np.maximum(Y - 60, 0) ** 2
    m.z += 44 * bump(0, -52, 27, 36) + 14 * bump(0, -18, 15, 36) - 7 * bump(36, 12, 25, 14, -0.3, AX) + 6 * bump(56, -8, 22, 18, x=AX)
    m.z += 7 * ridge([(10, 18), (28, 34), (64, 50)], 9, x=AX) - 6 * bump(0, 44, 12, 26)
    hollow = step(1, 13, ear) * step(82, 104, Y)
    m.z -= 9 * hollow
    # The jaw: a long smile, teeth, and what's behind them.
    mouth = almond(0, -72, 40, 3, 13, bend=-7, x=X)
    opened = step(-0.5, 0.8, mouth)
    m.z -= 12 * step(-1.5, 2.5, mouth)
    teeth = np.zeros(X.shape)
    for cx, size, drop in ((23, 5.0, 13), (13.5, 3.0, 6.5), (6.5, 3.0, 6), (0, 3.0, 6), (30, 3, 6)):
        top = -72 - 7 * (1 - (cx / 40) ** 2) + 3.4 * (1 - (cx / 40) ** 2)
        teeth = np.maximum(teeth, step(-0.5, 0.5, fang((Y - (top - drop)) / drop, size) - np.abs(AX - cx)) * (Y < top + 1))
    teeth *= opened
    m.z += 9 * teeth
    fit_filter(m, opened * (1 - teeth))
    nose = step(-1, 1, 1 - (X / 12) ** 2 - ((Y + 33) / 7.5) ** 2 - 0.02 * AX)
    m.z += 5 * bump(0, -32, 12, 7)
    eye = almond(38, 13, 23, 5.4, 4.2, tilt=0.42, bend=1.5)
    m.holes = step(-0.3, 0.7, eye - 1.7)
    m.z -= 4 * step(-2, 3, eye)
    lids = step(-0.4, 0.4, eye) * (1 - m.holes)
    liner = np.maximum(step(-2.6, -1.6, eye), stroke([(56, 20), (66, 30), (78, 34)], 2.6, AX)) * (1 - step(-0.4, 0.4, eye))
    red = np.maximum.reduce([
        hollow, stroke([(16, 32), (34, 44), (68, 60)], 3.8, AX), step(-0.6, 0.6, 5.0 - np.hypot(X, (Y - 52) * 0.42)) ,
        stroke([(9, 44), (15, 62), (9, 84)], 2.7, AX), stroke([(58, -4), (74, 2), (88, 14)], 2.6, AX), stroke([(54, -14), (70, -12), (84, -2)], 2.4, AX), stroke([(47, -24), (62, -25), (75, -17)], 2.1, AX)])
    lips = step(-3.2, -2.2, mouth) * (1 - opened)
    red = np.maximum(red, lips)
    gold = np.maximum.reduce([lids, stroke([(18, 39), (36, 51), (66, 68)], 1.2, AX), step(1.2, 0.2, np.abs(np.hypot(X, (Y - 52) * 0.42) - 7.4)), step(1.1, 0.2, np.abs(ear - 5.5)) * step(84, 104, Y), teeth])
    gild(m, gold * (1 - red * (1 - teeth)))
    m.rough[:] = np.where(gold > 0.5, m.rough, np.where(m.grille > 0.5, m.rough, 0.32))
    canisters(m, 45, -62, 163, 12.5)
    for name, color, marks in (("white", (0.82, 0.79, 0.72), (0.52, 0.035, 0.03)), ("black", (0.04, 0.036, 0.042), (0.55, 0.04, 0.03)), ("red", (0.46, 0.05, 0.035), (0.80, 0.74, 0.62))):
        p = blend(blend(lacquer(m, color, 21, 0.45), marks, red), GOLD, gold)
        finish(m, name, blend(p, (0.02, 0.018, 0.02), np.maximum(nose, liner)))
    finish(m, "wood", timber(m, 5), 0.8)
    return m


def demon():
    m = Mask(width_at([(-124, 0), (-121, 26), (-112, 48), (-90, 68), (-60, 82), (-25, 91), (10, 93), (45, 93), (75, 86), (96, 70), (108, 46), (114, 20), (116, 0)]) - AX, shell())
    # Brow like a landslide, nose like a fist.
    m.z += 25 * ridge([(7, 20), (24, 36), (48, 50), (76, 50)], 11, x=AX) + 12 * ridge([(5, 40), (12, 60), (34, 74)], 7, x=AX) + 9 * ridge([(9, 78), (30, 90), (54, 88)], 6, x=AX)
    m.z += 23 * bump(0, -8, 11, 28) + 21 * bump(0, -26, 16, 13) + 16 * bump(18, -27, 10, 9, x=AX) - 11 * bump(17, -36, 5, 4, x=AX)
    m.z += 15 * bump(58, -14, 22, 17, 0.4, AX) - 11 * bump(36, 14, 23, 14, 0.2, AX) + 13 * bump(0, -104, 24, 12)
    m.z += 8 * ridge([(22, -22), (44, -36), (62, -60), (60, -86)], 6, x=AX) + 5 * ridge([(66, 2), (80, -14), (80, -40)], 5, x=AX)
    eye = almond(37, 14, 21, 9, 8.5, tilt=0.28)
    ball = step(-0.5, 0.8, eye)
    m.z += 11 * np.sqrt(np.clip(1 - ((AX - 37) / 21) ** 2 - ((Y - 14) / 13) ** 2, 0, 1)) * ball
    m.holes = step(0.6, -0.4, np.hypot(AX - 34, Y - 13) - 4.6)
    m.z -= 8 * m.holes
    liner = step(-2.8, -1.8, eye) * (1 - ball)
    mouth = almond(0, -66, 60, 10, 17, bend=-2, x=X) + 2.0 * np.cos(X * 0.1)
    opened = step(-0.5, 0.8, mouth)
    m.z += 9 * np.exp(-((mouth + 4.0) / 4.5) ** 2)
    m.z -= 14 * step(-1, 3, mouth)
    curve = 1 - (X / 60) ** 2
    top, low = -66 + 10 * curve - 2 * curve, -66 - 17 * curve - 2 * curve
    slot = np.abs(((AX + 5.5) % 11) - 5.5)
    upper = step(-0.5, 0.5, 4.9 - slot) * step(-0.5, 0.5, Y - (top - 7.5)) * (AX < 50)
    lower = step(-0.5, 0.5, 4.9 - slot) * step(-0.5, 0.5, (low + 6.5) - Y) * (AX < 44)
    fang_up = step(-0.6, 0.6, fang((Y - (top - 23)) / 23, 6.4) - np.abs(AX - 33))
    fang_low = step(-0.6, 0.6, fang(((low + 24) - Y) / 24, 5.8) - np.abs(AX - 22))
    teeth = np.maximum(np.maximum(upper, lower) * opened, np.maximum(fang_up * (Y < top + 2), fang_low * (Y > low - 2)))
    m.z += 11 * np.maximum(upper, lower) * opened * (1 - (slot / 8) ** 2) + 18 * np.maximum(fang_up * (Y < top + 2), fang_low * (Y > low - 2))
    fit_filter(m, opened * (1 - teeth))
    lips = step(-6.5, -5.0, mouth) * (1 - opened) * (1 - teeth)
    wrinkles = sum(ridge(p, 1.6, x=AX) for p in ([(5, 30), (8, 42), (6, 54)], [(48, -4), (62, 2), (80, 0)], [(46, -10), (62, -8), (80, -12)], [(26, -44), (38, -46), (46, -52)]))
    m.z -= 2.6 * wrinkles
    gold = np.maximum(ball * (1 - m.holes), teeth)
    gild(m, gold)
    m.rough[:] = np.where((gold > 0.5) | (m.grille > 0.5), m.rough, 0.3)
    brows = stroke([(9, 28), (28, 45), (54, 60), (80, 56)], 5.5, AX) * step(-0.6, 0.4, np.sin((AX * 0.7 - Y) * 1.6))
    for s in (-1.0, 1.0):
        path = [(s * (46 + 20 * np.sin(t * 1.9)), 84 + 88 * t, 128 + 34 * np.sin(t * 2.6) - 14 * t) for t in np.linspace(0, 1, 12)]
        m.parts.append(("horn", *tube(path, [15.5 * (1 - t) ** 0.75 + 0.9 * np.cos(t * 44) * (1 - t) + 0.4 for t in np.linspace(0, 1, 12)], 14)))
        m.parts.append(("band", *disc_stack((s * 48.5, 91, 131), (s * 0.42, 0.86, 0.28), [(-2, 14.8), (-2, 16.6), (5, 15.8), (5, 14)])))
    canisters(m, 62, -78, 137, 14)
    for name, color, dark in (("red", (0.47, 0.035, 0.025), (0.13, 0.008, 0.01)), ("blue", (0.055, 0.13, 0.20), (0.012, 0.03, 0.055)), ("black", (0.045, 0.036, 0.036), (0.36, 0.03, 0.022))):
        p = lacquer(m, color, 31, 0.6)
        p = blend(p, dark, lips)
        p = blend(blend(p, (0.02, 0.016, 0.016), np.maximum(brows, liner)), GOLD, gold)
        finish(m, name, p, 0.85)
    finish(m, "wood", timber(m, 7), 0.9)
    return m


def old_man():
    m = Mask(width_at([(-120, 0), (-117, 24), (-106, 44), (-86, 58), (-60, 72), (-25, 86), (15, 91), (55, 88), (85, 76), (103, 54), (112, 30), (116, 0)]) - AX, shell())
    m.z += 16 * bump(0, -16, 12, 30) + 13 * bump(0, -34, 17, 10) + 9 * bump(17, -34, 8, 7, x=AX) + 17 * bump(50, -22, 23, 17, -0.3, AX) - 8 * bump(36, 14, 25, 11, x=AX) + 9 * bump(0, -98, 24, 12)
    m.z += 7 * ridge([(12, 26), (34, 38), (66, 30)], 8, x=AX)
    # Smiling so hard that everything's a line.
    eye = almond(39, 10, 22, 1.4, 3.6, tilt=-0.1, bend=8.0)
    m.holes = step(-0.3, 0.6, eye)
    m.z -= 5 * step(-2, 2, eye)
    lines = [[(8, 46), (30, 56), (66, 50)], [(6, 58), (32, 68), (62, 63)], [(5, 71), (30, 80), (54, 76)], [(5, 84), (26, 92), (42, 90)], [(64, 14), (74, 18), (84, 28)], [(65, 9), (76, 10), (88, 14)], [(64, 4), (76, 0), (87, -1)],
             [(24, -24), (44, -44), (52, -66)], [(70, -8), (74, -28), (66, -50)], [(78, -10), (81, -28), (74, -46)], [(30, 0), (44, 2), (58, -2)], [(28, -6), (44, -5), (60, -9)], [(10, -62), (16, -56), (26, -58)]]
    carved = np.maximum.reduce([ridge(p, 2.0, x=AX) for p in lines])
    m.z += 4.0 * gaussian_filter(np.maximum.reduce([ridge(p, 5.5, x=AX) for p in lines]), 3) - 5.5 * carved
    mouth = almond(0, -72, 39, 7.5, 9.5, bend=-9, x=X)
    opened = step(-0.5, 0.8, mouth)
    m.z += 5 * np.exp(-((mouth + 3.5) / 3.6) ** 2) - 12 * step(-1, 3, mouth)
    teeth = opened * ((np.abs(X - 7) < 4.6) | (np.abs(X + 14) < 4.4)) * (Y > -76) + opened * (np.abs(X + 3) < 4.6) * (Y < -84)
    teeth = gaussian_filter(teeth.astype(float), 0.8)
    m.z += 9 * teeth
    fit_filter(m, opened * (1 - teeth))
    # The jaw's a separate piece, tied on with cord.
    cut = step(1.5, 0.6, np.abs(Y + 69 - 0.0032 * X * X)) * step(39, 42, AX)
    m.z -= 7 * cut
    cord = step(-0.5, 0.5, 2.6 - np.abs(AX - 62)) * step(-0.5, 0.5, 13 - np.abs(Y + 57))
    m.z += 5 * cord * np.sqrt(np.clip(1 - ((AX - 62) / 3.0) ** 2, 0, 1))
    lips = step(-4.6, -3.4, mouth) * (1 - opened)
    m.rough[:] = np.where(m.grille > 0.5, m.rough, 0.5)
    for s in (-1.0, 1.0):
        m.parts.append(("hair", *tuft((s * 36, 41, 172), (s * 0.25, 0.25, 1.0), 25, 60, 0.6, 5 + int(s), 0.35, 1.9)))
    m.parts.append(("hair", *tuft((0, -106, 158), (0.0, -0.75, 0.75), 92, 46, 0.16, 9, 0.5, 2.1)))
    m.parts.append(("hair", *tuft((0, -100, 163), (0.0, -0.7, 0.8), 60, 26, 0.22, 10, 0.6, 1.8)))
    canisters(m, 53, -88, 142, 12.5)
    for name, color in (("pale", (0.72, 0.60, 0.43)), ("dark", (0.21, 0.115, 0.07))):
        p = blend(lacquer(m, color, 41, 0.55), np.array(color) * 0.3, carved * 0.8)
        p = blend(blend(p, (0.42, 0.10, 0.07), lips * 0.9), (0.35, 0.05, 0.04), cord)
        finish(m, name, blend(p, (0.62, 0.52, 0.33), teeth))
    finish(m, "wood", timber(m, 8), 0.9)
    return m


def fool():
    m = Mask(width_at(OVAL) - AX, shell())
    m.z += 15 * bump(-2, -14, 15, 18) + 12 * bump(46, -20, 24, 20, x=AX) - 7 * bump(36, 16, 20, 14, x=AX)
    m.z += 8 * ridge([(16, 30), (34, 46), (58, 38)], 8, x=X) + 8 * ridge([(-14, 24), (-34, 30), (-60, 20)], 8, x=X)
    big, small = np.hypot(X - 36, Y - 15), np.hypot(X + 36, Y - 11)
    whites = np.maximum(step(0.6, -0.6, big - 14), step(0.6, -0.6, small - 9.5))
    m.z += 5 * whites
    m.holes = np.maximum(step(0.5, -0.5, big - 6), step(0.5, -0.5, small - 4.6))
    m.z -= 6 * m.holes
    rings = np.maximum(step(1.5, 0.6, np.abs(big - 15)), step(1.4, 0.5, np.abs(small - 10.5)))
    # A mouth pulled out sideways into a spout, for blowing on fires with.
    sx, sy = 15.0, -62.0
    m.z += 34 * bump(sx, sy, 25, 22) + 6 * bump(-26, -58, 20, 18)
    spout = np.hypot(X - sx - 3, Y - sy)
    m.parts.append(("shell", *disc_stack((sx + 2, sy, 196), (0.3, -0.05, 1.0), [(0, 17), (12, 14.5), (22, 14.2), (24, 13), (24, 10), (17, 9.6)], 24)))
    m.parts.append(("steel", *disc_stack((sx + 2, sy, 196), (0.3, -0.05, 1.0), [(17.5, 9.8), (17.6, 0.0)], 24)))
    m.parts.append(("band", *disc_stack((sx + 2, sy, 196), (0.3, -0.05, 1.0), [(14, 14.4), (14, 15.6), (18, 15.4), (18, 14.2)], 24)))
    folds = ridge([(-8, -36), (-20, -52), (-14, -76)], 3.0) + ridge([(40, -38), (46, -58), (38, -82)], 3.0)
    m.z -= 3 * folds
    # And a cloth round his head, blue spots on it.
    cloth = step(-1, 1, Y - 62 - 0.0022 * X * X + 6 * np.sin(X * 0.045))
    m.z += 5 * cloth + cloth * 1.6 * np.sin(Y * 0.5 + X * 0.06)
    spots = step(0.5, -0.5, np.hypot(((X + 11 * (np.floor((Y - 60) / 19) % 2)) % 22) - 11, ((Y - 60) % 19) - 9.5) - 4.2) * cloth
    cheeks = step(18, 8, np.hypot(AX - 58, Y + 26))
    brows = np.maximum(stroke([(16, 38), (36, 53), (60, 44)], 4.2, X), stroke([(-14, 28), (-36, 37), (-60, 26)], 3.6, X))
    beard = step(0.9, 1.6, noise(4, 0.5)) * step(-78, -96, Y) * 0.6
    for name, color, blush in (("pale", (0.76, 0.62, 0.46), (0.62, 0.15, 0.10)), ("red", (0.50, 0.09, 0.05), (0.28, 0.02, 0.02))):
        p = blend(lacquer(m, color, 51, 0.45), blush, cheeks * 0.75)
        p = blend(p, (0.05, 0.035, 0.03), np.maximum.reduce([brows, rings, beard]))
        p = blend(blend(p, (0.80, 0.76, 0.66), whites), (0.74, 0.71, 0.62), cloth)
        finish(m, name, blend(p, (0.05, 0.10, 0.25), spots))
    finish(m, "wood", timber(m, 9), 0.85)
    return m


def maiden():
    m = Mask(width_at(OVAL) - AX, shell())
    m.z += 13 * bump(0, -20, 9, 26) + 9 * bump(0, -36, 12, 8) + 8 * bump(44, -30, 27, 26, x=AX) - 5 * bump(37, 10, 22, 10, x=AX) + 8 * bump(0, -100, 24, 13)
    eye = almond(37, 8, 20, 4.0, 2.2, tilt=0.06, bend=-1.0)
    m.holes = step(0.5, -0.5, np.hypot(AX - 36, Y - 8) - 3.4)
    m.z -= 3 * step(-2, 2, eye)
    liner = step(-1.6, -0.8, eye) * (Y > 6)
    mouth = almond(0, -66, 23, 3.4, 4.4, bend=-3, x=X)
    lips = np.maximum(step(-0.4, 0.6, almond(0, -62.5, 24, 6.0, 3.0, bend=-2, x=X)), step(-0.4, 0.6, almond(0, -71, 18, 3.0, 6.4, bend=-3, x=X)))
    m.z += 7 * gaussian_filter(lips, 3) - 5 * step(-1, 1.5, mouth)
    smudge = bump(33, 62, 17, 7.5, 0.12, AX) ** 1.4
    hair = np.maximum(step(-1, 1, Y - 98), step(15, 12, width_at(OVAL) - AX) * step(-30, 10, Y))
    strands = np.maximum.reduce([stroke([(2, 119), (44, 101), (71 - 5 * k, 52), (80 - 5 * k, -8 + 8 * k)], 1.0, AX, 0.4, 0.5) for k in range(3)])
    hair = np.maximum(hair * step(1.0, 2.4, AX), strands)
    m.fine += hair * 0.5 * np.sin(AX * 3.0)
    m.rough[:] = 0.28
    p = blend(lacquer(m, (0.84, 0.79, 0.70), 61, 0.3), (0.10, 0.085, 0.08), smudge * 0.85)
    p = blend(blend(p, (0.025, 0.02, 0.022), np.maximum(hair, liner)), (0.55, 0.05, 0.035), lips)
    p = blend(p, (0.02, 0.012, 0.014), step(-0.3, 0.6, mouth))
    p = blend(p, (0.70, 0.66, 0.58), step(-0.3, 0.6, eye) * 0.9)
    finish(m, "white", p, 0.55)
    # The one on the wall that's been crying.
    tear = np.maximum(stroke([(37, 3), (39, -20), (36, -48), (39, -80)], 1.7, X, 0.6, 0.45), step(0.8, -0.8, np.hypot(X - 39, (Y + 82) * 0.8) - 3.0))
    finish(m, "crying", blend(p, (0.03, 0.025, 0.03), tear * 0.92), 0.55)
    finish(m, "wood", timber(m, 10), 0.75)
    return m


def tengu():
    m = Mask(width_at(OVAL) - AX, shell())
    m.z += 18 * ridge([(8, 26), (30, 44), (64, 50)], 11, x=AX) + 20 * bump(0, -14, 22, 24) + 13 * bump(54, -20, 23, 18, x=AX) - 9 * bump(37, 14, 22, 12, x=AX) + 9 * bump(0, -100, 24, 12)
    m.z += 6 * ridge([(24, -20), (46, -42), (50, -70)], 5, x=AX) - 3 * ridge([(20, -24), (42, -46), (45, -72)], 2, x=AX)
    eye = almond(37, 14, 19, 7.5, 6.5, tilt=0.3)
    ball = step(-0.4, 0.6, eye)
    m.z += 5 * ball
    m.holes = step(0.5, -0.5, np.hypot(AX - 35, Y - 13) - 4.4)
    m.z -= 6 * m.holes
    mouth = almond(0, -72, 34, 1.5, 6.0, bend=-5, x=X)
    opened = step(-0.4, 0.8, mouth)
    m.z += 6 * np.exp(-((mouth + 3.5) / 3.5) ** 2) - 9 * step(-1, 2, mouth)
    path = [(0, -12 + 9 * t * t, 186 + 118 * t) for t in np.linspace(0, 1, 9)]
    m.parts.append(("shell", *tube(path, [18, 15.5, 14.2, 13.6, 13.4, 13.6, 13.4, 10.5, 1.0], 18)))
    gild(m, ball * (1 - m.holes))
    m.rough[:] = np.where(ball > 0.5, m.rough, 0.27)
    for s in (-1.0, 1.0):
        m.parts.append(("hair", *tuft((s * 44, 52, 170), (s * 0.7, 0.45, 0.7), 34, 40, 0.35, 15 + int(s), 0.2, 2.1)))
    m.parts.append(("hair", *tuft((0, -100, 163), (0.0, -0.7, 0.8), 58, 34, 0.22, 19, 0.5, 2.0)))
    p = lacquer(m, (0.50, 0.04, 0.028), 71, 0.5)
    p = blend(blend(p, (0.03, 0.01, 0.012), np.maximum(opened, step(-2.4, -1.6, eye) * (1 - ball))), GOLD, ball)
    finish(m, "red", p, 0.8)
    finish(m, "wood", timber(m, 12), 0.85)
    return m


MASKS = {"blank": blank, "fox": fox, "demon": demon, "old_man": old_man, "fool": fool, "maiden": maiden, "tengu": tengu}


# --- Turning it into a model ----------------------------------------------------------

def sampler(field):
    return RegularGridInterpolator((np.linspace(Y0, Y1, H), np.linspace(X0, X1, W)), field[::-1], bounds_error=False, fill_value=None)


def outline(m, count):
    """Points round the edge, evenly spaced, from straight up going round."""
    inside = sampler(m.inside)
    centre = np.array([0.0, -5.0])
    angles = np.linspace(0, 2 * np.pi, 1441)[:-1]
    reach = np.linspace(20, 200, 721)
    pts = []
    for a in angles:
        d = np.array([np.sin(a), np.cos(a)])
        line = centre + reach[:, None] * d
        ok = (np.abs(line[:, 0]) < 127) & (line[:, 1] < 171) & (line[:, 1] > -147)
        s = np.where(ok, inside(np.c_[np.clip(line[:, 1], Y0, Y1), np.clip(line[:, 0], X0, X1)]), -1.0)
        pts.append(centre + d * reach[np.nonzero(s > 0.0)[0][-1]])
    pts = np.array(pts + pts[:1])
    run = np.r_[0.0, np.cumsum(np.hypot(*np.diff(pts, axis=0).T))]
    at = np.linspace(0, run[-1], count + 1)[:-1]
    return np.c_[np.interp(at, run, pts[:, 0]), np.interp(at, run, pts[:, 1])], centre


def model(m, around=96, rings=22):
    smooth = gaussian_filter(m.z, 4.0)
    gy, gx = np.gradient(smooth, 0.5)
    gy = -gy
    zs, dx, dy = sampler(smooth), sampler(gx), sampler(gy)
    edge, centre = outline(m, around)
    ts = np.linspace(0, 1, rings + 1)[1:]
    xy = np.concatenate([[centre]] + [centre + (edge - centre) * t for t in ts])
    q = np.c_[xy[:, 1], xy[:, 0]]
    front = np.c_[xy, zs(q)]
    n = np.c_[-dx(q), -dy(q), np.ones(len(q))]
    n /= np.linalg.norm(n, axis=1)[:, None]
    t = np.c_[np.ones(len(q)), np.zeros(len(q)), dx(q)]
    t -= n * (t * n).sum(1)[:, None]
    t /= np.linalg.norm(t, axis=1)[:, None]
    uv = np.c_[(xy[:, 0] - X0) / (X1 - X0), (Y1 - xy[:, 1]) / (Y1 - Y0)]
    tri = []
    for k in range(around):
        b = (k + 1) % around
        tri.append((0, 1 + b, 1 + k))
        for r in range(rings - 1):
            i, j = 1 + r * around, 1 + (r + 1) * around
            tri += [(i + k, i + b, j + b), (i + k, j + b, j + k)]
    surfaces = {"face": [(front, n, np.array(tri), uv, np.c_[t, np.ones(len(t))])]}
    # The edge turned back, and the inside, which is only ever black.
    last = front[-around:]
    out = edge - centre
    out = np.c_[out / np.linalg.norm(out, axis=1)[:, None], np.zeros(around)]
    back = last - np.array([0, 0, RIM]) - out * 1.5
    ring_n = np.concatenate([out, out])
    rim = [x for k in range(around) for b in [(k + 1) % around] for x in ((k, b, around + b), (k, around + b, around + k))]
    surfaces["edge"] = [(np.concatenate([last, back]), ring_n, np.array(rim), None, None)]
    keep = [0] + [1 + r * around + k for r in (6, 12, 17, rings - 1) for k in range(0, around, 2)]
    # (Well clear of the front, which dips further than this can follow.)
    deep = sampler(gaussian_filter(minimum_filter(smooth, 60), 8))
    inner = np.c_[xy[keep], deep(q[keep]) - 6.0]
    half = around // 2
    inner[-half:] = back[::2]
    tri = []
    for k in range(half):
        b = (k + 1) % half
        tri.append((0, 1 + k, 1 + b))
        for r in range(3):
            i, j = 1 + r * half, 1 + (r + 1) * half
            tri += [(i + k, j + b, i + b), (i + k, j + k, j + b)]
    surfaces["edge"].append((inner, -n[keep], np.array(tri), None, None))
    for part in m.parts:
        surfaces.setdefault(part[0], []).append((part[1], part[2], part[3], None, None))
    return surfaces, smooth


def facing(v, n, tri):
    """Winds every triangle the way its normals point."""
    a, b, c = v[tri[:, 0]], v[tri[:, 1]], v[tri[:, 2]]
    flip = (np.cross(b - a, c - a) * n[tri].mean(1)).sum(1) < 0
    tri = tri.copy()
    tri[flip] = tri[flip][:, ::-1]
    return tri


def write_glb(path, name, surfaces):
    blob, views, accessors, prims, materials = b"", [], [], [], []

    def add(data, kind, target, bounds=False):
        nonlocal blob
        blob += b"\0" * (-len(blob) % 4)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": data.nbytes, "target": target})
        blob += data.tobytes()
        a = {"bufferView": len(views) - 1, "componentType": 5125 if data.dtype == np.uint32 else 5126, "count": len(data), "type": kind}
        if kind == "SCALAR":
            a["count"] = data.size
        if bounds:
            a["min"], a["max"] = data.min(0).tolist(), data.max(0).tolist()
        accessors.append(a)
        return len(accessors) - 1

    for material, pieces in surfaces.items():
        v, n, tris, uv, tan, base = [], [], [], [], [], 0
        for piece in pieces:
            tris.append(facing(piece[0], piece[1], piece[2]) + base)
            v.append(piece[0]); n.append(piece[1]); base += len(piece[0])
            if piece[3] is not None:
                uv.append(piece[3]); tan.append(piece[4])
        v = np.concatenate(v) / 1000.0 + np.array([0.0, HEIGHT, 0.0])
        attributes = {"POSITION": add(v.astype(np.float32), "VEC3", 34962, True), "NORMAL": add(np.concatenate(n).astype(np.float32), "VEC3", 34962)}
        if uv:
            attributes["TEXCOORD_0"] = add(np.concatenate(uv).astype(np.float32), "VEC2", 34962)
            attributes["TANGENT"] = add(np.concatenate(tan).astype(np.float32), "VEC4", 34962)
        materials.append({"name": material})
        prims.append({"attributes": attributes, "indices": add(np.concatenate(tris).astype(np.uint32).ravel(), "SCALAR", 34963), "material": len(materials) - 1})
    doc = {"asset": {"version": "2.0", "generator": "tools/masks/sculpt.py"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": name}],
           "meshes": [{"name": name, "primitives": prims}], "materials": materials, "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    blob += b"\0" * (-len(blob) % 4)
    path.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(blob)) + struct.pack("<II", len(text), 0x4E4F534A) + text + struct.pack("<II", len(blob), 0x004E4942) + blob)
    return sum(a["count"] // 3 for a in accessors if a["type"] == "SCALAR")


def normals(m, smooth):
    """The full carving's normals, as seen from the smoothed shell's."""
    def frame(z):
        gy, gx = np.gradient(z, 0.5)
        n = np.dstack([-gx, gy, np.ones(z.shape)])
        return n / np.linalg.norm(n, axis=2, keepdims=True), gx
    chisel = noise(91, 2.2) * 0.05
    fine, _ = frame(gaussian_filter(m.z + m.fine + chisel, 0.8))
    n, gx = frame(smooth)
    t = np.dstack([np.ones(X.shape), np.zeros(X.shape), gx])
    t -= n * (t * n).sum(2, keepdims=True)
    t /= np.linalg.norm(t, axis=2, keepdims=True)
    b = np.cross(n, t)
    out = np.dstack([(fine * t).sum(2), (fine * b).sum(2), np.maximum((fine * n).sum(2), 0.15)])
    return out / np.linalg.norm(out, axis=2, keepdims=True)


def save(name, data, quality=88):
    Image.fromarray((np.clip(data, 0, 1) * 255 + 0.5).astype(np.uint8)).save(OUT / f"{name}.jpg", quality=quality, subsampling=0)


def aged(paint, ao, seed):
    """Years over candles in hive air: yellowed varnish, soot in the hollows
    and down from the brow, runs, thumbprints and craze lines."""
    out = paint * np.array([0.7, 0.57, 0.38])
    grime = np.clip((1.0 - ao) * 1.5, 0, 1) * 0.75
    grime = np.maximum(grime, np.clip(noise(seed, 14) * 0.45 - 0.05, 0, 0.6))
    runs = gaussian_filter(noise(seed + 1, 1.6), (26, 0))
    runs = np.clip(runs / runs.std() - 1.1, 0, 1) * np.clip(noise(seed + 2, 20) + 0.5, 0, 1)
    grime = np.maximum(grime, runs * 0.6)
    down = np.linspace(0, 1, paint.shape[0])[:, None]
    grime = np.clip(grime + 0.35 * np.clip(0.3 - down, 0, 1) / 0.3 + 0.3 * np.clip(down - 0.75, 0, 1) / 0.25, 0, 0.85)
    craze = np.minimum(np.abs(noise(seed + 3, 5)), np.abs(noise(seed + 4, 6)))
    craze = np.clip(1 - craze / 0.045, 0, 1) * np.clip(noise(seed + 5, 18), 0, 1) * 0.6
    soot = np.array([0.018, 0.013, 0.009])
    out = out * (1 - grime[..., None]) + soot * grime[..., None]
    return out * (1 - craze[..., None])


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name in sys.argv[1:] or MASKS:
        m = MASKS[name]()
        surfaces, smooth = model(m)
        count = write_glb(OUT / f"{name}.glb", name, surfaces)
        save(f"{name}_normal", normals(m, smooth) * 0.5 + 0.5, 92)
        height = gaussian_filter(m.z, 1.0)
        ao = 1.0 - np.clip((gaussian_filter(height, 12) - height) / 9.0, 0.0, 0.75)
        rough = np.clip(m.rough + 0.16 + 0.12 * noise(5, 5) + 0.35 * m.holes, 0.08, 1.0)
        save(f"{name}_orm", np.dstack([ao, rough, m.metal * (1 - m.holes)])[::2, ::2])
        for finish_name, paint in m.finishes.items():
            paint = aged(paint, ao, 300 + len(finish_name))
            # Colours above are linear; pictures aren't.
            save(f"{name}_{finish_name}", np.where(paint < 0.0031308, paint * 12.92, 1.055 * np.maximum(paint, 1e-6) ** (1 / 2.4) - 0.055))
        print(f"{name}: {count} triangles, {', '.join(m.finishes)}")


if __name__ == "__main__":
    main()
