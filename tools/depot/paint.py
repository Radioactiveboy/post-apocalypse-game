#!/usr/bin/env python3
"""Paints the signs, posters, stencils, chalk and patched cloth of Ration
Depot 7 (scripts/depot/) into assets/depot/. The lettering is baked in, so
the game needs no more Japanese characters in its fonts.

Dela Gothic One and Yuji Boku are under the SIL Open Font License; get the
full .ttf files from https://github.com/google/fonts (ofl/delagothicone and
ofl/yujiboku).

    pip install pillow numpy
    python3 tools/depot/paint.py DelaGothicOne-Regular.ttf YujiBoku-Regular.ttf [name ...]
"""
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = Path(__file__).resolve().parents[2] / "assets" / "depot"
BLOCK, BRUSH = sys.argv[1:3]

CREAM = (205, 192, 158)
INK = (34, 28, 26)
RED = (150, 38, 26)
ORANGE = (196, 104, 34)
TEAL = (38, 88, 86)
RUST = (74, 38, 20)


def font(size, brush=False):
    return ImageFont.truetype(BRUSH if brush else BLOCK, size)


def noise(size, cell, octaves=3):
    """Smooth lumps from 0 to 1, `cell` pixels across, as a float array."""
    w, h = size
    total = np.zeros((h, w), np.float32)
    weight = 0.0
    for o in range(octaves):
        c = max(cell / 2 ** o, 1)
        small = np.random.rand(max(2, int(h / c) + 2), max(2, int(w / c) + 2)).astype(np.float32)
        total += np.asarray(Image.fromarray(small).resize((w, h), Image.BICUBIC)) * 0.5 ** o
        weight += 0.5 ** o
    return np.clip(total / weight, 0, 1)


def mask(array):
    return Image.fromarray((np.clip(array, 0, 1) * 255).astype(np.uint8))


def text(draw, at, words, size, fill, brush=False, anchor="mm"):
    draw.text(at, words, font=font(size, brush), fill=fill, anchor=anchor)


def down(draw, x, top, words, size, fill, brush=False, gap=1.04):
    """Lettering read downward, centred on x."""
    for i, letter in enumerate(words):
        text(draw, (x, top + size * gap * (i + 0.5)), letter, size, fill, brush)


