"""The tools Dagbore's company outlet sells (scripts/dagbore/company_outlet.gd),
built in the same grip frame as the other melee weapons (see models.py) and
exported by export_dagbore.py.
"""

from __future__ import annotations

import math

import models
from models import ring, slab, tape, wood, wrap
from render import assign, box, lathe, leather, painted_metal, rust_metal, tube

ORDER = ["dagbore_pick", "pry_bar"]
## Company orange, as in DagboreEmblem.EMBER.
ORANGE = (0.55, 0.15, 0.012)


def build_dagbore_pick(paths):
    """A miner's pick, new enough to have its paint: an ash shaft, a forged
    head with one point and one chisel end, and the company's orange band.
    Two hands. The point strikes."""
    ash = wood("PickAsh", (0.34, 0.2, 0.09), (0.12, 0.065, 0.028), grime=0.35, seed=7.0)
    steel = rust_metal("PickSteel", (0.3, 0.3, 0.31), 0.25, 30.0, 0.3)
    paint = painted_metal("PickPaint", ORANGE, 0.3, 0.45, 20.0)
    hide = leather("PickGripHide", (0.02, 0.013, 0.008), (0.1, 0.06, 0.035), 0.6, 0.3)

    def oval(theta, z):
        # Fatter at the heel of the shaft and just under the head.
        return 1.0 + 0.22 * max(0.0, 1.0 - (z + 0.22) / 0.07) + 0.12 * max(0.0, (z - 0.45) / 0.15)
    shaft = lathe("PickShaft", ring(0.0165, -0.22, 0.655), 24, radial=oval)
    shaft.scale = (0.85, 1.15, 1.0)
    assign(shaft, ash)
    # The head: a long bow of steel, thinning to a point one way and spreading
    # to a chisel the other.
    top = [(-0.31, 0.545), (-0.22, 0.598), (-0.12, 0.632), (-0.04, 0.648), (0.04, 0.648), (0.12, 0.632), (0.2, 0.6), (0.262, 0.562)]
    under = [(0.25, 0.547), (0.19, 0.575), (0.12, 0.598), (0.04, 0.6), (-0.04, 0.6), (-0.12, 0.598), (-0.21, 0.575)]

    def thin(y, z):
        if y < 0:
            return min(0.9, max(0.0, (-y - 0.06) / 0.25) * 0.9)
        return min(0.35, max(0.0, (y - 0.06) / 0.2) * 0.35)
    head = slab("PickHead", top + under, 0.036, edge_thin=thin, bevel=0.003)
    assign(head, steel)
    eye = box("PickEye", (0.05, 0.075, 0.075), 0.008, 3, (0.0, 0.0, 0.622))
    assign(eye, paint)
    band = lathe("PickBand", [(0.0, 0.29), (0.0195, 0.29), (0.02, 0.293), (0.02, 0.357), (0.0195, 0.36), (0.0, 0.36)], 24)
    band.scale = (0.88, 1.18, 1.0)
    assign(band, paint)
    grip = wrap("PickGrip", 0.0185, -0.19, 0.05, hide, 9.0, 2.0)
    grip.scale = (0.9, 1.15, 1.0)
    # The wedge that holds the head on.
    wedge = box("PickWedge", (0.006, 0.03, 0.012), 0.001, 2, (0.0, 0.0, 0.66))
    assign(wedge, steel)
    return [shaft, head, eye, band, grip, wedge]


def build_pry_bar(paths):
    """A wrecking bar: hexagonal steel, a swan neck with a split claw at the
    top, a flat chisel at the bottom, and the paint still on the middle."""
    paint = painted_metal("PryPaint", ORANGE, 0.3, 0.5, 22.0)
    steel = rust_metal("PrySteel", (0.32, 0.32, 0.33), 0.25, 40.0, 0.28)
    bar = lathe("PryBar", [(0.0, -0.13), (0.0115, -0.13), (0.0115, 0.43), (0.0, 0.43)], 6)
    for face in bar.data.polygons:
        face.use_smooth = False
    assign(bar, paint)
    neck = tube("PryNeck", [(0.0, 0.0, 0.42), (0.0, 0.004, 0.465), (0.0, -0.006, 0.505), (0.0, -0.034, 0.525), (0.0, -0.06, 0.516)], 0.0112, steel)
    parts = [bar, neck]
    for side in (-1.0, 1.0):
        # Two fingers, with the slot for the nail between them.
        claw = slab("PryClaw", [(-0.05, 0.528), (-0.05, 0.506), (-0.105, 0.462), (-0.11, 0.466), (-0.085, 0.505)], 0.0105, edge_thin=lambda y, z: max(0.0, min(0.5, (-y - 0.06) / 0.09)), bevel=0.001)
        claw.location = (side * 0.0085, 0.0, 0.0)
        claw.rotation_euler = (0.0, 0.0, side * 0.09)
        assign(claw, steel)
        parts.append(claw)
    chisel = slab("PryChisel", [(-0.013, -0.125), (0.013, -0.125), (0.017, -0.18), (0.017, -0.2), (-0.017, -0.2), (-0.017, -0.18)], 0.018, edge_thin=lambda y, z: max(0.0, min(0.85, (-z - 0.13) / 0.07)), bevel=0.001)
    assign(chisel, steel)
    parts.append(chisel)
    grip = wrap("PryGrip", 0.0145, -0.1, 0.07, tape("PryTape", (0.03, 0.03, 0.032), 0.4, 4.0), 9.0, 4.0)
    parts.append(grip)
    return parts


BUILDERS = {"dagbore_pick": build_dagbore_pick, "pry_bar": build_pry_bar}


def build(item: str, paths):
    return BUILDERS[item](paths)


def icon_builder(item: str):
    models.BUILDERS.update(BUILDERS)
    return models.icon_builder(item)
