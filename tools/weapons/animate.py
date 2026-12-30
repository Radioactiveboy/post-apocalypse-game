"""Builds assets/characters/weapon_clips.glb: the survivor's melee weapon
moves, two per weapon, from real motion capture.

    /tmp/bpyvenv/bin/python tools/weapons/animate.py [CMU_DIR]
    /tmp/bpyvenv/bin/python tools/weapons/animate.py --preview /tmp/weapon-preview [move ...]

Every move is a stretch of a take from the CMU Graphics Lab Motion Capture
Database (free for any use; the same source and retargeting as the walks and
idles, see tools/character/mocap.py): an actor doing sword cuts and thrusts,
chopping wood, swinging a baseball bat. The whole body comes from the take,
so shoulders, elbows and the turn of the hips are a real person's. On top of
that this script only:

- retimes the stretch so the blow lands when the game expects it,
- turns it so the blow goes straight ahead and brings the hips back to
  where they started by the end,
- closes the fingers round the grip (the same curl the game applies, see
  scripts/combat/grip_modifier.gd),
- for two-handed moves, points the weapon along the line between the two
  captured hands and slides the left hand onto its place on the shaft.

--preview renders a strip of frames of each move with the survivor model and
the weapon in hand, to check the swings by eye. Missing takes are downloaded
into CMU_DIR (default /tmp/cmu).
"""

from __future__ import annotations

import copy
import math
import os
import sys
import urllib.request

import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "character"))
import mocap  # noqa: E402

PLAYER = os.path.join(ROOT, "assets", "characters", "player.glb")
WEAPONS = os.path.join(ROOT, "assets", "weapons", "weapons.glb")
OUT = os.path.join(ROOT, "assets", "characters", "weapon_clips.glb")
MIRROR = "https://raw.githubusercontent.com/una-dinosauria/cmu-mocap/master/data/%03d/%s.bvh"
FPS = 30
## The rig's leg, hip to ankle (metres).
OUR_LEG = 0.93

## Finger curl round a grip, in degrees per joint (see grip_modifier.gd).
CURL = {"01": 62.0, "02": 88.0, "03": 55.0}
THUMB_CURL = {"01": 12.0, "02": 30.0, "03": 35.0}
FINGERS = ("index", "middle", "ring", "pinky")
## Where the grip sits in a closed fist, from the knuckles: into the palm and
## back towards the wrist (metres). Same numbers in weapons.gd.
GRIP_PALM = 0.024
GRIP_BACK = 0.012
## The shaft crosses the palm on a slant, its head tilted this far (degrees)
## from square-on towards the fingertips, so a weapon in a hanging hand
## points down and forward rather than straight out.
GRIP_TILT = 35.0

## How far behind the hand's motion a swung weapon trails (seconds).
SWING_LAG = 0.05
## The shaft's angle off the forearm that a hammer grip allows (degrees).
WRIST_MIN = 28.0
WRIST_MAX = 105.0
## Share of the hand's twist that the forearm takes.
FOREARM_TWIST = 0.7

