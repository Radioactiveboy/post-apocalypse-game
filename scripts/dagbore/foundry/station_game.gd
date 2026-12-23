class_name StationGame
extends Node3D
## A job on the Foundry 9 line, played at the station itself: the camera
## swings round to it, and the props you see are what's being worked. For
## each job there's a kind of this (BlastGame, SkimGame, PourGame,
## StackGame), which reads `holding` and nudge() and draws an instrument of
## its own with FoundryArt: a pressure dial, a slag scale, a sight glass, a
## spirit level. What they share is here: the name plate, the controls, words
## called out as things happen, sparks, and the verdict stamped at the end.
##
## The node sits on the floor at the station with local +Z out to where the
## player stands. open() starts it; `finished` says how well it went, 0 to 1.
## Esc steps away, and the job starts again next time.
##
## Controls: hold the left mouse button or Space for the job's one lever; the
## mouse or WASD where there's something to move about.

signal finished(grade: float)

enum State { IDLE, PLAY, OVER }

const SWING_TIME := 0.7
## How long the result stays up.
const OVER_TIME := 2.4
## The verdict lands this far into it.
const STAMP := 0.3
const CALL_TIME := 1.25
const STEER_SPEED := 1.9
const MOUSE_SPEED := 0.0042
const GOOD := FoundryArt.GOOD
const BAD := FoundryArt.BAD
const JOBS: Array[String] = ["BLAST", "SKIM", "POUR", "STACK"]

## Which of the four it is (FoundryShift.Step), what it's worked on, how it's
## done in a line, and its controls: [key, words].
var job := 0
var title := ""
var how := ""
var controls: Array = []
## Where the player stands (from this node) and what the camera sees.
var stand := Vector3(0.0, 0.0, 2.0)
var view_from := Vector3(1.5, 2.2, 4.5)
var view_at := Vector3(0.0, 1.2, 0.0)
var state := State.IDLE
## The lever's down.
var holding := false
## Seconds since it started.
var time := 0.0

var _player: Node3D
var _camera: Camera3D
var _before: Camera3D
var _hud: CanvasLayer
var _panel: Control
var _over_time := 0.0
var _grade := 0.0
var _verdict := ""
var _by_hand := false
## Words on their way up the screen: [text, colour, where, age, size].
var _calls: Array = []
## Sparks across the screen: [where, speed, age, life].
var _sparks_drawn: Array = []
var _jolt := 0.0
var _stamped := false
var _swing := 0.0
var _swing_from := Transform3D.IDENTITY


# --- For each job ----------------------------------------------------------------

## Puts the job back to its start.
func _begin() -> void:
	pass


## A frame of it.
func _play(_delta: float) -> void:
	pass


## The mouse or WASD: right and toward the player, in metres.
func nudge(_by: Vector2) -> void:
	pass


## The instrument, on a screen `view` big.
func _draw_gauge(_canvas: Control, _view: Vector2) -> void:
	pass


## How much of the heat's reaching you, 0 to 1.
func _scorching() -> float:
	return 0.0


## Stopped part way: tidy up.
func _abandon() -> void:
	pass


# --- Running it --------------------------------------------------------------------

func is_open() -> bool:
	return state != State.IDLE


func open(player: Node3D) -> void:
	if is_open():
		return
	_player = player
	player.set("input_locked", true)
	player.set("velocity", Vector3.ZERO)
	player.global_position = to_global(stand + Vector3.UP * 0.05)
	(player.get_node("Model") as CharacterModel).snap_facing((global_position - to_global(stand)) * Vector3(1.0, 0.0, 1.0))
	_before = get_viewport().get_camera_3d()
	_camera = Camera3D.new()
	_camera.name = "StationCamera"
	_camera.fov = 55.0
	_camera.far = 300.0
	add_child(_camera)
	_swing_from = global_transform.affine_inverse() * _before.global_transform if _before else _view()
	_swing = 0.0
	_camera.transform = _swing_from
	_camera.make_current()
	_build_panel()
	time = 0.0
	holding = false
	_by_hand = false
	_calls.clear()
	_sparks_drawn.clear()
	_jolt = 0.0
	_stamped = false
	state = State.PLAY
	_begin()


## Done, this well. The panel says `verdict` for a moment first.
func _finish(grade: float, verdict: String) -> void:
	if state != State.PLAY:
		return
	state = State.OVER
	holding = false
	_grade = clampf(grade, 0.0, 1.0)
	_verdict = verdict
	_over_time = 0.0
	_calls.clear()


