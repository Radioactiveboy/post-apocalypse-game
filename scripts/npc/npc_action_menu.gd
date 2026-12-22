class_name NpcActionMenu
extends CanvasLayer
## The small boxed menu that opens when you press the interact key on someone
## who can be more than talked to: Talk, Examine, Fight, Leave (styled like
## LootMenu's). What's on it comes from the NPC: talking if it has a
## conversation, examining if it has examine_text(), fighting if it has
## start_fight(player). NPCs with nothing but a conversation skip the menu
## (see NpcTalkZone). The gang's guards are fighters rather than Npcs, but they
## answer to the same calls (KingsEnforcer).
##
## Keys: W/S or arrows to move, E, Enter or Space to choose, 1 to 4 to choose
## directly, Esc to walk away.

const GROUP := "npc_action_menu"
const MOVE_SOUND := "res://assets/audio/ui/dialogue_move.ogg"
const PICK_SOUND := "res://assets/audio/ui/dialogue_pick.ogg"
const CLOSE_SOUND := "res://assets/audio/ui/dialogue_close.ogg"
## Ignore keys this long after opening, so the E that opened it doesn't also choose.
const OPEN_GRACE_MS := 180
const MENU_WIDTH := 350.0
## How far right of the screen's centre the menu's left edge sits.
const MENU_OFFSET := 120.0
const FIGHT_COLOR := Color(0.95, 0.42, 0.32)

var _npc: Node3D
var _player: Node
var _opened_at := 0
var _had_mouse_captured := false
var _selected := 0
## [id, text, enabled] for each option.
var _options: Array = []

var _shade: ColorRect
var _menu: PanelContainer
var _kicker: Label
var _title: Label
var _status: Label
var _option_list: VBoxContainer
var _examine: Label
var _sound: AudioStreamPlayer


## The options `npc` offers: [id, text, enabled] each.
static func options_for(npc: Node3D) -> Array:
	var options: Array = []
	if npc.dialogue_id != "":
		options.append(["talk", "Talk", true])
	if npc.has_method("examine_text"):
		options.append(["examine", "Examine", true])
	if npc.has_method("start_fight"):
		options.append(["fight", "Fight", true])
	options.append(["leave", "Leave", true])
	return options


## Opens the menu for `npc`, making it the first time it's needed.
static func open_for(npc: Node3D, player: Node) -> void:
	var menu := player.get_tree().get_first_node_in_group(GROUP) as NpcActionMenu
	if menu == null:
		menu = NpcActionMenu.new()
		menu.name = "NpcActionMenu"
		player.get_tree().current_scene.add_child(menu)
	menu.start(npc, player)


func _ready() -> void:
	add_to_group(GROUP)
	layer = 6
	_shade = ColorRect.new()
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_shade.color = Color(0, 0, 0, 0.18)
	add_child(_shade)
	_build()
	_sound = AudioStreamPlayer.new()
	_sound.bus = &"SFX"
	_sound.max_polyphony = 3
	add_child(_sound)
	visible = false


func is_open() -> bool:
	return _npc != null


func _process(_delta: float) -> void:
	if is_open() and (not is_instance_valid(_npc) or _player.stats.dead):
		close()


func start(npc: Node3D, player: Node) -> void:
	if is_open():
		return
	_npc = npc
	_player = player
	_opened_at = Time.get_ticks_msec()
	player.set("input_locked", true)
	_had_mouse_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visible = true
	_play(PICK_SOUND, -8.0)
	_kicker.text = "PERSON"
	_title.text = npc.shown_name().to_upper()
	_status.text = npc.role if DialogueState.knows(npc.npc_id) else ""
	_status.visible = _status.text != ""
	_options = options_for(npc)
	_selected = 0
	_examine.visible = false
	_build_options()
	_menu.modulate.a = 0.0
	_menu.create_tween().tween_property(_menu, "modulate:a", 1.0, 0.14)


func close() -> void:
	if not is_open():
		return
	_play(CLOSE_SOUND, -8.0)
	visible = false
	var player := _player
	_npc = null
	_player = null
	if _had_mouse_captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if is_instance_valid(player):
		player.set("input_locked", false)
		if player.has_method("refresh_prompt"):
			player.refresh_prompt()


