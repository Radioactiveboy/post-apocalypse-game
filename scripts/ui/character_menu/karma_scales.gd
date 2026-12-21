class_name KarmaScales
extends Control
## A holographic set of balance scales, drawn in code. Bad deeds load the
## left pan, good deeds the right; the beam springs towards the side that's
## heavier, flexing under load and as it swings, and the pans sway on their
## chains. Call show_karma() whenever the weights change and kick() to give
## it a nudge (it calibrates with a wobble each time it's shown).

const GOOD := Color(0.4, 0.92, 0.85)
const BAD := Color(0.96, 0.3, 0.24)
const FRAME := Color(0.9, 0.72, 0.38)
const GRID := Color(0.4, 0.85, 0.88, 0.06)

## Furthest the beam tips either way (radians).
const MAX_ANGLE := 0.34
## However hard it's shoved, the beam stops against its end stops here.
const STOP_ANGLE := 0.5
## The gauge's arc reaches this far either side of upright (radians).
const GAUGE_SPAN := 0.95
## Beam spring: stiffness and damping. Underdamped so it bounces a little.
const BEAM_STIFFNESS := 24.0
const BEAM_DAMPING := 3.4
## Pans swing as pendulums of this strength, with this damping.
const SWING_GRAVITY := 1100.0
const SWING_DAMPING := 1.6
## A pan bobs on its chains when a weight lands in it.
const BOB_STIFFNESS := 160.0
const BOB_DAMPING := 9.0
## Most blocks shown on one pan, and how much weight each stands for.
const MAX_BLOCKS := 15
const WEIGHT_PER_BLOCK := 5
const BLOCK_ROWS: Array[int] = [5, 4, 3, 2, 1]
const BLOCK_SIZE := Vector2(18, 13)
const BLOCK_FALL := 1400.0

var _tilt := 0.0
var _weights := [0, 0]  # bad, good
var _angle := 0.0
var _velocity := 0.0
var _swing := [0.0, 0.0]
var _swing_velocity := [0.0, 0.0]
var _bob := [0.0, 0.0]
var _bob_velocity := [0.0, 0.0]
var _end_velocity := [Vector2.ZERO, Vector2.ZERO]
var _last_end := [Vector2.ZERO, Vector2.ZERO]
var _has_last_end := false
## Blocks on each pan: each is the height it still has to fall (0 once landed).
var _blocks := [[], []]
var _time := 0.0
var _font: Font


func _init() -> void:
	custom_minimum_size = Vector2(520, 380)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_font = MenuStyle.font(600, 2)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
		_has_last_end = false
		kick(1.4)


## Sets the weight on each pan and which way the beam should lean (-1 to 1).
func show_karma(bad: int, good: int, tilt: float) -> void:
	_weights = [bad, good]
	_tilt = clampf(tilt, -1.0, 1.0)
	for side in 2:
		var wanted := _block_count(_weights[side])
		var blocks: Array = _blocks[side]
		var dropping := 0
		while blocks.size() < wanted:
			# New blocks drop in from above, one after another.
			blocks.append(240.0 + 70.0 * dropping)
			dropping += 1
		while blocks.size() > wanted:
			blocks.pop_back()


## Shoves the beam: positive tips it towards the good side.
func kick(strength: float) -> void:
	_velocity += strength * (1.0 if randf() < 0.5 else -1.0) if is_zero_approx(_tilt) else strength * -signf(_tilt)


