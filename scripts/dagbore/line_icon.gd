class_name LineIcon
extends Control
## A pictogram for one of Dagbore's lines of work (DagboreLabour.LINES), drawn
## in one colour: a pouring ladle, a cutter head, a hauler, a slag tip, an eye.

@export var line := "foundry":
	set(value):
		line = value
		queue_redraw()
@export var color := DagboreEmblem.HORN_COLOR:
	set(value):
		color = value
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var r := minf(size.x, size.y) / 2.0
	draw_set_transform(size / 2.0, 0.0, Vector2(r, r))
	var ember := DagboreEmblem.EMBER
	match line:
		"foundry":
			_shape([-0.85, -0.6, 0.35, -0.6, 0.2, 0.2, -0.05, 0.4, -0.5, 0.4, -0.7, 0.2], color)
			_shape([0.35, -0.6, 0.62, -0.6, 0.3, -0.28], color)
			_shape([0.48, -0.55, 0.64, -0.55, 0.66, 0.72, 0.5, 0.72], ember)
			_shape([0.1, 0.72, 0.95, 0.72, 0.95, 0.9, 0.1, 0.9], ember)
			_shape([-0.85, 0.72, -0.05, 0.72, -0.05, 0.9, -0.85, 0.9], color)
			_shape([-0.42, -0.95, -0.12, -0.95, -0.12, -0.6, -0.42, -0.6], color)
		"shaft":
			_shape([-0.6, -0.9, 0.6, -0.9, 0.6, -0.55, -0.6, -0.55], color)
			for i in 4:
				var wide := 0.62 - i * 0.15
				var y := -0.45 + i * 0.34
				_shape([-wide, y, wide, y, wide - 0.15, y + 0.27, 0.15 - wide, y + 0.27], color if i < 3 else ember)
				if i < 3:
					_shape([wide, y, wide + 0.2, y + 0.16, wide - 0.08, y + 0.14], ember)
					_shape([-wide, y, -wide - 0.2, y + 0.16, 0.08 - wide, y + 0.14], ember)
		"haulage":
			_shape([-0.95, -0.45, 0.25, -0.45, 0.25, 0.35, -0.95, 0.35], color)
			_shape([0.33, -0.15, 0.7, -0.15, 0.95, 0.12, 0.95, 0.35, 0.33, 0.35], color)
			for x: float in [-0.65, -0.1, 0.62]:
				draw_circle(Vector2(x, 0.55), 0.2, ember)
			_shape([-0.8, -0.85, -0.3, -0.85, -0.3, -0.53, -0.8, -0.53], ember)
			_shape([-0.22, -0.75, 0.12, -0.75, 0.12, -0.53, -0.22, -0.53], color)
		"slag":
			_shape([-0.95, 0.8, -0.25, -0.35, 0.05, -0.05, 0.3, -0.25, 0.95, 0.8], color)
			for p: Vector2 in [Vector2(-0.3, 0.3), Vector2(0.25, 0.15), Vector2(0.1, 0.58)]:
				_shape([p.x, p.y - 0.14, p.x + 0.12, p.y, p.x, p.y + 0.14, p.x - 0.12, p.y], ember)
			_shape([0.45, -0.95, 0.6, -0.95, 0.6, -0.55, 0.74, -0.55, 0.52, -0.22, 0.3, -0.55, 0.45, -0.55], color)
		"watch":
			_shape([-0.95, 0.0, -0.5, -0.42, 0.0, -0.56, 0.5, -0.42, 0.95, 0.0, 0.5, 0.42, 0.0, 0.56, -0.5, 0.42], color)
			draw_circle(Vector2.ZERO, 0.36, Color(0.06, 0.05, 0.045))
			draw_circle(Vector2.ZERO, 0.22, ember)
	draw_set_transform(Vector2.ZERO)


func _shape(xy: Array, fill: Color) -> void:
	var points := PackedVector2Array()
	for i in range(0, xy.size(), 2):
		points.append(Vector2(xy[i], xy[i + 1]))
	draw_colored_polygon(points, fill)
