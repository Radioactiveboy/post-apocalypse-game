class_name RideScreen
extends LoadingScreen
## The loading card for a journey rather than a doorway: the area loads
## behind a moving picture of the ride. CARRIER looks out through the crew
## carrier's slits at the hive going by; CAGE stands you in the shaft cage
## with the rock running past and the depth counting on the wall.
##
## AreaLoader takes one in place of its own card (enter()'s and leave()'s
## `ride`). It lasts `seconds`; E hurries it along once there's something to
## arrive in.

enum Kind { CARRIER, CAGE }

const DUSK := Color(0.42, 0.20, 0.08)
const HAZE := Color(0.72, 0.36, 0.13)
const STEEL := Color(0.055, 0.047, 0.042)
const RIM := Color(0.42, 0.25, 0.12)
const LAMP := Color(1.0, 0.72, 0.36)
const ROCK := Color(0.115, 0.088, 0.07)
const HURRY := 7.0

var kind := Kind.CARRIER
var seconds := 7.0
## Metres at the start and end of a cage ride.
var depth := Vector2(0.0, 11000.0)
## The words along the route, first stop to last (carrier).
var stops: Array[String] = ["HAPPY HEIGHTS", "CARGO SPINE", "TIP 40", "DEPOT 9"]
var lines := []

var _view: Control
var _time := 0.0
var _travelled := 0.0
var _hurried := false
var _running: Tween
var _hum: AudioStreamPlayer


static func carrier(from_home: bool) -> RideScreen:
	var ride := RideScreen.new()
	ride.kind = Kind.CARRIER
	if not from_home:
		ride.stops.reverse()
	ride.lines = ["Nobody talks on the way out.", "Somebody has scratched a tally into the bench. It stops at nineteen.", "The heater works. That's the only nice thing anyone's said about it."] if from_home else ["Somebody's asleep on your shoulder. You let them.", "Half the seats are empty on the way back. You try not to count."]
	return ride


static func cage(down: bool) -> RideScreen:
	var ride := RideScreen.new()
	ride.kind = Kind.CAGE
	ride.seconds = 8.0
	ride.depth = Vector2(0.0, 11000.0) if down else Vector2(11000.0, 0.0)
	ride.lines = ["Swallow when your ears hurt. Then keep swallowing.", "Eleven kilometres. The rope is inspected annually."] if down else ["The air gets thinner and colder and better.", "You can taste the rock for the first two thousand metres."]
	return ride


func _ready() -> void:
	super._ready()
	_view = Control.new()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.clip_contents = true
	_view.draw.connect(_draw_view)
	_root.add_child(_view)
	# Over the plain card, under its words.
	_root.move_child(_view, 2)
	_hum = AudioStreamPlayer.new()
	var stream := (load("res://assets/audio/dagbore/%s.ogg" % ("carrier_loop" if kind == Kind.CARRIER else "cage_loop")) as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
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


func show_card(title: String, subtitle: String) -> void:
	_hum.play()
	create_tween().tween_property(_hum, "volume_db", -7.0, 0.8)
	# super.show_card() picks a motto; a ride has its own things to say.
	(func() -> void: _motto.text = lines.pick_random()).call_deferred()
	await super.show_card(title, subtitle)


func progress(to: float, over: float) -> void:
	_running = create_tween()
	_running.tween_property(_bar, "value", to * 100.0, over)
	if _hurried:
		_running.set_speed_scale(HURRY)
	await _running.finished


func hide_card() -> void:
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
	# Pulls away gently and slows at the end.
	var along := _bar.value / 100.0
	var speed := clampf(_time / 1.6, 0.15, 1.0) * clampf((1.0 - along) * 6.0, 0.12, 1.0)
	_travelled += delta * speed * (2.5 if _hurried else 1.0)
	_view.queue_redraw()


# --- The view ---------------------------------------------------------------

func _draw_view() -> void:
	if kind == Kind.CARRIER:
		_draw_carrier()
	else:
		_draw_cage()
	# Dark at the foot, for the words.
	var size := _view.size
	var top := size.y * 0.6
	_view.draw_polygon(PackedVector2Array([Vector2(0, top), Vector2(size.x, top), size, Vector2(0, size.y)]),
		PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.88), Color(0, 0, 0, 0.88)]))


