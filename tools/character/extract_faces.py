"""Sparse face-shape deltas for the in-game survivor mesh.
Writes /tmp/faceshapes/shapes.json (+ shapes.bin): for each mesh, rest positions
and per-shape sparse deltas, all in glTF (Y-up) coordinates."""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common, bpy, json, os, copy
import numpy as np
from bl_ext.user_default.mpfb.services.humanservice import HumanService
from bl_ext.user_default.mpfb.services.targetservice import TargetService
from bl_ext.user_default.mpfb.services.assetservice import AssetService
from bl_ext.user_default.mpfb.entities.clothes.mhclo import Mhclo
from bl_ext.user_default.mpfb.entities.objectproperties import GeneralObjectProperties


TARGETS = "/root/.config/blender/5.3/extensions/user_default/mpfb/data/targets"
HEAD_SHAPES = ["head-oval", "head-round", "head-square", "head-rectangular", "head-triangular", "head-invertedtriangular", "head-diamond"]
# Bipolar features: (incr target, decr target, max amount). "l-/r-" pairs are mirrored.
FEATURES = [
    ("cheek-bones-incr", "cheek-bones-decr", 0.8, True), ("cheek-volume-incr", "cheek-volume-decr", 0.7, True),
    ("chin-width-incr", "chin-width-decr", 0.7, False), ("chin-prominent-incr", "chin-prominent-decr", 0.6, False),
    ("chin-height-incr", "chin-height-decr", 0.5, False), ("nose-scale-horiz-incr", "nose-scale-horiz-decr", 0.6, False),
    ("nose-scale-vert-incr", "nose-scale-vert-decr", 0.6, False), ("nose-curve-convex", "nose-curve-concave", 0.6, False),
    ("nose-hump-incr", "nose-hump-decr", 0.6, False), ("nose-flaring-incr", "nose-flaring-decr", 0.5, False),
    ("nose-point-width-incr", "nose-point-width-decr", 0.5, False), ("mouth-scale-horiz-incr", "mouth-scale-horiz-decr", 0.5, False),
    ("mouth-upperlip-volume-incr", "mouth-upperlip-volume-decr", 0.5, False), ("mouth-lowerlip-volume-incr", "mouth-lowerlip-volume-decr", 0.5, False),
    ("mouth-angles-up", "mouth-angles-down", 0.5, False), ("eye-scale-incr", "eye-scale-decr", 0.4, True),
    ("eye-bag-incr", "eye-bag-decr", 0.8, True), ("eyebrows-trans-up", "eyebrows-trans-down", 0.6, False),
    ("eyebrows-angle-up", "eyebrows-angle-down", 0.5, False), ("ear-scale-incr", "ear-scale-decr", 0.5, True),
    ("ear-flap-incr", "ear-flap-decr", 0.6, True), ("forehead-nubian-incr", "forehead-nubian-decr", 0.5, False),
    ("head-fat-incr", "head-fat-decr", 0.6, False), ("neck-scale-horiz-incr", "neck-scale-horiz-decr", 0.6, False),
]


def target_exists(name):
    group = name.split("-")[0] if not name.startswith(("l-", "r-")) else name.split("-")[1]
    for folder in os.listdir(TARGETS):
        if os.path.exists(os.path.join(TARGETS, folder, name + ".target.gz")):
            return True
    return False


ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = ARGS[0] if ARGS else "/tmp/faceshapes/"
# --wardrobe wardrobe.json: also fit these clothes, give them face shapes, and
# save the human to OUT/wardrobe.blend for wardrobe.py.
WARDROBE = json.load(open(ARGS[ARGS.index("--wardrobe") + 1]))["items"] if "--wardrobe" in ARGS else {}
os.makedirs(OUT, exist_ok=True)
cfg = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "survivor.json")))

