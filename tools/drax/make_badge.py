#!/usr/bin/env python3
"""Draws Drax Industries' mark and everything it's printed on: the badge, the
name, its two adverts, the warning label off a cylinder, the clean patch left
when somebody grinds a badge off, and the lettering on its contractors' chests
(DraxArmour). Writes to assets/drax/.

The badge is a sealed cell with a leak: a hexagon, which is a benzene ring to
a chemist, and three drops in it, and the third has got out through the bottom.
From across a room it's somebody in a mask. Ground off a door, the outline is
still there. In two colours the drop that's out is always the chlorine one.

    python3 tools/drax/make_badge.py
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/drax"
ORBITRON = str(ROOT / "assets/fonts/Orbitron-Variable.ttf")
INTER = "/usr/share/fonts/opentype/inter/Inter-%s.otf"
BONE = (232, 236, 226)
CHLORINE = (196, 240, 36)
INK = (14, 17, 15)
rng = np.random.default_rng(41)


def orbitron(size, weight=900):
    font = ImageFont.truetype(ORBITRON, size)
    font.set_variation_by_axes([weight])
    return font


def hexagon(r):
    return [(r * math.cos(math.radians(60 * k + 30)), r * math.sin(math.radians(60 * k + 30))) for k in range(6)]


def drop(tip, end, wide, n=48):
    """A drop from its point to the far side of its round end."""
    (x0, y0), (x1, y1) = tip, end
    long = math.hypot(x1 - x0, y1 - y0)
    ux, uy = (x1 - x0) / long, (y1 - y0) / long
    r = wide / 2
    c = long - r
    sweep = math.pi - math.acos(r / c)
    points = [(0.0, 0.0)] + [(c + r * math.cos(t), r * math.sin(t)) for t in (-sweep + 2 * sweep * i / n for i in range(n + 1))]
    return [(x0 + ux * p - uy * q, y0 + uy * p + ux * q) for p, q in points]


LEAK = ((0.0, -0.03), (0.0, 1.17), 0.56)
GAP = ((0.0, -0.26), (0.0, 1.36), 0.8)


def badge_mask(size, holes=True, part=""):
    """The badge, white on black, filling a `size` square: all of it, or only
    its "cell" or its "leak". Without `holes` it's the outline, filled in."""
    big = size * 4
    img = Image.new("L", (big, big), 0)
    d = ImageDraw.Draw(img)

    def at(points):
        return [(big / 2 + x * big * 0.45, big * 0.462 + y * big * 0.45) for x, y in points]

    if part != "leak":
        d.polygon(at(hexagon(1.0)), fill=255)
        if holes:
            d.polygon(at(hexagon(0.77)), fill=0)
            for a in (math.radians(210), math.radians(330)):
                way = (math.cos(a), math.sin(a))
                d.polygon(at(drop((way[0] * 0.1, way[1] * 0.1), (way[0] * 0.66, way[1] * 0.66), 0.46)), fill=255)
            d.polygon(at(drop(*GAP)), fill=0)
    if part != "cell":
        d.polygon(at(drop(*LEAK)), fill=255)
    return img.resize((size, size), Image.LANCZOS)


def tinted(mask, color):
    img = Image.new("RGBA", mask.size, color + (0,))
    img.putalpha(mask)
    return img


def text_mask(words, font, spacing=0):
    widths = [font.getlength(c) + spacing for c in words]
    img = Image.new("L", (int(sum(widths)) + 8, int(font.size * 1.3)), 0)
    d = ImageDraw.Draw(img)
    x = 4
    for c, w in zip(words, widths):
        d.text((x, img.height / 2), c, font=font, fill=255, anchor="lm")
        x += w
    return img.crop(img.getbbox())


def paste(img, mask, centre, color):
    img.alpha_composite(tinted(mask, color), (int(centre[0] - mask.width / 2), int(centre[1] - mask.height / 2)))


def paste_badge(img, size, centre, cell, leak):
    paste(img, badge_mask(size, part="cell"), centre, cell)
    paste(img, badge_mask(size, part="leak"), centre, leak)


def name_mask(size, spacing=0):
    """DRAX, with a line ruled through it, like something on a form."""
    mask = text_mask("DRAX", orbitron(size), spacing)
    y = int(mask.height * 0.56)
    ImageDraw.Draw(mask).rectangle([0, y, mask.width, y + max(2, round(mask.height * 0.07))], fill=0)
    return mask


