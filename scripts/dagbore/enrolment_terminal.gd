class_name EnrolmentTerminal
extends DagboreScreen
## Signing on with Dagbore Industries, at a terminal in the Employment Centre:
## a photograph, three aptitude questions, a choice of line, a contract signed
## by holding a thumb to the glass, and a labour card out of the slot.
##
## The result goes in the player's record (DagboreLabour.enrol), the card in
## their backpack and a lead in their journal. Come back once enrolled and the
## terminal shows the record instead, where they can change line or have a
## lost card reprinted.
##
## Keys: Up/Down (or W/S) and E, 1-5, or the mouse; hold E to sign; Esc leaves.
## Nothing is kept until the contract is signed.

enum Page { WELCOME, SCAN, APTITUDE, LINE, CONTRACT, CARD, RECORD }

const GROUP := "enrolment_terminal"
const STEPS: Array[String] = ["IDENTITY", "APTITUDE", "LINE OF WORK", "CONTRACT", "CARD"]
const PANEL := Vector2(1060.0, 620.0)
const RAIL := 232.0
const BODY := PANEL.x - RAIL - 60.0
const SCAN_TIME := 2.2
const SIGN_TIME := 1.6
const SCANLINES := "shader_type canvas_item;
void fragment() {
	float line = 0.5 + 0.5 * sin(FRAGCOORD.y * 2.1);
	float sweep = smoothstep(0.0, 0.06, abs(fract(UV.y - TIME * 0.09) - 0.5));
	vec2 c = UV - vec2(0.5);
	COLOR = vec4(0.0, 0.0, 0.0, 0.10 * line + 0.05 * sweep + dot(c, c) * 0.38);
}
"

static var _shader: Shader

var _page := Page.WELCOME
var _transferring := false
var _answers: Array[String] = []
var _suited := ""
var _line := ""
var _selected := 0
var _buttons: Array[Button] = []
var _actions: Array[Callable] = []

var _rail_steps: Array[Label] = []
var _body: VBoxContainer
var _hint: Label
var _portrait: CharacterPortrait
var _scan := 0.0
var _scan_view: Control
var _scan_log: Label
var _signed := 0.0
var _holding := false
var _thumb: Control
var _thumb_word: Label
var _detail: VBoxContainer


static func open_for(for_player: Node) -> void:
	var tree := for_player.get_tree()
	var screen := tree.get_first_node_in_group(GROUP) as EnrolmentTerminal
	if screen == null:
		screen = EnrolmentTerminal.new()
		screen.name = "EnrolmentTerminal"
		screen.add_to_group(GROUP)
		tree.current_scene.add_child(screen)
	screen.start(for_player)


func _build() -> void:
	_portrait = CharacterPortrait.new()
	_portrait.size = Vector2i(320, 320)
	add_child(_portrait)
	_portrait.set_model_path(player.MODEL_PATH)
	_portrait.set_equipment(player.equipment)

	var shell := PanelContainer.new()
	var style := UiStyle.box(Color(0.12, 0.10, 0.085), DagboreEmblem.BRONZE.darkened(0.35), 4, 8, 12.0)
	style.shadow_color = Color(1.0, 0.45, 0.10, 0.14)
	style.shadow_size = 34
	shell.add_theme_stylebox_override("panel", style)
	frame.add_child(shell)
	var glass := plate(PLATE_DARK, Color(0.02, 0.018, 0.016), 3, 0.0)
	glass.custom_minimum_size = PANEL
	shell.add_child(glass)
	var halves := row(0)
	glass.add_child(halves)
	halves.add_child(_build_rail())
	var margin := MarginContainer.new()
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 30)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 16)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	halves.add_child(margin)
	var right := column(10)
	margin.add_child(right)
	_body = column(10)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_body)
	right.add_child(rule())
	_hint = words("", 11, TEXT_DIM, 500, 1)
	right.add_child(_hint)

	# Scanlines over the lot, like the hive's other screens.
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SCANLINES
	var lines := ColorRect.new()
	var material := ShaderMaterial.new()
	material.shader = _shader
	lines.material = material
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glass.add_child(lines)

	_transferring = false
	_answers.clear()
	_show(Page.RECORD if DagboreLabour.is_enrolled() else Page.WELCOME)


