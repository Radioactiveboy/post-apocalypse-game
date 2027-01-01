"""Paints the Kronos Kings' writing on the walls of Floor 2 (KingsQuarter).

The letters are pen strokes put down by the same pretend spray can, brush and
chalk as the Midnight's (tools/den/graffiti.py); this adds the capitals the
Kings need, which they draw big, heavy and not very well.

    python3 tools/world/kings_graffiti.py [name ...]      # needs numpy and Pillow

Writes assets/kit/decals/kings_*.png, for GrimeKit.decal().
"""
import os
import random
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "den"))
import graffiti as g  # noqa: E402

SS = g.SS
RED = (178, 26, 20)
GOLD = (222, 148, 38)
CHALK = (206, 200, 180)

# As graffiti.GLYPHS: y 0 is the top of a capital, 1 the line.
g.GLYPHS.update({
    "B": (.56, [[(.08, .0), (.07, 1.0)], [(.08, .02), (.44, .08), (.44, .4), (.1, .47), (.52, .56), (.5, .94), (.07, .98)]]),
    "C": (.56, [[(.52, .14), (.3, .0), (.07, .3), (.08, .74), (.3, 1.0), (.54, .86)]]),
    "D": (.6, [[(.08, .0), (.07, 1.0)], [(.05, .02), (.42, .1), (.56, .5), (.4, .9), (.05, .99)]]),
    "F": (.5, [[(.48, .02), (.08, .04), (.07, 1.02)], [(.08, .5), (.4, .47)]]),
    # Room either side, or it runs into an N.
    "I": (.3, [[(.15, .0), (.13, 1.0)]]),
    "G": (.64, [[(.58, .16), (.34, .0), (.08, .24), (.07, .74), (.32, 1.0), (.58, .84), (.58, .56), (.36, .56)]]),
    "H": (.6, [[(.07, .0), (.08, 1.0)], [(.54, .0), (.52, 1.02)], [(.07, .5), (.53, .47)]]),
    "K": (.58, [[(.08, .0), (.07, 1.0)], [(.52, .0), (.1, .54)], [(.22, .42), (.56, 1.02)]]),
    "L": (.5, [[(.08, .0), (.07, .97), (.48, .95)]]),
    "P": (.54, [[(.08, .0), (.07, 1.02)], [(.06, .02), (.46, .08), (.46, .46), (.08, .54)]]),
    "R": (.58, [[(.08, .0), (.07, 1.02)], [(.06, .02), (.46, .08), (.46, .44), (.08, .52)], [(.24, .5), (.56, 1.02)]]),
    "S": (.54, [[(.5, .12), (.26, .0), (.08, .2), (.26, .46), (.48, .64), (.42, .94), (.18, 1.0), (.04, .86)]]),
    "U": (.6, [[(.07, .0), (.08, .74), (.3, 1.0), (.52, .78), (.54, .0)]]),
    "V": (.6, [[(.03, .0), (.3, 1.0), (.58, .0)]]),
    "W": (.82, [[(.03, .0), (.2, 1.0), (.4, .34), (.6, 1.0), (.8, .0)]]),
    "X": (.58, [[(.04, .0), (.54, 1.02)], [(.54, .0), (.03, 1.0)]]),
    "Z": (.56, [[(.05, .03), (.52, .0), (.04, 1.0), (.54, .97)]]),
    "J": (.5, [[(.42, .0), (.44, .72), (.26, 1.0), (.05, .8)]]),
    "Q": (.68, [[(.36, .0), (.08, .22), (.06, .72), (.3, 1.0), (.58, .78), (.6, .26), (.32, .02)], [(.38, .72), (.66, 1.08)]]),
    "0": (.56, [[(.3, .0), (.07, .3), (.09, .8), (.3, 1.0), (.5, .72), (.48, .2), (.27, .02)]]),
    "1": (.32, [[(.04, .22), (.2, .0), (.18, 1.0)]]),
    "2": (.56, [[(.06, .22), (.24, .0), (.48, .18), (.36, .54), (.05, .98), (.54, .95)]]),
    "3": (.54, [[(.06, .1), (.3, .0), (.46, .2), (.2, .46), (.48, .66), (.36, .98), (.04, .9)]]),
    "4": (.58, [[(.36, .0), (.04, .66), (.54, .62)], [(.4, .36), (.38, 1.02)]]),
    "5": (.54, [[(.48, .02), (.12, .04), (.09, .44), (.36, .4), (.5, .7), (.3, 1.0), (.04, .9)]]),
    "6": (.54, [[(.44, .02), (.14, .34), (.06, .76), (.28, 1.0), (.48, .76), (.3, .52), (.08, .7)]]),
    "7": (.52, [[(.04, .04), (.5, .02), (.2, 1.02)]]),
    "8": (.54, [[(.44, .14), (.24, .0), (.08, .2), (.42, .64), (.42, .92), (.2, 1.0), (.06, .78), (.42, .3), (.42, .12)]]),
    "9": (.54, [[(.46, .3), (.26, .5), (.07, .26), (.26, .0), (.47, .18), (.42, .66), (.3, 1.02)]]),
    ".": (.2, [[(.08, .97), (.11, 1.0)]]),
    ",": (.2, [[(.12, .94), (.04, 1.16)]]),
    "=": (.5, [[(.05, .4), (.44, .36)], [(.05, .64), (.45, .62)]]),
    "!": (.24, [[(.13, .0), (.1, .68)], [(.09, .97), (.12, 1.0)]]),
    "Y": (.58, [[(.04, .0), (.3, .5)], [(.56, .0), (.3, .5), (.28, 1.02)]]),
})


