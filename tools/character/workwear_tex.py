"""Paints the clothes Dagbore's outlet sells onto the survivor's own (see
GearVisuals.FABRICS): from where on the body each texel is, so the yoke, the
tape and the lettering land where they should.

    python3 tools/character/workwear_tex.py     (needs numpy, scipy, Pillow)

Writes assets/characters/workwear/<item>.jpg and <item>_normal.jpg.
"""
import json
import os
import struct

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import distance_transform_edt, gaussian_filter

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
MODEL = os.path.join(ROOT, "assets", "characters", "player.glb")
FONT = os.path.join(ROOT, "assets", "fonts", "Orbitron-Variable.ttf")
OUT = os.path.join(ROOT, "assets", "characters", "workwear")
SIZE = 1024
ORANGE, CHARCOAL, CANVAS = (0.80, 0.34, 0.07), (0.20, 0.195, 0.205), (0.33, 0.30, 0.255)
BLACK, BRONZE, SILVER = (0.105, 0.10, 0.105), (0.60, 0.40, 0.19), (0.80, 0.81, 0.78)
rng = np.random.default_rng(14)


def load(material):
    """Points, UVs and triangles of the model's mesh with this material."""
    raw = open(MODEL, "rb").read()
    n = struct.unpack("<I", raw[12:16])[0]
    doc, blob = json.loads(raw[20:20 + n]), raw[28 + n:]
    kinds = {5123: np.uint16, 5125: np.uint32, 5126: np.float32}

    def read(index, width):
        acc = doc["accessors"][index]
        view = doc["bufferViews"][acc["bufferView"]]
        at = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
        return np.frombuffer(blob, kinds[acc["componentType"]], acc["count"] * width, at).reshape(-1, width)
    for mesh in doc["meshes"]:
        for part in mesh["primitives"]:
            if doc["materials"][part["material"]]["name"].endswith(material):
                return read(part["attributes"]["POSITION"], 3), read(part["attributes"]["TEXCOORD_0"], 2), read(part["indices"], 1).reshape(-1, 3)
    raise SystemExit("no " + material)


