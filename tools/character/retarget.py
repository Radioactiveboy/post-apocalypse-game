"""Retargets Quaternius' Universal Animation Library onto the MPFB rig.

Used by finish.py. UAL (CC0, quaternius.com) ships its clips on a UE-style
mannequin in a T-pose; our MPFB `game_engine` rig uses the same bone names but
stands in an A-pose with different proportions, so clips can't be copied
key-for-key. For each frame:

1. Every target bone's rest pose is first turned so the bone points the same way
   as the matching mannequin bone does in its T-pose (this undoes the A-pose vs
   T-pose difference and different bone rolls).
2. From then on the bone copies the mannequin bone's world-space rotation, so
   arms, legs, spine and fingers end up pointing exactly where the clip says.
3. Hip movement is scaled by the ratio of leg lengths so feet stay on the ground.
"""
import math
import bpy
from mathutils import Matrix, Quaternion, Vector

FINGERS = ("thumb", "index", "middle", "ring", "pinky")


def _bone_map():
	"""target bone -> (source bone, (target dir from, to), (source dir from, to)).

	A direction pair of None keeps the rest orientations as they are (the torso
	and head, which stand upright on both rigs). A direction end of None means
	the bone's own tail.
	"""
	m = {
		"pelvis": ("pelvis", None, None),
		"spine_01": ("spine_01", None, None),
		"spine_02": ("spine_02", None, None),
		"spine_03": ("spine_03", None, None),
		"neck_01": ("neck_01", None, None),
		"head": ("Head", None, None),
	}
	for s in ("l", "r"):
		chain = [
			("clavicle", "upperarm"), ("upperarm", "lowerarm"), ("lowerarm", "hand"), ("hand", "middle_01"),
			("thigh", "calf"), ("calf", "foot"), ("foot", "ball"),
		]
		for a, b in chain:
			m[f"{a}_{s}"] = (f"{a}_{s}", (f"{a}_{s}", f"{b}_{s}" if b else None), (f"{a}_{s}", f"{b}_{s}" if b else f"{a}_leaf_{s}"))
		m[f"ball_{s}"] = (f"ball_{s}", (f"ball_{s}", None), (f"ball_{s}", f"ball_leaf_{s}"))
		for f in FINGERS:
			for i in (1, 2, 3):
				t = f"{f}_0{i}_{s}"
				nxt = f"{f}_0{i + 1}_{s}" if i < 3 else None
				src_nxt = f"{f}_0{i + 1}_{s}" if i < 3 else f"{f}_04_leaf_{s}"
				m[t] = (t, (t, nxt), (t, src_nxt))
	return m


BONE_MAP = _bone_map()


def _dir(bones, a, b):
	ha = bones[a].head_local
	hb = bones[b].head_local if b else bones[a].tail_local
	return (hb - ha).normalized()


def _rest_rot(bones, name):
	return bones[name].matrix_local.to_3x3().normalized()


def _leg(bones):
	return bones["pelvis"].head_local.z - bones["foot_l"].head_local.z


def import_source(path):
	"""Imports a UAL .glb and returns its armature (meshes are removed).

	Its clips are renamed "UAL_<clip>" so our own clips can reuse the names.
	"""
	before = set(bpy.data.objects)
	before_actions = set(bpy.data.actions)
	bpy.ops.import_scene.gltf(filepath=path)
	for action in [a for a in bpy.data.actions if a not in before_actions]:
		action.name = "UAL_" + action.name
	new = [o for o in bpy.data.objects if o not in before]
	src = next(o for o in new if o.type == "ARMATURE")
	for o in new:
		if o is not src:
			bpy.data.objects.remove(o, do_unlink=True)
	return src


def _set_action(obj, action):
	obj.animation_data_create()
	obj.animation_data.action = action
	if hasattr(obj.animation_data, "action_slot") and action.slots:
		obj.animation_data.action_slot = action.slots[0]


def root_speed(src, clip):
	"""Ground speed (m/s at the source's scale) of a root-motion clip."""
	action = bpy.data.actions["UAL_" + clip]
	_set_action(src, action)
	start, end = (int(round(v)) for v in action.frame_range)
	scene = bpy.context.scene
	scene.frame_set(start)
	a = src.pose.bones["root"].head.copy()
	scene.frame_set(end)
	b = src.pose.bones["root"].head.copy()
	return Vector((b.x - a.x, b.y - a.y)).length / ((end - start) / scene.render.fps)


def _mean(quats):
	ref = quats[0]
	acc = Quaternion((0.0, 0.0, 0.0, 0.0))
	for q in quats:
		acc = acc + (q if ref.dot(q) >= 0 else -q)
	return acc.normalized()


