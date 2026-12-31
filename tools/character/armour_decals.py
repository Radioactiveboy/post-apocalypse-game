"""Paints the markings on the Wesland and RuneTech security armour, and on
Jakob's (SecurityArmour):
stencilled, worn paint with transparent surroundings, so the plates show
through. Writes PNGs to assets/characters/armour/.

    python3 tools/character/armour_decals.py [name ...]
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "world"))
import boyz_mark  # noqa: E402

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "characters", "armour")
FONT = "/usr/share/fonts/opentype/inter/Inter-ExtraBold.otf"
INK = (22, 20, 19)
HAZARD = (236, 178, 22)
rng = np.random.default_rng(449)


def font(size):
    return ImageFont.truetype(FONT, size)


def stencil_text(draw, xy, text, size, fill, squash=0.78, anchor="mm"):
    """Condensed stencil lettering: each glyph drawn squashed, with a bridge
    gap cut down its middle like a sprayed stencil."""
    f = font(size)
    widths = [f.getbbox(ch)[2] - f.getbbox(ch)[0] for ch in text]
    spacing = size * 0.08
    total = sum(w * squash for w in widths) + spacing * (len(text) - 1)
    x = xy[0] - total / 2 if anchor == "mm" else xy[0]
    layer = Image.new("L", draw.im.size, 0)
    for ch, w in zip(text, widths):
        glyph = Image.new("L", (int(w + size), int(size * 1.4)), 0)
        ImageDraw.Draw(glyph).text((size * 0.5 - f.getbbox(ch)[0], size * 0.7), ch, font=f, fill=255, anchor="lm")
        glyph = glyph.resize((max(1, int(glyph.width * squash)), glyph.height), Image.LANCZOS)
        if ch not in " -":
            gx = int(glyph.width / 2)
            cut = max(2, size // 22)
            ImageDraw.Draw(glyph).rectangle([gx - cut // 2, size * 0.35, gx + cut // 2, size * 0.42], fill=0)
            ImageDraw.Draw(glyph).rectangle([gx - cut // 2, size * 0.98, gx + cut // 2, size * 1.05], fill=0)
        layer.paste(255, (int(x - size * 0.5 * squash), int(xy[1] - size * 0.7)), glyph)
        x += w * squash + spacing
    draw.bitmap((0, 0), layer, fill=fill)


def emblem(draw, cx, cy, r, fill):
    """Wesland's mark: a cog ring round a chevroned W."""
    teeth = 12
    points = []
    for i in range(teeth * 4):
        a = i / (teeth * 4) * math.tau
        rr = r if (i // 2) % 2 == 0 else r * 0.86
        points.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    draw.polygon(points, fill=fill)
    draw.ellipse([cx - r * 0.7, cy - r * 0.7, cx + r * 0.7, cy + r * 0.7], fill=(0, 0, 0, 0))
    w = r * 0.55
    draw.line([(cx - w, cy - w * 0.6), (cx - w * 0.45, cy + w * 0.7), (cx, cy - w * 0.1), (cx + w * 0.45, cy + w * 0.7), (cx + w, cy - w * 0.6)],
              fill=fill, width=max(3, int(r * 0.17)), joint="curve")


def hazard_band(img, box):
    x0, y0, x1, y1 = box
    band = Image.new("RGBA", (x1 - x0, y1 - y0), HAZARD + (255,))
    d = ImageDraw.Draw(band)
    h = y1 - y0
    for x in range(-h, x1 - x0 + h, int(h * 1.1)):
        d.polygon([(x, h), (x + h * 0.55, h), (x + h * 1.1, 0), (x + h * 0.55, 0)], fill=INK + (255,))
    img.alpha_composite(band, (x0, y0))


def weather(img, wear=0.35, grain=3.0):
    """Eats the paint: blotchy scuffs and fine scratches through the alpha."""
    w, h = img.size
    a = np.asarray(img).astype(np.float32)
    noise = rng.random((h // 24 + 2, w // 24 + 2)).astype(np.float32)
    blotch = np.asarray(Image.fromarray((noise * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC).filter(ImageFilter.GaussianBlur(grain))) / 255.0
    fine = rng.random((h, w)).astype(np.float32)
    keep = np.clip((blotch - wear) * 6.0, 0.0, 1.0) * np.where(fine < 0.06, 0.4, 1.0)
    scratches = Image.new("L", (w, h), 0)
    sd = ImageDraw.Draw(scratches)
    for _ in range(14):
        x, y = rng.random() * w, rng.random() * h
        ang = rng.normal(0.3, 0.4)
        ln = rng.random() * w * 0.25
        sd.line([(x, y), (x + math.cos(ang) * ln, y + math.sin(ang) * ln)], fill=255, width=1)
    keep *= 1.0 - np.asarray(scratches) / 255.0 * 0.9
    a[..., 3] *= keep
    return Image.fromarray(a.astype(np.uint8))


def chest():
    img = Image.new("RGBA", (1024, 512), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    emblem(d, 140, 200, 100, INK + (235,))
    stencil_text(d, (625, 175), "WESLAND", 160, INK + (235,))
    stencil_text(d, (625, 300), "SECURITY  449", 64, INK + (225,), squash=0.9)
    hazard_band(img, (60, 390, 964, 450))
    return weather(img, 0.14)


def pauldron_number():
    img = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([40, 110, 472, 402], outline=INK + (230,), width=16)
    stencil_text(d, (256, 262), "449", 190, INK + (235,))
    return weather(img, 0.15)


def pauldron_emblem():
    img = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    emblem(ImageDraw.Draw(img), 256, 256, 200, INK + (235,))
    return weather(img, 0.15)


LIME = (158, 226, 40)
PALE = (206, 214, 200)
RAIDO = [((0.22, 1.0), (0.22, 0.0)), ((0.22, 0.0), (0.75, 0.24)), ((0.75, 0.24), (0.22, 0.5)), ((0.22, 0.5), (0.8, 1.0))]


def rune(draw, cx, cy, size, fill, width):
    """RuneTech's mark, as on its goods (tools/weapons/runetech.py)."""
    for a, b in RAIDO:
        draw.line([(cx + (a[0] - 0.5) * size * 0.8, cy + (a[1] - 0.5) * size), (cx + (b[0] - 0.5) * size * 0.8, cy + (b[1] - 0.5) * size)], fill=fill, width=width)
        for x, y in (a, b):
            px, py = cx + (x - 0.5) * size * 0.8, cy + (y - 0.5) * size
            draw.ellipse([px - width / 2, py - width / 2, px + width / 2, py + width / 2], fill=fill)


def runetech_chest():
    img = Image.new("RGBA", (1024, 512), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    rune(d, 140, 200, 210, LIME + (245,), 34)
    stencil_text(d, (630, 165), "RUNETECH", 138, PALE + (240,))
    stencil_text(d, (630, 285), "DOOR STAFF", 72, LIME + (235,), squash=0.9)
    d.rectangle([60, 400, 964, 424], fill=LIME + (240,))
    return weather(img, 0.1)


def runetech_pauldron():
    img = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([60, 60, 452, 452], outline=LIME + (235,), width=18)
    rune(d, 256, 256, 280, LIME + (245,), 44)
    return weather(img, 0.1)


def jakob_chest():
    img = Image.new("RGBA", (512, 512), (186, 180, 154, 0))
    img.putalpha(boyz_mark.mask((512, 512), 256, 250, 225).point(lambda v: int(v * .95)))
    return weather(img, 0.2)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name, make in [("chest", chest), ("pauldron_number", pauldron_number), ("pauldron_emblem", pauldron_emblem), ("runetech_chest", runetech_chest), ("runetech_pauldron", runetech_pauldron), ("jakob_chest", jakob_chest)]:
        if sys.argv[1:] and name not in sys.argv[1:]:
            continue
        make().save(os.path.join(OUT, f"decal_{name}.png"))
        print("wrote", name)
