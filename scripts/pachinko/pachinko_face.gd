class_name PachinkoFace
extends Control
## Draws the front of a pachinko machine for PachinkoScreen, over the painted
## cabinet (tools/pachinko/art.js): the pins, the balls, the moving parts, the
## display and its reels, the rim's lamps, the tray and the dial. SIZE is its
## own pixels, the same as PachinkoBoard's; the screen scales it to fit.
##
## The painting behind the glass is kept dim, so what matters reads over it:
## pale pins, bright balls with a tail, and a lit sign on each pocket. A trail
## of arrows shows the way a ball should be going just now: down the left to
## START, or round the top to the gate while it's open.

const SIZE := Vector2(640.0, 720.0)
const DIAL := Vector2(556.0, 636.0)
const TRAY := Rect2(52.0, 600.0, 402.0, 38.0)
const TRAY_BALL := 5.6
const SYMBOL := 192.0
const LAMPS := 44
const SPARKS := 90
const AMBER := Color(1.0, 0.68, 0.24)
const HOT := Color(1.0, 0.3, 0.14)
const BONE := Color(1.0, 0.93, 0.78)
const OFF := Color(0.42, 0.33, 0.26)
## The dial's stretches: which are any good for START, and for the gate. (Give
## or take the machine's own spring.)
const START_POWER := Vector2(0.2, 0.56)
const GATE_POWER := Vector2(0.64, 1.0)
## The dial's furthest turn either way from straight up.
const DIAL_TURN := 1.15
const ARROW_GAP := 34.0
## How long the arrows stay bright once the way changes.
const GUIDE_TIME := 7.0
const BANNER_TIME := 2.8

var board: PachinkoBoard
var model_id := "crane"
var color := Color.WHITE
## Balls to show in the tray, and the dial's place, 0 to 1.
var tray := 0
var power := 0.4
## Holding the dial round.
var firing := false
## Lights out: the machine's done for the day.
var dead := false

var _time := 0.0
## Little lights where something went in: position, age, colour.
var _flashes: Array[Array] = []
var _sparks: Array[Array] = []
var _glow := 0.0
var _display: Control
var _font: Font
var _cabinet: Texture2D
var _backdrop: Texture2D
var _symbols: Texture2D
var _ball: Texture2D
var _dial: Texture2D
var _row := 0
var _way_left: Curve2D
var _way_right: Curve2D
var _guide := GUIDE_TIME
## Something won, floating up off where it went in: position, age, words, colour.
var _pays: Array[Array] = []
var _banner: Array[String] = ["", ""]
var _banner_left := 0.0
var _latin: Font


func setup(machine_board: PachinkoBoard) -> void:
	board = machine_board
	model_id = board.model["id"]
	color = board.model["color"]
	_font = TengokuKit.font()
	_latin = MenuStyle.font(800, 1)
	_cabinet = TengokuKit.art("cabinet_%s.webp" % model_id)
	_backdrop = TengokuKit.art("display_%s.webp" % model_id)
	_symbols = TengokuKit.art("symbols.png")
	_ball = TengokuKit.art("ball.png")
	_dial = TengokuKit.art("dial.png")
	for i in Tengoku.MODELS.size():
		if Tengoku.MODELS[i]["id"] == model_id:
			_row = i
	_way_left = _way(-172.0, -128.0, [Vector2(168.0, 150.0), Vector2(150.0, 250.0), Vector2(184.0, 332.0), Vector2(288.0, 364.0), PachinkoBoard.START - Vector2(0.0, 14.0)])
	_way_right = _way(-172.0, -28.0, [Vector2(560.0, 262.0), Vector2(556.0, 326.0), PachinkoBoard.GATE.get_center() - Vector2(0.0, 18.0)])
	board.happened.connect(_on_happened)


