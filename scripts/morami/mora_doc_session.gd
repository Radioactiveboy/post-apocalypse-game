class_name MoraDocSession
extends CanvasLayer
## A session in the Mora-Doc's chair (MoraDoc), seen from flat on your back.
## It leans in over you and a panel offers its services: a quick once-over
## that mends your wounds, or the full service, which feeds and waters you
## too and leaves you numb for a while. Paying at the counter first
## (MoraDoc.PREPAID_FLAG) covers the once-over. Then it scans you, gets to
## work with all four arms, says what it found and lets you up.
##
## Nobody lies back with something trying to kill them.
##
## Keys: 1 or 2 to choose (or W/S and E), Esc to get up. The mouse works too.

const PRICE := 25
const FULL_PRICE := 60
## Hunger and thirst are topped up to this by the full service.
const DRIP_LEVEL := 85.0
const PANEL_WIDTH := 600.0
const FOV := 72.0
const LEAN_TIME := 1.6
const SCAN_TIME := 2.6
const WORK_TIME := 4.6
const MOVE_SOUND := "res://assets/audio/ui/dialogue_move.ogg"
const PICK_SOUND := "res://assets/audio/ui/dialogue_pick.ogg"
const INK := Color(0.82, 0.95, 0.92)

const FINDINGS: Array[String] = [
	"Bruising, assorted. Noted. Erased.",
	"Old fracture, left hand. Set by an amateur. Reset.",
	"Parasites: three. Removed: two. The third is load-bearing.",
	"Lungs: mostly hive dust. Within local norms.",
	"Rust in the bloodstream. Yours, mostly.",
	"Foreign object in shoulder. It is now a foreign object in a tray.",
	"Tooth decay: extensive. Not included in this service.",
	"Heart: present. Congratulations.",
	"Synth-starch residue. The patient has been eating at the noodle bar.",
	"Knuckles: repeatedly used. Resurfaced.",
]
const VERDICTS: Array[String] = [
	"Life expectancy: short. Slightly less short than last time.",
	"Patient is adequate. Next.",
	"You are now three percent more alive. Morami thanks you.",
	"Please do not operate machinery, or stairs, for one minute.",
]

## True while anyone's in the chair.
static var busy := false

var _doc: MoraDoc
var _player: Node3D
var _stats: SurvivalStats
var _model: Node3D
var _camera: Camera3D
var _previous_camera: Camera3D
var _had_mouse_captured := false
var _choosing := false
var _selected := 0
var _time := 0.0

var _shade: ColorRect
var _panel: PanelContainer
var _kicker: Label
var _heading: Label
var _services: VBoxContainer
var _buttons: Array[Button] = []
var _log: Label
var _bars := {}
var _hint: Label
var _sound: AudioStreamPlayer


## Sits `player` down, unless they're busy or being chased.
static func begin(doc: MoraDoc, player: Node) -> MoraDocSession:
	if busy or bool(player.get("input_locked")):
		return null
	for enemy in player.get_tree().get_nodes_in_group(GameMusic.ENEMY_GROUP):
		if enemy.has_method("is_engaged") and enemy.call("is_engaged"):
			player.message.emit("Not with someone trying to kill you")
			return null
	var session := MoraDocSession.new()
	session.name = "MoraDocSession"
	session._doc = doc
	session._player = player as Node3D
	player.get_tree().current_scene.add_child(session)
	return session


func _ready() -> void:
	layer = 7
	busy = true
	_stats = _player.get("stats")
	_model = _player.get_node_or_null("Model") as Node3D
	_player.set("input_locked", true)
	_had_mouse_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	_build()
	_lie_back()


func _exit_tree() -> void:
	busy = false


func _process(delta: float) -> void:
	_time += delta
	if _camera:
		# Breathing; a little faster once it starts.
		_camera.position.y = MoraDoc.EYES.y + 0.008 * sin(_time * (1.6 + _doc.working * 2.0))
		_camera.rotation.z = 0.01 * sin(_time * 0.7)
	_show_vitals()


# --- In the chair --------------------------------------------------------------------

func _lie_back() -> void:
	GameMusic.duck(get_tree(), true)
	_previous_camera = get_viewport().get_camera_3d()
	await _fade(_shade, 1.0, 0.3)
	if _model:
		_model.visible = false
	_camera = Camera3D.new()
	_camera.name = "ChairCamera"
	_camera.near = 0.03
	_camera.far = 300.0
	_camera.fov = FOV
	_doc.add_child(_camera)
	_camera.transform = Transform3D(Basis.IDENTITY, MoraDoc.EYES).looking_at(MoraDoc.LOOK)
	_camera.make_current()
	await _fade(_shade, 0.0, 0.5)
	_doc.servo()
	_doc.chirp(5)
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_doc, "lean", 1.0, LEAN_TIME)
	await tween.finished
	_offer()


func _offer() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_choosing = true
	_refresh_services()
	_panel.visible = true
	_fade(_panel, 1.0, 0.25)


