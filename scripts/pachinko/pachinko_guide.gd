class_name PachinkoGuide
extends Control
## The card screwed up beside a pachinko machine (PachinkoScreen): how you win
## on it, in three lines with the one you're on lit, and the dial laid out
## flat, with the stretch to aim for and a nick for each of the last few balls
## that went in. Drawn over the machine's own state, so it's never behind.

const WIDE := 524.0
const ROW := 60.0
const GAP := 6.0
const BAR := Rect2(0.0, 232.0, WIDE, 26.0)
const SIZE := Vector2(WIDE, 284.0)
const NUMERALS: Array[String] = ["一", "二", "三"]

var board: PachinkoBoard
var power := 0.0

var _time := 0.0
var _font: Font
var _title: Font
var _text: Font


func _init() -> void:
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = TengokuKit.font()
	_title = MenuStyle.font(800, 1)
	_text = MenuStyle.font(600)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	if board == null:
		return
	var fever := board.in_fever()
	var turning := board.phase in [PachinkoBoard.Phase.SPIN, PachinkoBoard.Phase.REACH, PachinkoBoard.Phase.RESULT]
	_row(0, "DROP BALLS IN START", "Dial in the amber. Each pays %d and spins the reels." % int(board.model["start_pays"]), PachinkoFace.AMBER, not fever)
	_row(1, _reels_title(), _reels_text(), PachinkoFace.AMBER, turning or board.heaven > 0)
	_row(2, "SHOOT THE GATE", "Dial up in the red. Every ball in pays %d." % int(board.model["gate_pays"]) if fever else "Shut, till you hit a jackpot.", PachinkoFace.HOT, fever)
	_waiting()
	if fever:
		_rounds()
	_dial()


func _reels_title() -> String:
	if board.phase == PachinkoBoard.Phase.REACH:
		return "TWO ALIKE! ONE MORE..."
	if board.heaven > 0:
		return "HEAVEN TIME: %d SPINS" % board.heaven
	return "THREE ALIKE WINS"


func _reels_text() -> String:
	if board.heaven > 0:
		return "START's wings are open, and it's %d times as likely." % int(board.model["heaven_odds"])
	return "About 1 spin in %d." % int(board.model["odds"])


func _row(index: int, title: String, text: String, tone: Color, lit: bool) -> void:
	var area := Rect2(0.0, index * (ROW + GAP), WIDE, ROW)
	var pulse := 0.85 + 0.15 * sin(_time * 5.0)
	draw_rect(area, Color(tone * 0.2, 1.0) if lit else Color(0.03, 0.02, 0.02), true)
	draw_rect(area, Color(tone * pulse, 1.0) if lit else Color(0.24, 0.18, 0.15), false, 2.0)
	var plate := Rect2(area.position, Vector2(46.0, ROW))
	draw_rect(plate, Color(tone * pulse, 1.0) if lit else Color(0.17, 0.12, 0.1), true)
	draw_string(_font, plate.position + Vector2(0.0, 40.0), NUMERALS[index], HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, 28, Color(0.08, 0.02, 0.01) if lit else PachinkoFace.OFF)
	draw_string(_title, area.position + Vector2(60.0, 26.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, PachinkoFace.BONE if lit else Color(0.66, 0.56, 0.48))
	draw_string(_text, area.position + Vector2(60.0, 47.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, Color(0.92, 0.82, 0.7) if lit else Color(0.56, 0.47, 0.41))


## Spins still to come.
func _waiting() -> void:
	var y := ROW + GAP
	draw_string(_text, Vector2(WIDE - 112.0, y + 47.0), "WAITING", HORIZONTAL_ALIGNMENT_CENTER, 100.0, 11, Color(0.7, 0.6, 0.5))
	for i in PachinkoBoard.HOLDS:
		var at := Vector2(WIDE - 62.0 + (i - 1.5) * 21.0, y + 22.0)
		draw_circle(at, 8.0, Color(0.0, 0.0, 0.0), true, -1.0, true)
		if i < board.holds:
			draw_circle(at, 6.6, PachinkoFace.AMBER, true, -1.0, true)
		draw_arc(at, 7.5, 0.0, TAU, 24, Color(PachinkoFace.AMBER, 0.55), 1.4, true)


func _rounds() -> void:
	var y := 2.0 * (ROW + GAP)
	draw_string(_title, Vector2(WIDE - 142.0, y + 26.0), "%d / %d" % [maxi(1, board.round_number), int(board.model["rounds"])], HORIZONTAL_ALIGNMENT_RIGHT, 130.0, 20, PachinkoFace.BONE)
	draw_string(_text, Vector2(WIDE - 142.0, y + 47.0), "ROUND", HORIZONTAL_ALIGNMENT_RIGHT, 130.0, 11, Color(0.92, 0.82, 0.7))


func _dial() -> void:
	var fever := board.in_fever()
	draw_string(_title, Vector2(0.0, BAR.position.y - 10.0), "DIAL  %d" % roundi(power * 100.0), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, PachinkoFace.BONE)
	draw_string(_text, Vector2(0.0, BAR.position.y - 10.0), "nicks: where your last balls went in", HORIZONTAL_ALIGNMENT_RIGHT, WIDE, 12, Color(0.7, 0.6, 0.5))
	draw_rect(BAR.grow(2.0), Color(0.32, 0.25, 0.2), true)
	draw_rect(BAR, Color(0.02, 0.012, 0.01), true)
	_band(PachinkoFace.START_POWER, "START", PachinkoFace.AMBER, not fever)
	_band(PachinkoFace.GATE_POWER, "GATE", PachinkoFace.HOT, fever)
	draw_string(_text, BAR.position + Vector2(0.0, 18.0), "SOFT", HORIZONTAL_ALIGNMENT_CENTER, PachinkoFace.START_POWER.x * WIDE, 12, PachinkoFace.OFF)
	var foot := BAR.end.y + 4.0
	for mark in board.start_marks:
		draw_line(Vector2(mark * WIDE, foot), Vector2(mark * WIDE, foot + 11.0), PachinkoFace.AMBER, 3.0, true)
	for mark in board.gate_marks:
		draw_line(Vector2(mark * WIDE, foot), Vector2(mark * WIDE, foot + 11.0), PachinkoFace.HOT, 3.0, true)
	var x := clampf(power * WIDE, 2.0, WIDE - 2.0)
	draw_line(Vector2(x, BAR.position.y - 3.0), Vector2(x, BAR.end.y + 3.0), Color(0.0, 0.0, 0.0), 7.0)
	draw_line(Vector2(x, BAR.position.y - 3.0), Vector2(x, BAR.end.y + 3.0), Color.WHITE, 3.0)
	draw_colored_polygon(PackedVector2Array([Vector2(x - 7.0, BAR.position.y - 9.0), Vector2(x + 7.0, BAR.position.y - 9.0), Vector2(x, BAR.position.y + 1.0)]), Color.WHITE)


func _band(band: Vector2, words: String, tone: Color, wanted: bool) -> void:
	var area := Rect2(band.x * WIDE, BAR.position.y, (band.y - band.x) * WIDE, BAR.size.y)
	draw_rect(area, Color(tone * (0.62 if wanted else 0.16), 1.0), true)
	draw_string(_title, area.position + Vector2(10.0, 19.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, Color(0.08, 0.02, 0.01) if wanted else Color(tone, 0.55))
