class_name NoticeboardScreen
extends DagboreScreen
## A noticeboard in the Employment Centre, close up: six cards pinned to the
## cork on the left, the one you're reading full size on the right. Cards
## worth following up can be copied into the journal. What's on the boards is
## in DagboreLabour.BOARDS.
##
## Keys: arrows (or WASD) to look along the cards, E to copy, Esc to leave;
## or the mouse.

const GROUP := "noticeboard_screen"
const COLUMNS := 3
const CARD := Vector2(176.0, 196.0)
const INK := Color(0.16, 0.10, 0.07)
const INK_DIM := Color(0.40, 0.29, 0.20)

var _board := {}
var _board_id := ""
var _selected := 0
var _cards: Array[PanelContainer] = []
var _sheet: PanelContainer
var _copy: Button


static func open_for(for_player: Node, id: String) -> void:
	var tree := for_player.get_tree()
	var screen := tree.get_first_node_in_group(GROUP) as NoticeboardScreen
	if screen == null:
		screen = NoticeboardScreen.new()
		screen.name = "NoticeboardScreen"
		screen.add_to_group(GROUP)
		tree.current_scene.add_child(screen)
	if not screen.is_open():
		screen._board_id = id
		screen._board = DagboreLabour.BOARDS[id]
	screen.start(for_player)


func _build() -> void:
	var shell := PanelContainer.new()
	var style := UiStyle.box(Color(0.10, 0.085, 0.072), DagboreEmblem.BRONZE.darkened(0.3), 4, 6, 18.0)
	style.shadow_color = Color(0, 0, 0, 0.6)
	style.shadow_size = 26
	shell.add_theme_stylebox_override("panel", style)
	frame.add_child(shell)
	var stack := column(14)
	shell.add_child(stack)

	var header := row(14)
	stack.add_child(header)
	header.add_child(badge(58.0))
	var titles := column(0)
	titles.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_child(titles)
	titles.add_child(words(_board["title"], 24, DagboreEmblem.HORN_COLOR, 900, 2))
	titles.add_child(words("DAGBORE INDUSTRIES  ·  EMPLOYMENT CENTRE", 11, TEXT_DIM, 600, 2))

	var halves := row(20)
	stack.add_child(halves)
	var cork := plate(Color(0.25, 0.165, 0.10), Color(0.12, 0.08, 0.05), 4, 18.0)
	halves.add_child(cork)
	var grunge := UiStyle.grunge_overlay()
	cork.add_child(grunge)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	cork.add_child(grid)
	_cards.clear()
	var notices: Array = _board["notices"]
	for i in notices.size():
		grid.add_child(_card(i, notices[i]))

	var side := column(12)
	side.custom_minimum_size = Vector2(380, 500)
	halves.add_child(side)
	_sheet = PanelContainer.new()
	_sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(_sheet)
	_copy = button("")
	_copy.pressed.connect(_take)
	side.add_child(_copy)
	stack.add_child(words("[ARROWS] LOOK ALONG   [E] COPY INTO JOURNAL   [ESC] LEAVE", 11, TEXT_DIM, 500, 1))
	_selected = 0
	_read(0)


func _card(index: int, notice: Dictionary) -> Control:
	# Held in a plain Control, so the grid leaves the card's tilt alone.
	var holder := Control.new()
	holder.custom_minimum_size = CARD
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var card := PanelContainer.new()
	card.size = CARD
	card.pivot_offset = Vector2(CARD.x / 2.0, 8.0)
	card.rotation = [0.025, -0.018, 0.012, -0.028, 0.02, -0.01][index % 6]
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	holder.add_child(card)
	var stack := column(8)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(stack)
	var pin := Control.new()
	pin.custom_minimum_size = Vector2(0, 10)
	pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pin.draw.connect(func() -> void:
		pin.draw_circle(Vector2(pin.size.x / 2.0 + 1.5, 6.5), 6.0, Color(0, 0, 0, 0.35))
		pin.draw_circle(Vector2(pin.size.x / 2.0, 4), 5.5, DagboreEmblem.BRONZE)
		pin.draw_circle(Vector2(pin.size.x / 2.0 - 1.5, 2.5), 2.0, DagboreEmblem.HORN_COLOR))
	stack.add_child(pin)
	var title := words(notice["title"], 14, INK, 900)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size.x = CARD.x - 24.0
	stack.add_child(title)
	stack.add_child(rule(Color(INK_DIM, 0.6)))
	# The opening words, trailing off.
	var start := prose(String(notice["text"]).replace("\n", " "), CARD.x - 24.0, 12, INK_DIM)
	start.max_lines_visible = 4
	start.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	start.size_flags_vertical = Control.SIZE_EXPAND_FILL
	start.clip_text = true
	stack.add_child(start)
	card.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			_read(index))
	_cards.append(card)
	return holder