## The left rail: the badge, turning, and how far along you are.
func _build_rail() -> Control:
	var rail := PanelContainer.new()
	var style := UiStyle.box(Color(0.105, 0.075, 0.05), EDGE, 0, 0, 20.0)
	style.border_width_right = 2
	rail.add_theme_stylebox_override("panel", style)
	rail.custom_minimum_size.x = RAIL
	var stack := column(8)
	rail.add_child(stack)
	stack.add_child(badge(190.0, 0.04))
	var title := words("DAGBORE\nINDUSTRIES", 21, DagboreEmblem.HORN_COLOR, 900, 1)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(title)
	var office := words("LABOUR INTAKE", 11, TEXT_DIM, 600, 4)
	office.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(office)
	stack.add_child(gap(6))
	stack.add_child(rule())
	stack.add_child(gap(6))
	_rail_steps.clear()
	for i in STEPS.size():
		var step := words("", 13, TEXT_DIM, 600)
		_rail_steps.append(step)
		stack.add_child(step)
	stack.add_child(filler())
	var motto := words("THE FIRE OF INDUSTRY\nWAITS FOR NO MAN.", 10, TEXT_DIM, 500, 1)
	motto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(motto)
	return rail


# --- Pages -------------------------------------------------------------------

func _show(page: Page) -> void:
	_page = page
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	_buttons.clear()
	_actions.clear()
	_selected = 0
	_holding = false
	_signed = 0.0
	_thumb = null
	_scan_view = null
	_detail = null
	var step: int = {Page.WELCOME: -1, Page.SCAN: 0, Page.APTITUDE: 1, Page.LINE: 2, Page.CONTRACT: 3, Page.CARD: 4, Page.RECORD: 5}[page]
	for i in STEPS.size():
		var mark := "■" if i < step else ("▶" if i == step else "□")
		_rail_steps[i].text = "%s  %s" % [mark, STEPS[i]]
		_rail_steps[i].add_theme_color_override("font_color", DagboreEmblem.EMBER if i == step else (DagboreEmblem.HORN_COLOR if i < step else TEXT_DIM))
	_hint.text = "[UP/DOWN] CHOOSE   [E] CONFIRM   [ESC] LEAVE"
	match page:
		Page.WELCOME:
			_welcome()
		Page.SCAN:
			_scanner()
		Page.APTITUDE:
			_question()
		Page.LINE:
			_lines()
		Page.CONTRACT:
			_contract()
		Page.CARD:
			_card()
		Page.RECORD:
			_record()
	if not _buttons.is_empty():
		_select(_selected)


func _heading(kicker: String, title: String) -> void:
	_body.add_child(words(kicker, 11, DagboreEmblem.EMBER, 700, 4))
	_body.add_child(words(title, 29, TEXT, 800, 1))
	_body.add_child(gap(4))


func _option(parent: Node, text: String, action: Callable) -> Button:
	var choice := button(text)
	var index := _buttons.size()
	choice.pressed.connect(func() -> void:
		_select(index)
		_pick())
	choice.mouse_entered.connect(_select.bind(index))
	_buttons.append(choice)
	_actions.append(action)
	parent.add_child(choice)
	return choice


func _welcome() -> void:
	_heading("LABOUR INTAKE  ·  TERMINAL 14-W", "THERE IS A PLACE FOR YOU.")
	_body.add_child(prose("Day chits are withdrawn. From this cycle every hand on every Dagbore site carries a card, and this terminal is where you get one.\n\nEnrolment takes two minutes. Most hands describe it as the last easy thing they did.", BODY, 17))
	_body.add_child(gap(6))
	var tiles := row(10)
	_body.add_child(tiles)
	for entry in DagboreLabour.LINES:
		var tile := plate(PLATE, EDGE, 1, 10.0)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var stack := column(6)
		tile.add_child(stack)
		var icon := LineIcon.new()
		icon.line = entry["id"]
		icon.custom_minimum_size = Vector2(0, 66)
		stack.add_child(icon)
		var title := words(entry["name"], 10, TEXT, 700)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.custom_minimum_size = Vector2(100, 28)
		stack.add_child(title)
		var hiring := DagboreLabour.is_open(entry["id"])
		var pay := words("%d KIN" % entry["pay"] if hiring else "PENDING", 13, DagboreEmblem.EMBER if hiring else TEXT_DIM, 800)
		if not hiring:
			icon.modulate.a = 0.35
			title.modulate.a = 0.55
		pay.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stack.add_child(pay)
		tiles.add_child(tile)
	_body.add_child(filler())
	_option(_body, "BEGIN ENROLMENT", _show.bind(Page.SCAN))
	_option(_body, "NOT TODAY", close)


