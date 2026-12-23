"""What RuneTech sells (scripts/runetech/), built in code: the T9 pistol, the
Raido machine pistol, the Thurs shotgun, a telescopic baton, a helmet, two
vests and the ammunition. The same geometry makes the in-game models
(export_runetech.py) and the backpack icons (tools/ui/item_icons/render.py).

The guns and the baton are built in the grip frame models.py describes: the
origin is the middle of the right hand's grip, +Z runs up out of the fist and
-Y is the way the barrel points. In Godot that's +Y up and +Z down the barrel
(see scripts/combat/guns.gd, which has where each muzzle is).

The helmet's origin is the middle of the skull. The vests are in the
survivor's rest pose, cut to clear his sweater, so the game can hang them on
his skeleton as they are (scripts/character/body_armour.gd).
"""

from __future__ import annotations

import math
import os
import random

import bpy
import bmesh
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from PIL import Image, ImageDraw, ImageFont

import render
from render import Mat, assign, box, lathe, painted_metal, rust_metal, tube
from models import place, slab, wrap, tape

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
PLAYER = os.path.join(ROOT, "assets", "characters", "player.glb")
FONT = os.path.join(ROOT, "assets", "fonts", "Orbitron-Variable.ttf")
TEX = "/tmp/item-tex"

LIME = (0.42, 0.85, 0.06)
CHARCOAL = (0.035, 0.038, 0.042)
SLATE = (0.09, 0.1, 0.11)

ORDER = ["rune_pistol", "rune_smg", "rune_shotgun", "rune_baton", "ballistic_helmet", "padded_vest", "plate_vest", "pistol_rounds", "shotgun_shells"]

## Strokes on a unit square, (x, y) with y up.
RUNES = {
    "tiwaz": [((0.5, 0), (0.5, 1)), ((0.5, 1), (0.12, 0.62)), ((0.5, 1), (0.88, 0.62))],
    "raido": [((0.22, 0), (0.22, 1)), ((0.22, 1), (0.75, 0.76)), ((0.75, 0.76), (0.22, 0.5)), ((0.22, 0.5), (0.8, 0))],
    "thurs": [((0.3, 0), (0.3, 1)), ((0.3, 0.8), (0.78, 0.5)), ((0.78, 0.5), (0.3, 0.2))],
    "algiz": [((0.5, 0), (0.5, 1)), ((0.5, 0.45), (0.1, 0.95)), ((0.5, 0.45), (0.9, 0.95))],
}


# --- Materials and marks -------------------------------------------------------

def finish(name: str, colour, wear: float = 0.42, scale: float = 30.0):
    """Cheap factory paint over steel, rubbed off the corners."""
    return painted_metal(name, colour, 0.15, wear, scale)


def steel(name: str = "GunSteel", tone: float = 0.2):
    return rust_metal(name, (tone, tone, tone * 1.05), 0.16, 60.0, 0.32)


def polymer(name: str, colour=CHARCOAL):
    """Moulded grip plastic with a pebbled skin."""
    m = Mat(name)
    grain = m.noise(700.0, 3, 0.6)
    edge = m.edges(0.002, True)
    m.feed("Base Color", m.mix(m.mask(edge, 0.35, 0.9), colour, tuple(min(1.0, c * 2.4 + 0.03) for c in colour)))
    m.feed("Roughness", m.mixf(grain, 0.55, 0.8))
    m.feed("Normal", m.bump(grain, 0.35, 0.0004))
    return m.mat


def lime(name: str = "RuneLime"):
    m = Mat(name)
    worn = m.mask(m.noise(120.0, 8, 0.7), 0.62, 0.68)
    m.feed("Base Color", m.mix(worn, LIME, (0.1, 0.14, 0.05)))
    m.set(Roughness=0.5)
    return m.mat


def rune(kind: str, material, origin, across, up, size: float, stroke: float = 0.12, lift: float = 0.0006):
    """A rune inlaid on a flat face: `across` and `up` span the face."""
    across, up = Vector(across).normalized(), Vector(up).normalized()
    out = across.cross(up)
    parts = []
    for a, b in RUNES[kind]:
        pa = Vector(origin) + across * ((a[0] - 0.5) * size * 0.8) + up * ((a[1] - 0.5) * size)
        pb = Vector(origin) + across * ((b[0] - 0.5) * size * 0.8) + up * ((b[1] - 0.5) * size)
        way = (pb - pa).normalized()
        bar = box("Rune", (size * stroke, (pb - pa).length + size * stroke * 0.7, lift * 2), 0.0, 1)
        side = way.cross(out).normalized()
        bar.matrix_world = Matrix.Translation((pa + pb) / 2) @ Matrix((side, way, out)).transposed().to_4x4()
        assign(bar, material)
        parts.append(bar)
    return parts


