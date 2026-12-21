class_name FootPlanter
extends SkeletonModifier3D
## Keeps feet on uneven ground (steps, rubble, slopes): finds the floor under
## each foot, lowers the hips as far as the lower foot needs, and moves the
## leg IK targets (a TwoBoneIK3D placed after this modifier) so each foot sits
## that much higher or lower than the animation put it. On a flat floor the
## targets are exactly where the animation has the feet, so nothing changes.

## Furthest a foot is moved up or down to meet the floor (m).
const MAX_UP := 0.4
const MAX_DOWN := 0.35
## How far above and below the character's floor the ground is looked for.
const PROBE_UP := 0.6
const PROBE_DOWN := 0.6
## Ground steeper than this (normal's up component below it) is a wall.
const MIN_NORMAL_Y := 0.55
## How quickly the offsets follow the ground (per second).
const FOLLOW := 14.0
## Where the knees are told to point: this far ahead of the knee (m).
const POLE_AHEAD := 0.6

## The character whose floor this is (its origin is between the feet).
var character: Node3D
## Physics body to leave out of the ground probes.
var body: CollisionObject3D
var collision_mask := 1
## 0..1: how much the feet follow the ground (0 in the air).
var weight := 1.0

var _pelvis := -1
var _feet: Array[int] = []
var _knees: Array[int] = []
var _targets: Array[Node3D] = []
var _poles: Array[Node3D] = []
var _foot_world: Array[Vector3] = [Vector3.INF, Vector3.INF]
var _ground: Array[float] = [NAN, NAN]
var _offsets: Array[float] = [0.0, 0.0]
var _drop := 0.0


## Bone names are the MPFB game_engine rig's. Returns false if the skeleton
## lacks any of them.
func setup(ik: TwoBoneIK3D, targets: Array[Node3D], poles: Array[Node3D]) -> bool:
	var skeleton := get_skeleton()
	_pelvis = skeleton.find_bone("pelvis")
	_targets = targets
	_poles = poles
	ik.set_setting_count(2)
	for i in 2:
		var side: String = ["l", "r"][i]
		var thigh := skeleton.find_bone("thigh_" + side)
		var knee := skeleton.find_bone("calf_" + side)
		var foot := skeleton.find_bone("foot_" + side)
		if _pelvis < 0 or thigh < 0 or knee < 0 or foot < 0:
			return false
		_knees.append(knee)
		_feet.append(foot)
		ik.set_root_bone(i, thigh)
		ik.set_middle_bone(i, knee)
		ik.set_end_bone(i, foot)
		ik.set_target_node(i, ik.get_path_to(targets[i]))
		ik.set_pole_node(i, ik.get_path_to(poles[i]))
	return true


func _physics_process(_delta: float) -> void:
	if not active or character == null or _feet.is_empty() or weight <= 0.0:
		return
	var space := get_world_3d().direct_space_state
	var floor_y := character.global_position.y
	for i in 2:
		var foot := _foot_world[i]
		if foot == Vector3.INF:
			continue
		var query := PhysicsRayQueryParameters3D.create(Vector3(foot.x, floor_y + PROBE_UP, foot.z), Vector3(foot.x, floor_y - PROBE_DOWN, foot.z), collision_mask)
		if body:
			query.exclude = [body.get_rid()]
		var hit := space.intersect_ray(query)
		# Another character's capsule is not ground; neither is a wall.
		if hit.is_empty() or hit.collider is CharacterBody3D or (hit.normal as Vector3).y < MIN_NORMAL_Y:
			_ground[i] = floor_y
		else:
			_ground[i] = (hit.position as Vector3).y


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or character == null or _feet.is_empty():
		return
	var to_world := skeleton.global_transform
	var floor_y := character.global_position.y
	var follow := 1.0 - exp(-FOLLOW * delta) if delta > 0.0 else 1.0
	var animated: Array[Vector3] = []
	for i in 2:
		var foot := to_world * skeleton.get_bone_global_pose(_feet[i]).origin
		animated.append(foot)
		_foot_world[i] = foot
		var wanted := 0.0
		if not is_nan(_ground[i]):
			wanted = clampf(_ground[i] - floor_y, -MAX_DOWN, MAX_UP) * weight
		_offsets[i] = lerpf(_offsets[i], wanted, follow)
	_drop = minf(minf(_offsets[0], _offsets[1]), 0.0)

	var forward := -character.global_basis.z
	for i in 2:
		var knee := to_world * skeleton.get_bone_global_pose(_knees[i]).origin
		_poles[i].global_position = knee + forward * POLE_AHEAD + Vector3(0.0, _drop, 0.0)
		_targets[i].global_position = animated[i] + Vector3(0.0, _offsets[i], 0.0)

	if absf(_drop) > 0.0005:
		# Lower the hips in world space, expressed in the pelvis' parent space.
		var parent := skeleton.get_bone_parent(_pelvis)
		var down := to_world.basis.inverse() * Vector3(0.0, _drop, 0.0)
		if parent >= 0:
			down = skeleton.get_bone_global_pose(parent).basis.inverse() * down
		skeleton.set_bone_pose_position(_pelvis, skeleton.get_bone_pose_position(_pelvis) + down)
