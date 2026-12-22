class_name ShieldArm
extends SkeletonModifier3D
## Holds a riot shield on a character's left arm, over whatever the animation
## is doing: bends the arm so the fist is behind the shield, and says each
## frame where the shield goes. At ease it's carried to his left; raised, it
## comes round square in front of him; opened, it swings aside like a door to
## let his right arm strike past it.
##
## As with BatGrip, a modifier's pose can only be read while it runs, so the
## shield has to be placed from `held`.

## The shield's grip in world space, +Z out of its face, +Y up.
signal held(grip: Transform3D)

## Where the wrist goes (skeleton space, rest pose: +X his left, +Z ahead),
## and how far the shield is turned out to his left, at ease, raised and opened.
const EASE_AT := Vector3(0.27, 1.06, 0.27)
const EASE_TURN := 0.42
const RAISED_AT := Vector3(0.13, 1.20, 0.34)
const RAISED_TURN := 0.06
const OPEN_AT := Vector3(0.42, 1.14, 0.22)
const OPEN_TURN := 1.0
## Which way the elbow points.
const ELBOW := Vector3(0.75, -0.65, -0.1)
## The grip is this far in front of the wrist (m).
const REACH := 0.16

## 0 at ease, 1 raised.
var raise := 0.0
## 0 as `raise` has it, 1 swung clear of his right arm.
var open := 0.0

var _upper := -1
var _lower := -1
var _hand := -1


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or (_hand == -1 and not _find_bones(skeleton)):
		return
	var t := smoothstep(0.0, 1.0, raise)
	var aside := smoothstep(0.0, 1.0, open)
	var turn := lerpf(lerpf(EASE_TURN, RAISED_TURN, t), OPEN_TURN, aside)
	var shoulder := skeleton.get_bone_global_pose(_upper).origin
	# Rides with the shoulder as he breathes and walks, but only half as much.
	var sway := (shoulder - skeleton.get_bone_global_rest(_upper).origin) * 0.5
	var wrist := EASE_AT.lerp(RAISED_AT, t).lerp(OPEN_AT, aside) + sway
	_bend_arm(skeleton, shoulder, wrist)
	var face := Basis(Vector3.UP, turn)
	var at := skeleton.get_bone_global_pose(_hand).origin + face * Vector3(0.0, 0.0, REACH)
	var world := skeleton.global_transform
	held.emit(Transform3D((world.basis.orthonormalized() * face).orthonormalized(), world * at))


func _find_bones(skeleton: Skeleton3D) -> bool:
	_upper = skeleton.find_bone("upperarm_l")
	_lower = skeleton.find_bone("lowerarm_l")
	_hand = skeleton.find_bone("hand_l")
	return _upper != -1 and _lower != -1 and _hand != -1


## Two-bone reach: the elbow goes where the arm's lengths put it, on the
## ELBOW side of the line from the shoulder to the wrist.
func _bend_arm(skeleton: Skeleton3D, shoulder: Vector3, wrist: Vector3) -> void:
	var elbow_now := skeleton.get_bone_global_pose(_lower).origin
	var wrist_now := skeleton.get_bone_global_pose(_hand).origin
	var a := shoulder.distance_to(elbow_now)
	var b := elbow_now.distance_to(wrist_now)
	var line := wrist - shoulder
	var length := clampf(line.length(), absf(a - b) + 0.01, a + b - 0.005)
	var ahead := line.normalized()
	var along := (a * a - b * b + length * length) / (2.0 * length)
	var out := sqrt(maxf(a * a - along * along, 0.0))
	var elbow := shoulder + ahead * along + ELBOW.slide(ahead).normalized() * out
	_point(skeleton, _upper, elbow_now - shoulder, elbow - shoulder)
	var lower_now := skeleton.get_bone_global_pose(_lower).origin
	_point(skeleton, _lower, skeleton.get_bone_global_pose(_hand).origin - lower_now, shoulder + ahead * length - lower_now)


func _point(skeleton: Skeleton3D, bone: int, now: Vector3, wanted: Vector3) -> void:
	var pose := skeleton.get_bone_global_pose(bone)
	pose.basis = Basis(Quaternion(now.normalized(), wanted.normalized())) * pose.basis
	skeleton.set_bone_global_pose(bone, pose)
