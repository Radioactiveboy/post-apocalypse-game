class_name RideScreen
extends LoadingScreen
## The loading card for a journey rather than a doorway: the area loads
## behind a film of the ride, shot live in a small world of its own (a
## RideStage). CARRIER is the causeway out to the depot (CarrierRide); CAGE
## is the drop down Deep Shaft 7 (CageRide), with the depth counting; CLIMB
## is on foot, up through the Kings' defences to Floor 3 (StairClimb), and
## the one that isn't on a set: it's filmed in the game's own view, up there.
##
## AreaLoader takes one in place of its own card (enter()'s and leave()'s
## `ride`). It lasts `seconds`; E hurries it along once there's something to
## arrive in. The game's own view isn't drawn while the film's running, so
## there's only ever one to render.

enum Kind { CARRIER, CAGE, CLIMB }

## What runs under each, by Kind.
const HUMS: Array[String] = ["dagbore/carrier_loop", "dagbore/cage_loop", "ambience/megablock_drone"]
const RIM := Color(0.42, 0.25, 0.12)
const HURRY := 6.0
## The game's own view comes back this near the end, to be ready behind the card.
const READY_AT := 0.95
## The black bars top and bottom, as a part of the screen's height.
const BARS := 0.085

var kind := Kind.CARRIER
var seconds := 12.0
## Metres at the start and end of a cage ride.
var depth := Vector2(0.0, 11000.0)
## The words along the route, first stop to last (carrier, climb).
var stops: Array[String] = ["HAPPY HEIGHTS", "CARGO SPINE", "TIP 40", "DEPOT 9"]
var lines := []
var stage: RideStage

var _view: SubViewportContainer
var _over: Control
var _time := 0.0
## How far along the film is. Follows the bar, without its jumps.
var _along := 0.0
var _hurried := false
var _running: Tween
var _hum: AudioStreamPlayer
var _game_view: Viewport


static func carrier(from_home: bool) -> RideScreen:
	var ride := RideScreen.new()
	ride.kind = Kind.CARRIER
	ride.seconds = 16.0
	if not from_home:
		ride.stops.reverse()
	ride.lines = ["Nobody talks on the way out.", "Somebody has scratched a tally into the bench. It stops at nineteen.", "The heater works. That's the only nice thing anyone's said about it."] if from_home else ["Somebody's asleep on your shoulder. You let them.", "Half the seats are empty on the way back. You try not to count."]
	return ride


static func cage(down: bool) -> RideScreen:
	var ride := RideScreen.new()
	ride.kind = Kind.CAGE
	ride.seconds = 13.0
	ride.depth = Vector2(0.0, 11000.0) if down else Vector2(11000.0, 0.0)
	ride.lines = ["Swallow when your ears hurt. Then keep swallowing.", "Eleven kilometres. The rope is inspected annually."] if down else ["The air gets thinner and colder and better.", "You can taste the rock for the first two thousand metres."]
	return ride


static func climb() -> RideScreen:
	var ride := RideScreen.new()
	ride.kind = Kind.CLIMB
	ride.seconds = 15.0
	ride.stops = ["FLOOR 2", "THE GATE", "THE TURN", "FLOOR 3"]
	ride.lines = ["Say \"Brick sent me\" BEFORE you go round the corner."]
	return ride


func _ready() -> void:
	super._ready()
	_game_view = get_viewport()
	if kind == Kind.CLIMB:
		stage = StairClimb.new()
		add_child(stage)
		# Nothing between that and the game's view.
		for k in 4:
			(_root.get_child(k) as CanvasItem).visible = false
	else:
		_build_set()
	_over = Control.new()
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(_draw_over)
	_root.add_child(_over)
	# Over the plain card, under its words.
	_root.move_child(_over, 4)
	if _view:
		_root.move_child(_view, 4)
	_hum = AudioStreamPlayer.new()
	var stream := (load("res://assets/audio/%s.ogg" % HUMS[kind]) as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
	stream.loop = true
	_hum.stream = stream
	_hum.bus = &"SFX"
	_hum.volume_db = -60.0
	add_child(_hum)
	var hint := UiStyle.title("[E] Hurry along", 12, UiStyle.TEXT_DIM)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 60)
	hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_root.add_child(hint)
	_cog.visible = false


## A world of its own to film in.
func _build_set() -> void:
	_view = SubViewportContainer.new()
	_view.stretch = true
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_view)
	var film := SubViewport.new()
	film.name = "Film"
	film.own_world_3d = true
	film.handle_input_locally = false
	film.msaa_3d = _game_view.msaa_3d
	film.screen_space_aa = _game_view.screen_space_aa
	film.scaling_3d_scale = _game_view.scaling_3d_scale
	film.positional_shadow_atlas_size = 0
	_view.add_child(film)
	if kind == Kind.CARRIER:
		var road := CarrierRide.new()
		road.from_home = stops[0] == "HAPPY HEIGHTS"
		stage = road
	else:
		var shaft := CageRide.new()
		shaft.down = depth.y > depth.x
		stage = shaft
	film.add_child(stage)


