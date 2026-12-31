"""Paints what the fight for Floor 3 has left on it (FloorThree): Jakob's
Boyz' writing, what the Kings have put up against it, and the damage: bullet
holes, blood and burns.

The Kings write by hand (kings_graffiti.py). The Boyz were Mechanicators, and
labelled the block's plant for a living: theirs is cut out of card and sprayed
through, in the block's own lettering, with their mark (boyz_mark.py). What
they add to it afterwards is by hand.

    python3 tools/world/war_paint.py [name ...]      # needs numpy and Pillow

Writes assets/kit/decals/boyz_*.png and war_*.png, for GrimeKit.decal().
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import boyz_mark as mark  # noqa: E402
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

FONT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "fonts", "SairaStencilOne-Unclaimed.ttf")


def through(shape, drips=.35, longest=90):
    """A can held over a stencil: `shape` (an "L" image) with hard edges, thin
    where the hand went too fast, creeping under the card, and running where
    it stopped too long. Round it, a ghost of the card's edge."""
    w, h = shape.size
    solid = np.asarray(shape, np.float32) / 255
    under = np.clip(g.blur(solid, 5 * SS) * 1.5, 0, 1) * np.clip(g.noise((h, w), 34 * SS) * 2.4 - 1.25, 0, 1)
    even = np.clip(.5 + .85 * g.noise((h, w), 90 * SS), 0, 1) * np.clip(.72 + .5 * g.noise((h, w), 3 * SS), 0, 1)
    run = Image.new("L", (w, h))
    draw = ImageDraw.Draw(run)
    low = solid[:-1] - solid[1:] > .5
    ys, xs = np.nonzero(low)
    for _ in range(int(drips * w / (24 * SS)) if len(xs) else 0):
        i = random.randrange(len(xs))
        x, y, r = xs[i], ys[i], random.uniform(1.6, 3.4) * SS
        long = random.uniform(.15, 1) ** 2 * longest * SS
        draw.line((x, y - r * 2, x, y + long), fill=235, width=int(r * 1.5))
        draw.ellipse((x - r, y + long - r, x + r, y + long + r), fill=255)
    haze = np.zeros((h, w), np.float32)
    for _ in range(6):
        i = random.randrange(len(xs))
        r = random.uniform(40, 110) * SS
        y, x = np.mgrid[0:h, 0:w].astype(np.float32)
        haze = np.maximum(haze, np.exp(-((x - xs[i]) ** 2 + (y - ys[i]) ** 2) / (r * r)) * random.uniform(.1, .24))
    haze *= .55 + .9 * np.random.rand(h, w).astype(np.float32)
    # Nothing past the picture's own edge.
    x = np.minimum(np.arange(w), np.arange(w)[::-1])[None, :]
    y = np.minimum(np.arange(h), np.arange(h)[::-1])[:, None]
    haze *= np.clip(np.minimum(x, y) / (46. * SS), 0, 1)
    out = np.maximum(solid * even, np.asarray(run, np.float32) / 255 * .95)
    return np.clip(np.maximum(np.maximum(out, under * .6), haze), 0, 1)


def letters(size, words, x, y, tall, room=None):
    """`words` in the block's stencil lettering, capitals `tall` pixels high
    from (x, y) down, squeezed to `room`."""
    font = ImageFont.truetype(FONT, int(tall * SS * 1.42))
    left, top, right, low = font.getbbox(words)
    word = Image.new("L", (right - left, low - top))
    ImageDraw.Draw(word).text((-left, -top), words, font=font, fill=255)
    wide = int(word.width * tall * SS / word.height) if room is None else int(min(room * SS, word.width * 1.25))
    word = word.resize((wide, int(tall * SS)), Image.LANCZOS)
    layer = Image.new("L", size)
    layer.paste(word, (int(x * SS), int(y * SS)))
    return layer


def over(*layers):
    out = layers[0].copy()
    for layer in layers[1:]:
        out.paste(255, (0, 0), layer)
    return out


