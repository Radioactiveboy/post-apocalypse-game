class_name QuestsPage
extends HBoxContainer
## The character menu's Quests page. Every quest under way is a card on the
## left, over a picture of where it happens; the one picked is laid out on the
## right: how far along it is, what's done and what's next, anything there is to
## choose between, what's promised, and the survivor's own account of it. The
## button over the picture (or Enter, or a double click on the card) makes it
## the current quest: the one on screen, with the marker (QuestLog.track()).
##
## Pictures are assets/ui/quests/<quest id>.jpg (tools/ui/quest_art.py).

const ART := "res://assets/ui/quests/%s.jpg"
const CARD := Vector2(330.0, 84.0)
const HERO_TALL := 168.0
const NOTES_WIDE := 290.0
const DONE := Color(0.55, 0.72, 0.45)
const CHOOSE := QuestTracker.CHOOSE

var _quests: QuestLog
var _selected := ""
## Showing the finished ones instead.
var _finished := false
## Quests that have started or moved on since they were last looked at -> which.
var _fresh := {}
var _tabs: Array[Button] = []
var _list: VBoxContainer
var _list_scroll: ScrollContainer
var _cards := {}  # quest id -> Button
var _detail: VBoxContainer


func _init() -> void:
	name = "Quests"
	add_theme_constant_override("separation", 18)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	for finished: bool in [false, true]:
		var tab := Button.new()
		tab.toggle_mode = true
		UiStyle.style_button(tab)
		tab.add_theme_stylebox_override("pressed", UiStyle.box(Color(0.34, 0.24, 0.12), UiStyle.ACCENT, 1, 3, 4.0))
		tab.add_theme_stylebox_override("hover_pressed", tab.get_theme_stylebox("pressed"))
		tab.add_theme_color_override("font_pressed_color", UiStyle.ACCENT)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.custom_minimum_size.y = 30.0
		tab.pressed.connect(_show_finished.bind(finished))
		tabs.add_child(tab)
		_tabs.append(tab)
	left.add_child(tabs)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 8)
	_list_scroll = ScrollContainer.new()
	_list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list_scroll.add_child(_list)
	left.add_child(_list_scroll)
	left.custom_minimum_size.x = CARD.x + 12.0
	add_child(left)

	var panel := PanelContainer.new()
	var box := UiStyle.box(Color(0.045, 0.04, 0.034, 0.93), UiStyle.EDGE, 1, 3)
	box.shadow_color = Color(0, 0, 0, 0.5)
	box.shadow_size = 14
	panel.add_theme_stylebox_override("panel", box)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", 0)
	panel.add_child(_detail)
	add_child(panel)


func bind(quests: QuestLog) -> void:
	_quests = quests
	quests.updated.connect(func(id: String, started: bool) -> void:
		_fresh[id] = "NEW" if started or _fresh.get(id) == "NEW" else "UPDATED"
		_changed())
	quests.tracked.connect(func(_id: String) -> void: _changed())
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree():
			_open())


## Only what's being looked at is kept up to date; _open() does the rest.
func _changed() -> void:
	if is_visible_in_tree():
		_rebuild()


## On the current quest, whatever was being read last time.
func _open() -> void:
	_finished = _quests.current() == "" and not _listed(true).is_empty()
	_selected = _quests.current()
	_rebuild()


func _show_finished(finished: bool) -> void:
	_finished = finished
	_selected = ""
	_rebuild()


## The current one first, then the latest to move on.
func _listed(finished: bool) -> Array[String]:
	var ids: Array[String] = []
	if not finished:
		ids = _quests.active()
		ids.reverse()
		if _quests.current() != "":
			ids.erase(_quests.current())
			ids.push_front(_quests.current())
		return ids
	for id: String in QuestLog.QUESTS:
		if _quests.is_complete(id):
			ids.append(id)
	return ids


