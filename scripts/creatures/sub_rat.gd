class_name SubRat
extends CharacterBody3D
## A Sub-Rat: something that used to be a rat, up out of the sumps and grown
## to the size of a dog. It lives off cable sheathing and anything slower
## than it. The body and how it moves is SubRatModel; this is what it wants.
##
## Left alone it lies up at `home`, gnawing whatever is at `gnaw_at`. Come
## near (or hit it, or its nest-mate) and it rounds on you with a hiss, then
## comes in fast: it circles just out of reach, quicker than you can walk,
## hunches down for a moment (the hiss is your warning) and springs at your
## legs. Whether or not it bites, it darts off before it can be hit and comes
## round again. It nips if you crowd it, skitters aside from some of your
## punches, and turns nastier once it's bleeding. The rats of one nest
## (`nest`) take turns to spring, so two are a pack and not a wall of teeth.
## It has little health, and a good punch knocks it flat.
##
## It fights like the other enemies as far as the rest of the game is
## concerned: the same signals as Thug, nameplate_info() for Nameplates, is_engaged()
## for GameMusic, and take_hit() for Fists, which reaches down for anything with
## a LOW_TARGET meta.

signal health_changed(health: float, max_health: float)
signal engaged_changed(engaged: bool)
signal defeated
## Dead, and there's nothing left of it to see.
signal faded

enum State { GNAW, ROUND, CHASE, CIRCLE, HUNCH, SPRING, DART, STAGGER, RETURN, DEAD }

const DISPLAY_NAME := "Sub-Rat"
const GROUP := "sub_rats"
## Marks anything too low for a punch at chest height (see Fists).
const LOW_TARGET := "low_target"
## Small and frail (EnemyLevel): 34 health at level 1. You land 8 or 13 a
## punch: three or four good ones.
const HEALTH_BUILD := 0.43
## At level 1; a higher level bites harder.
const BITE_DAMAGE := 7.0
const NIP_DAMAGE := 4.0
## Its collision ball, and so how close it can get (m).
const RADIUS := 0.34

## Faster than your walk by far and nearly your sprint (6.5 m/s).
const RUN_SPEED := 6.2
const CIRCLE_SPEED := 4.4
const DART_SPEED := 6.0
const WALK_SPEED := 1.6
const ACCELERATION := 34.0
const TURN_SPEED := 11.0
## It notices you this close with a clear line, and this close regardless.
const NOTICE_RANGE := 6.5
const SMELL_RANGE := 2.6
const ROUND_TIME := 0.65
## Where it circles, the furthest it springs from, and where it just nips.
const RING := 2.7
const SPRING_RANGE := 3.6
const NIP_RANGE := 1.15
const HUNCH_TIME := 0.36
const NIP_HUNCH := 0.16
const SPRING_TIME := 0.42
const SPRING_SPEED := 8.4
const SPRING_LIFT := 2.5
const BITE_REACH := 1.08
const DART_TIME := Vector2(0.4, 0.75)
const WAIT := Vector2(0.7, 1.8)
const STAGGER_TIME := 0.42
const KNOCKBACK := 4.6
const KNOCKBACK_DECAY := 14.0
## How often it skips aside as you swing.
const DODGE_CHANCE := 0.2
const LEASH := 17.0
const LOST_TIME := 5.0
const REPATH_TIME := 0.25
## Past this it isn't worth animating (m).
const ASLEEP_DISTANCE := 34.0
## How long a dead one lies there, and how long it takes to waste away (s).
const LIE_TIME := 20.0
const FADE_TIME := 14.0

## Where it lies up, which way it faces there (flat), and whether it has a
## cable in its teeth.
@export var home := Vector3.ZERO
@export var home_facing := Vector3.FORWARD
@export var gnawing := true
## Shared by every rat of one nest: hit one and they all come.
@export var nest := "nest"
## A bigger, older one (Sewers' brood mother): what it's called, how many times
## the size, and how much it takes to put down.
@export var title := DISPLAY_NAME
@export var bulk := 1.0
@export var build := HEALTH_BUILD
## A navigation map to find its way on (see SleepPodMaintenance); without
## one it goes straight at things.
var nav_map := RID()