## Up the rail from one angle to another, then through `points`.
static func _way(from: float, to: float, points: Array) -> Curve2D:
	var curve := Curve2D.new()
	curve.bake_interval = 4.0
	for i in 13:
		curve.add_point(PachinkoBoard.CENTRE + Vector2.from_angle(deg_to_rad(lerpf(from, to, i / 12.0))) * (PachinkoBoard.RADIUS - 20.0))
	for i in points.size():
		var before: Vector2 = points[i - 1] if i > 0 else curve.get_point_position(12)
		var after: Vector2 = points[mini(i + 1, points.size() - 1)]
		var lean := (after - before) * 0.18
		curve.add_point(points[i], -lean, lean)
	return curve


## Words across the middle of the board for a moment.
func announce(japanese: String, english: String) -> void:
	_banner = [japanese, english]
	_banner_left = BANNER_TIME


## Lights the arrows up again.
func point_the_way() -> void:
	_guide = GUIDE_TIME


func _ready() -> void:
	custom_minimum_size = SIZE
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_display = Control.new()
	_display.name = "Display"
	_display.position = PachinkoBoard.DISPLAY.position
	_display.size = PachinkoBoard.DISPLAY.size
	_display.clip_contents = true
	_display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_display.draw.connect(_draw_display)
	add_child(_display)


func _on_happened(what: String, at: Vector2) -> void:
	match what:
		"start":
			_flash(at, AMBER)
			_pay(PachinkoBoard.START, int(board.model["start_pays"]), AMBER)
		"pocket":
			_flash(at, BONE)
			_pay(at, int(board.model["pocket_pays"]), BONE)
		"gate":
			_flash(at, HOT)
			_pay(at, int(board.model["gate_pays"]), HOT.lerp(Color.WHITE, 0.4))
		"warp":
			_flash(at, Color(0.7, 0.85, 0.8))
			_flash(PachinkoBoard.WARP_OUT, Color(0.7, 0.85, 0.8))
		"foul":
			_pays.append([Vector2(104.0, 300.0), 0.0, "TOO SOFT", BONE])
		"jackpot":
			_glow = 1.0
			point_the_way()
			for i in SPARKS:
				var way := Vector2.from_angle(randf() * TAU) * randf_range(80.0, 420.0)
				_sparks.append([PachinkoBoard.DISPLAY.get_center(), way, randf_range(0.8, 2.0), Color.from_hsv(randf_range(0.03, 0.11), 0.7, 1.0)])
			announce("大当り", "JACKPOT!  DIAL RIGHT UP")
		"round":
			_glow = 0.6
		"fever_end":
			point_the_way()
			announce("天国タイム", "HEAVEN TIME!  DIAL BACK DOWN")


func _flash(at: Vector2, tone: Color) -> void:
	_flashes.append([at, 0.0, tone])


func _pay(at: Vector2, count: int, tone: Color) -> void:
	_pays.append([at - Vector2(0.0, 16.0), 0.0, "+%d" % count, tone])


func _process(delta: float) -> void:
	if board == null:
		return
	_time += delta
	_guide = maxf(0.0, _guide - delta)
	_banner_left = maxf(0.0, _banner_left - delta)
	_glow = move_toward(_glow, 0.35 if board.in_fever() else 0.0, delta * 0.7)
	for flash in _flashes:
		flash[1] += delta * 2.6
	_flashes = _flashes.filter(func(flash: Array) -> bool: return flash[1] < 1.0)
	for pay in _pays:
		pay[1] += delta
	_pays = _pays.filter(func(pay: Array) -> bool: return pay[1] < 1.0)
	for spark in _sparks:
		spark[0] += spark[1] * delta
		spark[1] = (spark[1] as Vector2) * (1.0 - delta) + Vector2(0.0, 260.0 * delta)
		spark[2] -= delta
	_sparks = _sparks.filter(func(spark: Array) -> bool: return spark[2] > 0.0)
	queue_redraw()
	_display.queue_redraw()


