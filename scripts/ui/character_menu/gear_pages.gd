class_name GearPages
extends Node
## The character menu's Inventory and Equipment pages. Inventory is the
## backpack grid with an inspector for the item under the mouse; Equipment is
## the character on the hab registry wall with gear slots down each side, their
## condition, and the backpack alongside so items can be dragged onto the body.
## Add to the tree, call bind(), then put inventory_page and equipment_page
## where they should show.

## The player asked to use an item from a backpack slot.
signal use_requested(index: int)
## The player dropped a stack on the floor.
signal drop_requested(kind: String, key: Variant)

const COLUMNS := 6
const EQUIPMENT_COLUMNS := 8
const LEFT_SLOTS: Array[String] = ["head", "face", "torso", "back"]
const RIGHT_SLOTS: Array[String] = ["weapon", "hands", "legs", "feet"]
## Matches the registry wall picture's shape, so its height marks aren't cropped.
const PREVIEW_SIZE := Vector2i(240, 371)
const STAT_COLORS := {
	"Health": Color(0.85, 0.22, 0.2),
	"Stamina": Color(0.9, 0.8, 0.3),
	"Food": Color(0.85, 0.58, 0.28),
	"Water": Color(0.35, 0.65, 0.95),
}

var inventory_page: Control
var equipment_page: Control

var _inventory: Inventory
var _equipment: Equipment
var _stats: SurvivalStats
var _flashlight: Flashlight
var _preview: CharacterPreview
var _inspected := ""
var _backpack_slots: Array[ItemSlot] = []
var _equipment_slots := {}  # slot id -> ItemSlot
var _equipment_names := {}  # slot id -> Label
var _weight_bars: Array[ProgressBar] = []
var _weight_labels: Array[Label] = []
var _stat_bars := {}  # stat name -> ProgressBar
var _stat_values := {}  # stat name -> Label
var _guard_values := {}  # Armour kind -> Label
var _bulk_label: Label
var _preview_holder: Control
var _inspect_icon: TextureRect
var _inspect_name: Label
var _inspect_text: Label
var _inspect_hint: Label
var _actions: ItemActionMenu


func _ready() -> void:
	var icons := ItemIcons.new()
	icons.name = "ItemIcons"
	add_child(icons)
	inventory_page = _build_inventory_page()
	equipment_page = _build_equipment_page()
	_inspect("")
	# The click menu sits on its own layer, above the character menu.
	var layer := CanvasLayer.new()
	layer.layer = 11
	add_child(layer)
	_actions = ItemActionMenu.new()
	layer.add_child(_actions)


## Closes the item click menu, e.g. when the character menu closes or changes page.
func close_actions() -> void:
	_actions.close()


## model_path is the player's character model, shown on the equipment page.
func bind(inventory: Inventory, equipment: Equipment, stats: SurvivalStats, model_path: String = "", flashlight: Flashlight = null) -> void:
	_inventory = inventory
	_equipment = equipment
	_stats = stats
	_flashlight = flashlight
	if flashlight:
		flashlight.changed.connect(_on_flashlight_changed)
	_preview = CharacterPreview.new(model_path, equipment, PREVIEW_SIZE)
	_preview.wounds_of = get_tree().get_first_node_in_group("player") if is_inside_tree() else null
	_preview_holder.add_child(_preview)
	inventory.changed.connect(refresh)
	equipment.changed.connect(refresh)
	stats.changed.connect(_refresh_stats)
	refresh()


## Shows the survivor's tattoo on the equipment page too, now and once they've
## had it done.
func show_ink(progression: Progression) -> void:
	var update := func() -> void: _preview.show_ink(progression.ink)
	progression.changed.connect(update)
	update.call()


