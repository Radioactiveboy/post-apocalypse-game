"""Models, lights and renders the faction emblems shown on the Relations page.

    python3 -m venv /tmp/bpyvenv && /tmp/bpyvenv/bin/pip install bpy==5.3.1 pillow numpy
    /tmp/bpyvenv/bin/python tools/ui/faction_art/render.py [faction_id ...]
    /tmp/bpyvenv/bin/python tools/ui/faction_art/finish.py [sheet.png]

Built the same way as the item icons (tools/ui/item_icons/render.py, whose
scene, lights, camera and material helpers this reuses): everything in code,
Cycles on a transparent background, then finish.py sets each one on its
card backdrop. Each faction is one object that stands for them:

- heights_dwellers: the residents' association's enamel sign, dented and
  bolted up, still smiling.
- kronos_kings: a cast iron weight plate with the Kings' crown over a barbell,
  and a glowing amber Kronos pin leaning on it.
- jakobs_boyz: their mark cut out of steel (tools/world/boyz_mark.py), bolted
  to a black plate, and Jakob's rivet gun.
- local_thugs: a crude welded knuckle duster with nail spikes, lying on a
  blood-red rag.
- dagbore_industries: the company badge cast in bronze, the bull's head on
  its cogged wheel (built from the tables in scripts/dagbore/dagbore_emblem.gd).
- morami_corporation: the camellia crest in gold on a porcelain medallion,
  set in black lacquer, with a jade ampoule lying across it.
"""

from __future__ import annotations

import importlib.util
import math
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
_spec = importlib.util.spec_from_file_location("item_render", os.path.join(HERE, "..", "item_icons", "render.py"))
base = importlib.util.module_from_spec(_spec)
sys.modules["item_render"] = base
_spec.loader.exec_module(base)
import decals  # noqa: E402

bpy = base.bpy
bmesh = base.bmesh
Vector = base.Vector
Mat = base.Mat
assign = base.assign

RAW = "/tmp/faction-art-raw"
TEX = "/tmp/faction-tex"
SIZE = 768


def planar(m: Mat, half_x: float, half_y: float):
    """Object X/Y mapped to 0..1 image coordinates over +-half_x, +-half_y."""
    sep = m.node("ShaderNodeSeparateXYZ")
    m.link(m.coord("Object"), sep.inputs[0])
    comb = m.node("ShaderNodeCombineXYZ")
    m.link(m.math("ADD", m.math("MULTIPLY", sep.outputs["X"], 0.5 / half_x), 0.5), comb.inputs["X"])
    m.link(m.math("ADD", m.math("MULTIPLY", sep.outputs["Y"], 0.5 / half_y), 0.5), comb.inputs["Y"])
    return comb.outputs["Vector"], sep.outputs["Z"]


def pivot(name: str, parts, rotation) -> None:
    p = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(p)
    for o in parts:
        o.parent = p
    p.rotation_euler = tuple(math.radians(a) for a in rotation)


# --- Happy Heights Dwellers ----------------------------------------------------

def build_heights_dwellers(paths):
    sx, sy, t = 0.36, 0.24, 0.004
    dents = [(0.11, -0.06, 0.035, 0.006), (-0.13, 0.08, 0.02, 0.004), (0.02, 0.1, 0.015, 0.003)]

    def shape(x, y):
        z = 0.008 * math.sin((x / sx + 0.5) * math.pi) * 0.6 - 0.004 * (y / sy) ** 2
        for dx, dy, r, depth in dents:
            d = math.hypot(x - dx, y - dy)
            if d < r:
                z -= depth * (1 - (d / r) ** 2) ** 2
        # The bottom right corner is bent forward where somebody kicked it.
        if x > 0.12 and y < -0.07:
            z += (x - 0.12) * (-0.07 - y) * 1.4
        return z

    sign = base.grid_sheet("Sign", sx, sy, 180, 120, shape, t)
    m = Mat("Enamel")
    uv = m.node("ShaderNodeUVMap")
    mapping = m.node("ShaderNodeMapping")
    mapping.inputs["Scale"].default_value = (1.0, sx / sy, 1.0)
    m.link(uv.outputs["UV"], mapping.inputs["Vector"])
    art = m.image(paths["heights_sign"], mapping.outputs["Vector"], extension="EXTEND")
    n1 = m.noise(18, 10, 0.7, distortion=0.5)
    n2 = m.noise(90, 8, 0.7)
    edge = m.edges(0.003, True)
    chip = m.mask(m.math("ADD", n1, m.math("MULTIPLY", edge, 0.9)), 0.63, 0.65)
    rust = m.ramp(n2, [(0.3, (0.09, 0.03, 0.012)), (0.75, (0.36, 0.12, 0.04))])
    col = m.mix(chip, art.outputs["Color"], rust)
    crev = m.edges(0.01, False)
    col = m.mix(m.math("SUBTRACT", 1.0, crev), col, (0.03, 0.02, 0.015), "MULTIPLY")
    m.feed("Base Color", col)
    m.feed("Roughness", m.mixf(chip, 0.3, 0.85))
    m.set(Coat_Weight=0.4, Coat_Roughness=0.3)
    m.feed("Normal", m.bump(m.math("ADD", chip, m.math("MULTIPLY", n2, 0.1)), 0.5, 0.0006))
    assign(sign, m.mat)
    parts = [sign]
    steel = base.rust_metal("Bolt", (0.55, 0.52, 0.48), 0.45, 400.0, 0.35)
    for bx, by in ((-0.155, 0.095), (0.155, 0.095), (-0.155, -0.095), (0.155, -0.095)):
        prof = [(0.0, 0.0), (0.011, 0.0), (0.011, 0.002), (0.009, 0.004), (0.005, 0.0055), (0.0, 0.006)]
        bolt = base.lathe("Bolt", prof, 32)
        bolt.location = (bx, by, shape(bx, by) + t / 2)
        assign(bolt, steel)
        parts.append(bolt)
    # A twist of wire still through the top, where it used to hang.
    wire_mat = base.rust_metal("Wire", (0.6, 0.58, 0.55), 0.3, 300.0, 0.3)
    parts.append(base.tube("Wire", [(-0.06, 0.118, 0.0), (-0.07, 0.16, 0.01), (-0.02, 0.2, 0.0), (0.03, 0.17, -0.01), (0.06, 0.118, 0.0)], 0.0016, wire_mat))
    pivot("SignPivot", parts, (88, 0, 4))
    return parts, dict(azimuth=-14, elevation=10)


