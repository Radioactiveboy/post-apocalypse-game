class_name NewsReel
extends Control
## The Zone I-22 Administration's newsreel: its seal and fanfare, the
## presenter, what really happened (NewsBulletins), and a test card till it
## comes round again. Drawn at SIZE, to be shown on the televisions at the
## Kawaraban (NewsTv) or on the tile's own screen (NewsReader).
##
## It plays by itself. Whoever shows it says what to play it for with
## start(), and reads each item aloud when `spoken` says so.

## An item's starting: here's its clip.
signal spoken(clip: AudioStream)

const SIZE := Vector2(512.0, 288.0)
const GOLD := Color(0.84, 0.67, 0.35)
const NAVY := Color(0.03, 0.08, 0.15)
const PALE := Color(0.86, 0.92, 0.95)
## Seconds of seal before the opening's words, and of test card at the end.
const FANFARE := 2.9
const CARD := 9.0
## Between one item and the next.
const GAP := 0.7
const WIPE := 0.35
## He says who he is in one showing of the bulletin out of this many.
const HELLOS := 3
## The presenter in presenter.jpg: shut, half, open, blink, round.
const BLINK := 3

var items: Array[Dictionary] = []
var at := 0
var time := 0.0

var _length := 0.0
var _number := -1
var _edition := {}
var _showing := 0
## Kept hold of, or it's gone again before it's drawn.
var _picture: Texture2D
var _sheet: Texture2D = load("res://assets/news/reel/presenter.jpg")
var _seal: Texture2D = load("res://assets/news/reel/seal.png")
var _bold: Font = load(NewsKit.FONTS % NewsKit.TECH)
var _plain: Font = load(NewsKit.FONTS % NewsKit.TEXT)
var _heavy: Font = load(NewsKit.FONTS % NewsKit.HEAVY)


func _init() -> void:
	custom_minimum_size = SIZE
	size = SIZE
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Plays the bulletin that goes with `edition`, from the top if it's a new one.
func start(edition: Dictionary) -> void:
	if edition.is_empty() or int(edition["no"]) == _number:
		return
	_number = int(edition["no"])
	_edition = edition
	_showing = 0
	_begin(0)


## On by `delta` seconds, and round to the start after the test card.
func advance(delta: float) -> void:
	if items.is_empty():
		return
	time += delta
	if time >= _length:
		_begin((at + 1) % (items.size() + 1))
	queue_redraw()


## True while it's only the test card.
func is_card() -> bool:
	return at >= items.size()


func _begin(index: int) -> void:
	if index == 0:
		items = NewsBulletins.bulletin(_edition, (_number + _showing) % HELLOS == 0)
		_showing += 1
	at = index
	time = 0.0
	if is_card():
		_length = CARD
		return
	var clip := load(NewsBulletins.clip(items[at]["id"])) as AudioStream
	_length = clip.get_length() + GAP
	_picture = load(NewsReader.CUT % items[at]["art"]) if items[at].has("art") else null
	spoken.emit(clip)


func _draw() -> void:
	if items.is_empty():
		return
	draw_rect(Rect2(Vector2.ZERO, SIZE), NAVY)
	if is_card():
		_draw_card()
		return
	var item := items[at]
	if at == 0 and time < FANFARE:
		_draw_seal()
		return
	if item.has("art"):
		_draw_item(item)
	else:
		_draw_presenter(item)
	_draw_caption(item)
	# In from the left behind a gold bar.
	var shown := time if at > 0 else time - FANFARE
	if shown < WIPE:
		var x := SIZE.x * shown / WIPE
		draw_rect(Rect2(x, 0.0, SIZE.x - x, SIZE.y), NAVY)
		draw_rect(Rect2(x - 5.0, 0.0, 5.0, SIZE.y), GOLD)


func _draw_seal() -> void:
	var middle := Vector2(SIZE.x / 2.0, 112.0)
	for k in 24:
		# Rays, turning.
		var a := TAU * k / 24.0 + time * 0.12
		draw_colored_polygon(PackedVector2Array([middle, middle + Vector2.from_angle(a) * 420.0, middle + Vector2.from_angle(a + TAU / 48.0) * 420.0]), Color(GOLD, 0.09))
	var across := 132.0 * (1.0 + 0.5 * exp(-time * 5.0))
	draw_texture_rect(_seal, Rect2(middle - Vector2.ONE * across / 2.0, Vector2.ONE * across), false)
	var fade := smoothstep(0.5, 1.1, time)
	_line("ZONE I-22 ADMINISTRATION", 222.0, 27, Color(PALE, fade), _bold)
	_line("NEWSREEL", 252.0, 20, Color(GOLD, smoothstep(0.9, 1.4, time)), _bold)
	_line("第廿二区管理局・官報", 275.0, 15, Color(GOLD, smoothstep(1.1, 1.6, time)), _heavy)


