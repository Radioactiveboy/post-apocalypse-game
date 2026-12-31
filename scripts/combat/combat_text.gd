class_name CombatText
extends RefCounted
## Floating text over a fighter's head: damage numbers and "KO".
## Billboarded and drawn over everything. What they shout is captioned instead
## (OverheardLines).


## Nearer than this (m) the text's smaller and keeps lower, or in the first
## person view it'd fill the screen and be gone off the top of it.
const CLOSE := 3.0
## Further from the player than this (m) nobody's fight says how it's going,
## or a room full of one's all numbers.
const SEEN_FROM := 8.0


## Damage or status text that rises and fades, if the player's near enough to
## read it (or `anywhere`). `height` is above `parent`'s origin.
static func popup(parent: Node3D, text: String, color: Color, size := 1.0, height := 1.8, anywhere := false) -> void:
	if not anywhere and not in_range(parent):
		return
	var label := _label(text, color, 0.004 * size)
	label.position = Vector3(0.0, height + randf_range(-0.1, 0.1), 0.0)
	parent.add_child(label)
	# Off to one side as the camera sees it, clear of the nameplate overhead.
	var camera := parent.get_viewport().get_camera_3d()
	var near := 1.0
	if camera:
		near = clampf(camera.global_position.distance_to(label.global_position) / CLOSE, 0.35, 1.0)
		label.pixel_size *= near
		label.global_position += camera.global_basis.x * randf_range(0.4, 0.6) * near * (1.0 if randf() < 0.5 else -1.0)
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "position:y", label.position.y + 0.6 * near, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(label, "modulate:a", 0.0, 0.9).set_delay(0.3)
	tween.chain().tween_callback(label.queue_free)


static func in_range(who: Node3D) -> bool:
	var player := who.get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	return player == null or player.global_position.distance_to(who.global_position) < SEEN_FROM


## A line shouted in a fight. Replaces the last one said by the same speaker.
static func say(speaker: Node3D, text: String, seconds := 2.2) -> void:
	OverheardLines.hear(speaker, text, seconds)
	var face := CharacterFace.of(speaker)
	if face:
		face.talk(text)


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
