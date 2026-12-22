class_name ItemSlot
extends Panel
## One square in the backpack or on the equipment tab. Shows an item stack and
## handles drag and drop; the GearPages owning it does the actual moves.

signal dropped_on(slot: ItemSlot, data: Dictionary)
signal clicked(slot: ItemSlot, button: MouseButton, shift: bool)

const SIZE := 60.0

## "backpack" or "equipment".
var kind := "backpack"
## Backpack slot index, or equipment slot id.
var key: Variant = 0
var item_id := ""
## When true a plain left click (press and release without dragging) also
## sends `clicked`, for windows where clicking an item acts on it (LootMenu)
## or opens its action menu (GearPages). Shift+click is sent on the press only.
var click_to_act := false
## Picked out with a lit border (the shop window's ticket).
var selected := false:
	set(value):
		selected = value
		_set_hovered(_hovered)

var _swatch: Panel
var _icon: TextureRect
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

	_style = UiStyle.box(UiStyle.BG_DARK, UiStyle.EDGE_DIM, 1, 3)
	_style.shadow_color = Color(UiStyle.ACCENT, 0.0)
	_style.shadow_size = 5
	add_theme_stylebox_override("panel", _style)
	# A faint inner bevel so empty slots read as recessed.
	var bevel := Panel.new()
	bevel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bevel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
	var bevel_style := UiStyle.box(Color(1, 1, 1, 0.02), Color(0, 0, 0, 0.5), 1, 2)
	bevel_style.border_width_bottom = 0
	bevel_style.border_width_right = 0
	bevel.add_theme_stylebox_override("panel", bevel_style)
	add_child(bevel)

	_placeholder = _label(10, Color(UiStyle.TEXT_DIM, 0.35))
	_placeholder.text = placeholder
	_placeholder.set_anchors_preset(Control.PRESET_FULL_RECT)
	_placeholder.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_placeholder.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_placeholder)

	_swatch = Panel.new()
	_swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_swatch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 7)
	add_child(_swatch)

	_icon = TextureRect.new()
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	# Item art is 256 px; mipmaps keep it clean at slot size.
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 2)
	add_child(_icon)

	_name_label = _label(12, Color.WHITE)
	_name_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_name_label.offset_bottom = -8.0  # Leave room for the count.
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_name_label)

	_count_label = _label(13, UiStyle.TEXT)
	_count_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 4)
	_count_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_count_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_count_label)

	mouse_entered.connect(func() -> void: _set_hovered(true))
	mouse_exited.connect(func() -> void: _set_hovered(false))
	set_item("", 0)


## Shows a stack, or an empty slot when id is "". `badge` takes the count's
## place in the corner (the flashlight's charge).
func set_item(id: String, count: int, badge := "") -> void:
	item_id = id
	var has_item := id != ""
	var icon: Texture2D = ItemIcons.icons.get(id) if has_item else null
	_icon.texture = icon
	_icon.visible = icon != null
	_swatch.visible = has_item and icon == null
	_name_label.visible = has_item and icon == null
	_placeholder.visible = not has_item
	_count_label.text = badge if badge != "" else (str(count) if count > 1 else "")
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
	elif click and click_to_act and not click.pressed and not click.shift_pressed and click.button_index == MOUSE_BUTTON_LEFT and Rect2(Vector2.ZERO, size).has_point(click.position):
		clicked.emit(self, MOUSE_BUTTON_LEFT, click.shift_pressed)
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
	var lit := on or selected
	_style.border_color = UiStyle.ACCENT if lit else UiStyle.EDGE_DIM
	_style.shadow_color = Color(UiStyle.ACCENT, (0.45 if selected else 0.25) if lit else 0.0)


func _label(size: int, color: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 3)
	return label
