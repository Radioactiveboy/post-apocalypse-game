class_name NeedleHands
extends SkeletonModifier3D
## Turns somebody's hands palm down and curls their fingers, for Sumire at
## her work (TattooSession). Goes after the arms' IK, which only puts the
## wrists where they're wanted.

const FINGERS: Array[String] = ["index", "middle", "ring", "pinky"]
## How far each finger joint bends (radians): the hand that holds the skin,
## and the one that holds the needle.
const FLAT := 0.12
const GRIP := 0.62

## Which way the fingers point, in the world, for the left and right hands.
var point := [Vector3.FORWARD, Vector3.FORWARD]


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	var to_skeleton := skeleton.global_basis.orthonormalized().inverse()
	for i in 2:
		var side: String = ["l", "r"][i]
		var hand := skeleton.find_bone("hand_" + side)
		var middle := skeleton.find_bone("middle_01_" + side)
		var thumb := skeleton.find_bone("thumb_01_" + side)
		if hand < 0 or middle < 0 or thumb < 0:
			continue
		var rest := skeleton.get_bone_global_rest(hand)
		var along := (skeleton.get_bone_global_rest(middle).origin - rest.origin).normalized()
		var out := skeleton.get_bone_global_rest(thumb).origin - rest.origin
		out = (out - along * out.dot(along)).normalized()
		var wanted_along: Vector3 = (to_skeleton * (point[i] as Vector3)).normalized()
		# Palm down, a left thumb's to the right of its fingers.
		var up := to_skeleton * Vector3.UP
		var wanted_out := wanted_along.cross(up).normalized() * (1.0 if i == 0 else -1.0)
		var turn := Basis(wanted_along, wanted_out, wanted_along.cross(wanted_out)) * Basis(along, out, along.cross(out)).inverse()
		var pose := skeleton.get_bone_global_pose(hand)
		skeleton.set_bone_global_pose(hand, Transform3D(turn * rest.basis, pose.origin))
		var palm := along.cross(out) * (1.0 if i == 0 else -1.0)
		var axis := along.cross(palm).normalized()
		for finger in FINGERS:
			for joint in 3:
				var bone := skeleton.find_bone("%s_0%d_%s" % [finger, joint + 1, side])
				if bone < 0:
					continue
				var own_axis := (skeleton.get_bone_global_rest(bone).basis.orthonormalized().inverse() * axis).normalized()
				skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_rest(bone).basis.get_rotation_quaternion() * Quaternion(own_axis, GRIP if i == 1 else FLAT))
