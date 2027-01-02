class_name DoorMenu
extends CanvasLayer
## The small boxed menu for a flat's front door (ApartmentDoor), styled like
## LootMenu and NpcActionMenu: Knock, Examine, Pick the lock (which needs a
## lockpick and opens LockpickGame; a Digi-Lock takes DigilockGame instead) or, once it's open, Go in, and Leave.
##
## Knocking tells you who's home: whoever's inside answers through the door
## (their words appear under the menu, their voice mutters along), and gets
## shorter with you each time. An empty flat answers with silence, and some
## people just tell you to come in (FlatTenants' "welcome"), which unlocks it.
##
## Keys: W/S or arrows to move, E, Enter or Space to choose, 1 to 4 to choose
## directly, Esc to walk away.

const GROUP := "door_menu"
const MOVE_SOUND := "res://assets/audio/ui/dialogue_move.ogg"
const PICK_SOUND := "res://assets/audio/ui/dialogue_pick.ogg"
const CLOSE_SOUND := "res://assets/audio/ui/dialogue_close.ogg"
const OPEN_GRACE_MS := 180
const MENU_WIDTH := 350.0
const MENU_OFFSET := 120.0
const VOICE_COLOR := Color(1.0, 0.86, 0.62)

var _door: ApartmentDoor
var _player: Node
var _mode := ""  # menu, lockpick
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
var _lockpick: LockpickGame
var _digilock: DigilockGame
var _sound: AudioStreamPlayer
## The knock and the voice behind the door, out on the gallery.
var _knock: AudioStreamPlayer3D
var _voice: AudioStreamPlayer3D


static func open_for(door: ApartmentDoor, player: Node) -> void:
	var menu := player.get_tree().get_first_node_in_group(GROUP) as DoorMenu
	if menu == null:
		menu = DoorMenu.new()
		menu.name = "DoorMenu"
		player.get_tree().current_scene.add_child(menu)
	menu.start(door, player)


func _ready() -> void:
	add_to_group(GROUP)
	layer = 6
	_shade = ColorRect.new()
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_shade.color = Color(0, 0, 0, 0.18)
	add_child(_shade)
	_build()
	_lockpick = LockpickGame.new()
	_lockpick.name = "Lockpick"
	_lockpick.finished.connect(_on_lockpick_finished)
	add_child(_lockpick)
	_digilock = DigilockGame.new()
	_digilock.name = "Digilock"
	_digilock.finished.connect(_on_lockpick_finished)
	add_child(_digilock)
	_sound = AudioStreamPlayer.new()
	_sound.bus = &"SFX"
	_sound.max_polyphony = 3
	add_child(_sound)
	_knock = AudioStreamPlayer3D.new()
	_knock.bus = &"SFX"
	_knock.unit_size = 4.0
	_knock.volume_db = -2.0
	_voice = AudioStreamPlayer3D.new()
	_voice.bus = &"Voices"
	_voice.unit_size = 3.0
	_voice.volume_db = -10.0
	visible = false


func is_open() -> bool:
	return _door != null


func _process(_delta: float) -> void:
	if is_open() and (not is_instance_valid(_door) or _player.stats.dead):
		close()


func start(door: ApartmentDoor, player: Node) -> void:
	if is_open():
		return
	_door = door
	_player = player
	_opened_at = Time.get_ticks_msec()
	player.set("input_locked", true)
	_had_mouse_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visible = true
	_play(PICK_SOUND, -8.0)
	# The knock and the voice come from the door itself.
	for audio: AudioStreamPlayer3D in [_knock, _voice]:
		if audio.get_parent():
			audio.get_parent().remove_child(audio)
		door.add_child(audio)
		audio.position = Vector3(0.0, 1.3, 0.1)
	_show_menu()
	_examine.visible = false
	_menu.modulate.a = 0.0
	_menu.create_tween().tween_property(_menu, "modulate:a", 1.0, 0.14)


func close() -> void:
	if not is_open():
		return
	_play(CLOSE_SOUND, -8.0)
	visible = false
	_menu.visible = false
	_lockpick.visible = false
	_digilock.visible = false
	var player := _player
	_door = null
	_player = null
	_mode = ""
	if _had_mouse_captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if is_instance_valid(player):
		player.set("input_locked", false)
		if player.has_method("refresh_prompt"):
			player.refresh_prompt()


# --- The menu ------------------------------------------------------------------

func _build() -> void:
	_menu = PanelContainer.new()
	var style := MenuStyle.panel_box()
	style.set_content_margin_all(18.0)
	style.content_margin_left = 22.0
	style.bg_color = Color(0.035, 0.035, 0.04, 0.93)
	_menu.add_theme_stylebox_override("panel", style)
	_menu.custom_minimum_size.x = MENU_WIDTH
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
	_kicker = MenuStyle.label("DOOR", 10, MenuStyle.AMBER_DIM, 700, 4)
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
	_menu.visible = false


func _is_digital() -> bool:
	return _door.unit().get("digital", false)


