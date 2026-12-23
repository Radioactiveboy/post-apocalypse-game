"""Paints the decals for the shop items' icons: the ration bar's wrapper
band, the kaff can's label, the chrono's dial and the data-slate's cracked
screen. Seeded, so a re-run gives the same pictures. Called by render.py.
"""

from __future__ import annotations

import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

from textures import fbm, stain, text_block

FONTS = os.path.join(os.path.dirname(__file__), "..", "..", "..", "assets", "fonts")


def age(img: Image.Image, seed: int, amount: float = 0.28, tint=(150, 120, 80)) -> Image.Image:
    """Fade and grime, the same way the bean can's label is aged."""
    w, h = img.size
    arr = np.asarray(img.convert("RGBA")).astype(np.float32)
    grime = fbm(w, h, seed)
    fade = (1 - amount) + amount * grime[..., None]
    arr[..., :3] = arr[..., :3] * fade + (1 - fade) * np.array(tint)
    return Image.fromarray(arr.clip(0, 255).astype(np.uint8))


def ration_band(path: str) -> None:
    """Olive paper band round the foil: stencilled name and the kcal count."""
    w, h = 1024, 512
    img = Image.new("RGBA", (w, h), (96, 98, 58, 255))
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, w, 40), fill=(60, 58, 34, 255))
    d.rectangle((0, h - 40, w, h), fill=(60, 58, 34, 255))
    d.rectangle((0, 40, w, 52), fill=(180, 150, 70, 255))
    d.rectangle((0, h - 52, w, h - 40), fill=(180, 150, 70, 255))
    name = text_block("RATION", 150, (230, 220, 180, 255), 0.82, 900)
    shadow = text_block("RATION", 150, (40, 38, 20, 255), 0.82, 900)
    img.alpha_composite(shadow, (w // 2 - name.width // 2 + 5, 100 + 5))
    img.alpha_composite(name, (w // 2 - name.width // 2, 100))
    line = text_block("SYNTH-STARCH  //  1200 KCAL", 40, (230, 200, 110, 255), 0.9, 800)
    img.alpha_composite(line, (w // 2 - line.width // 2, 300))
    line = text_block("ISSUE 7-C  -  NOT FOR RESALE", 28, (40, 38, 20, 255), 0.9, 700)
    img.alpha_composite(line, (w // 2 - line.width // 2, 372))
    img = age(img, 41)
    stain(img, 43, 6, (60, 50, 24), 80)
    img.save(path)


def kaff_label(path: str) -> None:
    """2048x640 wrap: black-brown can, a big orange KAFF and a steaming cup."""
    w, h = 2048, 640
    img = Image.new("RGBA", (w, h), (34, 20, 14, 255))
    d = ImageDraw.Draw(img)
    # Orange bands and a hazard tick strip.
    d.rectangle((0, 60, w, 92), fill=(220, 110, 30, 255))
    d.rectangle((0, h - 92, w, h - 60), fill=(220, 110, 30, 255))
    for x in range(0, w, 48):
        d.polygon([(x, h - 60), (x + 24, h - 60), (x + 44, h - 30), (x + 20, h - 30)], fill=(200, 160, 40, 255))
    for cx in (520, 1540):
        name = text_block("KAFF", 230, (245, 150, 45, 255), 0.78, 900)
        shadow = text_block("KAFF", 230, (10, 5, 3, 255), 0.78, 900)
        img.alpha_composite(shadow, (cx - name.width // 2 + 8, 140 + 8))
        img.alpha_composite(name, (cx - name.width // 2, 140))
        line = text_block("BLACK  -  STRONG  -  DUTIFUL", 34, (236, 220, 190, 255), 0.9, 700)
        img.alpha_composite(line, (cx - line.width // 2, 420))
        # A cup.
        d.rounded_rectangle((cx - 60, 476, cx + 60, 540), 10, fill=(236, 220, 190, 255))
        d.arc((cx + 46, 486, cx + 86, 526), -90, 90, fill=(236, 220, 190, 255), width=10)
    line = text_block("WESLAND VENDING CO.  //  CAFFEINE 400MG", 26, (200, 120, 50, 255), 0.9, 700)
    img.alpha_composite(line, (980 - line.width // 2, 18))
    img = age(img, 51, 0.2, (90, 60, 40))
    # Scuffs through to bare aluminium.
    arr = np.asarray(img).astype(np.float32)
    scuff = fbm(w, h, 57)
    bare = np.clip((scuff - 0.74) * 12, 0, 1)[..., None]
    arr[..., :3] = arr[..., :3] * (1 - bare) + bare * np.array([170, 168, 160])
    Image.fromarray(arr.clip(0, 255).astype(np.uint8)).save(path)


def brush_text(words: str, size: int, colour) -> Image.Image:
    """Japanese in the Baseline Boozer's own fonts (tools/ui/boozer_fonts.py),
    which only hold the characters its scripts use."""
    font = ImageFont.truetype(os.path.join(FONTS, "YujiBoku-Boozer.ttf"), size)
    left, top, right, bottom = font.getbbox(words)
    img = Image.new("RGBA", (right - left + 8, bottom - top + 8), (0, 0, 0, 0))
    ImageDraw.Draw(img).text((4 - left, 4 - top), words, font=font, fill=colour, stroke_width=2, stroke_fill=colour)
    return img


def draft_label(path: str) -> None:
    """1600x640 wrap: black paper, a red sun and the bar's zero line."""
    w, h = 1600, 640
    cream = (226, 212, 176, 255)
    img = Image.new("RGBA", (w, h), (26, 22, 24, 255))
    d = ImageDraw.Draw(img)
    for y in (22, h - 34):
        d.rectangle((0, y, w, y + 12), fill=(176, 30, 20, 255))
    for cx in (400, 1200):
        d.ellipse((cx - 190, 60, cx + 190, 440), fill=(176, 30, 20, 255))
        t = brush_text("零", 300, cream)
        img.alpha_composite(t, (cx - t.width // 2, 250 - t.height // 2))
        # The survey mark the bar's named after.
        d.rectangle((cx - 300, 452, cx + 300, 460), fill=cream)
        t = text_block("BASELINE", 84, cream, 0.8, 900)
        img.alpha_composite(t, (cx - t.width // 2, 474))
    age(img, 61, 0.3, (96, 66, 36)).save(path)


def shochu_label(path: str) -> None:
    """1200x420 strip: rough paper, brushed by hand, over a hazard edge."""
    w, h = 1200, 420
    img = Image.new("RGBA", (w, h), (206, 194, 164, 255))
    d = ImageDraw.Draw(img)
    for x in range(-h, w, 90):
        d.polygon([(x, 0), (x + 45, 0), (x + 105, 60), (x + 60, 60)], fill=(26, 24, 22, 255))
    d.rectangle((0, 60, w, 70), fill=(26, 24, 22, 255))
    for cx in (300, 900):
        t = brush_text("焼酎", 210, (30, 24, 22, 255))
        img.alpha_composite(t, (cx - t.width // 2, 195 - t.height // 2))
        t = text_block("NOT FOR ENGINES", 38, (150, 26, 16, 255), 0.9, 700)
        img.alpha_composite(t, (cx - t.width // 2, 335))
    age(img, 67, 0.4, (80, 56, 34)).save(path)


def chrono_dial(path: str) -> None:
    """Cream dial gone yellow: numerals, minute track, hands at ten to two."""
    s = 1024
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = s / 2
    d.ellipse((0, 0, s - 1, s - 1), fill=(222, 206, 160, 255))
    d.ellipse((40, 40, s - 41, s - 41), outline=(70, 56, 36, 255), width=6)
    for i in range(60):
        a = i / 60 * math.tau
        r0 = 440 if i % 5 else 410
        d.line((c + math.sin(a) * r0, c - math.cos(a) * r0, c + math.sin(a) * 470, c - math.cos(a) * 470), fill=(50, 40, 28, 255), width=10 if i % 5 == 0 else 4)
    for n in range(1, 13):
        a = n / 12 * math.tau
        t = text_block(str(n), 80, (40, 32, 22, 255), 0.85, 800)
        img.alpha_composite(t, (int(c + math.sin(a) * 340 - t.width / 2), int(c - math.cos(a) * 340 - t.height / 2)))
    brand = text_block("DAGBORE", 40, (110, 30, 24, 255), 0.9, 800)
    img.alpha_composite(brand, (int(c - brand.width / 2), 300))
    sub = text_block("SHIFT-GRADE", 26, (70, 56, 36, 255), 0.9, 700)
    img.alpha_composite(sub, (int(c - sub.width / 2), 640))
    # Hands.
    for angle, length, width in ((-60, 260, 22), (60, 380, 14)):
        a = math.radians(angle)
        d.line((c, c, c + math.sin(a) * length, c - math.cos(a) * length), fill=(24, 20, 16, 255), width=width)
    a = math.radians(160)
    d.line((c - math.sin(a) * 80, c + math.cos(a) * 80, c + math.sin(a) * 420, c - math.cos(a) * 420), fill=(170, 30, 24, 255), width=5)
    d.ellipse((c - 24, c - 24, c + 24, c + 24), fill=(24, 20, 16, 255))
    img = age(img, 61, 0.35, (150, 110, 50))
    mask = Image.new("L", (s, s), 0)
    ImageDraw.Draw(mask).ellipse((0, 0, s - 1, s - 1), fill=255)
    img.putalpha(mask)
    img.save(path)


def slate_screen(path: str, crack_path: str) -> None:
    """A dead-green lock screen, and a separate crack map (white lines)."""
    w, h = 1024, 640
    img = Image.new("RGB", (w, h), (8, 28, 18))
    d = ImageDraw.Draw(img)
    for y in range(0, h, 4):
        d.line((0, y, w, y), fill=(6, 22, 14))
    green = (90, 255, 140)
    t = text_block("ADMINISTRATUM SLATE 4/B", 36, green + (255,), 0.9, 700)
    img.paste(t, (60, 50), t)
    t = text_block("LOCKED", 130, green + (255,), 0.85, 900)
    img.paste(t, (w // 2 - t.width // 2, 200), t)
    t = text_block("OWNER: H. VASK  /  HAB 15-0412", 30, (60, 190, 100, 255), 0.9, 600)
    img.paste(t, (w // 2 - t.width // 2, 380), t)
    d.rectangle((w // 2 - 200, 460, w // 2 + 200, 500), outline=green, width=3)
    d.text((w // 2 - 186, 466), "", fill=green)
    t = text_block("ENTER CODE  _ _ _ _", 26, (60, 190, 100, 255), 0.9, 600)
    img.paste(t, (w // 2 - t.width // 2, 468), t)
    img = img.filter(ImageFilter.GaussianBlur(0.8))
    glow = img.filter(ImageFilter.GaussianBlur(10))
    img = Image.blend(img, glow, 0.35)
    # Cracks: a spider from an impact near the corner.
    crack = Image.new("L", (w, h), 0)
    cd = ImageDraw.Draw(crack)
    rng = random.Random(5)
    ox, oy = 780, 170
    for k in range(11):
        a = rng.uniform(0, math.tau)
        x, y = ox, oy
        for step in range(rng.randint(6, 14)):
            a += rng.uniform(-0.4, 0.4)
            nx, ny = x + math.cos(a) * rng.uniform(30, 70), y + math.sin(a) * rng.uniform(30, 70)
            cd.line((x, y, nx, ny), fill=255, width=rng.choice((2, 3, 4)))
            x, y = nx, ny
    for r in (30, 60, 95):
        cd.ellipse((ox - r, oy - r * 0.8, ox + r, oy + r * 0.8), outline=200, width=2)
    crack = crack.filter(ImageFilter.GaussianBlur(0.7))
    arr = np.asarray(img).astype(np.float32)
    cr = np.asarray(crack, np.float32)[..., None] / 255.0
    arr = arr * (1 - cr * 0.6) + cr * 0.6 * np.array([200, 230, 210])
    Image.fromarray(arr.clip(0, 255).astype(np.uint8)).save(path)
    crack.save(crack_path)


def kronos_label(path: str) -> None:
    """1024x1600 wrap round the Kronos injector's barrel: x runs along the
    barrel (needle end on the right), y round it. Corp-issue black with a
    hazard band at the needle end, the amber KRONOS mark twice round, dosage small print, and a crown
    the Kings have scratched through the paint."""
    w, h = 1024, 1600
    img = Image.new("RGBA", (w, h), (22, 20, 18, 255))
    d = ImageDraw.Draw(img)
    # Hazard band at the needle end (x = w), amber rules either side.
    for y in range(-60, h, 56):
        d.polygon([(w, y), (w, y + 28), (w - 70, y + 58), (w - 70, y + 30)], fill=(232, 160, 40, 255))
    d.rectangle((w - 82, 0, w - 70, h), fill=(18, 16, 14, 255))
    d.rectangle((w - 106, 0, w - 96, h), fill=(232, 150, 40, 255))
    d.rectangle((18, 0, 30, h), fill=(232, 150, 40, 255))
    for cy in (400, 1200):
        name = text_block("KRONOS", 210, (255, 170, 52, 255), 0.8, 900)
        glow = name.filter(ImageFilter.GaussianBlur(10))
        x = 30 + (w - 160 - name.width) // 2
        img.alpha_composite(glow, (x, cy - name.height // 2 - 50))
        img.alpha_composite(name, (x, cy - name.height // 2 - 50))
        line = text_block("COMBAT STIM  //  40 MG  //  ONE DOSE", 40, (226, 214, 190, 255), 0.9, 700)
        img.alpha_composite(line, (30 + (w - 160 - line.width) // 2, cy + 90))
        line = text_block("CORP. MINING DIV.  -  NOT FOR CIVILIAN ISSUE", 28, (170, 150, 120, 255), 0.9, 600)
        img.alpha_composite(line, (30 + (w - 160 - line.width) // 2, cy + 150))
    img = age(img, 83, 0.22, (70, 52, 30))
    # A crown gouged through to the brass, round the back.
    scratch = ImageDraw.Draw(img)
    cx, cy = 460, 800
    pts = [(cx - 110, cy + 60), (cx - 125, cy - 50), (cx - 55, cy + 5), (cx, cy - 90), (cx + 55, cy + 5), (cx + 125, cy - 50), (cx + 110, cy + 60), (cx - 110, cy + 60)]
    scratch.line(pts, fill=(205, 160, 80, 255), width=11, joint="curve")
    scratch.line([(cx - 115, cy + 88), (cx + 115, cy + 88)], fill=(205, 160, 80, 255), width=10)
    arr = np.asarray(img).astype(np.float32)
    scuff = fbm(w, h, 89)
    bare = np.clip((scuff - 0.76) * 10, 0, 1)[..., None]
    arr[..., :3] = arr[..., :3] * (1 - bare) + bare * np.array([190, 150, 80])
    Image.fromarray(arr.clip(0, 255).astype(np.uint8)).save(path)


def dues_slip(path: str) -> None:
    """A tally slip tucked under the cash box's lid: three weeks' dues,
    crossed off, KINGS in red at the bottom."""
    w, h = 512, 640
    img = Image.new("RGBA", (w, h), (214, 204, 176, 255))
    d = ImageDraw.Draw(img)
    for i, line in enumerate(["WK 41   -  20", "WK 42   -  20", "WK 43   -  20", "", "OWED    -  60"]):
        if line:
            t = text_block(line, 44, (40, 36, 60, 255), 0.85, 600)
            img.alpha_composite(t, (40, 60 + i * 80))
    d.line([(30, 380), (480, 380)], fill=(40, 36, 60, 255), width=4)
    t = text_block("KINGS", 96, (150, 20, 16, 255), 0.85, 900)
    img.alpha_composite(t, (w // 2 - t.width // 2, 460))
    img = age(img, 97, 0.35, (120, 95, 60))
    img.save(path)


def make_all(out_dir: str) -> dict:
    os.makedirs(out_dir, exist_ok=True)
    paths = {
        "ration_band": os.path.join(out_dir, "ration_band.png"),
        "kaff_label": os.path.join(out_dir, "kaff_label.png"),
        "draft_label": os.path.join(out_dir, "draft_label.png"),
        "shochu_label": os.path.join(out_dir, "shochu_label.png"),
        "chrono_dial": os.path.join(out_dir, "chrono_dial.png"),
        "slate_screen": os.path.join(out_dir, "slate_screen.png"),
        "slate_crack": os.path.join(out_dir, "slate_crack.png"),
        "kronos_label": os.path.join(out_dir, "kronos_label.png"),
        "dues_slip": os.path.join(out_dir, "dues_slip.png"),
    }
    ration_band(paths["ration_band"])
    kaff_label(paths["kaff_label"])
    draft_label(paths["draft_label"])
    shochu_label(paths["shochu_label"])
    chrono_dial(paths["chrono_dial"])
    slate_screen(paths["slate_screen"], paths["slate_crack"])
    kronos_label(paths["kronos_label"])
    dues_slip(paths["dues_slip"])
    return paths


if __name__ == "__main__":
    print(make_all("/tmp/item-tex"))
