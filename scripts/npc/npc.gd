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
const IDLES: Array[String] = ["Idle", "Idle_Arms_Crossed", "Idle_Hands_On_Hips", "Idle_Hands_Behind", "Idle_Check_Watch", "Idle_Smoke", "Idle_Tough",
	"Idle_Old", "Idle_Weary", "Idle_Pockets", "Idle_Look_Around", "Idle_Wait", "Idle_Stick"]
## How they stand while the player talks to them.
const TALK_IDLE := "Idle_Talk"
## An ordinary stroll. Everybody has a pace of their own (NpcGait): see `pace`.
const WALK_SPEED := 1.3
const RUN_SPEED := 4.5
## Walkers ease into it and slow up as they get there; runners don't.
const ACCELERATION := 3.0
const RUN_ACCELERATION := 8.0
const SLOWING := 1.1
## Heading off some other way than they face, they turn before they go: they
## stand till within the first angle and are at full pace by the second.
const TURN_FIRST := deg_to_rad(110.0)
const TURN_DONE := deg_to_rad(40.0)
## How they turn into a new direction on the move, against 10 for the player.
const STEER_RATE := 6.0
## Seconds between one way of standing and the next.
const IDLE_SPELL := Vector2(14.0, 40.0)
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
	"warm": [["warm_hands"], true], "warm_blow": [["warm_blow"], true], "warm_rub": [["warm_rub"], true],
	"eat": [["eat"], true], "stir": [["cook_stir"], true], "chop": [["cook_chop"], true],
	"counter": [["counter_work"], true], "type": [["counter_type"], true], "pay": [["pay"], false],
	"screw": [["fix_screw"], true], "hammer": [["fix_hammer"], true], "rummage": [["rummage"], true],
	"kneel": [["kneel_pray"], true], "sit_ground": [["sit_ground"], true],
	"talk": [["idle_talk"], true], "explain": [["talk_explain"], true], "argue": [["talk_argue"], true],
	"sit": [["sit"], true], "sit_forward": [["sit_forward"], true], "sit_down": [["sit_down"], false], "stand_up": [["stand_up"], false],
	"lean": [["lean_wall"], true], "lean_foot": [["lean_wall_foot"], true],
}
## What they have in their hands for it (NpcCarry.TOOLS).
const ACTION_TOOLS := {
	"eat": ["bowl", "chopsticks"], "stir": ["ladle"], "chop": ["knife"], "screw": ["screwdriver"], "hammer": ["hammer"],
}
## Actions still played while sat down or leaning; anything else would stand them up in the seat.
const PERCHED_ACTIONS: Array[String] = ["sit", "sit_forward", "sit_down", "stand_up", "lean", "lean_foot", "hit", "death"]
## Backing on to a seat or up to a wall, and stepping away from it (m/s).
const PERCH_SPEED := 0.55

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
## How they walk: a key of NpcGait.WALKS, or "" for one that suits them.
@export var walk := ""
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
			if value:
				_show_tools([])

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
var _idles: Array[String] = []
var _idle_time := 0.0
var _added_actions := {}
var _carrying := ""
var _tools: Array = []
## Where they're steering while walking, on the flat; zero when not.
var _steer := Vector3.ZERO
## Getting on to, sat on (or leant against) or getting off a seat or a wall:
## "turning", "backing", "down", "held", "rising", "leaving", or "" for neither.
var _perch := ""
var _perch_point := Vector3.INF
var _perch_facing := Vector3.FORWARD
var _perch_hold := ""
var _perch_exit := Vector3.INF
## Someone told to walk while perched gets up first: [target, run].
var _walk_after: Array = []
## What they're looking at, when the player isn't near; INF for nothing.
var attention := Vector3.INF
## Who they've looked round at (glance_at), and for how much longer.
var _glance_target: Node3D
var _glance_left := 0.0
## Multiplies how fast they walk: keeping up with somebody.
var hurry := 1.0
var _chatter: AudioStreamPlayer3D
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
	# The ones others play straight on the model; the rest are added as they come up.
	for key: String in ["interact", "pick_up", "crouch", "hit", "death"]:
		_add_action(key)
	NpcLook.apply(model, look)
	if walk == "":
		walk = look.get("walk", "")
	if not NpcGait.WALKS.has(walk):
		walk = NpcGait.pick(npc_id if npc_id != "" else display_name, look, faction)
	model.use_clip("walk", walk)
	_idles = NpcGait.idles(walk, idle)
	_idle = _idles[0]
	_idle_time = randf_range(IDLE_SPELL.x, IDLE_SPELL.y)
	_show_tools([])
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
	if _perch != "":
		_walk_after = [target, run]
		_face_point = Vector3.INF
		_get_up()
		return
	_speed = RUN_SPEED if run else pace()
	agent.target_position = target
	_walking = true
	_goal = Vector3.INF
	_detours = 0
	_reset_progress()
	_face_point = Vector3.INF


