class_name KinCounter
extends CanvasLayer
## The player's Imperial Kin (the Imperium's scrip, item "imperial_kin") in
## the top right corner: a stamped brass chit and the balance in a dark
## plate. It counts up or down when the balance changes and glints gold
## when Kin comes in. Call bind() with the player's Inventory.

const KIN_ID := "imperial_kin"
const BRASS := Color(0.9, 0.7, 0.32)
const COUNT_TIME := 0.6

var _inventory: Inventory
var _shown := 0.0
var _target := 0
var _label: Label
var _plate: PanelContainer
var _chit: Control
var _tween: Tween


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
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	_plate.add_theme_stylebox_override("panel", style)
	_plate.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_KEEP_SIZE, 16)
	_plate.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	root.add_child(_plate)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_child(row)

	_chit = Control.new()
	_chit.custom_minimum_size = Vector2(22, 22)
	_chit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chit.draw.connect(_draw_chit)
	row.add_child(_chit)

	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 18)
	_label.add_theme_color_override("font_color", BRASS)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 3)
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_label)

	var unit := Label.new()
	unit.text = "KIN"
	unit.add_theme_font_size_override("font_size", 11)
	unit.add_theme_color_override("font_color", Color(0.62, 0.52, 0.36))
	unit.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(unit)
	_set_text(0)


func bind(inventory: Inventory) -> void:
	_inventory = inventory
	inventory.changed.connect(_on_changed)
	_target = inventory.count(KIN_ID)
	_shown = _target
	_set_text(_target)


func _on_changed() -> void:
	var balance := _inventory.count(KIN_ID)
	if balance == _target:
		return
	var gained := balance > _target
	_target = balance
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel()
	_tween.tween_method(func(value: float) -> void:
		_shown = value
		_set_text(roundi(value)), _shown, float(balance), COUNT_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	# A glint of gold for pay, a dull red for spending.
	_plate.modulate = Color(1.6, 1.35, 0.8) if gained else Color(1.3, 0.6, 0.55)
	_tween.tween_property(_plate, "modulate", Color.WHITE, 0.9)
	_chit.scale = Vector2(1.3, 1.3)
	_chit.pivot_offset = _chit.size / 2.0
	_tween.tween_property(_chit, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _set_text(value: int) -> void:
	_label.text = str(value)


## An octagonal brass chit with a stamped two-headed-eagle bar across it.
func _draw_chit() -> void:
	var center := _chit.size / 2.0
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		outer.append(center + Vector2(cos(a), sin(a)) * 10.5)
		inner.append(center + Vector2(cos(a), sin(a)) * 7.5)
	_chit.draw_colored_polygon(outer, BRASS.darkened(0.35))
	_chit.draw_colored_polygon(inner, BRASS)
	var dark := BRASS.darkened(0.6)
	# Wings and a body: a crude aquila stamp.
	_chit.draw_line(center + Vector2(-6, -1), center + Vector2(6, -1), dark, 2.0)
	_chit.draw_line(center + Vector2(-6, -1), center + Vector2(-4, 2), dark, 1.5)
	_chit.draw_line(center + Vector2(6, -1), center + Vector2(4, 2), dark, 1.5)
	_chit.draw_line(center + Vector2(0, -4), center + Vector2(0, 4), dark, 2.0)
