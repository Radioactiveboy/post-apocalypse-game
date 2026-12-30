"""Builds assets/characters/player_combat.glb: every bare-handed fighting
move, from real motion capture of a martial artist (Ohio State University's
ACCAD Motion Lab, "Male2", CC BY 3.0: keep the credit in
scripts/menu/credits_panel.gd). accad.py reads the takes, mocap.py bakes them.

python fight_clips.py -- player.glb ACCAD_DIR out.glb

ACCAD_DIR holds Male2_*.bvh; if it's empty, Male2_bvh.zip is downloaded into
it. Prints the table that goes in Fists.MOVES (when each blow lands, and
where) and the ground speeds for CharacterModel.GUARD_SPEEDS.

He fights both ways round, so takes with his right side leading are mirrored:
everybody leads with the left. "Ahead" (-Y here) is where the opponent
stands, and he stands side-on to it.
"""
import io, math, os, sys, urllib.request, zipfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector
import accad, mocap

PACK = "https://accad.osu.edu/sites/accad.osu.edu/files/Male2_bvh.zip"
# How far his hips are turned from the opponent, stood on guard (degrees).
SIDE_ON = 50.0
FISTS = {"curl": 1.6, "fist": True, "hand_follow": 1.0, "clavicle_drop": 0.4}

# Whose hands every guard clip has: up by the chin (a frame of this take). The
# takes of footwork carry them low.
HANDS = ("E4_CrossRight", False, 0)
ARMS = [side + part for side in ("Left", "Right") for part in ("Shoulder", "Arm", "ForeArm", "Hand")]
# Share of their own movement the arms keep on top of that.
ARM_PLAY = 0.35

# clip: (take, mirrored, seconds to start and end at (None: the end), what strikes,
#        degrees to turn it by)
MOVES = {
	"Punch_Jab": ("E1_JabLeft", False, 1.00, 1.70, "hand_l", 0.0),
	"Punch_Cross": ("E4_CrossRight", False, 0.47, 1.35, "hand_r", 0.0),
	"Punch_Hook": ("E6_HookRight", True, 0.80, 1.65, "hand_l", 0.0),
	"Punch_Haymaker": ("E5_HookLeft", True, 0.62, 1.65, "hand_r", 0.0),
	"Punch_Uppercut": ("E7_UppercutLeft", True, 0.62, 1.52, "hand_r", 0.0),
	"Punch_Body": ("E10_BodyHookRight", True, 0.45, 1.28, "hand_l", 0.0),
	"Punch_Body_Cross": ("E14_BodyCrossRight", False, 0.72, 1.62, "hand_r", 0.0),
	"Kick_Front": ("G2_FrontKick", True, 0.47, 1.47, "foot_l", 0.0),
	"Slip_Left": ("E20_DodgeRight", True, 0.63, 1.55, None, 0.0),
	"Slip_Right": ("E19_DodgeLeft", True, 0.55, 1.65, None, 0.0),
	"Taunt": ("D11_ReadyToTaunt1ToReady", True, 1.00, 3.60, None, 0.0),
	"Taunt_2": ("D12_ReadyToTaunt1ToReady", True, 1.00, 3.60, None, 0.0),
}
# clip: (take, mirrored, how, arguments). "step" finds the best stride with
# Take.step(); "loop" is one whole sidestep from on guard to on guard again:
# first and last frame, and the way it goes (90 left, -90 right).
STEPS = {
	"Guard_Forward": ("E3_Advance", True, "step", (0, 0.6, 1.1, 0.3, None, 0.95)),
	"Guard_Forward_Fast": ("E4_QuickAdvance", True, "step", (0, 0.4, 0.7, 0.3, None, 2.4)),
	"Guard_Back": ("E5_Retreat", True, "step", (180, 0.6, 1.2, 0.3, None, 0.75)),
	"Guard_Back_Fast": ("E6_QuickRetreat", True, "step", (180, 0.4, 0.7, 0.3, None, 2.4)),
	"Guard_Left": ("E10_SideStepRight", True, "loop", (12, 40, 90)),
	"Guard_Right": ("E9_SideStepLeft", True, "loop", (15, 42, -90)),
}


def _q(v):
	return Quaternion([float(x) for x in v]).normalized()


def raise_hands(take, pose, play=ARM_PLAY):
	"""Carries the arms as `pose` has them against the chest, keeping `play`
	of their own swing."""
	chest = [_q(v) for v in take.rot["Spine1"]]
	for j in ARMS:
		own = [chest[f].inverted() @ _q(v) for f, v in enumerate(take.rot[j])]
		mean = np.array([q if q.dot(own[0]) > 0 else -q for q in own]).mean(0)
		away = _q(mean).inverted()
		take.rot[j] = np.array([chest[f] @ pose[j] @ Quaternion().slerp(away @ q, play) for f, q in enumerate(own)])


def aim(take, side_on=SIDE_ON):
	"""From here on "facing" is towards the opponent, not where the hips point."""
	face = np.unwrap([accad.heading(take, f) for f in range(take.frames)])
	face = mocap._smooth(face[:, None], 10)[:, 0] + math.radians(side_on)
	take._facing = lambda: face


def sidestep(take, a, b, direction):
	clip = mocap.Clip(take, a, b, float(take._facing()[a:b].mean()), upright=0.0)
	# He drifts a little ahead or back as he goes; in the game he goes
	# straight, and bake() holds the feet to that.
	clip.speed = float(np.linalg.norm(clip.travel[:2])) / take.leg / ((b - a) / mocap.FPS)
	clip.remove_travel()
	clip.direction = float(direction)
	return clip


