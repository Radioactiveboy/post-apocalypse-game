"""The melee weapons, built in code: the same geometry and materials make the
in-game models (export_models.py bakes the materials to textures) and the
backpack icons (tools/ui/item_icons/render.py).

Every weapon is built in its own grip frame, so the hand can hold it the same
way whatever it is:

- the origin is the middle of the right hand's grip,
- +Z runs along the shaft towards the business end,
- -Y is the striking side (the cleaver's edge, the wrench's jaw, the nails),
- X is the flat side (blades are thin in X).

glTF turns Blender's +Z into +Y and -Y into +Z, so in Godot the shaft is +Y
and the striking side +Z (see scripts/combat/weapons.gd).
"""

from __future__ import annotations

import math
import random

import bpy
import bmesh
from mathutils import Matrix, Vector, noise

import render
from render import Mat, assign, box, lathe, painted_metal, rust_metal, tube

## Where the left hand holds a two-handed weapon: distance along the shaft
## (+Z) from the right hand's grip. Copied into scripts/combat/weapons.gd.
SECOND_GRIP = {"nail_bat": -0.1, "scaffold_pole": -0.38}

## Exposure for the icon renders (stops).
ICON_EXPOSURE = -1.1

ORDER = ["shiv", "lead_pipe", "meat_cleaver", "pipe_wrench", "nail_bat", "scaffold_pole"]


# --- Materials ---------------------------------------------------------------

def wood(name: str, light, dark, grime: float = 0.5, blood: float = 0.0, seed: float = 0.0):
    """Weathered plank: long grain along Z, darker in the cracks, grimy where
    hands have been, and old blood splashed up the business end."""
    m = Mat(name)
    co = render.mapped(m, 1.0)
    stretch = m.node("ShaderNodeMapping")
    stretch.inputs["Scale"].default_value = (14.0, 14.0, 1.2)
    stretch.inputs["Location"].default_value = (seed, seed * 0.5, 0.0)
    m.link(co, stretch.inputs["Vector"])
    grain_n = m.node("ShaderNodeTexWave", wave_type="RINGS", rings_direction="Z", wave_profile="SIN")
    grain_n.inputs["Scale"].default_value = 3.0
    grain_n.inputs["Distortion"].default_value = 6.0
    grain_n.inputs["Detail"].default_value = 3.0
    m.link(stretch.outputs["Vector"], grain_n.inputs["Vector"])
    grain = grain_n.outputs["Fac"]
    col = m.mix(m.mask(grain, 0.2, 0.9), dark, light)
    patch = m.noise(18.0 + seed, 6, 0.6)
    col = m.mix(m.mask(patch, 1.0 - grime * 0.7, 1.3 - grime * 0.7), col, (0.25, 0.2, 0.15), "MULTIPLY")
    crev = m.edges(0.006, False)
    col = m.mix(m.math("SUBTRACT", 1.0, crev), col, (0.03, 0.02, 0.012), "MULTIPLY")
    if blood > 0.0:
        b = m.noise(40.0 + seed, 8, 0.7, distortion=0.9)
        spot = m.mask(b, 0.66 - blood * 0.12, 0.69 - blood * 0.12)
        col = m.mix(m.math("MULTIPLY", spot, 0.92), col, (0.05, 0.004, 0.003))
    m.feed("Base Color", col)
    m.feed("Roughness", m.mixf(m.mask(grain, 0.2, 0.8), 0.7, 0.9))
    m.feed("Normal", m.bump(grain, 0.25, 0.0008))
    return m.mat