## A verdict of this many studs, up to three.
static func studs(grade: float) -> int:
	return 3 if grade >= 0.95 else (2 if grade >= 0.75 else (1 if grade >= 0.5 else 0))


## Calls something out, at `at` on the screen, and it floats off.
func call_out(text: String, color: Color, at: Vector2, size := 26) -> void:
	_calls.append([text, color, at, 0.0, size])


## Sparks thrown out from a point on the screen.
func burst(at: Vector2, amount := 24, speed := 320.0) -> void:
	for k in amount:
		var way := Vector2.from_angle(randf() * TAU) * randf_range(0.25, 1.0) * speed
		_sparks_drawn.append([at, way - Vector2(0.0, speed * 0.3), 0.0, randf_range(0.35, 1.0)])


func jolt(hard := 1.0) -> void:
	_jolt = maxf(_jolt, hard)


## Where a spot by this node comes out on the screen.
func on_screen(spot: Vector3) -> Vector2:
	return _camera.unproject_position(to_global(spot)) / _unit()


## Everything's drawn for a screen 720 lines tall, and scaled to this one.
func _unit() -> float:
	var window := get_viewport().get_visible_rect().size
	return maxf(minf(window.y / 720.0, window.x / 1120.0), 0.4)


## Steps away without finishing.
func leave() -> void:
	if state == State.PLAY:
		_abandon()
	_close()


func _close() -> void:
	if state == State.IDLE:
		return
	state = State.IDLE
	holding = false
	if is_instance_valid(_before):
		_before.make_current()
	_camera.queue_free()
	_hud.queue_free()
	if is_instance_valid(_player) and not (_player.get("stats") as SurvivalStats).dead:
		_player.set("input_locked", false)


func _view() -> Transform3D:
	return Transform3D(Basis.IDENTITY, view_from).looking_at(view_at)


func _process(delta: float) -> void:
	if state == State.IDLE:
		return
	if not is_instance_valid(_player) or (_player.get("stats") as SurvivalStats).dead:
		leave()
		return
	_swing = minf(_swing + delta / SWING_TIME, 1.0)
	_camera.transform = _swing_from.interpolate_with(_view(), smoothstep(0.0, 1.0, _swing))
	_jolt = move_toward(_jolt, 0.0, delta * 2.6)
	var shake := _jolt * _jolt
	_camera.h_offset = randf_range(-0.05, 0.05) * shake
	_camera.v_offset = randf_range(-0.05, 0.05) * shake
	_panel.position = Vector2(randf_range(-9.0, 9.0), randf_range(-9.0, 9.0)) * shake
	_fit()
	_age_marks(delta)
	_panel.queue_redraw()
	if state == State.OVER:
		_over_time += delta
		if not _stamped and _over_time >= STAMP:
			_stamped = true
			FoundryKit.play(self, "good" if _grade >= 0.5 else "bad", Vector3(0.0, 1.4, 0.5), 2.0)
			jolt(0.9)
			burst(_verdict_at(_panel.size), 20 + 26 * studs(_grade), 460.0)
		if _over_time >= OVER_TIME:
			var grade := _grade
			_close()
			finished.emit(grade)
		return
	# Let go somewhere we didn't hear about it (the window lost focus).
	if _by_hand and not (Input.is_action_pressed("attack") or Input.is_action_pressed("jump")):
		holding = false
		_by_hand = false
	time += delta
	var steer := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if steer != Vector2.ZERO:
		nudge(steer * STEER_SPEED * delta)
	_play(delta)


func _input(event: InputEvent) -> void:
	if state == State.IDLE:
		return
	if event is InputEventKey or event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
	if state != State.PLAY or event.is_echo():
		return
	if event.is_action("attack") or event.is_action("jump"):
		_by_hand = event.is_pressed()
		holding = _by_hand
	elif event is InputEventMouseMotion:
		nudge((event as InputEventMouseMotion).relative * MOUSE_SPEED * _sensitivity())
	elif event.is_action_pressed("release_mouse"):
		leave()


## The mouse speed set in the options.
func _sensitivity() -> float:
	var settings := get_node_or_null("/root/GameSettings")
	return settings.mouse_sensitivity if settings else 1.0


# --- The screen -----------------------------------------------------------------------

func _build_panel() -> void:
	_hud = CanvasLayer.new()
	_hud.name = "StationPanel"
	_hud.layer = 6
	add_child(_hud)
	_panel = Control.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.draw.connect(_draw_panel)
	_hud.add_child(_panel)
	_fit()


