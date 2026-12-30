class_name FloorPanel
extends LiftScreen
## The buttons in Lift 2: forty-eight of them, ground to 47, on worn brass.
## The floors in LiftService.STOPS light up and can be pressed; the rest are
## dark, for now.
##
## WASD or the mouse picks a button, E or a click presses it.

const COLUMNS := 8
const ROWS := 6
const STEP := Vector2(66.0, 62.0)
const DARK_LINES: Array[String] = [
	"The button goes in. Nothing else happens.",
	"No lamp. The attendant looks at her shoes.",
	"\"That floor isn't answering, I'm afraid.\"",
	"It's been wiped clean and pressed flat, that one, and it still does nothing.",
]

var _from := 0
var _at := 0
var _said := ""
var _pressed := {}
var _going := -1
var _front: LiftFront


static func open_for(player: Node, from: int, front: LiftFront) -> FloorPanel:
	var panel := FloorPanel.new()
	panel.name = "FloorPanel"
	panel._from = from
	panel._at = from
	panel._front = front
	panel._said = "\"Which floor, please?\""
	panel._start(player)
	front.part(true)
	return panel


## Presses the button for a floor.
func press(floor_number: int) -> void:
	if _going >= 0:
		return
	_at = floor_number
	_pressed[floor_number] = 0.25
	LiftKit.click(self, "relay_%d" % randi_range(1, 3), -4.0)
	if not LiftService.STOPS.has(floor_number):
		_said = DARK_LINES[(floor_number * 7) % DARK_LINES.size()]
	elif floor_number == _from:
		_said = "\"You're already on it. It does count as a visit.\""
	elif not LiftService.may_stop(floor_number):
		_said = "\"%s\"" % LiftService.STOPS[floor_number]["refused"]
	else:
		_going = floor_number
		_said = "\"Going %s. Mind the doors, please.\"" % ("up" if floor_number > _from else "down")
		LiftKit.click(self, "bell", -4.0)
		get_tree().create_timer(0.75).timeout.connect(close)


func _work(delta: float) -> void:
	for key: int in _pressed.keys():
		_pressed[key] -= delta
		if _pressed[key] <= 0.0:
			_pressed.erase(key)


func _closed() -> void:
	if is_instance_valid(_front):
		_front.part(false)
	if _going >= 0:
		LiftService.ride(_player, _from, _going)


func _press(key: Key, at: Vector2) -> void:
	match key:
		KEY_NONE:
			var hit := _under(at)
			if hit >= 0:
				press(hit)
		KEY_W, KEY_UP:
			_move(COLUMNS)
		KEY_S, KEY_DOWN:
			_move(-COLUMNS)
		KEY_A, KEY_LEFT:
			_move(-1)
		KEY_D, KEY_RIGHT:
			_move(1)
		KEY_E, KEY_ENTER, KEY_SPACE, KEY_KP_ENTER:
			press(_at)


func _move(by: int) -> void:
	if _at + by >= 0 and _at + by < COLUMNS * ROWS:
		_at += by


## Ground's at the bottom left, as it should be.
func _button(floor_number: int) -> Vector2:
	var corner := Vector2((_panel.size.x - (COLUMNS - 1) * STEP.x) / 2.0, _panel.size.y / 2.0 + 152.0)
	return corner + Vector2((floor_number % COLUMNS) * STEP.x, -(floor_number / COLUMNS) * STEP.y)


func _under(at: Vector2) -> int:
	for i in COLUMNS * ROWS:
		if _button(i).distance_to(at) < 25.0:
			return i
	return -1