func _draw() -> void:
	if board == null:
		return
	draw_texture_rect(_cabinet, Rect2(Vector2.ZERO, SIZE), false, Color(0.4, 0.4, 0.42) if dead else Color.WHITE)
	_draw_field()
	_draw_lamps()
	_draw_way()
	_draw_mills()
	_draw_pockets()
	_draw_gate()
	_draw_wings()
	# Pins: a shadow, a pale brass head, and the light on it.
	for pin in board.pins:
		draw_circle(pin + Vector2(1.4, 2.4), 3.0, Color(0.0, 0.0, 0.0, 0.6), true, -1.0, true)
	for pin in board.pins:
		draw_circle(pin, 3.0, Color(0.5, 0.33, 0.12), true, -1.0, true)
		draw_circle(pin + Vector2(-0.3, -0.4), 2.3, Color(0.92, 0.84, 0.64), true, -1.0, true)
		draw_circle(pin + Vector2(-0.7, -0.9), 1.0, Color(1.0, 0.98, 0.86), true, -1.0, true)
	for ball in board.balls:
		if ball.vel.length_squared() > 2500.0:
			var side := ball.vel.normalized().orthogonal() * PachinkoBoard.BALL * 0.8
			draw_colored_polygon(PackedVector2Array([ball.pos + side, ball.pos - ball.vel * 0.07, ball.pos - side]), Color(0.85, 0.9, 0.95, 0.24))
		draw_circle(ball.pos + Vector2(1.6, 3.0), PachinkoBoard.BALL + 1.5, Color(0.0, 0.0, 0.0, 0.7), true, -1.0, true)
	for ball in board.balls:
		draw_circle(ball.pos, PachinkoBoard.BALL + 0.6, Color(0.93, 0.95, 0.97), true, -1.0, true)
		_draw_ball(ball.pos, PachinkoBoard.BALL)
		draw_circle(ball.pos + Vector2(-1.8, -2.2), 2.4, Color(1.0, 1.0, 1.0, 0.95), true, -1.0, true)
	for flash in _flashes:
		var t: float = flash[1]
		draw_arc(flash[0], 8.0 + t * 26.0, 0.0, TAU, 28, Color(flash[2], 1.0 - t), 3.5 * (1.0 - t) + 0.5, true)
	_draw_tray()
	_draw_dial()
	_draw_glass()
	for spark in _sparks:
		draw_circle(spark[0], 1.5 + 1.8 * minf(spark[2], 1.0), Color(spark[3], minf(spark[2], 1.0)), true, -1.0, true)
	for pay in _pays:
		var t: float = pay[1]
		_label(pay[2], pay[0] - Vector2(0.0, 30.0 * t), 22, Color(pay[3], minf(1.0, (1.0 - t) * 4.0)))
	_draw_banner()


func _draw_ball(at: Vector2, radius: float) -> void:
	draw_texture_rect(_ball, Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false)


## English, centred on `at`, with a dark edge to it.
func _label(words: String, at: Vector2, points: int, tone: Color, edge := 6) -> void:
	var from := Vector2(at.x - 150.0, at.y + points * 0.36)
	if edge > 0:
		draw_string_outline(_latin, from, words, HORIZONTAL_ALIGNMENT_CENTER, 300.0, points, edge, Color(0.03, 0.01, 0.0, tone.a))
	draw_string(_latin, from, words, HORIZONTAL_ALIGNMENT_CENTER, 300.0, points, tone)


## Forty years of smoke on the inside of the glass: the painting goes down to
## a stain, and the display's surround is put back over it.
func _draw_field() -> void:
	var stain := color.lerp(Color(0.1, 0.06, 0.04), 0.85) * 0.32
	draw_circle(PachinkoBoard.CENTRE, PachinkoBoard.RADIUS - 1.0, Color(stain, 0.74), true, -1.0, true)
	var points := PackedVector2Array([Vector2(292, 104), Vector2(348, 104), Vector2(454, 166), Vector2(450, 184), Vector2(437, 188), Vector2(437, 318), Vector2(203, 318), Vector2(203, 222), Vector2(188, 222), Vector2(188, 166)])
	var uvs := PackedVector2Array()
	for point in points:
		uvs.append(point / SIZE)
	draw_colored_polygon(points, Color(0.4, 0.4, 0.42) if dead else Color.WHITE, uvs, _cabinet)
	# The rail a shot comes up.
	var inner := PachinkoBoard.RADIUS - PachinkoBoard.RAIL
	draw_arc(PachinkoBoard.CENTRE, inner, deg_to_rad(174.0), deg_to_rad(120.0), 40, Color(0.72, 0.68, 0.6), 2.6, true)
	draw_arc(PachinkoBoard.CENTRE, PachinkoBoard.RADIUS - 1.0, 0.0, TAU, 96, Color(0.55, 0.45, 0.32), 2.0, true)


