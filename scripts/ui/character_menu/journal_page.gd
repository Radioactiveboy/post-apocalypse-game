class_name JournalPage
extends HBoxContainer
## The character menu's Journal page: entries listed by section on the left,
## the chosen one written out on a notebook page on the right. A quest under
## way starts with its next step, anything there is to choose between and what
## may come of each, and a button to follow it on screen (QuestLog.track()).

var _journal: Journal
var _quests: QuestLog
## What to do next, over the writing.
var _next: VBoxContainer
var _scroll: ScrollContainer
var _list: VBoxContainer
var _title: Label
var _place: Label
var _body: Label
var _selected_id := ""
## The journal's last_written when the page last rebuilt; a new one is
## opened on, so a fresh or updated entry is the first thing you see.
var _last_seen := ""
var _buttons := {}  # entry id -> Button


func _init() -> void:
	name = "Journal"
	add_theme_constant_override("separation", 18)
	alignment = BoxContainer.ALIGNMENT_CENTER

	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 4)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(_list)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var list_panel := MenuArt.framed(scroll)
	list_panel.custom_minimum_size.x = 330
	add_child(list_panel)

	# The notebook page. Text sits right of the margin line, in dark ink.
	var page := PanelContainer.new()
	var paper := StyleBoxTexture.new()
	paper.texture = MenuArt.PAPER
	paper.content_margin_left = 84
	paper.content_margin_right = 48
	paper.content_margin_top = 40
	paper.content_margin_bottom = 32
	page.add_theme_stylebox_override("panel", paper)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 6)
	_title = MenuStyle.label("", 22, MenuArt.INK, 800, 1)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(_title)
	_place = UiStyle.label("", 13, MenuArt.INK_FADED)
	text.add_child(_place)
	var rule := ColorRect.new()
	rule.color = Color(MenuArt.INK, 0.4)
	rule.custom_minimum_size = Vector2(0, 2)
	text.add_child(rule)
	_body = UiStyle.label("", 16, MenuArt.INK)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_theme_constant_override("line_spacing", 6)
	_next = VBoxContainer.new()
	_next.add_theme_constant_override("separation", 4)
	var written := VBoxContainer.new()
	written.add_theme_constant_override("separation", 12)
	written.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	written.add_child(_next)
	written.add_child(_body)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.add_child(written)
	text.add_child(_scroll)
	page.add_child(text)

	# A drop shadow under the page so it sits on the panel rather than in it.
	var holder := MarginContainer.new()
	holder.custom_minimum_size.x = 620
	var shadow := Panel.new()
	var shadow_style := StyleBoxFlat.new()
	shadow_style.bg_color = Color(0, 0, 0, 0)
	shadow_style.shadow_color = Color(0, 0, 0, 0.6)
	shadow_style.shadow_size = 16
	shadow_style.shadow_offset = Vector2(4, 6)
	shadow.add_theme_stylebox_override("panel", shadow_style)
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(shadow)
	holder.add_child(page)
	add_child(holder)


func bind(journal: Journal, quests: QuestLog) -> void:
	_journal = journal
	_quests = quests
	visibility_changed.connect(func() -> void:
		if visible:
			_select(_selected_id))
	_last_seen = journal.last_written
	journal.changed.connect(_rebuild)
	_rebuild()


func _rebuild() -> void:
	for child in _list.get_children():
		child.queue_free()
	_buttons.clear()
	if _journal.last_written != _last_seen:
		_last_seen = _journal.last_written
		_selected_id = _last_seen
	var first := ""
	for category in Journal.CATEGORIES:
		var entries := _journal.in_category(category)
		if entries.is_empty():
			continue
		var heading := MenuArt.heading_label(category, 12)
		heading.add_theme_constant_override("line_spacing", 0)
		if _list.get_child_count() > 0:
			var gap := Control.new()
			gap.custom_minimum_size.y = 10
			_list.add_child(gap)
		_list.add_child(heading)
		for entry in entries:
			_list.add_child(_entry_button(entry))
			if first == "":
				first = entry["id"]
	_select(_selected_id if _journal.has(_selected_id) else first)


