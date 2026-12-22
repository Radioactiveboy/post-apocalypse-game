class_name CombatText
extends RefCounted
## Floating text over a fighter's head: damage numbers, "KO", and the short
## lines an enemy shouts. Billboarded and drawn over everything.


## Damage or status text that rises and fades. `height` is above `parent`'s origin.
static func popup(parent: Node3D, text: String, color: Color, size := 1.0, height := 1.8) -> void:
	var label := _label(text, color, 0.004 * size)
	label.position = Vector3(0.0, height + randf_range(-0.1, 0.1), 0.0)
	parent.add_child(label)
	# Off to one side as the camera sees it, clear of the nameplate overhead.
	var camera := parent.get_viewport().get_camera_3d()
	if camera:
		label.global_position += camera.global_basis.x * randf_range(0.4, 0.6) * (1.0 if randf() < 0.5 else -1.0)
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "position:y", label.position.y + 0.6, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(label, "modulate:a", 0.0, 0.9).set_delay(0.3)
	tween.chain().tween_callback(label.queue_free)


## A spoken line that hangs over the head for a moment. Replaces the last one
## said by the same speaker, so lines never stack.
static func say(parent: Node3D, text: String, seconds := 2.2, height := 2.15) -> void:
	var old := parent.get_node_or_null("Speech")
	if old:
		old.free()
	var label := _label(text, Color(1.0, 0.93, 0.8), 0.0045)
	label.name = "Speech"
	label.font_size = 56
	label.outline_size = 10
	label.position.y = height
	parent.add_child(label)
	var tween := label.create_tween()
	tween.tween_interval(seconds)
	tween.tween_property(label, "modulate:a", 0.0, 0.4)
	tween.tween_callback(label.queue_free)


static func _label(text: String, color: Color, pixel_size: float) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = 72
	label.pixel_size = pixel_size
	label.outline_size = 12
	label.modulate = color
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	return label
