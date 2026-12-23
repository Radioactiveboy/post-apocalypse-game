"""Paints the character menu's artwork into assets/ui/character_menu/.

    python3 tools/ui/paint_character_menu.py

Needs Pillow and numpy. Everything is procedural and seeded, so a re-run gives
the same pictures:

- backdrop.jpg      1920x1080 hive skyline in sodium smog, the Jade Palace a
                    green glow far off, behind the whole menu
- lineup.jpg        hab registry height chart behind the character preview
- paper.jpg         stained ruled notebook page for the journal
- schematic.jpg     dark blueprint sheet the map is drawn on
- relations.jpg     a wall of pinned, faceless ID cards for the relations tab
- skills.jpg        a conditioning-programme bulkhead under sodium light,
                    glowing on the left behind the level gauge
- frame.png         riveted gunmetal 9-slice panel, slices at 48 px
- icon_*.png        128 px white tab icons, tinted in Godot
- skill_*.png       128 px white skill glyphs for the skills tab
"""

from __future__ import annotations

import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "ui", "character_menu")
FONT = os.path.join(ROOT, "assets", "fonts", "Orbitron-Variable.ttf")


def font(size: int, weight: int = 700) -> ImageFont.FreeTypeFont:
    f = ImageFont.truetype(FONT, size)
    try:
        f.set_variation_by_axes([weight])
    except Exception:
        pass
    return f


def fbm(w: int, h: int, seed: int, octaves: int = 5, base: int = 4) -> np.ndarray:
    """Smooth value noise in 0..1, built from upscaled random grids."""
    rng = np.random.default_rng(seed)
    total = np.zeros((h, w), np.float32)
    amp, norm = 1.0, 0.0
    for o in range(octaves):
        gw, gh = base * 2 ** o + 1, max(2, int(base * 2 ** o * h / w) + 1)
        grid = (rng.random((gh, gw)) * 255).astype(np.uint8)
        layer = np.asarray(Image.fromarray(grid).resize((w, h), Image.BICUBIC), np.float32) / 255.0
        total += layer * amp
        norm += amp
        amp *= 0.5
    return total / norm


def to_img(a: np.ndarray) -> Image.Image:
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def vignette(w: int, h: int, strength: float, power: float = 2.2) -> np.ndarray:
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    d = np.sqrt(((x - w / 2) / (w / 2)) ** 2 + ((y - h / 2) / (h / 2)) ** 2) / math.sqrt(2)
    return 1.0 - strength * np.clip(d, 0, 1) ** power


def grain(w: int, h: int, seed: int, amount: float) -> np.ndarray:
    return (np.random.default_rng(seed).random((h, w, 1), np.float32) - 0.5) * amount


# --- Backdrop ----------------------------------------------------------------