func _block_count(weight: int) -> int:
	if weight <= 0:
		return 0
	return mini(ceili(float(weight) / WEIGHT_PER_BLOCK), MAX_BLOCKS)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	delta = minf(delta, 1.0 / 30.0)
	_time += delta

	# The beam springs towards its lean.
	var target := _tilt * MAX_ANGLE
	_velocity += (BEAM_STIFFNESS * (target - _angle) - BEAM_DAMPING * _velocity) * delta
	_angle += _velocity * delta
	if absf(_angle) > STOP_ANGLE:
		_angle = signf(_angle) * STOP_ANGLE
		_velocity *= -0.3

	var hang := _hang_length()
	for side in 2:
		# Pans swing from the ends of the beam like pendulums.
		var end := _beam_point(-1.0 if side == 0 else 1.0)
		if _has_last_end:
			var velocity: Vector2 = (end - _last_end[side]) / delta
			var push: Vector2 = (velocity - _end_velocity[side]) / delta
			_end_velocity[side] = velocity
			_swing_velocity[side] -= push.x * cos(_swing[side]) / hang * delta
		_last_end[side] = end
		_swing_velocity[side] += (-SWING_GRAVITY / hang * sin(_swing[side]) - SWING_DAMPING * _swing_velocity[side]) * delta
		_swing[side] = clampf(_swing[side] + _swing_velocity[side] * delta, -0.6, 0.6)

		# Falling blocks land with a bump that bobs the pan.
		var blocks: Array = _blocks[side]
		for i in blocks.size():
			var height: float = blocks[i]
			if height <= 0.0:
				continue
			height -= BLOCK_FALL * delta
			if height <= 0.0:
				height = 0.0
				_bob_velocity[side] += 90.0
				_velocity += 0.06 * (1.0 if side == 1 else -1.0)
			blocks[i] = height
		_bob_velocity[side] += (-BOB_STIFFNESS * _bob[side] - BOB_DAMPING * _bob_velocity[side]) * delta
		_bob[side] += _bob_velocity[side] * delta
	_has_last_end = true
	queue_redraw()


# --- Geometry ------------------------------------------------------------------

func _pivot() -> Vector2:
	return Vector2(size.x * 0.5, size.y * 0.3)


func _half_length() -> float:
	return minf(size.x * 0.36, 250.0)


func _hang_length() -> float:
	return maxf(size.y * 0.36, 90.0)


## A point along the beam, from -1 (bad end) to 1 (good end). The beam droops
## at the ends under the load and bends against the way it's swinging.
func _beam_point(along: float) -> Vector2:
	var weight_load := clampf(float(_weights[0] + _weights[1]) / 150.0, 0.0, 1.0)
	var droop := (4.0 + 7.0 * weight_load) * along * along
	var bend := clampf(-_velocity * 9.0, -14.0, 14.0) * along * absf(along)
	var local := Vector2(along * _half_length(), droop + bend)
	return _pivot() + local.rotated(_angle)


func _pan_centre(side: int) -> Vector2:
	var end := _beam_point(-1.0 if side == 0 else 1.0)
	return end + Vector2(0.0, _hang_length() + _bob[side]).rotated(_swing[side])


# --- Drawing -------------------------------------------------------------------

func _draw() -> void:
	var flicker := 0.94 + 0.06 * sin(_time * 23.0) * sin(_time * 3.1)
	_draw_backdrop()
	_draw_gauge(flicker)
	_draw_pillar(flicker)
	for side in 2:
		_draw_pan(side, flicker)
	_draw_beam(flicker)
	_draw_scan()


func _draw_backdrop() -> void:
	var step := 28.0
	var x := fmod(size.x * 0.5, step)
	while x < size.x:
		draw_line(Vector2(x, 0), Vector2(x, size.y), GRID, 1.0)
		x += step
	var y := fmod(_pivot().y, step)
	while y < size.y:
		draw_line(Vector2(0, y), Vector2(size.x, y), GRID, 1.0)
		y += step
	# A soft pool of light behind the pivot, tinted by the lean.
	var tint := _lean_color()
	for i in 6:
		draw_circle(_pivot(), 150.0 - i * 22.0, Color(tint, 0.018 + i * 0.006))


