class_name ResidentsBoardScreen
extends DagboreScreen
## The Residents' Association's board of odd jobs, close up: today's slips
## pinned to the cork, and the one you're reading full size beside them with
## what it pays. Take one and it's yours (ResidentsErrands).
##
## Keys: arrows (or WASD) to look along the slips, E to take one, Esc to
## leave; or the mouse.

const GROUP := "residents_board_screen"
const COLUMNS := 3
const CARD := Vector2(170.0, 204.0)
const INK := Color(0.16, 0.11, 0.08)
const INK_DIM := Color(0.40, 0.31, 0.22)
const GREEN := Color(0.17, 0.32, 0.25)
const STAMP := Color(0.66, 0.13, 0.09)
const PAPERS: Array[Color] = [Color(0.88, 0.81, 0.65), Color(0.83, 0.78, 0.62), Color(0.80, 0.84, 0.70), Color(0.90, 0.78, 0.60)]

var _selected := 0
var _cards: Array[PanelContainer] = []
var _sheet: PanelContainer
var _take: Button


static func open_for(for_player: Node) -> void:
	var tree := for_player.get_tree()
	var screen := tree.get_first_node_in_group(GROUP) as ResidentsBoardScreen
	if screen == null:
		screen = ResidentsBoardScreen.new()
		screen.name = "ResidentsBoardScreen"
		screen.add_to_group(GROUP)
		tree.current_scene.add_child(screen)
	screen.start(for_player)


static func sign_words(text: String, size: int, color: Color, hand := false) -> Label:
	var label := UiStyle.label(text, size, color)
	label.add_theme_font_override("font", load(ResidentsKit.HAND_FONT if hand else ResidentsKit.SIGN_FONT))
	return label


## The Association's green board with its brass edge, its name across the top.
## Returns the column to put the rest in.
static func shell(into: Control, kanji: String, title: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	var style := UiStyle.box(Color(0.14, 0.235, 0.19), Color(0.62, 0.48, 0.24), 3, 3, 18.0)
	style.shadow_color = Color(0, 0, 0, 0.6)
	style.shadow_size = 26
	panel.add_theme_stylebox_override("panel", style)
	into.add_child(panel)
	var stack := column(12)
	panel.add_child(stack)
	var header := row(14)
	stack.add_child(header)
	var sun := TextureRect.new()
	sun.texture = load(ResidentsKit.SUN)
	sun.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sun.custom_minimum_size = Vector2(60, 60)
	header.add_child(sun)
	header.add_child(sign_words(kanji, 40, Color(0.93, 0.87, 0.71)))
	var names := column(0)
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_child(names)
	names.add_child(sign_words(title, 21, Color(0.95, 0.76, 0.36)))
	names.add_child(sign_words("Happy Heights Residents' Association", 13, Color(0.75, 0.73, 0.60)))
	return stack


func _build() -> void:
	var stack := shell(frame, "お手伝い", "ODD JOBS")
	var halves := row(18)
	stack.add_child(halves)
	var cork := plate(Color(0.33, 0.215, 0.125), Color(0.19, 0.115, 0.065), 5, 16.0)
	halves.add_child(cork)
	cork.add_child(UiStyle.grunge_overlay())
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	cork.add_child(grid)
	_cards.clear()
	var offers := _offers()
	for i in offers.size():
		grid.add_child(_card(i, offers[i]))
	var side := column(12)
	side.custom_minimum_size = Vector2(370, 0)
	halves.add_child(side)
	_sheet = PanelContainer.new()
	_sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(_sheet)
	_take = button("")
	_take.pressed.connect(_accept)
	side.add_child(_take)
	stack.add_child(words("[ARROWS] LOOK ALONG   [E] TAKE THE JOB   [ESC] LEAVE", 11, Color(0.72, 0.70, 0.56), 500, 1))
	_selected = 0
	_read(0)


static func _offers() -> Array:
	return ResidentsErrands.book()["offers"]


static func _icon(kind: String, size: float) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = ResidentsKit.picture("kind", int(ResidentsErrands.KINDS[kind]["icon"]))
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(size, size)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


func _card(index: int, offer: Dictionary) -> Control:
	# Held in a plain Control, so the grid leaves the slip's tilt alone.
	var holder := Control.new()
	holder.custom_minimum_size = CARD
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var card := PanelContainer.new()
	card.size = CARD
	card.pivot_offset = Vector2(CARD.x / 2.0, 6.0)
	card.rotation = [-0.022, 0.016, -0.01, 0.026, -0.018, 0.012][index % 6]
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	holder.add_child(card)
	var stack := column(6)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(stack)
	stack.add_child(_icon(offer["kind"], 92.0))
	var title := sign_words(ResidentsErrands.KINDS[offer["kind"]]["title"], 17, INK)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.custom_minimum_size.x = CARD.x - 24.0
	stack.add_child(title)
	stack.add_child(filler())
	var pay := sign_words("%d Kin" % int(offer["kin"]) if not offer["taken"] else "済  TAKEN", 19, STAMP)
	pay.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(pay)
	card.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			_read(index))
	_cards.append(card)
	return holder


