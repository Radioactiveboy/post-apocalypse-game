class_name CharacterMenu
extends CanvasLayer
## The character menu: one full-screen panel over painted hive-city art, with
## tabs for the backpack, equipment, skills, quests, journal, map and reputation.
## U opens and closes it; Tab or I opens it on the backpack, O on the quests, J on
## the journal and M on the map, and Q and E flip between tabs. Built in code; call bind() with the
## player (see scripts/player.gd).

signal opened_changed(open: bool)
## The player asked to use an item from a backpack slot.
signal use_requested(index: int)
## The player dropped a stack out of the backpack or off their body.
signal drop_requested(kind: String, key: Variant)

enum Page { INVENTORY, EQUIPMENT, SKILLS, QUESTS, JOURNAL, MAP, RELATIONS }

## [title, icon, shortcut shown on the tab's tooltip, hint along the bottom].
const PAGES := [
	["Inventory", "inventory", "Tab / I", "Click an item for options  ·  Drag to move or stack  ·  Shift+click to split  ·  Right-click to use or wear"],
	["Equipment", "equipment", "", "Click an item for options  ·  Drag gear onto the body  ·  Right-click to take it off  ·  Drag the figure to turn it"],
	["Skills", "skills", "", "Earn experience to level up  ·  Click + to spend a skill point"],
	["Quests", "quests", "O", "Double-click or Enter makes a quest your current one  ·  [K] switches as you play"],
	["Journal", "journal", "J", "Evidence you've found, leads to follow up and notes on what you've seen"],
	["Map", "map", "M", "Ground floor plan  ·  Open units are lit"],
	["Reputation", "relations", "", "Factions: click one to see how they see you  ·  Karma: the weight of your good and bad deeds"],
]
## Actions that open the menu straight onto a page, or close it if that page is showing.
const PAGE_ACTIONS := {"inventory": Page.INVENTORY, "quests": Page.QUESTS, "journal": Page.JOURNAL, "map": Page.MAP}
const LOCATION := "Happy Heights  ·  Zone I-22  ·  Sector 14"
## Block PA announcements that cycle along the bottom.
const ANNOUNCEMENTS: Array[String] = [
	"Ration Depot 7 is closed until further notice. Queueing outside is prohibited.",
	"Hab Lifts 1 to 3 are out of service. Maintenance has been notified.",
	"Transit Gate 14-S remains sealed by order of the block authority.",
	"Report unlicensed traders to block security. Rewards are paid in water credits.",
	"Atrium air quality today: ACCEPTABLE. Filter masks are recommended.",
	"Residents are reminded that the memorial is not a waste disposal point.",
]
const ANNOUNCE_SECONDS := 8.0

var is_open := false
var current_page := Page.INVENTORY

var _root: Control
var _gear: GearPages
var _skills_page: SkillsPage
var _quests_page: QuestsPage
var _journal_page: JournalPage
var _map_page: MapPage
var _relations_page: RelationsPage
var _pages: Array[Control] = []
var _tab_buttons: Array[Button] = []
var _hint: Label
var _ticker: Label
var _ticker_index := 0
var _ticker_time := 0.0
var _had_mouse_captured := false


func _ready() -> void:
	layer = 10
	_gear = GearPages.new()
	_gear.name = "GearPages"
	add_child(_gear)
	_gear.use_requested.connect(use_requested.emit)
	_gear.drop_requested.connect(drop_requested.emit)
	_skills_page = SkillsPage.new()
	_quests_page = QuestsPage.new()
	_journal_page = JournalPage.new()
	_map_page = MapPage.new()
	_relations_page = RelationsPage.new()
	_pages = [_gear.inventory_page, _gear.equipment_page, _skills_page, _quests_page, _journal_page, _map_page, _relations_page]

	var root := DropZone.new()
	root.menu = self
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	_root = root

	var backdrop := MenuArt.cover(MenuArt.BACKDROP)
	backdrop.modulate = Color(0.85, 0.82, 0.78)
	root.add_child(backdrop)
	root.add_child(_shade())

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 40)
	margin.add_theme_constant_override("margin_right", 40)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 14)
	root.add_child(margin)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	column.add_child(_build_header())
	column.add_child(_build_tabs())

	var content := MarginContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("margin_top", 4)
	for page in _pages:
		page.visible = false
		content.add_child(page)
	column.add_child(content)
	column.add_child(_build_footer())

	root.visible = false
	show_page(Page.INVENTORY)


