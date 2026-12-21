"""Builds assets/characters/weapon_clips.glb: the survivor's melee weapon
moves, two per weapon, keyed by hand rather than retargeted.

    /tmp/bpyvenv/bin/python tools/weapons/animate.py
    /tmp/bpyvenv/bin/python tools/weapons/animate.py --preview /tmp/weapon-preview [move ...]

Each move is a path for the weapon: a handful of keys giving where the grip
is and which way the weapon points (in the character's space: -Y forward,
-X to his right, +Z up). The right arm reaches it with a two-bone IK solve
and the hand turns to hold the weapon; a two-handed weapon brings the left
hand onto its second grip the same way. The body under it is the cross punch
from player_combat.glb, retimed so its weight shift and turn of the hips land
with the blow, plus some extra twist and lean per move. Fingers close round
the grip with the same curl the game applies (scripts/combat/grip_modifier.gd).

--preview renders a strip of frames of each move with the survivor model and
the weapon in hand, to check the swings by eye.
"""

from __future__ import annotations

import math
import os
import sys

import bpy
from mathutils import Matrix, Quaternion, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
PLAYER = os.path.join(ROOT, "assets", "characters", "player.glb")
COMBAT = os.path.join(ROOT, "assets", "characters", "player_combat.glb")
WEAPONS = os.path.join(ROOT, "assets", "weapons", "weapons.glb")
OUT = os.path.join(ROOT, "assets", "characters", "weapon_clips.glb")
FPS = 30
## The cross punch's arm is fully out this far in (seconds), see Fists.MOVES.
CROSS_IMPACT = 0.27
CROSS_LENGTH = 1.0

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

## Distance along the shaft from the right hand to the left (models.py).
SECOND_GRIP = {"nail_bat": -0.1, "scaffold_pole": 0.46}

# Elbow hints: which way each elbow points, from its shoulder.
ELBOW_DOWN = Vector((-0.5, 0.35, -0.8))
ELBOW_OUT = Vector((-0.9, 0.2, -0.2))
ELBOW_UP = Vector((-0.75, 0.2, 0.6))


def key(t, pos, along, strike, elbow=ELBOW_DOWN, yaw=0.0, lean=0.0, left_elbow=None):
	"""One weapon key: time (s), grip position, shaft direction, striking
	side, the right elbow's hint, and extra body turn (degrees: yaw to his
	left is +, lean forward is +)."""
	return dict(t=t, pos=Vector(pos), along=Vector(along).normalized(), strike=Vector(strike), elbow=Vector(elbow).normalized(), yaw=yaw, lean=lean, left_elbow=Vector(left_elbow or (0.5, 0.35, -0.8)).normalized())


## How a fresh grip hangs ready in front of the body, before and after a move.
def ready(t, weapon="1h"):
	if weapon == "pole":
		return key(t, (-0.28, 0.12, 1.0), (0.18, -1.0, 0.2), (0.0, 0.0, -1.0), ELBOW_DOWN)
	if weapon == "bat":
		return key(t, (-0.16, -0.12, 1.12), (-0.25, 0.35, 0.9), (0.0, -1.0, 0.0), ELBOW_DOWN)
	return key(t, (-0.24, -0.24, 1.1), (0.05, -0.55, 0.8), (0.0, -1.0, -0.6), ELBOW_DOWN)