## Arrows along the way a ball should be going.
func _draw_way() -> void:
	if dead:
		return
	var right := board.in_fever()
	var curve := _way_right if right else _way_left
	var strength := 0.16 + 0.6 * minf(1.0, _guide / 2.5)
	var tone := HOT.lerp(Color.WHITE, 0.15) if right else AMBER
	var length := curve.get_baked_length()
	var along := fposmod(_time * 46.0, ARROW_GAP)
	while along < length - 4.0:
		var at := curve.sample_baked(along)
		var way := (curve.sample_baked(along + 4.0) - at).normalized()
		var side := way.orthogonal()
		var fade := strength * minf(1.0, minf(along, length - along) / 40.0)
		draw_polyline(PackedVector2Array([at - way * 5.0 + side * 6.0, at + way * 2.0, at - way * 5.0 - side * 6.0]), Color(tone, fade), 3.0, true)
		along += ARROW_GAP


## Lamps let into the rim, chasing round it; all that still work, for a jackpot.
func _draw_lamps() -> void:
	if dead:
		return
	var party := board.in_fever()
	for i in LAMPS:
		var angle := TAU * i / LAMPS
		var at := PachinkoBoard.CENTRE + Vector2.from_angle(angle) * (PachinkoBoard.RADIUS + 9.0)
		var level := 0.0
		if (i * 7) % 11 in [2, 5, 6]:
			pass  # Gone, and nobody stocks them.
		elif party:
			level = 1.0 if (i + int(_time * 12.0)) % 2 == 0 else 0.25
		elif board.phase == PachinkoBoard.Phase.REACH:
			level = 0.5 + 0.5 * sin(_time * 16.0)
		elif board.heaven > 0:
			level = 0.5 + 0.5 * sin(_time * 5.0 + i * 0.6)
		else:
			level = maxf(0.0, 1.0 - fposmod(i - _time * 11.0, 11.0) / 4.0)
		var tone := Color(1.0, 0.5, 0.18) if party or board.heaven > 0 else color.lerp(Color(1.0, 0.7, 0.4), 0.35)
		draw_circle(at, 7.5, Color(tone, 0.22 * level), true, -1.0, true)
		draw_circle(at, 3.4, Color(tone * (0.25 + 0.75 * level), 1.0), true, -1.0, true)
		draw_circle(at, 1.6, Color(1.0, 1.0, 1.0, level), true, -1.0, true)


func _draw_mills() -> void:
	for i in PachinkoBoard.MILLS.size():
		var at := PachinkoBoard.MILLS[i]
		draw_circle(at + Vector2(1.5, 3.0), PachinkoBoard.MILL, Color(0.0, 0.0, 0.0, 0.4), true, -1.0, true)
		for k in 6:
			var way := Vector2.from_angle(board.mill_turn[i] + TAU * k / 6.0)
			var side := way.orthogonal()
			var tone := color.lerp(Color(0.62, 0.56, 0.46), 0.6) if k % 2 == 0 else Color(0.6, 0.43, 0.2)
			draw_colored_polygon(PackedVector2Array([at, at + way * 7.0 + side * 5.0, at + way * PachinkoBoard.MILL, at + way * 7.0 - side * 2.0]), tone)
		draw_circle(at, 3.4, Color(0.95, 0.75, 0.36), true, -1.0, true)
		draw_circle(at + Vector2(-0.8, -1.0), 1.4, Color.WHITE, true, -1.0, true)


