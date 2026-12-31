"""The mark of Jakob's Boyz: a skull in a welder's mask, glaring out through
the glass, under half a saw blade and over two crossed pipe wrenches. They
were Mechanicators, so it's cut as a stencil, bridges and all, the way the
block's plant is labelled.

One drawing for everywhere it goes: the walls (war_paint.py), the Relations
page (tools/ui/faction_art), Jakob's armour (tools/character/armour_decals.py).

    python3 tools/world/boyz_mark.py out.png     # to look at it
"""
import math
import sys

import numpy as np
from PIL import Image, ImageDraw

TEETH = 11
CENTRE = (0.0, -.08)


def _turn(points, angle, at=(0, 0)):
    c, s = math.cos(angle), math.sin(angle)
    return [(at[0] + x * c - y * s, at[1] + x * s + y * c) for x, y in points]


def _wrench(side):
    """A pipe wrench, jaws down and out past the chin: (what's painted, what's cut away)."""
    shaft = [(-.062, .0), (.062, .0), (.05, -.3), (-.05, -.3)]
    head = [(-.085, -.28), (.09, -.28), (.09, -.44), (.2, -.47), (.2, -.56), (-.02, -.6), (-.085, -.56)]
    hook = [(-.085, -.5), (-.03, -.5), (-.03, -.74), (.2, -.71), (.235, -.8), (.08, -.92), (-.1, -.88), (-.14, -.7)]
    cut = [[(.045 + k * .05, -.71), (.07 + k * .05, -.665), (.095 + k * .05, -.71)] for k in range(3)]
    def put(shape):
        return _turn([(x * side * 1.25, -y * 1.06) for x, y in shape], -side * .95, (0, .27))
    return [put(s) for s in (shaft, head, hook)], [put(c) for c in cut]


def _saw():
    """The top of a circular saw blade, every tooth raked the same way."""
    out = []
    first, last = math.radians(-196), math.radians(16)
    step = (last - first) / TEETH
    rim = []
    for k in range(TEETH):
        a = first + k * step
        rim += [(.80, a), (1.0, a + step * .16), (.84, a + step * .62)]
    rim.append((.80, last))
    inner = [(.66, last - (last - first) * k / 40) for k in range(41)]
    for r, a in rim + inner:
        out.append((CENTRE[0] + math.cos(a) * r, CENTRE[1] + math.sin(a) * r))
    return out


def _mirror(half):
    """A shape from its right side, top to bottom."""
    return half + [(-x, y) for x, y in reversed(half)]


def shapes():
    """[(polygon, painted or cut away)], bottom to top, y down, about -1..1."""
    out = []
    for side in (-1, 1):
        paint, cut = _wrench(side)
        out += [(p, True) for p in paint] + [(c, False) for c in cut]
    out.append((_saw(), True))
    # Room round the head, so it stands off what's behind it.
    head = _mirror([(.0, -.66), (.2, -.64), (.37, -.55), (.47, -.38), (.5, -.12), (.5, .16), (.42, .34), (.34, .44), (.31, .72), (.0, .78)])
    out.append(([(x * (1.17 if y < .2 else 1.1), y * 1.1 - .005) for x, y in head], False))
    # The crown of the skull, above the mask's brow.
    out.append((_mirror([(.0, -.66), (.2, -.64), (.37, -.55), (.455, -.4), (.46, -.32), (.0, -.41)]), True))
    out.append(([(.1, -.67), (.16, -.68), (.13, -.57), (.2, -.5), (.13, -.43), (.12, -.38), (.09, -.41), (.13, -.5), (.06, -.57)], False))
    # The mask: brow, cheeks, down to a blunt chin over the teeth.
    out.append((_mirror([(.0, -.35), (.47, -.26), (.51, -.06), (.49, .16), (.4, .32), (.3, .42), (.0, .46)]), True))
    # The glass, and what's behind it.
    out.append((_mirror([(.0, -.17), (.38, -.17), (.38, .1), (.0, .1)]), False))
    for side in (-1, 1):
        out.append(([(side * .06, .03), (side * .33, -.115), (side * .33, .03), (side * .2, .065)], True))
    for x, y in ((-.4, -.2), (.4, -.2), (-.4, .17), (.4, .17)):
        out.append(([(x + .026 * math.cos(math.tau * k / 6), y + .026 * math.sin(math.tau * k / 6)) for k in range(6)], False))
    # Breathing slots.
    for k in (-1, 0, 1):
        out.append(([(k * .12 - .024, .2), (k * .12 + .024, .2), (k * .12 + .02, .37), (k * .12 - .02, .37)], False))
    # Bare teeth.
    for k in range(5):
        x = (k - 2) * .115
        top, low = .5, .7 - abs(k - 2) * .025
        out.append(([(x - .047, top), (x + .047, top), (x + .04, low), (x, low + .035), (x - .04, low)], True))
    return out


def mask(size, cx, cy, r):
    """The stencil as an "L" image: white is paint. r is half its height."""
    over = 3
    image = Image.new("L", (size[0] * over, size[1] * over))
    draw = ImageDraw.Draw(image)
    for points, solid in shapes():
        draw.polygon([((cx + x * r) * over, (cy + y * r) * over) for x, y in points], fill=255 if solid else 0)
    return image.resize(size, Image.LANCZOS)


if __name__ == "__main__":
    m = np.asarray(mask((800, 800), 400, 400, 340), np.float32)[..., None] / 255
    page = np.array((38, 38, 40)) * (1 - m) + np.array((88, 200, 168)) * m
    sheet = Image.fromarray(page.astype(np.uint8))
    for k, s in enumerate((96, 48, 28)):
        sheet.paste(sheet.resize((s, s), Image.LANCZOS), (5 + k * 100, 700))
    sheet.save(sys.argv[1])