func _rebuild() -> void:
	_tabs[0].text = "UNDER WAY  %d" % _listed(false).size()
	_tabs[1].text = "FINISHED  %d" % _listed(true).size()
	_tabs[0].set_pressed_no_signal(not _finished)
	_tabs[1].set_pressed_no_signal(_finished)
	_empty(_list)
	_cards.clear()
	var ids := _listed(_finished)
	for id in ids:
		var card := _card(id)
		_cards[id] = card
		_list.add_child(card)
	if not _selected in ids:
		_selected = "" if ids.is_empty() else ids[0]
	_select(_selected)


func _select(id: String) -> void:
	_selected = id
	_fresh.erase(id)
	for key: String in _cards:
		var card: Button = _cards[key]
		card.set_pressed_no_signal(key == id)
		if key == id and card.has_meta("fresh"):
			(card.get_meta("fresh") as Control).visible = false
	_lay_out(id)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or not is_visible_in_tree() or _cards.is_empty():
		return
	match key.physical_keycode:
		KEY_UP, KEY_W, KEY_DOWN, KEY_S:
			var ids := _cards.keys()
			var step := 1 if key.physical_keycode in [KEY_DOWN, KEY_S] else -1
			_select(ids[posmod(ids.find(_selected) + step, ids.size())])
			_list_scroll.ensure_control_visible(_cards[_selected])
		KEY_ENTER, KEY_KP_ENTER:
			_quests.track(_selected)
		_:
			return
	get_viewport().set_input_as_handled()


# --- The cards ---------------------------------------------------------------------

func _card(id: String) -> Button:
	var card := Button.new()
	card.toggle_mode = true
	card.focus_mode = Control.FOCUS_NONE
	card.custom_minimum_size = CARD
	card.clip_contents = true
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		card.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	card.pressed.connect(_select.bind(id))
	card.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).double_click:
			_quests.track(id))

	var picture := _picture(id)
	picture.modulate = Color(0.75, 0.75, 0.75) if not _finished else Color(0.4, 0.4, 0.4)
	card.add_child(picture)
	card.add_child(_fade(Color(0.03, 0.026, 0.02, 0.96), Color(0.03, 0.026, 0.02, 0.35), false))

	var words := VBoxContainer.new()
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	words.offset_left = 16.0
	words.offset_right = -12.0
	words.offset_top = 9.0
	words.offset_bottom = -10.0
	words.add_theme_constant_override("separation", 2)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(words)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(_grow(MenuStyle.label(_whose(id).to_upper(), 9, _color(id), 700, 2)))
	if id == _quests.current():
		top.add_child(_tag("CURRENT", UiStyle.ACCENT))
	elif _fresh.has(id) and not _finished:
		var fresh := _tag(_fresh[id], CHOOSE)
		top.add_child(fresh)
		card.set_meta("fresh", fresh)
	words.add_child(top)
	words.add_child(_one_line(MenuStyle.label(_quests.title(id).trim_prefix("Hold the doors: "), 15, UiStyle.TEXT, 700, 1)))
	words.add_child(_one_line(UiStyle.label(_quests.objective(id), 12, Color(0.78, 0.74, 0.66))))
	if not _finished:
		var gap := Control.new()
		gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.add_child(gap)
		words.add_child(Progress.new(_quests.progress(id), _color(id), 3.0))

	# The edges go on last, over the picture.
	var edge := Control.new()
	edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.draw.connect(func() -> void:
		var lit := card.button_pressed
		edge.draw_rect(Rect2(Vector2.ZERO, edge.size), UiStyle.ACCENT if lit else (UiStyle.EDGE if card.is_hovered() else UiStyle.EDGE_DIM), false, 2.0 if lit else 1.0)
		edge.draw_rect(Rect2(0.0, 0.0, 4.0, edge.size.y), _color(id)))
	card.draw.connect(edge.queue_redraw)
	card.add_child(edge)
	return card


# --- The one picked ----------------------------------------------------------------