var stats: SurvivalStats
var level := 1
var max_health := 0.0
var state := State.GNAW

var _player: Node3D
var _player_stats: SurvivalStats
var _model: SubRatModel
var _rng := RandomNumberGenerator.new()
var _facing := Vector3.FORWARD
var _knockback := Vector3.ZERO
var _timer := 0.0
var _wait := 0.0
var _orbit := 1.0
var _orbit_flip := 0.0
var _dart := Vector3.ZERO
var _spring := Vector3.ZERO
var _nip := false
var _bitten := false
var _engaged := false
var _unseen := 0.0
var _path := PackedVector3Array()
var _path_index := 0
var _repath_in := 0.0
var _stuck := 0.0
var _ray_exclude: Array[RID] = []
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _voice: AudioStreamPlayer3D
var _teeth: AudioStreamPlayer3D
var _chewing: AudioStreamPlayer3D
var _claws: AudioStreamPlayer3D
var _chitter_in := 2.0
var _dead_for := 0.0


func _ready() -> void:
	_rng.randomize()
	add_to_group(GROUP)
	add_to_group(SaveGame.GROUP)
	add_to_group(Nameplates.GROUP)
	max_health = EnemyLevel.health(level, build)
	set_meta(LOW_TARGET, true)
	# The enemy layer, as Thug: the camera passes through it.
	collision_layer = 2
	collision_mask = 1
	stats = SurvivalStats.new()
	stats.name = "Stats"
	stats.has_needs = false
	add_child(stats)
	stats.health = max_health
	stats.max_health = max_health
	stats.died.connect(_on_died)
	var ball := SphereShape3D.new()
	ball.radius = RADIUS * bulk
	var collision := CollisionShape3D.new()
	collision.name = "Collision"
	collision.shape = ball
	collision.position.y = ball.radius
	add_child(collision)
	_model = SubRatModel.new()
	_model.name = "Model"
	_model.scale = Vector3.ONE * bulk
	add_child(_model)
	_facing = home_facing.normalized()
	_model.rotation.y = _yaw(_facing)
	_voice = WorldSounds.emitter(self, 2.0, 0.4, 32.0)
	_teeth = WorldSounds.emitter(self, 1.0, 0.3, 22.0)
	_chewing = _loop("sub_rat_gnaw", -3.0, 16.0)
	_claws = _loop("sub_rat_scurry", -8.0, 20.0)


func bind(player: Node3D, player_stats: SurvivalStats) -> void:
	_player = player
	_player_stats = player_stats
	_ray_exclude = [get_rid()]
	if player is CollisionObject3D:
		_ray_exclude.append((player as CollisionObject3D).get_rid())
	var fists := player.get_node_or_null("Fists") as Fists
	if fists:
		fists.swung.connect(_on_player_swung)


func is_engaged() -> bool:
	return _engaged


## For Nameplates. Unmarked until it rounds on you.
func nameplate_info() -> Dictionary:
	return {
		"title": title, "faction": "vermin", "tag": false, "height": 0.55 * bulk,
		"fighting": _engaged, "down": state == State.DEAD, "health": stats.health / max_health, "level": level,
	}


func save_key() -> String:
	return "rat:%s:%s" % [nest, name]


func save_state() -> Dictionary:
	if state != State.DEAD:
		return {}
	return {"position": global_position, "facing": _facing, "faded": _dead_for >= LIE_TIME + FADE_TIME}


## Dead already: laid out where it fell, unless it's gone by now.
func load_state(saved: Dictionary) -> void:
	state = State.DEAD
	stats.health = 0.0
	stats.dead = true
	collision_layer = 0
	global_position = saved["position"]
	_facing = saved["facing"]
	_model.rotation.y = _yaw(_facing)
	_model.lie_dead()
	set_meta("xp_given", true)
	remove_from_group(GameMusic.ENEMY_GROUP)
	if saved.get("faded", false):
		_dead_for = LIE_TIME + FADE_TIME
		_vanish()


func is_dead() -> bool:
	return state == State.DEAD


## Sets it on the player: it's been hit, or one of its nest has.
func provoke() -> void:
	if state in [State.GNAW, State.RETURN] and _player_alive():
		_round_on_player()


