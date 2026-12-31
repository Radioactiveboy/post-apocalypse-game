class_name KingsHand
extends BoozerPatron
## Somebody on Floor 2 with things to do (KingsCrew): the cooks at their
## labs, and the junkies who can't keep still. They go round their `rounds` in
## no particular order, and anyone with a `bed` goes to it at `bedtime` and
## gets up at `rises` (HiveClock's hours).
##
## Each stop is a Dictionary, positions in the world:
##   at, look   where they stand, and what they face
##   do         clips to work through while there (Npc.ACTIONS, "" for none)
##   time       how long for, in seconds (Vector2)
##   take       something picked up here (NpcCarry) and put down at the next
##   then       the stop that has to come after it, by number
##
## They're led along `way` (KingsCrew.way), rather than by an agent: the labs
## are too tight for the floor's navigation mesh, and there's nobody to get
## past but the player, who they wait for.

const PACE := 1.05
const HOLD_SPELL := Vector2(5.0, 10.0)
const REACHED := 0.05
## The player's in the way this near ahead.
const ROOM := 0.95
## How long they'll wait for that, before going round.
const PATIENCE := 2.0
const LIE_TIME := 1.1
## In the last pose of the "death" clip they lie behind the model's origin:
## from their middle to where the origin goes.
const FEET := 0.74
## Further off than this nobody sees them go to bed: they're just in it.
const UNSEEN := 24.0
const GROUP := "kings_hands"

var rounds: Array = []
## (from, to) -> the points between, the last being `to` (world).
var way: Callable
## at (beside it), lie (the middle of the mattress), head (which way), or empty.
var bed := {}
var bedtime := 22.0
var rises := 6.0

var _stop := 0
var _left := 0.0
var _hold_left := 0.0
var _hold := -1
var _legs: Array[Vector3] = []
var _pace := 0.0
var _waited := 0.0
## "", "going", "lying", "asleep" or "rising".
var _night := ""
var _begun := false


func _ready() -> void:
	super._ready()
	add_to_group(GROUP)
	_left = randf_range(3.0, 10.0)


func is_asleep() -> bool:
	return _night in ["lying", "asleep", "rising"]


func is_going() -> bool:
	return not _legs.is_empty()


func remark() -> bool:
	return false if is_asleep() else super.remark()


func is_late() -> bool:
	if bed.is_empty():
		return false
	var clock := HiveClock.find(get_tree())
	return clock != null and (clock.hour >= bedtime or clock.hour < rises)


func _physics_process(delta: float) -> void:
	if rounds.is_empty() and bed.is_empty():
		super._physics_process(delta)
		return
	var late := is_late()
	var unseen := not _begun or _player == null or _player.global_position.distance_to(global_position) > UNSEEN
	_begun = true
	if late and unseen and _night in ["", "going"]:
		_lie(true)
	elif not late and unseen and _night == "asleep":
		_be_up()
	if is_asleep():
		if _night == "asleep" and not late:
			_rise()
		return
	if in_conversation:
		_pace = 0.0
		super._physics_process(delta)
		return
	if late and _night == "":
		_night = "going"
		_set_off(bed["at"])
	elif not late and _night == "going":
		# Talked right through the night.
		_night = ""
	if not _legs.is_empty():
		_walk_on(delta)
		return
	super._physics_process(delta)
	if _night == "going":
		_lie(false)
		return
	_work(delta)


# --- Work ---------------------------------------------------------------------------------

func _work(delta: float) -> void:
	if rounds.is_empty():
		return
	var stop: Dictionary = rounds[_stop]
	_left -= delta
	_hold_left -= delta
	if _left <= 0.0:
		_next()
		return
	var holds: Array = stop.get("do", [])
	if holds.is_empty() or (_hold_left > 0.0 and _hold >= 0):
		return
	_hold_left = randf_range(HOLD_SPELL.x, HOLD_SPELL.y)
	_hold = (_hold + 1) % holds.size()
	stop_action()
	if holds[_hold] != "":
		play_action(holds[_hold])


func _next() -> void:
	var stop: Dictionary = rounds[_stop]
	stop_action()
	if stop.has("then"):
		_stop = stop["then"]
	elif rounds.size() > 1:
		_stop = (_stop + randi_range(1, rounds.size() - 1)) % rounds.size()
		# What's only for bringing things to isn't somewhere to go without them.
		while rounds[_stop].get("with", false):
			_stop = (_stop + 1) % rounds.size()
	carry(stop.get("take", ""))
	_hold = -1
	_hold_left = 0.0
	var time: Vector2 = rounds[_stop].get("time", Vector2(10.0, 24.0))
	_left = randf_range(time.x, time.y)
	_set_off(rounds[_stop]["at"])


