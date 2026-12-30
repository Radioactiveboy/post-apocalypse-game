class_name TattooSession
extends CanvasLayer
## An afternoon on Sumire's mat (SumiBa): face down with your shirt off while
## she works from the shoulders down, the hive's clock running on, then up in
## front of the mirror for a look at what you'll be wearing from now on.
##
## The survivor and Sumire are both stood in for, since neither is dressed
## for it. look() is only the mirror part, whenever you like afterwards.
##
## Keys: E, Enter or Space at the mirror to put your shirt back on.

## Real seconds the needles take, over the shots in SHOTS.
const WORK_TIME := 13.0
## From where, looking where, over the futon (SumiBa.FUTON), and how far the
## camera drifts, in the shop's space.
const SHOTS: Array[Array] = [
	[Vector3(-0.95, 1.0, -2.0), Vector3(0.15, 0.32, 0.25), Vector3(0.5, 0.0, 0.0), 40.0],
	[Vector3(-0.35, 0.95, -0.75), Vector3(0.4, 0.14, 0.05), Vector3(0.28, -0.08, 0.0), 40.0],
	[Vector3(1.75, 0.75, -0.95), Vector3(0.2, 0.2, 0.15), Vector3(-0.2, 0.15, -0.1), 40.0],
]
const FADE := 0.9
const PRESS_AFTER := 0.8

signal finished

var _shop: SumiBa
var _player: Node3D
var _design := ""
var _only_look := false
var _model: Node3D
var _keeper_was := false
var _stage: Node3D
var _survivor: CharacterModel
var _hand: Node3D
var _camera: Camera3D
var _previous_camera: Camera3D
var _had_mouse_captured := false
var _hidden: Array[CanvasLayer] = []
var _black: ColorRect
var _clock_label: Label
var _card: Control
var _light: OmniLight3D
var _sound: AudioStreamPlayer
var _waiting := false
var _time := 0.0


## Puts `design` on `player`, who has paid for it.
static func begin(shop: SumiBa, player: Node, design: String) -> TattooSession:
	return _start(shop, player, design, false)


## `player` with their shirt off in front of the mirror, inked with `design`.
static func look(shop: SumiBa, player: Node, design: String) -> TattooSession:
	if PodSleep.asleep or bool(player.get("input_locked")):
		return null
	if in_trouble(player):
		player.emit_signal("message", "Not with someone trying to kill you")
		return null
	return _start(shop, player, design, true)


## Somebody's after them.
static func in_trouble(player: Node) -> bool:
	for enemy in player.get_tree().get_nodes_in_group(GameMusic.ENEMY_GROUP):
		if enemy.has_method("is_engaged") and enemy.call("is_engaged"):
			return true
	return false


static func _start(shop: SumiBa, player: Node, design: String, only_look: bool) -> TattooSession:
	var session := TattooSession.new()
	session.name = "TattooSession"
	session._shop = shop
	session._player = player as Node3D
	session._design = design
	session._only_look = only_look
	player.get_tree().current_scene.add_child(session)
	return session


func _ready() -> void:
	layer = 7
	PodSleep.asleep = true
	_model = _player.get_node_or_null("Model") as Node3D
	_player.set("input_locked", true)
	_player.set("velocity", Vector3.ZERO)
	(_player.get("flashlight") as Flashlight).switch_off()
	_had_mouse_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	_build()
	_run()


func _exit_tree() -> void:
	PodSleep.asleep = false
	if is_instance_valid(_stage):
		_stage.queue_free()


## Her hands going, and the camera's.
func _process(delta: float) -> void:
	_time += delta
	if is_instance_valid(_hand):
		var tap := absf(sin(_time * 17.0)) * 0.012
		_hand.position = (_hand.get_meta("home") as Vector3) + Vector3(0.05 * sin(_time * 0.7), tap, 0.03 * sin(_time * 0.43))


## No keys but the one, while it's going on.
func _input(event: InputEvent) -> void:
	if not event is InputEventKey and not event is InputEventMouseButton:
		return
	get_viewport().set_input_as_handled()
	if not _waiting or not event.is_pressed() or event.is_echo():
		return
	var key := event as InputEventKey
	if key == null or event.is_action("interact") or key.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE]:
		_waiting = false