func _fit() -> void:
	var unit := _unit()
	_panel.scale = Vector2.ONE * unit
	_panel.size = get_viewport().get_visible_rect().size / unit
	FoundryArt.sharpness = unit


func _age_marks(delta: float) -> void:
	for i in range(_calls.size() - 1, -1, -1):
		_calls[i][3] += delta
		if _calls[i][3] >= CALL_TIME:
			_calls.remove_at(i)
	for i in range(_sparks_drawn.size() - 1, -1, -1):
		var spark: Array = _sparks_drawn[i]
		spark[2] += delta
		spark[1] = (spark[1] as Vector2) * exp(-delta * 1.8) + Vector2(0.0, 620.0 * delta)
		spark[0] = (spark[0] as Vector2) + (spark[1] as Vector2) * delta
		if spark[2] >= spark[3]:
			_sparks_drawn.remove_at(i)


func _draw_panel() -> void:
	var view := _panel.size
	FoundryArt.scorch(_panel, view, _scorching())
	_draw_gauge(_panel, view)
	_draw_name(view)
	if state == State.PLAY:
		_draw_controls(view)
	for spark: Array in _sparks_drawn:
		var age: float = float(spark[2]) / float(spark[3])
		var at: Vector2 = spark[0]
		_panel.draw_line(at - (spark[1] as Vector2) * 0.028, at, Color(FoundryArt.heat_color(1.0 - age * 0.75), 1.0 - age * age), 2.4 * (1.0 - age) + 0.6)
	for called: Array in _calls:
		_draw_call(called)
	if state == State.OVER:
		_draw_verdict(view)


