class_name Notices
extends Control
## What the game tells you as you go (Player.message, through Hud):
## - things changing hands (found, bought, paid, used) are cards down the left,
##   each with the item's picture, one under another;
## - everything else is a plate low in the middle, edged in the colour of what
##   sort of thing it is: something you notice, something somebody says, or
##   something you can't do. It stays up long enough to read, and the next
##   one waits for that.
## A conversation or a loading card holds the plate till it's over.
## sort() decides which is which from the words, so anything can just emit
## message. OverheardLines sits above the plate (room_taken()).

const GROUP := "notices"
enum Kind { NOTE, SAID, BLOCKED, ITEM, LEVEL }
const COLORS := {
	Kind.NOTE: Color(1.0, 0.7, 0.3), Kind.SAID: Color(0.36, 0.8, 0.76), Kind.BLOCKED: Color(0.95, 0.38, 0.28),
	Kind.ITEM: Color(0.9, 0.7, 0.32), Kind.LEVEL: Color(0.55, 0.9, 1.0),
}
## How a message about a thing starts -> what its card calls that.
const HANDED := {
	"Picked up ": "FOUND", "Received ": "RECEIVED", "Took ": "TAKEN", "Taken: ": "TAKEN", "Bought ": "BOUGHT", "Sold ": "SOLD",
	"Gave ": "GIVEN", "Paid ": "PAID", "Used ": "USED", "Dropped ": "DROPPED", "Issued: ": "ISSUED", "Sewn: ": "SEWN", "Scraped up ": "FOUND",
}
## Starts and middles of messages about what you can't do.
const REFUSED_STARTS: Array[String] = ["No room", "No ", "Not ", "Locked", "You need", "You can't", "Your arms won't", "It won't", "Padlocked", "Shut"]
const REFUSED_PARTS: Array[String] = ["you've no lockpicks", "nothing to hack it with", "no room in your"]
const WIDE := 560.0
const TEXT_SIZE := 17
const BOTTOM := 44.0
const READ_SPEED := 20.0
const NOTICE_TIME := 1.4
## The least of its time a plate gets before the next one can have its place.
const HURRIED := 0.6
const MAX_WAITING := 4
const CARD_TOP := 250.0
const CARD_TIME := 3.6
const MAX_CARDS := 4

var _plate: PanelContainer
var _style: StyleBoxFlat
var _mark: Control
var _kicker: Label
var _text: Label
var _cards: VBoxContainer
var _kind := Kind.NOTE
var _shown := ""
var _left := 0.0
var _up := 0.0
var _need := 0.0
## Plates to come: [sort()'s answer, seconds asked for].
var _waiting: Array = []


func _ready() -> void:
	add_to_group(GROUP)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_plate()
	_cards = VBoxContainer.new()
	_cards.position = Vector2(16.0, CARD_TOP)
	_cards.add_theme_constant_override("separation", 5)
	_cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cards)


## What sort of message this is: {"kind", "title" (who or what, or ""),
## "text", "item" (an item's id, or "")}.
static func sort(message: String) -> Dictionary:
	var result := {"kind": Kind.NOTE, "title": "", "text": message, "item": ""}
	for start: String in HANDED:
		# A long one's a description that happens to start that way.
		if message.begins_with(start) and message.length() < 90 and not message.begins_with("Took a job"):
			var what := message.trim_prefix(start)
			result["item"] = item_in(what)
			if result["item"] == "" and not start.ends_with(": "):
				break
			result["kind"] = Kind.ITEM
			result["title"] = HANDED[start]
			result["text"] = what.left(1).to_upper() + what.substr(1)
			return result
	if message.begins_with("Level "):
		result["kind"] = Kind.LEVEL
		return result
	var quote := message.find(": \"")
	if quote > 0 and quote < 32 and message.ends_with("\""):
		result["kind"] = Kind.SAID
		result["title"] = message.left(quote)
		result["text"] = message.substr(quote + 2)
		return result
	if message.length() < 130 and (REFUSED_STARTS.any(func(start: String) -> bool: return message.begins_with(start)) or REFUSED_PARTS.any(func(part: String) -> bool: return part in message)):
		result["kind"] = Kind.BLOCKED
	return result


