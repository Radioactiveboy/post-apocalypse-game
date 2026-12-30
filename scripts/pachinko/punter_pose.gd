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
	_palm_down(skeleton, "l", Vector3(-0.25, -0.2, 1.0))
	_palm_down(skeleton, "r", Vector3(0.15, -0.35, 1.0))


## Lays a hand flat, its fingers along `fingers` and its palm to the floor,
## rather than however the arm left it.
func _palm_down(skeleton: Skeleton3D, side: String, fingers: Vector3) -> void:
	var bone: int = _arms[side][2]
	var rest := skeleton.get_bone_global_rest(bone)
	var index := skeleton.get_bone_global_rest(skeleton.find_bone("index_01_" + side)).origin
	var pinky := skeleton.get_bone_global_rest(skeleton.find_bone("pinky_01_" + side)).origin
	var along := ((index + pinky) / 2.0 - rest.origin).normalized()
	var across := (index - pinky).slide(along).normalized()
	# In the rest pose the back of either hand is this way.
	var back := (across.cross(along) if side == "l" else along.cross(across)).normalized()
	var way := fingers.normalized()
	var up := Vector3.UP.slide(way).normalized()
	var turn := Basis(way, up, way.cross(up)) * Basis(along, back, along.cross(back)).inverse()
	var pose := skeleton.get_bone_global_pose(bone)
	pose.basis = turn * rest.basis
	skeleton.set_bone_global_pose(bone, pose)