def barrel(name: str, radius: float, y0: float, y1: float, z: float, material, bore: float = 0.0, sides: int = 24):
    """A tube along the barrel's line from y0 back to y1 (y1 is the muzzle,
    the smaller), with a dark bore in its end."""
    length = y0 - y1
    profile = [(0.0, 0.0), (radius, 0.0), (radius, length - 0.0015), (radius - 0.0015, length)]
    if bore > 0.0:
        profile += [(bore, length), (bore, length - 0.02), (0.0, length - 0.02)]
    else:
        profile.append((0.0, length))
    obj = lathe(name, profile, sides)
    place(obj, (0.0, y0, z), (math.radians(90), 0, 0))
    assign(obj, material)
    return obj


def grip(material, back: float = 0.0):
    """A raked pistol grip through the fist."""
    outline = [(-0.019, 0.05), (0.024, 0.05), (0.022, 0.02), (0.03, -0.062), (-0.014, -0.066), (-0.02, -0.02)]
    obj = slab("Grip", [(y + back, z) for y, z in outline], 0.028, bevel=0.007)
    assign(obj, material)
    return obj


def trigger(material, y: float, z: float):
    """The guard, and the trigger in it."""
    guard = tube("Guard", [(0, y + 0.024, z), (0, y + 0.022, z - 0.024), (0, y, z - 0.031), (0, y - 0.024, z - 0.028), (0, y - 0.03, z)], 0.0028, material)
    blade = tube("Trigger", [(0, y + 0.006, z + 0.002), (0, y, z - 0.01), (0, y + 0.002, z - 0.021)], 0.0022, material)
    return [guard, blade]


# --- Guns ----------------------------------------------------------------------

def build_pistol(paths):
    """The T9: a square slab of a sidearm, the sort bought by the crate."""
    paint, metal, poly, green = finish("T9Slide", SLATE), steel(), polymer("T9Poly"), lime()
    slide = box("Slide", (0.028, 0.186, 0.033), 0.003, 3, (0, -0.062, 0.09))
    assign(slide, paint)
    frame = box("Frame", (0.025, 0.17, 0.022), 0.003, 3, (0, -0.055, 0.064))
    assign(frame, poly)
    rail = box("Rail", (0.02, 0.05, 0.008), 0.0015, 2, (0, -0.112, 0.051))
    assign(rail, poly)
    parts = [slide, frame, rail, grip(poly), barrel("Muzzle", 0.0085, -0.13, -0.161, 0.092, metal, 0.005)]
    parts += trigger(poly, -0.04, 0.054)
    base = box("MagBase", (0.03, 0.05, 0.01), 0.002, 2, (0, 0.009, -0.069))
    base.rotation_euler = (math.radians(-6), 0, 0)
    assign(base, metal)
    parts.append(base)
    for k in range(7):
        for x in (-0.0142, 0.0142):
            rib = box("Serration", (0.0012, 0.0024, 0.024), 0.0004, 1, (x, 0.004 + k * 0.0042, 0.09))
            assign(rib, metal)
            parts.append(rib)
    port = box("Port", (0.004, 0.034, 0.013), 0.001, 1, (-0.0128, -0.062, 0.1))
    assign(port, metal)
    front = box("FrontSight", (0.004, 0.008, 0.007), 0.0008, 1, (0, -0.146, 0.109))
    assign(front, green)
    rear = [box("RearSight", (0.007, 0.008, 0.008), 0.0008, 1, (x, 0.022, 0.109)) for x in (-0.008, 0.008)]
    for r in rear:
        assign(r, metal)
    stripe = [box("Stripe", (0.0012, 0.09, 0.003), 0.0, 1, (x, -0.098, 0.079)) for x in (-0.0142, 0.0142)]
    for s in stripe:
        assign(s, green)
    parts += [port, front, *rear, *stripe]
    parts += rune("tiwaz", green, (0.0141, -0.032, 0.09), (0, 1, 0), (0, 0, 1), 0.02)
    parts += rune("tiwaz", green, (-0.0141, -0.098, 0.092), (0, -1, 0), (0, 0, 1), 0.017)
    return parts