def sprayed_mark(size, x, y, r):
    return mark.mask(size, x * SS, y * SS, r * SS)


def boyz_mark():
    size = (768 * SS, 768 * SS)
    k.layers("boyz_mark", size, [(through(sprayed_mark(size, 384, 372, 330), .5), GREEN)])


def boyz_tag():
    size = (1280 * SS, 640 * SS)
    k.layers("boyz_tag", size, [
        (through(letters(size, "JAKOB'S", 560, 130, 170, 650), .3), BONE),
        (through(over(sprayed_mark(size, 290, 320, 262), letters(size, "BOYZ", 560, 330, 200, 650)), .5), GREEN),
    ])


def notice(name, lines, width=1024, marked=0, arrow=0, by_hand=(), under=0):
    """A notice that fits its words. lines: (words, how tall, colour), every
    one spread to the same width. marked: how much of the width their mark
    takes, on the left; arrow: how much an arrow that way does. by_hand: (words, x, line, height, tool, colour), added
    afterwards, for which there's `under` more at the bottom."""
    pad = 52
    left = pad + (width * (marked + arrow) + 20 if marked or arrow else 0)
    height = int(sum(tall * 1.22 for _, tall, _ in lines) - lines[-1][1] * .22 + pad * 2 + 26)
    if marked:
        height = max(height, int(width * marked + pad * 1.6))
    height += -height % 4
    size = (width * SS, (height + under) * SS)
    y = (height - 26 - sum(tall * 1.22 for _, tall, _ in lines) + lines[-1][1] * .22) / 2
    by_colour = {}
    if marked:
        by_colour[GREEN] = [sprayed_mark(size, pad + width * marked / 2, height / 2, width * marked / 2)]
    if arrow:
        a, c = width * arrow, height / 2
        head = Image.new("L", size)
        ImageDraw.Draw(head).polygon(k.at([(pad, c), (pad + a * .55, c - a * .5), (pad + a * .55, c - a * .2), (pad + a, c - a * .2), (pad + a, c + a * .2), (pad + a * .55, c + a * .2), (pad + a * .55, c + a * .5)]), fill=255)
        by_colour[GREEN] = [head]
    for words, tall, colour in lines:
        by_colour.setdefault(colour, []).append(letters(size, words, left, y, tall, width - pad - left))
        y += tall * 1.22
    coats = [(through(over(*shapes)), colour) for colour, shapes in by_colour.items()]
    for words, x, line, tall, tool, colour in by_hand:
        coats.append((k.pen(size, g.write(words, x * SS, line * SS, tall * SS, slope=-.05, wobble=1.2, spread=1.2), tall * SS, tool), colour))
    k.layers(name, size, coats)


def boyz_scrap():
    """The Kings' crown, written off."""
    size = (900 * SS, 760 * SS)
    crown = np.clip(g.spray(size, k.crown(450, 330, 520), 34 * SS, .05, 90 * SS), 0, 1)
    cross = [k.at([(120, 110), (450, 330), (790, 560)]), k.at([(800, 90), (460, 340), (110, 590)])]
    k.layers("boyz_scrap", size, [
        (crown * .85, RED), (np.clip(g.spray(size, cross, 40 * SS, .1, 100 * SS), 0, 1), GREEN),
        (through(letters(size, "SCRAP", 170, 580, 130, 560), .5), BONE),
    ])


