class_name PoleHand
extends SkeletonModifier3D
## Keeps a fighter's left hand on the pole he's got in his right
## (KingsEnforcer), through whatever the punch clips do with it: the arm bends
## to put the fist on the shaft, ahead of the right one (he stands left foot
## forward), and the fingers shut round it. A thrust slides through it. Out of
## reach, as at the far end of a wide swing, the hand comes off and goes back to the
## clip. It has to come after whatever places the pole.

## How far up the pole from the right hand it goes, in m: the least, and what
## he likes if he can reach.
const ALONG := Vector2(0.13, 0.42)
const ELBOW := Vector3(0.55, -1.0, 0.1)
## Starts to let go this near the arm's full length, in m.
const SLACK := 0.05
## From the wrist to the middle of the fist.
const PALM := 0.07

## The pole in world space, along +Y, its origin in the right hand.
var shaft := Transform3D.IDENTITY
## How much he wants it there, 0 to 1.
var hold := 0.0

var _bones := {}
var _grip := Transform3D.IDENTITY
var _square := Basis.IDENTITY
var _fingers: BatGrip


## `fingers` closes the hand, by as much as it's on the pole.
func setup(skeleton: Skeleton3D, fingers: BatGrip) -> bool:
	for bone in ArmIk.BONES:
		_bones[bone] = skeleton.find_bone(bone)
		if _bones[bone] == -1:
			return false
	var middle := skeleton.find_bone("middle_01_l")
	if middle == -1:
		return false
	_fingers = fingers
	_grip = Weapons.grip_in_hand(skeleton, "l", 0.0)
	_grip.origin = fingers.handle_in_hand(skeleton)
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
	var arm := shoulder.distance_to(ArmIk.origin(skeleton, _bones, "lowerarm_l")) + ArmIk.origin(skeleton, _bones, "lowerarm_l").distance_to(ArmIk.origin(skeleton, _bones, "hand_l")) + PALM
	# As far up it as his arm goes without straightening.
	var nearest := (shoulder - at.origin).dot(way)
	var off := shoulder.distance_to(at.origin + way * nearest)
	var span := sqrt(maxf(pow(arm - SLACK, 2.0) - off * off, 0.0))
	var spot := at.origin + way * clampf(nearest + span, ALONG.x, ALONG.y)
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
