class_name InventoryScreen
extends CanvasLayer
## The backpack window, opened with Tab or I. Two tabs: Backpack (slots and a
## weight limit) and Equipment (body slots, with the backpack alongside so
## items can be dragged across). Built in code; call bind() with the player's
## inventory and equipment.

signal opened_changed(open: bool)
## The player asked to use an item from a backpack slot.
signal use_requested(index: int)
## The player dragged a stack out of the window to drop it on the ground.
signal drop_requested(kind: String, key: Variant)

const COLUMNS := 6
const EQUIPMENT_COLUMNS := 4
const PANEL_COLOR := Color(0.12, 0.11, 0.09, 0.94)
const ACCENT := Color(0.85, 0.75, 0.45)

var is_open := false

var _inventory: Inventory
var _equipment: Equipment
var _backpack_slots: Array[ItemSlot] = []
var _equipment_slots := {}  # slot id -> ItemSlot
var _equipment_names := {}  # slot id -> Label
var _weight_bars: Array[ProgressBar] = []
var _weight_labels: Array[Label] = []
var _tabs: TabContainer
var _had_mouse_captured := false


func _ready() -> void:
	layer = 10
	var root := DropZone.new()
	root.screen = self
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	style.border_color = Color(0.4, 0.36, 0.28)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)

	_tabs = TabContainer.new()
	_tabs.add_theme_font_size_override("font_size", 16)
	column.add_child(_tabs)
	_tabs.add_child(_build_backpack_tab())
	_tabs.add_child(_build_equipment_tab())

	var hint := Label.new()
	hint.text = "Drag to move or stack  ·  Shift+click to split a stack  ·  Right-click to use, equip or take off\nDrag out of the window to drop on the ground  ·  Tab or I to close"
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)

	root.visible = false


func bind(inventory: Inventory, equipment: Equipment) -> void:
	_inventory = inventory
	_equipment = equipment
	inventory.changed.connect(_refresh)
	equipment.changed.connect(_refresh)
	_refresh()


func toggle() -> void:
	set_open(not is_open)


func set_open(open: bool) -> void:
	if open == is_open:
		return
	is_open = open
	get_child(0).visible = open
	if open:
		_had_mouse_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_refresh()
	elif _had_mouse_captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	opened_changed.emit(open)


func show_tab(index: int) -> void:
	_tabs.current_tab = index


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("inventory"):
		toggle()
		get_viewport().set_input_as_handled()
	elif is_open and event.is_action_pressed("release_mouse"):
		_had_mouse_captured = false
		set_open(false)
		get_viewport().set_input_as_handled()


func _build_backpack_tab() -> Control:
	var page := VBoxContainer.new()
	page.name = "Backpack"
	page.add_theme_constant_override("separation", 10)

	var grid := _make_grid(COLUMNS)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for i in Inventory.SLOT_COUNT:
		var slot := _make_slot("backpack", i)
		_backpack_slots.append(slot)
		grid.add_child(slot)
	page.add_child(grid)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	footer.add_child(_make_weight_row())
	var sort := Button.new()
	sort.text = "Sort"
	sort.focus_mode = Control.FOCUS_NONE
	sort.pressed.connect(func() -> void: _inventory.sort())
	footer.add_child(sort)
	page.add_child(footer)
	return page


func _build_equipment_tab() -> Control:
	var page := HBoxContainer.new()
	page.name = "Equipment"
	page.add_theme_constant_override("separation", 24)

	var worn := VBoxContainer.new()
	worn.add_theme_constant_override("separation", 6)
	var title := _make_title("Worn")
	worn.add_child(title)
	var rows := GridContainer.new()
	rows.columns = 2
	rows.add_theme_constant_override("h_separation", 10)
	rows.add_theme_constant_override("v_separation", 6)
	for id: String in Equipment.SLOTS:
		var slot := _make_slot("equipment", id)
		slot.custom_minimum_size = Vector2(52, 52)
		_equipment_slots[id] = slot
		rows.add_child(slot)
		var name_label := Label.new()
		name_label.custom_minimum_size.x = 120
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_label.add_theme_font_size_override("font_size", 13)
		_equipment_names[id] = name_label
		rows.add_child(name_label)
	worn.add_child(rows)
	page.add_child(worn)

	# A second view of the backpack, so items can be dragged onto the body.
	var pack := VBoxContainer.new()
	pack.add_theme_constant_override("separation", 6)
	pack.add_child(_make_title("Backpack"))
	var grid := _make_grid(EQUIPMENT_COLUMNS)
	for i in Inventory.SLOT_COUNT:
		var slot := _make_slot("backpack", i)
		slot.custom_minimum_size = Vector2(50, 50)
		_backpack_slots.append(slot)
		grid.add_child(slot)
	pack.add_child(grid)
	pack.add_child(_make_weight_row())
	page.add_child(pack)
	return page


