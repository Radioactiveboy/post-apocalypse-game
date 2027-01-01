class_name OpeningPose
extends DrinkerPose
## The survivor's hands, back and knees in the opening film: on a rake at the
## ladle, round a handset, sat in the carrier. Each hand goes round whatever's
## at its spot in the world, over whatever the animation's doing.

## Where the thing in each hand is, in world space, or INF to leave that hand be.
var right_at := Vector3.INF
var left_at := Vector3.INF
## Which way the thing points out of the top of each fist (world), and which
## way the fingers lie across it before they close.
var right_way := Vector3.UP
var left_way := Vector3.UP
var right_fingers := Vector3.RIGHT
var left_fingers := Vector3.LEFT
var right_curl: Array[float] = CURL
var right_thumb: Array[Vector3] = THUMB
var left_curl: Array[float] = CURL
var left_thumb: Array[Vector3] = THUMB
## Head down, in radians.
var bow := 0.0
## Lies in the right hand: see cradle().
var handset: Node3D
## Which way is the handset's own up, in world space.
var handset_up := Vector3.UP

## From the middle of the grip to the middle of the handset: across it, up it
## and out of the palm.
const HELD := Vector3(-0.002, 0.030, 0.002)
## Fingers flat behind it with their ends round its edge, and the thumb up
## the other side.
const FLAT_CURL: Array[float] = [0.16, 0.5, 0.95]
const FLAT_THUMB: Array[Vector3] = [Vector3(0.45, 0.55, 0.7), Vector3(0.75, 0.55, 0.25), Vector3(0.85, 0.45, -0.15)]
const OPEN_CURL: Array[float] = [0.12, 0.3, 0.4]
const OPEN_THUMB: Array[Vector3] = [Vector3(0.6, 0.3, 0.75), Vector3(0.8, 0.25, 0.5), Vector3(0.9, 0.15, 0.3)]
## The forefinger lies along the back of it.
const FLAT_INDEX: Array[float] = [-0.10, -0.22, -0.30]
## How far over the hand lies from the handset's up.
const SLANT := 1.02

## Where the mouth is, in world space, for a camera to look at.
var mouth := Vector3.INF

var _sides := {}


func _process_modification_with_delta(delta: float) -> void:
	super(delta)
	var skeleton := get_skeleton()
	if skeleton == null or _body.is_empty():
		return
	if _sides.is_empty():
		for which: String in ["l", "r"]:
			side = which
			if not _find_bones(skeleton):
				return
			_sides[which] = [_bones, _along, _out, _toward_index, _handle]
	if bow != 0.0:
		var head := skeleton.get_bone_global_pose(_body["head"])
		head.basis = Basis(Vector3.RIGHT, bow) * head.basis
		skeleton.set_bone_global_pose(_body["head"], head)
	mouth = skeleton.global_transform * (skeleton.get_bone_global_pose(_body["head"]) * _mouth)
	var into := skeleton.global_transform.affine_inverse()
	if left_at != Vector3.INF:
		_grasp(skeleton, "l", into * left_at, into.basis * left_way, into.basis * left_fingers, Vector3(0.7, -0.7, -0.1), left_curl)
	if right_at != Vector3.INF:
		var held := _grasp(skeleton, "r", into * right_at, into.basis * right_way, into.basis * right_fingers, Vector3(-0.6, -0.8, -0.2), right_curl)
		if handset:
			# It lies flat on the palm, but it's upright, whatever the hand is.
			var palm := (skeleton.global_transform * held).orthonormalized()
			var up := handset_up.slide(palm.basis.z).normalized()
			var flat_on := Basis(up.cross(palm.basis.z), up, palm.basis.z)
			handset.global_transform = Transform3D(flat_on, palm.origin + flat_on * HELD)


## Opens both hands, to lay flat on something.
func open_hands() -> void:
	right_curl = OPEN_CURL
	left_curl = OPEN_CURL
	right_thumb = OPEN_THUMB
	left_thumb = OPEN_THUMB


## Takes the handset in the right hand.
func take(what: Node3D) -> void:
	handset = what
	right_curl = FLAT_CURL
	right_thumb = FLAT_THUMB


## Holds it with its middle at `at` and its screen facing along `to`, the
## forearm coming up to it from the right.
func cradle(at: Vector3, to: Vector3, up := Vector3.UP) -> void:
	var out := to.normalized()
	handset_up = up.slide(out).normalized()
	var right := handset_up.cross(out)
	right_at = at - Basis(right, handset_up, out) * HELD
	right_fingers = handset_up * cos(SLANT) - right * sin(SLANT)
	right_way = handset_up * sin(SLANT) + right * cos(SLANT)


## Puts a hand round something at `spot`, all in the skeleton's space. Where
## it came to: +Y out of the top of the fist, +Z out of the palm.
func _grasp(skeleton: Skeleton3D, which: String, spot: Vector3, way: Vector3, fingers: Vector3, elbow: Vector3, close: Array[float]) -> Transform3D:
	side = which
	thumb = right_thumb if which == "r" else left_thumb
	curl = close
	var found: Array = _sides[which]
	_bones = found[0]
	_along = found[1]
	_out = found[2]
	_toward_index = found[3]
	_handle = found[4]
	var up := way.normalized()
	var along := fingers.slide(up).normalized()
	var out := up.cross(along) * (1.0 if which == "r" else -1.0)
	var turn := Basis(along, out, up) * Basis(_along, _out, _toward_index).inverse()
	_reach(skeleton, which, spot - turn * _handle, elbow)
	var hand := skeleton.get_bone_global_pose(_bones["hand"])
	hand.basis = turn
	skeleton.set_bone_global_pose(_bones["hand"], hand)
	_close_hand(skeleton)
	return Transform3D(Basis(up.cross(out), up, out), hand * _handle)


func _close_hand(skeleton: Skeleton3D) -> void:
	super(skeleton)
	if handset == null or side != "r":
		return
	var hand := skeleton.get_bone_global_pose(_bones["hand"])
	var flat_hand := hand.basis * skeleton.get_bone_global_rest(_bones["hand"]).affine_inverse().basis
	for i in 3:
		var bone: int = _bones["index%d" % i]
		var pose := skeleton.get_bone_global_pose(bone)
		pose.basis = Basis((hand.basis * _toward_index).normalized(), FLAT_INDEX[i]) * (flat_hand * skeleton.get_bone_global_rest(bone).basis)
		skeleton.set_bone_global_pose(bone, pose)