## weapon -> [(move name, length s, impact s, keys)]
MOVES = {
	"shiv": [
		("Shiv_Stab", 0.62, 0.2, [
			ready(0.0),
			key(0.1, (-0.2, 0.02, 1.2), (0.05, -0.9, 0.35), (0.0, -0.3, -1.0), ELBOW_DOWN, yaw=-12),
			key(0.2, (-0.1, -0.6, 1.3), (0.08, -1.0, 0.05), (0.0, 0.0, -1.0), ELBOW_DOWN, yaw=18, lean=8),
			key(0.3, (-0.12, -0.52, 1.28), (0.1, -1.0, 0.1), (0.0, 0.0, -1.0), ELBOW_DOWN, yaw=14, lean=6),
			ready(0.62),
		]),
		("Shiv_Rip", 0.72, 0.25, [
			ready(0.0),
			key(0.12, (-0.46, -0.22, 1.36), (-0.55, -0.8, 0.2), (0.75, -0.55, 0.0), ELBOW_OUT, yaw=-20),
			key(0.25, (-0.02, -0.55, 1.24), (0.35, -0.94, 0.0), (0.94, 0.3, -0.1), ELBOW_DOWN, yaw=15, lean=6),
			key(0.36, (0.2, -0.34, 1.1), (0.85, -0.45, -0.15), (0.4, 0.9, -0.1), ELBOW_DOWN, yaw=28, lean=4),
			ready(0.72),
		]),
	],
	"lead_pipe": [
		("Pipe_Swing", 0.9, 0.36, [
			ready(0.0),
			key(0.2, (-0.4, 0.06, 1.56), (-0.15, 0.55, 0.8), (-0.2, -0.8, 0.5), ELBOW_UP, yaw=-28, lean=-4),
			key(0.36, (-0.08, -0.52, 1.3), (0.55, -0.82, 0.12), (0.8, 0.4, -0.4), ELBOW_DOWN, yaw=16, lean=10),
			key(0.5, (0.22, -0.3, 1.0), (0.85, 0.15, -0.5), (0.2, 0.9, -0.3), ELBOW_DOWN, yaw=34, lean=12),
			ready(0.9),
		]),
		("Pipe_Backhand", 0.86, 0.34, [
			ready(0.0),
			key(0.18, (0.14, -0.08, 1.38), (0.75, 0.3, 0.6), (0.3, -0.9, 0.2), ELBOW_DOWN, yaw=30),
			key(0.34, (-0.24, -0.55, 1.36), (-0.6, -0.8, 0.12), (-0.8, 0.5, 0.0), ELBOW_OUT, yaw=-14, lean=6),
			key(0.48, (-0.45, -0.22, 1.5), (-0.75, 0.45, 0.45), (-0.4, 0.8, -0.3), ELBOW_OUT, yaw=-26),
			ready(0.86),
		]),
	],
	"meat_cleaver": [
		("Cleaver_Chop", 0.82, 0.34, [
			ready(0.0),
			key(0.2, (-0.22, 0.0, 1.76), (0.0, 0.5, 0.85), (0.0, -0.85, 0.5), ELBOW_UP, yaw=-14, lean=-8),
			key(0.34, (-0.12, -0.52, 1.18), (0.05, -0.95, -0.3), (0.0, -0.3, -0.95), ELBOW_DOWN, yaw=10, lean=16),
			key(0.46, (-0.1, -0.42, 0.98), (0.08, -0.6, -0.8), (0.0, 0.8, -0.6), ELBOW_DOWN, yaw=10, lean=18),
			ready(0.82),
		]),
		("Cleaver_Hack", 0.74, 0.3, [
			ready(0.0),
			key(0.16, (-0.46, -0.02, 1.5), (-0.3, 0.3, 0.9), (-0.3, -0.95, 0.0), ELBOW_UP, yaw=-24),
			key(0.3, (-0.06, -0.55, 1.26), (0.5, -0.85, -0.1), (0.75, 0.35, -0.55), ELBOW_DOWN, yaw=18, lean=10),
			key(0.42, (0.15, -0.35, 1.05), (0.85, -0.2, -0.45), (0.3, 0.85, -0.4), ELBOW_DOWN, yaw=28, lean=12),
			ready(0.74),
		]),
	],
	"pipe_wrench": [
		("Wrench_Slam", 1.15, 0.52, [
			ready(0.0),
			key(0.36, (-0.18, 0.12, 1.86), (0.0, 0.75, 0.6), (0.0, -0.6, 0.75), ELBOW_UP, yaw=-18, lean=-14),
			key(0.52, (-0.1, -0.5, 1.12), (0.05, -0.85, -0.5), (0.0, -0.5, -0.85), ELBOW_DOWN, yaw=10, lean=24),
			key(0.68, (-0.08, -0.4, 0.86), (0.08, -0.4, -0.9), (0.0, 0.9, -0.4), ELBOW_DOWN, yaw=8, lean=26),
			ready(1.15),
		]),
		("Wrench_Hook", 1.0, 0.42, [
			ready(0.0),
			key(0.26, (-0.5, 0.12, 1.5), (-0.5, 0.65, 0.55), (-0.3, -0.9, 0.0), ELBOW_OUT, yaw=-36),
			key(0.42, (-0.05, -0.56, 1.42), (0.55, -0.83, 0.0), (0.83, 0.55, 0.0), ELBOW_OUT, yaw=18, lean=6),
			key(0.58, (0.28, -0.24, 1.3), (0.9, 0.3, -0.2), (0.3, 0.95, 0.0), ELBOW_DOWN, yaw=40, lean=8),
			ready(1.0),
		]),
	],
	"nail_bat": [
		("Bat_Swing", 1.05, 0.44, [
			ready(0.0, "bat"),
			key(0.26, (-0.3, 0.12, 1.45), (0.15, 0.45, 0.88), (-0.85, 0.1, 0.0), ELBOW_DOWN, yaw=-40, left_elbow=(0.3, -0.2, -0.9)),
			key(0.44, (-0.04, -0.4, 1.22), (0.45, -0.88, 0.08), (0.88, 0.45, 0.0), ELBOW_DOWN, yaw=12, lean=6),
			key(0.6, (0.24, -0.16, 1.3), (0.8, 0.55, 0.25), (0.5, 0.85, 0.0), ELBOW_DOWN, yaw=42, lean=4),
			ready(1.05, "bat"),
		]),
		("Bat_Overhead", 1.1, 0.5, [
			ready(0.0, "bat"),
			key(0.32, (-0.12, 0.08, 1.8), (0.0, 0.75, 0.6), (0.0, -0.6, 0.75), ELBOW_UP, yaw=-10, lean=-12, left_elbow=(0.6, 0.2, 0.3)),
			key(0.5, (-0.08, -0.48, 1.15), (0.0, -0.9, -0.4), (0.0, -0.4, -0.9), ELBOW_DOWN, yaw=6, lean=22),
			key(0.66, (-0.06, -0.38, 0.92), (0.0, -0.5, -0.85), (0.0, 0.85, -0.5), ELBOW_DOWN, yaw=6, lean=24),
			ready(1.1, "bat"),
		]),
	],
	"scaffold_pole": [
		("Pole_Thrust", 0.95, 0.38, [
			ready(0.0, "pole"),
			key(0.22, (-0.26, 0.3, 1.02), (0.15, -1.0, 0.15), (0.0, 0.0, -1.0), ELBOW_DOWN, yaw=-14, lean=-4),
			key(0.38, (-0.16, -0.35, 1.2), (0.08, -1.0, 0.04), (0.0, 0.0, -1.0), ELBOW_DOWN, yaw=10, lean=14),
			key(0.52, (-0.17, -0.27, 1.18), (0.1, -1.0, 0.06), (0.0, 0.0, -1.0), ELBOW_DOWN, yaw=8, lean=12),
			ready(0.95, "pole"),
		]),
		("Pole_Sweep", 1.2, 0.5, [
			ready(0.0, "pole"),
			key(0.32, (-0.3, 0.1, 1.25), (-0.85, 0.4, 0.15), (-0.4, -0.85, 0.0), ELBOW_DOWN, yaw=-40, left_elbow=(0.3, -0.3, -0.8)),
			key(0.5, (-0.1, -0.3, 1.25), (0.2, -1.0, 0.05), (1.0, 0.2, 0.0), ELBOW_DOWN, yaw=10, lean=8),
			key(0.68, (0.15, -0.1, 1.2), (0.9, 0.2, -0.05), (-0.2, 0.9, 0.0), ELBOW_DOWN, yaw=40, lean=6),
			ready(1.2, "pole"),
		]),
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
	thumb = bones["thumb_01_" + side].head_local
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
	if palm.dot(thumb - (idx + pky) / 2) < 0:
		palm = -palm
	# Turning about `axis` swings the finger (along d) towards the palm.
	axis = lateral if lateral.cross(d).dot(palm) > 0 else -lateral
	out = {}
	for f in FINGERS:
		for j, angle in CURL.items():
			name = f"{f}_{j}_{side}"
			out[name] = (rest_rot(bones, name).inverted() @ axis, math.radians(angle))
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


def solve_arm(arm, side: str, hand_target: Matrix, pole: Vector, basis: dict) -> None:
	"""Two-bone IK: puts the hand bone at `hand_target` (armature space),
	with the elbow bending towards `pole`. Writes upper arm, forearm and
	hand rotations into `basis`."""
	bones = arm.data.bones
	ua, la, hd = f"upperarm_{side}", f"lowerarm_{side}", f"hand_{side}"
	l1 = (bones[la].head_local - bones[ua].head_local).length
	l2 = (bones[hd].head_local - bones[la].head_local).length
	shoulder = arm.pose.bones[ua].head.copy()
	target = hand_target.translation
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
	basis[hd] = basis_for(arm, hd, hand_target.to_3x3().normalized(), la_want)


# --- Keys ----------------------------------------------------------------------

def sample(keys, t):
	"""The weapon key at time t: Catmull-Rom through the positions, eased
	slerp between the orientations, linear for the rest."""
	if t <= keys[0]["t"]:
		return keys[0]
	if t >= keys[-1]["t"]:
		return keys[-1]
	i = max(k for k in range(len(keys) - 1) if keys[k]["t"] <= t)
	a, b = keys[i], keys[i + 1]
	u = (t - a["t"]) / (b["t"] - a["t"])
	p0 = keys[max(i - 1, 0)]["pos"]
	p3 = keys[min(i + 2, len(keys) - 1)]["pos"]
	p1, p2 = a["pos"], b["pos"]
	pos = 0.5 * ((2 * p1) + (-p0 + p2) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u * u + (-p0 + 3 * p1 - 3 * p2 + p3) * u ** 3)
	e = u * u * (3 - 2 * u)
	qa = frame(Vector(), a["along"], a["strike"]).to_quaternion()
	qb = frame(Vector(), b["along"], b["strike"]).to_quaternion()
	q = qa.slerp(qb, e)
	m = q.to_matrix()
	return dict(pos=pos, along=m.col[2], strike=-m.col[1], elbow=a["elbow"].lerp(b["elbow"], e).normalized(),
		yaw=a["yaw"] + (b["yaw"] - a["yaw"]) * e, lean=a["lean"] + (b["lean"] - a["lean"]) * e,
		left_elbow=a["left_elbow"].lerp(b["left_elbow"], e).normalized())


def base_time(t: float, impact: float, length: float) -> float:
	"""Retimes the cross punch so its blow lands with the move's."""
	if t <= impact:
		return t / impact * CROSS_IMPACT
	return CROSS_IMPACT + (t - impact) / (length - impact) * (CROSS_LENGTH - CROSS_IMPACT)


# --- Building --------------------------------------------------------------------

def set_action(obj, action) -> None:
	obj.animation_data_create()
	obj.animation_data.action = action
	if action is not None and hasattr(obj.animation_data, "action_slot") and action.slots:
		obj.animation_data.action_slot = action.slots[0]


def read_pose(arm) -> dict:
	return {pb.name: pb.rotation_quaternion.copy() for pb in arm.pose.bones}


def build_move(arm, cross, weapon: str, name: str, length: float, impact: float, keys) -> bpy.types.Action:
	scene = bpy.context.scene
	bones = arm.data.bones
	grip_r = grip_frame(bones, "r")
	grip_l = grip_frame(bones, "l")
	hand_in_grip_r = grip_r.inverted() @ bones["hand_r"].matrix_local
	hand_in_grip_l = grip_l.inverted() @ bones["hand_l"].matrix_local
	curls = curl_axes(bones, "r")
	two_handed = weapon in SECOND_GRIP
	if two_handed:
		curls.update(curl_axes(bones, "l"))
	frames = int(round(length * FPS))

	# The cross punch underneath, sampled at the retimed frames.
	set_action(arm, cross)
	start = cross.frame_range[0]
	base = []
	for f in range(frames + 1):
		bt = base_time(f / FPS, impact, length)
		whole = start + bt * FPS
		scene.frame_set(int(whole), subframe=whole - int(whole))
		base.append((read_pose(arm), arm.pose.bones["pelvis"].location.copy()))
	set_action(arm, None)

	poses = []
	for f in range(frames + 1):
		t = f / FPS
		k = sample(keys, t)
		basis, pelvis_loc = dict(base[f][0]), base[f][1]
		for n, (axis, angle) in curls.items():
			basis[n] = Quaternion(axis, angle)
		for pb in arm.pose.bones:
			pb.rotation_quaternion = basis[pb.name]
		arm.pose.bones["pelvis"].location = pelvis_loc
		bpy.context.view_layer.update()
		# Extra turn and lean, shared up the spine.
		for sp in ("spine_01", "spine_02", "spine_03"):
			pb = arm.pose.bones[sp]
			turn = Matrix.Rotation(math.radians(k["yaw"] / 3), 3, "Z") @ Matrix.Rotation(math.radians(-k["lean"] / 3), 3, "X")
			want = turn @ pb.matrix.to_3x3().normalized()
			basis[sp] = basis_for(arm, sp, want, pb.parent.matrix.to_3x3().normalized())
			pb.rotation_quaternion = basis[sp]
			bpy.context.view_layer.update()
		weapon_m = frame(k["pos"], k["along"], k["strike"])
		solve_arm(arm, "r", weapon_m @ hand_in_grip_r, k["elbow"], basis)
		if two_handed:
			second = weapon_m @ Matrix.Translation((0, 0, SECOND_GRIP[weapon]))
			solve_arm(arm, "l", second @ hand_in_grip_l, k["left_elbow"], basis)
		for n in ("upperarm_r", "lowerarm_r", "hand_r", "upperarm_l", "lowerarm_l", "hand_l"):
			arm.pose.bones[n].rotation_quaternion = basis[n]
		poses.append((basis, pelvis_loc))

	action = bpy.data.actions.new(name)
	action.use_fake_user = True
	set_action(arm, action)
	prev = {}
	for i, (basis, loc) in enumerate(poses):
		for n, q in basis.items():
			if n in prev and prev[n].dot(q) < 0:
				q = -q
			prev[n] = q
			pb = arm.pose.bones[n]
			pb.rotation_quaternion = q
			pb.keyframe_insert("rotation_quaternion", frame=i + 1)
		pb = arm.pose.bones["pelvis"]
		pb.location = loc
		pb.keyframe_insert("location", frame=i + 1)
	action.frame_range = (1, len(poses))
	print(f"MOVE {name}: {len(poses)} frames")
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
	before = set(bpy.data.objects)
	bpy.ops.import_scene.gltf(filepath=COMBAT, bone_heuristic="BLENDER")
	for o in set(bpy.data.objects) - before:
		bpy.data.objects.remove(o, do_unlink=True)
	for pb in arm.pose.bones:
		pb.rotation_mode = "QUATERNION"
	return arm, bpy.data.actions["Punch_Cross"]


def build_all(arm, cross, only=None):
	out = []
	for weapon, moves in MOVES.items():
		for name, length, impact, keys in moves:
			if only and name not in only:
				continue
			out.append((weapon, build_move(arm, cross, weapon, name, length, impact, keys)))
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


def preview(arm, built, out_dir: str) -> None:
	"""Renders each move as a strip of frames, weapon in hand."""
	scene = bpy.context.scene
	scene.render.engine = "CYCLES"
	scene.cycles.samples = 8
	scene.cycles.use_denoising = False
	scene.render.resolution_x = 360
	scene.render.resolution_y = 480
	scene.render.film_transparent = False
	world = bpy.data.worlds.new("W")
	world.color = (0.25, 0.25, 0.27)
	scene.world = world
	sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
	sun.data.energy = 4.0
	sun.rotation_euler = (math.radians(50), 0, math.radians(-30))
	scene.collection.objects.link(sun)
	cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
	scene.collection.objects.link(cam)
	scene.camera = cam
	before = set(bpy.data.objects)
	bpy.ops.import_scene.gltf(filepath=WEAPONS)
	models = {o.name: o for o in set(bpy.data.objects) - before if o.type == "MESH"}
	grip = grip_frame(arm.data.bones, "r")
	grip_in_hand = arm.data.bones["hand_r"].matrix_local.inverted() @ grip
	os.makedirs(out_dir, exist_ok=True)
	for weapon, action in built:
		for name, m in models.items():
			m.hide_render = name != weapon
		model = models[weapon]
		set_action(arm, action)
		n = int(action.frame_range[1])
		shots = [1] + [max(1, round(n * f)) for f in (0.2, 0.32, 0.42, 0.55, 0.8)]
		for view, (loc, look) in enumerate((((-2.2, -2.6, 1.6), (0, -0.2, 1.2)), ((3.0, -0.4, 1.5), (0, -0.3, 1.2)))):
			cam.location = loc
			cam.rotation_euler = (Vector(look) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
			for s in shots:
				scene.frame_set(s)
				hand = arm.matrix_world @ arm.pose.bones["hand_r"].matrix
				model.matrix_world = hand @ grip_in_hand
				scene.render.filepath = os.path.join(out_dir, f"{action.name}_{view}_{s:02d}.png")
				bpy.ops.render.render(write_still=True)
		print("PREVIEW", action.name)


def main() -> None:
	args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
	if args and args[0] == "--preview":
		arm, cross = load_rig(True)
		built = build_all(arm, cross, set(args[2:]) or None)
		preview(arm, built, args[1])
		return
	arm, cross = load_rig(False)
	built = build_all(arm, cross)
	export(arm, [a for _, a in built])


if __name__ == "__main__":
	main()
