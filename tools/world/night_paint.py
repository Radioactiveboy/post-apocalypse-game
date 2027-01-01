"""Paints what's written on the walls of Floor 4 (FloorFour): the plant's own
stencils, what Jakob's Boyz have put up round their end of it, and what the
night shift, and the ones they shut in with them, have left on the other side.

    python3 tools/world/night_paint.py [name ...]      # needs numpy and Pillow

Writes assets/kit/decals/night_*.png, for GrimeKit.decal().
"""
import os
import random
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import war_paint as war  # noqa: E402
from war_paint import BLACK, BONE, CHALK, GREEN, RED, SS, g, k  # noqa: E402

g.GLYPHS["'"] = (.16, [[(.08, .0), (.05, .18)]])
g.GLYPHS["?"] = (.5, [[(.05, .2), (.24, .0), (.46, .2), (.24, .5), (.22, .7)], [(.2, .96), (.24, 1.0)]])
g.GLYPHS[":"] = (.2, [[(.09, .4), (.12, .44)], [(.08, .94), (.11, 1.0)]])
YELLOW = (205, 158, 48)

# The plant's own lettering. (words, how tall, colour).
NOTICES = {
    "night_plant": ([("PLANT DECK", 120, BONE), ("FLOOR 4", 170, BONE)], {}),
    "night_heat": ([("HEAT", 220, BONE), ("BOILERS 1 AND 2", 74, YELLOW)], dict(width=900)),
    "night_light": ([("LIGHT", 220, BONE), ("SWITCHROOM", 90, YELLOW)], dict(width=900)),
    "night_air": ([("AIR", 240, BONE), ("FLOORS 1 TO 15", 84, YELLOW)], dict(width=900)),
    "night_water": ([("WATER", 210, BONE), ("PUMPS AND TANK", 80, YELLOW)], dict(width=900)),
    "night_rows": ([("CREW QUARTERS", 110, BONE), ("QUIET PLEASE", 90, YELLOW), ("NIGHT SHIFT SLEEPING", 62, BONE)], {}),
    "night_ears": ([("EARS ON", 170, YELLOW), ("PAST THIS LINE", 84, BONE)], dict(width=900)),
    "night_fault": ([("ANY NOISE THAT IS NOT", 76, BONE), ("THE PLANT IS A FAULT", 84, BONE), ("REPORT IT. FIND IT. FIX IT.", 66, YELLOW)], {}),
    "night_five": ([("FLOOR 5", 190, BONE), ("UP", 120, YELLOW)], dict(width=640)),
    "night_sealed": ([("SEALED", 200, GREEN), ("DO NOT KNOCK BACK", 88, BONE)], {}),
    "night_boyz_home": ([("BOYZ ONLY", 130, GREEN), ("WIPE YOUR FEET", 92, BONE)], dict(marked=.24)),
}
# By hand. (words, how big, tool, colour).
SIGNS = {
    "night_4_01": ([("4-01", 1, "brush", CHALK), ("JAKOB", .8, "spray", GREEN)], dict(width=512)),
    "night_4_02": ([("4-02", 1, "brush", CHALK), ("LITTLE ONES", .5, "chalk", CHALK)], dict(width=512)),
    "night_4_03": ([("4-03", 1, "brush", CHALK), ("TALLOW", .7, "brush", CHALK)], dict(width=512)),
    "night_4_31": ([("4-31", 1, "brush", CHALK), ("SHIFT FOREMAN", .46, "brush", CHALK)], dict(width=512)),
    "night_bunks": ([("DAYS SLEEP HERE", .8, "brush", CHALK), ("NOBODY DOES NIGHTS", 1, "spray", GREEN)], {}),
    "night_stew": ([("STEW", 1.6, "brush", BLACK), ("DONT ASK", 1, "brush", BLACK)], dict(width=640, card=True)),
    "night_rota": ([("WHO SITS BY THE WELD", .8, "chalk", CHALK), ("MON  PEG", .7, "chalk", CHALK), ("TUE  PEG", .7, "chalk", CHALK), ("WED  NOT ME", .7, "chalk", CHALK), ("THU  PEG", .7, "chalk", CHALK)], dict(wobble=.7)),
    "night_ten_past": ([("TEN PAST FOUR", 1, "chalk", CHALK), ("EVERY NIGHT", .8, "chalk", CHALK)], {}),
    "night_we_slept": ([("WE ONLY SLEPT", 1, "chalk", CHALK)], dict(width=900)),
    "night_let_us": ([("LET US IN", 1.5, "chalk", CHALK), ("WE ARE BETTER NOW", .9, "chalk", CHALK)], {}),
    "night_whose": ([("WHOSE HAND IS THIS", 1, "chalk", CHALK)], dict(width=900)),
    "night_hush": ([("HUSH", 1, "brush", RED)], dict(width=640)),
    "night_dont_run": ([("THEY CANT SEE", 1, "brush", RED), ("DONT RUN", 1.5, "brush", RED)], {}),
    "night_stand_still": ([("WHEN IT STOPS", .8, "brush", RED), ("YOU STOP", 1.3, "brush", RED)], {}),
    "night_register": ([("PRESENT 14", 1, "chalk", CHALK), ("GONE DOWN WITH MA 14", .7, "chalk", CHALK), ("LEFT 0", 1, "chalk", CHALK), ("GOOD", 1.3, "chalk", CHALK)], dict(wobble=.5)),
    "night_awake": ([("STILL AWAKE", 1, "marker", BONE), ("DAY 3", .8, "marker", BONE)], dict(width=800)),
    "night_fixed": ([("FIXED", 1, "chalk", CHALK)], dict(width=512)),
}


