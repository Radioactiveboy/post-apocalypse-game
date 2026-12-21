"""NPC-only poses, exported as clips only (assets/characters/npc_clips.glb).

Everyday standing and walking is motion capture (mocap_clips.py). These two
have no good take there:

- Idle_Hands_Behind is posed here on player.glb's rig, breathing slowly.
- Idle_Arms_Crossed is Idle_FoldArms_Loop from Quaternius' hand-animated
  Universal Animation Library 2 (CC0), retargeted with retarget.py onto our
  own standing legs and back.

python npc_clips.py -- player.glb UAL2_Standard.glb out.glb"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector, Quaternion, Matrix

args = sys.argv[sys.argv.index("--") + 1:]
src, ual2, out = args[:3]
preview = ""
import retarget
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
    "Idle_Hands_Behind": with_(STAND, clavicle_l=V(1, 0.06, -0.36), upperarm_l=V(0.12, 0.3, -1), lowerarm_l=V(-0.9, 0.22, -0.2),
                               hand_l=V(-1, 0.0, -0.25), curl=0.6),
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

def fcurves(action):
    if hasattr(action, "fcurves") and len(action.fcurves):
        return list(action.fcurves)
    out = []
    for layer in getattr(action, "layers", []):
        for strip in layer.strips:
            for bag in strip.channelbags:
                out.extend(bag.fcurves)
    return out

def bone_curves(action):
    """{bone: {"rotation_quaternion": [4 fcurves], "location": [3 fcurves]}}"""
    groups = {}
    for fc in fcurves(action):
        bone = fc.data_path.split('"')[1]
        prop = fc.data_path.rsplit(".", 1)[1]
        groups.setdefault(bone, {}).setdefault(prop, {})[fc.array_index] = fc
    return groups

def hold(curves, values):
    """Sets every key of these fcurves to fixed values."""
    for i, v in enumerate(values):
        if i in curves:
            for kp in curves[i].keyframe_points:
                kp.co[1] = kp.handle_left[1] = kp.handle_right[1] = v

LEGS = ("pelvis", "thigh", "calf", "foot", "ball")
def stand_on(action, spec, also=()):
    """Puts a retargeted clip's upper body on our own standing legs. `also`
    names more bones to hold in the standing pose."""
    pose(spec)
    stance = {pb.name: (pb.rotation_quaternion.copy(), pb.location.copy()) for pb in arm.pose.bones}
    for bone, props in bone_curves(action).items():
        if bone.startswith(LEGS) or bone in also:
            if "rotation_quaternion" in props:
                hold(props["rotation_quaternion"], stance[bone][0])
            if "location" in props:
                hold(props["location"], stance[bone][1])

# Arms crossed: UAL2's hand-animated fold, on our standing legs.
s2 = retarget.import_source(ual2)
fold = retarget.retarget(arm, s2, "Idle_FoldArms_Loop", "Idle_Arms_Crossed", True)
bpy.data.objects.remove(s2, do_unlink=True)
# The source leans back at the hips to balance the fold; on straight legs that
# turns into a stoop, so the back, neck and head stay in the standing pose.
stand_on(fold, STAND, also=("spine_01", "spine_02", "spine_03", "neck_01", "head"))
clips.append(fold)

# Export only the new clips on the armature.
for o in list(bpy.data.objects):
    if o is not arm:
        bpy.data.objects.remove(o, do_unlink=True)
for a in list(bpy.data.actions):
    if a not in clips:
        bpy.data.actions.remove(a)
for o in list(bpy.data.objects):
    if o is not arm:
        bpy.data.objects.remove(o, do_unlink=True)
for a in clips:
    a.use_fake_user = True
arm.animation_data.action = clips[0]
arm.select_set(True)
bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', export_animations=True, export_animation_mode='ACTIONS',
                          export_force_sampling=True, export_skins=True, export_yup=True, use_selection=True)
print("EXPORTED", [a.name for a in clips])
