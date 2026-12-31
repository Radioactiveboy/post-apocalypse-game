class_name OptionsPanel
extends PanelContainer
## Options window: volumes, display and controls. Changes apply at once and
## are saved by GameSettings. Usable from the main menu and, later, a pause menu.

signal closed

const VOLUME_ROWS := [["Master", "Master volume"], ["Music", "Music"], ["SFX", "Effects"], ["Ambience", "Ambience"], ["Voices", "Voices"]]

## Played when the effects slider is let go, so the player hears the level.
var sfx_preview: AudioStreamPlayer

var _back: Button
var _first_person: CheckButton


func _ready() -> void:
	add_theme_stylebox_override("panel", MenuStyle.panel_box())
	custom_minimum_size = Vector2(460, 0)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	add_child(column)

	column.add_child(MenuStyle.label("OPTIONS", 26, MenuStyle.AMBER, 800, 4))
	column.add_child(_rule())

	column.add_child(_section("AUDIO"))
	for row: Array in VOLUME_ROWS:
		var bus: String = row[0]
		var slider := _slider_row(column, row[1], 0.0, 1.0, 0.01, GameSettings.get_volume(bus), _percent)
		slider.value_changed.connect(func(value: float) -> void: GameSettings.set_volume(bus, value))
		if bus == "SFX" or bus == "Master":
			slider.drag_ended.connect(func(_changed: bool) -> void: _preview_sfx())

	column.add_child(_section("DISPLAY"))
	var full := CheckButton.new()
	full.text = "Full screen"
	full.button_pressed = GameSettings.fullscreen
	MenuStyle.style_check(full)
	full.toggled.connect(GameSettings.set_fullscreen)
	column.add_child(full)
	_first_person = CheckButton.new()
	_first_person.text = "First person view  [V]"
	_first_person.button_pressed = GameSettings.first_person
	MenuStyle.style_check(_first_person)
	_first_person.toggled.connect(GameSettings.set_first_person)
	column.add_child(_first_person)
	var effects := _slider_row(column, "Screen effects", 0.0, 1.0, 0.05, GameSettings.screen_effects, _percent)
	effects.value_changed.connect(GameSettings.set_screen_effects)
	var quality := _slider_row(column, "Graphics quality", 0.0, GameSettings.QUALITY_LEVELS.size() - 1, 1.0,
		GameSettings.QUALITY_LEVELS.find(GameSettings.graphics_quality),
		func(value: float) -> String: return GameSettings.QUALITY_LEVELS[roundi(value)].capitalize())
	quality.value_changed.connect(func(value: float) -> void: GameSettings.set_graphics_quality(GameSettings.QUALITY_LEVELS[roundi(value)]))

	column.add_child(_section("CONTROLS"))
	var mouse := _slider_row(column, "Mouse sensitivity", 0.2, 3.0, 0.05, GameSettings.mouse_sensitivity,
		func(value: float) -> String: return "%.2fx" % value)
	mouse.value_changed.connect(GameSettings.set_mouse_sensitivity)

	var spacer := Control.new()
	spacer.custom_minimum_size.y = 8
	column.add_child(spacer)
	_back = Button.new()
	_back.text = "BACK"
	MenuStyle.style_panel_button(_back)
	_back.size_flags_horizontal = Control.SIZE_SHRINK_END
	_back.pressed.connect(close)
	column.add_child(_back)


func open() -> void:
	# V may have changed it since.
	_first_person.set_pressed_no_signal(GameSettings.first_person)
	show()
	_back.grab_focus.call_deferred()


func close() -> void:
	hide()
	GameSettings.save()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("release_mouse")):
		get_viewport().set_input_as_handled()
		close()


func _preview_sfx() -> void:
	if sfx_preview:
		sfx_preview.play()


func _section(text: String) -> Control:
	var box := MarginContainer.new()
	box.add_theme_constant_override("margin_top", 8)
	box.add_child(MenuStyle.label(text, 13, MenuStyle.STEEL_DIM, 700, 3))
	return box


func _rule() -> Control:
	var rule := ColorRect.new()
	rule.color = Color(MenuStyle.AMBER_DIM, 0.5)
	rule.custom_minimum_size.y = 1
	return rule


func _slider_row(parent: Control, text: String, low: float, high: float, step: float, value: float,
		format: Callable) -> HSlider:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var name_label := MenuStyle.label(text, 15, MenuStyle.STEEL, 500)
	name_label.custom_minimum_size.x = 190
	row.add_child(name_label)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.value = value
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	MenuStyle.style_slider(slider)
	row.add_child(slider)
	var readout := MenuStyle.label(format.call(value), 14, MenuStyle.AMBER, 600)
	readout.custom_minimum_size.x = 64
	readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(readout)
	slider.value_changed.connect(func(v: float) -> void: readout.text = format.call(v))
	parent.add_child(row)
	return slider


func _percent(value: float) -> String:
	return "%d%%" % roundi(value * 100.0)
