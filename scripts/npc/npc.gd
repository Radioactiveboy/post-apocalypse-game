class_name Npc
extends CharacterBody3D
## A person in the world, built on the same body as the player: the player's
## model and animations (CharacterModel), dressed differently (NpcLook), with
## a NavigationAgent3D to find its way round the level.
##
## Npc only knows how to walk somewhere, face something, play an action and
## be talked to. What it decides to do comes from a brain node added as a
## child: NpcRoutine for townsfolk going about their day; an enemy can bring
## its own. Brains call walk_to(), face(), play_action() and listen for
## `arrived`.
##
## Give it a `dialogue_id` (a conversation in DialogueLibrary) and the player
## can walk up and press E to talk.

signal arrived
## Walking was given up: no path, or stuck behind something.
signal blocked
signal talk_started
signal talk_ended

const MODEL_PATH := "res://assets/characters/player.glb"
## NPC-only poses (tools/character/npc_clips.py). The rest of how NPCs stand
## and walk is motion capture shared with the player (CharacterModel.MOTION_PATH).
const CLIPS_PATH := "res://assets/characters/npc_clips.glb"
const IDLES: Array[String] = ["Idle", "Idle_Arms_Crossed", "Idle_Hands_On_Hips", "Idle_Hands_Behind", "Idle_Check_Watch", "Idle_Smoke", "Idle_Tough"]
## What drifters pick from; the rest are for people with a reason to stand so.
const COMMON_IDLES: Array[String] = ["Idle", "Idle_Arms_Crossed", "Idle_Hands_On_Hips", "Idle_Check_Watch"]
## How they stand while the player talks to them.
const TALK_IDLE := "Idle_Talk"
## A stroll; the walk clip plays at about 1.1x.
const WALK_SPEED := 1.3
const RUN_SPEED := 4.5
const ACCELERATION := 8.0
## How fast an NPC turns to face something, against 10 for walking turns.
const TURN_RATE := 5.0
## Stuck if slower than this for STUCK_TIME seconds while trying to walk.
const STUCK_SPEED := 0.15
const STUCK_TIME := 2.5
## Close enough to the end of the path, measured on the flat. The baked
## navigation mesh floats a little above the floor, so the agent's own 3D
## check can stay a hair short for ever and leave them jittering on the spot.
const ARRIVE_DISTANCE := 0.4
## How far the baked navigation mesh floats above the floor (NpcNavigation:
## its cells round up). Taken off the path's points: the agent measures to
## them in 3D, and one half a metre up is never quite reached, so walkers
## used to stop dead under it wherever the mesh rises over some rubble.
const MESH_FLOAT := 0.5
## Also blocked if the path left to walk hasn't shrunk by PROGRESS_STEP metres
## in PROGRESS_TIME seconds: circling a waypoint, or shoved back and forth by
## avoidance, without ever slowing down enough to count as stuck.
const PROGRESS_STEP := 0.5
const PROGRESS_TIME := 4.0
## Stuck on the way somewhere (someone kneeling across the path, shoved up
## against a barrel), they first step aside this far and try again, up to
## DETOURS times a trip, before giving up with `blocked`.
const DETOUR_STEP := 1.4
const DETOURS := 2
const TALK_RADIUS := 1.2
## Townsfolk tread softer than the player, and are heard only close by.
const FOOTSTEP_DB := -5.0
const FOOTSTEP_RANGE := 16.0
## Turns their head to the player within this distance (m), when the player
## is in front of them; always while talking.
const NOTICE_DISTANCE := 5.0
## The player's group (player.gd GROUP).
const PLAYER_GROUP := "player"
## Clips NPCs use for their tasks, on top of the locomotion set.
const ACTIONS := {
	"interact": [["interact"], false],
	"pick_up": [["pick_up", "pickup"], false],
	"crouch": [["crouch", "crouch_idle", "crouch_idle_loop"], true],
	"hit": [["hit", "hit_chest"], false],
	"death": [["death", "death01"], false],
}

## Stable id, used for what the player has learned about this person.
@export var npc_id := ""
## Shown once the player knows it; until then `role` is shown.
@export var display_name := "Stranger"
## Shown before the player knows their name ("Noodle cook").
@export var role := "Stranger"
@export var dialogue_id := ""
## Who they answer to, for their nameplate: a key of Nameplate.FACTIONS.
@export var faction := "heights_dwellers"
## See NpcLook.
@export var look := {}
## How they stand about: one of IDLES, or "" for one picked from their id.
@export var idle := ""
## See DialogueVoice.
@export var voice := {}
## Stays exactly where it was put, even inside other collision (a cook
## behind a counter): no walking, gravity or pushing.
@export var anchored := false

var model: CharacterModel
var agent: NavigationAgent3D
## True while the player is talking to this NPC; brains should pause.
var in_conversation := false:
	set(value):
		in_conversation = value
		if model:
			model.use_clip("idle", TALK_IDLE if value else _idle)

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _walking := false
var _speed := WALK_SPEED
var _safe_velocity := Vector3.ZERO
var _face_point := Vector3.INF
var _stuck_time := 0.0
var _best_remaining := INF
var _progress_time := 0.0
## Where they're really going while side-stepping; INF when not.
var _goal := Vector3.INF
var _detours := 0
var _action := ""
var _idle := ""
var _chatter: AudioStreamPlayer3D
var _bubble: Label3D
var _bubble_time := 0.0
var _player: Node3D