func refresh() -> void:
	if _inventory == null:
		return
	for slot in _backpack_slots:
		var stack := _inventory.get_slot(slot.key)
		slot.set_item(stack.get("id", ""), stack.get("count", 0), _badge(stack.get("id", "")))
	for id: String in _equipment_slots:
		var item := _equipment.get_item(id)
		_equipment_slots[id].set_item(item, 1)
		_equipment_names[id].text = Items.display_name(item) if item != "" else Equipment.slot_name(id)
		_equipment_names[id].add_theme_color_override("font_color", UiStyle.TEXT if item != "" else UiStyle.TEXT_DIM)
	_refresh_protection()
	var weight := _inventory.total_weight()
	var ratio := weight / _inventory.max_weight()
	var fill_color := Color(0.45, 0.65, 0.35)
	if ratio > 0.9:
		fill_color = Color(0.85, 0.3, 0.25)
	elif ratio > 0.7:
		fill_color = Color(0.85, 0.7, 0.3)
	for bar in _weight_bars:
		bar.max_value = _inventory.max_weight()
		bar.value = weight
		(bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = fill_color
	for label in _weight_labels:
		label.text = "%.1f / %.0f kg" % [weight, _inventory.max_weight()]
	_refresh_stats()


# --- Inventory page ------------------------------------------------------------

func _build_inventory_page() -> Control:
	var page := HBoxContainer.new()
	page.name = "Inventory"
	page.add_theme_constant_override("separation", 18)
	page.alignment = BoxContainer.ALIGNMENT_CENTER

	var pack := VBoxContainer.new()
	pack.add_theme_constant_override("separation", 14)
	var grid := _make_grid(COLUMNS, 8)
	for i in Inventory.SLOT_COUNT:
		var slot := _make_slot("backpack", i)
		slot.custom_minimum_size = Vector2(84, 84)
		_backpack_slots.append(slot)
		grid.add_child(slot)
	pack.add_child(grid)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	footer.add_child(_make_weight_row())
	var sort := Button.new()
	sort.text = "SORT"
	UiStyle.style_button(sort)
	sort.pressed.connect(func() -> void: _inventory.sort())
	footer.add_child(sort)
	pack.add_child(footer)
	page.add_child(MenuArt.framed(pack, "Backpack"))

	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 18)
	side.custom_minimum_size.x = 330
	side.add_child(_build_inspector())
	side.add_child(_build_drop_target())
	page.add_child(side)
	return page


func _build_inspector() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)

	var well := PanelContainer.new()
	var well_style := UiStyle.box(Color(0, 0, 0, 0.45), UiStyle.EDGE_DIM, 1, 3)
	well.add_theme_stylebox_override("panel", well_style)
	well.custom_minimum_size = Vector2(0, 150)
	var glow := GradientTexture2D.new()
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 1.0)
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.5, 0.38, 0.2, 0.45))
	ramp.set_color(1, Color(0, 0, 0, 0))
	glow.gradient = ramp
	well.add_child(MenuArt.cover(glow))
	_inspect_icon = TextureRect.new()
	_inspect_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_inspect_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_inspect_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_inspect_icon.custom_minimum_size = Vector2(140, 140)
	well.add_child(_inspect_icon)
	column.add_child(well)

	_inspect_name = MenuStyle.label("", 18, UiStyle.TEXT, 700, 1)
	_inspect_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_inspect_name)
	_inspect_text = UiStyle.label("", 13, UiStyle.TEXT_DIM)
	_inspect_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_inspect_text.custom_minimum_size.y = 96
	column.add_child(_inspect_text)
	_inspect_hint = UiStyle.label("", 12, UiStyle.ACCENT)
	_inspect_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_inspect_hint)
	var panel := MenuArt.framed(column, "Inspect")
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return panel


## Shows an item's picture and details, or a prompt when id is "".
func _inspect(id: String) -> void:
	_inspected = id
	if id == "":
		_inspect_icon.texture = null
		_inspect_name.text = "Nothing in hand"
		_inspect_text.text = "Point at something in your pack to look it over."
		_inspect_hint.text = ""
		return
	_inspect_icon.texture = ItemIcons.icons.get(id)
	_inspect_name.text = Items.display_name(id)
	var lines := Items.describe(id).split("\n")
	lines.remove_at(0)  # The name, already shown above.
	if id == Flashlight.ITEM and _flashlight:
		lines.insert(1, "Battery %d%%" % _flashlight.percent())
	_inspect_text.text = "\n".join(lines)
	if Items.equip_slot(id) != "":
		_inspect_hint.text = "Click for options  ·  Right-click to wear it"
	elif Items.is_usable(id):
		var key: String = Items.DEFS[id].get("key", "")
		_inspect_hint.text = "Click for options  ·  Right-click: %s" % _use_verb(id).to_lower() + ("  ·  [%s] in the field" % key if key != "" else "")
	else:
		_inspect_hint.text = "Material. Worth keeping for later.  ·  Click for options"


