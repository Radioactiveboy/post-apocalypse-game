class_name NightShift
extends CharacterBody3D
## One of the crew of the plant deck who were asleep when the air stopped, and
## got up again. They're still on shift. Their masks are welded on, over the
## eyes, so they see nothing at all; they hear everything, and anything that
## isn't the work is a fault.
##
## NightWatch tells them what there is to hear (hear()). Left alone, they go
## from one job to the next, tapping (State.WORK, WALK). A noise stops them
## (LISTEN); another brings them to it (SEEK), and a near one, at a run (RUSH).
## When there's nothing there they feel about for it (SEARCH), and go back.
## Keep still and they'll pass a hand's breadth away. Touch one, and it knows.
##
## They can be knocked down. They get up.

enum State { STILL, WORK, WALK, LISTEN, SEEK, SEARCH, RUSH, SWING, REEL, DOWN }

const WALK := 0.95
const SEEK := 2.1
const RUSH := 5.1
const ACCELERATION := 9.0
const LEVEL := 8
const HEALTH_BUILD := 0.95
const DAMAGE := 27.0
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
const REPATH := 0.35

## The jobs, in order, in the world: [where, which way they face to do it].
var jobs: Array = []
var number := 0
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
var look := {}

var _model: CharacterModel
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
	_max_health = EnemyLevel.health(level, HEALTH_BUILD)
	stats = SurvivalStats.new()
	stats.name = "Stats"
	stats.has_needs = false
	add_child(stats)
	stats.health = _max_health
	stats.died.connect(_on_floored)
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.8
	var collision := CollisionShape3D.new()
	collision.name = "Collision"
	collision.shape = capsule
	collision.position.y = 0.9
	add_child(collision)
	_model = CharacterModel.new()
	_model.name = "Model"
	_model.model_path = Npc.MODEL_PATH
	_model.extra_clips_path = Npc.CLIPS_PATH
	add_child(_model)
	_model.add_clip_library("res://assets/characters/player_combat.glb", "combat")
	look = shift_look(number)
	NpcLook.apply(_model, look)
	_model.use_clip("idle", "Idle_Weary")
	_model.use_clip("walk", ["Walk_Stiff", "Walk_Limp", "Walk_Weary"][number % 3])
	_model.add_action("work", [["Fix_Hammer", "Fix_Screw"][number % 2]], true)
	_model.add_action("swing", ["Punch_Haymaker"], false, true)
	_model.scatter_phase()
	_reactions = Reactions.on(self, _model)
	_arm()
	var steps := Footsteps.new()
	steps.name = "Footsteps"
	add_child(steps)
	steps.bind(self, _model, 2.0)
	_breath = PlantKit.loop(self, "breath_loop", Vector3(0.0, 1.6, 0.0), -13.0, 2.2, 14.0)
	_breath.pitch_scale = 0.84 + 0.05 * (number * 3 % 7)
	_breath.play(randf() * 3.0)
	add_to_group(GameMusic.ENEMY_GROUP)
	_player = get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	if asleep:
		state = State.STILL
	else:
		_start_work()


## Works issue, gone grey, and a mask that isn't coming off.
static func shift_look(k: int) -> Dictionary:
	var ash := Color(0.3, 0.31, 0.31).lightened(0.03 * (k % 4))
	var kit := {
		"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "toigo_gloves_short"], "top": ash, "boots": Color(0.35, 0.34, 0.33), "wraps": Color(0.14, 0.12, 0.11), "bald": true,
		"height": 0.98 + 0.022 * (k * 5 % 6), "build": 0.86 + 0.03 * (k * 3 % 5), "skin": Color(0.62, 0.66, 0.68),
		"body": "wiry", "scars": k % 3,
		"gear": [[["weld_plate", "weld_mask"][k % 2], Color(0.36, 0.34, 0.33)], ["tool_belt", Color(0.5, 0.5, 0.5)]],
	}
	if k % 3 == 0:
		kit["gear"].append(["apron", Color(0.13, 0.11, 0.1)])
	elif k % 3 == 1:
		kit["gear"].append(["torch_rig", Color(0.4, 0.4, 0.4)])
	kit["face"] = NpcCast.face_for({"seed": 7700 + k * 17, "race": BoyzLook.RACES[k % 3], "age": 0.4 + 0.1 * (k % 4)})
	return kit


