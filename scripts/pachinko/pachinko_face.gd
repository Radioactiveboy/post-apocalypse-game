class_name PachinkoFace
extends Control
## Draws the front of a pachinko machine for PachinkoScreen, over the painted
## cabinet (tools/pachinko/art.js): the pins, the balls, the moving parts, the
## display and its reels, the rim's lamps, the tray and the dial. SIZE is its
## own pixels, the same as PachinkoBoard's; the screen scales it to fit.

const SIZE := Vector2(640.0, 720.0)
const DIAL := Vector2(556.0, 636.0)
const TRAY := Rect2(52.0, 600.0, 402.0, 38.0)
const TRAY_BALL := 5.6
const SYMBOL := 192.0
const LAMPS := 44
const SPARKS := 90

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


func setup(machine_board: PachinkoBoard) -> void:
	board = machine_board
	model_id = board.model["id"]
	color = board.model["color"]
	_font = TengokuKit.font()
	_cabinet = TengokuKit.art("cabinet_%s.webp" % model_id)
	_backdrop = TengokuKit.art("display_%s.webp" % model_id)
	_symbols = TengokuKit.art("symbols.png")
	_ball = TengokuKit.art("ball.png")
	_dial = TengokuKit.art("dial.png")
	for i in Tengoku.MODELS.size():
		if Tengoku.MODELS[i]["id"] == model_id:
			_row = i
	board.happened.connect(_on_happened)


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
		"start", "gate", "pocket", "warp":
			_flashes.append([at, 0.0, Color(1.0, 0.9, 0.5) if what != "warp" else Color(0.5, 0.9, 1.0)])
		"jackpot":
			_glow = 1.0
			for i in SPARKS:
				var way := Vector2.from_angle(randf() * TAU) * randf_range(80.0, 420.0)
				_sparks.append([PachinkoBoard.DISPLAY.get_center(), way, randf_range(0.8, 2.0), Color.from_hsv(randf_range(0.03, 0.11), 0.7, 1.0)])
		"round":
			_glow = 0.6


func _process(delta: float) -> void:
	if board == null:
		return
	_time += delta
	_glow = move_toward(_glow, 0.35 if board.in_fever() else 0.0, delta * 0.7)
	for flash in _flashes:
		flash[1] += delta * 2.6
	_flashes = _flashes.filter(func(flash: Array) -> bool: return flash[1] < 1.0)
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
	_draw_lamps()
	_draw_mills()
	_draw_gate()
	_draw_wings()
	# Pins: a shadow, a brass head, and the light on it.
	for pin in board.pins:
		draw_circle(pin + Vector2(1.6, 2.6), 2.6, Color(0.0, 0.0, 0.0, 0.45), true, -1.0, true)
	for pin in board.pins:
		draw_circle(pin, 2.7, Color(0.42, 0.26, 0.08), true, -1.0, true)
		draw_circle(pin + Vector2(-0.3, -0.4), 2.1, Color(0.95, 0.75, 0.36), true, -1.0, true)
		draw_circle(pin + Vector2(-0.7, -0.9), 0.9, Color(1.0, 0.98, 0.86), true, -1.0, true)
	for ball in board.balls:
		draw_circle(ball.pos + Vector2(2.4, 4.0), PachinkoBoard.BALL, Color(0.0, 0.0, 0.0, 0.35), true, -1.0, true)
	for ball in board.balls:
		_draw_ball(ball.pos, PachinkoBoard.BALL)
	for flash in _flashes:
		var t: float = flash[1]
		draw_arc(flash[0], 8.0 + t * 26.0, 0.0, TAU, 28, Color(flash[2], 1.0 - t), 3.5 * (1.0 - t) + 0.5, true)
	_draw_tray()
	_draw_dial()
	_draw_glass()
	for spark in _sparks:
		draw_circle(spark[0], 1.5 + 1.8 * minf(spark[2], 1.0), Color(spark[3], minf(spark[2], 1.0)), true, -1.0, true)


func _draw_ball(at: Vector2, radius: float) -> void:
	draw_texture_rect(_ball, Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false)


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
			var tone := color.lerp(Color(0.55, 0.5, 0.42), 0.6) if k % 2 == 0 else Color(0.52, 0.36, 0.16)
			draw_colored_polygon(PackedVector2Array([at, at + way * 7.0 + side * 5.0, at + way * PachinkoBoard.MILL, at + way * 7.0 - side * 2.0]), tone)
		draw_circle(at, 3.4, Color(0.95, 0.75, 0.36), true, -1.0, true)
		draw_circle(at + Vector2(-0.8, -1.0), 1.4, Color.WHITE, true, -1.0, true)


## The big gate's flap, standing up shut or lying down open.
func _draw_gate() -> void:
	var gate := PachinkoBoard.GATE
	var drop := gate.size.y * board.gate_open
	if board.gate_open > 0.0:
		var pulse := 0.6 + 0.4 * sin(_time * 14.0)
		draw_rect(gate.grow(5.0), Color(1.0, 0.8, 0.3, 0.35 * pulse * board.gate_open), true)
		draw_rect(gate, Color(0.35, 0.03, 0.02), true)
	draw_rect(Rect2(gate.position + Vector2(0.0, drop * 0.8), Vector2(gate.size.x, gate.size.y - drop * 0.8)), color.lerp(Color(1.0, 0.85, 0.5), 0.25), true)
	draw_rect(Rect2(gate.position + Vector2(0.0, drop * 0.8), Vector2(gate.size.x, 2.0)), Color(1.0, 0.95, 0.8), true)
	if board.gate_open < 0.5:
		draw_string(_font, gate.position + Vector2(0.0, 13.0), "天国", HORIZONTAL_ALIGNMENT_CENTER, gate.size.x, 11, Color(1.0, 0.95, 0.8))


