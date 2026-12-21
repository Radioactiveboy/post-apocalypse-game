class_name VendingScreen
extends CanvasLayer
## Up close to a Ration-Mat 40 (VendingMachine): the machine's red steel
## face fills the screen. On the left, the lit glass window with nine coils
## of stock, each with its code and price; on the right, a green LED
## display, your Kin as credit, a keypad, and below the window the tray.
##
## Punch in a code (A-C, then 1-3) or click a coil, then VEND. The Kin goes
## in, the coil turns and the item drops into the tray; click it (or press
## E) to take it. Now and then the item hangs up half way: THUMP the machine
## (T) until it drops. Esc walks away. The player can't move while it's open.

const GROUP := "vending_screen"
const BEEP_SOUND := "res://assets/audio/ui/hover.ogg"
const CLINK_SOUND := "res://assets/audio/ui/kin_clink.ogg"
const WHIRR_SOUND := "res://assets/audio/ui/vend_whirr.ogg"
const THUNK_SOUND := "res://assets/audio/ui/vend_thunk.ogg"
const DENIED_SOUND := "res://assets/audio/ui/card_denied.ogg"
const CLOSE_SOUND := "res://assets/audio/ui/dialogue_close.ogg"
const KIN := "imperial_kin"
const OPEN_GRACE_MS := 200
## Chance a vend hangs up in the coil, and that a thump shakes it loose.
const JAM_CHANCE := 0.15
const THUMP_FREES := 0.45
const PAINT := Color(0.42, 0.09, 0.06)
const LED := Color(0.35, 1.0, 0.5)
const LED_DIM := Color(0.12, 0.35, 0.18)
const AMBER := Color(1.0, 0.7, 0.3)

var _machine: VendingMachine
var _player: Node
var _opened_at := 0
var _had_mouse_captured := false
var _entry := ""
var _busy := false
var _blink := 0.0

var _face: PanelContainer
var _cells := {}  # code -> {"panel", "icon", "price", "coil"}
var _display_top: Label
var _display_bottom: Label
var _credit: Label
var _tray_icon: TextureRect
var _tray_label: Label
var _thump_button: Button
var _sound: AudioStreamPlayer
var _motor: AudioStreamPlayer


static func open_for(machine: VendingMachine, player: Node) -> void:
	var screen := player.get_tree().get_first_node_in_group(GROUP) as VendingScreen
	if screen == null:
		screen = VendingScreen.new()
		screen.name = "VendingScreen"
		player.get_tree().current_scene.add_child(screen)
	screen.start(machine, player)


func _ready() -> void:
	add_to_group(GROUP)
	layer = 6
	visible = false
	_sound = AudioStreamPlayer.new()
	_sound.bus = &"SFX"
	_sound.max_polyphony = 3
	add_child(_sound)
	_motor = AudioStreamPlayer.new()
	_motor.bus = &"SFX"
	add_child(_motor)


func is_open() -> bool:
	return _machine != null


func start(machine: VendingMachine, player: Node) -> void:
	if is_open():
		return
	_machine = machine
	_player = player
	_opened_at = Time.get_ticks_msec()
	_entry = ""
	_busy = false
	player.set("input_locked", true)
	player.prompt_changed.emit("")
	_had_mouse_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build()
	visible = true
	player.inventory.changed.connect(_refresh)
	_refresh()
	if machine.tray != "":
		_show("TAKE YOUR ITEM", "PUSH FLAP  [E]")
	elif machine.jammed != "":
		_show("%s  STUCK" % machine.jammed, "THUMP MACHINE  [T]")
	else:
		_show("SELECT ITEM", "KEY CODE OR TOUCH")
	_play(BEEP_SOUND, -10.0)


func close() -> void:
	if not is_open():
		return
	_play(CLOSE_SOUND, -8.0)
	_motor.stop()
	if is_instance_valid(_player) and _player.inventory.changed.is_connected(_refresh):
		_player.inventory.changed.disconnect(_refresh)
	for child in get_children():
		if child != _sound and child != _motor:
			child.queue_free()
	_cells.clear()
	visible = false
	_machine = null
	var player := _player
	_player = null
	if is_instance_valid(player):
		player.set("input_locked", false)
		if player.has_method("refresh_prompt"):
			player.refresh_prompt()
	if _had_mouse_captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	if not is_open():
		return
	if not is_instance_valid(_machine) or _player.stats.dead:
		close()
		return
	# A blinking cursor on the display while a code is half typed.
	_blink += delta
	if _entry.length() == 1 and not _busy:
		_display_bottom.text = "CODE  %s%s" % [_entry, "_" if fmod(_blink, 0.8) < 0.4 else " "]


