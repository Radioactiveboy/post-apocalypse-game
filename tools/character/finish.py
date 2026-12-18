import bpy, math, sys
from mathutils import Quaternion, Vector, Matrix
args = sys.argv[sys.argv.index("--")+1:]
src, out_blend, out_glb = args
bpy.ops.wm.open_mainfile(filepath=src)
TEX = {"male_worksuit01_diffuse": "/tmp/character-build/tex/survivor_outfit_diffuse.png",
       "shoes06_diffuse": "/tmp/character-build/tex/survivor_boots_diffuse.png"}
ALPHA_PARTS = ("short02", "eyebrow", "eyelashes")

# --- Materials: plain Principled BSDF with direct texture links (exports cleanly to glTF).
for mat in bpy.data.materials:
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
    diffuse = next((n for n in nt.nodes if n.type == 'TEX_IMAGE' and n.name.lower().startswith("diffuse")), None)
    if diffuse:
        key = bpy.path.basename(diffuse.image.filepath).rsplit(".", 1)[0]
        if key in TEX:
            img = bpy.data.images.load(TEX[key]); diffuse.image = img
        nt.links.new(diffuse.outputs["Color"], bsdf.inputs["Base Color"])
    for n in list(nt.nodes):
        if n.name in ("aoMix", "diffuseIntensity", "AlphaMapTexture"):
            nt.nodes.remove(n)
    alpha_in = bsdf.inputs["Alpha"]
    if any(p in mat.name for p in ALPHA_PARTS) and diffuse:
        nt.links.new(diffuse.outputs["Alpha"], alpha_in)
    else:
        for l in list(alpha_in.links): nt.links.remove(l)
        alpha_in.default_value = 1.0
    bsdf.inputs["Roughness"].default_value = 0.85 if "body" not in mat.name else 0.55
    if "high-poly" in mat.name: bsdf.inputs["Roughness"].default_value = 0.1
    bsdf.inputs["Metallic"].default_value = 0.0

# --- Animations on the game_engine rig, authored with sine curves.
arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
bones = arm.data.bones
FPS = 30
bpy.context.scene.render.fps = FPS
for pb in arm.pose.bones: pb.rotation_mode = 'QUATERNION'

def deg(x): return math.radians(x)
def rest_q(name): return bones[name].matrix_local.to_quaternion()
def to_local(name, q_arm):
    r = rest_q(name)
    return r.inverted() @ q_arm @ r
def bone_dir(name):
    b = bones[name]; return (b.tail_local - b.head_local).normalized()

def side_sign(side): return 1 if bones["upperarm_" + side].head_local.x > 0 else -1
def lower_q(side, out):
    d = bone_dir("upperarm_" + side)
    target = Vector((side_sign(side) * math.sin(deg(out)), 0.0, -math.cos(deg(out))))
    return d.rotation_difference(target)
def upperarm(side, swing, out=0.0):
    return Quaternion((1, 0, 0), deg(swing)) @ lower_q(side, 9 + out)
def elbow(side, bend, up_q):
    up_dir = up_q @ bone_dir("upperarm_" + side)
    hinge = up_dir.cross(Vector((0, 1, 0))).normalized()
    target = Quaternion(hinge, -deg(bend)) @ up_dir
    current = up_q @ bone_dir("lowerarm_" + side)
    return up_q.inverted() @ current.rotation_difference(target) @ up_q
def X(a): return Quaternion((1, 0, 0), deg(a))
def Z(a): return Quaternion((0, 0, 1), deg(a))
def Y(a): return Quaternion((0, 1, 0), deg(a))

def key_pose(frame, pose, pelvis_z=0.0):
    for name, q in pose.items():
        pb = arm.pose.bones[name]
        pb.rotation_quaternion = to_local(name, q)
        pb.keyframe_insert("rotation_quaternion", frame=frame)
    pb = arm.pose.bones["pelvis"]
    pb.location = bones["pelvis"].matrix_local.to_3x3().inverted() @ Vector((0, 0, pelvis_z))
    pb.keyframe_insert("location", frame=frame)

