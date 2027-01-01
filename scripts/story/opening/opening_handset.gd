class_name OpeningHandset
extends Node3D
## The survivor's handset, in the opening film: a civic-issue digi-device, a
## scuffed brick in a brass frame with a bad tube for a screen
## (OpeningHandsetScreen). Its middle's at the node, its screen faces +Z.

enum Screen { RINGING, TALKING }

const SIZE := Vector3(0.082, 0.160, 0.022)
const PANE := Vector2(0.068, 0.108)
const PANE_Y := 0.013
const OWN_LAYER := 1 << 17

## An old tube behind scratched glass.
const TUBE := """
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
uniform sampler2D picture : filter_linear_mipmap, repeat_disable;
uniform float clock = 0.0;
uniform float bad = 0.0;

float hash(float n) {
	return fract(sin(n * 91.345) * 47453.5);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p *= 1.0 + 0.035 * dot(p.yx, p.yx);
	vec2 uv = p * 0.5 + 0.5;
	float inside = step(abs(p.x), 1.0) * step(abs(p.y), 1.0);
	// It loses its hold now and then.
	float slip = step(0.93 - 0.1 * bad, hash(floor(clock * 13.0))) * step(0.6, hash(floor(uv.y * 24.0) + floor(clock * 13.0)));
	uv.x += slip * 0.05 * (hash(floor(clock * 29.0)) - 0.5);
	float split = 0.0025 + 0.006 * slip;
	vec3 seen = vec3(texture(picture, uv + vec2(split, 0.0)).r, texture(picture, uv).g, texture(picture, uv - vec2(split, 0.0)).b);
	seen = pow(seen, vec3(2.2)) + pow(textureLod(picture, uv, 4.0).rgb, vec3(2.2)) * 0.45;
	float fine = 1.0 - smoothstep(0.2, 0.7, fwidth(uv.y * 162.0));
	seen *= 1.0 - 0.34 * fine * (0.5 + 0.5 * sin(uv.y * 162.0 * 6.2832));
	seen *= 0.92 + 0.08 * sin(clock * 47.0) + 0.16 * smoothstep(0.12, 0.0, abs(fract(uv.y - clock * 0.31) - 0.5));
	seen *= inside * (1.0 - 0.42 * dot(p * p, p * p)) * 1.75;
	// What the glass catches.
	seen += vec3(0.05, 0.03, 0.018) * smoothstep(0.25, 0.0, abs(p.x * 0.7 + p.y * 0.5 - 0.55));
	ALBEDO = OUTPUT_IS_SRGB ? pow(max(seen, vec3(0.0)), vec3(1.0 / 2.2)) : seen;
}
"""

var screen := Screen.RINGING
## How loud whoever's on the line is, 0 to 1.
var loud := 0.0

var _time := 0.0
var _view: SubViewport
var _picture: OpeningHandsetScreen
var _tube: ShaderMaterial
var _light: StandardMaterial3D
var _glow: OmniLight3D


func _ready() -> void:
	_build_case()
	_view = SubViewport.new()
	_view.size = Vector2i(OpeningHandsetScreen.SIZE)
	_view.disable_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	add_child(_view)
	_picture = OpeningHandsetScreen.new()
	_view.add_child(_picture)
	_tube = ShaderMaterial.new()
	_tube.shader = Shader.new()
	_tube.shader.code = TUBE
	_tube.set_shader_parameter("picture", _view.get_texture())
	var mesh := QuadMesh.new()
	mesh.size = PANE
	mesh.material = _tube
	var pane := MeshInstance3D.new()
	pane.mesh = mesh
	pane.position = Vector3(0.0, PANE_Y, SIZE.z / 2.0 + 0.0012)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pane)
	_glow = RideStage.lamp(self, Vector3(0.0, 0.03, 0.10), Color(0.5, 1.0, 0.88), 0.0, 0.8)
	# Even, or it burns out whatever's holding it.
	_glow.omni_attenuation = 0.0
	_glow.light_specular = 0.0
	_glow.light_cull_mask = 0xFFFFF & ~OWN_LAYER


