class_name SavePanel
extends PanelContainer
## The Save Game and Load Game window, on the title screen and the pause
## menu: a row for each slot with its picture, where you were and when.
## Saving over a slot, loading out of a run and deleting each take a second
## press to confirm. The owner does the actual saving or loading (`chosen`).

signal closed
## A slot was picked, and confirmed if it needed it.
signal chosen(slot: String)

const CONFIRM_TIMEOUT := 3.0
const ROW_HEIGHT := 72.0
const LIST_HEIGHT := 462.0

## True to save into a slot, false to load from one.
var saving := false
## In game: loading throws away what's happened since the last save.
var in_game := false

var _title: Label
var _list: VBoxContainer
var _note: Label
var _back: Button
## The button waiting for its second press, and how long it'll wait.
var _asking: Button
var _asking_left := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_theme_stylebox_override("panel", MenuStyle.panel_box())
	custom_minimum_size = Vector2(620, 0)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	_title = MenuStyle.label("", 26, MenuStyle.AMBER, 800, 4)
	column.add_child(_title)
	var rule := ColorRect.new()
	rule.color = Color(MenuStyle.AMBER_DIM, 0.5)
	rule.custom_minimum_size.y = 1
	column.add_child(rule)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = LIST_HEIGHT
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	column.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 14)
	column.add_child(footer)
	_note = MenuStyle.label("", 12, MenuStyle.STEEL, 500, 1)
	_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer.add_child(_note)
	_back = Button.new()
	_back.text = "BACK"
	MenuStyle.style_panel_button(_back)
	_back.pressed.connect(close)
	footer.add_child(_back)


func open(to_save: bool) -> void:
	saving = to_save
	_title.text = "SAVE GAME" if saving else "LOAD GAME"
	say("")
	if saving and not OS.is_userfs_persistent():
		say("Your browser isn't keeping files, so saves will be lost when you close this page.", true)
	refresh()
	show()


func close() -> void:
	hide()
	closed.emit()


## A line at the foot of the window.
func say(text: String, bad := false) -> void:
	_note.text = text
	_note.add_theme_color_override("font_color", MenuStyle.RED.lightened(0.25) if bad else MenuStyle.STEEL)


## Reads the slots again. Focus goes to `focus_slot`, or the first that can
## be used.
func refresh(focus_slot := "") -> void:
	_asking = null
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var slots: Array[String] = []
	if not saving:
		slots.append_array(SaveGame.OWN_SLOTS)
	slots.append_array(SaveGame.SLOTS)
	var focus: Button = null
	for slot in slots:
		var info := SaveGame.summary(slot)
		if slot in SaveGame.OWN_SLOTS and slot != SaveGame.AUTO_SLOT and info.is_empty():
			continue
		var button := _add_row(slot, info)
		if not button.disabled and (focus == null or slot == focus_slot):
			focus = button
	(focus if focus else _back).grab_focus.call_deferred()


func _process(delta: float) -> void:
	if _asking_left <= 0.0:
		return
	_asking_left -= delta
	if _asking_left <= 0.0:
		_stop_asking()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("release_mouse")):
		get_viewport().set_input_as_handled()
		close()


# --- Rows ---------------------------------------------------------------------------

func _add_row(slot: String, info: Dictionary) -> Button:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_list.add_child(row)
	var button := Button.new()
	button.name = slot
	MenuStyle.style_panel_button(button)
	button.custom_minimum_size.y = ROW_HEIGHT
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.disabled = not saving and (info.is_empty() or info.has("broken"))
	button.focus_mode = Control.FOCUS_NONE if button.disabled else Control.FOCUS_ALL
	row.add_child(button)

	var inside := HBoxContainer.new()
	inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	inside.add_theme_constant_override("separation", 14)
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(inside)
	inside.add_child(_picture(info))
	var lines := VBoxContainer.new()
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.add_child(lines)
	var used := not info.is_empty() and not info.has("broken")
	lines.add_child(MenuStyle.label(SaveGame.title_of(slot).to_upper(), 11, MenuStyle.AMBER if used else MenuStyle.STEEL_DIM, 700, 3))
	var place := "Empty"
	if used:
		place = info.get("place", "")
	elif info.has("broken"):
		place = info["broken"]
	var place_label := MenuStyle.label(place, 14, MenuStyle.STEEL if used else MenuStyle.STEEL_DIM, 600)
	place_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lines.add_child(place_label)
	if used:
		lines.add_child(MenuStyle.label("%s   ·   LEVEL %d   ·   %s PLAYED" % [when(info["time"]), info["level"], _duration(info["playtime"])], 10, MenuStyle.STEEL_DIM.lightened(0.2), 500, 1))
	var ask := ""
	if saving and not info.is_empty():
		ask = "Press again to save over this slot."
	elif not saving and in_game:
		ask = "Press again to load. Anything since your last save is lost."
	button.pressed.connect(func() -> void: _press(button, ask, chosen.emit.bind(slot)))

	var bin := Button.new()
	bin.text = "X"
	bin.tooltip_text = "Delete this save"
	MenuStyle.style_panel_button(bin)
	bin.disabled = info.is_empty()
	bin.modulate.a = 0.0 if bin.disabled else 1.0
	bin.focus_mode = Control.FOCUS_NONE if bin.disabled else Control.FOCUS_ALL
	bin.pressed.connect(func() -> void: _press(bin, "Press again to delete this save for good.", _delete.bind(slot)))
	row.add_child(bin)
	return button


func _picture(info: Dictionary) -> Control:
	var frame := TextureRect.new()
	frame.custom_minimum_size = Vector2((ROW_HEIGHT - 8.0) * 16.0 / 9.0, 0.0)
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bytes: PackedByteArray = info.get("picture", PackedByteArray())
	var image := Image.new()
	if not bytes.is_empty() and image.load_jpg_from_buffer(bytes) == OK:
		frame.texture = ImageTexture.create_from_image(image)
	return frame


## Does `action`, after a second press if there's something to `ask`.
func _press(button: Button, ask: String, action: Callable) -> void:
	if ask == "" or _asking == button:
		_stop_asking()
		action.call()
		return
	_stop_asking()
	_asking = button
	_asking_left = CONFIRM_TIMEOUT
	button.modulate = Color(1.5, 1.15, 0.8)
	say(ask)


func _stop_asking() -> void:
	if is_instance_valid(_asking):
		_asking.modulate = Color.WHITE
		say("")
	_asking = null
	_asking_left = 0.0


func _delete(slot: String) -> void:
	SaveGame.delete(slot)
	refresh()
	say("%s deleted." % SaveGame.title_of(slot))


## "22 Dec 2026, 10:33", in the player's own time zone.
static func when(unix: float) -> String:
	const MONTHS: Array[String] = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
	var local := int(unix) + int(Time.get_time_zone_from_system()["bias"]) * 60
	var at := Time.get_datetime_dict_from_unix_time(local)
	return "%d %s %d, %02d:%02d" % [at["day"], MONTHS[int(at["month"]) - 1], at["year"], at["hour"], at["minute"]]


static func _duration(seconds: float) -> String:
	var minutes := int(seconds / 60.0)
	return "%dH %02dM" % [minutes / 60, minutes % 60] if minutes >= 60 else "%dM" % minutes