func stop() -> void:
	_walking = false
	_walk_after = []
	_goal = Vector3.INF
	if agent:
		agent.target_position = global_position
		agent.velocity = Vector3.ZERO


func is_walking() -> bool:
	return _walking or not _walk_after.is_empty()


## How fast they walk (m/s).
func pace() -> float:
	return NpcGait.pace(walk) if _carrying == "" else minf(NpcGait.pace(walk), WALK_SPEED)


## Something to carry (NpcCarry.KINDS), or "" to put it down.
func carry(kind: String) -> void:
	if _carrying == kind:
		return
	_carrying = kind
	NpcCarry.give(model, kind)
	match kind:
		"":
			model.use_clip("walk", walk)
		"crate":
			model.use_clip("walk", NpcGait.CRATE_WALK)
		_:
			model.use_clip("walk", NpcGait.LOADED_WALK if walk != "Walk_Stick" else walk)


func carried() -> String:
	return _carrying


## Turns (smoothly) to look at a point, until told otherwise or walking.
func face(point: Vector3) -> void:
	_face_point = point


## Plays a task clip from ACTIONS ("interact", "pick_up", "crouch"...).
## One-shots end by themselves (see is_action_done); "crouch" and the others
## that loop hold until stop_action() or walking.
func play_action(key: String) -> void:
	if model == null or (_perch != "" and key not in PERCHED_ACTIONS):
		return
	if not _added_actions.has(key) and ACTIONS.has(key):
		_add_action(key)
	if not model.has_action(key):
		return
	_action = key
	_show_tools(ACTION_TOOLS.get(key, []))
	model.play_action_smooth(key)


func _add_action(key: String) -> void:
	var names: Array[String] = []
	names.assign(ACTIONS[key][0])
	_added_actions[key] = model.add_action(key, names, ACTIONS[key][1])


func stop_action() -> void:
	_action = ""
	_show_tools([])


## The things in their hands; an old man's stick when they're not busy with others.
func _show_tools(tools: Array) -> void:
	var wanted := tools
	if tools.is_empty() and walk == "Walk_Stick" and _action == "":
		wanted = ["stick"]
	if wanted != _tools:
		_tools = wanted
		NpcCarry.hold(model, wanted)


# --- Sitting and leaning --------------------------------------------------------

## Backs up to `point` facing `toward` and sits down there (or leans, with
## "lean" or "lean_foot"): `hold` is the action they stay in. `point` is where
## their feet go, SEAT_BACK or WALL_BACK (tools/character/npc_motion.py) in
## front of the seat's middle or the wall. `at_once` puts them there already
## settled. They get up by themselves when told to walk somewhere.
func perch(point: Vector3, toward: Vector3, hold: String, at_once := false) -> void:
	stop()
	stop_action()
	var facing := toward - point
	facing.y = 0.0
	_perch_facing = facing.normalized()
	_perch_point = point
	_perch_hold = hold
	_perch_exit = global_position
	collision_mask = 0
	agent.avoidance_enabled = false
	velocity = Vector3.ZERO
	_perch = "turning"
	if at_once:
		_perch_exit = point + _perch_facing * 0.5
		global_position = Vector3(point.x, global_position.y, point.z)
		model.snap_facing(_perch_facing)
		_perch = "held"
		play_action(hold)


func is_perched() -> bool:
	return _perch != ""


func _get_up() -> void:
	if _perch in ["rising", "leaving"]:
		return
	if _perch in ["down", "held"] and _perch_hold.begins_with("sit"):
		_perch = "rising"
		play_action("stand_up")
	else:
		_perch = "leaving"


func _move_perched(delta: float) -> void:
	velocity = Vector3.ZERO
	match _perch:
		"turning":
			model.face_direction(_perch_facing, delta * TURN_RATE / 10.0)
			if (-model.global_basis.z).angle_to(_perch_facing) < deg_to_rad(12.0):
				_perch = "backing"
		"backing":
			model.face_direction(_perch_facing, delta)
			if _step_to(_perch_point, delta):
				_perch = "held"
				if _perch_hold.begins_with("sit"):
					_perch = "down"
					play_action("sit_down")
		"down":
			if is_action_done():
				_perch = "held"
		"held":
			if _action == "" or (_action != _perch_hold and model.is_action_done()):
				play_action(_perch_hold)
		"rising":
			if model.is_action_done():
				stop_action()
				_perch = "leaving"
		"leaving":
			stop_action()
			if _step_to(_perch_exit, delta):
				_leave_perch()
	_look_at_player()
	if _action == "":
		model.update_locomotion(velocity.length(), true, RUN_SPEED)


## A step straight there, through whatever's in the way; true once there.
func _step_to(point: Vector3, delta: float) -> bool:
	var way := point - global_position
	way.y = 0.0
	if way.length() < 0.015:
		return true
	velocity = way.normalized() * minf(PERCH_SPEED, way.length() * 5.0 + 0.05)
	global_position += velocity * delta
	return false


