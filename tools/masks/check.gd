extends SceneTree
## Checks Men-ya in the real game scene: buying a mask and wearing it, what it
## hides in each of the shops that can be robbed, what its filter does for you,
## the wall that's different each time, Kure's present, the curfew and the save.
## Exits with 1 if anything's wrong. With a real renderer it can save pictures:
##
##     godot --headless --path . --script res://tools/masks/check.gd
##     godot --headless --path . --script res://tools/masks/check.gd -- only=wall
##     godot --path . --script res://tools/masks/check.gd -- shots=/tmp/mask-shots
##     (and again with --rendering-method gl_compatibility)

const NIGHT := 5.5
const MORNING := 8.5
const SLOT := "mask_check"
## Picture -> from, looking at, and who's worn by a player stood in it, if anyone.
const SHOTS := {
	"01-front": [Vector3(1.6, 2.0, -8.5), Vector3(0.0, 3.6, 0.0), ""],
	"02-door": [Vector3(0.6, 1.7, -3.0), Vector3(0.6, 2.0, 0.0), ""],
	"03-inside": [Vector3(1.0, 1.7, 0.9), Vector3(0.0, 1.6, 8.0), ""],
	"04-wall": [Vector3(0.3, 1.7, 5.6), Vector3(0.0, 1.95, 8.5), ""],
	"05-kure": [Vector3(0.75, 1.7, 3.5), Vector3(-2.0, 1.25, 4.2), ""],
	"06-back": [Vector3(0.2, 1.8, 7.5), Vector3(0.6, 1.5, 0.0), ""],
	"07-worn": [Vector3(1.5, 1.72, 4.6), Vector3(1.0, 1.6, 5.6), "fox_mask"],
}

