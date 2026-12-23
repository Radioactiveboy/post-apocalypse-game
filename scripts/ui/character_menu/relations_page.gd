class_name RelationsPage
extends PanelContainer
## The character menu's Reputation page, in two views. Factions: a wall of
## faction artwork (see Factions and tools/ui/faction_art/), each with the
## survivor's standing; click one to open its dossier: how that group sees
## you, who they are and what sways them. Karma: the scales weighing good
## deeds against bad (see KarmaPage). Call bind() with the player's Relations
## and Karma.

const CARD_ART := 166.0
## Cards per row; more rows scroll.
const CARD_COLUMNS := 5
const DOSSIER_ART := 340.0

var _relations: Relations
var _view_buttons: Array[Button] = []
var _karma_page: KarmaPage
var _wall: Control
var _cards: GridContainer
var _cards_scroll: ScrollContainer
## The group the wall is filtered to ("" for all), and its filter buttons.
var _group := ""
var _filter_buttons := {}  # group ("" for all) -> Button
var _dossier: Control
var _dossier_id := ""

# Dossier parts, refilled by _show_dossier().
var _art: TextureRect
var _art_frame: PanelContainer
var _name: Label
var _turf: Label
var _meter: HBoxContainer
var _quote: Label
var _view: Label
var _about: Label
var _sways: Label
var _scroll: ScrollContainer


func _init() -> void:
	name = "Relations"
	add_theme_stylebox_override("panel", MenuArt.frame_box(16.0))
	var cover := MenuArt.cover(MenuArt.RELATIONS)
	cover.modulate = Color(0.55, 0.52, 0.5)
	add_child(cover)
	add_child(_shade())

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	add_child(column)
	column.add_child(_build_switch())
	# The views share one spot; only one shows at a time.
	var stack := PanelContainer.new()
	stack.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(stack)
	_wall = _build_wall()
	stack.add_child(_wall)
	_dossier = _build_dossier()
	_dossier.visible = false
	stack.add_child(_dossier)
	_karma_page = KarmaPage.new()
	_karma_page.visible = false
	stack.add_child(_karma_page)
	_rebuild_cards()


func bind(relations: Relations, karma: Karma) -> void:
	_relations = relations
	relations.changed.connect(_on_changed)
	_rebuild_cards()
	_karma_page.bind(karma)


func _notification(what: int) -> void:
	# Coming back to the tab starts on the wall again.
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_show_wall()


func _on_changed(_id: String) -> void:
	_rebuild_cards()
	if _dossier.visible:
		_show_dossier(_dossier_id)


func _shade() -> TextureRect:
	var shade := TextureRect.new()
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.02, 0.015, 0.01, 0.55))
	ramp.set_color(1, Color(0.02, 0.015, 0.01, 0.97))
	ramp.add_point(0.5, Color(0.02, 0.015, 0.01, 0.88))
	var fade := GradientTexture2D.new()
	fade.gradient = ramp
	fade.fill_from = Vector2(0.5, 0.0)
	fade.fill_to = Vector2(0.5, 1.0)
	shade.texture = fade
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return shade


# --- Factions / Karma switch -------------------------------------------------

func _build_switch() -> Control:
	var inset := MarginContainer.new()
	inset.add_theme_constant_override("margin_left", 24)
	inset.add_theme_constant_override("margin_right", 24)
	inset.add_theme_constant_override("margin_top", 18)
	inset.add_theme_constant_override("margin_bottom", 4)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	inset.add_child(row)
	for i in 2:
		var button := Button.new()
		button.text = "FACTIONS" if i == 0 else "KARMA"
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		_style_switch(button, i == 0)
		button.pressed.connect(_show_view.bind(i == 1))
		_view_buttons.append(button)
		row.add_child(button)
	_view_buttons[0].set_pressed_no_signal(true)
	return inset


