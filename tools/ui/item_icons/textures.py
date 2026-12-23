"""Paints the decal textures the item models use: the bean can's torn label,
the water bottle's tape label, the first aid kit's stencil, the straw
weave, and the cloth height maps (knit, plain weave, twill) for the clothes. Seeded, so a re-run gives the same pictures. Called by render.py.
"""

from __future__ import annotations

import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
FONT = os.path.join(ROOT, "assets", "fonts", "Orbitron-Variable.ttf")


def font(size: int, weight: int = 800) -> ImageFont.FreeTypeFont:
    f = ImageFont.truetype(FONT, size)
    try:
        f.set_variation_by_axes([weight])
    except Exception:
        pass
    return f


def text_block(text: str, size: int, color, squash: float = 1.0, weight: int = 800) -> Image.Image:
    """Text on a transparent image, squashed horizontally for a condensed look."""
    f = font(size, weight)
    box = f.getbbox(text)
    w, h = box[2] - box[0] + 8, box[3] - box[1] + 8
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(img).text((4 - box[0], 4 - box[1]), text, font=f, fill=color)
    if squash != 1.0:
        img = img.resize((max(1, int(w * squash)), h), Image.LANCZOS)
    return img


def noise(w: int, h: int, scale: int, seed: int) -> np.ndarray:
    """Smooth value noise in 0..1, tileable horizontally."""
    rng = np.random.default_rng(seed)
    small = rng.random((max(2, h // scale), max(2, w // scale))).astype(np.float32)
    img = Image.fromarray((small * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
    return np.asarray(img, dtype=np.float32) / 255.0


def fbm(w: int, h: int, seed: int) -> np.ndarray:
    out = np.zeros((h, w), np.float32)
    amp, total = 1.0, 0.0
    for i, scale in enumerate((128, 48, 16, 6)):
        out += noise(w, h, scale, seed + i) * amp
        total += amp
        amp *= 0.55
    return out / total


def stain(img: Image.Image, seed: int, count: int, color, max_r: int) -> None:
    """Soft blotches with darker rims, like dried water marks."""
    rng = random.Random(seed)
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for _ in range(count):
        x, y = rng.uniform(0, img.width), rng.uniform(0, img.height)
        r = rng.uniform(max_r * 0.3, max_r)
        a = rng.randint(30, 70)
        d.ellipse((x - r, y - r * 0.8, x + r, y + r * 0.8), outline=color + (a + 40,), width=3, fill=color + (a,))
    layer = layer.filter(ImageFilter.GaussianBlur(4))
    img.alpha_composite(layer)


def can_label(path: str) -> None:
    """2048x640 wrap-around label, torn open on one side. Alpha holds the tear."""
    w, h = 2048, 640
    img = Image.new("RGBA", (w, h), (196, 120, 46, 255))
    d = ImageDraw.Draw(img)
    # Cream band top and bottom, a red-brown stripe under each.
    d.rectangle((0, 0, w, 70), fill=(226, 206, 160, 255))
    d.rectangle((0, h - 70, w, h), fill=(226, 206, 160, 255))
    d.rectangle((0, 70, w, 86), fill=(122, 40, 26, 255))
    d.rectangle((0, h - 86, w, h - 70), fill=(122, 40, 26, 255))
    # Two faces of the label, each with the big name and a bowl of beans.
    for cx in (520, 1540):
        d.ellipse((cx - 190, 300, cx + 190, 540), fill=(236, 226, 196, 255), outline=(90, 34, 20, 255), width=8)
        rng = random.Random(cx)
        for _ in range(70):
            bx = cx + rng.uniform(-140, 140)
            by = 380 + rng.uniform(-30, 70)
            if ((bx - cx) / 160) ** 2 + ((by - 420) / 90) ** 2 > 1:
                continue
            d.ellipse((bx - 16, by - 10, bx + 16, by + 10), fill=(176, 66, 30, 255), outline=(110, 34, 16, 255), width=2)
            d.ellipse((bx - 8, by - 6, bx - 1, by - 2), fill=(230, 140, 90, 255))
        name = text_block("BEANS", 150, (250, 236, 200, 255), 0.8, 900)
        shadow = text_block("BEANS", 150, (90, 30, 18, 255), 0.8, 900)
        img.alpha_composite(shadow, (cx - name.width // 2 + 6, 104 + 6))
        img.alpha_composite(name, (cx - name.width // 2, 104))
        line = text_block("HAB RATION - GRADE C", 30, (90, 34, 20, 255), 0.9, 700)
        img.alpha_composite(line, (cx - line.width // 2, 20))
        line = text_block("IN RECLAIMED SAUCE", 26, (250, 236, 200, 255), 0.9, 600)
        img.alpha_composite(line, (cx - line.width // 2, 262))
        line = text_block("DEPOT 7 / ZONE I-22", 26, (90, 34, 20, 255), 0.9, 700)
        img.alpha_composite(line, (cx - line.width // 2, h - 56))
    # Barcode and a ration stamp on the seam side.
    rng = random.Random(3)
    x = 1960
    while x < 2040:
        bw = rng.choice((3, 3, 6, 9))
        d.rectangle((x, 300, x + bw, 420), fill=(30, 20, 16, 255))
        x += bw + rng.choice((3, 6))
    stamp = Image.new("RGBA", (200, 200), (0, 0, 0, 0))
    sd = ImageDraw.Draw(stamp)
    sd.ellipse((10, 10, 190, 190), outline=(40, 50, 120, 200), width=8)
    sd.ellipse((30, 30, 170, 170), outline=(40, 50, 120, 160), width=3)
    t = text_block("ISSUED", 34, (40, 50, 120, 210), 0.9, 900)
    stamp.alpha_composite(t, (100 - t.width // 2, 80))
    stamp = stamp.rotate(-18, resample=Image.BICUBIC)
    img.alpha_composite(stamp, (1180, 380))

    # Age: fade, grime and water stains.
    arr = np.asarray(img).astype(np.float32)
    grime = fbm(w, h, 11)
    fade = 0.72 + 0.28 * grime[..., None]
    arr[..., :3] = arr[..., :3] * fade + (1 - fade) * np.array([150, 120, 80])
    # Darker towards the top and bottom edges where hands and shelves rub.
    y = np.linspace(0, 1, h)[:, None, None]
    edge = np.clip(1 - np.minimum(y, 1 - y) * 9, 0, 1) * 0.35
    arr[..., :3] *= 1 - edge
    img = Image.fromarray(arr.clip(0, 255).astype(np.uint8))
    stain(img, 5, 14, (90, 56, 26), 120)

    # The tear: a ragged bite out of the label, wider at the top.
    alpha = np.full((h, w), 255, np.uint8)
    rng = np.random.default_rng(9)
    jag = np.cumsum(rng.normal(0, 7, h))
    jag -= np.linspace(jag[0], jag[-1], h)
    for row in range(h):
        t = row / h
        left = 860 + 120 * (1 - t) ** 1.5 + jag[row] - 160 * (1 - t)
        right = 1100 + jag[::-1][row] * 0.8 + 60 * t
        if t > 0.82:  # Label still whole along the bottom.
            continue
        alpha[row, int(left):int(right)] = 0
    # Paper fibres: a lighter rim along the torn edge.
    a_img = Image.fromarray(alpha)
    edge = np.asarray(a_img.filter(ImageFilter.MaxFilter(9)), np.float32) - np.asarray(a_img.filter(ImageFilter.MinFilter(9)), np.float32)
    arr = np.asarray(img).astype(np.float32)
    rim = (edge / 255.0)[..., None] * (alpha[..., None] > 0)
    arr[..., :3] = arr[..., :3] * (1 - rim * 0.8) + rim * 0.8 * np.array([236, 222, 190])
    arr[..., 3] = alpha
    Image.fromarray(arr.clip(0, 255).astype(np.uint8)).save(path)


def bottle_label(path: str) -> None:
    """A strip of grey tape with H2O and a boiled tally in marker."""
    w, h = 1024, 256
    g = fbm(w, h, 21)
    base = np.stack([g * 40 + 150, g * 40 + 148, g * 36 + 140, np.full_like(g, 255)], -1)
    # Woven tape threads.
    base[..., :3] += (np.sin(np.arange(w) * 1.7)[None, :, None] * 6)
    img = Image.fromarray(base.clip(0, 255).astype(np.uint8))
    for x0 in (330,):
        t = text_block("H2O", 110, (24, 26, 34, 235), 0.85, 900)
        t = t.rotate(-4, resample=Image.BICUBIC, expand=True)
        img.alpha_composite(t, (x0, 50))
        t = text_block("BOILED", 34, (150, 30, 24, 230), 0.9, 800)
        img.alpha_composite(t, (x0 + 270, 62))
        d = ImageDraw.Draw(img)
        for i in range(4):
            d.line((x0 + 276 + i * 18, 116, x0 + 280 + i * 18, 174), fill=(24, 26, 34, 220), width=6)
        d.line((x0 + 266, 164, x0 + 358, 124), fill=(24, 26, 34, 220), width=6)
    stain(img, 7, 8, (70, 66, 54), 60)
    # Ragged ends.
    arr = np.asarray(img).copy()
    rng = np.random.default_rng(2)
    for row in range(h):
        arr[row, : int(6 + rng.integers(0, 14))] [..., 3] = 0
        arr[row, w - int(6 + rng.integers(0, 14)) :][..., 3] = 0
    Image.fromarray(arr).save(path)


def medkit_stencil(path: str) -> None:
    """Faded white cross and lettering, sprayed through a stencil."""
    w, h = 1024, 1024
    img = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(img)
    c, arm, half = 512, 300, 110
    d.rectangle((c - half, c - arm, c + half, c + arm), fill=255)
    d.rectangle((c - arm, c - half, c + arm, c + half), fill=255)
    # Stencil bridges.
    d.rectangle((c - half, c - 10, c + half, c + 10), fill=0)
    d.rectangle((c - 10, c - half - 4, c + 10, c - half + 14), fill=0)
    img = img.filter(ImageFilter.GaussianBlur(3))
    arr = np.asarray(img, np.float32) / 255.0
    # Overspray halo and patchy wear.
    halo = np.asarray(img.filter(ImageFilter.GaussianBlur(18)), np.float32) / 255.0
    wear = fbm(w, h, 31)
    arr = np.maximum(arr * np.clip((wear - 0.22) * 4.0, 0, 1), halo * 0.18)
    Image.fromarray((arr * 255).astype(np.uint8)).save(path)


def straw_weave(path: str, height_path: str) -> None:
    """Tileable plaited straw: colour and a height map for bump."""
    w = h = 1024
    strands = 16
    cell = w // strands
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    u = (xx % cell) / cell
    v = (yy % cell) / cell
    cx = (xx // cell).astype(int)
    cy = (yy // cell).astype(int)
    over = (cx + cy) % 2 == 0
    # Each crossing is a strand running along x or y, bulging in the middle.
    along = np.where(over, v, u)
    across = np.where(over, u, v)
    bulge = np.sin(along * math.pi) ** 0.6 * (0.75 + 0.25 * np.sin(across * math.pi))
    fibres = noise(w, h, 3, 41)
    fibres_x = np.asarray(Image.fromarray((fibres * 255).astype(np.uint8)).resize((w // 16, h)).resize((w, h)), np.float32) / 255
    fibres_y = np.asarray(Image.fromarray((fibres * 255).astype(np.uint8)).resize((w, h // 16)).resize((w, h)), np.float32) / 255
    fib = np.where(over, fibres_x, fibres_y)
    height = bulge * (0.85 + 0.15 * fib)
    # Per-strand tint: some straws paler, some sun-browned.
    rng = np.random.default_rng(4)
    tint_x = rng.uniform(0.82, 1.12, strands)
    tint_y = rng.uniform(0.82, 1.12, strands)
    tint = np.where(over, tint_y[cy % strands], tint_x[cx % strands])
    grime = fbm(w, h, 51)
    shade = (0.45 + 0.55 * height) * tint * (0.82 + 0.3 * grime)
    base = np.array([214, 178, 108], np.float32)
    col = base[None, None, :] * shade[..., None]
    col += (fib[..., None] - 0.5) * 28
    Image.fromarray(col.clip(0, 255).astype(np.uint8)).save(path)
    Image.fromarray((height * 255).clip(0, 255).astype(np.uint8)).save(height_path)


def knit(height_path: str) -> None:
    """Tileable stocking stitch: columns of little V-shaped loops."""
    w = h = 1024
    cols, rows = 16, 22
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    u = (xx * cols / w) % 1.0
    v = (yy * rows / h) % 1.0
    height = np.zeros((h, w), np.float32)
    for side in (-1.0, 1.0):
        # Each leg of the V: an ellipse leaning in towards the middle.
        cx = 0.5 + side * 0.23
        dx, dy = u - cx, v - 0.5
        a = -math.radians(30.0) * side
        rx = dx * math.cos(a) - dy * math.sin(a)
        ry = dx * math.sin(a) + dy * math.cos(a)
        d = (rx / 0.25) ** 2 + (ry / 0.56) ** 2
        height = np.maximum(height, np.clip(1.0 - d, 0.0, 1.0) ** 0.5)
    fibres = noise(w, h, 2, 61)
    height = height * (0.82 + 0.18 * fibres)
    Image.fromarray((height * 255).clip(0, 255).astype(np.uint8)).save(height_path)


def weave(height_path: str, twill: bool = False) -> None:
    """Tileable cloth: plain over-under weave, or a diagonal twill (denim)."""
    w = h = 1024
    threads = 64
    cell = w // threads
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    u = (xx % cell) / cell
    v = (yy % cell) / cell
    cx = (xx // cell).astype(int)
    cy = (yy // cell).astype(int)
    over = ((cx + cy) % 4 < 2) if twill else ((cx + cy) % 2 == 0)
    along = np.where(over, v, u)
    across = np.where(over, u, v)
    bulge = np.sin(along * math.pi) ** 0.5 * np.sin(across * math.pi) ** 0.35
    slub = noise(w, h, 24, 71 if twill else 73)
    height = bulge * (0.75 + 0.25 * slub) * np.where(over, 1.0, 0.72)
    Image.fromarray((height * 255).clip(0, 255).astype(np.uint8)).save(height_path)


def make_all(out_dir: str) -> dict:
    os.makedirs(out_dir, exist_ok=True)
    paths = {
        "can_label": os.path.join(out_dir, "can_label.png"),
        "bottle_label": os.path.join(out_dir, "bottle_label.png"),
        "medkit_stencil": os.path.join(out_dir, "medkit_stencil.png"),
        "straw": os.path.join(out_dir, "straw.png"),
        "straw_height": os.path.join(out_dir, "straw_height.png"),
        "knit": os.path.join(out_dir, "knit.png"),
        "weave": os.path.join(out_dir, "weave.png"),
        "twill": os.path.join(out_dir, "twill.png"),
    }
    can_label(paths["can_label"])
    bottle_label(paths["bottle_label"])
    medkit_stencil(paths["medkit_stencil"])
    straw_weave(paths["straw"], paths["straw_height"])
    knit(paths["knit"])
    weave(paths["weave"])
    weave(paths["twill"], twill=True)
    return paths


if __name__ == "__main__":
    print(make_all("/tmp/item-tex"))
