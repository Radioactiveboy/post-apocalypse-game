class_name ArmIk
extends RefCounted
## Bends an arm so its hand gets somewhere, for the skeleton modifiers that
## hold things (GunArms, WeaponArms). `bones` is bone name -> index.

const BONES: Array[String] = ["upperarm_l", "lowerarm_l", "hand_l", "upperarm_r", "lowerarm_r", "hand_r"]


## Bends the arm so the hand gets to `hand` (in the skeleton's space), or as
## near as it reaches, and turns it to match. The elbow points `elbow_way`.
static func reach(skeleton: Skeleton3D, bones: Dictionary, side: String, hand: Transform3D, elbow_way: Vector3) -> void:
	var shoulder := origin(skeleton, bones, "upperarm_" + side)
	var elbow_now := origin(skeleton, bones, "lowerarm_" + side)
	var wrist_now := origin(skeleton, bones, "hand_" + side)
	var a := shoulder.distance_to(elbow_now)
	var b := elbow_now.distance_to(wrist_now)
	var line := hand.origin - shoulder
	var length := clampf(line.length(), absf(a - b) + 0.01, a + b - 0.005)
	var ahead := line.normalized()
	var along := (a * a - b * b + length * length) / (2.0 * length)
	var out := sqrt(maxf(a * a - along * along, 0.0))
	var elbow := shoulder + ahead * along + elbow_way.slide(ahead).normalized() * out
	point(skeleton, bones, "upperarm_" + side, elbow_now - shoulder, elbow - shoulder)
	var lower_now := origin(skeleton, bones, "lowerarm_" + side)
	point(skeleton, bones, "lowerarm_" + side, origin(skeleton, bones, "hand_" + side) - lower_now, shoulder + ahead * length - lower_now)
	var pose := skeleton.get_bone_global_pose(bones["hand_" + side])
	pose.basis = hand.basis.orthonormalized()
	skeleton.set_bone_global_pose(bones["hand_" + side], pose)


static func origin(skeleton: Skeleton3D, bones: Dictionary, bone: String) -> Vector3:
	return skeleton.get_bone_global_pose(bones[bone]).origin


static func point(skeleton: Skeleton3D, bones: Dictionary, bone: String, now: Vector3, wanted: Vector3) -> void:
	var pose := skeleton.get_bone_global_pose(bones[bone])
	pose.basis = Basis(Quaternion(now.normalized(), wanted.normalized())) * pose.basis
	skeleton.set_bone_global_pose(bones[bone], pose)
