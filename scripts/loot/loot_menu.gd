class_name LootMenu
extends CanvasLayer
## What happens when you press the interact key on a container or a body.
##
## First a small boxed menu beside it: Search, Examine and, when it's locked,
## Pick the lock (which needs a lockpick and opens LockpickGame). Search opens
## the loot window: the container's contents next to your backpack, or for a
## body (Corpse) its clothes on a figure, like your own equipment tab, and
## its pockets. Click an item to take it, or one of yours to leave it there.
##
## Keys in the menu: W/S or arrows to move, E, Enter or Space to choose,
## 1 to 4 to choose directly, Esc to walk away. In the loot window: R takes
## everything, E or Esc closes. The player can't move while it's open.

const GROUP := "loot_menu"
const MOVE_SOUND := "res://assets/audio/ui/dialogue_move.ogg"
const PICK_SOUND := "res://assets/audio/ui/dialogue_pick.ogg"
const CLOSE_SOUND := "res://assets/audio/ui/dialogue_close.ogg"
## Ignore keys this long after opening, so the E that opened it doesn't also choose.
const OPEN_GRACE_MS := 180
const LOOT_COLUMNS := 5
const BACKPACK_COLUMNS := 6
const LEFT_SLOTS: Array[String] = ["head", "face", "torso", "back"]
const RIGHT_SLOTS: Array[String] = ["hands", "legs", "feet"]
const BODY_PREVIEW := Vector2i(200, 310)
const MENU_WIDTH := 350.0
## How far right of the screen's centre the menu's left edge sits.
const MENU_OFFSET := 120.0

var _stash: Stash
var _player: Node
var _mode := ""  # menu, loot, lockpick
var _opened_at := 0
var _had_mouse_captured := false
var _selected := 0
## [id, text, enabled] for each option on the menu.
var _options: Array = []

var _shade: ColorRect
var _menu: PanelContainer
var _kicker: Label
var _menu_title: Label
var _menu_status: Label
var _option_list: VBoxContainer
var _examine: Label
var _window: Control
var _lockpick: LockpickGame
var _digilock: DigilockGame
var _sound: AudioStreamPlayer
## Loot window parts, rebuilt each time it opens.
var _loot_slots: Array[ItemSlot] = []
var _worn_slots := {}  # equipment slot -> ItemSlot
var _pack_slots: Array[ItemSlot] = []
var _weight_bar: ProgressBar
var _weight_label: Label
var _loot_note: Label


## Opens the menu for a container, making the menu the first time it's needed.
static func open_for(stash: Stash, player: Node) -> void:
	var menu := player.get_tree().get_first_node_in_group(GROUP) as LootMenu
	if menu == null:
		menu = LootMenu.new()
		menu.name = "LootMenu"
		player.get_tree().current_scene.add_child(menu)
	menu.start(stash, player)


## True while any loot menu, window or lock is up.
static func is_busy(tree: SceneTree) -> bool:
	var menu := tree.get_first_node_in_group(GROUP) as LootMenu
	return menu != null and menu.is_open()


func _ready() -> void:
	add_to_group(GROUP)
	layer = 6
	_shade = ColorRect.new()
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_shade.color = Color(0, 0, 0, 0.0)
	add_child(_shade)
	_build_menu()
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
	visible = false


func is_open() -> bool:
	return _stash != null


func _process(_delta: float) -> void:
	# Killed mid-search: drop everything.
	if is_open() and (not is_instance_valid(_stash) or _player.stats.dead):
		close()


func start(stash: Stash, player: Node) -> void:
	if is_open():
		return
	_stash = stash
	_player = player
	_opened_at = Time.get_ticks_msec()
	player.set("input_locked", true)
	player.prompt_changed.emit("")
	_had_mouse_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visible = true
	_play(PICK_SOUND, -8.0)
	_show_menu()


func close() -> void:
	if not is_open():
		return
	_play(CLOSE_SOUND, -8.0)
	_clear_window()
	_menu.visible = false
	_lockpick.visible = false
	_digilock.visible = false
	visible = false
	var player := _player
	_stash = null
	_player = null
	_mode = ""
	if is_instance_valid(player):
		player.set("input_locked", false)
		if player.has_method("refresh_prompt"):
			player.refresh_prompt()
	if _had_mouse_captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# --- The little menu ---------------------------------------------------------------

func _build_menu() -> void:
	_menu = PanelContainer.new()
	var style := MenuStyle.panel_box()
	style.set_content_margin_all(18.0)
	style.content_margin_left = 22.0
	style.bg_color = Color(0.035, 0.035, 0.04, 0.93)
	_menu.add_theme_stylebox_override("panel", style)
	_menu.custom_minimum_size.x = MENU_WIDTH
	# Centred on screen, then pushed right by an empty spacer so it sits
	# beside the thing you're looking at rather than on top of it.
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
	_menu_title = MenuStyle.label("", 19, UiStyle.TEXT, 800, 1)
	_menu_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_menu_title)
	_menu_status = UiStyle.label("", 13, UiStyle.TEXT_DIM)
	column.add_child(_menu_status)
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


