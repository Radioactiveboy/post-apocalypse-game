class_name CombatAudio
extends Node
## Where rounds and blows are heard: what they land on (Surfaces) or in
## (Armour), the crack of one that missed you, a ricochet, an empty case on
## the floor. Call the statics; a handful of speakers are shared by everything
## in the scene and go wherever they're needed.
##
## The sounds are in assets/audio/combat, built by
## tools/audio/gun_combat_sounds.py.

const DIR := "res://assets/audio/combat/"
const SPEAKERS := 16
const NODE_NAME := "CombatAudio"
## A round passing closer than this to your ear is heard (m), if it's come
## at least this far.
const NEAR_MISS := 2.6
const COMES_FROM := 4.0
## No two of those closer together than this (ms).
const MISS_GAP := 70
## How often a round skips off something hard.
const SKIPS := {Surfaces.CONCRETE: 0.16, Surfaces.METAL: 0.4, Surfaces.SHEET: 0.12}
## How loud a round is in something, and in somebody: enough to hear over the
## shot that did it (dB).
const SURFACE_DB := {Surfaces.SOFT: -1.0, Surfaces.GLASS: 3.0}
const BODY_DB := 6.0

static var _cache := {}
static var _last_miss := -1000

var _speakers: Array[AudioStreamPlayer3D] = []
var _next := 0


## Every take of `name`, picked at random and never the same twice running.
static func takes(name: String, pitch := 1.05) -> AudioStreamRandomizer:
	if not _cache.has(name):
		var randomizer := AudioStreamRandomizer.new()
		randomizer.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
		randomizer.random_pitch = pitch
		randomizer.random_volume_offset_db = 1.0
		var k := 1
		while ResourceLoader.exists(DIR + "%s_%d.ogg" % [name, k]):
			randomizer.add_stream(-1, load(DIR + "%s_%d.ogg" % [name, k]))
			k += 1
		_cache[name] = randomizer
	return _cache[name]


## Loads what gunfire needs, so the first shot doesn't wait for it.
static func warm() -> void:
	for kind in Surfaces.KINDS:
		takes("hit_" + kind)
	for name: String in ["hit_flesh", "hit_head", "hit_plate", "hit_vest", "ricochet", "crack", "whizz", "casing", "hull"]:
		takes(name)


## Plays one of `name` at `where`. `near` is any node in the scene.
static func play(near: Node, name: String, where: Vector3, volume_db := 0.0, reach := 45.0, pitch := 1.0) -> void:
	if near == null or not near.is_inside_tree():
		return
	var tree := near.get_tree()
	var home: Node = tree.current_scene if tree.current_scene else tree.root
	var audio := home.get_node_or_null(NODE_NAME) as CombatAudio
	if audio == null:
		audio = CombatAudio.new()
		audio.name = NODE_NAME
		home.add_child(audio)
	if not audio.is_inside_tree():
		return
	audio._speak(takes(name), where, volume_db, reach, pitch)


## A round going into part of the world: `hit` is the ray's. `share` is how
## much of a shot it is, for one pellet of several.
static func bullet(near: Node, hit: Dictionary, share := 1.0) -> void:
	var kind := Surfaces.of(hit)
	var down := linear_to_db(clampf(share, 0.1, 1.0))
	var at: Vector3 = hit["position"] + hit["normal"] * 0.05
	play(near, "hit_" + kind, at, float(SURFACE_DB.get(kind, 2.0)) + down, 45.0)
	if randf() < float(SKIPS.get(kind, 0.0)) * share:
		play(near, "ricochet", at, 0.0, 55.0)


## A round going into somebody, or into what they've on there. `stopped` is
## the share of it that took.
static func body(near: Node, target: Node, zone: String, stopped: float, at: Vector3) -> void:
	if target is TrainingDummy:
		play(near, "hit_soft", at, BODY_DB)
	elif stopped >= Armour.SHOWS or target is SecurityOfficer:
		play(near, "hit_vest" if Armour.is_soft(target, zone) else "hit_plate", at, BODY_DB)
	else:
		play(near, "hit_head" if zone in HitZones.ABOVE_SHOULDERS else "hit_flesh", at, BODY_DB)


## A fist or a weapon finding armour: on top of the blow's own sound (Fists).
static func clang(near: Node, target: Node, zone: String, kind: String, armed: bool, at: Vector3) -> void:
	if not Armour.is_soft(target, zone):
		play(near, "hit_plate", at, -3.0 if armed else -11.0, 30.0, 0.9 if kind == Armour.BLUNT else 1.1)


## A round on its way from `from` to `to`: if it goes by your ear you'll hear
## it, a crack for a fast one and a zip for shot.
static func passing(near: Node, from: Vector3, to: Vector3, fast: bool) -> void:
	var now := Time.get_ticks_msec()
	if now - _last_miss < MISS_GAP or near == null or not near.is_inside_tree():
		return
	var ear := near.get_viewport().get_camera_3d()
	if ear == null:
		return
	var at := Geometry3D.get_closest_point_to_segment(ear.global_position, from, to)
	# One that stops short of you, or has only just left, is heard for that.
	if at.distance_to(ear.global_position) > NEAR_MISS or at.distance_to(from) < COMES_FROM or at.distance_to(to) < 0.6:
		return
	_last_miss = now
	play(near, "crack" if fast else "whizz", at, 6.0 if fast else 3.0, 20.0)


func _speak(stream: AudioStream, where: Vector3, volume_db: float, reach: float, pitch: float) -> void:
	if _speakers.size() < SPEAKERS:
		var made := AudioStreamPlayer3D.new()
		made.bus = &"SFX"
		made.unit_size = 5.0
		made.max_db = 6.0
		add_child(made)
		_speakers.append(made)
		_next = _speakers.size() - 1
	else:
		# One that's done, or else whichever's been going longest.
		for k in SPEAKERS:
			if not _speakers[(_next + 1 + k) % SPEAKERS].playing:
				_next = (_next + k) % SPEAKERS
				break
		_next = (_next + 1) % SPEAKERS
	var speaker := _speakers[_next]
	speaker.stream = stream
	speaker.volume_db = volume_db
	speaker.max_distance = reach
	speaker.pitch_scale = pitch
	speaker.global_position = where
	speaker.play()
