class_name ShiftFx
extends RefCounted
## Small effects shared by the shift's places: soft puffs of dust and fumes.

static var _puff: QuadMesh
static var _fire: QuadMesh
static var _spark: BoxMesh


## A soft round billboard that takes the particle's colour.
static func puff_mesh() -> QuadMesh:
	if _puff == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
		gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(1.0, 0.5)
		texture.width = 64
		texture.height = 64
		var material := StandardMaterial3D.new()
		material.albedo_texture = texture
		material.vertex_color_use_as_albedo = true
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		material.billboard_keep_scale = true
		material.roughness = 1.0
		_puff = QuadMesh.new()
		_puff.material = material
	return _puff


## A burst of rock dust: add it, then restart() it for each blow.
static func dust_burst(amount: int, spread: float) -> CPUParticles3D:
	var dust := CPUParticles3D.new()
	dust.emitting = false
	dust.one_shot = true
	dust.amount = amount
	dust.lifetime = 1.8
	dust.explosiveness = 0.9
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	dust.emission_sphere_radius = spread
	dust.direction = Vector3.UP
	dust.spread = 80.0
	dust.initial_velocity_min = 0.4
	dust.initial_velocity_max = 1.6
	dust.damping_min = 0.8
	dust.damping_max = 1.4
	dust.gravity = Vector3(0.0, -0.25, 0.0)
	dust.scale_amount_min = 0.5
	dust.scale_amount_max = 1.5
	dust.color = Color(0.55, 0.46, 0.38, 0.32)
	dust.color_ramp = AtmosphereFx.fade_ramp(Color.WHITE, 0.08, 0.4)
	dust.mesh = puff_mesh()
	return dust


## The same puff, burning: it adds light and takes none.
static func fire_mesh() -> QuadMesh:
	if _fire == null:
		_fire = puff_mesh().duplicate() as QuadMesh
		var material := _fire.material.duplicate() as StandardMaterial3D
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		material.disable_fog = true
		_fire.material = material
	return _fire


## Chips and sparks thrown off a blow, in `color`: add it, then restart()
## it. `glowing` ones light up.
static func chips(amount: int, color: Color, glowing := false) -> CPUParticles3D:
	if _spark == null:
		_spark = BoxMesh.new()
		_spark.size = Vector3.ONE * 0.035
	var mesh := _spark.duplicate() as BoxMesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.5
	if glowing:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 3.0
	mesh.material = material
	var out := CPUParticles3D.new()
	out.emitting = false
	out.one_shot = true
	out.amount = amount
	out.lifetime = 0.9
	out.explosiveness = 0.95
	out.direction = Vector3(0.0, 0.7, 1.0)
	out.spread = 50.0
	out.initial_velocity_min = 1.5
	out.initial_velocity_max = 4.5
	out.gravity = Vector3(0.0, -9.0, 0.0)
	out.scale_amount_min = 0.4
	out.scale_amount_max = 1.5
	out.angular_velocity_max = 400.0
	out.mesh = mesh
	return out
