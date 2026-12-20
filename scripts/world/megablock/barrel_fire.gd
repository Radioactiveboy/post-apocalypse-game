class_name BarrelFire
extends Node3D
## The fire in a burn barrel: licking flame tongues that start just inside
## the rim and rise about half a metre, a few sparks spitting higher, and a
## thin smoke trail. Put the node at the centre of the barrel's open top.
## CPU particles only, so it runs the same on the web.

## Radius of the barrel's mouth, so flames stay inside it.
@export var radius := 0.22

static var _flame_texture: ImageTexture


func _ready() -> void:
	_add_flames()
	_add_sparks()
	_add_smoke()


func _add_flames() -> void:
	var flames := _particles("Flames", 28, 0.55)
	flames.position.y = -0.06
	flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	flames.emission_ring_axis = Vector3.UP
	flames.emission_ring_radius = radius * 0.75
	flames.emission_ring_inner_radius = 0.0
	flames.emission_ring_height = 0.02
	flames.direction = Vector3.UP
	flames.spread = 8.0
	flames.gravity = Vector3(0.0, 1.2, 0.0)
	flames.initial_velocity_min = 0.35
	flames.initial_velocity_max = 0.7
	flames.scale_amount_min = 0.7
	flames.scale_amount_max = 1.1
	flames.scale_amount_curve = _curve([Vector2(0.0, 0.5), Vector2(0.25, 1.0), Vector2(1.0, 0.15)])
	flames.color_ramp = _ramp([0.0, 0.3, 0.7, 1.0], [Color(1.0, 0.85, 0.45, 0.9), Color(1.0, 0.55, 0.12, 0.85), Color(0.75, 0.18, 0.03, 0.5), Color(0.3, 0.05, 0.0, 0.0)])
	var material := _material(_flame(), true)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.22, 0.38)
	quad.center_offset = Vector3(0.0, 0.15, 0.0)
	quad.material = material
	flames.mesh = quad
	add_child(flames)


func _add_sparks() -> void:
	var sparks := _particles("Sparks", 10, 1.4)
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = radius * 0.6
	sparks.direction = Vector3.UP
	sparks.spread = 25.0
	sparks.gravity = Vector3(0.0, 0.6, 0.0)
	sparks.initial_velocity_min = 0.6
	sparks.initial_velocity_max = 1.4
	sparks.scale_amount_min = 0.5
	sparks.scale_amount_max = 1.0
	sparks.color_ramp = _ramp([0.0, 0.7, 1.0], [Color(1.0, 0.75, 0.3, 1.0), Color(1.0, 0.4, 0.05, 0.8), Color(0.6, 0.1, 0.0, 0.0)])
	var quad := QuadMesh.new()
	quad.size = Vector2(0.025, 0.025)
	quad.material = _material(MegablockKit._soft_blot(), true)
	sparks.mesh = quad
	add_child(sparks)


func _add_smoke() -> void:
	var smoke := _particles("Smoke", 10, 3.5)
	smoke.position.y = 0.45
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = radius * 0.5
	smoke.direction = Vector3.UP
	smoke.spread = 10.0
	smoke.gravity = Vector3(0.15, 0.25, 0.0)
	smoke.initial_velocity_min = 0.3
	smoke.initial_velocity_max = 0.5
	smoke.scale_amount_min = 0.6
	smoke.scale_amount_max = 1.0
	smoke.scale_amount_curve = _curve([Vector2(0.0, 0.3), Vector2(1.0, 1.6)])
	smoke.color_ramp = _ramp([0.0, 0.2, 1.0], [Color(0.15, 0.13, 0.12, 0.0), Color(0.15, 0.13, 0.12, 0.35), Color(0.2, 0.19, 0.18, 0.0)])
	var quad := QuadMesh.new()
	quad.size = Vector2(0.6, 0.6)
	quad.material = _material(MegablockKit._soft_blot(), false)
	smoke.mesh = quad
	add_child(smoke)


func _particles(node_name: String, amount: int, lifetime: float) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.name = node_name
	particles.amount = amount
	particles.lifetime = lifetime
	particles.randomness = 0.4
	particles.local_coords = false
	return particles


func _material(texture: Texture2D, additive: bool) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_texture = texture
	material.disable_receive_shadows = true
	return material


## A soft teardrop: wide and bright at the bottom, narrowing to a tip.
static func _flame() -> ImageTexture:
	if _flame_texture == null:
		const W := 32
		const H := 64
		var image := Image.create(W, H, false, Image.FORMAT_RGBA8)
		for y in H:
			# v runs 0 at the tip (top of the image) to 1 at the base.
			var v := float(y) / (H - 1)
			var width := 0.5 * pow(sin(PI * clampf(v * 0.85 + 0.1, 0.0, 1.0)), 0.8) * pow(v, 0.35)
			for x in W:
				var dx := absf(float(x) / (W - 1) - 0.5)
				var inside := clampf(1.0 - dx / maxf(width, 0.001), 0.0, 1.0)
				var alpha := pow(inside, 1.5) * smoothstep(0.0, 0.35, v) * (1.0 - smoothstep(0.85, 1.0, v) * 0.6)
				image.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
		image.generate_mipmaps()
		_flame_texture = ImageTexture.create_from_image(image)
	return _flame_texture


static func _curve(points: Array[Vector2]) -> Curve:
	var curve := Curve.new()
	for p in points:
		curve.add_point(p)
	return curve


static func _ramp(offsets: Array[float], colors: Array[Color]) -> Gradient:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array(offsets)
	ramp.colors = PackedColorArray(colors)
	return ramp
