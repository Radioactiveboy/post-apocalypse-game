class_name ShockJolt
extends SkeletonModifier3D
## A charge going through somebody: threads of current crawl over their body,
## their outline glows and gutters, and they shudder with it, dying away over
## a moment. Shown on the body itself, so a stun needs no words over it.
##
## ShockJolt.play(somebody, color, seconds); a second jolt restarts the first.

const NODE_NAME := "ShockJolt"
## What the charge shakes, and how far at full strength (radians).
const SHAKES := {"spine_02": 0.09, "neck_01": 0.12, "head": 0.14, "upperarm_l": 0.2, "upperarm_r": 0.2, "lowerarm_l": 0.25, "lowerarm_r": 0.25}
## Seconds between one twitch and the next.
const TWITCH := 0.045
const LIGHT_ENERGY := 1.1

const SHADER := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 color : source_color = vec3(0.5, 0.8, 1.0);
uniform float charge = 0.0;

varying vec3 at;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1130, 0.1370));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y),
		f.z);
}

void vertex() {
	// Just proud of the clothes.
	VERTEX += NORMAL * 0.004;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// The current jumps to a new path many times a second.
	float beat = floor(TIME * 20.0);
	vec3 jump = vec3(hash(vec3(beat, 1.0, 7.0)), hash(vec3(beat, 5.0, 3.0)), hash(vec3(beat, 9.0, 2.0))) * 40.0;
	vec3 p = at * 6.0 + jump;
	float path = noise(p) * 0.65 + noise(p * 2.7) * 0.35;
	float thread = smoothstep(0.015, 0.0, abs(path - 0.5));
	// Only here and there, not a net all over.
	thread *= smoothstep(0.42, 0.62, noise(at * 3.0 - jump));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float gutter = 0.55 + 0.45 * hash(vec3(beat, 4.0, 8.0));
	vec3 hot = mix(color, vec3(1.0), 0.55);
	ALBEDO = (hot * thread * 2.2 + color * rim * gutter * 0.9) * charge;
}
"

static var _shader: Shader

var _material: ShaderMaterial
var _light: OmniLight3D
var _seconds := 1.0
var _left := 0.0
var _next_twitch := 0.0
## Bone -> how far it's thrown just now.
var _thrown := {}
var _meshes: Array[MeshInstance3D] = []


static func play(who: Node3D, color: Color, seconds: float) -> void:
	var skeletons := who.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return
	var skeleton := skeletons[0] as Skeleton3D
	var jolt := skeleton.get_node_or_null(NODE_NAME) as ShockJolt
	if jolt == null:
		jolt = ShockJolt.new()
		jolt.name = NODE_NAME
		skeleton.add_child(jolt)
	jolt._start(skeleton, color, seconds)


func _start(skeleton: Skeleton3D, color: Color, seconds: float) -> void:
	_seconds = seconds
	_left = seconds
	if _material == null:
		if _shader == null:
			_shader = Shader.new()
			_shader.code = SHADER
		_material = ShaderMaterial.new()
		_material.shader = _shader
		_light = OmniLight3D.new()
		_light.omni_range = 1.8
		_light.position = Vector3(0.0, 1.2, 0.0)
		skeleton.add_child(_light)
		for node in skeleton.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			if mesh.material_overlay == null:
				mesh.material_overlay = _material
			elif mesh.material_overlay.next_pass == null:
				mesh.material_overlay.next_pass = _material  # Over their wounds.
			_meshes.append(mesh)
	_material.set_shader_parameter("color", color)
	_light.light_color = color


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		queue_free()
		return
	var charge := _charge()
	_material.set_shader_parameter("charge", charge)
	_next_twitch -= delta
	if _next_twitch <= 0.0:
		_next_twitch = TWITCH
		_light.light_energy = LIGHT_ENERGY * charge * randf_range(0.3, 1.0)
		for bone: String in SHAKES:
			_thrown[bone] = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * SHAKES[bone]


## Full at first, then dying away.
func _charge() -> float:
	return pow(clampf(_left / _seconds, 0.0, 1.0), 0.7)


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	for name_of: String in _thrown:
		var bone := skeleton.find_bone(name_of)
		if bone != -1:
			skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone) * Quaternion.from_euler(_thrown[name_of] * _charge()))


func _exit_tree() -> void:
	for mesh in _meshes:
		if not is_instance_valid(mesh) or mesh.material_overlay == null:
			continue
		if mesh.material_overlay == _material:
			mesh.material_overlay = null
		elif mesh.material_overlay.next_pass == _material:
			mesh.material_overlay.next_pass = null
	_meshes.clear()
	if is_instance_valid(_light):
		_light.queue_free()
