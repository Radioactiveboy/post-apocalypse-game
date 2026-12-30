class_name BatGrip
extends SkeletonModifier3D
## Puts a bat in a character's right hand (PodGuard's), over whatever the
## animation is doing: raises the forearm by `raise`, turns the forearm and
## wrist so the fist lines up with where the bat should point, and wraps the
## fingers and thumb round the handle.
##
## The poses a modifier makes can only be read while it runs, so anything
## held has to be placed from `gripped`, not from the skeleton in _process():
## there, the hand is still where the animation left it.

## The bat's handle in world space, along +Y, each time the pose is made.
signal gripped(handle: Transform3D)

## How far the wrist bends to meet the bat (radians).
const WRIST_BEND := 0.75
const FINGERS: Array[String] = ["index", "middle", "ring", "pinky"]
## How far each finger bone has curled from straight, in total (radians).
const CURL: Array[float] = [0.8, 2.0, 3.0]
## Which way the thumb's bones point round the handle: along the fingers,
## out of the palm, and toward the forefinger.
const THUMB: Array[Vector3] = [Vector3(0.35, 0.9, -0.15), Vector3(0.9, 0.3, -0.35), Vector3(0.85, -0.3, -0.4)]
## The middle of the handle from the middle of the knuckles: along the
## fingers and out of the palm (m).
const HANDLE := Vector2(-0.001, 0.024)

var character: Node3D
## How much the forearm is held up in front, 0 to 1.
var raise := 1.0
## Which way it points then, in the character's own axes.
var direction := Vector3(0.12, 0.42, -0.9)
## Where the bat should point, in world space. The fist gets as near as a
## wrist can.
var axis := Vector3.UP
## False lets go: the arm and hand are left to the animation.
var holding := true
## How far the finger bones curl; looser round something thicker than a bat.
var curl: Array[float] = CURL
## How far the middle of the handle is from the knuckles, out of the palm (m):
## further for something thicker.
var palm := HANDLE.y
var thumb: Array[Vector3] = THUMB
## The hand it's in. For a left one (PoleHand) set `only_close`: that shuts
## the fingers, and the arm's left to whatever put it there.
var side := "r"
var only_close := false

var _bones := {}
## In the hand bone's own space, from the rest pose.
var _along := Vector3.ZERO
var _out := Vector3.ZERO
var _toward_index := Vector3.ZERO
var _handle := Vector3.ZERO


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or character == null or (_bones.is_empty() and not _find_bones(skeleton)):
		return
	if holding:
		if not only_close:
			_raise_arm(skeleton)
			_turn_fist(skeleton)
		_close_hand(skeleton)
	var hand := skeleton.global_transform * skeleton.get_bone_global_pose(_bones["hand"])
	var up := (hand.basis * _toward_index).normalized()
	var out := (hand.basis * _out).normalized()
	gripped.emit(Transform3D(Basis(out, up, out.cross(up)), hand * _handle))


## Where the middle of the handle is in the hand bone's space.
func handle_in_hand(skeleton: Skeleton3D) -> Vector3:
	if _bones.is_empty():
		_find_bones(skeleton)
	return _handle


func _find_bones(skeleton: Skeleton3D) -> bool:
	var names := {"elbow": "lowerarm_" + side, "hand": "hand_" + side}
	for finger: String in FINGERS + (["thumb"] as Array[String]):
		for i in 3:
			names["%s%d" % [finger, i]] = "%s_0%d_%s" % [finger, i + 1, side]
	var found := {}
	for key: String in names:
		found[key] = skeleton.find_bone(names[key])
		if found[key] < 0:
			return false
	_bones = found
	var from_hand := skeleton.get_bone_global_rest(_bones["hand"]).affine_inverse()
	var index := from_hand * skeleton.get_bone_global_rest(_bones["index0"]).origin
	var pinky := from_hand * skeleton.get_bone_global_rest(_bones["pinky0"]).origin
	var knuckles := (index + pinky) / 2.0
	_toward_index = (index - pinky).normalized()
	_along = (knuckles - _toward_index * knuckles.dot(_toward_index)).normalized()
	_out = _toward_index.cross(_along) * (1.0 if side == "r" else -1.0)
	_handle = knuckles + _along * HANDLE.x + _out * palm
	return true


func _raise_arm(skeleton: Skeleton3D) -> void:
	if raise <= 0.001:
		return
	var elbow := skeleton.get_bone_global_pose(_bones["elbow"])
	var now := (skeleton.get_bone_global_pose(_bones["hand"]).origin - elbow.origin).normalized()
	var wanted := ((skeleton.global_basis.inverse() * character.global_basis) * direction).normalized()
	var turn := Quaternion.IDENTITY.slerp(Quaternion(now, wanted), smoothstep(0.0, 1.0, raise))
	elbow.basis = Basis(turn) * elbow.basis
	skeleton.set_bone_global_pose(_bones["elbow"], elbow)


## The forearm rolls until the fist is in line with the bat, then the wrist
## bends the rest of the way, as far as wrists go.
func _turn_fist(skeleton: Skeleton3D) -> void:
	var wanted := (skeleton.global_basis.inverse() * axis).normalized()
	var elbow := skeleton.get_bone_global_pose(_bones["elbow"])
	var hand := skeleton.get_bone_global_pose(_bones["hand"])
	var forearm := (hand.origin - elbow.origin).normalized()
	var fist := (hand.basis * _toward_index).slide(forearm)
	var bat := wanted.slide(forearm)
	if fist.length() > 0.05 and bat.length() > 0.05:
		elbow.basis = Basis(forearm, fist.signed_angle_to(bat, forearm)) * elbow.basis
		skeleton.set_bone_global_pose(_bones["elbow"], elbow)
		hand = skeleton.get_bone_global_pose(_bones["hand"])
	var bend := Quaternion((hand.basis * _toward_index).normalized(), wanted)
	var angle := bend.get_angle()
	if angle > 0.001:
		hand.basis = Basis(Quaternion.IDENTITY.slerp(bend, minf(WRIST_BEND / angle, 1.0))) * hand.basis
		skeleton.set_bone_global_pose(_bones["hand"], hand)


func _close_hand(skeleton: Skeleton3D) -> void:
	var hand := skeleton.get_bone_global_pose(_bones["hand"])
	var hand_rest := skeleton.get_bone_global_rest(_bones["hand"]).affine_inverse().basis
	var hinge := (hand.basis * _toward_index).normalized()
	for finger in FINGERS:
		for i in 3:
			var bone: int = _bones["%s%d" % [finger, i]]
			var pose := skeleton.get_bone_global_pose(bone)
			pose.basis = Basis(hinge, curl[i] if side == "r" else -curl[i]) * (hand.basis * hand_rest * skeleton.get_bone_global_rest(bone).basis)
			skeleton.set_bone_global_pose(bone, pose)
	for i in 3:
		var bone: int = _bones["thumb%d" % i]
		var pose := skeleton.get_bone_global_pose(bone)
		# The last bone has nothing after it to point at: it carries on from
		# the one before.
		var next := skeleton.get_bone_rest(_bones["thumb%d" % mini(i + 1, 2)]).origin
		var now := (pose.basis * next).normalized()
		var way := thumb[i]
		var wanted := (hand.basis * (_along * way.x + _out * way.y + _toward_index * way.z)).normalized()
		pose.basis = Basis(Quaternion(now, wanted)) * pose.basis
		skeleton.set_bone_global_pose(bone, pose)
