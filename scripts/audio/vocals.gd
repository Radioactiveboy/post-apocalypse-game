class_name Vocals
extends AudioStreamPlayer3D
## A character's cries: a grunt when a blow lands and a last cry (with the
## body hitting the floor) when they die. `pitch` sets the voice: the thug's
## is lower and rougher than the player's. Sits at head height.

## Grunts no closer together than this (s), so a flurry isn't a stutter.
const HURT_GAP := 0.35
const HURT_DB := -6.0
const DEATH_DB := -3.0

var pitch := 1.0

var _hurt: AudioStream
var _death: AudioStream
var _last_hurt := -INF


func _ready() -> void:
	bus = &"SFX"
	unit_size = 5.0
	max_distance = 35.0
	position.y = 1.6
	_hurt = WorldSounds.takes("hurt", WorldSounds.HURT_TAKES, 1.05)
	_death = WorldSounds.one("death")


func hurt() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_hurt < HURT_GAP:
		return
	_last_hurt = now
	var face := CharacterFace.of(self)
	if face:
		face.wince()
	_play(_hurt, HURT_DB)


func death() -> void:
	_play(_death, DEATH_DB)


func _play(sound: AudioStream, volume: float) -> void:
	stream = sound
	volume_db = volume
	pitch_scale = pitch
	play()
