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
const LEFT_SLOTS: Array[String] = ["head", "face", "torso", "back"]
const RIGHT_SLOTS: Array[String] = ["hands", "legs", "feet"]
const PREVIEW_SIZE := Vector2i(220, 340)

var is_open := false

var _inventory: Inventory
var _equipment: Equipment
var _backpack_slots: Array[ItemSlot] = []
var _equipment_slots := {}  # slot id -> ItemSlot
var _equipment_names := {}  # slot id -> Label
var _weight_bars: Array[ProgressBar] = []
var _weight_labels: Array[Label] = []
var _tabs: TabContainer
var _preview_holder: Control
var _root: Control
var _had_mouse_captured := false


func _ready() -> void:
	layer = 10
	var icons := ItemIcons.new()
	icons.name = "ItemIcons"
	add_child(icons)

	var root := DropZone.new()
	_root = root
	root.screen = self
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.015, 0.01, 0.55)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.window_box())
	center.add_child(panel)
	# Stains over the whole window; the content draws on top.
	var overlay_holder := Control.new()
	overlay_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_holder.add_child(UiStyle.grunge_overlay())
	panel.add_child(overlay_holder)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)

	var header := HBoxContainer.new()
	header.add_child(UiStyle.title("Survivor's pack", 18))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	header.add_child(UiStyle.label("[Tab] close", 12, UiStyle.TEXT_DIM))
	column.add_child(header)
	column.add_child(_rule())

	_tabs = TabContainer.new()
	UiStyle.style_tabs(_tabs)
	column.add_child(_tabs)
	_tabs.add_child(_build_backpack_tab())
	_tabs.add_child(_build_equipment_tab())

	var hint := UiStyle.label("Drag to move or stack  ·  Shift+click to split  ·  Right-click to use, equip or take off  ·  Drag outside to drop", 11, UiStyle.TEXT_DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)

	root.visible = false


## model_path is the player's character model, shown on the equipment tab.
func bind(inventory: Inventory, equipment: Equipment, model_path: String = "") -> void:
	_inventory = inventory
	_equipment = equipment
	_preview_holder.add_child(CharacterPreview.new(model_path, equipment, PREVIEW_SIZE))
	inventory.changed.connect(_refresh)
	equipment.changed.connect(_refresh)
	_refresh()


func toggle() -> void:
	set_open(not is_open)


func set_open(open: bool) -> void:
	if open == is_open:
		return
	is_open = open
	_root.visible = open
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
	page.add_theme_constant_override("separation", 12)

	var grid := _make_grid(COLUMNS)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for i in Inventory.SLOT_COUNT:
		var slot := _make_slot("backpack", i)
		slot.custom_minimum_size = Vector2(64, 64)
		_backpack_slots.append(slot)
		grid.add_child(slot)
	page.add_child(grid)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	footer.add_child(_make_weight_row())
	var sort := Button.new()
	sort.text = "SORT"
	UiStyle.style_button(sort)
	sort.pressed.connect(func() -> void: _inventory.sort())
	footer.add_child(sort)
	page.add_child(footer)
	return page


func _build_equipment_tab() -> Control:
	var page := HBoxContainer.new()
	page.name = "Equipment"
	page.add_theme_constant_override("separation", 18)

	# Kenshi-style: the character in the middle, gear slots down each side.
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	body.add_child(_equipment_column(LEFT_SLOTS))
	body.add_child(_build_preview())
	body.add_child(_equipment_column(RIGHT_SLOTS))
	page.add_child(body)

	var divider := VSeparator.new()
	var line := StyleBoxLine.new()
	line.color = UiStyle.EDGE_DIM
	line.vertical = true
	divider.add_theme_stylebox_override("separator", line)
	page.add_child(divider)

	# A second view of the backpack, so items can be dragged onto the body.
	var pack := VBoxContainer.new()
	pack.add_theme_constant_override("separation", 8)
	pack.add_child(UiStyle.title("Backpack", 12))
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


func _equipment_column(slots: Array[String]) -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	for id in slots:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 1)
		var slot := _make_slot("equipment", id)
		slot.custom_minimum_size = Vector2(58, 58)
		slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_equipment_slots[id] = slot
		cell.add_child(slot)
		var name_label := UiStyle.label(Equipment.slot_name(id), 11, UiStyle.TEXT_DIM)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.custom_minimum_size.x = 76
		name_label.clip_text = true
		_equipment_names[id] = name_label
		cell.add_child(name_label)
		column.add_child(cell)
	return column


func _build_preview() -> Control:
	var frame := PanelContainer.new()
	var style := UiStyle.box(Color(0.05, 0.05, 0.04, 0.6), UiStyle.EDGE_DIM, 1, 3)
	frame.add_theme_stylebox_override("panel", style)

	# Warm spotlight behind the character.
	var glow := GradientTexture2D.new()
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.42)
	glow.fill_to = Vector2(1.05, 0.95)
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.42, 0.33, 0.2, 0.55))
	ramp.set_color(1, Color(0.0, 0.0, 0.0, 0.0))
	glow.gradient = ramp
	var backdrop := TextureRect.new()
	backdrop.texture = glow
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(backdrop)

	_preview_holder = frame
	return frame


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
	bar.add_theme_stylebox_override("background", UiStyle.box(Color(0, 0, 0, 0.55), UiStyle.EDGE_DIM, 1, 2))
	bar.add_theme_stylebox_override("fill", UiStyle.box(Color.WHITE, Color(0, 0, 0, 0), 1, 2))
	row.add_child(bar)
	row.add_child(UiStyle.title("Weight", 11, UiStyle.TEXT_DIM))
	row.move_child(row.get_child(-1), 0)
	var label := UiStyle.label("", 13)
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
		_equipment_names[id].add_theme_color_override("font_color", UiStyle.TEXT if item != "" else UiStyle.TEXT_DIM)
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


func _rule() -> Control:
	var rule := HSeparator.new()
	var line := StyleBoxLine.new()
	line.color = UiStyle.EDGE
	rule.add_theme_stylebox_override("separator", line)
	return rule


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