def backdrop() -> None:
    W, H = 1920, 1080
    S = 2  # Shapes are drawn at twice the size and scaled down for clean edges.
    rnd = random.Random(14)
    y = np.linspace(0, 1, H, dtype=np.float32)[:, None]
    x = np.linspace(0, 1, W, dtype=np.float32)[None, :]

    # Sky: soot black overhead, sodium smog glowing low down.
    top = np.array([10, 8, 7], np.float32)
    mid = np.array([58, 36, 20], np.float32)
    low = np.array([150, 88, 40], np.float32)
    t = np.clip((y - 0.05) / 0.62, 0, 1)
    sky = np.where(t[..., None] < 0.6, top + (mid - top) * (t[..., None] / 0.6), mid + (low - mid) * ((t[..., None] - 0.6) / 0.4))
    sky = np.broadcast_to(sky, (H, W, 3)).copy()
    # Jade Palace glow, far off to the right of centre.
    px, py = 0.63, 0.6
    d = np.sqrt(((x - px) * 1.7) ** 2 + (y - py) ** 2)
    jade = np.exp(-(d / 0.2) ** 2)[..., None] * np.array([40, 120, 90], np.float32)
    sky += jade
    clouds = fbm(W, H, 3, 6, 3)
    sky *= (0.75 + 0.5 * clouds)[..., None]
    img = to_img(sky).convert("RGBA")

    def layer() -> tuple[Image.Image, ImageDraw.ImageDraw]:
        lay = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))
        return lay, ImageDraw.Draw(lay)

    def tower_row(seed: int, count: int, base_y: float, h_range: tuple[float, float], w_range: tuple[float, float],
                  color: tuple[int, int, int], window_alpha: int, window_density: float, neon: float) -> Image.Image:
        r = random.Random(seed)
        lay, dr = layer()
        xs = 0.0
        while xs < W:
            w = r.uniform(*w_range)
            h = r.uniform(*h_range)
            x0, x1 = xs, xs + w
            ytop = base_y - h
            # Stepped crown and antennae.
            dr.rectangle([x0 * S, ytop * S, x1 * S, H * S], fill=color + (255,))
            if r.random() < 0.6:
                inset = w * r.uniform(0.15, 0.3)
                step = r.uniform(12, 40)
                dr.rectangle([(x0 + inset) * S, (ytop - step) * S, (x1 - inset) * S, ytop * S], fill=color + (255,))
                ytop -= step
            for _ in range(r.randint(0, 3)):
                ax = r.uniform(x0 + 4, x1 - 4)
                ah = r.uniform(10, 60)
                dr.line([ax * S, ytop * S, ax * S, (ytop - ah) * S], fill=color + (255,), width=max(2, int(1.5 * S)))
                if r.random() < 0.5:
                    dr.ellipse([(ax - 1.6) * S, (ytop - ah - 1.6) * S, (ax + 1.6) * S, (ytop - ah + 1.6) * S], fill=(255, 60, 40, 220))
            # Windows: a grid of slots, mostly dark, sodium amber where lit.
            cell_w, cell_h = r.choice([(6, 9), (8, 10), (5, 7)])
            gy = ytop + 10
            while gy < H:
                gx = x0 + 4
                band_lit = r.random() < 0.55
                while gx < x1 - cell_w:
                    if band_lit and r.random() < window_density:
                        k = r.random()
                        if k < neon:
                            c = r.choice([(90, 230, 255), (255, 70, 150), (120, 255, 170)])
                        elif k < 0.85:
                            c = (255, 170 + r.randint(-20, 30), 70 + r.randint(-20, 30))
                        else:
                            c = (230, 235, 210)
                        a = int(window_alpha * r.uniform(0.4, 1.0))
                        dr.rectangle([gx * S, gy * S, (gx + cell_w * 0.55) * S, (gy + cell_h * 0.5) * S], fill=c + (a,))
                    gx += cell_w
                gy += cell_h
            # Horizontal gallery bands.
            for _ in range(r.randint(1, 4)):
                by = r.uniform(ytop + 20, H)
                dr.rectangle([x0 * S, by * S, x1 * S, (by + r.uniform(2, 5)) * S], fill=tuple(int(c * 0.6) for c in color) + (255,))
            xs = x1 + r.uniform(-w * 0.2, w * 0.35)
        return lay.resize((W, H), Image.LANCZOS)

    def haze(im: Image.Image, amount: float, color: tuple[int, int, int], start: float) -> Image.Image:
        a = np.asarray(im, np.float32)
        yy = np.linspace(0, 1, H, dtype=np.float32)[:, None, None]
        k = np.clip((yy - start) / (1 - start), 0, 1) * amount
        a[..., :3] = a[..., :3] * (1 - k) + np.array(color, np.float32) * k
        return to_img(a)

    # The Jade Palace: a tiered spire in the inner city, barely there.
    lay, dr = layer()
    cx = W * px
    base = 700
    tiers = [(260, 0), (200, 70), (150, 130), (110, 185), (74, 232), (44, 272), (22, 305)]
    for half, up in tiers:
        dr.polygon([((cx - half) * S, (base - up) * S), ((cx + half) * S, (base - up) * S), ((cx + half * 0.82) * S, (base - up - 42) * S), ((cx - half * 0.82) * S, (base - up - 42) * S)], fill=(70, 110, 88, 170))
        dr.line([((cx - half * 1.08) * S, (base - up - 2) * S), ((cx + half * 1.08) * S, (base - up - 2) * S)], fill=(150, 255, 200, 120), width=2 * S)
    dr.polygon([(cx * S, (base - 520) * S), ((cx + 8) * S, (base - 340) * S), ((cx - 8) * S, (base - 340) * S)], fill=(90, 140, 112, 190))
    lay = lay.resize((W, H), Image.LANCZOS).filter(ImageFilter.GaussianBlur(1.6))
    img.alpha_composite(lay.filter(ImageFilter.GaussianBlur(18)))
    img.alpha_composite(lay)
    # Far skyline, washed into the smog.
    far = tower_row(1, 0, 760, (120, 330), (40, 110), (70, 48, 32), 70, 0.18, 0.05)
    img.alpha_composite(far)
    img = haze(img, 0.45, (120, 76, 40), 0.45)
    # Smog band in front of the palace.
    smog = fbm(W, H, 9, 5, 2)
    band = np.exp(-((y - 0.66) / 0.09) ** 2) * (0.5 + 0.6 * smog)
    a = np.asarray(img, np.float32)
    a[..., :3] = a[..., :3] * (1 - band[..., None] * 0.6) + np.array([150, 95, 50], np.float32) * band[..., None] * 0.6
    img = to_img(a)

    # Mid skyline: closer, darker, busier.
    mid_row = tower_row(2, 0, 1000, (300, 700), (70, 170), (30, 22, 17), 170, 0.16, 0.08)
    img.alpha_composite(mid_row)
    # Skybridges strung between the mid towers.
    lay, dr = layer()
    for i in range(9):
        by = rnd.uniform(380, 700)
        bx = rnd.uniform(0, W - 200)
        bw = rnd.uniform(120, 340)
        dr.rectangle([bx * S, by * S, (bx + bw) * S, (by + rnd.uniform(5, 10)) * S], fill=(24, 18, 14, 255))
        for k in range(int(bw // 14)):
            dr.rectangle([(bx + 6 + k * 14) * S, (by + 2) * S, (bx + 10 + k * 14) * S, (by + 4) * S], fill=(255, 180, 90, rnd.randint(40, 160)))
    img.alpha_composite(lay.resize((W, H), Image.LANCZOS))
    img = haze(img, 0.25, (90, 58, 34), 0.75)

    # Air traffic: lights with motion trails along a few lanes.
    lay, dr = layer()
    for lane in range(4):
        ly = rnd.uniform(160, 480)
        slope = rnd.uniform(-0.05, 0.05)
        for _ in range(rnd.randint(5, 11)):
            lx = rnd.uniform(0, W)
            ln = rnd.uniform(30, 120)
            yy = ly + slope * lx
            col = rnd.choice([(255, 230, 200), (255, 80, 60), (140, 220, 255)])
            for k in range(12):
                f = k / 12
                dr.line([((lx - ln * f) * S, (yy - slope * ln * f) * S), ((lx - ln * (f + 1 / 12)) * S, (yy - slope * ln * (f + 1 / 12)) * S)], fill=col + (int(150 * (1 - f)),), width=2 * S)
            dr.ellipse([(lx - 2.5) * S, (yy - 2.5) * S, (lx + 2.5) * S, (yy + 2.5) * S], fill=col + (255,))
    traffic = lay.resize((W, H), Image.LANCZOS)
    img.alpha_composite(traffic.filter(ImageFilter.GaussianBlur(4)))
    img.alpha_composite(traffic)

    # Near megablock walls framing both sides, galleries and rails catching light.
    lay, dr = layer()
    for side in (0, 1):
        x0, x1 = (0, 300) if side == 0 else (W - 340, W)
        edge = x1 if side == 0 else x0
        dr.rectangle([x0 * S, 0, x1 * S, H * S], fill=(13, 10, 8, 255))
        gy = 40
        while gy < H:
            dr.rectangle([x0 * S, gy * S, x1 * S, (gy + 6) * S], fill=(40, 30, 22, 255))
            dr.line([(edge - (4 if side == 0 else -4)) * S, gy * S, (edge - (4 if side == 0 else -4)) * S, (gy + 92) * S], fill=(60, 45, 30, 255), width=3 * S)
            for k in range(rnd.randint(2, 5)):
                wx = rnd.uniform(x0 + 20, x1 - 40)
                if rnd.random() < 0.55:
                    dr.rectangle([wx * S, (gy + 26) * S, (wx + 22) * S, (gy + 58) * S], fill=(255, 160, 70, rnd.randint(30, 120)))
            gy += 98
        # Pipes down the wall.
        for k in range(3):
            pxp = (x1 - 40 - k * 26) if side == 0 else (x0 + 30 + k * 26)
            dr.rectangle([pxp * S, 0, (pxp + 10) * S, H * S], fill=(26, 20, 15, 255))
            dr.rectangle([(pxp + 2) * S, 0, (pxp + 4) * S, H * S], fill=(70, 52, 34, 160))
    near = lay.resize((W, H), Image.LANCZOS)
    img.alpha_composite(near)

    # Light shafts from far above, ash drifting through them.
    a = np.asarray(img, np.float32)
    rays = np.zeros((H, W), np.float32)
    for k in range(5):
        cxr = rnd.uniform(0.25, 0.8)
        ang = rnd.uniform(-0.12, 0.12)
        width = rnd.uniform(0.02, 0.06)
        dx = x - (cxr + ang * y)
        rays += np.exp(-(dx / width) ** 2) * (1 - y) * rnd.uniform(0.15, 0.35)
    a[..., :3] += rays[..., None] * np.array([120, 90, 55], np.float32)
    ash = np.random.default_rng(5).random((H, W)) > 0.9985
    ash_img = Image.fromarray((ash * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8))
    a[..., :3] += np.asarray(ash_img, np.float32)[..., None] * 0.9
    # Fine rain streaks.
    rain = Image.new("L", (W, H), 0)
    rd = ImageDraw.Draw(rain)
    for _ in range(900):
        rx, ry = rnd.uniform(0, W), rnd.uniform(0, H)
        rd.line([rx, ry, rx - 3, ry + rnd.uniform(14, 30)], fill=rnd.randint(20, 60))
    a[..., :3] += np.asarray(rain, np.float32)[..., None] * 0.35
    a[..., :3] *= vignette(W, H, 0.75)[..., None]
    a[..., :3] += grain(W, H, 7, 10)
    to_img(a[..., :3]).save(os.path.join(OUT, "backdrop.jpg"), quality=90)


# --- Panels ------------------------------------------------------------------

def grime(w: int, h: int, seed: int, base: tuple[int, int, int], spread: float) -> np.ndarray:
    n = fbm(w, h, seed, 6, 3)
    m = fbm(w, h, seed + 1, 4, 8)
    a = np.zeros((h, w, 3), np.float32) + np.array(base, np.float32)
    a *= (1 - spread + spread * 2 * n)[..., None]
    a *= (0.85 + 0.3 * m)[..., None]
    return a


def stains(a: np.ndarray, seed: int, count: int, color: tuple[int, int, int], alpha: float) -> None:
    h, w = a.shape[:2]
    r = random.Random(seed)
    lay = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(lay)
    for _ in range(count):
        cx, cy, rad = r.uniform(0, w), r.uniform(0, h), r.uniform(20, 90)
        d.ellipse([cx - rad, cy - rad, cx + rad, cy + rad], outline=r.randint(60, 140), width=r.randint(2, 5))
        d.ellipse([cx - rad * 0.9, cy - rad * 0.9, cx + rad * 0.9, cy + rad * 0.9], fill=r.randint(10, 30))
    m = np.asarray(lay.filter(ImageFilter.GaussianBlur(3)), np.float32)[..., None] / 255.0 * alpha
    a[:] = a * (1 - m) + np.array(color, np.float32) * m


def lineup() -> None:
    """A hab registry wall: height lines and stencilled block markings."""
    W, H = 440, 680
    a = grime(W, H, 21, (34, 32, 28), 0.35)
    # Spotlight from above.
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    spot = np.exp(-(((x - W / 2) / (W * 0.42)) ** 2 + ((y - H * 0.38) / (H * 0.55)) ** 2))
    a *= (0.35 + 1.1 * spot)[..., None]
    a += (spot * 30)[..., None] * np.array([1.0, 0.8, 0.5], np.float32)
    img = to_img(a).convert("RGBA")
    d = ImageDraw.Draw(img)
    f_small = font(13, 600)
    # Character stands with feet near y=640; 200 cm ~ y=60.
    for cm in range(120, 205, 5):
        yy = 640 - (cm - 100) * 5.6
        major = cm % 10 == 0
        col = (200, 180, 140, 120 if major else 60)
        d.line([0, yy, W, yy] if major else [0, yy, 40, yy], fill=col, width=2 if major else 1)
        if not major:
            d.line([W - 40, yy, W, yy], fill=col, width=1)
        if major:
            d.text((8, yy - 16), str(cm), font=f_small, fill=(210, 190, 150, 150))
            d.text((W - 38, yy - 16), str(cm), font=f_small, fill=(210, 190, 150, 150))
    d.text((W / 2, 22), "HAPPY HEIGHTS  HAB REGISTRY", font=font(16, 800), fill=(220, 200, 150, 110), anchor="mm")
    d.text((W / 2, 664), "STAND ON THE LINE  ·  FACE THE LENS", font=font(11, 600), fill=(220, 200, 150, 90), anchor="mm")
    # Floor marker under the feet.
    d.line([60, 640, W - 60, 640], fill=(255, 200, 60, 140), width=3)
    for k in range(0, W, 24):
        d.polygon([(k, 676), (k + 12, 676), (k + 24, 668), (k + 12, 668)], fill=(200, 160, 40, 70))
    a = np.asarray(img.convert("RGB"), np.float32)
    stains(a, 22, 6, (20, 16, 12), 0.4)
    a *= vignette(W, H, 0.6)[..., None]
    a += grain(W, H, 23, 12)
    to_img(a).save(os.path.join(OUT, "lineup.jpg"), quality=92)


def paper() -> None:
    """A stained, ruled notebook page, dimmed so light text isn't needed."""
    W, H = 1024, 1280
    a = grime(W, H, 31, (196, 180, 146), 0.12)
    stains(a, 32, 9, (120, 90, 55), 0.35)
    img = to_img(a).convert("RGBA")
    d = ImageDraw.Draw(img)
    for k in range(9, H // 40):
        d.line([0, k * 40, W, k * 40], fill=(70, 95, 120, 70), width=2)
    d.line([110, 0, 110, H], fill=(170, 60, 50, 90), width=2)
    for k in range(6):
        cy = 200 + k * 180
        d.ellipse([28, cy - 14, 56, cy + 14], fill=(30, 26, 20, 255))
    a = np.asarray(img.convert("RGB"), np.float32)
    # Burnt, darkened edges.
    edge = fbm(W, H, 33, 5, 4)
    v = vignette(W, H, 1.0, 3.0) - (1 - edge) * 0.15
    a *= np.clip(v, 0.25, 1)[..., None]
    a += grain(W, H, 34, 14)
    to_img(a).save(os.path.join(OUT, "paper.jpg"), quality=90)


def schematic() -> None:
    """A dark blueprint sheet, the grid of an old maintenance plan."""
    W, H = 1024, 1024
    a = grime(W, H, 41, (16, 30, 34), 0.25)
    img = to_img(a).convert("RGBA")
    d = ImageDraw.Draw(img)
    for k in range(0, W, 16):
        d.line([k, 0, k, H], fill=(90, 160, 170, 22 if k % 128 else 60), width=1)
    for k in range(0, H, 16):
        d.line([0, k, W, k], fill=(90, 160, 170, 22 if k % 128 else 60), width=1)
    a = np.asarray(img.convert("RGB"), np.float32)
    stains(a, 42, 7, (8, 14, 16), 0.5)
    folds = np.ones((H, W), np.float32)
    folds[:, W // 2 - 2:W // 2 + 2] = 0.75
    folds[H // 2 - 2:H // 2 + 2, :] = 0.75
    a *= folds[..., None]
    a *= vignette(W, H, 0.55)[..., None]
    a += grain(W, H, 43, 10)
    to_img(a).save(os.path.join(OUT, "schematic.jpg"), quality=90)


def relations() -> None:
    """Rusted wall with ID cards pinned up, faces scratched out."""
    W, H = 1280, 720
    a = grime(W, H, 51, (52, 38, 28), 0.4)
    streak = fbm(W, 8, 52, 5, 16)
    a *= (0.8 + 0.4 * np.repeat(streak[:1], H, axis=0))[..., None]
    stains(a, 53, 12, (90, 45, 20), 0.35)
    img = to_img(a).convert("RGBA")
    r = random.Random(54)
    for i in range(14):
        card = Image.new("RGBA", (150, 196), (0, 0, 0, 0))
        cd = ImageDraw.Draw(card)
        cd.rectangle([0, 0, 149, 195], fill=(178, 166, 140, 255))
        cd.rectangle([12, 12, 137, 130], fill=(52, 48, 42, 255))
        cd.ellipse([52, 30, 98, 78], fill=(30, 28, 24, 255))
        cd.chord([30, 74, 120, 160], 180, 360, fill=(30, 28, 24, 255))
        for _ in range(6):
            sx = r.uniform(20, 130)
            cd.line([sx, 18, sx + r.uniform(-30, 30), 124], fill=(120, 30, 25, 200), width=3)
        for k in range(3):
            cd.rectangle([14, 142 + k * 14, 14 + r.uniform(60, 120), 148 + k * 14], fill=(70, 62, 50, 255))
        card = card.rotate(r.uniform(-9, 9), resample=Image.BICUBIC, expand=True)
        cx = 40 + (i % 7) * 178 + r.uniform(-14, 14)
        cy = 40 + (i // 7) * 300 + r.uniform(-20, 40)
        shadow = Image.new("RGBA", card.size, (0, 0, 0, 0))
        shadow.paste((0, 0, 0, 150), mask=card.split()[3])
        img.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(6)), (int(cx + 6), int(cy + 8)))
        img.alpha_composite(card, (int(cx), int(cy)))
        d = ImageDraw.Draw(img)
        d.ellipse([cx + card.width / 2 - 6, cy + 4, cx + card.width / 2 + 6, cy + 16], fill=(170, 30, 25, 255))
    # String between some of the cards, like someone was working something out.
    d = ImageDraw.Draw(img)
    pts = [(r.uniform(100, 1200), r.uniform(60, 600)) for _ in range(6)]
    d.line(pts, fill=(170, 40, 30, 150), width=2)
    d.text((W - 30, H - 30), "WHO DO YOU TRUST", font=font(28, 900), fill=(220, 210, 190, 60), anchor="rs")
    a = np.asarray(img.convert("RGB"), np.float32)
    a *= vignette(W, H, 0.8)[..., None]
    a += grain(W, H, 55, 12)
    to_img(a).save(os.path.join(OUT, "relations.jpg"), quality=90)


def skills() -> None:
    """A conditioning-programme bulkhead: hex mesh, a warm glow on the left
    where the level gauge sits, a slant of sodium light and drifting dust."""
    W, H = 1600, 900
    S = 2
    a = grime(W, H, 71, (22, 24, 27), 0.3)
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    # Cold steel low down, warm sodium glow behind the dial.
    cx, cy = W * 0.2, H * 0.47
    glow = np.exp(-(((x - cx) / (W * 0.28)) ** 2 + ((y - cy) / (H * 0.5)) ** 2))
    a *= (0.55 + 0.75 * glow)[..., None]
    a += (glow ** 1.5 * 70)[..., None] * np.array([1.0, 0.55, 0.18], np.float32)
    # A slanted shaft of light across the panel.
    beam = np.clip(1 - np.abs((x - 0.55 * y) - W * 0.52) / 170.0, 0, 1) ** 2
    beam *= np.clip(1 - y / H, 0.2, 1)
    a += (beam * 26)[..., None] * np.array([1.0, 0.75, 0.45], np.float32)

    big = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(big)
    # Hex mesh, brighter near the light.
    r = 34 * S
    hw = math.sqrt(3) * r
    row = 0
    yy = -r
    while yy < H * S + r:
        off = hw / 2 if row % 2 else 0
        xx = -hw + off
        while xx < W * S + hw:
            pts = [(xx + r * math.cos(math.radians(60 * k + 30)), yy + r * math.sin(math.radians(60 * k + 30))) for k in range(6)]
            d.polygon(pts, outline=(150, 160, 170, 26), width=S)
            xx += hw
        yy += r * 1.5
        row += 1
    # Stencilled programme markings.
    d.text((W * S - 40 * S, 52 * S), "HAPPY HEIGHTS  CONDITIONING PROGRAMME", font=font(26 * S, 800), fill=(230, 215, 190, 40), anchor="rm")
    d.text((W * S - 40 * S, 88 * S), "FIT FOR THE LINE  ·  FIT FOR THE HIVE", font=font(14 * S, 600), fill=(230, 215, 190, 34), anchor="rm")
    # Hazard band along the foot.
    band = 26 * S
    d.rectangle([0, H * S - band, W * S, H * S], fill=(16, 14, 12, 200))
    for k in range(-band, W * S, 40 * S):
        d.polygon([(k, H * S), (k + 20 * S, H * S), (k + 20 * S + band, H * S - band), (k + band, H * S - band)], fill=(200, 150, 40, 60))
    big = big.resize((W, H), Image.LANCZOS)
    img = to_img(a).convert("RGBA")
    img.alpha_composite(big)
    # Glowing dust motes drifting through the light.
    rnd = random.Random(72)
    dust = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    dd = ImageDraw.Draw(dust)
    for _ in range(260):
        px, py = rnd.uniform(0, W), rnd.uniform(0, H)
        near = math.exp(-(((px - 0.55 * py) - W * 0.52) / 260.0) ** 2) + 0.6 * math.exp(-((px - cx) ** 2 + (py - cy) ** 2) / (360.0 ** 2))
        if rnd.random() > 0.15 + near:
            continue
        rad = rnd.uniform(0.8, 2.6)
        dd.ellipse([px - rad, py - rad, px + rad, py + rad], fill=(255, 205, 140, int(rnd.uniform(60, 200))))
    img.alpha_composite(dust.filter(ImageFilter.GaussianBlur(2.2)))
    img.alpha_composite(dust)
    a = np.asarray(img.convert("RGB"), np.float32)
    stains(a, 73, 8, (10, 9, 8), 0.45)
    a *= vignette(W, H, 0.7)[..., None]
    a += grain(W, H, 74, 10)
    to_img(a).save(os.path.join(OUT, "skills.jpg"), quality=90)


def frame() -> None:
    """Gunmetal border with rivets and brass corner brackets, for a 9-slice."""
    N, S = 192, 4
    big = N * S
    base = grime(big, big, 61, (40, 38, 34), 0.3)
    b = 14 * S
    # The middle is a dark, faintly mottled backing for whatever sits inside.
    base[b:big - b, b:big - b] *= 0.32
    img = to_img(base).convert("RGBA")
    d = ImageDraw.Draw(img)
    # The border is opaque; the centre lets a little of the backdrop through.
    alpha = Image.new("L", (big, big), 255)
    ad = ImageDraw.Draw(alpha)
    ad.rectangle([b, b, big - b - 1, big - b - 1], fill=222)
    img.putalpha(alpha)
    # Bevel.
    d.rectangle([0, 0, big - 1, big - 1], outline=(10, 9, 8, 255), width=2 * S)
    d.rectangle([2 * S, 2 * S, big - 2 * S - 1, big - 2 * S - 1], outline=(92, 84, 70, 255), width=S)
    d.rectangle([b - S, b - S, big - b, big - b], outline=(8, 7, 6, 255), width=S)
    d.rectangle([b - 2 * S, b - 2 * S, big - b + S, big - b + S], outline=(80, 72, 60, 180), width=S)
    # Brass corner brackets.
    for cx, cy, sx, sy in [(0, 0, 1, 1), (big, 0, -1, 1), (0, big, 1, -1), (big, big, -1, -1)]:
        L, T = 46 * S, 9 * S
        pts = [(cx, cy), (cx + sx * L, cy), (cx + sx * L, cy + sy * T), (cx + sx * T, cy + sy * T), (cx + sx * T, cy + sy * L), (cx, cy + sy * L)]
        d.polygon(pts, fill=(150, 112, 58, 255), outline=(70, 50, 24, 255))
        d.line([(cx + sx * 2 * S, cy + sy * 2 * S), (cx + sx * (L - 2 * S), cy + sy * 2 * S)], fill=(230, 190, 110, 200), width=S)
        rx, ry = cx + sx * 5 * S, cy + sy * 5 * S
        for k in (0, 1):
            ox, oy = (rx + sx * 30 * S, ry) if k == 0 else (rx, ry + sy * 30 * S)
            d.ellipse([ox - 3 * S, oy - 3 * S, ox + 3 * S, oy + 3 * S], fill=(60, 44, 22, 255))
            d.ellipse([ox - 2 * S, oy - 2.4 * S, ox + 1 * S, oy + 0.6 * S], fill=(240, 210, 150, 220))
    # Rivets along the edges.
    for k in range(64 * S, big - 64 * S + 1, 32 * S):
        for ox, oy in [(k, 7 * S), (k, big - 7 * S), (7 * S, k), (big - 7 * S, k)]:
            d.ellipse([ox - 2.5 * S, oy - 2.5 * S, ox + 2.5 * S, oy + 2.5 * S], fill=(20, 18, 16, 255))
            d.ellipse([ox - 1.8 * S, oy - 2 * S, ox + 0.8 * S, oy + 0.6 * S], fill=(140, 130, 112, 230))
    img = img.resize((N, N), Image.LANCZOS)
    img.save(os.path.join(OUT, "frame.png"))


# --- Icons ---------------------------------------------------------------------

def icons() -> None:
    N, S = 128, 4
    big = N * S
    W = (255, 255, 255, 255)
    lw = 7 * S

    def new() -> tuple[Image.Image, ImageDraw.ImageDraw]:
        im = Image.new("RGBA", (big, big), (0, 0, 0, 0))
        return im, ImageDraw.Draw(im)

    def save(im: Image.Image, name: str) -> None:
        im.resize((N, N), Image.LANCZOS).save(os.path.join(OUT, f"icon_{name}.png"))

    def p(v: float) -> float:
        return v * S

    # Inventory: a rucksack.
    im, d = new()
    d.rounded_rectangle([p(30), p(36), p(98), p(112)], radius=p(16), outline=W, width=lw)
    d.arc([p(44), p(14), p(84), p(54)], 180, 360, fill=W, width=lw)
    d.rounded_rectangle([p(42), p(68), p(86), p(98)], radius=p(6), outline=W, width=int(lw * 0.8))
    d.line([p(42), p(80), p(86), p(80)], fill=W, width=int(lw * 0.6))
    d.rectangle([p(60), p(76), p(68), p(86)], fill=W)
    save(im, "inventory")

    # Equipment: a respirator helmet.
    im, d = new()
    d.chord([p(24), p(14), p(104), p(98)], 180, 360, fill=None, outline=W, width=lw)
    d.line([p(24), p(56), p(24), p(80)], fill=W, width=lw)
    d.line([p(104), p(56), p(104), p(80)], fill=W, width=lw)
    d.rounded_rectangle([p(36), p(50), p(92), p(70)], radius=p(8), outline=W, width=int(lw * 0.8))
    d.polygon([(p(48), p(80)), (p(80), p(80)), (p(72), p(112)), (p(56), p(112))], outline=W, width=int(lw * 0.8))
    for k in range(3):
        d.line([p(58), p(88 + k * 7), p(70), p(88 + k * 7)], fill=W, width=int(lw * 0.45))
    d.ellipse([p(28), p(84), p(46), p(102)], outline=W, width=int(lw * 0.7))
    d.ellipse([p(82), p(84), p(100), p(102)], outline=W, width=int(lw * 0.7))
    save(im, "equipment")

    # Journal: a bound notebook with a strap and pen.
    im, d = new()
    d.rounded_rectangle([p(28), p(16), p(96), p(112)], radius=p(6), outline=W, width=lw)
    d.line([p(42), p(18), p(42), p(110)], fill=W, width=int(lw * 0.7))
    for k in range(3):
        d.line([p(54), p(44 + k * 16), p(84), p(44 + k * 16)], fill=W, width=int(lw * 0.5))
    d.line([p(104), p(24), p(104), p(98)], fill=W, width=int(lw * 0.8))
    d.polygon([(p(100), p(98)), (p(108), p(98)), (p(104), p(110))], fill=W)
    save(im, "journal")

    # Map: a folded sheet with a route and marker.
    im, d = new()
    pts = [(p(14), p(30)), (p(44), p(18)), (p(84), p(30)), (p(114), p(18)), (p(114), p(98)), (p(84), p(110)), (p(44), p(98)), (p(14), p(110))]
    d.polygon(pts, outline=W, width=lw)
    d.line([p(44), p(18), p(44), p(98)], fill=W, width=int(lw * 0.6))
    d.line([p(84), p(30), p(84), p(110)], fill=W, width=int(lw * 0.6))
    for k in range(5):
        d.ellipse([p(26 + k * 13), p(84 - k * 9), p(31 + k * 13), p(89 - k * 9)], fill=W)
    d.ellipse([p(86), p(40), p(104), p(58)], outline=W, width=int(lw * 0.7))
    d.line([p(95), p(58), p(95), p(70)], fill=W, width=int(lw * 0.7))
    save(im, "map")

    # Relations: two figures, one behind the other.
    im, d = new()
    d.ellipse([p(66), p(20), p(96), p(50)], outline=W, width=int(lw * 0.8))
    d.arc([p(52), p(56), p(112), p(120)], 200, 340, fill=W, width=int(lw * 0.8))
    d.ellipse([p(28), p(30), p(64), p(66)], fill=(0, 0, 0, 0), outline=W, width=lw)
    d.chord([p(10), p(72), p(82), p(140)], 180, 360, outline=W, width=lw)
    save(im, "relations")

    # Locked padlock, for tabs and cards not open yet.
    im, d = new()
    d.arc([p(40), p(18), p(88), p(70)], 180, 360, fill=W, width=lw)
    d.line([p(40), p(44), p(40), p(58)], fill=W, width=lw)
    d.line([p(88), p(44), p(88), p(58)], fill=W, width=lw)
    d.rounded_rectangle([p(28), p(56), p(100), p(112)], radius=p(8), fill=W)
    d.ellipse([p(57), p(72), p(71), p(86)], fill=(0, 0, 0, 0))
    d.rectangle([p(61), p(80), p(67), p(98)], fill=(0, 0, 0, 0))
    save(im, "locked")

    # Skills: a rising bar chart with a star over it.
    im, d = new()
    for k, top in enumerate((84, 64, 40)):
        d.rectangle([p(18 + k * 32), p(top), p(40 + k * 32), p(112)], outline=W, width=int(lw * 0.8))
    star = [(p(98 + 16 * math.cos(math.radians(-90 + 72 * k / 2)) * (1 if k % 2 == 0 else 0.45)),
             p(22 + 16 * math.sin(math.radians(-90 + 72 * k / 2)) * (1 if k % 2 == 0 else 0.45))) for k in range(10)]
    d.polygon(star, fill=W)
    save(im, "skills")


def skill_icons() -> None:
    """White glyphs for each skill on the skills tab."""
    N, S = 128, 4
    big = N * S
    W = (255, 255, 255, 255)
    lw = 7 * S

    def new() -> tuple[Image.Image, ImageDraw.ImageDraw]:
        im = Image.new("RGBA", (big, big), (0, 0, 0, 0))
        return im, ImageDraw.Draw(im)

    def save(im: Image.Image, name: str) -> None:
        im.resize((N, N), Image.LANCZOS).save(os.path.join(OUT, f"skill_{name}.png"))

    def p(v: float) -> float:
        return v * S

    # Strength: a clenched fist, knuckles forward.
    im, d = new()
    for k in range(4):
        d.rounded_rectangle([p(26 + k * 19), p(26), p(44 + k * 19), p(62)], radius=p(8), outline=W, width=int(lw * 0.8))
    d.rounded_rectangle([p(22), p(56), p(104), p(98)], radius=p(14), outline=W, width=lw)
    d.rounded_rectangle([p(14), p(52), p(46), p(72)], radius=p(9), fill=W)
    d.rectangle([p(38), p(98), p(92), p(118)], outline=W, width=int(lw * 0.8))
    save(im, "strength")

    # Endurance: a heart with a pulse running through it.
    im2 = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    d2 = ImageDraw.Draw(im2)
    d2.ellipse([p(14), p(22), p(66), p(74)], fill=W)
    d2.ellipse([p(62), p(22), p(114), p(74)], fill=W)
    d2.polygon([(p(16), p(56)), (p(64), p(114)), (p(112), p(56))], fill=W)
    inner = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    d3 = ImageDraw.Draw(inner)
    d3.ellipse([p(21), p(29), p(59), p(67)], fill=W)
    d3.ellipse([p(69), p(29), p(107), p(67)], fill=W)
    d3.polygon([(p(25), p(58)), (p(64), p(103)), (p(103), p(58)), (p(64), p(48))], fill=W)
    outline = Image.new("L", (big, big), 0)
    outline.paste(im2.split()[3])
    outline.paste(0, mask=inner.split()[3])
    im = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    im.paste(W, mask=outline)
    d = ImageDraw.Draw(im)
    trace = [(p(4), p(64)), (p(36), p(64)), (p(46), p(46)), (p(58), p(88)), (p(70), p(52)), (p(80), p(64)), (p(124), p(64))]
    d.line(trace, fill=W, width=int(lw * 0.8), joint="curve")
    save(im, "endurance")

    # Agility: a running chevron with speed lines.
    im, d = new()
    for k in range(2):
        ox = p(40 + k * 30)
        d.line([(ox, p(26)), (ox + p(34), p(64)), (ox, p(102))], fill=W, width=int(lw * 1.2), joint="curve")
    for k, yy in enumerate((44, 64, 84)):
        d.line([p(8 + k * 4), p(yy), p(34), p(yy)], fill=W, width=int(lw * 0.6))
    save(im, "agility")

    # Toughness: a riveted shield.
    im, d = new()
    shield = [(p(64), p(12)), (p(108), p(28)), (p(104), p(70)), (p(64), p(116)), (p(24), p(70)), (p(20), p(28))]
    d.polygon(shield, outline=W, width=lw)
    d.line([p(64), p(24), p(64), p(102)], fill=W, width=int(lw * 0.6))
    d.line([p(30), p(52), p(98), p(52)], fill=W, width=int(lw * 0.6))
    save(im, "toughness")

    # Lockpicking: a pick and tension wrench in a keyhole.
    im, d = new()
    d.ellipse([p(18), p(18), p(110), p(110)], outline=W, width=lw)
    d.ellipse([p(50), p(36), p(78), p(64)], fill=W)
    d.polygon([(p(56), p(56)), (p(72), p(56)), (p(78), p(92)), (p(50), p(92))], fill=W)
    d.line([p(84), p(100), p(122), p(122)], fill=W, width=int(lw * 0.6))
    d.line([p(70), p(76), p(118), p(104)], fill=W, width=int(lw * 0.6))
    save(im, "lockpicking")

    # Metabolism: a canteen with a drop.
    im, d = new()
    d.rounded_rectangle([p(26), p(36), p(92), p(116)], radius=p(22), outline=W, width=lw)
    d.rectangle([p(48), p(18), p(70), p(36)], outline=W, width=int(lw * 0.8))
    d.ellipse([p(96), p(50), p(118), p(72)], fill=W)
    d.polygon([(p(98), p(56)), (p(116), p(56)), (p(107), p(34))], fill=W)
    d.line([p(36), p(76), p(82), p(76)], fill=W, width=int(lw * 0.6))
    save(im, "metabolism")


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    backdrop()
    lineup()
    paper()
    schematic()
    relations()
    skills()
    frame()
    icons()
    skill_icons()
    print("Wrote", sorted(os.listdir(OUT)))


if __name__ == "__main__":
    main()
