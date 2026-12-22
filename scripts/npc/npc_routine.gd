class_name NpcRoutine
extends Node
## The brain of a townsperson: walks between spots in the level (Marker3Ds in
## the "npc_spot" group, handed out by Townsfolk) and does that spot's task
## for a while: warming hands at a fire, eating at the noodle counter,
## picking through rubbish, praying at the Tree, chatting. In between it
## wanders. It turns to look at the player passing close by and now and then
## calls something out (DialogueLibrary.BARKS).
##
## A dead body (a node in Thug.BODY_GROUP) in sight, or walked past, stops
## them for a moment: they turn to it and the first few to see it say
## something (Townsfolk keeps count): the first to speak up says someone
## should get a Recycler Crew to take it away. The first to spot it from close
## enough walks over for a look.
##
## At curfew Townsfolk sends them home (go_home()): they drop what they're
## doing, walk to a doorway off the concourse and are gone for the night;
## in the morning they come back out of it (come_back()).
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
	"pawn": {"time": Vector2(8.0, 16.0), "repeat": "interact", "every": Vector2(5.0, 9.0), "mutter": 0.1},
	# At the Dagbore Employment Centre: the clerk, and the people queueing.
	"jobs": {"time": Vector2(8.0, 16.0), "repeat": "interact", "every": Vector2(4.0, 8.0), "mutter": 0.15},
	"jobs_line": {"time": Vector2(20.0, 45.0), "mutter": 0.2},
	# Stood watching something going on (Townsfolk.loiter_point).
	"wander": {"time": Vector2(6.0, 14.0), "mutter": 0.1},
}
const NOTICE_RANGE := 3.2
const GLANCE_TIME := 3.0
const BARK_RANGE := 4.0
const BARK_COOLDOWN := 30.0
## How far off a body is noticed (with a clear line to it), and how often to look.
const BODY_SIGHT := 14.0
const BODY_CHECK := 0.5
## The first to see a body this close goes over for a look.
const BODY_APPROACH := 10.0
const BODY_REACT_TIME := 4.0
## Witness lines: the first to speak up, then the call for the Recyclers (the
## same person, a moment later), anyone after; then for a body that's been
## lying there a while.
const BODY_FIRST_LINES: Array[String] = [
	"Throne's teeth... they've killed him.",
	"Somebody finally put that thug down.",
	"Is he... yeah. He's not getting up.",
]
const BODY_RECYCLER_LINES: Array[String] = [
	"Someone ping a Recycler Crew before he starts to smell.",
	"I'll call the Recyclers. They'll have him rendered by shift change.",
	"Leave him. The Recycler Crew'll be round for the body.",
]
const BODY_OTHER_LINES: Array[String] = [
	"Another one. Don't look, just keep walking.",
	"His mates won't like this. Not one bit.",
	"Had it coming, that one.",
	"Emperor's mercy...",
]
const BODY_STALE_LINES: Array[String] = [
	"Recyclers still haven't come for him?",
	"He's still lying there. Typical.",
	"Nobody's even taken his boots yet?",
]
## After this many seconds dead, a body counts as old news.
const BODY_STALE_AFTER := 120.0
## Only this many witnesses speak up; the rest just stare.
const BODY_SPEAKERS := 4

## Longest they'll spend walking home before they're simply gone.
const HOME_TIMEOUT := 45.0
const HOME_LINES: Array[String] = [
	"Curfew. I'm off.",
	"Not getting caught out after dark.",
	"Shutters are coming down. Home.",
	"Kings come out at night. Not hanging about.",
]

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
## Where a wanderer looks once they get where they're going.
var _loiter_look := Vector3.INF
var _task := {}
var _timer := 0.0
var _next_gesture := 0.0
var _next_mutter := 0.0
var _glance := 0.0
var _next_bark := 0.0
var _turned_away := 0.0
## True while a repeated gesture interrupts a held pose.
var _gesturing := false
var _next_body_check := 0.0
var _seen_bodies := {}  # Node3D -> true
## Seconds left staring at a body; the body itself while walking over.
var _reacting := 0.0
var _body: Node3D
## Seconds until they say something about the body.
var _speak_in := -1.0
## Said a few seconds after `_line` (the Recyclers), or empty.
var _follow_up := ""
var _follow_in := -1.0
## What they were doing before the body: "task" (carry on) or anything else
## (find something new).
var _was := ""
## The doorway they head home through.
var _door := Vector3.INF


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
	if npc == null or npc.in_conversation or _state == "away":
		return
	if _state == "home":
		_timer -= delta
		if _timer <= 0.0:
			# Not getting there: slip off once the player isn't looking.
			if _out_of_sight():
				_vanish()
			else:
				_timer = 5.0
				npc.walk_to(_door)
		return
	_next_bark -= delta
	_next_body_check -= delta
	if _next_body_check <= 0.0 and _state != "inspect" and _reacting <= 0.0:
		_next_body_check = BODY_CHECK
		_look_for_bodies()
	if _reacting > 0.0:
		_react(delta)
		return
	if _state == "inspect":
		# Walking over: close enough (or long enough) is as good as arriving.
		_timer -= delta
		if not is_instance_valid(_body) or _timer <= 0.0 or npc.global_position.distance_to(_body.global_position) < 2.0:
			_stand_over_body()
		return
	_watch_player(delta)
	match _state:
		"wait":
			_timer -= delta
			if _timer <= 0.0:
				_choose_next()
		"task":
			_run_task(delta)


