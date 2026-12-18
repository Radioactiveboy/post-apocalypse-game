class_name HoloTree
extends Node3D
## A holographic tree projected from an emitter on the ground: a glowing,
## see-through green ghost of something that doesn't grow here any more.
## Scanlines crawl up it, it flickers and now and then glitches, and
## light-leaves drift down from the canopy. It has no collision; you can walk
## through it. The node sits at the base of the trunk.

@export var height := 8.0
@export var tint := Color(0.35, 1.0, 0.65)
@export var tree_seed := 7

var _rng := RandomNumberGenerator.new()
var _material: ShaderMaterial
var _light: OmniLight3D


func _ready() -> void:
	_rng.seed = tree_seed
	_material = _holo_material()
	var batch := MeshBatch.new()
	_branch(batch, Vector3.ZERO, Vector3.UP, height * 0.32, 0.3, 0)
	batch.build(self, "Branches", false)
	_canopy()
	_leaves()
	_light = OmniLight3D.new()
	_light.name = "HoloGlow"
	_light.light_color = tint
	_light.light_energy = 1.2
	_light.omni_range = 11.0
	_light.position.y = height * 0.6
	add_child(PracticalLight.make(_light, PracticalLight.Kind.NEON))


## Tapered limbs that split as they climb.
func _branch(batch: MeshBatch, from: Vector3, dir: Vector3, length: float, radius: float, depth: int) -> void:
	var to := from + dir * length
	batch.rod(_material, radius, from, to)
	if depth >= 4:
		return
	var count := 2 if depth == 0 else _rng.randi_range(2, 3)
	for i in count:
		var spin := TAU * (float(i) / count) + _rng.randf_range(-0.5, 0.5)
		var side := Vector3(cos(spin), 0.0, sin(spin))
		var new_dir := (dir + side * _rng.randf_range(0.5, 0.9) + Vector3.UP * 0.25).normalized()
		_branch(batch, to, new_dir, length * _rng.randf_range(0.55, 0.75), radius * 0.62, depth + 1)


## Leafy clumps: low-poly spheres in the same hologram material.
func _canopy() -> void:
	# Fainter than the branches, since the clumps overlap and add up.
	var leaf_material := _material.duplicate() as ShaderMaterial
	leaf_material.set_shader_parameter("strength", 0.2)
	for i in 14:
		var angle := _rng.randf() * TAU
		var spread := _rng.randf_range(height * 0.1, height * 0.42)
		var size := _rng.randf_range(0.9, 1.6)
		var sphere := SphereMesh.new()
		sphere.radius = size
		sphere.height = size * 1.6
		sphere.radial_segments = 10
		sphere.rings = 6
		sphere.material = leaf_material
		var clump := MeshInstance3D.new()
		clump.name = "Leaves"
		clump.mesh = sphere
		clump.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		clump.position = Vector3(cos(angle) * spread, height * _rng.randf_range(0.68, 0.95), sin(angle) * spread)
		clump.rotation = Vector3(_rng.randf(), _rng.randf() * TAU, 0.0)
		add_child(clump)


## Glowing leaves that fall from the canopy and fade before they land.
func _leaves() -> void:
	var drift := CPUParticles3D.new()
	drift.name = "FallingLeaves"
	drift.position.y = height * 0.8
	drift.amount = 40
	drift.lifetime = 5.0
	drift.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	drift.emission_sphere_radius = height * 0.35
	drift.direction = Vector3.DOWN
	drift.spread = 30.0
	drift.gravity = Vector3(0.0, -0.4, 0.0)
	drift.initial_velocity_min = 0.1
	drift.initial_velocity_max = 0.4
	drift.angular_velocity_min = -90.0
	drift.angular_velocity_max = 90.0
	drift.scale_amount_min = 0.03
	drift.scale_amount_max = 0.06
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	ramp.colors = PackedColorArray([Color(tint.r, tint.g, tint.b, 0.0), Color(tint.r, tint.g, tint.b, 0.9), Color(tint.r, tint.g, tint.b, 0.0)])
	drift.color_ramp = ramp
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_texture = MegablockKit._soft_blot()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = material
	drift.mesh = quad
	add_child(drift)


func _holo_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.35, 1.0, 0.65, 1.0);
uniform float strength = 0.55;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(float n) {
	return fract(sin(n) * 43758.5453);
}

void fragment() {
	// Bright at grazing angles, faint face-on: reads as a shell of light.
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
	float scan = 0.55 + 0.45 * sin(world_pos.y * 28.0 - TIME * 5.0);
	float band = smoothstep(0.0, 0.1, fract(world_pos.y * 0.15 - TIME * 0.35)) * 0.5 + 0.5;
	float flicker = 0.88 + 0.12 * sin(TIME * 21.0) * sin(TIME * 3.3);
	// Every so often the projection drops out for a moment.
	float glitch = step(0.96, hash(floor(TIME * 9.0))) * 0.7;
	ALBEDO = tint.rgb * strength * (0.18 + rim * 1.4) * scan * band * (flicker - glitch);
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("tint", tint)
	return material