func _exit_tree() -> void:
	_game_view.disable_3d = false


func show_card(title: String, subtitle: String, line := "") -> void:
	_hum.play()
	create_tween().tween_property(_hum, "volume_db", -7.0, 0.8)
	# A ride has its own things to say.
	await super.show_card(title, subtitle, line if line != "" else String(lines.pick_random()))
	_game_view.disable_3d = kind != Kind.CLIMB


func progress(to: float, over: float) -> void:
	_running = create_tween()
	_running.tween_property(_bar, "value", to * 100.0, over)
	if _hurried:
		_running.set_speed_scale(HURRY)
	await _running.finished


func hide_card() -> void:
	_game_view.disable_3d = false
	stage.finish()
	create_tween().tween_property(_hum, "volume_db", -60.0, FADE * 1.5)
	await super.hide_card()
	_hum.stop()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("interact") and _time > 0.6:
		_hurried = true
		get_viewport().set_input_as_handled()
		if _running and _running.is_running():
			_running.set_speed_scale(HURRY)


func _process(delta: float) -> void:
	super(delta)
	if not visible:
		return
	_time += delta
	var bar := _bar.value / 100.0
	_along = lerpf(_along, bar, 1.0 - exp(-delta * (8.0 if _hurried or bar >= 1.0 else 2.5)))
	if bar >= READY_AT:
		_game_view.disable_3d = false
	stage.move(_along, minf(delta, 0.1))
	_over.queue_redraw()


# --- Over the film ----------------------------------------------------------

func _draw_over() -> void:
	var size := _over.size
	var unit := size.y / 720.0
	# Dark at the foot, for the words.
	var top := size.y * 0.56
	_over.draw_polygon(PackedVector2Array([Vector2(0, top), Vector2(size.x, top), size, Vector2(0, size.y)]),
		PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.86), Color(0, 0, 0, 0.86)]))
	if stage.blink > 0.0:
		_over.draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, stage.blink))
	for y: float in [0.0, size.y * (1.0 - BARS)]:
		_over.draw_rect(Rect2(0.0, y, size.x, size.y * BARS), Color.BLACK)
	if kind != Kind.CAGE:
		_draw_route(unit)
	else:
		_draw_depth(unit)


## The line of stops along the top, with a lamp for where you are.
func _draw_route(unit: float) -> void:
	var font := MenuStyle.font(700)
	var left := 90.0 * unit
	var right := _over.size.x - 90.0 * unit
	var y := 22.0 * unit
	_over.draw_line(Vector2(left, y), Vector2(right, y), RIM, 3 * unit)
	_over.draw_line(Vector2(left, y), Vector2(lerpf(left, right, _along), y), DagboreEmblem.EMBER, 3 * unit)
	for i in stops.size():
		var part := float(i) / (stops.size() - 1)
		var x := lerpf(left, right, part)
		_over.draw_circle(Vector2(x, y), 7 * unit, DagboreEmblem.EMBER if _along >= part - 0.01 else RIM)
		var text_size := font.get_string_size(stops[i], HORIZONTAL_ALIGNMENT_LEFT, -1, int(12 * unit))
		var text_x := clampf(x - text_size.x / 2.0, 40 * unit, _over.size.x - text_size.x - 40 * unit)
		_over.draw_string(font, Vector2(text_x, y + 25 * unit), stops[i], HORIZONTAL_ALIGNMENT_LEFT, -1, int(12 * unit), DagboreEmblem.HORN_COLOR)


## How deep it is by now, on a drum at the top.
func _draw_depth(unit: float) -> void:
	var font := MenuStyle.font(900)
	var text := "%s M" % _thousands(int(lerpf(depth.x, depth.y, smoothstep(0.0, 1.0, _along))))
	var plate := Rect2(_over.size.x * 0.5 - 150 * unit, 10 * unit, 300 * unit, 52 * unit)
	_over.draw_rect(plate, Color(0.02, 0.015, 0.012))
	_over.draw_rect(plate, DagboreEmblem.BRONZE, false, 3 * unit)
	_over.draw_string(font, plate.position + Vector2(0, 38 * unit), text, HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, int(32 * unit), DagboreEmblem.EMBER)


static func _thousands(value: int) -> String:
	return "%d,%03d" % [value / 1000, value % 1000] if value >= 1000 else str(value)
