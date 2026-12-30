extends SceneTree
## Checks Kasuga the tailor's in the real game scene: what she sews and what
## it does, carrying more, paying the debt, picking the padlock and the
## curfew. Exits with 1 if anything's wrong. With a real renderer it can save
## pictures too:
##
##     godot --headless --fixed-fps 60 --path . --script res://tools/tailor/check.gd
##     godot --path . --script res://tools/tailor/check.gd -- shots=/tmp/tailor-shots
##     (and again with --rendering-method gl_compatibility)
##
## only=NAME runs one part (sewing, carrying, shop, paying, picking, crew, curfew), or
## takes the pictures whose names start with it.

const NIGHT := 23.0
const MORNING := 8.5

var _shots := ""
var _only := ""
var _failed := 0
var _player: Node3D
var _shop: KasugaTailor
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
	for part: Array in [["sewing", _check_sewing], ["carrying", _check_carrying], ["shop", _check_shop], ["paying", _check_paying], ["picking", _check_picking], ["crew", _check_crew], ["curfew", _check_curfew]]:
		if _only == "" or _only == part[0]:
			print("- ", part[0])
			await _new_game()
			await part[1].call()
	print("Tailor: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _new_game() -> void:
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	_player = current_scene.get_node("Player")
	_clock = HiveClock.find(self)
	_shop = KasugaTailor.find(self)
	_said.clear()
	_player.message.connect(func(text: String) -> void: _said.append(text))
	await _frames(10)


## What the work does to a garment, and that the window charges for it.
func _check_sewing() -> void:
	for id: String in Tailoring.GARMENTS:
		_check(Items.DEFS.has(id) and Items.equip_slot(id) in Tailoring.SHARE, "%s is a garment" % id)
		var all := Tailoring.id_with(id, Tailoring.WORKS.keys(), "madder")
		var paid := Tailoring.price(id, all, KasugaTailor.FREE_SCALE)
		var gain := int(Tailoring.definition(all)["value"]) - Items.value(id)
		_check(gain < int(paid["kin"]), "%s: no profit in having it all done (%d for %d Kin)" % [id, gain, paid["kin"]])
	_check(Tailoring.id_with("plate_vest", ["plated", "pockets"], "ink") == "plate_vest+pockets", "a vest takes pockets and nothing else")
	_check(not Tailoring.can_work("hobnail_boots"), "she doesn't do boots")
	_check(not Tailoring.make("quilted_jacket+pockets+plated") and not Tailoring.make("quilted_jacket+gold") and not Tailoring.make("shiv+plated"), "and won't make nonsense")

	var bag: Inventory = _player.inventory
	_player.equipment.wear("torso", "quilted_jacket")
	bag.add("work_gloves")
	TailorWindow.open_for(_player, _shop.keeper)
	var window := get_first_node_in_group(TailorWindow.GROUP) as TailorWindow
	_check(window._garments.size() == 2 and _player.input_locked, "she looks over what you've on and what's packed")
	window.toggle_work("plated")
	window.toggle_work("pockets")
	window.toggle_work("lined")
	window.choose_dye("indigo")
	_check(window._target() == "quilted_jacket+plated+pockets+indigo", "a quilted jacket can't be lined twice (%s)" % window._target())
	window.sew()
	_check(_player.equipment.get_item("torso") == "quilted_jacket", "no Kin, no sewing")
	bag.add(Traders.KIN, 100)
	window.sew()
	_check(_player.equipment.get_item("torso") == "quilted_jacket", "nor without the scrap")
	bag.add("scrap", 5)
	var before := Armour.at(_player.equipment, HitZones.CHEST, Armour.BLADE)
	window.sew()
	var jacket: String = _player.equipment.get_item("torso")
	_check(jacket == "quilted_jacket+plated+pockets+indigo" and ItemIcons.icons.get(jacket) != null, "sewn, with a picture (%s)" % Items.display_name(jacket))
	_check(bag.count(Traders.KIN) == 100 - 38 and bag.count("scrap") == 2, "for 38 Kin and 3 scrap (%d left)" % bag.count(Traders.KIN))
	_check(Armour.at(_player.equipment, HitZones.CHEST, Armour.BLADE) > before + 0.15, "it stops a blade better (%d%%)" % roundi(Armour.at(_player.equipment, HitZones.CHEST, Armour.BLADE) * 100.0))
	_check(bag.max_weight() == Inventory.MAX_WEIGHT + 4.0, "and holds more (%d kg)" % roundi(bag.max_weight()))
	# Now what's in the pack.
	window.pick(1)
	window.toggle_work("plated")
	window.choose_dye("ink")
	window.sew()
	_check(bag.count("work_gloves+plated+ink") == 1 and bag.count("work_gloves") == 0, "gloves too, in the pack")
	window.choose_dye("bone")
	window.sew()
	_check(bag.count("work_gloves+plated+bone") == 1, "and dyed again")
	window.close()
	_check(not _player.input_locked, "then you can go")
	_check(Traders.buys("tailor", jacket) and Traders.buys("pawnbroker", jacket), "anyone who takes clothes takes hers")
	_check(Traders.sell("tailor", "work_gloves+plated+bone", 1, bag) == 1 and int(Traders.stock("tailor")["work_gloves+plated+bone"]) == 1, "and has them to sell after")


## Pockets raise what you can carry, and can't be taken off over a full pack.
func _check_carrying() -> void:
	var bag: Inventory = _player.inventory
	_check(bag.max_weight() == Inventory.MAX_WEIGHT, "25 kg to start with")
	bag.add("porters_pack")
	_check(_player.equipment.equip_from(bag, _slot_of("porters_pack")) and bag.max_weight() == 31.0, "a porter's pack makes it 31")
	while bag.add("scrap", 1) == 1:
		pass
	_check(bag.total_weight() > 29.0, "which fills (%.1f kg)" % bag.total_weight())
	_check(not _player.equipment.unequip(bag, "back") and _player.equipment.get_item("back") == "porters_pack", "and won't come off full")
	bag.remove("scrap", 1)
	bag.add("scrap_pauldron")
	_check(not _player.equipment.equip_from(bag, _slot_of("scrap_pauldron")) and bag.count("scrap_pauldron") == 1, "nor swap for something without")
	bag.remove("scrap", 5)
	_check(_player.equipment.equip_from(bag, _slot_of("scrap_pauldron")) and bag.max_weight() == 25.0 and bag.count("porters_pack") == 1, "until there's room")
	_check(_player.equipment.equip_from(bag, _slot_of("porters_pack")), "and back again")
	_player.drop("equipment", "back")
	_check(bag.max_weight() == 25.0, "dropped, it takes its room with it")
	var thug_pile := Equipment.new()
	thug_pile.wear("back", "porters_pack")
	_check(bag.max_weight() == 25.0, "somebody else's pack is no help")


func _check_shop() -> void:
	_check(_shop.keeper != null and _shop.keeper.visible, "Orie's in")
	_check(_shop.to_local(_shop.keeper.global_position).z > KasugaTailor.COUNTER_Z, "behind her counter")
	_check(NpcErrands.is_open(self, "mending"), "townsfolk can bring their mending")
	_check(not DialogueLibrary.get_conversation("tailor").is_empty(), "she's something to say")
	_put(Vector3(KasugaTailor.ORIE.x, 0.05, -0.55))
	await _physics(20)
	_check(_focus() == _shop.keeper, "you can talk to her through the gap (%s)" % _player.focus_target())
	_put(Vector3(-2.2, 0.05, -0.9))
	await _physics(20)
	_check(_player.focus_target() == _shop.gate, "and try the padlock (%s)" % _player.focus_target())
	for x: float in [-3.1, -2.3, -1.0, 0.9, 2.6]:
		_check(_blocked(x), "no way through at %.1f" % x)
	var box := _open_talk()
	_check(_choose(box, "something for you to sew"), "she'll sew")
	await _frames(3)
	var window := get_first_node_in_group(TailorWindow.GROUP) as TailorWindow
	_check(window != null and window.is_open() and not box.is_open() and _player.input_locked, "and the talk gives way to the window")
	if window:
		window.close()
	box = _open_talk()
	_check(_choose(box, "in a cage") and _player.journal.has(KasugaTailor.NOTE) and DialogueState.has_flag("tailor_asked"), "she tells you about the debt, and you write it down")
	box.close()


func _check_paying() -> void:
	var bag: Inventory = _player.inventory
	var karma: int = _player.karma.balance()
	var standing: int = _player.relations.standing("heights_dwellers")
	bag.add(Traders.KIN, 170)
	_shop.gate._choose("some", _player)
	_check(KasugaTailor.debt_left() == 140 and bag.count(Traders.KIN) == 150 and not KasugaTailor.is_free(), "twenty in, a hundred and forty to go")
	_check(DialogueState.words["tailor_left"] == "140", "and she knows")
	_shop.gate._choose("all", _player)
	_check(KasugaTailor.debt_left() == 0 and bag.count(Traders.KIN) == 10 and DialogueState.has_flag("tailor_paid_off"), "paid off")
	_check(not DialogueState.has_flag("tailor_picked") and _player.karma.balance() > karma and _player.relations.standing("heights_dwellers") > standing, "fair and square, and people hear about it")
	await _check_freed()
	var box := _open_talk()
	_check(_choose(box, "beautiful") and bag.count("sashiko_coat") == 1 and DialogueState.has_flag("tailor_thanked"), "she gives you a coat")
	box.close()
	box = _open_talk()
	_check(box._choices.size() > 3, "and only once")
	box.close()


func _check_picking() -> void:
	var before: int = _player.relations.standing("dagbore_industries")
	_shop.pick(_player)
	_check(DialogueState.has_flag("tailor_picked") and not DialogueState.has_flag("tailor_paid_off"), "picked")
	_check(_player.relations.standing("dagbore_industries") < before, "Dagbore minds")
	await _check_freed()


func _check_freed() -> void:
	_check(KasugaTailor.is_free() and _shop.gate.prompt() == "", "the gate's open")
	await _physics(5)
	_check(not _blocked(-2.3) and _blocked(0.9), "you can walk in by it, and only by it")
	_check(int(Traders.stock("tailor").get("porters_pack", 0)) == 2, "the good stock's out")
	_check(int(Tailoring.price("quilted_jacket", "quilted_jacket+plated", KasugaTailor.price_scale())["kin"]) == 14, "and sewing's cheaper")
	_check(_shop._free_lights.all(func(l: Light3D) -> bool: return l.visible) and not _shop._seized.any(func(n: Node3D) -> bool: return n.visible), "lamps lit, notice down")
	_check(String(_player.journal.last_written) == KasugaTailor.NOTE, "and it's in the journal")


## Everybody at their machines, and a way up to where they live.
func _check_crew() -> void:
	var crew := _shop.get_node("Crew") as TailorCrew
	_put(Vector3(-2.3, 0.05, 2.0))
	_camera = Camera3D.new()
	current_scene.add_child(_camera)
	_camera.make_current()
	_camera.global_position = _shop.to_global(Vector3(-2.3, 1.7, 2.0))
	await _seconds(1.5)
	for i in TailorFloor.STATIONS.size():
		if TailorFloor.STATIONS[i] == "":
			continue
		var hand := crew.hands[TailorFloor.STATIONS[i]] as TailorHand
		var skeleton := hand.model.get_skeleton()
		var hips := _shop.to_local(skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone("pelvis")).origin))
		_check(hand.visible and hand.is_perched() and Vector2(hips.x - TailorFloor.seat(i).x, hips.z - TailorFloor.seat(i).z).length() < 0.2, "%s is sat at a machine" % hand.display_name)
	for id: String in crew.hands:
		var hand := crew.hands[id] as TailorHand
		_check(hand.dialogue_id == "" or not DialogueLibrary.get_conversation(id).is_empty(), "%s has something to say, or is asleep" % hand.display_name)
	# On foot, from the aisle to the bunks.
	DialogueState.set_flag("tailor_free")
	_shop.gate.open(false)
	_put(Vector3(-2.3, 0.05, -1.0))
	await _physics(10)
	for stop: Vector3 in [Vector3(-2.3, 0.0, 1.0), Vector3(-2.6, 0.0, 5.9), Vector3(-3.15, 0.0, 7.0), Vector3(-3.1, 0.0, 7.98), Vector3(1.9, 3.8, 7.98), Vector3(1.75, 3.8, 6.9), Vector3(0.6, 3.8, 5.0), Vector3(1.6, 3.8, 2.6)]:
		var got := await _walk_to(stop)
		_check(got, "you can walk to %s" % stop)
	_check(_player.global_position.y - _shop.global_position.y > TailorLoft.FLOOR - 0.15, "and you're upstairs")
	_shop._on_hours_changed(false)
	_check(_shop.to_local(_player.global_position).z < -1.0, "shut, nobody's left up there")
	_camera.queue_free()