# --- Layout --------------------------------------------------------------------

func _build() -> void:
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0, 0, 0, 0.55)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)

	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)

	_face = PanelContainer.new()
	var paint := UiStyle.box(PAINT, Color(0.12, 0.03, 0.02), 6, 10, 22.0)
	paint.shadow_color = Color(0, 0, 0, 0.7)
	paint.shadow_size = 26
	paint.border_blend = true
	_face.add_theme_stylebox_override("panel", paint)
	centre.add_child(_face)

	var layers := Control.new()
	layers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.add_child(layers)
	var grunge := UiStyle.grunge_overlay()
	layers.add_child(grunge)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	_face.add_child(column)

	# Lit header strip.
	var header := PanelContainer.new()
	var strip := UiStyle.box(Color(1.0, 0.72, 0.3), Color(1.0, 0.85, 0.55), 1, 3, 0.0)
	strip.content_margin_left = 14
	strip.content_margin_right = 14
	strip.content_margin_top = 4
	strip.content_margin_bottom = 4
	strip.shadow_color = Color(1.0, 0.6, 0.2, 0.35)
	strip.shadow_size = 10
	header.add_theme_stylebox_override("panel", strip)
	var header_row := HBoxContainer.new()
	header.add_child(header_row)
	var brand := MenuStyle.label("RATION-MAT 40", 24, Color(0.28, 0.07, 0.03), 900, 3)
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_row.add_child(brand)
	var motto := MenuStyle.label("SUSTENANCE FOR THE DUTIFUL\nLICENSED BY THE ADMINISTRATUM", 9, Color(0.35, 0.1, 0.04), 700, 2)
	motto.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header_row.add_child(motto)
	column.add_child(header)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	column.add_child(row)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 12)
	left.add_child(_build_window())
	left.add_child(_build_tray())
	row.add_child(left)
	row.add_child(_build_controls())

	_face.pivot_offset = Vector2(400, 300)
	_face.modulate.a = 0.0
	_face.create_tween().tween_property(_face, "modulate:a", 1.0, 0.15)


## The glass front: nine coils in three rows.
func _build_window() -> Control:
	var glass := PanelContainer.new()
	var style := UiStyle.box(Color(0.03, 0.06, 0.06, 0.97), Color(0.08, 0.08, 0.08), 6, 4, 14.0)
	style.shadow_color = Color(0.4, 0.9, 0.8, 0.12)
	style.shadow_size = 6
	glass.add_theme_stylebox_override("panel", style)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	glass.add_child(grid)
	for entry: Dictionary in _machine.coils:
		grid.add_child(_build_cell(entry["code"]))
	return glass


func _build_cell(code: String) -> Control:
	var cell := PanelContainer.new()
	var plain := UiStyle.box(Color(0.06, 0.1, 0.1, 0.9), Color(0.15, 0.25, 0.25), 1, 3, 6.0)
	cell.add_theme_stylebox_override("panel", plain)
	cell.custom_minimum_size = Vector2(124, 118)
	cell.mouse_filter = Control.MOUSE_FILTER_STOP
	cell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	cell.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			_select(code))
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 0)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(stack)
	var art := Control.new()
	art.custom_minimum_size = Vector2(112, 78)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(art)
	var coil := CoilDrawing.new()
	coil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.add_child(coil)
	var icon := TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.add_child(icon)
	var tags := HBoxContainer.new()
	tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var code_label := MenuStyle.label(code, 13, AMBER, 800, 1)
	code_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tags.add_child(code_label)
	var price := MenuStyle.label("", 12, LED, 700, 1)
	tags.add_child(price)
	stack.add_child(tags)
	_cells[code] = {"panel": cell, "icon": icon, "price": price, "coil": coil, "plain": plain}
	return cell


## The flap at the bottom where things land.
func _build_tray() -> Control:
	var tray := PanelContainer.new()
	var style := UiStyle.box(Color(0.015, 0.015, 0.015), Color(0.3, 0.3, 0.3), 2, 4, 8.0)
	tray.add_theme_stylebox_override("panel", style)
	tray.custom_minimum_size = Vector2(0, 76)
	tray.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tray.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			_take())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray.add_child(row)
	_tray_icon = TextureRect.new()
	_tray_icon.custom_minimum_size = Vector2(64, 58)
	_tray_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tray_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_tray_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_tray_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_tray_icon)
	_tray_label = MenuStyle.label("PUSH", 13, Color(0.6, 0.58, 0.55), 800, 6)
	_tray_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tray_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tray_label.size_flags_vertical = Control.SIZE_FILL
	row.add_child(_tray_label)
	return tray