func _lay_out(id: String) -> void:
	_empty(_detail)
	if id == "":
		var nothing := UiStyle.label("Nothing finished yet." if _finished else "Nothing under way. Ask around: somebody always wants something.", 15, UiStyle.TEXT_DIM)
		nothing.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nothing.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nothing.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_detail.add_child(nothing)
		return
	_detail.add_child(_hero(id))

	var margin := MarginContainer.new()
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 22)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	_detail.add_child(margin)
	var halves := HBoxContainer.new()
	halves.add_theme_constant_override("separation", 22)
	margin.add_child(halves)

	var steps := _column(halves, 9)
	if _quests.is_complete(id):
		_say_how_it_ended(steps, id)
	else:
		_say_whats_next(steps, id)
	_say_whats_done(steps, id)

	var side := _column(halves, 12)
	side.get_parent().custom_minimum_size.x = NOTES_WIDE
	(side.get_parent() as Control).size_flags_horizontal = Control.SIZE_FILL
	_say_facts(side, id)


## The picture, with the name of it and the button over the bottom.
func _hero(id: String) -> Control:
	var hero := Control.new()
	hero.custom_minimum_size.y = HERO_TALL
	hero.clip_contents = true
	hero.add_child(_picture(id))
	hero.add_child(_fade(Color(0.045, 0.04, 0.034, 0.1), Color(0.045, 0.04, 0.034, 1.0), true))
	hero.add_child(_fade(Color(0.03, 0.026, 0.02, 0.75), Color(0.03, 0.026, 0.02, 0.0), false))

	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 22.0
	row.offset_right = -22.0
	row.offset_bottom = -4.0
	row.add_theme_constant_override("separation", 16)
	hero.add_child(row)
	var names := VBoxContainer.new()
	names.alignment = BoxContainer.ALIGNMENT_END
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_theme_constant_override("separation", 3)
	row.add_child(names)
	names.add_child(MenuStyle.label(_whose(id).to_upper(), 11, _color(id), 700, 3))
	var title := MenuStyle.label(_quests.title(id), 25, UiStyle.TEXT, 800, 1)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_constant_override("line_spacing", -2)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	title.add_theme_constant_override("shadow_offset_y", 2)
	names.add_child(title)
	names.add_child(UiStyle.label(_quests.place(id), 13, Color(0.82, 0.77, 0.67)))
	var far := _quests.progress(id)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	names.add_child(line)
	var bar := Progress.new(far, _color(id), 5.0)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(bar)
	line.add_child(MenuStyle.label("FINISHED" if _quests.is_complete(id) else "STEP %d OF %d" % [far[0] + 1, far[1]], 10, UiStyle.TEXT_DIM, 700, 2))
	if _quests.is_active(id):
		var button := _current_button(id)
		button.size_flags_vertical = Control.SIZE_SHRINK_END
		row.add_child(button)
	return hero


func _current_button(id: String) -> Control:
	var holder := VBoxContainer.new()
	holder.add_theme_constant_override("separation", 4)
	var button := Button.new()
	UiStyle.style_button(button)
	button.custom_minimum_size = Vector2(216.0, 38.0)
	var note := UiStyle.label("", 11, Color(0.82, 0.77, 0.67))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _quests.chosen == id:
		button.text = "CURRENT QUEST"
		button.disabled = true
		button.add_theme_stylebox_override("disabled", UiStyle.box(Color(0.1, 0.08, 0.05, 0.9), UiStyle.ACCENT, 1, 3))
		button.add_theme_color_override("font_disabled_color", UiStyle.ACCENT)
		note.text = "On screen until it's finished"
	else:
		var here := _quests.current() == id
		button.text = "KEEP AS CURRENT QUEST" if here else "MAKE CURRENT QUEST"
		button.add_theme_stylebox_override("normal", UiStyle.box(Color(0.93, 0.68, 0.28), Color(1.0, 0.85, 0.5), 1, 3))
		button.add_theme_stylebox_override("hover", UiStyle.box(Color(1.0, 0.8, 0.42), Color(1.0, 0.95, 0.75), 1, 3))
		for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			button.add_theme_color_override(state, Color(0.1, 0.07, 0.03) if state != "font_pressed_color" else UiStyle.ACCENT)
		note.text = "On screen until another moves on" if here else "Shows its steps and marker on screen"
		button.pressed.connect(_quests.track.bind(id))
	holder.add_child(button)
	holder.add_child(note)
	return holder


