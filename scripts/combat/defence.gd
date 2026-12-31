class_name Defence
extends Node3D
## The player's answer to Fists: a guard to hold up, and a dodge.
##
## Blocking takes most of the hurt out of a blow from in front and costs
## stamina by how hard it was; a weapon in the hand turns more of it than
## bare arms. A blow you haven't the breath for breaks the guard. Raise it
## just as the blow lands (PERFECT) and it costs nothing and staggers
## whoever threw it: they get `parried()` called on them.
##
## A dodge is a quick roll that nothing thrown by a fighter can touch for
## most of its length.
##
## Only fighters' blows can be blocked or dodged, not falling masonry or a
## live floor; and a security baton's charge goes straight through a guard,
## so those have to be dodged.

signal blocked(attacker: Node3D)
signal guard_broken(attacker: Node3D)
signal parried(attacker: Node3D)
signal dodged(attacker: Node3D)

## Share of a blow that gets through a guard: bare arms, and a weapon.
const THROUGH_FISTS := 0.3
const THROUGH_WEAPON := 0.15
## Through a guard as it breaks.
const THROUGH_BROKEN := 0.65
## Stamina per point of damage a blocked blow would have done.
const STAMINA_PER_DAMAGE := 1.1
## The arms can't go back up for this long after a break (s).
const BROKEN_TIME := 0.9
## Raised less than this long before the blow (s) is a perfect block, if the
## guard was down for at least FRESH before that: no tapping away at it.
const PERFECT := 0.22
const FRESH := 0.4
## Blows from further round than this get past it (cosine; about 75 degrees).
const FACING := 0.26
## Stamina comes back this much slower behind a guard.
const GUARD_REGEN := 0.35

const DODGE_STAMINA := 16.0
const DODGE_TIME := 0.55
## When in the dodge nothing can touch you (s).
const EVADE := Vector2(0.03, 0.42)
const DODGE_REST := 0.25
## Speed off the mark and at the end (m/s): about 3 m in all.
const DODGE_SPEED := Vector2(7.2, 2.6)
const ROLL_PLAYBACK := 2.0
## Skips the clip's wind-up.
const ROLL_SKIP := 0.12

var is_raised := false

var _stats: SurvivalStats
var _model: CharacterModel
var _fists: Fists
var _pose: GuardPose
var _hands: Array[GripModifier] = []
var _raised_for := 0.0
var _down_for := INF
## This raising can still be a perfect block.
var _fresh := false
var _broken_left := 0.0
var _dodge_time := -1.0
var _dodge_rest := 0.0
var _dodge_direction := Vector3.ZERO
## One "DODGED" a roll, however many blows went over it.
var _told := false
var _thud: AudioStreamPlayer3D
var _rush: AudioStreamPlayer3D


func bind(stats: SurvivalStats, model: CharacterModel, fists: Fists) -> void:
	_stats = stats
	_model = model
	_fists = fists
	_thud = _make_player()
	_rush = _make_player()
	_rush.stream = CombatSounds.swing(0.2)
	_rush.volume_db = -8.0
	_rush.pitch_scale = 0.7
	_model.add_action("roll", ["roll"], false, true)
	var skeleton := _model.get_skeleton()
	if skeleton == null:
		return
	_pose = GuardPose.new()
	_pose.name = "GuardPose"
	_pose.character = _model
	skeleton.add_child(_pose)
	for side: String in ["r", "l"]:
		var hand := GripModifier.new()
		hand.name = "GuardFist_" + side
		skeleton.add_child(hand)
		if hand.setup(skeleton, side):
			hand.active = false
			_hands.append(hand)
		else:
			hand.queue_free()


## Every physics frame: `wants_guard` while the block button is held (and
## nothing's stopping you).
func update(delta: float, wants_guard: bool) -> void:
	_broken_left = maxf(_broken_left - delta, 0.0)
	_dodge_rest = maxf(_dodge_rest - delta, 0.0)
	if _dodge_time >= 0.0:
		_dodge_time += delta
		if _dodge_time >= DODGE_TIME:
			end_dodge()
	var up := wants_guard and _broken_left <= 0.0 and not is_dodging() and not _fists.is_swinging() and not _stats.exhausted and not _stats.dead
	if up and not is_raised:
		_fresh = _down_for >= FRESH
		_raised_for = 0.0
	elif up:
		_raised_for += delta
	else:
		_down_for = 0.0 if is_raised else _down_for + delta
	is_raised = up
	if up:
		_fists.put_up()
	_stats.guard_regen = GUARD_REGEN if up else 1.0
	if _pose:
		_pose.goal = 1.0 if up else 0.0
		_pose.armed = _fists.weapon != ""
	# Stood up, the guard's own clip has the fists closed.
	for hand in _hands:
		hand.active = up and _model.crouched


