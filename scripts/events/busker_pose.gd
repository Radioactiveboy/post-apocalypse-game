class_name BuskerPose
extends DrinkerPose
## Holds a mouth organ to a character's lips with both hands, the left one
## opening and closing round it, and sways a little to the tune.

## The instrument, in front of the lips (m).
const IN_FRONT := 0.035
const HAND_APART := 0.05

var playing := true
var harp: Node3D

var _time := 0.0


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or (_body.is_empty() and not _find_body(skeleton)):
		return
	if is_instance_valid(harp):
		harp.visible = playing
	if not playing:
		return
	_time += delta
	lean = 0.07 + 0.05 * sin(_time * 1.9)
	_lean(skeleton)
	var head := skeleton.get_bone_global_pose(_body["head"])
	var mouth := head * _mouth + Vector3(0.0, -0.005, IN_FRONT)
	var open := 0.018 * (0.5 + 0.5 * sin(_time * 8.5))
	# The hands' own length: the wrists sit out and below.
	_reach(skeleton, "r", mouth + Vector3(-HAND_APART - 0.035, -0.075, 0.055), Vector3(-0.7, -0.8, 0.1))
	_reach(skeleton, "l", mouth + Vector3(HAND_APART + 0.035 + open, -0.075, 0.06 + open), Vector3(0.7, -0.8, 0.1))
	for side: String in ["r", "l"]:
		_point_hand(skeleton, side, mouth + Vector3(0.012 if side == "l" else -0.012, 0.01, 0.02))
	if is_instance_valid(harp):
		harp.global_transform = skeleton.global_transform.orthonormalized()
		harp.global_position = skeleton.global_transform * mouth


## Turns a hand so its fingers run from the wrist to `target`.
func _point_hand(skeleton: Skeleton3D, side: String, target: Vector3) -> void:
	var index: int = _arms[side][2]
	var hand := skeleton.get_bone_global_pose(index)
	var finger := skeleton.find_bone("middle_01_" + side)
	if finger < 0:
		return
	var along := (skeleton.get_bone_global_pose(finger).origin - hand.origin).normalized()
	hand.basis = Basis(Quaternion(along, (target - hand.origin).normalized())) * hand.basis
	skeleton.set_bone_global_pose(index, hand)
