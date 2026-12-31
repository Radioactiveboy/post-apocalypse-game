"""Paints what the fight for Floor 3 has left on it (FloorThree): Jakob's
Boyz' writing, what the Kings have put up against it, and the damage: bullet
holes, blood and burns.

The letters come from the Kings' (kings_graffiti.py), in the Boyz' colour.

    python3 tools/world/war_paint.py [name ...]      # needs numpy and Pillow

Writes assets/kit/decals/boyz_*.png and war_*.png, for GrimeKit.decal().
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kings_graffiti as k  # noqa: E402
from kings_graffiti import g  # noqa: E402

SS = k.SS
# Copper paint gone green, off a drum somebody found.
GREEN = (58, 158, 134)
BONE = (208, 204, 188)
RED = k.RED
CHALK = k.CHALK
BLACK = (22, 20, 19)

g.GLYPHS["-"] = (.42, [[(.04, .56), (.38, .52)]])


# --- Words -------------------------------------------------------------------------------

def barrel(cx, cy, s):
    """A J hung on a length of pipe with a shot leaving it: their mark."""
    def p(points):
        return k.at([(cx + x * s, cy + y * s) for x, y in points])
    return [
        p([(-.62, -.42), (.3, -.45)]), p([(.04, -.44), (.06, .22), (-.1, .5), (-.36, .42), (-.44, .18)]),
        p([(.46, -.46), (.7, -.47)]), p([(.44, -.62), (.6, -.74)]), p([(.45, -.3), (.6, -.18)]),
    ]


def boyz_mark():
    size = (576 * SS, 576 * SS)
    k.save("boyz_mark", g.spray(size, barrel(280, 310, 330), 34 * SS, .07, 130 * SS), GREEN)


def boyz_tag():
    size = (1200 * SS, 640 * SS)
    strokes = g.write("JAKOB'S", 50 * SS, 270 * SS, 205 * SS, slope=-.03, wobble=1.0, spread=1.35)
    strokes += g.write("BOYZ", 130 * SS, 560 * SS, 235 * SS, slope=-.04, wobble=1.0, spread=1.5)
    strokes += barrel(1040, 440, 150)
    k.save("boyz_tag", g.spray(size, strokes, 28 * SS, .07, 120 * SS), GREEN)


SIGNS = {
    "boyz_three": ([("THREE", 1.2, "spray", GREEN), ("IS JAKOB'S", .9, "spray", GREEN)], {}),
    "boyz_bleed": ([("KINGS", 1, "brush", BONE), ("BLEED", 1.25, "spray", GREEN)], dict(width=768)),
    "boyz_vote": ([("ALL IN FAVOUR", .8, "chalk", CHALK), ("JAKOB", 1.3, "spray", GREEN), ("CARRIED", .9, "chalk", CHALK)], {}),
    "boyz_bang": ([("DON'T HOLD IT", .8, "brush", BLACK), ("NEAR YOUR FACE", .75, "brush", BLACK)], dict(card=True)),
    "boyz_shells": ([("GOOD ONES", 1, "brush", BLACK)], dict(width=512, card=True)),
    "boyz_shells_2": ([("OTHER ONES", 1, "brush", BLACK)], dict(width=512, card=True)),
    "boyz_four": ([("NO ONE", 1, "spray", GREEN), ("GOES UP", 1.1, "spray", GREEN)], dict(width=768)),
    "boyz_out": ([("COMMITTEE", 1, "brush", BONE), ("IS OUT", 1.1, "spray", GREEN)], dict(width=900)),
    "boyz_lift": ([("LIFT DEAD", 1, "spray", GREEN), ("SO WAS HE", .8, "chalk", CHALK)], dict(width=768)),
    "war_hold": ([("HOLD", 1.3, "spray", RED), ("THREE", 1, "spray", RED)], dict(width=768, crowned=False)),
    "war_nine": ([("NINE CAME UP", 1, "chalk", CHALK), ("FOUR HERE", 1, "chalk", CHALK)], dict(width=900)),
    "war_duck": ([("HEADS DOWN", 1, "brush", BLACK), ("PAST HERE", .9, "brush", BLACK)], dict(width=700, card=True)),
    "war_quiet": ([("SICK BAY", 1.1, "brush", BONE), ("NO SHOUTING", .8, "brush", BONE)], dict(width=700)),
}


# --- Damage ------------------------------------------------------------------------------

def put(name, rgb, alpha):
    image = Image.fromarray(np.dstack([np.clip(rgb, 0, 255), np.clip(alpha, 0, 1) * 255]).astype(np.uint8), "RGBA")
    path = os.path.normpath(os.path.join(g.OUT, name + ".png"))
    image.resize((image.width // SS, image.height // SS), Image.LANCZOS).save(path)
    print(path)


def dried(shape, wet, dry):
    """Blood, darker where it's thick and brown where it's gone off."""
    mix = np.clip(g.noise(shape, 60) * 1.3 - .15, 0, 1)[..., None]
    return np.array(wet, np.float32) * (1 - mix) + np.array(dry, np.float32) * mix


def war_blood_pool():
    s = 512 * SS
    y, x = np.mgrid[0:s, 0:s].astype(np.float32) / s - .5
    field = np.zeros((s, s), np.float32)
    for _ in range(9):
        a, d = random.random() * math.tau, random.uniform(0, .2)
        r = random.uniform(.07, .17)
        field += np.exp(-(((x - math.cos(a) * d) / r) ** 2 + ((y - math.sin(a) * d * .7) / (r * .8)) ** 2))
    field += (g.noise((s, s), 70) - .5) * .5
    alpha = np.clip((field - .55) * 9, 0, 1)
    # A skin at the edge where it dried first.
    rim = np.clip(1 - np.abs(field - .66) * 6, 0, 1)
    rgb = dried((s, s), (62, 5, 4), (44, 12, 8)) * (1 - .45 * rim[..., None])
    put("war_blood_pool", rgb, alpha * .95 * np.clip((.5 - np.hypot(x, y)) * 14, 0, 1))


def war_blood_spray():
    """Thrown up a wall, heavy at the middle, runs off the big drops."""
    s = 512 * SS
    layer = Image.new("L", (s, s))
    draw = ImageDraw.Draw(layer)
    for _ in range(420):
        a, d = random.gauss(-1.1, .75), abs(random.gauss(0, .19))
        x, y = s * (.42 + math.cos(a) * d * 1.3), s * (.56 + math.sin(a) * d * 1.2)
        r = s * random.uniform(.002, .02) * max(.25, 1 - d * 2.4)
        long = 1 + d * random.uniform(2, 9)
        for t in np.linspace(0, 1, 9):
            q = r * (1 - .7 * t)
            px, py = x + math.cos(a) * r * long * t, y + math.sin(a) * r * long * t
            draw.ellipse((px - q, py - q, px + q, py + q), fill=255)
        if r > s * .012 and random.random() < .5:
            for t in range(int(random.uniform(.05, .26) * s)):
                q = r * .22
                draw.ellipse((x - q, y + t - q, x + q, y + t + q), fill=235)
    alpha = g.blur(np.asarray(layer, np.float32) / 255, 1.4)
    put("war_blood_spray", dried((s, s), (74, 6, 5), (50, 13, 8)), alpha * .94)


def war_blood_drag():
    """Somebody dragged off by the feet."""
    w, h = 1024 * SS, 320 * SS
    x, y = np.meshgrid(np.linspace(0, 1, w, dtype=np.float32), np.linspace(-1, 1, h, dtype=np.float32))
    middle = .16 * np.sin(x * 5 + 1) + .05 * np.sin(x * 17)
    streak = np.asarray(Image.fromarray(np.random.rand(h // 5, 14).astype(np.float32), "F").resize((w, h), Image.BICUBIC))
    width = .42 * (1 - .45 * x)
    body = np.clip((width - np.abs(y - middle)) * 7, 0, 1)
    alpha = body * np.clip(streak * 1.7 - .25 - x * .75, 0, 1) * np.clip(x * 12, 0, 1) * np.clip((1 - x) * 5, 0, 1)
    put("war_blood_drag", dried((h, w), (66, 6, 4), (46, 13, 8)), alpha * .9)


def war_blood_hand():
    """A hand that went down the wall with its owner."""
    s = 256 * SS
    layer = Image.new("L", (s, s * 2))
    draw = ImageDraw.Draw(layer)
    palm = (s * .5, s * .62)
    draw.ellipse((palm[0] - s * .17, palm[1] - s * .17, palm[0] + s * .17, palm[1] + s * .2), fill=235)
    for a, long in [(-2.75, .25), (-2.0, .34), (-1.62, .38), (-1.25, .35), (-.85, .28)]:
        for t in np.linspace(.4, 1, 22):
            q = s * .042 * (1.05 - .25 * t)
            px, py = palm[0] + math.cos(a) * s * (long * t + .06), palm[1] + math.sin(a) * s * (long * t + .06)
            draw.ellipse((px - q, py - q, px + q, py + q), fill=250)
    hand = np.asarray(layer, np.float32) / 255
    slid = np.zeros_like(hand)
    for step in range(0, int(s * 1.0), 8):
        slid = np.maximum(slid, np.roll(hand, step, 0) * (1 - step / (s * 1.05)) * .6)
    grain = np.clip(g.noise(hand.shape, 7) * 1.5 - .1, 0, 1)
    streaks = np.asarray(Image.fromarray(np.random.rand(3, s // 9).astype(np.float32), "F").resize((s, s * 2), Image.BICUBIC))
    alpha = np.maximum(g.blur(hand, 2) * grain, g.blur(slid, 3) * np.clip(streaks * 1.6 - .35, 0, 1))
    put("war_blood_hand", dried(hand.shape, (80, 7, 5), (54, 13, 8)), alpha * .92)


def holes(name, w, h, spots):
    """Rounds in concrete: a dark hole, the plaster knocked off round it and
    cracks. spots: (x, y, size) in pixels."""
    w, h = w * SS, h * SS
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    rgb = np.full((h, w, 3), 120.0, np.float32)
    alpha = np.zeros((h, w), np.float32)
    lumps = g.noise((h, w), 9 * SS)
    for cx, cy, r in spots:
        cx, cy, r = cx * SS, cy * SS, r * SS
        d = np.hypot(x - cx, y - cy) / r
        a = np.arctan2(y - cy, x - cx)
        ragged = 1 + .28 * np.sin(a * 3 + cx) + .18 * np.sin(a * 7 + cy) + (lumps - .5) * .8
        chip = np.clip((ragged - d) * 5, 0, 1)
        # Lit from above: the lower lip of the crater catches it.
        shade = np.clip(.62 + .3 * np.sin(a) * np.clip(d, 0, 1) + (lumps - .5) * .35, 0, 1.2)
        tone = np.stack([158 * shade, 150 * shade, 138 * shade], -1)
        rgb = rgb * (1 - chip[..., None]) + tone * chip[..., None]
        alpha = np.maximum(alpha, chip * .96)
        soot = np.clip((.46 - d) * 6, 0, 1)
        rgb *= 1 - .95 * soot[..., None]
        for _ in range(random.randint(0, 2)):
            way, long = random.random() * math.tau, r * random.uniform(1.4, 2.2)
            off = np.abs(np.angle(np.exp(1j * (a - way + (lumps - .5) * .2)))) * np.hypot(x - cx, y - cy)
            crack = np.clip(1.7 * SS - off, 0, 1) * (np.hypot(x - cx, y - cy) < long) * (d > .8)
            rgb = np.where((crack > .3)[..., None], 26, rgb)
            alpha = np.maximum(alpha, crack * .6)
    put(name, rgb, alpha)


def war_holes_1():
    holes("war_holes_1", 512, 512, [(random.gauss(256, 95), random.gauss(256, 95), random.uniform(20, 38)) for _ in range(15)])


def war_holes_2():
    """A burst, walking along the wall."""
    holes("war_holes_2", 1024, 320, [(70 + i * 82 + random.uniform(-20, 20), 215 - i * 9 + random.gauss(0, 26), random.uniform(22, 36)) for i in range(11)])


def war_holes_3():
    """Shot: one bad place and a ring of little ones."""
    spots = [(256 + math.cos(a) * d, 256 + math.sin(a) * d, random.uniform(8, 16)) for a, d in [(random.random() * math.tau, abs(random.gauss(0, 95))) for _ in range(38)]]
    holes("war_holes_3", 512, 512, spots + [(256, 250, 62), (300, 285, 40)])


def war_burn():
    """Where a bottle of something broke: soot up the wall in tongues."""
    w, h = 768 * SS, 768 * SS
    x, y = np.meshgrid(np.linspace(-1, 1, w, dtype=np.float32), np.linspace(1, 0, h, dtype=np.float32))
    tongues = .5 * g.noise((h, w), 120 * SS) + .3 * np.asarray(Image.fromarray(np.random.rand(3, 14).astype(np.float32), "F").resize((w, h), Image.BICUBIC)) + .2 * g.noise((h, w), 26 * SS)
    tongues *= np.clip((1 - y) * 3, 0, 1)
    reach = (1.05 - np.abs(x) ** 1.7 * 1.15) * (.45 + .85 * tongues)
    alpha = np.clip((reach - y) * 1.9, 0, 1) * np.clip(y * 9 + .3, 0, 1) * np.clip((1 - np.abs(x)) * 5, 0, 1)
    ash = np.clip(g.noise((h, w), 34 * SS) * 2.6 - 1.75, 0, 1) * np.clip(1 - y * 2.4, 0, 1)
    rgb = np.array((13, 11, 10), np.float32) * (1 - ash[..., None]) + np.array((104, 98, 92), np.float32) * ash[..., None]
    put("war_burn", rgb, alpha * .95)


def sign(name):
    lines, how = SIGNS[name]
    return lambda: k.sheet(name, lines, **how)


ALL = {f.__name__: f for f in (boyz_mark, boyz_tag, war_blood_pool, war_blood_spray, war_blood_drag, war_blood_hand, war_holes_1, war_holes_2, war_holes_3, war_burn)}
ALL.update({name: sign(name) for name in SIGNS})

if __name__ == "__main__":
    for name in sys.argv[1:] or ALL:
        random.seed("war:" + name)
        np.random.seed(sum(map(ord, name)))
        ALL[name]()