## Off the seat at once, with nobody looking.
func forget_perch() -> void:
	if _perch != "":
		_walk_after = []
		stop_action()
		_leave_perch()


## Back on their own two feet, wherever they are.
func _leave_perch() -> void:
	_perch = ""
	velocity = Vector3.ZERO
	collision_mask = 1
	agent.avoidance_enabled = true
	if not _walk_after.is_empty():
		var next := _walk_after
		_walk_after = []
		walk_to(next[0], next[1])


func is_action_done() -> bool:
	return _action == "" or model.is_action_done()


## Looks at the player when they come close (CharacterRig keeps the turn
## within the neck's reach and lets go of a player behind them).
func _look_at_player() -> void:
	_glance_left -= get_physics_process_delta_time()
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(PLAYER_GROUP) as Node3D
		if _player == null:
			return
	var near := attention == Vector3.INF and global_position.distance_to(_player.global_position) < NOTICE_DISTANCE
	if in_conversation:
		model.look_at_point(_player.global_position + Vector3.UP * 1.6)
	elif is_glancing():
		model.look_at_point(_glance_target.global_position + Vector3.UP * 1.6)
	elif near:
		model.look_at_point(_player.global_position + Vector3.UP * 1.6)
	elif attention != Vector3.INF:
		model.look_at_point(attention)
	else:
		model.look_ahead()


## Looks round at somebody for a moment, whatever else they're about.
func glance_at(who: Node3D, seconds: float) -> void:
	_glance_target = who
	_glance_left = seconds


func is_glancing() -> bool:
	return _glance_left > 0.0 and is_instance_valid(_glance_target)


func is_acting(key: String) -> bool:
	return _action == key


## Says a short line out loud: captioned if the player's near enough to
## overhear (OverheardLines), with the voice muttering along.
func say(text: String, seconds := 3.5) -> void:
	OverheardLines.hear(self, text, seconds)
	mutter(clampi(text.length() / 3, 3, 14))


## A line of muttered chatter, heard nearby (see DialogueVoice).
func mutter(syllables: int) -> void:
	if _chatter == null:
		return
	DialogueVoice.babble(_chatter, voice, syllables)


## Nothing to do each frame here, but subclasses call it with super().
func _process(_delta: float) -> void:
	pass


func _physics_process(delta: float) -> void:
	if anchored:
		_turn_and_animate(Vector3.ZERO, delta)
		return
	if _perch != "":
		_move_perched(delta)
		return
	if not _walking and is_on_floor() and velocity.length_squared() < 0.0001:
		# Stood still: nothing to work out, and most of a crowd is.
		_steer = Vector3.ZERO
		_turn_and_animate(Vector3.ZERO, delta)
		return
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = 0.0

	var desired := Vector3.ZERO
	var run := _speed >= RUN_SPEED
	_steer = Vector3.ZERO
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
				_steer = to_next.normalized()
				desired = _steer * _speed
				if not run:
					var off := (-model.global_basis.z).angle_to(_steer)
					var slowing := sqrt(2.0 * SLOWING * _remaining_path()) + 0.2
					desired = _steer * minf(_speed * hurry * clampf(inverse_lerp(TURN_FIRST, TURN_DONE, off), 0.0, 1.0), slowing)
	agent.velocity = desired
	var target := _safe_velocity if _walking and not in_conversation else Vector3.ZERO
	var change := (RUN_ACCELERATION if run else ACCELERATION) * delta
	var eased := Vector2(velocity.x, velocity.z).move_toward(Vector2(target.x, target.z), change)
	velocity.x = eased.x
	velocity.z = eased.y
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
	if _steer != Vector3.ZERO and _speed < RUN_SPEED:
		# Round towards where they're going first, then along the way they really move.
		model.face_direction(flat.normalized() + _steer * 0.5 if speed > 0.6 else _steer, delta * STEER_RATE / 10.0)
	elif speed > 0.3:
		model.face_direction(flat, delta)
	elif _face_point != Vector3.INF:
		var to_point := _face_point - global_position
		to_point.y = 0.0
		if to_point.length_squared() > 0.01:
			model.face_direction(to_point, delta * TURN_RATE / 10.0)  # Slower than walking turns.

	if _action != "":
		if model.is_action_done():
			stop_action()
		else:
			return
	if speed < 0.1:
		_shift_about(delta)
	# Someone taller covers the same ground in fewer steps.
	model.update_locomotion(speed / model.scale.y, anchored or is_on_floor(), RUN_SPEED)


## Stood about for a while, they settle into another of their ways of standing.
func _shift_about(delta: float) -> void:
	if in_conversation or _idles.size() < 2:
		return
	_idle_time -= delta
	if _idle_time > 0.0:
		return
	_idle_time = randf_range(IDLE_SPELL.x, IDLE_SPELL.y)
	# Back to their usual way every other time.
	_idle = _idles[0] if _idle != _idles[0] else _idles[randi_range(1, _idles.size() - 1)]
	model.use_clip("idle", _idle)
