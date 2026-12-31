class_name GameMusic
extends Node
## In-game music that follows the action. It plays a few songs in turn (SONGS),
## and each song is three loops that play together from the same downbeat, so
## they always stay in time and in key (see tools/audio/game_music.py, which
## renders them):
##   bed      pad and sub bass, always on;
##   explore  the calm layer: glassy arpeggio, soft beat, the melody;
##   combat   the fight layer: drum and bass break, reese bass, stabs.
## Exploring plays bed + explore. When an enemy (any node in ENEMY_GROUP with
## is_engaged()) picks a fight, combat fades in fast with a hit, and explore
## drops away; a few seconds after the last enemy lets go it eases back, with
## a resolving chord if the enemy went down. Conversations duck the music
## (DialogueBox calls duck()).
##
## Once a song's explore loop has played through, the next song crossfades in
## over SONG_CROSSFADE. A song never changes in the middle of a fight: if one
## is running, the change waits until the fight is over. The game starts on a
## random song, and the rotation carries on across loading a save or going back
## to the title (the scene, and this node with it, is rebuilt each time), so
## short sessions don't always hear the first song.
##
## All volume changes go through the players' own volume_db, not bus effects,
## so it sounds the same on the web build (which plays audio as Web Audio
## samples, without bus effects).

const GROUP := "game_music"
## Enemies join this group; they need is_engaged() and may have `defeated`.
const ENEMY_GROUP := "enemies"
const DIR := "res://assets/audio/music/"
## Songs in the order they play, as file prefixes: <song>_bed.ogg,
## <song>_explore.ogg, <song>_combat.ogg, and optionally
## <song>_combat_start.ogg and <song>_combat_end.ogg (else the shared ones).
const SONGS: Array[String] = ["hive", "undercroft", "neon", "ash"]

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
const DROWN_FADE := 1.2
## Seconds one song takes to cross into the next.
const SONG_CROSSFADE := 6.0
## Seconds of calm before the music lets go of a fight.
const COMBAT_HOLD := 3.0
## No new fight hit within this many seconds of the last fight ending.
const STINGER_GAP := 10.0
const POLL_INTERVAL := 0.2


## One song's players and how far through it is.
class Deck:
	extends RefCounted
	var song := ""
	var root: Node
	## Per layer: [player, current linear gain, target linear gain, on dB].
	var layers := {}
	## The whole song's gain, for crossfades between songs.
	var gain := 1.0
	var target := 1.0
	## Seconds since it started, against the explore loop's length.
	var played := 0.0
	var length := 0.0
	var start_hit: AudioStream
	var end_chord: AudioStream


var in_combat := false

## The song the next GameMusic starts on, kept across scene changes; -1 until
## the first one picks at random.
static var _next_start := -1

var _songs: Array[String] = []
var _song_index := 0
## The song playing now; songs fading out are in _fading.
var _deck: Deck
var _fading: Array[Deck] = []
var _song_due := false
var _start := 0.0
var _duck := 1.0
var _duck_target := 1.0
## Left of it with something else playing louder nearby (drown()).
var _heard := 1.0
var _heard_target := 1.0
var _calm_for := 0.0
var _poll := 0.0
var _last_combat_end := -1000.0
var _enemy_down := false
var _stinger: AudioStreamPlayer


## Ducks (or restores) the music in this tree, if there is any.
static func duck(tree: SceneTree, on: bool) -> void:
	var music := tree.get_first_node_in_group(GROUP) as GameMusic
	if music:
		music.set_ducked(on)


## Turns the music down to `gain` for music in the world to be heard over it (the
## Sweatbox), whoever's talking; 1 brings it back.
static func drown(tree: SceneTree, gain: float) -> void:
	var music := tree.get_first_node_in_group(GROUP) as GameMusic
	if music:
		music._heard_target = gain


func _ready() -> void:
	add_to_group(GROUP)
	process_mode = Node.PROCESS_MODE_ALWAYS
	for song in SONGS:
		if ResourceLoader.exists(DIR + "%s_explore.ogg" % song):
			_songs.append(song)
	_stinger = AudioStreamPlayer.new()
	_stinger.name = "Stinger"
	_stinger.bus = &"Music"
	_stinger.volume_db = STINGER_DB
	add_child(_stinger)
	if _songs.is_empty():
		return
	if _next_start < 0:
		_next_start = randi() % _songs.size()
	_song_index = _next_start % _songs.size()
	_next_start = (_song_index + 1) % _songs.size()
	_deck = _make_deck(_songs[_song_index], 1.0)
	_apply_volumes()


func set_ducked(on: bool) -> void:
	_duck_target = DUCK_GAIN if on else 1.0


## The name of the song playing now.
func current_song() -> String:
	return _deck.song if _deck else ""


