class_name NightShift
extends CharacterBody3D
## One of the night crew who were on the plant deck when the gas came, and what
## it's made of them (MutantLook, MutantPose). Skin's grown over where their
## eyes were, so they see nothing at all; they hear everything. Some of them
## still go round their old jobs, knocking on the pipes with what they've got
## for hands.
##
## NightWatch tells them what there is to hear (hear()). Left alone, they go
## from one job to the next, tapping (State.WORK, WALK). A noise stops them
## (LISTEN); another brings them to it (SEEK), and a near one, at a run (RUSH).
## When there's nothing there they feel about for it (SEARCH), and go back.
## Keep still and they'll pass a hand's breadth away. Touch one, and it knows.
##
## They can be knocked down. While the gas is there they get up. Once the
## fan's running they scream (agonise()), and then they don't (expire()).

enum State { STILL, WORK, WALK, LISTEN, SEEK, SEARCH, RUSH, SWING, REEL, DOWN, AGONY, DEAD }

## What each kind's like: how fast they walk, come looking and run, how hard
## they hit and are to put down, and how deep their voice is.
const KINDS: Dictionary[String, Dictionary] = {
	"reacher": {"walk": 0.95, "seek": 2.1, "rush": 5.1, "damage": 27.0, "health": 1.0, "voice": 1.0},
	"crawler": {"walk": 2.2, "seek": 2.7, "rush": 5.5, "damage": 22.0, "health": 0.75, "voice": 1.18},
	"bloat": {"walk": 0.7, "seek": 1.5, "rush": 3.8, "damage": 36.0, "health": 1.7, "voice": 0.74},
}
## Crawlers go a bit at a time: how long they scuttle for, and then don't.
const SCUTTLE := Vector2(0.35, 1.3)
const FREEZE := Vector2(0.15, 1.5)
const ACCELERATION := 9.0
const LEVEL := 8
const HEALTH_BUILD := 0.95
## What they swing, and how long you've got from hearing it.
const WINDUP := 0.5
const REACH := 1.75
const SWING_TIME := 1.25
## They know there's somebody this close, whether or not they've made a sound.
const TOUCH := 0.72
## A wall between is this much quieter.
const THROUGH_WALLS := 0.55
## Louder than this at their ear and they don't stop to listen.
const PLAIN := 0.55
const LISTEN_FOR := Vector2(1.6, 2.8)
const SEARCH_FOR := Vector2(4.0, 6.5)
const WORK_FOR := Vector2(11.0, 26.0)
const DOWN_FOR := 26.0
const LOSE_AFTER := 3.2
const TAP_GAP := Vector2(0.9, 1.9)
## Nobody's near enough to care what this one's doing.
const FAR := 46.0
## Or to see how it's holding itself.
const SEEN := 34.0
const SCREAM_GAP := Vector2(2.2, 4.0)
const REPATH := 0.35

## The jobs, in order, in the world: [where, which way they face to do it].
var jobs: Array = []
var number := 0
## "reacher", "crawler" or "bloat".
var kind := "reacher"
## (A crawler.) Goes about on its back.
var flipped := false
## Stands where it was put, and hears nothing, till wake().
var asleep := false
## Like that, but any noise wakes it.
var dozing := false
## () -> RID, once NightWatch has baked it.
var ground: Callable
## (Vector3) -> float, how much quieter things are there (machinery running).
var quiet_at: Callable
var stats: SurvivalStats
var state := State.WORK
var level := LEVEL
var display_name := "Night shift"
var faction := "night_shift"

