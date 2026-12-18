class_name NpcRoutine
extends Node
## The brain of a townsperson: walks between spots in the level (Marker3Ds in
## the "npc_spot" group, handed out by Townsfolk) and does that spot's task
## for a while: warming hands at a fire, eating at the noodle counter,
## picking through rubbish, praying at the Tree, chatting. In between it
## wanders. It turns to look at the player passing close by and now and then
## calls something out (DialogueLibrary.BARKS).
##
## Add it as a child of an Npc. With `post` set, the NPC stays at that spot
## for good (a stall keeper) instead of wandering.

## What each task looks like: how long it lasts (seconds), a clip held
## throughout ("crouch"), a clip repeated every so often, and how chatty.
const TASKS := {
	"warm": {"time": Vector2(18.0, 40.0), "repeat": "interact", "every": Vector2(9.0, 16.0), "mutter": 0.15},
	"eat": {"time": Vector2(15.0, 30.0), "repeat": "interact", "every": Vector2(4.0, 7.0), "mutter": 0.1},
	"browse": {"time": Vector2(8.0, 18.0), "repeat": "interact", "every": Vector2(3.5, 7.0), "mutter": 0.2},
	"scavenge": {"time": Vector2(12.0, 25.0), "hold": "crouch", "repeat": "pick_up", "every": Vector2(5.0, 8.0)},
	"fix": {"time": Vector2(20.0, 40.0), "hold": "crouch", "repeat": "interact", "every": Vector2(4.0, 7.0), "mutter": 0.1},
	"pray": {"time": Vector2(15.0, 30.0), "hold": "crouch", "mutter": 0.3},
	"squat": {"time": Vector2(15.0, 35.0), "hold": "crouch"},
	"chat": {"time": Vector2(15.0, 30.0), "repeat": "interact", "every": Vector2(6.0, 12.0), "mutter": 0.6},
	"watch": {"time": Vector2(8.0, 18.0)},
	"cook": {"time": Vector2(6.0, 12.0), "repeat": "interact", "every": Vector2(2.5, 5.0)},
	"wander": {"time": Vector2(2.0, 6.0)},
}
const NOTICE_RANGE := 3.2
const GLANCE_TIME := 3.0
const BARK_RANGE := 4.0
const BARK_COOLDOWN := 30.0

## Spot tasks this person likes; repeat a task to make it likelier.
@export var likes: Array[String] = []
## Chance of wandering somewhere at random instead of going to a spot.
@export var wander_chance := 0.25
## A spot this NPC never leaves (a stall keeper), or null.
var post: Marker3D

var npc: Npc
var town: Townsfolk

var _state := "wait"
var _spot: Marker3D
var _task := {}
var _timer := 0.0
var _next_gesture := 0.0
var _next_mutter := 0.0
var _glance := 0.0
var _next_bark := 0.0
var _turned_away := 0.0
## True while a repeated gesture interrupts a held pose.
var _gesturing := false


func _ready() -> void:
	npc = get_parent() as Npc
	npc.arrived.connect(_on_arrived)
	npc.blocked.connect(_on_blocked)
	npc.talk_ended.connect(_on_talk_ended)
	_next_bark = randf_range(5.0, BARK_COOLDOWN)


## Starts at a spot already claimed for this NPC, as if they'd been there a
## while, so the level looks lived in from the first frame.
func begin_at(spot: Marker3D) -> void:
	_spot = spot
	_start_task(spot.get_meta("task", "watch"), true)


func _process(delta: float) -> void:
	if npc == null or npc.in_conversation:
		return
	_next_bark -= delta
	_watch_player(delta)
	match _state:
		"wait":
			_timer -= delta
			if _timer <= 0.0:
				_choose_next()
		"task":
			_run_task(delta)


func _choose_next() -> void:
	if post:
		_spot = post
		_start_task(post.get_meta("task", "watch"))
		return
	if town == null:
		return
	if randf() >= wander_chance and not likes.is_empty():
		var spot := town.claim_spot(likes, npc)
		if spot:
			_spot = spot
			_state = "walk"
			npc.walk_to(spot.global_position)
			return
	_state = "walk"
	npc.walk_to(town.random_point())