## weapon -> [(move, take, (from, blow, to) seconds in the take,
##             (blow, length) seconds in the clip, options)].
## Options: "two_hands": where the left hand holds the shaft, metres from the
## right (negative is towards the butt); "turn": extra degrees to face, on
## top of pointing the weapon hand's reach at the blow straight ahead;
## "aim": a thrust, the weapon kept pointing this way (-Y is ahead);
## "carry": which way the weapon tips when the hand is slow;
## "step": how far the blow steps forward (metres). The game moves the player
## that far as it's thrown (Weapons.step_speed()), so the feet stay put.
MOVES = {
	"shiv": [
		# Subject 2's straight strikes from the hip: a thrust at chest height
		# and a low one with the weight behind it.
		("Shiv_Stab", "02_05", (5.25, 5.75, 6.45), (0.3, 0.7), {"aim": (0.0, -1.0, 0.12)}),
		("Shiv_Rip", "02_05", (9.6, 10.1, 10.8), (0.3, 0.75), {"aim": (0.0, -1.0, 0.3)}),
	],
	"lead_pipe": [
		# Subject 2's one-handed sword cuts: forehand across, then backhand.
		("Pipe_Swing", "02_08", (3.5, 4.5, 5.3), (0.42, 0.95), {"step": 0.15}),
		("Pipe_Backhand", "02_09", (1.3, 2.15, 3.0), (0.4, 0.9), {"step": 0.2}),
	],
	"meat_cleaver": [
		("Cleaver_Chop", "02_08", (7.2, 7.9, 8.15), (0.46, 0.95), {}),
		("Cleaver_Hack", "02_08", (1.3, 2.1, 3.0), (0.34, 0.85), {"step": 0.2}),
	],
	"pipe_wrench": [
		# Subject 79 chopping wood: both hands, up over the head and down.
		("Wrench_Slam", "79_01", (2.15, 2.9, 3.7), (0.6, 1.25), {"two_hands": -0.09}),
		("Wrench_Hook", "02_08", (5.7, 6.9, 7.4), (0.46, 1.1), {}),
	],
	"nail_bat": [
		# Subject 124's baseball swing, and subject 2's two-handed sword cut.
		("Bat_Swing", "124_07", (2.3, 2.9, 3.6), (0.44, 1.05), {"two_hands": -0.1, "step": 0.35}),
		("Bat_Overhead", "02_07", (0.3, 1.6, 2.2), (0.5, 1.1), {"two_hands": -0.1}),
	],
	"scaffold_pole": [
		# Subject 2's thrust from the hip, the left hand brought onto the
		# shaft behind the right, and his two-handed level cut.
		("Pole_Thrust", "02_05", (6.75, 7.2, 7.9), (0.38, 0.95), {"two_hands": -0.38, "aim": (0.0, -1.0, 0.08)}),
		("Pole_Sweep", "02_07", (12.2, 13.3, 14.2), (0.5, 1.2), {"two_hands": -0.38}),
	],
}


# --- Rig maths -----------------------------------------------------------------

def rest_rot(bones, name):
	return bones[name].matrix_local.to_3x3().normalized()


def grip_frame(bones, side: str) -> Matrix:
	"""The weapon's grip frame in a hand at rest (armature space): origin in
	the closed fist, Z along the shaft out past the index finger, -Y the
	striking side (the way the knuckles face). Mirrored in weapons.gd."""
	h = bones["hand_" + side].head_local
	idx = bones["index_01_" + side].head_local
	pky = bones["pinky_01_" + side].head_local
	mid = bones["middle_01_" + side].head_local
	thumb = bones["thumb_03_" + side].head_local  # The root is level with the knuckles.
	along = (idx - pky).normalized()
	knuckles = (idx + pky) / 2
	d = (mid - h)
	strike = (d - along * d.dot(along)).normalized()
	palm = along.cross(strike)
	if palm.dot(thumb - knuckles) < 0:
		palm = -palm
	origin = knuckles + palm * GRIP_PALM - strike * GRIP_BACK
	tilt = math.radians(GRIP_TILT)
	along, strike = along * math.cos(tilt) + strike * math.sin(tilt), strike * math.cos(tilt) - along * math.sin(tilt)
	y = -strike
	x = y.cross(along)
	m = Matrix.Identity(4)
	m.col[0][:3] = x
	m.col[1][:3] = y
	m.col[2][:3] = along
	m.col[3][:3] = origin
	return m


def frame(pos: Vector, along: Vector, strike: Vector) -> Matrix:
	along = along.normalized()
	strike = (strike - along * strike.dot(along)).normalized()
	y = -strike
	x = y.cross(along)
	m = Matrix.Identity(4)
	m.col[0][:3] = x
	m.col[1][:3] = y
	m.col[2][:3] = along
	m.col[3][:3] = pos
	return m


