class_name WarFx
extends Node3D
## The flashes, tracers, dust and bangs of everybody shooting on Floor 3
## (WarFighter), shared out from a few of each: only so many guns go off in
## any one moment, and each flash is a light.

const FLASHES := 3
## Shots heard at once.
const VOICES := 12

## Somebody's shot is landing right now (WarFighter.take_hit(), Armour.kind_of()).
static var is_shooting := false

var _fx: Array[GunFx] = []
var _next := 0
var _bangs: Array[AudioStreamPlayer3D] = []
var _spoke := 0
var _dry: AudioStreamPlayer3D


func _ready() -> void:
	for k in FLASHES:
		var one := GunFx.new()
		one.name = "GunFx%d" % k
		add_child(one)
		_fx.append(one)
	for k in VOICES:
		_bangs.append(_speaker(null, -1.0, 85.0))
	for kind: String in GunSounds.SHOTS:
		GunSounds.shot(kind)
		GunSounds.shot(kind, INF)
	CombatAudio.warm()
	_dry = _speaker(GunSounds.clatter("dry"), -4.0, 18.0)


func _exit_tree() -> void:
	is_shooting = false


func bang(muzzle: Callable, along: Vector3, sound: String, big: bool) -> void:
	_next = (_next + 1) % _fx.size()
	_fx[_next].flash(muzzle, along, 1.9 if big else 1.2)
	var voice := _bangs[_spoke]
	_spoke = (_spoke + 1) % _bangs.size()
	voice.global_position = muzzle.call()
	var ear := get_viewport().get_camera_3d()
	voice.stream = GunSounds.shot(sound, ear.global_position.distance_to(voice.global_position) if ear else 0.0)
	# No two of these guns sound the same, or the same twice.
	voice.pitch_scale = randf_range(0.9, 1.08)
	voice.play()


## `hit` is the ray's. `share` is how much of the shot this is.
func fly(from: Vector3, hit: Dictionary, person: bool, share := 1.0) -> void:
	_fx[_next].tracer(from, hit["position"])
	_fx[_next].impact(hit["position"], hit["normal"], not person)
	if not person:
		CombatAudio.bullet(self, hit, share)


func click(at: Vector3) -> void:
	_dry.global_position = at
	_dry.play()


func _speaker(stream: AudioStream, volume_db: float, reach: float) -> AudioStreamPlayer3D:
	var speaker := AudioStreamPlayer3D.new()
	speaker.stream = stream
	speaker.bus = &"SFX"
	speaker.volume_db = volume_db
	speaker.unit_size = 7.0
	speaker.max_db = 0.0
	speaker.max_distance = reach
	add_child(speaker)
	return speaker
