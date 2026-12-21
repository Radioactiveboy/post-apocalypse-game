"""Models, lights and renders the backpack icons in assets/ui/items/.

    python3 -m venv /tmp/bpyvenv && /tmp/bpyvenv/bin/pip install bpy==5.3.1 pillow numpy
    /tmp/bpyvenv/bin/python tools/ui/item_icons/render.py [item_id ...]
    /tmp/bpyvenv/bin/python tools/ui/item_icons/finish.py [sheet.png]

Then open the project in Godot (or run --import) so the PNGs get .import
files, and keep mipmaps/generate=true in them: the slots draw the 256 px art
at 56 px.

Everything is built in code (no .blend), rendered with Cycles on a transparent
background at 512 px, then finish.py trims, grades and scales them to 256 px.
Each item is lit the same way: a warm sodium key from the front left, a cold
rim from behind so the silhouette reads on the dark slots, and a low fill.
"""

from __future__ import annotations

import math
import os
import random
import sys

import bpy  # Must come before bmesh.
import bmesh  # noqa: E402
from mathutils import Matrix, Vector, noise

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import textures  # noqa: E402

ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
RAW = "/tmp/item-icons-raw"
TEX = "/tmp/item-tex"
SIZE = 512


# --- Scene -------------------------------------------------------------------

def reset() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = int(os.environ.get("ICON_SAMPLES", "160"))
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 8
    scene.cycles.transmission_bounces = 8
    scene.cycles.transparent_max_bounces = 8
    scene.render.film_transparent = True
    scene.cycles.film_transparent_glass = True
    scene.render.resolution_x = SIZE
    scene.render.resolution_y = SIZE
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "AgX"
    for look in ("AgX - Punchy", "Punchy"):
        try:
            scene.view_settings.look = look
            break
        except TypeError:
            pass
    world = bpy.data.worlds.new("World")
    scene.world = world
    world.use_nodes = True
    nt = world.node_tree
    nt.nodes.clear()
    # Dark hive gradient: near black below, a dull amber haze above, for
    # metal to reflect.
    coord = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.4
    ramp.color_ramp.elements[0].color = (0.004, 0.004, 0.005, 1)
    ramp.color_ramp.elements[1].position = 1.0
    ramp.color_ramp.elements[1].color = (0.3, 0.2, 0.12, 1)
    bg = nt.nodes.new("ShaderNodeBackground")
    out = nt.nodes.new("ShaderNodeOutputWorld")
    math_n = nt.nodes.new("ShaderNodeMapRange")
    math_n.inputs["From Min"].default_value = -1.0
    nt.links.new(coord.outputs["Generated"], sep.inputs[0])
    nt.links.new(sep.outputs["Z"], math_n.inputs["Value"])
    nt.links.new(math_n.outputs["Result"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bg.inputs["Color"])
    nt.links.new(bg.outputs["Background"], out.inputs["Surface"])


def light(name: str, pos, energy: float, color, size: float) -> None:
    data = bpy.data.lights.new(name, "AREA")
    data.energy = energy
    data.color = color
    data.shape = "DISK"
    data.size = size
    obj = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(obj)
    obj.location = Vector(pos)
    obj.rotation_euler = (-obj.location).to_track_quat("-Z", "Y").to_euler()


def rig_lights(scale: float) -> None:
    s = scale
    light("Key", (-0.9 * s, -1.0 * s, 1.3 * s), 95 * s * s, (1.0, 0.8, 0.58), 0.9 * s)
    light("Rim", (1.0 * s, 1.2 * s, 0.7 * s), 220 * s * s, (0.62, 0.82, 1.0), 0.5 * s)
    light("Fill", (0.8 * s, -1.4 * s, 0.1 * s), 25 * s * s, (0.9, 0.7, 0.55), 1.2 * s)
    light("Top", (0.0, 0.2 * s, 1.8 * s), 40 * s * s, (1.0, 0.9, 0.75), 0.6 * s)


def frame_camera(objects, azimuth: float, elevation: float, margin: float = 1.08) -> None:
    """Orthographic camera looking at the objects, fitted to their silhouette."""
    deps = bpy.context.evaluated_depsgraph_get()
    points = []
    for obj in objects:
        ev = obj.evaluated_get(deps)
        if ev.type == "MESH":
            mesh = ev.to_mesh()
            points += [ev.matrix_world @ v.co for v in mesh.vertices]
            ev.to_mesh_clear()
        elif ev.type == "CURVE":
            mesh = ev.to_mesh()
            points += [ev.matrix_world @ v.co for v in mesh.vertices]
            ev.to_mesh_clear()
    centre = sum(points, Vector()) / len(points)
    az, el = math.radians(azimuth), math.radians(elevation)
    direction = Vector((math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el)))
    cam_data = bpy.data.cameras.new("Camera")
    cam_data.type = "ORTHO"
    cam = bpy.data.objects.new("Camera", cam_data)
    bpy.context.scene.collection.objects.link(cam)
    radius = max((p - centre).length for p in points)
    cam.location = centre + direction * (radius * 6)
    cam.rotation_euler = direction.to_track_quat("Z", "Y").to_euler()
    cam_data.clip_end = radius * 20
    bpy.context.view_layer.update()
    inv = cam.matrix_world.inverted()
    local = [inv @ p for p in points]
    xs = [p.x for p in local]
    ys = [p.y for p in local]
    w, h = max(xs) - min(xs), max(ys) - min(ys)
    scale = max(w, h) * margin
    cam_data.ortho_scale = scale
    cam_data.shift_x = (max(xs) + min(xs)) / 2 / scale
    cam_data.shift_y = (max(ys) + min(ys)) / 2 / scale
    bpy.context.scene.camera = cam


# --- Geometry ----------------------------------------------------------------

def lathe(name: str, profile, segments: int = 96, deform=None, u_repeat: float = 1.0, v_scale: float = 1.0, radial=None):
    """Spins a (radius, z) profile around Z. UV u runs around, v along the
    profile's length. deform(co, theta, t) may move each vertex; radial(theta, z)
    scales the radius, for knurling and ribs."""
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    lengths = [0.0]
    for a, b in zip(profile, profile[1:]):
        lengths.append(lengths[-1] + math.dist(a, b))
    rings = []
    for i, (r, z) in enumerate(profile):
        ring = []
        for s in range(segments):
            theta = s / segments * math.tau
            rr = r * (radial(theta, z) if radial else 1.0)
            co = Vector((rr * math.cos(theta), rr * math.sin(theta), z))
            if deform:
                co = deform(co, theta, i / (len(profile) - 1))
            ring.append(bm.verts.new(co))
        rings.append(ring)
    for i in range(len(profile) - 1):
        for s in range(segments):
            s2 = (s + 1) % segments
            face = bm.faces.new((rings[i][s], rings[i][s2], rings[i + 1][s2], rings[i + 1][s]))
            u0, u1 = s / segments * u_repeat, (s + 1) / segments * u_repeat
            v0, v1 = lengths[i] * v_scale, lengths[i + 1] * v_scale
            for loop, (u, v) in zip(face.loops, ((u0, v0), (u1, v0), (u1, v1), (u0, v1))):
                loop[uv].uv = (u, v)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bm.to_mesh(mesh)
    bm.free()
    for poly in mesh.polygons:
        poly.use_smooth = True
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def box(name: str, size, bevel: float, segments: int = 4, location=(0, 0, 0)):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.location = location
    if bevel > 0:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = segments
        mod.harden_normals = True
        mod.limit_method = "NONE"
    for poly in mesh.polygons:
        poly.use_smooth = True
    return obj


def grid_sheet(name: str, sx: float, sy: float, nx: int, ny: int, shape, thickness: float):
    """A subdivided sheet whose height comes from shape(x, y), made solid."""
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    verts = [[bm.verts.new((x, y, shape(x, y))) for x in [(-0.5 + i / nx) * sx for i in range(nx + 1)]] for y in [(-0.5 + j / ny) * sy for j in range(ny + 1)]]
    for j in range(ny):
        for i in range(nx):
            f = bm.faces.new((verts[j][i], verts[j][i + 1], verts[j + 1][i + 1], verts[j + 1][i]))
            for loop, (a, b) in zip(f.loops, ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))):
                loop[uv].uv = (a / nx * sx / max(sx, sy), b / ny * sy / max(sx, sy))
    bm.to_mesh(mesh)
    bm.free()
    for poly in mesh.polygons:
        poly.use_smooth = True
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    mod = obj.modifiers.new("Solid", "SOLIDIFY")
    mod.thickness = thickness
    mod.offset = 0
    bev = obj.modifiers.new("Bevel", "BEVEL")
    bev.width = thickness * 0.3
    bev.segments = 2
    bev.limit_method = "ANGLE"
    return obj