func _entry_button(entry: Dictionary) -> Button:
	var button := Button.new()
	button.text = entry["title"]
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_NONE
	var normal := UiStyle.box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 2)
	normal.content_margin_left = 14
	normal.content_margin_right = 8
	normal.content_margin_top = 6
	normal.content_margin_bottom = 6
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(1, 0.8, 0.5, 0.06)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.9, 0.7, 0.4, 0.12)
	pressed.border_width_left = 3
	pressed.border_color = UiStyle.ACCENT
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("hover_pressed", pressed)
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", UiStyle.TEXT_DIM)
	button.add_theme_color_override("font_hover_color", UiStyle.TEXT)
	button.add_theme_color_override("font_pressed_color", UiStyle.ACCENT)
	button.add_theme_color_override("font_hover_pressed_color", UiStyle.ACCENT)
	var id: String = entry["id"]
	button.pressed.connect(_select.bind(id))
	_buttons[id] = button
	return button


func _select(id: String) -> void:
	_selected_id = id
	for key: String in _buttons:
		(_buttons[key] as Button).set_pressed_no_signal(key == id)
	for entry in _journal.entries:
		if entry["id"] == id:
			_title.text = entry["title"]
			_place.text = entry["place"]
			_body.text = entry["text"]
			_write_next(id.trim_prefix("quest_") if id.begins_with("quest_") else "")
			_scroll.scroll_vertical = 0
			return
	_write_next("")
	_title.text = "Nothing written yet"
	_place.text = ""
	_body.text = ""


## The plain part of a quest's page: "" for anything that isn't one.
func _write_next(quest: String) -> void:
	for child in _next.get_children():
		_next.remove_child(child)
		child.queue_free()
	_next.visible = quest != "" and (_quests.is_active(quest) or quest == Evidence.CASE)
	if not _next.visible:
		return
	if _quests.is_active(quest):
		_next.add_child(_heading("Next step"))
		_next.add_child(_ink(_quests.objective(quest), 17))
		if _quests.hint(quest) != "":
			_next.add_child(_ink(_quests.hint(quest), 14))
		var options := _quests.options(quest)
		if not options.is_empty():
			_next.add_child(_heading("Choose one, and what may come of it"))
		for option: Dictionary in options:
			_next.add_child(_ink(String(option["who"]) + ("  (%s)" % option["where"] if option.has("where") else ""), 15))
			_next.add_child(_ink(option["outcome"], 13, 16.0))
		_next.add_child(_track_button(quest))
	if quest == Evidence.CASE:
		var found := Evidence.found()
		_next.add_child(_heading("Evidence: %d of %d found" % [found.size(), Evidence.DEFS.size()]))
		for id: String in found:
			_next.add_child(_ink("%s. %s" % [Evidence.DEFS[id]["title"], Evidence.DEFS[id]["shows"]], 13, 16.0))


func _heading(words: String) -> Label:
	return MenuStyle.label(words.to_upper(), 11, Color(0.5, 0.2, 0.08), 800, 2)


func _ink(words: String, size: int, indent := 0.0) -> Control:
	var label := UiStyle.label(words, size, MenuArt.INK)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", int(indent))
	margin.add_child(label)
	return margin


func _track_button(quest: String) -> Button:
	var button := Button.new()
	var on_screen: bool = _quests.active()[-1] == quest
	button.text = "Following this on screen" if on_screen else "Follow this on screen"
	button.disabled = on_screen
	UiStyle.style_button(button)
	button.add_theme_color_override("font_disabled_color", UiStyle.ACCENT)
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.pressed.connect(func() -> void:
		_quests.track(quest)
		_write_next(quest))
	return button
