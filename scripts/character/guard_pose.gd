class_name GuardPose
extends SkeletonModifier3D
## Puts a character's fists up in front of their face over whatever the
## animation is doing (standing, stepping), for blocking (see Defence).
## `goal` is how far up, 0 to 1; it eases there and back. jolt() knocks the
## guard back for a moment as a blow lands on it.
##
## Bare fists go either side of the chin, forearms upright in front of them,
## whichever way round the feet are. With `armed` the right hand is held across, so
## the weapon in it bars the way.

const EASE := 9.0
const JOLT_EASE := 5.0
## Directions in the character's own axes (-Z ahead, +X their right), for
## the right arm; the left mirrors them. Upper arm, then forearm.
const UPPER := Vector3(0.3, -0.72, -0.62)
const FOREARM := Vector3(-0.3, 0.88, -0.36)
const UPPER_ARMED := Vector3(0.38, -0.5, -0.78)
const FOREARM_ARMED := Vector3(-0.5, 0.62, -0.6)
## Where a bare fist's wrist goes, from the head bone (the base of the skull):
## out to its own side, up, and ahead (m); and where its elbow points.
const FIST := Vector3(0.115, -0.09, -0.15)
const ELBOW := Vector3(0.25, -1.0, -0.25)
## Which way its knuckles point from the wrist.
const KNUCKLES := Vector3(-0.12, 1.0, -0.2)
## Where a jolt pushes the forearms: up and back at the face.
const JOLTED := Vector3(0.0, 0.5, 0.85)
## The shoulders hunch forward over it (radians, over the bones below).
const HUNCH := 0.12
const SPINE: Array[String] = ["spine_02", "spine_03"]

var character: Node3D
var goal := 0.0
var armed := false

var _amount := 0.0
var _jolt := 0.0


func jolt() -> void:
	_jolt = 1.0


func _process_modification_with_delta(delta: float) -> void:
	_amount = move_toward(_amount, goal, EASE * delta)
	_jolt = move_toward(_jolt, 0.0, JOLT_EASE * delta)
	if _amount <= 0.001 or character == null:
		return
	var skeleton := get_skeleton()
	var to_skeleton := (skeleton.global_basis.inverse() * character.global_basis).orthonormalized()
	var weight := smoothstep(0.0, 1.0, _amount)
	for bone_name in SPINE:
		var bone := skeleton.find_bone(bone_name)
		if bone >= 0:
			var pose := skeleton.get_bone_global_pose(bone)
			pose.basis = Basis((to_skeleton * Vector3.LEFT).normalized(), HUNCH * weight) * pose.basis
			skeleton.set_bone_global_pose(bone, pose)
	for side: String in ["r", "l"]:
		var mirror := Vector3(1.0 if side == "r" else -1.0, 1.0, 1.0)
		var barred := armed and side == "r"
		if not armed:
			_shield(skeleton, side, mirror, to_skeleton, weight)
			continue
		var upper := (UPPER_ARMED if barred else UPPER) * mirror
		var forearm := (FOREARM_ARMED if barred else FOREARM) * mirror + JOLTED * _jolt * 0.45
		_aim(skeleton, "upperarm_" + side, "lowerarm_" + side, to_skeleton * upper, weight)
		_aim(skeleton, "lowerarm_" + side, "hand_" + side, to_skeleton * forearm, weight)


func _shield(skeleton: Skeleton3D, side: String, mirror: Vector3, to_skeleton: Basis, weight: float) -> void:
	var bones: Array[int] = []
	for part: String in ["upperarm_", "lowerarm_", "hand_", "head"]:
		var bone := skeleton.find_bone(part + side if part != "head" else part)
		if bone < 0:
			return
		bones.append(bone)
	var offset := FIST * mirror - JOLTED * Vector3(0.0, 0.0, -1.0) * _jolt * 0.06
	var goal_point := skeleton.get_bone_global_pose(bones[3]).origin + to_skeleton * offset
	var hand := skeleton.get_bone_global_pose(bones[2]).origin
	var elbow := skeleton.get_bone_global_pose(bones[1]).origin - skeleton.get_bone_global_pose(bones[0]).origin
	StrikeReach.bend(skeleton, bones[0], bones[1], bones[2], hand.lerp(goal_point, weight), elbow.normalized().lerp((to_skeleton * (ELBOW * mirror)).normalized(), weight))
	# Wrists straight, knuckles up.
	_aim(skeleton, "hand_" + side, "middle_01_" + side, to_skeleton * (KNUCKLES * mirror), weight)


## Turns `bone_name` so the bone after it lies the way of `direction`.
static func _aim(skeleton: Skeleton3D, bone_name: String, next_name: String, direction: Vector3, weight: float) -> void:
	var bone := skeleton.find_bone(bone_name)
	var next := skeleton.find_bone(next_name)
	if bone < 0 or next < 0:
		return
	var pose := skeleton.get_bone_global_pose(bone)
	var now := (skeleton.get_bone_global_pose(next).origin - pose.origin).normalized()
	var turn := Quaternion.IDENTITY.slerp(Quaternion(now, direction.normalized()), weight)
	pose.basis = Basis(turn) * pose.basis
	skeleton.set_bone_global_pose(bone, pose)
