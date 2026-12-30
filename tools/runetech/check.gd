extends SceneTree
## Checks RuneTech in the real game scene: trading, the curfew, what happens
## if you shoot the place up, and that the guns work on the people in it.
## Exits with 1 if anything's wrong. With a real renderer it can save
## pictures too:
##
##     godot --headless --fixed-fps 60 --path . --script res://tools/runetech/check.gd
##     godot --path . --script res://tools/runetech/check.gd -- shots=/tmp/runetech-shots
##     (and again with --rendering-method gl_compatibility)
##
## only=NAME runs one part (trade, curfew, shots, street, thug), or takes one picture.

const NIGHT := 23.0
const MORNING := 8.5

var _shots := ""
var _only := ""
var _failed := 0
var _player: Node3D
var _shop: RuneTech
var _clock: HiveClock
var _camera: Camera3D
var _said: Array[String] = []


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shots="):
			_shots = arg.trim_prefix("shots=")
			DirAccess.make_dir_recursive_absolute(_shots)
		if arg.begins_with("only="):
			_only = arg.trim_prefix("only=")
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = Vector2i(1280, 720)
	_run.call_deferred()


func _run() -> void:
	if _shots != "":
		await _new_game()
		await _take_shots()
		quit(0)
		return
	for part: Array in [["trade", _check_trade], ["curfew", _check_curfew], ["shots", _check_shots], ["street", _check_street], ["thug", _check_thug]]:
		if _only == "" or _only == part[0]:
			print("- ", part[0])
			await _new_game()
			await part[1].call()
	print("RuneTech: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _new_game() -> void:
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	_player = current_scene.get_node("Player")
	_clock = HiveClock.find(self)
	_shop = RuneTech.find(self)
	_said.clear()
	_player.message.connect(func(text: String) -> void: _said.append(text))
	await _frames(10)


func _check_trade() -> void:
	var bag: Inventory = _player.inventory
	var stock := Traders.stock("runetech")
	for id: String in ["rune_pistol", "rune_smg", "rune_shotgun", "pistol_rounds", "shotgun_shells", "rune_baton", "padded_vest", "plate_vest", "ballistic_helmet"]:
		_check(ItemIcons.icons.has(id) and Weapons.mesh(id) != null and stock.has(id), "%s has art, a model and is in stock" % id)
	_check(_shop.keeper != null and _shop.keeper.visible, "Thole's in")
	_check(_shop.to_local(_shop.keeper.global_position).z > RuneTech.COUNTER_Z, "behind his glass")
	_check(_shop._guard() != null and _shop.to_local(_shop._guard().global_position).z < 0.0, "there's a guard on the door")
	bag.add(Traders.KIN, 100)
	_check(Traders.buy("runetech", "rune_pistol", 1, bag) == 1 and Traders.buy("runetech", "pistol_rounds", 2, bag) == 2, "he sells a pistol (%d Kin) and rounds (%d a box)" % [Traders.buy_price("runetech", "rune_pistol"), Traders.buy_price("runetech", "pistol_rounds")])
	_check(bag.count("pistol_rounds") == 20 and bag.count(Traders.KIN) == 100 - Traders.buy_price("runetech", "rune_pistol") - 2 * Traders.buy_price("runetech", "pistol_rounds"), "two boxes is twenty rounds, paid for by the box")
	for gun: String in ["rune_pistol", "rune_shotgun"]:
		_check(Items.box(Guns.DEFS[gun]["ammo"]) == Guns.DEFS[gun]["magazine"], "a box fills the %s" % Items.display_name(gun))
	for id: String in ["pistol_rounds", "shotgun_shells"]:
		_check(Traders.sell_price("runetech", id) * Items.box(id) < Traders.buy_price("runetech", id), "no profit in selling %s back" % Items.display_name(id))
	_check(Traders.buys("runetech", "shiv") and Traders.buys("runetech", "plate_vest") and not Traders.buys("runetech", "canned_food"), "he buys weapons and armour, not beans")
	_check(not DialogueLibrary.get_conversation("rune_clerk").is_empty() and not DialogueLibrary.get_conversation("rune_guard").is_empty(), "they've something to say")
	_check(NpcErrands.is_open(self, "buy_rounds"), "townsfolk can shop there")
	_put(Vector3(0.2, 0.05, 3.2))
	await _physics(20)
	_check(_player.focus_target() != null and _player.focus_target().get_parent() == _shop.keeper, "you can talk to him through the hatch (%s)" % _player.focus_target())
	_put(Vector3(-0.6, 0.05, 10.0))
	await _physics(20)
	_check(_player.focus_target() is RuneBackDoor, "and look at the vault door round the back (%s)" % _player.focus_target())
	# Walking in armed.
	for i in Inventory.SLOT_COUNT:
		if bag.get_slot(i).get("id", "") == "rune_pistol":
			_player.equipment.equip_from(bag, i)
	_player.equipment.wear("torso", "plate_vest")
	_player.equipment.wear("head", "ballistic_helmet")
	_check(Armour.kind_of(_shop) == Armour.BULLET and absf(Armour.let_through(_player.equipment, _shop, HitZones.CHEST) - 0.35) < 0.01, "a plate vest and helmet stop most of what the turrets do (%d%% gets through)" % roundi(Armour.let_through(_player.equipment, _shop, HitZones.CHEST) * 100.0))
	_player.equipment.clear_slot("torso")
	_player.equipment.clear_slot("head")
	_check(_player.gun.gun == "rune_pistol", "the pistol can be wielded")
	var armed := [false]
	_shop.scanner.scanned.connect(func(with_weapon: bool) -> void: armed[0] = with_weapon)
	_put(Vector3(2.25, 0.05, 0.9))
	await _physics(3)
	_put(Vector3(2.25, 0.05, 1.5))
	await _physics(3)
	_check(armed[0] and not DialogueState.has_flag("runetech_barred"), "the scanner notices, and nobody minds")


func _check_curfew() -> void:
	_put(Vector3(0.2, 0.05, 3.0))
	_clock.advance(NIGHT - _clock.hour)
	await _seconds(1.5)
	_check(_shop.hours.is_open and _said.any(func(t: String) -> bool: return t.contains("right of way")), "he asks you to leave at curfew")
	await _seconds(RuneTech.OVERSTAY_NOTICE)
	_check(_said.any(func(t: String) -> bool: return t.contains("ceiling will count")), "then the ceiling does")
	var health: float = _player.stats.health
	await _seconds(RuneTech.OVERSTAY_FIRE + 1.5)
	_check(_player.stats.health < health - 10.0, "then it stops asking")
	_put(Vector3(2.25, 0.05, -4.0))
	await _seconds(6.0)
	_check(not _shop.hours.is_open and not ShopHours.is_trading(self, "runetech"), "with you out, it shuts")
	_check(_shop.shutter.is_secured(), "the shutter's down and the bars are across")
	_check(not _shop.keeper.visible and _shop._guard().visible, "Thole's gone home and the guard hasn't")
	var query := PhysicsRayQueryParameters3D.create(_shop.to_global(Vector3(2.25, 1.2, -2.0)), _shop.to_global(Vector3(2.25, 1.2, 2.0)), 1)
	var hit := _player.get_world_3d().direct_space_state.intersect_ray(query)
	_check(not hit.is_empty() and _shop.to_local(hit["position"]).z < 0.0, "nothing gets through the door")
	_put(Vector3(0.0, 0.05, -1.4))
	await _physics(20)
	_said.clear()
	_player.interact_focused()
	_check(_player.focus_target() == _shop.shutter and not _said.is_empty(), "trying it gets you nowhere (%s)" % _player.focus_target())
	_put(Vector3(0.0, 0.05, -6.0))
	_clock.advance(MORNING + 24.0 - _clock.hour)
	await _seconds(6.0)
	_check(_shop.hours.is_open and _shop.keeper.visible and not _shop.shutter.is_secured() and _shop.shutter.is_open, "open again in the morning")


func _arm(id: String, rounds: int) -> void:
	_player.equipment.wear("weapon", id)
	_player.gun.loaded[id] = rounds


## Firing in the shop: turrets, out on your ear, barred, and paying to get back in.
func _check_shots() -> void:
	_arm("rune_pistol", 10)
	_put(Vector3(-1.6, 0.05, 2.4))
	await _physics(30)
	_player.gun.pull()
	await _seconds(0.6)
	_check(_player.gun.rounds() == 9 and DialogueState.has_flag("runetech_barred"), "a shot in the shop gets you barred")
	await _seconds(3.5)
	_check(_player.stats.health < 60.0 and not _player.stats.dead, "and shot (%d health left)" % _player.stats.health)
	_player.stats.health = 20.0
	_player.gun.pull()
	await _seconds(6.0)
	_check(_shop.to_local(_player.global_position).z < 0.0 and not _player.stats.dead and not _player.input_locked, "again, and you wake up on the concourse")
	var openings: Array = DialogueLibrary.get_conversation("rune_clerk")["openings"]
	_check(openings.any(func(o: Dictionary) -> bool: return o["if"] is String and o["if"] == "runetech_barred" and o["next"] == "barred") and _shop.scanner.barred, "Thole won't serve you")
	_shop.dialogue_action("runetech_reinstate", _player)
	_check(not DialogueState.has_flag("runetech_barred") and not _shop.scanner.barred, "till you've paid")


## Shooting at the shop, and the guard, from outside.
func _check_street() -> void:
	_arm("rune_pistol", 10)
	var guard := _shop._guard()
	_put(Vector3(-2.0, 0.05, -5.0))
	await _physics(40)
	await _aim(guard.global_position + Vector3.UP * 1.2)
	await _physics(3)
	_player.gun.pull()
	await _seconds(0.5)
	_check(guard.is_fighting() and DialogueState.has_flag("runetech_barred"), "shooting the guard starts a fight and gets you barred")
	await _new_game()
	_arm("rune_pistol", 10)
	_put(Vector3(-2.0, 0.05, -14.0))
	_player._pivot.rotation.y = _shop.global_rotation.y
	await _physics(20)
	_player.gun.pull()
	await _seconds(0.5)
	_check(_player.gun.rounds() == 9 and not DialogueState.has_flag("runetech_barred"), "a shot somewhere else is somebody else's problem")
	# Nobody who can't fight back.
	var bystander: Npc = null
	for node in get_nodes_in_group("npcs"):
		if node is Npc and (node as Npc).npc_id == "tull":
			bystander = node
	bystander.global_position = _shop.to_global(Vector3(-2.0, 0.0, -12.0))
	_put(Vector3(-2.0, 0.05, -14.0))
	await _physics(20)
	bystander.global_position = _shop.to_global(Vector3(-2.0, 0.0, -12.0))
	await _aim(bystander.global_position + Vector3.UP * 1.3)
	await _physics(3)
	_player.gun.pull()
	await _seconds(0.3)
	_check(_player.gun.rounds() == 9, "you can't bring yourself to shoot a bystander")


## The guns do what they're for.
func _check_thug() -> void:
	var thug: Thug = null
	for node in get_nodes_in_group(GameMusic.ENEMY_GROUP):
		if node is Thug and not node is KingsEnforcer and (node as Thug).is_visible_in_tree() and (node as Thug).state == Thug.State.LURK:
			thug = node
			break
	_check(thug != null, "there's a thug to try it on")
	if thug == null:
		return
	var level: int = _player.progression.xp
	for id: String in ["rune_pistol", "rune_shotgun"]:
		_arm(id, 5)
		_player.stats.reset()
		var ahead := (-thug.global_basis.z).slide(Vector3.UP).normalized()
		_player.global_position = thug.global_position + ahead * 3.0
		await _aim(thug.global_position + Vector3.UP * 1.2)
		await _physics(25)
		var health: float = thug.stats.health
		for shot in 4:
			if thug.stats.dead:
				break
			_player.stats.reset()
			await _aim(thug.global_position + Vector3.UP * 1.2)
			_player.gun.pull()
			await _seconds(1.0)
		_check(thug.stats.health < health or thug.stats.dead, "%s: %d health to %d" % [id, health, thug.stats.health])
		if thug.stats.dead:
			break
	_check(thug.stats.dead, "a few shots put him down")
	_check(_player.progression.xp > level or _player.progression.level > 1, "and it's worth experience")


## Turns the camera till `point` is under the crosshair. It swings round the
## head as it turns, so that takes a few goes.
func _aim(point: Vector3) -> void:
	for i in 8:
		var way: Vector3 = (point - _player._camera.global_position).normalized()
		_player._pivot.global_rotation.y = atan2(-way.x, -way.z)
		_player._boom.rotation.x = asin(way.y)
		await physics_frame


# --- Pictures -------------------------------------------------------------------------

func _take_shots() -> void:
	(current_scene.find_children("*", "QuestTracker", true, false)[0] as CanvasLayer).visible = false
	_camera = Camera3D.new()
	_camera.fov = 62.0
	current_scene.add_child(_camera)
	_camera.make_current()
	_put(Vector3(-14.0, 0.05, -8.0))
	await _physics(30)
	for shot: Array in [
		["01-front", Vector3(-1.6, 1.9, -9.0), Vector3(0.0, 3.4, 0.0)],
		["01b-open", Vector3(2.0, 1.7, -3.0), Vector3(2.25, 3.0, -0.5)],
		["02-window", Vector3(-1.2, 1.7, -2.6), Vector3(-1.2, 1.5, 0.6)],
		["03-inside", Vector3(2.9, 1.9, 0.75), Vector3(-1.4, 1.4, 4.8)],
		["04-counter", Vector3(0.6, 1.65, 2.7), Vector3(0.1, 1.45, 5.4)],
		["04b-thole", Vector3(0.45, 1.68, 4.45), Vector3(0.2, 1.66, 5.15)],
		["05-cases", Vector3(1.7, 1.9, 3.9), Vector3(-3.4, 1.0, 1.6)],
		["05b-safe", Vector3(-0.4, 1.8, 2.2), Vector3(-3.7, 2.4, 2.2)],
		["05c-safer", Vector3(0.6, 1.8, 2.75), Vector3(4.0, 2.4, 2.75)],
		["06-guard", Vector3(2.6, 1.6, -3.6), Vector3(3.6, 1.25, -1.0)],
		["07-vault", Vector3(1.4, 1.7, 11.2), Vector3(-0.6, 1.4, 8.8)],
		["08-scanner", Vector3(0.4, 1.6, 3.6), Vector3(2.4, 1.7, 0.6)],
	]:
		await _snap(shot[0], shot[1], shot[2])
	if _wanted("09-aiming"):
		_arm("rune_shotgun", 5)
		_player.equipment.wear("torso", "plate_vest")
		_player.equipment.wear("head", "ballistic_helmet")
		_player.inventory.add("shotgun_shells", 20)
		_put(Vector3(-1.0, 0.05, -9.0))
		_player._pivot.rotation.y = _shop.global_rotation.y + 0.35
		_player._camera.make_current()
		await _physics(30)
		await _frames(3)
		_save("09-armed")
		_player.gun._up_left = 9.0
		_player._aiming = 1.0
		await _physics(20)
		_player._camera.fov = 58.0
		await _frames(2)
		_save("10-raised")
		_camera.make_current()
		_player.gun._up_left = 0.0
		_put(Vector3(-14.0, 0.05, -8.0))
	if _wanted("10b-trading"):
		_player.inventory.add(Traders.KIN, 100)
		ShopWindow.open_for("runetech", _player, _shop.keeper)
		var window := root.find_children("*", "ShopWindow", true, false)[0] as ShopWindow
		window._buy("pistol_rounds", 2)
		window._pick("wares", "shotgun_shells")
		await _frames(50)
		_save("10b-trading")
		window.queue_free()
		paused = false
		await _frames(5)
	if _wanted("11-shut"):
		_clock.advance(NIGHT - _clock.hour)
		await _seconds(2.6)
		await _snap("11-shutting", Vector3(-2.4, 1.8, -6.5), Vector3(0.0, 2.0, 0.0))
		await _seconds(4.0)
		await _snap("12-shut", Vector3(-1.6, 1.9, -9.0), Vector3(0.0, 3.0, 0.0))
		await _snap("13-bars", Vector3(0.8, 1.6, -3.0), Vector3(3.2, 1.6, -0.2))


func _wanted(shot: String) -> bool:
	return _only == "" or shot.begins_with(_only)


func _snap(shot: String, from: Vector3, to: Vector3) -> void:
	if not _wanted(shot) and not _only.is_empty() and not shot.begins_with(_only):
		return
	_camera.look_at_from_position(_shop.to_global(from), _shop.to_global(to))
	await _frames(4)
	_save(shot)


func _save(shot: String) -> void:
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [_shots, shot], 0.92)
	print("  ", shot)


func _put(at: Vector3) -> void:
	_player.global_position = _shop.to_global(at)
	_player.velocity = Vector3.ZERO


func _seconds(time: float) -> void:
	# (Nothing to see meanwhile, and drawing it is slow without a GPU.)
	root.disable_3d = true
	await _physics(roundi(time * Engine.physics_ticks_per_second))
	root.disable_3d = false


func _physics(count: int) -> void:
	for i in count:
		await physics_frame


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  WRONG ") + what)
	if not ok:
		_failed += 1