def tube(name: str, points, radius: float, material):
    """A wire or strap along a polyline, as a bevelled curve."""
    data = bpy.data.curves.new(name, "CURVE")
    data.dimensions = "3D"
    data.bevel_depth = radius
    data.bevel_resolution = 4
    spline = data.splines.new("NURBS")
    spline.points.add(len(points) - 1)
    for p, co in zip(spline.points, points):
        p.co = (*co, 1.0)
    spline.use_endpoint_u = True
    spline.order_u = 3
    spline.resolution_u = 12
    data.use_fill_caps = True
    obj = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(material)
    return obj


def bake(obj):
    """Applies an object's modifiers to its mesh, so its vertices can be moved
    in Python afterwards."""
    deps = bpy.context.evaluated_depsgraph_get()
    mesh = bpy.data.meshes.new_from_object(obj.evaluated_get(deps))
    old = obj.data
    if obj.type == "MESH":
        obj.modifiers.clear()
        obj.data = mesh
        return obj
    # A metaball or curve: swap in a mesh object.
    new = bpy.data.objects.new(obj.name + "Mesh", mesh)
    bpy.context.scene.collection.objects.link(new)
    new.matrix_world = obj.matrix_world
    bpy.data.objects.remove(obj)
    if isinstance(old, bpy.types.MetaBall) and old.users == 0:
        bpy.data.metaballs.remove(old)
    return new


