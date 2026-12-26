"""Puts motion capture (CMU's database, as .bvh) onto the MPFB rig.

The CMU Graphics Lab Motion Capture Database (mocap.cs.cmu.edu) is free for
any use. Bruce Hahne's .bvh conversion adds a T-pose as the first frame of
every file, which is what makes retargeting possible: each bone copies how far
the actor's bone has turned since that T-pose, in world space.

A take is turned into a game clip in these steps:

1. `Take(path)` reads the .bvh and works out every joint's world rotation and
   position on every frame (in Blender's axes: Z up, facing -Y).
2. `cycle()` finds the steadiest stride of a walk or run, `window()` the
   stretch of a standing take that ends closest to how it started. Both then
   bend the stretch a little so its last frame is exactly its first.
3. `bake()` writes it onto the armature as an action at 30 fps: hips scaled to
   our leg length, shoulders dropped when the arms hang (the rig rests in an
   A-pose), relaxed fingers (CMU did not capture any), feet kept on the floor.
"""
import math
import numpy as np
import bpy
from mathutils import Matrix, Quaternion, Vector

FPS = 30
# BVH (Y up, facing +Z) -> Blender (Z up, facing -Y).
AXES = np.array([[1.0, 0.0, 0.0], [0.0, 0.0, -1.0], [0.0, 1.0, 0.0]])

# The 100STYLE dataset's joint names -> CMU's, which the rest of this file uses.
ALIASES = {"Chest": "LowerBack", "Chest2": "Spine", "Chest4": "Spine1", "Neck": "Neck1"}
for _side in ("Left", "Right"):
	ALIASES.update({_side + a: _side + b for a, b in (("Collar", "Shoulder"), ("Shoulder", "Arm"), ("Elbow", "ForeArm"),
		("Wrist", "Hand"), ("Hip", "UpLeg"), ("Knee", "Leg"), ("Ankle", "Foot"), ("Toe", "ToeBase"))})

# Ohio State's ACCAD takes.
ACCAD_ALIASES = {"ToSpine": "LowerBack", "Neck": "Neck1"}

# target bone -> (source joint, source joint its T-pose direction points to)
# None keeps the rest orientation (torso and head stand upright on both).
BONES = {
	"pelvis": ("Hips", None), "spine_01": ("LowerBack", None), "spine_02": ("Spine", None),
	"spine_03": ("Spine1", None), "neck_01": ("Neck1", None), "head": ("Head", None),
}
for _s, _side in (("l", "Left"), ("r", "Right")):
	BONES.update({
		f"clavicle_{_s}": (f"{_side}Shoulder", f"{_side}Arm"),
		f"upperarm_{_s}": (f"{_side}Arm", f"{_side}ForeArm"),
		f"lowerarm_{_s}": (f"{_side}ForeArm", f"{_side}Hand"),
		f"hand_{_s}": (f"{_side}Hand", f"{_side}ForeArm"),  # direction is flipped below
		f"thigh_{_s}": (f"{_side}UpLeg", f"{_side}Leg"),
		f"calf_{_s}": (f"{_side}Leg", f"{_side}Foot"),
		f"foot_{_s}": (f"{_side}Foot", f"{_side}ToeBase"),
		f"ball_{_s}": (f"{_side}ToeBase", None),
	})
# Where a target bone points in its rest pose: towards this bone's head.
TARGET_AIM = {"clavicle": "upperarm", "upperarm": "lowerarm", "lowerarm": "hand", "hand": "middle_01",
              "thigh": "calf", "calf": "foot", "foot": "ball"}
# Height of 100STYLE's hips in its T-pose, standing on the floor (its units, cm).
STYLE_HIPS = 96.7
FINGER_BEND = {"01": 0.6, "02": 1.0, "03": 0.8}
# A closed fist, for bake(fist=True): degrees per joint towards the palm.
FIST_BEND = {"01": 74.0, "02": 92.0, "03": 45.0}
# Which way each part of the thumb lies then: along the hand, out of the palm,
# and over towards the little finger.
FIST_THUMB = {"01": (0.75, 0.6, 0.0), "02": (0.8, 0.45, 0.45), "03": (0.25, 0.0, 0.95)}
# Direction of a relaxed collarbone (left side) once the arm hangs down.
CLAVICLE_DOWN = Vector((1.0, -0.06, -0.38)).normalized()


def _euler(axis, deg):
	a = np.radians(deg)
	c, s = np.cos(a), np.sin(a)
	m = np.zeros((len(a), 3, 3))
	i, j, k = {"X": (0, 1, 2), "Y": (1, 2, 0), "Z": (2, 0, 1)}[axis]
	m[:, i, i] = 1.0
	m[:, j, j] = c; m[:, j, k] = -s
	m[:, k, j] = s; m[:, k, k] = c
	return m


def _quats(mats):
	"""(F,3,3) rotation matrices -> (F,4) quaternions on one hemisphere."""
	out = np.array([Matrix(m).to_quaternion() for m in mats])
	for i in range(1, len(out)):
		if np.dot(out[i], out[i - 1]) < 0:
			out[i] = -out[i]
	return out