func _build() -> void:
	_menu = PanelContainer.new()
	var style := MenuStyle.panel_box()
	style.set_content_margin_all(18.0)
	style.content_margin_left = 22.0
	style.bg_color = Color(0.035, 0.035, 0.04, 0.93)
	_menu.add_theme_stylebox_override("panel", style)
	_menu.custom_minimum_size.x = MENU_WIDTH
	# Beside the person rather than on top of them (as LootMenu).
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.add_child(row)
	var spacer := Control.new()
	spacer.custom_minimum_size.x = MENU_WIDTH + MENU_OFFSET * 2.0
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)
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
	_examine = UiStyle.label("", 13, UiStyle.TEXT)
	_examine.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_examine.custom_minimum_size.x = 300
	_examine.visible = false
	column.add_child(_examine)
	var hint := MenuStyle.label("W S  MOVE   ·   E  CHOOSE   ·   ESC  LEAVE", 9, UiStyle.TEXT_DIM, 600, 2)
	hint.modulate.a = 0.7
	column.add_child(hint)


func _build_options() -> void:
	for child in _option_list.get_children():
		child.queue_free()
	for i in _options.size():
		var option: Array = _options[i]
		var button := Button.new()
		button.text = "%d   %s" % [i + 1, option[1]]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.disabled = not option[2]
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_override("font", MenuStyle.font(600, 1))
		button.add_theme_font_size_override("font_size", 14)
		var accent: Color = FIGHT_COLOR if option[0] == "fight" else MenuStyle.AMBER
		button.add_theme_color_override("font_color", FIGHT_COLOR if option[0] == "fight" else UiStyle.TEXT)
		button.add_theme_color_override("font_hover_color", accent)
		button.add_theme_color_override("font_disabled_color", Color(UiStyle.TEXT_DIM, 0.55))
		var normal := StyleBoxFlat.new()
		normal.bg_color = Color(0, 0, 0, 0)
		normal.border_width_left = 3
		normal.border_color = Color(0, 0, 0, 0)
		normal.content_margin_left = 12
		normal.content_margin_top = 7
		normal.content_margin_bottom = 7
		var lit := normal.duplicate() as StyleBoxFlat
		lit.bg_color = Color(accent, 0.12)
		lit.border_color = accent
		button.add_theme_stylebox_override("normal", lit if i == _selected else normal)
		button.add_theme_stylebox_override("hover", lit)
		button.add_theme_stylebox_override("pressed", lit)
		button.add_theme_stylebox_override("disabled", normal)
		if i == _selected:
			button.add_theme_color_override("font_color", accent)
		button.pressed.connect(_choose.bind(i))
		button.mouse_entered.connect(func() -> void:
			if option[2] and _selected != i:
				_selected = i
				_play(MOVE_SOUND, -14.0)
				_build_options())
		_option_list.add_child(button)


func _move_selection(step: int) -> void:
	var next := _selected
	for _k in _options.size():
		next = posmod(next + step, _options.size())
		if _options[next][2]:
			break
	if next != _selected:
		_selected = next
		_play(MOVE_SOUND, -12.0)
		_build_options()


func _choose(index: int) -> void:
	if index < 0 or index >= _options.size() or not _options[index][2]:
		return
	_play(PICK_SOUND, -8.0)
	var npc := _npc
	var player := _player
	match _options[index][0]:
		"talk":
			close()
			DialogueBox.open_for(npc, player)
		"examine":
			_examine.text = npc.call("examine_text")
			_examine.visible = true
		"fight":
			close()
			npc.call("start_fight", player)
		"leave":
			close()


func _input(event: InputEvent) -> void:
	if not is_open():
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	get_viewport().set_input_as_handled()
	if Time.get_ticks_msec() - _opened_at < OPEN_GRACE_MS:
		return
	if event.is_action_pressed("release_mouse"):
		if _examine.visible:
			_examine.visible = false
		else:
			close()
		return
	match key.physical_keycode:
		KEY_W, KEY_UP:
			_move_selection(-1)
		KEY_S, KEY_DOWN:
			_move_selection(1)
		KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_choose(_selected)
		KEY_1, KEY_2, KEY_3, KEY_4:
			_choose(key.physical_keycode - KEY_1)


func _play(path: String, volume_db: float) -> void:
	var stream := load(path) as AudioStream
	if stream == null:
		return
	_sound.stream = stream
	_sound.volume_db = volume_db
	_sound.play()