def at(points):
    return [(x * SS, y * SS) for x, y in points]


def crown(cx, cy, s):
    """Three spikes on a band, a barbell under it: their mark."""
    def p(points):
        return at([(cx + x * s, cy + y * s) for x, y in points])
    strokes = [
        p([(-.4, .1), (-.5, -.42)]), p([(-.5, -.42), (-.2, -.08)]), p([(-.2, -.08), (.0, -.56)]), p([(.0, -.56), (.2, -.08)]),
        p([(.2, -.08), (.5, -.42)]), p([(.5, -.42), (.4, .1)]), p([(-.42, .12), (.42, .1)]),
        p([(-.62, .42), (.62, .4)]),
    ]
    for side in (-1, 1):
        strokes += [p([(side * .5, .24), (side * .5, .58)]), p([(side * .62, .3), (side * .62, .52)])]
    return strokes


def save(name, alpha, color):
    g.save(name, alpha, color)
    made = os.path.join(g.OUT, "den_%s.png" % name)
    os.replace(made, os.path.join(g.OUT, "%s.png" % name))


def kings_crown():
    size = (640 * SS, 576 * SS)
    save("kings_crown", g.spray(size, crown(320, 300, 400), 30 * SS, .06, 130 * SS), RED)


def kings_two():
    size = (1024 * SS, 512 * SS)
    strokes = g.write("KINGS", 60 * SS, 235 * SS, 180 * SS, slope=-.03, wobble=.9, spread=1.5)
    strokes += g.write("OF TWO", 90 * SS, 455 * SS, 170 * SS, slope=-.02, wobble=.9, spread=1.5)
    strokes += crown(880, 110, 150)
    save("kings_two", g.spray(size, strokes, 23 * SS, .06, 110 * SS), RED)


def kings_skinnies():
    size = (1024 * SS, 512 * SS)
    strokes = g.write("NO", 80 * SS, 215 * SS, 165 * SS, slope=-.02, wobble=1.1, spread=1.6)
    strokes += g.write("SKINNIES", 50 * SS, 440 * SS, 185 * SS, slope=-.02, wobble=1.1, spread=1.4)
    save("kings_skinnies", g.brush(size, strokes, 28 * SS, .06, 110 * SS), GOLD)


def kings_tax():
    size = (1024 * SS, 640 * SS)
    strokes = g.write("PAY THE TAX", 40 * SS, 190 * SS, 126 * SS, slope=-.02, wobble=.9, spread=.9)
    strokes += g.write("OR PAY", 70 * SS, 385 * SS, 145 * SS, slope=-.02, wobble=1.0, spread=1.1)
    strokes += g.write("THE PAIN", 110 * SS, 580 * SS, 160 * SS, slope=-.03, wobble=1.0, spread=1.1)
    save("kings_tax", g.spray(size, strokes, 19 * SS, .06, 100 * SS), RED)