def build_smg(paths):
    """The Raido: a pressed-steel box that sprays, with a wire stock."""
    paint, metal, poly, green = finish("RaidoBody", CHARCOAL, 0.45), steel(), polymer("RaidoPoly"), lime()
    body = box("Receiver", (0.036, 0.25, 0.052), 0.004, 3, (0, -0.045, 0.084))
    assign(body, paint)
    shroud = box("Shroud", (0.034, 0.12, 0.04), 0.006, 3, (0, -0.225, 0.087))
    assign(shroud, poly)
    parts = [body, shroud, grip(poly), barrel("Barrel", 0.0095, -0.28, -0.335, 0.09, metal, 0.0055)]
    parts += trigger(metal, -0.045, 0.06)
    for k in range(4):
        for x in (-0.0172, 0.0172):
            slot = box("Slot", (0.002, 0.016, 0.012), 0.0005, 1, (x, -0.185 - k * 0.026, 0.092))
            assign(slot, metal)
            parts.append(slot)
    mag = slab("Magazine", [(-0.085, 0.065), (-0.12, 0.065), (-0.126, -0.02), (-0.142, -0.095), (-0.107, -0.102), (-0.092, -0.02)], 0.021, bevel=0.003)
    assign(mag, metal)
    well = box("MagWell", (0.03, 0.05, 0.03), 0.003, 2, (0, -0.103, 0.052))
    assign(well, paint)
    stop = box("HandStop", (0.026, 0.018, 0.032), 0.006, 3, (0, -0.272, 0.058))
    assign(stop, poly)
    rail = box("TopRail", (0.014, 0.2, 0.007), 0.001, 1, (0, -0.05, 0.113))
    assign(rail, metal)
    bolt = box("Bolt", (0.016, 0.01, 0.01), 0.002, 2, (-0.024, -0.09, 0.096))
    assign(bolt, metal)
    for x in (-0.015, 0.015):
        parts.append(tube("Stock", [(x, 0.07, 0.1), (x, 0.2, 0.1), (x, 0.235, 0.095), (x, 0.24, 0.06), (x, 0.246, 0.0)], 0.0045, metal))
    pad = box("Butt", (0.044, 0.012, 0.09), 0.005, 3, (0, 0.247, 0.04))
    assign(pad, poly)
    front = box("FrontSight", (0.004, 0.006, 0.02), 0.001, 1, (0, -0.27, 0.115))
    assign(front, green)
    rear = box("RearSight", (0.02, 0.01, 0.012), 0.002, 1, (0, 0.04, 0.12))
    assign(rear, metal)
    stripe = [box("Stripe", (0.0014, 0.13, 0.004), 0.0, 1, (x, -0.075, 0.066)) for x in (-0.0184, 0.0184)]
    for s in stripe:
        assign(s, green)
    parts += [mag, well, stop, rail, bolt, pad, front, rear, *stripe]
    parts += rune("raido", green, (0.0181, 0.03, 0.086), (0, 1, 0), (0, 0, 1), 0.028)
    parts += rune("raido", green, (-0.0181, 0.03, 0.086), (0, -1, 0), (0, 0, 1), 0.028)
    return parts


def build_shotgun(paths):
    """The Thurs: a pump gun with one idea in its head."""
    paint, metal, poly, green = finish("ThursBody", SLATE, 0.45), steel("ThursSteel", 0.16), polymer("ThursPoly"), lime()
    body = box("Receiver", (0.036, 0.2, 0.058), 0.005, 3, (0, -0.06, 0.082))
    assign(body, paint)
    parts = [body, grip(poly)]
    parts.append(barrel("Barrel", 0.0135, -0.15, -0.6, 0.097, metal, 0.0095))
    parts.append(barrel("Tube", 0.0125, -0.15, -0.5, 0.066, metal))
    clamp = box("Clamp", (0.03, 0.016, 0.058), 0.003, 2, (0, -0.485, 0.082))
    assign(clamp, metal)
    pump = box("Pump", (0.044, 0.15, 0.046), 0.01, 4, (0, -0.33, 0.066))
    assign(pump, poly)
    for k in range(7):
        rib = box("PumpRib", (0.047, 0.006, 0.04), 0.002, 2, (0, -0.268 - k * 0.0205, 0.064))
        assign(rib, poly)
        parts.append(rib)
    parts += trigger(metal, -0.045, 0.056)
    stock = slab("Stock", [(0.03, 0.105), (0.03, 0.06), (0.12, 0.045), (0.3, -0.035), (0.31, 0.092), (0.13, 0.092)], 0.034, bevel=0.008)
    assign(stock, poly)
    pad = slab("Pad", [(0.3, -0.038), (0.322, -0.034), (0.33, 0.092), (0.309, 0.094)], 0.036, bevel=0.005)
    assign(pad, metal)
    port = box("Port", (0.004, 0.06, 0.02), 0.002, 1, (-0.0172, -0.085, 0.088))
    assign(port, metal)
    front = box("FrontSight", (0.004, 0.008, 0.012), 0.001, 1, (0, -0.585, 0.114))
    assign(front, green)
    # Four spare shells in a carrier on his left side of it.
    red = Mat("ShellRed").set(Base_Color=(0.5, 0.03, 0.02, 1), Roughness=0.45).mat
    cap = render.brass("ShellBrass", 0.2, 200.0)
    for k in range(4):
        y = -0.012 - k * 0.026
        hull = lathe("Hull", [(0.0, 0.0), (0.0098, 0.0), (0.0098, 0.044), (0.0085, 0.046), (0.0, 0.046)], 18)
        place(hull, (0.028, y, 0.062))
        assign(hull, red)
        base = lathe("HullBase", [(0.0, -0.01), (0.0108, -0.01), (0.0108, -0.008), (0.0101, -0.007), (0.0101, 0.004), (0.0, 0.004)], 18)
        place(base, (0.028, y, 0.062))
        assign(base, cap)
        parts += [hull, base]
    carrier = box("Carrier", (0.018, 0.11, 0.018), 0.003, 2, (0.026, -0.051, 0.082))
    assign(carrier, poly)
    parts += [clamp, pump, stock, pad, port, front, carrier]
    parts += rune("thurs", green, (-0.0181, 0.012, 0.084), (0, -1, 0), (0, 0, 1), 0.034)
    parts += rune("thurs", green, (0.0174, 0.12, 0.068), (0, 1, 0), (0, 0, 1), 0.03)
    return parts