func _show_menu() -> void:
	_mode = "menu"
	_clear_window()
	_shade.color = Color(0, 0, 0, 0.18)
	var corpse := _stash as Corpse
	_kicker.text = "BODY" if corpse else "CONTAINER"
	_menu_title.text = _stash.title().to_upper()
	if corpse:
		_menu_status.text = "Dead"
		_menu_status.add_theme_color_override("font_color", Color(0.8, 0.3, 0.25))
	elif _stash.locked:
		_menu_status.text = "Locked  ·  " + _stash.lock_name()
		_menu_status.add_theme_color_override("font_color", Color(0.9, 0.4, 0.3))
	elif _stash.searched and _stash.contents.is_empty():
		_menu_status.text = "Empty"
		_menu_status.add_theme_color_override("font_color", UiStyle.TEXT_DIM)
	else:
		_menu_status.text = "Lock picked" if _stash.picked else ("Searched" if _stash.searched else "Not searched yet")
		_menu_status.add_theme_color_override("font_color", Color(0.85, 0.75, 0.4) if _stash.picked else UiStyle.TEXT_DIM)

	_options.clear()
	if corpse:
		_options.append(["search", "Search the body", true])
	elif _stash.locked:
		var picks: int = _player.inventory.count("lockpick")
		if _stash.digital:
			_options.append(DigiLock.option(_player.inventory))
		else:
			_options.append(["lockpick", "Pick the lock  (%d)" % picks if picks > 0 else "Pick the lock  ·  no lockpicks", picks > 0])
		_options.append(["search", "Search  ·  locked", false])
	else:
		_options.append(["search", "Search", true])
	_options.append(["examine", "Examine", true])
	_options.append(["leave", "Leave", true])
	_selected = 0
	while _selected < _options.size() - 1 and not _options[_selected][2]:
		_selected += 1
	_build_options()
	_examine.visible = false
	_menu.visible = true
	_menu.modulate.a = 0.0
	_menu.create_tween().tween_property(_menu, "modulate:a", 1.0, 0.14)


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
		"search":
			_open_window()
		"examine":
			_examine.text = _stash.examine_text()
			_examine.visible = true
		"lockpick":
			_mode = "lockpick"
			_menu.visible = false
			_shade.color = Color(0, 0, 0, 0.0)
			_lockpick.start(_stash.lock_level, _player.inventory, _stash.title(), _player.progression.bonus("lockpicking"))
		"digilock":
			_mode = "lockpick"
			_menu.visible = false
			_shade.color = Color(0, 0, 0, 0.0)
			_digilock.start(_stash.lock_level, _stash.title(), _player.progression.bonus("lockpicking"))
		"leave":
			close()


func _on_lockpick_finished(success: bool) -> void:
	if not is_open():
		return
	if success:
		_stash.locked = false
		_stash.picked = true
		_player.message.emit("The %s's lock gives way" % _stash.label)
		_player.progression.reward("lock_picked")
		_show_menu()
	else:
		_show_menu()
		if not _stash.digital and _player.inventory.count("lockpick") == 0:
			_examine.text = "You're out of lockpicks."
			_examine.visible = true


# --- The loot window ---------------------------------------------------------------

func _open_window() -> void:
	_mode = "loot"
	_menu.visible = false
	_shade.color = Color(0, 0, 0, 0.5)
	if not _stash.searched:
		Luck.sweeten(_stash.contents)
	_stash.searched = true
	_play_stream(LootSounds.rummage(), -6.0)
	_clear_window()

	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", MenuArt.frame_box(26.0))
	frame.set_anchors_preset(Control.PRESET_CENTER)
	frame.grow_horizontal = Control.GROW_DIRECTION_BOTH
	frame.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(frame)
	_window = frame

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	frame.add_child(column)
	var header := HBoxContainer.new()
	var corpse := _stash as Corpse
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", 0)
	names.add_child(MenuStyle.label("STRIPPING THE BODY" if corpse else "SEARCHING", 10, MenuStyle.AMBER_DIM, 700, 4))
	names.add_child(MenuStyle.label(_stash.title().to_upper(), 22, UiStyle.TEXT, 800, 2))
	header.add_child(names)
	column.add_child(header)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	column.add_child(row)
	row.add_child(_build_body_panel(corpse) if corpse else _build_contents_panel())
	row.add_child(_build_backpack_panel())

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	_loot_note = UiStyle.label("Click to take  ·  click your own things to leave them here", 12, UiStyle.TEXT_DIM)
	_loot_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(_loot_note)
	var take_all := Button.new()
	take_all.text = "TAKE ALL  [R]"
	UiStyle.style_button(take_all)
	take_all.pressed.connect(_take_all)
	footer.add_child(take_all)
	var done := Button.new()
	done.text = "CLOSE  [ESC]"
	UiStyle.style_button(done)
	done.pressed.connect(close)
	footer.add_child(done)
	column.add_child(footer)

	_player.inventory.changed.connect(_refresh_window)
	if corpse:
		corpse.equipment.changed.connect(_refresh_window)
	_refresh_window()
	frame.modulate.a = 0.0
	frame.create_tween().tween_property(frame, "modulate:a", 1.0, 0.15)


