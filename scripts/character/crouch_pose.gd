class_name CrouchPose
extends SkeletonModifier3D
## Lifts the chest and head of a crouched character: the crouch clips fold
## right over, looking at the floor, which is no way to creep up on anyone.

const BONES: Array[String] = ["spine_01", "spine_02", "spine_03", "neck_01"]
## How far back each of those comes up (radians).
const LIFT: Array[float] = [0.24, 0.24, 0.18, 0.1]
const EASE := 6.0

var character: CharacterModel
var _amount := 0.0


func _process_modification_with_delta(delta: float) -> void:
	if character == null:
		return
	_amount = move_toward(_amount, 1.0 if character.shows_crouch() else 0.0, EASE * delta)
	if _amount <= 0.001:
		return
	var skeleton := get_skeleton()
	var across := ((skeleton.global_basis.inverse() * character.global_basis) * Vector3.RIGHT).normalized()
	for i in BONES.size():
		var bone := skeleton.find_bone(BONES[i])
		if bone < 0:
			continue
		var pose := skeleton.get_bone_global_pose(bone)
		pose.basis = Basis(across, LIFT[i] * smoothstep(0.0, 1.0, _amount)) * pose.basis
		skeleton.set_bone_global_pose(bone, pose)
