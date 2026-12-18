extends Node3D
## Builds the placeholder test world: sky and sun, flat ground, the camp
## around the spawn point (see StartingArea), scattered crates and ruined
## pillars to walk around, and loot to scavenge.
## Replaced by Terrain3D later.

const GROUND_SIZE := 400.0
const PROP_COUNT := 120
const PROP_RADIUS := 150.0
const RNG_SEED := 1337
## Random props stay outside this radius, so the camp keeps its open ground.
const CAMP_RADIUS := 22.0
const LOOT_COUNT := 60
const LOOT_RADIUS := 60.0
## Rarer items are listed fewer times.
const LOOT_TABLE: Array[String] = ["canned_food", "canned_food", "canned_food", "water", "water", "water", "medkit", "scrap", "scrap"]


func _ready() -> void:
	InputSetup.register()
	_add_environment()
	_add_sun()
	_add_ground()
	_add_starting_area()
	_add_props()
	_add_loot()
	_add_hud()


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
	# Desktop (Forward+) only; the web renderer skips these, so they cost nothing there.
	env.ssao_enabled = true
	env.ssil_enabled = true
	env.glow_enabled = true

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
	# Shorter shadow range puts more shadow-map detail near the player, so the
	# character's own shadows (arms on body, cap on face) come out crisp.
	sun.directional_shadow_max_distance = 80.0
	sun.directional_shadow_blend_splits = true
	sun.shadow_blur = 1.5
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


func _add_starting_area() -> void:
	var area := StartingArea.new()
	area.name = "StartingArea"
	add_child(area)


func _add_props() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = RNG_SEED
	var crate_material := _flat_material(Color(0.42, 0.3, 0.2))
	var concrete_material := _flat_material(Color(0.55, 0.54, 0.5))

	for i in PROP_COUNT:
		var pos := Vector3(rng.randf_range(-PROP_RADIUS, PROP_RADIUS), 0.0, rng.randf_range(-PROP_RADIUS, PROP_RADIUS))
		if pos.length() < CAMP_RADIUS:
			continue  # Keep the camp around the spawn point clear.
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


func _add_loot() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = RNG_SEED + 1
	for i in LOOT_COUNT:
		var pickup := Pickup.new()
		pickup.item_id = LOOT_TABLE[rng.randi() % LOOT_TABLE.size()]
		# Ring around the spawn so the first few finds are close by.
		var pos := Vector3.ZERO
		while true:
			var angle := rng.randf() * TAU
			var distance := rng.randf_range(4.0, LOOT_RADIUS)
			pos = Vector3(cos(angle) * distance, 0.0, sin(angle) * distance)
			if not StartingArea.is_blocked(pos):
				break  # Not inside the shack walls or under the car.
		pickup.position = pos
		add_child(pickup)


func _add_hud() -> void:
	var player := $Player
	var hud := Hud.new()
	hud.name = "Hud"
	add_child(hud)
	hud.bind(player.stats, player.inventory)
	hud.set_portrait_model(player.MODEL_PATH, player.equipment)
	player.prompt_changed.connect(hud.set_prompt)
	player.message.connect(hud.show_message)

	var backpack := InventoryScreen.new()
	backpack.name = "InventoryScreen"
	add_child(backpack)
	backpack.bind(player.inventory, player.equipment, player.MODEL_PATH)
	backpack.opened_changed.connect(func(open: bool) -> void: player.input_locked = open)
	backpack.use_requested.connect(player.use_slot)
	backpack.drop_requested.connect(player.drop)
	player.stats.died.connect(backpack.set_open.bind(false))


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