## For Armour: it's all teeth.
func attack_kind() -> String:
	return Armour.BITE


func take_hit(damage: float, _attacker: Node3D, direction: Vector3) -> void:
	if state == State.DEAD:
		return
	stats.damage(damage)
	CombatText.popup(self, "%d" % roundi(damage), Color(1.0, 0.85, 0.4))
	health_changed.emit(stats.health, max_health)
	direction.y = 0.0
	_knockback = direction.normalized() * KNOCKBACK * clampf(damage / 10.0, 0.6, 1.6)
	if stats.dead:
		return  # _on_died takes it from here.
	_engage()
	_say("sub_rat_squeal", 4)
	_model.flinch()
	state = State.STAGGER
	_timer = STAGGER_TIME
	_rouse_nest()


## Its bite met a perfect block: batted out of the air.
func parried(by: Node3D) -> void:
	if state == State.DEAD:
		return
	_knockback = _flat(global_position - by.global_position).normalized() * KNOCKBACK * 1.6
	_model.flinch()
	state = State.STAGGER
	_timer = STAGGER_TIME * 2.0


func _physics_process(delta: float) -> void:
	var near := _player == null or _player.global_position.distance_to(global_position) < ASLEEP_DISTANCE
	_model.set_process(near)
	_model.visible = near
	var on_floor := is_on_floor()
	velocity.y = velocity.y - _gravity * delta if not on_floor else minf(velocity.y, 0.0)
	_knockback = _knockback.move_toward(Vector3.ZERO, KNOCKBACK_DECAY * delta)
	if state == State.DEAD:
		velocity = Vector3(_knockback.x, velocity.y, _knockback.z)
		move_and_slide()
		_waste_away(delta)
		return
	_wait = maxf(_wait - delta, 0.0)
	_repath_in -= delta
	var wanted := Vector3.ZERO
	match state:
		State.GNAW:
			wanted = _lie_up()
		State.ROUND:
			_face_player(delta)
			_timer -= delta
			if _timer <= 0.0:
				state = State.CHASE
		State.CHASE:
			wanted = _chase(delta)
		State.CIRCLE:
			wanted = _circle(delta)
		State.HUNCH:
			_face_player(delta)
			_timer -= delta
			if _timer <= 0.0:
				_leap()
		State.SPRING:
			_in_the_air(delta)
		State.DART:
			wanted = _dart_away(delta)
		State.STAGGER:
			_timer -= delta
			if _timer <= 0.0:
				_start_dart()
		State.RETURN:
			wanted = _go_home()
	if state == State.SPRING:
		velocity.x = _spring.x
		velocity.z = _spring.z
	else:
		velocity.x = move_toward(velocity.x, wanted.x, ACCELERATION * delta)
		velocity.z = move_toward(velocity.z, wanted.z, ACCELERATION * delta)
	velocity += _knockback
	move_and_slide()
	velocity -= _knockback
	var ground := Vector3(velocity.x, 0.0, velocity.z)
	if wanted.length() > 0.5 and ground.length() > 0.4 and state != State.STAGGER:
		_turn_to(ground.normalized(), delta)
	# Wedged on something: come at it from the other side.
	_stuck = _stuck + delta if wanted.length() > 1.0 and get_real_velocity().length() < 0.5 else 0.0
	if _stuck > 0.35:
		_stuck = 0.0
		_orbit = -_orbit
		_repath_in = 0.0
		if state == State.DART:
			state = State.CIRCLE
	_animate(ground.length())
	_chatter(delta)


# --- What it does ---------------------------------------------------------------

func _lie_up() -> Vector3:
	_turn_to(home_facing.normalized(), get_physics_process_delta_time())
	if not _player_alive():
		return Vector3.ZERO
	var distance := global_position.distance_to(_player.global_position)
	var seen := Crouch.visibility(_player)
	if distance < SMELL_RANGE * seen or (distance < NOTICE_RANGE * seen and _can_see_player()):
		_round_on_player()
	return Vector3.ZERO


func _round_on_player() -> void:
	_engage()
	state = State.ROUND
	_timer = ROUND_TIME * _rng.randf_range(0.8, 1.3)
	_say("sub_rat_hiss", 2)
	_rouse_nest()


