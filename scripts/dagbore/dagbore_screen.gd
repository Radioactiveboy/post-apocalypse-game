class_name DagboreScreen
extends CanvasLayer
## The bones of the Employment Centre's full-screen panels (EnrolmentTerminal,
## NoticeboardScreen): holds the player still while it's open, dims the world,
## frees the mouse, beeps, and closes on Esc or if the player dies.
##
## A panel overrides _build() to lay itself out into `frame`, a container in
## the middle of the screen, and _key() for its keys.

const PAPER := Color(0.90, 0.83, 0.68)
const TEXT := Color(0.93, 0.86, 0.74)
const TEXT_DIM := Color(0.64, 0.56, 0.45)
const PLATE := Color(0.075, 0.066, 0.058, 0.98)
const PLATE_DARK := Color(0.042, 0.037, 0.033, 0.98)
const EDGE := Color(0.42, 0.28, 0.15)
const GOOD := Color(0.62, 0.90, 0.50)
const BEEP_DB := -12.0
## Ignore keys for this long after opening, so the E that opened it doesn't
## also press something.
const OPEN_GRACE_MS := 220

var player: Node
var frame: CenterContainer

var _opened_at := 0
var _had_mouse_captured := false
var _beeper: AudioStreamPlayer


func _ready() -> void:
	layer = 6
	visible = false
	_beeper = AudioStreamPlayer.new()
	_beeper.bus = &"SFX"
	_beeper.volume_db = BEEP_DB
	_beeper.max_polyphony = 3
	add_child(_beeper)


func _exit_tree() -> void:
	# Freed while open: don't leave the player locked.
	if is_open():
		_release()


func is_open() -> bool:
	return player != null


func start(for_player: Node) -> void:
	if is_open():
		return
	player = for_player
	_opened_at = Time.get_ticks_msec()
	player.set("input_locked", true)
	_had_mouse_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameMusic.duck(get_tree(), true)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.01, 0.008, 0.006, 0.78)
	add_child(shade)
	frame = CenterContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	_build()
	visible = true
	beep("open")
	frame.modulate.a = 0.0
	frame.create_tween().tween_property(frame, "modulate:a", 1.0, 0.18)


func close() -> void:
	if not is_open():
		return
	beep("close")
	visible = false
	for child in get_children():
		if child != _beeper:
			child.queue_free()
	frame = null
	GameMusic.duck(get_tree(), false)
	_release()


func _release() -> void:
	var was := player
	player = null
	if is_instance_valid(was):
		was.set("input_locked", false)
	if _had_mouse_captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(_delta: float) -> void:
	if is_open() and (not is_instance_valid(player) or player.stats.dead):
		close()


func _input(event: InputEvent) -> void:
	if not is_open() or not event is InputEventKey:
		return
	get_viewport().set_input_as_handled()
	if event.echo or Time.get_ticks_msec() - _opened_at < OPEN_GRACE_MS:
		return
	if event.pressed and event.is_action("release_mouse"):
		close()
		return
	_key(event as InputEventKey)


func beep(sound: String) -> void:
	_beeper.stream = TerminalBeeps.get_sound(sound)
	_beeper.play()


## Lay the panel out inside `frame`.
func _build() -> void:
	pass


## A key went down or up.
func _key(_event: InputEventKey) -> void:
	pass


# --- Pieces ------------------------------------------------------------------

static func words(text: String, size: int, color := TEXT, weight := 500, spacing := 0) -> Label:
	return MenuStyle.label(text, size, color, weight, spacing)


## Running text, wrapped to `width`, in the plain game font so it's easy to read.
static func prose(text: String, width: float, size := 16, color := TEXT) -> Label:
	var label := UiStyle.label(text, size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = width
	return label


static func plate(bg := PLATE, edge := EDGE, border := 1, margin := 16.0) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.box(bg, edge, border, 2, margin))
	return panel


static func column(separation := 8) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	return box


static func row(separation := 8) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	return box


static func gap(height: float) -> Control:
	var space := Control.new()
	space.custom_minimum_size.y = height
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return space


static func filler() -> Control:
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return space


static func rule(color := EDGE) -> ColorRect:
	var line := ColorRect.new()
	line.color = color
	line.custom_minimum_size.y = 1
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


static func badge(size: float, turns := 0.0) -> DagboreEmblem:
	var emblem := DagboreEmblem.new()
	emblem.custom_minimum_size = Vector2(size, size)
	emblem.turns_per_second = turns
	return emblem


## A wide button; restyle it with mark_button() when it's the selected one.
static func button(text: String, size := 15) -> Button:
	var result := Button.new()
	result.text = text
	result.focus_mode = Control.FOCUS_NONE
	result.alignment = HORIZONTAL_ALIGNMENT_LEFT
	result.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	result.add_theme_font_override("font", MenuStyle.font(600))
	result.add_theme_font_size_override("font_size", size)
	mark_button(result, false)
	return result


static func mark_button(target: Button, selected: bool) -> void:
	var style := UiStyle.box(Color(0.24, 0.13, 0.05) if selected else Color(0.10, 0.086, 0.073), DagboreEmblem.EMBER if selected else EDGE, 1, 2, 10.0)
	style.border_width_left = 5
	style.content_margin_left = 16.0
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		target.add_theme_stylebox_override(state, style)
	var color := Color(1.0, 0.90, 0.72) if selected else TEXT
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		target.add_theme_color_override(state, color)
