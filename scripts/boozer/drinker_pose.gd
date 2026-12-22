class_name DrinkerPose
extends BatGrip
## Sits a character down and puts a glass in their right hand, over whatever
## the animation is doing. There are no sitting or drinking clips, so this
## bends the legs over the seat, reaches the arm to wherever the glass is
## (on the table, or up at the mouth as `sip` goes to 1) and wraps the
## fingers round it.
##
## Added last of the skeleton's modifiers, after the feet have been planted,
## so the seated legs win. Positions given to it are in world space.

## The middle of a pint glass from its base, and how far its rim is from there (m).
const GLASS_MIDDLE := 0.065
const GLASS_RIM := 0.085
## The mouth, in the model's rest pose (see NpcGear for the head's measurements).
const MOUTH := Vector3(0.0, 1.655, 0.165)
const LOOSE_CURL: Array[float] = [0.55, 1.35, 1.9]
## Fingers round a glass: forward and across the body.
const FINGERS_ALONG := Vector3(0.6, 0.0, 0.8)

## Height of the seat (m), or below 0 for standing.
var seat := -1.0
## How far the back leans forward over the table (radians).
var lean := 0.12
## A hand on a glass at all.
var drinking := false
## Where the glass stands (its base) between sips.
var glass_rest := Vector3.ZERO
## Where the left hand lies, or INF to leave it to the animation.
var left_rest := Vector3.INF
## 0 with the glass down, 1 with it at the lips.
var sip := 0.0
## 0 with the glass down, 1 with it held up to the room.
var toast := 0.0
## 0 to 1: holds the glass in front of the chest rather than at glass_rest
## (turned round on a bar stool, say).
var held := 0.0
var glass: Node3D

var _body := {}
var _arms := {}
var _mouth := Vector3.ZERO


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or (_body.is_empty() and not _find_body(skeleton)):
		return
	if seat >= 0.0:
		_sit(skeleton)
	_lean(skeleton)
	var to_skeleton := skeleton.global_transform.affine_inverse()
	if left_rest != Vector3.INF:
		_reach(skeleton, "l", to_skeleton * left_rest, Vector3(0.7, -0.6, -0.4))
	if drinking:
		_hold_glass(skeleton, to_skeleton)


func _find_body(skeleton: Skeleton3D) -> bool:
	curl = LOOSE_CURL
	if not _find_bones(skeleton):
		return false
	_handle = _handle + _out * 0.028
	var found := {}
	for bone: String in ["pelvis", "spine_01", "head", "thigh_l", "calf_l", "foot_l", "thigh_r", "calf_r", "foot_r"]:
		found[bone] = skeleton.find_bone(bone)
		if found[bone] < 0:
			return false
	for side: String in ["l", "r"]:
		_arms[side] = [skeleton.find_bone("upperarm_" + side), skeleton.find_bone("lowerarm_" + side), skeleton.find_bone("hand_" + side)]
	_mouth = skeleton.get_bone_global_rest(found["head"]).affine_inverse() * MOUTH
	_body = found
	return true


## Hips on the seat, thighs forward and a little apart, feet under the knees.
func _sit(skeleton: Skeleton3D) -> void:
	var height := skeleton.global_basis.get_scale().y
	var pelvis := skeleton.get_bone_global_pose(_body["pelvis"])
	pelvis.origin = Vector3(0.0, seat / height + 0.11, 0.0)
	skeleton.set_bone_global_pose(_body["pelvis"], pelvis)
	for side: String in ["l", "r"]:
		var out := 0.16 if side == "l" else -0.16
		var turn := Basis(Vector3.UP, out)
		_set_turn(skeleton, "thigh_" + side, turn * Basis(Vector3.RIGHT, -1.46))
		# From a bar stool the feet go back to the footrail.
		_set_turn(skeleton, "calf_" + side, turn * Basis(Vector3.RIGHT, 0.28 if seat > 0.6 else 0.05))
		_set_turn(skeleton, "foot_" + side, turn * Basis(Vector3.RIGHT, 0.12 if seat > 0.6 else 0.0))


## Puts a bone at its rest direction turned by `turn` (skeleton axes).
func _set_turn(skeleton: Skeleton3D, bone: String, turn: Basis) -> void:
	var index: int = _body[bone]
	var pose := skeleton.get_bone_global_pose(index)
	pose.basis = turn * skeleton.get_bone_global_rest(index).basis
	skeleton.set_bone_global_pose(index, pose)