func _style_switch(button: Button, first: bool) -> void:
	var normal := UiStyle.box(Color(0.03, 0.03, 0.025, 0.8), UiStyle.EDGE_DIM, 1, 3)
	normal.content_margin_left = 20
	normal.content_margin_right = 20
	normal.content_margin_top = 6
	normal.content_margin_bottom = 6
	if first:
		normal.corner_radius_top_right = 0
		normal.corner_radius_bottom_right = 0
	else:
		normal.corner_radius_top_left = 0
		normal.corner_radius_bottom_left = 0
		normal.border_width_left = 0
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.12, 0.1, 0.07, 0.9)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.27, 0.19, 0.1, 0.92)
	pressed.border_color = UiStyle.ACCENT
	pressed.border_width_left = 1
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("hover_pressed", pressed)
	button.add_theme_font_override("font", MenuStyle.font(700, 3))
	button.add_theme_font_size_override("font_size", 11)
	button.add_theme_color_override("font_color", UiStyle.TEXT_DIM)
	button.add_theme_color_override("font_hover_color", UiStyle.TEXT)
	button.add_theme_color_override("font_pressed_color", UiStyle.ACCENT)
	button.add_theme_color_override("font_hover_pressed_color", UiStyle.ACCENT)


## Switches between the faction wall and the karma scales.
func _show_view(karma: bool) -> void:
	_view_buttons[0].set_pressed_no_signal(not karma)
	_view_buttons[1].set_pressed_no_signal(karma)
	_karma_page.visible = karma
	_dossier.visible = false
	_wall.visible = not karma


# --- The wall ----------------------------------------------------------------

func _build_wall() -> Control:
	var inset := MarginContainer.new()
	for side: String in ["left", "right", "bottom"]:
		inset.add_theme_constant_override("margin_" + side, 24)
	inset.add_theme_constant_override("margin_top", 8)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	inset.add_child(column)

	var title := HBoxContainer.new()
	title.add_theme_constant_override("separation", 12)
	title.add_child(MenuArt.icon_rect("relations", 24, UiStyle.ACCENT))
	title.add_child(MenuStyle.label("WHO KNOWS YOUR FACE", 20, UiStyle.TEXT, 800, 2))
	column.add_child(title)
	var text := UiStyle.label("Happy Heights, Zone I-22. Who owes you, who wants you dead and who'll still serve you a bowl of noodles. Click a faction to see how they see you.", 14, UiStyle.TEXT_DIM)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(text)

	column.add_child(_build_filter())

	# The cards, CARD_COLUMNS to a row; past two rows the grid scrolls.
	_cards = GridContainer.new()
	_cards.columns = CARD_COLUMNS
	_cards.add_theme_constant_override("h_separation", 12)
	_cards.add_theme_constant_override("v_separation", 16)
	var centre := CenterContainer.new()
	centre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	centre.use_top_left = false
	centre.add_child(_cards)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_top", 6)
	pad.add_theme_constant_override("margin_bottom", 6)
	pad.add_child(centre)
	_cards_scroll = ScrollContainer.new()
	_cards_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_cards_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cards_scroll.add_child(pad)
	column.add_child(_cards_scroll)
	return inset


## A row of buttons filtering the wall by group: All, then each of
## Factions.GROUPS, each with how many factions it holds.
func _build_filter() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	for group: String in [""] + Factions.GROUPS:
		var button := Button.new()
		button.text = "%s  %d" % ["ALL" if group == "" else group.to_upper(), Factions.in_group(group).size()]
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_style_filter(button)
		button.pressed.connect(_set_group.bind(group))
		_filter_buttons[group] = button
		row.add_child(button)
	(_filter_buttons[""] as Button).set_pressed_no_signal(true)
	return row


func _style_filter(button: Button) -> void:
	var normal := UiStyle.box(Color(0, 0, 0, 0.5), UiStyle.EDGE_DIM, 1, 10)
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	normal.content_margin_top = 3
	normal.content_margin_bottom = 3
	var hover := normal.duplicate() as StyleBoxFlat
	hover.border_color = UiStyle.EDGE
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.27, 0.19, 0.1, 0.9)
	pressed.border_color = UiStyle.ACCENT
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("hover_pressed", pressed)
	button.add_theme_font_override("font", UiStyle.title_font())
	button.add_theme_font_size_override("font_size", 11)
	button.add_theme_color_override("font_color", UiStyle.TEXT_DIM)
	button.add_theme_color_override("font_hover_color", UiStyle.TEXT)
	button.add_theme_color_override("font_pressed_color", UiStyle.ACCENT)
	button.add_theme_color_override("font_hover_pressed_color", UiStyle.ACCENT)