var _model: CharacterModel
var _pose: MutantPose
var _is := {}
var _steps: Footsteps
var _scuttle := 0.0
var _crack := 1.0
var _shout := 0.0
var _scream_in := 0.0
var _thrash := 0.0
var _voice: AudioStreamPlayer3D
var _reactions: Reactions
var _player: Node3D
var _job := 0
var _left := 0.0
var _tap := 1.0
var _heard := Vector3.INF
var _ear := 0.0
var _since_heard := INF
var _struck := false
var _max_health := 1.0
var _path := PackedVector3Array()
var _step := 0
var _path_to := Vector3.INF
var _repath := 0.0
var _stuck := 0.0
var _breath: AudioStreamPlayer3D
var _halted := 0.0
## Whatever's running near them has them settled.
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | ThirdFloor.RAIL_LAYER
	_is = KINDS[kind]
	_max_health = EnemyLevel.health(level, HEALTH_BUILD * float(_is["health"]))
	stats = SurvivalStats.new()
	stats.name = "Stats"
	stats.has_needs = false
	add_child(stats)
	stats.health = _max_health
	stats.died.connect(_on_floored)
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.1 if kind == "crawler" else 1.8
	var collision := CollisionShape3D.new()
	collision.name = "Collision"
	collision.shape = capsule
	collision.position.y = capsule.height / 2.0
	add_child(collision)
	_model = CharacterModel.new()
	_model.name = "Model"
	_model.own_bones = true
	_model.model_path = MutantLook.path(kind)
	_model.extra_clips_path = Npc.CLIPS_PATH
	add_child(_model)
	_model.add_clip_library("res://assets/characters/player_combat.glb", "combat")
	MutantLook.apply(_model, kind, number)
	_model.use_clip("idle", "Idle_Weary")
	_model.use_clip("walk", "Walk_Weary" if kind == "bloat" else ["Walk_Stiff", "Walk_Limp"][number % 2])
	_model.add_action("work", [["Fix_Hammer", "Fix_Screw"][number % 2]], true)
	_model.add_action("swing", ["Punch_Haymaker"], false, true)
	_model.scatter_phase()
	_reactions = Reactions.on(self, _model)
	_pose = MutantPose.new()
	_pose.name = "MutantPose"
	_model.get_skeleton().add_child(_pose)
	_pose.setup(_model, kind, number)
	_pose.flipped = flipped
	_pose.snap_crawl(_low())
	_pose.stepped.connect(_slap)
	_steps = Footsteps.new()
	_steps.name = "Footsteps"
	add_child(_steps)
	_steps.bind(self, _model, 2.0)
	_breath = PlantKit.loop(self, "breath_loop", Vector3(0.0, 1.6, 0.0), -13.0, 2.2, 14.0)
	_breath.pitch_scale = (0.84 + 0.05 * (number * 3 % 7)) * float(_is["voice"])
	_breath.play(randf() * 3.0)
	add_to_group(GameMusic.ENEMY_GROUP)
	_player = get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	if asleep:
		state = State.STILL
	else:
		_start_work()


## How far down it gets, for what it's doing: 1 is on its hands.
func _low() -> float:
	match state:
		State.AGONY:
			# Up off the floor, and down again, and up.
			return 1.0 if kind == "crawler" and fmod(_thrash + number * 0.37, 1.5) < 0.7 else 0.0
		State.SWING, State.DOWN, State.DEAD, State.REEL:
			return 0.0
		State.RUSH:
			return 1.0 if kind != "bloat" else 0.0
	return 1.0 if kind == "crawler" else 0.0


func _slap(at: Vector3, hand: bool) -> void:
	var fast := clampf(Vector2(velocity.x, velocity.z).length() / 4.0, 0.0, 1.0)
	PlantKit.once(self, "slap_%d" % randi_range(1, 5), at, lerpf(-17.0, -6.0, fast) - (0.0 if hand else 3.0), 5.0, randf_range(0.88, 1.14))


func _say(called: String, takes: int, volume_db: float, unit: float) -> void:
	if is_instance_valid(_voice):
		_voice.queue_free()
	_voice = PlantKit.once(self, "%s_%d" % [called, randi_range(1, takes)], global_position + Vector3.UP * 1.3, volume_db, unit, randf_range(0.93, 1.07) * float(_is["voice"]))


# --- What they know ---------------------------------------------------------------------