## Walks the player there in a straight line, as fast as they walk.
func _walk_to(stop: Vector3) -> bool:
	var body := _player as CharacterBody3D
	body.set_physics_process(false)
	var to := _shop.to_global(stop)
	for i in 400:
		var way := (to - body.global_position) * Vector3(1.0, 0.0, 1.0)
		if way.length() < 0.12:
			break
		body.velocity = way.normalized() * 3.0 + Vector3.UP * (body.velocity.y - 9.8 / 60.0 if not body.is_on_floor() else 0.0)
		body.move_and_slide()
		await physics_frame
	body.set_physics_process(true)
	var off := _shop.to_local(body.global_position) - stop
	if off.length() > 0.45:
		print("    stopped at ", _shop.to_local(body.global_position))
	return off.length() < 0.45


func _check_curfew() -> void:
	DialogueState.set_flag("tailor_free")
	_shop.gate.open(false)
	_put(Vector3(-2.3, 0.05, 3.0))
	_clock.advance(NIGHT - _clock.hour)
	await _seconds(1.5)
	_check(_shop.hours.is_open and _said.any(func(t: String) -> bool: return t.contains("Curfew. Out")), "she asks you to leave at curfew")
	_put(Vector3(-2.3, 0.05, -4.0))
	await _seconds(3.0)
	_check(not _shop.hours.is_open and not ShopHours.is_trading(self, "tailor") and not _shop.keeper.visible, "with you out, it shuts")
	await _seconds(0.6)
	_check(not (_shop.get_node("Crew") as TailorCrew).hands.values().any(func(h: TailorHand) -> bool: return h.visible), "and nobody's sewing")
	_check(_blocked(-2.3), "the shutter's down")
	_put(Vector3(-2.3, 0.05, 3.0))
	_shop._on_hours_changed(false)
	_check(_shop.to_local(_player.global_position).z < -1.0, "loaded a game in there after dark, you're put out")
	_clock.advance(24.0 - _clock.hour + MORNING)
	await _seconds(2.5)
	_check(_shop.hours.is_open and _shop.keeper.visible, "and she's back in the morning")


