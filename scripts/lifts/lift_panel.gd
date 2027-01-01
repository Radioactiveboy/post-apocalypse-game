class_name LiftPanel
extends MachineScreen
## The panel in the lift, when you use it: the whole block stood up in light,
## floor on floor round its shaft, with the car hung where it is. Pick a floor
## and it slides out of the stack, lit in the colours of whoever holds it,
## and tells you what's there or why the doors won't open on it. Press again
## and it goes.
##
## Controls: up and down, or the mouse, over the floors. E, Enter or a click
## sends it. Esc steps back. The floors are LiftStops'.

const ROW := 47.0
const LIST_X := 0.475
const TOWER := Vector2(0.245, 0.815)
const PLATE := Vector2(196.0, 88.0)
const STOREYS := 17
const STEP := 22.5

var lift: PassengerLift

var _picked := 0
var _shown: PackedFloat32Array = []
var _storey := 0.0
var _card := 0.0
var _sent := -1.0
var _refused := 0.0
var _hover := -1
var _windows: PackedByteArray = []


static func open_for(the_lift: PassengerLift, by: Node) -> void:
	if by.get_tree().get_first_node_in_group(GROUP) != null:
		return
	if not the_lift.holds_player() or the_lift.going != "":
		return
	var panel := LiftPanel.new()
	panel.name = "LiftPanel"
	panel.lift = the_lift
	by.get_tree().current_scene.add_child(panel)
	panel._open(by)


