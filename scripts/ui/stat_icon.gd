class_name StatIcon
extends Control
## A small drawn icon (heart, food can, water drop) that fills from the bottom
## as its value goes from 0 to 1, and pulses when it runs low.

enum Shape { HEART, FOOD, WATER }

const ICON_SIZE := 22.0
const LOW_THRESHOLD := 0.25
const EMPTY_COLOR := Color(0.0, 0.0, 0.0, 0.45)
const OUTLINE_COLOR := Color(0.0, 0.0, 0.0, 0.8)

var shape := Shape.HEART
var color := Color.WHITE
## 0 is empty, 1 is full.
var value := 1.0:
	set(v):
		v = clampf(v, 0.0, 1.0)
		if not is_equal_approx(v, value):
			value = v
			queue_redraw()
## Fades the icon, for example while exhausted.
var dimmed := false:
	set(v):
		dimmed = v
		modulate.a = 0.5 if v else 1.0

var _outline: PackedVector2Array
var _pulse := 0.0


func _init(icon_shape: Shape = Shape.HEART, icon_color: Color = Color.WHITE, tooltip: String = "") -> void:
	shape = icon_shape
	color = icon_color
	tooltip_text = tooltip
	custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_outline = _build_outline(icon_shape)


func _process(delta: float) -> void:
	if value < LOW_THRESHOLD:
		_pulse = fmod(_pulse + delta * 3.0, TAU)
		queue_redraw()
	elif _pulse != 0.0:
		_pulse = 0.0
		queue_redraw()


func _draw() -> void:
	draw_colored_polygon(_outline, EMPTY_COLOR)
	if value > 0.0:
		var fill_top := ICON_SIZE * (1.0 - value)
		var fill_rect := PackedVector2Array([
			Vector2(-1.0, fill_top), Vector2(ICON_SIZE + 1.0, fill_top),
			Vector2(ICON_SIZE + 1.0, ICON_SIZE + 1.0), Vector2(-1.0, ICON_SIZE + 1.0),
		])
		var fill_color := color
		if _pulse != 0.0:
			fill_color = color.lerp(Color.WHITE, 0.35 * (0.5 + 0.5 * sin(_pulse)))
		for part in Geometry2D.intersect_polygons(_outline, fill_rect):
			draw_colored_polygon(part, fill_color)
	var closed := _outline.duplicate()
	closed.append(_outline[0])
	draw_polyline(closed, OUTLINE_COLOR, 1.5, true)


## Shapes are drawn in a 22x22 box, top-left origin.
static func _build_outline(icon_shape: Shape) -> PackedVector2Array:
	var points := PackedVector2Array()
	var s := ICON_SIZE
	match icon_shape:
		Shape.HEART:
			# The classic parametric heart, scaled into the box.
			for i in 48:
				var t := TAU * i / 48.0
				var x := 16.0 * pow(sin(t), 3)
				var y := 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)
				points.append(Vector2(s * 0.5 + x * s / 34.0, s * 0.47 - y * s / 34.0))
		Shape.FOOD:
			# A tin can seen from the side, with rounded rims.
			var left := s * 0.2
			var right := s * 0.8
			var top := s * 0.14
			var bottom := s * 0.9
			var rim := s * 0.07
			for i in 9:
				var a := PI + PI * i / 8.0
				points.append(Vector2((left + right) * 0.5 + cos(a) * (right - left) * 0.5, top + rim + sin(a) * rim))
			for i in 9:
				var a := PI * i / 8.0
				points.append(Vector2((left + right) * 0.5 + cos(a) * (right - left) * 0.5, bottom - rim + sin(a) * rim))
		Shape.WATER:
			# A drop: a point at the top flowing into a round bottom.
			var centre := Vector2(s * 0.5, s * 0.62)
			var radius := s * 0.3
			points.append(Vector2(s * 0.5, s * 0.06))
			for i in 25:
				var a := deg_to_rad(-30.0) + deg_to_rad(240.0) * i / 24.0
				points.append(centre + Vector2(cos(a), sin(a)) * radius)
	return points