## The start pocket's two wings, folded or spread.
func _draw_wings() -> void:
	var start := PachinkoBoard.START
	for side: float in [-1.0, 1.0]:
		var foot := start + Vector2(side * PachinkoBoard.START_HALF, 4.0)
		var reach := Vector2(side * lerpf(1.5, 17.0, board.wings), -lerpf(13.0, 34.0, board.wings))
		draw_line(foot, foot + reach, Color(0.3, 0.05, 0.03), 7.0, true)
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
	draw_set_transform(DIAL, lerpf(-1.15, 1.15, power), Vector2.ONE)
	draw_texture_rect(_dial, Rect2(-58.0, -58.0, 116.0, 116.0), false)
	draw_set_transform(Vector2.ZERO)
	if firing:
		draw_arc(DIAL, 24.0, 0.0, TAU, 32, Color(color.lerp(Color.WHITE, 0.4), 0.6 + 0.4 * sin(_time * 18.0)), 3.0, true)


## A long reflection across the glass, and the light of a win on everything.
func _draw_glass() -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(96.0, 430.0), Vector2(330.0, 34.0), Vector2(392.0, 40.0), Vector2(118.0, 470.0)]), Color(1.0, 1.0, 1.0, 0.045))
	draw_colored_polygon(PackedVector2Array([Vector2(128.0, 482.0), Vector2(410.0, 44.0), Vector2(424.0, 48.0), Vector2(138.0, 492.0)]), Color(1.0, 1.0, 1.0, 0.035))
	if _glow > 0.0:
		var tone := Color(1.0, 0.42, 0.12)
		draw_rect(Rect2(12.0, 12.0, 616.0, 552.0), Color(tone, _glow * (0.16 + 0.1 * sin(_time * 20.0))), true)


# --- The display ---------------------------------------------------------------------

func _draw_display() -> void:
	if board == null:
		return
	var area := PachinkoBoard.DISPLAY.size
	if dead:
		_words("終了", area.y * 0.6, 46, Color(0.5, 0.12, 0.08))
		return
	var phase := board.phase
	var lit := Color(0.75, 0.75, 0.75)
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
			_words("リーチ！", 32.0 - hop, 28, Color(1.0, 0.92, 0.35))
		PachinkoBoard.Phase.FANFARE:
			var swell := 40 + int(6.0 * sin(_time * 14.0))
			_words("大当り", 82.0, swell, Color(1.0, 0.95, 0.5))
	if board.heaven > 0 and phase != PachinkoBoard.Phase.REACH:
		_words("天国タイム  %d" % board.heaven, 20.0, 16, Color(1.0, 0.95, 0.6))
	# Spins waiting.
	for i in PachinkoBoard.HOLDS:
		var at := Vector2(area.x / 2.0 + (i - 1.5) * 17.0, area.y - 9.0)
		_display.draw_circle(at, 5.5, Color(0.0, 0.0, 0.0, 0.6), true, -1.0, true)
		if i < board.holds:
			_display.draw_circle(at, 4.2, color.lerp(Color.WHITE, 0.4 + 0.2 * sin(_time * 6.0 + i)), true, -1.0, true)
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
	_words("ROUND %d / %d" % [board.round_number, int(board.model["rounds"])], 30.0, 20, Color(1.0, 0.95, 0.6))
	_words("右打ち", 74.0, 34, Color(1.0, 0.45, 0.3).lerp(Color.WHITE, 0.5 + 0.5 * sin(_time * 10.0)))
	var each := area.x / (int(board.model["round_balls"]) + 1.0)
	for i in int(board.model["round_balls"]):
		var at := Vector2(each * (i + 1.0), 98.0)
		if i < board.in_gate:
			_display.draw_texture_rect(_ball, Rect2(at - Vector2.ONE * 8.0, Vector2.ONE * 16.0), false)
		else:
			_display.draw_arc(at, 6.5, 0.0, TAU, 20, Color(1.0, 0.9, 0.6, 0.7), 1.6, true)
	# Go right.
	for i in 3:
		var x := area.x - 34.0 + i * 10.0 + fposmod(_time * 24.0, 10.0)
		_display.draw_polyline(PackedVector2Array([Vector2(x - 5.0, 50.0), Vector2(x, 60.0), Vector2(x - 5.0, 70.0)]), Color(1.0, 0.9, 0.4, 0.9), 3.0, true)


func _words(words: String, baseline: float, points: int, tone: Color) -> void:
	var wide := PachinkoBoard.DISPLAY.size.x
	_display.draw_string_outline(_font, Vector2(0.0, baseline), words, HORIZONTAL_ALIGNMENT_CENTER, wide, points, 9, Color(0.12, 0.0, 0.02))
	_display.draw_string(_font, Vector2(0.0, baseline), words, HORIZONTAL_ALIGNMENT_CENTER, wide, points, tone)
