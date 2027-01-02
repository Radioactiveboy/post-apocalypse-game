class_name PowerBoard
extends MachineScreen
## The board in the lift motor room: the drive wants more power than there is,
## so somebody has to go without. Behind it is what comes of whichever feed
## you're looking at (ChoiceBackdrop); on the left the three that can be taken
## (LiftPower.DEFS), and under them everything else there is, and why it can't
## (LiftPower.REFUSED). Nothing on it is the right one.
##
## Controls: up and down, or the mouse, over the three. Hold E, Enter or the
## mouse button to throw it: let go and it springs back. Esc walks away, for
## now. Once it's thrown this is gone, and PowerStart takes over.

signal thrown(feed: String)

const HOLD := 1.5
const LEFT := 48.0
const LIST_WIDE := 392.0
const ROW := 74.0
const ROW_GAP := 8.0
const LIST_TOP := 138.0

var _picked := 1
var _shown: Array[float] = [0.0, 1.0, 0.0]
## Since this one was picked, for its words to come up.
var _fresh := 0.0
var _held := 0.0
var _mouse_down := false
var _taken := ""
var _backdrop: ChoiceBackdrop


static func open_for(by: Node) -> PowerBoard:
	if by.get_tree().get_first_node_in_group(GROUP) != null:
		return null
	var board := PowerBoard.new()
	board.name = "PowerBoard"
	by.get_tree().current_scene.add_child(board)
	board._open(by)
	board._put_up_picture()
	return board


func _put_up_picture() -> void:
	_backdrop = ChoiceBackdrop.new()
	_backdrop.shade = Vector3(0.82, 0.0, 0.72)
	add_child(_backdrop)
	move_child(_backdrop, face.get_index())
	_show_picture()


func _show_picture() -> void:
	# The worst of them is as bad as it gets; the Kings are another matter.
	var id := LiftPower.ALL[_picked]
	_backdrop.show_choice("motor_room_" + id, LiftPower.DEFS[id]["weight"] / 14.0)


func _tick(delta: float) -> void:
	_glass.set_shader_parameter("heart", face.size * Vector2(0.5, 0.45))
	_glass.set_shader_parameter("phosphor", _tint(_picked).lerp(JADE, 0.55))
	_backdrop.modulate.a = face.modulate.a
	_fresh += delta
	for k in 3:
		_shown[k] = lerpf(_shown[k], 1.0 if k == _picked else 0.0, 1.0 - exp(-10.0 * delta))
	if _taken != "":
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
	_fresh = 0.0
	click("relay_2", -12.0, 0.8 + 0.12 * k)
	_show_picture()


func _on_face_input(event: InputEvent) -> void:
	if closing:
		return
	if event is InputEventMouseMotion and _taken == "" and not _mouse_down:
		for k in 3:
			if _row(k).has_point(event.position):
				_pick(k)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_mouse_down = event.pressed and (_row(_picked).has_point(event.position) or _handle().has_point(event.position))


func _throw() -> void:
	_taken = LiftPower.ALL[_picked]
	LiftPower.take(_taken, player)
	# It's let go of the player before whatever's next takes hold of them.
	shut()
	thrown.emit(_taken)


func _tint(k: int) -> Color:
	return LiftPower.DEFS[LiftPower.ALL[k]]["color"]


func _row(k: int) -> Rect2:
	return Rect2(LEFT, LIST_TOP + k * (ROW + ROW_GAP), LIST_WIDE, ROW)


## Everything about the one you're looking at.
func _card() -> Rect2:
	var x := LEFT + LIST_WIDE + 36.0
	return Rect2(x, face.size.y - 316.0, face.size.x - x - 48.0, 236.0)


## What you hold to do it.
func _handle() -> Rect2:
	var card := _card()
	return Rect2(card.end.x - 292.0, card.end.y - 52.0, 276.0, 36.0)


# --- Drawing --------------------------------------------------------------------------

func _paint() -> void:
	heading("動力盤", "TAKE POWER FROM", "ONE FEED HAS TO CARRY THE WHOLE LIFT  //  SOMEBODY HAS TO GO WITHOUT", [["W  S", "choose"], ["HOLD E", "throw it"], ["ESC", "walk away"]])
	words_right("%d KW" % LiftPower.NEEDS, Vector2(face.size.x - 48.0, 74.0), _led, 34, LAMP, 0.8)
	words_right("NEEDED", Vector2(face.size.x - 164.0, 74.0), _small, 10, DIM)
	words("BIG ENOUGH", Vector2(LEFT, LIST_TOP - 12.0), _small, 10, JADE)
	for k in 3:
		_paint_row(k)
	_paint_refused()
	_paint_card()