func _choose(index: int) -> void:
	if not _choosing or _buttons[index].disabled:
		return
	var price := _price(index)
	var inventory: Inventory = _player.get("inventory")
	if price > 0 and not inventory.remove(Traders.KIN, price):
		return
	if index == 0:
		DialogueState.clear_flag(MoraDoc.PREPAID_FLAG)
	_choosing = false
	_play(PICK_SOUND)
	_operate(index == 1)


func _operate(full: bool) -> void:
	# With what's left after paying.
	_refresh_services()
	_services.visible = false
	_hint.visible = false
	_log.visible = true
	_heading.text = "HOLD STILL"
	_log.text = "Scanning."
	_doc.servo()
	_play("res://assets/audio/sfx/morami_scan.ogg", -10.0)
	var scan := create_tween()
	scan.tween_method(_doc.scan, 0.0, 1.0, SCAN_TIME * 0.6)
	scan.tween_method(_doc.scan, 1.0, 0.0, SCAN_TIME * 0.4)
	await scan.finished
	_doc.scan(-1.0)

	_heading.text = "WORKING"
	_log.text = ""
	_play("res://assets/audio/sfx/moradoc_work.ogg", -8.0)
	create_tween().tween_property(_doc, "working", 1.0, 0.4)
	var findings := FINDINGS.duplicate()
	findings.shuffle()
	var needed := _stats.max_health - _stats.health
	var healed := 0.0
	var lines := 0
	var time := 0.0
	while time < WORK_TIME:
		await get_tree().process_frame
		var delta := get_process_delta_time()
		time += delta
		if lines < 3 and time > lines * WORK_TIME / 3.0:
			_log.text += ("" if lines == 0 else "\n") + findings[lines]
			lines += 1
			_doc.servo()
			if lines == 2:
				_play("res://assets/audio/sfx/moradoc_work.ogg", -8.0)
		var share := needed * smoothstep(0.0, 1.0, minf(time / WORK_TIME, 1.0))
		_stats.heal(share - healed)
		healed = share
	_stats.heal(_stats.max_health)
	if full:
		_stats.eat(maxf(DRIP_LEVEL - _stats.hunger, 0.0))
		_stats.drink(maxf(DRIP_LEVEL - _stats.thirst, 0.0))
		_stats.add_boost("numbrel", Items.DEFS["numbrel"]["boost"])
	_play("res://assets/audio/sfx/moradoc_inject.ogg", -4.0)
	create_tween().tween_property(_doc, "working", 0.0, 0.5)
	_heading.text = "DISCHARGED"
	_log.text = VERDICTS.pick_random()
	_doc.chirp(9)
	await _wait(2.6)
	_player.message.emit("The Mora-Doc has seen to you. " + ("Fed, watered, and you can't feel your face." if full else "Wounds closed."))
	_get_up()


func _leave() -> void:
	if not _choosing:
		return
	_choosing = false
	_doc.chirp(2)
	_get_up()


func _get_up() -> void:
	_fade(_panel, 0.0, 0.2)
	create_tween().tween_property(_doc, "lean", 0.0, 1.4)
	_doc.servo()
	await _fade(_shade, 1.0, 0.5)
	# Beside the chair, on the way out.
	var spot := _doc.to_global(Vector3(1.05, 0.0, -0.2))
	spot.y = _player.global_position.y
	_player.global_position = spot
	_player.set("velocity", Vector3.ZERO)
	if _model:
		_model.visible = true
	if is_instance_valid(_previous_camera):
		_previous_camera.make_current()
	_camera.queue_free()
	_camera = null
	GameMusic.duck(get_tree(), false)
	await _fade(_shade, 0.0, 0.4)
	_player.set("input_locked", false)
	if _player.has_method("refresh_prompt"):
		_player.call("refresh_prompt")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if _had_mouse_captured else Input.MOUSE_MODE_VISIBLE
	queue_free()


# --- The panel -----------------------------------------------------------------------

func _price(index: int) -> int:
	if index == 1:
		return FULL_PRICE
	return 0 if DialogueState.has_flag(MoraDoc.PREPAID_FLAG) else PRICE


func _refresh_services() -> void:
	var inventory: Inventory = _player.get("inventory")
	var kin := inventory.count(Traders.KIN)
	_kicker.text = "MORA-DOC MK IV   ·   YOU HAVE %d KIN" % kin
	for i in 2:
		var price := _price(i)
		var title: String = ["QUICK ONCE-OVER", "FULL SERVICE"][i]
		_buttons[i].text = "%d   %s   ·   %s" % [i + 1, title, "PAID" if price == 0 else "%d KIN" % price]
		_buttons[i].disabled = kin < price
	_selected = 0 if not _buttons[0].disabled else -1
	_highlight()


func _highlight() -> void:
	for i in 2:
		_style_service(_buttons[i], i == _selected)


func _select(step: int) -> void:
	var next := clampi(_selected + step, 0, 1)
	if next != _selected and not _buttons[next].disabled:
		_selected = next
		_play(MOVE_SOUND, -12.0)
		_highlight()


