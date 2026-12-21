class_name WorldSounds
extends RefCounted
## The world's sound effects, rendered by tools/audio/world_sounds.py:
## footsteps, landings, roller shutters, and the cries of someone hurt or
## dying. Numbered takes of one sound are loaded once, shared by everyone, and
## played through an AudioStreamRandomizer so steps and grunts don't repeat.

const DIR := "res://assets/audio/sfx/"
const WALK_TAKES := 6
const RUN_TAKES := 6
const HURT_TAKES := 4

static var _cache := {}


## Takes `name`_1 .. `name`_`count`, played at random (never the same twice
## running) with up to `pitch` times higher or lower pitch.
static func takes(name: String, count: int, pitch := 1.06) -> AudioStreamRandomizer:
	var key := "%s_%d" % [name, count]
	if not _cache.has(key):
		var randomizer := AudioStreamRandomizer.new()
		randomizer.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
		randomizer.random_pitch = pitch
		for i in count:
			randomizer.add_stream(i, load(DIR + "%s_%d.ogg" % [name, i + 1]))
		_cache[key] = randomizer
	return _cache[key]


static func one(name: String) -> AudioStream:
	return load(DIR + name + ".ogg")


## A positional player on the SFX bus, `height` metres up `parent`.
static func emitter(parent: Node3D, volume_db: float, height: float, max_distance := 30.0) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.bus = &"SFX"
	player.volume_db = volume_db
	player.unit_size = 4.0
	player.max_distance = max_distance
	player.position.y = height
	parent.add_child(player)
	return player
