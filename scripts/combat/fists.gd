class_name Fists
extends Node3D
## Bare-handed fighting for a character: punches that chain into a combo, each
## costing stamina, with the hit landing partway through the swing.
## With a melee weapon in hand (arm(), see Weapons) the same combo swings the
## weapon's own pair of moves instead.
##
## Add as a child of a CharacterBody3D and call bind() with its stats and
## model. Anything the punch reaches that has
## `take_hit(damage: float, attacker: Node3D, direction: Vector3)` gets hit,
## such as TrainingDummy (and later NPCs).

signal swung(move: String)
signal landed(target: Node3D, damage: float)

## Per move: damage (before what it's worth where it lands, see HitZones: most
## of these are for the head), stamina cost, when it connects (seconds into the clip),
## when the next one may start, and the whole swing's length, all in clip time
## (real time is divided by PLAYBACK); then what does the hitting, how far
## ahead of the hips it gets (m), and where it's meant for (AIMS). The clips
## are motion capture; tools/character/fight_clips.py prints the timings.
const MOVES := {
	"punch_jab": {"damage": 6.5, "stamina": 7.0, "impact": 0.17, "chain": 0.35, "length": 0.7, "limb": "hand_l", "ahead": 0.99, "aim": "face"},
	"punch_cross": {"damage": 10.5, "stamina": 11.0, "impact": 0.23, "chain": 0.47, "length": 0.87, "limb": "hand_r", "ahead": 1.04, "aim": "face"},
	"punch_hook": {"damage": 9.5, "stamina": 10.0, "impact": 0.27, "chain": 0.5, "length": 0.83, "limb": "hand_l", "ahead": 0.87, "aim": "cheek_l"},
	"punch_haymaker": {"damage": 10.5, "stamina": 11.0, "impact": 0.37, "chain": 0.67, "length": 1.03, "limb": "hand_r", "ahead": 0.89, "aim": "cheek_r"},
	"punch_uppercut": {"damage": 11.0, "stamina": 13.0, "impact": 0.27, "chain": 0.55, "length": 0.9, "limb": "hand_r", "ahead": 0.68, "aim": "chin"},
	"punch_body": {"damage": 9.0, "stamina": 9.0, "impact": 0.27, "chain": 0.5, "length": 0.83, "limb": "hand_l", "ahead": 0.83, "aim": "ribs"},
	"punch_body_cross": {"damage": 10.0, "stamina": 10.0, "impact": 0.33, "chain": 0.55, "length": 0.9, "limb": "hand_r", "ahead": 0.99, "aim": "ribs"},
	"kick_front": {"damage": 14.0, "stamina": 14.0, "impact": 0.3, "chain": 0.7, "length": 1.0, "limb": "foot_l", "ahead": 1.28, "aim": "chest", "reach": 1.1},
}
## The order they come in; a fresh combo takes one of these at random.
const COMBOS: Array[Array] = [
	["punch_jab", "punch_cross", "punch_hook", "punch_uppercut"],
	["punch_jab", "punch_cross", "punch_body", "punch_haymaker"],
	["punch_jab", "punch_body_cross", "punch_hook", "punch_cross"],
]
const COMBO: Array[String] = ["punch_jab", "punch_cross", "punch_hook", "punch_uppercut"]
## Blows at least this hard sound it.
const HEAVY := 9.5
## A little quicker than they were thrown for the camera.
const PLAYBACK := 1.1
## Where a blow is meant for: a bone of the other body, how far from it towards
## the one throwing it, to that one's left, and up (m).
const AIMS := {
	"face": ["head", 0.11, 0.0, 0.05], "cheek_l": ["head", 0.06, 0.07, 0.05], "cheek_r": ["head", 0.06, -0.07, 0.05],
	"chin": ["head", 0.08, 0.0, -0.02], "ribs": ["spine_02", 0.14, 0.0, 0.05], "chest": ["spine_03", 0.16, 0.0, 0.0],
}
## Somebody this close (m) and roughly ahead (radians) is who a blow is for:
## it steps in on them, or gives ground, as far as it takes to land (m/s, in
## and back), but never right up against them.
const NOTICE := 2.1
const NOTICE_ANGLE := 0.7
const STEP_IN := 3.2
const STEP_BACK := 1.0
const NEAREST := 0.62
## How long the fists stay up after a swing or a knock (s).
const WARY_TIME := 4.0
## How long after a swing a click still continues the combo.
const COMBO_WINDOW := 0.35
## A click this long before a swing can chain is remembered.
const BUFFER_TIME := 0.25
## The fist's reach: a sphere in front of the chest.
const REACH := 0.75
const HIT_RADIUS := 0.45
const HIT_HEIGHT := 1.35
## A blow that meets nothing up there comes down on anything small and close
## to the floor (marked with SubRat.LOW_TARGET): the sphere's height, its
## reach and its size.
const LOW_HEIGHT := 0.45
const LOW_REACH := 0.9
const LOW_RADIUS := 0.55
## Fists come down on those with all your weight behind them.
const LOW_DAMAGE := 1.25
## A punch thrown with one of those this close (m) and roughly ahead (radians)
## goes after it: it bends down to it (Stoop), keeps turning with it (radians
## a second) and steps in on it until the blow lands, since they never keep
## still for as long as a swing takes.
const LOW_NOTICE := 2.7
const LOW_AIM := 0.9
const LOW_TRACKING := 10.0
## How far out of line (radians) a blow still catches the one it's after.
const LOW_CATCH := 0.8
## The step in, at most (m/s), and how far short of it to stop (m).
const LUNGE_SPEED := 5.0
const LUNGE_STOP := 0.85
const LONG_STOOP := 0.55