func _draw_gauge(flicker: float) -> void:
	var centre := _pivot()
	var radius := 118.0
	var span := GAUGE_SPAN
	# Coloured arc from BAD on the left to GOOD on the right.
	var segments := 40
	for i in segments:
		var a0 := -PI * 0.5 - span + 2.0 * span * i / segments
		var a1 := -PI * 0.5 - span + 2.0 * span * (i + 1) / segments
		var t := float(i) / (segments - 1)
		var color := BAD.lerp(Color(0.8, 0.78, 0.72), clampf(t * 2.0, 0.0, 1.0)) if t < 0.5 else Color(0.8, 0.78, 0.72).lerp(GOOD, (t - 0.5) * 2.0)
		draw_line(centre + Vector2.from_angle(a0) * radius, centre + Vector2.from_angle(a1) * radius, Color(color, 0.75 * flicker), 3.0, true)
	for i in 21:
		var a := -PI * 0.5 - span + 2.0 * span * i / 20.0
		var long := i % 5 == 0
		var inner := radius - (12.0 if long else 6.0)
		draw_line(centre + Vector2.from_angle(a) * inner, centre + Vector2.from_angle(a) * (radius + 3.0), Color(FRAME, 0.7 if long else 0.35), 2.0 if long else 1.0, true)
	_text("SIN", centre + Vector2.from_angle(-PI * 0.5 - span) * (radius + 16.0) + Vector2(-14, 0), 11, Color(BAD, 0.9))
	_text("VIRTUE", centre + Vector2.from_angle(-PI * 0.5 + span) * (radius + 16.0) + Vector2(26, 0), 11, Color(GOOD, 0.9))
	# The needle rides the beam, full lean reaching the end of the arc.
	var reading := clampf(_angle / MAX_ANGLE, -1.15, 1.15) * span
	var tip := centre + Vector2(0, -radius + 4.0).rotated(reading)
	var needle := _lean_color()
	draw_line(centre, tip, Color(needle, 0.25), 7.0, true)
	draw_line(centre, tip, needle, 2.0, true)
	draw_circle(tip, 3.5, needle)


func _draw_pillar(flicker: float) -> void:
	var top := _pivot()
	var floor_y := size.y - 34.0
	var cyan := Color(GOOD.lerp(FRAME, 0.5), 0.8 * flicker)
	# Twin rails with rungs, like a lit gantry.
	for x in [-7.0, 7.0]:
		draw_line(top + Vector2(x, 10), Vector2(top.x + x * 1.6, floor_y - 18.0), Color(cyan, 0.6), 2.0, true)
	var rung := top.y + 22.0
	var lit := int(_time * 8.0) % 12
	var index := 0
	while rung < floor_y - 22.0:
		var bright := 0.9 if index % 12 == lit else 0.25
		draw_line(Vector2(top.x - 8, rung), Vector2(top.x + 8, rung), Color(cyan, bright), 2.0)
		rung += 14.0
		index += 1
	# Stepped base.
	var base := PackedVector2Array([
		Vector2(top.x - 26, floor_y - 18), Vector2(top.x + 26, floor_y - 18),
		Vector2(top.x + 70, floor_y), Vector2(top.x - 70, floor_y)])
	draw_colored_polygon(base, Color(0.05, 0.06, 0.07, 0.9))
	base.append(base[0])
	draw_polyline(base, Color(FRAME, 0.75), 1.5, true)
	draw_line(Vector2(top.x - 140, floor_y), Vector2(top.x + 140, floor_y), Color(FRAME, 0.25), 1.0)
	# Pivot hub.
	draw_circle(top, 13.0, Color(0.04, 0.05, 0.06))
	draw_arc(top, 13.0, 0.0, TAU, 32, Color(FRAME, 0.95), 2.0, true)
	draw_arc(top, 7.0, _time * 2.0, _time * 2.0 + PI * 1.3, 16, Color(_lean_color(), 0.9), 2.0, true)


func _draw_beam(flicker: float) -> void:
	var points := PackedVector2Array()
	for i in 33:
		points.append(_beam_point(-1.0 + 2.0 * i / 32.0))
	var lean := _lean_color()
	draw_polyline(points, Color(lean, 0.12 * flicker), 16.0, true)
	draw_polyline(points, Color(lean, 0.25 * flicker), 8.0, true)
	draw_polyline(points, Color(0.08, 0.09, 0.1), 5.0, true)
	draw_polyline(points, Color(FRAME, 0.95), 1.5, true)
	# Lit segments along the beam, coloured by side.
	for i in range(2, 31, 3):
		var t := -1.0 + 2.0 * i / 32.0
		var color := BAD if t < 0.0 else GOOD
		draw_circle(points[i], 1.6, Color(color, 0.35 + 0.6 * absf(t)))
	for side in 2:
		var end: Vector2 = points[0] if side == 0 else points[32]
		draw_circle(end, 6.0, Color(0.05, 0.06, 0.07))
		draw_arc(end, 6.0, 0.0, TAU, 20, Color(FRAME, 0.95), 1.5, true)