# --- Kronos Kings ------------------------------------------------------------

def build_kronos_kings(paths):
    R = 0.2
    prof = [(0.018, 0.0), (R - 0.003, 0.0), (R, 0.004), (R, 0.026), (R - 0.004, 0.031), (0.188, 0.031), (0.182, 0.019),
            (0.042, 0.019), (0.036, 0.03), (0.022, 0.03), (0.018, 0.026), (0.018, 0.0)]
    plate = base.lathe("Plate", prof, 160)
    m = Mat("CastIron")
    vec, z = planar(m, R, R)
    face = m.mask(z, 0.017, 0.019)
    height = m.image(paths["kings_height"], vec, non_color=True, extension="CLIP")
    gold = m.image(paths["kings_colour"], vec, extension="CLIP")
    cast = m.math("MULTIPLY", height.outputs["Color"], face)
    n1 = m.noise(14, 10, 0.7, distortion=0.4)
    n2 = m.noise(120, 8, 0.7)
    edge = m.edges(0.004, True)
    bare = m.mask(m.math("ADD", n1, m.math("ADD", m.math("MULTIPLY", edge, 0.6), m.math("MULTIPLY", cast, 0.25))), 0.66, 0.7)
    black = m.mix(m.mask(n2, 0.2, 0.9), (0.018, 0.018, 0.02), (0.008, 0.008, 0.009))
    iron = m.ramp(n2, [(0.25, (0.16, 0.15, 0.14)), (0.7, (0.3, 0.12, 0.05))])
    col = m.mix(bare, black, iron)
    paint = m.math("MULTIPLY", gold.outputs["Alpha"], face)
    col = m.mix(paint, col, gold.outputs["Color"])
    crev = m.edges(0.012, False)
    col = m.mix(m.math("SUBTRACT", 1.0, crev), col, (0.02, 0.015, 0.01), "MULTIPLY")
    m.feed("Base Color", col)
    m.feed("Metallic", m.mixf(paint, m.mixf(bare, 0.0, 0.8), 0.6))
    m.feed("Roughness", m.mixf(paint, m.mixf(bare, 0.62, 0.45), 0.4))
    m.feed("Specular IOR Level", m.mixf(bare, 0.25, 0.5))
    grain = m.noise(500, 4, 0.6)
    m.feed("Normal", m.bump(m.math("ADD", m.math("MULTIPLY", cast, 1.0), m.math("MULTIPLY", grain, 0.08)), 1.0, 0.0025))
    assign(plate, m.mat)
    parts = [plate]
    pivot("PlatePivot", [plate], (78, 0, 6))
    # A Kronos pin: a steel auto-injector with a window of glowing amber.
    pin_parts = []
    steel = base.rust_metal("PinSteel", (0.72, 0.7, 0.66), 0.08, 500.0, 0.25)
    for i, (z0, z1, kind) in enumerate(((0.0, 0.03, "steel"), (0.03, 0.09, "glass"), (0.09, 0.115, "steel"))):
        if kind == "steel":
            prof = [(0.0, z0), (0.0085, z0), (0.0092, z0 + 0.002), (0.0092, z1 - 0.002), (0.0085, z1), (0.0, z1)]
            part = base.lathe("Pin%d" % i, prof, 48)
            assign(part, steel)
        else:
            prof = [(0.0, z0), (0.0088, z0), (0.0088, z1), (0.0, z1)]
            part = base.lathe("PinGlass", prof, 48)
            g = Mat("Kronos")
            g.set(Base_Color=(0.5, 0.14, 0.005, 1), Roughness=0.2, Coat_Weight=1.0, Coat_Roughness=0.05, Emission_Color=(1.0, 0.3, 0.01, 1), Emission_Strength=0.35)
            assign(part, g.mat)
        pin_parts.append(part)
    needle = base.lathe("Needle", [(0.0, 0.115), (0.004, 0.115), (0.0035, 0.135), (0.0, 0.14)], 24)
    assign(needle, Mat("Cap").set(Base_Color=(0.6, 0.05, 0.03, 1), Roughness=0.4).mat)
    pin_parts.append(needle)
    pin = bpy.data.objects.new("Pin", None)
    bpy.context.scene.collection.objects.link(pin)
    for p in pin_parts:
        p.parent = pin
    # Lying across the plate face below the barbell, in the plate's own frame.
    pin.parent = bpy.data.objects["PlatePivot"]
    pin.scale = (1.6, 1.6, 1.6)
    pin.location = (-0.09, -0.16, 0.034)
    pin.rotation_euler = (0, math.radians(90), math.radians(20))
    parts += pin_parts
    # Amber light off the pin onto the plate.
    glow = bpy.data.lights.new("PinGlow", "POINT")
    glow.energy = 3.0
    glow.color = (1.0, 0.55, 0.15)
    glow.shadow_soft_size = 0.02
    gobj = bpy.data.objects.new("PinGlow", glow)
    bpy.context.scene.collection.objects.link(gobj)
    gobj.parent = bpy.data.objects["PlatePivot"]
    gobj.location = (0.02, -0.11, 0.07)
    return parts, dict(azimuth=-12, elevation=8, exposure=-0.35)


