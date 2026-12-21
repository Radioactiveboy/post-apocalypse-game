class_name Stoop
extends SkeletonModifier3D
## Bends a character forward at the waist over whatever its animation is
## doing, so a punch thrown at something by the floor goes down to it (see
## Fists). `goal` is how far over, 0 to 1; it eases there and back.

const BONES: Array[String] = ["spine_01", "spine_02", "spine_03"]
## How far each of those bends when fully over (radians).
const BEND: Array[float] = [0.42, 0.34, 0.2]
const EASE := 9.0

var character: Node3D
var goal := 0.0
var _amount := 0.0


func _process_modification_with_delta(delta: float) -> void:
	_amount = move_toward(_amount, goal, EASE * delta)
	if _amount <= 0.001 or character == null:
		return
	var skeleton := get_skeleton()
	var across := ((skeleton.global_basis.inverse() * character.global_basis) * Vector3.LEFT).normalized()
	for i in BONES.size():
		var bone := skeleton.find_bone(BONES[i])
		if bone < 0:
			continue
		var pose := skeleton.get_bone_global_pose(bone)
		pose.basis = Basis(across, BEND[i] * smoothstep(0.0, 1.0, _amount)) * pose.basis
		skeleton.set_bone_global_pose(bone, pose)