# --- How it goes ---------------------------------------------------------------------

func _run() -> void:
	GameMusic.duck(get_tree(), true)
	await _fade_black(1.0, FADE)
	_hide_hud()
	_previous_camera = get_viewport().get_camera_3d()
	if _model:
		_model.visible = false
	_stage = Node3D.new()
	_stage.name = "TattooStage"
	_shop.add_child(_stage)
	_camera = Camera3D.new()
	_camera.name = "TattooCamera"
	_camera.far = 60.0
	_camera.near = 0.03
	_stage.add_child(_camera)
	_camera.make_current()
	if not _only_look:
		await _work()
	await _mirror()
	if not _only_look:
		_shop.finish(_player, _design)
	_leave()


## On the mat.
func _work() -> void:
	_keeper_was = _shop.keeper != null and _shop.keeper.visible
	if _keeper_was:
		_shop.keeper.visible = false
	await _lie_down()
	await _kneel_down()
	_light_up(SumiBa.FUTON + Vector3(0.25, 1.35, -0.6), 0.3, 2.6)
	var stats: SurvivalStats = _player.get("stats")
	var needs := stats.needs_after(SumiBa.SITTING)
	var clock := HiveClock.find(get_tree())
	var before := clock.hour if clock else 0.0
	_clock_label.text = HiveClock.format(before)
	_play("tattoo_needles", true)
	create_tween().tween_property(_clock_label, "modulate:a", 1.0, 0.8)
	var done := 0.0
	for shot in SHOTS.size():
		var part := WORK_TIME / SHOTS.size()
		var time := 0.0
		_aim(shot, 0.0)
		_fade_black(0.0, 0.5)
		while time < part:
			await get_tree().process_frame
			time += get_process_delta_time()
			var t := minf(time / part, 1.0)
			_aim(shot, smoothstep(0.0, 1.0, t))
			var through := (shot + t) / SHOTS.size()
			TattooInk.apply(_survivor, _design, through)
			if clock:
				clock.sleep((through - done) * SumiBa.SITTING)
			done = through
			_clock_label.text = HiveClock.format(before + done * SumiBa.SITTING)
			if part - time < 0.45 and part - time + get_process_delta_time() >= 0.45:
				_fade_black(1.0, 0.4)
	create_tween().tween_property(_clock_label, "modulate:a", 0.0, 0.3)
	stats.rest(stats.health, needs.x, needs.y)
	_sound.stop()
	await _wait(0.4)
	for child in _stage.get_children():
		if child != _camera:
			child.queue_free()
	_hand = null


## In front of the glass, back to it, looking over your shoulder.
func _mirror() -> void:
	if _keeper_was and _shop.keeper:
		_shop.keeper.visible = true
	var stand := SumiBa.MIRROR + Vector3(-1.25, 0.0, 0.85)
	_survivor = _stand_in()
	_survivor.position = stand
	_survivor.rotation.y = PI - 0.25
	await get_tree().process_frame
	TattooInk.bare(_survivor)
	TattooInk.apply(_survivor, _design)
	_light_up(stand + Vector3(-0.9, 1.9, -1.5), 1.0, 4.0)
	_camera.fov = 34.0
	_play("tattoo_done", false)
	_fade_black(0.0, 0.8)
	create_tween().tween_property(_card, "modulate:a", 1.0, 0.9).set_delay(0.5)
	var time := 0.0
	_waiting = false
	var asked := false
	while _waiting or not asked:
		time += get_process_delta_time()
		if not asked and time > PRESS_AFTER:
			asked = true
			_waiting = true
		var t := 1.0 - exp(-time * 0.45)
		var eye := stand + Vector3(0.0, 1.3, -2.35).rotated(Vector3.UP, lerpf(-0.5, 0.35, t))
		# Off to one side, to leave the card its room.
		var target := stand + Vector3(0.0, 1.2, 0.0)
		var aside := (target - eye).normalized().cross(Vector3.UP) * -0.42
		_look(eye + aside * 0.5, target + aside)
		await get_tree().process_frame
	create_tween().tween_property(_card, "modulate:a", 0.0, 0.3)
	await _fade_black(1.0, 0.6)


