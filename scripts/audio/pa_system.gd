class_name PaSystem
extends Node
## The megablock's public address: every minute or two a chime, then one of
## the corp's old recorded announcements, vocoded, through tinny tannoys
## and echoing down the shaft. Clips are made by
## tools/audio/pa_announcements.py; the echo is baked in, so it plays flat
## (not from a point) on the Ambience bus. Waits while a conversation is on,
## and ducks the music and (through `announcing`) the ambience under itself
## so the words carry.

## True as an announcement starts, false when it ends.
signal announcing(on: bool)

const DIR := "res://assets/audio/pa/"
## How many pa_NN.ogg clips there are (listed by number, not by reading the
## folder, which doesn't work the same in exported builds).
const CLIP_COUNT := 18

@export var volume_db := -2.0
## Seconds between announcements, and before the first.
@export var gap := Vector2(70.0, 160.0)
@export var first_gap := Vector2(25.0, 50.0)

var _player: AudioStreamPlayer
var _timer: Timer
var _clips: Array[AudioStream] = []
## Clips left before any repeats; refilled and shuffled when empty.
var _bag: Array[int] = []
var _last := -1
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	for i in CLIP_COUNT:
		var clip := load(DIR + "pa_%02d.ogg" % (i + 1)) as AudioStream
		if clip:
			_clips.append(clip)
	if _clips.is_empty():
		return
	_player = AudioStreamPlayer.new()
	_player.name = "Tannoy"
	_player.bus = &"Ambience"
	_player.volume_db = volume_db
	_player.finished.connect(_on_finished)
	add_child(_player)
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(_announce)
	add_child(_timer)
	_timer.start(_rng.randf_range(first_gap.x, first_gap.y))


func _announce() -> void:
	if _in_conversation():
		_timer.start(_rng.randf_range(8.0, 15.0))
		return
	_player.stream = _clips[_next()]
	_player.pitch_scale = _rng.randf_range(0.98, 1.02)
	_player.play()
	announcing.emit(true)
	GameMusic.duck(get_tree(), true)
	var length := _player.stream.get_length()
	_timer.start(length + _rng.randf_range(gap.x, gap.y))


func _on_finished() -> void:
	announcing.emit(false)
	if not _in_conversation():
		GameMusic.duck(get_tree(), false)


## A shuffle bag, so every line is heard before any repeats and the same one
## never plays twice running.
func _next() -> int:
	if _bag.is_empty():
		for i in _clips.size():
			_bag.append(i)
		_bag.shuffle()
		if _bag.size() > 1 and _bag.back() == _last:
			_bag.reverse()
	_last = _bag.pop_back()
	return _last


func _in_conversation() -> bool:
	for box in get_tree().get_nodes_in_group(DialogueBox.GROUP):
		if box is DialogueBox and (box as DialogueBox).is_open():
			return true
	return false