static func _roll(a: int, b: int) -> float:
	return float(absi(hash(Vector2i(a, b))) % 1000) / 1000.0


func _draw_carrier() -> void:
	var size := _view.size
	var unit := size.y / 720.0
	var bump := sin(_time * 9.0) * 1.4 + (7.0 if fmod(_time, 1.13) < 0.07 else 0.0)
	var horizon := size.y * 0.52
	_view.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, horizon), Vector2(0, horizon)]),
		PackedColorArray([Color(0.09, 0.05, 0.035), Color(0.09, 0.05, 0.035), HAZE, HAZE]))
	# Stacks of hive, slowest furthest off.
	for layer in 4:
		var near := layer / 3.0
		var pace := lerpf(26.0, 330.0, near * near) * unit
		var pitch := lerpf(120.0, 300.0, near) * unit
		var shade := HAZE.lerp(STEEL, 0.35 + 0.62 * near)
		var offset := _travelled * pace
		var first := int(floor(offset / pitch)) - 1
		for i in range(first, first + int(size.x / pitch) + 4):
			var x := i * pitch - offset
			var width := pitch * (0.45 + 0.45 * _roll(i, layer))
			var tall := (120.0 + 280.0 * _roll(i, layer + 10)) * unit * lerpf(0.8, 1.35, near)
			var block := Rect2(x, horizon - tall + near * 90.0 * unit, width, size.y)
			_view.draw_rect(block, shade)
			if _roll(i, layer + 20) > 0.5:
				_view.draw_rect(Rect2(x + width * 0.3, block.position.y - 26 * unit, 5 * unit, 26 * unit), shade)
			if layer < 1:
				continue
			for k in 14:
				if _roll(i * 31 + k, layer + 30) > 0.45:
					var at := Vector2(x + width * (0.12 + 0.7 * _roll(i * 7 + k, layer)), block.position.y + (18.0 + 25.0 * k) * unit)
					_view.draw_rect(Rect2(at, Vector2(5, 7) * unit * (0.6 + near)), LAMP * Color(1, 1, 1, 0.35 + 0.4 * _roll(k, i)))
	# Lamp posts and the wash each throws as it goes by.
	var gap := 760.0 * unit
	var run := _travelled * 1150.0 * unit
	var wash := 0.0
	for i in range(int(run / gap) - 1, int((run + size.x) / gap) + 2):
		var x := i * gap - run
		_view.draw_rect(Rect2(x, 0, 26 * unit, size.y), STEEL)
		_view.draw_circle(Vector2(x + 13 * unit, 150 * unit), 60 * unit, LAMP * Color(1, 1, 1, 0.10))
		_view.draw_circle(Vector2(x + 13 * unit, 150 * unit), 13 * unit, LAMP)
		wash = maxf(wash, 1.0 - absf(x - size.x * 0.5) / (size.x * 0.32))
	# The inside of the carrier: a wall of plate with three barred slits in it.
	var top := 118.0 * unit + bump
	var tall := 236.0 * unit
	var inside := STEEL.lerp(RIM, 0.12 + 0.22 * clampf(wash, 0.0, 1.0))
	_view.draw_rect(Rect2(0, -20, size.x, top + 20), inside)
	_view.draw_rect(Rect2(0, top + tall, size.x, size.y), inside)
	var slit := size.x / 3.0
	for i in 4:
		var post := Rect2(i * slit - 46 * unit, top - 2, 92 * unit, tall + 4)
		_view.draw_rect(post, inside)
		_view.draw_rect(Rect2(post.position + Vector2(38 * unit, -top), Vector2(16 * unit, size.y)), inside.lightened(0.05))
		for k in 9:
			_view.draw_circle(Vector2(post.position.x + 46 * unit, k * 84 * unit + bump), 3.4 * unit, RIM)
	for i in 3:
		var pane := Rect2(i * slit + 46 * unit, top, slit - 92 * unit, tall)
		_view.draw_rect(pane, RIM * Color(1, 1, 1, 0.9), false, 5 * unit)
		for b in range(1, 6):
			_view.draw_rect(Rect2(pane.position.x + pane.size.x * b / 6.0 - 4 * unit, top, 8 * unit, tall), STEEL)
	# The crew on the bench under the slits, nodding with the road.
	for i in 8:
		var sway := sin(_time * 1.7 + i * 0.9) * 5.0 * unit + bump * 0.7
		_draw_hand(Vector2((i + 0.5 + 0.18 * (_roll(i, 3) - 0.5)) * size.x / 8.0 + sway, top + tall + (46.0 + 26.0 * _roll(i, 5)) * unit), unit * 1.15, _roll(i, 8) > 0.35, inside.darkened(0.55), wash)
	_draw_route(unit)