## Multiplies every move's damage (enemies hit a little softer than MOVES).
var damage_scale := 1.0
## The weapon in hand (a Weapons id), or "" for bare fists.
var weapon := ""
## How far in front of the chest a blow lands, and how wide it sweeps: longer
## with something in the hand (a King's metal pole).
var reach := REACH
var hit_radius := HIT_RADIUS
## What's in the hand reaches this much further than the fist (m): a King's
## pole. The blow stops that far short, and the arm isn't bent to it.
var held_reach := 0.0
## The combos to pick from: COMBOS, or somebody's own.
var combos: Array[Array] = COMBOS
## Whoever this is stands their own way with a weapon in hand (the player:
## WeaponArms and PlayerMoves), so the bare-handed guard is left out of it.
var weapon_stances := false
## Added to the body's velocity by its owner: the step in on something low.
var lunge := Vector3.ZERO

## Somebody his blows go round: whoever he's fighting alongside.
var spare: Node3D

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
var _combo: Array[String] = COMBO.duplicate()
var _playback := PLAYBACK
## Per move: the player for its whoosh, and for its blow landing.
var _swing_sounds := {}
var _stoop: Stoop
## The low thing this swing is after, or null.
var _quarry: SubRat
var _hit_sounds := {}
## Keeps the fists up between swings, for as long as there's a fight on.
var wary := false
var _wary_left := 0.0
## Who this swing is for (somebody upright), or null, and their skeleton.
var _mark: Node3D
var _mark_skeleton: Skeleton3D
var _reacher: StrikeReach


func bind(body: CharacterBody3D, stats: SurvivalStats, model: CharacterModel) -> void:
	_body = body
	_stats = stats
	_model = model
	_model.enable_guard()
	var skeleton := _model.get_skeleton()
	if skeleton:
		_reacher = StrikeReach.new()
		_reacher.name = "StrikeReach"
		_reacher.active = false
		skeleton.add_child(_reacher)
	_make_sounds("")


## Takes up a melee weapon (a Weapons id), or goes back to bare fists with
## "". Its clips are loaded onto the model the first time.
func arm(weapon_id: String) -> void:
	if not Weapons.is_weapon(weapon_id):
		weapon_id = ""
	if weapon_id == weapon:
		return
	cancel()
	_wary_left = 0.0
	weapon = weapon_id
	if weapon == "":
		_moves = MOVES
		_combo = COMBO.duplicate()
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
		var hit := CombatSounds.hit(_moves[move]["damage"] >= HEAVY) if kind == "" else CombatSounds.weapon_hit(kind)
		_hit_sounds[move] = _make_player(hit, -1.0)


## True while a punch is being thrown: movement slows and the body keeps facing
## the punch.
func is_swinging() -> bool:
	return _move != ""


## The move being thrown ("" for none), and how far into its clip (s).
func move_name() -> String:
	return _move


func move_time() -> float:
	return _time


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


## Seconds until the next punch of the combo can start; 0 if one's not under
## way, and INF once one's been asked for.
func chains_in() -> float:
	if _move == "":
		return 0.0
	return INF if _buffered > 0.0 else maxf((float(_moves[_move]["chain"]) - _time) / _playback, 0.0)