def noise(w, h, cell):
    small = rng.random((h // cell + 2, w // cell + 2)) * 255
    return np.asarray(Image.fromarray(small.astype(np.uint8)).resize((w, h), Image.BICUBIC)) / 255.0


def worn(img, amount=0.16):
    a = np.asarray(img).astype(np.float32)
    h, w = a.shape[:2]
    keep = np.clip((noise(w, h, 18) * 0.7 + noise(w, h, 5) * 0.3 - amount) * 7.0, 0, 1)
    a[..., 3] *= keep * np.where(rng.random((h, w)) < 0.05, 0.5, 1.0)
    return Image.fromarray(a.astype(np.uint8))


def wordmark():
    img = Image.new("RGBA", (1024, 256), BONE + (0,))
    paste_badge(img, 244, (122, 128), BONE, CHLORINE)
    paste(img, name_mask(150, 14), (620, 92), BONE)
    paste(img, text_mask("INDUSTRIES", orbitron(54, 600), 21), (620, 206), BONE)
    return img


def patch():
    """Where a badge was: metal ground back to bright in its outline, with
    the swirls of the disc in it and a burr of scorch round the edge."""
    size = 512
    mask = badge_mask(size, holes=False)
    swirl = Image.new("L", (size, size), 120)
    d = ImageDraw.Draw(swirl)
    for _ in range(420):
        x, y, r = rng.random() * size, rng.random() * size, 30 + rng.random() * 90
        a = rng.random() * 360
        d.arc([x - r, y - r, x + r, y + r], a, a + 50 + rng.random() * 60, fill=int(90 + rng.random() * 165), width=1 + int(rng.random() * 2))
    metal = np.asarray(swirl.filter(ImageFilter.GaussianBlur(0.7))).astype(np.float32)
    rgba = np.zeros((size, size, 4), np.float32)
    for c, tint in enumerate((0.94, 0.97, 1.0)):
        rgba[..., c] = metal * tint
    core = np.asarray(mask).astype(np.float32) / 255
    scorch = np.asarray(mask.filter(ImageFilter.GaussianBlur(9))).astype(np.float32) / 255
    rgba[..., :3] = rgba[..., :3] * core[..., None] + np.array([26, 20, 16]) * (1 - core[..., None])
    rgba[..., 3] = np.clip(core + scorch * 0.75 * (0.4 + noise(size, size, 9) * 0.8), 0, 1) * 255
    return Image.fromarray(rgba.astype(np.uint8))


def label():
    """Off the side of a cylinder."""
    img = Image.new("RGBA", (512, 384), CHLORINE + (255,))
    d = ImageDraw.Draw(img)
    d.rectangle([14, 14, 497, 369], outline=INK, width=6)
    paste(img, badge_mask(190), (118, 130), INK)
    paste(img, name_mask(76, 6), (344, 82), INK)
    d.text((226, 128), "PRODUCT 41", font=orbitron(34, 800), fill=INK)
    d.text((226, 170), "AEROSOL  /  TRIAL LOT", font=ImageFont.truetype(INTER % "Bold", 20), fill=INK)
    d.rectangle([30, 246, 482, 250], fill=INK)
    for k, line in enumerate(("FOR DEMONSTRATION ONLY", "NOT FOR USE ON CUSTOMERS", "RETURN EMPTIES TO YOUR REPRESENTATIVE")):
        d.text((32, 264 + 32 * k), line, font=ImageFont.truetype(INTER % "ExtraBold", 18), fill=INK)
    return worn(img, 0.1)


def glow_backdrop(w, h, top, bottom):
    ys = np.linspace(0, 1, h)[:, None, None]
    return Image.fromarray(np.broadcast_to(np.array(top) * (1 - ys) + np.array(bottom) * ys, (h, w, 3)).astype(np.uint8)).convert("RGBA")


def advert():
    """Cheerful: a clean sunrise of a badge, a family of pale shapes under it."""
    w, h = 768, 1152
    img = glow_backdrop(w, h, (8, 30, 30), (150, 200, 60))
    d = ImageDraw.Draw(img)
    for k in range(28):
        a = math.pi * (k + 0.5) / 28
        if k % 2:
            far = 1400
            d.polygon([(w / 2, 560), (w / 2 + math.cos(a - 0.05) * far, 560 - math.sin(a - 0.05) * far), (w / 2 + math.cos(a + 0.05) * far, 560 - math.sin(a + 0.05) * far)], fill=(30, 62, 46, 255))
    halo = Image.new("L", (w, h), 0)
    ImageDraw.Draw(halo).ellipse([150, 120, 618, 588], fill=150)
    img.alpha_composite(tinted(halo.filter(ImageFilter.GaussianBlur(70)), CHLORINE))
    paste_badge(img, 400, (w / 2, 350), BONE, CHLORINE)
    # The family, and nobody's faces.
    ground = 920
    for x, tall, wide in ((250, 300, 86), (372, 270, 78), (478, 170, 56), (560, 130, 46)):
        d.ellipse([x - wide * 0.42, ground - tall, x + wide * 0.42, ground - tall + wide * 0.95], fill=BONE)
        d.rounded_rectangle([x - wide / 2, ground - tall + wide, x + wide / 2, ground + 60], wide // 3, fill=BONE)
    d.rectangle([0, ground, w, h], fill=INK)
    d.rectangle([0, ground, w, ground + 8], fill=CHLORINE)
    paste(img, text_mask("BREATHE EASY.", orbitron(66, 800), 2), (w / 2, 978), BONE)
    paste(img, text_mask("WE'VE TESTED IT.", orbitron(46, 600), 2), (w / 2, 1038), CHLORINE)
    paste(img, text_mask("DRAX INDUSTRIES", ImageFont.truetype(INTER % "Bold", 27), 6), (w / 2, 1092), BONE)
    paste(img, text_mask("PROUD SUPPLIERS TO HOUSE TAKAHASHI", ImageFont.truetype(INTER % "Medium", 21), 3), (w / 2, 1124), BONE)
    return img.convert("RGB")


def hiring():
    """PAID TRIALS: the one they put up where people are hungry."""
    w, h = 768, 1152
    img = Image.new("RGBA", (w, h), BONE + (255,))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, w, 250], fill=INK)
    paste_badge(img, 200, (130, 125), BONE, CHLORINE)
    paste(img, name_mask(112, 10), (482, 104), BONE)
    paste(img, text_mask("COMMUNITY HEALTH", orbitron(31, 600), 4), (482, 188), CHLORINE)
    paste(img, text_mask("PAID", orbitron(168), 4), (w / 2, 380), INK)
    paste(img, text_mask("TRIALS", orbitron(150), 2), (w / 2, 530), INK)
    d.rectangle([60, 636, w - 60, 756], fill=CHLORINE)
    paste(img, text_mask("60 KIN A DAY", orbitron(76, 800), 2), (w / 2, 696), INK)
    for k, line in enumerate(("Hivers of every floor welcome.", "No experience needed. No questions asked.", "Bring somebody who can carry you.")):
        d.text((w / 2, 830 + 52 * k), line, font=ImageFont.truetype(INTER % "SemiBold", 33), fill=INK, anchor="mm")
    d.text((w / 2, 1064), "Drax Industries is not responsible for outcomes.", font=ImageFont.truetype(INTER % "Regular", 22), fill=(70, 74, 68), anchor="mm")
    grime = (noise(w, h, 90)[..., None] * 0.22 + 0.78)
    a = np.asarray(img).astype(np.float32)
    a[..., :3] *= grime
    return Image.fromarray(a.astype(np.uint8)).convert("RGB")


def chest():
    """Across one plate of a contractor's chest: the badge over the name."""
    img = Image.new("RGBA", (512, 512), INK + (0,))
    paste_badge(img, 300, (256, 158), INK, (118, 150, 16))
    paste(img, name_mask(112, 8), (256, 372), INK)
    paste(img, text_mask("FIELD ASSURANCE", orbitron(33, 800), 2), (256, 452), INK)
    return worn(img, 0.05)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    tinted(badge_mask(512), BONE).save(OUT / "badge.png")
    both = Image.new("RGBA", (512, 512), BONE + (0,))
    paste_badge(both, 512, (256, 256), BONE, CHLORINE)
    both.save(OUT / "badge_two.png")
    wordmark().save(OUT / "wordmark.png")
    patch().save(OUT / "badge_ground_off.png")
    label().save(OUT / "label.png")
    advert().save(OUT / "advert.jpg", quality=90)
    hiring().save(OUT / "paid_trials.jpg", quality=90)
    chest().save(OUT / "chest.png")


if __name__ == "__main__":
    main()