## A marked patch of floor: drag a stack here to drop it.
func _build_drop_target() -> Control:
	var target := DropTarget.new()
	target.pages = self
	target.custom_minimum_size = Vector2(0, 74)
	var label := MenuStyle.label("DROP ON THE FLOOR", 12, UiStyle.TEXT_DIM, 700, 3)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	target.add_child(label)
	return target


# --- Equipment page ------------------------------------------------------------

func _build_equipment_page() -> Control:
	var page := HBoxContainer.new()
	page.name = "Equipment"
	page.add_theme_constant_override("separation", 18)
	page.alignment = BoxContainer.ALIGNMENT_CENTER

	# Kenshi-style: the character in the middle, gear slots down each side.
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	body.add_child(_equipment_column(LEFT_SLOTS))
	body.add_child(_build_preview())
	body.add_child(_equipment_column(RIGHT_SLOTS))
	page.add_child(MenuArt.framed(body, "Worn"))

	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 18)
	var state := VBoxContainer.new()
	state.add_theme_constant_override("separation", 10)
	state.add_child(_build_condition())
	state.add_child(_build_protection())
	side.add_child(MenuArt.framed(state, "Condition"))

	# A second view of the backpack, so items can be dragged onto the body.
	var pack := VBoxContainer.new()
	pack.add_theme_constant_override("separation", 10)
	var grid := _make_grid(EQUIPMENT_COLUMNS, 4)
	for i in Inventory.SLOT_COUNT:
		var slot := _make_slot("backpack", i)
		slot.custom_minimum_size = Vector2(48, 48)
		_backpack_slots.append(slot)
		grid.add_child(slot)
	pack.add_child(grid)
	pack.add_child(_make_weight_row())
	var pack_panel := MenuArt.framed(pack, "Backpack")
	pack_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(pack_panel)
	page.add_child(side)
	return page


func _equipment_column(slots: Array[String]) -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	for id in slots:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 2)
		var slot := _make_slot("equipment", id)
		slot.custom_minimum_size = Vector2(62, 62)
		slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_equipment_slots[id] = slot
		cell.add_child(slot)
		var name_label := UiStyle.label(Equipment.slot_name(id), 11, UiStyle.TEXT_DIM)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.custom_minimum_size.x = 80
		name_label.clip_text = true
		_equipment_names[id] = name_label
		cell.add_child(name_label)
		column.add_child(cell)
	return column


## The character stands in front of the block's registry wall, lit from above.
func _build_preview() -> Control:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiStyle.box(Color(0, 0, 0, 1), UiStyle.EDGE_DIM, 1, 2))
	frame.clip_contents = true
	frame.add_child(MenuArt.cover(MenuArt.LINEUP))
	_preview_holder = frame
	return frame


func _build_condition() -> Control:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	for stat: String in STAT_COLORS:
		grid.add_child(UiStyle.title(stat, 11, UiStyle.TEXT_DIM))
		var bar := ProgressBar.new()
		bar.max_value = SurvivalStats.MAX_VALUE
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(150, 10)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.add_theme_stylebox_override("background", UiStyle.box(Color(0, 0, 0, 0.55), UiStyle.EDGE_DIM, 1, 2))
		bar.add_theme_stylebox_override("fill", UiStyle.box(STAT_COLORS[stat], Color(0, 0, 0, 0), 1, 2))
		grid.add_child(bar)
		_stat_bars[stat] = bar
		var value := UiStyle.label("", 12)
		value.custom_minimum_size.x = 30
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		grid.add_child(value)
		_stat_values[stat] = value
	return grid