func _ready() -> void:
	add_to_group("npcs")
	add_to_group(Nameplates.GROUP)
	collision_layer = 1
	collision_mask = 1
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.8
	var collision := CollisionShape3D.new()
	collision.shape = capsule
	collision.position.y = 0.9
	add_child(collision)

	model = CharacterModel.new()
	model.name = "Model"
	model.model_path = MODEL_PATH
	model.extra_clips_path = CLIPS_PATH
	add_child(model)
	for key: String in ACTIONS:
		var names: Array[String] = []
		names.assign(ACTIONS[key][0])
		model.add_action(key, names, ACTIONS[key][1])
	NpcLook.apply(model, look)
	model.use_clip("walk", "Walk_Casual")
	_idle = idle if idle != "" else COMMON_IDLES[absi(hash(npc_id)) % COMMON_IDLES.size()]
	model.use_clip("idle", _idle)
	model.scatter_phase()

	agent = NavigationAgent3D.new()
	agent.name = "Agent"
	agent.radius = 0.4
	agent.height = 1.8
	agent.path_desired_distance = 0.6
	agent.path_height_offset = MESH_FLOAT
	agent.target_desired_distance = 0.35
	agent.path_max_distance = 2.0
	agent.avoidance_enabled = true
	agent.neighbor_distance = 6.0
	agent.max_speed = RUN_SPEED
	agent.time_horizon_agents = 1.2
	agent.velocity_computed.connect(func(safe: Vector3) -> void: _safe_velocity = safe)
	add_child(agent)
	if anchored:
		agent.avoidance_enabled = false
		collision_mask = 0

	if dialogue_id != "":
		var zone := NpcTalkZone.new()
		zone.name = "TalkZone"
		zone.npc = self
		add_child(zone)

	if not anchored:
		var footsteps := Footsteps.new()
		footsteps.name = "Footsteps"
		add_child(footsteps)
		footsteps.bind(self, model, FOOTSTEP_DB, FOOTSTEP_RANGE)

	_chatter = AudioStreamPlayer3D.new()
	_chatter.name = "Voice"
	_chatter.bus = &"Voices"
	_chatter.unit_size = 3.0
	_chatter.max_distance = 18.0
	_chatter.volume_db = -6.0
	_chatter.position.y = 1.65
	add_child(_chatter)


## The name to show the player: their name once introduced, else their role.
func shown_name() -> String:
	return display_name if DialogueState.knows(npc_id) else role


## For Nameplates: what the tag over their head says. Someone you could get
## to know shows as "name unknown" until you've been introduced.
func nameplate_info() -> Dictionary:
	var detail := ""
	if DialogueState.knows(npc_id):
		detail = role
	elif dialogue_id != "":
		detail = "Name unknown"
	else:
		detail = Nameplate.FACTIONS[faction]["name"]
	return {"title": shown_name(), "detail": detail, "faction": faction}


## Starts walking to a point on the navigation mesh.
func walk_to(target: Vector3, run := false) -> void:
	stop_action()
	_speed = RUN_SPEED if run else WALK_SPEED
	agent.target_position = target
	_walking = true
	_goal = Vector3.INF
	_detours = 0
	_reset_progress()
	_face_point = Vector3.INF


func stop() -> void:
	_walking = false
	_goal = Vector3.INF
	if agent:
		agent.target_position = global_position


func is_walking() -> bool:
	return _walking


## Turns (smoothly) to look at a point, until told otherwise or walking.
func face(point: Vector3) -> void:
	_face_point = point


## Plays a task clip from ACTIONS ("interact", "pick_up", "crouch"...).
## One-shots end by themselves (see is_action_done); "crouch" holds until
## stop_action() or walking.
func play_action(key: String) -> void:
	if model == null:
		return
	_action = key
	model.play_action_smooth(key)


func stop_action() -> void:
	_action = ""


func is_action_done() -> bool:
	return _action == "" or model.is_action_done()


## Looks at the player when they come close (CharacterRig keeps the turn
## within the neck's reach and lets go of a player behind them).
func _look_at_player() -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(PLAYER_GROUP) as Node3D
		if _player == null:
			return
	var near := global_position.distance_to(_player.global_position) < NOTICE_DISTANCE
	if in_conversation or near:
		model.look_at_point(_player.global_position + Vector3.UP * 1.6)
	else:
		model.look_ahead()