def night_scratches():
    """The inside of a door somebody wanted to be on the other side of."""
    w, h = 768 * SS, 768 * SS
    layer = Image.new("L", (w, h))
    draw = ImageDraw.Draw(layer)
    for _ in range(46):
        x, y = random.gauss(w / 2, w * .2), random.uniform(h * .1, h * .6)
        lean = random.uniform(-.25, .25)
        long = random.uniform(.1, .36) * h
        gap = random.uniform(13, 19) * SS
        for finger in range(4):
            at = x + finger * gap
            n = 24
            points = [(at + lean * long * t + random.uniform(-2, 2) * SS, y + abs(finger - 1.5) * 9 * SS + long * t * random.uniform(.96, 1.0)) for t in np.linspace(0, 1, n)]
            for a, b, t in zip(points, points[1:], np.linspace(1, .3, n)):
                draw.line((*a, *b), fill=int(235 * t), width=max(int(3.4 * SS * t), 1))
    alpha = np.asarray(layer, np.float32) / 255 * np.clip(g.noise((h, w), 5) * 1.6, 0, 1)
    war.put("night_scratches", np.full((h, w, 3), (150, 142, 126), np.float32), alpha)


def night_hands():
    """Soot-black hands, pressed there and kept there: a lot of them."""
    w, h = 1024 * SS, 640 * SS
    layer = Image.new("L", (w, h))
    for _ in range(26):
        size = random.uniform(56, 80) * SS
        tile = Image.new("L", (int(size * 2.6),) * 2)
        draw = ImageDraw.Draw(tile)
        c = size * 1.3
        draw.ellipse((c - size * .36, c - size * .3, c + size * .36, c + size * .5), fill=220)
        for a, long in [(-2.9, .62), (-2.05, .92), (-1.68, 1.02), (-1.3, .95), (-.95, .76)]:
            for t in np.linspace(.3, 1, 26):
                q = size * .1 * (1.1 - .3 * t)
                px, py = c + np.cos(a) * size * long * t, c + np.sin(a) * size * long * t
                draw.ellipse((px - q, py - q, px + q, py + q), fill=240)
        tile = tile.rotate(random.uniform(-38, 38))
        at = (int(random.uniform(0, w - tile.width)), int(random.triangular(0, h - tile.height, h * .2)))
        layer.paste(255, at, tile.point(lambda v, d=random.uniform(.45, 1): int(v * d)))
    alpha = np.asarray(layer, np.float32) / 255 * np.clip(g.noise((h, w), 6) * 1.7 - .1, 0, 1)
    war.put("night_hands", np.full((h, w, 3), (14, 12, 11), np.float32), g.blur(alpha, 1.2) * .9)


