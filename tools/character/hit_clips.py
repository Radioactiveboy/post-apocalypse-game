"""Builds assets/characters/reactions.glb: being knocked about, going down and
getting up again, from real motion capture.

python hit_clips.py -- player.glb TAKES_DIR out.glb

TAKES_DIR holds CMU's takes (77_16.bvh...) and ACCAD's (Male2_*.bvh); any it
lacks are downloaded into it. Staggers are Ohio State University's ACCAD
Motion Lab, "Male2" (CC BY 3.0: keep the credit in
scripts/menu/credits_panel.gd). Falls and getting up are CMU's.

Unlike the other clip files, these carry how far the body goes (and turns) in
the track of the bone "Root". CharacterModel takes that track out and
Reactions moves the character by it, so feet stay where the actor put them.
Two of the falls are somebody getting up, run backwards and faster the
nearer they get to the floor.
"""
import io, math, os, sys, urllib.request, zipfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector
import accad, mocap

PACK = "https://accad.osu.edu/sites/accad.osu.edu/files/Male2_bvh.zip"
MIRROR = "https://raw.githubusercontent.com/una-dinosauria/cmu-mocap/master/data/%03d/%s.bvh"
FISTS = {"curl": 1.6, "fist": True, "hand_follow": 1.0, "clavicle_drop": 0.4}
# How far his hips are turned from the opponent, stood on guard (as fight_clips.py).
SIDE_ON = 50.0
HANDS = ("E4_CrossRight", False, 0)
ARMS = [side + part for side in ("Left", "Right") for part in ("Shoulder", "Arm", "ForeArm", "Hand")]

# clip: (ACCAD take, mirrored, seconds from and to, how far his hips are
#        turned from where he faces, how much of their own swing his arms keep
#        on top of the guard: None leaves them alone)
STAGGERS = {
	"Hit_Step": ("E6_QuickRetreat", True, 4.20, 4.90, SIDE_ON, 0.6),
	"Stagger_Back": ("E6_QuickRetreat", True, 3.80, 4.95, SIDE_ON, 0.6),
	"Stumble_Back": ("C8_RunBackwardsToStand", False, 1.10, 2.35, 0.0, None),
	"Stagger_Left": ("C24_QuickSidestepLeft", False, 0.42, 1.25, 0.0, None),
	"Stagger_Right": ("C25_QuickSidestepRight", False, 0.57, 1.30, 0.0, None),
	"Stagger_Forward": ("C2_RunToStand", False, None, None, 0.0, None),
}
# clip: (CMU take, mirrored, seconds from and to, playback, "down" or "up", seconds of
#        it he's stood up straight in, what he's lying on). From later to earlier runs it backwards.
FALLS = {
	"Fall_Back": ("90_18", False, 0.50, 1.80, 1.0, (0.0, 0.4), "back"),
	"Fall_Knees": ("140_01", False, 4.35, 1.20, 2.5, (4.5, 5.0), "face"),
	"Fall_Side_Left": ("140_03", False, 6.05, 2.90, 2.7, (6.0, 6.4), "back"),
	"Fall_Side_Right": ("140_03", True, 6.05, 2.90, 2.7, (6.0, 6.4), "back"),
	"Get_Up_Back": ("77_18", False, 1.25, 4.90, 1.35, (5.2, 6.3), "back"),
	"Get_Up_Face": ("77_16", False, 1.15, 3.85, 1.15, (4.0, 4.6), "face"),
}
# How thick the body is about each joint, lying on it (m).
THICK = {"pelvis": 0.105, "spine_02": 0.105, "spine_03": 0.11, "head": 0.09, "calf": 0.055, "foot": 0.05, "ball": 0.004,
	"upperarm": 0.075, "lowerarm": 0.045, "hand": 0.03}


def fetch(folder, name):
	path = os.path.join(folder, name + ".bvh")
	if os.path.exists(path):
		return path
	os.makedirs(folder, exist_ok=True)
	if name.startswith("Male2"):
		with urllib.request.urlopen(PACK) as reply:
			pack = zipfile.ZipFile(io.BytesIO(reply.read()))
		for inside in pack.namelist():
			if inside.endswith(".bvh"):
				with open(os.path.join(folder, os.path.basename(inside)), "wb") as f:
					f.write(pack.read(inside))
	else:
		urllib.request.urlretrieve(MIRROR % (int(name.split("_")[0]), name), path)
	return path


def _q(v):
	return Quaternion([float(x) for x in v]).normalized()