static func paper(index: int, selected: bool, margin: float, faded := false) -> StyleBoxFlat:
	var color := PAPERS[index % PAPERS.size()].darkened(0.0 if selected else 0.12)
	if faded:
		color = color.darkened(0.3)
	var style := UiStyle.box(color, STAMP if selected else color.darkened(0.35), 3 if selected else 1, 1, margin)
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = 7 if selected else 3
	style.shadow_offset = Vector2(2, 4)
	return style


func _read(index: int) -> void:
	if index != _selected:
		beep("move")
	_selected = index
	var offers := _offers()
	for i in _cards.size():
		_cards[i].add_theme_stylebox_override("panel", paper(i, i == index, 11.0, offers[i]["taken"]))
	var offer: Dictionary = offers[index]
	var sheet_style := paper(index, false, 24.0)
	_sheet.add_theme_stylebox_override("panel", sheet_style)
	for child in _sheet.get_children():
		child.queue_free()
	var stack := column(10)
	_sheet.add_child(stack)
	var top := row(12)
	stack.add_child(top)
	top.add_child(_icon(offer["kind"], 64.0))
	var title := sign_words(ResidentsErrands.KINDS[offer["kind"]]["title"], 24, GREEN)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.size_flags_vertical = Control.SIZE_FILL
	top.add_child(title)
	stack.add_child(rule(INK_DIM))
	var text := sign_words(ResidentsErrands.text_of(offer), 18, INK, true)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = 318
	stack.add_child(text)
	stack.add_child(filler())
	stack.add_child(rule(INK_DIM))
	var foot := row(12)
	stack.add_child(foot)
	foot.add_child(sign_words("Pays %d Kin" % int(offer["kin"]), 21, STAMP))
	foot.add_child(filler())
	foot.add_child(sign_words("K. Hanada, Chair", 15, INK_DIM, true))
	var why := ResidentsErrands.blocked(index)
	_take.text = why if why != "" else "[E]  TAKE THE JOB"
	_take.disabled = why != ""
	mark_button(_take, why == "")
	_take.add_theme_stylebox_override("disabled", UiStyle.box(Color(0.09, 0.14, 0.115), Color(0.36, 0.33, 0.2), 1, 2, 10.0))
	_take.add_theme_color_override("font_disabled_color", Color(0.72, 0.70, 0.56))


func _accept() -> void:
	if ResidentsErrands.blocked(_selected) != "":
		beep("bad")
		return
	var office := Residents.find(get_tree())
	var taker := player
	beep("good")
	close()
	office.errands.accept(_selected, taker)


func _key(event: InputEventKey) -> void:
	if not event.pressed:
		return
	var key := event.physical_keycode
	var count := _cards.size()
	if event.is_action("interact") or key in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		_accept()
	elif key in [KEY_LEFT, KEY_A]:
		_read(wrapi(_selected - 1, 0, count))
	elif key in [KEY_RIGHT, KEY_D]:
		_read(wrapi(_selected + 1, 0, count))
	elif key in [KEY_UP, KEY_W, KEY_DOWN, KEY_S]:
		_read(clampi(_selected + (COLUMNS if _selected < COLUMNS else -COLUMNS), 0, count - 1))