# --- Local Thugs -------------------------------------------------------------

def build_local_thugs(paths):
    rng = random.Random(4)
    # The rag, crumpled flat.
    folds = [(rng.uniform(-0.12, 0.12), rng.uniform(-0.1, 0.1), rng.uniform(0.012, 0.04), rng.uniform(-0.008, 0.01)) for _ in range(40)]

    def rag_shape(x, y):
        z = 0.0
        for fx, fy, r, h in folds:
            z += h * math.exp(-((x - fx) ** 2 + (y - fy) ** 2) / (r * r))
        return z + 0.003 * math.sin(x * 90 + y * 40)

    rag = base.grid_sheet("Rag", 0.3, 0.26, 150, 130, rag_shape, 0.003)
    rm = Mat("Rag")
    uv = rm.node("ShaderNodeUVMap")
    tex = rm.image(paths["thug_rag"], uv.outputs["UV"])
    rm.feed("Base Color", rm.mix(0.5, tex.outputs["Color"], (0.0, 0.0, 0.0), "MULTIPLY"))
    rm.set(Roughness=1.0, Sheen_Weight=0.15, Sheen_Tint=(1.0, 0.4, 0.35, 1))
    rm.feed("Normal", rm.bump(rm.noise(900, 3, 0.5), 0.25, 0.0004))
    assign(rag, rm.mat)
    parts = [rag]

    # The knuckle duster: a plate with four finger holes, a palm grip below.
    dust = base.box("Duster", (0.112, 0.036, 0.012), 0.0, location=(0, 0.012, 0.018))
    holes = []
    for i in range(4):
        hole = bpy.data.objects.new("Hole", None)
        cyl = bpy.data.meshes.new("HoleMesh")
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=40, radius1=0.0105, radius2=0.0105, depth=0.05)
        bm.to_mesh(cyl)
        bm.free()
        hole = bpy.data.objects.new("Hole%d" % i, cyl)
        bpy.context.scene.collection.objects.link(hole)
        hole.location = (-0.039 + i * 0.026, 0.008, 0.018)
        hole.hide_render = True
        mod = dust.modifiers.new("Hole%d" % i, "BOOLEAN")
        mod.object = hole
        mod.operation = "DIFFERENCE"
        holes.append(hole)
    bev = dust.modifiers.new("Bevel", "BEVEL")
    bev.width = 0.0018
    bev.segments = 3
    bev.limit_method = "ANGLE"
    grip = base.box("Grip", (0.1, 0.012, 0.014), 0.004, 4, (0, -0.032, 0.017))
    struts = [base.box("Strut", (0.01, 0.026, 0.01), 0.002, 3, (x, -0.018, 0.018)) for x in (-0.048, 0.048)]
    metal = Mat("DusterSteel")
    n1 = metal.noise(40, 10, 0.7, distortion=0.6)
    n2 = metal.noise(300, 8, 0.7)
    edge = metal.edges(0.003, True)
    rust = metal.mask(metal.math("ADD", n1, metal.math("MULTIPLY", edge, -0.4)), 0.5, 0.58)
    blood = metal.mask(metal.noise(25, 6, 0.6, distortion=1.5), 0.54, 0.6)
    steel = metal.mix(metal.mask(n2, 0.3, 0.8), (0.26, 0.25, 0.24), (0.15, 0.145, 0.14))
    col = metal.mix(rust, steel, metal.ramp(n2, [(0.3, (0.1, 0.03, 0.01)), (0.75, (0.35, 0.12, 0.04))]))
    col = metal.mix(blood, col, (0.05, 0.004, 0.003))
    metal.feed("Base Color", col)
    metal.feed("Metallic", metal.mixf(rust, 1.0, 0.2))
    metal.feed("Roughness", metal.mixf(blood, metal.mixf(rust, 0.35, 0.8), 0.25))
    metal.feed("Normal", metal.bump(metal.math("MULTIPLY", rust, n2), 0.4, 0.001))
    for o in [dust, grip] + struts:
        assign(o, metal.mat)
    parts += [dust, grip] + struts
    # Nails welded on along the top, ground to points, and weld beads.
    weld = base.rust_metal("Weld", (0.25, 0.22, 0.2), 0.5, 600.0, 0.6)
    for i in range(4):
        x = -0.039 + i * 0.026
        nail = base.lathe("Nail%d" % i, [(0.0, 0.0), (0.0028, 0.0), (0.0026, 0.014), (0.0004, 0.024), (0.0, 0.025)], 16)
        assign(nail, base.rust_metal("Nail", (0.6, 0.58, 0.55), 0.35, 500.0, 0.3))
        nail.location = (x + rng.uniform(-0.003, 0.003), 0.028, 0.018)
        nail.rotation_euler = (math.radians(-90 + rng.uniform(-12, 12)), math.radians(rng.uniform(-10, 10)), 0)
        bead = base.lathe("Bead%d" % i, [(0.0, -0.002), (0.0055, 0.0), (0.004, 0.003), (0.0, 0.004)], 20)
        assign(bead, weld)
        bead.location = (nail.location.x, 0.029, 0.018)
        bead.rotation_euler = (math.radians(-90), 0, 0)
        parts += [nail, bead]
    # Grip wrapped in grimy tape.
    tape = Mat("GripTape")
    tape.feed("Base Color", tape.mix(tape.mask(tape.noise(200, 6), 0.3, 0.8), (0.08, 0.075, 0.07), (0.03, 0.028, 0.026)))
    tape.set(Roughness=0.7)
    tape.feed("Normal", tape.bump(tape.noise(800, 3), 0.3, 0.0003))
    pts = [(-0.042 + i * 0.00045, -0.032 + 0.0085 * math.sin(i * 0.9), 0.017 + 0.0095 * math.cos(i * 0.9)) for i in range(186)]
    parts.append(base.tube("Tape", pts, 0.0024, tape.mat))
    duster_parts = parts[1:]
    piv = bpy.data.objects.new("DusterPivot", None)
    bpy.context.scene.collection.objects.link(piv)
    for o in duster_parts + holes:
        o.parent = piv
    piv.location = (0.0, -0.005, 0.006)
    piv.scale = (1.55, 1.55, 1.55)
    piv.rotation_euler = (math.radians(6), math.radians(-4), math.radians(14))
    pivot("RagPivot", [rag], (0, 0, -8))
    return parts, dict(azimuth=-10, elevation=48, exposure=-0.6)