def build_baton(paths):
    """Three lengths of steel tube that leave a rubber handle in a hurry."""
    metal, poly, green = steel("BatonSteel", 0.24), polymer("BatonRubber"), lime()
    handle = lathe("Handle", render_ring(0.0155, -0.085, 0.085), 24, radial=lambda th, z: 1.0 + 0.05 * max(0.0, math.sin(z * 700.0)))
    assign(handle, poly)
    parts = [handle]
    for r, z0, z1 in ((0.0115, 0.08, 0.24), (0.0095, 0.235, 0.39), (0.0075, 0.385, 0.53)):
        section = lathe("Section", [(0.0, z0), (r, z0), (r, z1 - 0.012), (r * 1.12, z1 - 0.01), (r * 1.12, z1), (0.0, z1)], 24)
        assign(section, metal)
        parts.append(section)
    tip = lathe("Tip", [(0.0, 0.525), (0.0095, 0.53), (0.0125, 0.54), (0.0115, 0.552), (0.006, 0.558), (0.0, 0.559)], 24)
    assign(tip, metal)
    for z in (0.078, -0.078):
        ring = lathe("Ring", [(0.0, z - 0.004), (0.0168, z - 0.004), (0.0168, z + 0.004), (0.0, z + 0.004)], 24)
        assign(ring, green if z > 0 else metal)
        parts.append(ring)
    return parts + [tip]


def render_ring(radius: float, z0: float, z1: float, steps: int = 40):
    return [(0.0, z0)] + [(radius, z0 + (z1 - z0) * i / steps) for i in range(steps + 1)] + [(0.0, z1)]


# --- Armour --------------------------------------------------------------------

def build_helmet(paths):
    """A pot of pressed laminate with a rail either side and a lime stripe."""
    shell_mat, metal, poly, green = finish("HelmetShell", SLATE, 0.4, 14.0), steel(), polymer("HelmetStrap"), lime()

    def edge(a: float) -> float:
        """Height of the rim, by how far round from the front (radians)."""
        front = math.cos(a)
        return 0.012 if front > 0.72 else (-0.075 if front < 0.35 else -0.075 + 0.087 * (front - 0.35) / 0.37)

    mesh = bpy.data.meshes.new("Shell")
    bm = bmesh.new()
    rings, segments = 12, 40
    rows = []
    for i in range(rings + 1):
        row = []
        for s in range(segments):
            a = s / segments * math.tau
            low = max(-0.99, min(0.99, edge(a) / 0.138))
            tilt = (math.pi / 2 - math.asin(low)) * i / rings
            row.append(bm.verts.new((math.sin(a) * math.sin(tilt) * 0.119, -math.cos(a) * math.sin(tilt) * 0.143, math.cos(tilt) * 0.138)))
        rows.append(row)
    for i in range(rings):
        for s in range(segments):
            t = (s + 1) % segments
            bm.faces.new((rows[i][s], rows[i + 1][s], rows[i + 1][t], rows[i][t]))
    rim = [tuple(v.co) for v in rows[-1]]
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    for p in mesh.polygons:
        p.use_smooth = True
    shell = bpy.data.objects.new("Shell", mesh)
    bpy.context.scene.collection.objects.link(shell)
    thick = shell.modifiers.new("Solid", "SOLIDIFY")
    thick.thickness = 0.009
    thick.offset = 1.0
    assign(shell, shell_mat)
    parts = [shell, tube("Rim", rim + rim[:2], 0.006, poly)]
    for x in (-1, 1):
        rail = box("Rail", (0.01, 0.1, 0.018), 0.002, 2, (x * 0.127, 0.0, 0.012))
        rail.rotation_euler = (0, math.radians(-6 * x), 0)
        assign(rail, metal)
        ear = box("Ear", (0.016, 0.06, 0.05), 0.008, 3, (x * 0.122, 0.012, -0.045))
        assign(ear, poly)
        parts += [rail, ear]
        for y in (-0.03, 0.035):
            parts.append(tube("Strap", [(x * 0.112, y, -0.05), (x * 0.088, -0.03, -0.11), (x * 0.05, -0.066, -0.148), (0.0, -0.08, -0.156)], 0.0032, poly))
    mount = box("Mount", (0.042, 0.016, 0.036), 0.003, 2, (0, -0.147, 0.045))
    mount.rotation_euler = (math.radians(-20), 0, 0)
    assign(mount, metal)
    parts.append(mount)
    stripe = tube("Stripe", [(0.0, -math.sin(t) * 0.153, math.cos(t) * 0.1475) for t in [k * 0.1 - 1.25 for k in range(22)]], 0.0045, green)
    return parts + [stripe]