func _paper(color: Color, selected: bool, margin: float) -> StyleBoxFlat:
	var style := UiStyle.box(color if selected else color.darkened(0.16), DagboreEmblem.EMBER if selected else color.darkened(0.4), 3 if selected else 1, 1, margin)
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = 7 if selected else 3
	style.shadow_offset = Vector2(2, 4)
	return style


func _read(index: int) -> void:
	if index != _selected:
		beep("move")
	_selected = index
	var notices: Array = _board["notices"]
	for i in _cards.size():
		_cards[i].add_theme_stylebox_override("panel", _paper(notices[i]["paper"], i == index, 12.0))
	var notice: Dictionary = notices[index]
	_sheet.add_theme_stylebox_override("panel", _paper(notice["paper"], false, 26.0))
	for child in _sheet.get_children():
		child.queue_free()
	var stack := column(12)
	_sheet.add_child(stack)
	var title := words(notice["title"], 22, INK, 900)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size.x = 326
	stack.add_child(title)
	stack.add_child(rule(INK_DIM))
	stack.add_child(prose(notice["text"], 326, 17, INK))
	stack.add_child(filler())
	var foot := row(12)
	stack.add_child(foot)
	var stamp := badge(62.0)
	stamp.ink = Color(0.62, 0.17, 0.07, 0.8)
	foot.add_child(stamp)
	var office := words(String(notice["from"]).to_upper(), 11, INK_DIM, 700, 1)
	office.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	office.size_flags_vertical = Control.SIZE_FILL
	foot.add_child(office)
	_refresh_copy()


func _refresh_copy() -> void:
	var notice: Dictionary = _board["notices"][_selected]
	if not notice.has("lead"):
		_copy.text = "NOTHING HERE TO FOLLOW UP"
	elif player.journal.has(_entry_id()):
		_copy.text = "COPIED INTO YOUR JOURNAL"
	else:
		_copy.text = "[E]  COPY INTO JOURNAL"
	var ready: bool = notice.has("lead") and not player.journal.has(_entry_id())
	_copy.disabled = not ready
	mark_button(_copy, ready)
	_copy.add_theme_stylebox_override("disabled", UiStyle.box(Color(0.10, 0.086, 0.073), EDGE, 1, 2, 10.0))
	_copy.add_theme_color_override("font_disabled_color", TEXT_DIM)


func _entry_id() -> String:
	return "dagbore_%s_%d" % [_board_id, _selected]


func _take() -> void:
	var notice: Dictionary = _board["notices"][_selected]
	if not notice.has("lead") or player.journal.has(_entry_id()):
		beep("bad")
		return
	var lead: Array = notice["lead"]
	player.journal.add(_entry_id(), lead[0], lead[1], lead[3], lead[2])
	beep("good")
	_refresh_copy()


func _key(event: InputEventKey) -> void:
	if not event.pressed:
		return
	var key := event.physical_keycode
	var count := _cards.size()
	if event.is_action("interact") or key in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		_take()
	elif key in [KEY_LEFT, KEY_A]:
		_read(wrapi(_selected - 1, 0, count))
	elif key in [KEY_RIGHT, KEY_D]:
		_read(wrapi(_selected + 1, 0, count))
	elif key in [KEY_UP, KEY_W, KEY_DOWN, KEY_S]:
		_read((_selected + COLUMNS) % count)
