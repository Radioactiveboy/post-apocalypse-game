extends Node3D
## Builds the world: the environment and sun, the starting level (the ground
## floor of a megablock, see Megablock and docs/lore.md), and the HUD.


func _ready() -> void:
	InputSetup.register()
	_add_environment()
	_add_sun()
	_add_level()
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


func _add_level() -> void:
	var level := Megablock.new()
	level.name = "Megablock"
	add_child(level)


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
