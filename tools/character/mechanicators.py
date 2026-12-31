"""What Jakob's Boyz kept from being Mechanicators, and what Jakob had made of
it: welding masks, cutting gear, tools and shoulder plates out of machinery
for them, and a helmet, shoulders, collar and boiler for him. Baked like the
weapons, one mesh a piece.

    /tmp/bpyvenv/bin/python tools/character/mechanicators.py [--preview /tmp/x.png] [piece ...]

Writes assets/characters/mechanicators.glb, which MechanicatorGear puts on
people. Everything is built where it's worn, in the survivor's rest pose:
here x is their left, -y the way they face and z up, in metres (the eyes are
at z 1.745, y -0.14; the top of the head at z 1.88).
"""

from __future__ import annotations

import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
for place_ in (("tools", "ui", "item_icons"), ("tools", "weapons"), ("tools", "world")):
    sys.path.insert(0, os.path.join(ROOT, *place_))
import boyz_mark  # noqa: E402
import export_models  # noqa: E402
import render  # noqa: E402
from models import place, tape  # noqa: E402
from render import assign, box, lathe, leather, painted_metal, rust_metal, tube  # noqa: E402

OUT = os.path.join(ROOT, "assets", "characters", "mechanicators.glb")
SIZE = {"jakob_helm": 1024, "jakob_pack": 1024}
GREEN = (0.05, 0.36, 0.28)
BONE = (0.55, 0.52, 0.42)


# --- What it's made of --------------------------------------------------------------------

def steel(name="Steel", tone=0.2, rust=0.45):
    return rust_metal(name, (tone, tone * .98, tone * .95), rust, 40.0, 0.4)


def black(name="Black"):
    """Stove paint, inches of it, knocked through to steel at the corners."""
    return painted_metal(name, (0.013, 0.013, 0.015), 0.12, 0.33, 26.0)


def paint(name, colour, chip=.4, rust=.3):
    return painted_metal(name, colour, rust, chip, 34.0)


def flat(name, colour, rough=.5, metal=0.0):
    return render.Mat(name).set(Base_Color=(*colour, 1), Roughness=rough, Metallic=metal).mat


# --- Shapes -------------------------------------------------------------------------------

def sheet(name, surface, us, vs, thick, material, keep=None):
    """A plate bent to surface(u, v), over the grid of `us` and `vs`, with its
    thickness on the outside."""
    mesh = bpy.data.meshes.new(name)
    verts = [tuple(surface(u, v)) for v in vs for u in us]
    n = len(us)
    faces = [(j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i) for j in range(len(vs) - 1) for i in range(n - 1)
             if keep is None or keep((us[i] + us[i + 1]) / 2, (vs[j] + vs[j + 1]) / 2)]
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    for face in mesh.polygons:
        face.use_smooth = True
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    solid = obj.modifiers.new("Thick", "SOLIDIFY")
    solid.thickness = thick
    solid.offset = 1.0
    assign(obj, material)
    return obj


def steps(a, b, n):
    return [a + (b - a) * k / n for k in range(n + 1)]


def patch(name, surface, outline, lift, material, thick=.003):
    """A flat shape laid on surface(u, v), `lift` proud of it."""
    pts = [Vector(surface(u, v)) for u, v in outline]
    mid = sum(pts, Vector()) / len(pts)
    normal = Vector()
    for a, b in zip(pts, pts[1:] + pts[:1]):
        normal += (a - mid).cross(b - mid)
    normal.normalize()
    if normal.dot(mid - Vector((0, 0, mid.z))) < 0:
        normal = -normal
        pts.reverse()
    low, high = [p + normal * (lift - thick) for p in pts], [p + normal * lift for p in pts]
    n = len(pts)
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([tuple(p) for p in low + high], [], [tuple(range(n - 1, -1, -1)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)])
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    assign(obj, material)
    return obj


