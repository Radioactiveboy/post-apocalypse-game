"""What Jakob's Boyz shoot at people with (scripts/world/floor_three/), built
in code: a pistol made from water pipe, a slam gun made from more of it, and
a machine pistol made from a bed frame. The same geometry makes the in-game
models (export_boyz.py) and the backpack icons (tools/ui/item_icons/render.py).

In the grip frame models.py describes, as RuneTech's are (runetech.py): the
origin is the middle of the right hand's grip, +Z runs up out of the fist and
-Y is the way the barrel points.
"""

from __future__ import annotations

import math
import random

import bpy
from mathutils import Matrix

from render import assign, box, lathe, painted_metal, rust_metal, tube
from models import place, slab, tape, wood, wrap
from runetech import barrel, trigger

GREEN = (0.05, 0.36, 0.28)

ORDER = ["pipe_pistol", "slam_gun", "rattler"]


def pipe(name: str = "GunPipe", rust: float = 0.55, tone: float = 0.24):
    """Plumbing, until lately."""
    return rust_metal(name, (tone, tone * 0.98, tone * 0.94), rust, 45.0, 0.42)


def plate(name: str = "GunPlate"):
    return rust_metal(name, (0.2, 0.19, 0.18), 0.4, 34.0, 0.45)


def bolt(at, material, axis: str = "x", radius: float = 0.0055, long: float = 0.01):
    head = lathe("Bolt", [(0.0, 0.0), (radius, 0.0), (radius, long * 0.7), (radius * 0.7, long), (0.0, long)], 6)
    turn = {"x": (0, math.radians(90), 0), "-x": (0, math.radians(-90), 0), "z": (0, 0, 0)}[axis]
    place(head, at, turn)
    assign(head, material)
    return head


def clip(y: float, z: float, radius: float, material):
    """A jubilee clip: a band round the lot, and its screw."""
    band = lathe("Clip", [(radius, -0.006), (radius + 0.0018, -0.006), (radius + 0.0018, 0.006), (radius, 0.006)], 28)
    place(band, (0, y, z), (math.radians(90), 0, 0))
    screw = box("Screw", (0.02, 0.013, 0.009), 0.002, 2, (0.004, y, z + radius + 0.004))
    for part in (band, screw):
        assign(part, material)
    return [band, screw]


def chunk(material, back: float = 0.0, thick: float = 0.03):
    """A grip sawn out of a floorboard."""
    outline = [(-0.02, 0.052), (0.028, 0.052), (0.02, 0.012), (0.033, -0.06), (-0.012, -0.07), (-0.021, -0.02)]
    grip = slab("Grip", [(y + back, z) for y, z in outline], thick, bevel=0.004)
    assign(grip, material)
    return grip


def build_pipe_pistol(paths):
    """One length of water pipe, one door bolt, half a table leg."""
    steel, sheet, board, rag = pipe(), plate(), wood("GunWood", (0.3, 0.2, 0.11), (0.12, 0.075, 0.04), 0.6), tape("GunTape", (0.045, 0.045, 0.05), 0.4)
    parts = [chunk(board), wrap("GripTape", 0.0225, -0.045, -0.012, rag, 4.0, 3.0)]
    parts.append(barrel("Barrel", 0.0125, 0.035, -0.17, 0.083, steel, 0.0075))
    # The elbow it came with, still screwed on the back.
    parts.append(barrel("Cap", 0.0185, 0.052, 0.016, 0.083, steel))
    parts.append(barrel("Collar", 0.0165, -0.128, -0.15, 0.083, steel))
    frame = slab("Frame", [(-0.095, 0.045), (0.03, 0.045), (0.034, 0.07), (-0.1, 0.072)], 0.024, bevel=0.002)
    assign(frame, sheet)
    parts.append(frame)
    parts += trigger(sheet, -0.04, 0.05)
    parts += clip(-0.072, 0.075, 0.0215, sheet) + clip(-0.018, 0.075, 0.0215, sheet)
    # The bolt off a lavatory door, for a hammer, and a spring to throw it.
    parts.append(tube("Hammer", [(0.0, 0.05, 0.083), (0.0, 0.072, 0.084), (0.018, 0.076, 0.094), (0.026, 0.074, 0.098)], 0.0042, steel))
    parts.append(tube("Spring", [(math.cos(k * 0.9) * 0.009, 0.05 + k * 0.0011, 0.083 + math.sin(k * 0.9) * 0.009) for k in range(20)], 0.0013, sheet))
    mark = [box("Mark", (0.0012, size[0], size[1]), 0.0, 1, (0.0126, y, z)) for size, y, z in (((0.034, 0.005), -0.06, 0.066), ((0.005, 0.016), -0.052, 0.058))]
    paint = painted_metal("GunGreen", GREEN, 0.2, 0.5, 60.0)
    for m in mark:
        assign(m, paint)
    parts += mark
    for y in (-0.085, 0.02):
        parts += [bolt((0.012, y, 0.057), sheet), bolt((-0.012, y, 0.057), sheet, "-x")]
    front = box("Sight", (0.003, 0.012, 0.012), 0.0005, 1, (0, -0.16, 0.1))
    assign(front, sheet)
    return parts + [front]