## Puts the fists up for a while.
func put_up() -> void:
	_wary_left = WARY_TIME


func cancel() -> void:
	if _reacher:
		_reacher.stop()
	if _move != "":
		put_up()
	_mark = null
	_move = ""
	_buffered = -1.0
	_combo_index = 0
	_quarry = null
	lunge = Vector3.ZERO


func _physics_process(delta: float) -> void:
	if _body == null:
		return
	_wary_left -= delta
	_model.fighting = (wary or _wary_left > 0.0 or _move != "") and not _stats.dead and not _holds_gun() and not (weapon_stances and weapon != "")
	if _buffered > 0.0:
		_buffered -= delta
	if _move == "":
		_idle_time += delta
		if _stoop:
			_stoop.goal = 0.0
		return
	var move: Dictionary = _moves[_move]
	_time += delta * _playback
	_track_low(delta)
	_close_in(delta)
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
	if _move == "" and (_idle_time > COMBO_WINDOW or opener != ""):
		_combo_index = 0
		if weapon == "":
			_combo.assign(combos.pick_random())
	var next: String = _combo[_combo_index % _combo.size()]
	if opener != "" and _move == "" and _moves.has(opener):
		next = opener
	if not _stats.use_stamina(_moves[next]["stamina"]):
		return false
	_combo_index += 1
	_move = next
	_time = 0.0
	_impact_done = false
	put_up()
	_aim_low()
	_pick_mark()
	_model.snap_facing(_forward)
	_model.play_action(next, _playback)
	(_swing_sounds[next] as AudioStreamPlayer3D).play()
	swung.emit(next)
	return true


## Somebody upright to land this one on: the nearest roughly ahead. Turns to
## them.
func _pick_mark() -> void:
	_mark = null
	_mark_skeleton = null
	if weapon != "" or _quarry != null:
		return
	var params := PhysicsShapeQueryParameters3D.new()
	_hit_shape.radius = NOTICE
	params.shape = _hit_shape
	params.transform = Transform3D(Basis.IDENTITY, _body.global_position + Vector3.UP * HIT_HEIGHT)
	params.exclude = [_body.get_rid()]
	var nearest := NOTICE
	for result in _body.get_world_3d().direct_space_state.intersect_shape(params, 32):
		var target := result["collider"] as Node3D
		if target == null or target == spare or not target is CharacterBody3D or not target.has_method("take_hit") or target.has_meta(SubRat.LOW_TARGET) or Reactions.is_floored(target):
			continue
		var away := target.global_position - _body.global_position
		away.y = 0.0
		if away.length() < nearest and away.length() > 0.05 and _forward.angle_to(away) < NOTICE_ANGLE:
			nearest = away.length()
			_mark = target
	if _mark == null:
		return
	_mark_skeleton = _skeleton_of(_mark)
	_forward = _flat_to(_mark).normalized()
	if _reacher and _mark_skeleton and held_reach <= 0.0:
		_reacher.point = _aim_point()
		_reacher.start(_moves[_move]["limb"], float(_moves[_move]["impact"]) / _playback)


## Steps in on them (or back off them) so the blow comes to full stretch just
## where they are, and keeps it aimed at them till it lands.
func _close_in(delta: float) -> void:
	if _impact_done or not is_instance_valid(_mark):
		return
	var gap := _flat_to(_mark).length()
	var reached: float = float(_moves[_move]["ahead"]) * _model.scale.z + held_reach
	var off := gap - reached
	if _mark_skeleton:
		var point := _aim_point()
		if _reacher:
			_reacher.point = point
		off = (point - _body.global_position).dot(_forward) - reached
	off = maxf(off, NEAREST - gap) if off < 0.0 else minf(off, gap - NEAREST)
	var left := maxf((float(_moves[_move]["impact"]) - _time) / _playback, delta)
	lunge = _forward * clampf(off / left, -STEP_BACK, STEP_IN)


func _aim_point() -> Vector3:
	return aim_point(_mark_skeleton, _moves[_move]["aim"], _forward)


