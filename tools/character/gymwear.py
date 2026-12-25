"""Exports the gym kit and head coverings in gymwear.json as one .glb on the
survivor's rig, cutting singlets, shorts and the like out of whole MakeHuman
clothes, plus their see-through prints (stripes, crowns, numbers) and
wardrobe_hides.json (the body vertices each item covers).
Run extract_faces.py -- OUT --wardrobe gymwear.json first, then:
/tmp/bpyvenv/bin/python gymwear.py -- OUT/wardrobe.blend gymwear.json OUT/gymwear.glb OUT/wardrobe_hides.json TEX_DIR PRINT_DIR"""
import os, sys, json, subprocess
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common, bpy, bmesh  # noqa: E401
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

src, cfg_path, out_glb, out_hides, tex_dir, print_dir = sys.argv[sys.argv.index("--") + 1:]
items = json.load(open(cfg_path))["items"]
HERE = os.path.dirname(os.path.abspath(__file__))
for folder in (tex_dir, print_dir):
    os.makedirs(folder, exist_ok=True)


# --- Cuts: each says how far inside the finished shape a point is (metres,
# negative is cut off). Rest pose, Blender axes: x across, -y forward, z up.
def smooth(a, b, v):
    t = min(max((v - a) / (b - a), 0.0), 1.0)
    return t * t * (3 - 2 * t)


def armhole(p, strap, foot):
    """Inside of an armhole that leaves `strap` of shoulder and bottoms out at height `foot`."""
    width = strap + (0.215 - strap) * (1.0 - smooth(foot, foot + 0.13, p.z))
    if p.z < foot:
        width = min(width + (foot - p.z) * 2.0, 0.3)  # not as far as the forearms
    return width - abs(p.x)


def neckline(p, half, front, back):
    drop = back + (front - back) * smooth(0.02, -0.07, p.y)
    return (((p.x / half) ** 2 + ((p.z - 1.6) / drop) ** 2) ** 0.5 - 1.0) * half


def ragged(p):
    return 0.004 * np.sin(p.y * 210.0 + p.z * 90.0) + 0.003 * np.sin(p.z * 330.0 + p.y * 60.0)


def opening(p, height, half, tall):
    """Outside a hole in the front of a mask."""
    if p.y > -0.06:
        return 1.0
    return (((p.x / half) ** 2 + ((p.z - height) / tall) ** 2) ** 0.5 - 1.0) * tall


CUTS = {
    "singlet": lambda p: min(armhole(p, 0.158, 1.31), neckline(p, 0.1, 0.15, 0.07)),
    "stringer": lambda p: min(armhole(p, 0.143, 1.22), neckline(p, 0.088, 0.2, 0.13)),
    "cutoff": lambda p: armhole(p, 0.168, 1.33) + 0.5 * ragged(p),
    "upper": None,
    "face": lambda p: opening(p, 1.712, 0.05, 0.062),
    "eyes": lambda p: opening(p, 1.747, 0.056, 0.019),
    "shorts": lambda p: p.z - 0.6,
}


def cut(o, name):
    bm = bmesh.new()
    bm.from_mesh(o.data)
    if name in ("upper", "cutoff"):  # the shirt off a shirt and jeans in one mesh
        seen, legs = set(), []
        for v in bm.verts:
            if v in seen:
                continue
            stack, part = [v], []
            seen.add(v)
            while stack:
                a = stack.pop()
                part.append(a)
                for e in a.link_edges:
                    b = e.other_vert(a)
                    if b not in seen:
                        seen.add(b)
                        stack.append(b)
            if max(a.co.z for a in part) < 1.3:
                legs += part
        bmesh.ops.delete(bm, geom=legs, context='VERTS')
    field = CUTS[name]
    if field:
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
        value = {v: field(v.co) for v in bm.verts}
        edge = []
        for e in bm.edges[:]:
            a, b = e.verts
            fa, fb = value[a], value[b]
            if (fa > 0) == (fb > 0):
                continue
            t = min(max(fa / (fa - fb), 0.02), 0.98)
            _, v = bmesh.utils.edge_split(e, a, t)
            value[v] = 0.0
            edge.append(v)
        bmesh.ops.connect_verts(bm, verts=edge)
        gone = [f for f in bm.faces if sum(value[v] for v in f.verts) < 0]
        bmesh.ops.delete(bm, geom=gone, context='FACES')
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
    bm.to_mesh(o.data)
    bm.free()
    o.data.update()


