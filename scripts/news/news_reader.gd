class_name NewsReader
extends CanvasLayer
## The tile (瓦), the handheld Fude sells at the Kawaraban, held up to be read.
## The Daily Tile comes to it every morning (NewsDesk), in five pages: the top
## story, the rest of the block, the serial, notices, and the Administration's
## newsreel (NewsReel), which nobody asked for and which can't be taken off.
##
## Use it from your pack and it opens at today's. The front's free. The rest
## is two Kin in the slot, wherever you are, and stays on it: A and D go back
## through what you've paid for, W and S or 1 to 5 go through the pages. The
## board outside the shop (NewsBoard) opens the same thing without the slot.
## The player can't move while it's open. It can be opened over the character
## menu, and leaves things as it found them.

const FONTS := NewsKit.FONTS
const CUT := "res://assets/news/cuts/%s.png"
const SOUND := "res://assets/audio/news/%s.ogg"
const OPEN_GRACE_MS := 200
const BODY := Vector2(1200.0, 690.0)
## The glass, on the body (tools/news/news_art.py, SCREEN).
const GLASS := Rect2(118.0, 44.0, 978.0, 596.0)
## Where a page goes, on the glass.
const PAGE := Rect2(134.0, 62.0, 826.0, 486.0)
const TEAL := NewsKit.TEAL
const HOT := NewsKit.HOT
const AMBER := NewsKit.AMBER
const PALE := Color(0.86, 0.94, 0.92)
const DIM := Color(0.42, 0.62, 0.61)
const NIGHT := NewsKit.NIGHT
const TAGS: Array = [["速報", "TOP STORY"], ["街区", "THE BLOCK"], ["連載", "SERIAL"], ["広告", "NOTICES"], ["官報", "NEWSREEL"]]
enum { TOP, BLOCK, SERIAL, NOTICES, REEL }
## How small a story may be set to get it in.
const SMALLEST := 14

## The editions that can be turned to, oldest first, and which it's open at.
var numbers: Array = []
var at := 0
var page := TOP
## The board outside: nothing to pay with, and only today's.
var on_board := false
## Words that didn't fit even at SMALLEST (tools/news/check.gd).
var overset: Array[String] = []
var reel: NewsReel

var _player: Node
var _was_locked := false
var _mouse_mode := Input.MOUSE_MODE_VISIBLE
var _opened_at := 0
var _body: Control
var _glass: Control
var _page: Control
var _tabs: Array[Button] = []
var _older: Button
var _newer: Button
var _hint: Label
var _ticker: Label
var _number: Label
var _sound: AudioStreamPlayer
var _voice: AudioStreamPlayer
var _broke := false


## Opens the survivor's tile at today's.
static func open_for(player: Node) -> NewsReader:
	var today := int(NewsDesk.today(player)["no"])
	var editions := NewsDesk.owned()
	if not today in editions:
		editions.append(today)
	return _open(player, editions, false)


## Today's, on the board outside.
static func open_board(player: Node) -> NewsReader:
	return _open(player, [int(NewsDesk.today(player)["no"])], true)


static func _open(player: Node, editions: Array, board: bool) -> NewsReader:
	var reader := NewsReader.new()
	reader.name = "NewsReader"
	reader.numbers = editions
	reader.at = editions.size() - 1
	reader.on_board = board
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
	_sound.max_polyphony = 3
	add_child(_sound)
	_voice = AudioStreamPlayer.new()
	_voice.bus = &"SFX"
	_voice.volume_db = -5.0
	add_child(_voice)
	_build()
	show_page(TOP)
	_play("tile_on")
	# Up out of the pocket, and the screen comes on after.
	_body.pivot_offset = BODY / 2.0
	_body.position.y += 90.0
	_body.rotation = 0.05
	_body.modulate.a = 0.0
	_glass.modulate = Color(0.0, 0.0, 0.0)
	var opening := _body.create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	opening.tween_property(_body, "position:y", _body.position.y - 90.0, 0.25)
	opening.tween_property(_body, "rotation", 0.0, 0.25)
	opening.tween_property(_body, "modulate:a", 1.0, 0.12)
	opening.tween_property(_glass, "modulate", Color(1.6, 1.6, 1.6), 0.1).set_delay(0.16)
	opening.tween_property(_glass, "modulate", Color.WHITE, 0.2).set_delay(0.27)


