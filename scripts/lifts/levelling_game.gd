class_name LevellingGame
extends LiftScreen
## The test run: taking Lift 2 up and down by hand from the desk and stopping
## it level with each landing in turn, with the machine turning beyond the
## window. The car's heavy and there's no hurry in it, either way: let go
## early and let it drift. Too far, and you bring it back.
##
## Hold W (or the left mouse button) for up, S (or the right) for down.
## Nothing's lost by getting it wrong, and Esc gives up the run.

const STOPS: Array[float] = [1.0, 2.0, 0.0]
const NAMES := {0.0: "GROUND", 1.0: "FLOOR 1", 2.0: "FLOOR 2"}
const TOP_SPEED := 0.5
const PULL := 0.42
const DRIFT := 0.3
## Level enough, in floors, and how long it has to stand there.
const LEVEL := 0.03
const STILL := 0.012
const SETTLE := 0.8
const RANGE := Vector2(-0.2, 2.25)
const DONE_TIME := 1.6

var speed := 0.0
var stop := 0
## What the test script holds down: -1, 0 or 1.
var by_script := 0

var _works: LiftWorks
var _on_done: Callable
var _settled := 0.0
var _done_time := 0.0
var _finished := false
var _said := "Release the brake and take her up. Gently."


static func open_for(player: Node, works: LiftWorks, on_done: Callable) -> LevellingGame:
	var game := LevellingGame.new()
	game.name = "LevellingGame"
	game._works = works
	game._on_done = on_done
	game._start(player)
	return game


func is_finished() -> bool:
	return _finished


func _pull() -> float:
	if by_script != 0:
		return by_script
	var up := Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var down := Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	return float(up) - float(down)


func _work(delta: float) -> void:
	if not is_instance_valid(_works):
		close()
		return
	if _finished:
		_done_time += delta
		if _done_time > DONE_TIME:
			close()
		return
	var pull := _pull() if time > 0.3 else 0.0
	if pull != 0.0:
		speed = move_toward(speed, pull * TOP_SPEED, PULL * delta * (1.8 if signf(speed) != pull else 1.0))
	else:
		speed = move_toward(speed, 0.0, DRIFT * delta)
	var to := _works.lift_at + speed * delta
	if to < RANGE.x or to > RANGE.y:
		to = clampf(to, RANGE.x, RANGE.y)
		if absf(speed) > 0.1:
			LiftKit.click(self, "brake", 0.0)
			_said = "That was the buffer. It's what it's for."
		speed = 0.0
	_works.drive(to - _works.lift_at)
	var off := absf(to - STOPS[stop])
	_settled = _settled + delta if off < LEVEL and absf(speed) < STILL and pull == 0.0 else 0.0
	if _settled >= SETTLE:
		_arrived()


func _arrived() -> void:
	_settled = 0.0
	_works.lift_at = STOPS[stop]
	_works.place_lift()
	speed = 0.0
	LiftKit.click(self, "bell", -4.0)
	stop += 1
	if stop >= STOPS.size():
		_finished = true
		_said = "Level at all three. She runs."
		return
	_said = ["", "Level. You could wheel a pram over that. Floor 2.", "Level. Now all the way down, and mind the bottom."][stop]


func _closed() -> void:
	_on_done.call(_finished)