def tape(name: str, base, wear: float = 0.4, seed: float = 0.0):
    """Cloth or electrical tape wound round a grip: dull, frayed paler at the
    edges, dark with sweat and dirt where the hand goes."""
    m = Mat(name)
    n = m.noise(60.0 + seed, 6, 0.6)
    dirt = m.noise(9.0 + seed, 4, 0.5)
    edge = m.edges(0.002, True)
    col = m.mix(m.mask(n, 0.3, 0.8), base, tuple(c * 0.65 for c in base))
    col = m.mix(m.mask(m.math("ADD", edge, m.math("MULTIPLY", n, 0.3)), 1.0 - wear, 1.3 - wear), col, tuple(min(1.0, c * 1.8 + 0.06) for c in base))
    col = m.mix(m.mask(dirt, 0.45, 0.8), col, (0.35, 0.3, 0.24), "MULTIPLY")
    m.feed("Base Color", col)
    m.set(Roughness=0.82)
    m.feed("Normal", m.bump(n, 0.3, 0.0006))
    return m.mat


def bloody_steel(name: str, base, rust_amount: float, scale: float, blood: float, rough: float = 0.3):
    """rust_metal with dried blood smeared over it (the shiv, the cleaver)."""
    mat = rust_metal(name, base, rust_amount, scale, rough)
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    src = bsdf.inputs["Base Color"].links[0].from_socket
    noise_n = nt.nodes.new("ShaderNodeTexNoise")
    noise_n.inputs["Scale"].default_value = 9.0
    noise_n.inputs["Detail"].default_value = 8.0
    noise_n.inputs["Distortion"].default_value = 1.2
    rng = nt.nodes.new("ShaderNodeMapRange")
    rng.inputs["From Min"].default_value = 0.66 - blood * 0.14
    rng.inputs["From Max"].default_value = 0.69 - blood * 0.14
    rng.clamp = True
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    ins = {s.identifier: s for s in mix.inputs}
    ins["B_Color"].default_value = (0.06, 0.004, 0.003, 1.0)
    nt.links.new(noise_n.outputs["Fac"], rng.inputs["Value"])
    nt.links.new(rng.outputs["Result"], ins["Factor_Float"])
    nt.links.new(src, ins["A_Color"])
    nt.links.new({s.identifier: s for s in mix.outputs}["Result_Color"], bsdf.inputs["Base Color"])
    return mat


# --- Geometry helpers --------------------------------------------------------