## Loads a song and starts its loops, at `gain` (0 to fade it in).
func _make_deck(song: String, gain: float) -> Deck:
	var deck := Deck.new()
	deck.song = song
	deck.gain = gain
	deck.target = 1.0
	deck.root = Node.new()
	deck.root.name = song.capitalize()
	add_child(deck.root)
	_add_layer(deck, "bed", BED_DB, 1.0)
	_add_layer(deck, "explore", EXPLORE_DB, 1.0)
	_add_layer(deck, "combat", COMBAT_DB, 0.0)
	var explore: AudioStreamPlayer = deck.layers["explore"][0]
	deck.length = explore.stream.get_length()
	deck.start_hit = _stinger_stream(song, "combat_start")
	deck.end_chord = _stinger_stream(song, "combat_end")
	_apply_deck_volumes(deck)
	# Start every loop in the same frame so they share a downbeat.
	for layer: String in deck.layers:
		(deck.layers[layer][0] as AudioStreamPlayer).play()
	return deck


func _add_layer(deck: Deck, layer: String, on_db: float, gain: float) -> void:
	var stream := load(DIR + "%s_%s.ogg" % [deck.song, layer]) as AudioStreamOggVorbis
	stream = stream.duplicate() as AudioStreamOggVorbis
	stream.loop = true
	var player := AudioStreamPlayer.new()
	player.name = layer.capitalize()
	player.stream = stream
	player.bus = &"Music"
	deck.root.add_child(player)
	deck.layers[layer] = [player, gain, gain, on_db]


func _stinger_stream(song: String, kind: String) -> AudioStream:
	var own := DIR + "%s_%s.ogg" % [song, kind]
	return load(own if ResourceLoader.exists(own) else DIR + kind + ".ogg")


func _process(delta: float) -> void:
	if _deck == null:
		return
	_poll -= delta
	if _poll <= 0.0:
		_poll = POLL_INTERVAL
		_update_combat(POLL_INTERVAL)
	_start = minf(_start + delta / START_FADE, 1.0)
	_duck = move_toward(_duck, _duck_target, delta / DUCK_FADE)
	_heard = move_toward(_heard, _heard_target, delta / DROWN_FADE)
	# Cross into the next song around the end of this one's explore loop,
	# once any fight is over.
	_deck.played += delta
	if _deck.played >= _deck.length - SONG_CROSSFADE * 0.5:
		_song_due = true
	if _song_due and not in_combat and _songs.size() > 1:
		_next_song()
	_fade_deck(_deck, delta)
	for deck in _fading.duplicate():
		_fade_deck(deck, delta)
		if deck.gain <= 0.0:
			deck.root.queue_free()
			_fading.erase(deck)
	_apply_volumes()


func _next_song() -> void:
	_song_due = false
	_deck.target = 0.0
	_fading.append(_deck)
	_song_index = (_song_index + 1) % _songs.size()
	_next_start = (_song_index + 1) % _songs.size()
	_deck = _make_deck(_songs[_song_index], 0.0)


func _fade_deck(deck: Deck, delta: float) -> void:
	deck.gain = move_toward(deck.gain, deck.target, delta / SONG_CROSSFADE)
	for layer: String in deck.layers:
		var entry: Array = deck.layers[layer]
		var target: float = entry[2]
		var current: float = entry[1]
		var fade := _fade_time(layer, target > current)
		entry[1] = move_toward(current, target, delta / fade)


func _fade_time(layer: String, rising: bool) -> float:
	match layer:
		"combat":
			return COMBAT_IN if rising else COMBAT_OUT
		"explore":
			return EXPLORE_IN if rising else EXPLORE_OUT
	return 2.0


func _apply_volumes() -> void:
	_apply_deck_volumes(_deck)
	for deck in _fading:
		_apply_deck_volumes(deck)


func _apply_deck_volumes(deck: Deck) -> void:
	# Equal power across a song change, so it doesn't dip in the middle.
	var song_gain := sin(deck.gain * PI * 0.5)
	for layer: String in deck.layers:
		var entry: Array = deck.layers[layer]
		var player: AudioStreamPlayer = entry[0]
		# Ease the gain so fades sound even to the ear.
		var gain: float = entry[1]
		var level := gain * gain * _start * _duck * _heard * song_gain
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
		_play_stinger(_deck.start_hit)


func _leave_combat() -> void:
	in_combat = false
	_last_combat_end = _now()
	_set_target("combat", 0.0)
	_set_target("explore", 1.0)
	if _enemy_down:
		_play_stinger(_deck.end_chord)
	_enemy_down = false


func _on_enemy_defeated() -> void:
	if in_combat:
		_enemy_down = true


func _set_target(layer: String, gain: float) -> void:
	_deck.layers[layer][2] = gain


func _play_stinger(stream: AudioStream) -> void:
	if stream == null:
		return
	_stinger.stream = stream
	_stinger.play()


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