def raise_hands(take, pose, play):
	"""The guard's arms, with `play` of their own swing (as fight_clips.py)."""
	chest = [_q(v) for v in take.rot["Spine1"]]
	for j in ARMS:
		own = [chest[f].inverted() @ _q(v) for f, v in enumerate(take.rot[j])]
		mean = np.array([q if q.dot(own[0]) > 0 else -q for q in own]).mean(0)
		away = _q(mean).inverted()
		take.rot[j] = np.array([chest[f] @ pose[j] @ Quaternion().slerp(away @ q, play) for f, q in enumerate(own)])


def mirror(take):
	"""Swaps his left and right."""
	def swap(j):
		return j.replace("Left", "#").replace("Right", "Left").replace("#", "Right")
	flip = np.array([1.0, 1.0, -1.0, -1.0])
	side = np.array([-1.0, 1.0, 1.0])
	take.rot = {swap(j): q * flip for j, q in take.rot.items()}
	take.pos = {swap(j): p * side for j, p in take.pos.items()}
	take.tpose_rot = {swap(j): Matrix([[m[r][c] * side[r] * side[c] for c in range(3)] for r in range(3)]) for j, m in take.tpose_rot.items()}
	take.tpose_pos = {swap(j): Vector((-p.x, p.y, p.z)) for j, p in take.tpose_pos.items()}


def retime(take, start, end, pace):
	"""Seconds start..end at `pace` (backwards if end comes first). Backwards,
	it gathers speed like something falling."""
	n = int(round(abs(end - start) / pace * mocap.FPS)) + 1
	u = np.linspace(0.0, 1.0, n)
	if end < start:
		u = 0.45 * u + 0.55 * u ** 2
	at = np.clip((start + (end - start) * u) * mocap.FPS, 0, take.frames - 1.001)
	low = at.astype(int)
	share = (at - low)[:, None]
	rot, pos = {}, {}
	for j in take.rot:
		q = take.rot[j][low] * (1 - share) + take.rot[j][low + 1] * share
		rot[j] = q / np.linalg.norm(q, axis=1, keepdims=True)
		pos[j] = take.pos[j][low] * (1 - share) + take.pos[j][low + 1] * share
	return rot, pos, n


def across(take, f):
	a = take.pos["LeftUpLeg"][f] - take.pos["RightUpLeg"][f]
	return math.atan2(a[1], a[0])


def head_way(take, f):
	u = take.pos["Neck1"][f] - take.pos["Hips"][f]
	return math.atan2(u[0], -u[1])


def split(arm, action, turned):
	"""Moves how far the hips go, and `turned` (radians, a frame at a time),
	off the pelvis and onto the root."""
	scene = bpy.context.scene
	first, last = int(action.frame_range[0]), int(action.frame_range[1])
	root, pelvis = arm.pose.bones["Root"], arm.pose.bones["pelvis"]
	was, lows = [], []
	for f in range(first, last + 1):
		scene.frame_set(f)
		was.append(pelvis.matrix.copy())
		low = 0.0
		for bone in arm.pose.bones:
			thick = THICK.get(bone.name, THICK.get(bone.name[:-2]))
			if thick is not None:
				low = max(low, thick - bone.head.z)
		lows.append(low)
	lows = np.array(lows)
	raised = np.maximum(mocap._smooth(lows[:, None], 1.5)[:, 0], lows * 0.7)
	way = np.array([[m.translation.x, m.translation.y] for m in was])
	way = mocap._smooth(way, 2.0)
	way -= way[0]
	rest = root.bone.matrix_local
	hips = np.array([[m.translation.x, m.translation.y] for m in was])
	for i, f in enumerate(range(first, last + 1)):
		moved = Matrix.Translation((way[i][0], way[i][1], 0.0)) @ Matrix.Rotation(turned[i], 4, "Z")
		basis = rest.inverted() @ moved @ rest
		root.rotation_mode = "QUATERNION"
		root.location = basis.translation
		root.rotation_quaternion = basis.to_quaternion()
		root.keyframe_insert("location", frame=f)
		root.keyframe_insert("rotation_quaternion", frame=f)
		goal = Matrix.Translation((0.0, 0.0, raised[i])) @ was[i]
		local = (moved @ rest @ rest.inverted() @ pelvis.bone.matrix_local).inverted() @ goal
		pelvis.location = local.translation
		pelvis.rotation_quaternion = local.to_quaternion()
		pelvis.keyframe_insert("location", frame=f)
		pelvis.keyframe_insert("rotation_quaternion", frame=f)
	print("  %s: %.2f s, goes %.2f ahead %.2f left, turns %.0f deg, raised up to %.3f, hips start %.2f %.2f" % (action.name, (last - first) / mocap.FPS, -way[-1][1], way[-1][0], math.degrees(turned[-1]), raised.max(), hips[0][0], hips[0][1]))


