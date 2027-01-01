class_name OpeningHandsetScreen
extends Control
## What's on the handset's screen (OpeningHandset): a call on a civic-issue
## digi-device. The House's sun along the top, whoever's calling as the line
## can manage them, what it's costing, and a reminder of who else is on.

const SIZE := Vector2(408, 648)
const INK := Color(0.45, 1.0, 0.86)
const DIM := Color(0.16, 0.42, 0.37)
const BACK := Color(0.012, 0.045, 0.042)
const GOLD := Color(1.0, 0.72, 0.28)
const CRIMSON := Color(0.5, 0.03, 0.035)
const NOTICE := "THIS LINE IS HEARD.   SPEAK WELL OF THE HOUSE.   CALLS ARE TAKEN OUT OF WAGES.   "
## Two people sat close together, a row at a time: '#' is lit, '+' half.
const FACES: Array[String] = [
	"........................",
	"......####..............",
	"....########....####....",
	"...####++####.########..",
	"...##++++++##.########..",
	"..###+.++.+###.++++++#..",
	"..###++++++###+.++.++...",
	"..###++..++##.++++++++..",
	"..####++++###.+######+..",
	"...###.++.##...+#..#+...",
	"...##..++..##...+##+....",
	".....++++++......++.....",
	"...+##++++##+..+#++#+...",
	"..+####++####++######+..",
	".+##################+##+",
	".#######+####+#########+",
]

var ringing := true
var loud := 0.0
var time := 0.0
## Seconds since it was answered.
var open := 0.0


func _init() -> void:
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), BACK)
	for k in 17:
		draw_line(Vector2(k * 25.5, 64), Vector2(k * 25.5, SIZE.y), Color(DIM, 0.10), 1.0)
	_header()
	_portrait(Rect2(24, 84, 360, 262))
	_who()
	if ringing:
		_answer()
	else:
		_wave(Rect2(24, 462, 360, 82))
	_footer()


func _header() -> void:
	draw_rect(Rect2(0, 0, SIZE.x, 64), CRIMSON)
	draw_rect(Rect2(0, 60, SIZE.x, 4), GOLD)
	sun(self, Vector2(36, 31), 22.0, GOLD)
	_words("CIVIC DIGI", Vector2(70, 29), 22, GOLD, 900, 2)
	_words("ZONE I-22", Vector2(71, 49), 13, Color(GOLD, 0.75), 600, 2)
	# One bar, and it's trying.
	for k in 5:
		var high := 8.0 + k * 6.0
		draw_rect(Rect2(310 + k * 15, 46 - high, 10, high), GOLD if k < (2 if fmod(time, 1.9) < 1.5 else 1) else Color(GOLD, 0.22))


## House Takahashi's sun, as it is on the banners (RideStreet.CLOTH).
static func sun(on: CanvasItem, at: Vector2, r: float, color: Color) -> void:
	for k in 12:
		var out := Vector2.from_angle(TAU * k / 12.0)
		var side := out.orthogonal()
		on.draw_colored_polygon(PackedVector2Array([at + out * r * 0.38 - side * r * 0.05, at + out * r * 0.8 - side * r * 0.19, at + out * r, at + out * r * 0.8 + side * r * 0.19, at + out * r * 0.38 + side * r * 0.05]), color)
	on.draw_circle(at, r * 0.27, color)


func _portrait(box: Rect2) -> void:
	draw_rect(box, Color(DIM, 0.16))
	var cell := Vector2(box.size.x / 24.0, box.size.y / 16.0)
	var roll := fmod(time * 0.37, 1.0) * 19.0
	for y in FACES.size():
		# The picture tears where the line's worst.
		var torn := 0.0
		if absf(y - roll) < 1.3:
			torn = 15.0 * sin(time * 31.0 + y)
		if ringing and int(time * 11.0 + y * 3) % 7 == 0:
			continue
		for x in 24:
			var lit := FACES[y][x]
			if lit == ".":
				continue
			var shade := (0.95 if lit == "#" else 0.42) * (0.72 + 0.28 * sin(x * 12.9 + y * 78.2 + floorf(time * 9.0)))
			shade *= 0.5 if ringing else 0.82 + 0.3 * loud
			draw_rect(Rect2(box.position + Vector2(x * cell.x + torn, y * cell.y), cell - Vector2(2, 3)), Color(INK, clampf(shade, 0.0, 1.0)))
	# Corner brackets, and what it's got to say about them.
	for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var at := box.position + box.size * c
		var into := Vector2(1, 1) - c * 2.0
		draw_line(at, at + Vector2(into.x * 30, 0), INK, 4.0)
		draw_line(at, at + Vector2(0, into.y * 30), INK, 4.0)
	if int(time * 2.0) % 2 == 0:
		draw_circle(box.position + Vector2(20, 20), 6.0, Color(1.0, 0.2, 0.12))
	_words("HEARD", box.position + Vector2(33, 26), 15, Color(1.0, 0.32, 0.2), 800, 2)


func _who() -> void:
	_words("MUM & DAD", Vector2(24, 394), 41, Color(0.88, 1.0, 0.96), 900, 1)
	_words("HAPPY HEIGHTS", Vector2(25, 420), 18, INK, 700, 1)
	_words("FLOOR 15", Vector2(25, 444), 18, INK, 700, 1)
	_words("11 MISSED", Vector2(24, 444), 18, GOLD, 800, 1, 360)


func _answer() -> void:
	var on := 0.5 + 0.5 * sin(time * 9.0)
	draw_rect(Rect2(24, 466, 360, 78), Color(GOLD, 0.12 + 0.7 * on))
	draw_rect(Rect2(24, 466, 360, 78), GOLD, false, 3.0)
	_words("INCOMING", Vector2(24, 517), 32, BACK if on > 0.45 else GOLD, 900, 4, 360, HORIZONTAL_ALIGNMENT_CENTER)


func _wave(box: Rect2) -> void:
	var middle := box.get_center().y
	draw_line(Vector2(box.position.x, middle), Vector2(box.end.x, middle), Color(DIM, 0.9), 2.0)
	for k in 40:
		var near := 1.0 - absf(k - 19.5) / 22.0
		var tall := 3.0 + loud * 76.0 * near * absf(sin(time * (9.0 + (k % 7) * 1.9) + k * 2.3))
		draw_rect(Rect2(box.position.x + k * 9.0 + 1.0, middle - tall / 2.0, 6.0, tall), INK if k % 5 else GOLD)


func _footer() -> void:
	draw_line(Vector2(24, 560), Vector2(384, 560), DIM, 2.0)
	_words("%02d:%02d" % [int(open) / 60, int(open) % 60] if not ringing else "--:--", Vector2(24, 590), 25, INK, 800)
	_words("OWED  %.2f" % (4.0 + open * 0.07), Vector2(24, 590), 20, GOLD, 800, 1, 360)
	draw_rect(Rect2(0, 608, SIZE.x, 40), Color(CRIMSON, 0.75))
	var font := MenuStyle.font(700, 1)
	var wide := font.get_string_size(NOTICE, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	var from := -fmod(time * 62.0 + 40.0, wide)
	for k in 2:
		draw_string(font, Vector2(from + k * wide, 635), NOTICE, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, GOLD)


func _words(text: String, at: Vector2, big: int, color: Color, weight := 700, gap := 0, wide := -1.0, align := HORIZONTAL_ALIGNMENT_RIGHT) -> void:
	draw_string(MenuStyle.font(weight, gap), at, text, HORIZONTAL_ALIGNMENT_LEFT if wide < 0.0 else align, wide, big, color)
