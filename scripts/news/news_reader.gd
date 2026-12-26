class_name NewsReader
extends CanvasLayer
## The Daily Tile, opened out: a two-page spread, set from an edition
## (NewsDesk) and the words in NewsStories. The lead's on the front with its
## woodcut, then the other stories, the serial, the notices and the rest.
##
## Using a paper from your pack opens it at the newest you've bought, and A
## and D go through the back numbers. The board at the Kawaraban (NewsBoard)
## shows today's front page for nothing, and stops there.
## E or Esc puts it away. The player can't move while it's open. It can be
## opened over the character menu, and leaves things as it found them.

const FONTS := "res://assets/news/fonts/%s.ttf"
const CUT := "res://assets/news/cuts/%s.jpg"
const RUSTLE := "res://assets/audio/news/rustle_%d.ogg"
const RUSTLES := 3
const OPEN_GRACE_MS := 200
const SHEET := Vector2(1160.0, 672.0)
const INK := Color(0.1, 0.085, 0.075)
const FADED := Color(0.27, 0.23, 0.19)
const VERMILION := Color(0.62, 0.13, 0.07)
const PAPER := Color(0.8, 0.75, 0.62)
## The two pages' type areas, on the sheet.
const FRONT := Rect2(28.0, 22.0, 524.0, 628.0)
const INSIDE := Rect2(608.0, 22.0, 524.0, 628.0)
## How small a story may be set to get it in.
const SMALLEST := 11

## The editions that can be turned to, oldest first, and which it's open at.
var numbers: Array = []
var at := 0
var front_only := false
## Labels whose words didn't fit even at SMALLEST (tools/news/check.gd).
var overset: Array[String] = []

var _player: Node
var _was_locked := false
var _mouse_mode := Input.MOUSE_MODE_VISIBLE
var _opened_at := 0
var _sheet: Control
var _older: Button
var _newer: Button
var _hint: Label
var _sound: AudioStreamPlayer


## Opens the papers the survivor's bought, at the latest.
static func open_for(player: Node) -> NewsReader:
	NewsDesk.today(player)
	if NewsDesk.owned().is_empty():
		# Come by some other way. It's still today's.
		NewsDesk.bought()
	return _open(player, NewsDesk.owned(), false)


## Today's front page, off the board.
static func open_board(player: Node) -> NewsReader:
	return _open(player, [int(NewsDesk.today(player)["no"])], true)


static func _open(player: Node, editions: Array, front: bool) -> NewsReader:
	var reader := NewsReader.new()
	reader.name = "NewsReader"
	reader.numbers = editions
	reader.at = editions.size() - 1
	reader.front_only = front
	reader._player = player
	player.get_tree().current_scene.add_child(reader)
	return reader


func _ready() -> void:
	# Over the character menu and its popups, under the pause menu.
	layer = 14
	_opened_at = Time.get_ticks_msec()
	_was_locked = _player.get("input_locked")
	_mouse_mode = Input.mouse_mode
	_player.set("input_locked", true)
	_player.emit_signal("prompt_changed", "")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_sound = AudioStreamPlayer.new()
	_sound.bus = &"SFX"
	add_child(_sound)
	_build()
	_turn_to(at)
	_sheet.pivot_offset = SHEET / 2.0
	_sheet.scale = Vector2(0.9, 0.9)
	_sheet.rotation = -0.03
	_sheet.modulate.a = 0.0
	var opening := _sheet.create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	opening.tween_property(_sheet, "scale", Vector2.ONE, 0.25)
	opening.tween_property(_sheet, "rotation", 0.0, 0.25)
	opening.tween_property(_sheet, "modulate:a", 1.0, 0.12)


func close() -> void:
	if is_queued_for_deletion():
		return
	if is_instance_valid(_player):
		_player.set("input_locked", _was_locked)
		if not _was_locked and _player.has_method("refresh_prompt"):
			_player.call("refresh_prompt")
	Input.mouse_mode = _mouse_mode
	queue_free()


func _process(_delta: float) -> void:
	if not is_instance_valid(_player) or (_player.get("stats") as SurvivalStats).dead:
		close()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or is_queued_for_deletion():
		return
	get_viewport().set_input_as_handled()
	if not key.pressed or key.echo or Time.get_ticks_msec() - _opened_at < OPEN_GRACE_MS:
		return
	if event.is_action_pressed("release_mouse"):
		close()
		return
	match key.physical_keycode:
		KEY_A, KEY_LEFT:
			_step(-1)
		KEY_D, KEY_RIGHT:
			_step(1)
		KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			close()


func _step(by: int) -> void:
	var to := clampi(at + by, 0, numbers.size() - 1)
	if to != at:
		_turn_to(to)


