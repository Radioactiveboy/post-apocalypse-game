class_name KingsBout
extends CanvasLayer
## The matched fight in the end pit of the Kings' gym (KingsGym): you against
## Eleventy (PitFighter), fists only, till one of you can't get up. Telling
## him you're ready ("kings_bout" in DialogueLibrary) starts it: the gym
## stops what it's doing and gathers round, there's a count and a bell.
##
## Nobody dies of it. Put down, you come round in front of Brask, sore, with
## everything you had, and can go again. Win, and that sets the
## kings_trial_won flag and moves the quest on (KingsTrialQuest).
##
## Both of you start fresh and unarmed: whatever was in your hand is held for
## you till it's over.

const ACTION := "kings_bout"
const WON_FLAG := "kings_trial_won"
const LOST_FLAG := "kings_trial_lost"
const SOUNDS := "res://assets/audio/events/"
const FADE := 0.45
## How far from the middle of the pit each of you starts (m).
const CORNER := 1.6
const COUNT_STEP := 0.8
## Between somebody hitting the floor and the lights going out.
const DOWN_TIME := 2.6
## What a beating leaves you with, as a share of full health.
const HEALTH_AFTER := 0.35
## The ropes, more or less: invisible, round the pit's edge, off the layer
## the camera bumps into.
const CAGE_LAYER := 2
const CAGE_HEIGHT := 4.0
## Nobody in the crowd is drawn closer to the camera than this (m).
const ELBOW_ROOM := 3.0
const CHEER_EVERY := Vector2(2.5, 5.0)

signal over(won: bool)

var gym: KingsGym
var fighter: PitFighter
var is_on := false

var _player: Node3D
var _shade: ColorRect
var _count: Label
var _cage: StaticBody3D
var _lamp: OmniLight3D
## Taken out of your hands for the fight, first the one you came in with.
var _held: Array[String] = []
var _cheer_in := 0.0


func _ready() -> void:
	layer = 4
	add_to_group(DialogueBox.ACTION_GROUP)
	_shade = ColorRect.new()
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.color = Color.BLACK
	_shade.modulate.a = 0.0
	add_child(_shade)
	_count = MenuStyle.label("", 92, BrutalistKit.KRONOS_AMBER, 900, 10)
	_count.add_theme_color_override("font_outline_color", Color.BLACK)
	_count.add_theme_constant_override("outline_size", 14)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_count.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_count.offset_bottom = -180.0
	_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_count)
	fighter.defeated.connect(_on_won)


func _exit_tree() -> void:
	# Starved in the middle of it, or some other way out of the gym.
	if is_on and is_instance_valid(_player):
		_let_go()


func _process(delta: float) -> void:
	if _cage:
		_clear_view()
	if not is_on or not fighter.is_engaged():
		return
	_cheer_in -= delta
	if _cheer_in <= 0.0:
		_cheer_in = randf_range(CHEER_EVERY.x, CHEER_EVERY.y)
		_sound("crowd_cheer", -13.0)


## Hides the side of the fence the camera's behind, and anyone stood beside it
## there, so you're not watching the fight through chain-link and elbows.
func _clear_view() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var from := gym.to_local(camera.global_position) - KingsGym.pit_floor(KingsGym.BOUT_PIT)
	var edge: float = KingsGym.PITS[KingsGym.BOUT_PIT][2] / 2.0
	for i in gym.bout_rim.size():
		var out := Basis(Vector3.UP, i * PI / 2.0) * Vector3.BACK
		gym.bout_rim[i].visible = from.dot(out) < edge
	for row: Array in gym.watchers:
		var npc: Npc = row[0]
		npc.visible = npc.global_position.distance_to(camera.global_position) > ELBOW_ROOM


func dialogue_action(action: String, player: Node) -> String:
	if action == ACTION and not is_on:
		_start.call_deferred(player)
	return ""


func _start(player: Node3D) -> void:
	is_on = true
	_player = player
	player.set("input_locked", true)
	await _fade_to(1.0)
	fighter.bind_once(player, player.get("stats"))
	fighter.square_up((player.get("progression") as Progression).level)
	fighter.get_up(gym.to_global(_corner(-1.0)), Vector3.BACK)
	stand(player, gym.to_global(_corner(1.0)), Vector3.FORWARD)
	gym.gather_round(true)
	_build_cage()
	_disarm()
	(player.get("equipment") as Equipment).changed.connect(_disarm)
	var stats: SurvivalStats = player.get("stats")
	stats.heal(stats.max_health)
	stats.catch_breath()
	stats.knockout_only = true
	stats.knocked_out.connect(_on_lost, CONNECT_ONE_SHOT)
	await _fade_to(0.0)
	for word: String in ["THREE", "TWO", "ONE"]:
		_show_count(word)
		await _wait(COUNT_STEP)
	_show_count("FIGHT")
	_sound("pit_bell", -2.0)
	_sound("crowd_cheer", -6.0)
	_cheer_in = CHEER_EVERY.y
	player.set("input_locked", false)
	fighter.begin()


func _on_won() -> void:
	if not is_on:
		return
	# Straight away, so nothing that happens next can take it off you.
	DialogueState.set_flag(WON_FLAG)
	(_player.get("quests") as QuestLog).set_stage(KingsTrialQuest.QUEST, "report")
	_sound("pit_bell", -2.0)
	_sound("crowd_cheer", -3.0)
	await _finish("Up, rat. I mean it nicely. Come here.")
	over.emit(true)


