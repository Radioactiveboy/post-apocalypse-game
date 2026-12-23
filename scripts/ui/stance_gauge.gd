class_name StanceGauge
extends CanvasLayer
## Bottom left while you're crouched, above the flashlight's battery: the
## key, and whether anyone has noticed you. Call bind() with the player.

## Someone who's after you counts from this close (m).
const RANGE := 30.0
const CHECK_EVERY := 0.2
const HIDDEN := Color(0.55, 0.8, 0.62)
const LIT := Color(0.95, 0.76, 0.36)
const SPOTTED := Color(0.95, 0.3, 0.2)

var _player: Node3D
var _plate: PanelContainer
var _state: Label
var _check_in := 0.0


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
	_plate.offset_top -= 42.0
	_plate.offset_bottom -= 42.0
	_plate.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_plate.modulate.a = 0.0
	root.add_child(_plate)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_child(row)
	row.add_child(_text("[C]", 12, MenuStyle.STEEL))
	row.add_child(_text("CROUCHED", 12, MenuStyle.STEEL))
	_state = _text("HIDDEN", 15, HIDDEN)
	row.add_child(_state)


func bind(player: Node3D) -> void:
	_player = player


func _process(delta: float) -> void:
	if _player == null:
		return
	var down := Crouch.is_crouching(_player)
	_plate.modulate.a = move_toward(_plate.modulate.a, 1.0 if down else 0.0, delta * 6.0)
	_check_in -= delta
	if not down or _check_in > 0.0:
		return
	_check_in = CHECK_EVERY
	if _is_spotted():
		_show("SPOTTED", SPOTTED)
	elif (_player.get("flashlight") as Flashlight).is_on:
		_show("LIGHT'S ON", LIT)
	else:
		_show("HIDDEN", HIDDEN)


func _is_spotted() -> bool:
	for node in get_tree().get_nodes_in_group(Nameplates.GROUP):
		var other := node as Node3D
		if other and other.is_visible_in_tree() and other.has_method("is_engaged") and other.call("is_engaged") and other.global_position.distance_to(_player.global_position) < RANGE:
			return true
	return false


func _show(text: String, color: Color) -> void:
	_state.text = text
	_state.add_theme_color_override("font_color", color)


func _text(text: String, size: int, color: Color) -> Label:
	var label := MenuStyle.label(text, size, color, 700, 1)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label