def night_tallies():
    """Days, in fives, by somebody who started neat."""
    size = (1200 * SS, 620 * SS)
    strokes = []
    for row in range(5):
        for n in range(11):
            x, y = 50 + n * 102, 50 + row * 112
            loose = row * 2.2
            for bar in range(4):
                strokes.append(k.at([(x + bar * 17 + random.uniform(-loose, loose), y + random.uniform(-loose, loose)), (x + bar * 17 + random.uniform(-loose, loose), y + 74 + random.uniform(-loose, loose) * 2)]))
            strokes.append(k.at([(x - 8, y + 60 + random.uniform(-loose, loose)), (x + 62, y + 14 + random.uniform(-loose, loose))]))
    k.layers("night_tallies", size, [(g.chalk(size, strokes, 6 * SS), CHALK)])


def night_scraped():
    """A maker's name on a case, which somebody's been at with a chisel. They
    missed the middle of it, and the last of what's underneath."""
    from PIL import ImageFont
    w, h = 1024 * SS, 420 * SS
    layer = Image.new("L", (w, h))
    draw = ImageDraw.Draw(layer)
    face = lambda size: ImageFont.load_default(size * SS)
    draw.text((w / 2, h * .36), "DRAX INDUSTRIES", font=face(112), fill=255, anchor="mm", stroke_width=5 * SS)
    draw.text((w / 2, h * .68), "FIELD TRIALS   LOT 7 OF 9", font=face(52), fill=230, anchor="mm", stroke_width=SS)
    draw.rectangle((w * .05, h * .8, w * .95, h * .82), fill=230)
    ink = np.asarray(layer, np.float32) / 255
    # Scraped: everything but "AX IND", and "LOT 7".
    gone = Image.new("L", (w, h))
    draw = ImageDraw.Draw(gone)
    for left, right, top, low in [(.03, .185, .2, .52), (.455, .985, .2, .52), (.1, .53, .58, .78), (.69, .92, .58, .78)]:
        for _ in range(210):
            x, y = random.uniform(left, right) * w, random.uniform(top, low) * h
            long = random.uniform(.03, .075) * w
            a = (max(x - long, left * w), y + random.uniform(-14, 14) * SS)
            b = (min(x + long, right * w), y + random.uniform(-14, 14) * SS)
            draw.line((*a, *b), fill=255, width=random.randint(5, 13) * SS)
    gone = np.asarray(gone, np.float32) / 255
    bare = gone * np.clip(.35 + g.noise((h, w), 5) * .7, 0, 1)
    alpha = np.maximum(ink * (1 - gone) * np.clip(g.noise((h, w), 6) * 2.4, 0, 1), bare * .8)
    rgb = np.where(gone[..., None] > .4, np.float32((118, 120, 122)), np.float32((206, 204, 196)))
    war.put("night_scraped", rgb, alpha)


def night_customs():
    """The band a House puts round what it's let through without looking."""
    from PIL import ImageFont
    w, h = 1280 * SS, 200 * SS
    sheet = Image.new("RGB", (w, h), (150, 28, 26))
    draw = ImageDraw.Draw(sheet)
    face = lambda size: ImageFont.load_default(size * SS)
    bone = (214, 206, 186)
    for y in (.08, .9):
        draw.rectangle((0, h * y, w, h * (y + .025)), fill=bone)
    c, r = h * .5, h * .3
    draw.ellipse((c - r, c - r, c + r, c + r), outline=bone, width=7 * SS)
    for k_ in range(3):
        a = k_ * 2.094 - 1.571
        draw.ellipse((c + np.cos(a) * r * .42 - r * .3, c + np.sin(a) * r * .42 - r * .3, c + np.cos(a) * r * .42 + r * .3, c + np.sin(a) * r * .42 + r * .3), fill=bone)
    draw.text((h * .98, h * .36), "HOUSE TAKAHASHI  BONDED", font=face(62), fill=bone, anchor="lm", stroke_width=2 * SS)
    draw.text((h * .98, h * .7), "PASSED UNOPENED", font=face(40), fill=bone, anchor="lm", stroke_width=SS)
    rgb = np.asarray(sheet, np.float32)
    grime = g.noise((h, w), 5)[..., None]
    torn = np.ones((h, w), np.float32)
    edge = (w * (.965 + .03 * g.noise((h, w), 4)[:, :1])).astype(int)
    torn[np.arange(w)[None, :] > edge] = 0
    war.put("night_customs", rgb * (.62 + .5 * grime), torn)