## A tin cup with a black mouth, `half` wide each side.
func _cup(at: Vector2, half: float, deep: float, tone: Color) -> void:
	var out := half + 5.0
	draw_colored_polygon(PackedVector2Array([at + Vector2(-out, -3.0), at + Vector2(out, -3.0), at + Vector2(out - 6.0, deep), at + Vector2(-out + 6.0, deep)]), Color(tone * 0.42, 1.0))
	draw_colored_polygon(PackedVector2Array([at + Vector2(-half, -3.0), at + Vector2(half, -3.0), at + Vector2(half - 3.0, 11.0), at + Vector2(-half + 3.0, 11.0)]), Color(0.02, 0.01, 0.01))
	for side: float in [-1.0, 1.0]:
		draw_line(at + Vector2(side * half, -4.0), at + Vector2(side * out, -4.0), tone, 3.0, true)
		draw_line(at + Vector2(side * out, -4.0), at + Vector2(side * (out - 6.0), deep), Color(tone * 0.75, 1.0), 1.6, true)


## A little lit sign: the Japanese over the English.
func _sign(area: Rect2, japanese: String, english: String, tone: Color, level: float) -> void:
	draw_rect(area.grow(2.0), Color(0.02, 0.01, 0.01, 0.9), true)
	draw_rect(area, Color(tone * lerpf(0.1, 0.36, level), 1.0), true)
	draw_rect(area, Color(tone, lerpf(0.35, 1.0, level)), false, 1.6)
	var ink := OFF.lerp(BONE, clampf(level * 1.6, 0.35, 1.0))
	draw_string(_font, area.position + Vector2(0.0, 11.5), japanese, HORIZONTAL_ALIGNMENT_CENTER, area.size.x, 10, ink)
	draw_string(_latin, area.position + Vector2(0.0, area.size.y - 4.0), english, HORIZONTAL_ALIGNMENT_CENTER, area.size.x, 13, ink)


## START, the little ones on the left, and the way out at the bottom.
func _draw_pockets() -> void:
	var live := not dead and not board.in_fever()
	for pocket in PachinkoBoard.POCKETS:
		_cup(pocket, PachinkoBoard.POCKET_HALF, 26.0, Color(0.72, 0.64, 0.5))
		_label("+%d" % int(board.model["pocket_pays"]), pocket + Vector2(0.0, 18.5), 11, BONE, 0)
	var pulse := 0.75 + 0.25 * sin(_time * 5.0) if live else 0.1
	if live:
		draw_circle(PachinkoBoard.START, 34.0, Color(AMBER, 0.1 * pulse), true, -1.0, true)
	_cup(PachinkoBoard.START, PachinkoBoard.START_HALF, 16.0, AMBER if live else OFF)
	_sign(Rect2(PachinkoBoard.START + Vector2(-31.0, 17.0), Vector2(62.0, 29.0)), "スタート", "START", AMBER, pulse)
	_label("OUT", Vector2(PachinkoBoard.CENTRE.x, PachinkoBoard.FLOOR + 14.0), 11, Color(OFF, 0.9), 0)


## The big gate's flap, standing up shut or lying down open, and its sign.
func _draw_gate() -> void:
	var gate := PachinkoBoard.GATE
	var open := board.gate_open
	var called := board.in_fever() and not dead
	var pulse := (0.7 + 0.3 * sin(_time * 12.0)) if called else 0.12
	if called:
		draw_rect(gate.grow(12.0), Color(HOT, 0.16 * pulse), true)
	draw_rect(gate.grow(4.0), Color(0.03, 0.02, 0.02), true)
	draw_rect(gate.grow(4.0), HOT if called else OFF, false, 2.0)
	if open > 0.0:
		draw_rect(gate, Color(0.5, 0.05, 0.02).lerp(HOT, 0.4 * pulse), true)
	var drop := gate.size.y * open
	var flap := Rect2(gate.position + Vector2(0.0, drop * 0.8), Vector2(gate.size.x, gate.size.y - drop * 0.8))
	draw_rect(flap, Color(0.3, 0.22, 0.16) if not called else Color(0.9, 0.6, 0.3), true)
	draw_rect(Rect2(flap.position, Vector2(flap.size.x, 2.0)), Color(0.75, 0.6, 0.42), true)
	if open < 0.5 and not called:
		# Riveted, and going nowhere.
		for x: float in [6.0, gate.size.x - 6.0]:
			draw_circle(gate.position + Vector2(x, 8.0), 2.2, Color(0.12, 0.08, 0.06), true, -1.0, true)
		_label("SHUT", gate.get_center(), 12, Color(0.05, 0.03, 0.02), 0)
	_sign(Rect2(gate.position + Vector2(12.0, gate.size.y + 6.0), Vector2(gate.size.x - 24.0, 29.0)), "大当り", "GATE", HOT, pulse)


