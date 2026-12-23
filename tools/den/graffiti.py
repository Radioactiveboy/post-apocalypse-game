"""Paints the writing on the walls of the Midnight (scripts/den/drug_den.gd).

No fonts: every letter is a few pen strokes (GLYPHS), bent a little
differently each time it's written, then drawn by a pretend spray can, a
pretend house-painter's brush or a pretend lump of chalk. So no two letters
match, lines wander, paint pools where the hand stopped, and it runs.

    python3 tools/den/graffiti.py [name ...]      # needs numpy and Pillow

Writes assets/kit/decals/den_*.png, for GrimeKit.decal().
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "kit", "decals")
# Drawn this many times too big, then shrunk.
SS = 2

# Strokes on a grid: y 0 is the top of a capital, 0.5 of a small letter, 1 the
# line it's written on. Each glyph: (width, [stroke, ...]).
GLYPHS = {
    "a": (.52, [[(.48, .56), (.28, .5), (.08, .68), (.1, .92), (.28, 1.0), (.46, .84), (.48, .56)], [(.48, .52), (.46, .8), (.56, 1.0)]]),
    "d": (.54, [[(.46, .6), (.24, .52), (.06, .72), (.12, .96), (.32, .98), (.47, .8)], [(.5, .0), (.48, .5), (.52, 1.0)]]),
    "e": (.48, [[(.08, .76), (.3, .74), (.44, .64), (.32, .5), (.12, .58), (.06, .8), (.2, 1.0), (.46, .92)]]),
    "g": (.52, [[(.46, .56), (.24, .5), (.06, .7), (.16, .94), (.36, .92), (.47, .7)], [(.48, .52), (.5, .95), (.42, 1.32), (.2, 1.38), (.04, 1.22)]]),
    "h": (.5, [[(.1, .02), (.08, .5), (.08, 1.0)], [(.08, .72), (.24, .52), (.42, .58), (.44, 1.0)]]),
    "i": (.2, [[(.1, .54), (.09, .8), (.13, 1.0)], [(.1, .3), (.12, .33)]]),
    "k": (.46, [[(.08, .0), (.07, .5), (.08, 1.0)], [(.42, .5), (.1, .78)], [(.18, .72), (.46, 1.02)]]),
    "l": (.2, [[(.1, .0), (.08, .5), (.12, 1.0)]]),
    "m": (.78, [[(.08, .52), (.08, 1.0)], [(.08, .7), (.22, .5), (.36, .58), (.37, 1.0)], [(.37, .7), (.52, .5), (.68, .58), (.7, 1.0)]]),
    "n": (.5, [[(.08, .52), (.08, 1.0)], [(.08, .72), (.24, .5), (.42, .58), (.44, 1.0)]]),
    "o": (.5, [[(.28, .5), (.08, .62), (.08, .9), (.26, 1.0), (.45, .86), (.42, .6), (.24, .49)]]),
    "r": (.4, [[(.08, .52), (.09, 1.0)], [(.09, .74), (.2, .54), (.38, .54)]]),
    "s": (.42, [[(.38, .56), (.2, .5), (.08, .62), (.22, .74), (.38, .86), (.24, 1.0), (.04, .94)]]),
    "t": (.38, [[(.2, .12), (.18, .6), (.22, .95), (.36, .96)], [(.02, .48), (.38, .44)]]),
    "w": (.7, [[(.04, .52), (.18, 1.0), (.34, .62), (.5, 1.0), (.66, .5)]]),
    "y": (.5, [[(.06, .52), (.14, .8), (.28, .86)], [(.48, .5), (.34, .9), (.2, 1.24), (.04, 1.36)]]),
    "A": (.62, [[(.04, 1.0), (.3, .0), (.6, 1.02)], [(.12, .66), (.52, .62)]]),
    "E": (.5, [[(.46, .02), (.08, .04), (.07, .5), (.06, .98), (.5, .95)], [(.08, .5), (.4, .47)]]),
    "I": (.16, [[(.09, .0), (.07, 1.0)]]),
    "M": (.78, [[(.05, 1.0), (.12, .02), (.38, .66), (.64, .0), (.74, 1.0)]]),
    "N": (.6, [[(.07, 1.0), (.09, .02), (.5, .96), (.54, .0)]]),
    "O": (.66, [[(.36, .0), (.08, .22), (.06, .72), (.3, 1.0), (.58, .78), (.6, .26), (.32, .02)]]),
    "T": (.6, [[(.02, .06), (.6, .02)], [(.31, .04), (.29, .5), (.32, 1.02)]]),
    "'": (.14, [[(.09, .02), (.05, .2)]]),
    "?": (.46, [[(.06, .18), (.22, .0), (.42, .16), (.32, .42), (.22, .52), (.22, .72)], [(.22, .97), (.24, 1.0)]]),
    "-": (.42, [[(.04, .56), (.38, .52)]]),
    "(": (.26, [[(.22, -.02), (.06, .4), (.08, .8), (.24, 1.14)]]),
    ")": (.26, [[(.04, -.02), (.2, .4), (.18, .8), (.02, 1.14)]]),
    " ": (.36, []),
    "真": (1.08, [[(.2, .14), (.8, .11)], [(.5, -.03), (.5, .25)], [(.3, .27), (.3, .7)], [(.3, .27), (.7, .25), (.71, .7)], [(.3, .41), (.69, .4)], [(.3, .55), (.69, .54)], [(.3, .69), (.7, .68)], [(.04, .8), (.96, .77)], [(.36, .85), (.18, 1.0)], [(.64, .85), (.84, .99)]]),
    "夜": (1.1, [[(.48, -.04), (.53, .09)], [(.06, .16), (.95, .13)], [(.31, .19), (.22, .42), (.04, .62)], [(.2, .46), (.2, 1.0)], [(.57, .19), (.48, .42), (.33, .6)], [(.52, .34), (.83, .32), (.74, .6), (.55, .84), (.28, 1.0)], [(.5, .47), (.61, .57)], [(.45, .57), (.66, .8), (.99, .99)]]),
    "中": (1.0, [[(.15, .25), (.17, .64)], [(.15, .26), (.84, .23), (.82, .63)], [(.17, .6), (.82, .58)], [(.5, -.05), (.49, .5), (.51, 1.08)]]),
}


def curve(points, step):
    """Catmull-Rom through `points`, sampled every `step` pixels or so."""
    if len(points) == 2:
        # Nobody draws a straight line.
        (ax, ay), (bx, by) = points
        bow = random.uniform(-.035, .035)
        points = [points[0], ((ax + bx) / 2 - (by - ay) * bow, (ay + by) / 2 + (bx - ax) * bow), points[1]]
    p = [points[0]] + list(points) + [points[-1]]
    out = []
    for i in range(1, len(p) - 2):
        a, b, c, d = (np.array(q, float) for q in p[i - 1:i + 3])
        n = max(2, int(np.linalg.norm(c - b) / step))
        for k in range(n):
            t = k / n
            out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    out.append(np.array(points[-1], float))
    return np.array(out)


def write(words, left, base, size, slope=0.0, wobble=1.0, spread=1.0, upright=False):
    """Strokes for `words`, `size` pixels tall, from `left` along `base`."""
    strokes = []
    x, y = left, base
    drift = 0.0
    for letter in words:
        width, lines = GLYPHS[letter]
        scale = size * random.uniform(1 - .11 * wobble, 1 + .11 * wobble)
        turn = random.gauss(0, .055) * wobble + slope
        drift = drift * .6 + random.gauss(0, .035) * wobble * size
        shear = random.gauss(.03, .05) * wobble
        for line in lines:
            points = []
            for gx, gy in line:
                gx += random.gauss(0, .017) * wobble
                gy += random.gauss(0, .017) * wobble
                lx = (gx - (gy - 1) * shear) * scale
                ly = (gy - 1) * scale
                points.append((x + lx * math.cos(turn) - ly * math.sin(turn), y + drift + lx * math.sin(turn) + ly * math.cos(turn)))
            strokes.append(points)
        if upright:
            y += scale * 1.16
        else:
            step = (width + .1 * spread) * scale
            x += step
            y += step * math.tan(slope)
    return strokes


def noise(shape, cell):
    """Smooth noise, 0 to 1, with lumps `cell` pixels across."""
    h, w = shape
    small = np.random.rand(max(2, int(h / cell) + 2), max(2, int(w / cell) + 2)).astype(np.float32)
    return np.asarray(Image.fromarray(small, "F").resize((w, h), Image.BICUBIC))


def blur(mask, radius):
    return np.asarray(Image.fromarray((np.clip(mask, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(radius)), np.float32) / 255


def dots(draw, path, widths):
    for (px, py), w in zip(path, widths):
        draw.ellipse((px - w, py - w, px + w, py + w), fill=255)


def runs(draw, path, width, chance, longest):
    """Paint too thick to stay where it was put."""
    for px, py in path[:: max(1, int(width * 1.2))]:
        if random.random() < chance:
            fall = random.uniform(.25, 1) ** 2 * longest
            thin = width * random.uniform(.13, .24)
            steps = int(fall)
            for k in range(steps):
                w = thin * (1.25 - .5 * k / steps)
                draw.ellipse((px - w, py + k - w, px + w, py + k + w), fill=255)
            draw.ellipse((px - thin * 1.25, py + steps - thin, px + thin * 1.25, py + steps + thin * 1.9), fill=255)


def spray(size, strokes, width, drips=.05, longest=120):
    """A can: soft edges, a haze of overspray, spatter, and it runs."""
    w, h = size
    core = Image.new("L", size)
    draw = ImageDraw.Draw(core)
    for stroke in strokes:
        path = curve(stroke, 2)
        n = len(path)
        # Slow at the ends, quick in the middle: thick, thin, thick.
        along = np.linspace(0, 1, n)
        pace = 1.0 + .09 * np.cos(along * 2 * math.pi) + .1 * np.sin(along * random.uniform(5, 11) + random.random() * 6)
        dots(draw, path, width * .5 * pace)
        runs(draw, path, width, drips, longest)
    hard = np.asarray(core, np.float32) / 255
    body = blur(hard, width * .13)
    haze = blur(hard, width * .75)
    far = blur(hard, width * 1.7)
    grit = np.random.rand(h, w)
    alpha = body * (.86 + .14 * noise((h, w), width * 1.5))
    alpha = np.maximum(alpha, haze * .5 * (.45 + .55 * grit))
    # Single droplets, thinning out.
    spit = (np.random.rand(h // 2 + 1, w // 2 + 1) < .05).repeat(2, 0).repeat(2, 1)[:h, :w]
    return np.maximum(alpha, np.where(spit, np.clip(far * 1.6, 0, .75), 0))


def brush(size, strokes, width, drips=.03, longest=140):
    """A wide old brush: bristle marks, running dry toward the end."""
    w, h = size
    layer = np.zeros((h, w), np.float32)
    wet = Image.new("L", size)
    wet_draw = ImageDraw.Draw(wet)
    for stroke in strokes:
        path = curve(stroke, 2)
        n = len(path)
        way = np.gradient(path, axis=0)
        way /= np.linalg.norm(way, axis=1, keepdims=True) + 1e-6
        # Held at an angle, so it's thick one way and thinner the other.
        across = np.stack([-way[:, 1], way[:, 0]], 1) * .75 + np.array([.32, -.22])
        one = Image.new("L", size)
        draw = ImageDraw.Draw(one)
        hairs = 26
        for hair in range(hairs):
            off = (hair / (hairs - 1) - .5) * width * random.uniform(.94, 1.08)
            dry = 1.25 - abs(random.gauss(0, .3))
            wave = random.random() * 6
            tone = random.randint(170, 255)
            for k in range(0, n - 1):
                if k / n > dry and random.random() < .75:
                    continue
                a = path[k] + across[k] * (off + math.sin(k * .02 + wave) * width * .02)
                b = path[k + 1] + across[k + 1] * (off + math.sin((k + 1) * .02 + wave) * width * .02)
                draw.line((*a, *b), fill=tone, width=max(2, int(width / hairs * 1.5)))
        layer = np.maximum(layer, np.asarray(one, np.float32) / 255)
        runs(wet_draw, path, width * .8, drips, longest)
    layer = np.maximum(blur(layer, 1.1), blur(np.asarray(wet, np.float32) / 255, 1.2))
    return layer * (.8 + .2 * noise((h, w), 9))


def chalk(size, strokes, width):
    """Chalk on rough concrete: only the high spots take it."""
    w, h = size
    core = Image.new("L", size)
    draw = ImageDraw.Draw(core)
    for stroke in strokes:
        for _ in range(random.choice([1, 1, 2])):  # Gone over twice, now and then.
            path = curve([(x + random.gauss(0, width * .25), y + random.gauss(0, width * .25)) for x, y in stroke], 2)
            press = 1 + .25 * np.sin(np.linspace(0, random.uniform(4, 9), len(path)) + random.random() * 6)
            dots(draw, path, width * .5 * press)
    hard = blur(np.asarray(core, np.float32) / 255, 1.5)
    rough = .55 * noise((h, w), 3.2) + .3 * noise((h, w), 8) + .15 * np.random.rand(h, w)
    took = np.clip((hard * 1.0 - rough) * 4.5, 0, 1) * .88
    smear = blur(np.roll(hard, int(width), 1), width * 1.4) * .13 * noise((h, w), 30)
    return np.maximum(took, smear)


def scratch(size, strokes, width):
    """A nail on painted steel."""
    core = Image.new("L", size)
    draw = ImageDraw.Draw(core)
    for stroke in strokes:
        for _ in range(3):
            points = [(x + random.gauss(0, width * .7), y + random.gauss(0, width * .7)) for x, y in stroke]
            path = curve(points, 2)
            dots(draw, path, np.linspace(width * .55, width * .2, len(path)))
    return blur(np.asarray(core, np.float32) / 255, .8) * (.7 + .3 * noise(size[::-1], 6))


def save(name, alpha, color):
    """Flat colour with the shape in the alpha, worn where the wall's rough."""
    h, w = alpha.shape
    wear = np.clip(noise((h, w), 5) * .6 + noise((h, w), 26) * .75 - .28, 0, 1)
    alpha = np.clip(alpha, 0, 1) * (1 - .55 * np.clip(.42 - wear, 0, 1) / .42)
    tone = 1 + (noise((h, w), 40) - .5) * .22
    rgb = np.clip(np.array(color, np.float32)[None, None, :] * tone[..., None], 0, 255)
    image = Image.fromarray(np.dstack([rgb, alpha * 255]).astype(np.uint8), "RGBA")
    image = image.resize((w // SS, h // SS), Image.LANCZOS)
    path = os.path.normpath(os.path.join(OUT, "den_%s.png" % name))
    image.save(path)
    print(path, image.size)


def ring(cx, cy, rx, ry, start=-1.4, turn=6.6, n=12):
    return [(cx + rx * math.cos(start + turn * k / n) * random.uniform(.96, 1.04), cy + ry * math.sin(start + turn * k / n) * random.uniform(.96, 1.04)) for k in range(n + 1)]


VIOLET = (168, 104, 255)
CHALK = (206, 200, 180)
RED = (176, 34, 24)


def midnight():
    size = (1024 * SS, 480 * SS)
    strokes = write("真夜中", 120 * SS, 350 * SS, 262 * SS, slope=-.03, wobble=.7, spread=.6)
    # Underlined in one go, and a crescent moon to finish.
    strokes.append([(130 * SS, 412 * SS), (420 * SS, 392 * SS), (760 * SS, 388 * SS), (905 * SS, 366 * SS)])
    save("midnight", spray(size, strokes, 23 * SS, .1, 100 * SS), VIOLET)


def midnight_door():
    size = (320 * SS, 896 * SS)
    strokes = write("真夜中", 48 * SS, 262 * SS, 216 * SS, wobble=.8, upright=True)
    save("midnight_door", spray(size, strokes, 19 * SS, .08, 85 * SS), VIOLET)


def one_at_a_time():
    size = (1024 * SS, 560 * SS)
    strokes = write("ONE AT", 60 * SS, 220 * SS, 165 * SS, slope=-.035, wobble=1.15, spread=1.5)
    strokes += write("A TIME", 95 * SS, 428 * SS, 172 * SS, slope=-.02, wobble=1.15, spread=1.5)
    paint = brush(size, strokes, 29 * SS, .07, 120 * SS)
    sign = write("- Mama", 660 * SS, 520 * SS, 78 * SS, slope=-.08, wobble=1.1)
    save("one_at_a_time", np.maximum(paint, brush(size, sign, 13 * SS, .02, 30 * SS)), RED)


def always():
    size = (1024 * SS, 640 * SS)
    strokes = write("it's always", 70 * SS, 170 * SS, 138 * SS, slope=-.03, wobble=1.3, spread=.9)
    strokes += write("midnight", 130 * SS, 330 * SS, 142 * SS, slope=.015, wobble=1.3, spread=.9)
    strokes += write("somewhere", 90 * SS, 488 * SS, 118 * SS, slope=-.035, wobble=1.3, spread=.9)
    mark = chalk(size, strokes, 10 * SS)
    here = write("(here)", 640 * SS, 592 * SS, 106 * SS, slope=-.1, wobble=1.2)
    save("always", np.maximum(mark, chalk(size, here, 15 * SS)), CHALK)


def tally():
    size = (1024 * SS, 320 * SS)
    strokes = []
    for row in range(2):
        x = 50 + row * 30
        for five in range(5 if row == 0 else 4):
            count = 4 if (row, five) != (1, 3) else 3
            for k in range(count):
                lean = random.gauss(4, 6)
                strokes.append([((x + k * 30 + lean) * SS, (30 + row * 150 + random.gauss(0, 7)) * SS), ((x + k * 30 - lean) * SS, (134 + row * 150 + random.gauss(0, 8)) * SS)])
            if count == 4:
                strokes.append([((x - 22) * SS, (112 + row * 150 + random.gauss(0, 8)) * SS), ((x + 116) * SS, (50 + row * 150 + random.gauss(0, 8)) * SS)])
            x += random.uniform(172, 196)
    save("tally", chalk(size, strokes, 8 * SS), CHALK)


def awake():
    """Over the bedding: a shut eye, an open one, and a question."""
    size = (1024 * SS, 640 * SS)
    def at(points):
        return [(x * SS, y * SS) for x, y in points]
    strokes = [
        at([(90, 190), (200, 262), (330, 262), (430, 180)]),
        at([(130, 226), (96, 290)]), at([(214, 268), (200, 338)]), at([(310, 268), (326, 336)]), at([(392, 220), (434, 280)]),
        at([(560, 220), (680, 120), (820, 120), (930, 210), (810, 296), (670, 296), (560, 220)]),
        at(ring(745, 208, 52, 56)), at(ring(748, 210, 17, 18)),
        at([(600, 150), (570, 92)]), at([(700, 108), (690, 40)]), at([(800, 106), (822, 40)]), at([(892, 152), (940, 100)]),
    ]
    strokes += write("still awake?", 100 * SS, 520 * SS, 150 * SS, slope=-.03, wobble=1.2, spread=.8)
    save("awake", spray(size, strokes, 14 * SS, .05, 95 * SS), (196, 142, 44))


def face():
    """Scratched round the cross on the cabinet, with its tongue out."""
    size = (384 * SS, 448 * SS)
    def at(points):
        return [(x * SS, y * SS) for x, y in points]
    strokes = [
        at(ring(190, 190, 160, 158)), at(ring(126, 92, 17, 20, n=7)), at(ring(256, 88, 22, 24, n=7)),
        at([(92, 268), (150, 306), (232, 306), (292, 262)]),
        at([(172, 308), (170, 380), (200, 412), (236, 384), (230, 306)]), at([(202, 316), (203, 372)]),
    ]
    save("face", scratch(size, strokes, 4.5 * SS), (196, 200, 192))


ALL = {f.__name__: f for f in (midnight, midnight_door, one_at_a_time, always, tally, awake, face)}

if __name__ == "__main__":
    for name in sys.argv[1:] or ALL:
        random.seed("midnight:" + name)
        np.random.seed(sum(map(ord, name)))
        ALL[name]()