func _set_group(group: String) -> void:
	_group = group
	for key: String in _filter_buttons:
		(_filter_buttons[key] as Button).set_pressed_no_signal(key == group)
	_rebuild_cards()
	_cards_scroll.scroll_vertical = 0


func _rebuild_cards() -> void:
	for child in _cards.get_children():
		child.queue_free()
	var ids := Factions.in_group(_group)
	# A short row centres; a full grid keeps its columns.
	_cards.columns = clampi(ids.size(), 1, CARD_COLUMNS)
	for id: String in ids:
		_cards.add_child(_card(id))


func _card(id: String) -> Control:
	var def: Dictionary = Factions.DEFS[id]
	var accent: Color = def["color"]
	var standing := _relations.standing(id) if _relations else int(def["start"])
	var tier := Factions.tier(standing)

	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.tooltip_text = "See how %s see you" % String(def["short"]).to_lower()
	var normal := UiStyle.box(Color(0.04, 0.035, 0.03, 0.92), UiStyle.EDGE_DIM, 1, 3, 10.0)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.border_color = accent
	hover.set_border_width_all(2)
	hover.shadow_color = Color(accent, 0.35)
	hover.shadow_size = 14
	card.add_theme_stylebox_override("panel", normal)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(column)
	var art := _art_rect(Factions.art(id), CARD_ART)
	art.modulate = Color(0.86, 0.86, 0.86)
	column.add_child(art)
	var label := MenuStyle.label(String(def["name"]).to_upper(), 12, UiStyle.TEXT, 700, 1)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# Long names wrap; every card keeps room for two lines so the chips line up.
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(CARD_ART, 36.0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(label)
	var chip_row := CenterContainer.new()
	chip_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip_row.add_child(_tier_chip(tier))
	column.add_child(chip_row)

	card.mouse_entered.connect(func() -> void:
		card.add_theme_stylebox_override("panel", hover)
		art.modulate = Color.WHITE)
	card.mouse_exited.connect(func() -> void:
		card.add_theme_stylebox_override("panel", normal)
		art.modulate = Color(0.86, 0.86, 0.86))
	card.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			_show_dossier(id)
			card.accept_event())
	return card