def at_fork(p):
    """Between the legs, where the nearest skin might be either thigh."""
    return abs(p.x) < 0.075 and 0.76 < p.z < 0.93


def ease(o, where, times):
    """Smooths the cloth there: out go the snags and folds through itself."""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-6)
    verts = [v for v in bm.verts if where(v.co) and not v.is_boundary]
    for _ in range(times):
        bmesh.ops.smooth_vert(bm, verts=verts, factor=0.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.to_mesh(o.data)
    bm.free()
    o.data.update()


def lift(o, skin, gap, under=None):
    """Moves the item's cloth out till it's `gap` clear of the skin and of
    whatever else is worn `under` it."""
    for v in o.data.vertices:
        if at_fork(v.co) and not under:
            continue
        at, normal, _, distance = skin.find_nearest(v.co)
        if at is None or distance > 0.06:
            continue
        need, reach = gap, 0.0
        while under:
            hit = under.ray_cast(at + normal * (reach + 0.0005), normal, 0.05 - reach)[0]
            if hit is None:
                break
            reach = (hit - at).dot(normal)
            need = reach + 0.012
            if reach > 0.045:
                break
        out = (v.co - at).dot(normal)
        if out < need:
            v.co += normal * (need - out)
    o.data.update()


def bake(o, path, size):
    """Where on the body each texel of the item's texture is, and points along its open edges."""
    me = o.data
    me.calc_loop_triangles()
    uv = me.uv_layers.active.data
    pos = np.full((size, size, 3), np.nan, np.float32)
    for tri in me.loop_triangles:
        p = np.array([me.vertices[v].co for v in tri.vertices], np.float32)
        t = np.array([uv[l].uv for l in tri.loops], np.float32)
        t = np.stack([t[:, 0] % 1.0001, 1.0 - t[:, 1] % 1.0001], 1) * size
        x0, y0 = np.floor(t.min(0)).astype(int).clip(0, size - 1)
        x1, y1 = np.ceil(t.max(0)).astype(int).clip(0, size - 1)
        ys, xs = np.mgrid[y0:y1 + 1, x0:x1 + 1]
        a, b, c = t
        den = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(den) < 1e-9:
            continue
        qx, qy = xs + 0.5, ys + 0.5
        l0 = ((b[1] - c[1]) * (qx - c[0]) + (c[0] - b[0]) * (qy - c[1])) / den
        l1 = ((c[1] - a[1]) * (qx - c[0]) + (a[0] - c[0]) * (qy - c[1])) / den
        l2 = 1 - l0 - l1
        inside = (l0 >= -0.02) & (l1 >= -0.02) & (l2 >= -0.02)
        val = l0[..., None] * p[0] + l1[..., None] * p[1] + l2[..., None] * p[2]
        pos[ys[inside], xs[inside]] = val[inside]
    rim = []
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-5)
    for e in bm.edges:
        if e.is_boundary:
            a, b = e.verts[0].co, e.verts[1].co
            n = max(int((a - b).length / 0.003), 1)
            rim += [a.lerp(b, k / n)[:] for k in range(n + 1)]
    bm.free()
    np.savez(path, pos=pos, rim=np.array(rim or [[9, 9, 9]], np.float32))


bpy.ops.wm.open_mainfile(filepath=src)
arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
body = next(o for o in bpy.data.objects if o.name.endswith(".body"))
keep = {}
for o in list(bpy.data.objects):
    name = o.name.split(".", 1)[-1]
    if o.type == 'MESH' and name in items:
        keep[name] = o
    elif o not in (arm, body):
        bpy.data.objects.remove(o, do_unlink=True)

key = body.shape_key_add(name="fitnow", from_mix=True)
bco = [Vector(d.co) for d in key.data]
body.shape_key_remove(key)
body.data.update()
bnorm = [v.normal.copy() for v in body.data.vertices]
beside = [[] for _ in bco]
for e in body.data.edges:
    a, b = e.vertices
    beside[a].append(b)
    beside[b].append(a)