func _draw_on(canvas: Control, view: Vector2) -> void:
	var rect := Rect2(view.x / 2.0 - 322.0, view.y / 2.0 - 300.0, 644.0, 596.0)
	_plate(canvas, view, rect, 0.55)
	_name(canvas, rect.position + Vector2(40.0, 20.0), "2号機", "LIFT 2", 250.0)
	_kanji(canvas, "上へ参ります", rect.position + Vector2(430.0, 53.0), 24, LIT if _going > _from else Color(CREAM, 0.35))
	# Brass, rubbed bright in the middle.
	var brass := Rect2(rect.position + Vector2(30.0, 82.0), Vector2(rect.size.x - 60.0, 416.0))
	canvas.draw_colored_polygon(FoundryArt.chamfered(brass, 10.0), BRASS_DARK)
	canvas.draw_colored_polygon(FoundryArt.chamfered(brass.grow(-3.0), 9.0), Color(0.6, 0.42, 0.19))
	FoundryArt.gradient(canvas, Rect2(brass.position + Vector2(3.0, 12.0), Vector2(brass.size.x - 6.0, brass.size.y * 0.5)), Color(0.86, 0.65, 0.34, 0.75), Color(0.86, 0.65, 0.34, 0.0))
	for i in 34:
		var y := brass.position.y + 10.0 + i * 12.0
		canvas.draw_line(Vector2(brass.position.x + 10.0, y), Vector2(brass.end.x - 10.0, y + sin(i * 2.3) * 2.0), Color(1.0, 0.9, 0.7, 0.035), 1.0)
	var hover := _under(mouse())
	for i in COLUMNS * ROWS:
		_draw_button(canvas, i, i == hover)
	var words := MenuStyle.font(600)
	var name_of: String = LiftService.STOPS[_at]["name"] if LiftService.STOPS.has(_at) else "Floor %d" % _at
	FoundryArt.write(canvas, MenuStyle.font(800, 1), Vector2(brass.position.x, brass.end.y + 24.0), name_of.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, 150.0, 14, LIT if LiftService.STOPS.has(_at) else Color(CREAM, 0.6))
	canvas.draw_multiline_string(words, Vector2(brass.position.x + 158.0, brass.end.y + 23.0), _said, HORIZONTAL_ALIGNMENT_LEFT, brass.size.x - 160.0, 14, 2, CREAM)
	_hints(canvas, rect, [["WASD", "CHOOSE"], ["E", "PRESS"], ["ESC", "STEP OUT"]])


func _draw_button(canvas: Control, i: int, hover: bool) -> void:
	var at := _button(i)
	var stop: bool = LiftService.STOPS.has(i)
	var open := stop and LiftService.may_stop(i)
	var down := _pressed.has(i) or i == _going
	var r := 21.0
	canvas.draw_circle(at + Vector2(2.0, 3.0), r + 4.0, Color(0.0, 0.0, 0.0, 0.35), true, -1.0, true)
	canvas.draw_circle(at, r + 4.0, BRASS_DARK, true, -1.0, true)
	canvas.draw_arc(at, r + 3.0, PI, TAU, 24, Color(1.0, 0.88, 0.6, 0.55), 1.5, true)
	var face := Color(0.93, 0.87, 0.7) if stop else Color(0.42, 0.38, 0.31)
	if open:
		face = face.lerp(LIT, 0.35 + 0.5 * float(down))
		FoundryArt.halo(canvas, at, r, LIT, 0.55 + 0.7 * float(down))
	canvas.draw_circle(at, r - (1.5 if down else 0.0), face, true, -1.0, true)
	canvas.draw_arc(at, r - 3.0, 0.2, PI - 0.2, 20, Color(0.0, 0.0, 0.0, 0.16), 2.0, true)
	FoundryArt.centred(canvas, at + Vector2(0.0, 7.0), "G" if i == 0 else str(i), 19, INK if stop else Color(0.16, 0.13, 0.1))
	if stop and not open:
		canvas.draw_line(at + Vector2(-12.0, 13.0), at + Vector2(12.0, 13.0), VERMILION, 3.0)
	if i == _from:
		canvas.draw_circle(at + Vector2(0.0, -r - 9.0), 3.5, JADE, true, -1.0, true)
	if i == _at or hover:
		canvas.draw_arc(at, r + 8.0, 0.0, TAU, 40, Color(LIT if i == _at else CREAM, 1.0 if i == _at else 0.5), 2.0, true)