func _draw_pan(side: int, flicker: float) -> void:
	var color := BAD if side == 0 else GOOD
	var end := _beam_point(-1.0 if side == 0 else 1.0)
	var centre := _pan_centre(side)
	var down := (centre - end).normalized()
	var across := Vector2(-down.y, down.x)
	var width := 66.0
	var rim_left := centre - across * width
	var rim_right := centre + across * width

	# Three chains, drawn as dashes so they read as links.
	for anchor in [rim_left, centre + down * -2.0, rim_right]:
		draw_dashed_line(end, anchor, Color(color, 0.55 * flicker), 1.5, 5.0, true, true)

	# The dish: a shallow bowl under the rim.
	var bowl := PackedVector2Array()
	for i in 17:
		var t := -1.0 + 2.0 * i / 16.0
		bowl.append(centre + across * (t * width) + down * (16.0 * (1.0 - t * t)))
	var filled := bowl.duplicate()
	draw_colored_polygon(filled, Color(color.darkened(0.75), 0.85))
	draw_polyline(bowl, Color(color, 0.25 * flicker), 7.0, true)
	draw_polyline(bowl, Color(color, flicker), 2.0, true)
	draw_line(rim_left, rim_right, Color(color, 0.9 * flicker), 2.0, true)

	# Weights stacked in a pyramid on the rim.
	var blocks: Array = _blocks[side]
	var index := 0
	for row in BLOCK_ROWS.size():
		var count: int = BLOCK_ROWS[row]
		for column in count:
			if index >= blocks.size():
				break
			var offset_x := (column - (count - 1) * 0.5) * (BLOCK_SIZE.x + 3.0)
			var offset_y := -(row + 0.5) * (BLOCK_SIZE.y + 2.0) - 1.0
			var fall: float = blocks[index]
			var at := centre + across * offset_x + down * (offset_y - fall)
			_draw_block(at, across, down, color, 1.0 - clampf(fall / 240.0, 0.0, 0.7))
			index += 1

	# Digital readout under the pan.
	var label := "SINS" if side == 0 else "GOOD DEEDS"
	var readout := Vector2(size.x * 0.5 + _half_length() * (-1.0 if side == 0 else 1.0), size.y - 64.0)
	_text(label, readout, 10, Color(color, 0.75))
	_text("%03d" % int(_weights[side]), readout + Vector2(0, 22), 20, Color(color, flicker))


func _draw_block(at: Vector2, across: Vector2, down: Vector2, color: Color, alpha: float) -> void:
	var half_w := across * BLOCK_SIZE.x * 0.5
	var half_h := down * BLOCK_SIZE.y * 0.5
	var quad := PackedVector2Array([at - half_w - half_h, at + half_w - half_h, at + half_w + half_h, at - half_w + half_h])
	draw_colored_polygon(quad, Color(color.darkened(0.45), 0.9 * alpha))
	quad.append(quad[0])
	draw_polyline(quad, Color(color, alpha), 1.2, true)
	draw_line(quad[0] + down * 2.0 + across * 2.0, quad[1] + down * 2.0 - across * 2.0, Color(color.lightened(0.4), 0.7 * alpha), 1.0)


## A slow scanline sweeping down, like an old monitor.
func _draw_scan() -> void:
	var y := fmod(_time * 70.0, size.y + 80.0) - 40.0
	for i in 8:
		draw_line(Vector2(0, y - i * 3.0), Vector2(size.x, y - i * 3.0), Color(GOOD, 0.035 - i * 0.004), 3.0)


func _text(value: String, centre: Vector2, font_size: int, color: Color) -> void:
	var width := _font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var baseline := centre + Vector2(-width * 0.5, font_size * 0.35)
	draw_string(_font, baseline + Vector2(0, 1), value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0, 0, 0, 0.7))
	draw_string(_font, baseline, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## Neutral when level, red or teal as the beam leans.
func _lean_color() -> Color:
	var lean := clampf(_angle / MAX_ANGLE, -1.0, 1.0)
	var neutral := Color(0.85, 0.8, 0.7)
	return neutral.lerp(GOOD, lean) if lean > 0.0 else neutral.lerp(BAD, -lean)
