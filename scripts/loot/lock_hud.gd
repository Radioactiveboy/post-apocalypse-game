class_name LockHud
extends Control
## The words round the edge of a lock game (LockpickGame, DigilockGame): what
## you're opening top left, what just happened along the bottom, and the keys
## under that. Leaves the middle clear for the lock.

const EDGE := 56.0

var accent := MenuStyle.AMBER

var _kicker: Label
var _title: Label
var _lock: Label
var _status: Label
var _keys: HBoxContainer
var _status_tween: Tween


func _init(kicker: String, colour: Color, keys: Array) -> void:
	accent = colour
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var head := VBoxContainer.new()
	head.position = Vector2(EDGE, 40.0)
	head.add_theme_constant_override("separation", 2)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(head)
	_kicker = MenuStyle.label(kicker, 11, Color(accent, 0.8), 700, 5)
	head.add_child(_kicker)
	_title = MenuStyle.label("", 28, Color(0.96, 0.95, 0.92), 800, 2)
	head.add_child(_title)
	_lock = MenuStyle.label("", 12, Color(0.72, 0.72, 0.74), 500, 1)
	head.add_child(_lock)

	var foot := VBoxContainer.new()
	foot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	foot.offset_top = -98.0
	foot.offset_bottom = -26.0
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.add_theme_constant_override("separation", 14)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(foot)
	_status = MenuStyle.label("", 16, Color.WHITE, 600, 1)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_status.add_theme_constant_override("shadow_offset_y", 2)
	foot.add_child(_status)
	_keys = HBoxContainer.new()
	_keys.alignment = BoxContainer.ALIGNMENT_CENTER
	_keys.add_theme_constant_override("separation", 26)
	foot.add_child(_keys)
	for pair: Array in keys:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 9)
		var cap := PanelContainer.new()
		var box := UiStyle.box(Color(accent, 0.1), Color(accent, 0.55), 1, 3)
		box.content_margin_left = 8.0
		box.content_margin_right = 8.0
		box.content_margin_top = 2.0
		box.content_margin_bottom = 2.0
		cap.add_theme_stylebox_override("panel", box)
		cap.add_child(MenuStyle.label(pair[0], 10, accent, 700, 1))
		row.add_child(cap)
		row.add_child(MenuStyle.label(pair[1], 11, Color(0.74, 0.74, 0.76), 500))
		_keys.add_child(row)


func name_lock(title: String, lock: String) -> void:
	_title.text = title.to_upper()
	_lock.text = lock


func say(text: String, color: Color) -> void:
	if _status.text == text:
		return
	_status.text = text
	_status.add_theme_color_override("font_color", color)
	if _status_tween:
		_status_tween.kill()
	_status.modulate.a = 0.2
	_status_tween = create_tween()
	_status_tween.tween_property(_status, "modulate:a", 1.0, 0.18)