func _set_off(to: Vector3) -> void:
	stop_action()
	if Vector2(to.x - global_position.x, to.z - global_position.z).length() < REACHED:
		return
	_legs.assign(way.call(global_position, to))


func _walk_on(delta: float) -> void:
	var step := _legs[0] - global_position
	step.y = 0.0
	if step.length() < REACHED or (_legs.size() > 1 and step.length() < 0.3):
		_legs.remove_at(0)
		if _legs.is_empty():
			_arrive()
		return
	var ahead := step.normalized()
	var facing := -model.global_basis.z
	# They turn before they go, and slow up to stop.
	var wanted := PACE * clampf(inverse_lerp(deg_to_rad(100.0), deg_to_rad(35.0), facing.angle_to(ahead)), 0.0, 1.0)
	if _legs.size() == 1:
		wanted = minf(wanted, step.length() * 2.2 + 0.12)
	if _in_the_way(ahead):
		wanted = 0.0
		_waited += delta
		if _waited > PATIENCE:
			_waited = 0.0
			_go_round(ahead)
			return
	else:
		_waited = 0.0
	_pace = move_toward(_pace, wanted, delta * (2.0 if wanted > 0.0 else 6.0))
	velocity = ahead * _pace
	var along := ahead * minf(_pace * delta, step.length())
	global_position += along
	model.face_direction(ahead, delta * 0.6)
	_look_at_player()
	model.update_locomotion(_pace / model.scale.y, true, RUN_SPEED)


## Past somebody who isn't shifting, by whichever side there's floor.
func _go_round(ahead: Vector3) -> void:
	var space := get_world_3d().direct_space_state
	for side: float in [1.0, -1.0]:
		var past := global_position + ahead.cross(Vector3.UP) * side * 1.0 + ahead * 0.5
		var ray := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.7, past + (past - global_position).normalized() * 0.35 + Vector3.UP * 0.7, 1, [get_rid()])
		if space.intersect_ray(ray).is_empty():
			_legs.push_front(past)
			return


func _in_the_way(ahead: Vector3) -> bool:
	if _player == null:
		return false
	var to := _player.global_position - global_position
	if absf(to.y) > 1.5:
		return false
	to.y = 0.0
	return to.length() < ROOM and to.normalized().dot(ahead) > 0.2


func _arrive() -> void:
	velocity = Vector3.ZERO
	_pace = 0.0
	if _night == "going":
		return
	if carried() != "":
		carry("")
		play_action("pick_up")
		_hold_left = 1.6
		_hold = 0
	face(rounds[_stop]["look"])


# --- Bed ----------------------------------------------------------------------------------

func _lie(at_once: bool) -> void:
	_night = "asleep" if at_once else "lying"
	_legs.clear()
	_pace = 0.0
	velocity = Vector3.ZERO
	carry("")
	stop_action()
	collision_layer = 0
	remove_from_group(Nameplates.GROUP)
	_talkable(false)
	var head: Vector3 = bed["head"]
	var lying: Vector3 = (bed["lie"] as Vector3) - head * FEET * model.scale.y
	model.look_ahead()
	if at_once:
		global_position = lying
		model.snap_facing(-head)
		model.play_action_smooth("death", 0.0, true)
		return
	var turn := atan2(head.x, head.z)
	model.play_action_smooth("death", LIE_TIME, true)
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "global_position", lying, LIE_TIME)
	tween.tween_property(model, "rotation:y", model.rotation.y + angle_difference(model.rotation.y, turn), LIE_TIME)
	tween.chain().tween_callback(func() -> void: _night = "asleep")


func _rise() -> void:
	_night = "rising"
	model.play_action_smooth("interact", LIE_TIME)
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "global_position", bed["at"], LIE_TIME)
	tween.tween_callback(_up_again)


## Up and at it with nobody there to see.
func _be_up() -> void:
	_up_again()
	global_position = rounds[_stop]["at"]
	_legs.clear()
	_arrive()


func _up_again() -> void:
	_night = ""
	collision_layer = 1
	add_to_group(Nameplates.GROUP)
	_talkable(true)
	model.end_action()
	if not rounds.is_empty():
		_next()


func _talkable(on: bool) -> void:
	var zone := get_node_or_null("TalkZone") as Area3D
	if zone:
		zone.monitorable = on