## The item a few words are about, by the longest name in them, or "".
static func item_in(words: String) -> String:
	var lower := words.to_lower()
	var found := ""
	var longest := 0
	for id: String in Items.DEFS:
		var called := Items.display_name(id).to_lower()
		if called.length() > longest and called in lower:
			found = id
			longest = called.length()
	if found == "" and " kin" in lower:
		return KinCounter.KIN_ID
	return found


func add(message: String, seconds := 0.0) -> void:
	if message == "":
		return
	var what := sort(message)
	if what["kind"] == Kind.ITEM:
		_add_card(what)
		return
	if what["text"] == _shown and _left > 0.0:
		_left = maxf(_left, _need)
		return
	if _waiting.any(func(other: Array) -> bool: return other[0]["text"] == what["text"]):
		return
	_waiting.append([what, seconds])
	if _waiting.size() > MAX_WAITING:
		_waiting.pop_front()


## How much of the bottom of the screen the plate has (OverheardLines).
static func room_taken(tree: SceneTree) -> float:
	var notices := tree.get_first_node_in_group(GROUP) as Notices
	return notices._plate.size.y + 8.0 if notices and notices._plate.visible else 0.0


func _process(delta: float) -> void:
	_age_cards(delta)
	if _is_held():
		_plate.visible = false
		return
	if _left > 0.0:
		_left -= delta
		_up += delta
		if not _waiting.is_empty() and _up >= _need * HURRIED:
			_left = 0.0
	if _left <= 0.0 and not _waiting.is_empty():
		_show(_waiting.pop_front())
	_plate.visible = _shown != ""
	_plate.modulate.a = move_toward(_plate.modulate.a, 1.0 if _left > 0.0 else 0.0, delta * 6.0)
	if _left <= 0.0 and _plate.modulate.a <= 0.0:
		_shown = ""
	_plate.reset_size()
	_plate.position = Vector2((size.x - _plate.size.x) / 2.0, size.y - BOTTOM - _plate.size.y)


func _is_held() -> bool:
	var box := get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	if box and box.is_open():
		return true
	var loader := get_tree().get_first_node_in_group(AreaLoader.GROUP) as AreaLoader
	return loader != null and loader.is_busy() and not loader.is_aboard()


func _show(entry: Array) -> void:
	var what: Dictionary = entry[0]
	_kind = what["kind"]
	_shown = what["text"]
	_need = NOTICE_TIME + _shown.length() / READ_SPEED
	_left = maxf(_need, entry[1])
	_up = 0.0
	var color: Color = COLORS[_kind]
	_style.border_color = color
	_kicker.text = String(what["title"]).to_upper()
	_kicker.visible = _kicker.text != ""
	_kicker.add_theme_color_override("font_color", color)
	# As narrow as the words, up to WIDE.
	var wide := _text.get_theme_font("font").get_string_size(_shown, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE).x
	_text.custom_minimum_size.x = minf(ceilf(wide) + 4.0, WIDE - 70.0)
	_text.text = _shown
	_mark.queue_redraw()
	_plate.modulate.a = 0.0


# --- Cards ------------------------------------------------------------------------------