func _slot_of(id: String) -> int:
	for i in Inventory.SLOT_COUNT:
		if _player.inventory.get_slot(i).get("id", "") == id:
			return i
	return -1


func _focus() -> Node:
	var target: Node = _player.focus_target()
	while target != null and not target is Npc:
		target = target.get_parent()
	return target


## A walking-height ray through the front at `x`.
func _blocked(x: float) -> bool:
	var query := PhysicsRayQueryParameters3D.create(_shop.to_global(Vector3(x, 1.2, -1.2)), _shop.to_global(Vector3(x, 1.2, 1.2)), 1)
	return not _player.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _open_talk() -> DialogueBox:
	DialogueBox.open_for(_shop.keeper, _player)
	return get_first_node_in_group(DialogueBox.GROUP) as DialogueBox


func _choose(box: DialogueBox, words: String) -> bool:
	for i in box._choices.size():
		if String(box._choices[i][0]["text"]).contains(words):
			box._pick(i)
			return true
	return false


# --- Pictures -------------------------------------------------------------------------

func _take_shots() -> void:
	(current_scene.find_children("*", "QuestTracker", true, false)[0] as CanvasLayer).visible = false
	_camera = Camera3D.new()
	_camera.fov = 62.0
	current_scene.add_child(_camera)
	_camera.make_current()
	_put(Vector3(16.0, 0.05, -8.0))
	await _physics(30)
	for shot: Array in [
		["01-front", Vector3(-1.4, 1.9, -9.0), Vector3(0.0, 3.5, 0.0)],
		["02-gap", Vector3(0.0, 1.65, -2.6), Vector3(0.8, 1.45, 0.6)],
		["03-padlock", Vector3(-0.6, 1.6, -2.1), Vector3(-1.7, 1.35, 0.1)],
		["04-caged", Vector3(-1.55, 1.7, 0.35), Vector3(-0.3, 1.1, 4.0)],
	]:
		await _snap(shot[0], shot[1], shot[2])
	DialogueState.set_flag("tailor_free")
	_shop.gate.open(false)
	_shop._show_freed()
	for shot: Array in [
		["05-freed", Vector3(-1.4, 1.9, -9.0), Vector3(0.0, 3.5, 0.0)],
		["06-inside", Vector3(-2.3, 1.75, 0.6), Vector3(0.7, 1.15, 6.0)],
		["07-machine", Vector3(1.3, 1.65, 1.7), Vector3(2.9, 0.85, 2.7)],
		["08-cutting", Vector3(1.2, 1.8, 3.0), Vector3(3.0, 1.2, 4.7)],
		["09-benches", Vector3(-2.7, 1.75, 1.9), Vector3(-0.2, 1.0, 4.6)],
		["10-hands", Vector3(-2.15, 1.35, 2.6), Vector3(-1.2, 0.9, 3.6)],
		["11-dyeing", Vector3(1.3, 1.75, 5.9), Vector3(3.3, 1.15, 7.7)],
		["12-bolts", Vector3(-0.9, 1.7, 1.2), Vector3(-3.6, 1.3, 3.6)],
		["13-back", Vector3(1.4, 1.75, 6.9), Vector3(-0.8, 1.2, 2.4)],
		["14-orie", Vector3(0.75, 1.62, -0.35), Vector3(0.95, 1.5, 1.5)],
		["20-stairs", Vector3(-2.75, 1.75, 4.6), Vector3(-1.2, 1.6, 8.2)],
		["21-loft", Vector3(2.0, 5.5, 7.7), Vector3(-1.2, 4.7, 2.8)],
		["22-bunks", Vector3(0.6, 5.4, 5.2), Vector3(-3.2, 5.0, 3.4)],
		["23-dinner", Vector3(1.5, 5.2, 4.6), Vector3(-0.5, 4.4, 2.6)],
		["24-kitchen", Vector3(0.9, 5.5, 4.1), Vector3(3.4, 5.0, 1.8)],
		["25-corner", Vector3(0.9, 5.4, 6.9), Vector3(3.5, 4.7, 6.6)],
		["26-asleep", Vector3(-1.9, 5.3, 5.0), Vector3(-3.3, 4.4, 5.9)],
	]:
		await _snap(shot[0], shot[1], shot[2])
	if _wanted("15-sewing"):
		_player.equipment.wear("torso", "sashiko_coat")
		_player.equipment.wear("legs", "patched_trousers")
		_player.equipment.wear("back", "porters_pack")
		_player.inventory.add("quilted_jacket")
		_player.inventory.add("work_gloves")
		_player.inventory.add(Traders.KIN, 100)
		_player.inventory.add("scrap", 4)
		TailorWindow.open_for(_player, _shop.keeper)
		var window := get_first_node_in_group(TailorWindow.GROUP) as TailorWindow
		window.pick(0)
		window.toggle_work("plated")
		window.toggle_work("pockets")
		await _frames(40)
		_save("15-sewing")
		window.sew()
		window.pick(1)
		window.toggle_work("lined")
		window.choose_dye("madder")
		await _frames(40)
		_save("16-dyed")
		window.close()
		await _frames(3)
	if _wanted("17-shut"):
		_put(Vector3(16.0, 0.05, -8.0))
		_clock.advance(NIGHT - _clock.hour)
		await _seconds(5.0)
		await _snap("17-shut", Vector3(-1.4, 1.9, -9.0), Vector3(0.0, 3.5, 0.0))


func _wanted(shot: String) -> bool:
	if _only == "":
		return true
	return Array(_only.split(",")).any(func(name: String) -> bool: return shot.begins_with(name))


func _snap(shot: String, from: Vector3, to: Vector3) -> void:
	if not _wanted(shot):
		return
	_camera.look_at_from_position(_shop.to_global(from), _shop.to_global(to))
	# (Long enough for eyes to have shut.)
	await _frames(40 if shot == "26-asleep" else 4)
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