## The station's name plate, hung under the clock, with the four jobs along it.
func _draw_name(view: Vector2) -> void:
	var drop := (1.0 - smoothstep(0.0, 1.0, _swing)) * -120.0
	var rect := Rect2(view.x / 2.0 - 194.0, 52.0 + drop, 388.0, 62.0)
	for s: float in [-1.0, 1.0]:
		_panel.draw_line(Vector2(view.x / 2.0 + s * 120.0, 0.0), Vector2(view.x / 2.0 + s * 120.0, rect.position.y + 4.0), Color(0.05, 0.04, 0.035), 4.0)
	FoundryArt.plate(_panel, rect, 10.0)
	DagboreEmblem.draw_badge(_panel, rect.position + Vector2(50.0, 31.0), 17.0, Time.get_ticks_msec() * 0.0004)
	var font := MenuStyle.font(700, 2)
	FoundryArt.write(_panel, font, rect.position + Vector2(86.0, 22.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(FoundryArt.ENAMEL, 0.65))
	FoundryArt.cast(_panel, rect.position + Vector2(86.0 + 66.0, 48.0), JOBS[job], 24, FoundryArt.BRASS, 3)
	for i in JOBS.size():
		var at := rect.position + Vector2(246.0 + i * 33.0, 36.0)
		_panel.draw_circle(at, 14.0, Color(0.05, 0.04, 0.035), true, -1.0, true)
		_panel.draw_arc(at, 14.0, 0.0, TAU, 28, DagboreEmblem.EMBER if i == job else FoundryArt.BRASS_DARK, 2.0, true)
		FoundryArt.job_icon(_panel, i, at, 8.5, DagboreEmblem.EMBER if i == job else (FoundryArt.BRASS if i < job else Color(0.4, 0.34, 0.28)))


## How it's done, along the bottom; the line of advice goes once you've got it.
func _draw_controls(view: Vector2) -> void:
	var wide := 0.0
	for control: Array in controls:
		wide += FoundryArt.hint_width(control[0], control[1])
	wide += FoundryArt.hint_width("ESC", "STEP AWAY")
	var strip := Rect2(0.0, view.y - 44.0, view.x, 44.0)
	FoundryArt.gradient(_panel, Rect2(strip.position - Vector2(0.0, 26.0), strip.size + Vector2(0.0, 26.0)), Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.8))
	var at := Vector2((view.x - wide + 26.0) / 2.0, view.y - 22.0)
	for control: Array in controls:
		var down: bool = holding and control[0] in ["LMB", "SPACE"]
		at.x += FoundryArt.key_hint(_panel, at, control[0], control[1], down)
	FoundryArt.key_hint(_panel, at, "ESC", "STEP AWAY", false, 0.6)
	var shown := smoothstep(0.3, 0.8, time) * (1.0 - smoothstep(7.0, 8.0, time))
	if shown > 0.0:
		var font := MenuStyle.font(700, 1)
		var words := font.get_string_size(how, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		var plate := Rect2(view.x / 2.0 - words / 2.0 - 22.0, view.y - 88.0, words + 44.0, 32.0)
		_panel.draw_colored_polygon(FoundryArt.chamfered(plate, 8.0), Color(0.03, 0.025, 0.02, 0.8 * shown))
		_panel.draw_rect(Rect2(plate.position.x, plate.position.y + 8.0, 3.0, plate.size.y - 16.0), Color(DagboreEmblem.EMBER, shown))
		FoundryArt.centred(_panel, Vector2(view.x / 2.0, plate.position.y + 21.5), how, 15, Color(FoundryArt.PALE, shown), 700)


func _draw_call(called: Array) -> void:
	var age: float = float(called[3]) / CALL_TIME
	var pop := 1.0 + 0.7 * exp(-age * 16.0)
	var fade := 1.0 - smoothstep(0.6, 1.0, age)
	_panel.draw_set_transform((called[2] as Vector2) - Vector2(0.0, 46.0 * ease(age, 0.5)), 0.0, Vector2.ONE * pop)
	var font := MenuStyle.font(900, 2)
	var size: int = called[4]
	var wide := font.get_string_size(called[0], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_panel.draw_string_outline(font, Vector2(-wide / 2.0, 0.0), called[0], HORIZONTAL_ALIGNMENT_LEFT, -1, size, 9, Color(0.05, 0.03, 0.02, 0.85 * fade), TextServer.JUSTIFICATION_NONE, TextServer.DIRECTION_AUTO, TextServer.ORIENTATION_HORIZONTAL, FoundryArt.sharpness)
	FoundryArt.write(_panel, font, Vector2(-wide / 2.0, 0.0), called[0], HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(called[1], fade))
	_panel.draw_set_transform(Vector2.ZERO)


func _verdict_at(view: Vector2) -> Vector2:
	return Vector2(view.x / 2.0, view.y * 0.4)


## A band across the screen, and Dagbore's bull stamped down hot in it.
func _draw_verdict(view: Vector2) -> void:
	var at := _verdict_at(view)
	var good := _grade >= 0.5
	var open := ease(clampf(_over_time / 0.28, 0.0, 1.0), 0.3)
	var leaving := smoothstep(OVER_TIME - 0.25, OVER_TIME, _over_time)
	var alpha := 1.0 - leaving
	var band := Rect2(0.0, at.y - 96.0 * open, view.x, 206.0 * open)
	_panel.draw_rect(band, Color(0.03, 0.022, 0.018, 0.86 * alpha))
	for y: float in [band.position.y, band.end.y - 8.0]:
		FoundryArt.hazard(_panel, Rect2(0.0, y, view.x, 8.0), _over_time * 30.0, 0.8 * alpha)
	if _over_time < 0.1:
		return
	var fall := ease(clampf((_over_time - 0.1) / (STAMP - 0.1), 0.0, 1.0), 3.0)
	var hot := exp(-maxf(_over_time - STAMP, 0.0) * 2.4)
	var badge := at + Vector2(0.0, -30.0)
	if _stamped:
		FoundryArt.halo(_panel, badge, 52.0, FoundryArt.heat_color(0.8) if good else BAD, 2.6 * hot * alpha)
		var ring := 1.0 - exp(-(_over_time - STAMP) * 4.0)
		_panel.draw_arc(badge, 50.0 + 210.0 * ring, 0.0, TAU, 72, Color(FoundryArt.PALE if good else BAD, 0.7 * (1.0 - ring)), 4.0 * (1.0 - ring) + 0.5, true)
	if alpha > 0.5:
		DagboreEmblem.draw_badge(_panel, badge, 32.0 * lerpf(3.2, 1.0, fall), (1.0 - fall) * 0.8)
	if not _stamped:
		return
	_panel.draw_circle(badge, 46.0, Color(1.0, 0.45, 0.1, 0.55 * hot), true, -1.0, true)
	var since := _over_time - STAMP
	FoundryArt.cast(_panel, at + Vector2(0.0, 62.0), _verdict, 32, Color(FoundryArt.PALE.lerp(FoundryArt.BRASS, minf(since, 1.0)) if good else BAD, alpha), 4)
	for i in 3:
		var got := i < studs(_grade)
		var lit := clampf((since - 0.18 - i * 0.16) / 0.12, 0.0, 1.0) if got else 0.0
		FoundryArt.lamp(_panel, at + Vector2((i - 1) * 40.0, 88.0), 8.0 + 5.0 * sin(lit * PI), DagboreEmblem.EMBER, lit * alpha)
