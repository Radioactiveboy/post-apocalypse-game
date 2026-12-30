"""Reads motion from Ohio State University's ACCAD Motion Lab ("Male2",
a martial artist: https://accad.osu.edu/research/motion-lab/system-data,
CC BY 3.0) as takes for mocap.py.

These files have no T-pose, and each joint's own axes point anywhere, so
Calibration works one out from the actor standing still (Male2_A1_Stand):

- hips, back, head and feet are as our rig rests when he stands;
- upper arms and thighs point along the limb, turned so the elbow or knee
  hinges the right way (read off how it bends in a take full of movement);
- forearms point along the limb, turned so the thumb faces forward when the
  arm hangs. The hands are fixed to them.
"""
import math
import numpy as np
from mathutils import Matrix, Quaternion, Vector
import mocap

TORSO = ("Hips", "LowerBack", "Spine", "Spine1", "Neck1", "Head")


def _frame(first, second):
	"""Rotation whose columns are `first`, `second` (squared up to it) and
	their cross product."""
	a = Vector(first).normalized()
	b = Vector(second)
	b = (b - a * b.dot(a)).normalized()
	c = a.cross(b)
	return Matrix((a, b, c)).transposed()


def _rot(take, joint, f):
	return Quaternion(take.rot[joint][f]).normalized().to_matrix()


def heading(take, f):
	"""Which way he faces on a frame (radians about Z, 0 = -Y), by his hips."""
	across = take.pos["LeftUpLeg"][f] - take.pos["RightUpLeg"][f]
	return math.atan2(across[1], across[0])


class Calibration:
	def __init__(self, stand_path, moving_path):
		stand = mocap.Take(stand_path, 1.0)
		moving = mocap.Take(moving_path, 1.0)
		f = stand.frames // 2
		level = Matrix.Rotation(-heading(stand, f), 3, "Z")
		self.rot, self.pos = {}, {}
		for j in stand.rot:
			self.rot[j] = level @ _rot(stand, j, f)
			self.pos[j] = level @ Vector(stand.pos[j][f])
		for side, out in (("Left", 1.0), ("Right", -1.0)):
			arm, fore, hand = side + "Arm", side + "ForeArm", side + "Hand"
			self._limb(moving, arm, fore, hand, Vector((out, 0, 0)), Vector((0, 0, -out)))
			r = _rot(stand, fore, f)
			local = r.inverted() @ Vector(stand.pos[hand][f] - stand.pos[fore][f])
			thumb = r.inverted() @ (level.inverted() @ Vector((0, -1, 0)))
			self.rot[fore] = _frame((out, 0, 0), (0, -1, 0)) @ _frame(local, thumb).inverted()
			self.rot[hand] = self.rot[fore] @ r.inverted() @ _rot(stand, hand, f)
			self.pos[fore] = self.pos[arm] + Vector((out, 0, 0)) * 27.0
			self.pos[hand] = self.pos[fore] + Vector((out, 0, 0)) * 27.0
			self._limb(moving, side + "UpLeg", side + "Leg", side + "Foot", Vector((0, 0, -1)), Vector((1, 0, 0)))
			self._limb(moving, side + "Leg", side + "Foot", None, Vector((0, 0, -1)), Vector((1, 0, 0)), side + "UpLeg")
			for j, up in ((side + "Leg", 42.5), (side + "UpLeg", 85.0)):
				self.pos[j] = self.pos[side + "Foot"] + Vector((0, 0, up))

	def _limb(self, take, joint, child, grandchild, along, hinge, parent=None):
		"""`joint` in the T-pose: its bone lies `along`, and its hinge, the
		axis it and the next bone (or it and `parent`) fold about, `hinge`."""
		axes = Vector()
		bone = Vector()
		for f in range(0, take.frames, 2):
			r = _rot(take, joint, f).inverted()
			own = Vector(take.pos[child][f] - take.pos[joint][f]).normalized()
			if parent:
				fold = Vector(take.pos[joint][f] - take.pos[parent][f]).normalized().cross(own)
			else:
				fold = own.cross(Vector(take.pos[grandchild][f] - take.pos[child][f]).normalized())
			bone += r @ own
			if fold.length > 0.4:
				axes += r @ fold
		self.rot[joint] = _frame(along, hinge) @ _frame(bone, axes).inverted()

	def take(self, path, mirrored=False, smooth=0.6):
		"""A take, ready for Clip and bake(): every joint's rotation is counted
		from the T-pose, so they're all upright there. `mirrored` swaps his
		left and right."""
		take = mocap.Take(path, smooth)
		side = -1.0 if mirrored else 1.0
		def swap(j):
			return j.replace("Left", "#").replace("Right", "Left").replace("#", "Right") if mirrored else j
		rot, pos = {}, {}
		for j, own in take.rot.items():
			undo = self.rot[j].to_quaternion().inverted()
			turned = np.array([(Quaternion(q) @ undo).normalized() for q in own])
			rot[swap(j)] = turned * np.array([1.0, 1.0, side, side])
			pos[swap(j)] = take.pos[j] * np.array([side, 1.0, 1.0])
		take.rot, take.pos = rot, pos
		take.tpose_rot = {j: Matrix.Identity(3) for j in rot}
		take.tpose_pos = {swap(j): Vector((p.x * side, p.y, p.z)) for j, p in self.pos.items()}
		take.leg = self.pos["Hips"].z - self.pos["LeftFoot"].z
		return take
