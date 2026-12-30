class_name ChoiceMenu
extends CanvasLayer
## A small boxed menu beside something you've walked up to, in the same
## look as the loot menu: a kicker, a title, a status line, numbered options
## and room for a paragraph of text under them (what Examine says).
##
## Call open_for() with a spec:
##   "kicker", "title", "status", "status_color"
##   "options": Array of [id, text, enabled]
##   "on_choose": Callable(id: String) -> Variant. Return a String to show it
##       under the options and keep the menu open, or anything else to close.
## Keys: W/S or arrows to move, E, Enter or Space to choose, 1 to 6 to choose
## directly, Esc to leave. The player can't move while it's open.

const GROUP := "choice_menu"
const MOVE_SOUND := "res://assets/audio/ui/dialogue_move.ogg"
const PICK_SOUND := "res://assets/audio/ui/dialogue_pick.ogg"
const CLOSE_SOUND := "res://assets/audio/ui/dialogue_close.ogg"
const OPEN_GRACE_MS := 180
const MENU_WIDTH := 350.0
const MENU_OFFSET := 120.0

var _player: Node
var _spec := {}
var _selected := 0
var _opened_at := 0
var _had_mouse_captured := false
var _menu: PanelContainer
var _kicker: Label
var _title: Label
var _status: Label
var _option_list: VBoxContainer
var _text: Label
var _sound: AudioStreamPlayer


static func open_for(player: Node, spec: Dictionary) -> void:
	var menu := player.get_tree().get_first_node_in_group(GROUP) as ChoiceMenu
	if menu == null:
		menu = ChoiceMenu.new()
		menu.name = "ChoiceMenu"
		player.get_tree().current_scene.add_child(menu)
	menu.start(player, spec)


func _ready() -> void:
	add_to_group(GROUP)
	layer = 6
	visible = false
	_sound = AudioStreamPlayer.new()
	_sound.bus = &"SFX"
	add_child(_sound)
	_build()


func is_open() -> bool:
	return _player != null


func start(player: Node, spec: Dictionary) -> void:
	if is_open():
		return
	_player = player
	_spec = spec
	_opened_at = Time.get_ticks_msec()
	player.set("input_locked", true)
	player.prompt_changed.emit("")
	_had_mouse_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_kicker.text = String(spec.get("kicker", "")).to_upper()
	_title.text = String(spec.get("title", "")).to_upper()
	_status.text = spec.get("status", "")
	_status.add_theme_color_override("font_color", spec.get("status_color", UiStyle.TEXT_DIM))
	_text.visible = false
	_selected = 0
	var options: Array = spec.get("options", [])
	while _selected < options.size() - 1 and not options[_selected][2]:
		_selected += 1
	_build_options()
	visible = true
	_play(PICK_SOUND, -8.0)
	_menu.modulate.a = 0.0
	_menu.create_tween().tween_property(_menu, "modulate:a", 1.0, 0.14)


func close() -> void:
	if not is_open():
		return
	_play(CLOSE_SOUND, -8.0)
	visible = false
	var player := _player
	_player = null
	if is_instance_valid(player):
		player.set("input_locked", false)
		if player.has_method("refresh_prompt"):
			player.refresh_prompt()
	if _had_mouse_captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Shows a paragraph under the options, as Examine does.
func show_text(text: String) -> void:
	_text.text = text
	_text.visible = text != ""


## The menu that's open, or null.
static func current(tree: SceneTree) -> ChoiceMenu:
	var menu := tree.get_first_node_in_group(GROUP) as ChoiceMenu
	return menu if menu and menu.is_open() else null


## Changes what it's about, when it has a few things to go through.
func set_heading(title: String, status: String) -> void:
	_title.text = title.to_upper()
	_status.text = status


## Changes what's offered, when choosing something has. Stays on `keep`, if
## that's one of them and it can still be chosen.
func set_options(options: Array, keep := "") -> void:
	_spec["options"] = options
	for i in options.size():
		if options[i][0] == keep:
			_selected = i
	if _selected >= options.size() or not options[_selected][2]:
		_selected = options.size() - 1  # The way out, not the next thing down.
	_build_options()


