extends Node3D
## Builds the placeholder test world: sky and sun, flat ground, and scattered
## crates and ruined pillars to walk around. Replaced by Terrain3D later.

const GROUND_SIZE := 400.0
const PROP_COUNT := 120
const PROP_RADIUS := 150.0
const RNG_SEED := 1337


func _ready() -> void:
	InputSetup.register()
	_add_environment()
	_add_sun()
	_add_ground()
	_add_props()


func _add_environment() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.45, 0.42, 0.36)
	sky_material.sky_horizon_color = Color(0.72, 0.62, 0.48)
	sky_material.ground_horizon_color = Color(0.5, 0.45, 0.38)
	sky_material.ground_bottom_color = Color(0.2, 0.18, 0.15)

	var sky := Sky.new()
	sky.sky_material = sky_material

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.66, 0.58, 0.46)
	env.fog_density = 0.008

	var world_env := WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	add_child(world_env)


func _add_sun() -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	sun.light_color = Color(1.0, 0.88, 0.7)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	add_child(sun)


func _add_ground() -> void:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(GROUND_SIZE, GROUND_SIZE)
	mesh.material = _flat_material(Color(0.36, 0.31, 0.24))

	var shape := BoxShape3D.new()
	shape.size = Vector3(GROUND_SIZE, 1.0, GROUND_SIZE)

	var ground := _static_body(mesh, shape, Vector3(0.0, -0.5, 0.0))
	ground.name = "Ground"
	add_child(ground)
	# The plane mesh sits on the collision box's top face.
	ground.get_child(0).position.y = 0.5


func _add_props() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = RNG_SEED
	var crate_material := _flat_material(Color(0.42, 0.3, 0.2))
	var concrete_material := _flat_material(Color(0.55, 0.54, 0.5))

	for i in PROP_COUNT:
		var pos := Vector3(rng.randf_range(-PROP_RADIUS, PROP_RADIUS), 0.0, rng.randf_range(-PROP_RADIUS, PROP_RADIUS))
		if pos.length() < 6.0:
			continue  # Keep the spawn point clear.
		var size: Vector3
		var material: Material
		if rng.randf() < 0.6:
			size = Vector3.ONE * rng.randf_range(0.8, 1.6)
			material = crate_material
		else:
			size = Vector3(rng.randf_range(1.0, 3.0), rng.randf_range(3.0, 10.0), rng.randf_range(1.0, 3.0))
			material = concrete_material
		var mesh := BoxMesh.new()
		mesh.size = size
		mesh.material = material
		var shape := BoxShape3D.new()
		shape.size = size
		pos.y = size.y / 2.0
		var prop := _static_body(mesh, shape, pos)
		prop.rotation.y = rng.randf_range(0.0, TAU)
		add_child(prop)


func _static_body(mesh: Mesh, shape: Shape3D, pos: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = mesh
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	return body


func _flat_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.95
	return material