func _say_whats_next(column: VBoxContainer, id: String) -> void:
	column.add_child(MenuArt.heading_label("Next step", 11))
	var plate := PanelContainer.new()
	var box := UiStyle.box(Color(0.9, 0.66, 0.28, 0.09), UiStyle.ACCENT, 0, 2, 12.0)
	box.border_width_left = 3
	plate.add_theme_stylebox_override("panel", box)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 4)
	words.add_child(_wrapped(UiStyle.label(_quests.objective(id), 17, UiStyle.TEXT)))
	if _quests.hint(id) != "":
		words.add_child(_wrapped(UiStyle.label(_quests.hint(id), 14, Color(0.78, 0.74, 0.66))))
	plate.add_child(words)
	column.add_child(plate)
	var options := _quests.options(id)
	if options.is_empty():
		return
	column.add_child(MenuArt.heading_label("Choose one, and what may come of it", 11, CHOOSE))
	for option: Dictionary in options:
		var each := PanelContainer.new()
		var edge := UiStyle.box(Color(CHOOSE, 0.06), CHOOSE, 0, 2, 9.0)
		edge.border_width_left = 3
		each.add_theme_stylebox_override("panel", edge)
		var lines := VBoxContainer.new()
		lines.add_theme_constant_override("separation", 1)
		lines.add_child(_wrapped(UiStyle.label(String(option["who"]) + ("  ·  %s" % option["where"] if option.has("where") else ""), 15, UiStyle.TEXT)))
		lines.add_child(_wrapped(UiStyle.label(option["outcome"], 13, Color(0.74, 0.78, 0.78))))
		each.add_child(lines)
		column.add_child(each)


func _say_how_it_ended(column: VBoxContainer, id: String) -> void:
	column.add_child(MenuArt.heading_label("How it ended", 11))
	column.add_child(_wrapped(UiStyle.label(_quests.objective(id), 17, UiStyle.TEXT)))


## Ticked off, the latest at the top.
func _say_whats_done(column: VBoxContainer, id: String) -> void:
	var steps := _quests.steps(id).filter(func(step: Dictionary) -> bool: return step["done"])
	if steps.is_empty():
		return
	var gap := Control.new()
	gap.custom_minimum_size.y = 4.0
	column.add_child(gap)
	column.add_child(MenuArt.heading_label("Done", 11, DONE))
	steps.reverse()
	for step: Dictionary in steps:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var tick := Control.new()
		tick.custom_minimum_size = Vector2(14.0, 18.0)
		tick.draw.connect(func() -> void: tick.draw_polyline(PackedVector2Array([Vector2(1, 10), Vector2(5, 14), Vector2(13, 5)]), DONE, 2.0, true))
		row.add_child(tick)
		row.add_child(_wrapped(UiStyle.label(step["text"], 14, UiStyle.TEXT_DIM)))
		column.add_child(row)


func _say_facts(column: VBoxContainer, id: String) -> void:
	var about: Dictionary = QuestLog.ABOUT.get(id, {})
	if about.has("from"):
		_fact(column, "Given by", about["from"])
	if _quests.is_complete(id):
		_fact(column, "What you got", "\n".join(_quests.rewards(id)))
	elif about.has("pay"):
		_fact(column, "In it for you", about["pay"])
	if id == Evidence.CASE:
		var found := Evidence.found()
		column.add_child(MenuArt.heading_label("Evidence  %d of %d" % [found.size(), Evidence.DEFS.size()], 10, EvidenceCard.COLOR))
		column.add_child(_wrapped(UiStyle.label("\n".join(found.map(func(piece: String) -> String: return "·  " + String(Evidence.DEFS[piece]["title"]))), 13, UiStyle.TEXT)))
	column.add_child(MenuArt.heading_label("In your own words", 10))
	# A torn bit of the notebook.
	var page := PanelContainer.new()
	var paper := StyleBoxTexture.new()
	paper.texture = MenuArt.PAPER
	paper.region_rect = Rect2(180, 260, 760, 900)
	paper.set_content_margin_all(13.0)
	page.add_theme_stylebox_override("panel", paper)
	var text := ""
	for entry: Dictionary in QuestLog.QUESTS[id]["stages"]:
		if entry["id"] == _quests.stage(id):
			text = entry["text"]
	page.add_child(_wrapped(UiStyle.label(text, 13, MenuArt.INK)))
	column.add_child(page)