def night_drawings():
    """What the class did on the last afternoon: everybody, and the fan."""
    w, h = 1100 * SS, 420 * SS
    sheet = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(sheet)
    crayons = [(150, 44, 34), (38, 92, 84), (176, 128, 36), (46, 62, 112), (60, 56, 52)]

    def wobble(points, colour, wide):
        points = [(x * SS + random.uniform(-2, 2) * SS, y * SS + random.uniform(-2, 2) * SS) for x, y in points]
        draw.line(points, fill=colour + (235,), width=wide * SS, joint="curve")

    for n in range(5):
        x, y = 20 + n * 215, 40 + random.uniform(-18, 18)
        pw, ph = 186, random.choice([250, 268])
        draw.rectangle((x * SS, y * SS, (x + pw) * SS, (y + ph) * SS), fill=random.choice([(206, 198, 172, 255), (196, 186, 156, 255), (210, 206, 190, 255)]))
        draw.ellipse(((x + pw / 2 - 5) * SS, (y + 6) * SS, (x + pw / 2 + 5) * SS, (y + 16) * SS), fill=(90, 84, 78, 255))
        if n == 2:
            # The fan, as big as the sun, with people under it.
            for a in np.linspace(0, 2 * np.pi, 7)[:-1]:
                wobble([(x + 93, y + 92), (x + 93 + 52 * np.cos(a), y + 92 + 52 * np.sin(a))], crayons[3], 7)
            wobble([(x + 93 + 62 * np.cos(a), y + 92 + 62 * np.sin(a)) for a in np.linspace(0, 6.4, 26)], crayons[4], 5)
        for who in range(2 if n != 2 else 4):
            cx = x + (52 + who * 78 if n != 2 else 30 + who * 42)
            cy, big = (y + 120, 1.0) if n != 2 else (y + 190, .5)
            colour = random.choice(crayons[:4])
            wobble([(cx + 17 * big * np.cos(a), cy + 17 * big * np.sin(a)) for a in np.linspace(0, 6.5, 14)], crayons[4], 4)
            wobble([(cx, cy + 17 * big), (cx, cy + 66 * big)], colour, 9)
            # (Arms. They go on a good deal longer than they should, in the last one.)
            reach = 30 if n < 4 else 40
            wobble([(cx - reach * big, cy + (34 if n < 4 else 104) * big), (cx, cy + 30 * big), (cx + reach * big, cy + (34 if n < 4 else 104) * big)], colour, 5)
            for s in (-1, 1):
                wobble([(cx, cy + 66 * big), (cx + s * 16 * big, cy + 108 * big)], crayons[4], 5)
    pixels = np.asarray(sheet, np.float32)
    stain = .7 + .4 * g.noise((h, w), 5)[..., None]
    war.put("night_drawings", pixels[..., :3] * stain, pixels[..., 3] / 255)


ALL = {f.__name__: f for f in (night_scratches, night_hands, night_tallies, night_scraped, night_customs, night_drawings)}
ALL.update({name: (lambda n=name: war.notice(n, NOTICES[n][0], **NOTICES[n][1])) for name in NOTICES})
ALL.update({name: (lambda n=name: k.sheet(n, SIGNS[n][0], **SIGNS[n][1])) for name in SIGNS})

if __name__ == "__main__":
    for name in sys.argv[1:] or ALL:
        random.seed("night:" + name)
        np.random.seed(sum(map(ord, name)))
        ALL[name]()
