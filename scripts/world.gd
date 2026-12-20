extends Node3D
## Builds the world: the starting level (the ground floor of a megablock,
## see Megablock and docs/lore.md), the HUD, and the atmosphere (sky, sun,
## fog, mood and ambient sound, see Atmosphere).


func _ready() -> void:
	InputSetup.register()
	_add_level()
	_add_training_dummy()
	_add_hud()
	# Last, so the level is in place when it looks for its atmo_* markers.
	_add_atmosphere()


func _add_atmosphere() -> void:
	var atmosphere := Atmosphere.new()
	atmosphere.name = "Atmosphere"
	atmosphere.preset_name = "amber"
	add_child(atmosphere)


func _add_level() -> void:
	var level := Megablock.new()
	level.name = "Megablock"
	add_child(level)


## A punching dummy just inside the gate hall barricade, beside the path out.
func _add_training_dummy() -> void:
	var dummy := TrainingDummy.new()
	dummy.name = "TrainingDummy"
	dummy.position = Vector3(-2.3, 0.0, 37.2)
	# Chest (+Z) towards the spawn.
	dummy.rotation.y = deg_to_rad(50.0)
	add_child(dummy)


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