# MakeHuman's body proper; the rest of the mesh is helpers for fitting clothes.
BODY_VERTS = 13380
skin = BVHTree.FromPolygons(bco, [p.vertices[:] for p in body.data.polygons if max(p.vertices) < BODY_VERTS])
# Wool lies flat over the ears, so fit it to a head without any.
EARS = {i for i, p in enumerate(bco) if i < BODY_VERTS and abs(p.x) > 0.071 and 1.69 < p.z < 1.8 and -0.085 < p.y < 0.03}
earless = BVHTree.FromPolygons(bco, [p.vertices[:] for p in body.data.polygons if max(p.vertices) < BODY_VERTS and not EARS & set(p.vertices)])
FORK = {i for i, p in enumerate(bco) if i < BODY_VERTS and abs(p.x) < 0.11 and 0.8 < p.z < 0.96}
hides = {}
# What shirts have to hang outside: these, and the joggers once they're done.
legwear = [[], []]


def add_legwear(o):
    base = len(legwear[0])
    legwear[0].extend(o.matrix_world @ v.co for v in o.data.vertices)
    legwear[1].extend([base + i for i in p.vertices] for p in o.data.polygons)


before = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, "../../assets/characters/wardrobe.glb"))
for o in set(bpy.data.objects) - before:
    if o.type == 'MESH' and any(k in o.name for k in ("cortu_cargo_pants", "toigo_wool_pants")):
        add_legwear(o)
for o in set(bpy.data.objects) - before:
    bpy.data.objects.remove(o, do_unlink=True)
trousers = None
# Trousers first: shirts hang outside them.
for name, o in sorted(keep.items(), key=lambda entry: items[entry[0]]["slot"] != "legs"):
    spec = items[name]
    if spec.get("cut"):
        cut(o, spec["cut"])
    if spec["slot"] in ("top", "legs") or spec["paint"] == "knit":
        for _ in range(3):
            lift(o, earless if spec["paint"] == "knit" else skin, 0.011 if spec["paint"] == "knit" else 0.006, trousers if spec["slot"] == "top" else None)
    if spec["slot"] == "legs":
        ease(o, at_fork, 12)
    bm = bmesh.new()
    bm.from_mesh(o.data)
    tree = BVHTree.FromBMesh(bm)
    if name == "joggers":
        add_legwear(o)
        trousers = BVHTree.FromPolygons(*legwear)
    bm.free()
    covered = set()
    for i, (p, n) in enumerate(zip(bco, bnorm)):
        if n.length > 0.5 and tree.ray_cast(p + n * 0.001, n, 0.06)[0] is not None:
            covered.add(i)
    # The game drops every triangle that touches a hidden vertex, so stop a
    # ring or two short of the item's edge or there'd be gaps in the skin.
    # Further on one with no sleeves: you can see in when he raises an arm.
    for _ in range(5 if name == "cutoff_sweatshirt" else 2 if spec["slot"] in ("top", "legs") else 1):
        covered = {i for i in covered if all(k in covered for k in beside[i])}
    if spec["slot"] == "legs":
        covered |= FORK
    if spec["paint"] == "knit":
        covered |= EARS
    hides[name] = sorted(covered)

    small = spec["slot"] in ("head", "feet")
    where = os.path.join(tex_dir, name)
    bake(o, where + ".npz", 512 if small else 1024)
    old = next(n.image for n in o.active_material.node_tree.nodes if n.type == 'TEX_IMAGE' and n.name.lower().startswith("diffuse"))
    subprocess.run([sys.executable, os.path.join(HERE, "gymwear_tex.py"), name, spec["paint"], where + ".npz", bpy.path.abspath(old.filepath),
                    where + ".jpg", print_dir], check=True)
    mat = bpy.data.materials.new("survivor." + name)
    mat.use_nodes = True
    mat.use_backface_culling = False
    bsdf = next(n for n in mat.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    tex = mat.node_tree.nodes.new('ShaderNodeTexImage')
    tex.image = bpy.data.images.load(where + ".jpg")
    mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    plate = spec["paint"] == "plate"
    bsdf.inputs["Roughness"].default_value = 0.55 if plate else 0.88
    bsdf.inputs["Metallic"].default_value = 0.55 if plate else 0.0
    o.data.materials.clear()
    o.data.materials.append(mat)
    o.data.name = o.name = "survivor." + name
    for f in o.data.polygons:
        f.use_smooth = not plate
    print("ITEM", name, len(o.data.vertices), "hides", len(hides[name]))

json.dump(hides, open(out_hides, "w"))
bpy.data.objects.remove(body, do_unlink=True)
for o in bpy.data.objects:
    o.select_set(True)
bpy.ops.export_scene.gltf(filepath=out_glb, export_format='GLB', export_apply=True, export_animations=False,
    export_morph=False, export_skins=True, export_yup=True, export_image_format='AUTO')
print("EXPORTED", os.path.getsize(out_glb))