func _build_contents_panel() -> Control:
	var grid := _grid(LOOT_COLUMNS)
	var slots := maxi(10, ceili(_stash.stacks().size() / float(LOOT_COLUMNS)) * LOOT_COLUMNS)
	for i in slots:
		var slot := _slot("loot", i, 72.0)
		_loot_slots.append(slot)
		grid.add_child(slot)
	var panel := MenuArt.framed(grid, "Inside")
	panel.custom_minimum_size.x = 440
	return panel


## A body laid out like the equipment tab: worn slots down each side of the
## figure, and their pockets underneath.
func _build_body_panel(corpse: Corpse) -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	body.add_child(_worn_column(LEFT_SLOTS))
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiStyle.box(Color(0, 0, 0, 1), UiStyle.EDGE_DIM, 1, 2))
	frame.clip_contents = true
	var wall := MenuArt.cover(MenuArt.LINEUP)
	wall.modulate = Color(0.5, 0.3, 0.27)
	frame.add_child(wall)
	var preview := CharacterPreview.new(corpse.model_path, corpse.equipment, BODY_PREVIEW)
	preview.dress = corpse.look
	preview.wounds_of = corpse.get_parent()
	preview.set_mood(Color(1.0, 0.55, 0.45), Color(0.45, 0.5, 0.7))
	frame.add_child(preview)
	body.add_child(frame)
	body.add_child(_worn_column(RIGHT_SLOTS))
	column.add_child(body)
	column.add_child(MenuArt.heading_label("Pockets", 12))
	var grid := _grid(6)
	var slots := maxi(6, ceili(_stash.stacks().size() / 6.0) * 6)
	for i in slots:
		var slot := _slot("loot", i, 52.0)
		_loot_slots.append(slot)
		grid.add_child(slot)
	column.add_child(grid)
	return MenuArt.framed(column, "On the body")


func _worn_column(slots: Array[String]) -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	for id in slots:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 2)
		var slot := _slot("worn", id, 60.0)
		slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_worn_slots[id] = slot
		cell.add_child(slot)
		var label := UiStyle.label(Equipment.slot_name(id), 11, UiStyle.TEXT_DIM)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.custom_minimum_size.x = 76
		cell.add_child(label)
		column.add_child(cell)
	return column


func _build_backpack_panel() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	var grid := _grid(BACKPACK_COLUMNS)
	for i in Inventory.SLOT_COUNT:
		var slot := _slot("backpack", i, 52.0)
		_pack_slots.append(slot)
		grid.add_child(slot)
	column.add_child(grid)
	var weight := HBoxContainer.new()
	weight.add_theme_constant_override("separation", 8)
	weight.add_child(UiStyle.title("Weight", 11, UiStyle.TEXT_DIM))
	_weight_bar = ProgressBar.new()
	_weight_bar.max_value = Inventory.MAX_WEIGHT
	_weight_bar.show_percentage = false
	_weight_bar.custom_minimum_size = Vector2(90, 10)
	_weight_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_weight_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_weight_bar.add_theme_stylebox_override("background", UiStyle.box(Color(0, 0, 0, 0.55), UiStyle.EDGE_DIM, 1, 2))
	_weight_bar.add_theme_stylebox_override("fill", UiStyle.box(Color(0.45, 0.65, 0.35), Color(0, 0, 0, 0), 1, 2))
	weight.add_child(_weight_bar)
	_weight_label = UiStyle.label("", 13)
	weight.add_child(_weight_label)
	column.add_child(weight)
	return MenuArt.framed(column, "Your backpack")


