class_name Fists
extends Node3D
## Bare-handed fighting for a character: a jab and a cross that chain into a
## combo, each costing stamina, with the hit landing partway through the swing.
## With a melee weapon in hand (arm(), see Weapons) the same combo swings the
## weapon's own pair of moves instead.
##
## Add as a child of a CharacterBody3D and call bind() with its stats and
## model. Anything the punch reaches that has
## `take_hit(damage: float, attacker: Node3D, direction: Vector3)` gets hit,
## such as TrainingDummy (and later NPCs).

signal swung(move: String)
signal landed(target: Node3D, damage: float)

## Per move: damage, stamina cost, when the fist connects (seconds into the
## clip), when the next punch may start, and the whole swing's length, all in
## clip time (real time is divided by PLAYBACK). Timings are read off the
## retargeted Quaternius clips Punch_Jab and Punch_Cross: the arm is fully out
## at frames 7 and 9.
const MOVES := {
	"punch_jab": {"damage": 8.0, "stamina": 7.0, "impact": 0.2, "chain": 0.4, "length": 0.87},
	"punch_cross": {"damage": 13.0, "stamina": 11.0, "impact": 0.27, "chain": 0.5, "length": 1.0},
}
const COMBO: Array[String] = ["punch_jab", "punch_cross"]
## The clips are a little slow for a scrap; play them faster.
const PLAYBACK := 1.25
## How long after a swing a click still continues the combo.
const COMBO_WINDOW := 0.35
## A click this long before a swing can chain is remembered.
const BUFFER_TIME := 0.25
## The fist's reach: a sphere in front of the chest.
const REACH := 0.75
const HIT_RADIUS := 0.45
const HIT_HEIGHT := 1.35

## Multiplies every move's damage (enemies hit a little softer than MOVES).
var damage_scale := 1.0
## The weapon in hand (a Weapons id), or "" for bare fists.
var weapon := ""
## How far in front of the chest a blow lands, and how wide it sweeps: longer
## with something in the hand (a King's metal pole).
var reach := REACH
var hit_radius := HIT_RADIUS

var _body: CharacterBody3D
var _stats: SurvivalStats
var _model: CharacterModel
var _hit_shape := SphereShape3D.new()
var _move := ""
var _time := 0.0
var _impact_done := false
var _combo_index := 0
## Time since the last swing finished.
var _idle_time := INF
var _buffered := -1.0
var _forward := Vector3.FORWARD
## The moves in use: MOVES and COMBO bare-handed, else the weapon's.
var _moves: Dictionary = MOVES
var _combo: Array[String] = COMBO
var _playback := PLAYBACK
## Per move: the player for its whoosh, and for its blow landing.
var _swing_sounds := {}
var _hit_sounds := {}


func bind(body: CharacterBody3D, stats: SurvivalStats, model: CharacterModel) -> void:
	_body = body
	_stats = stats
	_model = model
	_make_sounds("")


## Takes up a melee weapon (a Weapons id), or goes back to bare fists with
## "". Its clips are loaded onto the model the first time.
func arm(weapon_id: String) -> void:
	if not Weapons.is_weapon(weapon_id):
		weapon_id = ""
	if weapon_id == weapon:
		return
	cancel()
	weapon = weapon_id
	if weapon == "":
		_moves = MOVES
		_combo = COMBO
		_playback = PLAYBACK
	else:
		var def: Dictionary = Weapons.DEFS[weapon]
		_moves = def["moves"]
		_combo = Weapons.combo(weapon)
		_playback = def["playback"]
		if _model and not _model.has_action(_combo[0]):
			_model.add_clip_library(Weapons.CLIPS_PATH, Weapons.CLIP_LIBRARY)
			for move in _combo:
				_model.add_action(move, [move.to_lower()], false, true)
	_make_sounds(weapon)