func _paint_row(k: int) -> void:
	var def: Dictionary = LiftPower.DEFS[LiftPower.ALL[k]]
	var row := _row(k)
	var on := _shown[k]
	var tint := _tint(k)
	plate(row, 14.0, Color(0.012, 0.024, 0.02, 0.84).lerp(Color(tint * 0.2, 0.94), on), Color(tint, 0.3 + 0.7 * on), 1.5 + on)
	if on > 0.5:
		brackets(row.grow(5.0), 12.0, Color(tint, 0.9 * on))
	_switch(row.position + Vector2(34.0, 37.0), tint, on, _held / HOLD if k == _picked else 0.0)
	words(String(def["title"]).to_upper(), row.position + Vector2(68.0, 32.0), _bold, 17, Color(PALE, 0.7 + 0.3 * on), 0.5 * on)
	words(def["kanji"], row.position + Vector2(68.0, 58.0), _sign, 18, Color(tint, 0.85))
	words_right("%d KW" % def["kw"], Vector2(row.end.x - 18.0, row.position.y + 58.0), _led, 22, LAMP.lerp(tint, on), 0.5 * on)


## A knife switch, as it'd be drawn on the plan: up for them, down for you.
func _switch(at: Vector2, tint: Color, on: float, pull: float) -> void:
	var ink := Color(tint, 0.5 + 0.5 * on)
	for y: float in [-24.0, 24.0]:
		face.draw_rect(Rect2(at + Vector2(-8.0, y - 3.0), Vector2(16.0, 6.0)), Color(ink, 0.9 if (y < 0.0) else 0.35 + 0.65 * pull), true)
	face.draw_circle(at, 4.0, ink)
	var turn := lerpf(-PI / 2.0, -PI / 2.0 + 0.55, pull) + 0.02 * pull * sin(clock * 70.0)
	var tip := at + Vector2(cos(turn), sin(turn)) * 23.0
	face.draw_line(at, tip, ink, 4.0, true)
	face.draw_circle(tip, 5.0, ALARM if pull > 0.0 else ink)


## The rest of the board, for anybody thinking of it.
func _paint_refused() -> void:
	var top := LIST_TOP + 3.0 * (ROW + ROW_GAP) + 22.0
	words("WON'T DO", Vector2(LEFT, top), _small, 10, Color(ALARM, 0.9))
	var high := 37.0
	for n in LiftPower.REFUSED.size():
		var way: Dictionary = LiftPower.REFUSED[n]
		var y := top + 12.0 + n * high
		face.draw_rect(Rect2(LEFT, y, LIST_WIDE, high - 4.0), Color(0.012, 0.02, 0.018, 0.72))
		face.draw_rect(Rect2(LEFT, y, 2.0, high - 4.0), Color(ALARM, 0.5))
		words(way["title"], Vector2(LEFT + 14.0, y + 14.0), _plain, 13, Color(PALE, 0.72))
		words(way["why"], Vector2(LEFT + 14.0, y + 28.0), _plain, 11, Color(ALARM.lerp(PALE, 0.45), 0.9))
		words_right("%d KW" % way["kw"], Vector2(LEFT + LIST_WIDE - 14.0, y + 21.0), _led, 15, Color(DIM, 0.85))


func _paint_card() -> void:
	var def: Dictionary = LiftPower.DEFS[LiftPower.ALL[_picked]]
	var card := _card()
	var tint := _tint(_picked)
	var come := smoothstep(0.05, 0.4, _fresh)
	plate(card, 20.0, Color(0.01, 0.016, 0.014, 0.8), Color(tint, 0.7), 1.5)
	var left := card.position.x + 24.0
	var wide := card.size.x - 48.0
	words(String(def["title"]).to_upper(), Vector2(left, card.position.y + 36.0), _bold, 22, Color(PALE, come), 0.5)
	# The warning, as plain as it can be put.
	var beat := 0.75 + 0.25 * sin(clock * 4.4)
	var box := Rect2(left - 8.0, card.position.y + 52.0, wide + 16.0, 70.0)
	plate(box, 10.0, Color(ALARM, 0.04 + 0.1 * beat), Color(ALARM, 0.3 + 0.6 * beat), 1.5)
	warning(box.position + Vector2(28.0, 50.0), 30.0, ALARM)
	passage(def["warning"], box.position + Vector2(58.0, 12.0), box.size.x - 74.0, 17, Color(1.0, 0.88, 0.82, come))
	passage(def["sum"], Vector2(left, box.end.y + 12.0), wide, 14, Color(DIM.lightened(0.35), come))
	# What it'll weigh, and the switch.
	var bar := _handle()
	words("ON YOUR CONSCIENCE", Vector2(left, bar.position.y + 12.0), _small, 9, DIM)
	for n in 5:
		var heavy: bool = n < int(def["level"])
		face.draw_rect(Rect2(left + n * 24.0, bar.position.y + 20.0, 19.0, 10.0), Color(ALARM if heavy else DIM, (0.95 if heavy else 0.25) * come), heavy, -1.0 if heavy else 1.0)
	plate(bar, 8.0, Color(tint, 0.18), Color(tint, 0.9), 1.5)
	if _held > 0.0:
		plate(Rect2(bar.position, Vector2(maxf(bar.size.x * _held / HOLD, 18.0), bar.size.y)), 8.0, Color(tint, 0.75), Color(0, 0, 0, 0))
	words_mid("HOLD TO CUT IT OFF", bar.get_center() + Vector2(0.0, 5.0), _bold, 14, PALE)