## Something made a noise that carries `reach` metres in the open, at `at`.
func hear(at: Vector3, reach: float) -> void:
	if state == State.STILL and dozing and global_position.distance_to(at) < reach * 0.7:
		_heard = at
		_since_heard = 0.0
		dozing = false
		_rush()
		return
	if state in [State.STILL, State.DOWN, State.REEL, State.AGONY, State.DEAD] or _halted > 0.0:
		return
	var gap := global_position.distance_to(at)
	var carries := reach * (float(quiet_at.call(global_position)) if quiet_at.is_valid() else 1.0)
	if gap >= carries:
		return
	if gap > 1.6 and not _clear_to(at):
		carries *= THROUGH_WALLS
		if gap >= carries:
			return
	# 0 at the edge of hearing to 1 in the ear.
	var plain := 1.0 - gap / carries
	_heard = at
	_ear = plain
	_since_heard = 0.0
	match state:
		State.WORK, State.WALK:
			if plain > PLAIN:
				_rush()
			else:
				_listen()
		State.LISTEN:
			if plain > PLAIN:
				_rush()
			elif _left < LISTEN_FOR.y - 0.5:
				_go_and_see()
		State.SEEK, State.SEARCH:
			if plain > PLAIN * 0.8:
				_rush()
			elif state == State.SEARCH:
				_go_and_see()


## The hooter: everybody stops where they are, and hears nothing else.
func halt(seconds: float) -> void:
	if state in [State.STILL, State.DOWN, State.REEL, State.SWING, State.RUSH, State.AGONY, State.DEAD]:
		return
	_halted = seconds
	_model.end_action()


## Stood at its job number `k`, as if it had been there all night.
func start_at(k: int) -> void:
	_job = k
	global_position = _job_spot() + Vector3.UP * 0.02
	_model.snap_facing(_job_way())


func wake() -> void:
	if state == State.STILL:
		asleep = false
		_start_walk()


func is_engaged() -> bool:
	return state in [State.RUSH, State.SWING] or (state == State.SEEK and _since_heard < 4.0)


func is_up() -> bool:
	return state not in [State.DOWN, State.DEAD]



func _listen() -> void:
	state = State.LISTEN
	_left = randf_range(LISTEN_FOR.x, LISTEN_FOR.y)
	_model.end_action()
	_say("listen", 4, -2.0, 5.0)


func _go_and_see() -> void:
	state = State.SEEK


func _rush() -> void:
	if state == State.RUSH:
		return
	state = State.RUSH
	_model.end_action()
	_say("rush", 4, 3.0, 9.0)
	_shout = 1.3


func _search() -> void:
	state = State.SEARCH
	_left = randf_range(SEARCH_FOR.x, SEARCH_FOR.y)


func _start_work() -> void:
	state = State.WORK
	_left = randf_range(WORK_FOR.x, WORK_FOR.y)
	_model.play_action_smooth("work", 0.4)


func _start_walk() -> void:
	state = State.WALK
	_halted = 0.0
	_model.end_action()
	if jobs.size() > 1:
		_job = (_job + 1) % jobs.size()


# --- What they do -------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_since_heard += delta
	var near := _player != null and _player.global_position.distance_to(global_position) < FAR
	_breath.stream_paused = not near or state in [State.DOWN, State.AGONY, State.DEAD]
	var seen := near and _player.global_position.distance_to(global_position) < SEEN
	if _model.visible != seen:
		_model.visible = seen
		_pose.active = seen
	if not near and state in [State.STILL, State.WORK]:
		return
	_hold_itself(delta)
	var wanted := Vector3.ZERO
	if _halted > 0.0:
		_halted -= delta
		if _halted <= 0.0 and state == State.WORK:
			_model.play_action_smooth("work", 0.5)
	else:
		wanted = _act(delta)
	if state == State.DOWN:
		return
	wanted += _elbow_room() if wanted != Vector3.ZERO else Vector3.ZERO
	velocity.x = move_toward(velocity.x, wanted.x, ACCELERATION * delta)
	velocity.z = move_toward(velocity.z, wanted.z, ACCELERATION * delta)
	velocity.y = 0.0 if is_on_floor() else velocity.y - _gravity * delta
	var push := _reactions.push(delta) if _reactions else Vector3.ZERO
	velocity += push
	move_and_slide()
	velocity -= push
	if state not in [State.DOWN, State.DEAD]:
		_model.update_locomotion(Vector2(velocity.x, velocity.z).length(), true, _is["rush"])


