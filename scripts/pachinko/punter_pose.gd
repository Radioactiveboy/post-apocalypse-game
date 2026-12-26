class_name PunterPose
extends DrinkerPose
## Sat at a pachinko machine: DrinkerPose's seat and left hand, with the right
## hand out on the dial, easing it round a hair and back.

## Where the right wrist goes (world space).
var right_rest := Vector3.ZERO

var _time := randf() * 10.0


func _process_modification_with_delta(delta: float) -> void:
	super(delta)
	var skeleton := get_skeleton()
	if skeleton == null or _arms.is_empty():
		return
	_time += delta
	var twitch := Vector3(0.0, 0.006 * sin(_time * 2.1), 0.0) if fposmod(_time, 9.0) < 5.0 else Vector3.ZERO
	_reach(skeleton, "r", skeleton.global_transform.affine_inverse() * (right_rest + twitch), Vector3(-0.7, -0.6, -0.3))