func _grid(columns: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	return grid


func _slot(kind: String, key: Variant, size: float) -> ItemSlot:
	var slot := ItemSlot.new(kind, key)
	slot.custom_minimum_size = Vector2(size, size)
	slot.click_to_act = true
	slot.clicked.connect(_on_slot_clicked)
	slot.dropped_on.connect(_on_slot_dropped)
	return slot


func _refresh_window() -> void:
	if _window == null or _stash == null:
		return
	var stacks := _stash.stacks()
	for i in _loot_slots.size():
		var stack: Dictionary = stacks[i] if i < stacks.size() else {}
		_loot_slots[i].set_item(stack.get("id", ""), stack.get("count", 0))
	var corpse := _stash as Corpse
	if corpse:
		for id: String in _worn_slots:
			_worn_slots[id].set_item(corpse.equipment.get_item(id), 1)
	var inventory: Inventory = _player.inventory
	for slot in _pack_slots:
		var stack := inventory.get_slot(slot.key)
		slot.set_item(stack.get("id", ""), stack.get("count", 0))
	var weight := inventory.total_weight()
	_weight_bar.max_value = inventory.max_weight()
	_weight_bar.value = weight
	_weight_label.text = "%.1f / %.0f kg" % [weight, inventory.max_weight()]
	var ratio := weight / inventory.max_weight()
	(_weight_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = Color(0.85, 0.3, 0.25) if ratio > 0.9 else (Color(0.85, 0.7, 0.3) if ratio > 0.7 else Color(0.45, 0.65, 0.35))


func _clear_window() -> void:
	if _player and _player.inventory.changed.is_connected(_refresh_window):
		_player.inventory.changed.disconnect(_refresh_window)
	var corpse: Corpse = _stash as Corpse if is_instance_valid(_stash) else null
	if corpse and corpse.equipment.changed.is_connected(_refresh_window):
		corpse.equipment.changed.disconnect(_refresh_window)
	if _window:
		_window.queue_free()
		_window = null
	_loot_slots.clear()
	_worn_slots.clear()
	_pack_slots.clear()


func _on_slot_clicked(slot: ItemSlot, _button: MouseButton, _shift: bool) -> void:
	if slot.item_id == "":
		return
	match slot.kind:
		"loot":
			_take(slot.item_id, slot.key)
		"worn":
			_strip(slot.key)
		"backpack":
			_leave(slot.key)


func _on_slot_dropped(target: ItemSlot, data: Dictionary) -> void:
	if target.kind == "backpack" and data["kind"] == "loot":
		_take(data["id"], data["key"])
	elif target.kind == "backpack" and data["kind"] == "worn":
		_strip(data["key"])
	elif target.kind != "backpack" and data["kind"] == "backpack":
		_leave(data["key"])


func _take(id: String, index: int) -> void:
	var stacks := _stash.stacks()
	var amount: int = stacks[index]["count"] if index < stacks.size() else 0
	var added := _stash.take(id, amount, _player.inventory)
	if added == 0:
		_flash_note("No room in your backpack")
	else:
		_play(MOVE_SOUND, -10.0)
	_refresh_window()


func _strip(slot: String) -> void:
	var corpse := _stash as Corpse
	if corpse == null:
		return
	if corpse.strip(slot, _player.inventory):
		_play_stream(LootSounds.rummage(), -10.0)
	else:
		_flash_note("No room in your backpack")


func _leave(index: int) -> void:
	if _stash.store(index, _player.inventory):
		_play(MOVE_SOUND, -12.0)
	# Rebuild in case it needs more slots than are showing.
	if _stash.stacks().size() > _loot_slots.size():
		_open_window()
	else:
		_refresh_window()


func _take_all() -> void:
	var full := false
	for stack in _stash.stacks():
		if _stash.take(stack["id"], stack["count"], _player.inventory) < int(stack["count"]):
			full = true
	var corpse := _stash as Corpse
	if corpse:
		for slot: String in Equipment.SLOTS:
			if corpse.equipment.get_item(slot) != "" and not corpse.strip(slot, _player.inventory):
				full = true
	_play_stream(LootSounds.rummage(), -8.0)
	_refresh_window()
	if full:
		_flash_note("Your backpack is full. Some of it stays.")
	else:
		close()


func _flash_note(text: String) -> void:
	if _loot_note == null:
		return
	_loot_note.text = text
	_loot_note.add_theme_color_override("font_color", Color(0.95, 0.45, 0.35))
	_weight_label.modulate = Color(1, 0.4, 0.4)
	create_tween().tween_property(_weight_label, "modulate", Color.WHITE, 0.6)


# --- Input ---------------------------------------------------------------------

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
		if _mode == "loot":
			close()
		elif _examine.visible:
			_examine.visible = false
		else:
			close()
		return
	if _mode == "loot":
		if event.is_action_pressed("interact"):
			close()
		elif key.physical_keycode == KEY_R:
			_take_all()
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
	_play_stream(load(path) as AudioStream, volume_db)


func _play_stream(stream: AudioStream, volume_db: float) -> void:
	if stream == null:
		return
	_sound.stream = stream
	_sound.volume_db = volume_db
	_sound.play()