## The camera looks you over while the machine says what it already knows.
func _scanner() -> void:
	_heading("STEP ONE", "HOLD STILL.")
	var halves := row(26)
	_body.add_child(halves)
	_scan = 0.0
	_scan_view = Control.new()
	_scan_view.custom_minimum_size = Vector2(320, 320)
	_scan_view.draw.connect(_draw_scan)
	halves.add_child(_scan_view)
	_scan_log = prose("", BODY - 346.0, 15)
	_scan_log.add_theme_constant_override("line_spacing", 8)
	halves.add_child(_scan_log)
	_body.add_child(filler())
	_hint.text = "SCANNING   [ESC] LEAVE"


func _draw_scan() -> void:
	var area := Rect2(Vector2.ZERO, _scan_view.size)
	_scan_view.draw_rect(area, Color(0.16, 0.10, 0.06))
	for k in range(1, 8):
		_scan_view.draw_line(Vector2(0, area.size.y * k / 8.0), Vector2(area.size.x, area.size.y * k / 8.0), Color(1.0, 0.6, 0.25, 0.10), 1.0)
		_scan_view.draw_line(Vector2(area.size.x * k / 8.0, 0), Vector2(area.size.x * k / 8.0, area.size.y), Color(1.0, 0.6, 0.25, 0.10), 1.0)
	_scan_view.draw_texture_rect(_portrait.get_texture(), area, false, Color(1.0, 0.72, 0.46))
	var t := clampf(_scan / SCAN_TIME, 0.0, 1.0)
	if t < 1.0:
		var y := area.size.y * (0.5 - 0.5 * cos(t * TAU * 1.5))
		_scan_view.draw_rect(Rect2(0, y - 26, area.size.x, 26), Color(1.0, 0.5, 0.12, 0.14))
		_scan_view.draw_line(Vector2(0, y), Vector2(area.size.x, y), DagboreEmblem.EMBER, 2.0)
	# Brackets closing on the face.
	var box := Rect2(area.get_center() - Vector2(84, 100), Vector2(168, 196)).grow(lerpf(56.0, 0.0, ease(t, 0.3)))
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var at := box.position + box.size * corner
		var inward := Vector2(1.0 - corner.x * 2.0, 1.0 - corner.y * 2.0) * 24.0
		_scan_view.draw_polyline(PackedVector2Array([at + Vector2(inward.x, 0), at, at + Vector2(0, inward.y)]), DagboreEmblem.EMBER, 2.5)
	_scan_view.draw_rect(area, EDGE, false, 2.0)


func _question() -> void:
	var asked: Dictionary = DagboreLabour.QUESTIONS[_answers.size()]
	_heading("STEP TWO  ·  QUESTION %d OF %d" % [_answers.size() + 1, DagboreLabour.QUESTIONS.size()], "APTITUDE")
	_body.add_child(prose(asked["text"], BODY, 21, Color(1.0, 0.90, 0.74)))
	_body.add_child(gap(14))
	for i in (asked["answers"] as Array).size():
		var answer: Array = asked["answers"][i]
		var choice := _option(_body, "%d    %s" % [i + 1, answer[0]], _answer.bind(answer[1]))
		choice.custom_minimum_size.y = 56
	_body.add_child(filler())
	_body.add_child(prose("There are no wrong answers. There are answers that will be remembered.", BODY, 14, TEXT_DIM))


