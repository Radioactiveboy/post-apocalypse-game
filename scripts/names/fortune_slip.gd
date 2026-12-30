class_name FortuneSlip
extends CanvasLayer
## The fortune the machine's printed you (Luck), run out over the screen on
## till paper: its number, how good it is, a verse and what it does. A bad one
## can be tied to the cables from here. The player can't move while it's open.
##
## Keys: A/D or arrows to move, E, Enter or Space to choose, Esc to keep it.

const GROUP := "fortune_slip"
const SIZE := Vector2(380.0, 610.0)
const PAPER := Color(0.8, 0.81, 0.76)
const INK := Color(0.1, 0.1, 0.14)
const FADED := Color(0.1, 0.1, 0.14, 0.7)
const SEAL := Color(0.68, 0.12, 0.08)
const NUMERALS := "〇一二三四五六七八九"
const RUSTLE := "res://assets/audio/ui/dialogue_open.ogg"
const CLOSE_SOUND := "res://assets/audio/ui/dialogue_close.ogg"

var _player: Node
var _tie := Callable()
var _buttons: Array[Button] = []
var _selected := 0
var _ready_to_read := false
var _had_mouse_captured := false
var _shade: ColorRect
var _paper: PanelContainer


## Shows the fortune in hand after `wait` seconds. `tie` is called if they
## tie it up.
static func open_for(player: Node, tie: Callable, wait := 0.0) -> void:
	if not Luck.has_fortune() or player.get_tree().get_first_node_in_group(GROUP):
		return
	var slip := FortuneSlip.new()
	slip.name = "FortuneSlip"
	slip._player = player
	slip._tie = tie
	player.get_tree().current_scene.add_child(slip)
	slip._unroll(wait)


func _ready() -> void:
	add_to_group(GROUP)
	layer = 7
	_shade = ColorRect.new()
	_shade.color = Color(0.0, 0.0, 0.0, 0.62)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.modulate.a = 0.0
	add_child(_shade)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	_paper = PanelContainer.new()
	_paper.custom_minimum_size = SIZE
	_paper.pivot_offset = Vector2(SIZE.x / 2.0, 0.0)
	var sheet := StyleBoxFlat.new()
	sheet.bg_color = PAPER
	sheet.set_content_margin_all(26.0)
	sheet.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	sheet.shadow_size = 26
	_paper.add_theme_stylebox_override("panel", sheet)
	_paper.modulate.a = 0.0
	centre.add_child(_paper)
	var frame := PanelContainer.new()
	var rule := StyleBoxFlat.new()
	rule.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	rule.border_color = Color(INK, 0.55)
	rule.border_width_top = 2
	rule.border_width_bottom = 2
	rule.set_content_margin_all(14.0)
	frame.add_theme_stylebox_override("panel", rule)
	_paper.add_child(frame)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	frame.add_child(column)
	_fill(column)


func _fill(column: VBoxContainer) -> void:
	var fortune := Luck.fortune()
	column.add_child(_line("慰霊堂 御籤機 04", 22, INK, true))
	column.add_child(_line("第%s番" % numeral(int(Luck.state.get("number", 1))), 22, INK, true))
	column.add_child(_line(fortune["kanji"], 118, SEAL if float(fortune["value"]) > 0.0 else INK, true))
	column.add_child(_line(String(fortune["name"]).to_upper(), 22, INK))
	var bar := ColorRect.new()
	bar.color = Color(SEAL, 0.6)
	bar.custom_minimum_size = Vector2(0.0, 1.0)
	column.add_child(bar)
	var verses: Array = fortune["verses"]
	var verse := _line(verses[int(Luck.state.get("verse", 0)) % verses.size()], 16, INK)
	verse.size_flags_vertical = Control.SIZE_EXPAND_FILL
	verse.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	column.add_child(verse)
	column.add_child(_line(Luck.effect(), 12, FADED))
	var gap := Control.new()
	gap.custom_minimum_size.y = 6.0
	column.add_child(gap)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	column.add_child(row)
	_add_button(row, "KEEP IT", _close)
	if Luck.can_tie():
		_add_button(row, "TIE IT TO THE CABLES", _tie_it)
	_show_selected()
	var code := TillMarks.new()
	code.custom_minimum_size = Vector2(0.0, 30.0)
	column.add_child(code)