def _smooth(a, sigma):
	if sigma <= 0:
		return a
	r = int(sigma * 3)
	k = np.exp(-0.5 * (np.arange(-r, r + 1) / sigma) ** 2)
	k /= k.sum()
	pad = np.concatenate([np.repeat(a[:1], r, 0), a, np.repeat(a[-1:], r, 0)])
	return np.stack([np.convolve(pad[:, c], k, mode="valid") for c in range(a.shape[1])], 1)


def _power(q, t):
	"""Quaternion q turned by only t times its angle (t may be negative)."""
	if q.w < 0:
		q = -q
	axis, angle = q.to_axis_angle()
	return Quaternion(axis, angle * t)


class Take:
	"""One .bvh take: world rotations `rot[joint]` (F,4 quaternions) and
	positions `pos[joint]` (F,3) at 30 fps, in Blender axes. Frame 0 of the
	file (the T-pose) is kept apart as `tpose_rot` / `tpose_pos`."""

	def __init__(self, path, smooth=2.0):
		self.path = path
		names, parents, offsets, channels = [], [], [], []
		stack, frames, in_motion = [], [], False
		with open(path) as f:
			for line in f:
				t = line.split()
				if not t:
					continue
				if in_motion:
					if t[0] == "Frame":
						dt = float(t[2])
					elif t[0] != "Frames:":
						frames.append([float(v) for v in t])
				elif t[0] in ("ROOT", "JOINT"):
					names.append(t[1]); parents.append(stack[-1] if stack else -1)
					stack.append(len(names) - 1)
				elif t[0] == "End":
					names.append(None); parents.append(stack[-1]); stack.append(len(names) - 1)
					channels.append([])
				elif t[0] == "OFFSET":
					offsets.append([float(v) for v in t[1:4]])
				elif t[0] == "CHANNELS":
					channels.append(t[2:])
				elif t[0] == "}":
					stack.pop()
				elif t[0] == "MOTION":
					in_motion = True
		data = np.array(frames)
		if "Chest4" in names:
			# 100STYLE: every joint at zero is a T-pose, but it isn't in the file.
			names = [ALIASES.get(n, n) for n in names]
			data = np.concatenate([np.zeros((1, data.shape[1])), data])
			data[0, 1] = STYLE_HIPS
		elif "ToSpine" in names:
			# ACCAD: no T-pose either; accad.calibrate() works one out.
			names = [ACCAD_ALIASES.get(n, n) for n in names]
			data = np.concatenate([data[:1], data])
		step = max(1, int(round(1.0 / FPS / dt)))
		count = len(data)
		col = 0
		world_r, world_p = [], []
		self.rot, self.pos, self.tpose_rot, self.tpose_pos = {}, {}, {}, {}
		for j, name in enumerate(names):
			local = np.tile(np.eye(3), (count, 1, 1))
			p = np.tile(np.array(offsets[j]), (count, 1))
			for ch in channels[j]:
				v = data[:, col]; col += 1
				if ch.endswith("position"):
					p[:, "XYZ".index(ch[0])] = v
				else:
					local = local @ _euler(ch[0], v)
			if parents[j] < 0:
				r = local
			else:
				r = world_r[parents[j]] @ local
				p = world_p[parents[j]] + np.einsum("fij,fj->fi", world_r[parents[j]], p)
			world_r.append(r); world_p.append(p)
			if name is None:
				name = names[parents[j]] + "_End"
			rb = AXES @ r @ AXES.T
			pb = p @ AXES.T
			self.tpose_rot[name] = Matrix(rb[0])
			self.tpose_pos[name] = Vector(pb[0])
			self.rot[name] = _smooth(_quats(rb[1:]), smooth)[::step]
			self.pos[name] = _smooth(pb[1:], smooth)[::step]
			self.rot[name] /= np.linalg.norm(self.rot[name], axis=1, keepdims=True)
		self.frames = len(self.pos["Hips"])
		self.leg = self.tpose_pos["Hips"].z - self.tpose_pos["LeftFoot"].z

	def _facing(self):
		"""Which way the body faces on each frame (radians about Z, 0 = -Y),
		with the sway of each step smoothed out."""
		fwd = np.array([Quaternion(q) @ Vector((0, -1, 0)) for q in self.rot["Hips"]])
		return _smooth(np.unwrap(np.arctan2(fwd[:, 0], -fwd[:, 1]))[:, None], 10)[:, 0]

	def step(self, direction, shortest=0.7, longest=1.4, start=0.3, end=None, speed=None, turning=0.0, arms=None, upright=1.0):
		"""Like cycle(), for steps in any direction: `direction` is where the
		body travels against where it faces, in degrees (0 ahead, 90 to its
		left, 180 back), or None to step round on the spot, turning by at
		least `turning` degrees a second (+ to its left). These takes are
		walked in curves, so the curve is straightened out. `speed` picks
		strides close to that many leg lengths a second. `arms` is the side
		whose arm swing both arms should have (Clip.match_arms). `upright`
		below 1 keeps that much less of the back straightened (a stoop)."""
		face, hips = self._facing(), self.pos["Hips"]
		c, s = np.cos(-face), np.sin(-face)
		def local(v):
			return np.stack([v[:, 0] * c - v[:, 1] * s, v[:, 0] * s + v[:, 1] * c, v[:, 2]], 1)
		pose = np.concatenate([local(self.pos[j] - hips) for j in ("LeftFoot", "RightFoot", "LeftHand", "RightHand", "Head", "LeftLeg", "RightLeg")] + [hips[:, 2:3] * 2.0], 1) / self.leg
		feat = np.concatenate([pose, np.gradient(pose, axis=0) * FPS * 0.15], 1)
		lo, hi = int(start * FPS), self.frames - 1 if end is None else min(self.frames - 1, int(end * FPS))
		moved = local(np.gradient(hips, axis=0) * FPS / self.leg)
		total = np.concatenate([np.zeros((1, 3)), np.cumsum(moved, 0)])
		best = (1e9, 0, 0)
		for a in range(lo, hi - int(shortest * FPS)):
			for b in range(a + int(shortest * FPS), min(hi, a + int(longest * FPS)) + 1):
				v = (total[b] - total[a]) / (b - a)
				spin = math.degrees(face[b] - face[a]) * FPS / (b - a)
				pace = math.hypot(v[0], v[1])
				if direction is None:
					if pace > 0.12 or spin * math.copysign(1.0, turning) < abs(turning):
						continue
					penalty = 0.0
				else:
					off = (math.degrees(math.atan2(v[0], -v[1])) - direction + 180.0) % 360.0 - 180.0
					if pace < 0.3 or abs(off) > 14.0:
						continue
					penalty = abs(off) * 0.01 + abs(spin) * 0.002 + (abs(pace - speed) * 2.0 if speed else 0.0)
				cost = float(np.linalg.norm(feat[b] - feat[a])) + penalty
				if cost < best[0]:
					best = (cost, a, b)
		cost, a, b = best
		assert cost < 1e8, "no such stride in " + self.path
		if direction is not None:
			# Start as the left foot comes down: furthest along the way it's going.
			v = total[b] - total[a]
			reach = local(self.pos["LeftFoot"] - hips) @ (v / np.linalg.norm(v))
			first = a + int(np.argmax(reach[a:b]))
			if first + (b - a) < self.frames:
				a, b = first, first + (b - a)
			elif first - (b - a) >= 0:
				a, b = first - (b - a), first
		spin = (face[b] - face[a]) / (b - a)
		clip = Clip(self, a, b, heading=float(face[a:b + 1].mean()), spin=spin, upright=upright)
		travel = clip.travel
		clip.speed = float(np.linalg.norm(travel[:2])) / self.leg / ((b - a) / FPS) if direction is not None else 0.0
		clip.direction = math.degrees(math.atan2(travel[0], -travel[1]))
		clip.remove_travel()
		if arms:
			clip.match_arms(arms)
		print("STEP %s %s frames %d-%d (%.2fs) cost %.3f, %.0f deg, turning %.0f deg/s" % (self.path.split("/")[-1], direction, a, b, (b - a) / FPS, cost, clip.direction, math.degrees(spin) * FPS))
		return clip

	def _features(self):
		"""Pose and its speed per frame, relative to the hips."""
		hips = self.pos["Hips"]
		parts = [self.pos[j] - hips for j in ("LeftFoot", "RightFoot", "LeftHand", "RightHand", "Head", "LeftLeg", "RightLeg", "LeftForeArm", "RightForeArm")]
		parts.append(hips[:, 2:3] * 2.0)
		pose = np.concatenate(parts, 1) / self.leg
		speed = np.gradient(pose, axis=0) * FPS * 0.15
		return np.concatenate([pose, speed], 1)

	def _best(self, shortest, longest, start, end, travel=0.0):
		feat = self._features()
		hips = self.pos["Hips"][:, :2]
		lo = int(start * FPS)
		hi = self.frames - 1 if end is None else min(self.frames - 1, int(end * FPS))
		best = (1e9, 0, 0)
		for a in range(lo, hi - int(shortest * FPS)):
			b0, b1 = a + int(shortest * FPS), min(hi, a + int(longest * FPS))
			if b1 <= b0:
				continue
			cost = np.linalg.norm(feat[b0:b1 + 1] - feat[a], axis=1)
			if travel:
				# Only strides that actually cover ground count.
				cost = cost + 1e6 * (np.linalg.norm(hips[b0:b1 + 1] - hips[a], axis=1) < travel * self.leg)
			i = int(np.argmin(cost))
			if cost[i] < best[0]:
				best = (float(cost[i]), a, b0 + i)
		return best

	def cycle(self, shortest=0.8, longest=1.5, start=0.3, end=None, upright=1.0):
		"""The stride of a walk or run that repeats best, as a Clip that stays
		in place. `clip.speed` is the ground speed it was walked at."""
		cost, a, b = self._best(shortest, longest, start, end, travel=0.9)
		travel = self.pos["Hips"][b] - self.pos["Hips"][a]
		travel[2] = 0.0
		# Every stride starts as the left foot reaches furthest forward, so
		# walks and runs are in step and can be swapped mid-stride.
		ahead = (self.pos["LeftFoot"] - self.pos["Hips"])[:, :2] @ (travel[:2] / np.linalg.norm(travel[:2]))
		first = a + int(np.argmax(ahead[a:b]))
		if first + (b - a) < self.frames:
			a, b = first, first + (b - a)
		elif first - (b - a) >= 0:
			a, b = first - (b - a), first
		clip = Clip(self, a, b, heading=math.atan2(travel[0], -travel[1]), upright=upright)
		clip.speed = float(np.linalg.norm(travel)) / self.leg / ((b - a) / FPS)
		clip.remove_travel()
		clip.direction = math.degrees(math.atan2(clip.travel[0], -clip.travel[1]))
		print("CYCLE %s frames %d-%d (%.2fs) cost %.3f" % (self.path.split("/")[-1], a, b, (b - a) / FPS, cost))
		return clip

	def window(self, shortest=5.0, longest=10.0, start=0.5, end=None, stand=None, upright=1.0):
		"""The stretch of a standing take that ends closest to how it began.
		`stand` is for one that isn't spent upright (see Clip)."""
		cost, a, b = self._best(shortest, longest, start, end)
		fwd = np.array([Quaternion(q) @ Vector((0, -1, 0)) for q in self.rot["Hips"][a:b + 1]]).mean(0)
		clip = Clip(self, a, b, heading=math.atan2(fwd[0], -fwd[1]), upright=upright, stand=stand)
		clip.centre()
		print("WINDOW %s frames %d-%d (%.2fs) cost %.3f" % (self.path.split("/")[-1], a, b, (b - a) / FPS, cost))
		return clip

	def span(self, start, end, stand=None, upright=1.0):
		"""Seconds start..end as they are, for one-shot clips."""
		a, b = int(start * FPS), min(self.frames - 1, int(end * FPS))
		fwd = np.array([Quaternion(q) @ Vector((0, -1, 0)) for q in self.rot["Hips"][a:b + 1]]).mean(0)
		clip = Clip(self, a, b, heading=math.atan2(fwd[0], -fwd[1]), loop=False, upright=upright, stand=stand)
		clip.centre()
		return clip