## How much of each kind of blow what's worn takes off, part by part.
func _build_protection() -> Control:
	var table := GridContainer.new()
	table.columns = Armour.KINDS.size() + 1
	table.add_theme_constant_override("h_separation", 6)
	table.add_theme_constant_override("v_separation", -2)
	table.add_child(UiStyle.title("Protection", 11, UiStyle.TEXT_DIM))
	for kind: String in Armour.KINDS:
		var title := UiStyle.label(Armour.KINDS[kind], 11, UiStyle.TEXT_DIM)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		table.add_child(title)
	for place: String in Armour.PLACES:
		table.add_child(UiStyle.label(place, 11, UiStyle.TEXT_DIM))
		_guard_values[place] = {}
		for kind: String in Armour.KINDS:
			var value := MenuStyle.label("", 12, UiStyle.TEXT, 700)
			value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			table.add_child(value)
			_guard_values[place][kind] = value
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	column.add_child(table)
	_bulk_label = UiStyle.label("", 11, UiStyle.TEXT_DIM)
	_bulk_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_bulk_label)
	return column


func _refresh_protection() -> void:
	for place: String in _guard_values:
		for kind: String in _guard_values[place]:
			# The zones of a place are covered alike by everything there is.
			var share := Armour.at(_equipment, Armour.PLACES[place][0], kind)
			var label: Label = _guard_values[place][kind]
			label.text = "%d%%" % roundi(share * 100.0) if share > 0.0 else "-"
			label.add_theme_color_override("font_color", UiStyle.ACCENT if share > 0.0 else UiStyle.TEXT_DIM)
	var extra := roundi((Armour.stamina_scale(_equipment) - 1.0) * 100.0)
	_bulk_label.text = "Sprinting and jumping cost %d%% more stamina" % extra if extra > 0 else "Nothing heavy on"


func _refresh_stats() -> void:
	if _stats == null:
		return
	var values := {"Health": _stats.health, "Stamina": _stats.stamina, "Food": _stats.hunger, "Water": _stats.thirst}
	_stat_bars["Health"].max_value = _stats.max_health
	for stat: String in values:
		_stat_bars[stat].value = values[stat]
		_stat_values[stat].text = str(roundi(values[stat]))


# --- Shared --------------------------------------------------------------------

func _make_slot(kind: String, key: Variant) -> ItemSlot:
	var slot := ItemSlot.new(kind, key)
	slot.click_to_act = true
	slot.dropped_on.connect(_on_dropped)
	slot.clicked.connect(_on_clicked)
	slot.mouse_entered.connect(func() -> void:
		if slot.item_id != "":
			_inspect(slot.item_id))
	return slot


func _make_grid(columns: int, gap: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", gap)
	grid.add_theme_constant_override("v_separation", gap)
	return grid


func _make_weight_row() -> Control:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 8)
	row.add_child(UiStyle.title("Weight", 11, UiStyle.TEXT_DIM))
	var bar := ProgressBar.new()
	bar.max_value = Inventory.MAX_WEIGHT
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(90, 10)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_theme_stylebox_override("background", UiStyle.box(Color(0, 0, 0, 0.55), UiStyle.EDGE_DIM, 1, 2))
	bar.add_theme_stylebox_override("fill", UiStyle.box(Color.WHITE, Color(0, 0, 0, 0), 1, 2))
	row.add_child(bar)
	var label := UiStyle.label("", 13)
	row.add_child(label)
	_weight_bars.append(bar)
	_weight_labels.append(label)
	return row


func _on_dropped(target: ItemSlot, data: Dictionary) -> void:
	if target.kind == "backpack":
		if data["kind"] == "backpack":
			_inventory.move(data["key"], target.key)
		elif not _equipment.unequip(_inventory, data["key"], target.key):
			_flash_full()
	elif data["kind"] == "backpack":
		if not _equipment.equip_from(_inventory, data["key"], target.key) and Items.equip_slot(data.get("id", "")) == target.key:
			_flash_full()


## Left click opens the action menu; shift+click splits a stack; right-click
## is the quick action: wear, use, or take off.
func _on_clicked(slot: ItemSlot, button: MouseButton, shift: bool) -> void:
	if slot.item_id == "":
		return
	if button == MOUSE_BUTTON_LEFT:
		if shift and slot.kind == "backpack":
			_inventory.split(slot.key)
		elif not shift:
			_open_actions(slot)
	elif slot.kind == "equipment":
		if not _equipment.unequip(_inventory, slot.key):
			_flash_full()
	elif Items.equip_slot(slot.item_id) != "":
		if not _equipment.equip_from(_inventory, slot.key):
			_flash_full()
	elif Items.is_usable(slot.item_id):
		use_requested.emit(slot.key)


