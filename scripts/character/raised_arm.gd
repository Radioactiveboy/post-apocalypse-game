class_name RaisedArm
extends SkeletonModifier3D
## Brings a character's right forearm up in front of them over whatever the
## animation is doing, to hold something where it can be seen (PodGuard's
## bat). `weight` is how much, 0 to 1.

var character: Node3D
var weight := 1.0
## Which way the forearm points when it's up, in the character's own axes.
var direction := Vector3(0.12, 0.42, -0.9)


func _process_modification_with_delta(_delta: float) -> void:
	if weight <= 0.001 or character == null:
		return
	var skeleton := get_skeleton()
	var elbow := skeleton.find_bone("lowerarm_r")
	var hand := skeleton.find_bone("hand_r")
	if elbow < 0 or hand < 0:
		return
	var pose := skeleton.get_bone_global_pose(elbow)
	var now := (skeleton.get_bone_global_pose(hand).origin - pose.origin).normalized()
	var wanted := ((skeleton.global_basis.inverse() * character.global_basis) * direction).normalized()
	var turn := Quaternion.IDENTITY.slerp(Quaternion(now, wanted), smoothstep(0.0, 1.0, weight))
	pose.basis = Basis(turn) * pose.basis
	skeleton.set_bone_global_pose(elbow, pose)