func _draw_on(canvas: Control, view: Vector2) -> void:
	# Down one side, to leave the window clear.
	var rect := Rect2(view.x - 452.0, 60.0, 400.0, view.y - 120.0)
	_plate(canvas, view, rect, 0.12)
	_name(canvas, rect.position + Vector2(35.0, 22.0), "試運転", "TEST RUN")
	var top := rect.position.y + 112.0
	var foot := rect.end.y - 150.0
	var x := rect.position.x + 118.0
	var y_of := func(at: float) -> float: return lerpf(foot, top, inverse_lerp(RANGE.x, RANGE.y, at))
	# The shaft, and the landings on it.
	canvas.draw_rect(Rect2(x - 42.0, top - 24.0, 84.0, foot - top + 48.0), BRASS)
	canvas.draw_rect(Rect2(x - 39.0, top - 21.0, 78.0, foot - top + 42.0), Color(0.03, 0.03, 0.03))
	for s: float in [-1.0, 1.0]:
		canvas.draw_line(Vector2(x + s * 32.0, top - 21.0), Vector2(x + s * 32.0, foot + 21.0), Color(0.3, 0.3, 0.3), 2.0)
	for at: float in NAMES:
		var y: float = y_of.call(at)
		var wanted: bool = not _finished and at == STOPS[stop]
		var done: bool = _finished or STOPS.find(at) < stop
		canvas.draw_line(Vector2(x + 40.0, y), Vector2(x + 72.0, y), LIT if wanted else BRASS_DARK, 4.0)
		if wanted:
			var tall: float = absf(y_of.call(LEVEL) - y_of.call(0.0))
			canvas.draw_rect(Rect2(x - 38.0, y - tall, 76.0, tall * 2.0), Color(JADE, 0.28 + 0.1 * sin(time * 5.0)))
		_lamp_at(canvas, Vector2(x + 90.0, y), 9.0, JADE if done else LIT, done or (wanted and fmod(time, 0.9) < 0.55))
		FoundryArt.write(canvas, MenuStyle.font(800, 1), Vector2(x + 110.0, y + 6.0), NAMES[at], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, CREAM if wanted or done else Color(CREAM, 0.5))
	# The car, its floor at the line, and the ropes over it.
	var at := _works.lift_at if is_instance_valid(_works) else 0.0
	var floor_y: float = y_of.call(at)
	for k in 3:
		canvas.draw_line(Vector2(x - 6.0 + k * 6.0, top - 21.0), Vector2(x - 6.0 + k * 6.0, floor_y - 40.0), Color(0.5, 0.47, 0.42), 1.5)
	canvas.draw_rect(Rect2(x - 30.0, floor_y - 42.0, 60.0, 42.0), Color(0.24, 0.38, 0.31))
	canvas.draw_rect(Rect2(x - 25.0, floor_y - 37.0, 50.0, 34.0), LIT.darkened(0.15))
	for k in 5:
		canvas.draw_line(Vector2(x - 25.0 + k * 12.5, floor_y - 37.0), Vector2(x - 25.0 + k * 12.5, floor_y - 3.0), BRASS_DARK, 2.0)
	canvas.draw_line(Vector2(x - 38.0, floor_y), Vector2(x + 38.0, floor_y), VERMILION, 2.5)
	# How fast, on a dial, and how far out, close up.
	var dial := Vector2(rect.end.x - 78.0, foot + 52.0)
	FoundryArt.bezel(canvas, dial, 38.0, 45.0, BRASS)
	canvas.draw_circle(dial, 38.0, CREAM, true, -1.0, true)
	for i in 9:
		var a := lerpf(-2.0, 2.0, i / 8.0) - PI / 2.0
		canvas.draw_line(dial + Vector2.from_angle(a) * 30.0, dial + Vector2.from_angle(a) * 36.0, INK, 2.0)
	var needle := Vector2.from_angle(speed / TOP_SPEED * 2.0 - PI / 2.0)
	canvas.draw_line(dial - needle * 8.0, dial + needle * 32.0, VERMILION, 3.0, true)
	canvas.draw_circle(dial, 5.0, INK, true, -1.0, true)
	FoundryArt.centred(canvas, dial + Vector2(0.0, 22.0), "SPEED", 9, INK)
	var words := Rect2(rect.position.x + 30.0, foot + 34.0, 214.0, 70.0)
	canvas.draw_multiline_string(MenuStyle.font(600), words.position + Vector2(0.0, 14.0), _said, HORIZONTAL_ALIGNMENT_LEFT, words.size.x, 15, 4, JADE if _finished else CREAM)
	_hints(canvas, rect, [["W", "UP"], ["S", "DOWN"], ["ESC", "GIVE UP"]])
