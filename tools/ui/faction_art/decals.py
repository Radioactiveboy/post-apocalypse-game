"""Paints the decals the faction emblems use: the Happy Heights residents'
enamel sign, the Kronos Kings' crown-and-barbell plate face and the red rag
the local thugs tie on. Seeded, so a re-run gives the same pictures. Called
by render.py.
"""

from __future__ import annotations

import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "item_icons"))
from textures import fbm, font, stain, text_block  # noqa: E402


def _centre(img: Image.Image, layer: Image.Image, cx: float, cy: float) -> None:
    img.alpha_composite(layer, (int(cx - layer.width / 2), int(cy - layer.height / 2)))


def heights_sign(path: str) -> None:
    """The residents' association sign: cream enamel, a teal tower block under
    a smiling sun, HAPPY HEIGHTS in red. 3:2, the plate's shape."""
    w, h = 1200, 800
    img = Image.new("RGBA", (w, h), (226, 214, 184, 255))
    d = ImageDraw.Draw(img)
    teal = (28, 104, 108, 255)
    red = (176, 36, 28, 255)
    sun = (232, 156, 40, 255)
    d.rounded_rectangle((26, 26, w - 27, h - 27), 46, outline=teal, width=22)
    d.rounded_rectangle((62, 62, w - 63, h - 63), 30, outline=red, width=6)
    # Sun rising behind the block, rays and a smile.
    sx, sy = 600, 345
    for i in range(18):
        a = math.pi + i / 17 * math.pi
        r0, r1 = 120, 185 if i % 2 == 0 else 155
        d.polygon([
            (sx + math.cos(a - 0.05) * r0, sy + math.sin(a - 0.05) * r0),
            (sx + math.cos(a) * r1, sy + math.sin(a) * r1),
            (sx + math.cos(a + 0.05) * r0, sy + math.sin(a + 0.05) * r0),
        ], fill=sun)
    d.ellipse((sx - 105, sy - 105, sx + 105, sy + 105), fill=sun)
    d.ellipse((sx - 50, sy - 62, sx - 28, sy - 32), fill=red)
    d.ellipse((sx + 28, sy - 62, sx + 50, sy - 32), fill=red)
    d.arc((sx - 62, sy - 64, sx + 62, sy + 20), 25, 155, fill=red, width=12)
    # The tower block: a tall slab with window rows, two lower wings.
    for x0, x1, top in ((420, 520, 420), (680, 780, 420), (500, 700, 360)):
        d.rectangle((x0, top, x1, 560), fill=teal)
    for x0, x1, top in ((420, 520, 420), (680, 780, 420), (500, 700, 360)):
        for y in range(top + 18, 545, 30):
            for x in range(x0 + 14, x1 - 14, 26):
                lit = (x * 7 + y * 3) % 5 != 0
                d.rectangle((x, y, x + 12, y + 14), fill=(244, 196, 92, 255) if lit else (16, 60, 64, 255))
    d.rectangle((300, 556, 900, 572), fill=teal)
    _centre(img, text_block("HAPPY HEIGHTS", 104, red, 0.86, 900), 600, 140)
    _centre(img, text_block("RESIDENTS' ASSOCIATION", 40, teal, 0.9, 800), 600, 640)
    _centre(img, text_block("ZONE I-22 - A GOOD PLACE TO LIVE", 30, teal, 0.9, 700), 600, 700)
    # Age: yellowed varnish, grime gathered toward the bottom, water stains.
    grime = fbm(w, h, 31)
    ramp = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None]
    dirt = np.clip((grime - 0.45) * 1.2 + ramp * 0.25, 0, 0.7)
    arr = np.asarray(img, dtype=np.float32)
    arr[..., :3] *= (1 - dirt[..., None] * np.array([0.45, 0.5, 0.6], np.float32))
    img = Image.fromarray(arr.clip(0, 255).astype(np.uint8), "RGBA")
    stain(img, 5, 10, (90, 70, 40), 90)
    img.convert("RGB").save(path)


