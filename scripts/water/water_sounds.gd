class_name WaterSounds
extends RefCounted
## Nigori Mizu's own sounds, rendered by tools/audio/water_sounds.py.

const DIR := "res://assets/audio/water/%s.ogg"


## A one-shot at `parent` that frees itself.
static func play(parent: Node3D, file: String, volume_db := 0.0, reach := 22.0) -> AudioStreamPlayer3D:
	var player := WorldSounds.emitter(parent, volume_db, 0.0, reach)
	player.stream = load(DIR % file)
	player.finished.connect(player.queue_free)
	player.play()
	return player


## One that goes on till it's freed.
static func loop(parent: Node3D, file: String, volume_db := 0.0, reach := 22.0) -> AudioStreamPlayer3D:
	var player := WorldSounds.emitter(parent, volume_db, 0.0, reach)
	var stream := (load(DIR % file) as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
	stream.loop = true
	player.stream = stream
	player.play()
	return player
