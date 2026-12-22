class_name LabourCard
extends Control
## The player's Dagbore labour card, as the terminal prints it: photograph,
## number, line, the badge and a bar code, on a stamped bronze-edged plate.

const SIZE := Vector2(540.0, 316.0)
const CHAMFER := 18.0

var portrait: Texture2D
var number := ""
var line := {}
## How much of the ENROLLED stamp has landed, 0 to 1.
var stamp := 0.0:
	set(value):
		stamp = value
		queue_redraw()


func _init() -> void:
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var w := SIZE.x
	var h := SIZE.y
	var edge := _outline(Rect2(Vector2.ZERO, SIZE), CHAMFER)
	draw_colored_polygon(edge, DagboreEmblem.BRONZE)
	draw_colored_polygon(_outline(Rect2(Vector2(3, 3), SIZE - Vector2(6, 6)), CHAMFER - 2.0), Color(0.80, 0.72, 0.56))
	# Header band.
	draw_rect(Rect2(3, 24, w - 6, 50), Color(0.13, 0.10, 0.08))
	draw_rect(Rect2(3, 74, w - 6, 4), DagboreEmblem.EMBER)
	DagboreEmblem.draw_badge(self, Vector2(48, 50), 23.0)
	var bold := MenuStyle.font(900, 1)
	var plain := MenuStyle.font(600)
	_put(bold, Vector2(92, 48), "DAGBORE INDUSTRIES", 21, DagboreScreen.PAPER)
	_put(plain, Vector2(92, 66), "LABOUR CARD  ·  SECTOR 14  ·  ZONE I-22", 11, Color(0.86, 0.66, 0.40))
	# A faint badge under everything.
	DagboreEmblem.draw_badge(self, Vector2(w - 96, 196), 58.0, 0.0, Color(0.42, 0.26, 0.12, 0.13))
	# Photograph.
	var photo := Rect2(24, 96, 134, 150)
	draw_rect(photo.grow(3), Color(0.13, 0.10, 0.08))
	draw_rect(photo, Color(0.40, 0.33, 0.25))
	if portrait:
		draw_texture_rect(portrait, Rect2(photo.position + Vector2(-8, 0), Vector2(150, 150)).intersection(photo.grow(8)), false, Color(1.0, 0.90, 0.76))
	for k in 5:
		draw_line(Vector2(photo.end.x - 8, photo.position.y + 18 + k * 28), Vector2(photo.end.x, photo.position.y + 18 + k * 28), Color(0.95, 0.85, 0.66, 0.7), 1.0)
	# Particulars.
	var ink := Color(0.15, 0.10, 0.07)
	var faint := Color(0.42, 0.32, 0.22)
	var x := 180.0
	_put(plain, Vector2(x, 106), "HAND", 10, faint)
	_put(bold, Vector2(x, 134), number, 25, ink)
	_put(plain, Vector2(x, 158), "LINE", 10, faint)
	_put(bold, Vector2(x, 179), line.get("name", ""), 18, ink)
	_put(plain, Vector2(x, 203), "REPORTS TO", 10, faint)
	_put(plain, Vector2(x, 221), String(line.get("place", "")).to_upper(), 14, ink)
	_put(plain, Vector2(x + 170, 203), "GRADE", 10, faint)
	_put(plain, Vector2(x + 170, 221), "EXPENDABLE", 14, ink)
	_put(plain, Vector2(x, 243), "PROPERTY OF DAGBORE INDUSTRIES. SO IS THE CARD.", 9, faint)
	# Bar code, made from the number.
	var bars := RandomNumberGenerator.new()
	bars.seed = hash(number)
	var at := 24.0
	while at < w - 28.0:
		var wide := float(bars.randi_range(1, 4))
		draw_rect(Rect2(at, 262, wide, 30), ink)
		at += wide + bars.randi_range(2, 5)
	if stamp > 0.0:
		_draw_stamp()


func _draw_stamp() -> void:
	var t := ease(stamp, 0.3)
	draw_set_transform(Vector2(SIZE.x - 97, 134), -0.2, Vector2.ONE * lerpf(2.2, 1.0, t))
	var red := Color(0.70, 0.13, 0.07, 0.86 * t)
	draw_rect(Rect2(-88, -25, 176, 48), red, false, 4.0)
	draw_rect(Rect2(-82, -19, 164, 36), red, false, 1.5)
	var font := MenuStyle.font(900, 2)
	var width := font.get_string_size("ENROLLED", HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	draw_string(font, Vector2(-width / 2.0, 8), "ENROLLED", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, red)
	draw_set_transform(Vector2.ZERO)


func _put(font: Font, at: Vector2, text: String, size_px: int, color: Color) -> void:
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, color)


static func _outline(rect: Rect2, cut: float) -> PackedVector2Array:
	var a := rect.position
	var b := rect.end
	return PackedVector2Array([Vector2(a.x + cut, a.y), Vector2(b.x - cut, a.y), Vector2(b.x, a.y + cut), Vector2(b.x, b.y - cut), Vector2(b.x - cut, b.y), Vector2(a.x + cut, b.y), Vector2(a.x, b.y - cut), Vector2(a.x, a.y + cut)])