func _add_card(what: Dictionary) -> void:
	# The same again counts up on the card that's there.
	for card in _cards.get_children():
		if card.get_meta("text") == what["text"] and card.get_meta("title") == what["title"] and float(card.get_meta("left")) > 0.0:
			card.set_meta("times", int(card.get_meta("times")) + 1)
			card.set_meta("left", CARD_TIME)
			(card.get_meta("label") as Label).text = "%s  x%d" % [what["text"], card.get_meta("times")]
			return
	var color: Color = COLORS[Kind.ITEM]
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", _plate_box(color, 6.0))
	card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var picture := ItemIcons.icons.get(what["item"]) as Texture2D
	if picture:
		var icon := TextureRect.new()
		icon.texture = picture
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(34, 34)
		row.add_child(icon)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(column)
	column.add_child(MenuStyle.label(what["title"], 9, color, 700, 3))
	var label := UiStyle.label(what["text"], 15)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = minf(label.get_theme_font("font").get_string_size(what["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 30.0, 250.0)
	column.add_child(label)
	for data: Array in [["text", what["text"]], ["title", what["title"]], ["left", CARD_TIME], ["times", 1], ["label", label]]:
		card.set_meta(data[0], data[1])
	card.modulate.a = 0.0
	_cards.add_child(card)
	if _cards.get_child_count() > MAX_CARDS:
		var oldest := _cards.get_child(0)
		_cards.remove_child(oldest)
		oldest.queue_free()


func _age_cards(delta: float) -> void:
	for card: Control in _cards.get_children():
		var left := float(card.get_meta("left")) - delta
		card.set_meta("left", left)
		card.modulate.a = move_toward(card.modulate.a, 1.0 if left > 0.0 else 0.0, delta * (7.0 if left > 0.0 else 2.5))
		if left <= 0.0 and card.modulate.a <= 0.0:
			_cards.remove_child(card)
			card.queue_free()


# --- Layout -----------------------------------------------------------------------------

static func _plate_box(color: Color, margin: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.045, 0.042, 0.04, 0.88)
	style.border_color = color
	style.border_width_left = 3
	style.set_corner_radius_all(2)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 6
	style.set_content_margin_all(margin)
	style.content_margin_left = margin + 5.0
	style.content_margin_right = margin + 6.0
	return style


func _build_plate() -> void:
	_plate = PanelContainer.new()
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style = _plate_box(COLORS[Kind.NOTE], 9.0)
	_plate.add_theme_stylebox_override("panel", _style)
	_plate.visible = false
	add_child(_plate)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_plate.add_child(row)
	_mark = Control.new()
	_mark.custom_minimum_size = Vector2(22, 22)
	_mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_mark.draw.connect(_draw_mark)
	row.add_child(_mark)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 1)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(column)
	_kicker = MenuStyle.label("", 11, COLORS[Kind.SAID], 700, 2)
	column.add_child(_kicker)
	_text = UiStyle.label("", TEXT_SIZE)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_text)


## An eye, a speech bubble, a barred circle or an arrow up.
func _draw_mark() -> void:
	var c := Vector2(11, 11)
	var color: Color = COLORS[_kind]
	match _kind:
		Kind.SAID:
			_mark.draw_rect(Rect2(2, 3, 18, 12), color, false, 2.0)
			_mark.draw_colored_polygon(PackedVector2Array([Vector2(5, 15), Vector2(11, 15), Vector2(5, 20)]), color)
		Kind.BLOCKED:
			_mark.draw_arc(c, 8.5, 0.0, TAU, 28, color, 2.0, true)
			_mark.draw_line(c + Vector2(-6, -6), c + Vector2(6, 6), color, 2.0, true)
		Kind.LEVEL:
			_mark.draw_polyline(PackedVector2Array([Vector2(3, 12), Vector2(11, 4), Vector2(19, 12)]), color, 2.5, true)
			_mark.draw_polyline(PackedVector2Array([Vector2(3, 19), Vector2(11, 11), Vector2(19, 19)]), color, 2.5, true)
		_:
			var lid := PackedVector2Array()
			for k in 25:
				var a := TAU * k / 24.0
				lid.append(c + Vector2(cos(a) * 10.0, sin(a) * 6.0 * absf(sin(a))))
			_mark.draw_polyline(lid, color, 2.0, true)
			_mark.draw_circle(c, 3.0, color)