func _lean(skeleton: Skeleton3D) -> void:
	# Tipping the glass up straightens the back.
	var amount := lean * (1.0 - 0.8 * maxf(sip, toast))
	if absf(amount) < 0.001:
		return
	var spine := skeleton.get_bone_global_pose(_body["spine_01"])
	spine.basis = Basis(Vector3.RIGHT, amount) * spine.basis
	skeleton.set_bone_global_pose(_body["spine_01"], spine)


func _hold_glass(skeleton: Skeleton3D, to_skeleton: Transform3D) -> void:
	var up := smoothstep(0.0, 1.0, sip)
	var cheers := smoothstep(0.0, 1.0, toast)
	var shoulder := skeleton.get_bone_global_pose(_arms["r"][0]).origin
	var middle := to_skeleton * glass_rest + Vector3.UP * GLASS_MIDDLE
	middle = middle.lerp(shoulder + Vector3(0.1, -0.2, 0.34), smoothstep(0.0, 1.0, held))
	middle = middle.lerp(shoulder + Vector3(-0.02, 0.26, 0.36), cheers)
	var axis_up := Vector3.UP.rotated(Vector3.RIGHT, -0.95 * up)
	var mouth := skeleton.get_bone_global_pose(_body["head"]) * _mouth
	# A little out from the straight line, so it swings up rather than through the chest.
	middle = middle.lerp(mouth - axis_up * GLASS_RIM + Vector3(0.0, 0.0, 0.035), up) + Vector3(0.0, 0.0, 0.1) * sin(up * PI)
	var along := (FINGERS_ALONG - axis_up * FINGERS_ALONG.dot(axis_up)).normalized()
	var wanted := Basis(along, axis_up.cross(along), axis_up)
	var turn := wanted * Basis(_along, _out, _toward_index).inverse()
	_reach(skeleton, "r", middle - turn * _handle, Vector3(-0.55, -0.8, -0.25))
	var hand := skeleton.get_bone_global_pose(_bones["hand"])
	hand.basis = turn
	skeleton.set_bone_global_pose(_bones["hand"], hand)
	_close_hand(skeleton)
	if is_instance_valid(glass):
		var held_at := skeleton.get_bone_global_pose(_bones["hand"]) * _handle
		var side := axis_up.cross(Vector3.BACK if absf(axis_up.z) < 0.9 else Vector3.UP).normalized()
		var stand := Basis(side, axis_up, side.cross(axis_up))
		glass.global_transform = Transform3D(skeleton.global_basis.orthonormalized() * stand, skeleton.global_transform * (held_at - axis_up * GLASS_MIDDLE))


## Bends an arm so its wrist reaches `target` (skeleton space), the elbow
## toward `pole`.
func _reach(skeleton: Skeleton3D, side: String, target: Vector3, pole: Vector3) -> void:
	var bones: Array = _arms[side]
	var upper := skeleton.get_bone_global_pose(bones[0])
	var elbow := skeleton.get_bone_global_pose(bones[1]).origin
	var wrist := skeleton.get_bone_global_pose(bones[2]).origin
	var a := upper.origin.distance_to(elbow)
	var b := elbow.distance_to(wrist)
	var to_target := target - upper.origin
	var distance := clampf(to_target.length(), absf(a - b) + 0.01, a + b - 0.005)
	var way := to_target.normalized()
	var x := (a * a - b * b + distance * distance) / (2.0 * distance)
	var y := sqrt(maxf(a * a - x * x, 0.0))
	var bent := upper.origin + way * x + pole.slide(way).normalized() * y
	upper.basis = Basis(Quaternion((elbow - upper.origin).normalized(), (bent - upper.origin).normalized())) * upper.basis
	skeleton.set_bone_global_pose(bones[0], upper)
	var lower := skeleton.get_bone_global_pose(bones[1])
	wrist = skeleton.get_bone_global_pose(bones[2]).origin
	var end := upper.origin + way * distance
	lower.basis = Basis(Quaternion((wrist - lower.origin).normalized(), (end - lower.origin).normalized())) * lower.basis
	skeleton.set_bone_global_pose(bones[1], lower)