class Clip:
	"""Frames a..b of a take, turned to face -Y and (if `loop`) bent so the
	last frame equals the first. `speed` is in leg lengths a second.

	The T-pose CMU added to each take has every joint at zero, which is not
	how the actor really stood, so a torso copied from it slouches. `upright`
	takes out that much of the torso's average tilt over the clip, leaving
	the movement around it. Somebody bent over, crouched or sitting has a tilt
	that belongs there: for them `stand` gives seconds (from, to) of the same
	take where the actor stands straight, and what's wrong is measured there."""
	TORSO = ("Hips", "LowerBack", "Spine", "Spine1", "Neck", "Neck1", "Head")

	LEGS = ("LeftUpLeg", "LeftLeg", "RightUpLeg", "RightLeg")
	# Degrees the hips sit ahead of the ankles, on average, once calibrated.
	LEG_LEAN = 1.5

	def __init__(self, take, a, b, heading, loop=True, upright=1.0, spin=0.0, stand=None):
		self.take = take
		self.speed = 0.0
		# Way of travel in degrees (0 ahead, 90 to the left).
		self.direction = 0.0
		# How fast the body turned over it (radians a frame), taken out here.
		self.spin = spin
		self.loop = loop
		turn = Quaternion((0, 0, 1), -heading)
		n = b - a + 1
		tm = np.array(turn.to_matrix())
		# The legs get the same treatment: on average the hips are over the feet.
		rise = (take.pos["Hips"][a:b + 1] - 0.5 * (take.pos["LeftFoot"][a:b + 1] + take.pos["RightFoot"][a:b + 1])).mean(0) @ tm.T
		legs = _power(Quaternion((1, 0, 0), math.radians(self.LEG_LEAN) - math.atan2(-rise[1], rise[2])), upright)
		print("  legs leaned %.1f deg in the take" % math.degrees(math.atan2(-rise[1], rise[2])))
		self.rot = {}
		fixes = self._standing_fixes(take, stand, upright) if stand else {}
		for j, q in take.rot.items():
			qs = [turn @ Quaternion((0, 0, 1), -spin * (i - (n - 1) / 2)) @ Quaternion(v) for i, v in enumerate(q[a:b + 1])]
			if stand:
				if j in fixes:
					qs = [v @ fixes[j] for v in qs]
			elif j in self.LEGS and upright:
				qs = [legs @ v for v in qs]
			if j in self.TORSO and upright and not stand:
				undo = take.tpose_rot[j].inverted().to_quaternion()
				up = Vector()
				for v in qs:
					up += (v @ undo) @ Vector((0, 0, 1))
				level = _power(Vector((0, 0, 1)).rotation_difference(up.normalized()), -upright)
				qs = [level @ v for v in qs]
			if loop:
				gap = qs[0] @ qs[-1].inverted()
				qs = [_power(gap, i / (n - 1) - 0.5) @ v for i, v in enumerate(qs)]
			self.rot[j] = qs
		self.hips = take.pos["Hips"][a:b + 1] @ tm.T
		if spin:
			# Walk the same steps without the turn.
			steps = np.diff(self.hips, axis=0)
			for i in range(n - 1):
				steps[i] = np.array(Matrix.Rotation(-spin * (i + 0.5 - (n - 1) / 2), 3, "Z")) @ steps[i]
			self.hips = np.concatenate([self.hips[:1], self.hips[0] + np.cumsum(steps, 0)])
		self.tpose_hips_z = take.tpose_pos["Hips"].z
		self.travel = self.hips[-1] - self.hips[0]
		self._close_hips()

	def _standing_fixes(self, take, stand, upright):
		"""For each joint of the back and legs, the turn (in its own axes) that
		sets the actor straight between `stand` seconds of the take."""
		a, b = int(stand[0] * FPS), min(take.frames - 1, int(stand[1] * FPS))
		fwd = np.array([Quaternion(q) @ Vector((0, -1, 0)) for q in take.rot["Hips"][a:b + 1]]).mean(0)
		turn = Quaternion((0, 0, 1), -math.atan2(fwd[0], -fwd[1]))
		rise = (take.pos["Hips"][a:b + 1] - 0.5 * (take.pos["LeftFoot"][a:b + 1] + take.pos["RightFoot"][a:b + 1])).mean(0) @ np.array(turn.to_matrix()).T
		legs = _power(Quaternion((1, 0, 0), math.radians(self.LEG_LEAN) - math.atan2(-rise[1], rise[2])), upright)
		fixes = {}
		for j in self.TORSO + self.LEGS:
			if j not in take.rot:
				continue
			mean = take.rot[j][a:b + 1].mean(0)
			own = turn @ Quaternion(mean / np.linalg.norm(mean))
			fix = legs
			if j in self.TORSO:
				up = own @ take.tpose_rot[j].inverted().to_quaternion() @ Vector((0, 0, 1))
				fix = _power(Vector((0, 0, 1)).rotation_difference(up), -upright)
			fixes[j] = own.inverted() @ fix @ own
		return fixes

	def _close_hips(self):
		if self.loop:
			n = len(self.hips)
			gap = self.hips[0] - self.hips[-1]
			self.hips = self.hips + np.outer(np.arange(n) / (n - 1) - 0.5, gap)

	def remove_travel(self):
		n = len(self.hips)
		travel = self.hips[-1] - self.hips[0]
		travel[2] = 0.0
		self.hips = self.hips - np.outer(np.arange(n) / (n - 1), travel)
		self.centre()
		self._close_hips()

	def centre(self):
		self.hips[:, :2] -= self.hips[:, :2].mean(0)

	def match_arms(self, side):
		"""Makes the other arm swing like this one, half a stride later and the
		other way round (for an actor who held one arm up)."""
		other = "Left" if side == "Right" else "Right"
		n = len(self) - 1
		for part in ("Shoulder", "Arm", "ForeArm", "Hand"):
			own = self.rot[side + part]
			swung = [own[(i + n // 2) % n] for i in range(n)]
			self.rot[other + part] = [Quaternion((q.w, q.x, -q.y, -q.z)) for q in swung + swung[:1]]

	def __len__(self):
		return len(self.hips)


def _rest(bones, name):
	return bones[name].matrix_local.to_3x3().normalized()


def _contacts(world_speed, height, loop):
	"""Frames where a foot carries weight: low and nearly still over the
	ground. Gaps of a frame are closed, touches of under 3 frames dropped."""
	n = len(height)
	on = (height < height.min() + 0.035) & (world_speed < 0.35 + 0.35 * np.median(world_speed))
	runs, i = [], 0
	order = np.arange(n)
	if loop and on.any() and not on.all():
		order = np.roll(order, -int(np.argmin(on)))  # begin in the air
	flags = on[order]
	for k in range(1, n - 1):
		if not flags[k] and flags[k - 1] and flags[k + 1]:
			flags[k] = True
	while i < n:
		if flags[i]:
			j = i
			while j < n and flags[j]:
				j += 1
			if j - i >= 3:
				runs.append(order[i:j])
			i = j
		else:
			i += 1
	return runs


def _plant(heads, globs, velocity, spin, loop, leg, height_goal):
	"""Holds each planted foot to one spot on the ground. In a clip that stays
	in place the ground slides back at `velocity` (m a frame) and round by
	`spin` (radians a frame), so that's how a planted foot has to move. The
	difference is eased out while the foot's in the air, and the thigh and
	shin are bent to reach."""
	n = len(heads)
	count = n - 1 if loop else n
	worst = 0.0
	for s in ("l", "r"):
		ball = np.array([h[f"ball_{s}"] for h in heads[:count]])
		def carry(p, frames):
			"""Where a point on the ground at p goes in `frames` frames."""
			q = np.array(Matrix.Rotation(-spin * frames, 3, "Z") @ Vector(p))
			return q - velocity * frames
		step = np.roll(ball, -1, 0) - ball if loop else np.gradient(ball, axis=0)
		ground = np.array([carry(p, 1) - p for p in ball])
		slip = np.linalg.norm((step - ground)[:, :2], axis=1) * FPS
		runs = _contacts(slip, ball[:, 2], loop)
		if not runs:
			continue
		shift = np.full((count, 3), np.nan)
		for run in runs:
			mid = len(run) // 2
			# The spot that asks least of the leg over the whole step.
			spots = np.array([carry(ball[f], mid - k) for k, f in enumerate(run)])
			spot = spots.mean(0)
			spot[2] = height_goal[s]
			for k, f in enumerate(run):
				shift[f] = carry(spot, k - mid) - ball[f]
				worst = max(worst, float(np.linalg.norm(shift[f][:2])))
		known = np.flatnonzero(~np.isnan(shift[:, 0]))
		for f in np.flatnonzero(np.isnan(shift[:, 0])):
			after, before = known[known > f], known[known < f]
			if loop:
				a = before[-1] if len(before) else known[-1] - count
				b = after[0] if len(after) else known[0] + count
			else:
				a = before[-1] if len(before) else after[0]
				b = after[0] if len(after) else before[-1]
			t = 0.0 if a == b else (f - a) / (b - a)
			t = t * t * (3 - 2 * t)
			shift[f] = shift[a % count] * (1 - t) + shift[b % count] * t
		for f in range(count):
			_reach(heads[f], globs[f], s, Vector(shift[f]))
		if loop:
			for part in ("thigh", "calf", "foot", "ball"):
				globs[-1][f"{part}_{s}"] = globs[0][f"{part}_{s}"].copy()
				heads[-1][f"{part}_{s}"] = heads[0][f"{part}_{s}"].copy()
	return worst


def _reach(head, glob, s, shift):
	"""Moves one foot by `shift`, bending the leg to suit; the foot keeps
	its own angle."""
	hip, knee, ankle = head[f"thigh_{s}"], head[f"calf_{s}"], head[f"foot_{s}"]
	goal = ankle + shift
	upper, lower = (knee - hip).length, (ankle - knee).length
	old, new = ankle - hip, goal - hip
	far = min(new.length, (upper + lower) * 0.999)
	new = new.normalized() * far
	goal = hip + new
	swing = old.rotation_difference(new)
	along = (upper ** 2 - lower ** 2 + far ** 2) / (2 * far)
	bend = swing @ (knee - hip)
	axis = new.normalized()
	bend = (bend - axis * bend.dot(axis))
	if bend.length < 1e-5:
		bend = Vector((0, -1, 0))
	joint = hip + axis * along + bend.normalized() * math.sqrt(max(upper ** 2 - along ** 2, 0.0))
	glob[f"thigh_{s}"] = ((swing @ (knee - hip)).rotation_difference(joint - hip) @ swing).to_matrix() @ glob[f"thigh_{s}"]
	glob[f"calf_{s}"] = ((swing @ (ankle - knee)).rotation_difference(goal - joint) @ swing).to_matrix() @ glob[f"calf_{s}"]
	head[f"ball_{s}"] = head[f"ball_{s}"] + (goal - ankle)
	head[f"calf_{s}"], head[f"foot_{s}"] = joint, goal


def _closed_fist(tb, side):
	"""Local turns that close one hand, worked out from where its bones lie
	(their own axes don't line up with the way the joints bend). Each finger
	rolls straight in to the palm; the thumb goes over and across them."""
	at = lambda name: tb[f"{name}_{side}"].head_local
	across = (at("pinky_01") - at("index_01")).normalized()
	along = (at("middle_01") - at("hand")).normalized()
	palm = across.cross(along).normalized()
	# The thumb's far end is on the palm side; its root is level with the hand.
	if palm.dot(at("thumb_03") - (at("index_01") + at("pinky_01")) / 2.0) < 0.0:
		palm = -palm
	turns = {}
	for finger in ("index", "middle", "ring", "pinky"):
		lies = (at(f"{finger}_03") - at(f"{finger}_01")).normalized()
		for joint, degrees in FIST_BEND.items():
			name = f"{finger}_{joint}_{side}"
			local = tb[name].matrix_local.to_3x3().inverted() @ lies.cross(palm)
			turns[name] = Quaternion(local.normalized(), math.radians(degrees))
	carried = Quaternion()
	for joint, (ahead, in_, over) in FIST_THUMB.items():
		bone = tb[f"thumb_{joint}_{side}"]
		lies = bone.tail_local - bone.head_local
		turn = lies.rotation_difference(along * ahead + palm * in_ + across * over)
		rest = bone.matrix_local.to_quaternion()
		turns[bone.name] = rest.inverted() @ carried.inverted() @ turn @ rest
		carried = turn
	return turns


def bake(arm, clip, name, ground="follow", clavicle_drop=1.0, hand_follow=0.5, curl=0.35, lean=0.0, arms_in=0.0, hips_scale=1.0, plant=True, sink=0.0, elbows=0.0, fist=False):
	"""Writes `clip` onto armature `arm` as action `name`.

	ground: "follow" keeps the lower foot on the floor on every frame (walks
	and standing); "level" only shifts the whole clip (runs, which leave the
	ground). lean tilts the torso forward (+degrees). arms_in pulls the upper
	arms towards the body by that many degrees when they hang (for an actor
	broader than our model). plant holds the feet that carry weight still on
	the ground (_plant). fist closes the hands. sink gets them down lower than
	the actor was: the hips drop by that many metres and the legs bend to suit. elbows bends
	arms that hang straight by that many degrees more. ground may also be a
	function of (how far the lower foot is off the floor, how high the hips
	are) per frame, giving how far to lift each: jumps.
	"""
	take = clip.take
	tb = arm.data.bones
	order = [b.name for b in tb]
	rest = {n: _rest(tb, n) for n in order}
	# Each mapped bone's world orientation when our rig stands in the take's T-pose.
	tpose = {}
	for n, (src, towards) in BONES.items():
		align = Matrix.Identity(3)
		if towards:
			stem = n[:-2]
			t_dir = (tb[TARGET_AIM[stem] + n[-2:]].head_local - tb[n].head_local).normalized()
			s_dir = (take.tpose_pos[towards] - take.tpose_pos[src]).normalized()
			if stem == "hand":
				s_dir = -s_dir
			align = t_dir.rotation_difference(s_dir).to_matrix()
		tpose[n] = align @ rest[n]
	undo = {n: take.tpose_rot[src].inverted() for n, (src, _t) in BONES.items()}
	scale = (tb["pelvis"].head_local.z - tb["foot_l"].head_local.z) / take.leg
	pelvis_rest = rest["pelvis"]
	tilt = Matrix.Rotation(math.radians(lean), 3, "X")
	fingers = {}
	for b in order:
		part = b.split("_")
		if part[0] in ("index", "middle", "ring", "pinky") and len(part) == 3:
			fingers[b] = Quaternion((1, 0, 0), curl * FINGER_BEND[part[1]])
		elif part[0] == "thumb" and part[1] == "02":
			fingers[b] = Quaternion((1, 0, 0), curl * 0.4)
	if fist:
		fingers.update(_closed_fist(tb, "l"))
		fingers.update(_closed_fist(tb, "r"))

	feet = [n for n in ("foot_l", "foot_r", "ball_l", "ball_r")]
	feet_rest = {n: tb[n].head_local.z for n in feet}
	poses, lows, globs, heads = [], [], [], []
	for f in range(len(clip)):
		want = {}
		for n, (src, _t) in BONES.items():
			want[n] = clip.rot[src][f].to_matrix() @ undo[n] @ tpose[n]
		for s, sign in (("l", 1.0), ("r", -1.0)):
			arm_dir = want[f"upperarm_{s}"] @ Vector((0, 1, 0))
			down = max(0.0, min(1.0, -arm_dir.z))
			if arms_in:
				inward = Matrix.Rotation(math.radians(arms_in) * down * sign, 3, "Y")
				for part in ("upperarm", "lowerarm", "hand"):
					want[f"{part}_{s}"] = inward @ want[f"{part}_{s}"]
			cur = want[f"clavicle_{s}"] @ Vector((0, 1, 0))
			goal = Vector((CLAVICLE_DOWN.x * sign, CLAVICLE_DOWN.y, CLAVICLE_DOWN.z))
			new = cur.lerp(goal, down * clavicle_drop).normalized()
			want[f"clavicle_{s}"] = cur.rotation_difference(new).to_matrix() @ want[f"clavicle_{s}"]
			# CMU's wrists are noisy: follow the forearm part of the way.
			lower = clip.rot[BONES[f"lowerarm_{s}"][0]][f].to_matrix() @ undo[f"lowerarm_{s}"] @ tpose[f"hand_{s}"]
			if arms_in:
				lower = Matrix.Rotation(math.radians(arms_in) * down * sign, 3, "Y") @ lower
			q = want[f"hand_{s}"].to_quaternion().slerp(lower.to_quaternion(), hand_follow)
			want[f"hand_{s}"] = q.to_matrix()
			if elbows:
				bent = Matrix.Rotation(-math.radians(elbows) * down, 3, "X")
				for part in ("lowerarm", "hand"):
					want[f"{part}_{s}"] = bent @ want[f"{part}_{s}"]
		if lean:
			for n in ("spine_01", "spine_02", "spine_03", "neck_01", "head"):
				want[n] = tilt @ want[n]
		glob, basis, head = {}, {}, {}
		offset = Vector(clip.hips[f]) * scale
		offset.z = (clip.hips[f][2] - clip.tpose_hips_z) * scale * hips_scale
		for n in order:
			b = tb[n]
			parent = b.parent.name if b.parent else None
			pg = glob[parent] if parent else Matrix.Identity(3)
			pr = rest[parent] if parent else Matrix.Identity(3)
			if n in want:
				q = (rest[n].inverted() @ pr @ pg.inverted() @ want[n]).to_quaternion()
			else:
				q = fingers.get(n, Quaternion())
			basis[n] = q.normalized()
			glob[n] = pg @ pr.inverted() @ rest[n] @ basis[n].to_matrix()
			if parent:
				head[n] = head[parent] + (pg @ pr.inverted()) @ (b.head_local - tb[parent].head_local)
			else:
				head[n] = b.head_local.copy()
			if n == "pelvis":
				head[n] = head[n] + offset
		lows.append(min(head[n].z - feet_rest[n] for n in feet))
		poses.append((basis, offset))
		globs.append(glob)
		heads.append(head)

	lows = np.array(lows)
	if callable(ground):
		lift = ground(lows, np.array([p[1].z for p in poses]))
	elif ground == "follow":
		lift = -_smooth(np.concatenate([lows, lows, lows])[:, None], 1.5)[len(lows):2 * len(lows), 0] if clip.loop else -_smooth(lows[:, None], 1.5)[:, 0]
	else:
		lift = np.full(len(lows), -np.percentile(lows, 5))
	if clip.loop:
		poses[-1] = poses[0]
		lift[-1] = lift[0]

	if plant:
		size = tb["pelvis"].head_local.z - tb["foot_l"].head_local.z
		way = math.radians(clip.direction)
		velocity = np.array([math.sin(way), -math.cos(way), 0.0]) * clip.speed * size / FPS
		for f, head in enumerate(heads):
			for n in head:
				head[n] = head[n] + Vector((0, 0, lift[f]))
		if sink:
			for f, head in enumerate(heads):
				for s in "lr":
					_reach(head, globs[f], s, Vector((0, 0, sink)))
				for n in head:
					head[n] = head[n] - Vector((0, 0, sink))
				lift[f] -= sink
		worst = _plant(heads, globs, velocity, clip.spin, clip.loop, size, {s: feet_rest[f"ball_{s}"] for s in "lr"})
		print("  planted feet moved by up to %.3f m" % worst)
		for f, (basis, _offset) in enumerate(poses):
			for s in "lr":
				for n in (f"thigh_{s}", f"calf_{s}", f"foot_{s}"):
					parent = tb[n].parent.name
					basis[n] = (rest[n].inverted() @ rest[parent] @ globs[f][parent].inverted() @ globs[f][n]).to_quaternion().normalized()

	for pb in arm.pose.bones:
		pb.rotation_mode = "QUATERNION"
		pb.rotation_quaternion = (1, 0, 0, 0)
		pb.location = (0, 0, 0)
	action = bpy.data.actions.new(name)
	action.use_fake_user = True
	arm.animation_data_create()
	arm.animation_data.action = action
	if hasattr(arm.animation_data, "action_slot") and action.slots:
		arm.animation_data.action_slot = action.slots[0]
	prev = {}
	for i, (basis, offset) in enumerate(poses):
		for k, q in basis.items():
			if k in prev and prev[k].dot(q) < 0:
				q = -q
			prev[k] = q
			pb = arm.pose.bones[k]
			pb.rotation_quaternion = q
			pb.keyframe_insert("rotation_quaternion", frame=i + 1)
		pb = arm.pose.bones["pelvis"]
		pb.location = pelvis_rest.inverted() @ (offset + Vector((0, 0, lift[i])))
		pb.keyframe_insert("location", frame=i + 1)
	action.frame_range = (1, len(poses))
	action["direction"] = clip.direction
	action["turning"] = math.degrees(clip.spin) * FPS
	action["speed"] = clip.speed * (tb["pelvis"].head_local.z - tb["foot_l"].head_local.z)
	print("BAKED %s: %d frames, floor fix %.3f..%.3f m, ground speed %.2f m/s" % (name, len(poses), lift.min(), lift.max(), action["speed"]))
	return action


def export(arm, actions, path):
	"""Exports only the armature and these actions as a .glb."""
	for o in list(bpy.data.objects):
		if o is not arm:
			bpy.data.objects.remove(o, do_unlink=True)
	for a in list(bpy.data.actions):
		if a not in actions:
			bpy.data.actions.remove(a)
	arm.animation_data.action = actions[0]
	bpy.context.view_layer.objects.active = arm
	arm.select_set(True)
	bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_animations=True, export_animation_mode="ACTIONS",
	                          export_force_sampling=True, export_skins=True, export_yup=True, use_selection=True)