func _leave() -> void:
	if not _only_look:
		# Up off the mats, facing her.
		_player.global_position = _shop.to_global(Vector3(-0.35, SumiBa.MATS_UP + 0.05, 5.2))
		if _model:
			var to_her := _shop.global_basis * Vector3.FORWARD
			_model.rotation.y = atan2(-to_her.x, -to_her.z)
	if _model:
		_model.visible = true
	if is_instance_valid(_previous_camera):
		_previous_camera.make_current()
	_stage.queue_free()
	for hud in _hidden:
		if is_instance_valid(hud):
			hud.visible = true
	_player.set("input_locked", false)
	if _player.has_method("refresh_prompt"):
		_player.call("refresh_prompt")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if _had_mouse_captured else Input.MOUSE_MODE_VISIBLE
	GameMusic.duck(get_tree(), false)
	if not _only_look:
		_player.emit_signal("message", "%s: %s, for good." % [Tattoos.title(_design), Tattoos.describe(_design)])
		AutoSave.request(get_tree())
	finished.emit()
	await _fade_black(0.0, 0.7)
	queue_free()


func _hide_hud() -> void:
	for node in get_tree().root.find_children("*", "CanvasLayer", true, false):
		var hud := node as CanvasLayer
		if hud.visible and (hud is Hud or hud is QuestTracker or hud is KinCounter or hud is Nameplates or hud is HiveClockDisplay):
			hud.hide()
			_hidden.append(hud)


# --- Who's in it -------------------------------------------------------------------------

func _stand_in() -> CharacterModel:
	var model := CharacterModel.new()
	model.name = "Survivor"
	model.model_path = _player.get("MODEL_PATH")
	_stage.add_child(model)
	return model


## Nothing's under these feet but a mat.
static func _let_go_of_floor(model: CharacterModel) -> void:
	for part: String in ["FootPlanter", "LegIK"]:
		var modifier := model.find_child(part, true, false) as SkeletonModifier3D
		if modifier:
			modifier.active = false


## Legs together: it's the way they stand at ease, laid flat.
class StraightLegs extends SkeletonModifier3D:
	func _process_modification_with_delta(_delta: float) -> void:
		var skeleton := get_skeleton()
		for side: String in ["l", "r"]:
			for bone: String in ["thigh_", "calf_", "foot_"]:
				var index := skeleton.find_bone(bone + side)
				if index >= 0:
					skeleton.reset_bone_pose(index)


func _lie_down() -> void:
	_survivor = _stand_in()
	# Chest down, head toward +X.
	_survivor.transform = Transform3D(Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP), SumiBa.FUTON + Vector3(-0.92, 0.215, 0.0))
	await get_tree().process_frame
	TattooInk.bare(_survivor)
	TattooInk.apply(_survivor, _design, 0.0)
	_let_go_of_floor(_survivor)
	if _survivor.get_skeleton():
		_survivor.get_skeleton().add_child(StraightLegs.new())
	var batch := MeshBatch.new()
	# A blanket over the legs, and something for the forehead.
	var wool := FurnitureKit.cloth(Color(0.2, 0.035, 0.04))
	var across := PackedVector2Array()
	for i in 17:
		var z := lerpf(-0.44, 0.44, i / 16.0)
		across.append(Vector2(z, 0.115 + 0.235 * pow(maxf(cos(z / 0.4 * PI / 2.0), 0.0), 0.55) if absf(z) < 0.4 else 0.115))
	var from := -1.03
	var to := -0.08
	var steps := 10
	var points: Array[PackedVector3Array] = []
	for k in steps + 1:
		var row := PackedVector3Array()
		for point in across:
			var fold := 0.007 * sin(k * 2.3 + point.x * 9.0) + 0.006 * sin(point.x * 31.0 + k)
			row.append(SumiBa.FUTON + Vector3(lerpf(from, to, float(k) / steps) + 0.02 * sin(point.x * 7.0), point.y + fold, point.x))
		points.append(row)
	for k in steps:
		for i in across.size() - 1:
			batch.triangle(wool, points[k][i], points[k][i + 1], points[k + 1][i + 1], Transform3D.IDENTITY)
			batch.triangle(wool, points[k][i], points[k + 1][i + 1], points[k + 1][i], Transform3D.IDENTITY)
	batch.bevel_box(FurnitureKit.cloth(Color(0.55, 0.52, 0.46)), Vector3(0.3, 0.09, 0.5), Transform3D(Basis.IDENTITY, SumiBa.FUTON + Vector3(0.84, 0.13, 0.0)), 0.04, false)
	batch.build(_stage, "Bedding")