# --- Dagbore Industries ------------------------------------------------------

def _dagbore_tables():
    """The bull's facets and the cog's numbers, from the same tables as the
    in-game badge (scripts/dagbore/dagbore_emblem.gd, via the poster tool)."""
    spec = importlib.util.spec_from_file_location("dagbore_posters", os.path.join(HERE, "..", "..", "dagbore", "posters.py"))
    posters = importlib.util.module_from_spec(spec)
    sys.modules["dagbore_posters"] = posters
    spec.loader.exec_module(posters)
    return posters.FACETS, posters


def _gd_const(source: str, name: str) -> float:
    import re
    return float(re.search(r"const %s := ([-0-9.]+)" % name, source).group(1))


def bronze(name: str, base_col, soot: float):
    """Cast bronze: polished on the high edges, soot in every crevice."""
    m = Mat(name)
    n1 = m.noise(30, 10, 0.7, distortion=0.4)
    n2 = m.noise(260, 8, 0.7)
    edge = m.edges(0.004, True)
    crev = m.edges(0.012, False)
    dark = tuple(c * 0.45 for c in base_col)
    col = m.mix(m.mask(n1, 0.35, 0.75), base_col, dark)
    col = m.mix(m.mask(edge, 0.1, 0.5), col, tuple(min(1.0, c * 1.5) for c in base_col))
    sooty = m.mask(m.math("ADD", m.math("SUBTRACT", 1.0, crev), m.math("MULTIPLY", n1, soot)), 0.45, 0.8)
    col = m.mix(sooty, col, (0.02, 0.016, 0.012))
    m.feed("Base Color", col)
    m.feed("Metallic", m.mixf(sooty, 1.0, 0.3))
    m.feed("Roughness", m.mixf(sooty, m.math("ADD", 0.3, m.math("MULTIPLY", n2, 0.2)), 0.8))
    m.feed("Normal", m.bump(m.math("MULTIPLY", n2, sooty), 0.3, 0.0008))
    return m.mat


