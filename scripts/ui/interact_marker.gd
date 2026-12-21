class_name InteractMarker
extends Control
## The interact prompt, pinned to the thing in reach instead of a line of
## text: a turning bracket reticle on it, a lead-out line to a plate with an
## [E] keycap, the action ("LOOT BODY", "PICK LOCK") and its name, and a tag
## for its state (LOCKED, DEAD, EMPTY). A ring of light glows on the floor
## round it. Clicking the plate does the same as pressing E.
##
## Things in reach can offer prompt_info() (verb, name, tag, tag_color),
## marker_position() and marker_radius(); anything else gets its prompt()
## text and a spot just above it. Call bind() with the player.

const ACCENT := Color(1.0, 0.66, 0.24)
const BLOOD := Color(0.85, 0.12, 0.1)
const PLATE_BG := Color(0.03, 0.03, 0.035, 0.86)
const LEAD := Vector2(46.0, -54.0)
const APPEAR_TIME := 0.22

const RING_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 tint : source_color = vec4(1.0, 0.66, 0.24, 1.0);
uniform float strength = 1.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float pulse = 0.5 + 0.5 * sin(TIME * 3.0);
	float ring = smoothstep(0.08, 0.0, abs(r - 0.86));
	float dashes = step(0.45, fract(a / 6.2831853 * 18.0 + TIME * 0.25));
	float outer = smoothstep(0.05, 0.0, abs(r - 0.96)) * dashes;
	float fill = smoothstep(0.9, 0.0, r) * 0.18 * (0.6 + 0.4 * pulse);
	float wave = smoothstep(0.06, 0.0, abs(r - fract(TIME * 0.6) * 0.9)) * (1.0 - fract(TIME * 0.6)) * 0.5;
	float glow = (ring * (0.7 + 0.3 * pulse) + outer * 0.6 + fill + wave) * strength;
	ALBEDO = tint.rgb * glow;
	ALPHA = clamp(glow, 0.0, 1.0);
}
"""

var _player: Node
var _target: Node3D
var _text := ""
var _info := {}
var _appear := 0.0
var _time := 0.0
var _anchor := Vector2.ZERO
var _on_screen := false
var _plate_rect := Rect2()
var _hover := false
var _ring: MeshInstance3D
var _ring_material: ShaderMaterial
var _bold: Font
var _font: Font


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bold = MenuStyle.font(800, 3)
	_font = MenuStyle.font(500, 1)


func bind(player: Node) -> void:
	_player = player
	_ring = MeshInstance3D.new()
	_ring.name = "InteractRing"
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	quad.orientation = PlaneMesh.FACE_Y
	_ring_material = ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = RING_SHADER
	_ring_material.shader = shader
	quad.material = _ring_material
	_ring.mesh = quad
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	player.get_parent().add_child.call_deferred(_ring)


## The player's prompt changed: a new thing in reach, the same thing in a new
## state, or nothing ("").
func set_text(text: String) -> void:
	var target: Node3D = _player.focus_target() if _player and text != "" else null
	if target != _target:
		_appear = 0.0
	_target = target
	_text = text
	_info = _describe(target, text)


func _describe(target: Node3D, text: String) -> Dictionary:
	if target and target.has_method("prompt_info"):
		return target.prompt_info()
	var line := text.trim_prefix("[E] ").strip_edges()
	return {"verb": line, "name": "", "tag": "", "tag_color": Color.WHITE}


func _process(delta: float) -> void:
	_time += delta
	var showing := is_instance_valid(_target) and _text != ""
	_appear = minf(_appear + delta / APPEAR_TIME, 1.0) if showing else 0.0
	_on_screen = false
	if showing:
		var camera := get_viewport().get_camera_3d()
		var world := _marker_position()
		if camera and not camera.is_position_behind(world):
			_anchor = camera.unproject_position(world)
			_on_screen = true
	_update_ring(showing)
	queue_redraw()


func _marker_position() -> Vector3:
	if _target.has_method("marker_position"):
		return _target.marker_position()
	return _target.global_position + Vector3(0.0, 1.0, 0.0)


func _accent() -> Color:
	var tag: String = _info.get("tag", "")
	if tag == "DEAD":
		return BLOOD
	if tag == "LOCKED":
		return Color(0.95, 0.4, 0.25)
	return ACCENT


func _update_ring(showing: bool) -> void:
	if _ring == null or not _ring.is_inside_tree():
		return
	_ring.visible = showing and _target.has_method("marker_radius")
	if not _ring.visible:
		return
	var at := _marker_position()
	var radius: float = _target.marker_radius()
	_ring.global_position = Vector3(at.x, _target.global_position.y + 0.04, at.z)
	_ring.scale = Vector3.ONE * radius * lerpf(1.3, 1.0, ease(_appear, 0.4))
	_ring_material.set_shader_parameter("tint", _accent())
	_ring_material.set_shader_parameter("strength", _appear)


## Clicking the plate (with the mouse free) acts like E.
func _input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or not _on_screen or _appear < 1.0 or _player.input_locked:
		return
	if _plate_rect.grow(6.0).has_point(click.position) or click.position.distance_to(_anchor) < 34.0:
		get_viewport().set_input_as_handled()
		_player.interact_focused()


func _draw() -> void:
	if not _on_screen or _appear <= 0.0:
		return
	var t := ease(_appear, 0.35)
	var accent := _accent()
	var a := _anchor
	_hover = Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and (_plate_rect.has_point(get_local_mouse_position()) or get_local_mouse_position().distance_to(a) < 34.0)

	# Reticle: four turning brackets closing in, and a dot.
	var radius := lerpf(46.0, 22.0, t) + sin(_time * 3.0) * 1.5
	var spin := _time * 0.8
	for k in 4:
		var start := spin + k * TAU / 4.0
		draw_arc(a, radius + 1.5, start, start + 0.7, 10, Color(0, 0, 0, 0.5 * t), 4.5, true)
		draw_arc(a, radius, start, start + 0.7, 10, Color(accent, t), 2.5, true)
	draw_arc(a, radius * 0.45, 0.0, TAU, 24, Color(accent, 0.35 * t), 1.0, true)
	draw_circle(a, 3.0, Color(accent, t))

	# Lead-out line to the plate.
	var elbow := a + Vector2(LEAD.x * 0.45, LEAD.y) * t
	var plate_at := a + LEAD * Vector2(1.0, 1.0) * t + Vector2(LEAD.x * 0.55, 0.0) * t
	var from := a + (elbow - a).normalized() * (radius + 4.0)
	draw_line(from, elbow, Color(accent, 0.8 * t), 1.5, true)
	draw_line(elbow, plate_at, Color(accent, 0.8 * t), 1.5, true)

	# The plate: keycap, verb, name and tag.
	var verb := (_info.get("verb", "") as String).to_upper()
	var item_name: String = _info.get("name", "")
	var tag: String = _info.get("tag", "")
	var verb_size := 18
	var name_size := 13
	var verb_w := _bold.get_string_size(verb, HORIZONTAL_ALIGNMENT_LEFT, -1, verb_size).x
	var name_w := _font.get_string_size(item_name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x if item_name != "" else 0.0
	var tag_w := _bold.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 14.0 if tag != "" else 0.0
	var key_size := 34.0
	var text_w := maxf(verb_w, name_w + (tag_w + 8.0 if tag != "" else 0.0))
	var height := 52.0 if item_name != "" or tag != "" else 40.0
	var width := 12.0 + key_size + 12.0 + text_w + 16.0
	var rect := Rect2(plate_at + Vector2(0.0, -height / 2.0), Vector2(width, height))
	# Keep it on screen.
	rect.position.x = minf(rect.position.x, size.x - width - 12.0)
	rect.position.y = clampf(rect.position.y, 12.0, size.y - height - 12.0)
	_plate_rect = rect
	var reveal := Rect2(rect.position, Vector2(rect.size.x * t, rect.size.y))
	draw_rect(Rect2(reveal.position + Vector2(4, 5), reveal.size), Color(0, 0, 0, 0.35 * t))
	draw_rect(reveal, Color(PLATE_BG, PLATE_BG.a * t) if not _hover else Color(0.12, 0.08, 0.04, 0.92 * t))
	draw_rect(Rect2(reveal.position, Vector2(3.0, reveal.size.y)), Color(accent, t))
	draw_line(reveal.position, Vector2(reveal.end.x, reveal.position.y), Color(accent, 0.5 * t), 1.0)
	draw_line(Vector2(reveal.position.x, reveal.end.y), reveal.end, Color(accent, 0.2 * t), 1.0)
	if t < 0.6:
		return
	var fade := (t - 0.6) / 0.4

	# [E] keycap, breathing gently.
	var key_rect := Rect2(rect.position + Vector2(12.0, (height - key_size) / 2.0), Vector2(key_size, key_size))
	var breathe := 0.75 + 0.25 * sin(_time * 4.0)
	draw_rect(Rect2(key_rect.position + Vector2(0, 3), key_rect.size), Color(0, 0, 0, 0.6 * fade))
	draw_rect(key_rect, Color(accent.darkened(0.55), fade))
	draw_rect(key_rect.grow(-2.0), Color(accent.darkened(0.25), fade))
	draw_rect(key_rect, Color(accent.lightened(0.3), breathe * fade), false, 1.5)
	var key_w := _bold.get_string_size("E", HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	draw_string(_bold, key_rect.position + Vector2((key_size - key_w) / 2.0 + 1.0, key_size / 2.0 + 7.0), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 0.97, 0.9, fade))

	var text_x := key_rect.end.x + 12.0
	var verb_y := rect.position.y + (24.0 if height > 45.0 else 26.0)
	draw_string(_bold, Vector2(text_x + 1, verb_y + 1), verb, HORIZONTAL_ALIGNMENT_LEFT, -1, verb_size, Color(0, 0, 0, 0.6 * fade))
	draw_string(_bold, Vector2(text_x, verb_y), verb, HORIZONTAL_ALIGNMENT_LEFT, -1, verb_size, Color(UiStyle.TEXT if not _hover else ACCENT, fade))
	var line_y := verb_y + 19.0
	var x := text_x
	if tag != "":
		var tag_color: Color = _info.get("tag_color", accent)
		var chip := Rect2(Vector2(x, line_y - 11.0), Vector2(tag_w, 15.0))
		draw_rect(chip, Color(tag_color.darkened(0.6), 0.9 * fade))
		draw_rect(chip, Color(tag_color, fade), false, 1.0)
		draw_string(_bold, Vector2(x + 7.0, line_y), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(tag_color.lightened(0.35), fade))
		x += tag_w + 8.0
	if item_name != "":
		draw_string(_font, Vector2(x, line_y), item_name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size, Color(UiStyle.TEXT_DIM, fade))