class Torso:
    """How far the survivor's sweater stands out from his middle, all round
    and all the way up, so a vest can be cut to clear it."""

    MIDDLE = -0.03
    LOW, HIGH = 1.04, 1.56
    ROWS, TURNS = 27, 64

    def __init__(self):
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=PLAYER)
        added = set(bpy.data.objects) - before
        sweater = next(o for o in added if "sweater" in o.name)
        deps = bpy.context.evaluated_depsgraph_get()
        mesh = sweater.data
        verts = [sweater.matrix_world @ v.co for v in mesh.vertices]
        tree = BVHTree.FromPolygons(verts, [tuple(p.vertices) for p in mesh.polygons])
        self.top = {}
        self.rows = []
        for r in range(self.ROWS):
            z = self.LOW + (self.HIGH - self.LOW) * r / (self.ROWS - 1)
            row = []
            for t in range(self.TURNS):
                a = t / self.TURNS * math.tau
                way = Vector((math.sin(a), -math.cos(a), 0.0))
                hit = tree.ray_cast(Vector((0.0, self.MIDDLE, z)), way, 0.5)
                row.append(min(hit[3], 0.21) if hit[0] else 0.12)
            self.rows.append(row)
        for _ in range(3):
            self._smooth()
        self.shoulder = lambda x, y: (tree.ray_cast(Vector((x, y, 1.9)), Vector((0, 0, -1)), 1.0)[0] or Vector((x, y, 1.45))).z
        for o in added:
            bpy.data.objects.remove(o)

    def _smooth(self):
        old = [list(r) for r in self.rows]
        for r in range(self.ROWS):
            for t in range(self.TURNS):
                near = [old[max(r - 1, 0)][t], old[min(r + 1, self.ROWS - 1)][t], old[r][t - 1], old[r][(t + 1) % self.TURNS]]
                # Never in towards him: only the hollows are filled.
                self.rows[r][t] = max(old[r][t], (sum(near) + old[r][t]) / 5.0)

    def radius(self, a: float, z: float) -> float:
        f = min(max((z - self.LOW) / (self.HIGH - self.LOW), 0.0), 1.0) * (self.ROWS - 1)
        g = (a / math.tau % 1.0) * self.TURNS
        r, t = min(int(f), self.ROWS - 2), int(g) % self.TURNS
        u, v = f - r, g - int(g)
        n = (t + 1) % self.TURNS
        low = self.rows[r][t] * (1 - v) + self.rows[r][n] * v
        high = self.rows[r + 1][t] * (1 - v) + self.rows[r + 1][n] * v
        return low * (1 - u) + high * u

    def at(self, a: float, z: float, out: float) -> Vector:
        d = self.radius(a, z) + out
        return Vector((math.sin(a) * d, self.MIDDLE - math.cos(a) * d, z))

    def panel(self, name: str, material, shape, out, thick: float, across: int = 60, up: int = 36):
        """A sheet hung round him: shape(u, v) gives the angle and height of
        each point of it (u and v from 0 to 1), and `out` (a number or
        out(a, z)) how far off the sweater it stands."""
        off = out if callable(out) else lambda a, z: out
        mesh = bpy.data.meshes.new(name)
        bm = bmesh.new()
        verts = []
        for j in range(up + 1):
            row = [shape(i / across, j / up) for i in range(across + 1)]
            verts.append([bm.verts.new(self.at(a, z, off(a, z))) for a, z in row])
        for j in range(up):
            for i in range(across):
                bm.faces.new((verts[j][i], verts[j][i + 1], verts[j + 1][i + 1], verts[j + 1][i]))
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
        bm.to_mesh(mesh)
        bm.free()
        for p in mesh.polygons:
            p.use_smooth = True
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        solid = obj.modifiers.new("Solid", "SOLIDIFY")
        solid.thickness = thick
        solid.offset = 1.0
        assign(obj, material)
        return obj

    def straps(self, material, out: float, width: float, thick: float, front_z: float, back_z: float):
        """Over each shoulder, from the front panel to the back one."""
        parts = []
        for side in (-1, 1):
            path = []
            for k in range(15):
                t = k / 14
                x = side * (0.088 + 0.012 * math.sin(t * math.pi))
                if t < 0.25:
                    a = math.atan2(abs(x), 0.12) * side
                    p = self.at(a, front_z + (1.475 - front_z) * t / 0.25, out)
                    p.x = x
                elif t > 0.75:
                    a = math.pi - math.atan2(abs(x), 0.12) * side
                    p = self.at(a, back_z + (1.475 - back_z) * (1 - t) / 0.25, out)
                    p.x = x
                else:
                    y = -0.115 + 0.17 * (t - 0.25) / 0.5
                    p = Vector((x, y, self.shoulder(x, y) + out))
                path.append(p)
            for _ in range(2):
                path = [path[0]] + [(path[i - 1] + path[i] * 2 + path[i + 1]) / 4 for i in range(1, 14)] + [path[-1]]
            mesh = bpy.data.meshes.new("Strap")
            bm = bmesh.new()
            rows = [[bm.verts.new((p.x + w, p.y, p.z - abs(w) * 0.12)) for w in (-width / 2, 0.0, width / 2)] for p in path]
            for a, b in zip(rows, rows[1:]):
                for i in range(2):
                    bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            if sum(f.normal.z for f in bm.faces) < 0:
                bmesh.ops.reverse_faces(bm, faces=bm.faces)
            bm.to_mesh(mesh)
            bm.free()
            for p in mesh.polygons:
                p.use_smooth = True
            obj = bpy.data.objects.new("Strap", mesh)
            bpy.context.scene.collection.objects.link(obj)
            solid = obj.modifiers.new("Solid", "SOLIDIFY")
            solid.thickness = thick
            solid.offset = 1.0
            assign(obj, material)
            parts.append(obj)
        return parts


