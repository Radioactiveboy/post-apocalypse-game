class_name SweatboxSound
extends Node3D
## What's playing in the Sweatbox, far too loud: four tracks in turn
## (CC0, see tools/audio/sweatbox_tracks.py), out of the speakers when you're in there and
## through the wall, all thump, when you're out in the gym. The game's own
## music gives way to it the nearer you get. Keeps the beat, for whatever moves
## to it (BeatNod, KingsSweatbox).

const DIR := "res://assets/audio/music/"
## [file, beats a minute, beats to a nod, beats to a flash of the lights].
const TRACKS: Array = [
	["sweatbox_sueur", 140.0, 2.0, 1.0], ["sweatbox_tinnitus", 160.0, 2.0, 1.0],
	["sweatbox_drown", 140.0, 2.0, 1.0], ["sweatbox_try", 145.0, 2.0, 1.0],
]
const LOUD_DB := 3.0
const WALL_DB := 2.0
## How much of the real thing gets out through the doorway's curtain.
const LEAK := 0.14
## Within this far of the door (m) the score starts to go under.
const EARSHOT := 16.0
const SILENT_DB := -80.0

## Across the doorway: x in the gym at which you're all the way out, and in.
var threshold := Vector2(15.4, 17.8)
## The door, in the gym's own space.
var door := Vector3.ZERO
var track := -1

var _loud: AudioStreamPlayer3D
var _wall: AudioStreamPlayer3D
var _time := 0.0
var _length := 1.0
var _inside := 0.0


func _ready() -> void:
	_loud = _player("Speakers", Vector3.ZERO, 11.0, 48.0)
	_wall = _player("ThroughTheWall", door - position, 5.0, 46.0)
	play(randi() % TRACKS.size())


func _exit_tree() -> void:
	GameMusic.drown(get_tree(), 1.0)


func _player(named: String, at: Vector3, unit: float, reach: float) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.name = named
	player.bus = &"Music"
	player.unit_size = unit
	player.max_distance = reach
	player.max_db = 3.0
	player.volume_db = SILENT_DB
	player.position = at
	add_child(player)
	return player


func play(which: int) -> void:
	track = posmod(which, TRACKS.size())
	_time = 0.0
	for pair: Array in [[_loud, ""], [_wall, "_wall"]]:
		var stream := (load(DIR + String(TRACKS[track][0]) + String(pair[1]) + ".ogg") as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
		stream.loop = true
		(pair[0] as AudioStreamPlayer3D).stream = stream
		_length = stream.get_length()
	# Both in the same frame, so they share a downbeat.
	_loud.play()
	_wall.play()


func next() -> void:
	play(track + 1)


## Nods since it started.
func nods() -> float:
	return _time * float(TRACKS[track][1]) / 60.0 / float(TRACKS[track][2])


## 1 on the beat, falling away to 0 before the next.
func pulse() -> float:
	var part := fposmod(_time * float(TRACKS[track][1]) / 60.0 / float(TRACKS[track][3]), 1.0)
	return pow(1.0 - part, 2.0)


## 0 out in the gym, 1 in the room with it.
func inside() -> float:
	return _inside


func _process(delta: float) -> void:
	_time += delta
	# The clock's only for show, but keep it with what's heard.
	var heard := _loud.get_playback_position()
	if heard > 0.0:
		var off := heard - fposmod(_time, _length)
		if absf(off) > 0.12 and absf(off) < _length * 0.5:
			_time += off
	if _time > _length:
		next()
	# (Where you are, not the camera, which can be a few metres behind you.)
	var ears: Node3D = get_tree().get_first_node_in_group("player")
	if ears == null:
		ears = get_viewport().get_camera_3d()
	if ears == null:
		return
	var at := (get_parent() as Node3D).to_local(ears.global_position)
	_inside = smoothstep(threshold.x, threshold.y, at.x)
	_loud.volume_db = LOUD_DB + linear_to_db(maxf(maxf(_inside, LEAK), 0.0001))
	_wall.volume_db = WALL_DB + linear_to_db(maxf(1.0 - _inside, 0.0001))
	var near := clampf(at.distance_to(door) / EARSHOT, 0.0, 1.0)
	GameMusic.drown(get_tree(), lerpf(0.35, 1.0, near) * (1.0 - _inside))
