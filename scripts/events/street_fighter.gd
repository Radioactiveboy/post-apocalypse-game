class_name StreetFighter
extends Occupant
## A fighter in one of the atrium's random events (AtriumEvents): a thug, a
## King, a mugger. Fights like an Occupant, but finds his way round the level,
## will fight other StreetFighters as well as you, and at YIELD_AT of his
## health has had enough and gives up rather than die for it.
##
## His spec is an Occupant.KINDS entry plus "id" and "faction" (EventLines).

## The fight's gone out of him.
signal yielded
## You've hit him; the first time only.
signal provoked

const YIELD_AT := 0.3
const WALK := 1.6
const RUN := 4.6
## Further off than this he follows the navigation mesh rather than his nose.
const PATH_BEYOND := 2.5
const REPATH := 0.35
## His health shows over a fight you're only watching from this near.
const RINGSIDE := 12.0
## Making less than half a metre of ground in this long is being stuck.
const STUCK_AFTER := 3.0

var _given: Dictionary
var _way_to := Vector3.INF
var _way_speed := WALK
var _beaten := false
var _provoked := false
var _repath_in := 0.0
var _stuck_for := 0.0
var _stuck_at := Vector3.INF


func _init(spec: Dictionary = {}) -> void:
	_given = spec
	if spec.is_empty():
		return
	setup("", "")
	npc_id = "event_" + String(spec["id"])
	faction = spec["faction"]
	dialogue_id = spec.get("dialogue", "")
	idle = spec.get("idle", "Idle_Tough")


func spec_for(_occupant_kind: String) -> Dictionary:
	return _given


func _ready() -> void:
	super._ready()
	# They don't stand inside each other.
	collision_mask = 1 | 2


## He's nobody's neighbour: nothing to remember him by.
func _remember(_how: String) -> void:
	pass


func nameplate_info() -> Dictionary:
	var info := super.nameplate_info()
	info["detail"] = Nameplate.FACTIONS[faction]["name"]
	if is_fighting() and _player and _player.global_position.distance_to(global_position) < RINGSIDE:
		info["fighting"] = true
		info["after_you"] = is_instance_valid(_foe) and _foe.is_in_group(PLAYER_GROUP)
	return info


func is_beaten() -> bool:
	return _beaten


# --- Getting about ---------------------------------------------------------------

func walk_to(target: Vector3, run := false) -> void:
	_way_to = target
	_way_speed = RUN if run else WALK
	_stuck_at = global_position
	_stuck_for = 0.0
	agent.target_position = target


func stop() -> void:
	_way_to = Vector3.INF


func is_walking() -> bool:
	return _way_to != Vector3.INF


func _calm() -> Vector3:
	if _way_to == Vector3.INF or in_conversation:
		return Vector3.ZERO
	if _flat_distance(_way_to) < 0.5:
		stop()
		arrived.emit()
		return Vector3.ZERO
	var delta := get_physics_process_delta_time()
	_stuck_for += delta
	if _flat_distance(_stuck_at) > 0.5:
		_stuck_at = global_position
		_stuck_for = 0.0
	elif _stuck_for > STUCK_AFTER:
		stop()
		blocked.emit()
		return Vector3.ZERO
	var way := _path_step(_way_to)
	model.face_direction(way, delta)
	return way * _way_speed


## Which way to go to get to `target`, along the navigation mesh.
func _path_step(target: Vector3) -> Vector3:
	var step := agent.get_next_path_position() - global_position
	step.y = 0.0
	if step.length_squared() < 0.01:
		step = target - global_position
		step.y = 0.0
	return step.normalized()


# --- Fighting ----------------------------------------------------------------------

func start_fight(foe: Node3D) -> void:
	if _beaten:
		return
	stop()
	dialogue_id = ""
	super.start_fight(foe)


func _fight(delta: float) -> Vector3:
	if _foe is StreetFighter and is_instance_valid(_foe) and (_foe as StreetFighter).is_beaten():
		_say("win", 3.0)
		_calm_down()
		return Vector3.ZERO
	var wanted := super._fight(delta)
	if mood != Mood.FIGHT or _to_foe().length() < PATH_BEYOND or _fists.is_swinging():
		return wanted
	_repath_in -= delta
	if _repath_in <= 0.0:
		_repath_in = REPATH
		agent.target_position = _foe.global_position
	return _path_step(_foe.global_position) * float(_spec["speed"])


## Only a fight with you counts as one for the music and for saving.
func _set_engaged(on: bool) -> void:
	super._set_engaged(on and is_instance_valid(_foe) and _foe.is_in_group(PLAYER_GROUP))


func take_hit(damage: float, attacker: Node3D, direction: Vector3) -> void:
	if _beaten or mood == Mood.DOWN:
		return
	var by_player := attacker != null and attacker.is_in_group(PLAYER_GROUP)
	if by_player:
		# Whoever he was after, he's after you now.
		if is_fighting() and _foe != attacker:
			_foe = attacker
			_set_engaged(true)
		if not _provoked:
			_provoked = true
			provoked.emit()
	if stats.health - damage > max_health * YIELD_AT:
		super.take_hit(damage, attacker, direction)
		return
	stats.health = max_health * YIELD_AT
	CombatText.popup(self, "%d" % roundi(damage), Color(1.0, 0.85, 0.4))
	health_changed.emit(stats.health, max_health)
	_give_up()
	if by_player:
		var gained := EnemyLevel.experience(level)
		CombatText.popup(self, "+%d XP" % gained, Color(0.55, 0.9, 1.0), 0.8, 1.3)
		attacker.progression.add_xp(gained)


func _give_up() -> void:
	_beaten = true
	dialogue_id = ""
	_fists.cancel()
	_combo_in = -1.0
	_set_engaged(false)
	remove_from_group(GameMusic.ENEMY_GROUP)
	if is_instance_valid(_zone):
		_zone.queue_free()
	mood = Mood.CALM
	model.play_action("hit")
	_say("yield", 3.0)
	yielded.emit()