def curl_axes(bones, side: str):
	"""Per finger bone: the axis (in the bone's own frame) and angle that
	curls it towards the palm."""
	h = bones["hand_" + side].head_local
	idx = bones["index_01_" + side].head_local
	pky = bones["pinky_01_" + side].head_local
	thumb = bones["thumb_01_" + side].head_local
	lateral = (idx - pky).normalized()
	d = (bones["middle_01_" + side].head_local - h).normalized()
	palm = lateral.cross(d)
	if palm.dot(bones["thumb_03_" + side].head_local - (idx + pky) / 2) < 0:
		palm = -palm
	# Turning about `axis` swings the finger (along d) towards the palm.
	axis = lateral if lateral.cross(d).dot(palm) > 0 else -lateral
	out = {}
	for f in FINGERS:
		# Each finger about its own hinge, as they fan out.
		way = (bones[f"{f}_03_{side}"].head_local - bones[f"{f}_01_{side}"].head_local).normalized()
		hinge = way.cross(palm).normalized()
		if hinge.dot(axis) < 0:
			hinge = -hinge
		for j, angle in CURL.items():
			name = f"{f}_{j}_{side}"
			out[name] = (rest_rot(bones, name).inverted() @ hinge, math.radians(angle))
	# The thumb folds across the palm about its own hinge.
	t_dir = (bones["thumb_02_" + side].head_local - thumb).normalized()
	t_axis = t_dir.cross(palm).normalized()
	if t_axis.dot(axis) < 0:
		t_axis = -t_axis
	for j, angle in THUMB_CURL.items():
		name = f"thumb_{j}_{side}"
		out[name] = (rest_rot(bones, name).inverted() @ t_axis, math.radians(angle))
	return out


def basis_for(arm, name: str, want: Matrix, parent_global: Matrix) -> Quaternion:
	"""The pose rotation that gives bone `name` the armature-space rotation
	`want`, under a parent whose armature-space rotation is `parent_global`."""
	bones = arm.data.bones
	b = bones[name]
	pr = rest_rot(bones, b.parent.name) if b.parent else Matrix.Identity(3)
	return (rest_rot(bones, name).inverted() @ pr @ parent_global.inverted() @ want).to_quaternion().normalized()


def solve_arm(arm, side: str, hand_target, pole: Vector, basis: dict) -> None:
	"""Two-bone IK: puts the hand bone at `hand_target` (armature space; a
	Matrix to turn the hand as well, a Vector for a free hand that just
	follows the forearm), with the elbow bending towards `pole`. Writes upper
	arm, forearm and hand rotations into `basis`."""
	bones = arm.data.bones
	ua, la, hd = f"upperarm_{side}", f"lowerarm_{side}", f"hand_{side}"
	l1 = (bones[la].head_local - bones[ua].head_local).length
	l2 = (bones[hd].head_local - bones[la].head_local).length
	shoulder = arm.pose.bones[ua].head.copy()
	target = hand_target.translation if isinstance(hand_target, Matrix) else hand_target
	reach = target - shoulder
	d = min(max(reach.length, abs(l1 - l2) + 1e-3), (l1 + l2) * 0.999)
	u = reach.normalized()
	a = (l1 * l1 - l2 * l2 + d * d) / (2 * d)
	h = math.sqrt(max(l1 * l1 - a * a, 0.0))
	v = pole - u * pole.dot(u)
	if v.length < 1e-4:
		v = Vector((0, 0, -1)) - u * u.z
	v.normalize()
	elbow = shoulder + u * a + v * h
	wrist = shoulder + u * d

	def aim(rest_from, rest_bend, new_dir, new_bend):
		# Rotation taking the rest direction and bend normal to the new ones.
		f0 = Matrix((rest_from, rest_bend, rest_from.cross(rest_bend))).transposed()
		f1 = Matrix((new_dir, new_bend, new_dir.cross(new_bend))).transposed()
		return f1 @ f0.transposed()

	up0 = (bones[la].head_local - bones[ua].head_local).normalized()
	lo0 = (bones[hd].head_local - bones[la].head_local).normalized()
	bend0 = up0.cross(lo0).normalized()
	up1 = (elbow - shoulder).normalized()
	lo1 = (wrist - elbow).normalized()
	bend1 = up1.cross(lo1)
	bend1 = bend1.normalized() if bend1.length > 1e-5 else bend0
	ua_want = aim(up0, bend0, up1, bend1) @ rest_rot(bones, ua)
	la_want = aim(lo0, bend0, lo1, bend1) @ rest_rot(bones, la)
	parent = arm.pose.bones[ua].parent.matrix.to_3x3().normalized()
	basis[ua] = basis_for(arm, ua, ua_want, parent)
	basis[la] = basis_for(arm, la, la_want, ua_want)
	if isinstance(hand_target, Matrix):
		basis[hd] = basis_for(arm, hd, hand_target.to_3x3().normalized(), la_want)
	else:
		basis[hd] = Quaternion()


