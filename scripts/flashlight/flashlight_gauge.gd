class_name FlashlightGauge
extends CanvasLayer
## The flashlight's battery on the HUD, bottom left: a cell that drains, the
## percentage, the key and any spare sets. It shows while the light is on or
## the batteries are flat, and for a moment after anything changes. Call bind()
## with the player's Flashlight.

const LINGER := 3.0
const CELL := Vector2(34.0, 15.0)
const SEGMENTS := 5
const GOOD := Color(0.9, 0.7, 0.32)
const LOW := Color(1.0, 0.5, 0.16)
const BAD := Color(0.95, 0.24, 0.18)

var _flashlight: Flashlight
var _plate: PanelContainer
var _cell: Control
var _percent: Label
var _spares: Label
var _linger := 0.0
var _clock := 0.0
var _was_on := false


func _ready() -> void:
	layer = 2
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_plate = PanelContainer.new()
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.045, 0.04, 0.82)
	style.border_color = Color(0.45, 0.34, 0.16)
	style.set_border_width_all(1)
	style.border_width_left = 3
	style.set_corner_radius_all(2)
	style.content_margin_left = 10.0
	style.content_margin_right = 12.0
	style.content_margin_top = 5.0
	style.content_margin_bottom = 5.0
	_plate.add_theme_stylebox_override("panel", style)
	_plate.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_KEEP_SIZE, 16)
	_plate.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_plate.modulate.a = 0.0
	root.add_child(_plate)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_child(row)
	row.add_child(_text("[F]", 12, MenuStyle.STEEL))
	_cell = Control.new()
	_cell.custom_minimum_size = CELL + Vector2(4.0, 0.0)
	_cell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cell.draw.connect(_draw_cell)
	row.add_child(_cell)
	_percent = _text("", 16, GOOD)
	_percent.custom_minimum_size.x = 48.0
	row.add_child(_percent)
	_spares = _text("", 11, MenuStyle.STEEL)
	row.add_child(_spares)


func bind(flashlight: Flashlight) -> void:
	_flashlight = flashlight
	flashlight.changed.connect(_refresh)
	_refresh()
	_linger = 0.0


func _refresh() -> void:
	var on := _flashlight.is_on
	if on != _was_on:
		_was_on = on
		_linger = LINGER
	_percent.text = "%d%%" % _flashlight.percent()
	_percent.add_theme_color_override("font_color", _color())
	var spares := _flashlight.spares()
	_spares.text = "%d SPARE" % spares if spares > 0 else "NO SPARES"
	_cell.queue_redraw()


func _process(delta: float) -> void:
	if _flashlight == null:
		return
	_clock += delta
	_linger = maxf(_linger - delta, 0.0)
	var wanted := _flashlight.is_carried() and (_flashlight.is_on or _flashlight.is_flat() or _linger > 0.0)
	_plate.modulate.a = move_toward(_plate.modulate.a, 1.0 if wanted else 0.0, delta * 4.0)
	if _flashlight.charge <= Flashlight.LOW and _plate.modulate.a > 0.0:
		_cell.queue_redraw()


func _color() -> Color:
	if _flashlight.charge <= Flashlight.FLICKER:
		return BAD
	return LOW if _flashlight.charge <= Flashlight.LOW else GOOD


func _draw_cell() -> void:
	if _flashlight == null:
		return
	var color := _color()
	# Blinks once it's low.
	var blink := _flashlight.charge <= Flashlight.LOW and fmod(_clock, 1.0) > 0.6
	_cell.draw_rect(Rect2(Vector2.ZERO, CELL), Color(0, 0, 0, 0.5))
	_cell.draw_rect(Rect2(Vector2(0.5, 0.5), CELL - Vector2.ONE), Color(color, 0.45 if blink else 0.95), false, 1.0)
	_cell.draw_rect(Rect2(CELL.x, CELL.y * 0.28, 3.0, CELL.y * 0.44), Color(color, 0.95))
	var inner := Rect2(Vector2(3, 3), CELL - Vector2(6, 6))
	var width := (inner.size.x - (SEGMENTS - 1) * 2.0) / SEGMENTS
	for i in SEGMENTS:
		var part := clampf(_flashlight.charge / Flashlight.FULL * SEGMENTS - i, 0.0, 1.0)
		var at := inner.position + Vector2(i * (width + 2.0), 0.0)
		_cell.draw_rect(Rect2(at, Vector2(width, inner.size.y)), Color(color, 0.14))
		if part > 0.0:
			_cell.draw_rect(Rect2(at, Vector2(width * part, inner.size.y)), Color(color, 0.4 if blink else 1.0))


func _text(text: String, size: int, color: Color) -> Label:
	var label := MenuStyle.label(text, size, color, 700, 1)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label