def kings_count():
    """Somebody's session, chalked up by somebody who can't count."""
    size = (1024 * SS, 640 * SS)
    strokes = g.write("EIGHT NINE", 70 * SS, 165 * SS, 120 * SS, slope=-.02, wobble=1.3, spread=1.1)
    strokes += g.write("TEN", 110 * SS, 330 * SS, 120 * SS, slope=.02, wobble=1.3, spread=1.1)
    strokes += g.write("ELEVENTY", 80 * SS, 530 * SS, 150 * SS, slope=-.03, wobble=1.3, spread=1.1)
    strokes.append(at([(90, 580), (500, 566), (860, 548)]))
    save("kings_count", g.chalk(size, strokes, 13 * SS), CHALK)


def kings_three():
    """By the stair up: a claim they haven't made good on."""
    size = (1024 * SS, 640 * SS)
    strokes = g.write("THREE IS", 70 * SS, 190 * SS, 150 * SS, slope=-.02, wobble=1.0, spread=1.2)
    strokes += g.write("OURS", 90 * SS, 380 * SS, 165 * SS, slope=-.03, wobble=1.0, spread=1.3)
    paint = g.spray(size, strokes, 21 * SS, .07, 110 * SS)
    late = g.write("SOON", 560 * SS, 585 * SS, 150 * SS, slope=-.07, wobble=1.3, spread=1.2)
    save("kings_three", np.maximum(paint, g.chalk(size, late, 14 * SS)), RED)


def kings_court():
    """Over whatever the sign on the King's gate used to say."""
    size = (2048 * SS, 416 * SS)
    # A bucket of black first, slapped on to lose the old name.
    under = [at([(60 + random.uniform(-40, 40), y), (700, y + random.uniform(-14, 14)), (1400, y + random.uniform(-14, 14)), (1985 + random.uniform(-60, 40), y + random.uniform(-12, 12))]) for y in range(62, 352, 26)]
    black = np.clip(g.brush(size, under, 66 * SS, .05, 120 * SS), 0, 1)
    strokes = g.write("THE", 130 * SS, 300 * SS, 215 * SS, slope=-.01, wobble=.8, spread=1.3)
    strokes += g.write("COURT", 700 * SS, 305 * SS, 245 * SS, slope=-.01, wobble=.8, spread=1.2)
    strokes += crown(1850, 200, 215)
    red = np.clip(g.spray(size, strokes, 34 * SS, .1, 130 * SS), 0, 1)
    layers("kings_court", size, [(black * .93, (17, 14, 12)), (red, (196, 28, 20))])


def kings_way():
    """On the plate over the gallery outside their stair: straight on."""
    size = (1536 * SS, 484 * SS)
    strokes = g.write("BUNKS", 300 * SS, 205 * SS, 150 * SS, slope=-.01, wobble=.9, spread=1.2)
    gold = g.write("THE COURT", 300 * SS, 425 * SS, 160 * SS, slope=-.01, wobble=.9, spread=1.1)
    arrow = [at([(150, 430), (150, 70)]), at([(150, 65), (60, 180)]), at([(150, 65), (240, 180)])]
    coats = [(np.clip(g.brush(size, strokes, 24 * SS, .05, 60 * SS), 0, 1), BONE)]
    coats.append((np.clip(g.spray(size, gold + arrow, 23 * SS, .08, 60 * SS), 0, 1), (196, 28, 20)))
    layers("kings_way", size, coats)


