"""Adds everyday life to assets/characters/npc_clips.glb: personal walks, and
sitting, leaning, eating, cooking, mending, praying and talking, all from real
motion capture. See mocap.py for how a take becomes a clip, and mocap_clips.py
for where the takes come from (both libraries are downloaded as needed).

python npc_motion.py -- player.glb CMU_DIR npc_clips.glb out.glb [only=Name,Name]

Clips already in npc_clips.glb that aren't being made (the poses from
npc_clips.py, or all but the ones named with only=) are carried over as they are. Prints each walk's ground
speed, which goes in CharacterModel.MOTION_SPEEDS.
"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Quaternion, Vector
import mocap
import mocap_clips

# How far behind where they stand the hips end up on a seat, and against a
# wall (m). NpcRoutine puts people that far in front of benches and walls.
SEAT_BACK = 0.47
WALL_BACK = 0.2


def _x(degrees):
	return Quaternion((1, 0, 0), math.radians(degrees))


def turn(clip, degrees, *joints):
	"""Tips joints forwards (+) or back (-) by a fixed amount."""
	for j in joints:
		clip.rot[j] = [_x(degrees) @ q for q in clip.rot[j]]


def aim(clip, joint, child, direction):
	"""Points a joint at `direction` on average (x to their left, y behind, z
	up), leaving its small movements in."""
	rest = clip.take.tpose_rot[joint].inverted() @ (clip.take.tpose_pos[child] - clip.take.tpose_pos[joint])
	mean = Vector()
	for q in clip.rot[joint]:
		mean += q @ rest
	swing = mean.rotation_difference(Vector(direction))
	clip.rot[joint] = [swing @ q for q in clip.rot[joint]]


def wall(clip, foot_up=False):
	"""Leans a standing clip back against a wall, perhaps with a foot on it."""
	turn(clip, -13.0, "LeftUpLeg", "LeftLeg", "RightUpLeg", "RightLeg")
	turn(clip, -7.0, "Hips", "LowerBack", "Spine", "Spine1", *[s + j for s in ("Left", "Right") for j in ("Shoulder", "Arm", "ForeArm", "Hand")])
	if foot_up:
		turn(clip, -30.0, "RightUpLeg")
		turn(clip, 64.0, "RightLeg")
		turn(clip, 50.0, "RightFoot", "RightToeBase")


def flat_feet(clip):
	"""Sets the soles level on average (CMU's actors' shoes sat at all angles)."""
	for s in ("Left", "Right"):
		rest = clip.take.tpose_pos[s + "ToeBase"] - clip.take.tpose_pos[s + "Foot"]
		for joint in (s + "Foot", s + "ToeBase"):
			undo = clip.take.tpose_rot[joint].inverted().to_quaternion()
			mean = Vector()
			for q in clip.rot[joint]:
				mean += q @ undo @ rest
			flat = Vector((mean.x, mean.y, 0.0)).normalized() * Vector((rest.x, rest.y)).length
			swing = mean.rotation_difference(Vector((flat.x, flat.y, rest.z)))
			clip.rot[joint] = [swing @ q for q in clip.rot[joint]]


def hands_out(clip):
	"""Both hands held out over a fire."""
	for s, x in (("Left", 1.0), ("Right", -1.0)):
		aim(clip, s + "Arm", s + "ForeArm", (0.16 * x, -0.42, -0.9))
		aim(clip, s + "ForeArm", s + "Hand", (-0.12 * x, -1.0, 0.12 if s == "Left" else 0.2))
		clip.rot[s + "Hand"] = list(clip.rot[s + "ForeArm"])
	turn(clip, 5.0, "LowerBack", "Spine", "Spine1", "Neck", "Neck1")
	turn(clip, 12.0, "Head")


def kneel(clip):
	"""Down on both knees, hands together, head bowed."""
	for s, x in (("Left", 1.0), ("Right", -1.0)):
		aim(clip, s + "UpLeg", s + "Leg", (0.1 * x, -0.12, -1.0))
		aim(clip, s + "Leg", s + "Foot", (0.02 * x, 1.0, 0.0))
		aim(clip, s + "Foot", s + "ToeBase", (0.0, 1.0, -0.35))
		aim(clip, s + "Arm", s + "ForeArm", (0.1 * x, -0.45, -1.0))
		aim(clip, s + "ForeArm", s + "Hand", (-0.52 * x, -0.62, 0.6))
		clip.rot[s + "Hand"] = list(clip.rot[s + "ForeArm"])
	turn(clip, 8.0, "Spine", "Spine1", "Neck", "Neck1")
	turn(clip, 24.0, "Head")


# clip: (take, how to cut it, cut arguments, bake options, extras)
#   extras: "shape", a function above; "seat"/"wall" puts the hips behind the
#   spot at the "start", the "end" or on average ("all")
WALKS = {
	"Walk_Stick": ("WalkingStickRight_FW", {"upright": 0.5}, {}),
	"Walk_Heavy": ("Heavyset_FW", {"speed": 1.0}, {"arms_in": 6.0}),
	"Walk_Strut": ("Strutting_FW", {"speed": 1.2}, {}),
	"Walk_Limp": ("LimpLeft_FW", {"speed": 0.95}, {}),
	"Walk_Weary": ("Depressed_FW", {"upright": 0.35, "speed": 0.95}, {}),
	"Walk_Drunk": ("Drunk_FW", {}, {}),
	"Walk_Rushed": ("Rushed_FW", {"upright": 0.7, "speed": 1.9}, {}),
	"Walk_Proud": ("Proud_FW", {}, {}),
	"Walk_Pockets": ("HandsInPockets_FW", {}, {}),
	"Walk_Hands_Behind": ("ArmsBehindBack_FW", {}, {}),
	"Walk_Stiff": ("Stiff_FW", {}, {}),
	"Walk_Easy": ("Neutral_FW", {"speed": 1.35}, {}),
}
CLIPS = {
	"Walk_Swagger": ("91_33", "cycle", dict(shortest=0.8, longest=1.5, start=2.5), {}, {}),
	"Walk_Cool": ("91_23", "cycle", dict(shortest=0.8, longest=1.5, start=2.5), {}, {}),
	"Walk_Carry": ("111_36", "cycle", dict(shortest=0.8, longest=1.5, start=7.6), {"curl": 0.8}, {}),
	# Ways of standing.
	"Idle_Old": ("Old_ID", "window", dict(shortest=5.0, longest=8.0, start=12.0, end=36.0, upright=0.6), {}, {}),
	"Idle_Weary": ("Depressed_ID", "window", dict(shortest=5.0, longest=8.0, start=10.0, end=28.0, upright=0.6), {}, {}),
	"Idle_Stick": ("WalkingStickRight_ID", "window", dict(shortest=5.0, longest=8.0, start=12.0, end=27.0, upright=0.5), {}, {}),
	"Idle_Pockets": ("HandsInPockets_ID", "window", dict(shortest=5.0, longest=8.0, start=9.0, end=28.0), {}, {}),
	"Idle_Look_Around": ("113_21", "window", dict(shortest=6.0, longest=10.5, start=0.2), {}, {}),
	"Idle_Wait": ("40_10", "window", dict(shortest=5.0, longest=6.0, start=19.8, end=25.4), {}, {}),
	"Lean_Wall": ("ArmsFolded_ID", "window", dict(shortest=5.0, longest=8.0, start=8.0, end=24.0), {"plant": False}, {"shape": wall, "wall": "all"}),
	"Lean_Wall_Foot": ("HandsInPockets_ID", "window", dict(shortest=5.0, longest=8.0, start=9.0, end=28.0), {"plant": False}, {"shape": lambda c: wall(c, True), "wall": "all"}),
	# Talking.
	"Talk_Explain": ("19_08", "window", dict(shortest=6.0, longest=14.0, start=0.6, end=17.0), {}, {}),
	"Talk_Argue": ("80_48", "window", dict(shortest=4.0, longest=7.0, start=1.6, end=8.6), {}, {}),
	# Sitting.
	"Sit": ("114_05", "window", dict(shortest=8.0, longest=12.0, start=0.2, end=12.6, stand=(14.9, 15.6)), {}, {"seat": "all"}),
	"Sit_Forward": ("18_12", "window", dict(shortest=4.0, longest=7.0, start=2.8, end=9.8, upright=0.0), {}, {"seat": "all"}),
	"Sit_Down": ("114_05", "span", dict(start=15.7, end=18.0, stand=(14.9, 15.6)), {}, {"seat": "end"}),
	"Stand_Up": ("114_05", "span", dict(start=12.9, end=15.0, stand=(14.9, 15.6)), {}, {"seat": "start"}),
	"Sit_Ground": ("82_05", "window", dict(shortest=5.0, longest=7.5, start=0.5, end=9.0, upright=0.0), {"plant": False}, {}),
	"Kneel_Pray": ("18_08", "window", dict(shortest=5.0, longest=8.0, start=1.3, end=9.2), {"plant": False, "clavicle_drop": 0.6, "hand_follow": 1.0, "curl": 0.15}, {"shape": kneel}),
	# Things to do.
	"Eat": ("80_33", "window", dict(shortest=7.0, longest=11.0, start=2.1, end=13.4, stand=(0.0, 0.8)), {"curl": 0.8}, {}),
	"Warm_Hands": ("18_08", "window", dict(shortest=5.0, longest=8.0, start=1.3, end=9.2), {"hand_follow": 1.0, "curl": 0.1}, {"shape": hands_out}),
	"Warm_Blow": ("80_41", "window", dict(shortest=2.5, longest=4.4, start=3.4, end=7.8, stand=(0.0, 1.0)), {"curl": 0.2}, {}),
	"Warm_Rub": ("79_68", "window", dict(shortest=4.0, longest=7.0, start=1.4, end=8.6, stand=(0.0, 0.6)), {}, {}),
	"Cook_Stir": ("79_13", "window", dict(shortest=2.0, longest=3.8, start=1.1, end=4.8, stand=(0.0, 0.5)), {"curl": 1.0}, {}),
	"Cook_Chop": ("80_02", "window", dict(shortest=2.5, longest=3.8, start=1.2, end=4.9, stand=(0.0, 0.8)), {"curl": 1.0}, {}),
	"Counter_Work": ("80_31", "window", dict(shortest=6.0, longest=10.0, start=1.7, end=12.2, stand=(0.0, 0.8)), {"curl": 0.8}, {}),
	"Counter_Type": ("79_85", "window", dict(shortest=4.0, longest=6.2, start=1.2, end=7.4, stand=(0.0, 0.5)), {}, {}),
	"Pay": ("80_06", "span", dict(start=0.9, end=7.4, stand=(0.0, 0.8)), {}, {}),
	"Fix_Screw": ("62_05", "window", dict(shortest=3.0, longest=4.6, start=2.9, end=7.4, stand=(0.0, 0.4)), {"curl": 1.0}, {}),
	"Fix_Hammer": ("62_10", "window", dict(shortest=4.0, longest=8.0, start=2.4, end=15.6, stand=(0.0, 0.5)), {"curl": 1.0}, {}),
	"Rummage": ("62_11", "window", dict(shortest=3.0, longest=7.0, start=15.6, end=24.0, stand=(0.0, 0.8)), {}, {}),
}


def place(clip, back, at, size):
	"""Moves the whole clip so the hips are `back` metres behind the spot."""
	hips = clip.hips[:, :2]
	at = {"start": hips[:3], "end": hips[-3:], "all": hips}[at].mean(0)
	clip.hips[:, 0] -= at[0]
	clip.hips[:, 1] += back / size - at[1]


def main():
	args = sys.argv[sys.argv.index("--") + 1:]
	model, folder, old, out = args[:4]
	only = next((a[5:].split(",") for a in args if a.startswith("only=")), None)
	bpy.ops.wm.read_factory_settings(use_empty=True)
	bpy.context.scene.render.fps = mocap.FPS
	bpy.ops.import_scene.gltf(filepath=old)
	mine = set(only or [*WALKS, *CLIPS])
	kept = []
	for action in list(bpy.data.actions):
		if action.name in mine:
			bpy.data.actions.remove(action)
		else:
			action.use_fake_user = True
			kept.append(action)
	for o in list(bpy.data.objects):
		bpy.data.objects.remove(o, do_unlink=True)
	before = set(bpy.data.actions)
	bpy.ops.import_scene.gltf(filepath=model)
	arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
	for action in set(bpy.data.actions) - before:  # the model's own clips
		bpy.data.actions.remove(action)
	bones = arm.data.bones
	leg = bones["pelvis"].head_local.z - bones["foot_l"].head_local.z
	jobs = {n: (t, "step", dict(direction=0, start=5.0, end=45.0, **cut), bake, {}) for n, (t, cut, bake) in WALKS.items()}
	jobs.update(CLIPS)
	takes, actions = {}, []
	for name, (take, cut, cut_args, options, extras) in jobs.items():
		if only and name not in only:
			continue
		if take not in takes:
			path = os.path.join(folder, take + ".bvh")
			if not os.path.exists(path):
				mocap_clips.fetch(take, path)
			takes[take] = mocap.Take(path)
		clip = getattr(takes[take], cut)(**cut_args)
		if "shape" in extras:
			extras["shape"](clip)
		if name not in WALKS and cut != "cycle" and options.get("plant", True):
			flat_feet(clip)
		size = leg / clip.take.leg
		for key, back in (("seat", SEAT_BACK), ("wall", WALL_BACK)):
			if key in extras:
				place(clip, back, extras[key], size)
		actions.append(mocap.bake(arm, clip, name, **options))
	mocap.export(arm, kept + actions, out)
	print("KEPT", [a.name for a in kept])
	print("SPEEDS", {a.name: round(a["speed"], 2) for a in actions if a["speed"] > 0.1})


if __name__ == "__main__":
	main()
