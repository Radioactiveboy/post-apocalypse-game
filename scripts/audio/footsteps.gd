class_name Footsteps
extends Node3D
## Footfalls for a character (the player, an enemy, an NPC). A step sounds
## each time a foot comes down in the animation, so steps stay in time with
## the legs at any speed: the planted foot is the lower of the two, so when
## the other drops below it, that one has just come down. Without a skeleton
## (the capsule stand-in) steps fall every stride's distance instead. Coming
## down from a jump or a drop lands with a thud.
##
## Add as a child of the CharacterBody3D, after its model, then call bind().

const FOOT_BONES: Array[String] = ["foot_l", "foot_r"]
## Below this ground speed (m/s) feet shuffling in place stay quiet.
const MIN_SPEED := 0.35
## From this speed up, the harder running takes play.
const RUN_SPEED := 3.0
## How far (m) a foot must drop below the other to count as coming down;
## stops the two feet passing each other from sounding twice.
const SWAP := 0.015
## Shortest time between two steps (s).
const MIN_GAP := 0.1
## Running, the swinging foot passes below the other as that one pushes off,
## a moment before it lands; the step waits this long (s) to meet the floor.
const RUN_DELAY := 0.045
## Stride length (m) for the distance fallback, walking and running.
const WALK_STRIDE := 0.75
const RUN_STRIDE := 1.5
## Falling faster than this (m/s) lands with a thud.
const LAND_SPEED := 3.5
const WALK_DB := -13.0
const RUN_DB := -7.0
const LAND_DB := -5.0

## Added to every step's volume (NPCs are quieter than the player).
var loudness_db := 0.0

var _body: CharacterBody3D
var _model: CharacterModel
var _skeleton: Skeleton3D
var _feet: Array[int] = []
var _down := -1
## Seconds since the foot that just went lower started coming down, or -1.
var _landing := -1.0
var _since := 0.0
var _stride_left := 0.0
var _fall_speed := 0.0
var _was_on_floor := true
var _walk: AudioStreamPlayer3D
var _run: AudioStreamPlayer3D
var _land: AudioStreamPlayer3D


func bind(body: CharacterBody3D, model: CharacterModel, extra_db := 0.0, max_distance := 25.0) -> void:
	_body = body
	_model = model
	loudness_db = extra_db
	_walk = WorldSounds.emitter(self, WALK_DB, 0.05, max_distance)
	_walk.stream = WorldSounds.takes("footstep_walk", WorldSounds.WALK_TAKES)
	_run = WorldSounds.emitter(self, RUN_DB, 0.05, max_distance)
	_run.stream = WorldSounds.takes("footstep_run", WorldSounds.RUN_TAKES)
	_land = WorldSounds.emitter(self, LAND_DB, 0.05, max_distance)
	_land.stream = WorldSounds.one("land")
	for player in [_walk, _run, _land]:
		(player as AudioStreamPlayer3D).max_polyphony = 2


func _physics_process(delta: float) -> void:
	if _body == null:
		return
	_since += delta
	var on_floor := _body.is_on_floor()
	var speed := Vector2(_body.velocity.x, _body.velocity.z).length()

	if not on_floor:
		_fall_speed = maxf(_fall_speed, -_body.velocity.y)
	elif not _was_on_floor:
		if _fall_speed > LAND_SPEED:
			_land.volume_db = LAND_DB + loudness_db + remap(clampf(_fall_speed, LAND_SPEED, 9.0), LAND_SPEED, 9.0, -4.0, 2.0)
			_land.play()
			_since = 0.0
			_stride_left = WALK_STRIDE * 0.5
		_fall_speed = 0.0
	_was_on_floor = on_floor

	if not _find_feet():
		# No skeleton to watch: a step every stride.
		if on_floor and speed > MIN_SPEED:
			_stride_left -= speed * delta
			if _stride_left <= 0.0:
				_stride_left = remap(clampf(speed, 1.0, 6.0), 1.0, 6.0, WALK_STRIDE, RUN_STRIDE)
				_step(speed)
		return

	var to_world := _skeleton.global_transform
	var left := (to_world * _skeleton.get_bone_global_pose(_feet[0]).origin).y
	var right := (to_world * _skeleton.get_bone_global_pose(_feet[1]).origin).y
	var lower := _down
	if left < right - SWAP:
		lower = 0
	elif right < left - SWAP:
		lower = 1
	if lower != _down:
		_down = lower
		_landing = 0.0
	if _landing < 0.0:
		return
	if _landing >= (RUN_DELAY if speed >= RUN_SPEED else 0.0):
		_landing = -1.0
		if on_floor and speed > MIN_SPEED and _since >= MIN_GAP:
			_step(speed)
	else:
		_landing += delta


func _step(speed: float) -> void:
	_since = 0.0
	var running := speed >= RUN_SPEED
	var player := _run if running else _walk
	# A slow walk is softer than a brisk one.
	var pace := remap(clampf(speed, MIN_SPEED, 2.0), MIN_SPEED, 2.0, -6.0, 0.0) if not running else 0.0
	player.volume_db = (RUN_DB if running else WALK_DB) + pace + loudness_db
	player.play()


func _find_feet() -> bool:
	if not _feet.is_empty():
		return is_instance_valid(_skeleton)
	if _model == null:
		return false
	_skeleton = _model.get_skeleton()
	if _skeleton == null:
		return false
	for bone_name in FOOT_BONES:
		var bone := _skeleton.find_bone(bone_name)
		if bone < 0:
			_feet.clear()
			_skeleton = null
			_model = null  # A different rig: use the distance fallback.
			return false
		_feet.append(bone)
	return true