def build(phen_over=None, proxies=True):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    info = HumanService._create_default_human_info_dict()
    info.update(copy.deepcopy(cfg["info"])); info["clothes"] = []
    info["phenotype"].update(copy.deepcopy(cfg["phenotype"]))
    if phen_over: info["phenotype"].update(phen_over)
    if not proxies:
        for k in ("eyes", "eyebrows", "eyelashes", "teeth", "tongue", "hair"): info[k] = ""
    s = HumanService.get_default_deserialization_settings(); s["subdiv_levels"] = 0
    HumanService.deserialize_from_dict(info, s)
    return next(o for o in bpy.data.objects if o.name.endswith(".body"))

def mixed(body):
    k = body.shape_key_add(name="mixnow", from_mix=True)
    a = np.empty(len(k.data) * 3, np.float32); k.data.foreach_get("co", a)
    body.shape_key_remove(k)
    return a.reshape(-1, 3)

# --- Bodies: whole builds, not just heads. Each is a rebuilt human, given as
# phenotype settings plus finer body targets, and any mix of them that adds up
# to no more than 1 is a believable man. A different build also moves the
# joints, but every clip, grip and piece of gear is made for the survivor's
# skeleton, so the joints' own movement is taken out again: what's left is the
# flesh, sitting round the same bones.
def arms_and_legs(**amounts):
    """Limb targets come one to a side."""
    return {f"{side}-{name.replace('_', '-')}": amount for side in "lr" for name, amount in amounts.items()}


BODIES = {
    "body-bruiser": ({"muscle": 1.0, "weight": 0.95}, {
        "torso-vshape-incr": 0.6, "torso-muscle-pectoral-incr": 0.8, "torso-muscle-dorsi-incr": 0.9, "measure-neck-circ-incr": 0.6,
        **arms_and_legs(upperarm_shoulder_muscle_incr=0.8, upperarm_muscle_incr=0.7, lowerarm_muscle_incr=0.5, upperleg_muscle_incr=0.5, lowerleg_muscle_incr=0.4)}),
    "body-cut": ({"muscle": 1.0, "weight": 0.4}, {
        "torso-vshape-incr": 0.4, "torso-muscle-pectoral-incr": 0.5, "torso-muscle-dorsi-incr": 0.3, **arms_and_legs(upperarm_shoulder_muscle_incr=0.4, upperarm_muscle_incr=0.3)}),
    "body-heavy": ({"muscle": 0.45, "weight": 1.0}, {
        "stomach-tone-decr": 0.8, "stomach-pregnant-incr": 0.45, "measure-waist-circ-incr": 0.35, "neck-double-incr": 0.7, "head-fat-incr": 0.35, "buttocks-volume-incr": 0.3,
        **arms_and_legs(upperarm_fat_incr=0.5, lowerarm_fat_incr=0.3, upperleg_fat_incr=0.4)}),
    "body-wiry": ({"muscle": 0.62, "weight": 0.0}, {
        "head-fat-decr": 0.3, "measure-neck-circ-decr": 0.3, "measure-waist-circ-decr": 0.25, **arms_and_legs(upperarm_fat_decr=0.5, lowerarm_fat_decr=0.3, upperleg_fat_decr=0.5)}),
    "body-slight": ({"muscle": 0.05, "weight": 0.2}, {"measure-neck-circ-decr": 0.4, **arms_and_legs(upperarm_muscle_decr=0.5, lowerarm_muscle_decr=0.4)}),
    "body-old": ({"age": 1.0, "muscle": 0.3, "weight": 0.5}, {"stomach-tone-decr": 0.7, "stomach-pregnant-incr": 0.12, "torso-muscle-pectoral-decr": 0.4, **arms_and_legs(upperarm_muscle_decr=0.4)}),
}


# MakeHuman's thinnest is only slim, so these go on past it.
PUSH = {"body-wiry": 1.45, "body-slight": 1.25}


def joints():
    arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
    return {b.name: (np.array(b.head_local), np.array(b.tail_local)) for b in arm.data.bones}


