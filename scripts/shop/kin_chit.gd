class_name KinChit
extends Control
## An octagonal brass Imperial Kin chit with a crude aquila stamped on it,
## drawn at any size: the coin on the shop window and the vendor machine.

const BRASS := Color(0.9, 0.7, 0.32)


func _init(diameter: float = 22.0) -> void:
	custom_minimum_size = Vector2(diameter, diameter)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var center := size / 2.0
	var r := minf(size.x, size.y) / 2.0
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		outer.append(center + Vector2(cos(a), sin(a)) * r)
		inner.append(center + Vector2(cos(a), sin(a)) * r * 0.72)
	draw_colored_polygon(outer, BRASS.darkened(0.35))
	draw_colored_polygon(inner, BRASS)
	var dark := BRASS.darkened(0.6)
	var s := r / 10.5
	draw_line(center + Vector2(-6, -1) * s, center + Vector2(6, -1) * s, dark, 2.0 * s)
	draw_line(center + Vector2(-6, -1) * s, center + Vector2(-4, 2) * s, dark, 1.5 * s)
	draw_line(center + Vector2(6, -1) * s, center + Vector2(4, 2) * s, dark, 1.5 * s)
	draw_line(center + Vector2(0, -4) * s, center + Vector2(0, 4) * s, dark, 2.0 * s)
