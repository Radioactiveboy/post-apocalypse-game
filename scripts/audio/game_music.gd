class_name GameMusic
extends Node
## In-game music that follows the action. Three loops play together from the
## same downbeat, so they always stay in time and in key (see
## tools/audio/game_music.py, which renders them):
##   bed      pad and sub bass, always on;
##   explore  the calm layer: glassy arpeggio, soft beat, the melody;
##   combat   the fight layer: drum and bass break, reese bass, stabs.
## Exploring plays bed + explore. When an enemy (any node in ENEMY_GROUP with
## is_engaged()) picks a fight, combat fades in fast with a hit, and explore
## drops away; a few seconds after the last enemy lets go it eases back, with
## a resolving chord if the enemy went down. Conversations duck the music
## (DialogueBox calls duck()).
##
## All volume changes go through the players' own volume_db, not bus effects,
## so it sounds the same on the web build (which plays audio as Web Audio
## samples, without bus effects).

const GROUP := "game_music"
## Enemies join this group; they need is_engaged() and may have `defeated`.
const ENEMY_GROUP := "enemies"
const DIR := "res://assets/audio/music/"

## Layer levels (dB) when on.
const BED_DB := -5.0
const EXPLORE_DB := -4.0
const COMBAT_DB := -3.0
const STINGER_DB := -4.0
## Linear gain music drops to while someone is talking.
const DUCK_GAIN := 0.4
## Fade speeds, in seconds for a full fade.
const START_FADE := 5.0
const COMBAT_IN := 0.6
const EXPLORE_OUT := 1.5
const COMBAT_OUT := 4.0
const EXPLORE_IN := 6.0
const DUCK_FADE := 0.5
## Seconds of calm before the music lets go of a fight.
const COMBAT_HOLD := 3.0
## No new fight hit within this many seconds of the last fight ending.
const STINGER_GAP := 10.0
const POLL_INTERVAL := 0.2

var in_combat := false

var _layers := {}
## Per layer: [player, current linear gain, target linear gain, on dB].
var _start := 0.0
var _duck := 1.0
var _duck_target := 1.0
var _calm_for := 0.0
var _poll := 0.0
var _last_combat_end := -1000.0
var _enemy_down := false
var _stinger: AudioStreamPlayer
var _start_hit: AudioStream
var _end_chord: AudioStream


## Ducks (or restores) the music in this tree, if there is any.
static func duck(tree: SceneTree, on: bool) -> void:
	var music := tree.get_first_node_in_group(GROUP) as GameMusic
	if music:
		music.set_ducked(on)


func _ready() -> void:
	add_to_group(GROUP)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_add_layer("bed", BED_DB, 1.0)
	_add_layer("explore", EXPLORE_DB, 1.0)
	_add_layer("combat", COMBAT_DB, 0.0)
	_stinger = AudioStreamPlayer.new()
	_stinger.name = "Stinger"
	_stinger.bus = &"Music"
	_stinger.volume_db = STINGER_DB
	add_child(_stinger)
	_start_hit = load(DIR + "combat_start.ogg")
	_end_chord = load(DIR + "combat_end.ogg")
	_apply_volumes()
	# Start every loop in the same frame so they share a downbeat.
	for layer: String in _layers:
		(_layers[layer][0] as AudioStreamPlayer).play()


func set_ducked(on: bool) -> void:
	_duck_target = DUCK_GAIN if on else 1.0


func _add_layer(layer: String, on_db: float, gain: float) -> void:
	var stream := load(DIR + "hive_%s.ogg" % layer) as AudioStreamOggVorbis
	stream = stream.duplicate() as AudioStreamOggVorbis
	stream.loop = true
	var player := AudioStreamPlayer.new()
	player.name = layer.capitalize()
	player.stream = stream
	player.bus = &"Music"
	add_child(player)
	_layers[layer] = [player, gain, gain, on_db]


func _process(delta: float) -> void:
	_poll -= delta
	if _poll <= 0.0:
		_poll = POLL_INTERVAL
		_update_combat(POLL_INTERVAL)
	_start = minf(_start + delta / START_FADE, 1.0)
	_duck = move_toward(_duck, _duck_target, delta / DUCK_FADE)
	for layer: String in _layers:
		var entry: Array = _layers[layer]
		var target: float = entry[2]
		var current: float = entry[1]
		var fade := _fade_time(layer, target > current)
		entry[1] = move_toward(current, target, delta / fade)
	_apply_volumes()


func _fade_time(layer: String, rising: bool) -> float:
	match layer:
		"combat":
			return COMBAT_IN if rising else COMBAT_OUT
		"explore":
			return EXPLORE_IN if rising else EXPLORE_OUT
	return 2.0


func _apply_volumes() -> void:
	for layer: String in _layers:
		var entry: Array = _layers[layer]
		var player: AudioStreamPlayer = entry[0]
		# Ease the gain so fades sound even to the ear.
		var gain: float = entry[1]
		var level := gain * gain * _start * _duck
		player.volume_db = maxf(float(entry[3]) + linear_to_db(maxf(level, 0.0001)), -80.0)


func _update_combat(step: float) -> void:
	var engaged := false
	for enemy in get_tree().get_nodes_in_group(ENEMY_GROUP):
		if enemy.has_signal("defeated") and not enemy.is_connected("defeated", _on_enemy_defeated):
			enemy.connect("defeated", _on_enemy_defeated)
		if enemy.has_method("is_engaged") and enemy.call("is_engaged"):
			engaged = true
	if engaged:
		_calm_for = 0.0
		if not in_combat:
			_enter_combat()
	elif in_combat:
		_calm_for += step
		if _calm_for >= COMBAT_HOLD or _enemy_down:
			_leave_combat()


func _enter_combat() -> void:
	in_combat = true
	_enemy_down = false
	_set_target("combat", 1.0)
	_set_target("explore", 0.0)
	if _now() - _last_combat_end > STINGER_GAP:
		_play_stinger(_start_hit)


func _leave_combat() -> void:
	in_combat = false
	_last_combat_end = _now()
	_set_target("combat", 0.0)
	_set_target("explore", 1.0)
	if _enemy_down:
		_play_stinger(_end_chord)
	_enemy_down = false


func _on_enemy_defeated() -> void:
	if in_combat:
		_enemy_down = true


func _set_target(layer: String, gain: float) -> void:
	_layers[layer][2] = gain


func _play_stinger(stream: AudioStream) -> void:
	if stream == null:
		return
	_stinger.stream = stream
	_stinger.play()


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