## Somebody in silhouette from the chest up, hard hat or hood.
func _draw_hand(at: Vector2, unit: float, helmet: bool, color: Color, lit: float) -> void:
	var shoulders := PackedVector2Array([Vector2(-78, 300), Vector2(-80, 96), Vector2(-58, 62), Vector2(-20, 46), Vector2(20, 46), Vector2(58, 62), Vector2(80, 96), Vector2(78, 300)])
	for i in shoulders.size():
		shoulders[i] = at + shoulders[i] * unit
	_view.draw_colored_polygon(shoulders, color)
	_view.draw_circle(at, 31 * unit, color)
	_view.draw_rect(Rect2(at + Vector2(-13, 20) * unit, Vector2(26, 34) * unit), color)
	if helmet:
		_view.draw_circle(at + Vector2(0, -8) * unit, 36 * unit, color)
		_view.draw_rect(Rect2(at + Vector2(-46, -12) * unit, Vector2(92, 9) * unit), color)
		_view.draw_circle(at + Vector2(0, -22) * unit, 7 * unit, LAMP * Color(1, 1, 1, 0.4))
	var edge := LAMP * Color(1, 1, 1, 0.12 + 0.4 * clampf(lit, 0.0, 1.0))
	_view.draw_arc(at + Vector2(0, -8 if helmet else 0) * unit, (36.0 if helmet else 31.0) * unit, PI * 1.1, PI * 1.9, 18, edge, 2.5 * unit)


## The line of stops along the top, with a lamp for where you are.
func _draw_route(unit: float) -> void:
	var font := MenuStyle.font(700)
	var left := 90.0 * unit
	var right := _view.size.x - 90.0 * unit
	var y := 58.0 * unit
	var along := _bar.value / 100.0
	_view.draw_line(Vector2(left, y), Vector2(right, y), RIM, 3 * unit)
	_view.draw_line(Vector2(left, y), Vector2(lerpf(left, right, along), y), DagboreEmblem.EMBER, 3 * unit)
	for i in stops.size():
		var part := float(i) / (stops.size() - 1)
		var x := lerpf(left, right, part)
		_view.draw_circle(Vector2(x, y), 8 * unit, DagboreEmblem.EMBER if along >= part - 0.01 else RIM)
		var text_size := font.get_string_size(stops[i], HORIZONTAL_ALIGNMENT_LEFT, -1, int(13 * unit))
		var text_x := clampf(x - text_size.x / 2.0, 40 * unit, _view.size.x - text_size.x - 40 * unit)
		_view.draw_string(font, Vector2(text_x, y + 30 * unit), stops[i], HORIZONTAL_ALIGNMENT_LEFT, -1, int(13 * unit), DagboreEmblem.HORN_COLOR)


