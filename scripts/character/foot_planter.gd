class_name FootPlanter
extends SkeletonModifier3D
## Keeps feet on uneven ground (steps, rubble, slopes): finds the floor under
## each foot, lowers the hips as far as the lower foot needs, and moves the
## leg IK targets (a TwoBoneIK3D placed after this modifier) so each foot sits
## that much higher or lower than the animation put it. On a flat floor the
## targets are exactly where the animation has the feet, so nothing changes.
##
## A foot that carries weight is also held to its spot on the ground while the
## body moves over it, taking up what's left of a slide (blending between
## clips, setting off, stopping, turning).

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
## A foot's planted while its ball is this close to its lowest (m) and slower
## over the ground than this (m/s), and let go of once it's been pulled this
## far (m) or is lifted.
const PLANT_HEIGHT := 0.045
const PLANT_SPEED := 0.9
const PLANT_REACH := 0.16
## Both of those grow by this much for each m/s they're going: a running foot
## lands and leaves faster, and is on the ground too briefly to be held as strictly.
const PLANT_SPEED_RUNNING := 0.6
const PLANT_REACH_RUNNING := 0.02
## How quickly a foot that's let go of catches up with the animation (per second).
const PLANT_RELEASE := 11.0
## While `stepping`, a foot that goes over the ground faster than this (m/s) is
## picked up: this much (m) for each m/s more, at most so far, this quickly
## (per second).
const LIFT_FROM := 0.7
const LIFT := 0.045
const LIFT_MOST := 0.09
const LIFT_FOLLOW := 60.0
## restep(): how long a foot takes to get there (s), how high it goes on the
## way (m), and what's near enough to leave where it is (m).
const STEP_TIME := 0.27
const STEP_HEIGHT := 0.085
const STEP_FROM := 0.02
## Where the knees are told to point: this far ahead of the knee (m).
const POLE_AHEAD := 0.6

## The character whose floor this is (its origin is between the feet).
var character: Node3D
## Physics body to leave out of the ground probes.
var body: CollisionObject3D
var collision_mask := 1
## 0..1: how much the feet follow the ground (0 in the air).
var weight := 1.0
## Being sent staggering: no foot is dragged over the ground.
var stepping := false

var _pelvis := -1
var _feet: Array[int] = []
var _knees: Array[int] = []
var _targets: Array[Node3D] = []
var _poles: Array[Node3D] = []
var _foot_world: Array[Vector3] = [Vector3.INF, Vector3.INF]
var _ground: Array[float] = [NAN, NAN]
var _offsets: Array[float] = [0.0, 0.0]
var _drop := 0.0
var _balls: Array[int] = []
## Where they were, and how fast they're going (m/s, level).
var _stood_at := Vector3.INF
var _going := 0.0
var _ball_rest: Array[float] = [0.0, 0.0]
var _ball_was: Array[Vector3] = [Vector3.INF, Vector3.INF]
var _planted: Array[bool] = [false, false]
## Where the ball of a planted foot is held, and how far off the animation
## each foot is being kept (level, in the world).
var _spots: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _slips: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _lifts: Array[float] = [0.0, 0.0]
## Feet on their way from where they stood to where the animation wants them:
## where that was, and how long since each set off (s; less than nothing while
## it waits its turn, INF when it's there).
var _stood: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _since: Array[float] = [INF, INF]