# --- Building --------------------------------------------------------------------

def set_action(obj, action) -> None:
	obj.animation_data_create()
	obj.animation_data.action = action
	if action is not None and hasattr(obj.animation_data, "action_slot") and action.slots:
		obj.animation_data.action_slot = action.slots[0]


_takes: dict = {}


def load_take(name: str, folder: str):
	if name not in _takes:
		path = os.path.join(folder, name + ".bvh")
		if not os.path.exists(path):
			os.makedirs(folder, exist_ok=True)
			urllib.request.urlretrieve(MIRROR % (int(name.split("_")[0]), name), path)
		_takes[name] = mocap.Take(path)
	return _takes[name]


## Over what part of the time to the blow a step is taken. Same in weapons.gd.
STEP_FROM, STEP_TO = 0.15, 1.35


def cut(take, span, timing, options):
	"""The stretch of `take` as a mocap.Clip, retimed so its blow lands at
	timing[0] of timing[1] seconds, facing the blow."""
	t0, t_blow, t1 = span
	blow, length = timing
	two = "two_hands" in options
	# Face where the weapon hand (or both) reaches at the blow.
	i = int(t_blow * FPS)
	reach = take.pos["RightHand"][i] - take.pos["Hips"][i]
	if two:
		reach = 0.5 * (take.pos["RightHand"][i] + take.pos["LeftHand"][i]) - take.pos["Hips"][i]
	heading = math.atan2(reach[0], -reach[1]) + math.radians(options.get("turn", 0.0))
	whole = mocap.Clip(take, 0, take.frames - 1, heading=heading, loop=False)
	frames = int(round(length * FPS))
	# Source time for each clip frame: two straight stretches meeting at the
	# blow, rounded off so the speed does not jump there.
	t = np.arange(frames + 1) / FPS
	src = np.where(t <= blow, t0 + (t_blow - t0) * t / blow, t_blow + (t1 - t_blow) * (t - blow) / (length - blow))
	src = mocap._smooth(src[:, None], 1.5)[:, 0]
	clip = copy.copy(whole)
	clip.rot = {}
	idx = np.clip(src * FPS, 0, take.frames - 1.001)
	lo = idx.astype(int)
	u = idx - lo
	for j, qs in whole.rot.items():
		clip.rot[j] = [qs[a].slerp(qs[a + 1], float(w)) for a, w in zip(lo, u)]
	hips = whole.hips[lo] * (1 - u[:, None]) + whole.hips[lo + 1] * u[:, None]
	hips[:, :2] -= hips[0, :2]
	if "step" in options:
		# The way forward the game goes, in the actor's own leg lengths.
		share = np.clip((t / blow - STEP_FROM) / (STEP_TO - STEP_FROM), 0.0, 1.0)
		hips[:, 1] += options["step"] / OUR_LEG * take.leg * share * share * (3 - 2 * share)
	# Walk the hips back to where they began over the recovery.
	back = np.clip((t - blow) / (length - blow), 0.0, 1.0)
	back = back * back * (3 - 2 * back)
	hips[:, :2] -= np.outer(back, hips[-1, :2])
	clip.hips = hips
	return clip