func _draw_cage() -> void:
	var size := _view.size
	var unit := size.y / 720.0
	var falling := depth.y > depth.x
	var along := _bar.value / 100.0
	var run := _travelled * 1500.0 * unit * (-1.0 if falling else 1.0)
	var shake := Vector2(sin(_time * 23.0), cos(_time * 31.0)) * 1.3 * unit
	_view.draw_rect(Rect2(Vector2.ZERO, size), ROCK)
	# Rock in ragged beds, each its own shade.
	var bed := 96.0 * unit
	var first := int(floor(-run / bed)) - 1
	for i in range(first, first + int(size.y / bed) + 4):
		var y := i * bed + run
		var points := PackedVector2Array()
		for k in 17:
			points.append(Vector2(size.x * k / 16.0, y + (_roll(i, k) - 0.5) * 46.0 * unit))
		var lower := PackedVector2Array()
		for k in range(16, -1, -1):
			lower.append(Vector2(size.x * k / 16.0, y + bed + (_roll(i + 1, k) - 0.5) * 46.0 * unit))
		var shade := ROCK.lerp(Color(0.24, 0.17, 0.12), _roll(i, 40)) if _roll(i, 41) < 0.85 else Color(0.30, 0.17, 0.08)
		_view.draw_colored_polygon(points + lower, shade.darkened(0.35 * along if falling else 0.35 * (1.0 - along)))
		_view.draw_polyline(points, Color(0, 0, 0, 0.5), 3 * unit)
	# Guide rails, rings of steel, and a lamp on every other ring.
	for x: float in [0.17, 0.83]:
		_view.draw_rect(Rect2(size.x * x - 13 * unit, 0, 26 * unit, size.y), STEEL)
		_view.draw_rect(Rect2(size.x * x - 13 * unit, 0, 4 * unit, size.y), RIM)
	var ring := 420.0 * unit
	var wash := 0.0
	for i in range(int(floor(-run / ring)) - 1, int((-run + size.y) / ring) + 2):
		var y := i * ring + run
		_view.draw_rect(Rect2(0, y, size.x, 24 * unit), STEEL)
		_view.draw_rect(Rect2(0, y, size.x, 3 * unit), RIM)
		if posmod(i, 2) == 0:
			var lamp := Vector2(size.x * 0.5, y + 44 * unit)
			_view.draw_circle(lamp, 150 * unit, LAMP * Color(1, 1, 1, 0.05))
			_view.draw_circle(lamp, 78 * unit, LAMP * Color(1, 1, 1, 0.10))
			_view.draw_circle(lamp, 15 * unit, LAMP)
			wash = maxf(wash, 1.0 - absf(lamp.y - size.y * 0.4) / (size.y * 0.5))
	# The cage: posts, a lattice gate, the roof, and backs in front of you.
	var frame := STEEL.lerp(RIM, 0.1 + 0.3 * clampf(wash, 0.0, 1.0))
	for k in 23:
		var x := size.x * k / 22.0 + shake.x
		_view.draw_line(Vector2(x - 90 * unit, 0), Vector2(x + 90 * unit, size.y), frame, 5 * unit)
		_view.draw_line(Vector2(x + 90 * unit, 0), Vector2(x - 90 * unit, size.y), frame, 5 * unit)
	for x: float in [0.0, 0.335, 0.665, 1.0]:
		_view.draw_rect(Rect2(size.x * x - 22 * unit + shake.x, 0, 44 * unit, size.y), frame)
	_view.draw_rect(Rect2(0, 0, size.x, 74 * unit + shake.y), frame)
	_view.draw_rect(Rect2(0, 74 * unit + shake.y, size.x, 5 * unit), RIM)
	for i in 6:
		_draw_hand(Vector2((i + 0.5) * size.x / 6.0 + (_roll(i, 60) - 0.5) * 70 * unit, (440.0 + 50.0 * _roll(i, 61)) * unit) + shake * 2.0, unit * 1.5, _roll(i, 62) > 0.2, Color(0.02, 0.017, 0.015), wash)
	# The depth, on a drum over the gate.
	var font := MenuStyle.font(900)
	var metres := int(lerpf(depth.x, depth.y, along))
	var text := "%s M" % _thousands(metres)
	var plate := Rect2(size.x * 0.5 - 170 * unit, 12 * unit + shake.y, 340 * unit, 58 * unit)
	_view.draw_rect(plate, Color(0.02, 0.015, 0.012))
	_view.draw_rect(plate, DagboreEmblem.BRONZE, false, 3 * unit)
	_view.draw_string(font, plate.position + Vector2(0, 43 * unit), text, HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, int(36 * unit), DagboreEmblem.EMBER)


static func _thousands(value: int) -> String:
	return "%d,%03d" % [value / 1000, value % 1000] if value >= 1000 else str(value)