## Where on somebody's body (one of AIMS) a blow coming along `forward` lands.
static func aim_point(target: Skeleton3D, place: String, forward: Vector3) -> Vector3:
	var aim: Array = AIMS[place]
	var size := target.global_basis.get_scale().y
	var at := target.global_transform * target.get_bone_global_pose(target.find_bone(aim[0])).origin
	var left := Vector3.UP.cross(forward)
	return at + (-forward * float(aim[1]) + left * float(aim[2]) + Vector3.UP * float(aim[3])) * size


func _flat_to(target: Node3D) -> Vector3:
	var away := target.global_position - _body.global_position
	away.y = 0.0
	return away


static func _skeleton_of(who: Node3D) -> Skeleton3D:
	for child in who.get_children():
		if child is CharacterModel:
			var skeleton := (child as CharacterModel).get_skeleton()
			return skeleton if skeleton and skeleton.find_bone("head") >= 0 and skeleton.find_bone("spine_02") >= 0 else null
	return null


## The player with a gun up keeps it up.
func _holds_gun() -> bool:
	var gun := _body.get("gun") as Gun
	return gun != null and gun.gun != ""


## Something low in front: turns the punch to it and bends down to it.
func _aim_low() -> void:
	_quarry = null
	if _someone_ahead():
		if _stoop:
			_stoop.goal = 0.0
		return
	var nearest := Vector3.ZERO
	var nearest_distance := LOW_NOTICE
	for node in get_tree().get_nodes_in_group(SubRat.GROUP):
		var rat := node as SubRat
		if rat == null or rat == _body or rat.is_dead():
			continue
		var to_rat := rat.global_position - _body.global_position
		if absf(to_rat.y) > 1.0:
			continue
		to_rat.y = 0.0
		if to_rat.length() < nearest_distance and _forward.angle_to(to_rat) < LOW_AIM:
			nearest = to_rat
			nearest_distance = to_rat.length()
			_quarry = rat
	if nearest == Vector3.ZERO:
		if _stoop:
			_stoop.goal = 0.0
		return
	_forward = nearest.normalized()
	if _stoop == null:
		var skeleton := _model.get_skeleton()
		if skeleton == null:
			return
		_stoop = Stoop.new()
		_stoop.name = "Stoop"
		_stoop.character = _model
		skeleton.add_child(_stoop)
	# A long weapon gets there without bending so far.
	var move_reach: float = _moves[_move].get("reach", reach)
	_stoop.goal = clampf(remap(move_reach, 1.0, 1.15, 1.0, LONG_STOOP), LONG_STOOP, 1.0)


## Somebody upright already within the blow's reach: it's meant for them.
func _someone_ahead() -> bool:
	var params := PhysicsShapeQueryParameters3D.new()
	_hit_shape.radius = _moves[_move].get("radius", hit_radius)
	params.shape = _hit_shape
	params.transform = Transform3D(Basis.IDENTITY, _body.global_position + Vector3.UP * HIT_HEIGHT + _forward * float(_moves[_move].get("reach", reach)))
	params.exclude = [_body.get_rid()]
	for result in _body.get_world_3d().direct_space_state.intersect_shape(params, 32):
		var target := result["collider"] as Node3D
		if target and target.has_method("take_hit") and not target.has_meta(SubRat.LOW_TARGET):
			return true
	return false


## Stays on the low thing it's after through the wind-up, and steps in on it.
func _track_low(delta: float) -> void:
	lunge = Vector3.ZERO
	if _impact_done or not is_instance_valid(_quarry) or _quarry.is_dead():
		return
	var to_rat := _to_quarry()
	if to_rat.length() < 0.05:
		return
	var off := _forward.signed_angle_to(to_rat, Vector3.UP)
	_forward = _forward.rotated(Vector3.UP, clampf(off, -LOW_TRACKING * delta, LOW_TRACKING * delta)).normalized()
	_model.snap_facing(_forward)
	if to_rat.length() > LUNGE_STOP and to_rat.length() < LOW_NOTICE + 0.5:
		lunge = to_rat.normalized() * minf(LUNGE_SPEED, (to_rat.length() - LUNGE_STOP) / delta)


func _to_quarry() -> Vector3:
	var to_rat := _quarry.global_position - _body.global_position
	to_rat.y = 0.0
	return to_rat