func _show_vitals() -> void:
	for key: String in _bars:
		var most: float = _stats.max_health if key == "health" else SurvivalStats.MAX_VALUE
		var now: float = _stats.get(key)
		(_bars[key][0] as ColorRect).anchor_right = clampf(now / most, 0.0, 1.0)
		(_bars[key][1] as Label).text = "%d%%" % roundi(now / most * 100.0)


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null:
		return
	get_viewport().set_input_as_handled()
	if not _choosing or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_1:
			_choose(0)
		KEY_2:
			_choose(1)
		KEY_W, KEY_UP:
			_select(-1)
		KEY_S, KEY_DOWN:
			_select(1)
		KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if _selected >= 0:
				_choose(_selected)
		KEY_ESCAPE:
			_leave()


func _build() -> void:
	_shade = ColorRect.new()
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.color = Color(0.01, 0.02, 0.02)
	_shade.modulate.a = 0.0
	add_child(_shade)
	_panel = PanelContainer.new()
	var style := MenuStyle.panel_box()
	style.set_content_margin_all(22.0)
	style.bg_color = Color(0.012, 0.028, 0.03, 0.9)
	style.border_color = Color(MoramiKit.JADE, 0.75)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.offset_left = -PANEL_WIDTH / 2.0
	_panel.offset_right = PANEL_WIDTH / 2.0
	_panel.offset_bottom = -44.0
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.modulate.a = 0.0
	_panel.visible = false
	add_child(_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 9)
	_panel.add_child(column)
	_kicker = MenuStyle.label("", 10, Color(MoramiKit.JADE, 0.8), 700, 3)
	column.add_child(_kicker)
	_heading = MenuStyle.label("HOW MAY I PROLONG YOU?", 20, INK, 700, 1)
	column.add_child(_heading)
	_add_bar(column, "health", "WOUNDS", Color(0.9, 0.3, 0.26))
	_add_bar(column, "hunger", "FOOD", Color(0.86, 0.64, 0.32))
	_add_bar(column, "thirst", "WATER", Color(0.36, 0.66, 0.95))
	var rule := ColorRect.new()
	rule.color = Color(MoramiKit.JADE, 0.3)
	rule.custom_minimum_size.y = 1
	column.add_child(rule)
	_services = VBoxContainer.new()
	_services.add_theme_constant_override("separation", 4)
	column.add_child(_services)
	for i in 2:
		var button := Button.new()
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_override("font", MenuStyle.font(650, 1))
		button.add_theme_font_size_override("font_size", 15)
		button.pressed.connect(_choose.bind(i))
		button.mouse_entered.connect(func() -> void:
			if not button.disabled and _selected != i:
				_selected = i
				_highlight())
		_services.add_child(button)
		_buttons.append(button)
		var about := UiStyle.label(["Closes your wounds. All of them.", "Wounds closed, belly and water topped up, and Numbrel for the walk home."][i], 13, Color(INK, 0.62))
		var margin := MarginContainer.new()
		margin.add_theme_constant_override("margin_left", 44)
		margin.add_child(about)
		_services.add_child(margin)
	_log = UiStyle.label("", 15, INK)
	_log.custom_minimum_size.y = 72.0
	_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log.visible = false
	column.add_child(_log)
	_hint = MenuStyle.label("W S  MOVE   ·   E  CHOOSE   ·   ESC  GET UP", 9, Color(INK, 0.5), 600, 2)
	column.add_child(_hint)
	_sound = AudioStreamPlayer.new()
	_sound.bus = &"SFX"
	_sound.max_polyphony = 3
	add_child(_sound)


func _style_service(button: Button, lit: bool) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(MoramiKit.JADE, 0.13 if lit else 0.0)
	box.border_width_left = 3
	box.border_color = MoramiKit.JADE if lit else Color(0, 0, 0, 0)
	box.content_margin_left = 12
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, box)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, MoramiKit.JADE if lit else INK)
	button.add_theme_color_override("font_disabled_color", Color(INK, 0.35))


func _add_bar(column: VBoxContainer, key: String, title: String, color: Color) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	column.add_child(row)
	var name_label := MenuStyle.label(title, 11, Color(INK, 0.7), 600, 1)
	name_label.custom_minimum_size.x = 78.0
	row.add_child(name_label)
	var track := ColorRect.new()
	track.color = Color(0.07, 0.13, 0.13)
	track.custom_minimum_size.y = 8.0
	track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(track)
	var fill := ColorRect.new()
	fill.color = color
	fill.anchor_bottom = 1.0
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(fill)
	var text := UiStyle.label("", 13, INK)
	text.custom_minimum_size.x = 48.0
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(text)
	_bars[key] = [fill, text]


func _fade(control: Control, alpha: float, time: float) -> Signal:
	var tween := create_tween()
	tween.tween_property(control, "modulate:a", alpha, time)
	return tween.finished


func _wait(time: float) -> Signal:
	return get_tree().create_timer(time).timeout


func _play(path: String, volume_db := -8.0) -> void:
	if ResourceLoader.exists(path):
		_sound.stream = load(path)
		_sound.volume_db = volume_db
		_sound.play()
