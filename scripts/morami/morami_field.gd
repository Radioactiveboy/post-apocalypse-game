class_name MoramiField
extends Area3D
## The force field over the pharmacy's door during curfew: a faint jade film
## of hexagons between two emitters, a hand's breadth in front of the
## shutter. Lean on it and it leans back. The node sits on the floor at the
## middle of the door, with the concourse toward -Z.

const SIZE := Vector2(2.6, 3.1)
const MESSAGE := "The air in front of the shutter is warm, and pushes your hand away. A soft voice: \"Morami is closed for curfew. If you are dying, please do so quietly.\""
const SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.22, 1.0, 0.76, 1.0);
uniform float power = 1.0;
// Where it was last touched (UV), and how long ago in seconds.
uniform vec2 touched = vec2(0.5);
uniform float since = 9.0;
uniform vec2 size = vec2(2.6, 3.1);

float hexagon(vec2 p) {
	p = abs(p);
	return max(dot(p, vec2(0.5, 0.8660254)), p.x);
}

void fragment() {
	vec2 p = UV * size;
	vec2 at = p * 6.5;
	vec2 cell = vec2(1.0, 1.7320508);
	vec2 a = mod(at, cell) - cell * 0.5;
	vec2 b = mod(at + cell * 0.5, cell) - cell * 0.5;
	vec2 near = dot(a, a) < dot(b, b) ? a : b;
	float edge = smoothstep(0.42, 0.5, hexagon(near));
	vec2 id = at - near;
	float shimmer = 0.5 + 0.5 * sin(TIME * 1.7 + id.x * 1.3 + id.y * 2.1);
	float sweep = pow(max(0.0, 1.0 - abs(fract(TIME * 0.12) * 1.4 - 0.2 - UV.y) * 9.0), 2.0);
	vec2 border = min(UV, 1.0 - UV) * size;
	float rim = exp(-min(border.x, border.y) * 9.0);
	float away = distance(p, touched * size);
	float ring = exp(-pow((away - since * 2.6) * 6.0, 2.0)) * exp(-since * 1.8) * 3.0;
	float glow = 0.018 + edge * (0.035 + 0.05 * shimmer) + sweep * (0.04 + edge * 0.16) + rim * 0.2 + ring * (0.12 + edge * 0.6);
	ALBEDO = tint.rgb * glow * power;
}
"""

var _material: ShaderMaterial
var _light: OmniLight3D
var _wall: CollisionShape3D
var _shape: CollisionShape3D
var _posts: Node3D
var _sound: AudioStreamPlayer3D
var _power := 0.0
var _on := false
var _since := 9.0


func _ready() -> void:
	monitoring = false
	monitorable = false
	var shader := Shader.new()
	shader.code = SHADER
	_material = ShaderMaterial.new()
	_material.shader = shader
	_material.set_shader_parameter("tint", MoramiKit.JADE)
	var film := QuadMesh.new()
	film.size = SIZE
	film.material = _material
	var node := MeshInstance3D.new()
	node.name = "Film"
	node.mesh = film
	node.rotation.y = PI
	node.position.y = SIZE.y / 2.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	# The emitters it runs between, always there, lit while it's on.
	var batch := MeshBatch.new()
	for x: float in [-SIZE.x / 2.0, SIZE.x / 2.0]:
		batch.bevel_box(MoramiKit.lacquer(), Vector3(0.1, SIZE.y, 0.12), Transform3D(Basis.IDENTITY, Vector3(x, SIZE.y / 2.0, 0.0)), 0.015)
		batch.box(MoramiKit.gold(), Vector3(0.12, 0.03, 0.14), Transform3D(Basis.IDENTITY, Vector3(x, 0.4, 0.0)), false)
	batch.build(self, "Emitters")
	_posts = Node3D.new()
	add_child(_posts)
	var lit := MeshBatch.new()
	for x: float in [-SIZE.x / 2.0, SIZE.x / 2.0]:
		lit.box(MoramiKit.jade(3.0), Vector3(0.02, SIZE.y - 0.5, 0.13), Transform3D(Basis.IDENTITY, Vector3(x - signf(x) * 0.045, SIZE.y / 2.0, 0.0)), false)
	lit.build(_posts, "Lit", false)
	_light = OmniLight3D.new()
	_light.light_color = MoramiKit.JADE
	_light.omni_range = 4.5
	_light.position = Vector3(0.0, 1.5, -0.6)
	add_child(_light)
	var body := StaticBody3D.new()
	body.name = "Wall"
	var box := BoxShape3D.new()
	box.size = Vector3(SIZE.x, SIZE.y, 0.1)
	_wall = CollisionShape3D.new()
	_wall.shape = box
	_wall.position.y = SIZE.y / 2.0
	_wall.disabled = true
	body.add_child(_wall)
	add_child(body)
	var reach := BoxShape3D.new()
	reach.size = Vector3(SIZE.x, 2.2, 1.0)
	_shape = CollisionShape3D.new()
	_shape.shape = reach
	_shape.position = Vector3(0.0, 1.1, -0.2)
	add_child(_shape)
	_sound = WorldSounds.emitter(self, -6.0, 1.4, 14.0)
	_sound.stream = load("res://assets/audio/sfx/morami_denied.ogg")
	_show()


func set_on(on: bool, animate := true) -> void:
	_on = on
	monitorable = on
	_wall.set_deferred("disabled", not on)
	if not animate:
		_power = 1.0 if on else 0.0
		_show()
	set_process(true)


func _process(delta: float) -> void:
	_power = move_toward(_power, 1.0 if _on else 0.0, delta * 1.2)
	_since += delta
	_show()
	if not _on and _power <= 0.0:
		set_process(false)


func _show() -> void:
	get_node("Film").visible = _power > 0.0
	_posts.visible = _power > 0.0
	_light.visible = _power > 0.0
	_light.light_energy = 0.7 * _power
	_material.set_shader_parameter("power", _power)
	_material.set_shader_parameter("since", _since)


func prompt() -> String:
	return "[E] Touch the field" if _on else ""


func marker_position() -> Vector3:
	return to_global(Vector3(0.0, 1.3, -0.1))


func interact(player: Node) -> void:
	var at := to_local((player as Node3D).global_position)
	# The film is turned round to face the concourse, so its U runs the other way.
	_material.set_shader_parameter("touched", Vector2(0.5 - at.x / SIZE.x, 1.0 - 1.3 / SIZE.y))
	_since = 0.0
	_sound.play()
	if player.has_signal("message"):
		player.emit_signal("message", MESSAGE)
