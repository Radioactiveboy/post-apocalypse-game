class_name CharacterRig
extends Node3D
## Adjusts a character's animated pose to the world, with Godot's skeleton
## modifiers (they run after the AnimationTree, in this order):
##
## - FootPlanter + TwoBoneIK3D: feet stand on steps and rubble instead of
##   floating over or sinking into them.
## - BoneTwistDisperser3D: a wrist's twist is shared along the forearm, so
##   the skin there turns smoothly instead of pinching at the wrist (the rig
##   has no forearm twist bones).
## - LookAtModifier3D on neck and head: the head turns towards whatever
##   look_at_point() was given, within a neck's reach, easing in and out.
##
## CharacterModel builds one for every rigged model.

## How far the head and neck may turn from the animation (radians): side to
## side, then up and down. The neck takes part of the turn, the head the rest.
const HEAD_YAW := deg_to_rad(75.0)
const HEAD_PITCH := deg_to_rad(30.0)
const NECK_YAW := deg_to_rad(40.0)
const NECK_PITCH := deg_to_rad(15.0)
const NECK_SHARE := 0.45
## Targets further round than this from the chest's facing are let go of,
## rather than the head straining at its limit (radians).
const LOOK_GIVE_UP := deg_to_rad(100.0)
## Seconds for the gaze to settle on a new point, and to fade in or out.
const LOOK_SETTLE := 0.25
const LOOK_FADE := 0.4
const FEET_FADE := 0.15
## Beyond this distance from the camera (m) none of this would show, so the
## modifiers are switched off to save their cost (most on the web build).
const DETAIL_DISTANCE := 18.0

var _character: Node3D
var _skeleton: Skeleton3D
var _feet: FootPlanter
var _leg_ik: TwoBoneIK3D
var _look_target: Node3D
var _neck: LookAtModifier3D
var _head: LookAtModifier3D
var _look_goal := Vector3.INF
var _look_weight := 0.0
var _feet_weight := 1.0
var _twist: BoneTwistDisperser3D
var _detailed := true


func setup(character: Node3D, skeleton: Skeleton3D) -> void:
	_character = character
	_skeleton = skeleton
	var body := character.get_parent() as CollisionObject3D
	_setup_feet(body)
	_setup_twist()
	_setup_look()


func _setup_feet(body: CollisionObject3D) -> void:
	var targets: Array[Node3D] = []
	var poles: Array[Node3D] = []
	for i in 4:
		var marker := Node3D.new()
		marker.name = ["FootTargetL", "FootTargetR", "KneePoleL", "KneePoleR"][i]
		marker.top_level = true
		add_child(marker)
		(targets if i < 2 else poles).append(marker)
	_feet = FootPlanter.new()
	_feet.name = "FootPlanter"
	_skeleton.add_child(_feet)
	var ik := TwoBoneIK3D.new()
	ik.name = "LegIK"
	_skeleton.add_child(ik)
	_leg_ik = ik
	_feet.character = _character
	_feet.body = body
	if not _feet.setup(ik, targets, poles):
		_feet.queue_free()
		ik.queue_free()
		_feet = null
		_leg_ik = null


func _setup_twist() -> void:
	var twist := BoneTwistDisperser3D.new()
	twist.name = "ForearmTwist"
	var sides: Array[String] = []
	for side: String in ["l", "r"]:
		if _skeleton.find_bone("lowerarm_" + side) >= 0 and _skeleton.find_bone("hand_" + side) >= 0:
			sides.append(side)
	if sides.is_empty():
		return
	_skeleton.add_child(twist)
	_twist = twist
	twist.setting_count = sides.size()
	for i in sides.size():
		twist.set_root_bone_name(i, "upperarm_" + sides[i])
		twist.set_end_bone_name(i, "hand_" + sides[i])
		twist.set_extend_end_bone(i, true)
		twist.set_end_bone_direction(i, SkeletonModifier3D.BONE_DIRECTION_FROM_PARENT)
		twist.set_disperse_mode(i, BoneTwistDisperser3D.DISPERSE_MODE_WEIGHTED)


func _setup_look() -> void:
	if _skeleton.find_bone("head") < 0 or _skeleton.find_bone("neck_01") < 0:
		return
	_look_target = Node3D.new()
	_look_target.name = "LookTarget"
	_look_target.top_level = true
	add_child(_look_target)
	_neck = _look_modifier("neck_01", NECK_YAW, NECK_PITCH)
	_head = _look_modifier("head", HEAD_YAW, HEAD_PITCH)