# --- Curfew (Townsfolk) ------------------------------------------------------

## Drops whatever they're doing and walks home through `door`, then is gone
## for the night. False (try again later) if they're in a conversation.
func go_home(door: Vector3) -> bool:
	if npc == null or npc.in_conversation:
		return false
	if _state in ["home", "away"]:
		return true
	npc.stop_action()
	_leave_spot()
	_body = null
	_reacting = 0.0
	_speak_in = -1.0
	_follow_in = -1.0
	_door = door
	_state = "home"
	_timer = HOME_TIMEOUT
	npc.walk_to(door)
	if randf() < 0.35 and town and town.can_bark():
		npc.say(HOME_LINES.pick_random())
	return true


## Out for the day again, from the doorway they went home through.
func come_back() -> void:
	if _state != "away":
		if _state == "home":
			_wait(randf_range(0.2, 1.0))
		return
	if _door != Vector3.INF:
		npc.global_position = _door
	npc.velocity = Vector3.ZERO
	npc.show()
	npc.process_mode = Node.PROCESS_MODE_INHERIT
	_wait(randf_range(0.2, 1.5))


func is_home() -> bool:
	return _state in ["home", "away"]


func _out_of_sight() -> bool:
	var player := town.player if town else null
	if player == null or npc.global_position.distance_to(player.global_position) > 20.0:
		return true
	var query := PhysicsRayQueryParameters3D.create(player.global_position + Vector3.UP * 1.6, npc.global_position + Vector3.UP * 1.2, 1, [npc.get_rid()])
	if player is CollisionObject3D:
		query.exclude = [npc.get_rid(), (player as CollisionObject3D).get_rid()]
	return not npc.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Indoors: hidden, and out of the physics world and the player's way
## (disabling the Npc also stops this routine) till come_back().
func _vanish() -> void:
	_state = "away"
	npc.stop()
	npc.hide()
	npc.process_mode = Node.PROCESS_MODE_DISABLED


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
	var loiter := town.loiter_point(npc.global_position)
	_loiter_look = loiter["look"]
	_state = "walk"
	npc.walk_to(loiter["point"])


func _on_arrived() -> void:
	if _state == "home":
		_vanish()
		return
	if _state == "inspect":
		_stand_over_body()
		return
	if _state != "walk":
		return
	if _spot:
		_start_task(_spot.get_meta("task", "watch"))
	else:
		_start_task("wander")


func _on_blocked() -> void:
	if _state == "home":
		# Stuck on the way: try again, and give it up soon.
		_timer = minf(_timer, 4.0)
		npc.walk_to(_door)
		return
	if _state == "inspect":
		_stand_over_body()
		return
	_leave_spot()
	_wait(randf_range(0.5, 1.5))


func _on_talk_ended() -> void:
	# Pick up where we left off, or set off again.
	if _state == "home":
		npc.walk_to(_door)
	elif _state == "task":
		if _task_face() != Vector3.INF:
			npc.face(_task_face())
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
	if _task_face() != Vector3.INF:
		npc.face(_task_face())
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
		if _turned_away <= 0.0 and _task_face() != Vector3.INF:
			npc.face(_task_face())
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
		if _glance <= 0.0 and _task_face() != Vector3.INF:
			npc.face(_task_face())
	if distance < BARK_RANGE and _next_bark <= 0.0 and town.can_bark():
		_next_bark = BARK_COOLDOWN * randf_range(1.0, 2.0)
		var line := DialogueLibrary.random_bark(npc.dialogue_id)
		if line != "":
			npc.say(line)


# --- Bodies ----------------------------------------------------------------

