extends SceneTree
## Puts the player in a bare lit room with a training dummy and tries every
## gun (Guns): that it fires, hits, runs dry, reloads and is saved. With
## shots=DIR and a real renderer it also takes pictures of each one carried,
## aimed, fired and reloaded, and of the armour worn:
##
##     godot --headless --path . --script res://tools/weapons/guns_check.gd
##     godot --path . --script res://tools/weapons/guns_check.gd -- shots=/tmp/gun-shots
##
## Prints PASS or FAIL per check, and exits 1 if any failed.

var _shots := ""
var _player: CharacterBody3D
var _dummy: TrainingDummy
var _camera: Camera3D
var _landed := 0.0
var _failed := 0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shots="):
			_shots = arg.trim_prefix("shots=")
	if _shots != "":
		DirAccess.make_dir_recursive_absolute(_shots)
	InputSetup.register()
	_setup.call_deferred()


func _setup() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	current_scene = stage
	_build_room(stage)
	_player = (load("res://scripts/player.gd") as GDScript).new()
	stage.add_child(_player)
	_dummy = TrainingDummy.new()
	_dummy.position = Vector3(0.0, 0.0, -5.0)
	stage.add_child(_dummy)
	_camera = Camera3D.new()
	_camera.fov = 40.0
	stage.add_child(_camera)
	(_player.gun as Gun).landed.connect(func(_target: Node3D, damage: float) -> void: _landed += damage)
	_run.call_deferred()


func _run() -> void:
	await _physics(30)
	var gun: Gun = _player.gun
	for id: String in Guns.DEFS:
		var def: Dictionary = Guns.DEFS[id]
		var ammo: String = def["ammo"]
		_player.equipment.wear("weapon", id)
		await _physics(20)
		await _picture(id + "_carried")
		_check(not gun.pull(), id + ": empty, with nothing for it, it only clicks")
		_player.inventory.add(ammo, 40)
		gun.reload()
		await _physics(8)
		_check(gun.is_reloading(), id + ": reloads")
		await _physics(int(float(def["reload"]) * 25.0))
		await _picture(id + "_reloading")
		await _physics(int((float(def["reload"]) * (int(def["magazine"]) if def.has("by_shell") else 1) + 0.6) * 60.0))
		_check(gun.rounds() == int(def["magazine"]) and _player.inventory.count(ammo) == 40 - int(def["magazine"]), id + ": full, out of the backpack")
		_look_at(_dummy.global_position + Vector3.UP * 1.2)
		await _physics(10)
		_landed = 0.0
		gun.pull()
		await _until(func() -> bool: return gun.rounds() < int(def["magazine"]), 60)
		await _picture(id + "_fired")
		# From the hip, so one may go wide.
		for again in 4:
			if _landed > 0.0:
				break
			await _physics(40)
			gun.pull()
			await _physics(20)
		_check(_landed >= float(def["damage"]), id + ": hits what it's pointed at (%d)" % int(_landed))
		if def["auto"]:
			gun.ready_to_fire = true
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			Input.action_press("attack")
			await _physics(60)
			Input.action_release("attack")
			if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
				_check(gun.rounds() < int(def["magazine"]) - 6, id + ": keeps firing while it's held")
		await _physics(60)
		if _shots != "":
			for angle: Array in [["_up", 45.0, 0.0], ["_down", -40.0, 0.0]]:
				_player._boom.rotation.x = deg_to_rad(angle[1])
				gun._up_left = 5.0
				await _physics(30)
				await _picture(id + angle[0])
			_player._boom.rotation.x = 0.0
			for way: Array in [["_strafe", "move_left"], ["_back", "move_back"], ["_across", "move_right"]]:
				gun._up_left = 5.0
				Input.action_press(way[1])
				await _physics(35)
				await _picture(id + way[0])
				Input.action_release(way[1])
				_player.global_position = Vector3.ZERO
			await _physics(20)
		_player.inventory.remove(ammo, _player.inventory.count(ammo))
	# Saved and brought back.
	var state: Dictionary = gun.save_state()
	var had := gun.loaded.duplicate()
	gun.reset()
	_check(gun.loaded.is_empty(), "dying empties them")
	gun.load_state(state)
	_check(gun.loaded == had and not had.is_empty(), "what's in each gun is saved")
	# Bare hands and blades still work.
	_player.equipment.wear("weapon", "rune_baton")
	await _physics(20)
	_check(gun.gun == "" and not gun.is_up(), "the baton isn't a gun")
	_check(_player._fists.weapon == "rune_baton", "and swings like a weapon")
	await _picture("rune_baton_carried")
	for worn: Array in [["padded_vest", ""], ["plate_vest", "ballistic_helmet"]]:
		_player.equipment.wear("torso", worn[0])
		if worn[1] != "":
			_player.equipment.wear("head", worn[1])
		await _physics(20)
		await _picture(worn[0] + "_front", Vector3(-0.9, 1.5, -2.6))
		await _picture(worn[0] + "_back", Vector3(1.3, 1.6, 2.4))
	_player.flashlight.toggle()
	_player.equipment.wear("weapon", "rune_shotgun")
	await _physics(20)
	await _picture("dressed", Vector3(-1.2, 1.5, -3.2))
	print("GUNS DONE, %d failed" % _failed)
	quit(1 if _failed > 0 else 0)


func _look_at(point: Vector3) -> void:
	# Twice, as the camera moves with the look.
	for i in 3:
		var way: Vector3 = (point - _player._camera.global_position).normalized()
		_player._pivot.rotation.y = atan2(-way.x, -way.z)
		_player._boom.rotation.x = asin(way.y)
		_player._pivot.force_update_transform()
		_player._camera.force_update_transform()


func _picture(shot: String, from := Vector3(-2.3, 1.55, -1.7)) -> void:
	if _shots == "":
		return
	_camera.look_at_from_position(from, Vector3(0.0, 1.15, 0.0))
	_camera.current = true
	await process_frame
	await process_frame
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [_shots, shot])
	_player._camera.current = true


func _physics(count: int) -> void:
	for i in count:
		await physics_frame


func _until(done: Callable, frames: int) -> void:
	for i in frames:
		if done.call():
			return
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failed += 1


func _build_room(stage: Node3D) -> void:
	var floor_body := StaticBody3D.new()
	for part: Array in [[Vector3(20.0, 0.2, 20.0), Vector3(0.0, -0.1, 0.0)], [Vector3(20.0, 5.0, 0.2), Vector3(0.0, 2.5, -8.0)]]:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = part[0]
		shape.shape = box
		shape.position = part[1]
		floor_body.add_child(shape)
		var mesh := MeshInstance3D.new()
		var slab := BoxMesh.new()
		slab.size = part[0]
		var concrete := StandardMaterial3D.new()
		concrete.albedo_color = Color(0.26, 0.25, 0.24)
		concrete.roughness = 0.9
		slab.material = concrete
		mesh.mesh = slab
		mesh.position = part[1]
		floor_body.add_child(mesh)
	stage.add_child(floor_body)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.08, 0.08, 0.09)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.58, 0.55)
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	stage.add_child(world_env)
	for lamp: Array in [[Color(1.0, 0.85, 0.65), 1.6, Vector3(-40.0, 210.0, 0.0)], [Color(0.6, 0.75, 1.0), 0.8, Vector3(-20.0, 30.0, 0.0)]]:
		var light := DirectionalLight3D.new()
		light.light_color = lamp[0]
		light.light_energy = lamp[1]
		light.rotation_degrees = lamp[2]
		stage.add_child(light)