def shaft_path(hands, fores, pivots, options):
	"""Which way the weapon points on every frame (unit vectors).

	The capture's wrists are too noisy to trust with a weapon's length on
	the end of them, so the shaft follows the arm instead. In a blow it
	reaches out from the body through the hand, trailing a little behind
	the hand's motion, the way a swung weight does. When the hand is slow
	(the wind-up, the recovery) it is carried tip-up. A thrust keeps its
	point on the target throughout. Either way the wrist stays inside what
	a hammer grip allows: the shaft between WRIST_MIN and WRIST_MAX degrees
	off the forearm."""
	n = len(hands)
	velocity = mocap._smooth(np.gradient(hands, axis=0) * FPS, 1.0)
	speed = np.linalg.norm(velocity, axis=1)
	out = []
	for f in range(n):
		if "aim" in options:
			shaft = Vector(options["aim"]).normalized()
		else:
			radial = Vector(hands[f] - pivots[f]).normalized()
			blow = radial - Vector(velocity[f]) * SWING_LAG
			carry = radial + Vector(options.get("carry", (0.0, 0.0, 0.9)))
			w = min(max((speed[f] - 0.8) / 2.2, 0.0), 1.0)
			w = w * w * (3 - 2 * w)
			shaft = carry.normalized().lerp(blow.normalized(), w).normalized()
		out.append(np.array(shaft))
	out = mocap._smooth(np.array(out), 1.2)
	for f in range(n):
		shaft, fore = Vector(out[f]).normalized(), Vector(fores[f])
		angle = shaft.angle(fore)
		lo, hi = math.radians(WRIST_MIN), math.radians(WRIST_MAX)
		if angle < lo or angle > hi:
			side = shaft - fore * shaft.dot(fore)
			side = side.normalized() if side.length > 1e-4 else Vector((0, 0, 1)).cross(fore).cross(fore).normalized() * -1
			goal = min(max(angle, lo), hi)
			shaft = fore * math.cos(goal) + side * math.sin(goal)
		out[f] = shaft
	return out


