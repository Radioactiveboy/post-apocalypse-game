class_name RidePose
extends DrinkerPose
## Someone sat in the carrier: down on the seat, back against it, a hand on
## each knee or wherever `right_grip` and `left_grip` say, nodding with the road.

## Where the wrists go, from the model's feet (m): +Z ahead of them, +X to
## their left.
var right_grip := Vector3(-0.17, 0.66, 0.4)
var left_grip := Vector3(0.17, 0.66, 0.4)
## How sleepy they are, 0 to 1: the head goes down.
var nod := 0.0

var _clock := 0.0


func _process_modification_with_delta(delta: float) -> void:
	_clock += delta
	super(delta)
	var skeleton := get_skeleton()
	if skeleton == null or _body.is_empty():
		return
	_reach(skeleton, "r", right_grip, Vector3(-0.8, -0.5, -0.4))
	_reach(skeleton, "l", left_grip, Vector3(0.8, -0.5, -0.4))
	var head := skeleton.get_bone_global_pose(_body["head"])
	var droop := nod * (0.5 + 0.12 * sin(_clock * 0.9 + get_instance_id() % 7))
	head.basis = Basis(Vector3.RIGHT, droop) * Basis(Vector3.BACK, 0.03 * sin(_clock * 5.1 + get_instance_id() % 5)) * head.basis
	skeleton.set_bone_global_pose(_body["head"], head)
