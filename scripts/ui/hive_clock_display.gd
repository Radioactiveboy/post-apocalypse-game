class_name HiveClockDisplay
extends CanvasLayer
## The hive's time (HiveClock) in a small dark plate at the top centre of the
## screen: the hour, and under it CURFEW in red while it's on (or blinking
## amber in the half hour before). Call bind() with the clock.

const BRASS := Color(0.9, 0.7, 0.32)
const RED := Color(0.95, 0.3, 0.22)
const DIM := Color(0.62, 0.52, 0.36)

var _clock: HiveClock
var _time: Label
var _status: Label
var _blink := 0.0


func _ready() -> void:
	layer = 2
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var plate := PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.045, 0.04, 0.72)
	style.border_color = Color(0.45, 0.34, 0.16)
	style.border_width_bottom = 2
	style.set_corner_radius_all(2)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 2.0
	style.content_margin_bottom = 3.0
	plate.add_theme_stylebox_override("panel", style)
	plate.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_KEEP_SIZE, 12)
	plate.grow_horizontal = Control.GROW_DIRECTION_BOTH
	root.add_child(plate)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", -2)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(column)
	_time = _label(17, BRASS)
	column.add_child(_time)
	_status = _label(10, DIM)
	column.add_child(_status)


func bind(clock: HiveClock) -> void:
	_clock = clock
	clock.time_changed.connect(func(_hour: float) -> void: _refresh())
	_refresh()


func _process(delta: float) -> void:
	_blink += delta
	if _clock and not _clock.curfew and _warning():
		_status.modulate.a = 1.0 if fmod(_blink, 1.0) < 0.65 else 0.35
	else:
		_status.modulate.a = 1.0


func _refresh() -> void:
	if _clock == null:
		return
	_time.text = HiveClock.format(_clock.hour)
	if _clock.curfew:
		_status.text = "CURFEW"
		_status.add_theme_color_override("font_color", RED)
	elif _warning():
		_status.text = "CURFEW SOON"
		_status.add_theme_color_override("font_color", BRASS)
	else:
		_status.text = "DAY SHIFT" if _clock.darkness() < 0.5 else "NIGHT SHIFT"
		_status.add_theme_color_override("font_color", DIM)


func _warning() -> bool:
	return _clock.hour >= HiveClock.CURFEW_START - HiveClock.WARNING_LEAD and _clock.hour < HiveClock.CURFEW_START


static func _label(size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 3)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
