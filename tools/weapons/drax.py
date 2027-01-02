"""The Assayer, which is what Drax Industries' contractors carry
(scripts/drax/), built in code: a white moulded shell with the works behind
the grip and the magazine behind that, a six-sided muzzle, and a tube of what
it runs on let into each side. The same geometry makes the in-game model
(export_drax.py) and the backpack icon (tools/ui/item_icons/render.py).

In the grip frame models.py describes, as RuneTech's are (runetech.py): the
origin is the middle of the right hand's grip, +Z runs up out of the fist and
-Y is the way the barrel points.

Its item is "drax_carbine", from before it had a shape of its own.
"""

from __future__ import annotations

import math

import bpy
from mathutils import Matrix

from render import Mat, assign, box, lathe, painted_metal, tube
from models import slab
from runetech import barrel, polymer, steel, trigger

BONE = (0.62, 0.68, 0.64)
CHLORINE = (0.42, 0.78, 0.0)

ORDER = ["drax_carbine"]


def moulded(name: str, colour, wear: float = 0.14):
    """White, and hardly a mark on it."""
    return painted_metal(name, colour, 0.02, wear, 26.0)


def juice(name: str = "DraxJuice"):
    m = Mat(name)
    swirl = m.noise(60.0, 4, 0.6)
    m.feed("Base Color", m.mix(swirl, CHLORINE, (0.58, 0.9, 0.04)))
    m.set(Roughness=0.12)
    return m.mat


def drop(tip, end, wide, n: int = 20):
    (x0, y0), (x1, y1) = tip, end
    long = math.hypot(x1 - x0, y1 - y0)
    ux, uy = (x1 - x0) / long, (y1 - y0) / long
    r = wide / 2
    c = long - r
    sweep = math.pi - math.acos(r / c)
    points = [(0.0, 0.0)] + [(c + r * math.cos(t), r * math.sin(t)) for t in (-sweep + 2 * sweep * i / n for i in range(n + 1))]
    return [(x0 + ux * p - uy * q, y0 + uy * p + ux * q) for p, q in points]


def badge(cell, leak, x: float, y: float, z: float, size: float):
    """The company's mark (tools/drax/make_badge.py), inlaid on a side."""
    parts = []

    def flat(name, points, material):
        piece = slab(name, [(y + p * size, z - q * size) for p, q in points], 0.0016, bevel=0.0)
        piece.location.x = x
        assign(piece, material)
        parts.append(piece)

    corner = [(math.cos(math.radians(60 * k + 30)), math.sin(math.radians(60 * k + 30))) for k in range(6)]
    for k in range(6):
        (ax, ay), (bx, by) = corner[k], corner[(k + 1) % 6]
        if k in (0, 1):  # Either side of the bottom point, where the leak is.
            near, far = ((ax, ay), (bx, by)) if k == 0 else ((bx, by), (ax, ay))
            bx, by = near[0] + (far[0] - near[0]) * 0.56, near[1] + (far[1] - near[1]) * 0.56
            ax, ay = near
        flat("Cell", [(ax, ay), (bx, by), (bx * 0.76, by * 0.76), (ax * 0.76, ay * 0.76)], cell)
    for s in (-1, 1):
        a = math.radians(-90 + s * 60)
        flat("Light", drop((math.cos(a) * 0.1, math.sin(a) * 0.1), (math.cos(a) * 0.66, math.sin(a) * 0.66), 0.46), cell)
    flat("Leak", drop((0.0, -0.03), (0.0, 1.17), 0.56), leak)
    return parts


