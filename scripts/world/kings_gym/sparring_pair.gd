class_name SparringPair
extends Node
## Two Reps sparring in a pit of the Kings' gym: round each other on their
## toes, in to throw a few and out again, for a round; then off to a corner each
## to get their breath, and on again. Only for show: nobody's hurt.

const ROUND := Vector2(22.0, 38.0)
const REST := Vector2(6.0, 10.0)
## Seconds between one going in and the next.
const LULL := Vector2(0.9, 2.2)
## Between punches of a combination.
const FOLLOW_UP := 0.42
## How far apart they stand to box and to watch each other (m), and how fast
## they go round (radians a second).
const CLOSE := 1.2
const APART := 1.75
const CIRCLING := 0.32
const CORNER := 1.75
const LANDS := 0.45
const TIRED: Array[String] = ["That's a hundred! ...Is it?", "My go. My go next.", "I wasn't ready.", "You hit like my nan. She's massive.", "Is it bleeding? Is it meant to?", "Again. Again again."]

var a: PitBoxer
var b: PitBoxer
## The middle of what they've room to box in, in the world.
var middle := Vector3.ZERO
## Sent to watch a bout.
var watching := false:
	set(value):
		watching = value
		for boxer: PitBoxer in [a, b]:
			boxer.stand_down(value)
		_resting = false
		_left = _rng.randf_range(ROUND.x, ROUND.y)
		_lined_up = false

var _rng := RandomNumberGenerator.new()
var _angle := 0.0
## Whether they've picked up from where they're standing.
var _lined_up := false
var _way := 1.0
var _resting := false
var _left := 0.0
var _next := 1.0
## Punches still to come of this combination, and who's throwing.
var _combo := 0
var _hitter: PitBoxer
## [seconds, who], for a punch on its way to landing.
var _due: Array = []
var _thud: AudioStreamPlayer3D


func start(first: PitBoxer, second: PitBoxer, centre: Vector3, rng_seed: int) -> void:
	a = first
	b = second
	a.opponent = b
	b.opponent = a
	middle = centre
	_rng.seed = rng_seed
	_left = _rng.randf_range(ROUND.x, ROUND.y)
	_thud = AudioStreamPlayer3D.new()
	_thud.stream = CombatSounds.hit(false)
	_thud.bus = &"SFX"
	_thud.volume_db = -9.0
	_thud.unit_size = 3.0
	_thud.max_distance = 22.0
	add_child(_thud)


func _physics_process(delta: float) -> void:
	if a == null or watching:
		return
	if not _lined_up:
		_lined_up = true
		var line := a.global_position - b.global_position
		_angle = atan2(line.z, line.x)
	_left -= delta
	if _left <= 0.0:
		_resting = not _resting
		_left = _rng.randf_range(REST.x, REST.y) if _resting else _rng.randf_range(ROUND.x, ROUND.y)
		_combo = 0
		_next = 1.4
		a.model.fighting = not _resting
		b.model.fighting = not _resting
		if _resting:
			(a if _rng.randf() < 0.5 else b).say(TIRED[_rng.randi() % TIRED.size()], 2.6)
	if not _due.is_empty():
		_due[0] -= delta
		if _due[0] <= 0.0:
			_land(_due[1])
			_due = []
	if _resting:
		_stand(CORNER)
		return
	if a.hold <= 0.0 and b.hold <= 0.0:
		_angle += CIRCLING * _way * delta
		if _rng.randf() < delta * 0.18:
			_way = -_way
	# In for the exchange, and out to think about the next one.
	_stand((CLOSE if _combo > 0 or _next < 0.55 else APART) / 2.0)
	_next -= delta
	if _next <= 0.0:
		_throw()


func _stand(out: float) -> void:
	var line := Vector3(cos(_angle), 0.0, sin(_angle)) * out
	a.goal = middle + line
	b.goal = middle - line


func _throw() -> void:
	if a.global_position.distance_to(b.global_position) > CLOSE + 0.3:
		return
	if _combo <= 0:
		_combo = _rng.randi_range(1, 4)
		_hitter = a if _rng.randf() < 0.5 else b
	var other := b if _hitter == a else a
	var lands := Spar.swing(_hitter.model, other.model)
	_hitter.hold = lands + 0.12
	other.hold = lands + 0.12
	if _rng.randf() < LANDS:
		_due = [lands, other]
	_combo -= 1
	_next = maxf(FOLLOW_UP, lands + 0.16) if _combo > 0 else _rng.randf_range(LULL.x, LULL.y)


func _land(on: PitBoxer) -> void:
	on.model.flinch(on.global_position - on.opponent.global_position)
	_thud.global_position = on.global_position + Vector3.UP * 1.4
	_thud.play()
