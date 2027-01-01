class_name PowerBoard
extends MachineScreen
## The board in the lift motor room: the drive wants more power than there is,
## so somebody has to go without. Three feeds that can be taken for it
## (LiftPower.DEFS), each with what'll come of it, in so many words. There's no
## fourth, and nothing on it is the right one.
##
## Controls: left and right, or the mouse, over the three. Hold E, Enter or the
## mouse button to throw it: let go and it springs back. Esc walks away, for
## now.

signal thrown(feed: String)

const HOLD := 1.5
const NEEDS := 240

var _picked := 1
var _shown: Array[float] = [0.0, 1.0, 0.0]
var _held := 0.0
var _mouse_down := false
var _taken := ""
var _since := 0.0


static func open_for(by: Node) -> PowerBoard:
	if by.get_tree().get_first_node_in_group(GROUP) != null:
		return null
	var board := PowerBoard.new()
	board.name = "PowerBoard"
	by.get_tree().current_scene.add_child(board)
	board._open(by)
	return board


func _tick(delta: float) -> void:
	_glass.set_shader_parameter("heart", face.size * Vector2(0.5, 0.45))
	_glass.set_shader_parameter("phosphor", _tint(_picked).lerp(JADE, 0.55))
	for k in 3:
		_shown[k] = lerpf(_shown[k], 1.0 if k == _picked else 0.0, 1.0 - exp(-10.0 * delta))
	if _taken != "":
		_since += delta
		if _since > 5.2 and not closing:
			shut()
		return
	var pressing := not closing and (_mouse_down or Input.is_action_pressed("interact") or Input.is_action_pressed("ui_accept")) and boot >= 1.0
	var before := _held
	_held = clampf(_held + (delta if pressing else -delta * 2.6), 0.0, HOLD)
	if pressing and int(before * 7.0) != int(_held * 7.0):
		click("relay_1", -12.0, 0.7 + _held * 0.5)
		jolt(_held * 0.4)
	if _held >= HOLD:
		_throw()


func _act(what: String) -> void:
	if _taken != "":
		if what in ["yes", "no"] and _since > 1.6:
			shut()
		return
	match what:
		"left", "up":
			_pick(maxi(_picked - 1, 0))
		"right", "down":
			_pick(mini(_picked + 1, 2))
		"no":
			shut()


func _pick(k: int) -> void:
	if k == _picked:
		return
	_picked = k
	_held = 0.0
	click("relay_2", -12.0, 0.8 + 0.12 * k)


func _on_face_input(event: InputEvent) -> void:
	if closing:
		return
	if event is InputEventMouseMotion and _taken == "" and not _mouse_down:
		for k in 3:
			if _card(k).has_point(event.position):
				_pick(k)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_mouse_down = event.pressed and _card(_picked).has_point(event.position)
		if event.pressed and _taken != "" and _since > 1.6:
			shut()


func _throw() -> void:
	_taken = LiftPower.ALL[_picked]
	click("contactor", 0.0, 0.7)
	click("gear_home", -2.0, 0.6)
	jolt(1.0)
	LiftPower.take(_taken, player)
	thrown.emit(_taken)


func _tint(k: int) -> Color:
	return LiftPower.DEFS[LiftPower.ALL[k]]["color"]


func _card(k: int) -> Rect2:
	var gap := 22.0
	var wide := (face.size.x - 96.0 - gap * 2.0) / 3.0
	return Rect2(48.0 + (wide + gap) * k, 116.0 - 6.0 * _shown[k], wide, face.size.y - 262.0 + 6.0 * _shown[k])


# --- Drawing --------------------------------------------------------------------------

func _paint() -> void:
	heading("動力盤", "TAKE POWER FROM", "DRIVE 4-A HAS NO FEED  //  SOMEBODY HAS TO GO WITHOUT", [["A  D", "choose"], ["HOLD E", "throw it"], ["ESC", "walk away"]] if _taken == "" else [["E", "leave it"]])
	words_right("%d KW" % NEEDS, Vector2(face.size.x - 48.0, 74.0), _led, 34, LAMP, 0.8)
	words_right("NEEDED", Vector2(face.size.x - 150.0, 74.0), _small, 10, DIM)
	for k in 3:
		_paint_card(k)
	_paint_gauge()