func _open(by: Node) -> void:
	_shown.resize(LiftStops.LIST.size())
	for k in LiftStops.LIST.size():
		if LiftStops.LIST[k]["id"] == lift.at:
			_picked = k
	_storey = LiftStops.LIST[_picked]["storey"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 48
	for k in STOREYS * 32:
		_windows.append(int(rng.randf() < 0.55))
	super._open(by)


func _tick(delta: float) -> void:
	for k in _shown.size():
		_shown[k] = lerpf(_shown[k], 1.0 if k == _picked else 0.0, 1.0 - exp(-10.0 * delta))
	_storey = lerpf(_storey, float(LiftStops.LIST[_picked]["storey"]), 1.0 - exp(-9.0 * delta))
	_card = minf(_card + delta * 2.6, 1.0)
	_refused = maxf(_refused - delta, 0.0)
	_glass.set_shader_parameter("heart", face.size * Vector2(TOWER.x, 0.52))
	if _sent >= 0.0 and not closing:
		_sent += delta
		if _sent > 0.55:
			shut()


func _act(what: String) -> void:
	if _sent >= 0.0:
		return
	match what:
		"up":
			_pick(mini(_picked + 1, LiftStops.LIST.size() - 1))
		"down":
			_pick(maxi(_picked - 1, 0))
		"yes":
			_send()
		"no":
			shut()


func _pick(k: int) -> void:
	if k == _picked:
		return
	_picked = k
	_card = 0.0
	click("relay_1", -14.0, 0.9 + 0.05 * k)


func _send() -> void:
	var stop := LiftStops.LIST[_picked]
	var why := "No landing." if not LiftStops.serves(stop) else lift.send(stop["id"])
	if why == "":
		_sent = 0.0
		click("gear_home", -6.0, 1.2)
		jolt(0.35)
		return
	_refused = 1.0
	jolt(0.6)
	click("res://assets/audio/ui/card_denied.ogg", -8.0)


func _on_face_input(event: InputEvent) -> void:
	if closing or _sent >= 0.0:
		return
	if event is InputEventMouseMotion:
		var over := _row_at(event.position)
		if over != _hover:
			_hover = over
			if over != -1:
				_pick(over)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_act("up")
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_act("down")
		elif event.button_index == MOUSE_BUTTON_LEFT and (_row_at(event.position) != -1 or _button().has_point(event.position)):
			_send()


func _row(k: int) -> Rect2:
	var n := LiftStops.LIST.size()
	return Rect2(face.size.x * LIST_X, face.size.y * 0.5 + 18.0 + (n / 2.0 - 1 - k) * ROW, 262.0, ROW - 7.0)


func _row_at(at: Vector2) -> int:
	for k in LiftStops.LIST.size():
		if _row(k).grow(3.0).has_point(at):
			return k
	return -1


func _card_rect() -> Rect2:
	var left := face.size.x * LIST_X + 296.0
	return Rect2(left, 126.0, face.size.x - left - 48.0, face.size.y - 200.0)


func _button() -> Rect2:
	var card := _card_rect()
	return Rect2(card.position.x + 20.0, card.end.y - 76.0, card.size.x - 40.0, 54.0)


# --- Drawing --------------------------------------------------------------------------

func _paint() -> void:
	heading("昇降機", "LIFT ONE", "DRIVE 4-A  //  MECHANICATORS' UNION", [["W  S", "floor"], ["E", "go"], ["ESC", "step back"]])
	var feed := LiftPower.feed_name()
	words_right("FEED", Vector2(face.size.x - 48.0, 58.0), _small, 10, DIM)
	words_right(feed, Vector2(face.size.x - 48.0, 78.0), _bold, 14, LAMP)
	_paint_tower()
	for k in LiftStops.LIST.size():
		_paint_row(k)
	_paint_leader()
	_paint_card()


static func _tint(stop: Dictionary) -> Color:
	return stop["color"]


## The block: a plate for every storey, each a ring round the atrium.
func _paint_tower() -> void:
	var foot := face.size * TOWER
	var stop := LiftStops.LIST[_picked]
	var rise := smoothstep(0.45, 1.0, boot)
	# The ground it stands on.
	for k in 3:
		_ring(foot + Vector2(0.0, 26.0 + k * 5.0), 1.12 + 0.13 * k, 0.0, Color(0, 0, 0, 0), Color(JADE, 0.16 - 0.045 * k), 0)
	# The shaft, up through all of it, behind the plates in front.
	for storey in STOREYS:
		var level := float(storey)
		var served: Dictionary = {}
		for each in LiftStops.LIST:
			if int(float(each["storey"]) + 0.2) == storey:
				served = each
		var chosen := 0.0
		for k in LiftStops.LIST.size():
			if LiftStops.LIST[k] == served:
				chosen = _shown[k]
		var at := foot + Vector2(0.0, -_height(level) * rise)
		at.x -= chosen * 30.0
		var tint := _tint(served) if not served.is_empty() else Color(0.4, 0.62, 0.55)
		var open := not served.is_empty() and LiftStops.is_open(served)
		var body := tint * (0.34 if open else 0.13)
		body = body.lerp(tint, chosen * (0.5 if open else 0.22))
		body.a = 0.93
		var edge := Color(tint, 0.85 if open else 0.3).lerp(Color(tint.lightened(0.45), 1.0), chosen)
		if storey == 3 and not DialogueState.has_flag(WarCrew.WAR_OVER) and sin(clock * 31.0) * sin(clock * 7.3) > 0.62:
			edge = Color(1.0, 0.85, 0.5)
		_ring(at, 1.0 + 0.09 * chosen, 9.0, body, edge, storey, _lights_out(storey))
	_paint_car(foot, rise)
	# A figure for how tall it is.
	var top := foot + Vector2(-PLATE.x - 34.0, -_height(STOREYS - 1.0) * rise)
	face.draw_line(Vector2(top.x, foot.y), top, Color(JADE, 0.3), 1.0)
	for k in 5:
		var y := lerpf(foot.y, top.y, k / 4.0)
		face.draw_line(Vector2(top.x, y), Vector2(top.x + 7.0, y), Color(JADE, 0.5), 1.0)
	words("48F", top + Vector2(-8.0, -8.0), _led, 15, DIM)
	words("G", Vector2(top.x - 4.0, foot.y + 20.0), _led, 15, DIM)
	if stop["id"] != lift.at:
		var way := "▲" if float(stop["storey"]) > float(LiftStops.at(lift.at)["storey"]) else "▼"
		words_mid(way, foot + Vector2(-PLATE.x - 34.0, -_height(_car_storey()) * rise + 6.0 - fmod(clock * 30.0, 26.0) * (1.0 if way == "▲" else -1.0)), _plain, 15, LAMP)


func _car_storey() -> float:
	return minf(lift._storey, STOREYS - 1.0)


## Pixels up to a storey. The picked one has room made round it.
func _height(storey: float) -> float:
	return storey * STEP + 17.0 * smoothstep(-0.9, 0.1, storey - _storey) + 20.0 * smoothstep(0.1, 1.0, storey - _storey)


func _lights_out(storey: int) -> bool:
	return (storey == 6 and LiftPower.choice() == LiftPower.FLOOR_SIX) or storey > 12


## One storey: a square ring seen from above and to one side, `thick` deep.
func _ring(at: Vector2, grow: float, thick: float, fill: Color, edge: Color, storey: int, dark := false) -> void:
	var outer: PackedVector2Array = []
	var inner: PackedVector2Array = []
	for corner: Vector2 in [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]:
		outer.append(at + corner * PLATE * grow)
		inner.append(at + corner * PLATE * grow * 0.44)
	var down := Vector2(0.0, thick)
	if fill.a > 0.0:
		# The far inside walls, then the top, then the two sides facing us.
		for k: int in [3, 0]:
			face.draw_colored_polygon(PackedVector2Array([inner[k], inner[(k + 1) % 4], inner[(k + 1) % 4] + down, inner[k] + down]), fill.darkened(0.55))
		for k in 4:
			var j := (k + 1) % 4
			face.draw_colored_polygon(PackedVector2Array([outer[k], outer[j], inner[j], inner[k]]), fill.darkened(0.25 if k % 2 == 0 else 0.12))
		for k: int in [1, 2]:
			var j := k + 1
			face.draw_colored_polygon(PackedVector2Array([outer[k], outer[j], outer[j] + down, outer[k] + down]), fill.darkened(0.45 if k == 1 else 0.3))
			# Windows with somebody in.
			for n in 15:
				if dark or _windows[(storey * 32 + n + 15 * k) % _windows.size()] == 0:
					continue
				var from := outer[k].lerp(outer[j], (n + 0.7) / 16.0) + down * 0.3
				var to := outer[k].lerp(outer[j], (n + 1.15) / 16.0) + down * 0.3
				face.draw_line(from, to, Color(edge.lightened(0.3), edge.a * 0.85), 2.6)
	outer.append(outer[0])
	inner.append(inner[0])
	face.draw_polyline(outer, edge, 1.4, true)
	if thick > 0.0:
		face.draw_polyline(inner, Color(edge, edge.a * 0.7), 1.1, true)
		face.draw_polyline(PackedVector2Array([outer[3] + down, outer[2] + down, outer[1] + down]), Color(edge, edge.a * 0.5), 1.0, true)


## The car and the rails it runs on, up the outside of the stack where the
## shafts are: the near corner.
func _paint_car(foot: Vector2, rise: float) -> void:
	var rail := foot + Vector2(PLATE.x * 0.52, PLATE.y * 0.52 + 6.0)
	var at := rail + Vector2(0.0, -_height(_car_storey()) * rise)
	var top := rail + Vector2(0.0, -_height(STOREYS - 1.0) * rise)
	for s: float in [-9.0, 9.0]:
		face.draw_line(rail + Vector2(s, 4.0), top + Vector2(s, -8.0), Color(LAMP, 0.32), 1.0)
	for k in 4:
		face.draw_line(at, top, Color(LAMP, 0.05), 3.0 + k * 4.0)
	face.draw_line(at, top, Color(LAMP, 0.75), 1.5)
	# Where it'd be going.
	var target := rail + Vector2(0.0, -_height(float(LiftStops.LIST[_picked]["storey"])) * rise)
	if target.distance_to(at) > 8.0:
		var tint := _tint(LiftStops.LIST[_picked])
		face.draw_rect(Rect2(target - Vector2(9.0, 18.0), Vector2(18.0, 20.0)), Color(tint, 0.5 + 0.5 * sin(clock * 6.0)), false, 1.5)
		var along := fmod(clock * 0.8, 1.0)
		face.draw_circle(at.lerp(target, along) - Vector2(0.0, 8.0), 2.5, Color(1.0, 0.95, 0.8, 1.0 - along))
	var beat := 0.75 + 0.25 * sin(clock * 5.0)
	for k in 4:
		face.draw_circle(at - Vector2(0.0, 8.0), 11.0 + k * 7.0, Color(LAMP, 0.09 * beat))
	var body := Rect2(at - Vector2(8.0, 17.0), Vector2(16.0, 18.0))
	face.draw_rect(body, Color(0.1, 0.06, 0.02))
	face.draw_rect(body.grow(-3.0), Color(1.0, 0.86, 0.6))
	face.draw_line(at - Vector2(0.0, 15.0), at, Color(0.3, 0.16, 0.04), 1.5)
	face.draw_rect(body, LAMP, false, 2.0)


func _paint_row(k: int) -> void:
	var stop := LiftStops.LIST[k]
	var rect := _row(k)
	var late := clampf(boot * 2.2 - 1.0 - 0.06 * (LiftStops.LIST.size() - k), 0.0, 1.0)
	rect.position.x += (1.0 - late) * 50.0 + _shown[k] * 8.0
	var open := LiftStops.is_open(stop)
	var tint := _tint(stop)
	var on := _shown[k]
	plate(rect, 9.0, Color(tint, 0.05 + 0.17 * on) if open else Color(0.5, 0.6, 0.55, 0.06 + 0.06 * on), Color(tint, (0.6 if open else 0.3) + 0.4 * on))
	face.draw_rect(Rect2(rect.position + Vector2(0.0, 9.0), Vector2(3.0 + 3.0 * on, rect.size.y - 9.0)), Color(tint, (0.9 if open else 0.35)))
	var ink := Color(tint.lightened(0.35), 1.0) if open else Color(0.6, 0.68, 0.64, 0.8 + 0.2 * on)
	words_mid(stop["label"], rect.position + Vector2(33.0, 29.0), _led, 28, ink, 0.8 * on if open else 0.0)
	words(String(stop["name"]).to_upper(), rect.position + Vector2(62.0, 18.0), _small, 12, PALE if open else Color(PALE, 0.72 + 0.28 * on))
	var state := "YOU ARE HERE" if stop["id"] == lift.at else "OPEN" if open else "SHUT" if LiftStops.serves(stop) else "NO STOP" if stop["id"] in ["1"] else "NO ANSWER"
	words(state, rect.position + Vector2(62.0, 32.0), _small, 9, LAMP if stop["id"] == lift.at else JADE if open else Color(ALARM, 0.75))
	words_right(stop["kanji"], rect.position + Vector2(rect.size.x - 12.0, 27.0), _sign, 19, Color(ink, 0.55 + 0.45 * on))


## From the floor in the stack to what it says about it.
func _paint_leader() -> void:
	var stop := LiftStops.LIST[_picked]
	var foot := face.size * TOWER
	var rise := smoothstep(0.45, 1.0, boot)
	var from := foot + Vector2(PLATE.x * 1.09 - 30.0, -_height(float(stop["storey"])) * rise + 4.0)
	var row := _row(_picked)
	var to := row.position + Vector2(4.0, row.size.y / 2.0 + 4.0)
	var bend := Vector2(lerpf(from.x, to.x, 0.5), from.y)
	var tint := Color(_tint(stop), 0.9)
	face.draw_polyline(PackedVector2Array([from, bend, Vector2(bend.x + 14.0, to.y), to]), tint, 1.5, true)
	face.draw_circle(from, 3.5, tint)
	var along := fmod(clock * 1.4, 1.0)
	face.draw_circle(from.lerp(bend, along), 2.4, Color.WHITE)


func _paint_card() -> void:
	var stop := LiftStops.LIST[_picked]
	var card := _card_rect()
	var tint := _tint(stop)
	var open := LiftStops.is_open(stop)
	var here: bool = stop["id"] == lift.at
	plate(card, 20.0, Color(0.01, 0.03, 0.025, 0.72), Color(tint, 0.5))
	brackets(card.grow(6.0), 16.0, Color(tint, 0.8))
	var left := card.position.x + 20.0
	var wide := card.size.x - 40.0
	var top := card.position.y
	# The number, as big as it'll go.
	var big := 130
	words(stop["label"], Vector2(left - 4.0, top + 128.0), _led, big, Color(tint, 0.95), 1.2)
	words_right(stop["kanji"], Vector2(card.end.x - 20.0, top + 66.0), _sign, 34, Color(tint, 0.85))
	words_right("LANDING %s" % stop["label"], Vector2(card.end.x - 20.0, top + 88.0), _small, 10, DIM)
	face.draw_line(Vector2(left, top + 150.0), Vector2(card.end.x - 20.0, top + 150.0), Color(tint, 0.35), 1.0)
	words(_decoded(String(stop["name"]).to_upper()), Vector2(left, top + 180.0), _bold, 20, PALE)
	words("HELD BY", Vector2(left, top + 208.0), _small, 9, DIM)
	words(String(stop["held"]), Vector2(left, top + 225.0), _plain, 14, tint)
	if String(stop["who"]) != "":
		passage(stop["who"], Vector2(left, top + 236.0), wide, 12, DIM)
	# What you need to know.
	var box := Rect2(left, top + 276.0, wide, card.end.y - 96.0 - top - 276.0)
	var text: String = stop.get("note", "") if open else stop.get("why", "No power.")
	if here:
		text = "You're on it."
	var said := LiftPower.word_about(stop["id"])
	if said != "" and not here:
		text += "\n\n" + said
	plate(box, 8.0, Color(JADE if open else ALARM, 0.06 + 0.12 * _refused), Color(JADE if open else ALARM, 0.35 + 0.6 * _refused), 1.0)
	if not open:
		warning(box.position + Vector2(20.0, 30.0), 17.0, ALARM)
	passage(text.substr(0, int(text.length() * minf(_card * 1.6, 1.0))), box.position + Vector2(40.0 if not open else 42.0, 12.0) - Vector2(28.0 if open else 0.0, 0.0), wide - (54.0 if not open else 24.0), 12, PALE)
	var button := _button()
	var ready := open and not here
	var beat := 0.5 + 0.5 * sin(clock * 4.0)
	var ink := LAMP if ready else Color(0.5, 0.55, 0.52)
	plate(button, 12.0, Color(ink, (0.16 + 0.1 * beat) if ready else 0.05), Color(ink, 0.95 if ready else 0.3), 2.0)
	if _sent >= 0.0:
		plate(Rect2(button.position, Vector2(button.size.x * minf(_sent / 0.4, 1.0), button.size.y)), 12.0, Color(LAMP, 0.6), Color(0, 0, 0, 0))
	words_mid("DOORS CLOSING" if _sent >= 0.0 else "GO" if ready else "YOU ARE HERE" if here else "DOORS SHUT", button.get_center() + Vector2(0.0, 8.0), _bold, 21, ink.lightened(0.25) if ready else ink, 0.6 if ready else 0.0)


## Comes up letter by letter, through the wrong ones.
func _decoded(text: String) -> String:
	var clear := int(text.length() * minf(_card * 1.8, 1.0))
	var out := text.substr(0, clear)
	for k in range(clear, mini(clear + 3, text.length())):
		out += "#%&X/0"[randi() % 6] if text[k] != " " else " "
	return out