## Builds the whoosh and blow players for the moves in use.
func _make_sounds(weapon_id: String) -> void:
	for players: Dictionary in [_swing_sounds, _hit_sounds]:
		for player: Node in players.values():
			player.queue_free()
		players.clear()
	var kind: String = Weapons.DEFS[weapon_id]["sound"] if weapon_id != "" else ""
	for move: String in _moves:
		# The whoosh peaks as the fist (or the weapon) reaches full stretch.
		var peak: float = _moves[move]["impact"] / _playback
		var swing := CombatSounds.swing(peak) if kind == "" else CombatSounds.weapon_swing(peak, kind)
		_swing_sounds[move] = _make_player(swing, -9.0 if kind == "" else -7.0)
		var hit := CombatSounds.hit(move == "punch_cross") if kind == "" else CombatSounds.weapon_hit(kind)
		_hit_sounds[move] = _make_player(hit, -1.0)


## True while a punch is being thrown: movement slows and the body keeps facing
## the punch.
func is_swinging() -> bool:
	return _move != ""


## Asks for a punch towards `forward` (flat, world space). Starts it now if
## possible, or remembers it for a moment if a swing is already under way.
## Returns false if there isn't the stamina for it. `opener` starts a fresh
## combo with that move instead of the jab (an enemy's haymaker).
func punch(forward: Vector3, opener := "") -> bool:
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		return false
	_forward = forward.normalized()
	if _move != "":
		_buffered = BUFFER_TIME
		return true
	return _start(opener)


func cancel() -> void:
	_move = ""
	_buffered = -1.0
	_combo_index = 0


func _physics_process(delta: float) -> void:
	if _body == null:
		return
	if _buffered > 0.0:
		_buffered -= delta
	if _move == "":
		_idle_time += delta
		return
	var move: Dictionary = _moves[_move]
	_time += delta * _playback
	if not _impact_done and _time >= move["impact"]:
		_impact_done = true
		_land_hit(move["damage"] * damage_scale * _stats.strength_scale(), move.get("reach", reach), move.get("radius", hit_radius))
	if _time >= move["chain"] and _buffered > 0.0:
		_buffered = -1.0
		_start()
	elif _time >= move["length"]:
		_move = ""
		_idle_time = 0.0


func _start(opener := "") -> bool:
	if _stats.dead or not _body.is_on_floor():
		return false
	if _move == "" and _idle_time > COMBO_WINDOW:
		_combo_index = 0
	if opener != "" and _move == "":
		_combo_index = maxi(_combo.find(opener), 0)
	var next: String = _combo[_combo_index % _combo.size()]
	if not _stats.use_stamina(_moves[next]["stamina"]):
		return false
	_combo_index += 1
	_move = next
	_time = 0.0
	_impact_done = false
	_model.snap_facing(_forward)
	_model.play_action(next, _playback)
	(_swing_sounds[next] as AudioStreamPlayer3D).play()
	swung.emit(next)
	return true


func _land_hit(damage: float, move_reach: float, radius: float) -> void:
	var space := _body.get_world_3d().direct_space_state
	var params := PhysicsShapeQueryParameters3D.new()
	_hit_shape.radius = radius
	params.shape = _hit_shape
	params.transform = Transform3D(Basis.IDENTITY, _body.global_position + Vector3.UP * HIT_HEIGHT + _forward * move_reach)
	params.exclude = [_body.get_rid()]
	var struck := false
	for result in space.intersect_shape(params, 8):
		var target := result["collider"] as Node3D
		if target and target.has_method("take_hit"):
			target.take_hit(damage, _body, _forward)
			landed.emit(target, damage)
			struck = true
	if struck:
		(_hit_sounds[_move] as AudioStreamPlayer3D).play()


func _make_player(stream: AudioStream, volume_db: float) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.volume_db = volume_db
	# Lets a quick second punch overlap the last one's tail instead of cutting it.
	player.max_polyphony = 2
	player.bus = &"SFX"
	player.position.y = HIT_HEIGHT
	add_child(player)
	return player