def _vest_shape(u: float, v: float):
    """Front and back up to the collar, cut away under the arms and scooped
    at the throat."""
    a = u * math.tau
    x = abs(math.sin(a))
    t = min(max((0.84 - x) / 0.3, 0.0), 1.0)
    top = 1.27 + 0.165 * t * t * (3.0 - 2.0 * t)
    if math.cos(a) > 0.0:
        top = min(top, 1.38 + 0.5 * x * x)
    return a, 1.07 + (top - 1.07) * v


def _band(a0: float, a1: float, z0: float, z1: float):
    return lambda u, v: (a0 + (a1 - a0) * u, z0 + (z1 - z0) * v)


def _pouch(torso, x: float, z: float, size, material, out: float):
    a = math.atan2(x, 0.13)
    p = torso.at(a, z, out + size[1] / 2)
    pouch = box("Pouch", size, 0.006, 3, (x, p.y, z))
    pouch.rotation_euler = (0, 0, a * 0.8)
    assign(pouch, material)
    flap = box("Flap", (size[0] * 1.04, size[1] * 1.12, size[2] * 0.36), 0.005, 3, (x, p.y - 0.001, z + size[2] * 0.34))
    flap.rotation_euler = pouch.rotation_euler
    assign(flap, material)
    return [pouch, flap]


def build_padded_vest(paths):
    """Quilted panels over something the label calls ballistic fibre."""
    torso = Torso()
    fabric = render.cloth("PadCloth", paths["twill"], 40.0, (0.1, 0.115, 0.125), (0.03, 0.035, 0.04), grime=0.45, bump=0.4, seed=3.0)
    webbing = render.cloth("PadWeb", paths["twill"], 90.0, (0.05, 0.055, 0.06), (0.015, 0.016, 0.018), grime=0.4, bump=0.5, seed=5.0)
    green, metal = lime(), steel()

    def quilt(a, z):
        return 0.01 + 0.007 * abs(math.sin((z - 1.07) / 0.052 * math.pi)) ** 0.6
    parts = [torso.panel("Quilt", fabric, _vest_shape, quilt, 0.012, 64, 40)]
    parts += torso.straps(webbing, 0.012, 0.058, 0.011, 1.37, 1.4)
    for z in (1.115, 1.205):
        parts.append(torso.panel("Belt", webbing, _band(0.0, math.tau, z - 0.013, z + 0.013), 0.027, 0.004, 48, 1))
        buckle = torso.at(0.0, z, 0.036)
        clip = box("Buckle", (0.045, 0.01, 0.032), 0.003, 2, tuple(buckle))
        assign(clip, metal)
        parts.append(clip)
    tab = torso.at(0.42, 1.345, 0.03)
    patch = box("Patch", (0.05, 0.004, 0.05), 0.002, 2, tuple(tab))
    patch.rotation_euler = (0, 0, 0.4)
    assign(patch, webbing)
    face = Vector((math.sin(0.4), -math.cos(0.4), 0.0))
    parts.append(patch)
    parts += rune("algiz", green, tab + face * 0.0026, (math.cos(0.4), math.sin(0.4), 0), (0, 0, 1), 0.036)
    return parts