## Pops up the list of things to do with the item in a slot.
func _open_actions(slot: ItemSlot) -> void:
	var id := slot.item_id
	var key: Variant = slot.key
	if slot.kind == "backpack":
		_inspect(id)
	var actions: Array = []
	if slot.kind == "equipment":
		actions.append(["Put away" if key == "weapon" else "Take off", func() -> void:
			if not _equipment.unequip(_inventory, key):
				_flash_full()])
	else:
		if Items.equip_slot(id) != "":
			actions.append(["Wield" if Weapons.is_weapon(id) or Guns.is_gun(id) else "Equip", func() -> void:
				if not _equipment.equip_from(_inventory, key):
					_flash_full()])
		if Items.is_usable(id):
			actions.append([_use_verb(id), func() -> void: use_requested.emit(key)])
		if int(_inventory.get_slot(key).get("count", 0)) > 1:
			actions.append(["Split stack", func() -> void: _inventory.split(key)])
	actions.append(["Drop", func() -> void: drop_requested.emit(slot.kind, key)])
	_actions.open(slot, id, actions)


## "Eat", "Drink", "Use" and so on, for the item's action button.
func _use_verb(id: String) -> String:
	var def: Dictionary = Items.DEFS.get(id, {})
	if def.has("eat"):
		return "Eat"
	if def.has("drink"):
		return "Drink"
	if def.has("fits"):
		return "Fit"
	if def.has("opens"):
		return "Open"
	if def.has("read"):
		return "Read"
	if id == Flashlight.ITEM and _flashlight:
		if _flashlight.is_flat():
			return "Change batteries"
		return "Switch off" if _flashlight.is_on else "Switch on"
	return "Use"


## The flashlight's slot shows its charge.
func _badge(id: String) -> String:
	return "%d%%" % _flashlight.percent() if id == Flashlight.ITEM and _flashlight else ""


func _on_flashlight_changed() -> void:
	if not inventory_page.is_visible_in_tree() and not equipment_page.is_visible_in_tree():
		return  # Opening the menu refreshes it.
	refresh()
	if _inspected == Flashlight.ITEM:
		_inspect(_inspected)


func _flash_full() -> void:
	for label in _weight_labels:
		label.modulate = Color(1, 0.4, 0.4)
		create_tween().tween_property(label, "modulate", Color.WHITE, 0.6)


## A hazard-striped patch that drops whatever is dragged onto it.
class DropTarget:
	extends Panel

	var pages: GearPages
	var _style: StyleBoxFlat

	func _init() -> void:
		_style = UiStyle.box(Color(0.05, 0.045, 0.035, 0.7), UiStyle.EDGE_DIM, 1, 3)
		_style.border_width_top = 2
		_style.border_width_bottom = 2
		add_theme_stylebox_override("panel", _style)
		clip_contents = true

	func _draw() -> void:
		var stripe := Color(0.85, 0.65, 0.15, 0.18 if _style.border_color != UiStyle.ACCENT else 0.4)
		var x := -size.y
		while x < size.x:
			var points := PackedVector2Array([Vector2(x, size.y - 3), Vector2(x + 10, size.y - 3), Vector2(x + 10 + size.y - 6, 3), Vector2(x + size.y - 6, 3)])
			draw_colored_polygon(points, stripe)
			x += 26.0

	func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
		var ok: bool = data is Dictionary and data.get("inventory_item", false)
		_style.border_color = UiStyle.ACCENT if ok else UiStyle.EDGE_DIM
		queue_redraw()
		return ok

	func _drop_data(_at_position: Vector2, data: Variant) -> void:
		pages.drop_requested.emit(data["kind"], data["key"])

	func _notification(what: int) -> void:
		if what == NOTIFICATION_MOUSE_EXIT or what == NOTIFICATION_DRAG_END:
			_style.border_color = UiStyle.EDGE_DIM
			queue_redraw()