func _look_modifier(bone_name: String, yaw: float, pitch: float) -> LookAtModifier3D:
	var look := LookAtModifier3D.new()
	look.name = "Look_" + bone_name
	_skeleton.add_child(look)
	look.bone_name = bone_name
	# Which of the bone's own axes faces forward and which points up, from
	# its rest pose and which way the character faces.
	var rest := _skeleton.get_bone_global_rest(_skeleton.find_bone(bone_name)).basis.orthonormalized()
	var to_skeleton := (_character.global_basis.inverse() * _skeleton.global_basis).orthonormalized().inverse()
	var forward := rest.inverse() * (to_skeleton * Vector3.FORWARD)
	var up := rest.inverse() * (to_skeleton * Vector3.UP)
	look.forward_axis = _nearest_axis(forward)
	look.primary_rotation_axis = up.abs().max_axis_index() as Vector3.Axis
	look.use_secondary_rotation = true
	look.use_angle_limitation = true
	look.symmetry_limitation = true
	look.primary_limit_angle = yaw
	look.primary_damp_threshold = 0.7
	look.secondary_limit_angle = pitch
	look.secondary_damp_threshold = 0.7
	look.target_node = look.get_path_to(_look_target)
	look.influence = 0.0
	return look


## The SkeletonModifier3D.BoneAxis closest to a direction in bone space.
static func _nearest_axis(direction: Vector3) -> SkeletonModifier3D.BoneAxis:
	var axis := direction.abs().max_axis_index()
	var negative := direction[axis] < 0.0
	return (axis * 2 + (1 if negative else 0)) as SkeletonModifier3D.BoneAxis


func look_at_point(point: Vector3) -> void:
	_look_goal = point


func look_ahead() -> void:
	_look_goal = Vector3.INF


## The point the head was told to turn to, or Vector3.INF for none.
func look_goal() -> Vector3:
	return _look_goal


## Whether the feet are being thrown about: they're picked up, not dragged.
func set_stepping(on: bool) -> void:
	if _feet:
		_feet.stepping = on


## Steps to wherever the feet go next instead of sliding there.
func restep() -> void:
	if _feet:
		_feet.restep()


## Called every frame by CharacterModel. `planted` is false while the
## character is in the air or lying dead.
func update(delta: float, planted: bool) -> void:
	var camera := get_viewport().get_camera_3d()
	var distance := camera.global_position.distance_to(_character.global_position) if camera else 0.0
	var detailed := distance < DETAIL_DISTANCE
	var cloth := _skeleton.get_node_or_null(LooseCloth.NODE_NAME) as LooseCloth
	if cloth:
		cloth.update(distance if _character.is_visible_in_tree() else INF)
	if detailed != _detailed:
		_detailed = detailed
		for modifier: SkeletonModifier3D in [_feet, _leg_ik, _twist]:
			if modifier:
				modifier.active = detailed
	if not detailed:
		if _head:
			_head.active = false
			_neck.active = false
		return
	if _feet:
		_feet_weight = move_toward(_feet_weight, 1.0 if planted else 0.0, delta / FEET_FADE)
		_feet.weight = _feet_weight
	if _head == null:
		return
	var wanted := 0.0
	if _look_goal != Vector3.INF:
		var head := _skeleton.global_transform * _skeleton.get_bone_global_pose(_skeleton.find_bone("head")).origin
		var to_goal := _look_goal - head
		var facing := -_character.global_basis.z
		var flat := Vector3(to_goal.x, 0.0, to_goal.z)
		if flat.length_squared() > 0.01 and facing.angle_to(flat) < LOOK_GIVE_UP:
			wanted = 1.0
			if _look_weight <= 0.0:
				_look_target.global_position = _look_goal
			else:
				_look_target.global_position = _look_target.global_position.lerp(_look_goal, 1.0 - exp(-delta / LOOK_SETTLE * 3.0))
	_look_weight = move_toward(_look_weight, wanted, delta / LOOK_FADE)
	var eased := smoothstep(0.0, 1.0, _look_weight)
	_head.influence = eased
	_neck.influence = eased * NECK_SHARE
	_head.active = _look_weight > 0.0
	_neck.active = _look_weight > 0.0