def bone_weights(body, bones):
    names = {g.index: g.name for g in body.vertex_groups if g.name in bones}
    w = {n: np.zeros(len(body.data.vertices), np.float32) for n in names.values()}
    for v in body.data.vertices:
        for g in v.groups:
            if g.group in names:
                w[names[g.group]][v.index] = g.weight
    return w


def without_joints(move, rest, was, now, weights):
    """`move` without the part of it that's bones moving: each bone carries
    its flesh by its head's move at one end and its tail's at the other."""
    carried = np.zeros_like(move); total = np.zeros(len(move), np.float32)
    for name, w in weights.items():
        (h0, t0), (h1, t1) = was[name], now[name]
        axis = t0 - h0
        t = np.clip(((rest - h0) @ axis) / max(axis @ axis, 1e-9), 0, 1)[:, None]
        carried += w[:, None] * ((h1 - h0) * (1 - t) + (t1 - t0) * t)
        total += w
    return move - carried / np.maximum(total, 1e-6)[:, None]


def vertex_normals(me, co):
    me.calc_loop_triangles()
    tri = np.empty(len(me.loop_triangles) * 3, np.int32); me.loop_triangles.foreach_get("vertices", tri); tri = tri.reshape(-1, 3)
    face = np.cross(co[tri[:, 1]] - co[tri[:, 0]], co[tri[:, 2]] - co[tri[:, 0]])
    out = np.zeros_like(co)
    for k in range(3):
        np.add.at(out, tri[:, k], face)
    return out / np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-12)


def gl(a):  # Blender Z-up -> glTF Y-up
    return np.stack([a[:, 0], a[:, 2], -a[:, 1]], 1)

# Race and age deltas from rebuilt humans, kept to the head.
base_pos = mixed(build(proxies=False))
macro = {}
for name, over in [("race-african", {"race": {"african": 1.0, "asian": 0.0, "caucasian": 0.0}}),
                   ("race-asian", {"race": {"african": 0.0, "asian": 1.0, "caucasian": 0.0}}),
                   ("race-caucasian", {"race": {"african": 0.0, "asian": 0.0, "caucasian": 1.0}}),
                   ("age-old", {"age": 1.0}), ("age-young", {"age": 0.4})]:
    macro[name] = mixed(build(over, proxies=False)) - base_pos
    print("macro", name, np.abs(macro[name]).max())

base_body = build(proxies=False)
base_joints = joints()
base_weights = bone_weights(base_body, base_joints)
base_normals = vertex_normals(base_body.data, base_pos)
bodies = {}; body_normals = {}
for name, (over, extras) in BODIES.items():
    made = build(over, proxies=False)
    for target, weight in extras.items():
        TargetService.load_target(made, TargetService.target_full_path(target), weight=weight, name="x_" + target)
    now = joints()  # from the phenotype; the finer targets hardly move them
    bodies[name] = without_joints(mixed(made) - base_pos, base_pos, base_joints, now, base_weights) * PUSH.get(name, 1.0)
    body_normals[name] = vertex_normals(made.data, base_pos + bodies[name]) - base_normals
    print("body", name, "max", np.abs(bodies[name]).max().round(3))

body = build()
if WARDROBE:
    from bl_ext.user_default.mpfb.services.humanservice import HumanService as HS
    for item, spec in WARDROBE.items():
        asset = spec.get("asset", item)  # several items can be cut from one asset
        path = AssetService.find_asset_absolute_path(f"{asset}/{asset}.mhclo", spec.get("from", "clothes"))
        HS.add_mhclo_asset(path, body, asset_type="Hair" if spec.get("from") == "hair" else "Clothes", subdiv_levels=0, material_type="MAKESKIN")
        if asset != item:
            made = next(o for o in bpy.data.objects if o.type == 'MESH' and o.name.split(".", 1)[-1] == asset)
            made.name = made.name.split(".", 1)[0] + "." + item
        print("fitted", item)