def build_plate_vest(paths):
    """Pressed plates front and back in a webbing carrier. Heavy."""
    torso = Torso()
    webbing = render.cloth("CarrierWeb", paths["twill"], 60.0, (0.07, 0.078, 0.082), (0.02, 0.022, 0.025), grime=0.45, bump=0.5, seed=8.0)
    plate, metal, green = finish("Plate", SLATE, 0.4, 16.0), steel(), lime()
    parts = [torso.panel("Carrier", webbing, _vest_shape, 0.012, 0.012, 60, 20)]
    parts += torso.straps(webbing, 0.013, 0.066, 0.016, 1.37, 1.4)

    def shield(middle, low, high):
        def shape(u, v):
            z = low + (high - low) * v
            half = 0.9 - 0.42 * max(0.0, (v - 0.55) / 0.45) - 0.12 * max(0.0, (0.15 - v) / 0.15)
            return middle + (u * 2.0 - 1.0) * half, z
        return shape
    parts.append(torso.panel("Plate", plate, shield(0.0, 1.19, 1.415), 0.027, 0.013, 26, 18))
    parts.append(torso.panel("Plate", plate, shield(math.pi, 1.12, 1.44), 0.027, 0.013, 26, 18))
    for side in (-1, 1):
        for z in (1.1, 1.165, 1.23):
            parts.append(torso.panel("Side", webbing, _band(*sorted((side * 0.95, side * 2.2)), z - 0.02, z + 0.02), 0.026, 0.006, 14, 1))
    for x in (-0.09, 0.0, 0.09):
        parts += _pouch(torso, x, 1.125, (0.074, 0.032, 0.085), webbing, 0.026)
    for x in (-0.085, 0.085):
        bolt = torso.at(math.atan2(x, 0.13), 1.365, 0.042)
        head = lathe("Bolt", [(0.0, 0.0), (0.008, 0.0), (0.008, 0.003), (0.006, 0.005), (0.0, 0.005)], 14)
        place(head, tuple(bolt), (math.radians(90), 0, math.atan2(x, 0.13)))
        assign(head, metal)
        parts.append(head)
    middle = torso.at(0.0, 1.3, 0.0425)
    parts += rune("algiz", green, middle, (1, 0, 0), (0, 0, 1), 0.072, 0.1, 0.0018)
    band = torso.panel("Band", green, _band(-0.7, 0.7, 1.198, 1.206), 0.0405, 0.0012, 24, 1)
    return parts + [band]


# --- Ammunition ----------------------------------------------------------------

def _label(name: str, big: str, small: str) -> str:
    os.makedirs(TEX, exist_ok=True)
    img = Image.new("RGB", (768, 384), (24, 26, 28))
    d = ImageDraw.Draw(img)

    def font(size, weight):
        f = ImageFont.truetype(FONT, size)
        f.set_variation_by_axes([weight])
        return f
    d.rectangle((0, 0, 768, 74), fill=(158, 226, 40))
    d.text((30, 12), "RUNETECH", font=font(44, 900), fill=(18, 20, 20))
    d.text((30, 118), big, font=font(118, 900), fill=(226, 232, 222))
    d.text((32, 290), small, font=font(40, 600), fill=(158, 226, 40))
    path = os.path.join(TEX, name + ".png")
    img.save(path)
    return path


def _carton(size, art: str):
    """An open-topped carton with its label on the front face."""
    w, d, h = size
    card = Mat("Carton").set(Base_Color=(0.03, 0.033, 0.036, 1), Roughness=0.7).mat
    parts = []
    t = 0.0016
    for s, at in (((w, t, h), (0, -d / 2, h / 2)), ((w, t, h), (0, d / 2, h / 2)), ((t, d, h), (-w / 2, 0, h / 2)), ((t, d, h), (w / 2, 0, h / 2)), ((w, d, t), (0, 0, t / 2))):
        wall = box("Wall", s, 0.0004, 1, at)
        assign(wall, card)
        parts.append(wall)
    lid = box("Lid", (w, d, t), 0.0004, 1, (0, d / 2 + math.cos(math.radians(110)) * -d / 2, h + math.sin(math.radians(110)) * d / 2))
    lid.rotation_euler = (math.radians(70), 0, 0)
    assign(lid, card)
    mesh = bpy.data.meshes.new("Label")
    y = -d / 2 - 0.0012
    mesh.from_pydata([(-w / 2, y, 0), (w / 2, y, 0), (w / 2, y, h), (-w / 2, y, h)], [], [(0, 1, 2, 3)])
    label = bpy.data.objects.new("Label", mesh)
    bpy.context.scene.collection.objects.link(label)
    # By position, as the export gives everything new UVs.
    m = Mat("LabelArt")
    where = m.node("ShaderNodeMapping")
    where.inputs["Rotation"].default_value = (math.radians(-90), 0, 0)
    where.inputs["Scale"].default_value = (1 / w, 1, 1 / h)
    m.link(m.node("ShaderNodeNewGeometry").outputs["Position"], where.inputs["Vector"])
    split = m.node("ShaderNodeSeparateXYZ")
    m.link(m.node("ShaderNodeTexCoord").outputs["Object"], split.inputs[0])
    join = m.node("ShaderNodeCombineXYZ")
    m.link(m.math("ADD", m.math("DIVIDE", split.outputs["X"], w), 0.5), join.inputs["X"])
    m.link(m.math("DIVIDE", split.outputs["Z"], h), join.inputs["Y"])
    m.feed("Base Color", m.image(art, join.outputs["Vector"], extension="EXTEND").outputs["Color"])
    m.set(Roughness=0.6)
    assign(label, m.mat)
    return parts + [lid, label]