def layers(name, size, coats):
    """Several colours over each other, first to last, each worn a bit."""
    w, h = size
    rgb = np.zeros((h, w, 3), np.float32)
    alpha = np.zeros((h, w), np.float32)
    for coat, color, *solid in coats:
        coat = np.clip(coat, 0, 1) if solid else np.clip(coat, 0, 1) * np.clip(.62 + .7 * g.noise((h, w), 7) * g.noise((h, w), 60) + .2, 0, 1)
        over = coat + alpha * (1 - coat)
        rgb = (np.array(color, np.float32) * coat[..., None] + rgb * (alpha * (1 - coat))[..., None]) / np.maximum(over, 1e-4)[..., None]
        alpha = over
    image = Image.fromarray(np.dstack([np.clip(rgb, 0, 255), alpha * 255]).astype(np.uint8), "RGBA")
    image = image.resize((w // SS, h // SS), Image.LANCZOS)
    path = os.path.normpath(os.path.join(g.OUT, name + ".png"))
    image.save(path)
    print(path, image.size)


def tally(x, y, s, sets):
    out = []
    for n in range(sets):
        for k in range(4):
            out.append(at([(x + n * s * 1.5 + k * s * .24, y), (x + n * s * 1.5 + k * s * .24 + random.uniform(-3, 3), y + s)]))
        out.append(at([(x + n * s * 1.5 - s * .15, y + s * .8), (x + n * s * 1.5 + s * .95, y + s * .2)]))
    return out


def scrawl(name, words):
    """Years of it: everyone who ever stood here with a can, on top of each
    other. words: [text, x, line, height, tool, colour]."""
    size = (1536 * SS, 768 * SS)
    coats = []
    for text, x, y, tall, tool, color in words:
        if text == "crown":
            strokes = crown(x, y, tall)
        elif text == "tally":
            strokes = tally(x, y, tall, 5)
        elif text == "cross":
            strokes = [at([(x, y), (x + tall * 3, y + tall * .7)]), at([(x + tall * .1, y + tall * .8), (x + tall * 2.9, y - tall * .1)])]
        else:
            strokes = g.write(text, x * SS, y * SS, tall * SS, slope=random.uniform(-.07, .05), wobble=1.2, spread=1.2)
        width = max(9, (90 if text == "cross" else tall) * .13) * SS
        coat = g.spray(size, strokes, width, .07, tall * SS) if tool == "spray" else g.brush(size, strokes, width * 1.2, .05, tall * SS) if tool == "brush" else g.chalk(size, strokes, 9 * SS)
        coats.append((coat * random.uniform(.7, 1), color))
    layers(name, size, coats)


OLD_BLUE = (38, 92, 112)
OLD_GREEN = (70, 92, 48)
BONE = (188, 178, 150)
BLACK = (16, 14, 13)


def kings_scrawl_1():
    scrawl("kings_scrawl_1", [
        ("ZONE", 60, 300, 190, "brush", OLD_BLUE), ("SKULLZ", 640, 330, 210, "spray", OLD_GREEN), ("cross", 650, 170, 260, "spray", RED),
        ("NO DOORS", 90, 700, 110, "brush", BONE), ("LIFT", 820, 610, 250, "spray", RED), ("OR LEAVE", 860, 730, 90, "spray", RED),
        ("tally", 120, 420, 74, "chalk", CHALK), ("crown", 420, 230, 230, "spray", RED), ("HOD WAS HERE", 1000, 420, 48, "chalk", CHALK),
        ("SKINNY", 40, 130, 90, "brush", BLACK), ("ELEVENTY", 700, 110, 70, "chalk", CHALK), ("KINGS", 1130, 160, 130, "spray", GOLD),
    ])


def kings_scrawl_2():
    scrawl("kings_scrawl_2", [
        ("RUST", 70, 280, 220, "brush", OLD_GREEN), ("cross", 80, 80, 240, "spray", RED), ("KNEEL", 540, 370, 235, "spray", RED),
        ("PINS AT SIX", 90, 480, 86, "brush", BONE), ("TANNIS OWES", 860, 520, 66, "chalk", CHALK), ("tally", 880, 560, 64, "chalk", CHALK),
        ("crown", 1400, 190, 200, "spray", GOLD), ("GOLD", 120, 700, 190, "spray", GOLD), ("WHO HAS MY BELT", 560, 720, 58, "chalk", CHALK),
        ("THIN IS SIN", 620, 110, 74, "brush", BLACK), ("WREN", 1240, 720, 80, "chalk", CHALK), ("HUNGRY", 470, 600, 84, "brush", BLACK),
    ])


# --- Signs, which the Kings make with whatever's to hand --------------------------------

CARD = (128, 98, 62)
WHITE = (208, 202, 184)
INK = (24, 20, 18)


def torn(size, inset=10):
    """A piece torn off a box: the flap's ragged edge and a few creases."""
    w, h = size
    edge = inset * SS * (.35 + 1.3 * g.noise((h, w), 26 * SS))
    x = np.minimum(np.arange(w), np.arange(w)[::-1])[None, :]
    y = np.minimum(np.arange(h), np.arange(h)[::-1])[:, None]
    return np.clip((np.minimum(x, y) - edge) / (1.5 * SS), 0, 1)


def pen(size, strokes, tall, tool):
    if tool == "spray":
        return g.spray(size, strokes, tall * .15, .045, tall * .8)
    if tool == "brush":
        return g.brush(size, strokes, tall * .2, .035, tall * .7)
    if tool == "marker":
        return g.brush(size, strokes, tall * .15, 0, 1)
    return g.chalk(size, strokes, tall * .095)


def sheet(name, lines, width=1024, card=False, wobble=1.0, crowned=False):
    """A sign that fits its words. lines: (words, how big next to the others,
    tool, colour). Straight on the wall, or on a bit of box."""
    w = width * SS
    left = w * (.075 if card else .04)
    room = w - 2 * left - (w * .16 if crowned else 0)
    def across(words):
        return sum(g.GLYPHS[c][0] + .12 for c in words)
    unit = min(room / (across(words) * big * 1.07) for words, big, _, _ in lines)
    heights = [unit * big for _, big, _, _ in lines]
    top = left * .9 + heights[0] * .12
    h = int(sum(tall * 1.38 for tall in heights) + top + left * .7)
    h += -h % (4 * SS)
    size = (int(w), h)
    coats = [(torn(size) * .98, CARD, True)] if card else []
    if card:
        # Damp, and where it's been folded.
        coats.append((g.noise((h, int(w)), 90 * SS) ** 3 * torn(size) * .8, (70, 50, 30), True))
    y = top
    for (words, big, tool, color), tall in zip(lines, heights):
        y += tall
        spare = room - across(words) * tall
        x = left + max(spare, 0) * random.uniform(.25, .6)
        strokes = g.write(words, x, y, tall, slope=random.uniform(-.018, .01), wobble=wobble, spread=1.2)
        coats.append((pen(size, strokes, tall, tool), color))
        y += tall * .38
    if crowned:
        coats.append((g.spray(size, crown(width * .9, h / SS / 2, width * .11), width * .009 * SS, .05, 60 * SS), RED))
    layers(name, size, coats)


def kings_owed():
    """Tally's hand: the only straight lines on the floor."""
    size = (1200 * SS, 650 * SS)
    strokes = g.write("OWED", 60 * SS, 118 * SS, 84 * SS, wobble=.4, spread=1.2)
    strokes.append(at([(50, 146), (600, 142), (1150, 148)]))
    for k, (who, what) in enumerate([("LAUNDRETTE", "3 WKS"), ("BOILER ROOM", "PAID"), ("OSK, 2-21", "LATE"), ("FLOOR 1", "ALL OF IT")]):
        strokes += g.write(who, 60 * SS, (246 + k * 112) * SS, 62 * SS, wobble=.45, spread=1.2)
        strokes += g.write(what, 730 * SS, (246 + k * 112) * SS, 62 * SS, wobble=.45, spread=1.2)
    layers("kings_owed", size, [(g.chalk(size, strokes, 7 * SS), WHITE)])


RUST = (196, 28, 20)
SIGNS = {
    "kings_2_20": ([("2-20", 1, "brush", WHITE)], dict(width=512)),
    "kings_2_21": ([("2-21", 1, "brush", WHITE)], dict(width=512)),
    "kings_2_22": ([("2-22", 1, "brush", WHITE), ("STORES", .7, "spray", GOLD)], dict(width=512)),
    "kings_2_23": ([("2-23", 1, "brush", WHITE), ("TALLY", .7, "marker", INK)], dict(width=512, card=True, wobble=.5)),
    "kings_2_24": ([("2-24", 1, "brush", WHITE), ("KNOCK", .8, "spray", RUST)], dict(width=512)),
    "kings_2_25": ([("2-25", 1, "brush", WHITE), ("EAT", 1.1, "spray", GOLD)], dict(width=512)),
    "kings_2_26": ([("2-26", 1, "brush", WHITE), ("DIDNT PAY", .62, "spray", RUST)], dict(width=512)),
    "kings_shake": ([("SHAKE IT OFF", 1, "brush", GOLD), ("THEN GET UP", 1, "brush", GOLD)], {}),
    "kings_holding": ([("THEY WERE", .8, "spray", GOLD), ("HOLDING THESE", 1, "spray", GOLD)], {}),
    "kings_eat": ([("EAT BIG", 1.7, "brush", RUST), ("NO SEKONDS TILL", 1, "marker", INK), ("YOU LIFTED", 1.1, "marker", INK)], dict(card=True)),
    "kings_rents": ([("FLATS 2-20 TO 2-26", .8, "brush", WHITE), ("ALL RENTS TO THE KINGS", 1, "spray", RUST)], {}),
    "kings_deliveries": ([("DELIVERIES", 1, "brush", WHITE)], dict(width=768)),
    "kings_ask_tally": ([("GOT PINS?", 1.3, "spray", GOLD), ("ASK TALLY, 2-23", 1, "spray", GOLD), ("NO PINS? LIFT", 1.2, "spray", RUST)], {}),
    "kings_heavier": ([("NOBODY LEAVES HEAVIER", 1, "brush", GOLD), ("THAN THEY CAME IN", 1.05, "brush", GOLD)], dict(width=1536, crowned=True)),
    "kings_floor_3": ([("FLOOR 3", 1, "brush", WHITE)], dict(width=768)),
    "kings_3_shut": ([("3 = SHUT", 1, "spray", RUST)], {}),
    "kings_stair_gym": ([("KINGS' STAIR", 1, "spray", RUST), ("GYM DOWN HERE", .72, "brush", WHITE)], {}),
    "kings_floor_2": ([("FLOOR 2", 1, "spray", GOLD)], dict(width=768, crowned=True)),
    "kings_lab_1": ([("LAB 1", 1, "spray", RUST), ("MIX", .9, "brush", WHITE)], dict(width=512)),
    "kings_lab_2": ([("LAB 2", 1, "spray", RUST), ("BOIL", .85, "brush", WHITE)], dict(width=512)),
    "kings_lab_3": ([("LAB 3", 1, "spray", RUST), ("DRY", .9, "brush", WHITE)], dict(width=512)),
    "kings_lab_4": ([("LAB 4", 1, "spray", RUST), ("PACK", .85, "brush", WHITE)], dict(width=512)),
    "kings_mask_on": ([("MASK ON", 1.2, "spray", GOLD), ("OR FALL OVER", 1, "spray", GOLD)], dict(width=768)),
    "kings_no_smoke": ([("NO SMOKES", 1.2, "brush", RUST), ("IT GOES BANG", 1, "brush", RUST)], dict(width=768)),
    "kings_dont_lick": ([("DONT LICK", 1.2, "spray", GOLD), ("THE TRAYS HOD", 1, "spray", GOLD)], dict(width=768)),
    "kings_knock": ([("KNOCK FIRST", 1.1, "marker", INK), ("- DOC PELL", .7, "marker", INK)], dict(width=768, card=True, wobble=.4)),
    "kings_recipe_1": ([("ORANGE = GOOD", 1, "marker", INK), ("RED = BAD", 1, "marker", INK), ("GREEN = RUN", 1, "marker", (150, 12, 8))], dict(width=768, card=True)),
    "kings_recipe_2": ([("40 TRAYS", 1, "marker", INK), ("200 PINS", 1, "marker", INK), ("0 SLEEP", 1.1, "marker", (150, 12, 8))], dict(width=768, card=True)),
    "kings_keep_out": ([("KEEP OUT", 1.15, "spray", RUST), ("KING SAYS", 1, "spray", RUST)], {}),
    "kings_go_round": ([("GO", 1.2, "spray", RUST), ("ROUND", 1, "spray", RUST)], dict(width=512)),
    "kings_lift_toll": ([("LIFT TOLL 20", 1.15, "spray", RUST), ("WHEN THERES A LIFT", .8, "brush", WHITE)], {}),
    "kings_lift_soon": ([("LIFTS", 1.2, "spray", GOLD), ("SOON. PAY NOW", .8, "brush", WHITE)], dict(width=768)),
    "kings_lift_up": ([("UP = 20", 1, "brush", WHITE), ("DOWN = 20", 1, "brush", WHITE), ("FALL = FREE", 1, "spray", RUST)], dict(width=768)),
    "kings_south": ([("SOUTH SIDE", 1.1, "spray", GOLD), ("PAYS FRIDAY", 1, "spray", RUST)], dict(crowned=True)),
    "kings_held": ([("HELD TILL", 1, "spray", RUST), ("THEY PAY", 1.1, "spray", RUST)], dict(width=768)),
    "kings_shelf": ([("KINGS SHELF", 1, "marker", INK), ("NOT YOURS", 1.1, "marker", (150, 12, 8))], dict(width=768, card=True)),
    "kings_sabos": ([("SABOS EATS", 1, "spray", GOLD), ("CAUSE WE SAY", 1, "spray", RUST)], {}),
    # The gym and the old locker room off it (KingsGym, KingsSweatbox).
    "kings_lift": ([("KINGS LIFT", 1.1, "spray", RUST), ("RATS PAY", 1.25, "spray", RUST)], {}),
    "kings_pumps": ([("KRONOS", 1.5, "brush", GOLD), ("PINS PUMPS DUST", 1, "brush", WHITE), ("KINGS ONLY", 1.1, "spray", RUST)], {}),
    "kings_bag": ([("THE BAG", 1, "brush", WHITE), ("STARTED IT", .8, "brush", WHITE)], dict(width=768)),
    "kings_no_crying": ([("NO CRYING", 1.1, "marker", INK), ("IN THE PITS", 1, "marker", INK), ("GO OUTSIDE", 1, "marker", (150, 12, 8))], dict(width=768, card=True)),
    "kings_sweatbox": ([("THE SWEATBOX", 1, "spray", GOLD)], dict(width=1536, crowned=True)),
    "kings_loud": ([("TOO LOUD?", 1.2, "spray", GOLD), ("LIFT LOUDER", 1, "spray", GOLD)], {}),
    "kings_towel": ([("WHO TOOK MY TOWEL", 1, "marker", INK), ("NOT ME", 1, "marker", (150, 12, 8)), ("WAS YOU", 1.1, "marker", INK)], dict(width=768, card=True)),
    "kings_no_slow": ([("NO SLOW SONGS", 1, "brush", RUST), ("EVER AGAIN", .8, "brush", RUST)], {}),
    "kings_showers": ([("SHOWERS", 1.1, "brush", WHITE), ("BROKE", 1, "spray", RUST), ("DRINK BEER", 1, "spray", GOLD)], dict(width=768)),
    # On the inside of the boards over the railings (KingsBoards).
    "kings_heads_down": ([("HEADS DOWN", 1.2, "spray", RUST), ("HE CANT SHOOT WOOD", .8, "brush", WHITE)], {}),
    "kings_look_hole": ([("LOOKING HOLE", 1, "brush", WHITE), ("NOT A FACE HOLE", .85, "spray", RUST)], dict(width=768)),
    "kings_good_wood": ([("GOOD WOOD", 1.15, "spray", GOLD), ("DONT LEAN", 1, "brush", WHITE)], dict(width=768)),
    "kings_holes": ([("HOLES TODAY", 1, "marker", INK), ("ELEVENTY", 1.2, "marker", (150, 12, 8))], dict(width=768, card=True)),
    "kings_not_a_door": ([("NOT A", 1, "brush", WHITE), ("DOOR", 1.2, "brush", WHITE)], dict(width=512)),
}


def sign(name):
    lines, how = SIGNS[name]
    return lambda: sheet(name, lines, **how)


ALL = {f.__name__: f for f in (kings_crown, kings_two, kings_skinnies, kings_tax, kings_count, kings_three, kings_court, kings_way, kings_scrawl_1, kings_scrawl_2, kings_owed)}
ALL.update({name: sign(name) for name in SIGNS})

if __name__ == "__main__":
    for name in sys.argv[1:] or ALL:
        random.seed("kings:" + name)
        np.random.seed(sum(map(ord, name)))
        ALL[name]()