func bind(player: Node3D) -> void:
	_gear.bind(player.inventory, player.equipment, player.stats, player.MODEL_PATH, player.flashlight)
	_gear.show_ink(player.progression)
	_skills_page.bind(player.progression, player.stats)
	_quests_page.bind(player.quests)
	_journal_page.bind(player.journal)
	_map_page.set_tracked(player)
	_relations_page.bind(player.relations, player.karma)


func toggle() -> void:
	set_open(not is_open)


func set_open(open: bool) -> void:
	if open == is_open:
		return
	is_open = open
	_root.visible = open
	_gear.close_actions()
	if open:
		_had_mouse_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_gear.refresh()
		_root.modulate.a = 0.0
		create_tween().tween_property(_root, "modulate:a", 1.0, 0.15)
	elif _had_mouse_captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	opened_changed.emit(open)


func show_page(page: int) -> void:
	current_page = page
	_gear.close_actions()
	for i in _pages.size():
		_pages[i].visible = i == page
		_tab_buttons[i].set_pressed_no_signal(i == page)
	_hint.text = PAGES[page][3]


func _process(delta: float) -> void:
	if not is_open:
		return
	_ticker_time += delta
	if _ticker_time >= ANNOUNCE_SECONDS:
		_ticker_time = 0.0
		_ticker_index = (_ticker_index + 1) % ANNOUNCEMENTS.size()
		var swap := create_tween()
		swap.tween_property(_ticker, "modulate:a", 0.0, 0.3)
		swap.tween_callback(func() -> void: _ticker.text = "PA  //  " + ANNOUNCEMENTS[_ticker_index])
		swap.tween_property(_ticker, "modulate:a", 1.0, 0.3)


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or event.is_echo():
		return
	# Searching or picking a lock has the keys to itself.
	if not is_open and LootMenu.is_busy(get_tree()):
		return
	if event.is_action_pressed("character_menu"):
		toggle()
	elif is_open and event.is_action_pressed("release_mouse"):
		_had_mouse_captured = false
		set_open(false)
	elif is_open and event.is_action_pressed("menu_prev_tab"):
		show_page(posmod(current_page - 1, _pages.size()))
	elif is_open and event.is_action_pressed("menu_next_tab"):
		show_page(posmod(current_page + 1, _pages.size()))
	else:
		for action: String in PAGE_ACTIONS:
			if event.is_action_pressed(action):
				var page: int = PAGE_ACTIONS[action]
				if is_open and current_page == page:
					set_open(false)
				else:
					show_page(page)
					set_open(true)
				get_viewport().set_input_as_handled()
				return
		return
	get_viewport().set_input_as_handled()


# --- Chrome ----------------------------------------------------------------------

## Darkens the art behind the header and footer so text stays readable.
func _shade() -> TextureRect:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.2, 0.75, 1.0])
	ramp.colors = PackedColorArray([Color(0, 0, 0, 0.85), Color(0, 0, 0, 0.3), Color(0, 0, 0, 0.35), Color(0, 0, 0, 0.9)])
	var texture := GradientTexture2D.new()
	texture.gradient = ramp
	texture.fill_from = Vector2(0, 0)
	texture.fill_to = Vector2(0, 1)
	var shade := MenuArt.cover(texture)
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	return shade


