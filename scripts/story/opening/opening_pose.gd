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
## Head down, in radians.
var bow := 0.0
## Goes wherever the right hand does: its screen out of the palm, its top out of the fist.
var handset: Node3D

## From the middle of the fist to the middle of the handset, in its own axes.
const HELD := Vector3(0.006, 0.012, 0.012)
## Fingers and thumb round one, rather than round a bar.
const FLAT_CURL: Array[float] = [0.3, 0.8, 1.3]
const FLAT_THUMB: Array[Vector3] = [Vector3(0.05, 0.9, 0.1), Vector3(0.35, 0.75, -0.25), Vector3(0.85, 0.15, -0.5)]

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
		_grasp(skeleton, "l", into * left_at, into.basis * left_way, into.basis * left_fingers, Vector3(0.7, -0.7, -0.1), CURL)
	if right_at != Vector3.INF:
		var held := _grasp(skeleton, "r", into * right_at, into.basis * right_way, into.basis * right_fingers, Vector3(-0.6, -0.8, -0.2), right_curl)
		if handset:
			handset.global_transform = skeleton.global_transform * held * Transform3D(Basis.IDENTITY, HELD)


## Takes the handset in the right hand.
func take(what: Node3D) -> void:
	handset = what
	right_curl = FLAT_CURL
	right_thumb = FLAT_THUMB


## Puts a hand round something at `spot`, all in the skeleton's space. Where
## it came to: +Y out of the top of the fist, +Z out of the palm.
func _grasp(skeleton: Skeleton3D, which: String, spot: Vector3, way: Vector3, fingers: Vector3, elbow: Vector3, close: Array[float]) -> Transform3D:
	side = which
	thumb = right_thumb if which == "r" else THUMB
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