func close() -> void:
	if is_queued_for_deletion():
		return
	if is_instance_valid(_player):
		_player.set("input_locked", _was_locked)
		if not _was_locked and _player.has_method("refresh_prompt"):
			_player.call("refresh_prompt")
	Input.mouse_mode = _mouse_mode
	queue_free()


func _process(delta: float) -> void:
	if not is_instance_valid(_player) or (_player.get("stats") as SurvivalStats).dead:
		close()
		return
	if reel:
		reel.advance(delta)
	_ticker.position.x -= delta * 62.0
	if _ticker.position.x < -_ticker.size.x:
		_ticker.position.x = (_ticker.get_parent() as Control).size.x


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
		KEY_W, KEY_UP:
			show_page(posmod(page - 1, TAGS.size()))
		KEY_S, KEY_DOWN, KEY_TAB:
			show_page((page + 1) % TAGS.size())
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
			show_page(key.physical_keycode - KEY_1)
		KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if is_locked() and not on_board:
				pay()
			else:
				close()


## True if the edition it's open at hasn't been paid for.
func is_locked() -> bool:
	return on_board or not int(numbers[at]) in NewsDesk.owned()


## Two Kin in the slot.
func pay() -> void:
	if on_board or not is_locked():
		return
	_broke = not NewsDesk.pay(_player.get("inventory"))
	if not _broke:
		_play("tile_pay")
	show_page(BLOCK if page == TOP and not _broke else page, _broke)


func _step(by: int) -> void:
	var to := clampi(at + by, 0, numbers.size() - 1)
	if to != at:
		at = to
		_broke = false
		show_page(page)


func _play(sound: String) -> void:
	_sound.stream = load(SOUND % sound)
	_sound.volume_db = -10.0
	_sound.play()


# --- The device ---------------------------------------------------------------------

func _build() -> void:
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.0, 0.008, 0.01, 0.82)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	_body = Control.new()
	_body.name = "Tile"
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.set_anchors_preset(Control.PRESET_CENTER)
	_body.offset_left = -BODY.x / 2.0
	_body.offset_right = BODY.x / 2.0
	_body.offset_top = -BODY.y / 2.0
	_body.offset_bottom = BODY.y / 2.0
	add_child(_body)
	if on_board:
		# No slot, no grip: a public screen in a plain steel frame.
		_block(_body, GLASS.grow(20.0), Color(0.07, 0.072, 0.078))
		_frame(_body, GLASS.grow(20.0), Color(0.3, 0.27, 0.23), 2.0)
	else:
		_picture(_body, load("res://assets/news/tile.png"), Rect2(Vector2.ZERO, BODY))
	_glass = Control.new()
	_glass.name = "Glass"
	_glass.position = GLASS.position
	_glass.size = GLASS.size
	_glass.clip_contents = true
	_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(_glass)
	_block(_glass, Rect2(Vector2.ZERO, GLASS.size), NIGHT)
	_build_bar()
	_build_tabs()
	_build_foot()
	_page = Control.new()
	_page.name = "Page"
	_page.position = PAGE.position
	_page.size = PAGE.size
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glass.add_child(_page)
	# Scan lines, and the light falling on the glass.
	var glare := ColorRect.new()
	glare.size = GLASS.size
	glare.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = "shader_type canvas_item;\nvoid fragment() {\n\tvec2 c = UV - 0.5;\n\tfloat lines = 0.11 * (0.5 + 0.5 * sin(UV.y * %d.0 * 2.0944));\n\tfloat roll = 0.03 * smoothstep(0.12, 0.0, abs(fract(UV.y - TIME * 0.13) - 0.5));\n\tfloat edge = 0.4 * smoothstep(0.2, 0.62, dot(c, c) * 1.6);\n\tfloat shine = 0.035 * smoothstep(0.0, 0.02, UV.x * 0.8 + UV.y - 0.55) * smoothstep(0.42, 0.4, UV.x * 0.8 + UV.y - 0.55);\n\tCOLOR = vec4(vec3(step(lines + edge, roll + shine) * 0.8), max(lines + edge, roll + shine));\n}\n" % int(GLASS.size.y)
	var material := ShaderMaterial.new()
	material.shader = shader
	glare.material = material
	_glass.add_child(glare)