## The start pocket's two wings, folded or spread.
func _draw_wings() -> void:
	var start := PachinkoBoard.START
	for side: float in [-1.0, 1.0]:
		var foot := start + Vector2(side * PachinkoBoard.START_HALF, 4.0)
		var reach := Vector2(side * lerpf(1.5, 17.0, board.wings), -lerpf(13.0, 34.0, board.wings))
		draw_line(foot, foot + reach, Color(0.05, 0.02, 0.01), 7.5, true)
		draw_line(foot, foot + reach, Color(1.0, 0.45, 0.3) if board.heaven > 0 else Color(1.0, 0.85, 0.5), 4.0, true)
		draw_circle(foot, 3.0, Color(1.0, 0.9, 0.6), true, -1.0, true)


func _draw_tray() -> void:
	var across := int(TRAY.size.x / (TRAY_BALL * 2.0))
	var shown := mini(tray, across * 4)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in shown:
		var row := i / across
		var x := TRAY.position.x + TRAY_BALL * (1.0 + 2.0 * (i % across) + (1.0 if row % 2 == 1 else 0.0)) + rng.randf_range(-0.6, 0.6)
		var at := Vector2(minf(x, TRAY.end.x - TRAY_BALL), TRAY.end.y - TRAY_BALL - row * TRAY_BALL * 1.7 + rng.randf_range(-0.5, 0.5))
		_draw_ball(at, TRAY_BALL)


func _draw_dial() -> void:
	draw_circle(DIAL, 68.0, Color(0.03, 0.02, 0.02, 0.9), true, -1.0, true)
	var right := board.in_fever()
	_dial_band(START_POWER, AMBER, not right)
	_dial_band(GATE_POWER, HOT, right)
	draw_set_transform(DIAL, lerpf(-DIAL_TURN, DIAL_TURN, power), Vector2.ONE)
	draw_texture_rect(_dial, Rect2(-54.0, -54.0, 108.0, 108.0), false)
	draw_colored_polygon(PackedVector2Array([Vector2(-6.0, -47.0), Vector2(6.0, -47.0), Vector2(0.0, -66.0)]), BONE)
	draw_set_transform(Vector2.ZERO)
	if firing:
		draw_arc(DIAL, 22.0, 0.0, TAU, 32, Color(color.lerp(Color.WHITE, 0.4), 0.6 + 0.4 * sin(_time * 18.0)), 3.0, true)


func _dial_band(band: Vector2, tone: Color, wanted: bool) -> void:
	if dead:
		return
	var up := -PI / 2.0
	draw_arc(DIAL, 61.0, up + lerpf(-DIAL_TURN, DIAL_TURN, band.x), up + lerpf(-DIAL_TURN, DIAL_TURN, band.y), 24, Color(tone, 0.95 if wanted else 0.25), 6.0, true)


## A long reflection across the glass, and the light of a win on everything.
func _draw_glass() -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(96.0, 430.0), Vector2(330.0, 34.0), Vector2(392.0, 40.0), Vector2(118.0, 470.0)]), Color(1.0, 1.0, 1.0, 0.025))
	if _glow > 0.0:
		var tone := Color(1.0, 0.42, 0.12)
		draw_circle(PachinkoBoard.CENTRE, PachinkoBoard.RADIUS, Color(tone, _glow * (0.1 + 0.06 * sin(_time * 20.0))), true, -1.0, true)