func _chase(delta: float) -> Vector3:
	if not _still_on(delta):
		return Vector3.ZERO
	var to_player := _flat(_player.global_position - global_position)
	if to_player.length() < RING + 0.6 and _can_see_player():
		state = State.CIRCLE
		_wait = _rng.randf_range(0.1, 0.5)
		_orbit = 1.0 if _rng.randf() < 0.5 else -1.0
	return _path_direction(_player.global_position) * RUN_SPEED


## Runs rings round you, looking for its moment.
func _circle(delta: float) -> Vector3:
	if not _still_on(delta):
		return Vector3.ZERO
	var to_player := _flat(_player.global_position - global_position)
	var distance := to_player.length()
	if distance > SPRING_RANGE + 1.4 or not _can_see_player():
		state = State.CHASE
		return Vector3.ZERO
	var ahead := to_player.normalized() if distance > 0.05 else _facing
	if distance < NIP_RANGE and _wait < 0.6:
		_hunch(true)
		return Vector3.ZERO
	if _wait <= 0.0 and distance < SPRING_RANGE and is_on_floor() and _my_turn():
		_hunch(false)
		return Vector3.ZERO
	_orbit_flip -= delta
	if _orbit_flip <= 0.0:
		_orbit_flip = _rng.randf_range(0.7, 1.8)
		if _rng.randf() < 0.4:
			_orbit = -_orbit
	var side := ahead.cross(Vector3.UP) * _orbit
	if _room(side) < 0.8:
		_orbit = -_orbit
		side = -side
		_orbit_flip = 0.9
	var move := side + ahead * clampf((distance - RING) * 1.4, -1.0, 1.0)
	for other: Node in get_tree().get_nodes_in_group(GROUP):  # Spread out.
		var rat := other as SubRat
		if rat and rat != self and rat.nest == nest and not rat.is_dead():
			var apart := _flat(global_position - rat.global_position)
			if apart.length() < 1.6:
				move += apart.normalized() * 0.8
	return move.normalized() * CIRCLE_SPEED * (1.15 if _angry() else 1.0)


func _hunch(nip: bool) -> void:
	_nip = nip
	state = State.HUNCH
	_timer = NIP_HUNCH if nip else HUNCH_TIME
	if not nip:
		_say("sub_rat_hiss", 2)


func _leap() -> void:
	var to_player := _flat(_player.global_position - global_position)
	var ahead := to_player.normalized() if to_player.length() > 0.05 else _facing
	_facing = ahead
	_bitten = false
	state = State.SPRING
	if _nip:
		_spring = ahead * 3.0
		_timer = 0.16
		return
	# At where you'll be, if you keep walking.
	var lead := Vector3.ZERO
	if _player is CharacterBody3D:
		lead = _flat((_player as CharacterBody3D).velocity) * 0.18
	_spring = (to_player + lead).normalized() * SPRING_SPEED
	_timer = SPRING_TIME
	velocity.y = SPRING_LIFT


func _in_the_air(delta: float) -> void:
	_timer -= delta
	_turn_to(_spring.normalized(), delta)
	if not _bitten and _player_alive():
		var gap := _flat(_player.global_position - global_position)
		if gap.length() < BITE_REACH and absf(_player.global_position.y - global_position.y) < 1.2 and gap.normalized().dot(_facing) > 0.3:
			_bitten = true
			_model.bite()
			_teeth.stream = WorldSounds.takes("sub_rat_bite", 3)
			_teeth.play()
			var scale_by := EnemyLevel.damage(level) / EnemyLevel.damage(1)
			Wounds.strike(_player, (NIP_DAMAGE if _nip else BITE_DAMAGE) * scale_by, self, _facing, "bite", global_position + Vector3.UP * randf_range(0.2, 0.55))
			_spring *= 0.25
			_timer = minf(_timer, 0.12)
	if _timer <= 0.0 and (is_on_floor() or _timer < -0.6):
		_start_dart()