## Hits the low thing it's after if it's within the blow's reach, wherever in
## the swing's arc it has got to, unless there's a wall in the way.
func _catch_quarry(damage: float, move_reach: float, radius: float) -> bool:
	if not is_instance_valid(_quarry) or _quarry.is_dead():
		return false
	var to_rat := _to_quarry()
	if to_rat.length() > maxf(move_reach, LOW_REACH) + maxf(radius, LOW_RADIUS) + SubRat.RADIUS:
		return false
	if absf(_quarry.global_position.y - _body.global_position.y) > 1.2 or (to_rat.length() > 0.5 and _forward.angle_to(to_rat) > LOW_CATCH):
		return false
	if not _clear_down_to(_quarry):
		return false
	Wounds.strike(_quarry, damage, _body, _forward, "", _quarry.global_position + Vector3.UP * 0.15)
	landed.emit(_quarry, damage)
	return true


## No wall between the shoulder and something low.
func _clear_down_to(target: Node3D) -> bool:
	var query := PhysicsRayQueryParameters3D.create(_body.global_position + Vector3.UP * HIT_HEIGHT, target.global_position + Vector3.UP * SubRat.RADIUS, 1, [_body.get_rid()])
	return _body.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _land_hit(damage: float, move_reach: float, radius: float) -> void:
	var move := _move  # A knockout can call the swing off as it lands.
	var low_damage := damage * (LOW_DAMAGE if weapon == "" else 1.0)
	var caught := _catch_quarry(low_damage, move_reach, radius)
	var struck := caught or _strike(damage, HIT_HEIGHT, move_reach, radius, false)
	if caught or not struck:
		# A wide swing takes in any others down there with it.
		struck = _strike(low_damage, LOW_HEIGHT, maxf(move_reach, LOW_REACH), maxf(radius, LOW_RADIUS), true, _quarry if caught else null) or struck
	if struck:
		(_hit_sounds[move] as AudioStreamPlayer3D).play()


## Hits everything in a sphere `out` in front at `height`; only the small
## things down there if `low`, and not `already`, which has had its share.
## True if it met anything.
func _strike(damage: float, height: float, out: float, radius: float, low: bool, already: Node3D = null) -> bool:
	var space := _body.get_world_3d().direct_space_state
	var params := PhysicsShapeQueryParameters3D.new()
	_hit_shape.radius = radius
	params.shape = _hit_shape
	params.transform = Transform3D(Basis.IDENTITY, _body.global_position + Vector3.UP * height + _forward * out)
	params.exclude = [_body.get_rid()]
	var struck := false
	for result in space.intersect_shape(params, 32):
		var target := result["collider"] as Node3D
		if target and target != already and target != spare and target.has_method("take_hit") and (not low or (target.has_meta(SubRat.LOW_TARGET) and _clear_down_to(target))):
			if target.has_method("is_evading") and target.call("is_evading"):
				target.call("slip", _body)
				continue
			# A guard makes its own sound.
			var guarded: bool = target.has_method("guards_against") and target.call("guards_against", _body, _forward)
			var at := _contact()
			var zones := {}
			if weapon == "" and target == _mark and _mark_skeleton:
				# A fist goes where it was meant to, past their arms.
				at = _aim_point()
				var zone := HitZones.at_point(target, at, _forward, false)
				if zone == HitZones.FACE and _moves[_move]["aim"] == "chin":
					zone = HitZones.JAW  # However far they've tucked it in.
				zones[zone] = damage
			Wounds.strike(target, damage, _body, _forward, "", at, zones)
			landed.emit(target, damage)
			struck = struck or not guarded
	return struck


## Where the blow gets to: whichever fist (or foot) is furthest out in front,
## or what's in the right hand, a little short of its reach.
func _contact() -> Vector3:
	var middle := _body.global_position + Vector3.UP * HIT_HEIGHT + _forward * float(_moves.get(_move, {}).get("reach", reach))
	var skeleton := _model.get_skeleton()
	if skeleton == null:
		return middle
	var best := middle
	var furthest := 0.15
	for bone_name: String in ["hand_r"] if weapon != "" else ["hand_l", "hand_r", "ball_l", "ball_r"]:
		var bone := skeleton.find_bone(bone_name)
		if bone == -1:
			continue
		var at := skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin
		var out := (at - _body.global_position).dot(_forward)
		# A foot on the floor isn't kicking.
		if out > furthest and at.y > _body.global_position.y + 0.6:
			furthest = out
			best = at
	if weapon != "":
		# Anywhere the end of it might come down.
		best = middle.lerp(best, 0.35) + Vector3(randf_range(-0.16, 0.16), randf_range(-0.22, 0.32), randf_range(-0.16, 0.16))
	return best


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