pos = mixed(body)
z = pos[:, 2]
head_mask = np.clip((z - 1.42) / 0.12, 0, 1)[:, None]  # fades out down the neck
names = [n for n in ["head-age-incr"] + HEAD_SHAPES]
for incr, decr, top, mirrored in FEATURES:
    for n in (incr, decr):
        for nn in ([f"l-{n}", f"r-{n}"] if mirrored else [n]):
            if target_exists(nn): names.append(nn)
top = z > 1.62
deltas = {}
for k, v in macro.items():
    v = v - v[top].mean(0)  # drop the head's overall move (height change), keep its shape
    deltas[k] = v * head_mask
    print(k, "shape max", np.abs(deltas[k]).max())
basis = np.empty(len(pos) * 3, np.float32); body.data.shape_keys.key_blocks[0].data.foreach_get("co", basis); basis = basis.reshape(-1, 3)
for n in names:
    path = TargetService.target_full_path(n)
    k = TargetService.load_target(body, path, weight=1.0, name="x_" + n)
    a = np.empty(len(k.data) * 3, np.float32); k.data.foreach_get("co", a)
    deltas[n] = a.reshape(-1, 3) - basis
    body.shape_key_remove(k)
# Mirrored pairs become one shape.
for incr, decr, top, mirrored in FEATURES:
    if mirrored:
        for n in (incr, decr):
            if f"l-{n}" in deltas and f"r-{n}" in deltas:
                deltas[n] = deltas.pop(f"l-{n}") + deltas.pop(f"r-{n}")

deltas.update(bodies)
meshes = {"body": (pos, deltas, None, None)}
for o in bpy.data.objects:
    if o.type != 'MESH' or o == body: continue
    src = GeneralObjectProperties.get_value("asset_source", entity_reference=o)
    otype = str(__import__("bl_ext.user_default.mpfb.services.objectservice", fromlist=["x"]).ObjectService.get_object_type(o)).lower()
    m = Mhclo(); m.load(AssetService.find_asset_absolute_path(src, otype))
    n = len(o.data.vertices)
    idx = np.array([m.verts[i]["verts"] for i in range(n)]); w = np.array([m.verts[i]["weights"] for i in range(n)], np.float32)
    co = np.empty(n * 3, np.float32); o.data.vertices.foreach_get("co", co)
    pd = {k: (d[idx] * w[..., None]).sum(1) for k, d in deltas.items()}
    meshes[o.name.split(".", 1)[1]] = (co.reshape(-1, 3), pd, idx, w)

header = {}; blob = bytearray()
def put(a, dt):
    off = len(blob); blob.extend(np.ascontiguousarray(a, dt).tobytes()); return off
for mname, (p, dd, ref_idx, ref_w) in meshes.items():
    e = {"count": len(p), "pos": put(gl(p), np.float32), "shapes": {}}
    if ref_idx is not None:
        # How each vertex follows the body (MPFB's fitting): 3 body vertices
        # and weights. The game can rebuild any face from these instead.
        e["ref"] = {"idx": put(ref_idx.astype(np.int32), np.int32), "w": put(ref_w, np.float32)}
    for k, d in dd.items():
        sel = np.nonzero(np.abs(d).max(1) > 2e-5)[0]
        if len(sel) == 0: continue
        e["shapes"][k] = {"n": int(len(sel)), "idx": put(sel, np.int32), "d": put(gl(d[sel]), np.float32)}
        if k in body_normals:
            # Bodies change enough that the light has to change with them.
            dn = body_normals[k] if ref_idx is None else (body_normals[k][ref_idx] * ref_w[..., None]).sum(1)
            e["shapes"][k]["dn"] = put(gl(dn[sel]), np.float32)
    header[mname] = e
    print(mname, len(p), {k: v["n"] for k, v in e["shapes"].items()} if mname != "body" else len(e["shapes"]))
json.dump(header, open(os.path.join(OUT, "shapes.json"), "w"))
open(os.path.join(OUT, "shapes.bin"), "wb").write(blob)
print("bytes", len(blob))
if WARDROBE:
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "wardrobe.blend"))