func _paint_card(k: int) -> void:
	var def: Dictionary = LiftPower.DEFS[LiftPower.ALL[k]]
	var card := _card(k)
	var on := _shown[k]
	var tint := _tint(k)
	var dark := _taken != "" and k != _picked
	var dead := _taken != "" and k == _picked
	var fade := 0.3 if dark else 1.0
	plate(card, 20.0, Color(0.012, 0.024, 0.02, 0.86).lerp(Color(tint * 0.16, 0.92), on), Color(tint, (0.28 + 0.72 * on) * fade), 1.5 + on)
	if on > 0.5 and not dark:
		brackets(card.grow(7.0), 18.0, Color(tint, 0.9 * on))
	var left := card.position.x + 24.0
	var wide := card.size.x - 48.0
	var top := card.position.y
	# What it is, drawn.
	var art := Rect2(card.position + Vector2(1.5, 1.5), Vector2(card.size.x - 3.0, 142.0))
	match LiftPower.ALL[k]:
		LiftPower.HEATING:
			_draw_heating(art, tint, fade, dead)
		LiftPower.LAB:
			_draw_lab(art, tint, fade, dead)
		LiftPower.FLOOR_SIX:
			_draw_six(art, tint, fade, dead)
	face.draw_line(Vector2(card.position.x, top + 144.0), Vector2(card.end.x, top + 144.0), Color(tint, 0.4 * fade), 1.0)
	words_right(def["kanji"], Vector2(card.end.x - 20.0, top + 38.0), _sign, 26, Color(tint, 0.9 * fade))
	words(String(def["title"]).to_upper(), Vector2(left, top + 176.0), _bold, 19, Color(PALE, fade), 0.5 * on)
	if dead:
		passage(def["after"], Vector2(left, top + 200.0), wide, 15, PALE)
		words("IT'S DONE", Vector2(left, card.end.y - 24.0), _bold, 17, tint, 0.8)
		return
	# The warning, as plain as it can be put.
	var say: String = def["warning"]
	var box := Rect2(left - 8.0, top + 192.0, wide + 16.0, 108.0)
	var beat := 0.75 + 0.25 * sin(clock * 4.4)
	plate(box, 10.0, Color(ALARM, 0.05 + 0.1 * on * beat), Color(ALARM, (0.3 + 0.6 * on * beat) * fade), 1.5)
	warning(box.position + Vector2(24.0, 44.0), 26.0, Color(ALARM, fade))
	passage(say, box.position + Vector2(50.0, 13.0), box.size.x - 62.0, 15, Color(1.0, 0.86, 0.8, fade))
	passage(def["sum"], Vector2(left, top + 312.0), wide, 12, Color(DIM.lightened(0.15), fade))
	# What it'll weigh, and the switch.
	var y := card.end.y - 62.0
	words("ON YOUR CONSCIENCE", Vector2(left, y), _small, 9, Color(DIM, fade))
	for n in 5:
		var heavy: bool = n < int(def["level"]) + 1
		face.draw_rect(Rect2(left + wide - 90.0 + n * 18.0, y - 9.0, 14.0, 9.0), Color(ALARM if heavy else DIM, (0.95 if heavy else 0.25) * fade), heavy, -1.0 if heavy else 1.0)
	var bar := Rect2(left - 8.0, card.end.y - 48.0, wide + 16.0, 32.0)
	plate(bar, 8.0, Color(tint, 0.08 + 0.1 * on), Color(tint, (0.3 + 0.6 * on) * fade), 1.5)
	if k == _picked and _held > 0.0:
		plate(Rect2(bar.position, Vector2(maxf(bar.size.x * _held / HOLD, 18.0), bar.size.y)), 8.0, Color(tint, 0.75), Color(0, 0, 0, 0))
	words_mid("HOLD TO CUT IT OFF" if k == _picked else "CUT IT OFF", bar.get_center() + Vector2(0.0, 5.0), _bold, 13, Color(PALE, (0.55 + 0.45 * on) * fade))


## A radiator with the heat coming off it, and frost when it doesn't.
func _draw_heating(art: Rect2, tint: Color, fade: float, dead: bool) -> void:
	var foot := art.position + Vector2(art.size.x * 0.4, art.size.y - 22.0)
	var hot := Color(tint, fade) if not dead else Color(0.6, 0.85, 1.0)
	for n in 7:
		var x := foot.x - 72.0 + n * 24.0
		var fin := Rect2(x - 9.0, foot.y - 62.0, 18.0, 56.0)
		face.draw_rect(fin, Color(hot, (0.16 + 0.1 * sin(clock * 2.0 + n)) * fade))
		face.draw_rect(fin, Color(hot, 0.85 * fade), false, 2.0)
	face.draw_line(foot + Vector2(-96.0, -14.0), foot + Vector2(96.0, -14.0), hot, 3.0)
	face.draw_line(foot + Vector2(96.0, -14.0), foot + Vector2(96.0, 8.0), hot, 3.0)
	for n in 5:
		var line: PackedVector2Array = []
		for p in 12:
			var up := p / 11.0
			line.append(foot + Vector2(-62.0 + n * 31.0 + sin(up * 7.0 - clock * 3.0 + n) * 5.0, -70.0 - up * 34.0))
		if not dead:
			face.draw_polyline(line, Color(hot, 0.45 * fade), 2.0, true)
	if dead:
		for n in 26:
			var at := art.position + Vector2(fmod(n * 61.0 + clock * 6.0, art.size.x), fmod(n * 37.0 + clock * (14.0 + n % 5 * 4.0), art.size.y))
			face.draw_circle(at, 1.6, Color(0.8, 0.93, 1.0, 0.7))


