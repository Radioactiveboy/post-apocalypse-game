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

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "den"))
import graffiti as g  # noqa: E402

SS = g.SS
RED = (178, 26, 20)
GOLD = (222, 148, 38)
CHALK = (206, 200, 180)

# As graffiti.GLYPHS: y 0 is the top of a capital, 1 the line.
g.GLYPHS.update({
    "B": (.56, [[(.08, .0), (.07, 1.0)], [(.08, .02), (.44, .08), (.44, .4), (.1, .47), (.52, .56), (.5, .94), (.07, .98)]]),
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


ALL = {f.__name__: f for f in (kings_crown, kings_two, kings_skinnies, kings_tax, kings_count, kings_three)}

if __name__ == "__main__":
    for name in sys.argv[1:] or ALL:
        random.seed("kings:" + name)
        np.random.seed(sum(map(ord, name)))
        ALL[name]()
