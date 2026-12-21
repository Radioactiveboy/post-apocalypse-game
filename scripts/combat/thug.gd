class_name Thug
extends CharacterBody3D
## A back-alley thug who waits out of sight round a corner, jumps whoever
## comes down his alley and fights with his fists. He's the survivor model in
## darker rags (ThugLook) and uses the same Fists as the player, so both sides
## follow the same rules: punches cost stamina, land partway through the swing,
## and a hit breaks off the other fighter's swing.
##
## Set `home` (where he lurks) and `ambush_zone` (where walking in sets him
## off) before adding him, then call bind() with the player.
##
## The fight: he closes in, squares up, and after a short pause throws a jab,
## often followed by a cross. Each hit you land staggers him and cancels his
## punch; take three in a row and he shrugs the next ones off for a moment and
## swings back. Get far enough away and he gives up and goes back to his spot.
## Knocked out, he lies where he fell and you can go through his pockets and
## strip his clothes off him (Corpse); he's back in his corner a while after
## you've left, dressed again.

signal health_changed(health: float, max_health: float)
## True when he starts a fight, false when it's over (either way).
signal engaged_changed(engaged: bool)
signal defeated

enum State { LURK, AMBUSH, FIGHT, STAGGER, RETURN, DOWN }

const DISPLAY_NAME := "Back-alley thug"
const MAX_HEALTH := 90.0
const WALK_SPEED := 1.6
const RUN_SPEED := 4.2
## Speed at which the model switches from walk to run clips (as Player.SPRINT_SPEED).
const RUN_CLIP_SPEED := 5.0
## His grunts are lower and rougher than the player's (same takes, pitched).
const VOICE_PITCH := 0.82
const ACCELERATION := 10.0
## He throws punches from this far (centre to centre); his fist reaches about 1.6 m.
const PUNCH_RANGE := 1.35
## Closer than this he backs off a step, so he doesn't crowd into you.
const TOO_CLOSE := 0.95
## Sideways shuffle while waiting to swing.
const STRAFE_SPEED := 0.8
## Pause before each attack, so the player can read it coming.
const WINDUP := 0.35
const COOLDOWN_MIN := 0.9
const COOLDOWN_MAX := 1.9
const COMBO_CHANCE := 0.55
const COMBO_DELAY := 0.15
## His punches are a bit softer than the player's (Fists.MOVES): 6 and 10.
const DAMAGE_SCALE := 0.75
const STAGGER_TIME := 0.45
const KNOCKBACK := 2.4
const KNOCKBACK_DECAY := 8.0
## After this many hits close together he ignores stagger for ARMOR_TIME.
const HITS_TO_ARMOR := 2
const HIT_MEMORY := 2.0
const ARMOR_TIME := 1.4
## When he sees a punch coming and isn't busy, he may slip back out of reach.
const DODGE_CHANCE := 0.35
const DODGE_SPEED := 3.6
## He won't chase further than this from home.
const LEASH := 16.0
## How long he stays down before he can be back in his corner (when the player
## is out of sight, at least RESET_DISTANCE away).
const DOWN_TIME := 45.0
const RESET_DISTANCE := 18.0
## What's in his pockets.
const LOOT := {"scrap": 2, "canned_food": 1}
const BODY_DESCRIPTION := "A Kronos Kings enforcer, face down in his own alley. Knuckles split, teeth gone, still warm. Nobody's coming for him."

const AMBUSH_LINES: Array[String] = ["Oi! Pockets. Now.", "Wrong alley, rat.", "Hand it over. All of it."]
const HURT_LINES: Array[String] = ["Argh!", "Lucky...", "That all you got?"]
const ARMOR_LINES: Array[String] = ["Enough!", "My turn."]
const WIN_LINES: Array[String] = ["Should've stayed in the light.", "Thanks for the scraps."]
const GIVE_UP_LINES: Array[String] = ["Yeah, run.", "Don't come back."]

@export var home := Vector3.ZERO
## Which way he faces while lurking (flat, world space).
@export var lurk_facing := Vector3.RIGHT
## World-space box: the player stepping inside it sets him off.
@export var ambush_zone := AABB()
## The alley's centre line (x) and where it meets the service corridor (z):
## he goes round that corner instead of straight at the wall.
@export var alley_x := 0.0
@export var corridor_z := 0.0