func _rustle() -> void:
	_sound.stream = load(RUSTLE % randi_range(1, RUSTLES))
	_sound.volume_db = -8.0
	_sound.play()


# --- The sheet ----------------------------------------------------------------------

func _build() -> void:
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.01, 0.008, 0.006, 0.8)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	_sheet = Control.new()
	_sheet.name = "Sheet"
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.set_anchors_preset(Control.PRESET_CENTER)
	_sheet.offset_left = -SHEET.x / 2.0
	_sheet.offset_right = SHEET.x / 2.0
	_sheet.offset_top = -SHEET.y / 2.0 - 8.0
	_sheet.offset_bottom = SHEET.y / 2.0 - 8.0
	add_child(_sheet)
	_hint = MenuStyle.label("", 9, UiStyle.TEXT_DIM, 600, 2)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.offset_top = -17.0
	_hint.offset_bottom = -3.0
	add_child(_hint)
	_older = _page_button("‹", Control.PRESET_CENTER_LEFT, -1)
	_newer = _page_button("›", Control.PRESET_CENTER_RIGHT, 1)


func _page_button(sign: String, side: Control.LayoutPreset, by: int) -> Button:
	var button := Button.new()
	button.text = sign
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 44)
	button.add_theme_color_override("font_color", Color(PAPER, 0.8))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.set_anchors_and_offsets_preset(side)
	button.offset_left = 4.0 if by < 0 else -54.0
	button.offset_right = 54.0 if by < 0 else -4.0
	button.offset_top = -80.0
	button.offset_bottom = 80.0
	button.pressed.connect(_step.bind(by))
	add_child(button)
	return button


func _turn_to(index: int) -> void:
	at = index
	overset.clear()
	for old in _sheet.get_children():
		_sheet.remove_child(old)
		old.queue_free()
	_picture(load("res://assets/news/page.jpg"), Rect2(Vector2.ZERO, SHEET))
	var edition := NewsDesk.edition(int(numbers[at]))
	_set_front(edition)
	if front_only:
		_set_teaser()
	else:
		_set_inside(edition)
	_older.visible = at > 0
	_newer.visible = at < numbers.size() - 1
	_hint.text = ("A  D   BACK NUMBERS   ·   " if numbers.size() > 1 else "") + "E   PUT IT DOWN"
	_rustle()


