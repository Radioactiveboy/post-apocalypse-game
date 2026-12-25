extends SceneTree
## Checks the flashlight in the real game scene: F, the drain, the dimming and
## flicker, cutting out at 0, changing batteries both ways, dropping it and
## dying. Exits with 1 if anything's wrong. With a real renderer it can save
## pictures too:
##
##     godot --headless --path . --script res://tools/flashlight/check.gd
##     godot --path . --script res://tools/flashlight/check.gd -- shots=/tmp/flashlight-shots
##     (and again with --rendering-method gl_compatibility)

## Where the pictures are taken, as [stand, look at]: the back lane, and the
## south concourse at curfew.
const DARK := [Vector3(-40.0, 0.1, 55.5), Vector3(-10.0, 0.1, 55.5)]
const CONCOURSE := [Vector3(-16.0, 0.1, 27.0), Vector3(20.0, 0.1, 27.0)]

var _shots := ""
var _failed := 0
var _player: Node3D
var _light: Flashlight
var _said := ""


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shots="):
			_shots = arg.trim_prefix("shots=")
			DirAccess.make_dir_recursive_absolute(_shots)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = Vector2i(1280, 720)
	_run.call_deferred()


func _run() -> void:
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	_player = current_scene.get_node("Player")
	_light = _player.flashlight
	_player.message.connect(func(text: String) -> void: _said = text)
	await _frames(10)
	if _shots != "":
		await _take_shots()
	else:
		await _check_all()
		print("Flashlight: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _check_all() -> void:
	var bag: Inventory = _player.inventory
	_check(bag.count(Flashlight.ITEM) == 1 and _light.percent() == 100, "you start with a charged flashlight")
	_check(ItemIcons.icons.has(Flashlight.ITEM) and FlashlightModel.mesh(Flashlight.ITEM) != null and FlashlightModel.mesh(Flashlight.BATTERIES) != null, "it has art and models")
	await _press_f()
	_check(_light.is_on and _light._light.visible, "F turns it on")
	await _press_f()
	_check(not _light.is_on and not _light._light.visible, "F turns it off")
	var at := _light.charge
	await _frames(10)
	_check(_light.charge == at, "no drain while it's off")

	await _press_f()
	await _check_layers()
	at = _light.charge
	_light._process(48.0)
	_check(absf(at - _light.charge - 10.0) < 0.5, "48 s of light uses 10%% (%.1f)" % (at - _light.charge))
	var energies: Array[float] = []
	for charge: float in [80.0, 24.0, 13.0]:
		_light.charge = charge
		_light._process(0.0)
		energies.append(_light._light.light_energy)
	_check(energies[0] > energies[1] and energies[1] > energies[2], "it dims below 25%% (%s)" % [energies])
	_light.charge = 5.0
	var dips := 0
	for i in 200:
		_light._process(0.02)
		if not _light._light.visible or _light._light.light_energy < _light._energy * Flashlight.brightness(_light.charge) * 0.9:
			dips += 1
	_check(dips > 5 and dips < 150, "it flickers at 5%% (%d of 200 frames)" % dips)

	_light.charge = 0.01
	_light._process(0.1)
	_check(_light.charge == 0.0 and not _light.is_on and not _light._light.visible and _light.percent() == 0, "it cuts out at 0%")
	_check(_said.contains("Press [F]"), "it says what to do: " + _said)
	await _press_f()
	_check(bag.count(Flashlight.BATTERIES) == 1 and _light.percent() == 100, "F on a dead one fits spares")
	_light._process(Flashlight.SWAP_TIME)
	_light._process(0.01)
	_check(_light.is_on and _light._light.visible, "and it comes back on")

	_player.use_slot(_slot_of(Flashlight.BATTERIES))
	_check(bag.count(Flashlight.BATTERIES) == 1, "fresh batteries aren't wasted: " + _said)
	_light.charge = 50.0
	_player.use_slot(_slot_of(Flashlight.BATTERIES))
	_check(bag.count(Flashlight.BATTERIES) == 0 and _light.percent() == 100, "used from the backpack at 50%")
	_light._process(Flashlight.SWAP_TIME)
	_light.charge = 0.001
	_light._process(0.1)
	await _press_f()
	_check(not _light.is_on and _light.is_flat() and _said.contains("need batteries"), "no spares, no light: " + _said)

	_light.charge = 60.0
	await _press_f()
	_player.drop("backpack", _slot_of(Flashlight.ITEM))
	await _frames(2)
	_check(not _light.is_on and not _light._light.visible, "dropping it puts it out")
	await _press_f()
	_check(not _light.is_on, "F does nothing without one: " + _said)
	_player._respawn()
	_check(bag.count(Flashlight.ITEM) == 1 and _light.percent() == 100, "a new life has a fresh one")


## The beam passes over the player and what they hold, and nobody else.
func _check_layers() -> void:
	_player.equipment.wear("weapon", "rune_shotgun")
	await _frames(3)
	var beam := _light._light
	var astray: PackedStringArray = []
	for node in _player._model.find_children("*", "GeometryInstance3D", true, false):
		if not node is Label3D and (node as GeometryInstance3D).layers != CharacterModel.PLAYER_LAYER:
			astray.append(node.name)
	_check(astray.is_empty() and _player._model.find_child("GunModel", true, false) != null, "the player and their gun are on their own layer %s" % astray)
	for mask: int in [beam.light_cull_mask, beam.shadow_caster_mask]:
		_check(mask & CharacterModel.PLAYER_LAYER == 0 and mask & CharacterModel.RENDER_LAYER != 0, "the beam misses the player but not other people")
	_check(_light._spill.visible and _light._spill.light_cull_mask == CharacterModel.PLAYER_LAYER, "the spill lights only the player")
	# Raised, the beam meets what the gun's pointed at.
	_player.gun._up_left = 5.0
	for i in 60:
		_light._process(0.05)
	var to: Vector3 = (_player.gun.aim_point() - beam.global_position).normalized()
	_check(to.dot(-beam.global_basis.z) > 0.999, "the beam goes where a raised gun points")
	_player.gun._up_left = 0.0
	_player.equipment.wear("weapon", "")


func _take_shots() -> void:
	var clock := current_scene.get_node("HiveClock") as HiveClock
	clock.advance(12.0)
	# The New Quest banner would cover the view.
	(current_scene.find_children("*", "QuestTracker", true, false)[0] as CanvasLayer).visible = false
	_stand(CONCOURSE)
	_light.toggle()
	await _frames(20)
	await _shot("0-concourse")
	_light.toggle()
	_stand(DARK)
	var way: Vector3 = DARK[1] - DARK[0]
	await _frames(12)
	await _shot("1-off")
	_light.toggle()
	await _frames(12)
	await _shot("2-on")
	_light.charge = 14.0
	_light.changed.emit()
	await _frames(6)
	await _shot("3-low")
	_light.charge = 0.0001
	await _frames(12)
	await _shot("4-dead")
	_light.charge = 63.0
	_light.toggle()
	# Round to the front, to see it worn.
	var camera := Camera3D.new()
	current_scene.add_child(camera)
	camera.fov = 40.0
	camera.make_current()
	var front: Vector3 = _player.global_position + way.normalized() * 1.5
	camera.look_at_from_position(front + Vector3(0.0, 1.45, 0.7), _player.global_position + Vector3.UP * 1.3)
	await _frames(8)
	await _shot("5-worn-on")
	_light.toggle()
	var lamp := OmniLight3D.new()
	current_scene.add_child(lamp)
	lamp.global_position = front + Vector3(0.0, 2.0, 1.0)
	await _frames(8)
	await _shot("6-worn-off")
	lamp.queue_free()
	_player._camera.make_current()
	var menu := current_scene.get_node("CharacterMenu") as CharacterMenu
	menu.set_open(true)
	menu._gear._inspect(Flashlight.ITEM)
	await _frames(8)
	await _shot("7-backpack")
	menu.set_open(false)
	_player.drop("backpack", _slot_of(Flashlight.BATTERIES))
	await _frames(8)
	await _shot("8-dropped-batteries")


func _stand(spot: Array) -> void:
	var way: Vector3 = spot[1] - spot[0]
	_player.global_position = spot[0]
	_player._pivot.rotation.y = atan2(-way.x, -way.z)
	_player._boom.rotation.x = -0.12


func _shot(shot: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [_shots, shot], 0.92)


func _press_f() -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_F
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(2)


func _slot_of(id: String) -> int:
	for i in Inventory.SLOT_COUNT:
		if _player.inventory.get_slot(i).get("id", "") == id:
			return i
	return -1


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
	print(("ok: " if ok else "FAILED: ") + what)