## Across the board, under the display.
func _draw_banner() -> void:
	if _banner_left <= 0.0:
		return
	var open := minf(1.0, minf(_banner_left, BANNER_TIME - _banner_left) * 6.0)
	var high := 66.0 * open
	var area := Rect2(66.0, 356.0 - high / 2.0, 508.0, high)
	draw_rect(area, Color(0.05, 0.015, 0.01, 0.94), true)
	draw_rect(Rect2(area.position, Vector2(area.size.x, 3.0)), HOT, true)
	draw_rect(Rect2(area.position + Vector2(0.0, high - 3.0), Vector2(area.size.x, 3.0)), HOT, true)
	if open < 1.0:
		return
	draw_string(_font, area.position + Vector2(0.0, 31.0), _banner[0], HORIZONTAL_ALIGNMENT_CENTER, area.size.x, 26, AMBER)
	draw_string(_latin, area.position + Vector2(0.0, 56.0), _banner[1], HORIZONTAL_ALIGNMENT_CENTER, area.size.x, 20, BONE)


# --- The display ---------------------------------------------------------------------

func _draw_display() -> void:
	if board == null:
		return
	var area := PachinkoBoard.DISPLAY.size
	if dead:
		_words("終了", area.y * 0.6, 46, Color(0.5, 0.12, 0.08))
		return
	var phase := board.phase
	var lit := Color(0.4, 0.4, 0.4)
	if phase == PachinkoBoard.Phase.REACH:
		lit = Color(1.0, 0.45, 0.4).lerp(Color(1.4, 1.3, 1.0), 0.5 + 0.5 * sin(_time * 13.0))
	elif board.heaven > 0 or board.in_fever():
		lit = Color(1.2, 1.0, 0.8).lerp(Color(0.8, 0.6, 0.45), 0.5 + 0.5 * sin(_time * 4.0))
	var slide := sin(_time * 0.4) * 5.0
	_display.draw_texture_rect(_backdrop, Rect2(-8.0 + slide, -5.0, area.x + 16.0, area.y + 10.0), false, lit)
	if phase == PachinkoBoard.Phase.FEVER or phase == PachinkoBoard.Phase.GAP:
		_draw_fever()
	else:
		_draw_reels()
	match phase:
		PachinkoBoard.Phase.REACH:
			var hop := absf(sin(_time * 9.0)) * 5.0
			_words("リーチ！", 28.0 - hop, 24, Color(1.0, 0.92, 0.35))
			_plain("ONE MORE!", area.y - 20.0, 17, BONE)
		PachinkoBoard.Phase.FANFARE:
			_words("大当り！", 28.0, 24, Color(1.0, 0.95, 0.5))
			_plain("THREE ALIKE!", area.y - 20.0, 17, BONE)
	if board.heaven > 0 and phase != PachinkoBoard.Phase.REACH:
		_plain("HEAVEN TIME  %d" % board.heaven, 19.0, 15, Color(1.0, 0.95, 0.6))
	# Spins waiting.
	for i in PachinkoBoard.HOLDS:
		var at := Vector2(area.x / 2.0 + (i - 1.5) * 19.0, area.y - 9.0)
		_display.draw_circle(at, 6.5, Color(0.0, 0.0, 0.0, 0.85), true, -1.0, true)
		if i < board.holds:
			_display.draw_circle(at, 5.2, AMBER.lerp(Color.WHITE, 0.3 + 0.2 * sin(_time * 6.0 + i)), true, -1.0, true)
		else:
			_display.draw_arc(at, 5.0, 0.0, TAU, 20, Color(AMBER, 0.5), 1.3, true)
	# The lines of the screen itself.
	var y := 0.0
	while y < area.y:
		_display.draw_rect(Rect2(0.0, y, area.x, 1.0), Color(0.0, 0.0, 0.0, 0.14), true)
		y += 3.0