## The animation's about to have the feet somewhere else: they step there from
## where they are, one after the other, rather than sliding.
func restep() -> void:
	if _foot_world[0] == Vector3.INF or not active:
		return
	for i in 2:
		_stood[i] = _foot_world[i] + _slips[i]
		_planted[i] = false
	# The one that's further from under the hips goes first.
	var skeleton := get_skeleton()
	var hips := skeleton.global_transform * skeleton.get_bone_global_pose(_pelvis).origin
	var flat := Vector3(1.0, 0.0, 1.0)
	var first := 0 if ((_stood[0] - hips) * flat).length() > ((_stood[1] - hips) * flat).length() else 1
	_since[first] = 0.0
	_since[1 - first] = -STEP_TIME * 0.85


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
		var ball := skeleton.find_bone("ball_" + side)
		if ball >= 0:
			_balls.append(ball)
			_ball_rest[i] = skeleton.get_bone_global_rest(ball).origin.y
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

	if delta > 0.0:
		var flat := Vector3(1.0, 0.0, 1.0)
		var gone := ((character.global_position - _stood_at) * flat).length() / delta if _stood_at != Vector3.INF else 0.0
		_going = lerpf(_going, gone if gone < 20.0 else 0.0, 1.0 - exp(-FOLLOW * delta))
		_stood_at = character.global_position
	if _balls.size() == 2:
		for i in 2:
			_hold(i, to_world * skeleton.get_bone_global_pose(_balls[i]).origin, floor_y, delta)
	for i in 2:
		if _since[i] != INF:
			_step(i, animated[i], delta)

	var forward := -character.global_basis.z
	for i in 2:
		var knee := to_world * skeleton.get_bone_global_pose(_knees[i]).origin
		_poles[i].global_position = knee + forward * POLE_AHEAD + Vector3(0.0, _drop, 0.0)
		_targets[i].global_position = animated[i] + Vector3(0.0, _offsets[i] + _lifts[i], 0.0) + _slips[i]

	if absf(_drop) > 0.0005:
		# Lower the hips in world space, expressed in the pelvis' parent space.
		var parent := skeleton.get_bone_parent(_pelvis)
		var down := to_world.basis.inverse() * Vector3(0.0, _drop, 0.0)
		if parent >= 0:
			down = skeleton.get_bone_global_pose(parent).basis.inverse() * down
		skeleton.set_bone_pose_position(_pelvis, skeleton.get_bone_pose_position(_pelvis) + down)


## Works out how far foot `i`, whose ball the animation has at `ball`, is to
## be kept from there to stay on its spot.
func _hold(i: int, ball: Vector3, floor_y: float, delta: float) -> void:
	var was := _ball_was[i]
	_ball_was[i] = ball
	if delta <= 0.0 or was == Vector3.INF:
		return
	var flat := Vector3(1.0, 0.0, 1.0)
	var speed := ((ball - was) * flat).length() / delta
	var size := character.global_basis.get_scale().y
	var plant_speed := PLANT_SPEED + maxf(_going - 1.5, 0.0) * PLANT_SPEED_RUNNING
	var reach := (PLANT_REACH + maxf(_going - 1.5, 0.0) * PLANT_REACH_RUNNING) * size
	var low := ball.y - floor_y < (_ball_rest[i] + PLANT_HEIGHT) * size
	var lift := clampf((speed - LIFT_FROM) * LIFT, 0.0, LIFT_MOST) * size if stepping and low and not _planted[i] and speed < 20.0 else 0.0
	_lifts[i] = lerpf(_lifts[i], lift, 1.0 - exp(-LIFT_FOLLOW * delta))
	if weight < 0.99 or speed > 20.0:  # In the air, or put somewhere else.
		_planted[i] = false
	elif _planted[i]:
		_planted[i] = low and ((_spots[i] - ball) * flat).length() < reach and speed < plant_speed * 2.0
	elif low and speed < plant_speed:
		_planted[i] = true
		# From where it's seen now, so it doesn't jump.
		_spots[i] = ball + _slips[i]
	if _planted[i]:
		_slips[i] = (_spots[i] - ball) * flat
	else:
		_slips[i] *= exp(-PLANT_RELEASE * delta)


## Takes foot `i` on from where it stood towards where the animation has it now.
func _step(i: int, animated: Vector3, delta: float) -> void:
	_since[i] += delta
	var part := clampf(_since[i] / STEP_TIME, 0.0, 1.0)
	var left := (_stood[i] - animated) * Vector3(1.0, 0.0, 1.0)
	_planted[i] = false
	_slips[i] = left * (1.0 - smoothstep(0.0, 1.0, part))
	var size := character.global_basis.get_scale().y
	_lifts[i] = sin(part * PI) * STEP_HEIGHT * size * smoothstep(STEP_FROM, 0.14, left.length())
	if part >= 1.0 or left.length() > 1.2 * size:
		_since[i] = INF