var _shots := ""
var _only := ""
var _failed := 0
var _player: Node3D
var _shop: MenYa
var _clock: HiveClock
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
	for part: Array in [["trade", _check_trade], ["disguise", _check_disguise], ["filter", _check_filter], ["wall", _check_wall], ["hours", _check_hours]]:
		if _only == "" or _only == part[0]:
			print("- ", part[0])
			await _new_game()
			await part[1].call()
	print("Men-ya: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _new_game() -> void:
	SaveGame.prepare_new()
	await _begin()


func _begin() -> void:
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	_player = current_scene.get_node("Player")
	_clock = HiveClock.find(self)
	_shop = MenYa.find(self)
	_said.clear()
	_player.message.connect(func(text: String) -> void: _said.append(text))
	await _frames(10)


func _check_trade() -> void:
	var bag: Inventory = _player.inventory
	for id: String in MaskKit.WORN:
		_check(ItemIcons.icons.has(id) and Items.DEFS[id]["equip"] == "face" and Items.DEFS[id]["hides"], "%s has art, and hides a face" % id)
	_check(Traders.stock("masks").has("fox_mask") and not Traders.stock("masks").has("fool_mask"), "he sells the fox, not the fool")
	_check(_shop.keeper != null and _shop.keeper.visible, "Kure's in")
	var at := _shop.to_local(_shop.keeper.global_position)
	_check(at.x < MenYa.COUNTER.position.x and at.z > MenYa.COUNTER.position.y and at.z < MenYa.COUNTER.end.y, "behind his counter")
	_check(NpcErrands.is_open(self, "buy_mask"), "townsfolk can shop there")
	bag.add(Traders.KIN, 200)
	_check(Traders.buy("masks", "fox_mask", 1, bag) == 1 and bag.count("fox_mask") == 1, "you can buy one, %d Kin" % Traders.buy_price("masks", "fox_mask"))
	var slot := -1
	for i in Inventory.SLOT_COUNT:
		if bag.get_slot(i).get("id", "") == "fox_mask":
			slot = i
	_check(_player.equipment.equip_from(bag, slot) and Disguise.mask(_player) == "fox_mask", "and put it on")
	await _frames(3)
	_check(_player.find_child("WornMask", true, false) != null, "it's on your face")
	_player.equipment.wear("face", "kings_rag")
	_check(Disguise.mask(_player) == "" and BadAir.filter_of(_player) == 0.0, "a rag hides nothing and filters nothing")
	# He's reachable over the counter, and knows a mask when he sees one.
	_put(Vector3(0.1, 0.05, 4.1))
	await _physics(20)
	_check(_player.focus_target() != null and _player.focus_target().get_parent() == _shop.keeper, "you can talk to him over the counter (%s)" % _player.focus_target())
	_check(_opens(_shop.keeper) == "start", "he's never met you")
	_player.equipment.wear("face", "demon_mask")
	_check(_opens(_shop.keeper) == "known" and DialogueState.words["mask"] == "demon", "but he knows the demon")


## Rob each of them in a mask, then go back with and without it.
func _check_disguise() -> void:
	var people: Relations = _player.relations
	for shop: Array in [["electrics", "arata", ArataDenki.find(self)], ["food", "fukuda", FukuBuns.find(self)], ["water", "shimizu", NigoriMizu.find(self)], ["runetech", "magnus", RuneTech.find(self)]]:
		var id: String = shop[0]
		var keeper := _npc(shop[1])
		var standing: int = people.standing("heights_dwellers")
		_player.equipment.wear("face", "fox_mask")
		(shop[2] as Node).call("dialogue_action", id + "_bar", _player)
		_check(not DialogueState.has_flag(id + "_barred") and DialogueState.has_flag(id + "_masked"), "%s: in a mask, he doesn't know it was you" % id)
		_check(people.standing("heights_dwellers") == standing, "%s: nor does anyone else" % id)
		_player.equipment.clear_slot("face")
		_check(_opens(keeper) == "masked" and DialogueState.words[id + "_mask"] == "fox", "%s: he tells you about the fox" % id)
		_check(_opens(keeper) != "masked", "%s: once" % id)
		_player.equipment.wear("face", "blank_mask")
		_opens(keeper)
		_check(not DialogueState.has_flag(id + "_barred"), "%s: another mask is only another mask" % id)
		_player.equipment.wear("face", "fox_mask")
		_check(_opens(keeper) == "that_mask" and DialogueState.has_flag(id + "_barred"), "%s: he knows that one" % id)
		_player.equipment.clear_slot("face")
		_check(_opens(keeper) == "barred" and people.standing("heights_dwellers") < standing, "%s: and now he knows you" % id)
	# Known already: covering up after doesn't help.
	SaveGame.prepare_new()
	await _begin()
	var arata := ArataDenki.find(self)
	arata.dialogue_action("electrics_bar", _player)
	_player.equipment.wear("face", "fox_mask")
	_check(_opens(_npc("arata")) == "barred", "a mask's no use to someone who's barred already")
	# Tetsu sees a fox in the kitchen by night, and Fukuda hears about a fox.
	var buns := FukuBuns.find(self)
	_clock.advance(NIGHT)
	await _seconds(1.5)
	buns._on_guard_engaged(true)
	_check(DialogueState.has_flag("food_masked") and not DialogueState.has_flag("food_seen"), "Tetsu saw a fox")


func _check_filter() -> void:
	var stats: SurvivalStats = _player.stats
	var loader := current_scene.get_node("AreaLoader") as AreaLoader
	_player.equipment.wear("face", "old_man_mask")
	_check(stats.clean_air == 0.0, "a filter does nothing up here")
	_player.equipment.clear_slot("face")
	loader.go_back_to(Sewers.AREA)
	while loader.is_busy():
		await process_frame
	_check(BadAir.AREAS.has(loader.current) and _said.has(BadAir.AREAS[loader.current]), "the sewers catch in your throat")
	var bare := _work(stats)
	_player.equipment.wear("face", "old_man_mask")
	_check(is_equal_approx(stats.clean_air, 1.0) and _said.has(BadAir.FILTERED), "not with a filter on")
	var filtered := _work(stats)
	_check(filtered < bare * 0.8, "work takes less out of you (%.1f, not %.1f)" % [filtered, bare])
	_player.equipment.wear("face", "blank_mask")
	_check(stats.clean_air == 0.0, "the blank one's got no filter in it")
	_player.equipment.wear("face", "fox_mask")
	loader.leave()
	while loader.is_busy():
		await process_frame
	_check(stats.clean_air == 0.0, "and it's off again up top")
	for area: String in [MineWorkings.AREA, FoundryFloor.AREA]:
		_check(BadAir.AREAS.has(area), "%s has bad air too" % area)


func _work(stats: SurvivalStats) -> float:
	stats.stamina = 100.0
	stats.exhausted = false
	stats.use_stamina(20.0)
	return 100.0 - stats.stamina


func _check_wall() -> void:
	var wall := _shop.wall
	_check(wall.masks.size() == MaskWall.COLUMNS * MaskWall.ROWS and wall.changed == -1, "%d masks, all as they should be the first time" % wall.masks.size())
	_put(Vector3(0.9, 0.05, 6.6))
	await _physics(20)
	_check(_player.focus_target() == wall.spot, "you can look closer (%s)" % _player.focus_target())
	var seen := {}
	for visit in MaskWall.CHANGES.size() + 1:
		_put(Vector3(0.9, 0.05, 5.0))
		await _frames(3)
		_put(Vector3(0.0, 0.05, -14.0))
		await _frames(3)
		_check(MaskWall.visit() == visit + 1 and wall.changed >= 0, "visit %d: number %d is %s" % [visit + 2, wall.changed, wall.change])
		seen[wall.change] = true
		var before := MaskWall.spotted()
		var other := (wall.changed + 7) % wall.masks.size()
		wall.set_process(false)
		wall.aim_at((wall.masks[other]["at"] as Transform3D).origin)
		wall.look_at_mask(_player)
		_check(MaskWall.spotted() == before, "  another one doesn't count", false)
		for i in 2:
			wall.aim_at((wall.masks[wall.changed]["at"] as Transform3D).origin)
			wall.look_at_mask(_player)
		_check(MaskWall.spotted() == before + 1 and _said.has(MaskWall.FOUND[wall.change]), "  finding it counts, once", false)
		wall.set_process(true)
	_check(seen.size() == MaskWall.CHANGES.size(), "every kind of change comes round")
	_check(_opens(_shop.keeper) == "gift", "Kure's noticed")
	_shop.dialogue_action("masks_gift", _player)
	_check(_player.inventory.count("fool_mask") == 1 and _opens(_shop.keeper) != "gift", "and gives you the fool, once")
	# Kept in the save.
	Disguise.look("mask_maker", _player)
	DialogueState.words["electrics_culprit"] = "fox_mask"
	DialogueState.set_flag("electrics_masked")
	var changed := [wall.changed, wall.change, MaskWall.visit()]
	_check(SaveGame.save(self, SLOT) == "", "saves")
	await _new_game()
	_check(_shop.wall.changed == -1 and MaskWall.visit() == 0 and not DialogueState.words.has("electrics_culprit"), "a new run starts with the wall straight")
	_check(SaveGame.prepare(SLOT) == "", "reads the save")
	await _begin()
	while current_scene.has_node("SaveRestorer"):
		await process_frame
	_check([_shop.wall.changed, _shop.wall.change, MaskWall.visit()] == changed, "the wall's as you left it")
	_check(DialogueState.words.get("electrics_culprit", "") == "fox_mask" and DialogueState.has_flag("masks_gifted"), "and so is what they know")
	SaveGame.delete(SLOT)


func _check_hours() -> void:
	_put(Vector3(1.0, 0.05, 6.0))
	_clock.advance(NIGHT)
	await _seconds(1.5)
	_check(_shop.hours.is_open and _said.any(func(t: String) -> bool: return t.contains("Curfew")), "he waits for you to leave at curfew")
	_put(Vector3(0.0, 0.05, -5.0))
	await _seconds(2.6)
	_check(not _shop.hours.is_open and not ShopHours.is_trading(self, "masks") and not _shop.keeper.visible, "then he shuts and goes home")
	_clock.advance(MORNING)
	await _seconds(2.6)
	_check(_shop.hours.is_open and _shop.keeper.visible, "open again in the morning")


func _take_shots() -> void:
	var camera := Camera3D.new()
	camera.fov = 70.0
	current_scene.add_child(camera)
	for layer: CanvasLayer in current_scene.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	_player.set_physics_process(false)
	for shot: String in SHOTS:
		if _only != "" and not shot.begins_with(_only):
			continue
		var worn: String = SHOTS[shot][2]
		_player.visible = worn != ""
		_put(SHOTS[shot][1] * Vector3(1.0, 0.0, 1.0) if worn != "" else Vector3(0.0, 0.05, -20.0))
		if worn != "":
			_player.equipment.wear("face", worn)
		camera.look_at_from_position(_shop.to_global(SHOTS[shot][0]), _shop.to_global(SHOTS[shot][1]))
		camera.make_current()
		await _frames(8)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(_shots.path_join(shot + ".png"))
		print("saved ", shot)


# --- Helpers -------------------------------------------------------------------------

## The node a talk with them would open at, without having it.
func _opens(npc: Npc) -> String:
	DialogueBox.open_for(npc, _player)
	var box := get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	var node: String = ""
	for id: String in box._conversation:
		if box._conversation[id] is Dictionary and box._conversation[id] == box._node:
			node = id
	box.close()
	return node


func _npc(id: String) -> Npc:
	for node in get_nodes_in_group("npcs"):
		if node is Npc and (node as Npc).npc_id == id:
			return node as Npc
	return null


## Stands the player at a point in the shop's space.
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


func _check(ok: bool, what: String, show := true) -> void:
	if show or not ok:
		print(("  ok    " if ok else "  WRONG ") + what)
	if not ok:
		_failed += 1
