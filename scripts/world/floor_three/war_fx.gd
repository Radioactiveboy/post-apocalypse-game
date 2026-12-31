class_name WarFx
extends Node3D
## The flashes, tracers, dust and bangs of everybody shooting on Floor 3
## (WarFighter), shared out from a few of each: only so many guns go off in
## any one moment, and each flash is a light.

const FLASHES := 3
const VOICES := 5

## Somebody's shot is landing right now (WarFighter.take_hit(), Armour.kind_of()).
static var is_shooting := false

var _fx: Array[GunFx] = []
var _next := 0
## Per GunSounds kind.
var _bangs := {}
var _spoke := {}
var _dry: AudioStreamPlayer3D


func _ready() -> void:
	for k in FLASHES:
		var one := GunFx.new()
		one.name = "GunFx%d" % k
		add_child(one)
		_fx.append(one)
	for kind: String in GunSounds.SHOTS:
		var voices: Array[AudioStreamPlayer3D] = []
		for k in VOICES:
			voices.append(_speaker(GunSounds.shot(kind), -1.0, 85.0))
		_bangs[kind] = voices
		_spoke[kind] = 0
	_dry = _speaker(GunSounds.clatter("dry"), -4.0, 18.0)


func _exit_tree() -> void:
	is_shooting = false


func bang(muzzle: Callable, along: Vector3, sound: String, big: bool) -> void:
	_next = (_next + 1) % _fx.size()
	_fx[_next].flash(muzzle, along, 1.9 if big else 1.2)
	var voices: Array[AudioStreamPlayer3D] = _bangs[sound]
	var voice := voices[_spoke[sound]]
	_spoke[sound] = (int(_spoke[sound]) + 1) % voices.size()
	voice.global_position = muzzle.call()
	# No two of these guns sound the same, or the same twice.
	voice.pitch_scale = randf_range(0.8, 1.12)
	voice.play()


func fly(from: Vector3, to: Vector3, normal: Vector3, person: bool) -> void:
	_fx[_next].tracer(from, to)
	_fx[_next].impact(to, normal, not person)


func click(at: Vector3) -> void:
	_dry.global_position = at
	_dry.play()


func _speaker(stream: AudioStream, volume_db: float, reach: float) -> AudioStreamPlayer3D:
	var speaker := AudioStreamPlayer3D.new()
	speaker.stream = stream
	speaker.bus = &"SFX"
	speaker.volume_db = volume_db
	speaker.unit_size = 7.0
	speaker.max_distance = reach
	add_child(speaker)
	return speaker