## Along the top: whose it is, which one, and how the signal is.
func _build_bar() -> void:
	_block(_glass, Rect2(0.0, 0.0, GLASS.size.x, 50.0), HOT)
	_words(_glass, "瓦版", Rect2(14.0, 0.0, 110.0, 48.0), 36, NewsKit.HEAVY, NIGHT).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_words(_glass, "THE DAILY TILE", Rect2(134.0, 0.0, 330.0, 50.0), 34, NewsKit.TECH, NIGHT).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_number = _words(_glass, "", Rect2(560.0, 0.0, 214.0, 50.0), 22, NewsKit.TECH, NIGHT, HORIZONTAL_ALIGNMENT_CENTER)
	_number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_older = _arrow("◀", Rect2(530.0, 4.0, 40.0, 42.0), -1)
	_newer = _arrow("▶", Rect2(764.0, 4.0, 40.0, 42.0), 1)
	_words(_glass, "受信中", Rect2(806.0, 0.0, 84.0, 50.0), 22, NewsKit.DOTS, NIGHT, HORIZONTAL_ALIGNMENT_RIGHT).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for k in 5:
		_block(_glass, Rect2(900.0 + k * 12.0, 34.0 - k * 5.5, 8.0, 5.0 + k * 5.5), Color(NIGHT, 1.0 if k < 3 else 0.3))


func _arrow(text: String, box: Rect2, by: int) -> Button:
	var button := Button.new()
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.position = box.position
	button.size = box.size
	button.tooltip_text = "Older" if by < 0 else "Newer"
	button.pressed.connect(_step.bind(by))
	button.draw.connect(func() -> void:
		var c := box.size / 2.0
		button.draw_colored_polygon(PackedVector2Array([c + Vector2(9.0 * by, 0.0), c + Vector2(-7.0 * by, -11.0), c + Vector2(-7.0 * by, 11.0)]), Color.WHITE if button.is_hovered() else NIGHT))
	_glass.add_child(button)
	return button


## Down the left: the five pages.
func _build_tabs() -> void:
	for i in TAGS.size():
		var tab := Button.new()
		tab.name = "Tab%d" % (i + 1)
		tab.focus_mode = Control.FOCUS_NONE
		tab.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tab.position = Vector2(0.0, 58.0 + i * 98.0)
		tab.size = Vector2(118.0, 92.0)
		tab.pressed.connect(show_page.bind(i))
		_glass.add_child(tab)
		_tabs.append(tab)
		var kanji := _words(tab, TAGS[i][0], Rect2(6.0, 12.0, 108.0, 44.0), 34, NewsKit.HEAVY, PALE, HORIZONTAL_ALIGNMENT_CENTER)
		kanji.name = "Kanji"
		var latin := _words(tab, TAGS[i][1], Rect2(6.0, 60.0, 108.0, 20.0), 15, NewsKit.TECH, PALE, HORIZONTAL_ALIGNMENT_CENTER)
		latin.name = "Latin"