var stats: SurvivalStats
var state := State.LURK

var _player: Node3D
var _player_stats: SurvivalStats
var _model: CharacterModel
var _vocals: Vocals
var _fists: Fists
var _rng := RandomNumberGenerator.new()
var _knockback := Vector3.ZERO
var _timer := 0.0
var _cooldown := 0.0
var _windup := -1.0
## Seconds until he asks Fists for the follow-up cross (-1: not going for one).
## Asked too early, Fists forgets the click before the jab can chain.
var _combo_in := -1.0
var _strafe_dir := 1.0
var _strafe_timer := 0.0
var _recent_hits := 0
var _since_hit := INF
var _armor_left := 0.0
var _engaged := false
var _player_was_punching := false
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _body: Corpse


func _ready() -> void:
	_rng.randomize()
	# Enemy layer (see player.gd ENEMY_LAYER): the camera's spring arm ignores it.
	collision_layer = 2
	collision_mask = 1
	stats = SurvivalStats.new()
	stats.name = "Stats"
	stats.has_needs = false
	add_child(stats)
	stats.health = MAX_HEALTH
	stats.died.connect(_on_died)

	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	var collision := CollisionShape3D.new()
	collision.name = "Collision"
	collision.shape = capsule
	collision.position.y = 0.9
	add_child(collision)

	_model = CharacterModel.new()
	_model.name = "Model"
	_model.model_path = "res://assets/characters/player.glb"
	_model.extra_clips_path = "res://assets/characters/player_combat.glb"
	add_child(_model)
	ThugLook.apply(_model)
	_model.snap_facing(lurk_facing)
	_build_body()

	_fists = Fists.new()
	_fists.name = "Fists"
	add_child(_fists)
	_fists.bind(self, stats, _model)
	_fists.damage_scale = DAMAGE_SCALE

	var footsteps := Footsteps.new()
	footsteps.name = "Footsteps"
	add_child(footsteps)
	footsteps.bind(self, _model, 1.0)
	_vocals = Vocals.new()
	_vocals.name = "Vocals"
	_vocals.pitch = VOICE_PITCH
	add_child(_vocals)


## What's left of him once he's down: pockets and clothes to go through.
func _build_body() -> void:
	_body = Corpse.new()
	_body.name = "Body"
	_body.display_name = DISPLAY_NAME
	_body.description = BODY_DESCRIPTION
	_body.model_path = _model.model_path
	_body.model = _model
	_body.look = func(model: Node3D, worn: Equipment) -> void:
		ThugLook.apply(model)
		ThugLook.show_worn(model, worn)
	add_child(_body)
	_body.equipment.changed.connect(func() -> void: ThugLook.show_worn(_model, _body.equipment))
	_dress()


## Fills his pockets and puts his clothes back on.
func _dress() -> void:
	_body.active = false
	_body.searched = false
	_body.contents = LOOT.duplicate()
	_body.equipment.clear()
	for slot: String in ThugLook.OUTFIT:
		_body.equipment.wear(slot, ThugLook.OUTFIT[slot])


func bind(player: Node3D, player_stats: SurvivalStats) -> void:
	_player = player
	_player_stats = player_stats
	_player_was_punching = false


func is_engaged() -> bool:
	return _engaged


## Called by Fists when the player's punch lands.
func take_hit(damage: float, _attacker: Node3D, direction: Vector3) -> void:
	if state == State.DOWN:
		return
	stats.damage(damage)
	CombatText.popup(self, "%d" % roundi(damage), Color(1.0, 0.85, 0.4))
	health_changed.emit(stats.health, MAX_HEALTH)
	if stats.dead:
		return  # _on_died takes it from here.
	_vocals.hurt()
	if state in [State.LURK, State.RETURN, State.AMBUSH]:
		_engage()
	_recent_hits = _recent_hits + 1 if _since_hit < HIT_MEMORY else 1
	_since_hit = 0.0
	if _armor_left > 0.0:
		return  # Shrugs it off.
	direction.y = 0.0
	_knockback = direction.normalized() * KNOCKBACK * damage / 10.0
	_fists.cancel()
	_windup = -1.0
	_combo_in = -1.0
	_model.play_action("hit")
	state = State.STAGGER
	_timer = STAGGER_TIME
	if _recent_hits >= HITS_TO_ARMOR:
		# Had enough of being pushed around: soak the next few and hit back.
		_armor_left = STAGGER_TIME + ARMOR_TIME
		_recent_hits = 0
		_cooldown = 0.0
		_say(ARMOR_LINES)
	elif _rng.randf() < 0.25:
		_say(HURT_LINES)