def wear(image, chips=0.3, dirt=0.5, edge=0.0):
    """Paint chipped to rust, then grime, heaviest at the foot."""
    w, h = image.size
    lumps = noise(image.size, 90, 5)
    if edge:
        y, x = np.mgrid[0:h, 0:w]
        rim = np.minimum(np.minimum(x, w - x), np.minimum(y, h - y)) / edge
        lumps = lumps + 0.24 * np.clip(1 - rim, 0, 1)
    gone = np.clip((lumps - (1 - chips)) * 22, 0, 1)
    halo = np.clip((lumps - (1 - chips) + 0.05) * 14, 0, 1) * 0.55
    image = Image.composite(Image.new("RGB", image.size, (116, 66, 32)), image, mask(halo))
    rust = np.stack([noise(image.size, 12) * 0.7 + 0.45] * 3, 2) * np.array(RUST)
    image = Image.composite(Image.fromarray(np.clip(rust, 0, 255).astype(np.uint8)), image, mask(gone))
    fall = np.linspace(0.55, 1.0, h, dtype=np.float32)[:, None]
    shade = 1 - dirt * noise(image.size, 160, 4) * fall
    streak = np.asarray(Image.fromarray(np.random.rand(1, max(2, w // 9)).astype(np.float32)).resize((w, 1), Image.BICUBIC))
    shade = shade * (1 - dirt * 0.4 * np.clip(streak - 0.6, 0, 1) * fall)
    return Image.fromarray(np.clip(np.asarray(image, np.float32) * shade[..., None], 0, 255).astype(np.uint8))


def paper(image, folds=True):
    """Old print: creased, sun-bleached and damp at the bottom."""
    w, h = image.size
    a = np.asarray(image, np.float32)
    a = a * 0.86 + np.array((150, 134, 100)) * 0.14
    a = a * (0.72 + 0.4 * noise(image.size, 120, 4))[..., None]
    if folds:
        for k in (1, 2):
            y = int(h * k / 3)
            a[y - 1:y + 1] *= 1.22
            a[y + 1:y + 3] *= 0.72
        a[:, w // 2 - 1:w // 2 + 1] *= 1.18
        a[:, w // 2 + 1:w // 2 + 3] *= 0.76
    image = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    return image


def torn(image, bite=26):
    """Ragged edges and a corner gone."""
    w, h = image.size
    y, x = np.mgrid[0:h, 0:w]
    rag = noise(image.size, 34, 4) * bite
    keep = (np.minimum(np.minimum(x, w - x), np.minimum(y, h - y)) > rag * 0.7)
    keep &= (x + (h - y) * 0.9) > bite * 3 + rag * 2
    image = image.convert("RGBA")
    image.putalpha(mask(keep.astype(np.float32)).filter(ImageFilter.GaussianBlur(0.7)))
    return image


def painted(size, draw_on, colour, gaps=0.35, soft=0.8):
    """One colour of paint or chalk on nothing, worn thin."""
    layer = Image.new("L", size, 0)
    draw_on(ImageDraw.Draw(layer))
    a = np.asarray(layer.filter(ImageFilter.GaussianBlur(soft)), np.float32) / 255
    a = a * np.clip((noise(size, 46, 5) - gaps) * 6, 0, 1)
    out = Image.new("RGBA", size, colour + (0,))
    out.putalpha(mask(a))
    return out


def bowl(draw, x, y, r, fill, rim, rice=None):
    """A rice bowl, heaped."""
    if rice:
        draw.pieslice((x - r * 0.82, y - r * 0.72, x + r * 0.82, y + r * 0.72), 180, 360, fill=rice)
    draw.pieslice((x - r, y - r, x + r, y + r), 0, 180, fill=fill)
    draw.rectangle((x - r * 0.42, y + r * 0.86, x + r * 0.42, y + r * 1.12), fill=fill)
    draw.rounded_rectangle((x - r * 1.06, y - r * 0.07, x + r * 1.06, y + r * 0.07), r * 0.07, fill=rim)


def person(draw, x, foot, tall, fill):
    """Somebody in a queue, from behind."""
    r = tall * 0.105
    draw.ellipse((x - r, foot - tall, x + r, foot - tall + r * 2.1), fill=fill)
    draw.rounded_rectangle((x - r * 1.75, foot - tall + r * 2.3, x + r * 1.75, foot - tall * 0.38), r * 0.9, fill=fill)
    draw.rectangle((x - r * 1.3, foot - tall * 0.45, x - r * 0.15, foot), fill=fill)
    draw.rectangle((x + r * 0.15, foot - tall * 0.45, x + r * 1.3, foot), fill=fill)


# --- What there is ----------------------------------------------------------------

def sign():
    w, h = 2048, 352
    im = Image.new("RGB", (w, h), CREAM)
    d = ImageDraw.Draw(im)
    d.rectangle((0, h - 62, w, h), fill=ORANGE)
    d.rectangle((0, h - 74, w, h - 68), fill=RED)
    d.rectangle((0, 0, w, 14), fill=RED)
    d.ellipse((46, 22, 300, 276), fill=RED)
    d.ellipse((60, 36, 286, 262), outline=CREAM, width=7)
    bowl(d, 173, 142, 74, CREAM, CREAM, CREAM)
    d.rectangle((92, 136, 254, 142), fill=RED)
    text(d, (173, 178), "7", 74, RED)
    for i, letter in enumerate("第七配給所"):
        text(d, (470 + i * 262, 143), letter, 236, INK)
    down(d, 1790, 28, "定時", 100, RED)
    down(d, 1920, 28, "配給", 100, RED)
    text(d, (1024, h - 32), "RATION  DEPOT  7      ONE BOOK  ·  ONE BOWL", 44, CREAM)
    return wear(im, 0.33, 0.55, 46)


def blade():
    """The lit sign that sticks out into the concourse."""
    w, h = 256, 768
    im = Image.new("RGB", (w, h), (232, 206, 150))
    d = ImageDraw.Draw(im)
    d.rectangle((10, 10, w - 10, h - 10), outline=RED, width=10)
    down(d, 128, 40, "配給", 196, RED)
    bowl(d, 128, 556, 78, RED, RED, INK)
    text(d, (128, 700), "7", 88, INK)
    return wear(im, 0.24, 0.4)


def poster_bowl():
    w, h = 512, 768
    im = Image.new("RGB", (w, h), ORANGE)
    d = ImageDraw.Draw(im)
    for i in range(0, 32, 2):
        a, b = (math.tau * k / 32 for k in (i, i + 1))
        d.polygon([(256, 400), (256 + 900 * math.cos(a), 400 + 900 * math.sin(a)), (256 + 900 * math.cos(b), 400 + 900 * math.sin(b))], fill=(212, 132, 52))
    bowl(d, 256, 420, 150, TEAL, CREAM, (232, 226, 206))
    text(d, (256, 495), "七", 100, CREAM)
    text(d, (256, 112), "一人一椀", 116, INK)
    d.rectangle((0, 640, w, h), fill=INK)
    text(d, (256, 684), "ONE BOOK", 50, CREAM)
    text(d, (256, 734), "ONE BOWL", 50, ORANGE)
    return paper(im)


def poster_queue():
    w, h = 512, 768
    im = Image.new("RGB", (w, h), CREAM)
    d = ImageDraw.Draw(im)
    d.ellipse((96, 150, 416, 470), fill=RED)
    for i in range(7):
        person(d, 58 + i * 66, 590, 232 - (i % 3) * 13, INK if i != 4 else TEAL)
    d.rectangle((0, 590, w, 604), fill=ORANGE)
    text(d, (256, 82), "列を守れ", 114, INK)
    d.rectangle((0, 640, w, h), fill=TEAL)
    text(d, (256, 682), "KEEP YOUR PLACE", 38, CREAM)
    text(d, (256, 732), "AND IT WILL KEEP YOU", 31, CREAM)
    return paper(im)


def poster_thanks():
    w, h = 512, 768
    im = Image.new("RGB", (w, h), TEAL)
    d = ImageDraw.Draw(im)
    d.rectangle((22, 22, w - 22, h - 22), outline=CREAM, width=6)
    down(d, 402, 52, "感謝して", 122, CREAM)
    down(d, 268, 170, "食べよ", 122, ORANGE)
    bowl(d, 134, 470, 84, RED, CREAM, (232, 226, 206))
    for k in range(3):
        pts = [(92 + k * 42 + 10 * math.sin(t / 7.0 + k), 396 - t * 2.4) for t in range(48)]
        d.line(pts, fill=CREAM, width=7, joint="curve")
    text(d, (256, 640), "BE GRATEFUL", 46, CREAM)
    text(d, (256, 700), "IT WAS SOMEBODY'S", 30, CREAM)
    return paper(im)


def notice():
    w, h = 512, 400
    im = Image.new("RGB", (w, h), (186, 176, 146))
    d = ImageDraw.Draw(im)
    d.rectangle((26, 24, w - 26, 92), fill=RED)
    text(d, (256, 58), "告示  NOTICE", 46, (214, 204, 176))
    for i, line in enumerate(["RATION DEPOT 7 IS CLOSED", "UNTIL FURTHER NOTICE.", "QUEUEING OUTSIDE", "IS PROHIBITED."]):
        text(d, (256, 136 + i * 46), line, 26 if i < 2 else 33, INK)
    text(d, (180, 350), "当分の間休業", 42, INK, True)
    d.ellipse((392, 304, 470, 382), outline=RED, width=6)
    text(d, (431, 343), "印", 44, RED, True)
    return torn(paper(im), 22)


def people():
    """The bedsheet they've hung out front: 空き家ではない, it isn't empty."""
    w, h = 1024, 384
    sheet = Image.new("RGB", (w, h), (176, 166, 142))
    a = np.asarray(sheet, np.float32) * (0.66 + 0.44 * noise((w, h), 190, 4))[..., None]
    sheet = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    layer = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(layer)
    for i, letter in enumerate("空き家ではない"):
        text(d, (90 + i * 141, 132 + random.randint(-9, 9)), letter, 138 + random.randint(-8, 10), 255, True)
    text(d, (512, 288), "PEOPLE LIVE HERE", 82, 255, True)
    # The paint ran.
    for _ in range(16):
        x, y = random.randint(40, 980), random.randint(150, 215)
        d.line((x, y, x + random.randint(-2, 2), y + random.randint(20, 90)), fill=225, width=random.randint(3, 6))
    ink = np.asarray(layer.filter(ImageFilter.GaussianBlur(1)), np.float32) / 255 * np.clip((noise((w, h), 30, 4) - 0.2) * 5, 0, 1)
    sheet = Image.composite(Image.new("RGB", (w, h), (112, 24, 16)), sheet, mask(ink))
    return torn(sheet, 12)


def hatches():
    w, h = 1536, 256
    im = Image.new("RGB", (w, h), TEAL)
    d = ImageDraw.Draw(im)
    for i, (kanji, says) in enumerate([("一番", "BOOKS"), ("二番", "RATIONS"), ("三番", "QUERIES")]):
        x = i * 512
        d.rectangle((x + 14, 14, x + 498, 242), outline=CREAM, width=6)
        d.ellipse((x + 34, 42, x + 206, 214), fill=CREAM)
        text(d, (x + 120, 128), str(i + 1), 132, TEAL)
        text(d, (x + 352, 96), kanji, 116, CREAM)
        text(d, (x + 352, 196), says, 46, ORANGE)
    return wear(im, 0.3, 0.5)


def serving():
    w, h = 768, 320
    im = Image.new("RGB", (w, h), (30, 29, 27))
    d = ImageDraw.Draw(im)
    text(d, (384, 44), "只今の番号   NOW SERVING", 42, ORANGE)
    for i, digit in enumerate("0417"):
        x = 118 + i * 136
        d.rounded_rectangle((x, 84, x + 124, 296), 10, fill=(12, 12, 12))
        text(d, (x + 62, 188), digit, 168, (214, 204, 170))
        d.rectangle((x, 188, x + 124, 193), fill=(0, 0, 0))
    return wear(im, 0.24, 0.45)


def queue():
    """The line you stood in: a yellow stripe, a place every step."""
    w, h = 2048, 384

    def draw_on(d):
        d.rectangle((0, 24, w, 46), fill=255)
        d.rectangle((0, h - 46, w, h - 24), fill=255)
        for i in range(6):
            x = 170 + i * 342
            d.ellipse((x - 92, h / 2 - 92, x + 92, h / 2 + 92), outline=255, width=13)
            number = Image.new("L", (150, 150), 0)
            text(ImageDraw.Draw(number), (75, 75), str(i + 1), 112, 255)
            d.bitmap((int(x - 75), int(h / 2 - 75)), number.rotate(90), fill=255)
            for side in (-1, 1):
                y = h / 2 + side * 42
                d.ellipse((x + 118, y - 20, x + 186, y + 20), fill=255)
                d.ellipse((x + 192, y - 16, x + 224, y + 16), fill=255)
    return painted((w, h), draw_on, (190, 140, 30), 0.4)


def queue_here():
    def draw_on(d):
        text(d, (256, 90), "ここに並ぶ", 92, 255)
        text(d, (256, 188), "QUEUE HERE", 54, 255)
    return painted((512, 256), draw_on, (190, 140, 30), 0.36)


def stencil():
    def draw_on(d):
        d.rectangle((14, 14, 498, 242), outline=255, width=9)
        text(d, (256, 92), "配給品", 122, 255)
        text(d, (256, 196), "DEPOT 7 - RATIONS", 42, 255)
        # Stencils need bridges.
        for x in range(60, 512, 74):
            d.rectangle((x, 24, x + 5, 232), fill=0)
    return painted((512, 256), draw_on, (214, 204, 176), 0.34)


def wobbly(d, points, width, close=False):
    if close:
        points = points + points[:1]
    out = []
    for (ax, ay), (bx, by) in zip(points, points[1:]):
        for k in range(8):
            t = k / 8
            out.append((ax + (bx - ax) * t + random.uniform(-2.2, 2.2), ay + (by - ay) * t + random.uniform(-2.2, 2.2)))
    d.line(out + [points[-1]], fill=255, width=width, joint="curve")


def ring(x, y, rx, ry, n=18, start=0.0, turn=math.tau):
    return [(x + rx * math.cos(start + turn * k / n), y + ry * math.sin(start + turn * k / n)) for k in range(n + 1)]


def chalk():
    """What Mame's drawn: the tower, the sun nobody's seen, everyone, a cat."""
    size = (1024, 512)

    def white(d):
        wobbly(d, [(70, 470), (70, 90), (200, 90), (200, 470)], 7)
        for row in range(7):
            for col in range(3):
                x, y = 88 + col * 38, 112 + row * 50
                wobbly(d, [(x, y), (x + 22, y), (x + 22, y + 26), (x, y + 26)], 4, True)
        for i, tall in enumerate([170, 200, 190, 104]):
            x = 420 + i * 94
            top = 470 - tall
            wobbly(d, ring(x, top + 24, 24, 26), 6)
            wobbly(d, [(x, top + 52), (x, 420)], 6)
            wobbly(d, [(x - 26, 470), (x, 420), (x + 26, 470)], 6)
            wobbly(d, [(x - 38, top + 92), (x, top + 72), (x + 38, top + 92)], 6)
            d.point([(x - 8, top + 20), (x + 8, top + 20)], fill=255)
            wobbly(d, ring(x, top + 24, 11, 10, 8, 0.3, 2.5), 4)
        wobbly(d, ring(860, 420, 54, 36), 6)
        wobbly(d, ring(920, 372, 30, 28), 6)
        wobbly(d, [(896, 352), (900, 322), (918, 344), (936, 322), (944, 352)], 6)
        wobbly(d, [(808, 420), (780, 380), (790, 340)], 6)
        text(d, (890, 488), "ねこ", 46, 255, True)
        text(d, (610, 488), "みんな", 44, 255, True)

    def warm(d):
        wobbly(d, ring(330, 110, 52, 52), 9)
        for k in range(12):
            a = math.tau * k / 12
            wobbly(d, [(330 + 68 * math.cos(a), 110 + 68 * math.sin(a)), (330 + 100 * math.cos(a), 110 + 100 * math.sin(a))], 7)
        bx, by = 760, 180
        wobbly(d, ring(bx, by, 74, 58, 12, 0.0, math.pi), 8)
        wobbly(d, [(bx - 84, by), (bx + 84, by)], 8)
        for k in range(3):
            wobbly(d, [(bx - 36 + k * 36 + 9 * math.sin(t), by - 22 - t * 15) for t in range(6)], 5)

    im = painted(size, white, (206, 204, 196), 0.24, 1.0)
    im.alpha_composite(painted(size, warm, (216, 158, 60), 0.24, 1.0))
    return im


def hopscotch():
    def draw_on(d):
        y = 990
        for n, twin in enumerate([False, True, False, True, False], 1):
            for x in ([64, 192] if twin else [128]):
                wobbly(d, [(x - 60, y), (x + 60, y), (x + 60, y - 150), (x - 60, y - 150)], 8, True)
            for x, word in zip([64, 192] if twin else [128], [["一"], ["二", "三"], ["四"], ["五", "六"], ["七"]][n - 1]):
                text(d, (x, y - 75), word, 88, 255, True)
            y -= 166
        wobbly(d, ring(128, 106, 84, 60, 16, math.pi, math.pi), 8)
    return painted((256, 1024), draw_on, (204, 200, 190), 0.26, 1.0)


def boro(cloths, thread, seed):
    """Boro: rags patched onto rags for as long as anyone can remember, held
    together with rows of running stitch. Tiles."""
    random.seed(seed)
    n = 512
    im = Image.new("RGB", (n, n), cloths[0])
    weave = np.ones((n, n), np.float32)
    weave[::3] *= 0.88
    weave[:, ::3] *= 0.92
    for _ in range(34):
        w, h = random.randint(80, 200), random.randint(70, 180)
        x, y = random.randint(0, n), random.randint(0, n)
        cloth = random.choice(cloths)
        level = random.uniform(0.75, 1.25)
        patch = Image.new("RGB", (w, h), tuple(min(int(c * level), 255) for c in cloth))
        d = ImageDraw.Draw(patch)
        kind = random.random()
        pale = tuple(min(int(c * level * 1.5 + 16), 255) for c in cloth)
        if kind < 0.28:
            for k in range(4, w, 13):
                d.line((k, 0, k, h), fill=pale, width=3)
        elif kind < 0.42:
            for k in range(6, w, 20):
                for j in range(6, h, 20):
                    d.rectangle((k, j, k + 5, j + 5), fill=pale)
        elif kind < 0.55:
            for k in range(0, w, 22):
                d.line((k, 0, k, h), fill=pale, width=2)
            for k in range(0, h, 22):
                d.line((0, k, w, k), fill=pale, width=2)
        d.rectangle((0, 0, w - 1, h - 1), outline=tuple(int(c * 0.45) for c in cloth), width=2)
        gap = random.choice([13, 17, 22])
        across = random.random() < 0.6
        for row in range(8, h if across else w, gap):
            for k in range(6 + (row // gap % 2) * 6, (w if across else h) - 6, 12):
                d.line((k, row, k + 6, row) if across else (row, k, row, k + 6), fill=thread, width=2)
        for ox in (0, -n):
            for oy in (0, -n):
                im.paste(patch, (x + ox, y + oy))
    a = np.asarray(im, np.float32) * weave[..., None]
    a *= 0.84 + 0.32 * np.random.rand(n, n, 1)
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.5))


def boro_indigo():
    return boro([(30, 42, 74), (44, 62, 98), (24, 30, 52), (70, 88, 114), (92, 84, 72)], (178, 174, 158), 4)


def boro_rust():
    return boro([(96, 48, 32), (120, 84, 50), (70, 52, 42), (126, 108, 80), (52, 46, 48)], (182, 164, 128), 9)


def sack():
    """Woven ration sacks, opened out and sewn into curtains."""
    n = 512
    a = np.ones((n, n, 3), np.float32) * np.array((158, 138, 100))
    a[::4] *= 0.8
    a[:, ::4] *= 0.85
    im = Image.fromarray(a.astype(np.uint8))
    layer = Image.new("L", (n, n), 0)
    d = ImageDraw.Draw(layer)
    d.ellipse((106, 60, 406, 360), outline=255, width=16)
    text(d, (256, 210), "米", 210, 255)
    text(d, (256, 418), "配給 - 7 - 30 KG", 48, 255)
    d.rectangle((0, 468, n, 482), fill=255)
    ink = np.asarray(layer, np.float32) / 255 * np.clip((noise((n, n), 24, 4) - 0.28) * 5, 0, 1) * 0.85
    im = Image.composite(Image.new("RGB", (n, n), (104, 34, 24)), im, mask(ink))
    a = np.asarray(im, np.float32) * (0.62 + 0.5 * noise((n, n), 150, 4))[..., None]
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


THINGS = [sign, blade, poster_bowl, poster_queue, poster_thanks, notice, people, hatches, serving, queue, queue_here, stencil, chalk, hopscotch, boro_indigo, boro_rust, sack]


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    wanted = sys.argv[3:]
    for thing in THINGS:
        name = thing.__name__
        if wanted and name not in wanted:
            continue
        seed = sum(map(ord, name))
        random.seed(seed)
        np.random.seed(seed)
        image = thing()
        if image.mode == "RGBA":
            image.save(OUT / (name + ".png"), optimize=True)
        else:
            image.save(OUT / (name + ".jpg"), quality=88)
        print(name, image.size)


if __name__ == "__main__":
    main()