func _build() -> void:
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.add_child(row)
	var spacer := Control.new()
	spacer.custom_minimum_size.x = MENU_WIDTH + MENU_OFFSET * 2.0
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)
	_menu = PanelContainer.new()
	var style := MenuStyle.panel_box()
	style.set_content_margin_all(18.0)
	style.content_margin_left = 22.0
	style.bg_color = Color(0.035, 0.035, 0.04, 0.93)
	_menu.add_theme_stylebox_override("panel", style)
	_menu.custom_minimum_size.x = MENU_WIDTH
	row.add_child(_menu)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	_menu.add_child(column)
	_kicker = MenuStyle.label("", 10, MenuStyle.AMBER_DIM, 700, 4)
	column.add_child(_kicker)
	_title = MenuStyle.label("", 19, UiStyle.TEXT, 800, 1)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_title)
	_status = UiStyle.label("", 13, UiStyle.TEXT_DIM)
	column.add_child(_status)
	var rule := ColorRect.new()
	rule.color = Color(MenuStyle.AMBER_DIM, 0.45)
	rule.custom_minimum_size.y = 1
	column.add_child(rule)
	_option_list = VBoxContainer.new()
	_option_list.add_theme_constant_override("separation", 2)
	column.add_child(_option_list)
	_text = UiStyle.label("", 13, UiStyle.TEXT)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = 300
	column.add_child(_text)
	var hint := MenuStyle.label("W S  MOVE   ·   E  CHOOSE   ·   ESC  LEAVE", 9, UiStyle.TEXT_DIM, 600, 2)
	hint.modulate.a = 0.7
	column.add_child(hint)


func _build_options() -> void:
	for child in _option_list.get_children():
		child.queue_free()
	var options: Array = _spec.get("options", [])
	for i in options.size():
		var option: Array = options[i]
		var button := Button.new()
		button.text = "%d   %s" % [i + 1, option[1]]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.disabled = not option[2]
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_override("font", MenuStyle.font(600, 1))
		button.add_theme_font_size_override("font_size", 14)
		button.add_theme_color_override("font_color", MenuStyle.AMBER if i == _selected else UiStyle.TEXT)
		button.add_theme_color_override("font_hover_color", MenuStyle.AMBER)
		button.add_theme_color_override("font_disabled_color", Color(UiStyle.TEXT_DIM, 0.55))
		var normal := StyleBoxFlat.new()
		normal.bg_color = Color(0, 0, 0, 0)
		normal.border_width_left = 3
		normal.border_color = Color(0, 0, 0, 0)
		normal.content_margin_left = 12
		normal.content_margin_top = 7
		normal.content_margin_bottom = 7
		var lit := normal.duplicate() as StyleBoxFlat
		lit.bg_color = Color(MenuStyle.AMBER, 0.12)
		lit.border_color = MenuStyle.AMBER
		button.add_theme_stylebox_override("normal", lit if i == _selected else normal)
		button.add_theme_stylebox_override("hover", lit)
		button.add_theme_stylebox_override("pressed", lit)
		button.add_theme_stylebox_override("disabled", normal)
		button.pressed.connect(_choose.bind(i))
		button.mouse_entered.connect(func() -> void:
			if option[2] and _selected != i:
				_selected = i
				_play(MOVE_SOUND, -14.0)
				_build_options())
		_option_list.add_child(button)


func _move(step: int) -> void:
	var options: Array = _spec.get("options", [])
	var next := _selected
	for _k in options.size():
		next = posmod(next + step, options.size())
		if options[next][2]:
			break
	if next != _selected:
		_selected = next
		_play(MOVE_SOUND, -12.0)
		_build_options()


func _choose(index: int) -> void:
	var options: Array = _spec.get("options", [])
	if index < 0 or index >= options.size() or not options[index][2]:
		return
	_play(PICK_SOUND, -8.0)
	var on_choose: Callable = _spec.get("on_choose", Callable())
	var result: Variant = on_choose.call(options[index][0]) if on_choose.is_valid() else null
	if result is String:
		show_text(result)
	else:
		close()


func _input(event: InputEvent) -> void:
	if not is_open():
		return
	var key := event as InputEventKey
	if key == null:
		return
	get_viewport().set_input_as_handled()
	if not key.pressed or key.echo or Time.get_ticks_msec() - _opened_at < OPEN_GRACE_MS:
		return
	if event.is_action_pressed("release_mouse"):
		if _text.visible:
			_text.visible = false
		else:
			close()
		return
	match key.physical_keycode:
		KEY_W, KEY_UP:
			_move(-1)
		KEY_S, KEY_DOWN:
			_move(1)
		KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_choose(_selected)
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
			_choose(key.physical_keycode - KEY_1)


func _play(path: String, volume_db: float) -> void:
	if ResourceLoader.exists(path):
		_sound.stream = load(path)
		_sound.volume_db = volume_db
		_sound.play()