def build_slam_gun(paths):
    """Two pipes, one inside the other. Pull the front one back hard."""
    steel, dark, sheet = pipe("SlamPipe", 0.6), pipe("SlamOuter", 0.35, 0.15), plate("SlamPlate")
    board, rag = wood("SlamWood", (0.34, 0.23, 0.13), (0.13, 0.08, 0.045), 0.65, 0.15), tape("SlamTape", (0.3, 0.27, 0.2), 0.5)
    parts = [chunk(board, thick=0.034)]
    parts.append(barrel("Receiver", 0.0205, 0.045, -0.24, 0.088, dark))
    parts.append(barrel("Cap", 0.026, 0.064, 0.03, 0.088, steel))
    parts.append(barrel("Barrel", 0.0155, -0.2, -0.57, 0.088, steel, 0.0105))
    parts.append(barrel("Muzzle", 0.0195, -0.545, -0.572, 0.088, steel, 0.0105))
    # A stock off a kitchen chair, held on with whatever there was.
    stock = slab("Stock", [(0.03, 0.1), (0.03, 0.045), (0.14, 0.025), (0.3, -0.045), (0.325, 0.06), (0.17, 0.085)], 0.03, bevel=0.005)
    assign(stock, board)
    parts.append(stock)
    parts += clip(0.02, 0.083, 0.029, sheet) + clip(-0.05, 0.083, 0.0265, sheet) + clip(-0.215, 0.088, 0.0225, sheet)
    under = slab("Frame", [(-0.13, 0.045), (0.03, 0.045), (0.03, 0.07), (-0.14, 0.07)], 0.026, bevel=0.002)
    assign(under, sheet)
    parts.append(under)
    parts += trigger(sheet, -0.045, 0.048)
    # The fore-grip he slams it with: a broom handle, taped on.
    handle = lathe("Fore", [(0.0, -0.085), (0.015, -0.083), (0.0165, -0.03), (0.0145, 0.0), (0.0, 0.0)], 16)
    place(handle, (0, -0.33, 0.076))
    assign(handle, board)
    parts.append(handle)
    for k in range(7):
        r = 0.0192 + 0.0008 * (k % 3)
        band = lathe("Tape", [(0.0155, -0.0075), (r, -0.0075), (r, 0.0075), (0.0155, 0.0075)], 20)
        place(band, (0, -0.292 - k * 0.0125, 0.088), (math.radians(90 + (k % 3 - 1) * 5), 0, 0))
        assign(band, rag)
        parts.append(band)
    parts += [bolt((x, y, 0.057), sheet, side) for y in (-0.1, 0.0) for x, side in ((0.013, "x"), (-0.013, "-x"))]
    # Spares, through a strip of inner tube.
    red, cap = painted_metal("SlamShell", (0.42, 0.04, 0.025), 0.05, 0.1, 80.0), rust_metal("SlamBrass", (0.5, 0.34, 0.12), 0.1, 90.0, 0.3)
    for k in range(3):
        hull = lathe("Hull", [(0.0, 0.0), (0.0098, 0.0), (0.0098, 0.046), (0.0, 0.047)], 16)
        place(hull, (0.027, 0.085 + k * 0.027, 0.042 - k * 0.004), (0.0, 0.0, 0.0))
        assign(hull, red)
        rim = lathe("Rim", [(0.0, -0.009), (0.0106, -0.009), (0.0106, 0.004), (0.0, 0.004)], 16)
        place(rim, (0.027, 0.085 + k * 0.027, 0.042 - k * 0.004))
        assign(rim, cap)
        parts += [hull, rim]
    loop = slab("Loop", [(0.066, 0.052), (0.158, 0.04), (0.158, 0.056), (0.066, 0.068)], 0.038, bevel=0.001)
    assign(loop, tape("SlamRubber", (0.025, 0.025, 0.027), 0.2))
    parts.append(loop)
    front = box("Sight", (0.004, 0.006, 0.014), 0.001, 1, (0, -0.56, 0.112))
    assign(front, painted_metal("SlamGreen", GREEN, 0.2, 0.5, 60.0))
    return parts + [front]