def kings_plate(colour_path: str, height_path: str) -> None:
    """The face of a Kings weight plate: a three-spike crown over a barbell,
    KRONOS KINGS round the rim. The colour map is gold paint (alpha marks where
    it is); the height map raises the casting."""
    s = 1024
    c = s / 2
    paint = Image.new("L", (s, s), 0)
    d = ImageDraw.Draw(paint)
    # Crown: a band with three spikes, a ball on each tip.
    band_top, band_bot = 340, 400
    d.rectangle((330, band_top, 694, band_bot), fill=255)
    for tip_x, tip_y, half in ((360, 215, 50), (512, 185, 62), (664, 215, 50)):
        d.polygon([(tip_x - half, band_top + 2), (tip_x, tip_y), (tip_x + half, band_top + 2)], fill=255)
        d.ellipse((tip_x - 22, tip_y - 40, tip_x + 22, tip_y + 4), fill=255)
    for x in (400, 512, 624):
        d.ellipse((x - 15, 355, x + 15, 385), fill=0)
    # Barbell: the bar and two plates a side.
    d.rounded_rectangle((250, 670, 774, 690), 8, fill=255)
    for x0, x1, hh in ((280, 312, 70), (318, 340, 52), (684, 706, 52), (712, 744, 70)):
        d.rounded_rectangle((x0, 680 - hh, x1, 680 + hh), 6, fill=255)
    paint_mask = paint.copy()
    # Lettering round the rim, cast with the plate.
    rim = Image.new("L", (s, s), 0)
    f = font(54, 900)
    for text, centre, radius, sign in (("KRONOS KINGS", -math.pi / 2, 418, 1), ("20 KG", math.pi / 2, 448, -1)):
        widths = [f.getlength(ch) * 1.15 for ch in text]
        # Top text runs clockwise, bottom text anticlockwise, both reading left to right.
        angle = centre - sign * sum(widths) / radius / 2
        for ch, cw in zip(text, widths):
            mid = angle + sign * cw / radius / 2
            glyph = Image.new("L", (110, 110), 0)
            ImageDraw.Draw(glyph).text((55, 55), ch, font=f, fill=255, anchor="mm")
            glyph = glyph.rotate(-math.degrees(mid) - 90 if sign > 0 else -math.degrees(mid) + 90, resample=Image.BICUBIC)
            gx, gy = c + math.cos(mid) * radius, c + math.sin(mid) * radius
            rim.paste(255, (int(gx - 55), int(gy - 55)), glyph)
            angle += sign * cw / radius
    height = Image.new("L", (s, s), 0)
    height.paste(255, (0, 0), paint)
    height.paste(200, (0, 0), rim)
    height = height.filter(ImageFilter.GaussianBlur(2.5))
    height.save(height_path)
    # Gold paint on the emblem, worn through in patches; white in the letters.
    worn = fbm(s, s, 77)
    keep = np.asarray(paint_mask, np.float32) / 255 * (worn > 0.3)
    letters = np.asarray(rim, np.float32) / 255 * (fbm(s, s, 78) > 0.3)
    rgba = np.zeros((s, s, 4), np.uint8)
    rgba[..., 0] = np.where(letters > 0.5, 200, 214)
    rgba[..., 1] = np.where(letters > 0.5, 196, 150)
    rgba[..., 2] = np.where(letters > 0.5, 184, 40)
    rgba[..., 3] = (np.maximum(keep, letters) * 255).astype(np.uint8)
    Image.fromarray(rgba, "RGBA").save(colour_path)


def thug_rag(path: str) -> None:
    """Blood-red cloth: a coarse weave, darker stains and a crude tally of
    scratches someone inked on it."""
    s = 1024
    rng = np.random.default_rng(9)
    weave = (np.sin(np.arange(s) * 1.9)[None, :] * np.sin(np.arange(s) * 1.9)[:, None]) * 0.5 + 0.5
    base = fbm(s, s, 41)
    v = 0.55 + base * 0.45 + weave.astype(np.float32) * 0.08 + rng.random((s, s), np.float32) * 0.06
    rgb = np.stack([v * 112, v * 18, v * 14], -1)
    img = Image.fromarray(rgb.clip(0, 255).astype(np.uint8), "RGB").convert("RGBA")
    stain(img, 12, 14, (40, 4, 4), 120)
    d = ImageDraw.Draw(img)
    r = random.Random(3)
    for i in range(7):
        x = 380 + i * 34
        d.line((x, 420 + r.uniform(-8, 8), x + r.uniform(-10, 10), 560), fill=(20, 8, 6, 230), width=9)
    d.line((360, 500, 640, 470), fill=(20, 8, 6, 230), width=9)
    img.convert("RGB").save(path)


def make_all(out_dir: str) -> dict:
    os.makedirs(out_dir, exist_ok=True)
    paths = {k: os.path.join(out_dir, k + ".png") for k in ("heights_sign", "kings_colour", "kings_height", "thug_rag")}
    heights_sign(paths["heights_sign"])
    kings_plate(paths["kings_colour"], paths["kings_height"])
    thug_rag(paths["thug_rag"])
    return paths


if __name__ == "__main__":
    print(make_all(sys.argv[1] if len(sys.argv) > 1 else "/tmp/faction-tex"))
