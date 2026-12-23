class_name StationGame
extends Node3D
## A job on the Foundry 9 line, played at the station itself: the camera
## swings round to it, and the props you see are what's being worked. For
## each job there's a kind of this (BlastGame, SkimGame, PourGame,
## StackGame), which reads `holding` and nudge() and draws its own gauge.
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
const OVER_TIME := 2.0
const STEER_SPEED := 1.9
const MOUSE_SPEED := 0.0042
const GOOD := Color(0.55, 0.95, 0.5)
const BAD := Color(1.0, 0.32, 0.18)
const PAPER := Color(0.9, 0.82, 0.68)

## What's on the panel: the job, and how it's done.
var title := ""
var how := ""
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


## The gauge, in a box `area` of the panel. `unit` is a pixel at 720p.
func _draw_gauge(_canvas: Control, _area: Rect2, _unit: float) -> void:
	pass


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
	FoundryKit.play(self, "good" if _grade >= 0.5 else "bad", Vector3(0.0, 1.4, 0.5), 2.0)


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
	_panel.queue_redraw()
	if state == State.OVER:
		_over_time += delta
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


# --- The panel -----------------------------------------------------------------------

func _build_panel() -> void:
	_hud = CanvasLayer.new()
	_hud.name = "StationPanel"
	_hud.layer = 6
	add_child(_hud)
	_panel = Control.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.draw.connect(_draw_panel)
	_hud.add_child(_panel)


func _draw_panel() -> void:
	var unit := _panel.size.y / 720.0
	var font := MenuStyle.font(800)
	var wide := minf(620.0 * unit, _panel.size.x - 40.0 * unit)
	var plate := Rect2((_panel.size.x - wide) / 2.0, _panel.size.y - 206.0 * unit, wide, 184.0 * unit)
	_panel.draw_rect(plate, Color(0.03, 0.025, 0.02, 0.84))
	_panel.draw_rect(plate, DagboreEmblem.BRONZE_DARK, false, 2.0 * unit)
	_panel.draw_rect(Rect2(plate.position, Vector2(plate.size.x, 4.0 * unit)), DagboreEmblem.EMBER)
	_panel.draw_string(font, plate.position + Vector2(20.0, 32.0) * unit, title, HORIZONTAL_ALIGNMENT_LEFT, -1, int(19 * unit), DagboreEmblem.HORN_COLOR)
	_panel.draw_string(font, plate.position + Vector2(20.0 * unit, 32.0 * unit), "[ESC] STEP AWAY", HORIZONTAL_ALIGNMENT_RIGHT, plate.size.x - 40.0 * unit, int(11 * unit), UiStyle.TEXT_DIM)
	if state == State.OVER:
		var size := int(30 * unit)
		_panel.draw_string(font, plate.position + Vector2(0.0, 100.0 * unit), _verdict, HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, size, GOOD if _grade >= 0.5 else BAD)
		return
	_panel.draw_multiline_string(MenuStyle.font(500), plate.position + Vector2(20.0, 54.0) * unit, how, HORIZONTAL_ALIGNMENT_LEFT, plate.size.x - 40.0 * unit, int(14 * unit), 2, PAPER)
	_draw_gauge(_panel, Rect2(plate.position + Vector2(20.0, 88.0) * unit, plate.size - Vector2(40.0, 106.0) * unit), unit)


## A bar with a good stretch marked on it (`band`, from and to) and a needle.
func _draw_bar(area: Rect2, value: float, band: Vector2, fill: Color, unit: float) -> void:
	_panel.draw_rect(area, Color(0.08, 0.06, 0.05))
	_panel.draw_rect(Rect2(area.position, Vector2(area.size.x * clampf(value, 0.0, 1.0), area.size.y)), fill)
	if band.y > band.x:
		var good := Rect2(area.position.x + area.size.x * band.x, area.position.y, area.size.x * (band.y - band.x), area.size.y)
		_panel.draw_rect(good, Color(GOOD, 0.32))
		_panel.draw_rect(good.grow(1.5 * unit), GOOD, false, 2.0 * unit)
	_panel.draw_rect(area, DagboreEmblem.BRONZE, false, 1.5 * unit)
	var x := area.position.x + area.size.x * clampf(value, 0.0, 1.0)
	_panel.draw_line(Vector2(x, area.position.y - 5.0 * unit), Vector2(x, area.end.y + 5.0 * unit), Color.WHITE, 3.0 * unit)


func _caption(at: Vector2, text: String, unit: float, color := PAPER, size := 12) -> void:
	_panel.draw_string(MenuStyle.font(800), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size * unit), color)
