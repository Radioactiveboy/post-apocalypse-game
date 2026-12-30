"""What moves when the survivor's face does: sparse deltas for blinking, gaze,
feelings and speech, for the skin, eyes, brows, lashes, teeth and tongue.
Writes OUT/expressions.json (+ .bin) in glTF (Y-up) coordinates, for
bake_expressions.gd.

/tmp/bpyvenv/bin/python extract_expressions.py -- /tmp/expressions/ PACKS_DIR

PACKS_DIR holds MakeHuman's CC0 "functional" packs, unzipped: faceunits01
(52 ARKit-style face shapes) and visemes02 (mouth shapes for speech), both by
Mika Suominen."""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common, bpy, json, copy, glob
import numpy as np
from bl_ext.user_default.mpfb.services.humanservice import HumanService
from bl_ext.user_default.mpfb.services.assetservice import AssetService
from bl_ext.user_default.mpfb.services.objectservice import ObjectService
from bl_ext.user_default.mpfb.entities.clothes.mhclo import Mhclo
from bl_ext.user_default.mpfb.entities.objectproperties import GeneralObjectProperties

OUT, PACKS = sys.argv[sys.argv.index("--") + 1:][:2]
os.makedirs(OUT, exist_ok=True)
HERE = os.path.dirname(os.path.abspath(__file__))


def both(name, amount=1.0):
    return {name + "Left": amount, name + "Right": amount}


# The game's shapes, each a mix of the packs' targets.
SHAPES = {
    "blink": both("eyeBlink"),
    "blink_half": {},  # filled in below: keeps half-shut lids outside the eyeball
    "squint": {**both("eyeSquint"), **both("cheekSquint", 0.6)},
    "wide": both("eyeWide"),
    "look_up": both("eyeLookUp"),
    "look_down": both("eyeLookDown"),
    "look_left": {"eyeLookOutLeft": 1.0, "eyeLookInRight": 1.0},
    "look_right": {"eyeLookInLeft": 1.0, "eyeLookOutRight": 1.0},
    "brow_down": both("browDown"),
    "brow_in": {"browInnerUp": 1.0},
    "brow_out": both("browOuterUp"),
    "sneer": both("noseSneer"),
    "jaw": {"jawOpen": 1.0},
    "smile": both("mouthSmile"),
    "smirk": {"mouthSmileLeft": 1.0, "mouthDimpleLeft": 0.5},
    "frown": both("mouthFrown"),
    "stretch": both("mouthStretch"),
    "bare": {**both("mouthUpperUp"), **both("mouthLowerDown")},
    "press": both("mouthPress"),
    **{"say_" + v: {"viseme_" + v: 1.0} for v in ["aa", "E", "I", "O", "U", "PP", "FF", "SS", "CH", "DD"]},
}
GAZE = {"look_up": (0, -1), "look_down": (0, 1), "look_left": (1, 0), "look_right": (-1, 0)}
# How far each eye turns at a full look_*; the lids' own targets are made for about this.
GAZE_ANGLE = np.radians(25.0)

cfg = json.load(open(os.path.join(HERE, "survivor.json")))
bpy.ops.wm.read_factory_settings(use_empty=True)
info = HumanService._create_default_human_info_dict()
info.update(copy.deepcopy(cfg["info"])); info["clothes"] = []
info["phenotype"].update(copy.deepcopy(cfg["phenotype"]))
settings = HumanService.get_default_deserialization_settings(); settings["subdiv_levels"] = 0
HumanService.deserialize_from_dict(info, settings)
body = next(o for o in bpy.data.objects if o.name.endswith(".body"))
key = body.shape_key_add(name="mixnow", from_mix=True)
pos = np.empty(len(key.data) * 3, np.float32); key.data.foreach_get("co", pos); pos = pos.reshape(-1, 3)


def target(name):
    """A pack's target as moves in Blender's axes, in metres."""
    path = glob.glob(os.path.join(PACKS, "**", name + ".target"), recursive=True)[0]
    move = np.zeros_like(pos)
    for line in open(path):
        part = line.split()
        if len(part) == 4 and part[0].isdigit():
            x, y, z = map(float, part[1:])
            move[int(part[0])] = (x * 0.1, -z * 0.1, y * 0.1)
    return move


def normals(co):
    me = body.data
    me.calc_loop_triangles()
    tri = np.empty(len(me.loop_triangles) * 3, np.int32); me.loop_triangles.foreach_get("vertices", tri); tri = tri.reshape(-1, 3)
    tri = tri[(tri < 13380).all(1)]
    face = np.cross(co[tri[:, 1]] - co[tri[:, 0]], co[tri[:, 2]] - co[tri[:, 0]])
    out = np.zeros_like(co)
    for k in range(3):
        np.add.at(out, tri[:, k], face)
    return out / np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-12)


moves = {name: sum((target(t) * w for t, w in mix.items()), np.zeros_like(pos)) for name, mix in SHAPES.items()}