def where(material):
    """The place on the body of every texel (Godot's axes: +Y up, +Z front)."""
    points, uvs, faces = load(material)
    pos = np.full((SIZE, SIZE, 3), np.nan, np.float32)
    for face in faces:
        t, p = uvs[face] * SIZE - 0.5, points[face]
        lo, hi = np.floor(t.min(0)).astype(int), np.ceil(t.max(0)).astype(int) + 1
        gx, gy = np.meshgrid(np.arange(lo[0], hi[0]), np.arange(lo[1], hi[1]))
        a, b, c = t
        area = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(area) < 1e-9:
            continue
        w1 = ((gx - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (gy - a[1])) / area
        w2 = ((b[0] - a[0]) * (gy - a[1]) - (gx - a[0]) * (b[1] - a[1])) / area
        inside = (w1 >= -0.01) & (w2 >= -0.01) & (w1 + w2 <= 1.01)
        pos[gy[inside] % SIZE, gx[inside] % SIZE] = p[0] + w1[inside][:, None] * (p[1] - p[0]) + w2[inside][:, None] * (p[2] - p[0])
    # Cloth runs on past its seams, so mipmaps don't bleed.
    near = distance_transform_edt(np.isnan(pos[..., 0]), return_distances=False, return_indices=True)
    return pos[near[0], near[1]]


def noise(*scales):
    out = np.zeros((SIZE, SIZE), np.float32)
    for cells, weight in scales:
        out += np.asarray(Image.fromarray(rng.random((cells, cells)).astype(np.float32)).resize((SIZE, SIZE), Image.BICUBIC)) * weight
    return out


def band(v, lo, hi, soft=0.002):
    """1 between lo and hi."""
    return np.clip((v - lo) / soft + 0.5, 0, 1) * np.clip((hi - v) / soft + 0.5, 0, 1)


class Cloth:
    def __init__(self, material, base):
        pos = where(material)
        self.x, self.y, self.z = pos[..., 0], pos[..., 1], pos[..., 2]
        self.ax = np.abs(self.x)
        self.rgb = np.ones((SIZE, SIZE, 3), np.float32) * np.array(base, np.float32)
        self.height = np.zeros((SIZE, SIZE), np.float32)

    def lay(self, mask, colour, raised=0.0):
        self.rgb = self.rgb * (1 - mask[..., None]) + np.array(colour, np.float32) * mask[..., None]
        self.height += mask * raised

    def stitch(self, distance):
        """A sewn edge where `distance` (m) crosses 0: a dark seam."""
        self.rgb *= (1 - 0.45 * band(np.abs(distance), -1, 0.0022))[..., None]

    def tape(self, mask):
        self.lay(mask, SILVER, 1.0)
        fleck = ((np.indices((SIZE, SIZE)).sum(0) % 6) < 1) * mask
        self.rgb *= (1 - 0.12 * fleck)[..., None]

    def words(self, text, middle, width, height, front):
        """Lettering across the chest or the back, read from outside."""
        font = ImageFont.truetype(FONT, 200)
        font.set_variation_by_axes([900])
        box = font.getbbox(text)
        art = Image.new("L", (box[2] - box[0], box[3] - box[1]), 0)
        ImageDraw.Draw(art).text((-box[0], -box[1]), text, font=font, fill=255)
        art = np.asarray(art, np.float32) / 255
        # Facing you, their left (+X) is on your right.
        u = (self.x if front else -self.x) / width + 0.5
        v = (middle - self.y) / height + 0.5
        on = (u > 0) & (u < 1) & (v > 0) & (v < 1) & ((self.z > 0.06) if front else (self.z < 0.06)) & (self.ax < 0.2)
        mask = np.zeros((SIZE, SIZE), np.float32)
        mask[on] = art[(v[on] * (art.shape[0] - 1)).astype(int), (u[on] * (art.shape[1] - 1)).astype(int)]
        self.lay(mask * 0.92, (0.07, 0.06, 0.055))

    def save(self, item, grime=0.4, weave=0.05):
        yy, xx = np.indices((SIZE, SIZE))
        thread = np.sin((xx + yy) * np.pi / 2.0)
        n = noise((8, 0.5), (30, 0.3), (130, 0.2))
        self.rgb *= (1 + weave * thread + 0.16 * (n - 0.5))[..., None]
        dirt = np.clip((noise((6, 0.5), (22, 0.3), (90, 0.2)) - 0.5) * 2.6, 0, 1) * grime
        self.rgb = self.rgb * (1 - dirt[..., None]) + np.array([0.10, 0.08, 0.06]) * dirt[..., None]
        os.makedirs(OUT, exist_ok=True)
        Image.fromarray((np.clip(self.rgb, 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, item + ".jpg"), quality=88)
        h = gaussian_filter(self.height * 2.0, 1.0) + thread * 0.12 + noise((40, 1.6), (110, 0.7))
        dx, dy = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / 2, (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / 2
        normal = np.dstack([-dx, dy, np.ones_like(dx)])
        normal /= np.linalg.norm(normal, axis=2, keepdims=True)
        Image.fromarray(((normal * 0.5 + 0.5) * 255).astype(np.uint8)).save(os.path.join(OUT, item + "_normal.jpg"), quality=90)
        print(item)


def jacket(item, base, yoke, trim, words):
    c = Cloth("toigo_fisherman_sweater", base)
    edge = np.minimum(c.y - 1.395, 0.285 - c.ax)
    c.lay(band(edge, 0.0, 9.0), yoke, 0.8)
    c.stitch(edge)
    c.tape(band(c.y, 1.135, 1.172) * (c.ax < 0.26))
    c.tape(band(c.ax, 0.415, 0.445))
    # Buttoned down the front.
    front = c.z > 0.08
    c.rgb *= (1 - 0.5 * band(np.abs(c.x - 0.012), -1, 0.0022) * front)[..., None]
    for k in range(5):
        r = np.hypot(c.x + 0.004, c.y - (1.07 + k * 0.095))
        c.lay(band(r, -1, 0.0085) * front, trim, 1.0)
        c.rgb *= (1 - 0.5 * band(np.abs(r - 0.0088), -1, 0.0012) * front)[..., None]
    for side in (-1, 1):
        px, py = np.abs(c.x - side * 0.095) - 0.045, np.abs(c.y - 1.075) - 0.038
        c.stitch(np.where(front, np.maximum(px, py), 1.0))
    c.words(words, 1.445, 0.27, 0.042, False)
    c.save(item)


jacket("dagbore_jacket", CHARCOAL, ORANGE, (0.62, 0.5, 0.28), "DAGBORE")
jacket("foreman_coat", BLACK, BRONZE, (0.8, 0.62, 0.3), "FOREMAN")

t = Cloth("rehmanpolanski_viking_pants", CANVAS)
knee = np.where(t.z > 0.0, np.minimum(np.minimum(t.y - 0.50, 0.68 - t.y), 0.075 - np.abs(t.ax - 0.125)), -1.0)
t.lay(band(knee, 0.0, 9.0), ORANGE, 0.8)
t.stitch(knee)
t.tape(band(t.y, 0.405, 0.435))
t.tape(band(t.y, 0.450, 0.480))
t.lay(band(t.y, 1.035, 9.0), (0.12, 0.085, 0.06), 1.0)
t.save("dagbore_trousers", 0.55)

b = Cloth("rehmanpolanski_viking_boots", (0.30, 0.19, 0.11))
b.lay(band(b.y, -9, 0.022), (0.07, 0.065, 0.06))
cap = np.minimum(b.z - 0.150, b.y - 0.022)
b.lay(band(cap, 0.0, 9.0), (0.66, 0.65, 0.62), 1.0)
b.rgb *= (1 + 0.35 * band(cap, 0, 9) * np.clip((b.y - 0.05) / 0.04, -0.6, 0.6))[..., None]
b.stitch(cap)
for k in range(8):
    b.lay(band(b.y, 0.115 + k * 0.026, 0.121 + k * 0.026) * (b.z > 0.045) * band(np.abs(b.ax - 0.17), -1, 0.035), ORANGE, 1.0)
b.save("pit_boots", 0.45, 0.02)

g = Cloth("learning_mma_fighting_gloves", (0.72, 0.72, 0.70))
crease = np.abs(noise((26, 0.6), (70, 0.4)) - 0.5)
g.rgb *= (0.72 + np.clip(crease * 5, 0, 0.5))[..., None]
g.lay(band(g.y, 1.165, 9.0), ORANGE, 0.6)
g.save("foundry_gauntlets", 0.5, 0.0)
