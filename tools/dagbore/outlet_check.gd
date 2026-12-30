extends SceneTree
## Checks the Dagbore company outlet in the real game scene: the way to it from
## the front doors, what it stocks,
## what finished shifts and standing unlock, prices, being barred, the picks,
## the overnight restock and what Orrin Pell says. Exits with 1 if anything's
## wrong. With a real renderer it can save pictures instead:
##
##     godot --headless --path . --script res://tools/dagbore/outlet_check.gd
##     godot --path . --fixed-fps 60 --script res://tools/dagbore/outlet_check.gd -- shots=/tmp/outlet-shots
##     (and again with --rendering-method gl_compatibility)
##
## only=A,B takes just the pictures whose names start with those.

const OUTLET := CompanyOutlet.TRADER
const FACTION := DagboreLabour.FACTION

var _shots := ""
var _only := ""
var _failed := 0
var _player: Node3D
var _outlet: CompanyOutlet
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
	await _new_game()
	if _shots != "":
		await _take_shots()
		quit(0)
		return
	await _check_way()
	_check_stock()
	_check_locks()
	_check_work()
	_check_restock()
	_check_talk()
	print("Company outlet: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _new_game() -> void:
	SaveGame.prepare_new()
	# (Nothing to see till the pictures, and drawing it is slow without a GPU.)
	root.disable_3d = true
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	_player = current_scene.get_node("Player")
	_outlet = CompanyOutlet.find(self)
	_player.message.connect(func(text: String) -> void: _said.append(text))
	await _frames(12)


func _relations() -> Relations:
	return _player.relations


func _stand_at(standing: int) -> void:
	_relations().change(FACTION, standing - _relations().standing(FACTION))


## In at the front doors, past the noticeboards, out the back and up to the
## counter, on foot.
func _check_way() -> void:
	print("- the way there")
	var centre := _outlet.get_parent() as Node3D
	var body := CharacterBody3D.new()
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.95
	body.add_child(shape)
	body.collision_mask = _player.collision_mask
	current_scene.add_child(body)
	body.global_position = centre.to_global(Vector3(0.0, 0.05, -2.0))
	var door := CompanyOutlet.DOOR_X
	for stop: Vector3 in [Vector3(0.0, 0.05, 2.8), Vector3(-6.75, 0.05, 3.0), Vector3(-6.95, 0.05, 6.0), Vector3(-6.95, 0.05, 10.3), Vector3(door, 0.05, 10.3), Vector3(door, 0.05, 14.0), Vector3(0.0, 0.05, 17.4)]:
		for i in 240:
			var to := centre.to_global(stop) - body.global_position
			to.y = 0.0
			if to.length() < 0.12:
				break
			body.velocity = to.normalized() * 4.0
			body.move_and_slide()
			await physics_frame
		var at := centre.to_local(body.global_position)
		_check(Vector2(at.x - stop.x, at.z - stop.z).length() < 0.2, "you can walk to %s (got to %s)" % [stop, at])
	body.queue_free()


func _check_stock() -> void:
	print("- stock")
	for id: String in Traders.DEFS[OUTLET]["stock"]:
		_check(ItemIcons.icons.has(id) and Items.DEFS.has(id), "%s is an item with art" % id)
		for relations: Relations in [null, _relations()]:
			_check(Traders.sell_price(OUTLET, id) < Traders.buy_price(OUTLET, id, relations), "%s can't be sold back at a profit" % id)
	for id: String in ["dagbore_pick", "tempered_pick", "pry_bar", "site_plate"]:
		_check(Weapons.mesh(id) != null, "%s has a model" % id)
	var keeper := _keeper()
	_check(keeper != null, "Pell's at work")
	if keeper:
		var at := _outlet.to_local(keeper.global_position)
		_check(at.z < CompanyOutlet.COUNTER_Z and at.z > 0.6 and absf(at.x) < CompanyOutlet.HATCH, "behind his counter (%s)" % at)


func _keeper() -> Npc:
	for npc: Node in get_nodes_in_group("npcs"):
		if npc is Npc and (npc as Npc).display_name == "Orrin Pell":
			return npc
	return null


func _check_locks() -> void:
	print("- locks")
	var bag: Inventory = _player.inventory
	bag.add(Traders.KIN, 900)
	var why: Array = []
	_check(Traders.buy(OUTLET, "dagbore_jacket", 1, bag, why, _relations()) == 0 and why == ["locked"], "no jacket for a stranger")
	_check(Traders.buy(OUTLET, "pry_bar", 1, bag, [], _relations()) == 1, "anyone can have a pry bar")
	var dear := Traders.buy_price(OUTLET, "pry_bar", _relations())
	DagboreLabour.enrol("shaft", "shaft")
	var hand := Traders.buy_price(OUTLET, "pry_bar", _relations())
	_check(hand < dear, "a hand pays less (%d) than a stranger (%d)" % [hand, dear])
	_check(not _open("pit_boots") and not _open("dagbore_pick"), "signing on isn't enough")
	var news := DagboreLabour.credit_shift(_player, "shaft", DagboreLabour.SHIFT_STANDING)
	print("    ", news)
	_check(_relations().standing(FACTION) == 5, "a shift raises your standing")
	_check(_open("pit_boots") and _open("dagbore_trousers") and _open("dagbore_pick"), "a shift down the shaft opens boots, trousers and a pick")
	_check(not _open("foundry_gauntlets") and not _open("dagbore_jacket"), "but not gauntlets or the jacket")
	DagboreLabour.credit_shift(_player, "foundry", DagboreLabour.SHIFT_STANDING)
	_check(_open("foundry_gauntlets"), "one at the foundry opens the gauntlets")
	DagboreLabour.credit_shift(_player, "foundry", DagboreLabour.SHIFT_STANDING)
	_check(_open("dagbore_jacket") and _open("medkit") and not _open("foreman_coat"), "Liked opens the jacket and the first aid kit")
	_stand_at(40)
	_check(_open("foreman_coat") and not _open("tempered_pick"), "Trusted opens the coat; the pick wants more time down the shaft (%s)" % ", ".join(Traders.unmet(OUTLET, "tempered_pick", _relations())))
	DagboreLabour.credit_shift(_player, "shaft", 0)
	DagboreLabour.credit_shift(_player, "shaft", 0)
	_check(_open("tempered_pick") and not _open("site_plate"), "three shifts and it's yours")
	_stand_at(75)
	_check(_open("site_plate"), "Honoured opens the breastplate")
	_check(Traders.buy_price(OUTLET, "site_plate", _relations()) < Items.value("site_plate"), "at a good price")
	_check(Traders.buy(OUTLET, "site_plate", 1, bag, [], _relations()) == 1 and bag.count("site_plate") == 1, "and he sells it")
	_check(_lit() == 4, "every lamp's lit")
	_stand_at(-20)
	_check(_lit() == 0 and DialogueState.has_flag(CompanyOutlet.FLAG_BARRED), "none are when they've had enough of you")
	_check(Traders.buy(OUTLET, "batteries", 1, bag, [], _relations()) == 0, "and he won't serve you")
	_stand_at(5)
	_check(not DialogueState.has_flag(CompanyOutlet.FLAG_BARRED), "until you've worked it off")
	# A save from before shifts were counted toward standing.
	DialogueState.flags["dagbore_credited"] = 0
	_stand_at(0)
	print("    ", DagboreLabour.credit_past(_player))
	_check(_relations().standing(FACTION) == 5 * DagboreLabour.shifts_worked(), "old shifts are credited (%d)" % _relations().standing(FACTION))
	_check(DagboreLabour.credit_past(_player) == "", "once")


func _open(id: String) -> bool:
	return Traders.unmet(OUTLET, id, _relations()).is_empty()


func _lit() -> int:
	return _outlet._lamps.filter(func(lamp: MeshInstance3D) -> bool: return (lamp.material_override as BaseMaterial3D).emission_enabled).size()


func _check_work() -> void:
	print("- at work")
	var bag: Inventory = _player.inventory
	_check(PickWork.bite(_player) == 1, "the issue pick")
	bag.add("dagbore_pick", 1)
	_check(PickWork.bite(_player) == 2, "your own's worth two blows")
	bag.add("tempered_pick", 1)
	_check(PickWork.bite(_player) == 3 and PickWork.own(_player) == "tempered_pick", "tempered's worth three, and used first")
	for id: String in ["dagbore_jacket", "foreman_coat", "dagbore_trousers", "pit_boots", "foundry_gauntlets", "site_plate", "dagbore_pick", "tempered_pick", "pry_bar"]:
		var slot: String = Items.DEFS[id]["equip"]
		_player.equipment.wear(slot, id)
		_check(_player.equipment.get_item(slot) == id, "%s goes on (%s)" % [id, slot])


func _check_restock() -> void:
	print("- restock")
	var stock := Traders.stock(OUTLET)
	stock["pry_bar"] = 0
	stock["miners_helmet"] = 5
	var clock := HiveClock.find(self)
	clock.curfew_changed.emit(true)
	_check(stock["pry_bar"] == 0, "nothing comes up at curfew")
	clock.curfew_changed.emit(false)
	_check(stock["pry_bar"] == 2 and stock["miners_helmet"] == 5 and stock["batteries"] == -1, "stores send up what's gone by morning")


func _check_talk() -> void:
	print("- talk")
	var talk: Dictionary = OutletLines.CONVERSATIONS["outlet_clerk"]
	_check(DialogueLibrary.get_conversation("outlet_clerk") == talk, "Pell's lines are in the library")
	for id: String in talk:
		if id == "openings":
			continue
		for choice: Dictionary in talk[id].get("choices", []):
			_check(choice.has("shop") or talk.has(choice.get("next", "")), "%s: \"%s\" goes somewhere" % [id, choice["text"]])


# --- Pictures -----------------------------------------------------------------

func _take_shots() -> void:
	DagboreLabour.enrol("shaft", "shaft")
	_player.inventory.add(Traders.KIN, 140)
	DialogueState.flags["shaft_shifts"] = 1
	DialogueState.flags["foundry_shifts"] = 2
	DialogueState.flags["dagbore_credited"] = 3
	_stand_at(16)
	var screens := _screens()
	for layer in screens:
		layer.visible = false
	_camera = Camera3D.new()
	_camera.fov = 62.0
	current_scene.add_child(_camera)
	_camera.make_current()
	var centre := _outlet.get_parent() as Node3D
	_put(Vector3(4.0, 0.05, 6.9))
	await _physics(30)
	root.disable_3d = false
	await _snap("1-outlet", Vector3(3.6, 1.7, 7.2), Vector3(-0.6, 1.6, 1.5))
	await _snap("2-counter", Vector3(1.0, 1.65, 4.6), Vector3(-0.1, 1.75, 1.0))
	await _snap("3-floor", Vector3(1.8, 1.7, 3.4), Vector3(-4.6, 1.0, 5.2))
	await _snap("4-shelves", Vector3(-3.0, 1.7, 3.6), Vector3(4.6, 1.2, 6.0))
	await _snap("5-lobby", Vector3(0.6, 1.7, 1.2), Vector3(-6.0, 1.7, 6.0), centre)
	await _snap("6-way-through", Vector3(-6.7, 1.65, 3.0), Vector3(-6.75, 1.75, 8.0), centre)
	await _snap("7-corridor", Vector3(-7.0, 1.65, 8.4), Vector3(-5.2, 1.85, 12.0), centre)
	await _snap("8-back", Vector3(-4.6, 1.65, 12.3), Vector3(-6.6, 1.7, 8.8), centre)
	await _snap("9-window", Vector3(0.6, 1.7, 5.2), Vector3(4.6, 1.2, 0.6), centre)
	for look: Array in [["10-hand", "dagbore_jacket", "work_gloves", "dagbore_pick"], ["11-foreman", "foreman_coat", "foundry_gauntlets", "tempered_pick"], ["12-plate", "site_plate", "foundry_gauntlets", "pry_bar"]]:
		if not _wanted(look[0]):
			continue
		_player.global_position = _outlet.to_global(Vector3(2.0, 0.05, 5.6))
		_player.velocity = Vector3.ZERO
		_player.equipment.wear("torso", look[1])
		_player.equipment.wear("hands", look[2])
		_player.equipment.wear("weapon", look[3])
		_player.equipment.wear("legs", "dagbore_trousers")
		_player.equipment.wear("feet", "pit_boots")
		root.disable_3d = true
		await _physics(20)
		root.disable_3d = false
		var model := _player.get_node("Model") as Node3D
		var at := _player.global_position
		var front := model.global_basis.z.normalized()
		_camera.look_at_from_position(at - front * 2.1 + Vector3.UP * 1.45 + model.global_basis.x * 0.5, at + Vector3.UP * 0.95)
		await _frames(3)
		_save(look[0])
	if _wanted("13-shop"):
		_put(Vector3(0.0, 0.05, 3.3))
		_camera.look_at_from_position(_outlet.to_global(Vector3(0.6, 1.65, 4.8)), _outlet.to_global(Vector3(0.0, 1.6, 1.0)))
		for layer in screens:
			layer.visible = true
		ShopWindow.open_for(OUTLET, _player, _keeper())
		await _frames(10)
		_save("13-shop")
		var window := get_first_node_in_group(ShopWindow.GROUP) as ShopWindow
		window._pick("wares", "tempered_pick")
		await _frames(4)
		_save("13-shop-locked")


## Everything drawn over the game that's showing.
func _screens() -> Array[CanvasLayer]:
	var found: Array[CanvasLayer] = []
	for node: CanvasLayer in root.find_children("*", "CanvasLayer", true, false):
		if node.visible:
			found.append(node)
	return found


func _wanted(shot: String) -> bool:
	return _only == "" or Array(_only.split(",")).any(func(start: String) -> bool: return shot.begins_with(start))


func _snap(shot: String, from: Vector3, to: Vector3, space: Node3D = _outlet) -> void:
	if not _wanted(shot):
		return
	_camera.look_at_from_position(space.to_global(from), space.to_global(to))
	await _frames(4)
	_save(shot)


func _save(shot: String) -> void:
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [_shots, shot], 0.92)
	print("  ", shot)


func _put(at: Vector3) -> void:
	_player.global_position = _outlet.to_global(at)
	_player.velocity = Vector3.ZERO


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