## Off out of reach before you can answer.
func _start_dart() -> void:
	_wait = _rng.randf_range(WAIT.x, WAIT.y) * (0.6 if _angry() else 1.0)
	_timer = _rng.randf_range(DART_TIME.x, DART_TIME.y)
	state = State.DART
	var away := _flat(global_position - _player.global_position).normalized() if _player else -_facing
	if away == Vector3.ZERO:
		away = -_facing
	_orbit = 1.0 if _rng.randf() < 0.5 else -1.0
	var best := -1.0
	for angle: float in [0.9 * _orbit, -0.9 * _orbit, 0.2 * _orbit, 1.7 * _orbit, -1.7 * _orbit]:
		var option := away.rotated(Vector3.UP, angle)
		var space := _room(option)
		if space > best + 0.4:
			best = space
			_dart = option


func _dart_away(delta: float) -> Vector3:
	_timer -= delta
	var gap := _flat(_player.global_position - global_position).length() if _player else INF
	if _timer <= 0.0 or gap > RING + 1.6:
		state = State.CIRCLE
	return _dart * DART_SPEED


func _go_home() -> Vector3:
	var to_home := _flat(home - global_position)
	if _player_alive() and global_position.distance_to(_player.global_position) < NOTICE_RANGE * 0.8 * Crouch.visibility(_player) and _can_see_player():
		_round_on_player()
		return Vector3.ZERO
	if to_home.length() < 0.25:
		state = State.GNAW
		return Vector3.ZERO
	return _path_direction(home) * lerpf(WALK_SPEED, 3.0, clampf(to_home.length() / 6.0, 0.0, 1.0))


## Your fist's coming: sometimes it isn't there any more.
func _on_player_swung(_move: String) -> void:
	if state != State.CIRCLE or _player == null:
		return
	if global_position.distance_to(_player.global_position) > 2.2 or _rng.randf() > DODGE_CHANCE:
		return
	_start_dart()
	_timer = 0.28


## Only one of a nest springs at a time.
func _my_turn() -> bool:
	for other: Node in get_tree().get_nodes_in_group(GROUP):
		var rat := other as SubRat
		if rat and rat != self and rat.nest == nest and rat.state in [State.HUNCH, State.SPRING]:
			_wait = 0.25
			return false
	return true


func _angry() -> bool:
	return stats.health < max_health * 0.5


## Still a fight? Otherwise it slinks back to its cable.
func _still_on(delta: float) -> bool:
	if _player_alive():
		_unseen = 0.0 if _can_see_player() else _unseen + delta
		if _unseen < LOST_TIME and _flat(_player.global_position - home).length() < LEASH:
			return true
	state = State.RETURN
	if _engaged:
		_engaged = false
		engaged_changed.emit(false)
	stats.health = max_health
	health_changed.emit(stats.health, max_health)
	return false


func _engage() -> void:
	_unseen = 0.0
	if not _engaged:
		_engaged = true
		engaged_changed.emit(true)
		health_changed.emit(stats.health, max_health)


func _rouse_nest() -> void:
	for other: Node in get_tree().get_nodes_in_group(GROUP):
		var rat := other as SubRat
		if rat and rat != self and rat.nest == nest:
			rat.provoke()


func _on_died() -> void:
	state = State.DEAD
	# Nothing to trip over: it only keeps to the floor now.
	collision_layer = 0
	_model.die()
	_voice.stream = WorldSounds.one("sub_rat_death")
	_voice.play()
	_chewing.stop()
	_claws.stop()
	CombatText.popup(self, "DEAD", Color(1.0, 0.3, 0.2), 1.0)
	remove_from_group(GameMusic.ENEMY_GROUP)
	defeated.emit()
	if _engaged:
		_engaged = false
		engaged_changed.emit(false)


## Lies there a while, then slowly goes. The node stays: quests and saves
## still ask it whether it's dead.
func _waste_away(delta: float) -> void:
	_dead_for += delta
	_model.fade = clampf((_dead_for - LIE_TIME) / FADE_TIME, 0.0, 1.0)
	if _dead_for >= LIE_TIME + FADE_TIME:
		_vanish()
		faded.emit()


func _vanish() -> void:
	visible = false
	_model.set_process(false)
	set_physics_process(false)


# --- Look and sound ---------------------------------------------------------------