## A still: flask, coil, and what drips out of it.
func _draw_lab(art: Rect2, tint: Color, fade: float, dead: bool) -> void:
	var foot := art.position + Vector2(art.size.x * 0.28, art.size.y - 24.0)
	var ink := Color(tint, fade) if not dead else Color(0.4, 0.42, 0.44)
	var flask := PackedVector2Array([foot + Vector2(-12.0, -84.0), foot + Vector2(-12.0, -54.0), foot + Vector2(-42.0, -4.0), foot + Vector2(-36.0, 4.0), foot + Vector2(36.0, 4.0), foot + Vector2(42.0, -4.0), foot + Vector2(12.0, -54.0), foot + Vector2(12.0, -84.0)])
	var level := -26.0 + sin(clock * 1.7) * 1.5
	face.draw_colored_polygon(PackedVector2Array([foot + Vector2(-28.0, level), foot + Vector2(28.0, level), foot + Vector2(42.0, -4.0), foot + Vector2(36.0, 4.0), foot + Vector2(-36.0, 4.0), foot + Vector2(-42.0, -4.0)]), Color(ink, 0.35 * fade))
	face.draw_polyline(flask, ink, 2.5, true)
	face.draw_line(foot + Vector2(-16.0, -84.0), foot + Vector2(16.0, -84.0), ink, 3.0)
	if not dead:
		for n in 6:
			var up := fmod(clock * 0.8 + n * 0.17, 1.0)
			face.draw_circle(foot + Vector2(sin(n * 9.0) * 20.0 * (1.0 - up * 0.6), -up * 26.0), 2.5, Color(ink, 0.8 * (1.0 - up)))
	var coil: PackedVector2Array = [foot + Vector2(0.0, -84.0), foot + Vector2(10.0, -98.0), foot + Vector2(60.0, -98.0)]
	for p in 60:
		var t := p / 59.0
		coil.append(foot + Vector2(86.0 + sin(t * TAU * 5.0) * 20.0, -92.0 + t * 66.0))
	face.draw_polyline(coil, ink, 2.0, true)
	# Somebody it's for.
	var arm := foot + Vector2(168.0, 0.0)
	face.draw_rect(Rect2(arm + Vector2(-46.0, -8.0), Vector2(92.0, 5.0)), ink)
	for s: float in [-1.0, 1.0]:
		for n in 2:
			face.draw_rect(Rect2(arm + Vector2(s * (34.0 + n * 9.0) - 4.0, -26.0 + n * 6.0), Vector2(8.0, 41.0 - n * 12.0)), ink)
	if not dead:
		var fall := fmod(clock * 0.7, 1.0)
		face.draw_circle(foot + Vector2(88.0, -24.0 + fall * 26.0), 3.5 * (1.0 - fall * 0.4), ink)


## A hundred and forty-eight windows.
func _draw_six(art: Rect2, tint: Color, fade: float, dead: bool) -> void:
	var at := art.position + Vector2(24.0, 50.0)
	var out := int(_since / 1.0 * 148.0) if dead else 0
	for n in 148:
		var spot := at + Vector2((n % 21) * 15.6, (n / 21) * 11.6)
		if spot.x > art.end.x - 20.0:
			continue
		var lit := n >= out and (n * 7919) % 11 != 0
		var warm := tint.lerp(Color(1.0, 0.84, 0.5), 0.75 if (n * 31) % 5 < 3 else 0.1)
		var flick := 0.8 + 0.2 * sin(clock * (1.0 + n % 4) + n)
		face.draw_rect(Rect2(spot, Vector2(10.0, 7.0)), Color(warm, flick * fade) if lit else Color(tint, 0.12 * fade), true)


func _paint_gauge() -> void:
	var size := face.size
	var rect := Rect2(48.0, size.y - 128.0, size.x - 96.0, 46.0)
	plate(rect, 10.0, Color(0.01, 0.02, 0.02, 0.8), Color(JADE, 0.35), 1.0)
	words("DRIVE 4-A", rect.position + Vector2(18.0, 20.0), _small, 10, DIM)
	var full := 0.0 if _taken == "" else smoothstep(0.3, 2.2, _since)
	words("LIFT ONE  %s" % ("RUNNING" if full > 0.99 else "STARVED" if _taken == "" else "SPINNING UP"), rect.position + Vector2(18.0, 36.0), _bold, 13, JADE if full > 0.99 else LAMP)
	var from := rect.position.x + 250.0
	var cells := 60
	var step := (rect.end.x - 20.0 - from) / cells
	for n in cells:
		var share := float(n) / cells
		var lit := share < full or (_taken == "" and share < 0.04 + 0.015 * sin(clock * 9.0))
		var would := _taken == "" and share < _held / HOLD
		var tone := JADE if share < 0.75 else LAMP
		face.draw_rect(Rect2(from + n * step, rect.position.y + 13.0, step - 3.0, 20.0), tone if lit else Color(_tint(_picked), 0.8) if would else Color(DIM, 0.16))