func _mark_tabs() -> void:
	for i in _tabs.size():
		var on := i == page
		var color := AMBER if i == REEL else TEAL
		var style := StyleBoxFlat.new()
		style.bg_color = color if on else Color(color, 0.07)
		style.border_width_left = 5
		style.border_color = color if on else Color(color, 0.35)
		var hover := style.duplicate() as StyleBoxFlat
		hover.bg_color = color if on else Color(color, 0.2)
		for state: String in ["normal", "pressed", "hover_pressed"]:
			_tabs[i].add_theme_stylebox_override(state, style)
		_tabs[i].add_theme_stylebox_override("hover", hover)
		for part: String in ["Kanji", "Latin"]:
			(_tabs[i].get_node(part) as Label).add_theme_color_override("font_color", NIGHT if on else color)


## Along the bottom: what the ceiling's doing and yesterday's mistakes going
## by, and the keys.
func _build_foot() -> void:
	var strip := Control.new()
	strip.position = Vector2(134.0, 552.0)
	strip.size = Vector2(500.0, 34.0)
	strip.clip_contents = true
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_block(_glass, Rect2(134.0, 550.0, 826.0, 1.0), Color(TEAL, 0.4))
	_glass.add_child(strip)
	_ticker = Label.new()
	_ticker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ticker.add_theme_font_override("font", load(FONTS % NewsKit.TEXT))
	_ticker.add_theme_font_size_override("font_size", 18)
	_ticker.add_theme_color_override("font_color", AMBER)
	_ticker.position = Vector2(20.0, 4.0)
	strip.add_child(_ticker)
	_hint = _words(_glass, "", Rect2(646.0, 555.0, 314.0, 28.0), 15, NewsKit.TECH, DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


# --- Pages --------------------------------------------------------------------------

## Puts a page on the screen: whichever `which` of TAGS it is.
func show_page(which: int, quiet := false) -> void:
	if which != page:
		_broke = false
	page = which
	overset.clear()
	for old in _page.get_children():
		_page.remove_child(old)
		old.queue_free()
	reel = null
	_voice.stop()
	_mark_tabs()
	var edition := NewsDesk.edition(int(numbers[at]))
	_number.text = "No. %d" % int(edition["no"])
	_older.visible = at > 0
	_newer.visible = at < numbers.size() - 1
	_ticker.text = "%s    ///    CORRECTION: %s" % [NewsStories.DRIPS[int(edition["drip"])], NewsStories.CORRECTIONS[int(edition["correction"])]]
	_ticker.reset_size()
	var locked := is_locked()
	match page:
		TOP:
			_set_top(edition, locked)
		REEL:
			_set_reel(edition)
		_ when locked:
			_set_lock()
		BLOCK:
			_set_block(edition)
		SERIAL:
			_set_serial(edition)
		NOTICES:
			_set_notices(edition)
	_hint.text = ("[A D] DAY   " if numbers.size() > 1 else "") + "[W S] PAGE   " + ("[E] PAY" if locked and not on_board else "[E] PUT AWAY")
	if not quiet and _page.is_inside_tree() and Time.get_ticks_msec() - _opened_at > 50:
		_play("tile_page_%d" % randi_range(1, 3)) if not _sound.playing or _sound.stream.resource_path != SOUND % "tile_pay" else null


## The lead: its picture, its words, and its kanji down the side.
func _set_top(edition: Dictionary, locked: bool) -> void:
	var lead := NewsStories.find(edition["stories"][0])
	var side := PAGE.size.x - 96.0
	_screened(lead["art"], Rect2(0.0, 0.0, 372.0, 279.0), HOT)
	_block(_page, Rect2(side, 0.0, 96.0, PAGE.size.y), Color(HOT, 0.1))
	_upright(lead["kanji"], Rect2(side, 10.0, 96.0, 400.0), 88, HOT)
	_words(_page, "速報", Rect2(side, PAGE.size.y - 44.0, 96.0, 34.0), 26, NewsKit.DOTS, HOT, HORIZONTAL_ALIGNMENT_CENTER)
	var x := 392.0
	var width := side - x - 16.0
	_words(_page, "TODAY'S LEAD" if at == numbers.size() - 1 else "BACK NUMBER", Rect2(x, -2.0, width, 22.0), 16, NewsKit.TECH, AMBER)
	_words(_page, lead["head"], Rect2(x, 22.0, width, 257.0), 46, NewsKit.TECH, PALE).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_block(_page, Rect2(0.0, 294.0, side - 16.0, 2.0), TEAL)
	var tall := PAGE.size.y - 306.0
	if locked:
		tall -= 48.0
		var bar := Rect2(0.0, PAGE.size.y - 40.0, side - 16.0, 40.0)
		_block(_page, bar, AMBER if not _broke else HOT)
		var ask := "THE REST: TWO KIN IN THE SLOT.  [E]"
		if on_board:
			ask = "THE REST IS ON A TILE. ASK AT THE COUNTER."
		elif _broke:
			ask = "TWO KIN. YOU HAVEN'T GOT TWO KIN."
		_words(_page, "続きは二金", bar.grow_individual(-12.0, 0.0, 0.0, 0.0), 26, NewsKit.HEAVY, NIGHT).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_words(_page, ask, bar.grow_individual(0.0, 0.0, -12.0, 0.0), 21, NewsKit.TECH, NIGHT, HORIZONTAL_ALIGNMENT_RIGHT).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if not on_board:
			_press(bar)
	_words(_page, lead["text"], Rect2(0.0, 306.0, side - 16.0, tall), 24, NewsKit.TEXT, PALE)


## Three more stories, one under another.
func _set_block(edition: Dictionary) -> void:
	var tall := (PAGE.size.y - 20.0) / 3.0
	for i in 3:
		var story := NewsStories.find(edition["stories"][i + 1])
		var box := Rect2(0.0, i * (tall + 10.0), PAGE.size.x, tall)
		_block(_page, box, Color(TEAL, 0.05))
		_block(_page, Rect2(box.position, Vector2(3.0, tall)), TEAL)
		var picture := Rect2(box.position + Vector2(12.0, 10.0), Vector2((tall - 20.0) * 4.0 / 3.0, tall - 20.0))
		_screened(story["art"], picture, TEAL)
		_block(_page, Rect2(box.end.x - 52.0, box.position.y, 52.0, tall), Color(TEAL, 0.1))
		_upright(story["kanji"], Rect2(box.end.x - 52.0, box.position.y + 6.0, 52.0, tall - 12.0), 40, TEAL)
		var x := picture.end.x + 16.0
		var width := box.end.x - 64.0 - x
		var head := _words(_page, story["head"], Rect2(x, box.position.y + 6.0, width, 34.0), 26, NewsKit.TECH, AMBER)
		var used := head.get_line_height() + 6.0
		_words(_page, story["text"], Rect2(x, box.position.y + 6.0 + used, width, tall - used - 10.0), 20, NewsKit.TEXT, PALE)


## 連載: the serial. It comes in pencil, so it's shown as it came.
func _set_serial(edition: Dictionary) -> void:
	var part := int(edition["serial"])
	_block(_page, Rect2(0.0, 0.0, 104.0, PAGE.size.y), Color(HOT, 0.12))
	_upright("連載小説", Rect2(0.0, 16.0, 104.0, 360.0), 78, HOT, NewsKit.BRUSH)
	_words(_page, NewsStories.SERIAL_TITLE, Rect2(128.0, 0.0, PAGE.size.x - 128.0, 46.0), 34, NewsKit.TECH, AMBER)
	_words(_page, "PART %d OF %d" % [part + 1, NewsStories.SERIAL.size()] if part >= 0 else "ENDED", Rect2(128.0, 48.0, 300.0, 22.0), 17, NewsKit.TECH, DIM)
	for k in NewsStories.SERIAL.size():
		_block(_page, Rect2(128.0 + k * 86.0, 78.0, 78.0, 6.0), HOT if k <= part or part < 0 else Color(HOT, 0.2))
	_words(_page, NewsStories.SERIAL[part] if part >= 0 else NewsStories.SERIAL_OVER, Rect2(128.0, 108.0, PAGE.size.x - 150.0, 330.0), 38, NewsKit.TEXT, PALE)
	_words(_page, "Scanned from one sheet, in pencil, left under the shutter. Sender unknown. Original damp.", Rect2(128.0, PAGE.size.y - 30.0, PAGE.size.x - 128.0, 24.0), 16, NewsKit.TEXT, DIM)


## 広告: notices, and 川柳, a verse that's meant to be funny.
func _set_notices(edition: Dictionary) -> void:
	var gap := 12.0
	var each := Vector2((PAGE.size.x - gap) / 2.0, 146.0)
	for i in (edition["notices"] as Array).size():
		var box := Rect2(Vector2(i % 2 * (each.x + gap), i / 2 * (each.y + gap)), each)
		var color: Color = [TEAL, AMBER, HOT, TEAL][i]
		_block(_page, box, Color(color, 0.07))
		_frame(_page, box, Color(color, 0.7))
		_block(_page, Rect2(box.position, Vector2(26.0, 26.0)), color)
		_words(_page, "広", Rect2(box.position, Vector2(26.0, 26.0)), 18, NewsKit.HEAVY, NIGHT, HORIZONTAL_ALIGNMENT_CENTER)
		_words(_page, NewsStories.NOTICES[edition["notices"][i]]["text"], box.grow_individual(-38.0, -10.0, -14.0, -10.0), 21, NewsKit.TEXT, PALE).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var top := each.y * 2.0 + gap * 2.0 + 10.0
	_upright("川柳", Rect2(0.0, top, 72.0, PAGE.size.y - top), 60, HOT, NewsKit.BRUSH)
	_words(_page, "FROM OUR READERS", Rect2(96.0, top, 400.0, 20.0), 15, NewsKit.TECH, DIM)
	_words(_page, NewsStories.VERSES[int(edition["verse"])], Rect2(96.0, top + 22.0, PAGE.size.x - 96.0, PAGE.size.y - top - 22.0), 27, NewsKit.TEXT, AMBER)


## 官報: the Administration's. It comes with the signal, paid for or not.
func _set_reel(edition: Dictionary) -> void:
	var box := Rect2(0.0, 0.0, 768.0, 432.0)
	box.position.x = (PAGE.size.x - box.size.x) / 2.0
	reel = NewsReel.new()
	reel.scale = box.size / NewsReel.SIZE
	reel.position = box.position
	reel.spoken.connect(func(clip: AudioStream) -> void:
		_voice.stream = clip
		_voice.play())
	_page.add_child(reel)
	reel.start(edition)
	_frame(_page, box.grow(3.0), AMBER, 2.0)
	_words(_page, "OFFICIAL BROADCAST. CANNOT BE REMOVED.  This part isn't ours. We only sell the glass. (Fude)", Rect2(box.position.x, 446.0, box.size.x, 26.0), 18, NewsKit.TEXT, DIM, HORIZONTAL_ALIGNMENT_CENTER)


## 続きは二金: the rest is two Kin.
func _set_lock() -> void:
	var color := HOT if _broke else AMBER
	var middle := PAGE.size.x / 2.0
	for k in 26:
		# Lines of it, but you can't read them.
		_block(_page, Rect2(20.0, 12.0 + k * 18.0, 300.0 + (k * 97) % 460, 7.0), Color(TEAL, 0.09))
	var box := Rect2(middle - 290.0, 74.0, 580.0, 300.0)
	_block(_page, box, NIGHT)
	_frame(_page, box, color, 2.0)
	_words(_page, "続きは二金", Rect2(box.position + Vector2(0.0, 26.0), Vector2(box.size.x, 100.0)), 76, NewsKit.HEAVY, color, HORIZONTAL_ALIGNMENT_CENTER)
	var head := "THE REST IS TWO KIN"
	var line := "Put them in the slot. The rest of today's comes down the wire, and it's yours to keep."
	if on_board:
		line = "This one's only the board. You'll want a tile of your own. Ask at the counter."
	elif _broke:
		head = "THAT ISN'T TWO KIN"
		line = "It weighs them. Come back with two, or read the front again. It hasn't changed."
	_words(_page, head, Rect2(box.position + Vector2(20.0, 140.0), Vector2(box.size.x - 40.0, 44.0)), 34, NewsKit.TECH, PALE, HORIZONTAL_ALIGNMENT_CENTER)
	_words(_page, line, Rect2(box.position + Vector2(40.0, 190.0), Vector2(box.size.x - 80.0, 56.0)), 20, NewsKit.TEXT, DIM, HORIZONTAL_ALIGNMENT_CENTER)
	if not on_board:
		var bar := Rect2(middle - 120.0, box.end.y - 52.0, 240.0, 38.0)
		_block(_page, bar, color)
		_words(_page, "[E]  PAY 2 KIN", bar, 22, NewsKit.TECH, NIGHT, HORIZONTAL_ALIGNMENT_CENTER).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_press(bar)


# --- Pieces --------------------------------------------------------------------------

## Somewhere to click to pay.
func _press(box: Rect2) -> void:
	var button := Button.new()
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.position = box.position
	button.size = box.size
	button.pressed.connect(pay)
	_page.add_child(button)


## A story's picture, with its corners marked.
func _screened(art: String, box: Rect2, color: Color) -> void:
	_picture(_page, load(CUT % art), box)
	var arm := box.size.y * 0.12
	for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]:
		var at_corner := box.position + box.size * corner - Vector2(3.0, 3.0) * corner
		_block(_page, Rect2(at_corner - Vector2((arm - 3.0) * corner.x, 0.0), Vector2(arm, 3.0)), color)
		_block(_page, Rect2(at_corner - Vector2(0.0, (arm - 3.0) * corner.y), Vector2(3.0, arm)), color)