## Masthead, the lead with its woodcut, the second story, the drips and the
## corrections. The upright headline goes down the right, under the masthead.
func _set_front(edition: Dictionary) -> void:
	var page := FRONT
	var column := page.end.x - 88.0
	var width := column - page.position.x - 14.0
	var x := page.position.x
	var lead := NewsStories.find(edition["stories"][0])
	# 瓦版, kawaraban: a tile print.
	_block(Rect2(column, page.position.y, 88.0, 178.0), INK)
	_upright("瓦版", Rect2(column, page.position.y + 6.0, 88.0, 166.0), 78, PAPER, "YujiBoku-News")
	_upright(lead["kanji"], Rect2(column, page.position.y + 190.0, 88.0, 236.0), 84, INK)
	_words("The Daily Tile", Rect2(x, page.position.y - 10.0, width, 66.0), 56, "UnifrakturMaguntia")
	_words("No. %d      Printed at the Kawaraban, west concourse      Two Kin" % int(edition["no"]), Rect2(x, page.position.y + 58.0, width, 18.0), 13, "OldStandard-Italic", FADED)
	_rule(x, page.position.y + 79.0, width, 3.0)
	_rule(x, page.position.y + 84.0, width, 1.0)
	# On one line if that doesn't make it small.
	var bold: Font = load(FONTS % "OldStandard-Bold")
	var large := 38
	for size in range(38, 30, -1):
		if bold.get_string_size(lead["head"], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x < width - 4.0:
			large = size
			break
	_words(lead["head"], Rect2(x, page.position.y + 88.0, width, 74.0), large, "OldStandard-Bold").vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var top := page.position.y + 168.0
	_picture(load(CUT % lead["art"]), Rect2(x, top, 252.0, 189.0))
	_words(lead["text"], Rect2(x + 264.0, top - 4.0, width - 264.0, 262.0), 19)
	_words("Woodcut by our own hand. It slipped.", Rect2(x, top + 191.0, 252.0, 16.0), 11, "OldStandard-Italic", FADED, HORIZONTAL_ALIGNMENT_CENTER)
	# What the ceiling's doing.
	_frame(Rect2(x, top + 211.0, 252.0, 48.0))
	_block(Rect2(x, top + 211.0, 24.0, 48.0), INK)
	_upright("天気", Rect2(x, top + 213.0, 24.0, 44.0), 18, PAPER)
	_words(NewsStories.DRIPS[int(edition["drip"])], Rect2(x + 30.0, top + 212.0, 218.0, 46.0), 15, "OldStandard-Italic").vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var second := page.position.y + 440.0
	_rule(x, second - 6.0, page.size.x, 1.0)
	_story(edition["stories"][1], Rect2(x, second, page.size.x, 120.0), 25)
	var last := page.end.y - 58.0
	_rule(x, last - 4.0, page.size.x, 3.0)
	_words("CORRECTIONS", Rect2(x, last + 2.0, 110.0, 18.0), 13, "OldStandard-Bold", VERMILION)
	_words(NewsStories.CORRECTIONS[int(edition["correction"])], Rect2(x + 112.0, last, page.size.x - 112.0, 42.0), 16, "OldStandard-Italic")


## Two more stories and the serial down the left; notices and the verse down
## the right. And the cat.
func _set_inside(edition: Dictionary) -> void:
	var page := INSIDE
	var gap := 18.0
	var width := (page.size.x - gap) / 2.0
	var left := page.position.x
	var right := left + width + gap
	_picture(load("res://assets/news/paws.png"), Rect2(page.position + Vector2(60.0, 390.0), Vector2(430.0, 100.0)), -0.42, 0.34)
	_words("2", Rect2(left, page.position.y - 4.0, 40.0, 18.0), 13, "OldStandard-Regular", FADED)
	_words("The Daily Tile, No. %d" % int(edition["no"]), Rect2(left, page.position.y - 4.0, page.size.x, 18.0), 13, "OldStandard-Italic", FADED, HORIZONTAL_ALIGNMENT_RIGHT)
	_rule(left, page.position.y + 16.0, page.size.x, 1.0)
	_block(Rect2(left + width + gap / 2.0, page.position.y + 24.0, 1.0, page.size.y - 24.0), FADED)
	var top := page.position.y + 24.0
	_story(edition["stories"][2], Rect2(left, top, width, 182.0), 21)
	_rule(left, top + 188.0, width, 1.0)
	_story(edition["stories"][3], Rect2(left, top + 196.0, width, 182.0), 21)
	# 連載: the serial.
	var box := Rect2(left, top + 390.0, width, page.end.y - top - 390.0)
	_frame(box)
	_frame(box.grow(-3.0))
	_block(Rect2(box.position + Vector2(8.0, 9.0), Vector2(24.0, 48.0)), VERMILION)
	_upright("連載", Rect2(box.position + Vector2(8.0, 11.0), Vector2(24.0, 44.0)), 18, PAPER)
	var part := int(edition["serial"])
	_words(NewsStories.SERIAL_TITLE, Rect2(box.position + Vector2(38.0, 6.0), Vector2(width - 46.0, 36.0)), 15, "OldStandard-Bold")
	_words("Part %d of %d" % [part + 1, NewsStories.SERIAL.size()] if part >= 0 else "The end", Rect2(box.position + Vector2(38.0, 41.0), Vector2(width - 46.0, 18.0)), 12, "OldStandard-Italic", FADED)
	_words(NewsStories.SERIAL[part] if part >= 0 else NewsStories.SERIAL_OVER, Rect2(box.position + Vector2(10.0, 62.0), box.size - Vector2(20.0, 70.0)), 20)
	# 広告: notices.
	_block(Rect2(right, top, width, 26.0), INK)
	_words("NOTICES", Rect2(right + 8.0, top, width - 16.0, 24.0), 17, "OldStandard-Bold", PAPER).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_words("広告", Rect2(right + 8.0, top - 1.0, width - 16.0, 26.0), 18, "ShipporiMincho-News", PAPER, HORIZONTAL_ALIGNMENT_RIGHT)
	var each := 96.0
	for i in (edition["notices"] as Array).size():
		var at_y := top + 32.0 + i * each
		_words(NewsStories.NOTICES[edition["notices"][i]]["text"], Rect2(right, at_y, width, each - 8.0), 18).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_rule(right + width * 0.3, at_y + each - 6.0, width * 0.4, 1.0)
	# 川柳: senryu, a verse that's meant to be funny.
	var foot := top + 32.0 + 4.0 * each + 6.0
	_upright("川柳", Rect2(right, foot + 24.0, 34.0, 78.0), 32, VERMILION, "YujiBoku-News")
	_words("From our readers", Rect2(right + 44.0, foot, width - 44.0, 18.0), 13, "OldStandard-Bold")
	_words(NewsStories.VERSES[int(edition["verse"])], Rect2(right + 44.0, foot + 20.0, width - 44.0, page.end.y - foot - 44.0), 20, "OldStandard-Italic")
	_words("Verses by the letter box, please, and not through it.", Rect2(right, page.end.y - 20.0, width, 18.0), 11, "OldStandard-Italic", FADED)


## The board stops at the front page. 続きは二金: the rest is two Kin.
func _set_teaser() -> void:
	var middle := INSIDE.get_center().x
	_block(Rect2(middle - 84.0, INSIDE.position.y + 40.0, 168.0, 400.0), VERMILION)
	_frame(Rect2(middle - 78.0, INSIDE.position.y + 46.0, 156.0, 388.0), PAPER)
	_upright("続きは二金", Rect2(middle - 80.0, INSIDE.position.y + 54.0, 160.0, 372.0), 72, PAPER, "YujiBoku-News")
	_words("The rest is two Kin.", Rect2(INSIDE.position.x, INSIDE.position.y + 462.0, INSIDE.size.x, 40.0), 30, "OldStandard-Bold", INK, HORIZONTAL_ALIGNMENT_CENTER)
	_words("Two more stories, the serial, somebody's thumb.\nAsk at the counter.", Rect2(INSIDE.position.x, INSIDE.position.y + 506.0, INSIDE.size.x, 50.0), 17, "OldStandard-Italic", FADED, HORIZONTAL_ALIGNMENT_CENTER)


## One of the smaller stories: its upright headline, its headline, its words.
func _story(key: String, box: Rect2, head_size: int) -> void:
	var story := NewsStories.find(key)
	var kanji: String = story["kanji"]
	var tab := Rect2(box.position + Vector2(0.0, 3.0), Vector2(30.0, minf(kanji.length() * 27.0 + 8.0, box.size.y - 6.0)))
	_block(tab, INK)
	_upright(kanji, tab.grow_individual(0.0, -3.0, 0.0, -3.0), 25, PAPER)
	var x := box.position.x + 38.0
	var width := box.size.x - 38.0
	var head := _words(story["head"], Rect2(x, box.position.y - 2.0, width, head_size * 2.6), head_size, "OldStandard-Bold")
	var lines := head.get_line_count()
	var used := lines * head.get_line_height() + 3.0
	_words(story["text"], Rect2(x, box.position.y - 2.0 + used, width, box.size.y - used), 19)


# --- Setting type -------------------------------------------------------------------------

## Words in a box, set smaller until they fit it.
func _words(text: String, box: Rect2, size: int, face := "OldStandard-Regular", color := INK, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = align
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("line_spacing", -1)
	var font: Font = load(FONTS % face)
	label.add_theme_font_override("font", font)
	_sheet.add_child(label)
	label.position = box.position
	label.size = box.size
	while true:
		label.add_theme_font_size_override("font_size", size)
		if label.get_line_count() * label.get_line_height() <= box.size.y + 2.0:
			break
		if size <= SMALLEST:
			overset.append(text)
			break
		size -= 1
	label.size = box.size
	return label


## Characters one under another, centred in a box, as big as fits up to `size`.
func _upright(text: String, box: Rect2, size: int, color: Color, face := "ShipporiMincho-News") -> void:
	var font: Font = load(FONTS % face)
	size = mini(size, int(box.size.y / text.length() / 1.02))
	var step := size * 1.02
	var top := box.get_center().y - step * text.length() / 2.0
	for i in text.length():
		var letter := Label.new()
		letter.text = text[i]
		letter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		letter.add_theme_font_override("font", font)
		letter.add_theme_font_size_override("font_size", size)
		letter.add_theme_color_override("font_color", color)
		_sheet.add_child(letter)
		var tall := font.get_height(size)
		letter.size = Vector2(box.size.x, tall)
		letter.position = Vector2(box.position.x, top + step * (i + 0.5) - tall / 2.0)


func _picture(texture: Texture2D, box: Rect2, turn := 0.0, strength := 1.0) -> void:
	var picture := TextureRect.new()
	picture.texture = texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.position = box.position
	picture.size = box.size
	picture.pivot_offset = box.size / 2.0
	picture.rotation = turn
	picture.modulate.a = strength
	_sheet.add_child(picture)


func _block(box: Rect2, color: Color) -> void:
	var block := ColorRect.new()
	block.color = color
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.position = box.position
	block.size = box.size
	_sheet.add_child(block)


func _rule(x: float, y: float, width: float, thick: float) -> void:
	_block(Rect2(x, y, width, thick), INK)


func _frame(box: Rect2, color := INK) -> void:
	var border := ReferenceRect.new()
	border.editor_only = false
	border.border_color = color
	border.border_width = 1.0
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	border.position = box.position
	border.size = box.size
	_sheet.add_child(border)