def plate(name, outline, thick, material, at=(0, 0, 0), turn=(0, 0, 0), bevel=.0015):
    """An outline in x and z cut out of plate, facing -y."""
    n = len(outline)
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([(x, -thick / 2, z) for x, z in outline] + [(x, thick / 2, z) for x, z in outline], [],
                     [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [((i + 1) % n, i, n + i, n + (i + 1) % n) for i in range(n)])
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    if bevel:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 1
        mod.limit_method = "ANGLE"
    assign(obj, material)
    return place(obj, at, tuple(math.radians(a) for a in turn))


def slab_box(size, at, material, turn=(0, 0, 0), bevel=.003):
    b = box("Box", size, bevel, 1)
    assign(b, material)
    return place(b, at, tuple(math.radians(a) for a in turn))


def rod(a, b, radius, material, sides=10):
    a, b = Vector(a), Vector(b)
    long = (b - a).length
    c = lathe("Rod", [(0.0, 0.0), (radius, 0.0), (radius, long), (0.0, long)], sides)
    c.matrix_world = Matrix.Translation(a) @ (b - a).to_track_quat("Z", "Y").to_matrix().to_4x4()
    assign(c, material)
    return c


def drum(a, b, profile, material, sides=20):
    """A turned shape from `a` towards `b`: profile is (radius, how far along 0..1)."""
    a, b = Vector(a), Vector(b)
    long = (b - a).length
    c = lathe("Drum", [(r, t * long) for r, t in profile], sides)
    c.matrix_world = Matrix.Translation(a) @ (b - a).to_track_quat("Z", "Y").to_matrix().to_4x4()
    assign(c, material)
    return c


def rivet(at, out, material, radius=.006):
    head = lathe("Rivet", [(radius, 0.0), (radius * .8, radius * .55), (0.0, radius * .8)], 6)
    head.matrix_world = Matrix.Translation(Vector(at)) @ Vector(out).to_track_quat("Z", "Y").to_matrix().to_4x4()
    assign(head, material)
    return head


def hose(points, radius, material):
    t = tube("Hose", points, radius, material)
    t.data.bevel_resolution = 2
    t.data.resolution_u = 4
    t.data.splines[0].resolution_u = 4
    return t


def sup(value, power):
    return math.copysign(abs(value) ** power, value)


def saw(first, last, teeth, inner, root, tip):
    """Part of a circular saw blade, as an outline: angles in degrees."""
    step = (last - first) / teeth
    out = []
    for k in range(teeth):
        a = first + k * step
        out += [(root, a), (tip, a + step * .16), (root * 1.03, a + step * .62)]
    out.append((root, last))
    out += [(inner, a) for a in steps(last, first, teeth * 2)]
    return [(math.cos(math.radians(a)) * r, math.sin(math.radians(a)) * r) for r, a in out]


# --- Round the head -----------------------------------------------------------------------

def mask_at(u, z):
    """The welder's mask: u degrees round from the front, + to the left."""
    t = (z - 1.585) / .27
    wide = .092 + .03 * min(1.0, t * 1.6)
    deep = .165 + .024 * math.sin(max(0.0, min(1.0, t)) * math.pi * .8)
    a = math.radians(u)
    return Vector((wide * sup(math.sin(a), .8), -deep * sup(math.cos(a), .75) if abs(u) <= 90 else deep * .3 * (abs(u) - 90) / 12, z))


def headgear(band_mat, knob_mat):
    band = sheet("Band", lambda u, v: (.1 * math.sin(math.radians(u)), -.022 - (.128 if abs(u) < 90 else .118) * math.cos(math.radians(u)), v), steps(-180, 180, 28), [1.79, 1.815], .004, band_mat)
    over = sheet("Strap", lambda u, v: (.1 * math.sin(math.radians(u)), -.022 + v, 1.8 + .105 * math.cos(math.radians(u))), steps(-90, 90, 12), [-.012, .012], .004, band_mat)
    knobs = [drum((s * .108, -.004, 1.775), (s * .142, -.004, 1.775), [(0, 0), (.021, 0), (.021, .7), (.017, 1), (0, 1)], knob_mat, 10) for s in (-1, 1)]
    return [band, over] + knobs


def build_weld_band():
    return headgear(leather("BandLeather", (.05, .035, .022), (.16, .11, .07)), flat("Knob", (.02, .02, .022), .6))


def window(surface_y, z, frame_mat, wide=.118, tall=.062):
    parts = [slab_box((wide, .016, tall), (0, surface_y, z), frame_mat), slab_box((wide - .022, .004, tall - .02), (0, surface_y - .008, z), flat("Glass", (.004, .014, .01), .06, .3), bevel=0)]
    for x in (-1, 1):
        for h in (-1, 1):
            parts.append(rivet((x * (wide / 2 - .006), surface_y - .008, z + h * (tall / 2 - .006)), (0, -1, 0), frame_mat, .004))
    return parts


def build_weld_mask():
    """A works mask, with teeth somebody's painted on it."""
    grey = painted_metal("MaskPaint", (.16, .17, .17), .5, .42, 22.0)
    parts = [sheet("Shell", mask_at, steps(-100, 100, 30), steps(1.585, 1.855, 10), .004, grey)]
    parts.append(sheet("Brow", lambda u, v: mask_at(u, 1.855) + Vector((0, .05 * v, .022 * v)), steps(-80, 80, 20), [0, 1], .004, grey))
    parts += window(-.196, 1.748, steel("Frame", .1, .3))
    white = paint("Teeth", BONE, .3, .1)
    for k in range(-4, 5):
        u, half = k * 13.5, 6.2
        parts.append(patch("Upper", mask_at, [(u - half, 1.69), (u + half, 1.69), (u + half * .2, 1.655)], .0055, white))
        if k < 4:
            u += 6.75
            parts.append(patch("Lower", mask_at, [(u - half, 1.624), (u + half, 1.624), (u + half * .2, 1.659)], .0055, white))
    return parts


def build_weld_plate():
    """One a man made himself: boiler plate, a slot, and no manners."""
    rust, dark = rust_metal("PlateRust", (.2, .19, .18), .62, 14.0, .5), steel("PlateDark", .1, .3)
    green = paint("PlateGreen", GREEN, .45)
    parts = [plate("Face", [(-.07, -.1), (-.045, -.15), (.045, -.15), (.07, -.1), (.082, .06), (.075, .1), (-.075, .1), (-.082, .06)], .007, rust, (0, -.187, 1.748), (3, 0, 0))]
    for s in (-1, 1):
        parts.append(plate("Cheek", [(-.062, -.11), (.05, -.06), (.062, .075), (-.062, .1)] if s > 0 else [(-.05, -.06), (.062, -.11), (.062, .1), (-.062, .075)], .006, green if s > 0 else rust, (s * .106, -.135, 1.745), (0, 0, s * 58)))
        for z in (1.68, 1.72, 1.79, 1.83):
            parts.append(rivet((s * .068, -.192, z), (0, -1, 0), dark))
    parts.append(plate("Top", [(-.075, -.035), (.075, -.035), (.06, .035), (-.06, .035)], .006, rust, (0, -.165, 1.868), (-52, 0, 0)))
    parts.append(slab_box((.126, .012, .046), (0, -.193, 1.752), dark))
    parts.append(slab_box((.104, .004, .024), (0, -.2, 1.752), flat("Slot", (.003, .003, .003), .3), bevel=0))
    for x in (-.034, 0, .034):
        parts.append(rod((x, -.203, 1.735), (x, -.203, 1.769), .003, dark, 6))
    for k in range(4):
        parts.append(slab_box((.007, .006, .05), (-.03 + k * .02, -.19, 1.645), flat("Vent", (.003, .003, .003), .8), bevel=0))
    # A weld up it where it's been split once already.
    parts.append(tube("Weld", [(.052, -.19, 1.61), (.044, -.193, 1.65), (.058, -.193, 1.69), (.05, -.192, 1.72)], .0035, dark))
    return parts


# --- On the body --------------------------------------------------------------------------

def build_torch_rig():
    """Cutting gear: two bottles on a frame, a hose and a torch."""
    frame, brass = steel("RigFrame", .14, .4), rust_metal("RigBrass", (.42, .28, .1), .15, 80.0, .35)
    rubber = flat("RigHose", (.02, .02, .022), .65)
    parts = []
    for x, r, top, mat in ((.066, .056, 1.5, paint("RigGreen", GREEN, .42)), (-.062, .048, 1.44, paint("RigRust", (.26, .06, .03), .45, .5))):
        parts.append(drum((x, .235, 1.06), (x, .235, top), [(0, 0), (r * .9, 0), (r, .04), (r, .82), (r * .75, .93), (r * .32, 1), (0, 1)], mat, 16))
        parts.append(drum((x, .235, top - .01), (x, .235, top + .055), [(.017, 0), (.017, .5), (.011, .6), (.011, 1), (0, 1)], brass, 8))
        parts.append(rod((x - .022, .235, top + .05), (x + .022, .235, top + .05), .006, brass, 6))
        parts.append(drum((x, .2, top + .025), (x, .176, top + .025), [(.02, 0), (.02, 1), (0, 1)], brass, 12))
    parts += [slab_box((.25, .012, .03), (0, .17, z), frame) for z in (1.14, 1.4)]
    parts += [slab_box((.022, .012, .42), (x, .165, 1.27), frame) for x in (-.1, .1)]
    parts.append(slab_box((.25, .13, .012), (0, .23, 1.055), frame))
    band = leather("RigStrap", (.05, .035, .022), (.16, .11, .07))
    for z in (1.2, 1.36):
        parts.append(slab_box((.242, .008, .026), (.004, .292, z), band, bevel=.001))
        parts += [slab_box((.008, .12, .026), (x, .236, z), band, bevel=.001) for x in (-.117, .127)]
    parts.append(hose([(.066, .2, 1.53), (.16, .17, 1.52), (.2, .2, 1.3), (.19, .2, 1.05), (.17, .22, .98), (.13, .26, 1.02), (.12, .3, 1.12)], .009, rubber))
    parts.append(hose([(-.062, .2, 1.47), (.0, .16, 1.56), (.14, .19, 1.5), (.182, .22, 1.28), (.17, .22, 1.08), (.15, .27, 1.02), (.13, .3, 1.12)], .007, rubber))
    # The torch, stuck through the strap.
    parts += [rod((.125, .305, 1.1), (.125, .31, 1.3), .012, brass, 8), rod((.125, .31, 1.3), (.125, .312, 1.44), .006, brass, 6), rod((.125, .312, 1.44), (.125, .355, 1.475), .008, brass, 8)]
    return parts


def spanner(at, turn, long, material):
    """An open-ended spanner hung head down."""
    head = [(-.012, -.05), (.012, -.05), (.026, -.066), (.024, -.095), (.011, -.1), (.009, -.08), (-.009, -.08), (-.011, -.1), (-.024, -.095), (-.026, -.066)]
    body = plate("Spanner", [(x, z - long) for x, z in head] + [(-.009, .0), (.009, .0)][::1], .007, material, at, turn, .001)
    return body


def build_tool_belt():
    """What hangs off a fitter's belt. The belt's the leather one (NpcGear)."""
    hide, chrome, dark = leather("BeltHide", (.09, .055, .03), (.24, .16, .1)), steel("Chrome", .34, .2), steel("ToolDark", .1, .4)
    red = paint("WrenchRed", (.24, .03, .02), .5)
    parts = [slab_box((.05, .09, .11), (.208, -.03, .955), hide, (0, 0, 8), .008), slab_box((.056, .096, .03), (.21, -.03, 1.0), hide, (0, 4, 8), .006)]
    parts += [slab_box((.045, .07, .08), (.19, -.1, .965), hide, (0, 0, 40), .008)]
    parts += [rod((.212, -.05 + k * .02, 1.0), (.216, -.052 + k * .022, 1.055 + .012 * (k % 2)), .005, [chrome, red, dark][k % 3], 6) for k in range(3)]
    # On the right: two spanners and a hammer in a loop, and a pipe wrench behind.
    parts += [spanner((-.2, -.075, 1.0), (4, 6, -68), .07, chrome), spanner((-.21, -.035, 1.0), (-3, 5, -84), .09, dark)]
    parts += [rod((-.215, .02, 1.03), (-.228, .03, .78), .011, dark, 8), slab_box((.032, .1, .034), (-.214, .02, 1.04), chrome, (0, 4, 4), .004)]
    parts.append(slab_box((.006, .045, .05), (-.225, .022, .975), hide, bevel=.001))
    parts += [slab_box((.02, .032, .24), (-.13, .15, .92), red, (6, -8, 60)), slab_box((.026, .07, .026), (-.115, .146, 1.05), dark, (6, -8, 60)), slab_box((.024, .06, .02), (-.112, .15, 1.085), dark, (6, -8, 60))]
    return parts


def build_cog_pad():
    """A gear wheel off something that needed it, strapped to the left shoulder."""
    iron, dark = rust_metal("CogIron", (.24, .23, .22), .5, 22.0, .42), steel("CogDark", .09, .3)
    teeth, outline = 13, []
    for k in range(teeth):
        for off, r in ((-.32, .082), (-.2, .1), (.2, .1), (.32, .082)):
            a = math.tau * (k + off) / teeth
            outline.append((math.cos(a) * r, math.sin(a) * r))
    parts = [plate("Cog", outline, .018, iron, bevel=.002)]
    parts.append(drum((0, -.006, 0), (0, -.022, 0), [(.076, 0), (.072, .6), (.04, .75), (.034, 1.4), (0, 1.5)], iron, 26))
    parts += [drum((math.cos(a) * .055, -.014, math.sin(a) * .055), (math.cos(a) * .055, -.0195, math.sin(a) * .055), [(.0125, 0), (.0125, 1), (0, 1)], flat("Hole", (.004, .004, .004), .9), 8) for a in (math.tau * k / 6 for k in range(6))]
    parts.append(plate("Under", [(-.085, -.12), (.085, -.12), (.105, .0), (.07, .09), (-.07, .09), (-.105, .0)], .008, dark, (0, .02, -.01), (8, 0, 0)))
    turn = Matrix.Translation((.262, .0, 1.5)) @ Matrix.Rotation(math.radians(90), 4, "Z") @ Matrix.Rotation(math.radians(-34), 4, "X")
    for p in parts:
        p.matrix_world = turn @ p.matrix_basis
    strap = leather("CogStrap", (.05, .035, .022), (.16, .11, .07))
    return parts + [sheet("Strap", lambda u, v: (.262 + math.cos(math.radians(u)) * .078 - v * .7, math.sin(math.radians(u)) * .078, 1.415 + math.cos(math.radians(u)) * -.045 - v), steps(0, 360, 20), [-.013, .013], .004, strap)]


# --- Jakob --------------------------------------------------------------------------------

def helm_at(phi, z, out=0.0):
    """The shell of Jakob's helmet: phi degrees round from the front."""
    t = max(0.0, min(1.0, (z - 1.79) / .118))
    r = math.sqrt(max(0.0, 1 - t ** 2.4))
    a = math.radians(phi)
    wide, front, back = .133 * r + out, .182 * r + out, .152 * r + out
    c = math.cos(a)
    return Vector((wide * sup(math.sin(a), .85), -.0 - (front if c > 0 else back) * sup(c, .85), z))


def prow(u, z):
    """The faceplate: two slabs meeting down the middle, u -1..1 across."""
    drop = (1.79 - z) / .2
    wide = .136 - .038 * max(0.0, drop) ** 1.6
    lean = .012 * math.sin(max(0.0, min(1.0, drop)) * math.pi)
    return Vector((u * wide, -(.214 + lean) + abs(u) ** 1.35 * .125 + .012 * drop, z))


def build_jakob_helm():
    coat, iron = black(), steel("HelmSteel", .16, .22)
    green, bone, pit = paint("HelmGreen", GREEN, .34), paint("HelmBone", BONE, .3, .15), flat("Pit", (.002, .002, .002), .9)
    parts = [sheet("Cap", helm_at, steps(-180, 180, 40), [1.775, 1.8, 1.825, 1.85, 1.872, 1.89, 1.902, 1.9079], .009, coat)]
    parts.append(sheet("Rim", lambda p, z: helm_at(p, 1.785, .013) + Vector((0, 0, z)), steps(-180, 180, 40), [-.016, .02], .007, iron))
    for k in range(20):
        p = 9 + k * 18
        at = helm_at(p, 1.785, .02) + Vector((0, 0, .003))
        parts.append(rivet(at, (at.x, at.y, 0), iron, .0065))
    # Side bands over the crown, either side of the blade.
    for s in (-1, 1):
        parts.append(sheet("Over", lambda u, v, s=s: (s * (.055 + v), -.0 - (.186 if u < 0 else .156) * sup(math.sin(math.radians(-u)), .9), 1.795 + .11 * sup(math.cos(math.radians(u)), .75)), steps(-86, 86, 16), [-.011, .011], .006, iron))
    # The faceplate, thick, with a lip hanging over the eyes.
    parts.append(sheet("Face", prow, steps(-1, 1, 24), [1.585, 1.6, 1.64, 1.68, 1.72, 1.76, 1.79], .011, coat))
    parts.append(sheet("Lip", lambda u, v: prow(u, 1.785) + Vector((0, -.012 - .016 * v, -.022 * v)), steps(-1.0, 1.0, 16), [0, 1], .008, coat))
    for s in (-1, 1):
        # Where the eyes go (they're lit, in the game): narrow and low in the middle.
        parts.append(patch("Eye", lambda u, z: prow(u, z), [(s * .1, 1.712), (s * .72, 1.728), (s * .74, 1.752), (s * .62, 1.757), (s * .1, 1.728)], .0135, pit, .004))
        for u, z in ((.88, 1.6), (.94, 1.66), (.96, 1.72)):
            at = prow(s * u, z)
            parts.append(rivet(at + Vector((s * .009, -.007, 0)), (s * .8, -.6, 0), iron, .007))
        # Filters, and what feeds them.
        a = Vector((s * .078, -.17, 1.638))
        parts.append(drum(a, a + Vector((s * .036, -.05, -.012)), [(.038, 0), (.038, .5), (.043, .55), (.043, .9), (.036, 1), (0, 1)], iron, 18))
        end = a + Vector((s * .0365, -.0505, -.0122))
        parts.append(drum(end, end + Vector((s * .003, -.0042, -.001)), [(.029, 0), (.029, 1), (0, 1)], pit, 16))
        across = Vector((s * .5, .36, 0)).cross(Vector((0, 0, 1))).normalized()
        for k in (-1, 0, 1):
            mid = end + Vector((s * .003, -.0042, 0)) + Vector((0, 0, k * .015))
            side = Vector((-.05 * s, -.036, 0)).normalized().cross(Vector((0, 0, 1)))
            side = Vector((.81, s * .586, 0))
            parts.append(rod(mid - side * .024, mid + side * .024, .0035, iron, 6))
        parts.append(hose([a + Vector((s * .03, .0, 0)), (s * .148, -.12, 1.612), (s * .17, -.02, 1.6), (s * .15, .08, 1.62), (s * .11, .13, 1.66)], .0135, flat("HelmHose", (.018, .018, .02), .6)))
        parts.append(drum((s * .134, .005, 1.765), (s * .165, .005, 1.765), [(.034, 0), (.034, .55), (.024, .7), (.024, 1), (0, 1)], iron, 6))
    # Teeth: plate, ground to points, bolted along the jaw.
    for k in range(-2, 3):
        u = k * .235
        half, low = .096, 1.556 + abs(k) * .009
        parts.append(patch("Tooth", prow, [(u - half, 1.63), (u + half, 1.63), (u + half * .75, 1.585), (u, low), (u - half * .75, 1.585)], .0165, bone, .006))
    # The guard down the back of the neck.
    parts.append(sheet("Nape", lambda p, v: helm_at(p, 1.785, .004 + .02 * v * v) + Vector((0, .012 * v, -.19 * v)), steps(52, 308, 28), steps(0, 1, 5), .009, coat))
    # Half the saw blade off the plant room bench, let into the crown.
    blade = plate("Blade", saw(4, 176, 11, .1, .176, .208), .007, rust_metal("BladeSteel", (.42, .41, .4), .2, 30.0, .3), (0, .012, 1.768), (0, 0, 90), .0012)
    parts.append(blade)
    parts.append(plate("BladePaint", saw(8, 172, 1, .148, .158, .158)[:0] + [(math.cos(math.radians(a)) * r, math.sin(math.radians(a)) * r) for r, a in [(.17, a) for a in steps(8, 172, 22)] + [(.156, a) for a in steps(172, 8, 22)]], .0085, green, (0, .012, 1.768), (0, 0, 90), 0))
    for y in (-.1, .115):
        for s in (-1, 1):
            parts.append(slab_box((.012, .05, .03), (s * .009, y, 1.88 - abs(y) * .12), iron, (0, 0, 0), .002))
    return parts


def pad_at(side):
    """Jakob's shoulder: theta degrees down from the top, phi round (0 out)."""
    def surface(theta, phi, grow=0.0):
        t, p = math.radians(theta), math.radians(phi)
        return Vector((side * (.205 + (.135 + grow) * math.sin(t) * math.cos(p)), -.012 + (.15 + grow) * math.sin(t) * math.sin(p), 1.488 + (.13 + grow) * math.cos(t)))
    return surface


def build_jakob_pad(side):
    coat, iron = black("PadBlack"), steel("PadSteel", .16, .22)
    surface = pad_at(side)
    parts = []
    phis = steps(-112, 112, 22) if side > 0 else steps(112, -112, 22)
    # Three lames, the top one biggest and riding over the rest.
    for k, (a, b, grow) in enumerate(((112, 84, .0), (92, 62, .012), (70, 6, .026))):
        parts.append(sheet("Lame%d" % k, lambda p, t, grow=grow: surface(t, p, grow), phis, steps(a, b, 3 if k < 2 else 7), .009, coat))
        for p in range(-96, 97, 24):
            at = surface(a - 5, p, grow + .009)
            parts.append(rivet(at, at - Vector((side * .205, -.012, 1.488)), iron, .0065))
    # A wall up the inside, so nothing comes in at the neck.
    def wall(y, v):
        return Vector((side * (.15 + .025 * v + 1.6 * y * y), y - .01, 1.57 + v * (.1 - 2.2 * y * y)))
    ys = steps(-.13, .13, 12) if side < 0 else steps(.13, -.13, 12)
    parts.append(sheet("Wall", wall, ys, [0, .5, 1], .009, coat))
    for y in (-.1, -.05, 0, .05, .1):
        parts.append(rivet(wall(y, .55) + Vector((side * .009, 0, 0)), (side, 0, .2), iron))
    if side > 0:
        # Saw teeth along the wall of the left one.
        for k in range(6):
            parts.append(plate("Tooth", [(-.02, -.02), (.02, -.02), (.02, 0), (.014, .042), (-.018, .004)], .006, iron, tuple(wall(-.1 + k * .04, .98) + Vector((.004, 0, 0))), (0, 0, 90), .001))
    # Their mark on the right one, and a band of their green on the other.
    if side < 0:
        bone = paint("PadBone", BONE, .3, .1)
        # Black shapes over bone ones, each a hair higher.
        for n, (points, solid) in enumerate(boyz_mark.shapes()):
            pts = [(-x * 36, 50 + y * 33) for x, y in points]
            parts.append(patch("Mark", lambda p, t: surface(t, p, .026), [(p, t) for p, t in pts], .0112 + n * .00022, bone if solid else flat("PadDark", (.012, .012, .013), .6), .001))
    else:
        parts.append(sheet("Stripe", lambda p, t: surface(t, p, .0355), phis, [58, 48], .0012, paint("PadGreen", GREEN, .42)))
    return parts


def build_jakob_pad_l():
    return build_jakob_pad(1)


def build_jakob_pad_r():
    return build_jakob_pad(-1)


def build_jakob_pack():
    """A collar you couldn't get a hand in, and a boiler to run him."""
    coat, iron = black("PackBlack"), steel("PackSteel", .16, .3)
    brass, green = rust_metal("PackBrass", (.4, .27, .1), .15, 70.0, .35), paint("PackGreen", GREEN, .4)
    parts = [sheet("Collar", lambda p, v: (math.sin(math.radians(p)) * (.128 + .05 * v), .012 - math.cos(math.radians(p)) * (.118 + .055 * v), 1.5 + v * (.07 + .055 * (1 - math.cos(math.radians(p))) / 2)), steps(38, 322, 28), [0, .5, 1], .01, coat)]
    parts.append(slab_box((.3, .03, .36), (0, .165, 1.3), coat, bevel=.008))
    # The drum, across his back.
    parts.append(drum((-.175, .265, 1.3), (.175, .265, 1.3), [(0, -.06), (.06, -.04), (.098, .0), (.105, .03), (.105, .97), (.098, 1), (.06, 1.04), (0, 1.06)], coat, 26))
    for x in (-.13, 0, .13):
        parts.append(drum((x - .013, .265, 1.3), (x + .013, .265, 1.3), [(.1, 0), (.111, 0), (.111, 1), (.1, 1)], iron, 26))
        for k in range(5):
            a = math.radians(-70 + k * 35)
            parts.append(rivet((x, .265 + math.cos(a) * .111, 1.3 + math.sin(a) * .111), (0, math.cos(a), math.sin(a)), iron))
    # Two stacks, cut off at a slant.
    for s in (-1, 1):
        parts.append(hose([(s * .115, .27, 1.37), (s * .125, .29, 1.46), (s * .13, .28, 1.55)], .03, iron))
        parts.append(drum((s * .13, .28, 1.52), (s * .145, .3, 1.83), [(.034, 0), (.034, .1), (.028, .12), (.028, .9), (.034, .92), (.034, 1), (.024, 1), (.024, .8), (0, .8)], coat, 14))
        parts.append(drum((s * .133, .2835, 1.6), (s * .1365, .287, 1.66), [(.034, 0), (.034, 1)], brass, 14))
    # A gauge, a wheel to shut it off, and what comes out of it.
    parts.append(drum((.065, .355, 1.35), (.065, .39, 1.36), [(.034, 0), (.034, 1), (.028, 1), (.028, .8), (0, .8)], brass, 18))
    parts.append(drum((.065, .3815, 1.3585), (.065, .384, 1.359), [(.027, 0), (.027, 1), (0, 1)], flat("Dial", (.6, .57, .46), .4), 16))
    wheel = [(math.cos(math.tau * k / 14) * .04 - .055, .398, math.sin(math.tau * k / 14) * .04 + 1.31) for k in range(15)]
    parts.append(tube("Wheel", wheel, .006, green))
    parts += [rod((-.055, .36, 1.31), (-.055, .402, 1.31), .008, brass, 8)] + [rod((-.055 - math.cos(a) * .038, .398, 1.31 - math.sin(a) * .038), (-.055 + math.cos(a) * .038, .398, 1.31 + math.sin(a) * .038), .0045, green, 6) for a in (0, math.pi / 2)]
    for s in (-1, 1):
        parts.append(hose([(s * .16, .27, 1.26), (s * .2, .25, 1.2), (s * .19, .19, 1.12), (s * .13, .17, 1.14)], .014, flat("PackHose", (.018, .018, .02), .6)))
    parts.append(slab_box((.24, .07, .06), (0, .2, 1.13), coat, bevel=.006))
    return parts


def build_jakob_belt():
    """What holds the rest up: a belt off a drive shaft, and a plate hung fore and aft."""
    coat, iron, green = black("BeltBlack"), steel("BeltSteel", .17, .25), paint("BeltGreen", GREEN, .45)

    def round_him(phi, v, grow=0.0):
        a = math.radians(phi)
        return Vector((math.sin(a) * (.222 + grow + .012 * v), -.018 - math.cos(a) * (.19 + grow + .012 * v), 1.055 - v * .1))
    parts = [sheet("Belt", round_him, steps(180, -180, 48), [0, .15, .85, 1], .011, coat)]
    for v in (-.04, .92):
        parts.append(sheet("Rim", lambda p, w, v=v: round_him(p, v + w * .12, .009), steps(180, -180, 48), [0, 1], .006, iron))
    for k in range(20):
        at = round_him(k * 18 + 9, .5, .011)
        parts.append(rivet(at, at - Vector((0, -.018, at.z)), iron, .0085))
    # The plates in front and behind, each in two lames, standing off him so his legs can go under.
    for s, wide in ((1, .085), (-1, .1)):
        for a, b, lift, slim in ((.97, .84, .018, 1.0), (.865, .735, .008, .82)):
            def hung(u, z, lift=lift, slim=slim, s=s, wide=wide):
                return Vector((u * wide * slim * (1 - (.97 - z) * .7) * s, s * (-.206 - lift - (.97 - z) * .12 + u * u * .03) - (0 if s > 0 else .03), z))
            parts.append(sheet("Fauld", hung, steps(1, -1, 8), steps(b, a, 3)[::-1], .009, coat))
            for u in (-.8, .8):
                at = hung(u, b + .02)
                parts.append(rivet(at + Vector((0, -.009 * s, 0)), (0, -s, 0), iron, .0065))
    # Buckled with a cog.
    n = 12
    cog = []
    for k in range(n):
        a = math.tau * k / n
        cog += [(math.cos(a + d) * r, math.sin(a + d) * r) for d, r in ((-.17, .056), (-.11, .07), (.11, .07), (.17, .056))]
    parts.append(plate("Buckle", cog, .014, iron, (0, -.231, 1.003), (0, 0, 0), .002))
    parts.append(drum((0, -.236, 1.003), (0, -.25, 1.003), [(.04, 0), (.04, 1), (.03, 1), (.03, .4), (0, .4)], green, 20))
    parts.append(drum((0, -.236, 1.003), (0, -.254, 1.003), [(.014, 0), (.014, .8), (.009, 1), (0, 1)], iron, 6))
    return parts


def build_jakob_thigh():
    """Three lames down the outside of his left leg. The right's the same turned over."""
    coat, iron = black("ThighBlack"), steel("ThighSteel", .17, .25)

    def leg(phi, z, grow=0.0):
        a, out = math.radians(phi), grow + (.96 - z) * .02
        return Vector((.112 + math.cos(a) * (.136 + out), -.02 + math.sin(a) * (.165 + out), z))
    parts = []
    for k, (a, b, grow) in enumerate(((.965, .85, .024), (.87, .745, .013), (.765, .62, .002))):
        phis = steps(-84 + k * 5, 78 - k * 8, 16)
        parts.append(sheet("Lame%d" % k, lambda p, z, grow=grow: leg(p, z, grow), phis, steps(b, a, 3), .01, coat))
        parts.append(sheet("Hem%d" % k, lambda p, z, grow=grow: leg(p, z, grow + .0085), phis, [b, b + .012], .005, iron))
        for p in range(-70 + k * 5, 70 - k * 8, 27):
            at = leg(p, b + .032, grow + .009)
            parts.append(rivet(at, at - Vector((.112, -.02, at.z)), iron, .007))
    return parts


def build_jakob_arm():
    """His left forearm: a length of pipe with the flanges on, and a saw let into it."""
    coat, iron = black("ArmBlack"), steel("ArmSteel", .17, .25)
    elbow, wrist = Vector((.386, -.0215, 1.29)), Vector((.5255, -.2195, 1.157))
    along = (wrist - elbow).normalized()
    parts = [drum(elbow - along * .035, wrist - along * .012, [(.074, 0), (.088, .05), (.087, .2), (.074, .94), (.076, 1), (.066, 1), (.066, .8)], coat, 22)]
    for t, r in ((.1, .087), (.52, .0815), (.93, .0755)):
        at = elbow + (wrist - elbow) * t
        parts.append(drum(at - along * .011, at + along * .011, [(r - .004, 0), (r + .009, .0), (r + .009, 1), (r - .004, 1)], iron, 22))
    # Out from the elbow, up and away from him.
    out = Vector((.7, .35, .62))
    out = (out - along * out.dot(along)).normalized()
    side = along.cross(out)
    for t in (.1, .52, .93):
        for k in range(8):
            a = math.tau * (k + .5) / 8
            way = out * math.cos(a) + side * math.sin(a)
            r = {.1: .096, .52: .0905, .93: .0845}[t]
            parts.append(rivet(elbow + (wrist - elbow) * t + way * r, way, iron, .0055))
    turn = Matrix((along, side, out)).transposed().to_4x4()
    for k in range(5):
        tooth = plate("Tooth", [(-.02, -.012), (.02, -.012), (.02, .004), (-.016, .034), (-.02, .004)], .006, iron, (0, 0, 0), (0, 0, 0), .001)
        tooth.matrix_world = Matrix.Translation(elbow + (wrist - elbow) * (.2 + k * .145) + out * (.087 - k * .002)) @ turn
        parts.append(tooth)
    # And over the point of it.
    cop = elbow - along * .02 + out * .03
    parts.append(drum(cop, cop + (out - along * .5).normalized() * .07, [(.07, 0), (.072, .3), (.056, .75), (.022, 1), (0, 1.02)], coat, 18))
    return parts


def build_jakob_shin():
    """His left knee, which was a valve, and the plate down the front of the leg."""
    coat, iron, green = black("ShinBlack"), steel("ShinSteel", .17, .25), paint("ShinGreen", GREEN, .5)

    def shin(phi, z, grow=0.0):
        a, t = math.radians(phi), (.5 - z) / .4
        return Vector((.16 + .04 * t + math.sin(a) * (.092 - .008 * t + grow), -.018 - math.cos(a) * (.112 - .014 * t + grow), z))
    parts = [sheet("Shin", shin, steps(88, -88, 18), steps(.5, .13, 6), .011, coat)]
    for z in (.49, .31, .145):
        parts.append(sheet("Band", lambda p, v, z=z: shin(p, z - v * .022, .0095), steps(88, -88, 18), [0, 1], .006, iron))
        for p in (-66, -33, 33, 66):
            at = shin(p, z - .011, .0155)
            parts.append(rivet(at, at - Vector((.17, -.018, at.z)), iron, .006))
    # A ridge down the middle to kick with.
    for a, b in ((.46, .315), (.285, .15)):
        mid = [shin(0, a, .008), shin(0, b, .008)]
        parts.append(rod(mid[0], mid[1], .014, iron, 6))
    face = Vector((.157, -.118, .555))
    parts.append(drum(face, face + Vector((0, -.05, .006)), [(.085, 0), (.087, .25), (.074, .6), (.05, .82), (0, .9)], coat, 20))
    parts.append(drum(face + Vector((0, -.034, .004)), face + Vector((0, -.054, .006)), [(.052, 0), (.052, 1), (.042, 1), (.042, .5), (0, .5)], iron, 20))
    parts.append(drum(face + Vector((0, -.044, .004)), face + Vector((0, -.068, .008)), [(.02, 0), (.02, .8), (.014, 1), (0, 1)], green, 6))
    for k in range(8):
        a = math.tau * (k + .5) / 8
        parts.append(rivet(face + Vector((math.cos(a) * .07, -.029, math.sin(a) * .07 + .003)), (math.cos(a) * .5, -1, math.sin(a) * .5), iron, .0065))
    return parts


BUILDERS = {"weld_band": build_weld_band, "weld_mask": build_weld_mask, "weld_plate": build_weld_plate, "torch_rig": build_torch_rig, "tool_belt": build_tool_belt,
            "cog_pad": build_cog_pad, "jakob_helm": build_jakob_helm, "jakob_pad_l": build_jakob_pad_l, "jakob_pad_r": build_jakob_pad_r, "jakob_pack": build_jakob_pack,
            "jakob_belt": build_jakob_belt, "jakob_thigh": build_jakob_thigh, "jakob_arm": build_jakob_arm, "jakob_shin": build_jakob_shin}


def preview(path, names):
    """All of `names`, where they're worn, from the front and from behind."""
    scene = bpy.context.scene
    objects = []
    for name in names:
        objects += BUILDERS[name]()
    bpy.context.view_layer.update()
    scene.cycles.samples = 14
    scene.render.resolution_x = scene.render.resolution_y = 640
    render.light("Front", (-1.2, -2.2, 3.0), 90, (1, .95, .9), 1.0)
    render.light("Back", (1.4, 2.0, 2.6), 90, (.8, .9, 1), 1.0)
    render.light("Side", (2.2, -1.0, 1.4), 40, (.7, .9, 1), 1.0)
    for k, turn in enumerate((-28, 152)):
        for light in [o for o in scene.objects if o.type == "CAMERA"]:
            bpy.data.objects.remove(light)
        render.frame_camera(objects, turn, 10, 1.05)
        scene.render.filepath = path.replace(".png", "-%d.png" % k)
        bpy.ops.render.render(write_still=True)


def main():
    args = sys.argv[1:]
    render.reset()
    if args and args[0] == "--preview":
        return preview(args[1], args[2:])
    export_models.SIZE = SIZE
    bpy.context.scene.cycles.samples = 16
    done = []
    for name in args or BUILDERS:
        parts = BUILDERS[name]()
        bpy.context.view_layer.update()
        obj = export_models.join(name, parts)
        export_models.bake_weapon(name, obj)
        obj.hide_render = True
        done.append(obj)
        print("baked", name, sum(len(p.vertices) - 2 for p in obj.data.polygons), "triangles")
    bpy.ops.object.select_all(action="DESELECT")
    for obj in done:
        obj.hide_render = False
        obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=True, export_yup=True,
        export_image_format="JPEG", export_jpeg_quality=88, export_materials="EXPORT")
    print("EXPORTED", OUT)


if __name__ == "__main__":
    main()
