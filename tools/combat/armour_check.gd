extends SceneTree
## Checks protective clothing (Armour) in the real game scene: what each kind
## of blow does with nothing on, dressed, and piled up past the limit, the
## price in stamina, the Equipment tab and saving. Exits with 1 if anything's
## wrong. With a real renderer it can save pictures too:
##
##     godot --headless --path . --script res://tools/combat/armour_check.gd
##     godot --path . --script res://tools/combat/armour_check.gd -- shots=/tmp/armour-shots
##     (and again with --rendering-method gl_compatibility)

const WORK_CLOTHES := {"head": "miners_helmet", "torso": "quilted_jacket", "hands": "work_gloves", "legs": "plated_trousers", "feet": "hobnail_boots", "back": "scrap_pauldron"}

var _shots := ""
var _failed := 0
var _player: Node3D


## Stands in for somebody with a gun.
class Shooter:
	extends Node3D

	func attack_kind() -> String:
		return Armour.BULLET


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
	await _frames(10)
	if _shots != "":
		await _take_shots()
		quit(0)
		return
	await _check_all()
	print("Armour: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _check_all() -> void:
	var worn: Equipment = _player.equipment
	var known := true
	for id: String in Items.DEFS:
		var def: Dictionary = Items.DEFS[id]
		for kind: String in def.get("protect", {}):
			known = known and Armour.KINDS.has(kind) and def.has("equip")
	_check(known, "everything that protects can be worn, and against a kind there is")

	var thug := (load("res://scripts/combat/thug.gd") as GDScript).new() as Node3D
	current_scene.add_child(thug)
	var rat := (load("res://scripts/creatures/sub_rat.gd") as GDScript).new() as Node3D
	current_scene.add_child(rat)
	var shooter := Shooter.new()
	current_scene.add_child(shooter)
	await _frames(2)
	_check(Armour.kind_of(thug) == Armour.BLUNT, "a thug's fists are blunt")
	(thug.get_node("Fists") as Fists).arm("shiv")
	_check(Armour.kind_of(thug) == Armour.BLADE, "a shiv in them isn't")
	_check(Armour.kind_of(rat) == Armour.BITE and Armour.kind_of(shooter) == Armour.BULLET and Armour.kind_of(null) == Armour.BLUNT, "rats bite, guns shoot, and falling things are blunt")
	_player.equipment.wear("weapon", "rune_pistol")
	_check(Armour.kind_of(_player) == Armour.BULLET, "so does the player with a pistol")
	_player.equipment.clear_slot("weapon")

	worn.clear()
	for attacker: Node3D in [thug, rat, shooter, null]:
		_check(absf(_hit(attacker) - 20.0) < 0.01, "nothing on: all of it (%s)" % Armour.kind_of(attacker))
	for slot: String in WORK_CLOTHES:
		worn.wear(slot, WORK_CLOTHES[slot])
	for attacker: Node3D in [thug, rat, shooter, null]:
		var kind := Armour.kind_of(attacker)
		var share := float(Items.DEFS["quilted_jacket"]["protect"].get(kind, 0.0))
		var got := _hit(attacker)
		_check(share > 0.0 and absf(got - 20.0 * (1.0 - share)) < 0.01, "work clothes: 20 of %s from nowhere in particular is %.1f" % [kind, got])
	_player.stats.add_boost("numbrel", Items.DEFS["numbrel"]["boost"])
	_check(absf(_hit(null) - 20.0 * 0.65 * (1.0 - Armour.at(worn, HitZones.CHEST, Armour.BLUNT))) < 0.01, "a painkiller works on top")
	_player.stats.boosts.clear()

	var heavy := Armour.stamina_scale(worn)
	_check(heavy > 1.1 and heavy < 1.3, "a full set is heavy (x%.2f)" % heavy)
	var pile := Equipment.new()
	for slot: String in Equipment.SLOTS:
		pile.wear(slot, "plated_trousers")
	_check(Armour.at(pile, HitZones.LEG, Armour.BITE) == Armour.MAX and Armour.at(pile, HitZones.HEAD, Armour.BITE) == 0.0, "there's a limit to it")

	var pages := current_scene.find_children("*", "GearPages", true, false)[0] as GearPages
	_check((pages._guard_values["Head"][Armour.BLUNT] as Label).text == "40%" and (pages._guard_values["Face"][Armour.BLUNT] as Label).text == "-", "the Equipment tab says what's covered")
	_check(Items.describe("miners_helmet").contains("Decent protection for the head\nStops: Blunt 40%, blades 35%, bites 40%, bullets 10%"), "the tooltip says what it does")
	_check(not Items.describe("straw_hat").contains("protection"), "a straw hat is a straw hat")

	var saved: Dictionary = _player.save_state()
	worn.clear()
	_check(Armour.at(worn, HitZones.CHEST, Armour.BLUNT) == 0.0, "taken off, it does nothing")
	_player.load_state(saved)
	_check(worn.save_state() == WORK_CLOTHES and Armour.stamina_scale(worn) == heavy, "it's still on after a load")

	Traders.load_state({"pawnbroker": {"shiv": 0}})
	var shelf := Traders.stock("pawnbroker")
	_check(int(shelf["shiv"]) == 0 and int(shelf.get("quilted_jacket", 0)) == 1, "Grue has it in an older save too, and what's sold stays sold")
	for id: String in ["miners_helmet", "quilted_jacket", "work_gloves", "plated_trousers"]:
		_check(ResourceLoader.exists(ItemIcons.ART_PATH % id), "%s has art" % id)


## What a blow of 20 takes off the player.
func _hit(attacker: Node3D) -> float:
	_player.stats.health = _player.stats.max_health
	_player.take_hit(20.0, attacker, Vector3.FORWARD)
	return _player.stats.max_health - _player.stats.health


func _take_shots() -> void:
	(current_scene.find_children("*", "QuestTracker", true, false)[0] as CanvasLayer).visible = false
	var camera := Camera3D.new()
	current_scene.add_child(camera)
	camera.fov = 40.0
	camera.make_current()
	var lamp := OmniLight3D.new()
	lamp.light_energy = 1.5
	current_scene.add_child(lamp)
	var model := _player.get_node("Model") as Node3D
	var ahead := -model.global_basis.z
	for id: String in WORK_CLOTHES.values():
		_player.inventory.add(id)
	for slot: String in WORK_CLOTHES:
		_player.equipment.wear(slot, WORK_CLOTHES[slot])
	var feet: Vector3 = _player.global_position
	lamp.global_position = feet + ahead * 2.5 + Vector3.UP * 2.2
	await _frames(150)  # Up off the floor first.
	for view: Array in [["worn-front", ahead * 3.0], ["worn-side", ahead * 2.0 + ahead.cross(Vector3.UP) * 2.2], ["worn-back", -ahead * 3.0]]:
		camera.look_at_from_position(feet + view[1] + Vector3.UP * 1.3, feet + Vector3.UP * 0.95)
		await _frames(12)
		await _shot(view[0])
	var menu := current_scene.find_children("*", "CharacterMenu", true, false)[0]
	menu.call("show_page", 1)
	menu.call("set_open", true)
	await _frames(30)
	await _shot("equipment-tab")
	menu.call("show_page", 0)
	var pages := current_scene.find_children("*", "GearPages", true, false)[0] as GearPages
	pages._inspect("quilted_jacket")
	await _frames(10)
	await _shot("inspect")


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_shots.path_join(shot_name + ".png"))


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
	await process_frame


func _check(ok: bool, what: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failed += 1