func _look_for_bodies() -> void:
	if town == null:
		return
	for node in get_tree().get_nodes_in_group(Thug.BODY_GROUP):
		var body := node as Node3D
		if body == null or _seen_bodies.has(body):
			continue
		var distance := npc.global_position.distance_to(body.global_position)
		if distance > BODY_SIGHT or not _can_see(body):
			continue
		_seen_bodies[body] = true
		_notice_body(body, distance)
		return


func _can_see(body: Node3D) -> bool:
	var from := npc.global_position + Vector3.UP * 1.6
	var to := body.global_position + Vector3.UP * 0.4
	var query := PhysicsRayQueryParameters3D.create(from, to, 1, [npc.get_rid()])
	var hit := npc.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or (hit["position"] as Vector3).distance_to(to) < 0.6


## Stops what they're doing and turns to the body; the first witness close
## enough walks over to it first.
func _notice_body(body: Node3D, distance: float) -> void:
	_body = body
	_was = _state
	npc.stop_action()
	if not npc.anchored and post == null and town.witness_count(body) == 0 and distance < BODY_APPROACH:
		var spot := _spot_by(body)
		if spot != Vector3.INF:
			town.witness(body)
			_state = "inspect"
			_timer = 15.0
			npc.walk_to(spot)
			return
	npc.stop()
	npc.face(body.global_position)
	town.witness(body)
	_speak_about(body, randf_range(0.4, 1.2))


## A reachable point a step from the body, on the near side; INF if there's none.
func _spot_by(body: Node3D) -> Vector3:
	var away := npc.global_position - body.global_position
	away.y = 0.0
	var target := body.global_position + away.normalized() * 1.6
	var point := NavigationServer3D.map_get_closest_point(npc.get_world_3d().navigation_map, target)
	return point if point.distance_to(target) < 1.0 else Vector3.INF


func _stand_over_body() -> void:
	_state = "react"
	_was = ""  # They've left wherever they were.
	npc.stop()
	if is_instance_valid(_body):
		npc.face(_body.global_position)
		_speak_about(_body, 0.3)
	else:
		_reacting = 0.01


func _speak_about(body: Node3D, delay: float) -> void:
	_reacting = BODY_REACT_TIME + delay
	_speak_in = delay
	_follow_up = ""
	_follow_in = -1.0


## Says something about the body. What depends on how many have spoken up
## before: the first is shocked and says to get the Recyclers in, the next
## few mutter about it, the rest just stare.
func _speak_now() -> void:
	if not is_instance_valid(_body) or town == null:
		return
	var spoken := town.speak_about(_body)
	if spoken >= BODY_SPEAKERS:
		npc.mutter(randi_range(2, 5))
		return
	var dead_for := (Time.get_ticks_msec() - int(_body.get_meta("died_at", Time.get_ticks_msec()))) / 1000.0
	var stale := dead_for > BODY_STALE_AFTER
	var line := ""
	if spoken == 0:
		line = town.pick_line(_body, BODY_STALE_LINES if stale else BODY_FIRST_LINES)
		if town.call_recyclers(_body):
			_follow_up = town.pick_line(_body, BODY_RECYCLER_LINES)
			_follow_in = 3.5
			_reacting += 3.5
	elif town.call_recyclers(_body):
		line = town.pick_line(_body, BODY_RECYCLER_LINES)
	else:
		line = town.pick_line(_body, BODY_STALE_LINES if stale else BODY_OTHER_LINES)
	npc.say(line, 4.0)
	town.hold_barks()


func _react(delta: float) -> void:
	if _speak_in >= 0.0:
		_speak_in -= delta
		if _speak_in < 0.0:
			_speak_now()
	if _follow_in >= 0.0:
		_follow_in -= delta
		if _follow_in < 0.0 and _follow_up != "":
			npc.say(_follow_up, 4.0)
			town.hold_barks()
	_reacting -= delta
	if _reacting > 0.0:
		return
	# Back to it: a task picks up where it was, anything else starts afresh.
	_body = null
	if _was == "task" and _spot:
		_state = "task"
		if _task_face() != Vector3.INF:
			npc.face(_task_face())
		if _task.has("hold"):
			npc.play_action(_task["hold"])
	else:
		_leave_spot()
		_wait(randf_range(0.5, 1.5))


## Where to face while at the task: the spot's "face" meta, or what a
## wanderer came to watch; INF if neither.
func _task_face() -> Vector3:
	if _spot:
		return _spot.get_meta("face", Vector3.INF)
	return _loiter_look


func _wait(seconds: float) -> void:
	_state = "wait"
	_timer = seconds


func _leave_spot() -> void:
	_loiter_look = Vector3.INF
	if _spot and town and _spot != post:
		town.release_spot(_spot)
	if _spot != post:
		_spot = null