func _draw_presenter(item: Dictionary) -> void:
	# As wide as the words are loud, and now and then round.
	var moves: String = NewsTiming.CLIPS[item["id"]]["mouth"]
	var beat := int(time * NewsTiming.RATE)
	var wide := int(moves[beat]) if beat < moves.length() else 0
	var frame := [0, 1, 4 if beat % 3 == 0 else 1, 2][wide] as int
	if wide < 2 and fmod(time, 3.7) < 0.15:
		frame = BLINK
	var cell := Vector2(_sheet.get_width() / 3.0, _sheet.get_height() / 2.0)
	draw_texture_rect_region(_sheet, Rect2(Vector2.ZERO, SIZE), Rect2(Vector2(frame % 3, frame / 3) * cell, cell))
	draw_rect(Rect2(300.0, 188.0, 196.0, 22.0), Color(NAVY, 0.85))
	draw_rect(Rect2(300.0, 188.0, 4.0, 22.0), GOLD)
	draw_string(_bold, Vector2(312.0, 205.0), NewsBulletins.PRESENTER, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, PALE)


func _draw_item(item: Dictionary) -> void:
	# The Tile's own picture, straightened out and made official.
	var grow := 1.0 + 0.035 * time / _length
	var box := Rect2(0.0, 0.0, 296.0, 222.0)
	draw_texture_rect(_picture, Rect2(box.get_center() - box.size * grow / 2.0, box.size * grow), false, Color(0.75, 0.62, 1.1))
	draw_rect(Rect2(296.0, 0.0, SIZE.x - 296.0, 222.0), NAVY)
	draw_rect(Rect2(296.0, 0.0, 3.0, 222.0), GOLD)
	var kanji: String = item["kanji"]
	var big := minf(66.0, 190.0 / kanji.length())
	for i in kanji.length():
		var wide := _heavy.get_string_size(kanji[i], HORIZONTAL_ALIGNMENT_LEFT, -1, int(big)).x
		draw_string(_heavy, Vector2(462.0 - wide / 2.0, 14.0 + big * (i + 0.86)), kanji[i], HORIZONTAL_ALIGNMENT_LEFT, -1, int(big), Color(GOLD, smoothstep(0.1, 0.4, time - i * 0.12)))
	draw_texture_rect(_seal, Rect2(312.0, 16.0, 44.0, 44.0), false)
	draw_multiline_string(_bold, Vector2(312.0, 88.0), item["head"], HORIZONTAL_ALIGNMENT_LEFT, 112.0, 20, -1, PALE)


## What's being said, along the bottom.
func _draw_caption(item: Dictionary) -> void:
	draw_rect(Rect2(0.0, 222.0, SIZE.x, 66.0), Color(0.012, 0.03, 0.06, 0.94))
	draw_rect(Rect2(0.0, 222.0, SIZE.x, 2.0), GOLD)
	# One sentence at a time, as it's said.
	var words: String = item["say"]
	var parts := words.replace("? ", "?|").replace(". ", ".|").split("|")
	var starts: Array = NewsTiming.CLIPS[item["id"]]["starts"]
	var shown := parts[0]
	for i in parts.size():
		if time >= starts[i] - 0.15:
			shown = parts[i]
	var size_px := 19
	while size_px > 12 and _plain.get_multiline_string_size(shown, HORIZONTAL_ALIGNMENT_CENTER, SIZE.x - 32.0, size_px).y > 50.0:
		size_px -= 1
	var tall := _plain.get_multiline_string_size(shown, HORIZONTAL_ALIGNMENT_CENTER, SIZE.x - 32.0, size_px).y
	draw_multiline_string(_plain, Vector2(16.0, 256.0 - tall / 2.0 + _plain.get_ascent(size_px)), shown, HORIZONTAL_ALIGNMENT_CENTER, SIZE.x - 32.0, size_px, -1, PALE)


func _draw_card() -> void:
	var bars: Array[Color] = [Color(0.55, 0.56, 0.55), Color(0.5, 0.45, 0.14), Color(0.13, 0.46, 0.45), Color(0.14, 0.4, 0.17), Color(0.44, 0.14, 0.4), Color(0.5, 0.12, 0.09), Color(0.1, 0.13, 0.42)]
	for i in bars.size():
		draw_rect(Rect2(i * SIZE.x / bars.size(), 0.0, SIZE.x / bars.size() + 1.0, 200.0), bars[i])
	draw_rect(Rect2(116.0, 48.0, 280.0, 104.0), NAVY)
	draw_texture_rect(_seal, Rect2(128.0, 62.0, 76.0, 76.0), false)
	draw_string(_bold, Vector2(218.0, 92.0), "PLEASE REMAIN", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, PALE)
	draw_string(_bold, Vector2(218.0, 116.0), "WHERE YOU ARE", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, PALE)
	draw_string(_heavy, Vector2(218.0, 140.0), "そのまま待機", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GOLD)
	_line("The truth resumes in %d" % ceili(_length - time), 250.0, 22, GOLD, _bold)


func _line(text: String, y: float, size_px: int, color: Color, font: Font) -> void:
	draw_string(font, Vector2(0.0, y), text, HORIZONTAL_ALIGNMENT_CENTER, SIZE.x, size_px, color)