func _build_header() -> Control:
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", 0)
	var title := MenuStyle.label("SURVIVOR", 30, UiStyle.TEXT, 900, 6)
	title.add_theme_color_override("font_shadow_color", Color(1.0, 0.6, 0.2, 0.35))
	title.add_theme_constant_override("shadow_outline_size", 8)
	names.add_child(title)
	names.add_child(UiStyle.label(LOCATION, 13, UiStyle.ACCENT))
	header.add_child(names)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(spacer)

	var papers := VBoxContainer.new()
	papers.alignment = BoxContainer.ALIGNMENT_CENTER
	papers.add_theme_constant_override("separation", 2)
	var id_line := MenuStyle.label("HAB ID  ·  UNREGISTERED", 11, UiStyle.TEXT_DIM, 600, 2)
	id_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	papers.add_child(id_line)
	var work_line := MenuStyle.label("WORK PERMIT  ·  NONE", 11, UiStyle.TEXT_DIM, 600, 2)
	work_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	papers.add_child(work_line)
	header.add_child(papers)

	var close := Button.new()
	close.text = "CLOSE  [U]"
	UiStyle.style_button(close)
	close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(set_open.bind(false))
	header.add_child(close)
	return header


func _build_tabs() -> Control:
	var strip := VBoxContainer.new()
	strip.add_theme_constant_override("separation", 0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	for i in PAGES.size():
		var button := _tab_button(PAGES[i])
		button.pressed.connect(show_page.bind(i))
		_tab_buttons.append(button)
		row.add_child(button)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	var keys := UiStyle.label("[Q]  [E]  switch tab", 12, UiStyle.TEXT_DIM)
	keys.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(keys)
	strip.add_child(row)
	var rule := ColorRect.new()
	rule.color = Color(UiStyle.ACCENT, 0.45)
	rule.custom_minimum_size.y = 1
	strip.add_child(rule)
	return strip


func _tab_button(page: Array) -> Button:
	var button := Button.new()
	button.text = (page[0] as String).to_upper()
	button.icon = MenuArt.ICONS[page[1]]
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_NONE
	if page[2] != "":
		button.tooltip_text = "%s  [%s]" % [page[0], page[2]]
	var normal := UiStyle.box(Color(0.05, 0.045, 0.035, 0.72), UiStyle.EDGE_DIM, 0, 2)
	normal.corner_radius_bottom_left = 0
	normal.corner_radius_bottom_right = 0
	normal.border_width_top = 1
	normal.content_margin_left = 13
	normal.content_margin_right = 15
	normal.content_margin_top = 9
	normal.content_margin_bottom = 9
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.14, 0.11, 0.08, 0.85)
	hover.border_color = UiStyle.EDGE
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.27, 0.19, 0.1, 0.92)
	pressed.border_color = UiStyle.ACCENT
	pressed.border_width_top = 2
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("hover_pressed", pressed)
	button.add_theme_font_override("font", MenuStyle.font(700, 2))
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_constant_override("icon_max_width", 22)
	button.add_theme_constant_override("h_separation", 8)
	button.add_theme_color_override("font_color", UiStyle.TEXT_DIM)
	button.add_theme_color_override("font_hover_color", UiStyle.TEXT)
	button.add_theme_color_override("font_pressed_color", UiStyle.ACCENT)
	button.add_theme_color_override("font_hover_pressed_color", UiStyle.ACCENT)
	button.add_theme_color_override("icon_normal_color", UiStyle.TEXT_DIM)
	button.add_theme_color_override("icon_hover_color", UiStyle.TEXT)
	button.add_theme_color_override("icon_pressed_color", UiStyle.ACCENT)
	button.add_theme_color_override("icon_hover_pressed_color", UiStyle.ACCENT)
	return button


func _build_footer() -> Control:
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 16)
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint = UiStyle.label("", 12, UiStyle.TEXT_DIM)
	footer.add_child(_hint)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(spacer)
	_ticker = MenuStyle.label("PA  //  " + ANNOUNCEMENTS[0], 11, Color(UiStyle.ACCENT, 0.75), 500, 1)
	footer.add_child(_ticker)
	return footer


## Anywhere outside the panels: dropping a dragged stack here drops it on the floor.
class DropZone:
	extends Control

	var menu: CharacterMenu

	func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
		return data is Dictionary and data.get("inventory_item", false)

	func _drop_data(_at_position: Vector2, data: Variant) -> void:
		menu.drop_requested.emit(data["kind"], data["key"])