def boyz_count():
    """A service record: a crown for every King, crossed through."""
    size = (1280 * SS, 560 * SS)
    crowns, struck = [], []
    for n in range(14):
        x, y = 130 + (n % 7) * 170, 270 + (n // 7) * 150
        crowns += k.crown(x, y, 105)
        if n < 11:
            struck.append(k.at([(x - 66, y + 62 + random.uniform(-9, 9)), (x + 70, y - 74 + random.uniform(-9, 9))]))
    k.layers("boyz_count", size, [
        (through(letters(size, "KINGS OUT OF SERVICE", 60, 50, 92, 1160), .2), BONE),
        (np.clip(g.spray(size, crowns, 8 * SS, 0, 1), 0, 1), BONE),
        (np.clip(g.spray(size, struck, 15 * SS, .06, 60 * SS), 0, 1), GREEN),
    ])


def boyz_mural():
    """The big one, over the front they hold, for the Kings to look at."""
    size = (1536 * SS, 1024 * SS)
    # Black first, off a roller, so it shows from across the shaft.
    rows = [k.at([(90 + random.uniform(-50, 40), y), (520, y + random.uniform(-10, 10)), (1000, y + random.uniform(-10, 10)), (1440 + random.uniform(-50, 50), y + random.uniform(-10, 10))]) for y in range(80, 960, 46)]
    black = np.clip(g.brush(size, rows, 74 * SS, .04, 90 * SS), 0, 1)
    k.layers("boyz_mural", size, [
        (black * .92, (17, 17, 18)),
        (through(letters(size, "JAKOB'S BOYZ", 170, 800, 132, 1200), .4), BONE),
        (through(sprayed_mark(size, 768, 400, 385), .8, 150), GREEN),
    ])


NOTICES = {
    "boyz_three": ([("FLOOR 3", 190, GREEN), ("PROPERTY OF JAKOB", 92, BONE)], dict(marked=.26)),
    "boyz_bleed": ([("BLEED KINGS", 150, GREEN), ("BEFORE SERVICING", 96, BONE)], {}),
    "boyz_vote": ([("ALL IN FAVOUR", 84, BONE), ("JAKOB", 220, GREEN)], dict(by_hand=[("CARRIED", 520, 440, 78, "chalk", CHALK)])),
    "boyz_four": ([("PLANT DECK 4", 84, BONE), ("SEALED", 150, GREEN), ("NO ONE GOES UP", 80, BONE)], dict(width=768)),
    "boyz_out": ([("COMMITTEE", 120, BONE), ("OUT OF ORDER", 130, GREEN)], {}),
    "boyz_lift": ([("LIFTS DEAD", 150, GREEN)], dict(width=900, by_hand=[("SO WAS HE", 330, 262, 64, "chalk", CHALK)])),
    "boyz_danger": ([("DANGER", 190, GREEN), ("OF DEATH", 110, BONE)], dict(marked=.3, under=84, by_hand=[("THAT'S US", 540, 520, 84, "spray", GREEN)])),
    "boyz_running": ([("WE KEPT IT RUNNING", 100, BONE), ("WE CAN STOP IT", 140, GREEN)], {}),
    "boyz_more": ([("MORE KINGS", 130, BONE), ("THIS WAY", 130, GREEN)], dict(arrow=.24)),
}
# Stuck up about the place, by hand.
SIGNS = {
    "boyz_bang": ([("DON'T HOLD IT", .8, "brush", BLACK), ("NEAR YOUR FACE", .75, "brush", BLACK)], dict(card=True)),
    "boyz_shells": ([("GOOD ONES", 1, "brush", BLACK)], dict(width=512, card=True)),
    "boyz_shells_2": ([("OTHER ONES", 1, "brush", BLACK)], dict(width=512, card=True)),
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


def posted(name):
    lines, how = NOTICES[name]
    return lambda: notice(name, lines, **how)


def sign(name):
    lines, how = SIGNS[name]
    return lambda: k.sheet(name, lines, **how)


ALL = {f.__name__: f for f in (boyz_mark, boyz_tag, boyz_scrap, boyz_count, boyz_mural, war_blood_pool, war_blood_spray, war_blood_drag, war_blood_hand, war_holes_1, war_holes_2, war_holes_3, war_burn)}
ALL.update({name: sign(name) for name in SIGNS})
ALL.update({name: posted(name) for name in NOTICES})

if __name__ == "__main__":
    for name in sys.argv[1:] or ALL:
        random.seed("war:" + name)
        np.random.seed(sum(map(ord, name)))
        ALL[name]()