def strike(clip, arm, action, bone):
	"""When the blow lands and where, in our rig's metres (ahead, to the
	left, up), against where the hips started."""
	scene = bpy.context.scene
	arm.animation_data.action = action
	if hasattr(arm.animation_data, "action_slot") and action.slots:
		arm.animation_data.action_slot = action.slots[0]
	spots = []
	for f in range(int(action.frame_range[0]), int(action.frame_range[1]) + 1):
		scene.frame_set(f)
		if bone.startswith("hand"):
			p = arm.pose.bones["middle_01" + bone[-2:]].head
		else:
			p = arm.pose.bones["ball" + bone[-2:]].head
		spots.append((-p.y, p.x, p.z))
	spots = np.array(spots)
	hit = int(np.argmax(spots[:, 0]))
	return hit, spots


def main():
	args = sys.argv[sys.argv.index("--") + 1:]
	model, folder, out = args[:3]
	only = args[3].split(",") if len(args) > 3 else None
	if not os.path.exists(os.path.join(folder, "Male2_A1_Stand.bvh")):
		os.makedirs(folder, exist_ok=True)
		with urllib.request.urlopen(PACK) as reply:
			pack = zipfile.ZipFile(io.BytesIO(reply.read()))
		for name in pack.namelist():
			if name.endswith(".bvh"):
				with open(os.path.join(folder, os.path.basename(name)), "wb") as f:
					f.write(pack.read(name))
	path = lambda take: os.path.join(folder, "Male2_%s.bvh" % take)
	cal = accad.Calibration(path("A1_Stand"), path("Extended_1"))
	bpy.ops.wm.read_factory_settings(use_empty=True)
	bpy.ops.import_scene.gltf(filepath=os.path.abspath(model), bone_heuristic="BLENDER")
	arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
	bpy.context.scene.render.fps = mocap.FPS
	for action in list(bpy.data.actions):
		bpy.data.actions.remove(action)

	ready = cal.take(path(HANDS[0]), HANDS[1])
	chest = _q(ready.rot["Spine1"][HANDS[2]]).inverted()
	hands = {j: chest @ _q(ready.rot[j][HANDS[2]]) for j in ARMS}

	actions, table = [], []
	def wanted(name):
		return only is None or name in only
	if wanted("Guard"):
		take = cal.take(path("E8_Bounce"), True, 1.0)
		raise_hands(take, hands)
		_cost, a, b = take._best(2.0, 6.0, 0.3, None)
		clip = mocap.Clip(take, a, b, float(np.mean([accad.heading(take, f) for f in range(a, b)])) + math.radians(SIDE_ON), upright=0.0)
		clip.remove_travel()
		print("GUARD frames %d-%d cost %.3f" % (a, b, _cost))
		actions.append(mocap.bake(arm, clip, "Guard", **FISTS))
	for name, (source, mirrored, how, cut) in STEPS.items():
		if not wanted(name):
			continue
		take = cal.take(path(source), mirrored, 1.0)
		raise_hands(take, hands)
		aim(take)
		clip = take.step(*cut, upright=0.0) if how == "step" else sidestep(take, *cut)
		actions.append(mocap.bake(arm, clip, name, **FISTS))
	for name, (source, mirrored, start, end, bone, turn) in MOVES.items():
		if not wanted(name):
			continue
		take = cal.take(path(source), mirrored)
		a = int(start * mocap.FPS)
		b = take.frames - 1 if end is None else min(take.frames - 1, int(end * mocap.FPS))
		clip = mocap.Clip(take, a, b, accad.heading(take, 0) + math.radians(SIDE_ON + turn), loop=False, upright=0.0)
		clip.hips[:, :2] -= clip.hips[0, :2]
		action = mocap.bake(arm, clip, name, **FISTS)
		actions.append(action)
		feet = take.pos["LeftFoot"][a] - take.pos["RightFoot"][a]
		c, s = math.cos(-(accad.heading(take, 0) + math.radians(SIDE_ON + turn))), math.sin(-(accad.heading(take, 0) + math.radians(SIDE_ON + turn)))
		line = math.degrees(math.atan2(feet[0] * c - feet[1] * s, -(feet[0] * s + feet[1] * c)))
		if bone:
			hit, spots = strike(clip, arm, action, bone)
			p = spots[hit]
			table.append('"%s": impact %.2f, length %.2f, reaches %.2f ahead, %.2f left, %.2f up; feet %.0f deg; ends %.2f ahead %.2f left' % (name, hit / mocap.FPS, (b - a) / mocap.FPS, p[0], p[1], p[2], line, -clip.hips[-1][1] / 100, clip.hips[-1][0] / 100))
		else:
			table.append('"%s": length %.2f; feet %.0f deg; ends %.2f ahead %.2f left' % (name, (b - a) / mocap.FPS, line, -clip.hips[-1][1] / 100, clip.hips[-1][0] / 100))
	mocap.export(arm, actions, os.path.abspath(out))
	print("\n".join(table))
	print("GUARD_SPEEDS", {a.name: round(a["speed"], 2) for a in actions if a["speed"] > 0.1}, {a.name: round(a["direction"]) for a in actions if a["speed"] > 0.1})


main()
