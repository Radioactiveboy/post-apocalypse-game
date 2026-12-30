class_name PoleHand
extends SkeletonModifier3D
## Keeps a fighter's left hand on the pole he's got in his right
## (KingsEnforcer), through whatever the punch clips do with it: the arm bends
## to put the fist on the shaft and the fingers shut round it. Out of reach,
## as at the far end of a wide swing, the hand comes off and goes back to the
## clip. It has to come after whatever places the pole.

## Where along the pole from the right hand he likes to have it, in m.
const ALONG := Vector2(-0.42, -0.3)
const ELBOW := Vector3(0.55, -1.0, 0.1)
## Starts to let go this near the arm's full length, in m.
const SLACK := 0.08

## The pole in world space, along +Y, its origin in the right hand.
var shaft := Transform3D.IDENTITY
## How much he wants it there, 0 to 1.
var hold := 0.0

var _bones := {}
var _grip := Transform3D.IDENTITY
var _square := Basis.IDENTITY
var _fingers: GripModifier


## `fingers` closes the hand, by as much as it's on the pole.
func setup(skeleton: Skeleton3D, fingers: GripModifier) -> bool:
	for bone in ArmIk.BONES:
		_bones[bone] = skeleton.find_bone(bone)
		if _bones[bone] == -1:
			return false
	var middle := skeleton.find_bone("middle_01_l")
	if middle == -1:
		return false
	_fingers = fingers
	_grip = Weapons.grip_in_hand(skeleton, "l")
	# Turns a grip so the hand's own way ahead is +X (as WeaponArms has it).
	var ahead := (_grip.basis.inverse() * skeleton.get_bone_rest(middle).origin).slide(Vector3.UP).normalized()
	_square = Basis(ahead, Vector3.UP, ahead.cross(Vector3.UP)).inverse()
	return true


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or _bones.is_empty():
		return
	if hold <= 0.001:
		_fingers.influence = 0.0
		return
	var at := skeleton.global_transform.affine_inverse() * shaft
	var way := at.basis.y.normalized()
	var shoulder := ArmIk.origin(skeleton, _bones, "upperarm_l")
	var spot := at.origin + way * clampf((shoulder - at.origin).dot(way), ALONG.x, ALONG.y)
	var arm := shoulder.distance_to(ArmIk.origin(skeleton, _bones, "lowerarm_l")) + ArmIk.origin(skeleton, _bones, "lowerarm_l").distance_to(ArmIk.origin(skeleton, _bones, "hand_l"))
	var weight := smoothstep(0.0, 1.0, hold) * smoothstep(0.0, SLACK, arm + SLACK - shoulder.distance_to(spot))
	_fingers.influence = weight
	if weight <= 0.001:
		return
	var before := {}
	for bone: String in ["upperarm_l", "lowerarm_l", "hand_l"]:
		before[bone] = skeleton.get_bone_pose_rotation(_bones[bone])
	var elbow := (shoulder + spot) / 2.0 + ELBOW.slide((spot - shoulder).normalized()).normalized() * 0.2
	var ahead := (spot - elbow).slide(way).normalized()
	var fist := Transform3D(Basis(ahead, way, ahead.cross(way)) * _square, spot)
	ArmIk.reach(skeleton, _bones, "l", fist * _grip.affine_inverse(), ELBOW)
	for bone: String in before:
		skeleton.set_bone_pose_rotation(_bones[bone], (before[bone] as Quaternion).slerp(skeleton.get_bone_pose_rotation(_bones[bone]), weight))
