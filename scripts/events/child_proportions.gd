class_name ChildProportions
extends SkeletonModifier3D
## Makes a scaled-down adult read as a child: a bigger head for the body.

const HEAD := 1.24

var _head := -2


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	if _head == -2:
		_head = skeleton.find_bone("head")
	if _head >= 0:
		skeleton.set_bone_pose_scale(_head, Vector3.ONE * HEAD)