## Sumire at your side, one hand to hold the skin and one for the needle.
func _kneel_down() -> void:
	var artist := CharacterModel.new()
	artist.name = "Sumire"
	artist.model_path = Npc.MODEL_PATH
	artist.extra_clips_path = Npc.CLIPS_PATH
	artist.position = SumiBa.FUTON + Vector3(0.3, 0.0, 0.62)
	_stage.add_child(artist)
	var names: Array[String] = []
	names.assign(Npc.ACTIONS["crouch"][0])
	artist.add_action("crouch", names, true)
	for person: Dictionary in NpcCast.ATRIUM:
		if person["id"] == "sumire":
			var her_look: Dictionary = person["look"].duplicate(true)
			her_look["gear"] = (her_look["gear"] as Array).filter(func(kit: Array) -> bool: return kit[0] != "apron")
			her_look["face"] = NpcCast.face_for(person["face"])
			NpcLook.apply(artist, her_look)
	SumiBa.dress(artist)
	artist.play_action_smooth("crouch", 0.0)
	artist.look_at_point(_shop.to_global(SumiBa.FUTON + Vector3(0.3, 0.2, 0.0)))
	await get_tree().process_frame
	var skeleton := artist.get_skeleton()
	if skeleton == null:
		return
	var arms := TwoBoneIK3D.new()
	arms.name = "ArmIK"
	skeleton.add_child(arms)
	arms.set_setting_count(2)
	for i in 2:
		var side: String = ["l", "r"][i]
		var way := -1.0 if i == 0 else 1.0
		var target := Node3D.new()
		target.name = "HandTarget" + side
		_stage.add_child(target)
		target.position = SumiBa.FUTON + (Vector3(0.12, 0.41, 0.2) if i == 0 else Vector3(0.44, 0.47, 0.2))
		target.set_meta("home", target.position)
		var pole := Node3D.new()
		_stage.add_child(pole)
		pole.position = SumiBa.FUTON + Vector3(0.3 + way * 0.75, 0.5, 0.75)
		arms.set_root_bone(i, skeleton.find_bone("upperarm_" + side))
		arms.set_middle_bone(i, skeleton.find_bone("lowerarm_" + side))
		arms.set_end_bone(i, skeleton.find_bone("hand_" + side))
		arms.set_target_node(i, arms.get_path_to(target))
		arms.set_pole_node(i, arms.get_path_to(pole))
		if i == 1:
			_hand = target
			var batch := MeshBatch.new()
			TattooKit.needle(batch, Transform3D(Basis(Vector3.UP, 0.55) * Basis(Vector3.RIGHT, -1.0), Vector3(-0.02, -0.055, -0.105)))
			batch.build(target, "Needle")
	var hands := NeedleHands.new()
	hands.name = "Hands"
	hands.point = [_shop.global_basis * Vector3(0.35, -0.12, -1.0), _shop.global_basis * Vector3(-0.35, -0.45, -1.0)]
	skeleton.add_child(hands)


func _light_up(at: Vector3, energy: float, reach: float) -> void:
	_light = OmniLight3D.new()
	_light.name = "WorkLamp"
	_light.light_color = Color(1.0, 0.87, 0.7)
	_light.light_energy = energy
	_light.omni_range = reach
	_light.position = at
	_stage.add_child(_light)