func _physics_process(delta: float) -> void:
	# Keeps his eyes on the player once he's after them.
	if _engaged and state != State.DOWN and _player != null:
		_model.look_at_point(_player.global_position + Vector3.UP * 1.6)
	else:
		_model.look_ahead()
	if state == State.DOWN:
		_down(delta)  # Lies where he fell: no collision, so no physics either.
		return
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = 0.0
	_since_hit += delta
	_armor_left = maxf(_armor_left - delta, 0.0)
	_cooldown = maxf(_cooldown - delta, 0.0)
	var wanted := Vector3.ZERO
	match state:
		State.LURK:
			wanted = _lurk()
		State.AMBUSH:
			wanted = _ambush(delta)
		State.FIGHT:
			wanted = _fight(delta)
		State.STAGGER:
			_timer -= delta
			if _timer <= 0.0:
				state = State.FIGHT
		State.RETURN:
			wanted = _return_home()
	var speed := wanted.length()
	var accel := ACCELERATION * maxf(speed, WALK_SPEED) * delta
	velocity.x = move_toward(velocity.x, wanted.x, accel)
	velocity.z = move_toward(velocity.z, wanted.z, accel)
	velocity += _knockback
	move_and_slide()
	velocity -= _knockback
	_knockback = _knockback.move_toward(Vector3.ZERO, KNOCKBACK_DECAY * delta)
	_model.update_locomotion(Vector2(velocity.x, velocity.z).length(), is_on_floor(), RUN_CLIP_SPEED, velocity.y)


func _lurk() -> Vector3:
	if _player_alive() and ambush_zone.has_point(_player.global_position):
		_engage()
		state = State.AMBUSH
		_say(AMBUSH_LINES)
	return Vector3.ZERO


func _ambush(delta: float) -> Vector3:
	if not _check_chase():
		return Vector3.ZERO
	var to_player := _flat(_player.global_position - global_position)
	if to_player.length() <= PUNCH_RANGE + 0.3:
		state = State.FIGHT
		_cooldown = 0.25  # A beat to square up before the first swing.
		return Vector3.ZERO
	var heading := _steer_towards(_player.global_position)
	_model.face_direction(heading, delta)
	return heading * RUN_SPEED


func _fight(delta: float) -> Vector3:
	if not _check_chase():
		return Vector3.ZERO
	var to_player := _flat(_player.global_position - global_position)
	var distance := to_player.length()
	var facing := to_player.normalized()
	if not _fists.is_swinging():
		_model.face_direction(facing, delta)

	_watch_for_punches(facing, distance)
	# Swinging: keep at it, and queue the follow-up cross if he's going for one.
	if _fists.is_swinging():
		if _combo_in >= 0.0:
			_combo_in -= delta
			if _combo_in < 0.0:
				_fists.punch(facing)
		return facing * 0.3
	# Winding up: plant the feet, then let fly.
	if _windup >= 0.0:
		_windup -= delta
		if _windup < 0.0:
			if _fists.punch(facing):
				_combo_in = COMBO_DELAY if _rng.randf() < COMBO_CHANCE else -1.0
			_cooldown = _rng.randf_range(COOLDOWN_MIN, COOLDOWN_MAX)
		return Vector3.ZERO
	# Out of reach: close in.
	if distance > PUNCH_RANGE + 0.6:
		var heading := _steer_towards(_player.global_position)
		return heading * (RUN_SPEED if distance > 4.0 else WALK_SPEED * 1.3)
	if distance > PUNCH_RANGE:
		return facing * WALK_SPEED
	if _cooldown <= 0.0:
		_windup = WINDUP
		return Vector3.ZERO
	# Waiting for an opening: back off if crowded, otherwise circle.
	if distance < TOO_CLOSE:
		return -facing * WALK_SPEED
	_strafe_timer -= delta
	if _strafe_timer <= 0.0:
		_strafe_timer = _rng.randf_range(0.6, 1.4)
		_strafe_dir = [-1.0, 0.0, 1.0][_rng.randi_range(0, 2)]
	return facing.cross(Vector3.UP) * _strafe_dir * STRAFE_SPEED