func _answer(leaning: String) -> void:
	_answers.append(leaning)
	if _answers.size() < DagboreLabour.QUESTIONS.size():
		_show(Page.APTITUDE)
		return
	_suited = DagboreLabour.judge(_answers)
	# Whatever they're suited to, there's only work where there's work.
	_line = _suited if DagboreLabour.is_open(_suited) else DagboreLabour.OPEN_LINES[0]
	_show(Page.LINE)


## Every line on the left, the chosen one's particulars on the right.
func _lines() -> void:
	if _transferring:
		_heading("TRANSFER", "CHOOSE ANOTHER LINE")
	else:
		_heading("STEP THREE  ·  SUITED TO: %s" % DagboreLabour.find_line(_suited)["name"], "CHOOSE A LINE")
	var halves := row(20)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(halves)
	var list := column(8)
	list.custom_minimum_size.x = 272
	halves.add_child(list)
	var detail_plate := plate(PLATE, EDGE, 1, 18.0)
	detail_plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	halves.add_child(detail_plate)
	_detail = column(8)
	detail_plate.add_child(_detail)
	for i in DagboreLabour.LINES.size():
		var entry := DagboreLabour.LINES[i]
		var choice := _option(list, "%d  %s" % [i + 1, entry["name"]], _choose_line.bind(entry["id"]))
		choice.custom_minimum_size.y = 54
		if not DagboreLabour.is_open(entry["id"]):
			choice.modulate.a = 0.5
		if entry["id"] == _line:
			_selected = i


func _choose_line(id: String) -> void:
	if not DagboreLabour.is_open(id):
		beep("bad")
		return
	_line = id
	if _transferring:
		DagboreLabour.transfer(id)
		_transferring = false
		beep("done")
		_show(Page.RECORD)
	else:
		_show(Page.CONTRACT)


func _show_line(entry: Dictionary) -> void:
	for child in _detail.get_children():
		child.queue_free()
	var top := row(16)
	_detail.add_child(top)
	var icon := LineIcon.new()
	icon.line = entry["id"]
	icon.custom_minimum_size = Vector2(84, 84)
	top.add_child(icon)
	var names := column(2)
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(names)
	names.add_child(words(entry["name"], 21, DagboreEmblem.HORN_COLOR, 900))
	names.add_child(words(String(entry["place"]).to_upper(), 12, TEXT_DIM, 600, 2))
	_detail.add_child(rule())
	_detail.add_child(prose(entry["text"], 380, 15))
	_detail.add_child(filler())
	if not DagboreLabour.is_open(entry["id"]):
		_detail.add_child(rule())
		_detail.add_child(words(DagboreLabour.PENDING.to_upper(), 19, DagboreEmblem.EMBER, 900, 1))
		_detail.add_child(prose("This line isn't taking hands at present. Deep Shaft 7 is. Deep Shaft 7 always is.", 380, 14, TEXT_DIM))
		return
	for fact: Array in [["SHIFT", entry["shift"]], ["PAY", "%d KIN" % entry["pay"]], ["USUAL LOSSES", String(entry["loss"]).to_upper()]]:
		var pair := row(8)
		var key := words(fact[0], 11, TEXT_DIM, 600, 1)
		key.custom_minimum_size.x = 130
		pair.add_child(key)
		pair.add_child(words(fact[1], 14, TEXT, 700))
		_detail.add_child(pair)
	var hazard := row(5)
	var label := words("HAZARD", 11, TEXT_DIM, 600, 1)
	label.custom_minimum_size.x = 127
	hazard.add_child(label)
	for i in 5:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(26, 11)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pip.color = DagboreEmblem.EMBER.lerp(Color(0.85, 0.08, 0.04), i / 4.0) if i < int(entry["hazard"]) else Color(0.18, 0.15, 0.13)
		hazard.add_child(pip)
	_detail.add_child(hazard)