func _draw_reels() -> void:
	var area := PachinkoBoard.DISPLAY.size
	var wide := area.x / 3.0
	for reel in 3:
		var middle := Vector2(wide * (reel + 0.5), area.y * 0.5)
		if board.stopped[reel]:
			var number: int = board.reels[reel]
			var matched: bool = board.phase == PachinkoBoard.Phase.FANFARE or (board.phase == PachinkoBoard.Phase.REACH and reel != 1)
			var big := 82.0 + (6.0 * sin(_time * 10.0) if matched else 0.0)
			_symbol(number, middle, big, 1.0)
			_symbol(1 + number % 7, middle + Vector2(0.0, 82.0), 60.0, 0.35)
			_symbol(1 + (number + 5) % 7, middle - Vector2(0.0, 82.0), 60.0, 0.35)
		else:
			# Slower on a near thing, so you can see it nearly go past.
			var speed := 2.2 if board.phase == PachinkoBoard.Phase.REACH else 15.0
			var turn := _time * speed + reel * 2.3
			for k in range(-1, 3):
				var number := 1 + posmod(int(floorf(turn)) + k, 7)
				var at := middle + Vector2(0.0, (fposmod(turn, 1.0) - k) * 72.0)
				if speed > 5.0:
					_symbol(number, at + Vector2(0.0, 13.0), 76.0, 0.22)
					_symbol(number, at - Vector2(0.0, 13.0), 76.0, 0.22)
				_symbol(number, at, 78.0, 0.45 if speed > 5.0 else 1.0)


func _symbol(number: int, at: Vector2, wide: float, alpha: float) -> void:
	_display.draw_texture_rect_region(_symbols, Rect2(at - Vector2.ONE * wide / 2.0, Vector2.ONE * wide), Rect2((number - 1) * SYMBOL, _row * SYMBOL, SYMBOL, SYMBOL), Color(1.0, 1.0, 1.0, alpha))


func _draw_fever() -> void:
	var area := PachinkoBoard.DISPLAY.size
	_plain("ROUND %d / %d" % [board.round_number, int(board.model["rounds"])], 24.0, 18, Color(1.0, 0.95, 0.6))
	var blink := Color(1.0, 0.45, 0.3).lerp(Color.WHITE, 0.5 + 0.5 * sin(_time * 10.0))
	_words("右打ち", 58.0, 28, blink)
	_plain("AIM RIGHT", 80.0, 18, blink)
	var each := area.x / (int(board.model["round_balls"]) + 1.0)
	for i in int(board.model["round_balls"]):
		var at := Vector2(each * (i + 1.0), 100.0)
		if i < board.in_gate:
			_display.draw_texture_rect(_ball, Rect2(at - Vector2.ONE * 8.0, Vector2.ONE * 16.0), false)
		else:
			_display.draw_arc(at, 6.5, 0.0, TAU, 20, Color(1.0, 0.9, 0.6, 0.7), 1.6, true)
	# Go right.
	for i in 3:
		var x := area.x - 34.0 + i * 10.0 + fposmod(_time * 24.0, 10.0)
		_display.draw_polyline(PackedVector2Array([Vector2(x - 5.0, 38.0), Vector2(x, 48.0), Vector2(x - 5.0, 58.0)]), Color(1.0, 0.9, 0.4, 0.9), 3.0, true)


## In the game's own lettering, for the English.
func _plain(words: String, baseline: float, points: int, tone: Color) -> void:
	var wide := PachinkoBoard.DISPLAY.size.x
	_display.draw_string_outline(_latin, Vector2(0.0, baseline), words, HORIZONTAL_ALIGNMENT_CENTER, wide, points, 8, Color(0.05, 0.0, 0.01))
	_display.draw_string(_latin, Vector2(0.0, baseline), words, HORIZONTAL_ALIGNMENT_CENTER, wide, points, tone)


func _words(words: String, baseline: float, points: int, tone: Color) -> void:
	var wide := PachinkoBoard.DISPLAY.size.x
	_display.draw_string_outline(_font, Vector2(0.0, baseline), words, HORIZONTAL_ALIGNMENT_CENTER, wide, points, 9, Color(0.12, 0.0, 0.02))
	_display.draw_string(_font, Vector2(0.0, baseline), words, HORIZONTAL_ALIGNMENT_CENTER, wide, points, tone)