func _build_case() -> void:
	var case := MegablockKit.flat(Color(0.11, 0.115, 0.105), 0.5)
	var dark := MegablockKit.flat(Color(0.045, 0.045, 0.042), 0.6)
	var brass := MegablockKit.flat(Color(0.42, 0.29, 0.14), 0.42, 0.6)
	var red := MegablockKit.flat(Color(0.5, 0.045, 0.035), 0.5)
	var front := SIZE.z / 2.0
	var batch := MeshBatch.new()
	batch.bevel_box(case, SIZE, Transform3D.IDENTITY, 0.006, false)
	# The frame round the glass, and a guard at each corner.
	for s: float in [-1.0, 1.0]:
		batch.bevel_box(dark, Vector3(0.0055, PANE.y + 0.008, 0.004), _put(s * (PANE.x / 2.0 + 0.002), PANE_Y, front + 0.001), 0.001, false)
		batch.bevel_box(dark, Vector3(PANE.x + 0.008, 0.0055, 0.004), _put(0.0, PANE_Y + s * (PANE.y / 2.0 + 0.002), front + 0.001), 0.001, false)
		for t: float in [-1.0, 1.0]:
			batch.bevel_box(brass, Vector3(0.018, 0.018, SIZE.z + 0.005), _put(s * (SIZE.x / 2.0 - 0.0075), t * (SIZE.y / 2.0 - 0.0075), 0.0), 0.004, false)
			batch.cylinder(dark, 0.0022, 0.001, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(s * (SIZE.x / 2.0 - 0.0075), t * (SIZE.y / 2.0 - 0.0075), front + 0.003)), true, false, 8)
	# Aerial, a speaker, keys, and a strip of somebody's tape.
	batch.cylinder(case, 0.0065, 0.018, _put(-0.026, SIZE.y / 2.0 + 0.008, -0.002), true, false, 12)
	batch.cylinder(dark, 0.0032, 0.062, _put(-0.026, SIZE.y / 2.0 + 0.044, -0.002), true, false, 8)
	batch.cylinder(brass, 0.0045, 0.006, _put(-0.026, SIZE.y / 2.0 + 0.076, -0.002), true, false, 8)
	batch.cylinder(brass, 0.006, 0.01, _put(0.02, SIZE.y / 2.0 + 0.004, 0.0), true, false, 12)
	for k in 5:
		batch.box(dark, Vector3(0.018, 0.0016, 0.0012), _put(-0.006, 0.0745 - k * 0.0007, front + 0.0004), false)
	for k in 3:
		batch.bevel_box(MegablockKit.flat(Color(0.23, 0.215, 0.19), 0.6) if k != 1 else red, Vector3(0.018, 0.011, 0.005), _put((k - 1) * 0.0215, -0.0565, front + 0.0015), 0.0015, false)
	batch.bevel_box(MegablockKit.flat(Color(0.23, 0.215, 0.19), 0.6), Vector3(0.061, 0.006, 0.004), _put(0.0, -0.0685, front + 0.001), 0.0015, false)
	batch.bevel_box(red, Vector3(0.004, 0.024, 0.009), _put(SIZE.x / 2.0 + 0.001, 0.03, 0.0), 0.001, false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(0.05, 0.02, 0.0008), Transform3D(Basis(Vector3.BACK, 0.1), Vector3(0.006, 0.045, -front - 0.0003)), false)
	_light = (MegablockKit.glow(Color(1.0, 0.16, 0.06), 4.0) as StandardMaterial3D).duplicate()
	batch.cylinder(_light, 0.0022, 0.002, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.022, 0.0735, front + 0.0008)), true, false, 10)
	# Its own light doesn't fall on it.
	batch.build(self, "Case", false).layers = OWN_LAYER


func _process(delta: float) -> void:
	_time += delta
	var ringing := screen == Screen.RINGING
	_picture.ringing = ringing
	_picture.loud = loud
	_picture.time = _time
	_picture.open = 0.0 if ringing else _picture.open + delta
	_picture.queue_redraw()
	_tube.set_shader_parameter("clock", _time)
	_tube.set_shader_parameter("bad", loud)
	var on := 0.5 + 0.5 * sin(_time * 9.0)
	_light.emission_energy_multiplier = 5.0 * (on if ringing else 1.0)
	_glow.light_energy = 0.2 + 0.2 * on if ringing else 0.42 + 0.2 * loud


static func _put(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))