func _contract() -> void:
	_heading("STEP FOUR  ·  %s" % DagboreLabour.find_line(_line)["name"], "TERMS OF LABOUR")
	var halves := row(24)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(halves)
	var sheet := plate(Color(0.84, 0.77, 0.62), Color(0.50, 0.36, 0.20), 2, 20.0)
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	halves.add_child(sheet)
	var clauses := column(9)
	sheet.add_child(clauses)
	var ink := Color(0.16, 0.11, 0.08)
	for i in DagboreLabour.CLAUSES.size():
		var pair := row(12)
		var mark := words("%d." % (i + 1), 14, Color(0.60, 0.22, 0.08), 900)
		mark.custom_minimum_size.x = 22
		mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		pair.add_child(mark)
		pair.add_child(prose(DagboreLabour.CLAUSES[i], 400, 15, ink))
		clauses.add_child(pair)
	var side := column(12)
	side.custom_minimum_size.x = 220
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	halves.add_child(side)
	_thumb = Control.new()
	_thumb.custom_minimum_size = Vector2(220, 250)
	_thumb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_thumb.draw.connect(_draw_thumb)
	_thumb.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click and click.button_index == MOUSE_BUTTON_LEFT:
			_hold(click.pressed))
	side.add_child(_thumb)
	_thumb_word = words("HOLD [E] TO SIGN", 14, DagboreEmblem.EMBER, 800, 1)
	_thumb_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	side.add_child(_thumb_word)
	_hint.text = "HOLD [E] OR PRESS THE GLASS TO SIGN   [BACKSPACE] CHANGE LINE   [ESC] LEAVE"


## A thumbprint that lights up from the bottom as you hold it.
func _draw_thumb() -> void:
	var centre := _thumb.size / 2.0
	_thumb.draw_rect(Rect2(Vector2.ZERO, _thumb.size), Color(0.07, 0.045, 0.03))
	_thumb.draw_rect(Rect2(Vector2.ZERO, _thumb.size), DagboreEmblem.EMBER if _holding else EDGE, false, 2.0)
	var level := lerpf(1.0, -1.0, _signed)
	for ring in 9:
		var r := 10.0 + ring * 10.0
		var steps := 48
		for k in steps:
			# Broken here and there, as prints are.
			if (k * 7 + ring * 13) % 17 == 0 or (ring > 5 and (k + ring) % 11 == 0):
				continue
			var a := TAU * k / steps
			var b := TAU * (k + 1) / steps
			var p := Vector2(cos(a) * 0.80, sin(a) * 1.12) * r + Vector2(sin(a * 2.0) * 3.0, ring * 1.4)
			var q := Vector2(cos(b) * 0.80, sin(b) * 1.12) * r + Vector2(sin(b * 2.0) * 3.0, ring * 1.4)
			var lit := p.y / 112.0 > level
			_thumb.draw_line(centre + p, centre + q, DagboreEmblem.EMBER.lightened(0.25) if lit else Color(0.36, 0.22, 0.12), 3.0, true)
	if _signed > 0.0:
		var y := centre.y + level * 112.0
		_thumb.draw_line(Vector2(8, y), Vector2(_thumb.size.x - 8, y), Color(1.0, 0.75, 0.4, 0.9), 2.0)


func _hold(on: bool) -> void:
	if _page != Page.CONTRACT or on == _holding:
		return
	_holding = on
	if on:
		beep("move")


func _sign() -> void:
	DagboreLabour.enrol(_line, _suited)
	var given: int = player.inventory.add(DagboreLabour.CARD, 1)
	if given == 0:
		player.message.emit("No room in your backpack. The terminal keeps your card for you")
	var entry := DagboreLabour.find_line(_line)
	player.journal.add(DagboreLabour.LEAD, "Leads", "Signed with Dagbore", "I've put my thumb to it. Hand %s, %s, %d Kin a shift. They want me at the transit gate, where a carrier takes the crews out.\n\nI didn't read the last clause. Nobody in the queue had either." % [DagboreLabour.number(), String(entry["name"]).capitalize(), entry["pay"]], "Dagbore Employment Centre")
	beep("done")
	_show(Page.CARD)


func _make_card() -> LabourCard:
	var card := LabourCard.new()
	card.portrait = _portrait.get_texture()
	card.number = DagboreLabour.number()
	card.line = DagboreLabour.find_line(DagboreLabour.line())
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return card