def build_rattler(paths):
    """Bed frame, bicycle spring, biscuit tin."""
    steel, sheet = pipe("RattlePipe", 0.45, 0.19), plate("RattlePlate")
    paint, board, rag = painted_metal("RattleGreen", GREEN, 0.35, 0.62, 30.0), wood("RattleWood", (0.27, 0.18, 0.1), (0.1, 0.06, 0.035), 0.6), tape("RattleTape", (0.05, 0.05, 0.055), 0.4)
    # Square tube, the length of a man's forearm.
    body = box("Receiver", (0.036, 0.27, 0.04), 0.003, 2, (0, -0.07, 0.085))
    assign(body, paint)
    parts = [chunk(board), wrap("GripTape", 0.023, -0.05, 0.0, rag, 6.0, 5.0), body]
    parts.append(barrel("Barrel", 0.0095, -0.2, -0.31, 0.087, steel, 0.006))
    shroud = barrel("Shroud", 0.0165, -0.2, -0.27, 0.087, steel)
    parts.append(shroud)
    # The magazine: a biscuit tin's side, folded, sticking straight down.
    mag = slab("Magazine", [(-0.13, 0.066), (-0.168, 0.066), (-0.176, -0.1), (-0.14, -0.105)], 0.023, bevel=0.002)
    assign(mag, sheet)
    base = box("MagBase", (0.03, 0.05, 0.008), 0.002, 2, (0, -0.159, -0.104))
    base.rotation_euler = (math.radians(6), 0, 0)
    assign(base, steel)
    well = box("MagWell", (0.034, 0.052, 0.024), 0.002, 2, (0, -0.15, 0.057))
    assign(well, sheet)
    parts += [mag, base, well]
    parts += trigger(sheet, -0.045, 0.06)
    knob = tube("Bolt", [(-0.018, -0.06, 0.093), (-0.04, -0.06, 0.095), (-0.047, -0.06, 0.095)], 0.005, steel)
    slot = box("Slot", (0.002, 0.11, 0.009), 0.0, 1, (-0.0182, -0.085, 0.093))
    assign(slot, tape("RattleDark", (0.01, 0.01, 0.01), 0.0))
    parts += [knob, slot]
    # A bed spring for a stock.
    for x in (-0.012, 0.012):
        parts.append(tube("Stock", [(x, 0.06, 0.09), (x, 0.17, 0.082), (x * 1.6, 0.225, 0.07), (x * 1.6, 0.232, 0.01)], 0.004, steel))
    parts.append(tube("Butt", [(-0.0195, 0.232, 0.012), (0.0, 0.236, 0.004), (0.0195, 0.232, 0.012)], 0.005, steel))
    rng = random.Random(4)
    for k in range(6):
        band = lathe("ButtTape", [(0.004, -0.007), (0.0075, -0.007), (0.0075, 0.007), (0.004, 0.007)], 10)
        place(band, (0.0195 * (1 if k % 2 else -1), 0.2315, 0.02 + (k // 2) * 0.014), (rng.uniform(-0.1, 0.1), 0, 0))
        assign(band, rag)
        parts.append(band)
    weld = [box("Weld", (0.006, 0.012, 0.006), 0.0025, 2, (x, -0.02 - k * 0.013, 0.0655)) for k in range(6) for x in (-0.017, 0.017)]
    for w in weld:
        assign(w, steel)
    front = box("Sight", (0.003, 0.008, 0.02), 0.001, 1, (0, -0.195, 0.113))
    assign(front, sheet)
    return parts + weld + [front]


BUILDERS = {"pipe_pistol": build_pipe_pistol, "slam_gun": build_slam_gun, "rattler": build_rattler}


def build(item: str, paths):
    return BUILDERS[item](paths)


def icon_builder(item: str):
    """A render.py builder: side on, the muzzle up to the right, as RuneTech's."""
    def builder(paths):
        parts = build(item, paths)
        pivot = bpy.data.objects.new(item + "Pivot", None)
        bpy.context.scene.collection.objects.link(pivot)
        for part in parts:
            if part.parent is None:
                part.parent = pivot
        pivot.matrix_world = Matrix.Rotation(math.radians(-16), 4, "Y") @ Matrix.Rotation(math.radians(90), 4, "Z")
        bpy.context.scene.view_settings.exposure = 0.55
        return parts, dict(azimuth=0, elevation=10)
    return builder