def main():
	model, folder, out = sys.argv[sys.argv.index("--") + 1:][:3]
	cal = accad.Calibration(fetch(folder, "Male2_A1_Stand"), fetch(folder, "Male2_Extended_1"))
	bpy.ops.wm.read_factory_settings(use_empty=True)
	bpy.ops.import_scene.gltf(filepath=os.path.abspath(model), bone_heuristic="BLENDER")
	arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
	bpy.context.scene.render.fps = mocap.FPS
	for action in list(bpy.data.actions):
		bpy.data.actions.remove(action)
	ready = cal.take(fetch(folder, "Male2_" + HANDS[0]), HANDS[1])
	chest = _q(ready.rot["Spine1"][HANDS[2]]).inverted()
	hands = {j: chest @ _q(ready.rot[j][HANDS[2]]) for j in ARMS}

	actions = []
	for name, (source, mirrored, start, end, side_on, play) in STAGGERS.items():
		take = cal.take(fetch(folder, "Male2_" + source), mirrored)
		if play is not None:
			raise_hands(take, hands, play)
		if start is None:
			# The last of a run: from when he's down to a stumble.
			pace = np.linalg.norm(np.gradient(take.pos["Hips"][:, :2], axis=0), axis=1) * mocap.FPS / take.leg
			start = (int(np.flatnonzero(pace > 2.0)[-1])) / mocap.FPS
			end = min(start + 1.1, (take.frames - 1) / mocap.FPS)
		a, b = int(start * mocap.FPS), min(take.frames - 1, int(end * mocap.FPS))
		facing = float(np.mean([accad.heading(take, f) for f in range(max(b - 8, a), b + 1)]))
		clip = mocap.Clip(take, a, b, facing + math.radians(side_on), loop=False, upright=0.0)
		clip.hips[:, :2] -= clip.hips[0, :2]
		action = mocap.bake(arm, clip, name, **FISTS)
		split(arm, action, np.zeros(b - a + 1))
		actions.append(action)
	for name, (source, mirrored, start, end, pace, stand, lies) in FALLS.items():
		take = mocap.Take(fetch(folder, source), 1.0)
		if mirrored:
			mirror(take)
		rot, pos, n = retime(take, start, end, pace)
		# What's straight, and where the floor is, comes from him standing: kept at the end.
		s0, s1 = int(stand[0] * mocap.FPS), int(stand[1] * mocap.FPS)
		for j in rot:
			rot[j] = np.concatenate([rot[j], take.rot[j][s0:s1 + 1]])
			pos[j] = np.concatenate([pos[j], take.pos[j][s0:s1 + 1]])
		take.rot, take.pos, take.frames = rot, pos, n + s1 - s0 + 1
		up = name.startswith("Get_Up")
		flat = 0 if up else n - 1
		lying = head_way(take, flat) + (math.pi if lies == "back" else 0.0)
		standing = across(take, n - 1 if up else 0)
		begin, finish = (lying, standing) if up else (standing, lying)
		turn = (finish - begin + math.pi) % (2 * math.pi) - math.pi
		clip = mocap.Clip(take, 0, take.frames - 1, begin, loop=False, stand=(n / mocap.FPS, (take.frames - 1) / mocap.FPS))
		clip.hips[:, :2] -= clip.hips[0, :2]
		def ground(lows, _hips):
			return np.full(len(lows), -float(np.median(lows[n:])))
		action = mocap.bake(arm, clip, name, ground=ground, curl=0.6, plant=up)
		# The standing part has done its job.
		action.frame_range = (1, n)
		t = np.linspace(0.0, 1.0, n)
		split(arm, action, turn * t * t * (3 - 2 * t))
		for curves in action.layers[0].strips[0].channelbags[0].fcurves if hasattr(action, "layers") and action.layers else action.fcurves:
			for i in range(len(curves.keyframe_points) - 1, -1, -1):
				if curves.keyframe_points[i].co.x > n + 0.5:
					curves.keyframe_points.remove(curves.keyframe_points[i], fast=True)
			curves.update()
		actions.append(action)
	mocap.export(arm, actions, os.path.abspath(out))


main()