## What its bones are doing about it.
func _hold_itself(delta: float) -> void:
	_pose.crawl = _low()
	_steps.process_mode = Node.PROCESS_MODE_DISABLED if _low() > 0.5 or state in [State.DOWN, State.AGONY, State.DEAD] else Node.PROCESS_MODE_INHERIT
	_shout = maxf(_shout - delta, 0.0)
	_pose.mouth = 1.0 if _shout > 0.0 or state == State.SWING else 0.45 if state == State.LISTEN else 0.12
	_pose.nerves = 3.5 if state == State.AGONY else 2.2 if state in [State.LISTEN, State.SEARCH, State.REEL] else 0.25 if _halted > 0.0 or state == State.STILL else 1.0
	if state in [State.DOWN, State.AGONY, State.DEAD] or _halted > 0.0:
		return
	_crack -= delta
	if _crack <= 0.0:
		_crack = randf_range(1.6, 5.0) if state != State.WORK else randf_range(4.0, 11.0)
		if randf() < 0.7:
			PlantKit.once(self, "bones_%d" % randi_range(1, 3), global_position + Vector3.UP, -9.0, 4.0, randf_range(0.85, 1.15))
		else:
			PlantKit.once(self, "gurgle_%d" % randi_range(1, 2), global_position + Vector3.UP, -8.0, 4.0, randf_range(0.9, 1.1) * float(_is["voice"]))


func _act(delta: float) -> Vector3:
	if state in [State.WORK, State.WALK, State.LISTEN, State.SEEK, State.SEARCH, State.RUSH] and _touching():
		_heard = _player.global_position
		_since_heard = 0.0
		_start_swing()
		return Vector3.ZERO
	match state:
		State.STILL:
			_model.face_direction(_job_way(), delta)
		State.WORK:
			_model.face_direction(_job_way(), delta)
			_tap -= delta
			if _tap <= 0.0:
				_tap = randf_range(TAP_GAP.x, TAP_GAP.y)
				PlantKit.once(self, "tap_%d" % randi_range(1, 4), global_position + Vector3.UP + _job_way() * 0.5, -7.0, 6.0, randf_range(0.92, 1.08))
			_left -= delta
			if _left <= 0.0 and jobs.size() > 1:
				_start_walk()
		State.WALK:
			if _flat(_job_spot() - global_position).length() < 0.35:
				_start_work()
				return Vector3.ZERO
			if kind == "crawler":
				# A rush of it, and then stock still.
				_scuttle -= delta
				if _scuttle < 0.0:
					if _scuttle > -FREEZE.x or randf() > delta / (FREEZE.y - FREEZE.x) * 2.0:
						return Vector3.ZERO
					_scuttle = randf_range(SCUTTLE.x, SCUTTLE.y)
			return _toward(_job_spot(), _is["walk"], delta)
		State.LISTEN:
			# Turning the side of its head to it.
			var way := _flat(_heard - global_position).normalized().rotated(Vector3.UP, 0.7 if number % 2 == 0 else -0.7)
			if way != Vector3.ZERO:
				_model.face_direction(way, delta * 0.35)
			_left -= delta
			if _left <= 0.0:
				_start_walk()
		State.SEEK:
			if _flat(_heard - global_position).length() < 0.8 or _stuck > 1.5:
				_search()
				return Vector3.ZERO
			return _toward(_heard, _is["seek"], delta)
		State.SEARCH:
			# Feeling about: a turn one way, a turn the other.
			_left -= delta
			_model.face_direction(Vector3.FORWARD.rotated(Vector3.UP, sin(_left * 1.3) * 2.6 + number), delta * 0.4)
			if _left <= 0.0:
				PlantKit.once(self, "give_up", global_position + Vector3.UP * 1.6, -6.0, 5.0)
				_start_walk()
		State.RUSH:
			var gap := _flat(_heard - global_position).length()
			var them := _flat(_player.global_position - global_position).length() if _player_alive() else INF
			if them < REACH * 0.8 and _clear_to(_player.global_position):
				_start_swing()
				return Vector3.ZERO
			if gap < 0.7 or _since_heard > LOSE_AFTER or _stuck > 1.2:
				# It goes for where you were.
				if gap < 1.6:
					_start_swing()
				else:
					_search()
				return Vector3.ZERO
			return _toward(_heard, _is["rush"], delta)
		State.SWING:
			_left -= delta
			var through := SWING_TIME - _left
			if through < WINDUP:
				_model.face_direction(_flat(_heard - global_position).normalized(), delta)
			elif not _struck:
				_struck = true
				PlantKit.once(self, "swing", global_position + Vector3.UP * 1.3, 0.0, 7.0, randf_range(0.9, 1.1))
				_strike()
			if _left <= 0.0:
				if _since_heard < 0.6:
					state = State.LISTEN
					_rush()
				else:
					_search()
		State.REEL:
			_left -= delta
			if _left <= 0.0:
				state = State.LISTEN
				_rush()
		State.DOWN:
			_left -= delta
			if _left <= 0.0:
				_get_up()
		State.AGONY:
			_thrash += delta
			_scream_in -= delta
			if _scream_in <= 0.0:
				_scream_in = randf_range(SCREAM_GAP.x, SCREAM_GAP.y)
				_say("scream", 4, 4.0, 11.0)
	return Vector3.ZERO