# --- Dodging ------------------------------------------------------------------------

func is_dodging() -> bool:
	return _dodge_time >= 0.0


## 0 to 1 through a roll, or below 0 when there isn't one.
func dodge_progress() -> float:
	return _dodge_time / DODGE_TIME if is_dodging() else -1.0


## True while blows go over you.
func is_evading() -> bool:
	return _dodge_time >= EVADE.x and _dodge_time <= EVADE.y


## Rolls the way of `direction` (flat, world space), or directly away from
## `facing` if there isn't one. Breaks off a punch.
func dodge(direction: Vector3, facing: Vector3) -> bool:
	if is_dodging() or _dodge_rest > 0.0 or _stats.dead or not _stats.use_stamina(DODGE_STAMINA):
		return false
	_fists.cancel()
	_dodge_direction = -facing if direction == Vector3.ZERO else direction
	_dodge_time = 0.0
	_told = false
	_model.snap_facing(_dodge_direction)
	_model.play_action("roll", ROLL_PLAYBACK, ROLL_SKIP)
	_rush.play()
	return true


func end_dodge() -> void:
	if is_dodging():
		_dodge_time = -1.0
		_dodge_rest = DODGE_REST


func dodge_velocity() -> Vector3:
	var t := _dodge_time / DODGE_TIME
	return _dodge_direction * lerpf(DODGE_SPEED.x, DODGE_SPEED.y, t * t)


## A blow went over you.
func slip(attacker: Node3D) -> void:
	if _told:
		return
	_told = true
	CombatText.popup(get_parent() as Node3D, "DODGED", Color(0.6, 0.9, 1.0), 0.7)
	dodged.emit(attacker)


# --- Blocking -----------------------------------------------------------------------

## Whether a blow going the way of `direction` would meet the guard.
func guards_against(attacker: Node3D, direction: Vector3) -> bool:
	if not is_raised or not is_fighter(attacker) or attacker is SecurityOfficer:
		return false
	direction.y = 0.0
	var facing := -_model.global_basis.z
	return direction.length_squared() < 0.0001 or facing.dot(-direction.normalized()) > FACING


## Takes a blow on the guard (check guards_against() first): what's left of
## `damage`, 0 for a perfect block. is_raised is false afterwards if it broke.
func absorb(damage: float, attacker: Node3D) -> float:
	var body := get_parent() as Node3D
	var armed := _fists.weapon != ""
	if _pose:
		_pose.jolt()
	if _fresh and _raised_for <= PERFECT:
		_play_thud(armed, 1.35, 1.0)
		CombatText.popup(body, "PERFECT BLOCK", Color(1.0, 0.9, 0.45), 0.8)
		if attacker.has_method("parried"):
			# Once their punch has finished landing.
			attacker.call_deferred("parried", body)
		parried.emit(attacker)
		return 0.0
	var cost := damage * STAMINA_PER_DAMAGE
	var holds := _stats.stamina > cost * _stats.endurance_scale()
	_stats.use_stamina(cost)
	if not holds:
		is_raised = false
		_down_for = 0.0
		_broken_left = BROKEN_TIME
		_play_thud(armed, 0.75, 1.0)
		CombatText.popup(body, "GUARD BROKEN", Color(1.0, 0.4, 0.25), 0.8)
		guard_broken.emit(attacker)
		return damage * THROUGH_BROKEN
	_play_thud(armed, 0.9, -5.0)
	blocked.emit(attacker)
	return damage * (THROUGH_WEAPON if armed else THROUGH_FISTS)


func reset() -> void:
	is_raised = false
	_broken_left = 0.0
	_dodge_time = -1.0
	_dodge_rest = 0.0


## Somebody throwing blows, rather than something falling or live.
static func is_fighter(attacker: Node3D) -> bool:
	return attacker is CharacterBody3D


func _play_thud(armed: bool, pitch: float, volume_db: float) -> void:
	_thud.stream = CombatSounds.weapon_hit("blunt") if armed else CombatSounds.hit(false)
	_thud.pitch_scale = pitch
	_thud.volume_db = volume_db
	_thud.play()


func _make_player() -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.bus = &"SFX"
	player.position.y = Fists.HIT_HEIGHT
	add_child(player)
	return player