def mesh_from(name: str, verts, faces, material, smooth: bool = False):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([tuple(v) for v in verts], [], [tuple(f) for f in faces])
    mesh.update()
    for poly in mesh.polygons:
        poly.use_smooth = smooth
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    assign(obj, material)
    return obj


def prism(name: str, outline, depth: float, material, z: float = 0.0, bevel: float = 0.0):
    """An outline (counter-clockwise, in XY) extruded from z to z + depth."""
    n = len(outline)
    verts = [(x, y, z) for x, y in outline] + [(x, y, z + depth) for x, y in outline]
    faces = [list(range(n - 1, -1, -1)), list(range(n, 2 * n))]
    faces += [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)]
    obj = mesh_from(name, verts, faces, material)
    if bevel > 0:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        mod.limit_method = "ANGLE"
    return obj


def build_dagbore_industries(paths):
    source = open(os.path.join(HERE, "..", "..", "..", "scripts", "dagbore", "dagbore_emblem.gd")).read()
    facets, _ = _dagbore_tables()
    teeth = int(_gd_const(source, "TEETH"))
    radius, tip, inner = (_gd_const(source, k) for k in ("COG_RADIUS", "COG_TIP", "COG_INNER"))
    s = 0.1  # Emblem units to metres: the badge is 0.3 m across.
    head_mat = bronze("Bronze", (0.74, 0.5, 0.26), 0.5)
    horn_mat = bronze("HornBronze", (0.88, 0.7, 0.44), 0.3)
    dark_mat = bronze("DarkBronze", (0.36, 0.24, 0.14), 0.9)
    ember = Mat("Ember").set(Base_Color=(1.0, 0.4, 0.08, 1), Emission_Color=(1.0, 0.42, 0.08, 1), Emission_Strength=4.0).mat
    nostril = Mat("Nostril").set(Base_Color=(0.03, 0.02, 0.015, 1), Roughness=0.8).mat
    parts = []
    # The cogged wheel: a dark disc, a raised bright rim, spokes and bolts.
    step = math.tau / teeth
    outline = []
    for i in range(teeth):
        for off, r in ((-0.30, radius), (-0.19, tip), (0.19, tip), (0.30, radius)):
            a = (i + off) * step
            outline.append((math.cos(a) * r * s, math.sin(a) * r * s))
    parts.append(prism("Cog", outline, 0.16 * s, dark_mat, -0.16 * s, 0.003))
    rim = base.lathe("Rim", [(inner * s, 0.0), (inner * s, 0.04 * s), ((radius - 0.03) * s, 0.05 * s), ((radius - 0.03) * s, 0.0)], 128)
    assign(rim, head_mat)
    parts.append(rim)
    for i in range(8):
        spoke = base.box("Spoke", (0.09 * s, inner * s, 0.03 * s), 0.002, 2)
        spoke.rotation_euler = (0, 0, math.tau * i / 8)
        spoke.location = (-math.sin(math.tau * i / 8) * inner * s / 2, math.cos(math.tau * i / 8) * inner * s / 2, 0.015 * s)
        assign(spoke, head_mat)
        parts.append(spoke)
    for i in range(teeth):
        a = math.tau * i / teeth
        rr = (inner + radius - 0.03) / 2 * s
        bolt = base.lathe("Bolt", [(0.0, 0.0), (0.04 * s, 0.0), (0.04 * s, 0.06 * s), (0.025 * s, 0.085 * s), (0.0, 0.09 * s)], 6)
        bolt.location = (math.cos(a) * rr, math.sin(a) * rr, 0.02 * s)
        assign(bolt, horn_mat)
        parts.append(bolt)
    # The bull's head, standing proud of the wheel.
    by_kind = {"head": head_mat, "ear": head_mat, "horn": horn_mat, "eye": ember, "nostril": nostril}
    for kind, mat in by_kind.items():
        verts, faces = [], []
        for tri, k in facets:
            if k != kind:
                continue
            faces.append([len(verts), len(verts) + 1, len(verts) + 2])
            verts += [(p[0] * s, p[1] * s, p[2] * s + 0.06 * s) for p in tri]
        if faces:
            obj = mesh_from("Bull_" + kind, verts, faces, mat)
            if kind in ("head", "horn"):
                obj.modifiers.new("Weld", "WELD")
            parts.append(obj)
    # The ring through its nose.
    hang = (0.0, -0.70 * s, 0.76 * s)
    pts = [(hang[0] + math.cos(math.pi + math.pi * i / 16) * 0.12 * s, hang[1] + math.sin(math.pi + math.pi * i / 16) * 0.17 * s, hang[2]) for i in range(17)]
    parts.append(base.tube("NoseRing", pts, 0.022 * s, horn_mat))
    # Ember glow off the eyes.
    glow = bpy.data.lights.new("EyeGlow", "POINT")
    glow.energy = 0.6
    glow.color = (1.0, 0.45, 0.12)
    gobj = bpy.data.objects.new("EyeGlow", glow)
    bpy.context.scene.collection.objects.link(gobj)
    gobj.location = (0.0, 0.0, 0.08)
    gobj.parent = None
    pivot("BadgePivot", parts + [gobj], (82, 0, 0))
    return parts, dict(azimuth=-16, elevation=12)