# The eyeballs, from the eyes' own mesh: it's one mesh for the two of them.
eyes = next(o for o in bpy.data.objects if o.type == 'MESH' and o.name.endswith("high-poly"))
ball = np.empty(len(eyes.data.vertices) * 3, np.float32); eyes.data.vertices.foreach_get("co", ball); ball = ball.reshape(-1, 3)
centres = []
for side in (1, -1):
    p = ball[ball[:, 0] * side > 0]
    # Least squares sphere.
    fit = np.linalg.lstsq(np.c_[2 * p, np.ones(len(p))], (p ** 2).sum(1), rcond=None)[0]
    centres.append((fit[:3], float(np.sqrt(fit[3] + fit[:3] @ fit[:3]))))
print("eyeballs", centres)

# Lids slide round the eyeball, but a blend goes straight: half way there
# they'd be inside it. This pushes them back out, most at half shut.
half = np.zeros_like(pos)
for (centre, radius), side in zip(centres, (1, -1)):
    lid = np.nonzero((np.abs(moves["blink"]).max(1) > 1e-4) & (pos[:, 0] * side > 0) & (np.arange(len(pos)) < 13380))[0]
    a = pos[lid] - centre; b = a + moves["blink"][lid]; mid = (a + b) / 2
    la, lb, lm = (np.linalg.norm(v, axis=1) for v in (a, b, mid))
    want = (la + lb) / 2
    near = np.clip((radius * 1.9 - la) / (radius * 0.6), 0, 1)
    half[lid] = mid / lm[:, None] * (np.maximum(want - lm, 0) * near)[:, None]
moves["blink_half"] = half
print("half-shut push, mm", np.linalg.norm(half, axis=1).max() * 1000)

base_normals = normals(pos)
turns = {name: normals(pos + d) - base_normals for name, d in moves.items()}


def gl(a):  # Blender Z-up -> glTF Y-up
    return np.stack([a[:, 0], a[:, 2], -a[:, 1]], 1)


header = {}; blob = bytearray()
def put(a, dt):
    off = len(blob); blob.extend(np.ascontiguousarray(a, dt).tobytes()); return off


def write(name, rest, shapes, turned=None):
    entry = {"count": len(rest), "pos": put(gl(rest), np.float32), "shapes": {}}
    for shape, d in shapes.items():
        chosen = np.nonzero(np.abs(d).max(1) > 5e-5)[0]
        if len(chosen) == 0: continue
        entry["shapes"][shape] = {"n": len(chosen), "idx": put(chosen, np.int32), "d": put(gl(d[chosen]), np.float32)}
        if turned is not None:
            entry["shapes"][shape]["dn"] = put(gl(turned[shape][chosen]), np.float32)
    header[name] = entry
    print(name, len(rest), {k: (v["n"], round(float(np.linalg.norm(shapes[k], axis=1).max() * 1000), 1)) for k, v in entry["shapes"].items()})


skin = {k: np.where((np.arange(len(pos)) < 13380)[:, None], d, 0) for k, d in moves.items()}
write("body", pos, skin, turns)
for o in bpy.data.objects:
    if o.type != 'MESH' or o == body: continue
    name = o.name.split(".", 1)[1]
    co = np.empty(len(o.data.vertices) * 3, np.float32); o.data.vertices.foreach_get("co", co); co = co.reshape(-1, 3)
    if o == eyes:
        look = {}; turned = {}
        for shape, (yaw, pitch) in GAZE.items():
            d = np.zeros_like(co); dn = np.zeros_like(co)
            for (centre, radius), side in zip(centres, (1, -1)):
                on = co[:, 0] * side > 0
                a, c, s = GAZE_ANGLE, np.cos(GAZE_ANGLE), np.sin(GAZE_ANGLE)
                # He faces -Y here: his left is +X.
                turn = np.array([[c, -yaw * s, 0], [yaw * s, c, 0], [0, 0, 1]]) if yaw else np.array([[1, 0, 0], [0, c, -pitch * s], [0, pitch * s, c]])
                r = co[on] - centre
                d[on] = r @ turn.T - r
                dn[on] = d[on] / radius
            look[shape] = d; turned[shape] = dn
        write(name, co, look, turned)
        header[name]["eyes"] = [[float(c) for c in gl(centre[None])[0]] + [radius] for centre, radius in centres]
        continue
    if name == "short02": continue
    kind = str(ObjectService.get_object_type(o)).lower()
    m = Mhclo(); m.load(AssetService.find_asset_absolute_path(GeneralObjectProperties.get_value("asset_source", entity_reference=o), kind))
    idx = np.array([m.verts[i]["verts"] for i in range(len(co))]); w = np.array([m.verts[i]["weights"] for i in range(len(co))], np.float32)
    write(name, co, {k: (d[idx] * w[..., None]).sum(1) for k, d in moves.items()})
json.dump(header, open(os.path.join(OUT, "expressions.json"), "w"))
open(os.path.join(OUT, "expressions.bin"), "wb").write(blob)
print("bytes", len(blob))