def build_pistol_rounds(paths):
    parts = _carton((0.105, 0.062, 0.05), _label("rune_9mm", "9 MM", "50 ROUNDS. MOST OF THEM GO OFF."))
    case, tip = render.brass("Case", 0.12, 200.0), Mat("Copper").set(Base_Color=(0.75, 0.3, 0.14, 1), Metallic=1.0, Roughness=0.3).mat

    def cartridge(at, rot=(0, 0, 0)):
        body = lathe("Case", [(0.0, 0.0), (0.0058, 0.0), (0.0058, 0.0014), (0.0048, 0.002), (0.0055, 0.003), (0.0053, 0.021), (0.0, 0.021)], 20)
        nose = lathe("Nose", [(0.0, 0.02), (0.005, 0.02), (0.0049, 0.024), (0.0038, 0.029), (0.0018, 0.0325), (0.0, 0.0332)], 20)
        for o, m in ((body, case), (nose, tip)):
            place(o, at, rot)
            assign(o, m)
        return [body, nose]
    for i in range(7):
        for j in range(4):
            parts += cartridge((-0.0435 + i * 0.0145, -0.021 + j * 0.014, 0.024))
    for at, turn in (((-0.05, -0.062, 0.0056), 0.5), ((0.012, -0.056, 0.0056), 1.35), ((0.062, -0.045, 0.0056), -0.6)):
        parts += cartridge(at, (0, math.radians(90), turn))
    return parts


def build_shotgun_shells(paths):
    parts = _carton((0.12, 0.075, 0.062), _label("rune_12", "12 BORE", "25 SHELLS. POINT AWAY FROM FACE."))
    hull_mat = Mat("Hull").set(Base_Color=(0.55, 0.035, 0.02, 1), Roughness=0.42).mat
    cap = render.brass("HullBrass", 0.12, 200.0)

    def shell(at, rot=(0, 0, 0)):
        base = lathe("Base", [(0.0, 0.0), (0.0112, 0.0), (0.0112, 0.0018), (0.0102, 0.0024), (0.0102, 0.016), (0.0, 0.016)], 24)
        hull = lathe("Hull", [(0.0, 0.015), (0.0098, 0.015), (0.0098, 0.054), (0.0086, 0.0575), (0.004, 0.0565), (0.0, 0.055)], 24, radial=lambda th, z: 1.0 + 0.02 * math.cos(th * 16))
        for o, m in ((base, cap), (hull, hull_mat)):
            place(o, at, rot)
            assign(o, m)
        return [base, hull]
    # Brass end up, the way they come.
    for i in range(5):
        for j in range(3):
            parts += shell((-0.046 + i * 0.023, -0.023 + j * 0.023, 0.066), (math.radians(180), 0, 0))
    for at, turn in (((-0.058, -0.082, 0.0112), 0.35), ((0.03, -0.074, 0.0112), 1.0)):
        parts += shell(at, (0, math.radians(90), turn))
    return parts


BUILDERS = {
    "rune_pistol": build_pistol,
    "rune_smg": build_smg,
    "rune_shotgun": build_shotgun,
    "rune_baton": build_baton,
    "ballistic_helmet": build_helmet,
    "padded_vest": build_padded_vest,
    "plate_vest": build_plate_vest,
    "pistol_rounds": build_pistol_rounds,
    "shotgun_shells": build_shotgun_shells,
}


def build(item: str, paths):
    return BUILDERS[item](paths)


def icon_builder(item: str):
    """A render.py builder: guns side on with the muzzle up to the right, the
    rest standing as they are."""
    def builder(paths):
        parts = build(item, paths)
        if item == "rune_baton":
            turn = Matrix(((0, -0.7071, 0.7071, 0), (0, 0.7071, 0.7071, 0), (-1, 0, 0, 0), (0, 0, 0, 1)))
        elif item.startswith("rune_"):
            # His right side of it to the camera, tipped up a little.
            turn = Matrix.Rotation(math.radians(-16), 4, "Y") @ Matrix.Rotation(math.radians(90), 4, "Z")
        else:
            turn = Matrix.Rotation(math.radians(-24), 4, "Z")
        pivot = bpy.data.objects.new(item + "Pivot", None)
        bpy.context.scene.collection.objects.link(pivot)
        for part in parts:
            if part.parent is None:
                part.parent = pivot
        pivot.matrix_world = turn
        bpy.context.scene.view_settings.exposure = 0.55
        return parts, dict(azimuth=0, elevation=74 if item == "rune_baton" else 26 if item in ("pistol_rounds", "shotgun_shells") else 10)
    return builder