# --- Morami Corporation ------------------------------------------------------

def build_morami_corporation(paths):
    R = 0.13
    porcelain = Mat("Porcelain")
    porcelain.feed("Base Color", porcelain.mix(porcelain.mask(porcelain.noise(40, 4), 0.4, 0.9), (0.96, 0.97, 0.95), (0.9, 0.92, 0.9)))
    porcelain.set(Roughness=0.12, Coat_Weight=1.0, Coat_Roughness=0.03)
    gold = Mat("Gold")
    gold.feed("Base Color", gold.mix(gold.mask(gold.noise(300, 6), 0.4, 0.8), (0.95, 0.72, 0.36), (0.8, 0.56, 0.26)))
    gold.set(Metallic=1.0, Roughness=0.32)
    jade = Mat("Jade").set(Base_Color=(0.1, 0.7, 0.5, 1), Roughness=0.08, Coat_Weight=1.0, Emission_Color=(0.18, 1.0, 0.7, 1), Emission_Strength=1.6)
    lacquer = Mat("Lacquer").set(Base_Color=(0.008, 0.01, 0.012, 1), Roughness=0.1, Coat_Weight=1.0, Coat_Roughness=0.02)
    parts = []
    # A black lacquer plaque with a hairline of gold, the porcelain medallion on it.
    plaque = base.box("Plaque", (2.5 * R, 2.5 * R, 0.022), 0.006, 4, (0, 0, -0.011))
    assign(plaque, lacquer.mat)
    parts.append(plaque)
    line = base.lathe("Hairline", [(1.13 * R, 0.0), (1.13 * R, 0.0015), (1.145 * R, 0.0015), (1.145 * R, 0.0)], 128)
    assign(line, gold.mat)
    parts.append(line)
    disc = base.lathe("Medallion", [(0.0, 0.0), (R * 1.02, 0.0), (R * 1.04, 0.006), (R, 0.014), (R * 0.9, 0.016), (0.0, 0.016)], 128)
    assign(disc, porcelain.mat)
    parts.append(disc)
    # The crest: a gold ring, five notched petals and a jade drop at the heart.
    cr = R * 0.78
    ring = base.lathe("Ring", [(cr * 0.94, 0.016), (cr * 1.06, 0.016), (cr * 1.06, 0.024), (cr * 0.94, 0.024)], 128)
    assign(ring, gold.mat)
    parts.append(ring)
    petal = [(0.0, 0.2), (0.17, 0.34), (0.29, 0.54), (0.28, 0.72), (0.15, 0.84), (0.0, 0.76), (-0.15, 0.84), (-0.28, 0.72), (-0.29, 0.54), (-0.17, 0.34)]
    for i in range(5):
        a = math.tau * i / 5
        pts = [(x * cr * math.cos(a) - y * cr * math.sin(a), x * cr * math.sin(a) + y * cr * math.cos(a)) for x, y in reversed(petal)]
        if sum((pts[(j + 1) % len(pts)][0] - p[0]) * (pts[(j + 1) % len(pts)][1] + p[1]) for j, p in enumerate(pts)) > 0:
            pts.reverse()
        parts.append(prism("Petal%d" % i, pts, 0.006, gold.mat, 0.016, 0.0025))
    drop = base.lathe("Drop", [(0.0, 0.016), (cr * 0.12, 0.016), (cr * 0.13, 0.02), (cr * 0.1, 0.027), (0.0, 0.03)], 48)
    assign(drop, jade.mat)
    parts.append(drop)
    # A jade ampoule lying across the bottom corner, a chrome cap each end.
    amp = []
    glass = base.lathe("Ampoule", [(0.0, 0.0), (0.009, 0.001), (0.0095, 0.008), (0.0095, 0.07), (0.006, 0.08), (0.003, 0.088), (0.0, 0.09)], 48)
    assign(glass, jade.mat)
    cap = base.lathe("AmpCap", [(0.0, -0.004), (0.0105, -0.004), (0.0105, 0.014), (0.0, 0.014)], 48)
    assign(cap, gold.mat)
    amp += [glass, cap]
    holder = bpy.data.objects.new("AmpPivot", None)
    bpy.context.scene.collection.objects.link(holder)
    for o in amp:
        o.parent = holder
    holder.scale = (1.5, 1.5, 1.5)
    holder.location = (0.06, -0.135, 0.016)
    holder.rotation_euler = (0, math.radians(90), math.radians(24))
    parts += amp
    glow = bpy.data.lights.new("JadeGlow", "POINT")
    glow.energy = 0.8
    glow.color = (0.3, 1.0, 0.75)
    gobj = bpy.data.objects.new("JadeGlow", glow)
    bpy.context.scene.collection.objects.link(gobj)
    gobj.location = (0.0, 0.0, 0.06)
    pivot("MoramiPivot", parts[:-len(amp)] + [holder, gobj], (80, 0, 0))
    return parts, dict(azimuth=-12, elevation=10)