## Says a short line out loud: a speech bubble over the head for a few
## seconds, with the voice muttering along.
func say(text: String, seconds := 3.5) -> void:
	if _bubble == null:
		_bubble = Label3D.new()
		_bubble.name = "Speech"
		_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_bubble.font_size = 36
		_bubble.pixel_size = 0.004
		_bubble.outline_size = 10
		_bubble.outline_modulate = Color(0.0, 0.0, 0.0, 0.85)
		_bubble.modulate = Color(1.0, 0.93, 0.78)
		_bubble.width = 420.0
		_bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_bubble.position.y = 2.15
		add_child(_bubble)
	_bubble.text = text
	_bubble.visible = true
	_bubble.modulate.a = 1.0
	_bubble.outline_modulate.a = 0.85
	_bubble_time = seconds
	mutter(clampi(text.length() / 3, 3, 14))


## A line of muttered chatter, heard nearby (see DialogueVoice).
func mutter(syllables: int) -> void:
	if _chatter == null:
		return
	DialogueVoice.babble(_chatter, voice, syllables)


func _process(delta: float) -> void:
	if _bubble_time > 0.0:
		_bubble_time -= delta
		var fade := clampf(_bubble_time / 0.5, 0.0, 1.0)
		_bubble.modulate.a = fade
		_bubble.outline_modulate.a = fade * 0.85
		if _bubble_time <= 0.0:
			_bubble.visible = false


func _physics_process(delta: float) -> void:
	if anchored:
		_turn_and_animate(Vector3.ZERO, delta)
		return
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = 0.0

	var desired := Vector3.ZERO
	if _walking and not in_conversation:
		var next := agent.get_next_path_position()
		if agent.is_navigation_finished() or _flat_distance(agent.get_final_position()) < ARRIVE_DISTANCE:
			if _goal != Vector3.INF:
				# Stepped aside: on with the real trip.
				agent.target_position = _goal
				_goal = Vector3.INF
				_reset_progress()
			else:
				_walking = false
				agent.target_position = global_position
				arrived.emit()
		else:
			var to_next := next - global_position
			to_next.y = 0.0
			if to_next.length_squared() > 0.0001:
				desired = to_next.normalized() * _speed
	agent.velocity = desired
	var target := _safe_velocity if _walking and not in_conversation else Vector3.ZERO
	velocity.x = move_toward(velocity.x, target.x, ACCELERATION * delta)
	velocity.z = move_toward(velocity.z, target.z, ACCELERATION * delta)
	move_and_slide()

	var flat := Vector3(velocity.x, 0.0, velocity.z)
	if _walking and not in_conversation:
		_stuck_time = _stuck_time + delta if flat.length() < STUCK_SPEED else 0.0
		_progress_time += delta
		var remaining := _remaining_path()
		if remaining < _best_remaining - PROGRESS_STEP:
			_best_remaining = remaining
			_progress_time = 0.0
		if _stuck_time > STUCK_TIME or _progress_time > PROGRESS_TIME:
			if not _side_step():
				_walking = false
				_goal = Vector3.INF
				agent.target_position = global_position
				blocked.emit()
	_turn_and_animate(flat, delta)


func _reset_progress() -> void:
	_stuck_time = 0.0
	_best_remaining = INF
	_progress_time = 0.0


## Heads for a reachable point a step to one side (and a little back) of the
## way they were going, then carries on to the real target. False once the
## trip's detours are used up or there's nowhere to step to.
func _side_step() -> bool:
	if _detours >= DETOURS:
		return false
	_detours += 1
	var goal := _goal if _goal != Vector3.INF else agent.target_position
	var ahead := agent.get_next_path_position() - global_position
	ahead.y = 0.0
	if ahead.length_squared() < 0.01:
		ahead = goal - global_position
		ahead.y = 0.0
	if ahead.length_squared() < 0.01:
		return false
	ahead = ahead.normalized()
	var side := ahead.cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
	var map := get_world_3d().navigation_map
	for turn: float in [1.0, -1.0]:
		var target := global_position + (side * turn - ahead * 0.4) * DETOUR_STEP
		var point := NavigationServer3D.map_get_closest_point(map, target)
		if _flat_distance(point) > DETOUR_STEP * 0.5:
			_goal = goal
			agent.target_position = point
			_reset_progress()
			return true
	return false


func _flat_distance(point: Vector3) -> float:
	return Vector2(point.x - global_position.x, point.z - global_position.z).length()


## How far there is still to walk along the current path, on the flat.
func _remaining_path() -> float:
	var path := agent.get_current_navigation_path()
	var index := agent.get_current_navigation_path_index()
	if path.is_empty() or index >= path.size():
		return _flat_distance(agent.target_position)
	var total := _flat_distance(path[index])
	for i in range(index, path.size() - 1):
		total += Vector2(path[i + 1].x - path[i].x, path[i + 1].z - path[i].z).length()
	return total


func _turn_and_animate(flat: Vector3, delta: float) -> void:
	_look_at_player()
	var speed := flat.length()
	if speed > 0.3:
		model.face_direction(flat, delta)
	elif _face_point != Vector3.INF:
		var to_point := _face_point - global_position
		to_point.y = 0.0
		if to_point.length_squared() > 0.01:
			model.face_direction(to_point, delta * TURN_RATE / 10.0)  # Slower than walking turns.

	if _action != "":
		if model.is_action_done():
			_action = ""
		else:
			return
	model.update_locomotion(speed, anchored or is_on_floor(), RUN_SPEED)