func _build_controls() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.custom_minimum_size.x = 250

	# Green LED display, two lines.
	var display := PanelContainer.new()
	var screen := UiStyle.box(Color(0.01, 0.03, 0.015), Color(0.05, 0.05, 0.05), 5, 3, 10.0)
	screen.shadow_color = Color(LED, 0.12)
	screen.shadow_size = 4
	display.add_theme_stylebox_override("panel", screen)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 2)
	display.add_child(lines)
	_display_top = MenuStyle.label("", 15, LED, 700, 2)
	_display_top.clip_text = true
	_display_top.custom_minimum_size.x = 220
	lines.add_child(_display_top)
	_display_bottom = MenuStyle.label("", 12, Color(LED, 0.75), 600, 2)
	_display_bottom.clip_text = true
	lines.add_child(_display_bottom)
	column.add_child(display)

	# Your Kin, as credit.
	var credit := HBoxContainer.new()
	credit.add_theme_constant_override("separation", 10)
	credit.add_child(KinChit.new(26.0))
	var credit_text := VBoxContainer.new()
	credit_text.add_theme_constant_override("separation", -2)
	credit_text.add_child(MenuStyle.label("KIN ON HAND", 9, Color(1.0, 0.8, 0.6, 0.7), 700, 3))
	_credit = MenuStyle.label("0", 20, AMBER, 800, 1)
	credit_text.add_child(_credit)
	credit_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	credit.add_child(credit_text)
	var slot := MenuStyle.label("INSERT KIN\nNO CHANGE GIVEN", 8, Color(1.0, 0.8, 0.6, 0.6), 700, 2)
	slot.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	credit.add_child(slot)
	column.add_child(credit)

	# Keypad.
	var pad := GridContainer.new()
	pad.columns = 3
	pad.add_theme_constant_override("h_separation", 8)
	pad.add_theme_constant_override("v_separation", 8)
	for key: String in ["A", "B", "C", "1", "2", "3"]:
		pad.add_child(_key(key, _press.bind(key)))
	pad.add_child(_key("CLR", _clear_entry, Color(0.75, 0.6, 0.25)))
	var vend := _key("VEND", _vend, Color(0.3, 0.75, 0.35))
	pad.add_child(vend)
	_thump_button = _key("THUMP", _thump, Color(0.55, 0.2, 0.15))
	pad.add_child(_thump_button)
	column.add_child(pad)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(spacer)
	column.add_child(MenuStyle.label("A-C 1-3  CODE  ·  ENTER  VEND\nT  THUMP  ·  E  TAKE  ·  ESC  LEAVE", 9, Color(1.0, 0.85, 0.7, 0.65), 600, 2))
	var leave := Button.new()
	leave.text = "STEP AWAY  [ESC]"
	UiStyle.style_button(leave)
	leave.pressed.connect(close)
	column.add_child(leave)
	return column


## A chunky steel keypad button.
func _key(text: String, action: Callable, tint := Color(0.7, 0.68, 0.62)) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(72, 44)
	var normal := UiStyle.box(tint.darkened(0.55), tint.darkened(0.2), 2, 5, 0.0)
	normal.border_width_bottom = 5
	normal.shadow_color = Color(0, 0, 0, 0.5)
	normal.shadow_size = 3
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = tint.darkened(0.4)
	hover.border_color = tint
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.border_width_bottom = 2
	pressed.border_width_top = 5
	pressed.bg_color = tint.darkened(0.65)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_font_override("font", MenuStyle.font(800, 2))
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", Color(0.95, 0.92, 0.85))
	button.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	button.pressed.connect(action)
	return button


# --- State -----------------------------------------------------------------------