func _tier_chip(tier: Dictionary) -> Control:
	var color: Color = tier["color"]
	var chip := PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := UiStyle.box(Color(color, 0.14), Color(color, 0.8), 1, 2)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	chip.add_theme_stylebox_override("panel", style)
	var label := UiStyle.title(String(tier["name"]), 12, color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(label)
	return chip


func _art_rect(texture: Texture2D, side: float) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.custom_minimum_size = Vector2(side, side)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


# --- The dossier -------------------------------------------------------------

func _build_dossier() -> Control:
	var inset := MarginContainer.new()
	for side: String in ["left", "right", "bottom"]:
		inset.add_theme_constant_override("margin_" + side, 22)
	inset.add_theme_constant_override("margin_top", 8)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	inset.add_child(row)

	# Left: the artwork (click it to go back) and a way back to the wall.
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 12)
	row.add_child(left)
	var back := Button.new()
	back.text = "BACK TO ALL GROUPS"
	back.focus_mode = Control.FOCUS_NONE
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	UiStyle.style_button(back)
	back.add_theme_font_override("font", UiStyle.title_font())
	back.add_theme_font_size_override("font_size", 11)
	back.pressed.connect(_show_wall)
	left.add_child(back)
	_art_frame = PanelContainer.new()
	_art_frame.mouse_filter = Control.MOUSE_FILTER_STOP
	_art_frame.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_art_frame.tooltip_text = "Back to all groups"
	_art_frame.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			_show_wall()
			_art_frame.accept_event())
	_art = _art_rect(null, DOSSIER_ART)
	_art_frame.add_child(_art)
	left.add_child(_art_frame)

	# Right: how they see you, then who they are.
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_scroll)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 8)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(text)

	text.add_child(MenuArt.heading_label("How they see you", 12))
	_name = MenuStyle.label("", 24, UiStyle.TEXT, 800, 1)
	text.add_child(_name)
	_turf = _paragraph("", 13, UiStyle.TEXT_DIM)
	text.add_child(_turf)
	_meter = HBoxContainer.new()
	_meter.add_theme_constant_override("separation", 3)
	var meter_gap := MarginContainer.new()
	meter_gap.add_theme_constant_override("margin_top", 6)
	meter_gap.add_theme_constant_override("margin_bottom", 6)
	meter_gap.add_child(_meter)
	text.add_child(meter_gap)
	_quote = _paragraph("", 19, UiStyle.TEXT)
	text.add_child(_quote)
	_view = _paragraph("", 15, UiStyle.TEXT)
	text.add_child(_view)
	text.add_child(_gap(8))
	text.add_child(MenuArt.heading_label("Who they are", 12))
	_about = _paragraph("", 14, UiStyle.TEXT_DIM)
	text.add_child(_about)
	text.add_child(_gap(4))
	text.add_child(MenuArt.heading_label("What sways them", 12))
	_sways = _paragraph("", 14, UiStyle.TEXT_DIM)
	text.add_child(_sways)
	return inset


func _paragraph(value: String, size: int, color: Color) -> Label:
	var label := UiStyle.label(value, size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_constant_override("line_spacing", 4)
	return label


func _gap(height: float) -> Control:
	var gap := Control.new()
	gap.custom_minimum_size.y = height
	return gap


func _show_wall() -> void:
	if _dossier == null or _karma_page.visible:
		return
	_dossier.visible = false
	_wall.visible = true


func _show_dossier(id: String) -> void:
	_dossier_id = id
	var def: Dictionary = Factions.DEFS[id]
	var accent: Color = def["color"]
	var standing := _relations.standing(id) if _relations else int(def["start"])
	var tier := Factions.tier(standing)
	var view := Factions.view(id, standing)

	_art.texture = Factions.art(id)
	var frame := UiStyle.box(Color(0, 0, 0, 0.6), accent, 2, 3, 6.0)
	frame.shadow_color = Color(accent, 0.3)
	frame.shadow_size = 18
	_art_frame.add_theme_stylebox_override("panel", frame)
	_name.text = String(def["name"]).to_upper()
	_turf.text = def["turf"]
	_quote.text = "\u201C%s\u201D" % view["quote"]
	_quote.add_theme_color_override("font_color", (tier["color"] as Color).lerp(UiStyle.TEXT, 0.35))
	_view.text = view["text"]
	_about.text = def["about"]
	_sways.text = def["sways"]

	for child in _meter.get_children():
		child.queue_free()
	var current := Factions.tier_index(standing)
	for i in Factions.TIERS.size():
		_meter.add_child(_meter_cell(Factions.TIERS[i], i == current))

	_scroll.scroll_vertical = 0
	_wall.visible = false
	_dossier.visible = true


## One step of the standing scale; the current one is lit in its colour.
func _meter_cell(tier: Dictionary, lit: bool) -> Control:
	var color: Color = tier["color"]
	var cell := PanelContainer.new()
	var style := UiStyle.box(Color(color, 0.85) if lit else Color(0, 0, 0, 0.45), Color(color, 1.0 if lit else 0.35), 1, 2)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	if lit:
		style.shadow_color = Color(color, 0.45)
		style.shadow_size = 8
	cell.add_theme_stylebox_override("panel", style)
	var label := UiStyle.title(String(tier["name"]), 10, Color(0.05, 0.04, 0.03) if lit else Color(color, 0.55))
	if lit:
		label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cell.add_child(label)
	return cell