def build_move(arm, weapon: str, name: str, take_name: str, span, timing, options, folder: str) -> bpy.types.Action:
	scene = bpy.context.scene
	bones = arm.data.bones
	take = load_take(take_name, folder)
	clip = cut(take, span, timing, options)
	action = mocap.bake(arm, clip, name, curl=0.5, hand_follow=options.get("hand_follow", 0.5))
	action.name = name

	grip_in_hand_r = bones["hand_r"].matrix_local.inverted() @ grip_frame(bones, "r")
	grip_in_hand_l = bones["hand_l"].matrix_local.inverted() @ grip_frame(bones, "l")
	hand_in_grip_l = grip_in_hand_l.inverted()
	curls = curl_axes(bones, "r")
	second_grip = options.get("two_hands")
	if second_grip is not None:
		curls.update(curl_axes(bones, "l"))
	frames = len(clip)

	# Pass 1: read the baked arm on every frame.
	hands, fores, pivots = [], [], []
	for f in range(frames):
		scene.frame_set(f + 1)
		pb = arm.pose.bones
		hands.append(np.array(pb["hand_r"].head))
		fores.append(np.array((pb["hand_r"].head - pb["lowerarm_r"].head).normalized()))
		pivots.append(np.array(0.5 * (pb["upperarm_r"].head + pb["spine_03"].head)))
	hands, fores, pivots = np.array(hands), np.array(fores), np.array(pivots)
	shafts = shaft_path(hands, fores, pivots, options)

	# Pass 2: fingers, the weapon hand and the second hand.
	hand_fwd = grip_in_hand_r.to_3x3().inverted() @ Vector((0, 1, 0))
	z = Vector((0, 0, 1))
	pg = (hand_fwd - z * hand_fwd.z).normalized()
	grip_axes = Matrix((pg, z.cross(pg), z)).transposed()
	worst = 0.0
	for f in range(frames):
		scene.frame_set(f + 1)
		basis = {}
		for n, (axis, angle) in curls.items():
			basis[n] = Quaternion(axis, angle)
		hand, lower = arm.pose.bones["hand_r"], arm.pose.bones["lowerarm_r"]
		shaft, fore = Vector(shafts[f]), Vector(fores[f])
		# The hand that holds the shaft that way with the least bend at the
		# wrist: its knuckles as near in line with the forearm as they go.
		p = (fore - shaft * fore.dot(shaft)).normalized()
		grip_world = Matrix((p, shaft.cross(p), shaft)).transposed() @ grip_axes.transposed()
		want = grip_world @ grip_in_hand_r.to_3x3().inverted()
		# The forearm turns with the hand (most of a wrist's twist is the
		# forearm's two bones crossing), so the skin does not wring.
		upper = arm.pose.bones["upperarm_r"].matrix.to_3x3().normalized()
		lower_now = lower.matrix.to_3x3().normalized()
		rel = (lower_now.inverted() @ want @ rest_rot(bones, "hand_r").inverted() @ rest_rot(bones, "lowerarm_r")).to_quaternion()
		local_axis = lower_now.inverted() @ fore
		twist = 2.0 * math.atan2(Vector((rel.x, rel.y, rel.z)).dot(local_axis), rel.w)
		twist = (twist + math.pi) % (2 * math.pi) - math.pi
		lower_want = Matrix.Rotation(twist * FOREARM_TWIST, 3, fore) @ lower_now
		basis["lowerarm_r"] = basis_for(arm, "lowerarm_r", lower_want, upper)
		basis["hand_r"] = basis_for(arm, "hand_r", want, lower_want)
		lower.rotation_quaternion = basis["lowerarm_r"]
		hand.rotation_quaternion = basis["hand_r"]
		bpy.context.view_layer.update()
		worst = max(worst, math.degrees(basis["hand_r"].angle))
		if second_grip is not None:
			weapon_m = hand.matrix @ grip_in_hand_r
			second = weapon_m @ Matrix.Translation((0, 0, second_grip))
			pole = arm.pose.bones["lowerarm_l"].head - arm.pose.bones["upperarm_l"].head
			solve_arm(arm, "l", second @ hand_in_grip_l, pole, basis)
		for n, q in basis.items():
			pb = arm.pose.bones[n]
			pb.rotation_quaternion = q
			pb.keyframe_insert("rotation_quaternion", frame=f + 1)
	# Keep each bone's keys on one side of the quaternion sphere.
	for n in list(curls) + ["lowerarm_r", "hand_r", "upperarm_l", "lowerarm_l", "hand_l"]:
		prev = None
		pb = arm.pose.bones[n]
		for f in range(frames):
			scene.frame_set(f + 1)
			q = pb.rotation_quaternion.copy()
			if prev is not None and prev.dot(q) < 0:
				pb.rotation_quaternion = -q
				pb.keyframe_insert("rotation_quaternion", frame=f + 1)
				q = -q
			prev = q
	print(f"MOVE {name}: {frames} frames, wrist bent up to {worst:.0f} deg")
	return action


def load_rig(with_mesh: bool):
	bpy.ops.wm.read_factory_settings(use_empty=True)
	bpy.context.scene.render.fps = FPS
	bpy.ops.import_scene.gltf(filepath=PLAYER, bone_heuristic="BLENDER")
	arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
	for o in [o for o in bpy.data.objects if o is not arm and (not with_mesh or o.parent is not arm)]:
		bpy.data.objects.remove(o, do_unlink=True)
	for act in list(bpy.data.actions):
		bpy.data.actions.remove(act)
	for pb in arm.pose.bones:
		pb.rotation_mode = "QUATERNION"
	return arm