def outline_slab(name: str, outline, thickness: float, voxel: float):
    """A flat piece cut to a 2D outline (x, y) and given some thickness,
    remeshed into an even grid of small faces ready to be crumpled."""
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    verts = [bm.verts.new((x, y, 0.0)) for x, y in outline]
    face = bm.faces.new(verts)
    ext = bmesh.ops.extrude_face_region(bm, geom=[face])
    top = [e for e in ext["geom"] if isinstance(e, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, vec=(0, 0, thickness), verts=top)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    rem = obj.modifiers.new("Remesh", "REMESH")
    rem.mode = "VOXEL"
    rem.voxel_size = voxel
    obj = bake(obj)
    return obj


def crumple(obj, shape, lumps: float, lump_scale: float, seed: float = 0.0) -> None:
    """Moves each vertex up by shape(x, y) plus some noise, for folds and
    lumps in cloth lying on the floor."""
    off = Vector((seed, seed * 0.7, seed * 1.3))
    for v in obj.data.vertices:
        x, y = v.co.x, v.co.y
        n = noise.noise(Vector((x / lump_scale, y / lump_scale, 0.0)) + off)
        v.co.z += shape(x, y) + n * lumps


def soften(obj, iterations: int = 6, subsurf: int = 1) -> None:
    sm = obj.modifiers.new("Smooth", "SMOOTH")
    sm.factor = 0.8
    sm.iterations = iterations
    if subsurf:
        sub = obj.modifiers.new("Subsurf", "SUBSURF")
        sub.levels = subsurf
        sub.render_levels = subsurf
    for poly in obj.data.polygons:
        poly.use_smooth = True


def blob(name: str, elements, resolution: float):
    """A soft organic shape from metaball ellipsoids, as a mesh: elements are
    (centre, semi-axes xyz). Neighbours melt into each other."""
    mb = bpy.data.metaballs.new(name)
    mb.resolution = resolution
    mb.render_resolution = resolution
    mb.threshold = 0.6
    for co, axes in elements:
        el = mb.elements.new(type="ELLIPSOID")
        el.co = co
        # Scaled so the surface of a lone element lands on its semi-axes.
        el.radius = 1.75
        el.size_x, el.size_y, el.size_z = axes
        el.stiffness = 2.0
    obj = bpy.data.objects.new(name, mb)
    bpy.context.scene.collection.objects.link(obj)
    bpy.context.view_layer.update()
    obj = bake(obj)
    for poly in obj.data.polygons:
        poly.use_smooth = True
    return obj


def surface_z(obj, x: float, y: float, top: float = 1.0) -> float:
    """Height of an object's surface under (x, y), in its local space."""
    hit, loc, _n, _i = obj.ray_cast(Vector((x, y, top)), Vector((0, 0, -1)))
    return loc.z if hit else 0.0


def assign(obj, material) -> None:
    obj.data.materials.clear()
    obj.data.materials.append(material)


# --- Materials ---------------------------------------------------------------

class Mat:
    """Small helper for building node materials in a few lines."""

    def __init__(self, name: str):
        self.mat = bpy.data.materials.new(name)
        self.mat.use_nodes = True
        self.nt = self.mat.node_tree
        self.nt.nodes.clear()
        self.out = self.node("ShaderNodeOutputMaterial")
        self.bsdf = self.node("ShaderNodeBsdfPrincipled")
        self.link(self.bsdf.outputs["BSDF"], self.out.inputs["Surface"])

    def node(self, kind: str, **props):
        n = self.nt.nodes.new(kind)
        for k, v in props.items():
            setattr(n, k, v)
        return n

    def link(self, a, b) -> None:
        self.nt.links.new(a, b)

    def set(self, **values) -> "Mat":
        for k, v in values.items():
            self.bsdf.inputs[k.replace("_", " ")].default_value = v
        return self

    def coord(self, kind: str = "Object"):
        return self.node("ShaderNodeTexCoord").outputs[kind]

    def noise(self, scale: float, detail: float = 6.0, rough: float = 0.6, vector=None, distortion: float = 0.0):
        n = self.node("ShaderNodeTexNoise")
        n.inputs["Scale"].default_value = scale
        n.inputs["Detail"].default_value = detail
        n.inputs["Roughness"].default_value = rough
        n.inputs["Distortion"].default_value = distortion
        self.link(vector if vector is not None else self.coord("Object"), n.inputs["Vector"])
        return n.outputs["Fac"]

    def ramp(self, value, stops):
        n = self.node("ShaderNodeValToRGB")
        els = n.color_ramp.elements
        while len(els) < len(stops):
            els.new(0.5)
        for el, (pos, col) in zip(els, stops):
            el.position = pos
            el.color = col if len(col) == 4 else (*col, 1.0)
        self.link(value, n.inputs["Fac"])
        return n.outputs["Color"]

    def mask(self, value, lo: float, hi: float):
        """Remaps value so lo..hi becomes 0..1, clamped."""
        n = self.node("ShaderNodeMapRange")
        n.inputs["From Min"].default_value = lo
        n.inputs["From Max"].default_value = hi
        n.clamp = True
        self.link(value, n.inputs["Value"])
        return n.outputs["Result"]

    def mix(self, fac, a, b, blend: str = "MIX"):
        n = self.node("ShaderNodeMix")
        n.data_type = "RGBA"
        n.blend_type = blend
        n.clamp_result = True
        ins = {s.identifier: s for s in n.inputs}
        self._feed(fac, ins["Factor_Float"])
        self._feed(a, ins["A_Color"])
        self._feed(b, ins["B_Color"])
        return {s.identifier: s for s in n.outputs}["Result_Color"]

    def mixf(self, fac, a, b):
        n = self.node("ShaderNodeMix")
        n.data_type = "FLOAT"
        n.clamp_result = True
        ins = {s.identifier: s for s in n.inputs}
        self._feed(fac, ins["Factor_Float"])
        self._feed(a, ins["A_Float"])
        self._feed(b, ins["B_Float"])
        return {s.identifier: s for s in n.outputs}["Result_Float"]

    def math(self, op: str, a, b=0.0):
        n = self.node("ShaderNodeMath", operation=op)
        n.use_clamp = False
        self._feed(a, n.inputs[0])
        self._feed(b, n.inputs[1])
        return n.outputs[0]

    def _feed(self, value, socket) -> None:
        if isinstance(value, bpy.types.NodeSocket):
            self.link(value, socket)
        elif isinstance(value, (tuple, list)):
            socket.default_value = value if len(value) == 4 else (*value, 1.0)
        else:
            socket.default_value = value

    def edges(self, distance: float, inside: bool = True):
        """Convex edges (inside) or crevices (outside), from ambient occlusion."""
        n = self.node("ShaderNodeAmbientOcclusion", inside=inside, samples=8)
        n.inputs["Distance"].default_value = distance
        ao = n.outputs["AO"]
        return self.math("SUBTRACT", 1.0, ao) if inside else ao

    def image(self, path: str, vector=None, non_color: bool = False, extension: str = "REPEAT"):
        n = self.node("ShaderNodeTexImage")
        n.image = bpy.data.images.load(path, check_existing=True)
        n.extension = extension
        if non_color:
            n.image.colorspace_settings.name = "Non-Color"
        if vector is not None:
            self.link(vector, n.inputs["Vector"])
        return n

    def bump(self, height, strength: float, distance: float = 0.001, normal=None):
        n = self.node("ShaderNodeBump")
        n.inputs["Strength"].default_value = strength
        n.inputs["Distance"].default_value = distance
        self.link(height, n.inputs["Height"])
        if normal is not None:
            self.link(normal, n.inputs["Normal"])
        return n.outputs["Normal"]

    def feed(self, socket_name: str, value) -> None:
        self._feed(value, self.bsdf.inputs[socket_name])


def rust_metal(name: str, base, rust_amount: float, scale: float, rough: float = 0.28, edge_dist: float = 0.004):
    """Bare metal with rust blooming from edges and noise."""
    m = Mat(name)
    n1 = m.noise(scale, 10, 0.65, distortion=0.4)
    n2 = m.noise(scale * 6, 8, 0.7)
    edge = m.edges(edge_dist, True)
    crev = m.edges(0.01, False)
    rust_val = m.math("ADD", m.math("MULTIPLY", n1, 1.0), m.math("MULTIPLY", edge, 0.35))
    rust = m.mask(rust_val, 1.0 - rust_amount, 1.0 - rust_amount + 0.12)
    rust_col = m.ramp(n2, [(0.3, (0.12, 0.035, 0.012)), (0.7, (0.42, 0.14, 0.04))])
    metal_col = m.mix(m.mask(n2, 0.3, 0.8), base, tuple(c * 0.82 for c in base))
    col = m.mix(rust, metal_col, rust_col)
    col = m.mix(m.math("SUBTRACT", 1.0, crev), col, (0.03, 0.02, 0.015), "MULTIPLY")
    m.feed("Base Color", col)
    m.feed("Metallic", m.mixf(rust, 1.0, 0.0))
    m.feed("Roughness", m.mixf(rust, m.math("ADD", rough, m.math("MULTIPLY", n2, 0.25)), 0.85))
    m.feed("Normal", m.bump(m.math("MULTIPLY", rust, n2), 0.4, 0.002))
    return m.mat


def painted_metal(name: str, paint, rust_amount: float, chip: float, scale: float, stripes=None):
    """Paint over rusty steel, chipped off at the edges and in patches.
    stripes=(color2, frequency) paints hazard bands."""
    m = Mat(name)
    n1 = m.noise(scale, 12, 0.7, distortion=0.6)
    n2 = m.noise(scale * 5, 8, 0.7)
    edge = m.edges(0.0012, True)
    chip_val = m.math("ADD", n1, m.math("MULTIPLY", edge, 0.6))
    bare = m.mask(chip_val, 1.0 - chip, 1.0 - chip + 0.03)
    paint_col = paint
    if stripes:
        wave = m.node("ShaderNodeTexWave", wave_type="BANDS", bands_direction="DIAGONAL", wave_profile="SAW")
        wave.inputs["Scale"].default_value = stripes[1]
        m.link(m.coord("Object"), wave.inputs["Vector"])
        band = m.mask(wave.outputs["Fac"], 0.49, 0.51)
        paint_col = m.mix(band, paint, stripes[0])
    paint_col = m.mix(m.mask(n2, 0.2, 0.9), paint_col, (0.55, 0.5, 0.45), "MULTIPLY")
    rust_col = m.ramp(n2, [(0.3, (0.1, 0.03, 0.01)), (0.75, (0.4, 0.13, 0.04))])
    steel_rust = m.mix(m.mask(m.noise(scale * 2, 6), 1 - rust_amount, 1.1 - rust_amount), (0.3, 0.29, 0.28), rust_col)
    col = m.mix(bare, paint_col, steel_rust)
    crev = m.edges(0.012, False)
    col = m.mix(m.math("SUBTRACT", 1.0, crev), col, (0.02, 0.015, 0.01), "MULTIPLY")
    m.feed("Base Color", col)
    m.feed("Metallic", m.mixf(bare, 0.0, 0.35))
    m.feed("Roughness", m.mixf(bare, 0.55, 0.75))
    m.feed("Normal", m.bump(bare, 0.6, 0.0006))
    return m.mat


def mapped(m: "Mat", scale: float, kind: str = "Object", rotate: float = 0.0):
    """Texture coordinates scaled up (and turned about Z), for tiling a cloth
    texture by object position."""
    n = m.node("ShaderNodeMapping")
    n.inputs["Scale"].default_value = (scale, scale, scale)
    n.inputs["Rotation"].default_value = (0.0, 0.0, rotate)
    m.link(m.coord(kind), n.inputs["Vector"])
    return n.outputs["Vector"]


def cloth(name: str, height_path: str, tile: float, light, dark, grime: float = 0.5, blood: float = 0.0,
          bump: float = 0.5, rotate: float = 0.0, sheen: float = 0.2, seed: float = 0.0):
    """Fabric: a tiled height map shades the threads between `dark` and
    `light`, with grime in the folds, dirt patches and dried blood."""
    m = Mat(name)
    tex = m.image(height_path, mapped(m, tile, rotate=rotate), non_color=True)
    # Box-projected, so the threads don't smear down the sides of a fold.
    tex.projection = "BOX"
    tex.projection_blend = 0.35
    hgt = tex.outputs["Color"]
    col = m.mix(m.mask(hgt, 0.05, 0.9), dark, light)
    # Ground-in dirt, heavier in some places than others.
    dirt = m.mask(m.noise(5.0 + seed, 6, 0.55, distortion=0.2), 1.0 - grime * 0.6, 1.25 - grime * 0.6)
    col = m.mix(m.math("MULTIPLY", dirt, 0.55), col, (0.3, 0.24, 0.16), "MULTIPLY")
    crev = m.edges(0.02, False)
    col = m.mix(m.math("SUBTRACT", 1.0, crev), col, (0.05, 0.04, 0.03), "MULTIPLY")
    if blood > 0.0:
        b = m.noise(9.0 + seed, 10, 0.7, distortion=0.8)
        spot = m.mask(b, 0.68 - blood * 0.1, 0.71 - blood * 0.1)
        col = m.mix(m.math("MULTIPLY", spot, 0.9), col, (0.035, 0.004, 0.003))
    m.feed("Base Color", col)
    m.set(Roughness=0.92, Sheen_Weight=sheen, Sheen_Roughness=0.5, Sheen_Tint=(*light[:3], 1.0))
    m.feed("Normal", m.bump(hgt, bump, 0.0015))
    return m.mat


def leather(name: str, base, scuff, rough: float = 0.5, wear: float = 0.5):
    """Worn leather: creased, darker in the folds, rubbed pale on the edges."""
    m = Mat(name)
    grain = m.noise(900.0, 4, 0.6)
    crease_n = m.node("ShaderNodeTexVoronoi", feature="DISTANCE_TO_EDGE")
    crease_n.inputs["Scale"].default_value = 160.0
    m.link(m.coord("Object"), crease_n.inputs["Vector"])
    creases = m.mask(crease_n.outputs["Distance"], 0.0, 0.06)
    edge = m.edges(0.006, True)
    crev = m.edges(0.015, False)
    patch = m.noise(25.0, 6, 0.6)
    col = m.mix(m.mask(patch, 0.4, 0.75), base, tuple(c * 0.7 for c in base))
    col = m.mix(m.mask(m.math("ADD", edge, m.math("MULTIPLY", patch, 0.3)), 1.0 - wear, 1.35 - wear), col, scuff)
    col = m.mix(m.math("SUBTRACT", 1.0, crev), col, (0.02, 0.015, 0.01), "MULTIPLY")
    m.feed("Base Color", col)
    m.feed("Roughness", m.mixf(m.mask(edge, 0.2, 0.6), rough, rough + 0.25))
    m.set(Coat_Weight=0.08, Coat_Roughness=0.4)
    m.feed("Normal", m.bump(m.math("ADD", m.math("MULTIPLY", creases, 0.4), m.math("MULTIPLY", grain, 0.6)), 0.25, 0.0006))
    return m.mat


def stitches(name: str, points, every: float, length: float, material, lift: float = 0.0006):
    """Short thread stitches along a closed outline (x, y, z points)."""
    out = []
    pts = list(points) + [points[0]]
    for a, b in zip(pts, pts[1:]):
        a, b = Vector(a), Vector(b)
        seg = (b - a)
        count = max(1, int(seg.length / every))
        along = seg.normalized()
        side = Vector((-along.y, along.x, 0.0))
        for i in range(count):
            c = a + seg * ((i + 0.5) / count)
            # Cross-stitch: each stitch runs across the seam at a slant.
            p0 = c - side * length * 0.5 - along * length * 0.25 + Vector((0, 0, lift))
            p1 = c + side * length * 0.5 + along * length * 0.25 + Vector((0, 0, lift))
            out.append(tube(name, [tuple(p0), tuple((p0 + p1) / 2 + Vector((0, 0, 0.0008))), tuple(p1)], 0.0011, material))
    return out


# --- Items -------------------------------------------------------------------

def dent(centre, radius: float, depth: float):
    """A deform() that pushes vertices in toward the axis around a point."""
    c = Vector(centre)

    def f(co, theta, t):
        d = (co - c).length
        if d < radius:
            k = (1 - (d / radius) ** 2) ** 2
            inward = Vector((co.x, co.y, 0)).normalized()
            co = co - inward * depth * k
        return co
    return f


def build_canned_food(paths):
    r, h = 0.042, 0.118
    rib = lambda z: 0.006 * max(0.0, math.sin((z - 0.03) / 0.058 * math.pi * 6)) ** 6 if 0.03 < z < 0.088 else 0.0
    prof = [(0.0, 0.004), (0.036, 0.004), (0.038, 0.0015), (0.041, 0.0), (0.0435, 0.002), (0.044, 0.005), (r, 0.008)]
    for i in range(1, 60):
        z = 0.008 + (h - 0.016) * i / 60
        prof.append((r * (1 + rib(z)), z))
    prof += [(r, h - 0.008), (0.0438, h - 0.004), (0.0442, h - 0.0015), (0.0425, h), (0.0395, h - 0.0005), (0.0385, h - 0.004),
             (0.034, h - 0.0045), (0.032, h - 0.0035), (0.026, h - 0.0045), (0.024, h - 0.0035), (0.0, h - 0.0045)]
    d = dent((r * math.cos(-0.5), r * math.sin(-0.5), 0.085), 0.03, 0.006)
    can = lathe("Can", prof, 128, deform=d)
    assign(can, rust_metal("Tin", (0.78, 0.77, 0.74), 0.32, 55.0, 0.2))
    # Label: a sleeve over the body, opening at the tear.
    lab_prof = [(r * 1.012, 0.016 + (h - 0.032) * i / 30) for i in range(31)]
    label = lathe("Label", lab_prof, 128, deform=dent((r * math.cos(-0.5), r * math.sin(-0.5), 0.085), 0.03, 0.006), u_repeat=1.0, v_scale=1.0 / (h - 0.032))
    m = Mat("Label")
    img = m.image(paths["can_label"], m.coord("UV"), extension="EXTEND")
    crinkle = m.noise(300, 4, 0.6)
    m.feed("Base Color", img.outputs["Color"])
    m.feed("Alpha", img.outputs["Alpha"])
    m.set(Roughness=0.62)
    m.feed("Normal", m.bump(crinkle, 0.12, 0.0005))
    assign(label, m.mat)
    for o in (can, label):
        o.rotation_euler = (0, 0, math.radians(179))
    return [can, label], dict(azimuth=0, elevation=24)


def build_water(paths):
    def radial(theta, z):
        return 1.0
    # A battered PET bottle: petal base, grip ribs, shoulder, neck.
    prof = [(0.0, 0.003), (0.018, 0.0), (0.03, 0.001), (0.0355, 0.006), (0.037, 0.016)]
    for i in range(1, 50):
        z = 0.016 + 0.13 * i / 50
        ribs = 0.0025 * math.cos((z - 0.06) / 0.012 * math.tau) if 0.05 < z < 0.11 else 0.0
        prof.append((0.037 - ribs * 0.5 - (0.0015 if 0.05 < z < 0.11 else 0), z))
    for i in range(1, 16):
        t = i / 15
        prof.append((0.037 - (0.037 - 0.0135) * (math.sin(t * math.pi / 2) ** 1.3), 0.146 + 0.05 * t))
    prof += [(0.0135, 0.205), (0.017, 0.206), (0.017, 0.208), (0.0135, 0.209), (0.013, 0.214)]
    crumple = random.Random(3)
    bumps = [(crumple.uniform(0, math.tau), crumple.uniform(0.03, 0.14), crumple.uniform(0.002, 0.004)) for _ in range(9)]

    def wobble(co, theta, t):
        if co.z < 0.15:
            k = 1.0
            for th, zz, a in bumps:
                dth = math.atan2(math.sin(theta - th), math.cos(theta - th))
                k -= a / 0.037 * math.exp(-(dth / 0.5) ** 2 - ((co.z - zz) / 0.02) ** 2)
            co = Vector((co.x * k, co.y * k, co.z))
        return co
    bottle = lathe("Bottle", prof, 96, deform=wobble, radial=radial)
    sol = bottle.modifiers.new("Wall", "SOLIDIFY")
    sol.thickness = 0.0008
    m = Mat("PET")
    scratches = m.noise(900, 3, 0.4, vector=m.coord("Object"))
    smudge = m.noise(40, 4, 0.6)
    m.set(Base_Color=(0.8, 0.92, 1.0, 1), IOR=1.5)
    m.bsdf.inputs["Transmission Weight"].default_value = 1.0
    m.feed("Roughness", m.math("ADD", 0.08, m.math("MULTIPLY", m.mask(smudge, 0.45, 0.8), 0.3)))
    m.feed("Normal", m.bump(scratches, 0.08, 0.0002))
    assign(bottle, m.mat)

    fill = 0.118
    water_prof = [(0.0, 0.0035), (0.03, 0.0035), (0.0352, 0.008)] + [(r * 0.97, z) for r, z in prof if 0.017 < z < fill] + [(0.0345, fill), (0.0, fill)]
    water = lathe("Water", water_prof, 96, deform=wobble)
    w = Mat("Water")
    w.set(Base_Color=(0.62, 0.9, 0.95, 1), IOR=1.33, Roughness=0.02)
    w.bsdf.inputs["Transmission Weight"].default_value = 1.0
    assign(water, w.mat)

    knurl = lambda theta, z: 1.0 + 0.04 * max(0.0, math.cos(theta * 36)) ** 4
    cap_prof = [(0.0, 0.208), (0.0148, 0.208), (0.0152, 0.211), (0.0152, 0.226), (0.0145, 0.228), (0.0, 0.228)]
    cap = lathe("Cap", cap_prof, 144, radial=knurl)
    c = Mat("Cap")
    wear = c.edges(0.002, True)
    c.feed("Base Color", c.mix(c.mask(wear, 0.2, 0.6), (0.05, 0.18, 0.55), (0.35, 0.5, 0.8)))
    c.set(Roughness=0.38)
    assign(cap, c.mat)

    tape_prof = [(0.0372 * 1.03, 0.066 + 0.04 * i / 10) for i in range(11)]
    tape = lathe("Tape", tape_prof, 96, deform=wobble, v_scale=1 / 0.04)
    t = Mat("Tape")
    img = t.image(paths["bottle_label"], t.coord("UV"), extension="EXTEND")
    t.feed("Base Color", img.outputs["Color"])
    t.feed("Alpha", img.outputs["Alpha"])
    t.feed("Normal", t.bump(t.noise(500, 3), 0.15, 0.0003))
    t.set(Roughness=0.55)
    assign(tape, t.mat)
    tape.rotation_euler.z = math.radians(130)
    pivot = bpy.data.objects.new("BottlePivot", None)
    bpy.context.scene.collection.objects.link(pivot)
    objs = [bottle, water, cap, tape]
    for o in objs:
        o.parent = pivot
    pivot.rotation_euler = (math.radians(-12), math.radians(34), math.radians(-60))
    # A tall softbox off to the left for the long highlight down the side.
    strip = bpy.data.lights.new("Strip", "AREA")
    strip.shape = "RECTANGLE"
    strip.size, strip.size_y = 0.04, 0.4
    strip.energy = 25
    strip.color = (1.0, 0.92, 0.8)
    so = bpy.data.objects.new("Strip", strip)
    bpy.context.scene.collection.objects.link(so)
    so.location = (-0.3, -0.12, 0.12)
    so.rotation_euler = (Vector((0, 0, 0.1)) - so.location).to_track_quat("-Z", "Y").to_euler()
    return objs, dict(azimuth=-8, elevation=14)


def build_medkit(paths):
    w, d, hb, hl, gap = 0.30, 0.20, 0.058, 0.032, 0.0025
    base = box("Base", (w, d, hb), 0.012, 5, (0, 0, hb / 2))
    lid = box("Lid", (w - 0.002, d - 0.002, hl), 0.014, 5, (0, 0, hb + gap + hl / 2))
    m = Mat("RedCase")
    gen = m.coord("Object")
    scuffs = m.noise(70, 8, 0.7, distortion=1.2)
    fine = m.noise(600, 4, 0.5)
    edge = m.edges(0.006, True)
    crev = m.edges(0.02, False)
    wear = m.mask(m.math("ADD", m.math("MULTIPLY", edge, 1.2), m.math("MULTIPLY", scuffs, 0.6)), 0.75, 0.95)
    red = m.mix(m.mask(scuffs, 0.3, 0.8), (0.34, 0.012, 0.01), (0.2, 0.008, 0.006))
    # Stencilled cross, projected from above on the lid.
    sep = m.node("ShaderNodeSeparateXYZ")
    m.link(gen, sep.inputs[0])
    comb = m.node("ShaderNodeCombineXYZ")
    m.link(m.math("ADD", m.math("MULTIPLY", sep.outputs["X"], 1 / 0.2), 0.5), comb.inputs["X"])
    m.link(m.math("ADD", m.math("MULTIPLY", sep.outputs["Y"], 1 / 0.2), 0.5), comb.inputs["Y"])
    sten = m.image(paths["medkit_stencil"], comb.outputs["Vector"], non_color=True, extension="CLIP")
    top = m.mask(sep.outputs["Z"], hl / 2 - 0.004, hl / 2 - 0.001)
    paint = m.math("MULTIPLY", sten.outputs["Color"], top)
    col = m.mix(paint, red, (0.82, 0.8, 0.74))
    col = m.mix(wear, col, (0.5, 0.36, 0.32))
    col = m.mix(m.math("SUBTRACT", 1.0, crev), col, (0.03, 0.02, 0.02), "MULTIPLY")
    m.feed("Base Color", col)
    m.feed("Roughness", m.math("ADD", 0.32, m.math("ADD", m.math("MULTIPLY", wear, 0.35), m.math("MULTIPLY", fine, 0.15))))
    m.set(Coat_Weight=0.35, Coat_Roughness=0.25)
    m.feed("Normal", m.bump(m.math("ADD", m.math("MULTIPLY", wear, 0.5), m.math("MULTIPLY", fine, 0.2)), 0.25, 0.0005))
    for o in (base, lid):
        assign(o, m.mat)
    # The lid's local Z origin is its centre; base gets a different one but
    # its top face never sees the stencil because it's covered.
    steel = rust_metal("Latch", (0.7, 0.68, 0.64), 0.18, 300.0, 0.3)
    parts = [base, lid]
    for x in (-0.09, 0.09):
        latch = box("Latch", (0.034, 0.008, 0.03), 0.002, 3, (x, -d / 2 - 0.003, hb))
        assign(latch, steel)
        tab = box("LatchTab", (0.026, 0.01, 0.01), 0.002, 3, (x, -d / 2 - 0.006, hb + 0.012))
        assign(tab, steel)
        parts += [latch, tab]
    # Carry handle along the front.
    handle_mat = Mat("Handle").set(Base_Color=(0.03, 0.03, 0.03, 1), Roughness=0.55).mat
    pts = [(-0.07, -d / 2 - 0.002, hb - 0.012), (-0.065, -d / 2 - 0.02, hb - 0.022), (0.0, -d / 2 - 0.026, hb - 0.026), (0.065, -d / 2 - 0.02, hb - 0.022), (0.07, -d / 2 - 0.002, hb - 0.012)]
    parts.append(tube("Handle", pts, 0.0055, handle_mat))
    # A strip of grey tape mending a cracked corner.
    tape = box("Tape", (0.06, 0.0012, 0.026), 0.0004, 2, (w / 2 - 0.05, -d / 2 - 0.0003, hb - 0.03))
    tape.rotation_euler = (0, math.radians(-14), 0)
    t = Mat("Tape")
    t.feed("Base Color", t.mix(t.mask(t.noise(90, 6), 0.3, 0.8), (0.42, 0.42, 0.4), (0.26, 0.25, 0.22)))
    t.set(Roughness=0.5)
    t.feed("Normal", t.bump(t.noise(400, 3), 0.3, 0.0003))
    assign(tape, t.mat)
    parts.append(tape)
    pivot = bpy.data.objects.new("MedkitPivot", None)
    bpy.context.scene.collection.objects.link(pivot)
    for p in parts:
        p.parent = pivot
    pivot.rotation_euler = (0, 0, math.radians(-28))
    return parts, dict(azimuth=0, elevation=38)


def build_scrap(paths):
    rng = random.Random(12)
    parts = []
    # Hazard-striped plate, bent along one edge, bolt holes painted round.
    def bent(x, y):
        return 0.03 * max(0.0, (x - 0.05) / 0.06) ** 2 + 0.004 * math.sin(y * 40)
    p1 = grid_sheet("Plate", 0.2, 0.13, 40, 26, bent, 0.004)
    p1.location = (0.0, 0.0, 0.012)
    p1.rotation_euler = (0, math.radians(-3), math.radians(8))
    assign(p1, painted_metal("Hazard", (0.62, 0.36, 0.02), 0.6, 0.5, 9.0, ((0.02, 0.02, 0.02), 6.0)))
    parts.append(p1)
    # Corrugated sheet under it, green paint mostly gone.
    def corr(x, y):
        return 0.006 * math.sin(x * 2 * math.pi / 0.03) - 0.008 * (y / 0.1) ** 2
    p2 = grid_sheet("Corrugated", 0.22, 0.16, 120, 20, corr, 0.0025)
    p2.location = (-0.02, 0.03, -0.004)
    p2.rotation_euler = (math.radians(4), 0, math.radians(-14))
    assign(p2, painted_metal("GreenPaint", (0.12, 0.22, 0.14), 0.75, 0.6, 7.0))
    parts.append(p2)
    # Length of pipe lying across, open ends showing the bore.
    pipe_prof = [(0.0125, -0.13), (0.0155, -0.13), (0.016, -0.128)]
    pipe_prof += [(0.016, -0.128 + 0.256 * i / 20) for i in range(1, 20)]
    pipe_prof += [(0.016, 0.128), (0.0155, 0.13), (0.0125, 0.13), (0.0125, -0.13)]
    pipe = lathe("Pipe", pipe_prof, 64)
    pipe.location = (0.0, -0.035, 0.05)
    pipe.rotation_euler = (math.radians(90), 0, math.radians(68))
    assign(pipe, rust_metal("PipeSteel", (0.42, 0.42, 0.43), 0.5, 18.0, 0.5, 0.0015))
    parts.append(pipe)
    # Nuts and a bolt rattling on top.
    nut_mat = rust_metal("NutSteel", (0.62, 0.6, 0.57), 0.35, 120.0, 0.3)
    for i, (x, y) in enumerate(((0.06, 0.03), (-0.055, 0.005), (0.035, -0.06))):
        hexa = [(0.006, 0.0), (0.011, 0.0), (0.011, 0.008), (0.006, 0.008), (0.006, 0.0)]
        nut = lathe("Nut", hexa, 6)
        nut.data.polygons.foreach_set("use_smooth", [False] * len(nut.data.polygons))
        bev = nut.modifiers.new("Bevel", "BEVEL")
        bev.width = 0.0008
        bev.segments = 2
        nut.location = (x, y, 0.02 + bent(x, y))
        nut.rotation_euler = (rng.uniform(-0.2, 0.2), rng.uniform(-0.2, 0.2), rng.uniform(0, 1))
        assign(nut, nut_mat)
        parts.append(nut)
    # Copper wire binding the bundle.
    coil = []
    for i in range(90):
        t = i / 89
        a = t * math.tau * 2.2
        coil.append((0.05 + 0.012 * t, 0.085 * math.cos(a), 0.02 + 0.045 * math.sin(a)))
    wire = Mat("Copper")
    tarnish = wire.noise(200, 4)
    wire.feed("Base Color", wire.mix(wire.mask(tarnish, 0.4, 0.75), (0.85, 0.42, 0.2), (0.2, 0.32, 0.22)))
    wire.set(Metallic=1.0, Roughness=0.3)
    w = tube("Wire", coil, 0.0018, wire.mat)
    w.rotation_euler = (0, 0, math.radians(8))
    parts.append(w)
    return parts, dict(azimuth=10, elevation=42)


def build_straw_hat(paths):
    floppy = lambda theta: 0.007 * math.sin(theta * 2 + 0.6) + 0.004 * math.sin(theta * 5)
    prof = [(0.168, 0.016), (0.16, 0.009), (0.145, 0.004), (0.125, 0.001), (0.1, 0.0), (0.086, 0.001), (0.084, 0.004)]
    for i in range(1, 12):
        t = i / 11
        prof.append((0.084 - 0.01 * t ** 1.5, 0.004 + 0.092 * t))
    prof += [(0.071, 0.1), (0.062, 0.102), (0.05, 0.1), (0.035, 0.097), (0.02, 0.097), (0.0, 0.098)]

    def deform(co, theta, t):
        r = math.hypot(co.x, co.y)
        if r > 0.09:
            co.z += floppy(theta) * ((r - 0.09) / 0.078) ** 1.5
        if r < 0.075 and co.z > 0.08:
            # Pinch at the front of the crown.
            co.z -= 0.014 * max(0.0, math.cos(theta + math.pi / 2)) ** 3 * 4 * (r / 0.075) * (1 - r / 0.075)
        return co
    hat = lathe("Hat", prof, 144, deform=deform, u_repeat=14.0, v_scale=1 / 0.022)
    sol = hat.modifiers.new("Thick", "SOLIDIFY")
    sol.thickness = 0.0035
    sol.offset = -1
    m = Mat("Straw")
    uv = m.coord("UV")
    col = m.image(paths["straw"], uv)
    hgt = m.image(paths["straw_height"], uv, non_color=True)
    grime = m.noise(18, 6)
    crev = m.edges(0.015, False)
    c = m.mix(m.mask(grime, 0.45, 0.85), col.outputs["Color"], (0.36, 0.25, 0.12), "MULTIPLY")
    c = m.mix(m.math("SUBTRACT", 1.0, crev), c, (0.2, 0.15, 0.08), "MULTIPLY")
    m.feed("Base Color", c)
    m.set(Roughness=0.7, Subsurface_Weight=0.15)
    m.feed("Normal", m.bump(hgt.outputs["Color"], 0.9, 0.002))
    assign(hat, m.mat)
    band_prof = [(0.0855, 0.003), (0.0858, 0.012), (0.0845, 0.024), (0.0832, 0.026)]
    band = lathe("Band", band_prof, 144, deform=deform)
    sol = band.modifiers.new("Thick", "SOLIDIFY")
    sol.thickness = 0.0012
    b = Mat("Ribbon")
    weave = b.noise(1200, 2)
    b.feed("Base Color", b.mix(b.mask(b.noise(30, 5), 0.3, 0.8), (0.1, 0.018, 0.01), (0.045, 0.015, 0.01)))
    b.set(Roughness=0.42, Sheen_Weight=0.4)
    b.feed("Normal", b.bump(weave, 0.1, 0.0002))
    assign(band, b.mat)
    parts = [hat, band]
    # Loose straws poking out of the frayed brim.
    rng = random.Random(21)
    straw = Mat("LooseStraw").set(Base_Color=(0.62, 0.48, 0.24, 1), Roughness=0.6).mat
    for i in range(26):
        theta = rng.uniform(0, math.tau)
        r0 = 0.162
        z0 = 0.016 + floppy(theta) * 0.9
        out = rng.uniform(0.006, 0.018)
        dz = rng.uniform(-0.004, 0.006)
        bend = rng.uniform(-0.004, 0.004)
        pts = []
        for k in range(4):
            s = k / 3
            rr = r0 + out * s
            th = theta + bend * s / rr
            pts.append((rr * math.cos(th), rr * math.sin(th), z0 + dz * s * s))
        parts.append(tube("Strand", pts, 0.0007, straw))
    pivot = bpy.data.objects.new("HatPivot", None)
    bpy.context.scene.collection.objects.link(pivot)
    for p in parts:
        p.parent = pivot
    pivot.rotation_euler = (math.radians(8), 0, math.radians(20))
    return parts, dict(azimuth=0, elevation=26)


# --- The Kronos Kings thug's clothes -----------------------------------------
# Laid out as they'd look stripped off a body and dropped on the floor.

def mirror_outline(right):
    """A symmetric outline from its right half, listed bottom to top at x >= 0."""
    left = [(-x, y) for x, y in reversed(right) if x > 1e-6]
    return list(right) + left


def build_kings_rag(paths):
    rng = random.Random(3)
    red = cloth("KingsRed", paths["weave"], 30.0, (0.2, 0.012, 0.009), (0.05, 0.003, 0.003), grime=0.6, blood=0.6, bump=0.35, seed=2.0)
    parts = []
    # The band, still in the loop it was tied in, slumped and creased.
    prof = [(0.085, 0.0)] + [(0.085, 0.072 * i / 12) for i in range(1, 13)]

    def wrinkle(co, theta, t):
        r = 1.0 + 0.035 * math.sin(theta * 7 + t * 5) + 0.02 * math.sin(theta * 13 - t * 9) + 0.03 * t * math.sin(theta * 3)
        co.x *= r
        co.y *= r * 0.72
        # Sags lower at the front where nothing holds it up.
        co.z *= 0.75 + 0.25 * (0.5 + 0.5 * math.sin(theta))
        return co
    band = lathe("Band", prof, 160, deform=wrinkle)
    sol = band.modifiers.new("Thick", "SOLIDIFY")
    sol.thickness = 0.003
    assign(band, red)
    parts.append(band)
    # The knot at the back, and the two ends trailing on the floor.
    knot = blob("Knot", [((0.0, 0.074, 0.034), (0.022, 0.016, 0.02)), ((0.016, 0.08, 0.024), (0.016, 0.013, 0.014)), ((-0.016, 0.079, 0.04), (0.014, 0.014, 0.013))], 0.0015)
    assign(knot, red)
    parts.append(knot)
    for side, length in ((-1.0, 0.12), (1.0, 0.1)):
        def flop(x, y, side=side, length=length):
            # Rises into the knot at one end, rucked and twisted along the floor.
            lift = 0.03 * max(0.0, -x / (length / 2)) ** 3
            return lift + 0.004 * math.sin(x * 80 + side * 2) + 0.006 * y / 0.017 * math.sin(x * 25)
        tail = grid_sheet("Tail", length, 0.03, 60, 12, flop, 0.0025)
        a = math.radians(90 + side * 30)
        tail.location = (side * 0.012 + math.cos(a) * length * 0.5, 0.08 + math.sin(a) * length * 0.5, 0.002)
        tail.rotation_euler = (0, 0, a)
        assign(tail, red)
        parts.append(tail)
    pivot = bpy.data.objects.new("RagPivot", None)
    bpy.context.scene.collection.objects.link(pivot)
    for part in parts:
        part.parent = pivot
    pivot.rotation_euler = (0, 0, math.radians(-25))
    return parts, dict(azimuth=0, elevation=40)


def build_stained_sweater(paths):
    knit_mat = cloth("Knit", paths["knit"], 8.0, (0.15, 0.045, 0.03), (0.025, 0.008, 0.006), grime=0.7, blood=0.9, bump=0.9, seed=5.0)
    rib_mat = cloth("Rib", paths["knit"], 13.0, (0.1, 0.03, 0.02), (0.018, 0.006, 0.004), grime=0.7, blood=0.5, bump=0.9, seed=8.0)
    outline = mirror_outline([(0.0, -0.31), (0.24, -0.31), (0.25, 0.12), (0.36, -0.13), (0.445, -0.085), (0.27, 0.30), (0.1, 0.345), (0.055, 0.305), (0.0, 0.285)])

    def folds(x, y):
        # A couple of long drapes across the body, and the sleeves rucked up.
        z = 0.016 * math.sin(x * 9 + y * 4) + 0.01 * math.sin(y * 17 - x * 3) + 0.012 * math.sin(x * 23 - y * 11)
        if abs(x) > 0.25:
            z += 0.014 * math.sin(y * 30 + x * 10) + 0.01
        return z
    body = outline_slab("Sweater", outline, 0.028, 0.006)
    crumple(body, folds, 0.024, 0.07, 1.0)
    parts = [body]
    # Ribbed hem, cuffs and collar.
    hem = outline_slab("Hem", [(-0.245, -0.37), (0.245, -0.37), (0.245, -0.305), (-0.245, -0.305)], 0.026, 0.006)
    crumple(hem, folds, 0.016, 0.07, 1.0)
    parts.append(hem)
    for sx in (-1.0, 1.0):
        c1, c2 = Vector((0.36 * sx, -0.13)), Vector((0.445 * sx, -0.085))
        d = Vector((0.145 * sx, -0.31)).normalized() * 0.05
        quad = [tuple(c1 - d * 0.1), tuple(c2 - d * 0.1), tuple(c2 + d), tuple(c1 + d)]
        cuff = outline_slab("Cuff", quad, 0.026, 0.005)
        crumple(cuff, folds, 0.016, 0.07, 1.0)
        parts.append(cuff)
    assign(body, knit_mat)
    for part in parts[1:]:
        assign(part, rib_mat)
    neck_z = surface_z(body, 0.0, 0.25)
    ring = [(0.072 + 0.02 * math.cos(a / 16 * math.tau), 0.02 * math.sin(a / 16 * math.tau)) for a in range(17)]
    collar = lathe("Collar", ring, 96)
    collar.scale = (1.0, 0.52, 0.65)
    collar.location = (0.0, 0.29, neck_z - 0.008)
    assign(collar, rib_mat)
    parts.append(collar)
    for part in parts:
        if part.type == "MESH" and part is not collar:
            soften(part, 4, 1)
    pivot = bpy.data.objects.new("SweaterPivot", None)
    bpy.context.scene.collection.objects.link(pivot)
    for part in parts:
        part.parent = pivot
    pivot.rotation_euler = (0, 0, math.radians(-8))
    return parts, dict(azimuth=0, elevation=58)


def build_knuckle_wraps(paths):
    wrap = cloth("Wrap", paths["weave"], 26.0, (0.36, 0.31, 0.23), (0.1, 0.085, 0.06), grime=0.85, blood=1.0, bump=0.5, seed=11.0)
    parts = []
    # A wrap rolled back up, its loose end trailing off across the floor.
    prof = [(0.009, -0.026), (0.03, -0.026), (0.033, -0.023), (0.033, 0.023), (0.03, 0.026), (0.009, 0.026), (0.009, -0.026)]
    roll = lathe("Roll", prof, 96, radial=lambda theta, z: 1.0 + 0.07 * (theta / math.tau) + 0.006 * math.sin(z * 900))
    roll.rotation_euler = (math.radians(90), 0, 0)
    roll.location = (0.0, 0.0, 0.035)
    assign(roll, wrap)
    parts.append(roll)

    def ripple(x, y):
        return 0.004 * math.sin(x * 45) ** 2 + 0.003 * math.sin(x * 23 + y * 40)
    tail = grid_sheet("Tail", 0.24, 0.048, 90, 14, ripple, 0.0022)
    tail.location = (0.135, -0.004, 0.0015)
    tail.rotation_euler = (0, 0, math.radians(-12))
    assign(tail, wrap)
    parts.append(tail)
    # The other one still in the shape of the hand it came off.
    band_prof = [(0.046, 0.0)] + [(0.046, 0.05 * i / 10) for i in range(1, 11)]

    def hand(co, theta, t):
        r = 1.0 + 0.05 * math.sin(theta * 5 + t * 4) + 0.03 * math.sin(theta * 11)
        co.x *= r * 1.25
        co.y *= r * 0.75
        co.z += 0.006 * math.sin(theta * 3)
        return co
    loop = lathe("Loop", band_prof, 128, deform=hand)
    sol = loop.modifiers.new("Thick", "SOLIDIFY")
    sol.thickness = 0.006
    loop.location = (0.02, -0.12, 0.0)
    loop.rotation_euler = (math.radians(6), 0, math.radians(30))
    assign(loop, wrap)
    parts.append(loop)
    pivot = bpy.data.objects.new("WrapsPivot", None)
    bpy.context.scene.collection.objects.link(pivot)
    for part in parts:
        part.parent = pivot
    pivot.rotation_euler = (0, 0, math.radians(15))
    return parts, dict(azimuth=0, elevation=42)


def build_patched_trousers(paths):
    denim = cloth("Trousers", paths["twill"], 16.0, (0.085, 0.087, 0.1), (0.018, 0.018, 0.022), grime=0.8, blood=0.3, bump=0.5, rotate=0.4, seed=17.0)
    band_mat = cloth("Waistband", paths["twill"], 16.0, (0.06, 0.06, 0.07), (0.012, 0.012, 0.014), grime=0.8, bump=0.5, rotate=0.4, seed=19.0)
    canvas = cloth("Canvas", paths["weave"], 14.0, (0.2, 0.13, 0.06), (0.05, 0.03, 0.012), grime=0.7, bump=0.8, seed=23.0)
    red_patch = cloth("RedPatch", paths["weave"], 14.0, (0.2, 0.015, 0.01), (0.05, 0.004, 0.003), grime=0.7, bump=0.8, seed=29.0)
    thread = Mat("Thread").set(Base_Color=(0.16, 0.13, 0.08, 1), Roughness=0.8).mat
    outline = [(-0.25, -0.52), (-0.06, -0.52), (0.0, 0.06), (0.06, -0.52), (0.25, -0.52), (0.215, 0.2), (0.205, 0.40), (-0.205, 0.40), (-0.215, 0.2)]

    def folds(x, y):
        z = 0.01 * math.sin(y * 14 + x * 6)
        # Knees bagged out, cuffs rucked.
        z += 0.012 * math.exp(-((y + 0.2) / 0.08) ** 2)
        if y < -0.43:
            z += 0.008 * math.sin(x * 60)
        return z
    legs = outline_slab("Trousers", outline, 0.024, 0.006)
    crumple(legs, folds, 0.012, 0.08, 4.0)
    assign(legs, denim)
    band = outline_slab("Waistband", [(-0.21, 0.395), (0.21, 0.395), (0.21, 0.46), (-0.21, 0.46)], 0.03, 0.005)
    crumple(band, folds, 0.012, 0.08, 4.0)
    assign(band, band_mat)
    parts = [legs, band]
    # Patches over the knees and a seat-side tear, cross-stitched on.
    for (cx, cy, w, h, ang, mat) in ((-0.15, -0.21, 0.11, 0.1, 8, canvas), (0.155, -0.12, 0.09, 0.12, -14, red_patch), (0.13, 0.27, 0.07, 0.06, 20, canvas)):
        a = math.radians(ang)
        corners = []
        for px, py in ((-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)):
            corners.append((cx + px * math.cos(a) - py * math.sin(a), cy + px * math.sin(a) + py * math.cos(a)))
        patch = outline_slab("Patch", corners, 0.003, 0.003)
        for v in patch.data.vertices:
            v.co.z += surface_z(legs, v.co.x, v.co.y)
        assign(patch, mat)
        parts.append(patch)
        inset = [(cx + (x - cx) * 0.9, cy + (y - cy) * 0.9) for x, y in corners]
        pts = [(x, y, surface_z(legs, x, y) + 0.003) for x, y in inset]
        parts += stitches("Stitch", pts, 0.011, 0.009, thread)
    # Fly seam and belt loops.
    fly = [(0.012, 0.395 - 0.25 * i / 6 + 0.02 * (i / 6) ** 2) for i in range(7)]
    parts.append(tube("Fly", [(x, y, surface_z(legs, x, y) - 0.0005) for x, y in fly], 0.0012, thread))
    for x in (-0.17, -0.06, 0.06, 0.17):
        loop = box("BeltLoop", (0.012, 0.07, 0.004), 0.0015, 2, (x, 0.43, surface_z(band, x, 0.43) + 0.002))
        assign(loop, band_mat)
        parts.append(loop)
    for part in (legs, band):
        soften(part, 4, 1)
    pivot = bpy.data.objects.new("TrousersPivot", None)
    bpy.context.scene.collection.objects.link(pivot)
    for part in parts:
        part.parent = pivot
    pivot.rotation_euler = (0, 0, math.radians(-10))
    return parts, dict(azimuth=0, elevation=60)


def build_scrap_pauldron(paths):
    rng = random.Random(9)
    plate_mat = painted_metal("KingsPaint", (0.16, 0.014, 0.01), 0.7, 0.55, 12.0)
    lame_mat = rust_metal("HullSteel", (0.4, 0.37, 0.34), 0.55, 14.0, 0.4, 0.003)
    dents = [(0.03, 0.02, 0.03, 0.008), (-0.05, -0.03, 0.025, 0.006), (0.07, -0.05, 0.02, 0.005)]

    def dome(x, y):
        z = 0.075 * max(0.0, 1 - (x / 0.15) ** 2) * max(0.0, 1 - (y / 0.14) ** 2) ** 0.6
        for dx, dy, r, depth in dents:
            z -= depth * math.exp(-((x - dx) ** 2 + (y - dy) ** 2) / r ** 2)
        # A crude ridge hammered down the middle.
        z += 0.006 * math.exp(-(x / 0.01) ** 2) * max(0.0, 1 - (y / 0.14) ** 2)
        return z
    plate = grid_sheet("Plate", 0.27, 0.22, 80, 64, dome, 0.003)
    assign(plate, plate_mat)
    parts = [plate]
    # Two narrower lames riveted below it, overlapping like a shell.
    for i, (y0, w) in enumerate(((-0.125, 0.25), (-0.17, 0.23))):
        def lame(x, y, w=w, i=i):
            return 0.045 * max(0.0, 1 - (x / (w * 0.55)) ** 2) - 0.012 * i + 0.003 * math.sin(x * 40 + i)
        l = grid_sheet("Lame", w, 0.06, 64, 16, lame, 0.0028)
        l.location = (0.0, y0, 0.008 - 0.006 * i)
        l.rotation_euler = (math.radians(-8), 0, math.radians(rng.uniform(-3, 3)))
        assign(l, lame_mat)
        parts.append(l)
    rivet_mat = rust_metal("Rivet", (0.55, 0.52, 0.48), 0.4, 200.0, 0.35)
    stud = [(0.0, 0.0), (0.006, 0.0), (0.0055, 0.002), (0.004, 0.0035), (0.0, 0.004)]
    for k in range(14):
        t = k / 13
        x = -0.12 + 0.24 * t
        for y in (0.095, -0.095):
            rv = lathe("Rivet", stud, 24)
            rv.location = (x, y, dome(x, y) + 0.0015)
            assign(rv, rivet_mat)
            parts.append(rv)
    # Leather strap and buckle, flopped out to one side.
    strap_mat = leather("Strap", (0.03, 0.016, 0.008), (0.12, 0.075, 0.045), 0.55, 0.15)
    data = bpy.data.curves.new("Strap", "CURVE")
    data.dimensions = "3D"
    data.extrude = 0.011
    data.bevel_depth = 0.0018
    spline = data.splines.new("NURBS")
    pts = [(-0.11, 0.05, 0.04), (-0.16, 0.06, 0.03), (-0.2, 0.03, 0.006), (-0.23, -0.04, 0.003), (-0.21, -0.12, 0.003), (-0.16, -0.18, 0.003)]
    spline.points.add(len(pts) - 1)
    for p_, co in zip(spline.points, pts):
        p_.co = (*co, 1.0)
        p_.tilt = math.radians(90)
    spline.use_endpoint_u = True
    spline.order_u = 3
    spline.resolution_u = 16
    strap = bpy.data.objects.new("Strap", data)
    bpy.context.scene.collection.objects.link(strap)
    data.materials.append(strap_mat)
    parts.append(strap)
    steel = rust_metal("Buckle", (0.5, 0.48, 0.45), 0.5, 80.0, 0.35)
    square = [(0.012, -0.0015), (0.016, -0.0015), (0.016, 0.0015), (0.012, 0.0015), (0.012, -0.0015)]
    buckle = lathe("Buckle", square, 4)
    buckle.data.polygons.foreach_set("use_smooth", [False] * len(buckle.data.polygons))
    buckle.location = (-0.155, -0.185, 0.004)
    buckle.rotation_euler = (0, 0, math.radians(40))
    buckle.scale = (1.2, 1.0, 1.0)
    assign(buckle, steel)
    parts.append(buckle)
    pivot = bpy.data.objects.new("PlatePivot", None)
    bpy.context.scene.collection.objects.link(pivot)
    for part in parts:
        part.parent = pivot
    pivot.rotation_euler = (0, 0, math.radians(18))
    return parts, dict(azimuth=0, elevation=44)


def sole_outline(n: int = 48):
    """A boot's footprint, heel at -x, toe at +x."""
    pts = []
    for i in range(n):
        t = i / n * math.tau
        x = 0.135 * math.cos(t)
        # Wider at the ball of the foot than at the heel; a rounded toe.
        widen = 0.042 + 0.012 * max(0.0, math.cos(t)) - 0.004 * max(0.0, math.cos(t)) ** 6
        pts.append((x + 0.005, widen * math.sin(t) + 0.004 * math.cos(t) * math.sin(t)))
    return pts


def make_boot(name: str, leather_mat, sole_mat, nail_mat, lace_mat):
    upper = blob(name + "Upper", [
        ((0.095, 0.0, 0.03), (0.042, 0.04, 0.026)),
        ((0.045, 0.0, 0.04), (0.05, 0.043, 0.036)),
        ((-0.01, 0.0, 0.06), (0.045, 0.041, 0.045)),
        ((-0.07, 0.0, 0.05), (0.045, 0.04, 0.045)),
        ((-0.05, 0.0, 0.11), (0.048, 0.041, 0.05)),
        ((-0.045, 0.0, 0.17), (0.045, 0.04, 0.05)),
    ], 0.0025)
    # Cut the top flat and hollow out the opening.
    cutter = box(name + "Top", (0.4, 0.4, 0.2), 0.0, 1, (0.0, 0.0, 0.31))
    hole = lathe(name + "Hole", [(0.0, 0.0), (0.03, 0.0), (0.03, 0.2), (0.0, 0.2)], 48)
    hole.scale = (1.15, 0.95, 1.0)
    hole.location = (-0.052, 0.0, 0.135)
    for c in (cutter, hole):
        mod = upper.modifiers.new("Cut", "BOOLEAN")
        mod.operation = "DIFFERENCE"
        mod.object = c
        mod.solver = "EXACT"
    bpy.context.view_layer.update()
    upper = bake(upper)
    for c in (cutter, hole):
        bpy.data.objects.remove(c)
    for poly in upper.data.polygons:
        poly.use_smooth = True
    assign(upper, leather_mat)
    sole = outline_slab(name + "Sole", sole_outline(), 0.02, 0.003)
    sm = sole.modifiers.new("Smooth", "SMOOTH")
    sm.iterations = 3
    for poly in sole.data.polygons:
        poly.use_smooth = True
    sole.location.z = -0.004
    assign(sole, sole_mat)
    heel = outline_slab(name + "Heel", [p for p in sole_outline() if p[0] < -0.04] + [(-0.04, -0.044), (-0.04, 0.044)][::-1], 0.016, 0.003)
    heel.location.z = -0.02
    assign(heel, sole_mat)
    parts = [upper, sole, heel]
    # Hobnails round the rim of the sole and down the middle.
    stud = [(0.0, 0.0), (0.0045, 0.0), (0.004, -0.0018), (0.0025, -0.003), (0.0, -0.0035)]
    spots = []
    for x, y in sole_outline(30):
        spots.append((x * 0.84, y * 0.74))
    for x in (-0.09, -0.06, 0.0, 0.04, 0.08):
        spots.append((x, 0.0))
    for x, y in spots:
        nail = lathe(name + "Nail", stud, 16)
        nail.location = (x, y, -0.02 if x < -0.04 else -0.004)
        assign(nail, nail_mat)
        parts.append(nail)
    # Laces criss-crossing up the instep and the front of the shaft.
    eyelets = []
    for i in range(7):
        t = i / 6
        x = 0.055 - 0.065 * t
        z_top = 0.2 * t
        for y in (-0.019, 0.019):
            if t < 0.45:
                z = surface_z(upper, x, y)
                eyelets.append((x, y, z))
            else:
                z = 0.08 + 0.11 * (t - 0.45) / 0.55
                hit, loc, _n, _i = upper.ray_cast(Vector((0.3, y, z)), Vector((-1, 0, 0)))
                eyelets.append((loc.x if hit else x, y, z))
    for i in range(0, len(eyelets) - 2, 2):
        l0, r0, l1, r1 = eyelets[i], eyelets[i + 1], eyelets[i + 2], eyelets[i + 3]
        for a, b in ((l0, r1), (r0, l1)):
            mid = ((a[0] + b[0]) / 2 + 0.003, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2 + 0.003)
            parts.append(tube(name + "Lace", [a, mid, b], 0.002, lace_mat))
    # Loose ends of the lace at the top.
    top_l, top_r = eyelets[-2], eyelets[-1]
    parts.append(tube(name + "LaceEnd", [top_l, (top_l[0] + 0.012, top_l[1] - 0.012, top_l[2] - 0.004), (top_l[0] + 0.02, top_l[1] - 0.02, top_l[2] - 0.04)], 0.002, lace_mat))
    parts.append(tube(name + "LaceEnd", [top_r, (top_r[0] + 0.014, top_r[1] + 0.01, top_r[2] - 0.006), (top_r[0] + 0.022, top_r[1] + 0.016, top_r[2] - 0.05)], 0.002, lace_mat))
    pivot = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(pivot)
    for part in parts:
        part.parent = pivot
    return pivot, parts


def build_hobnail_boots(paths):
    leather_mat = leather("BootLeather", (0.03, 0.017, 0.009), (0.13, 0.08, 0.045))
    sole_mat = leather("BootSole", (0.012, 0.01, 0.008), (0.06, 0.05, 0.04), 0.6)
    nail_mat = rust_metal("Hobnail", (0.62, 0.6, 0.56), 0.35, 300.0, 0.3)
    lace_mat = Mat("Lace").set(Base_Color=(0.025, 0.018, 0.012, 1), Roughness=0.8).mat
    standing, parts_a = make_boot("BootA", leather_mat, sole_mat, nail_mat, lace_mat)
    standing.location = (0.0, 0.08, 0.036)
    standing.rotation_euler = (0, 0, math.radians(-30))
    # The other one fallen on its side, showing the studs on its sole.
    lying, parts_b = make_boot("BootB", leather_mat, sole_mat, nail_mat, lace_mat)
    lying.rotation_euler = (math.radians(-80), 0, math.radians(200))
    lying.location = (0.02, -0.08, 0.05)
    return parts_a + parts_b, dict(azimuth=-10, elevation=34)


BUILDERS = {
    "canned_food": build_canned_food,
    "water": build_water,
    "medkit": build_medkit,
    "scrap": build_scrap,
    "straw_hat": build_straw_hat,
    "kings_rag": build_kings_rag,
    "stained_sweater": build_stained_sweater,
    "knuckle_wraps": build_knuckle_wraps,
    "patched_trousers": build_patched_trousers,
    "scrap_pauldron": build_scrap_pauldron,
    "hobnail_boots": build_hobnail_boots,
}


def render(item_id: str, paths) -> str:
    reset()
    objects, view = BUILDERS[item_id](paths)
    bpy.context.view_layer.update()
    frame_camera(objects, view["azimuth"], view["elevation"])
    cam = bpy.context.scene.camera
    rig_lights(cam.data.ortho_scale * 1.6)
    os.makedirs(RAW, exist_ok=True)
    out = os.path.join(RAW, item_id + ".png")
    bpy.context.scene.render.filepath = out
    bpy.ops.render.render(write_still=True)
    return out


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    ids = args or list(BUILDERS)
    tex = textures.make_all(TEX)
    for item in ids:
        print("rendered", render(item, tex))