## A length of pipe, which is what they tap with.
func _arm() -> void:
	var skeleton := _model.get_skeleton()
	if skeleton == null:
		return
	var hand := BoneAttachment3D.new()
	hand.name = "Held"
	hand.bone_name = "hand_r"
	skeleton.add_child(hand)
	var tool := Weapons.make_model("scaffold_pole")
	tool.transform = Weapons.grip_in_hand(skeleton, "r", Weapons.GRIP_TILT)
	tool.scale *= 0.62
	hand.add_child(tool)
	var fingers := GripModifier.new()
	fingers.name = "GripR"
	skeleton.add_child(fingers)
	fingers.setup(skeleton, "r")


# --- What they know ---------------------------------------------------------------------

## Something made a noise that carries `reach` metres in the open, at `at`.
func hear(at: Vector3, reach: float) -> void:
	if state == State.STILL and dozing and global_position.distance_to(at) < reach * 0.7:
		_heard = at
		_since_heard = 0.0
		dozing = false
		_rush()
		return
	if state in [State.STILL, State.DOWN, State.REEL] or _halted > 0.0:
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
	if state in [State.STILL, State.DOWN, State.REEL, State.SWING, State.RUSH]:
		return
	_halted = seconds
	_model.end_action()


## Let go of whatever it was and back to work (the fan's running).
func settle() -> void:
	if state in [State.STILL, State.DOWN]:
		return
	_start_walk()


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
	return state != State.DOWN



func _listen() -> void:
	state = State.LISTEN
	_left = randf_range(LISTEN_FOR.x, LISTEN_FOR.y)
	_model.end_action()
	PlantKit.once(self, "listen", global_position + Vector3.UP * 1.6, -5.0, 5.0, randf_range(0.9, 1.1))


func _go_and_see() -> void:
	state = State.SEEK
	_model.use_clip("walk", "Walk_Stiff")


func _rush() -> void:
	if state == State.RUSH:
		return
	state = State.RUSH
	_model.end_action()
	PlantKit.once(self, "rush", global_position + Vector3.UP * 1.6, 2.0, 9.0, randf_range(0.9, 1.08))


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
	_breath.stream_paused = not near or state == State.DOWN
	if not near and state in [State.STILL, State.WORK]:
		return
	var wanted := Vector3.ZERO
	if _halted > 0.0:
		_halted -= delta
		if _halted <= 0.0 and state == State.WORK:
			_model.play_action_smooth("work", 0.5)
	else:
		wanted = _act(delta)
	wanted += _elbow_room() if wanted != Vector3.ZERO else Vector3.ZERO
	velocity.x = move_toward(velocity.x, wanted.x, ACCELERATION * delta)
	velocity.z = move_toward(velocity.z, wanted.z, ACCELERATION * delta)
	velocity.y = 0.0 if is_on_floor() else velocity.y - _gravity * delta
	var push := _reactions.push(delta) if _reactions else Vector3.ZERO
	velocity += push
	move_and_slide()
	velocity -= push
	if state != State.DOWN:
		_model.update_locomotion(Vector2(velocity.x, velocity.z).length(), true, RUSH)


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
			return _toward(_job_spot(), WALK, delta)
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
			return _toward(_heard, SEEK, delta)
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
			return _toward(_heard, RUSH, delta)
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
	Wounds.strike(_player, DAMAGE, self, gap.normalized(), "blunt")


func _touching() -> bool:
	return _player_alive() and absf(_player.global_position.y - global_position.y) < 1.2 and _flat(_player.global_position - global_position).length() < TOUCH + 0.1


func _player_alive() -> bool:
	return _player != null and not (_player.get("stats") as SurvivalStats).dead and not _player.get("input_locked")


## Armour.kind_of(): what it's hit with.
func attack_kind() -> String:
	return Armour.BLUNT


func take_hit(damage: float, attacker: Node3D, direction: Vector3) -> void:
	if state == State.DOWN:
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
	velocity = Vector3.ZERO
	$Collision.set_deferred("disabled", true)
	_reactions.die(20.0, -_model.global_basis.z)
	PlantKit.once(self, "give_up", global_position + Vector3.UP, 0.0, 6.0, 0.7)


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
	PlantKit.once(self, "listen", global_position + Vector3.UP * 0.6, 0.0, 6.0, 0.75)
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
		if one == null or one == self or one.state == State.DOWN:
			continue
		var apart := _flat(global_position - one.global_position)
		if apart.length() < 0.9 and apart.length() > 0.01:
			push += apart.normalized() * (0.9 - apart.length()) * 2.0
	return push


func _clear_to(at: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.5, Vector3(at.x, global_position.y + 1.2, at.z), 1)
	if _player != null:
		query.exclude = [(_player as CollisionObject3D).get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
