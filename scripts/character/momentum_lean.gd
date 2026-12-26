class_name MomentumLean
extends SkeletonModifier3D
## Leans a character into speeding up and back against slowing down, the way
## a body has to: forward to set off, back to stop, into the side it's
## pushed towards. CharacterModel gives it the acceleration.

## Radians of lean for each m/s^2, and at most.
const PER_ACCELERATION := 0.012
const MOST := 0.13
## How quickly the body follows (per second).
const EASE := 9.0
## The lean is shared over these, so the back bends rather than hinges.
const SPINE: Array[String] = ["spine_01", "spine_02", "spine_03"]

var character: Node3D
## Acceleration over the ground in the world (m/s^2).
var acceleration := Vector3.ZERO

var _lean := Vector3.ZERO


func _process_modification_with_delta(delta: float) -> void:
	var goal := (Vector3(acceleration.x, 0.0, acceleration.z) * PER_ACCELERATION).limit_length(MOST)
	_lean = _lean.lerp(goal, 1.0 - exp(-EASE * delta))
	var angle := _lean.length()
	if angle < 0.002 or character == null:
		return
	var skeleton := get_skeleton()
	# Tipping towards a direction turns about the level axis square to it.
	var axis := (skeleton.global_basis.inverse() * Vector3.UP.cross(_lean)).normalized()
	for bone_name in SPINE:
		var bone := skeleton.find_bone(bone_name)
		if bone >= 0:
			var pose := skeleton.get_bone_global_pose(bone)
			pose.basis = Basis(axis, angle / SPINE.size()) * pose.basis
			skeleton.set_bone_global_pose(bone, pose)
