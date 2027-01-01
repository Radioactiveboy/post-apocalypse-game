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
    "night_awake": ([("STILL AWAKE", 1, "marker", BONE), ("DAY 31", .8, "marker", BONE)], dict(width=800)),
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


ALL = {f.__name__: f for f in (night_scratches, night_hands, night_tallies)}
ALL.update({name: (lambda n=name: war.notice(n, NOTICES[n][0], **NOTICES[n][1])) for name in NOTICES})
ALL.update({name: (lambda n=name: k.sheet(n, SIGNS[n][0], **SIGNS[n][1])) for name in SIGNS})

if __name__ == "__main__":
    for name in sys.argv[1:] or ALL:
        random.seed("night:" + name)
        np.random.seed(sum(map(ord, name)))
        ALL[name]()