# --- Jakob's Boyz -------------------------------------------------------------

def build_jakobs_boyz(paths):
    sys.path.insert(0, os.path.join(HERE, "..", "..", "weapons"))
    sys.path.insert(0, os.path.join(HERE, "..", "..", "world"))
    sys.path.insert(0, os.path.join(HERE, "..", "item_icons"))
    sys.modules.setdefault("render", base)
    import boyz
    import boyz_mark
    rng = random.Random(11)
    # A plate cut off something with a torch, and not well, painted black.
    outline = []
    corners = [(-0.185, -0.18), (0.19, -0.172), (0.18, 0.185), (-0.182, 0.19)]
    for i in range(4):
        (ax, ay), (bx, by) = corners[i], corners[(i + 1) % 4]
        for k in range(16):
            t = k / 16
            outline.append((ax + (bx - ax) * t + rng.uniform(-0.0022, 0.0022), ay + (by - ay) * t + rng.uniform(-0.0022, 0.0022)))
    parts = [prism("Plate", outline, 0.008, base.painted_metal("PlateBlack", (0.022, 0.022, 0.024), 0.45, 0.42, 14.0), -0.008, 0.001)]
    # Their mark, every piece of it cut out of steel and bolted on: each shape
    # with the shapes over it taken out.
    green = base.painted_metal("BoyzGreen", (0.05, 0.42, 0.32), 0.4, 0.38, 26.0)
    bone = base.painted_metal("BoyzBone", (0.5, 0.47, 0.38), 0.3, 0.38, 30.0)
    dark = Mat("Behind").set(Base_Color=(0.006, 0.006, 0.007, 1), Roughness=0.9).mat
    for n, (points, solid) in enumerate(boyz_mark.shapes()):
        pts = [(x * 0.158, -y * 0.158 + 0.008) for x, y in points]
        if sum(ax * by - bx * ay for (ax, ay), (bx, by) in zip(pts, pts[1:] + pts[:1])) < 0:
            pts.reverse()
        blade = n < 9 and solid
        parts.append(prism("Mark%d" % n, pts, 0.005 + n * 0.0006, (green if blade else bone) if solid else dark, 0.0, 0.0012 if solid else 0.0))
    steel = base.rust_metal("Bolt", (0.3, 0.27, 0.22), 0.4, 60.0, 0.4)
    for x, y in ((-0.162, 0.166), (0.16, 0.162), (-0.164, -0.158), (0.168, -0.15)):
        bolt = base.lathe("Bolt", [(0.0, 0.0), (0.0095, 0.0), (0.0095, 0.006), (0.007, 0.0085), (0.0, 0.0085)], 6)
        bolt.location = (x, y, 0.0)
        assign(bolt, steel)
        parts.append(bolt)
    # And Jakob's gun, across the bottom.
    gun = boyz.build("final_notice", paths)
    hold = bpy.data.objects.new("GunPivot", None)
    bpy.context.scene.collection.objects.link(hold)
    for o in gun:
        if o.parent is None:
            o.parent = hold
    hold.matrix_world = base.Matrix.Translation((-0.05, -0.205, 0.05)) @ base.Matrix.Rotation(math.radians(9), 4, "Z") @ base.Matrix(((0, -1, 0, 0), (0, 0, 1, 0), (-1, 0, 0, 0), (0, 0, 0, 1))) @ base.Matrix.Scale(0.44, 4)
    pivot("BoyzPivot", parts + [hold], (78, 0, 0))
    return parts + gun, dict(azimuth=-12, elevation=8)


# --- Drax Industries ----------------------------------------------------------