def slab(name: str, outline, thickness: float, edge_thin=None, bevel: float = 0.0006):
    """A flat piece cut to an outline in the YZ plane, `thickness` thick in X.
    edge_thin(y, z) -> 0..1 squeezes vertices towards the middle plane, to
    grind an edge."""
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    verts = [bm.verts.new((-thickness / 2, y, z)) for y, z in outline]
    face = bm.faces.new(verts)
    ext = bmesh.ops.extrude_face_region(bm, geom=[face])
    top = [e for e in ext["geom"] if isinstance(e, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, vec=(thickness, 0, 0), verts=top)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    if bevel > 0:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        mod.limit_method = "ANGLE"
    tri = obj.modifiers.new("Tri", "TRIANGULATE")
    tri.min_vertices = 5
    if edge_thin is not None:
        for v in mesh.vertices:
            v.co.x *= 1.0 - edge_thin(v.co.y, v.co.z)
    return obj


def ring(radius: float, z0: float, z1: float, segments: int = 20, wobble: float = 0.0, seed: float = 0.0):
    """A closed cylinder's profile for lathe(), from z0 to z1, slightly lumpy."""
    steps = max(2, int((z1 - z0) / 0.01))
    prof = [(0.0, z0)]
    for i in range(steps + 1):
        z = z0 + (z1 - z0) * i / steps
        prof.append((radius * (1.0 + wobble * noise.noise(Vector((z * 40.0, seed, 0.0)))), z))
    prof.append((0.0, z1))
    return prof


def wrap(name: str, radius: float, z0: float, z1: float, material, turns: float, seed: float = 0.0):
    """Tape or rag wound round a grip: a lumpy sleeve with a ridge spiralling
    up it where each turn overlaps the last."""
    def ridges(theta, z):
        phase = theta / math.tau + (z - z0) / (z1 - z0) * turns
        return 1.0 + 0.09 * max(0.0, math.sin(phase * math.tau)) ** 6 + 0.04 * noise.noise(Vector((theta, z * 60.0, seed)))
    obj = lathe(name, ring(radius, z0, z1, wobble=0.04, seed=seed), 20, radial=ridges)
    assign(obj, material)
    return obj


def place(obj, location=(0, 0, 0), rotation=(0, 0, 0)):
    obj.location = location
    obj.rotation_euler = rotation
    return obj


# --- Weapons -----------------------------------------------------------------

def build_shiv(paths):
    """A shard of sheet steel ground to a point, its tang bound into a grip of
    rag and wire."""
    rng = random.Random(3)
    blade_mat = bloody_steel("ShivSteel", (0.3, 0.29, 0.28), 0.4, 60.0, 0.55, 0.25)
    outline = [(0.011, 0.045), (0.012, 0.1), (0.009, 0.16), (0.004, 0.215), (-0.002, 0.245),
               (-0.008, 0.21), (-0.014, 0.17), (-0.019, 0.13), (-0.018, 0.11), (-0.022, 0.08), (-0.02, 0.045)]
    # Ragged: nudge the points of the long edge in and out a little.
    outline = [(y + (rng.uniform(-0.0015, 0.0015) if y < -0.01 else 0.0), z) for y, z in outline]
    blade = slab("ShivBlade", outline, 0.004, edge_thin=lambda y, z: max(0.0, min(1.0, (-y - 0.006) / 0.012)) * 0.8 + (0.15 if z > 0.2 else 0.0))
    assign(blade, blade_mat)
    tang = slab("ShivTang", [(0.008, -0.06), (0.008, 0.05), (-0.012, 0.05), (-0.012, -0.06)], 0.003)
    assign(tang, blade_mat)
    rag = render.cloth("ShivRag", paths["twill"], 90.0, (0.16, 0.12, 0.08), (0.04, 0.03, 0.02), grime=0.8, blood=0.6, bump=0.6, seed=2.0)
    grip = wrap("ShivGrip", 0.016, -0.065, 0.05, rag, 7.0, 1.0)
    grip.scale = (0.8, 1.15, 1.0)
    place(grip, (0, -0.002, 0))
    wire_mat = rust_metal("ShivWire", (0.55, 0.45, 0.35), 0.5, 300.0, 0.35)
    parts = [blade, tang, grip]
    for z in (-0.045, 0.035):
        coil = [(0.0145 * math.cos(t / 10 * math.tau * 2), 0.0175 * math.sin(t / 10 * math.tau * 2) - 0.002, z + t * 0.0012) for t in range(11)]
        parts.append(tube("ShivWire", coil, 0.0012, wire_mat))
    return parts


def build_lead_pipe(paths):
    """A length of old water pipe with a threaded collar and an elbow still
    screwed on the end, its grip wound in black tape."""
    steel = rust_metal("PipeIron", (0.22, 0.22, 0.24), 0.55, 25.0, 0.4)
    pipe = lathe("Pipe", [(0.0, -0.12), (0.0165, -0.12), (0.0165, 0.47), (0.0, 0.47)], 20,
                 deform=lambda co, th, t: co + Vector((0.0, -0.004 * math.sin(t * math.pi), 0.0)))
    assign(pipe, steel)
    collar = lathe("Collar", [(0.0, 0.44), (0.0235, 0.44), (0.0245, 0.446), (0.0245, 0.494), (0.0235, 0.5), (0.0, 0.5)], 8)
    for p in collar.data.polygons:
        p.use_smooth = False
    assign(collar, steel)
    # The elbow: a fat bend turning to the striking side.
    elbow = tube("Elbow", [(0.0, 0.0, 0.49), (0.0, 0.0, 0.53), (0.0, -0.02, 0.555), (0.0, -0.06, 0.56)], 0.022, steel)
    end = lathe("ElbowEnd", [(0.0, 0.0), (0.024, 0.0), (0.024, 0.014), (0.0, 0.014)], 8)
    place(end, (0.0, -0.058, 0.56), (math.radians(90), 0, 0))
    assign(end, steel)
    black = tape("PipeTape", (0.03, 0.03, 0.032), 0.5, 1.0)
    grip = wrap("PipeGrip", 0.0185, -0.11, 0.08, black, 9.0, 3.0)
    return [pipe, collar, elbow, end, grip]


def build_meat_cleaver(paths):
    """A noodle-bar cleaver: a heavy square blade with a hanging hole, edge
    honed bright, on a riveted wooden handle black with grease."""
    steel = bloody_steel("CleaverSteel", (0.3, 0.29, 0.28), 0.3, 40.0, 0.4, 0.22)
    outline = [(0.012, 0.05), (0.014, 0.27), (-0.09, 0.275), (-0.095, 0.27), (-0.096, 0.07), (-0.05, 0.05)]
    blade = slab("CleaverBlade", outline, 0.0055, edge_thin=lambda y, z: max(0.0, min(1.0, (-y - 0.075) / 0.02)) * 0.85)
    hole = lathe("Hole", [(0.0, -0.01), (0.009, -0.01), (0.009, 0.01), (0.0, 0.01)], 16)
    place(hole, (0.0, -0.004, 0.25), (0, math.radians(90), 0))
    cut = blade.modifiers.new("Hole", "BOOLEAN")
    cut.object = hole
    cut.operation = "DIFFERENCE"
    blade = render.bake(blade)
    bpy.data.objects.remove(hole)
    assign(blade, steel)
    handle_wood = wood("CleaverHandle", (0.16, 0.09, 0.05), (0.04, 0.022, 0.012), grime=0.9, seed=4.0)
    handle = box("CleaverHandle", (0.022, 0.03, 0.125), 0.006, 3, (0.0, 0.0, -0.0075))
    assign(handle, handle_wood)
    bolster = box("Bolster", (0.012, 0.03, 0.012), 0.002, 2, (0.0, 0.0, 0.058))
    assign(bolster, steel)
    brass = render.brass("CleaverRivet", 0.5, 200.0)
    parts = [blade, handle, bolster]
    for z in (-0.045, -0.005, 0.035):
        rivet = lathe("Rivet", [(0.0, -0.0125), (0.0035, -0.0125), (0.0035, 0.0125), (0.0, 0.0125)], 12)
        place(rivet, (0.0, 0.0, z), (0, math.radians(90), 0))
        assign(rivet, brass)
        parts.append(rivet)
    return parts


def build_pipe_wrench(paths):
    """A plumber's pipe wrench as long as your forearm, red paint mostly
    gone: a heavy I-beam handle, the knurled nut, and a hook jaw with teeth."""
    paint = painted_metal("WrenchPaint", (0.22, 0.025, 0.015), 0.6, 0.45, 18.0)
    steel = rust_metal("WrenchSteel", (0.28, 0.27, 0.26), 0.5, 40.0, 0.35)
    handle = box("WrenchHandle", (0.02, 0.03, 0.34), 0.004, 2, (0.0, 0.006, 0.05))
    # Flare the handle out towards the head.
    for v in handle.data.vertices:
        t = (v.co.z + 0.17) / 0.34
        v.co.y *= 0.85 + 0.35 * t
    assign(handle, paint)
    housing = box("Housing", (0.032, 0.05, 0.07), 0.004, 2, (0.0, -0.002, 0.245))
    assign(housing, paint)
    heel = slab("HeelJaw", [(-0.02, 0.255), (-0.055, 0.26), (-0.058, 0.272), (-0.02, 0.28)], 0.026, bevel=0.001)
    assign(heel, steel)
    shank = lathe("Shank", [(0.0, 0.22), (0.009, 0.22), (0.009, 0.36), (0.0, 0.36)], 16)
    place(shank, (0.0, 0.012, 0.0))
    assign(shank, steel)
    nut = lathe("Nut", [(0.0, 0.0), (0.019, 0.0), (0.019, 0.022), (0.0, 0.022)], 40, radial=lambda th, z: 1.0 + 0.07 * max(0.0, math.cos(th * 18)))
    place(nut, (0.0, 0.012, 0.283))
    assign(nut, steel)
    hook = slab("HookJaw", [(0.022, 0.335), (0.022, 0.37), (-0.066, 0.37), (-0.068, 0.352), (-0.02, 0.348), (-0.012, 0.335)], 0.024, bevel=0.0015)
    assign(hook, steel)
    parts = [handle, housing, heel, shank, nut, hook]
    # Teeth on both jaws, facing each other across the mouth.
    for k in range(6):
        y = -0.024 - k * 0.0062
        for z, flip in ((0.281, 1), (0.347, -1)):
            tooth = slab("Tooth", [(y, z), (y - 0.005, z), (y - 0.0025, z + 0.005 * flip)], 0.024, bevel=0.0)
            assign(tooth, steel)
            parts.append(tooth)
    return parts


def build_nail_bat(paths):
    """A length of packing-crate timber, whittled to a handle at one end and
    shot through with nails at the other. Two hands."""
    rng = random.Random(11)
    timber = wood("BatWood", (0.17, 0.11, 0.06), (0.05, 0.03, 0.015), grime=0.6, blood=0.8, seed=1.0)
    plank = box("Plank", (0.028, 0.072, 0.62), 0.004, 2, (0.0, 0.0, 0.39))
    plank.modifiers.clear()
    me = plank.data
    # Subdivide along the length so the taper bends smoothly.
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.subdivide_edges(bm, edges=[e for e in bm.edges if abs(e.verts[0].co.z - e.verts[1].co.z) > 0.1], cuts=8)
    for v in bm.verts:
        t = (v.co.z + 0.31) / 0.62
        v.co.y *= 0.5 + 0.5 * min(1.0, t * 1.6)
        v.co.x *= 0.9 + 0.1 * t
    bm.to_mesh(me)
    bm.free()
    bev = plank.modifiers.new("Bevel", "BEVEL")
    bev.width = 0.004
    bev.segments = 2
    bev.limit_method = "ANGLE"
    assign(plank, timber)
    handle = lathe("BatHandle", ring(0.016, -0.2, 0.12, wobble=0.03, seed=2.0), 16)
    handle.scale = (1.0, 1.15, 1.0)
    assign(handle, timber)
    knob = lathe("BatKnob", [(0.0, -0.225), (0.019, -0.222), (0.021, -0.205), (0.017, -0.195), (0.0, -0.195)], 16)
    assign(knob, timber)
    cloth = tape("BatTape", (0.1, 0.08, 0.06), 0.6, 5.0)
    grip = wrap("BatGrip", 0.0185, -0.19, 0.06, cloth, 10.0, 6.0)
    nail_mat = rust_metal("Nail", (0.3, 0.29, 0.27), 0.7, 300.0, 0.4)
    parts = [plank, handle, knob, grip]
    # Nails driven through the head from the back, so the points come out on
    # the striking side; a few skewed or bent over where they hit something.
    for i in range(11):
        z = 0.47 + 0.2 * (i / 10) + rng.uniform(-0.01, 0.01)
        x = rng.uniform(-0.009, 0.009)
        bend = rng.uniform(-0.25, 0.25)
        out = 0.045 + rng.uniform(0.0, 0.02)
        side = rng.choice((-1, 1)) if i % 4 == 3 else 0
        d = Vector((0.6 * side, -1.0, bend)).normalized()
        start = Vector((x, -0.03, z)) if side == 0 else Vector((0.012 * side, -0.02, z))
        pts = [start, start + d * out * 0.6, start + d * out + Vector((0.0, 0.0, bend * 0.02))]
        parts.append(tube("Nail", [tuple(p) for p in pts], 0.0016, nail_mat))
        if side == 0:
            head = lathe("NailHead", [(0.0, 0.0), (0.0042, 0.0), (0.0042, 0.0012), (0.0, 0.0016)], 10)
            place(head, (x, 0.0355, z), (math.radians(-90), 0, 0))
            assign(head, nail_mat)
            parts.append(head)
    return parts


def build_scaffold_pole(paths):
    """A snapped length of scaffold tube, a swivel coupler still bolted to the
    front end, taped where the hands go. The same as the Kings carry."""
    steel = rust_metal("ScaffoldSteel", (0.27, 0.27, 0.26), 0.6, 12.0, 0.35)
    pole = lathe("Pole", [(0.0, -0.55), (0.024, -0.55), (0.024, 1.14), (0.019, 1.16), (0.0, 1.16)], 18)
    assign(pole, steel)
    red = tape("PoleTape", (0.2, 0.03, 0.02), 0.5, 2.0)
    parts = [pole]
    for z0, z1, seed in ((-0.11, 0.11, 1.0), (0.36, 0.56, 4.0)):
        parts.append(wrap("PoleGrip", 0.0265, z0, z1, red, 8.0, seed))
    coupler = rust_metal("Coupler", (0.32, 0.3, 0.27), 0.65, 60.0, 0.4)
    clamp = lathe("Clamp", [(0.0, 0.96), (0.033, 0.96), (0.035, 0.97), (0.035, 1.03), (0.033, 1.04), (0.0, 1.04)], 18)
    assign(clamp, coupler)
    lug = box("Lug", (0.03, 0.04, 0.06), 0.004, 2, (0.0, -0.045, 1.0))
    assign(lug, coupler)
    bolt = lathe("Bolt", [(0.0, -0.03), (0.007, -0.03), (0.007, 0.03), (0.0, 0.03)], 10)
    place(bolt, (0.0, -0.062, 1.0), (0, math.radians(90), 0))
    assign(bolt, coupler)
    nut = lathe("BoltNut", [(0.0, 0.0), (0.012, 0.0), (0.012, 0.01), (0.0, 0.01)], 6)
    place(nut, (0.026, -0.062, 1.0), (0, math.radians(90), 0))
    assign(nut, coupler)
    return parts + [clamp, lug, bolt, nut]


BUILDERS = {
    "shiv": build_shiv,
    "lead_pipe": build_lead_pipe,
    "meat_cleaver": build_meat_cleaver,
    "pipe_wrench": build_pipe_wrench,
    "nail_bat": build_nail_bat,
    "scaffold_pole": build_scaffold_pole,
}


def build(weapon: str, paths):
    """Builds a weapon in its grip frame; returns its parts."""
    return BUILDERS[weapon](paths)


def icon_builder(weapon: str):
    """A render.py builder: the weapon laid out on a diagonal for its icon."""
    def builder(paths):
        parts = build(weapon, paths)
        pivot = bpy.data.objects.new(weapon + "Pivot", None)
        bpy.context.scene.collection.objects.link(pivot)
        for part in parts:
            if part.parent is None:
                part.parent = pivot
        # Lay it on its flat side, the shaft running bottom-left to top-right
        # and the striking side facing down-right.
        r = math.sqrt(0.5)
        pivot.matrix_world = Matrix(((0, -r, r, 0), (0, r, r, 0), (-1, 0, 0, 0), (0, 0, 0, 1)))
        # Laid flat, the broad faces catch the full key and top lights the
        # icons share; stop down so they sit with the rest of the backpack.
        bpy.context.scene.view_settings.exposure = ICON_EXPOSURE
        return parts, dict(azimuth=0, elevation=72)
    return builder