def build_all(arm, folder: str, only=None):
	out = []
	for weapon, moves in MOVES.items():
		for name, take, span, timing, options in moves:
			if only and name not in only:
				continue
			out.append((weapon, build_move(arm, weapon, name, take, span, timing, options, folder)))
	return out


def export(arm, actions) -> None:
	for act in list(bpy.data.actions):
		if act not in actions:
			bpy.data.actions.remove(act)
	set_action(arm, actions[0])
	bpy.ops.object.select_all(action="DESELECT")
	arm.select_set(True)
	bpy.context.view_layer.objects.active = arm
	bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=True,
		export_animations=True, export_animation_mode="ACTIONS", export_force_sampling=True,
		export_morph=False, export_skins=True, export_yup=True)
	print("EXPORTED", OUT)


def preview(arm, built, out_dir: str, count: int = 12) -> None:
	"""Renders each move as a sheet of frames from two sides, weapon in
	hand: <move>.jpg, plus the single frames for making a film strip."""
	from PIL import Image
	scene = bpy.context.scene
	scene.render.engine = "CYCLES"
	scene.cycles.samples = 6
	scene.cycles.use_denoising = False
	width, height = 260, 340
	scene.render.resolution_x = width
	scene.render.resolution_y = height
	world = bpy.data.worlds.new("W")
	world.color = (0.45, 0.45, 0.5)
	scene.world = world
	sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
	sun.data.energy = 3.0
	sun.rotation_euler = (math.radians(50), 0, math.radians(-30))
	scene.collection.objects.link(sun)
	cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
	scene.collection.objects.link(cam)
	scene.camera = cam
	before = set(bpy.data.objects)
	bpy.ops.import_scene.gltf(filepath=WEAPONS)
	models = {o.name: o for o in set(bpy.data.objects) - before if o.type == "MESH"}
	grip_in_hand = arm.data.bones["hand_r"].matrix_local.inverted() @ grip_frame(arm.data.bones, "r")
	os.makedirs(out_dir, exist_ok=True)
	views = (((-2.4, -3.0, 1.6), (0, -0.3, 1.05)), ((3.6, -0.5, 1.4), (0, -0.4, 1.05)))
	for weapon, action in built:
		for name, m in models.items():
			m.hide_render = name != weapon
		model = models[weapon]
		set_action(arm, action)
		n = int(action.frame_range[1])
		shots = sorted({1 + round((n - 1) * i / (count - 1)) for i in range(count)})
		sheet = Image.new("RGB", (width * len(shots), height * len(views)))
		for view, (loc, look) in enumerate(views):
			cam.location = loc
			cam.rotation_euler = (Vector(look) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
			for i, s in enumerate(shots):
				scene.frame_set(s)
				model.matrix_world = arm.matrix_world @ arm.pose.bones["hand_r"].matrix @ grip_in_hand
				scene.render.filepath = os.path.join(out_dir, f"{action.name}_{view}_{s:02d}.png")
				bpy.ops.render.render(write_still=True)
				sheet.paste(Image.open(scene.render.filepath).convert("RGB"), (i * width, view * height))
		sheet.save(os.path.join(out_dir, action.name + ".jpg"), quality=85)
		print("PREVIEW", action.name)


def main() -> None:
	args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
	if args and args[0] == "--preview":
		arm = load_rig(True)
		built = build_all(arm, "/tmp/cmu", set(args[2:]) or None)
		preview(arm, built, args[1], int(os.environ.get("SHOTS", "12")))
		return
	arm = load_rig(False)
	built = build_all(arm, args[0] if args else "/tmp/cmu")
	export(arm, [a for _, a in built])


if __name__ == "__main__":
	main()