## Reads the player's swing as it starts: if he's free and close, sometimes
## sways back out of reach (a shove backwards through _knockback).
func _watch_for_punches(facing: Vector3, distance: float) -> void:
	var punching: bool = _player.has_method("is_punching") and _player.is_punching()
	if punching and not _player_was_punching and distance < PUNCH_RANGE + 0.5:
		if not _fists.is_swinging() and _windup < 0.0 and _rng.randf() < DODGE_CHANCE:
			_knockback = -facing * DODGE_SPEED
			_cooldown = minf(_cooldown, 0.3)  # And comes straight back in.
	_player_was_punching = punching


func _return_home() -> Vector3:
	if _player_alive() and ambush_zone.has_point(_player.global_position):
		_engage()
		state = State.AMBUSH
		return Vector3.ZERO
	var to_home := _flat(home - global_position)
	if to_home.length() < 0.3:
		state = State.LURK
		_model.snap_facing(lurk_facing)
		return Vector3.ZERO
	var heading := _steer_towards(home)
	_model.face_direction(heading, get_physics_process_delta_time())
	return heading * WALK_SPEED


func _down(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0 or _player == null:
		return
	if _flat(_player.global_position - global_position).length() > RESET_DISTANCE and _flat(_player.global_position - home).length() > RESET_DISTANCE:
		_reset()


## True if the fight is still on. Otherwise ends it and heads home.
func _check_chase() -> bool:
	if not _player_alive():
		if _player_stats and _player_stats.dead:
			_say(WIN_LINES)
		_disengage()
		return false
	if _flat(_player.global_position - home).length() > LEASH:
		_say(GIVE_UP_LINES)
		_disengage()
		return false
	return true


func _engage() -> void:
	if not _engaged:
		_engaged = true
		engaged_changed.emit(true)
		health_changed.emit(stats.health, MAX_HEALTH)


func _disengage() -> void:
	state = State.RETURN
	_windup = -1.0
	_combo_in = -1.0
	_fists.cancel()
	if _engaged:
		_engaged = false
		engaged_changed.emit(false)
	# Back home, he patches himself up.
	if not stats.dead:
		stats.health = MAX_HEALTH
		health_changed.emit(stats.health, MAX_HEALTH)


func _on_died() -> void:
	state = State.DOWN
	_timer = DOWN_TIME
	_fists.cancel()
	_windup = -1.0
	_combo_in = -1.0
	$Collision.set_deferred("disabled", true)
	_model.play_action("death")
	_vocals.death()
	CombatText.popup(self, "KO", Color(1.0, 0.3, 0.2), 1.5)
	_body.active = true
	defeated.emit()
	if _engaged:
		_engaged = false
		engaged_changed.emit(false)


## Back in his corner, fresh, as if it never happened.
func _reset() -> void:
	_dress()
	stats.reset()
	stats.health = MAX_HEALTH
	$Collision.disabled = false
	global_position = home
	velocity = Vector3.ZERO
	_knockback = Vector3.ZERO
	_recent_hits = 0
	_armor_left = 0.0
	state = State.LURK
	_model.snap_facing(lurk_facing)
	_model.update_locomotion(0.0, true, RUN_CLIP_SPEED)
	health_changed.emit(stats.health, MAX_HEALTH)


## Direction to walk to reach `target`, going via the alley's end when one of
## them is in the corridor and the other isn't, so he turns the corner instead
## of grinding along the wall.
func _steer_towards(target: Vector3) -> Vector3:
	var me := global_position
	var aim := target
	var mine_in_corridor := me.z > corridor_z
	var theirs_in_corridor := target.z > corridor_z
	if mine_in_corridor != theirs_in_corridor and absf(me.x - alley_x) > 0.6:
		aim = Vector3(alley_x, me.y, corridor_z + (1.2 if mine_in_corridor else -0.8))
	var direction := _flat(aim - me)
	return direction.normalized() if direction.length_squared() > 0.0001 else Vector3.ZERO


func _player_alive() -> bool:
	return _player != null and _player_stats != null and not _player_stats.dead


func _say(lines: Array[String]) -> void:
	CombatText.say(self, lines[_rng.randi_range(0, lines.size() - 1)])


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