func _on_lost() -> void:
	DialogueState.set_flag(LOST_FLAG)
	fighter.finish()
	_player.set("input_locked", true)
	# After the blow that did it has played its own flinch.
	_player.call_deferred("go_down")
	_sound("pit_bell", -2.0)
	_sound("crowd_boo", -3.0)
	await _finish("Get that off my floor. Gently. It might want another go.")
	_player.emit_signal("message", "Out cold. Eleventy's waiting if you want to go again")
	over.emit(false)


## The verdict, then lights out, and everyone back where they belong.
func _finish(verdict: String) -> void:
	var brask := gym.brask
	brask.say(verdict, 4.0)
	await _wait(DOWN_TIME)
	_player.set("input_locked", true)
	await _fade_to(1.0)
	fighter.get_up(fighter.home, Vector3.LEFT)
	gym.gather_round(false)
	_let_go()
	if not (_player.get("stats") as SurvivalStats).dead:
		_player.call("stand_up")
	stand(_player, gym.to_global(KingsGym.BEFORE_BRASK), Vector3.FORWARD)
	await _wait(0.4)
	_player.set("input_locked", false)
	await _fade_to(0.0)


## Gives the player back as they came, but for the bruises.
func _let_go() -> void:
	is_on = false
	if _cage:
		_cage.queue_free()
		_cage = null
		_lamp.queue_free()
		for side in gym.bout_rim:
			side.visible = true
		for row: Array in gym.watchers:
			(row[0] as Npc).visible = true
	var stats: SurvivalStats = _player.get("stats")
	if stats.knocked_out.is_connected(_on_lost):
		stats.knocked_out.disconnect(_on_lost)
	stats.knockout_only = false
	var equipment: Equipment = _player.get("equipment")
	if equipment.changed.is_connected(_disarm):
		equipment.changed.disconnect(_disarm)
	if stats.dead:
		_held.clear()
		return
	stats.health = maxf(stats.health, stats.max_health * HEALTH_AFTER)
	stats.catch_breath()
	for i in _held.size():
		if i == 0:
			equipment.wear("weapon", _held[0])
		else:
			(_player.get("inventory") as Inventory).add(_held[i], 1)
	_held.clear()


## Fists only, however quick you are with the backpack.
func _disarm() -> void:
	var equipment: Equipment = _player.get("equipment")
	var weapon := equipment.get_item("weapon")
	if weapon == "":
		return
	_held.append(weapon)
	equipment.clear_slot("weapon")
	_player.emit_signal("message", "Fists only. Someone's holding your %s" % Items.display_name(weapon).to_lower())


func _build_cage() -> void:
	_cage = StaticBody3D.new()
	_cage.name = "BoutCage"
	_cage.collision_layer = CAGE_LAYER
	_cage.collision_mask = 0
	var pit: Array = KingsGym.PITS[KingsGym.BOUT_PIT]
	var size: float = pit[2]
	for i in 4:
		var shape := BoxShape3D.new()
		shape.size = Vector3(size + 0.4, CAGE_HEIGHT, 0.2)
		var side := CollisionShape3D.new()
		side.shape = shape
		var basis := Basis(Vector3.UP, i * PI / 2.0)
		side.transform = Transform3D(basis, basis * Vector3(0.0, 0.0, size / 2.0 + 0.1))
		_cage.add_child(side)
	_cage.position = KingsGym.pit_floor(KingsGym.BOUT_PIT) + Vector3.UP * CAGE_HEIGHT / 2.0
	gym.add_child(_cage)
	# Somebody finds the switch for the big lamp.
	_lamp = OmniLight3D.new()
	_lamp.position = KingsGym.pit_floor(KingsGym.BOUT_PIT) + Vector3.UP * 4.2
	_lamp.light_color = Color(1.0, 0.86, 0.66)
	_lamp.light_energy = 5.0
	_lamp.omni_range = 8.5
	gym.add_child(_lamp)


static func _corner(side: float) -> Vector3:
	return KingsGym.pit_floor(KingsGym.BOUT_PIT) + Vector3(0.0, 0.05, side * CORNER)


## Puts the player at `at` with body and camera looking along `facing`.
static func stand(player: Node3D, at: Vector3, facing: Vector3) -> void:
	player.global_position = at
	player.set("velocity", Vector3.ZERO)
	var yaw := atan2(-facing.x, -facing.z)
	(player.get("_pivot") as Node3D).rotation.y = yaw
	(player.get("_model") as Node3D).rotation.y = yaw


func _show_count(word: String) -> void:
	_count.text = word
	_count.modulate.a = 1.0
	_count.create_tween().tween_property(_count, "modulate:a", 0.0, COUNT_STEP * 0.95).set_ease(Tween.EASE_IN)


func _fade_to(alpha: float) -> void:
	var tween := create_tween()
	tween.tween_property(_shade, "modulate:a", alpha, FADE)
	await tween.finished


func _wait(seconds: float) -> void:
	var tween := create_tween()
	tween.tween_interval(seconds)
	await tween.finished


func _sound(sound: String, volume_db: float) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = load(SOUNDS + sound + ".ogg")
	player.volume_db = volume_db
	player.bus = &"SFX"
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