def build_assayer(paths):
    white, grey = moulded("DraxShell", BONE), moulded("DraxGrey", (0.045, 0.05, 0.048), 0.2)
    metal, rubber, green, ink = steel("DraxSteel", 0.11), polymer("DraxRubber", (0.018, 0.02, 0.019)), juice(), polymer("DraxInk", (0.012, 0.014, 0.013))
    shell = slab("Shell", [
        (0.292, 0.126), (0.3, 0.03), (0.28, -0.022), (0.2, -0.018), (0.085, 0.036), (0.03, 0.05), (-0.062, 0.05), (-0.1, 0.03),
        (-0.2, 0.034), (-0.3, 0.056), (-0.325, 0.078), (-0.325, 0.112), (-0.28, 0.13), (-0.02, 0.136), (0.16, 0.136), (0.24, 0.134),
    ], 0.042, bevel=0.007)
    assign(shell, white)
    parts = [shell]
    # A darker spine along the top, and the seam where the halves meet the guard.
    spine = slab("Spine", [(0.2, 0.13), (0.18, 0.143), (-0.26, 0.143), (-0.29, 0.126)], 0.024, bevel=0.003)
    assign(spine, grey)
    parts.append(spine)
    for x in (-0.0208, 0.0208):
        for a, b in (((0.055, 0.046), (0.1, 0.134)), ((-0.075, 0.046), (-0.05, 0.134))):
            parts.append(tube("Seam", [(x, *a), (x, *b)], 0.0011, ink))
    # The grip, moulded in one with a guard all the way down the hand.
    hand = slab("Grip", [(-0.02, 0.052), (0.026, 0.052), (0.024, 0.01), (0.034, -0.066), (-0.012, -0.07), (-0.021, -0.02)], 0.029, bevel=0.007)
    guard = slab("Guard", [(-0.062, 0.052), (-0.05, 0.05), (-0.054, 0.0), (-0.042, -0.06), (-0.006, -0.07), (-0.008, -0.079), (-0.052, -0.07), (-0.066, 0.0)], 0.016, bevel=0.003)
    for part, material in ((hand, rubber), (guard, white)):
        assign(part, material)
        parts.append(part)
    parts.append(tube("Trigger", [(0, -0.028, 0.05), (0, -0.034, 0.034), (0, -0.031, 0.022)], 0.0026, metal))
    # The magazine, in behind the hand, with a window down it.
    mag = slab("Magazine", [(0.112, 0.02), (0.168, 0.0), (0.158, -0.104), (0.104, -0.096)], 0.026, bevel=0.004)
    assign(mag, grey)
    foot = slab("Foot", [(0.1, -0.094), (0.162, -0.103), (0.162, -0.114), (0.099, -0.105)], 0.031, bevel=0.003)
    assign(foot, rubber)
    parts += [mag, foot]
    for x in (-0.0134, 0.0134):
        window = slab("Window", [(0.126, 0.0), (0.143, -0.006), (0.139, -0.084), (0.121, -0.081)], 0.0016, bevel=0.0)
        window.location.x = x
        assign(window, green)
        parts.append(window)
    pad = slab("Butt", [(0.29, 0.13), (0.305, 0.128), (0.314, 0.03), (0.292, -0.027), (0.278, -0.024), (0.298, 0.03)], 0.046, bevel=0.005)
    assign(pad, rubber)
    parts.append(pad)
    # What it runs on, in a slot down each side, clamped at both ends.
    for x in (-0.019, 0.019):
        slot = box("Slot", (0.006, 0.172, 0.03), 0.003, 2, (x, -0.172, 0.094))
        assign(slot, ink)
        tank = barrel("Tank", 0.0095, -0.095, -0.25, 0.094, green, 0.0, 18)
        tank.location.x = x
        parts += [slot, tank]
        for y in (-0.096, -0.172, -0.248):
            clamp = lathe("Clamp", [(0.0, -0.005), (0.0114, -0.005), (0.0114, 0.005), (0.0, 0.005)], 18)
            clamp.location = (x, y, 0.094)
            clamp.rotation_euler = (math.radians(90), 0, 0)
            assign(clamp, metal)
            parts.append(clamp)
        for k in range(4):
            vent = slab("Vent", [(-0.1 - k * 0.022, 0.042), (-0.112 - k * 0.022, 0.042), (-0.118 - k * 0.022, 0.066), (-0.106 - k * 0.022, 0.066)], 0.0016, bevel=0.0)
            vent.location.x = math.copysign(0.0212, x)
            assign(vent, ink)
            parts.append(vent)
    # Six-sided, where it comes out.
    parts.append(barrel("Barrel", 0.0105, -0.3, -0.36, 0.095, metal))
    parts.append(barrel("Can", 0.0235, -0.335, -0.458, 0.095, grey, 0.0, 6))
    parts.append(barrel("CanBand", 0.0246, -0.43, -0.442, 0.095, green, 0.0, 6))
    parts.append(barrel("Muzzle", 0.0185, -0.44, -0.47, 0.095, metal, 0.0075, 6))
    # A sight you look down, not through.
    scope = barrel("Scope", 0.0215, 0.055, -0.1, 0.18, grey, 0.0, 6)
    hood = barrel("ScopeHood", 0.0245, -0.075, -0.108, 0.18, white, 0.016, 6)
    eye = barrel("Lens", 0.0155, -0.09, -0.0945, 0.18, green, 0.0, 18)
    parts += [scope, hood, eye]
    for y in (0.03, -0.055):
        post = slab("Post", [(y + 0.014, 0.14), (y - 0.014, 0.14), (y - 0.009, 0.166), (y + 0.009, 0.166)], 0.013, bevel=0.002)
        assign(post, metal)
        parts.append(post)
    for x in (-0.0214, 0.0214):
        parts += badge(ink, green, x, 0.2, 0.072, 0.034)
        plate = box("Plate", (0.0014, 0.05, 0.011), 0.0004, 1, (x, 0.02, 0.078))
        assign(plate, ink)
        parts.append(plate)
    return parts


def build(item: str, paths):
    return build_assayer(paths)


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
        bpy.context.scene.view_settings.exposure = 0.3
        return parts, dict(azimuth=0, elevation=10)
    return builder