func _start_swing() -> void:
	state = State.SWING
	_left = SWING_TIME
	_struck = false
	_model.end_action()
	_model.play_action("swing", 0.72)


func _strike() -> void:
	if not _player_alive():
		return
	var gap := _flat(_player.global_position - global_position)
	if gap.length() > REACH or absf(_player.global_position.y - global_position.y) > 1.2:
		return
	if _flat(_heard - global_position).normalized().dot(gap.normalized()) < 0.35 or not _clear_to(_player.global_position):
		return
	_since_heard = 0.0
	_heard = _player.global_position
	Wounds.strike(_player, _is["damage"], self, gap.normalized(), "blunt")


func _touching() -> bool:
	return _player_alive() and absf(_player.global_position.y - global_position.y) < 1.2 and _flat(_player.global_position - global_position).length() < TOUCH + 0.1


func _player_alive() -> bool:
	return _player != null and not (_player.get("stats") as SurvivalStats).dead and not _player.get("input_locked")


## Armour.kind_of(): what it's hit with.
func attack_kind() -> String:
	return Armour.BLUNT


func take_hit(damage: float, attacker: Node3D, direction: Vector3) -> void:
	if state in [State.DOWN, State.AGONY, State.DEAD]:
		return
	asleep = false
	stats.damage(damage)
	CombatText.popup(self, "%d" % roundi(damage), Color(0.7, 0.8, 0.85))
	if stats.dead:
		return
	if attacker:
		_heard = attacker.global_position
		_since_heard = 0.0
	_halted = 0.0
	if state == State.SWING and not _struck and randf() < 0.5:
		_reactions.flinch(damage * 0.5, direction)
		return
	_model.end_action()
	state = State.REEL
	_left = maxf(_reactions.hit(damage, direction), 0.5)


func _on_floored() -> void:
	state = State.DOWN
	_left = DOWN_FOR
	_fall(20.0)


func _fall(hard: float) -> void:
	velocity = Vector3.ZERO
	_pose.crawl = 0.0
	_pose.agony = 0.0
	_pose.limp = 1.0
	_pose.mouth = 0.5
	# (Reactions has the body till it's settled, and then takes its capsule away.)
	_reactions.die(hard, _model.global_basis.z if number % 2 == 0 else -_model.global_basis.z)
	PlantKit.once(self, "give_up", global_position + Vector3.UP, 0.0, 6.0, 0.7 * float(_is["voice"]))
	get_tree().create_timer(0.7, false).timeout.connect(func() -> void:
		if is_inside_tree():
			PlantKit.once(self, "drop_%d" % randi_range(1, 2), global_position, -1.0, 7.0))


# --- The end of them ----------------------------------------------------------------------

## The air's come on, and they can't be in it. Wherever they are and whatever
## they're at, they scream.
func agonise() -> void:
	if state == State.DEAD:
		return
	if state == State.DOWN:
		# Flat on its back already. It's spared the rest.
		_left = INF
		return
	_halted = 0.0
	asleep = false
	_model.end_action()
	state = State.AGONY
	_pose.agony = 1.0
	_scream_in = randf_range(0.0, 0.9)