func _fact(column: VBoxContainer, what: String, words: String) -> void:
	var both := VBoxContainer.new()
	both.add_theme_constant_override("separation", 2)
	both.add_child(MenuArt.heading_label(what, 10))
	both.add_child(_wrapped(UiStyle.label(words, 14, UiStyle.TEXT)))
	column.add_child(both)


# --- Bits --------------------------------------------------------------------------

## Whose it is: the faction, or what sort of quest it is.
func _whose(id: String) -> String:
	var about: Dictionary = QuestLog.ABOUT.get(id, {})
	return Factions.DEFS[about["faction"]]["name"] if about.has("faction") else about.get("kind", "Quest")


func _color(id: String) -> Color:
	var about: Dictionary = QuestLog.ABOUT.get(id, {})
	if about.has("faction"):
		return (Factions.DEFS[about["faction"]]["color"] as Color).lightened(0.15)
	return UiStyle.ACCENT if about.get("kind") == "Main story" else Color(0.62, 0.75, 0.68)


func _picture(id: String) -> TextureRect:
	return MenuArt.cover(load(ART % id) if ResourceLoader.exists(ART % id) else MenuArt.BACKDROP)


## Shades a picture so it can be written on: from left to right, or down.
func _fade(from: Color, to: Color, down: bool) -> TextureRect:
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([from, to])
	var texture := GradientTexture2D.new()
	texture.gradient = ramp
	texture.width = 64
	texture.height = 64
	texture.fill_to = Vector2(0, 1) if down else Vector2(1, 0)
	var shade := MenuArt.cover(texture)
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	return shade


func _tag(words: String, color: Color) -> Label:
	var tag := MenuStyle.label(words, 9, Color(0.08, 0.06, 0.03), 800, 1)
	var box := UiStyle.box(color, color, 0, 2)
	box.content_margin_left = 6.0
	box.content_margin_right = 5.0
	box.content_margin_top = 1.0
	box.content_margin_bottom = 1.0
	tag.add_theme_stylebox_override("normal", box)
	return tag


## A column that scrolls by itself.
func _column(row: HBoxContainer, apart: int) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", apart)
	scroll.add_child(column)
	row.add_child(scroll)
	return column


func _wrapped(label: Label) -> Label:
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return _grow(label)


func _one_line(label: Label) -> Label:
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.clip_text = true
	return label


func _grow(label: Label) -> Label:
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


func _empty(holder: Control) -> void:
	for child in holder.get_children():
		holder.remove_child(child)
		child.queue_free()


## How far along: a block for each step, filled behind you and lit where you are.
class Progress:
	extends Control

	var _far: Array[int]
	var _color: Color

	func _init(far: Array[int], color: Color, tall: float) -> void:
		_far = far
		_color = color
		custom_minimum_size = Vector2(0.0, tall)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func show_far(far: Array[int]) -> void:
		_far = far
		queue_redraw()

	func _draw() -> void:
		var wide := (size.x + 3.0) / maxf(_far[1], 1.0)
		for k in _far[1]:
			var color := Color(_color, 0.75) if k < _far[0] else (Color(1.0, 0.95, 0.8) if k == _far[0] else Color(1, 1, 1, 0.16))
			draw_rect(Rect2(k * wide, 0.0, wide - 3.0, size.y), color)
