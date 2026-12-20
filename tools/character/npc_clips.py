"""NPC clips: standing idles (straight, arms crossed, hands on hips, hands
behind back, weight on one leg) and a calmer walk, authored on player.glb's
rig and exported as clips only (assets/characters/npc_clips.glb).
python npc_clips.py -- player.glb out.glb [preview_dir]"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector, Quaternion, Matrix

args = sys.argv[sys.argv.index("--") + 1:]
src, out = args[0], args[1]
preview = args[2] if len(args) > 2 else ""
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
bpy.context.view_layer.objects.active = arm
scene = bpy.context.scene
scene.render.fps = 30
ORDER = [b.name for b in arm.data.bones]  # parents come first

# Character faces -Y, left is +X, up is +Z (Blender coords of the import).
def V(x, y, z):
    return Vector((x, y, z)).normalized()

def mirror(d):
    return Vector((-d.x, d.y, d.z))

def reset():
    for pb in arm.pose.bones:
        pb.rotation_mode = 'QUATERNION'
        pb.rotation_quaternion = Quaternion()
        pb.location = Vector()
    bpy.context.view_layer.update()

def aim(name, target):
    """Turns bone `name` (in world space) so it points along `target`, with the
    smallest turn from where its parents left it, which keeps its twist."""
    pb = arm.pose.bones[name]
    bpy.context.view_layer.update()
    m = arm.matrix_world @ pb.matrix
    head = m.translation.copy()
    cur = (m.to_3x3() @ Vector((0, 1, 0))).normalized()
    q = cur.rotation_difference(target.normalized())
    new = Matrix.Translation(head) @ (q.to_matrix() @ m.to_3x3()).to_4x4()
    pb.matrix = arm.matrix_world.inverted() @ new
    bpy.context.view_layer.update()

def curl(side, amount):
    """Relaxed, half-closed fingers."""
    for f in ("index", "middle", "ring", "pinky"):
        for i, k in ((1, 0.6), (2, 1.0), (3, 0.8)):
            pb = arm.pose.bones[f"{f}_0{i}_{side}"]
            pb.rotation_quaternion = Quaternion(Vector((1, 0, 0)), amount * k)
    pb = arm.pose.bones[f"thumb_02_{side}"]
    pb.rotation_quaternion = Quaternion(Vector((1, 0, 0)), amount * 0.4)
    bpy.context.view_layer.update()

def pose(spec):
    """spec: {bone: direction (left side; "_r" mirrors unless given)} plus
    "hips": (x shift, drop), "curl": finger bend."""
    reset()
    hips = spec.get("hips")
    if hips:
        arm.pose.bones["pelvis"].matrix = Matrix.Translation((hips[0], 0, -hips[1])) @ arm.pose.bones["pelvis"].matrix
        bpy.context.view_layer.update()
    for name in ORDER:
        if name in spec:
            aim(name, spec[name])
        elif name.endswith("_r") and name[:-2] + "_l" in spec and name not in spec.get("no_mirror", ()):
            aim(name, mirror(spec[name[:-2] + "_l"]))
    c = spec.get("curl", 0.35)
    curl("l", c); curl("r", c)

def key(frame):
    for pb in arm.pose.bones:
        pb.keyframe_insert("rotation_quaternion", frame=frame)
        pb.keyframe_insert("location", frame=frame)

# Shared standing body: straight back, head up, legs from rest.
STAND = {"spine_01": V(0, 0.02, 1), "spine_02": V(0, 0.0, 1), "spine_03": V(0, -0.02, 1),
         "neck_01": V(0, -0.12, 1), "head": V(0, -0.02, 1),
         "thigh_l": V(0.06, 0.0, -1), "calf_l": V(0.03, 0.03, -1), "foot_l": V(0.08, -1, -0.45)}

def with_(base, **kw):
    d = dict(base); d.update({k: v for k, v in kw.items()}); return d

POSES = {
    "Idle_Stand": with_(STAND, clavicle_l=V(1, 0.05, -0.12), upperarm_l=V(0.14, 0.04, -1), lowerarm_l=V(0.06, -0.14, -1),
                        hand_l=V(0.02, -0.08, -1)),
    "Idle_Arms_Crossed": with_(STAND, clavicle_l=V(1, -0.05, -0.05), upperarm_l=V(0.22, -0.35, -1), lowerarm_l=V(-1, -0.42, 0.12),
                               hand_l=V(-0.6, 0.35, 0.2), upperarm_r=V(-0.25, -0.5, -1), lowerarm_r=V(1, -0.5, 0.25),
                               hand_r=V(0.5, 0.4, 0.3), curl=0.9),
    "Idle_Hands_On_Hips": with_(STAND, clavicle_l=V(1, 0.0, -0.05), upperarm_l=V(0.7, 0.25, -0.75), lowerarm_l=V(-0.75, -0.2, -0.75),
                                hand_l=V(-0.35, 0.25, -1), curl=0.7),
    "Idle_Hands_Behind": with_(STAND, clavicle_l=V(1, 0.08, -0.1), upperarm_l=V(0.16, 0.3, -1), lowerarm_l=V(-0.9, 0.22, -0.2),
                               hand_l=V(-1, 0.0, -0.25), curl=0.6),
    "Idle_Weight_Shift": with_(STAND, hips=(0.035, 0.015), spine_01=V(-0.05, 0.02, 1), spine_03=V(-0.06, -0.02, 1), neck_01=V(0.02, -0.12, 1),
                               thigh_l=V(-0.02, 0.0, -1), calf_l=V(0.0, 0.02, -1),
                               thigh_r=V(-0.02, -0.12, -1), calf_r=V(-0.1, 0.12, -1), foot_r=V(-0.25, -1, -0.4),
                               clavicle_l=V(1, 0.05, -0.12), upperarm_l=V(0.16, 0.05, -1), lowerarm_l=V(0.06, -0.12, -1), hand_l=V(0.02, -0.08, -1),
                               upperarm_r=V(-0.12, 0.02, -1), lowerarm_r=V(-0.05, -0.18, -1), hand_r=V(-0.02, -0.1, -1),
                               no_mirror=("thigh_r", "calf_r", "foot_r")),
}

def breathe(spec, amount):
    """The same pose with the chest up a touch and the head turned a little."""
    d = dict(spec)
    d["spine_03"] = (spec["spine_03"] + Vector((0, 0.03 * amount, 0))).normalized()
    d["head"] = (spec["head"] + Vector((0.04 * amount, 0, 0))).normalized()
    return d

clips = []
for name, spec in POSES.items():
    act = bpy.data.actions.new(name)
    arm.animation_data_create(); arm.animation_data.action = act
    for frame, amt in ((1, 0.0), (60, 1.0), (120, -0.6), (180, 0.0)):
        pose(breathe(spec, amt)); key(frame)
    clips.append(act)
    if preview:
        pose(spec)
        for view, rot in (("front", 0.0), ("side", math.pi / 2)):
            pass

# Calmer walk: less arm swing, less forward lean, smaller head bob.
walk = bpy.data.actions["Walk"].copy(); walk.name = "Walk_Calm"
CALM = {"clavicle": (0.4, 0.5), "upperarm": (0.35, 0.6), "lowerarm": (0.45, 0.6), "hand": (0.6, 0.3),
        "spine": (0.7, 0.7), "neck": (0.5, 0.7), "head": (0.4, 0.7), "pelvis": (0.8, 0.4)}
def fcurves(action):
    if hasattr(action, "fcurves") and len(action.fcurves):
        return list(action.fcurves)
    out = []
    for layer in getattr(action, "layers", []):
        for strip in layer.strips:
            for bag in strip.channelbags:
                out.extend(bag.fcurves)
    return out
groups = {}
for fc in fcurves(walk):
    if fc.data_path.endswith("rotation_quaternion"):
        bone = fc.data_path.split('"')[1]
        groups.setdefault(bone, [None] * 4)[fc.array_index] = fc
# Loose hands instead of fists.
FINGER_BEND = {"01": 0.6, "02": 1.0, "03": 0.8}
for bone, fcs in groups.items():
    if bone.split("_")[0] in ("index", "middle", "ring", "pinky") and None not in fcs:
        q = Quaternion(Vector((1, 0, 0)), 0.35 * FINGER_BEND[bone.split("_")[1]])
        for c in range(4):
            for kp in fcs[c].keyframe_points:
                kp.co[1] = kp.handle_left[1] = kp.handle_right[1] = q[c]
for bone, fcs in groups.items():
    rule = next((v for k, v in CALM.items() if bone.startswith(k)), None)
    if rule is None or None in fcs:
        continue
    keep, ease = rule
    n = len(fcs[0].keyframe_points)
    qs = [Quaternion([fcs[c].keyframe_points[i].co[1] for c in range(4)]) for i in range(n)]
    mean = Quaternion((0, 0, 0, 0))
    for q in qs:
        mean = Quaternion([a + (b if q.dot(qs[0]) >= 0 else -b) for a, b in zip(mean, q)])
    mean.normalize()
    target_mean = Quaternion().slerp(mean, 1.0 - ease)
    for i, q in enumerate(qs):
        dev = mean.rotation_difference(q)
        dev = Quaternion().slerp(dev, keep)
        nq = target_mean @ dev
        for c in range(4):
            fcs[c].keyframe_points[i].co[1] = nq[c]
            fcs[c].keyframe_points[i].handle_left[1] = nq[c]
            fcs[c].keyframe_points[i].handle_right[1] = nq[c]
clips.append(walk)

# Export only the new clips on the armature.
for o in list(bpy.data.objects):
    if o is not arm:
        bpy.data.objects.remove(o, do_unlink=True)
for a in list(bpy.data.actions):
    if a not in clips:
        bpy.data.actions.remove(a)
for a in clips:
    a.use_fake_user = True
arm.animation_data.action = clips[0]
arm.select_set(True)
bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', export_animations=True, export_animation_mode='ACTIONS',
                          export_force_sampling=True, export_skins=True, export_yup=True, use_selection=True)
print("EXPORTED", [a.name for a in clips])