func _refresh() -> void:
	if _cells.is_empty():
		return
	var kin := _kin()
	_credit.text = str(kin)
	for entry: Dictionary in _machine.coils:
		var cell: Dictionary = _cells[entry["code"]]
		var icon := cell["icon"] as TextureRect
		var price := cell["price"] as Label
		var empty: bool = int(entry["count"]) <= 0
		icon.texture = ItemIcons.icons.get(entry["id"])
		icon.modulate = Color(1, 1, 1, 0.15) if empty else Color.WHITE
		if empty:
			price.text = "SOLD OUT"
			price.add_theme_color_override("font_color", Color(1.0, 0.3, 0.25))
		else:
			price.text = "%d KIN" % entry["price"]
			price.add_theme_color_override("font_color", LED if kin >= int(entry["price"]) else Color(1.0, 0.45, 0.3))
		var panel := cell["panel"] as PanelContainer
		var style := (cell["plain"] as StyleBoxFlat).duplicate() as StyleBoxFlat
		if entry["code"] == _entry:
			style.border_color = LED
			style.set_border_width_all(2)
			style.shadow_color = Color(LED, 0.3)
			style.shadow_size = 6
		panel.add_theme_stylebox_override("panel", style)
	# The jammed item hangs tilted in its coil.
	for code: String in _cells:
		var icon := _cells[code]["icon"] as TextureRect
		if not _busy:
			icon.rotation = 0.25 if code == _machine.jammed else 0.0
			icon.position.y = 6.0 + (14.0 if code == _machine.jammed else 0.0)
			icon.pivot_offset = icon.size / 2.0
	_tray_icon.texture = ItemIcons.icons.get(_machine.tray) if _machine.tray != "" else null
	_tray_label.text = "TAKE %s  [E]" % Items.display_name(_machine.tray).to_upper() if _machine.tray != "" else "PUSH"
	_tray_label.add_theme_color_override("font_color", AMBER if _machine.tray != "" else Color(0.6, 0.58, 0.55))


func _kin() -> int:
	return _player.inventory.count(KIN) if is_instance_valid(_player) else 0


func _show(top: String, bottom: String) -> void:
	_display_top.text = top
	_display_bottom.text = bottom


func _press(key: String) -> void:
	if _busy:
		return
	_play(BEEP_SOUND, -12.0)
	if key in ["A", "B", "C"]:
		_entry = key
		_blink = 0.0
		_show("ROW %s" % key, "")
		_refresh()
	elif _entry.length() == 1:
		_select(_entry + key)
	else:
		_show("ENTER ROW FIRST", "A, B OR C")


func _clear_entry() -> void:
	if _busy:
		return
	_play(BEEP_SOUND, -12.0)
	_entry = ""
	_show("SELECT ITEM", "KEY CODE OR TOUCH")
	_refresh()


func _select(code: String) -> void:
	if _busy:
		return
	var entry := _machine.coil(code)
	if entry.is_empty():
		return
	_entry = code
	_play(BEEP_SOUND, -12.0)
	if int(entry["count"]) <= 0:
		_show("%s  SOLD OUT" % code, "MAKE ANOTHER SELECTION")
	else:
		_show("%s  %s" % [code, Items.display_name(entry["id"]).to_upper()], "%d KIN  ·  PRESS VEND" % entry["price"])
	_refresh()


