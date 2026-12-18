class_name ItemSlot
extends Panel
## One square in the backpack or on the equipment tab. Shows an item stack and
## handles drag and drop; the InventoryScreen owning it does the actual moves.

signal dropped_on(slot: ItemSlot, data: Dictionary)
signal clicked(slot: ItemSlot, button: MouseButton, shift: bool)

const SIZE := 60.0

## "backpack" or "equipment".
var kind := "backpack"
## Backpack slot index, or equipment slot id.
var key: Variant = 0
var item_id := ""

var _swatch: Panel
var _name_label: Label
var _count_label: Label
var _placeholder: Label
var _style: StyleBoxFlat
var _hovered := false


func _init(slot_kind: String, slot_key: Variant, placeholder: String = "") -> void:
	kind = slot_kind
	key = slot_key
	custom_minimum_size = Vector2(SIZE, SIZE)
	mouse_filter = Control.MOUSE_FILTER_STOP

	_style = StyleBoxFlat.new()
	_style.bg_color = Color(0.1, 0.1, 0.09, 0.85)
	_style.border_color = Color(0.35, 0.33, 0.28)
	_style.set_border_width_all(2)
	_style.set_corner_radius_all(4)
	add_theme_stylebox_override("panel", _style)

	_placeholder = _label(11, Color(1, 1, 1, 0.25))
	_placeholder.text = placeholder
	_placeholder.set_anchors_preset(Control.PRESET_FULL_RECT)
	_placeholder.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_placeholder.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_placeholder)

	_swatch = Panel.new()
	_swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_swatch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 7)
	add_child(_swatch)

	_name_label = _label(12, Color.WHITE)
	_name_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_name_label.offset_bottom = -8.0  # Leave room for the count.
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_name_label)

	_count_label = _label(13, Color.WHITE)
	_count_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 4)
	_count_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_count_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_count_label)

	mouse_entered.connect(func() -> void: _set_hovered(true))
	mouse_exited.connect(func() -> void: _set_hovered(false))
	set_item("", 0)


## Shows a stack, or an empty slot when id is "".
func set_item(id: String, count: int) -> void:
	item_id = id
	var has_item := id != ""
	_swatch.visible = has_item
	_name_label.visible = has_item
	_placeholder.visible = not has_item
	_count_label.text = str(count) if count > 1 else ""
	if has_item:
		var swatch_style := StyleBoxFlat.new()
		swatch_style.bg_color = Items.color(id).darkened(0.35)
		swatch_style.border_color = Items.color(id)
		swatch_style.set_border_width_all(1)
		swatch_style.set_corner_radius_all(3)
		_swatch.add_theme_stylebox_override("panel", swatch_style)
		_name_label.text = Items.short_name(id)
		tooltip_text = Items.describe(id)
		if count > 1:
			tooltip_text += "\nStack: %d (%.1f kg)" % [count, Items.weight(id) * count]
	else:
		tooltip_text = ""


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.pressed and (click.button_index == MOUSE_BUTTON_RIGHT or click.button_index == MOUSE_BUTTON_LEFT):
		if click.button_index == MOUSE_BUTTON_RIGHT or click.shift_pressed or click.double_click:
			clicked.emit(self, click.button_index if not click.double_click else MOUSE_BUTTON_RIGHT, click.shift_pressed)
			accept_event()


func _get_drag_data(_at_position: Vector2) -> Variant:
	if item_id == "":
		return null
	var preview := ItemSlot.new(kind, key)
	preview.set_item(item_id, 0)
	preview.modulate.a = 0.8
	# Centre the preview on the cursor.
	var holder := Control.new()
	holder.add_child(preview)
	preview.position = -Vector2(SIZE, SIZE) / 2.0
	set_drag_preview(holder)
	return {"inventory_item": true, "kind": kind, "key": key, "id": item_id}


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not (data is Dictionary and data.get("inventory_item", false)):
		return false
	if kind == "equipment":
		return Items.equip_slot(data["id"]) == key
	return true


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	dropped_on.emit(self, data)


func _set_hovered(on: bool) -> void:
	_hovered = on
	_style.border_color = Color(0.85, 0.75, 0.45) if on else Color(0.35, 0.33, 0.28)


func _label(size: int, color: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 3)
	return label