func _make_slot(kind: String, key: Variant, placeholder: String = "") -> ItemSlot:
	var slot := ItemSlot.new(kind, key, placeholder)
	slot.dropped_on.connect(_on_dropped)
	slot.clicked.connect(_on_clicked)
	return slot


func _make_grid(columns: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	return grid


func _make_title(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", ACCENT)
	return label


func _make_weight_row() -> Control:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 8)
	var bar := ProgressBar.new()
	bar.max_value = Inventory.MAX_WEIGHT
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(120, 10)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0, 0, 0, 0.5)
	bar.add_theme_stylebox_override("background", background)
	bar.add_theme_stylebox_override("fill", StyleBoxFlat.new())
	row.add_child(bar)
	var label := Label.new()
	label.add_theme_font_size_override("font_size", 13)
	row.add_child(label)
	_weight_bars.append(bar)
	_weight_labels.append(label)
	return row


func _refresh() -> void:
	if _inventory == null:
		return
	for slot in _backpack_slots:
		var stack := _inventory.get_slot(slot.key)
		slot.set_item(stack.get("id", ""), stack.get("count", 0))
	for id: String in _equipment_slots:
		var item := _equipment.get_item(id)
		_equipment_slots[id].set_item(item, 1)
		_equipment_names[id].text = Items.display_name(item) if item != "" else Equipment.slot_name(id)
		_equipment_names[id].modulate.a = 1.0 if item != "" else 0.4
	var weight := _inventory.total_weight()
	var ratio := weight / Inventory.MAX_WEIGHT
	var fill_color := Color(0.45, 0.65, 0.35)
	if ratio > 0.9:
		fill_color = Color(0.85, 0.3, 0.25)
	elif ratio > 0.7:
		fill_color = Color(0.85, 0.7, 0.3)
	for bar in _weight_bars:
		bar.value = weight
		(bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = fill_color
	for label in _weight_labels:
		label.text = "%.1f / %.0f kg" % [weight, Inventory.MAX_WEIGHT]


func _on_dropped(target: ItemSlot, data: Dictionary) -> void:
	if target.kind == "backpack":
		if data["kind"] == "backpack":
			_inventory.move(data["key"], target.key)
		elif not _equipment.unequip(_inventory, data["key"], target.key):
			_flash_full()
	elif data["kind"] == "backpack":
		_equipment.equip_from(_inventory, data["key"], target.key)


func _on_clicked(slot: ItemSlot, button: MouseButton, shift: bool) -> void:
	if slot.item_id == "":
		return
	if slot.kind == "equipment":
		if button == MOUSE_BUTTON_RIGHT and not _equipment.unequip(_inventory, slot.key):
			_flash_full()
	elif button == MOUSE_BUTTON_LEFT and shift:
		_inventory.split(slot.key)
	elif button == MOUSE_BUTTON_RIGHT:
		if Items.equip_slot(slot.item_id) != "":
			_equipment.equip_from(_inventory, slot.key)
		elif Items.is_usable(slot.item_id):
			use_requested.emit(slot.key)


func _flash_full() -> void:
	for label in _weight_labels:
		label.modulate = Color(1, 0.4, 0.4)
		create_tween().tween_property(label, "modulate", Color.WHITE, 0.6)


## Full-screen background: dropping a dragged item here drops it on the ground.
class DropZone:
	extends Control

	var screen: InventoryScreen

	func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
		return data is Dictionary and data.get("inventory_item", false)

	func _drop_data(_at_position: Vector2, data: Variant) -> void:
		screen.drop_requested.emit(data["kind"], data["key"])