func _on_arrived() -> void:
	if _state != "walk":
		return
	if _spot:
		_start_task(_spot.get_meta("task", "watch"))
	else:
		_start_task("wander")


func _on_blocked() -> void:
	_leave_spot()
	_wait(randf_range(0.5, 1.5))


func _on_talk_ended() -> void:
	# Pick up where we left off, or set off again.
	if _state == "task":
		if _spot and _spot.has_meta("face"):
			npc.face(_spot.get_meta("face"))
		if _task.has("hold"):
			npc.play_action(_task["hold"])
	elif _state == "walk":
		_leave_spot()
		_wait(0.5)


func _start_task(kind: String, mid_way := false) -> void:
	_task = TASKS.get(kind, TASKS["watch"])
	_state = "task"
	var time: Vector2 = _task["time"]
	_timer = randf_range(time.x, time.y) * (randf_range(0.2, 1.0) if mid_way else 1.0)
	_next_gesture = randf_range(1.0, 3.0)
	_next_mutter = randf_range(2.0, 6.0)
	if _spot and _spot.has_meta("face"):
		npc.face(_spot.get_meta("face"))
	_gesturing = false
	if _task.has("hold"):
		npc.play_action(_task["hold"])


func _run_task(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		npc.stop_action()
		if post:
			_turn_to_customers()
			return
		_leave_spot()
		_wait(randf_range(0.5, 2.5))
		return
	if _turned_away > 0.0:
		_turned_away -= delta
		if _turned_away <= 0.0 and _spot and _spot.has_meta("face"):
			npc.face(_spot.get_meta("face"))
	var hold: String = _task.get("hold", "")
	if _task.has("repeat"):
		_next_gesture -= delta
		# A held pose is interrupted; otherwise wait for the last gesture to end.
		if _next_gesture <= 0.0 and (hold != "" or npc.is_action_done()):
			var every: Vector2 = _task["every"]
			_next_gesture = randf_range(every.x, every.y)
			npc.play_action(_task["repeat"])
			_gesturing = true
	if hold != "" and _gesturing and npc.is_action_done():
		_gesturing = false
		npc.play_action(hold)
	var chatty: float = _task.get("mutter", 0.0)
	if chatty > 0.0:
		_next_mutter -= delta
		if _next_mutter <= 0.0:
			_next_mutter = randf_range(3.0, 8.0)
			if randf() < chatty:
				npc.mutter(randi_range(4, 12))


## A stall keeper turns to the counter for a bit between jobs.
func _turn_to_customers() -> void:
	var facing: Vector3 = post.get_meta("customers", npc.global_position + Vector3.BACK)
	npc.face(facing)
	_turned_away = randf_range(3.0, 6.0)
	_start_task(post.get_meta("task", "watch"))
	npc.face(facing)


func _watch_player(delta: float) -> void:
	var player := town.player if town else null
	if player == null:
		return
	var distance := npc.global_position.distance_to(player.global_position)
	if _state == "task" and not _task.has("hold") and distance < NOTICE_RANGE:
		if _glance <= 0.0 and randf() < delta * 2.0:
			_glance = GLANCE_TIME
		if _glance > 0.0:
			npc.face(player.global_position)
	if _glance > 0.0:
		_glance -= delta
		if _glance <= 0.0 and _spot and _spot.has_meta("face"):
			npc.face(_spot.get_meta("face"))
	if distance < BARK_RANGE and _next_bark <= 0.0 and town.can_bark():
		_next_bark = BARK_COOLDOWN * randf_range(1.0, 2.0)
		var line := DialogueLibrary.random_bark(npc.dialogue_id)
		if line != "":
			npc.say(line)


func _wait(seconds: float) -> void:
	_state = "wait"
	_timer = seconds


func _leave_spot() -> void:
	if _spot and town and _spot != post:
		town.release_spot(_spot)
	if _spot != post:
		_spot = null