def new_action(name):
    for pb in arm.pose.bones:
        pb.rotation_quaternion = (1, 0, 0, 0); pb.location = (0, 0, 0)
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    arm.animation_data_create(); arm.animation_data.action = act
    return act

def cycle(name, period, fn, cyclic=True):
    act = new_action(name)
    frames = round(period * FPS)
    for f in range(frames + 1):
        phase = 2 * math.pi * f / frames
        pose, z = fn(phase)
        key_pose(f + 1, pose, z)
    act.frame_range = (1, frames + 1)
    return act

def idle(p):
    b = math.sin(p)
    return ({
        "pelvis": Z(1.5 * b), "spine_01": X(0.8 * b), "spine_02": X(0.8 * b), "spine_03": X(-1.0 * b),
        "neck_01": X(-1.0 * b), "head": Z(-1.5 * b) @ X(2),
        "upperarm_l": (ul := upperarm("l", 2 * b, 0)), "upperarm_r": (ur := upperarm("r", 2 * b, 0)),
        "lowerarm_l": elbow("l", 12 + 2 * b, ul), "lowerarm_r": elbow("r", 12 + 2 * b, ur),
        "thigh_l": X(0), "thigh_r": X(0), "calf_l": X(2), "calf_r": X(2),
    }, 0.005 * b)

def gait(amp_thigh, knee_base, knee_swing, arm_swing, elbow_bend, lean, twist, bob, thigh_bias=0.0):
    def fn(p):
        s, c = math.sin(p), math.cos(p)
        sr, cr = math.sin(p + math.pi), math.cos(p + math.pi)
        return ({
            "pelvis": Z(twist * s),
            "spine_01": X(lean * 0.4), "spine_02": X(lean * 0.3) @ Z(-twist * 0.5 * s), "spine_03": X(lean * 0.3) @ Z(-twist * 0.8 * s),
            "neck_01": X(-lean * 0.5), "head": X(-lean * 0.3) @ Z(twist * 0.3 * s),
            "thigh_l": X(-amp_thigh * s - thigh_bias), "thigh_r": X(-amp_thigh * sr - thigh_bias),
            "calf_l": X(knee_base + knee_swing * max(0.0, c)), "calf_r": X(knee_base + knee_swing * max(0.0, cr)),
            "foot_l": X(-8 * s), "foot_r": X(-8 * sr),
            "upperarm_l": (ul := upperarm("l", arm_swing * s, 3)), "upperarm_r": (ur := upperarm("r", arm_swing * sr, 3)),
            "lowerarm_l": elbow("l", elbow_bend + 15 * max(0.0, -s), ul), "lowerarm_r": elbow("r", elbow_bend + 15 * max(0.0, -sr), ur),
        }, -bob * abs(math.sin(p)) + bob * 0.5)
    return fn

def jump(p):
    return ({
        "spine_01": X(6), "spine_02": X(4), "neck_01": X(-4),
        "thigh_l": X(-45), "thigh_r": X(-20), "calf_l": X(70), "calf_r": X(45),
        "foot_l": X(15), "foot_r": X(10),
        "upperarm_l": (ul := upperarm("l", -30, 20)), "upperarm_r": (ur := upperarm("r", -15, 20)),
        "lowerarm_l": elbow("l", 45, ul), "lowerarm_r": elbow("r", 35, ur),
    }, 0.0)

cycle("Idle", 3.0, idle)
cycle("Walk", 1.0, gait(24, 4, 40, 18, 14, 3, 5, 0.03))
cycle("Run", 0.66, gait(32, 18, 80, 30, 75, 12, 8, 0.06, thigh_bias=10))
cycle("Jump", 0.5, jump)
arm.animation_data.action = bpy.data.actions["Idle"]
bpy.context.scene.frame_set(1)
bpy.ops.wm.save_as_mainfile(filepath=out_blend)

# --- Export
for o in bpy.data.objects: o.select_set(True)
bpy.ops.export_scene.gltf(filepath=out_glb, export_format='GLB', export_apply=True,
    export_animations=True, export_animation_mode='ACTIONS', export_force_sampling=True,
    export_morph=False, export_skins=True, export_yup=True, export_image_format='JPEG',
    export_jpeg_quality=88)
print("EXPORTED")