func _animate(ground_speed: float) -> void:
	var yaw := _yaw(_facing)
	var delta := get_physics_process_delta_time()
	_model.turn = lerpf(_model.turn, angle_difference(_model.rotation.y, yaw) / maxf(delta, 0.001), 0.25)
	_model.rotation.y = yaw
	_model.speed = ground_speed / bulk
	_model.gnaw = 1.0 if state == State.GNAW and gnawing else 0.0
	_model.crouch = 1.0 if state == State.HUNCH else (0.55 if state == State.ROUND else 0.0)
	_model.gape = 1.0 if state in [State.ROUND, State.HUNCH] else (0.35 if state == State.CIRCLE else 0.0)
	_model.airborne = 1.0 if state == State.SPRING and not is_on_floor() else 0.0
	_model.look_goal = _player.global_position + Vector3.UP * 1.1 if _engaged and _player else Vector3.INF
	_play_loop(_chewing, state == State.GNAW and gnawing)
	_play_loop(_claws, ground_speed > 1.0 and is_on_floor())
	_claws.pitch_scale = clampf(0.55 + ground_speed * 0.085, 0.6, 1.2)


func _chatter(delta: float) -> void:
	_chitter_in -= delta
	if _chitter_in > 0.0:
		return
	_chitter_in = _rng.randf_range(1.6, 3.4) if _engaged else _rng.randf_range(5.0, 11.0)
	if not _voice.playing:
		_say("sub_rat_chitter", 3)


func _say(sound: String, takes: int) -> void:
	_voice.stream = WorldSounds.takes(sound, takes, 1.1)
	_voice.pitch_scale = 1.0 / sqrt(bulk)
	_voice.play()


func _loop(sound: String, volume_db: float, max_distance: float) -> AudioStreamPlayer3D:
	var player := WorldSounds.emitter(self, volume_db, 0.2, max_distance)
	var stream := WorldSounds.one(sound).duplicate() as AudioStreamOggVorbis
	stream.loop = true
	player.stream = stream
	return player


func _play_loop(player: AudioStreamPlayer3D, on: bool) -> void:
	if on and not player.playing:
		player.play(_rng.randf() * 0.8)
	elif not on and player.playing:
		player.stop()


# --- Getting about ------------------------------------------------------------------

func _path_direction(target: Vector3) -> Vector3:
	var me := global_position
	if nav_map.is_valid() and NavigationServer3D.map_get_iteration_id(nav_map) > 0:
		if _repath_in <= 0.0 or _path_index >= _path.size():
			_path = NavigationServer3D.map_get_path(nav_map, me, target, true)
			_path_index = 1 if _path.size() > 1 else 0
			_repath_in = REPATH_TIME
		while _path_index < _path.size() - 1 and _flat(_path[_path_index] - me).length() < 0.45:
			_path_index += 1
		if _path_index < _path.size():
			var step := _flat(_path[_path_index] - me)
			if step.length() > 0.05:
				return step.normalized()
	return _flat(target - me).normalized()


func _turn_to(direction: Vector3, delta: float) -> void:
	if direction.length_squared() < 0.0001:
		return
	var yaw := rotate_toward(_yaw(_facing), _yaw(direction), TURN_SPEED * delta)
	_facing = Vector3(-sin(yaw), 0.0, -cos(yaw))


func _face_player(delta: float) -> void:
	if _player:
		_turn_to(_flat(_player.global_position - global_position), delta)


## Clear floor along `dir` (flat, unit), at most 3 m.
func _room(dir: Vector3) -> float:
	var from := global_position + Vector3.UP * 0.35
	var query := PhysicsRayQueryParameters3D.create(from, from + dir * 3.0, 1, _ray_exclude)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return 3.0 if hit.is_empty() else maxf(from.distance_to(hit["position"]) - RADIUS, 0.0)


func _can_see_player() -> bool:
	if _player == null:
		return false
	var query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.5, _player.global_position + Vector3.UP * Crouch.sight_height(_player, 1.0), 1, _ray_exclude)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _player_alive() -> bool:
	return _player != null and _player_stats != null and not _player_stats.dead


static func _yaw(direction: Vector3) -> float:
	return atan2(-direction.x, -direction.z)


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
