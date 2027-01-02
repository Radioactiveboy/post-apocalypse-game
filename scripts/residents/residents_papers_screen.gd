class_name ResidentsPapersScreen
extends DagboreScreen
## Things to read at the Residents' Association: the missing-person slips
## outside ("missing"), the complaints book ("complaints"), with yours in
## it and what's been done about them, and the minutes in the hall upstairs
## ("minutes"), with today's agenda and whatever you've sat through.
##
## Esc or E closes it.

const GROUP := "residents_papers_screen"
const SLIP := Vector2(196.0, 294.0)
## What was already in the book.
const OLD_COMPLAINTS: Array = [
	["The bulb on the stairs. Again. M. Orren, 1-12", "UPHELD. No bulb."],
	["My neighbour is a gym. Name withheld", "RETURNED. \"Lift something.\""],
	["Fined for a burn barrel I was IN at the time. O. Tull", "UNDER REVIEW since spring."],
]

var _what := ""


static func open_for(for_player: Node, what: String) -> void:
	var tree := for_player.get_tree()
	var screen := tree.get_first_node_in_group(GROUP) as ResidentsPapersScreen
	if screen == null:
		screen = ResidentsPapersScreen.new()
		screen.name = "ResidentsPapersScreen"
		screen.add_to_group(GROUP)
		tree.current_scene.add_child(screen)
	screen._what = what
	screen.start(for_player)


func _build() -> void:
	if _what == "missing":
		_build_missing()
	elif _what == "minutes":
		_build_minutes()
	else:
		_build_complaints()


func _build_missing() -> void:
	var stack := ResidentsBoardScreen.shell(frame, "尋ね人", "MISSING PERSONS")
	var cork := plate(Color(0.33, 0.215, 0.125), Color(0.19, 0.115, 0.065), 5, 16.0)
	stack.add_child(cork)
	cork.add_child(UiStyle.grunge_overlay())
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	cork.add_child(grid)
	for i in 8:
		var holder := Control.new()
		holder.custom_minimum_size = SLIP * 0.86
		grid.add_child(holder)
		var slip := TextureRect.new()
		slip.texture = ResidentsKit.picture("missing", i)
		slip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		slip.size = SLIP * 0.86
		slip.pivot_offset = Vector2(SLIP.x * 0.43, 6.0)
		slip.rotation = [0.02, -0.03, 0.012, -0.015, -0.02, 0.028, -0.01, 0.035][i]
		holder.add_child(slip)
	stack.add_child(words("[ESC] LEAVE", 11, Color(0.72, 0.70, 0.56), 500, 1))


func _build_complaints() -> void:
	var stack := ResidentsBoardScreen.shell(frame, "苦情帳", "COMPLAINTS, VOL. 26")
	var page := PanelContainer.new()
	page.add_theme_stylebox_override("panel", ResidentsBoardScreen.paper(0, false, 30.0))
	stack.add_child(page)
	var list := column(9)
	list.custom_minimum_size = Vector2(640, 380)
	page.add_child(list)
	for entry: Array in OLD_COMPLAINTS + ResidentsErrands.complaints():
		var line := row(18)
		list.add_child(line)
		var what := ResidentsBoardScreen.sign_words(entry[0], 17, ResidentsBoardScreen.INK, true)
		what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		what.custom_minimum_size.x = 340
		line.add_child(what)
		var answer := ResidentsBoardScreen.sign_words(entry[1], 16, ResidentsBoardScreen.STAMP)
		answer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		answer.custom_minimum_size.x = 270
		line.add_child(answer)
		list.add_child(rule(Color(ResidentsBoardScreen.INK_DIM, 0.5)))
	stack.add_child(words("[ESC] LEAVE", 11, Color(0.72, 0.70, 0.56), 500, 1))


func _build_minutes() -> void:
	var stack := ResidentsBoardScreen.shell(frame, "議事録", "MINUTES OF THE MEETING")
	var page := PanelContainer.new()
	page.add_theme_stylebox_override("panel", ResidentsBoardScreen.paper(1, false, 30.0))
	stack.add_child(page)
	var list := column(9)
	list.custom_minimum_size = Vector2(640, 380)
	page.add_child(list)
	list.add_child(ResidentsBoardScreen.sign_words("Tonight, six till nine. Shoes off.", 20, ResidentsBoardScreen.INK, true))
	var today := ResidentsMeeting.agenda()
	for i in today.size():
		list.add_child(ResidentsBoardScreen.sign_words("%d.  %s" % [i + 1, ResidentsMeeting.TOPICS[today[i]]["title"]], 17, ResidentsBoardScreen.INK, true))
	list.add_child(rule(Color(ResidentsBoardScreen.INK_DIM, 0.5)))
	list.add_child(ResidentsBoardScreen.sign_words("Present: H. Aso, L. Babb, T. Ferrel. The chair, through the floor.\nApologies: M. Orren (since spring), M. Hanada (thirty years).", 15, ResidentsBoardScreen.INK, true))
	list.add_child(rule(Color(ResidentsBoardScreen.INK_DIM, 0.5)))
	if ResidentsMeeting.heard().is_empty():
		list.add_child(ResidentsBoardScreen.sign_words("Also present: nobody.", 17, ResidentsBoardScreen.INK, true))
	for id: String in ResidentsMeeting.heard():
		var line := row(18)
		list.add_child(line)
		var what := ResidentsBoardScreen.sign_words("%s. You were also present." % ResidentsMeeting.TOPICS[id]["title"], 16, ResidentsBoardScreen.INK, true)
		what.custom_minimum_size.x = 340
		what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_child(what)
		var answer := ResidentsBoardScreen.sign_words(ResidentsMeeting.TOPICS[id]["minute"], 15, ResidentsBoardScreen.STAMP)
		answer.custom_minimum_size.x = 270
		answer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_child(answer)
	stack.add_child(words("[ESC] LEAVE", 11, Color(0.72, 0.70, 0.56), 500, 1))


func _key(event: InputEventKey) -> void:
	if event.pressed and event.is_action("interact"):
		close()