func expire() -> void:
	if state == State.DEAD:
		return
	var already := state == State.DOWN
	state = State.DEAD
	remove_from_group(GameMusic.ENEMY_GROUP)
	stats.health = 0.0
	stats.dead = true
	if is_instance_valid(_voice):
		_voice.queue_free()
	if not already:
		_model.end_action()
		_fall(26.0)
	set_physics_process(false)
	get_tree().create_timer(2.0, false).timeout.connect(func() -> void:
		_pose.mouth = 0.55
		if _steps:
			_steps.process_mode = Node.PROCESS_MODE_DISABLED)
	_breath.stop()


func save_body() -> Dictionary:
	return {"at": position, "way": _model.rotation.y, "fell": _reactions.save_state()}


## Dead where `saved` says it fell, or where it worked.
func lie_dead(saved: Dictionary) -> void:
	state = State.DEAD
	stats.health = 0.0
	stats.dead = true
	remove_from_group(GameMusic.ENEMY_GROUP)
	_breath.stop()
	_steps.process_mode = Node.PROCESS_MODE_DISABLED
	$Collision.disabled = true
	if saved.has("at"):
		position = saved["at"]
		_model.rotation.y = saved["way"]
	_model.end_action()
	_reactions.load_state(saved.get("fell", {}))
	_pose.crawl = 0.0
	_pose.snap_crawl(0.0)
	_pose.limp = 1.0
	_pose.mouth = 0.55
	set_physics_process(false)


## Every time.
func _get_up() -> void:
	if _player and _player.global_position.distance_to(global_position) < 1.2:
		_left = 1.0
		return
	stats.dead = false
	stats.health = _max_health * 0.8
	$Collision.set_deferred("disabled", false)
	_reactions.reset()
	_model.end_action()
	_pose.limp = 0.0
	PlantKit.once(self, "bones_%d" % randi_range(1, 3), global_position + Vector3.UP * 0.6, 2.0, 6.0, 0.8)
	_say("listen", 4, 0.0, 6.0)
	_search()


# --- Getting about ---------------------------------------------------------------------------

func _job_spot() -> Vector3:
	return jobs[_job][0] if not jobs.is_empty() else global_position


func _job_way() -> Vector3:
	return jobs[_job][1] if not jobs.is_empty() else -_model.global_basis.z


func _toward(target: Vector3, pace: float, delta: float) -> Vector3:
	var way := _heading(target, delta)
	if way == Vector3.ZERO:
		return way
	_model.face_direction(way, delta)
	_stuck = _stuck + delta if Vector2(velocity.x, velocity.z).length() < pace * 0.25 else 0.0
	if _stuck > 2.5:
		_stuck = 0.0
		if state == State.WALK:
			_start_walk()
	return way * pace


func _heading(target: Vector3, delta: float) -> Vector3:
	var me := global_position
	_repath -= delta
	var map: RID = ground.call() if ground.is_valid() else RID()
	if map.is_valid() and NavigationServer3D.map_get_iteration_id(map) > 0:
		if _repath <= 0.0 or _path_to.distance_to(target) > 0.8:
			_path = NavigationServer3D.map_get_path(map, me, target, true)
			_step = 1 if _path.size() > 1 else 0
			_path_to = target
			_repath = REPATH + randf() * 0.15
		while _step < _path.size() - 1 and _flat(_path[_step] - me).length() < 0.45:
			_step += 1
		if _step < _path.size():
			var step := _flat(_path[_step] - me)
			if step.length() > 0.05:
				return step.normalized()
	return _flat(target - me).normalized()


## They don't bump into each other, mostly.
func _elbow_room() -> Vector3:
	var push := Vector3.ZERO
	for other in get_parent().get_children():
		var one := other as NightShift
		if one == null or one == self or not one.is_up():
			continue
		var apart := _flat(global_position - one.global_position)
		if apart.length() < 0.9 and apart.length() > 0.01:
			push += apart.normalized() * (0.9 - apart.length()) * 2.0
	return push


func _clear_to(at: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * (0.8 if kind == "crawler" else 1.5), Vector3(at.x, global_position.y + 1.2, at.z), 1)
	if _player != null:
		query.exclude = [(_player as CollisionObject3D).get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
