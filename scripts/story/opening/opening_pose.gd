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
## Half as thick as a finger is, glove and all.
const THICK := 0.0085
## How far back a finger starts from, and how far each joint folds on the last.
const OPENS := -0.35
const FOLDS: Array[float] = [0.9, 1.5, 1.0]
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
		_grasp(skeleton, "r", into * right_at, into.basis * right_way, into.basis * right_fingers, Vector3(-0.6, -0.8, -0.2), right_curl)
		if handset:
			handset.global_transform = (skeleton.global_transform * _lying(skeleton, skeleton.get_bone_global_pose(_sides["r"][0]["hand"]))).orthonormalized()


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


## Round the handset, each finger closes joint by joint till it comes up against
## it, so none of them can go through: flat along the back, and then over
## whichever edge it gets to.
func _close_hand(skeleton: Skeleton3D) -> void:
	super(skeleton)
	if handset == null or side != "r":
		return
	var hand := skeleton.get_bone_global_pose(_bones["hand"])
	var flat_hand := hand.basis * skeleton.get_bone_global_rest(_bones["hand"]).affine_inverse().basis
	var hinge := (hand.basis * _toward_index).normalized()
	var case := _lying(skeleton, hand).affine_inverse()
	for finger: String in FINGERS:
		var straight: Array[Basis] = []
		var steps: Array[Vector3] = []
		for i in 3:
			straight.append(flat_hand * skeleton.get_bone_global_rest(_bones["%s%d" % [finger, i]]).basis)
			# The last one's got nothing after it to say how long it is.
			steps.append(skeleton.get_bone_rest(_bones["%s%d" % [finger, i + 1]]).origin if i < 2 else steps[1] * 0.92)
		var root := skeleton.get_bone_global_pose(_bones[finger + "0"]).origin
		var bent: Array[float] = [OPENS, OPENS, OPENS]
		for i in 3:
			var most := (bent[i - 1] if i > 0 else 0.0) + FOLDS[i]
			while bent[i] < most:
				var further := bent.duplicate()
				for k in range(i, 3):
					further[k] += 0.04
				if _clash(case, root, straight, steps, further, hinge, i):
					break
				bent = further
		for i in 3:
			var bone: int = _bones["%s%d" % [finger, i]]
			var pose := skeleton.get_bone_global_pose(bone)
			pose.basis = Basis(hinge, bent[i]) * straight[i]
			skeleton.set_bone_global_pose(bone, pose)
	# The thumb goes where it's told, unless the handset's there.
	for i in 3:
		var bone: int = _bones["thumb%d" % i]
		var pose := skeleton.get_bone_global_pose(bone)
		var step := skeleton.get_bone_rest(_bones["thumb%d" % mini(i + 1, 2)]).origin
		var way := pose.basis * step
		var go := way
		for n in 24:
			var worst := INF
			var off := Vector3.ZERO
			for k in range(1, 5):
				var spot := case * (pose.origin + go * k / 4.0)
				var gap := _off_case(spot)
				if gap < worst:
					worst = gap
					off = case.basis.inverse() * _way_out(spot)
			if worst >= THICK:
				break
			go = (go.normalized() + off * 0.12).normalized() * way.length()
		pose.basis = Basis(Quaternion(way.normalized(), go.normalized())) * pose.basis
		skeleton.set_bone_global_pose(bone, pose)


## Where the handset lies in the hand, in the skeleton's space: flat on the
## palm, but upright, whatever the hand is.
func _lying(skeleton: Skeleton3D, hand: Transform3D) -> Transform3D:
	var out := (hand.basis * _out).normalized()
	var up := (skeleton.global_basis.inverse() * handset_up).slide(out).normalized()
	var flat_on := Basis(up.cross(out), up, out)
	return Transform3D(flat_on, hand * _handle + flat_on * HELD)


## A finger bent like that goes into the handset, from joint `from` on.
func _clash(case: Transform3D, root: Vector3, straight: Array[Basis], steps: Array[Vector3], bent: Array[float], hinge: Vector3, from: int) -> bool:
	var at := root
	for i in 3:
		var on := Basis(hinge, bent[i]) * straight[i] * steps[i]
		if i >= from:
			for k in range(1, 6):
				if _off_case(case * (at + on * k / 5.0)) < THICK:
					return true
		at += on
	return false


## How far a spot's off the handset's case, in the handset's own space.
static func _off_case(spot: Vector3) -> float:
	var over := spot.abs() - OpeningHandset.SIZE / 2.0
	return over.max(Vector3.ZERO).length() + minf(maxf(over.x, maxf(over.y, over.z)), 0.0)


static func _way_out(spot: Vector3) -> Vector3:
	var over := spot.abs() - OpeningHandset.SIZE / 2.0
	var out := over.max(Vector3.ZERO)
	if out == Vector3.ZERO:
		out = Vector3(0.0, 0.0, 1.0) if over.z > over.x else Vector3(1.0, 0.0, 0.0)
	return (out * spot.sign()).normalized()