func _vend() -> void:
	if _busy:
		return
	var entry := _machine.coil(_entry)
	if entry.is_empty():
		_buzz("SELECT ITEM FIRST", "KEY CODE OR TOUCH")
		return
	if int(entry["count"]) <= 0:
		_buzz("%s  SOLD OUT" % _entry, "MAKE ANOTHER SELECTION")
		return
	if _machine.tray != "":
		_buzz("TRAY FULL", "TAKE YOUR ITEM  [E]")
		return
	if _machine.jammed != "":
		_buzz("MECHANISM FAULT", "THUMP MACHINE  [T]")
		return
	var price: int = entry["price"]
	if _kin() < price:
		_buzz("INSUFFICIENT KIN", "%d KIN REQUIRED" % price)
		return
	_player.inventory.remove(KIN, price)
	entry["count"] = int(entry["count"]) - 1
	_play(CLINK_SOUND, -4.0)
	_busy = true
	_show("VENDING", "PLEASE WAIT")
	var code := _entry
	var cell: Dictionary = _cells[code]
	var icon := cell["icon"] as TextureRect
	var coil := cell["coil"] as CoilDrawing
	_play_motor()
	var jam := randf() < JAM_CHANCE
	icon.pivot_offset = icon.size / 2.0
	var tween := create_tween()
	tween.tween_property(coil, "turn", coil.turn + (0.6 if jam else 1.0), 1.0 if not jam else 0.7)
	tween.parallel().tween_property(icon, "position:y", icon.position.y + 14.0, 0.9 if not jam else 0.7)
	tween.parallel().tween_property(icon, "rotation", 0.25, 0.9 if not jam else 0.7)
	if jam:
		tween.tween_callback(func() -> void:
			_motor.stop()
			_machine.jammed = code
			_busy = false
			_show("%s  STUCK" % code, "THUMP MACHINE  [T]")
			_refresh())
		return
	tween.tween_property(icon, "position:y", icon.position.y + 90.0, 0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(icon, "modulate:a", 0.0, 0.25)
	tween.tween_callback(_drop.bind(code))


## The item lands in the tray.
func _drop(code: String) -> void:
	_motor.stop()
	_play(THUNK_SOUND, -2.0)
	_shake(6.0)
	var entry := _machine.coil(code)
	_machine.tray = entry["id"]
	_machine.jammed = ""
	_busy = false
	var icon := _cells[code]["icon"] as TextureRect
	icon.modulate.a = 1.0
	_show("THANK YOU, CITIZEN", "TAKE YOUR ITEM  [E]")
	_refresh()


func _take() -> void:
	if _busy or _machine.tray == "":
		return
	var id := _machine.tray
	if _player.inventory.add(id, 1) == 0:
		_buzz("NO ROOM", "YOUR BACKPACK IS FULL")
		return
	_machine.tray = ""
	_play(THUNK_SOUND, -14.0)
	_player.message.emit("Took %s from the tray" % Items.display_name(id).to_lower())
	_show("SELECT ITEM", "KEY CODE OR TOUCH")
	_refresh()


## A good thump on the side. Shakes a stuck item loose, sometimes.
func _thump() -> void:
	if _busy:
		return
	_play(THUNK_SOUND, 0.0)
	_shake(14.0)
	if _machine.jammed == "":
		_show(["DO NOT STRIKE", "VANDALISM IS"][randi() % 2], ["THE MACHINE", "A TITHE OFFENCE"][randi() % 2])
		return
	if randf() < THUMP_FREES:
		var code := _machine.jammed
		_busy = true
		var icon := _cells[code]["icon"] as TextureRect
		var tween := create_tween()
		tween.tween_interval(0.15)
		tween.tween_property(icon, "position:y", icon.position.y + 76.0, 0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tween.parallel().tween_property(icon, "modulate:a", 0.0, 0.25)
		tween.tween_callback(_drop.bind(code))
	else:
		_show("%s  STUCK" % _machine.jammed, "IT WOBBLED. AGAIN?")


func _buzz(top: String, bottom: String) -> void:
	_play(DENIED_SOUND, -10.0)
	_show(top, bottom)


func _shake(strength: float) -> void:
	var tween := create_tween()
	for i in 5:
		var offset := Vector2(randf_range(-1.0, 1.0), randf_range(-0.6, 0.6)) * strength * (1.0 - i / 5.0)
		tween.tween_property(_face, "position", _face.position + offset, 0.035)
	var rest := _face.position
	tween.tween_property(_face, "position", rest, 0.05)


# --- Input -----------------------------------------------------------------------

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
		close()
		return
	match key.physical_keycode:
		KEY_A, KEY_B, KEY_C:
			_press(OS.get_keycode_string(key.physical_keycode))
		KEY_1, KEY_2, KEY_3, KEY_KP_1, KEY_KP_2, KEY_KP_3:
			var number := (key.physical_keycode - KEY_KP_0) if key.physical_keycode >= KEY_KP_0 else (key.physical_keycode - KEY_0)
			_press(str(number))
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_V:
			_vend()
		KEY_BACKSPACE, KEY_DELETE:
			_clear_entry()
		KEY_T:
			_thump()
		KEY_E:
			if _machine.tray != "":
				_take()
			else:
				close()


func _play(path: String, volume_db: float) -> void:
	if ResourceLoader.exists(path):
		_sound.stream = load(path)
		_sound.volume_db = volume_db
		_sound.play()


func _play_motor() -> void:
	if ResourceLoader.exists(WHIRR_SOUND):
		_motor.stream = load(WHIRR_SOUND)
		_motor.volume_db = -6.0
		_motor.play()


## The steel spiral a vend item sits in, drawn edge-on; `turn` rotates it.
class CoilDrawing:
	extends Control

	var turn := 0.0:
		set(value):
			turn = value
			queue_redraw()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var y := size.y - 10.0
		var loops := 5
		var width := size.x - 16.0
		var steel := Color(0.7, 0.72, 0.72, 0.85)
		var dark := Color(0.25, 0.27, 0.27, 0.8)
		var points := PackedVector2Array()
		for i in loops * 16 + 1:
			var t := float(i) / 16.0
			var a := TAU * (t + turn)
			points.append(Vector2(8.0 + width * t / loops, y + sin(a) * 6.0))
		# Back half darker, front half bright, so it reads as a spiral.
		for i in points.size() - 1:
			var a := TAU * (float(i) / 16.0 + turn)
			draw_line(points[i], points[i + 1], steel if cos(a) > 0.0 else dark, 2.0, true)
		draw_line(Vector2(4.0, y + 9.0), Vector2(size.x - 4.0, y + 9.0), Color(0.15, 0.15, 0.15), 3.0)