def build_drax_industries(paths):
    """The badge (tools/drax/make_badge.py) as they'd screw it to a door: a
    white cell on black rubber, two dark drops in it, and the third, in glass,
    let out through the bottom."""
    R = 0.155
    source = open(os.path.join(HERE, "..", "..", "drax", "make_badge.py")).read()
    shapes = {"math": math}
    for part in ("hexagon", "drop"):  # The same outlines, without the drawing libraries.
        at = source.index("def %s(" % part)
        exec(source[at:source.index("\n\n\n", at)], shapes)
    bone = Mat("Bone")
    bone.feed("Base Color", bone.mix(bone.mask(bone.noise(60, 5), 0.45, 0.9), (0.8, 0.84, 0.79), (0.68, 0.73, 0.67)))
    bone.set(Roughness=0.22, Coat_Weight=0.7, Coat_Roughness=0.08)
    rubber = Mat("Rubber").set(Base_Color=(0.01, 0.012, 0.011, 1), Roughness=0.55)
    ink = Mat("Ink").set(Base_Color=(0.006, 0.008, 0.007, 1), Roughness=0.42, Coat_Weight=0.25, Coat_Roughness=0.3)
    steel = Mat("Steel").set(Base_Color=(0.5, 0.52, 0.5, 1), Metallic=1.0, Roughness=0.3)
    gas = Mat("Chlorine").set(Base_Color=(0.3, 0.72, 0.0, 1), Roughness=0.08, Coat_Weight=1.0, Emission_Color=(0.36, 0.9, 0.0, 1), Emission_Strength=0.35)

    def at(points, size=1.0):
        out = [(x * R * size, -y * R * size + 0.03) for x, y in points]
        area = sum(out[i][0] * out[(i + 1) % len(out)][1] - out[(i + 1) % len(out)][0] * out[i][1] for i in range(len(out)))
        return out if area > 0 else out[::-1]

    parts = [prism("Back", at(shapes["hexagon"](1.16)), 0.014, rubber.mat, -0.014, 0.004),
             prism("Well", at(shapes["hexagon"](0.8)), 0.003, bone.mat, 0.0, 0.0)]
    # The wall of the cell, open at the bottom corner.
    corner = shapes["hexagon"](1.0)
    for k in range(6):
        (ax, ay), (bx, by) = corner[k], corner[(k + 1) % 6]
        if k in (0, 1):
            near, far = ((ax, ay), (bx, by)) if k == 0 else ((bx, by), (ax, ay))
            bx, by = near[0] + (far[0] - near[0]) * 0.56, near[1] + (far[1] - near[1]) * 0.56
            ax, ay = near
        parts.append(prism("Wall%d" % k, at([(ax, ay), (bx, by), (bx * 0.77, by * 0.77), (ax * 0.77, ay * 0.77)]), 0.022, ink.mat, 0.0, 0.0025))
    for a in (math.radians(210), math.radians(330)):
        way = (math.cos(a), math.sin(a))
        parts.append(prism("Light", at(shapes["drop"]((way[0] * 0.1, way[1] * 0.1), (way[0] * 0.66, way[1] * 0.66), 0.46)), 0.008, ink.mat, 0.002, 0.002))
    parts.append(prism("Leak", at(shapes["drop"]((0.0, -0.03), (0.0, 1.17), 0.56)), 0.026, gas.mat, 0.002, 0.007))
    # Six screws nobody's been given the key for.
    for x, y in at(shapes["hexagon"](1.07)):
        screw = base.lathe("Screw", [(0.0, 0.0), (0.0065, 0.0), (0.0065, 0.003), (0.0045, 0.0045), (0.0, 0.0045)], 6)
        screw.location = (x, y, 0.0)
        assign(screw, steel.mat)
        parts.append(screw)
    glow = bpy.data.lights.new("GasGlow", "POINT")
    glow.energy = 0.5
    glow.color = (0.7, 1.0, 0.1)
    lamp = bpy.data.objects.new("GasGlow", glow)
    bpy.context.scene.collection.objects.link(lamp)
    lamp.location = (0.0, -0.1, 0.08)
    pivot("DraxPivot", parts + [lamp], (80, 0, 0))
    return parts, dict(azimuth=-12, elevation=8)


BUILDERS = {
    "drax": build_drax_industries,
    "jakobs_boyz": build_jakobs_boyz,
    "heights_dwellers": build_heights_dwellers,
    "kronos_kings": build_kronos_kings,
    "local_thugs": build_local_thugs,
    "dagbore_industries": build_dagbore_industries,
    "morami_corporation": build_morami_corporation,
}


def render(faction_id: str, paths) -> str:
    base.reset()
    scene = bpy.context.scene
    scene.render.resolution_x = SIZE
    scene.render.resolution_y = SIZE
    scene.cycles.samples = int(os.environ.get("SAMPLES", "128"))
    objects, view = BUILDERS[faction_id](paths)
    bpy.context.view_layer.update()
    base.frame_camera([o for o in objects if not o.hide_render], view["azimuth"], view["elevation"], 1.12)
    cam = scene.camera
    base.rig_lights(cam.data.ortho_scale * 1.6)
    scene.view_settings.exposure = view.get("exposure", 0.0)
    os.makedirs(RAW, exist_ok=True)
    out = os.path.join(RAW, faction_id + ".png")
    scene.render.filepath = out
    bpy.ops.render.render(write_still=True)
    return out


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    ids = args or list(BUILDERS)
    tex = decals.make_all(TEX)
    for faction in ids:
        print("rendered", render(faction, tex))