# --- The camera and the screen ---------------------------------------------------------------

func _aim(shot: int, along: float) -> void:
	var from: Vector3 = SHOTS[shot][0]
	var drift: Vector3 = SHOTS[shot][2]
	_camera.fov = SHOTS[shot][3]
	_look(SumiBa.FUTON + from + drift * along, SumiBa.FUTON + (SHOTS[shot][1] as Vector3) + drift * along * 0.4)


## From and to, in the shop's space.
func _look(from: Vector3, to: Vector3) -> void:
	_camera.transform = Transform3D(Basis.IDENTITY, from).looking_at(to)


func _build() -> void:
	_black = ColorRect.new()
	_black.color = Color(0.008, 0.006, 0.01)
	_black.modulate.a = 0.0
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_black)

	var foot := MarginContainer.new()
	foot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right", "top", "bottom"]:
		foot.add_theme_constant_override("margin_" + side, 44)
	add_child(foot)
	_clock_label = MenuStyle.label("00:00", 40, Color(0.95, 0.86, 0.7), 500, 6)
	_clock_label.size_flags_vertical = Control.SIZE_SHRINK_END
	_clock_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_clock_label.modulate.a = 0.0
	foot.add_child(_clock_label)

	_card = _build_card()
	_sound = AudioStreamPlayer.new()
	_sound.bus = &"SFX"
	_sound.volume_db = -5.0
	add_child(_sound)


## The name of it, down the left: kanji, English, what it's worth to you.
func _build_card() -> Control:
	var def: Dictionary = Tattoos.DEFS[_design]
	var card := Control.new()
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.modulate.a = 0.0
	add_child(card)
	var holder := MarginContainer.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_theme_constant_override("margin_left", 90)
	# Dark behind the words.
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.01, 0.008, 0.012, 0.85))
	ramp.set_color(1, Color(0.01, 0.008, 0.012, 0.0))
	var fade := GradientTexture2D.new()
	fade.gradient = ramp
	fade.fill_to = Vector2(0.55, 0.0)
	var shade := TextureRect.new()
	shade.texture = fade
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(shade)
	card.add_child(holder)
	var column := VBoxContainer.new()
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	column.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_theme_constant_override("separation", 8)
	holder.add_child(column)
	var kanji := Label.new()
	kanji.text = def["kanji"]
	kanji.add_theme_font_override("font", load(TattooKit.BRUSH_FONT))
	kanji.add_theme_font_size_override("font_size", 118)
	kanji.add_theme_color_override("font_color", (def["color"] as Color).lerp(Color.WHITE, 0.25))
	kanji.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.7))
	kanji.add_theme_constant_override("shadow_offset_y", 3)
	column.add_child(kanji)
	column.add_child(_shadowed(MenuStyle.label((def["name"] as String).to_upper(), 26, UiStyle.TEXT, 800, 4)))
	var blurb := _shadowed(UiStyle.label(def["blurb"], 17, UiStyle.TEXT))
	blurb.custom_minimum_size.x = 330.0
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(blurb)
	column.add_child(_shadowed(MenuStyle.label(Tattoos.describe(_design).to_upper(), 16, def["color"], 800, 2)))
	var gap := Control.new()
	gap.custom_minimum_size.y = 14.0
	column.add_child(gap)
	column.add_child(_shadowed(MenuStyle.label("[E]  SHIRT BACK ON", 13, UiStyle.TEXT_DIM, 700, 3)))
	return card


static func _shadowed(label: Label) -> Label:
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	label.add_theme_constant_override("shadow_offset_y", 2)
	return label


func _fade_black(alpha: float, time: float) -> void:
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_black, "modulate:a", alpha, time)
	await tween.finished


func _wait(time: float) -> void:
	await get_tree().create_timer(time).timeout


func _play(file: String, looping: bool) -> void:
	var stream := load("res://assets/audio/sfx/%s.ogg" % file) as AudioStreamOggVorbis
	if stream == null:
		return
	stream = stream.duplicate() as AudioStreamOggVorbis
	stream.loop = looping
	_sound.stream = stream
	_sound.play()