def _soften(poses, soften):
	"""Calms a clip down bone by bone.

	soften: {bone name prefix: (swing, settle)}. swing scales how far the bone
	moves away from its average pose over the clip (0.6 = 60% of the swing);
	settle moves that average pose part of the way back to the rest pose
	(0.5 = halfway), e.g. to straighten a forward lean. The prefix "pelvis_bob"
	scales the hip's up and down movement instead.
	"""
	names = poses[0][0].keys()
	for bone in names:
		rule = next((v for k, v in soften.items() if bone.startswith(k)), None)
		if rule is None:
			continue
		swing, settle = rule
		mean = _mean([p[0][bone] for p in poses])
		target = Quaternion().slerp(mean, 1.0 - settle) if mean.w >= 0 else Quaternion().slerp(-mean, 1.0 - settle)
		for basis, _ in poses:
			q = basis[bone]
			offset = mean.inverted() @ (q if mean.dot(q) >= 0 else -q)
			basis[bone] = (target @ Quaternion().slerp(offset, swing)).normalized()
	if "pelvis_bob" in soften:
		bob = soften["pelvis_bob"][0]
		mean_z = sum(loc.y for _, loc in poses) / len(poses)
		for _, loc in poses:
			loc.y = mean_z + (loc.y - mean_z) * bob


def retarget(arm, src, clip, name, loop=True, pitch=None, soften=None):
	"""Bakes UAL clip `clip` from armature `src` onto `arm` as action `name`.

	pitch: {bone: degrees} tilts those bones up (+) or down in world space on
	top of the clip, e.g. to lift the head of an idle that looks at the floor.
	soften: see _soften().
	"""
	pitch = {k: Matrix.Rotation(math.radians(-v), 3, "X") for k, v in (pitch or {}).items()}
	tb, sb = arm.data.bones, src.data.bones
	scene = bpy.context.scene
	action = bpy.data.actions["UAL_" + clip]
	_set_action(src, action)
	start, end = (int(round(v)) for v in action.frame_range)

	tgt_rest = {b.name: _rest_rot(tb, b.name) for b in tb}
	src_rest = {b.name: _rest_rot(sb, b.name) for b in sb}
	align = {}
	for t, (s, tdir, sdir) in BONE_MAP.items():
		align[t] = Matrix.Identity(3) if tdir is None else _dir(tb, *tdir).rotation_difference(_dir(sb, *sdir)).to_matrix()
	scale = _leg(tb) / _leg(sb)
	src_pelvis = sb["pelvis"].head_local
	tgt_pelvis_rest = tb["pelvis"].matrix_local.to_3x3()

	for pb in arm.pose.bones:
		pb.rotation_mode = "QUATERNION"
		pb.rotation_quaternion = (1, 0, 0, 0)
		pb.location = (0, 0, 0)
	out = bpy.data.actions.new(name)
	out.use_fake_user = True
	_set_action(arm, out)

	# A looping clip's last frame repeats its first, so it is keyed from the
	# first frame's pose to make the seam exact.
	frames = list(range(start, end + 1))
	poses = []
	for f in frames:
		scene.frame_set(f)
		glob, basis = {}, {}
		for b in tb:
			n = b.name
			parent = b.parent.name if b.parent else None
			pg = glob[parent] if parent else Matrix.Identity(3)
			pr = tgt_rest[parent] if parent else Matrix.Identity(3)
			if n in BONE_MAP and BONE_MAP[n][0] in src.pose.bones:
				s = BONE_MAP[n][0]
				want = src.pose.bones[s].matrix.to_3x3().normalized() @ src_rest[s].inverted() @ align[n] @ tgt_rest[n]
				if n in pitch:
					want = pitch[n] @ want
				q = (tgt_rest[n].inverted() @ pr @ pg.inverted() @ want).to_quaternion()
			else:
				q = Quaternion()
			basis[n] = q.normalized()
			glob[n] = pg @ pr.inverted() @ tgt_rest[n] @ basis[n].to_matrix()
		offset = (src.pose.bones["pelvis"].head - src_pelvis) * scale
		poses.append((basis, tgt_pelvis_rest.inverted() @ offset))
	if soften:
		_soften(poses, soften)
	if loop and len(poses) > 1:
		poses[-1] = poses[0]

	prev = {}
	for i, (basis, loc) in enumerate(poses):
		for k, q in basis.items():
			if k in prev and prev[k].dot(q) < 0:
				q = -q  # stay on one hemisphere so keys blend the short way
			prev[k] = q
			pb = arm.pose.bones[k]
			pb.rotation_quaternion = q
			pb.keyframe_insert("rotation_quaternion", frame=i + 1)
		pb = arm.pose.bones["pelvis"]
		pb.location = loc
		pb.keyframe_insert("location", frame=i + 1)
	out.frame_range = (1, len(poses))
	print(f"RETARGET {clip} -> {name}: {len(poses)} frames")
	return out