func _show_menu() -> void:
	_mode = "menu"
	_shade.color = Color(0, 0, 0, 0.18)
	var entry := _door.unit()
	var state := Apartments.state_of(_door.unit_id)
	_title.text = _door.title().to_upper()
	var resident: String = entry["name"]
	if _door.is_sealed():
		_status.text = "Welded shut"
		_status.add_theme_color_override("font_color", UiStyle.TEXT_DIM)
	elif Apartments.is_welcome(_door.unit_id):
		_status.text = ("%s  ·  " % resident.capitalize() if resident != "" else "") + "Open to you"
		_status.add_theme_color_override("font_color", Color(0.55, 0.85, 0.55))
	elif state["unlocked"]:
		_status.text = ("%s  ·  " % resident.capitalize() if resident != "" else "") + "Lock picked"
		_status.add_theme_color_override("font_color", Color(0.85, 0.75, 0.4))
	else:
		_status.text = ("%s  ·  " % resident.capitalize() if resident != "" else "") + "Locked  ·  " + (DigiLock.lock_name(int(entry["lock"])) if _is_digital() else Stash.LOCK_NAMES[int(entry["lock"]) - 1])
		_status.add_theme_color_override("font_color", Color(0.9, 0.4, 0.3))

	_options.clear()
	_options.append(["knock", "Knock", true])
	_options.append(["examine", "Examine", true])
	if _door.is_sealed():
		_options.append(["lockpick", "Pick the lock  ·  no lock", false])
	elif state["unlocked"]:
		_options.append(["enter", "Go in", true])
	elif _door.pick_blocked() != "":
		_options.append(["lockpick", "Pick the lock  ·  " + _door.pick_blocked(), false])
	elif _is_digital():
		_options.append(DigiLock.option(_player.inventory))
	else:
		var picks: int = _player.inventory.count("lockpick")
		_options.append(["lockpick", "Pick the lock  (%d)" % picks if picks > 0 else "Pick the lock  ·  no lockpicks", picks > 0])
	_options.append(["leave", "Leave", true])
	_selected = clampi(_selected, 0, _options.size() - 1)
	if not _options[_selected][2]:
		_selected = 0
	_build_options()
	_menu.visible = true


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
		button.add_theme_color_override("font_color", UiStyle.TEXT)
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
		if i == _selected:
			button.add_theme_color_override("font_color", MenuStyle.AMBER)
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
	match _options[index][0]:
		"knock":
			_do_knock()
		"examine":
			_examine.remove_theme_color_override("font_color")
			_examine.text = _door.unit()["examine"]
			_examine.visible = true
		"lockpick":
			_mode = "lockpick"
			_menu.visible = false
			_shade.color = Color(0, 0, 0, 0.0)
			_lockpick.start(int(_door.unit()["lock"]), _player.inventory, _door.title(), _player.progression.bonus("lockpicking"))
		"digilock":
			_mode = "lockpick"
			_menu.visible = false
			_shade.color = Color(0, 0, 0, 0.0)
			_digilock.start(int(_door.unit()["lock"]), _door.title(), _player.progression.bonus("lockpicking"))
		"enter":
			var door := _door
			close()
			door.enter()
		"leave":
			close()


## Three raps on the door, and whatever comes back.
func _do_knock() -> void:
	_knock.stream = Apartments.knock_sound()
	_knock.play()
	var entry := _door.unit()
	var state := Apartments.state_of(_door.unit_id)
	var lines: Array = entry["after"] if state["broken_in"] or state["occupant"] == "angry" else entry["knock"]
	var line: String = lines[mini(int(state["knocks"]), lines.size() - 1)]
	state["knocks"] = int(state["knocks"]) + 1
	if entry.get("welcome", false) and state["occupant"] == "home" and not state["broken_in"]:
		state["unlocked"] = true
		state["invited"] = true
		_selected = 2
		_show_menu()
	var answered: bool = line != "" and state["occupant"] != "dead"
	if state["occupant"] == "dead":
		line = "Nothing. Nobody's going to answer this door again."
	elif line == "":
		line = "Nothing. Nobody's home."
	_examine.text = line
	_examine.add_theme_color_override("font_color", VOICE_COLOR if line.begins_with("\"") else UiStyle.TEXT_DIM)
	_examine.visible = true
	if answered and line.begins_with("\""):
		var kind: String = entry["occupant"]
		var voice: Dictionary = Occupant.kind_of(kind).get("voice", {})
		get_tree().create_timer(0.9).timeout.connect(func() -> void:
			if is_instance_valid(_voice) and _voice.is_inside_tree():
				DialogueVoice.babble(_voice, voice, clampi(line.length() / 4, 3, 12)))


func _on_lockpick_finished(success: bool) -> void:
	if not is_open():
		return
	if success:
		Apartments.state_of(_door.unit_id)["unlocked"] = true
		_player.message.emit("The lock on %s gives way" % _door.title().to_lower())
		_player.progression.reward("lock_picked")
		_selected = 2
		_show_menu()
	else:
		_show_menu()
		if not _is_digital() and _player.inventory.count("lockpick") == 0:
			_examine.text = "You're out of lockpicks."
			_examine.visible = true


func _input(event: InputEvent) -> void:
	if not is_open() or _mode == "lockpick":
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