func _card() -> void:
	_heading("ENROLMENT COMPLETE", "WELCOME TO THE HERD.")
	var card := _make_card()
	_body.add_child(card)
	_body.add_child(prose("Keep the card on you. You have been called. A crew carrier is waiting at the transit gate, south side.", BODY, 16))
	_body.add_child(filler())
	_option(_body, "TAKE YOUR CARD", close)
	# The card slides out of the slot, then the stamp comes down on it.
	card.modulate.a = 0.0
	var tween := card.create_tween()
	tween.tween_property(card, "modulate:a", 1.0, 0.35)
	tween.tween_interval(0.25)
	tween.tween_property(card, "stamp", 1.0, 0.18)
	tween.tween_callback(beep.bind("bad"))


func _record() -> void:
	_heading("HAND ON FILE", "STATUS: CALLED TO THE TRANSIT GATE")
	var card := _make_card()
	card.stamp = 1.0
	_body.add_child(card)
	_body.add_child(filler())
	if player.inventory.count(DagboreLabour.CARD) == 0:
		_option(_body, "REPRINT LOST CARD", _reprint)
	_option(_body, "REQUEST A DIFFERENT LINE", func() -> void:
		_transferring = true
		_line = DagboreLabour.line()
		_show(Page.LINE))
	_option(_body, "LEAVE", close)


func _reprint() -> void:
	if player.inventory.add(DagboreLabour.CARD, 1) > 0:
		beep("done")
		_show(Page.RECORD)
	else:
		beep("bad")
		player.message.emit("No room in your backpack for the card")


# --- Running -----------------------------------------------------------------

func _process(delta: float) -> void:
	super(delta)
	if not is_open():
		return
	if _page == Page.SCAN:
		_run_scan(delta)
	elif _page == Page.CONTRACT:
		var before := _signed
		_signed = clampf(_signed + (delta / SIGN_TIME if _holding else -delta * 1.6), 0.0, 1.0)
		if int(_signed * 8.0) > int(before * 8.0):
			beep("tick")
		_thumb.queue_redraw()
		if _signed >= 1.0:
			_sign()


func _run_scan(delta: float) -> void:
	_scan += delta
	_scan_view.queue_redraw()
	var log_lines: Array[String] = [
		"FACE ................ ONE",
		"EYES ................ TWO, FOR NOW",
		"BLOCK ............... HAPPY HEIGHTS",
		"LAST SHIFT .......... FOUNDRY 9, DAY CHIT",
		"OUTSTANDING DEBT .... PENDING",
		"NEXT OF KIN ......... FLOOR 15",
	]
	var shown := mini(int(_scan / SCAN_TIME * log_lines.size()) + 1, log_lines.size())
	var text := "\n".join(log_lines.slice(0, shown))
	if _scan_log.text != text:
		_scan_log.text = text
		beep("tick")
	if _scan >= SCAN_TIME and _buttons.is_empty():
		_option(_body, "THAT'S ME", _show.bind(Page.APTITUDE))
		_select(0)
		_hint.text = "[E] CONFIRM   [ESC] LEAVE"
		beep("good")


func _select(index: int) -> void:
	if index != _selected:
		beep("move")
	_selected = index
	for i in _buttons.size():
		mark_button(_buttons[i], i == index)
	if _page == Page.LINE:
		_show_line(DagboreLabour.LINES[index])


func _pick() -> void:
	if _buttons.is_empty():
		return
	beep("pick")
	_actions[_selected].call()


func _key(event: InputEventKey) -> void:
	var key := event.physical_keycode
	var confirm := event.is_action("interact") or key in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]
	if _page == Page.CONTRACT:
		if confirm:
			_hold(event.pressed)
		elif event.pressed and key == KEY_BACKSPACE:
			_show(Page.LINE)
		return
	if not event.pressed or _buttons.is_empty():
		return
	if confirm:
		_pick()
	elif key in [KEY_UP, KEY_W]:
		_select(wrapi(_selected - 1, 0, _buttons.size()))
	elif key in [KEY_DOWN, KEY_S]:
		_select(wrapi(_selected + 1, 0, _buttons.size()))
	elif _page in [Page.APTITUDE, Page.LINE] and key >= KEY_1 and key < KEY_1 + _buttons.size():
		_select(key - KEY_1)
		_pick()
