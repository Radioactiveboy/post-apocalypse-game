class_name GripModifier
extends SkeletonModifier3D
## Closes a hand's fingers round a weapon's grip, over whatever the animation
## does with them (the everyday movement clips leave the fingers straight).
## Each finger joint turns towards the palm by a set angle, the thumb folds
## over them; the same curl tools/weapons/animate.py keys into the weapon
## clips, so a swing and a walk hold the weapon alike.
##
## Add one per hand as a child of the Skeleton3D and call setup(). Fade it in
## and out with `influence`.

## Degrees per joint: knuckle, middle, tip. Same as animate.py.
const CURL := {"01": 62.0, "02": 88.0, "03": 55.0}
const THUMB_CURL := {"01": 12.0, "02": 30.0, "03": 35.0}
const FINGERS: Array[String] = ["index", "middle", "ring", "pinky"]

## Bone index -> the bone's pose rotation with the curl applied.
var _poses := {}


## Works out the curl for the `side` ("r" or "l") hand. Returns false if the
## skeleton has no such hand.
func setup(skeleton: Skeleton3D, side: String) -> bool:
	_poses.clear()
	var names: Array[String] = ["hand", "index_01", "pinky_01", "middle_01", "thumb_01", "thumb_02", "thumb_03"]
	var at := {}
	for part in names:
		var bone := skeleton.find_bone("%s_%s" % [part, side])
		if bone == -1:
			return false
		at[part] = skeleton.get_bone_global_rest(bone).origin
	var lateral: Vector3 = (at["index_01"] - at["pinky_01"]).normalized()
	var along_hand: Vector3 = (at["middle_01"] - at["hand"]).normalized()
	var knuckles: Vector3 = (at["index_01"] + at["pinky_01"]) / 2.0
	var palm := lateral.cross(along_hand)
	# The thumb's tip lies to the palm's side; its root is level with the knuckles.
	if palm.dot(at["thumb_03"] - knuckles) < 0.0:
		palm = -palm
	# Turning about `axis` swings a finger towards the palm.
	var axis := lateral if lateral.cross(along_hand).dot(palm) > 0.0 else -lateral
	for finger in FINGERS:
		# Each finger about its own hinge, as they fan out.
		var root := skeleton.get_bone_global_rest(skeleton.find_bone("%s_01_%s" % [finger, side])).origin
		var tip := skeleton.get_bone_global_rest(skeleton.find_bone("%s_03_%s" % [finger, side])).origin
		var hinge := (tip - root).normalized().cross(palm).normalized()
		if hinge.dot(axis) < 0.0:
			hinge = -hinge
		for joint: String in CURL:
			_add(skeleton, "%s_%s_%s" % [finger, joint, side], hinge, CURL[joint])
	var thumb_axis: Vector3 = (at["thumb_02"] - at["thumb_01"]).normalized().cross(palm).normalized()
	if thumb_axis.dot(axis) < 0.0:
		thumb_axis = -thumb_axis
	for joint: String in THUMB_CURL:
		_add(skeleton, "thumb_%s_%s" % [joint, side], thumb_axis, THUMB_CURL[joint])
	return true


func _add(skeleton: Skeleton3D, bone_name: String, axis: Vector3, degrees: float) -> void:
	var bone := skeleton.find_bone(bone_name)
	if bone == -1:
		return
	var rest := skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
	var local_axis := (skeleton.get_bone_global_rest(bone).basis.orthonormalized().inverse() * axis).normalized()
	_poses[bone] = rest * Quaternion(local_axis, deg_to_rad(degrees))


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	for bone: int in _poses:
		skeleton.set_bone_pose_rotation(bone, _poses[bone])