## The bars along the foot, and bands across where the head's worn out.
class TillMarks extends Control:
	func _draw() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = int(Luck.state.get("number", 1))
		var x := 0.0
		while x < size.x - 6.0:
			var wide := float(rng.randi_range(1, 5))
			draw_rect(Rect2(x, 6.0, wide, size.y - 6.0), INK)
			x += wide + rng.randi_range(2, 5)
		for i in 3:
			draw_rect(Rect2(size.x * rng.randf(), -520.0, rng.randf_range(1.0, 3.0), 555.0), Color(PAPER, 0.75))


func _line(words: String, font_size: int, color: Color, brush := false) -> Label:
	var label := Label.new()
	label.text = words
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_font_override("font", load(HallKit.DOTS) if brush else load(HallKit.TECH))
	if not brush:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = SIZE.x - 92.0
	return label


func _add_button(row: HBoxContainer, words: String, action: Callable) -> void:
	var button := Button.new()
	button.text = words
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_override("font", MenuStyle.font(700, 1))
	button.add_theme_font_size_override("font_size", 12)
	button.pressed.connect(func() -> void:
		if _ready_to_read:
			action.call())
	var index := _buttons.size()
	button.mouse_entered.connect(func() -> void:
		_selected = index
		_show_selected())
	row.add_child(button)
	_buttons.append(button)


func _show_selected() -> void:
	for i in _buttons.size():
		var on := i == _selected
		var box := StyleBoxFlat.new()
		box.bg_color = SEAL if on else Color(0.0, 0.0, 0.0, 0.0)
		box.border_color = SEAL
		box.set_border_width_all(1)
		box.content_margin_left = 12.0
		box.content_margin_right = 12.0
		box.content_margin_top = 8.0
		box.content_margin_bottom = 8.0
		for state: String in ["normal", "hover", "pressed"]:
			_buttons[i].add_theme_stylebox_override(state, box)
		for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			_buttons[i].add_theme_color_override(state, PAPER if on else INK)


func _unroll(wait: float) -> void:
	_player.set("input_locked", true)
	_player.emit_signal("prompt_changed", "")
	_had_mouse_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	_paper.scale = Vector2(1.0, 0.04)
	var tween := create_tween()
	tween.tween_interval(maxf(wait, 0.01))
	tween.tween_callback(func() -> void:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_play(RUSTLE))
	tween.tween_property(_shade, "modulate:a", 1.0, 0.2)
	tween.parallel().tween_property(_paper, "modulate:a", 1.0, 0.1)
	tween.parallel().tween_property(_paper, "scale:y", 1.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: _ready_to_read = true)


func _tie_it() -> void:
	if _tie.is_valid():
		_tie.call()
	_player.emit_signal("message", "Tied to the cables. Half of it stays here.")
	_close()


func _close() -> void:
	if not _ready_to_read:
		return
	_ready_to_read = false
	remove_from_group(GROUP)
	_play(CLOSE_SOUND)
	if is_instance_valid(_player):
		_player.set("input_locked", false)
		if _player.has_method("refresh_prompt"):
			_player.call("refresh_prompt")
	if _had_mouse_captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var tween := create_tween()
	tween.tween_property(_paper, "modulate:a", 0.0, 0.2)
	tween.parallel().tween_property(_shade, "modulate:a", 0.0, 0.2)
	tween.tween_interval(0.4)  # (The sound's on this node.)
	tween.tween_callback(queue_free)


func _input(event: InputEvent) -> void:
	if not is_in_group(GROUP):
		return
	var key := event as InputEventKey
	if key == null:
		return
	get_viewport().set_input_as_handled()
	if not key.pressed or key.echo or not _ready_to_read:
		return
	if event.is_action_pressed("release_mouse"):
		_close()
		return
	match key.physical_keycode:
		KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT:
			_selected = (_selected + 1) % _buttons.size()
			_show_selected()
		KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_buttons[_selected].pressed.emit()


func _play(path: String) -> void:
	var sound := AudioStreamPlayer.new()
	sound.bus = &"SFX"
	sound.stream = load(path)
	sound.volume_db = -8.0
	add_child(sound)
	sound.play()


## 1 to 99 the way it's written: 四十一.
static func numeral(number: int) -> String:
	var tens := number / 10
	var units := number % 10
	var words := ""
	if tens > 0:
		words = ("" if tens == 1 else NUMERALS[tens]) + "十"
	return words + (NUMERALS[units] if units > 0 or tens == 0 else "")