## Words in a box, set smaller until they fit it.
func _words(parent: Control, text: String, box: Rect2, size: int, face: String, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = align
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("line_spacing", -1)
	label.add_theme_font_override("font", load(FONTS % face))
	parent.add_child(label)
	label.position = box.position
	label.size = box.size
	while true:
		label.add_theme_font_size_override("font_size", size)
		if label.get_line_count() * label.get_line_height() <= box.size.y + 6.0:
			break
		if size <= SMALLEST:
			overset.append(text)
			break
		size -= 1
	label.size = box.size
	return label


## Characters one under another, centred in a box, as big as fits up to `size`.
func _upright(text: String, box: Rect2, size: int, color: Color, face := NewsKit.HEAVY) -> void:
	var font: Font = load(FONTS % face)
	size = mini(size, int(box.size.y / text.length() / 1.06))
	var step := size * 1.06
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
		_page.add_child(letter)
		var tall := font.get_height(size)
		letter.size = Vector2(box.size.x, tall)
		letter.position = Vector2(box.position.x, top + step * (i + 0.5) - tall / 2.0)


func _picture(parent: Control, texture: Texture2D, box: Rect2) -> void:
	var picture := TextureRect.new()
	picture.texture = texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.position = box.position
	picture.size = box.size
	parent.add_child(picture)


func _block(parent: Control, box: Rect2, color: Color) -> void:
	var block := ColorRect.new()
	block.color = color
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.position = box.position
	block.size = box.size
	parent.add_child(block)


func _frame(parent: Control, box: Rect2, color: Color, thick := 1.0) -> void:
	var border := ReferenceRect.new()
	border.editor_only = false
	border.border_color = color
	border.border_width = thick
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	border.position = box.position
	border.size = box.size
	parent.add_child(border)
