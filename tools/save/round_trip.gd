extends SceneTree
## Checks saving and loading: plays a run forward in code (quests, deaths,
## looted stashes, a flat broken into...), saves it, starts a new run to be
## sure nothing leaks into it, loads the save and compares. Exits with 1 if
## anything's different. Uses a slot of its own.
##
##     godot --headless --path . --script res://tools/save/round_trip.gd [-- part=items]
##
## It's two that don't need each other, which CI runs side by side: `items`
## (every item, in and out of every slot) and `world` (the rest).

const SLOT := "round_trip_test"

## Not an area of its own: MineWorkings.AREA again, on a later shift.
const ORE_DRIVES := "ore_drives"

## Clothes Orie Kasuga's worked on: one worn, one in the pack, one sold.
const SEWN_WORN := "patched_trousers+pockets+madder"
const SEWN_PACKED := "quilted_jacket+plated+indigo"
const SEWN_SOLD := "work_gloves+lined"

var _failed := 0


func _initialize() -> void:
	# Headless windows are tiny; lay the HUD out at a real size.
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = Vector2i(1280, 720)
	_run.call_deferred()


func _run() -> void:
	var part := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("part="):
			part = arg.trim_prefix("part=")
	if part not in ["", "items", "world"]:
		_check(false, "there's no part called %s" % part)
	if part in ["", "world"]:
		await _check_runs()
	if part in ["", "items"]:
		await _check_items()
	print("Save round trip: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _check_runs() -> void:
	SaveGame.prepare_new()
	var main := await _start()
	_play(main)
	for i in 5:
		await physics_frame
	var before := SaveGame._capture(self, main.get_node("Player"))
	_check(SaveGame.save(self, SLOT) == "", "saves")
	_check(int(SaveGame.summary(SLOT).get("level", 0)) == 3, "summary has the level")

	SaveGame.prepare_new()
	main = await _start()
	_check(DialogueState.flags.is_empty(), "a new run starts with no flags")
	_check(Apartments.state.is_empty() and Laundrette.state.is_empty() and BoozerToilets.state.is_empty() and Sewers.state.is_empty() and FloorTwo.state.is_empty() and FloorThree.state.is_empty() and FloorFour.state.is_empty(), "a new run starts with untouched flats")
	_check(UnclaimedLedger.state.is_empty(), "and nothing of the dead's")
	_check(ResidentsErrands.book()["job"].is_empty() and ResidentsPermits.held().is_empty(), "a new run starts with no permits and no errand")
	_check(Luck.state.is_empty(), "a new run starts with no luck")
	_check(main.get_node("Player").progression.ink == "", "a new run starts with bare skin")
	_check(Tengoku.balls() == 0 and Tengoku.day() == 0, "a new run starts with no pachinko balls")
	_check(main.get_node("Player").inventory.count("medkit") == 0, "a new run starts with starting items")
	_check(Tailoring.save_state().is_empty() and not KasugaTailor.is_free(), "a new run starts with nothing sewn, and the tailor caged")
	_check(main.get_node("Megablock/AtriumEvents").fallen == null, "a new run starts with nobody on the floor")

	_check(SaveGame.prepare(SLOT) == "", "reads the save")
	main = await _start()
	_compare(before, SaveGame._capture(self, main.get_node("Player")), "save")
	_check_world(main)

	# Saved indoors: back inside, with the way out where it was.
	var loader := main.get_node("AreaLoader") as AreaLoader
	for area: String in ["laundrette", BoozerToilets.AREA, Sewers.AREA, "apartment_1-01", KingsGym.AREA, Sabos.AREA, FloorTwo.AREA, FloorThree.AREA, FloorFour.AREA, DagboreDepot.AREA, MineWorkings.AREA, ORE_DRIVES, FoundryFloor.AREA]:
		if area == ORE_DRIVES:
			_an_ore_shift()
			area = MineWorkings.AREA
		if area == FoundryFloor.AREA:
			_a_foundry_shift()
		loader.go_back_to(area)
		while loader.is_busy():
			await process_frame
		_check(loader.current == area, "gets into %s" % area)
		_check(SaveGame.save(self, SLOT) == "", "saves in %s" % area)
		_check(SaveGame.prepare(SLOT) == "", "reads the save made in %s" % area)
		var way_out := loader.way_out()
		main = await _start()
		loader = main.get_node("AreaLoader") as AreaLoader
		while loader.is_busy():
			await process_frame
		_check(loader.current == area, "loads back into %s (in %s)" % [area, loader.current])
		_check(loader.way_out().is_equal_approx(way_out), "same way out of %s" % area)
		var player: Node3D = main.get_node("Player")
		if area == FloorThree.AREA:
			_check(absf(player.global_position.y - ThirdFloor.FLOOR_Y) < 0.5, "player is up on %s" % area)
			_check(FloorThree.state.get("test", 0) == 3, "what's been done on %s is remembered" % area)
			player.global_position = Vector3(6.0, 0.1, 20.0)
			for i in 3:
				await physics_frame
			_check(loader.current == "megablock", "dropping off %s leaves it" % area)
			continue
		if area == FloorFour.AREA:
			_check(absf(player.global_position.y - FourthFloor.FLOOR_Y) < 0.5, "player is up on %s" % area)
			_check(FloorFour.state.get("test", 0) == 4, "what's been done on %s is remembered" % area)
			player.global_position = Vector3(6.0, 0.1, 20.0)
			for i in 3:
				await physics_frame
			_check(loader.current == "megablock", "dropping off %s leaves it" % area)
			continue
		if area == FloorTwo.AREA:
			_check(absf(player.global_position.y - KingsStair.TOP_Y) < 0.5, "player is up on %s" % area)
			var crew := KingsCrew.find(self)
			_check(not (crew.get_node("F2PinMan") as KingsSentry).is_up() and crew.king.is_up(), "the King killed on %s stays dead, and nobody else" % area)
			_check(FloorTwo.state.get(KingsDistillery.BACK_KEY, false), "the way in picked open on %s stays open" % area)
			_check(crew.quarter.lift_gate.is_open() and not (current_scene.find_child("South", true, false) as SouthRows).gate.is_open(), "the lift toll's paid and the service gate's still locked")
			# Off the edge, or dead and back at the gate: no longer up there.
			player.global_position = Vector3(6.0, 0.1, 20.0)
			for i in 3:
				await physics_frame
			_check(loader.current == "megablock", "dropping off %s leaves it" % area)
			continue
		_check(player.global_position.distance_to(AreaLoader.INTERIOR_ORIGIN) < 40.0, "player is inside %s" % area)
		var shaft := MineWorkings.find(self) as DeepShaft
		if shaft:
			_check(shaft.falls[0].is_clear and shaft.falls[1].is_clear and not shaft.falls[2].is_clear, "the rockfalls are as they were left")
			_check(shaft.steam.is_shut and shaft.generator.is_running and shaft.work_position() == shaft.falls[2].marker_position(), "the steam's off and the power's on")
		var drives := MineWorkings.find(self) as OreDrives
		if drives:
			_check(OreDrives.todays_seed() == 4321 and drives.seams[0].is_mined and not drives.seams[1].is_mined and drives.seams[2].is_mined, "the ore drives are as they were left")
			_check(DagboreShift.mined() == 3, "the tally's kept")
		var foundry := FoundryFloor.find(self)
		if foundry:
			_check(FoundryShift.step() == FoundryShift.Step.POUR and foundry.ladle.level > 0.5 and foundry.ladle.position.distance_to(foundry.pour.position) < 4.0, "the full ladle's still hung over the moulds")
			_check(FoundryShift.number("foundry_stacked") == 4 and is_equal_approx(foundry.pour.melt, 0.8), "the stack and the melt are kept")
		if area == Sabos.AREA:
			_check(not (current_scene.find_child("Sabos", true, false) as Sabos).minder.is_up(), "the King minding %s stays dead" % area)
		if area == KingsGym.AREA:
			_check(player.quests.stage("kings_trial") == "report" and DialogueState.has_flag("kings_trial_won"), "Eleventy's still beaten")
		if area == BoozerToilets.AREA:
			_check(BoozerToilets.find(self).rats_alive() == 1, "the Sub-Rat killed in %s stays dead" % area)
		if area == Sewers.AREA:
			var sewers := Sewers.find(self)
			_check(sewers.wheels["filter"].is_open and not sewers.wheels["pumps"].is_open and is_equal_approx(sewers.water_level(), Sewers.LEVELS[1]), "one sluice is open and the main's half empty")
			_check(sewers.rats.filter(func(rat: SubRat) -> bool: return rat.is_dead()).size() == 1, "the one rat killed in %s stays dead" % area)
			_check(sewers._stashes["filter"].contents == {"kaff_can": 2} and sewers._stashes["pumps"].contents.has("medkit"), "what's taken there stays taken")
		loader.leave()
		while loader.is_busy():
			await process_frame

	await _check_blocking(main)
	await _check_dying(main)
	await _check_old_lifts()

	# Files that aren't saves are turned away.
	for bytes: PackedByteArray in [PackedByteArray(), "HIVESAVE".to_ascii_buffer(), "not a save at all, just some text".to_ascii_buffer()]:
		var file := FileAccess.open(SaveGame.path_of(SLOT), FileAccess.WRITE)
		file.store_buffer(bytes)
		file.close()
		_check(SaveGame.summary(SLOT).has("broken") and SaveGame.prepare(SLOT) != "", "turns away a damaged save")
	SaveGame.delete(SLOT)
	_check(SaveGame.summary(SLOT).is_empty(), "deletes")


## Only somebody fighting you stops you saving: not a guard on his way back to
## his post, or busy with somebody else.
func _check_blocking(main: Node) -> void:
	_check(SaveGame.blocked_reason(self) == "", "can save on a quiet day")
	var officers := get_nodes_in_group(Nameplates.GROUP).filter(func(node: Node) -> bool: return node is SecurityOfficer)
	_check(not officers.is_empty(), "there's a guard about")
	for officer: SecurityOfficer in officers:
		officer._fight = SecurityOfficer.Fight.RETURN
		_check(SaveGame.blocked_reason(self) == "", "can save while %s walks back to his post" % officer.name)
		officer._fight = SecurityOfficer.Fight.CLOSE_IN
		officer._foe = main.get_node("Thug")
		_check(SaveGame.blocked_reason(self) == "", "can save while %s sees to a thug" % officer.name)
		officer._foe = main.get_node("Player")
		_check(SaveGame.blocked_reason(self) != "", "can't save while %s is after you" % officer.name)
		officer._foe = null
		officer._fight = SecurityOfficer.Fight.NONE


## Dying with a save to go back to: the key on the death screen loads it.
func _check_dying(main: Node) -> void:
	var player := main.get_node("Player")
	player.inventory.add(Traders.KIN, 321)
	var kin: int = player.inventory.count(Traders.KIN)
	SaveGame.delete("slot_5")
	_check(SaveGame.save(self, "slot_5") == "", "saves before dying")
	# A headless display can't name keys, which the prompts do.
	(main.find_children("*", "Control", true, false).filter(func(node: Node) -> bool: return node is DeathScreen)[0] as DeathScreen)._prompt.hide()
	player.stats.damage(1000.0)
	while player.stats.time_dead < DeathScreen.PROMPT_DELAY:
		await process_frame
	_check(SaveGame.latest_of_run() == "slot_5", "finds the save to go back to")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_L
	key.pressed = true
	player._unhandled_input(key)
	await scene_changed
	for i in 10:
		await process_frame
	while current_scene.has_node("SaveRestorer"):
		await process_frame
	current_scene.get_node("AutoSave").set_process(false)
	player = current_scene.get_node("Player")
	_check(not player.stats.dead and player.inventory.count(Traders.KIN) == kin, "loading it brings your Kin back")
	SaveGame.delete("slot_5")


## A save from version 1, made in the lift works with Lift 2 half mended. They
## aren't in the game any more: it comes back outside, with none of it left.
func _check_old_lifts() -> void:
	_check(SaveGame.save(self, SLOT) == "", "saves before going back a version")
	var data := SaveGame._read(SLOT, true)
	data["area"] = "lift_works"
	(data["statics"] as Dictionary)["lift_works"] = {"hauls": 1}
	for flag: String in ["lift_told", "lift_power", "permit_lift_works"]:
		data["statics"]["flags"][flag] = true
	(data["player"]["quests"] as Array).append(["going_up", "rope"])
	(data["player"]["journal"]["entries"] as Array).append({"id": "quest_going_up", "category": "Quests", "title": "Going up", "text": "", "place": ""})
	_check(SaveGame._write(SLOT, {"version": 1}, data) == OK and SaveGame.prepare(SLOT) == "", "reads a save from inside the lift works")
	var main := await _start()
	var player := main.get_node("Player")
	_check((main.get_node("AreaLoader") as AreaLoader).current == "megablock" and not player.input_locked, "and it comes back outside them")
	_check(not DialogueState.has_flag("lift_power") and not DialogueState.has_flag("permit_lift_works") and player.quests.stage("going_up") == "" and not player.journal.has("quest_going_up"), "with nothing left of the lifts")


## Every item there is, in the backpack and worn, and a different purse of Kin
## in each slot; then every slot loaded in turn, so none leaks into the next.
func _check_items() -> void:
	var ids: Array = Items.DEFS.keys()
	ids.erase(Traders.KIN)
	var packs: Array[Dictionary] = []
	while not ids.is_empty():
		var slots: Array[Dictionary] = [{"id": Traders.KIN, "count": 137 + 1000 * packs.size()}]
		var worn := {}
		while slots.size() < Inventory.SLOT_COUNT and not ids.is_empty():
			var id: String = ids.pop_front()
			slots.append({"id": id, "count": Items.max_stack(id)})
			var slot: String = Items.DEFS[id].get("equip", "")
			if slot != "":
				worn[slot] = id
		packs.append({"slots": slots, "worn": worn, "slot": "%s_%d" % [SLOT, packs.size()]})
	for i in packs.size():
		SaveGame.prepare_new()
		var main := await _start()
		var player := main.get_node("Player")
		# Clothes the tailor's worked on aren't items till they're made.
		for entry: Dictionary in packs[i]["slots"]:
			Tailoring.make(entry["id"])
		player.inventory._slots.assign((packs[i]["slots"] as Array).duplicate(true))
		player.inventory._slots.resize(Inventory.SLOT_COUNT)
		player.equipment._worn = (packs[i]["worn"] as Dictionary).duplicate()
		# A thief's running off with some of it: a save gives it back.
		var events := AtriumEvents.find(self)
		var theft := events._make("pickpocket")
		theft._took = 7
		events.current = theft
		_check(SaveGame.save(self, packs[i]["slot"]) == "", "saves packful %d" % (i + 1))
		events.current = null
		theft.free()
	packs.reverse()
	for pack in packs:
		_check(SaveGame.prepare(pack["slot"]) == "", "reads %s" % pack["slot"])
		var main := await _start()
		var player := main.get_node("Player")
		_check(player.inventory.count(Traders.KIN) == int(pack["slots"][0]["count"]) + 7, "%s has its Kin, %d" % [pack["slot"], player.inventory.count(Traders.KIN)])
		for entry: Dictionary in (pack["slots"] as Array).slice(1):
			_check(player.inventory.count(entry["id"]) == int(entry["count"]), "%d %s carried over" % [entry["count"], entry["id"]], false)
		_check(player.equipment.save_state() == pack["worn"], "%s has what was worn: %s" % [pack["slot"], ", ".join((pack["worn"] as Dictionary).values())])
		SaveGame.delete(pack["slot"])


## The first shift's story over, and part of the way through another.
func _an_ore_shift() -> void:
	DialogueState.set_flag("shaft_told")
	DialogueState.set_flag("shaft_kit")
	DialogueState.flags["shaft_seed"] = 4321
	DialogueState.flags["shaft_seams"] = 5
	DialogueState.flags["shaft_mined"] = 3


## Half way through the second heat at the foundry, the ladle skimmed.
func _a_foundry_shift() -> void:
	DagboreLabour.transfer("foundry")
	DialogueState.set_flag("foundry_kit")
	DialogueState.flags["foundry_heat"] = 1
	DialogueState.flags["foundry_step"] = FoundryShift.Step.POUR
	DialogueState.flags["foundry_stacked"] = 4
	DialogueState.flags["foundry_melt"] = 0.8
	DialogueState.flags["foundry_skim"] = 0.7


## The game scene, up and settled, with autosaving off.
func _start() -> Node:
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	var main := current_scene
	main.get_node("AutoSave").set_process(false)
	for i in 10:
		await process_frame
	while main.has_node("SaveRestorer"):
		await process_frame
	return main


func _play(main: Node) -> void:
	var player: Node3D = main.get_node("Player")
	player.progression.add_xp(300)
	player.progression.raise("lockpicking")
	SumiBa.find(self).finish(player, "crown")
	player.inventory.add("medkit", 2)
	player.inventory.add("cable_loom", 1)
	player.inventory.add("lead_pipe", 1)
	for i in Inventory.SLOT_COUNT:
		if player.inventory.get_slot(i).get("id", "") == "lead_pipe":
			player.equipment.equip_from(player.inventory, i)
			break
	player.equipment.wear("torso", "plate_vest")
	player.gun.loaded["rune_smg"] = 17
	player.flashlight.charge = 40.0
	player.flashlight.toggle()
	player.stats.rest(61.0, 42.0, 33.0)
	player.stats.add_boost("numbrel", Items.DEFS["numbrel"]["boost"])
	player.relations.change("kronos_kings", -20)
	player.karma.record("Test deed", 5)
	player.quests.start("get_home")
	player.quests.set_stage("kings_cut", "done")
	player.quests.set_stage("bad_wiring", "rewire")
	player.quests.set_stage("kings_trial", "report")
	player.quests.track("get_home")
	DialogueState.set_flag("kings_trial_won")
	DialogueState.set_flag("pods_job")
	Tengoku.new_day()
	Tengoku.add_balls(345)
	Tengoku.count(5, 60)
	DialogueState.set_flag("runetech_barred")
	Traders.stock("runetech")["plate_vest"] = 0
	for made: String in [SEWN_WORN, SEWN_PACKED, SEWN_SOLD]:
		Tailoring.make(made)
	player.equipment.wear("legs", SEWN_WORN)
	player.inventory.add(SEWN_PACKED, 1)
	Traders.stock("tailor")[SEWN_SOLD] = 1
	player.inventory.add(Traders.KIN, KasugaTailor.DEBT)
	KasugaTailor.find(self).pay(player, KasugaTailor.DEBT)
	DialogueState.set_flag("pods_rats_dead")
	DialogueState.set_flag(KingsToll.PAID_FLAG)
	DagboreLabour.enrol("haulage", "shaft")
	DialogueState.set_flag("shaft_kit")
	DialogueState.flags["shaft_cleared"] = 2
	DagboreLabour.credit_shift(player, "foundry", DagboreLabour.SHIFT_STANDING)
	player.inventory.add("dagbore_trousers", 1)
	player.inventory.add("dagbore_pick", 1)
	Traders.stock(DagboreLabour.OUTLET)["foundry_gauntlets"] = 1
	main.get_node("HiveClock").advance(7.25)
	(main.get_node("PodRaid") as PodRaid).phase = PodRaid.Phase.OVER
	Traders.stock("pawnbroker")["shiv"] = 0
	# Bodies: one lying there half stripped, one carted off, both rats.
	var thug := main.get_node("Thug") as Thug
	thug.stats.damage(1000.0)
	thug._body.contents.erase("scrap")
	thug._body.searched = true
	thug._body.equipment.clear_slot("feet")
	var guard := get_nodes_in_group("sleep_pod_guard")[0] as Thug
	guard.stats.damage(1000.0)
	guard.cart_away()
	for rat: SubRat in PodMaintenance.find(self).rats:
		rat.stats.damage(1000.0)
	PodMaintenance.find(self).rats[0]._waste_away(SubRat.LIE_TIME + SubRat.FADE_TIME)
	var cable := PodMaintenance.find(self).cables[0]
	cable._broken.queue_free()
	cable._build_new()
	cable.is_mended = true
	var pods := SleepPods.find(self)
	pods.assign()
	pods.unlock_back()
	# Somebody who came down the shaft, pockets half empty (AtriumEvents), and a
	# robbed shop's takings still in the bag.
	var events := main.get_node("Megablock/AtriumEvents") as AtriumEvents
	events.fallen = FallenThing.new()
	events.fallen.restore({"kind": "gentleman", "position": Vector3(-12.0, 0.0, 2.0), "facing": 1.2, "contents": {"imperial_kin": 27}, "worn": {}, "searched": true})
	events.add_child(events.fallen)
	events._recent.assign(["falling", "robbery"])
	player.inventory.add("till_takings", 1)
	DialogueState.set_flag("takings_ozzo")
	# A stash emptied, a flat's lock picked, a vending machine's last bar.
	var stash := main.get_node("StartingLocker") as Stash
	stash.locked = false
	stash.picked = true
	stash.searched = true
	stash.take("medkit", 1, player.inventory)
	Apartments.state_of("1-01")["unlocked"] = true
	Apartments.state_of("1-01")["stashes"]["locker"]["contents"].erase("canned_food")
	UnclaimedLedger.state = {"found": ["ring", "shoe"], "issue": 3, "closed": ["vey"], "tins": 7, "owed": 10}
	Laundrette.state["beaten"] = true
	Laundrette.state["paid"] = true
	FloorTwo.state[KingsDistillery.BACK_KEY] = true
	FloorThree.state["test"] = 3
	FloorFour.state["test"] = 4
	FloorTwo.state["enemy:F2PinMan"] = {"carted": true}
	FloorTwo.state["enemy:SabosHaunch"] = {"carted": true}
	FloorTwo.state[LiftBay.GATE_KEY] = true
	BoozerToilets.state["dead"] = {1: {"position": Vector3(-1.0, 0.0, -6.0), "facing": Vector3.RIGHT}}
	Sewers.state["wheels"] = {"filter": true}
	Luck.state = {"fortune": 5, "left": 13.5, "number": 41, "verse": 1, "tied": true}
	HallLedger.state = {0: HallLedger.KEPT, 1: HallLedger.TAKEN, "left": 11.5}
	DialogueState.set_flag("names_sallow_wall")
	Sewers.state["dead"] = {"FilterRat1": {"position": Vector3(-7.0, 0.0, -25.0), "facing": Vector3.LEFT, "faded": false}}
	Sewers.state["stashes"] = {"filter": {"contents": {"kaff_can": 2}, "locked": false, "searched": true, "picked": false}}
	# Half way through robbing Arata Denki, the alarm pipping.
	var electrics := ArataDenki.find(self)
	electrics.hours._process(1.0)
	electrics.back_door.enter()
	electrics.drawers.searched = true
	electrics.drawers.take("batteries", 3, player.inventory)
	electrics._count_stock()
	# And Nigori Mizu: two rattles, the main shut, some of the water gone.
	var water := NigoriMizu.find(self)
	water.hours._process(1.0)
	water.back_door.enter()
	water.watch._player = player
	water.watch.rattle(0)
	water.watch.rattle(1)
	water.watch.shut_main()
	water.shelves.searched = true
	water.shelves.take("barley_tea", 2, player.inventory)
	water.shelves.take("recycled_water", 1, player.inventory)
	water._count_stock()
	# Minato's till, and two of his bento.
	DagMart.find(self).dialogue_action("dagmart_till", player)
	Traders.stock("dagmart")["dag_bento"] = 6
	DagMart.find(self).back_door.enter()
	DagMart.find(self).flat.write_offs.searched = true
	DagMart.find(self).flat.write_offs.take("mystery_rice", 2, player.inventory)
	# And Fuku-Man's kitchen, with Tetsu lying dead in it.
	var buns := FukuBuns.find(self)
	buns.hours._process(1.0)
	buns.back_door.enter()
	buns.cold_store.searched = true
	buns.cold_store.take("rice_ball", 4, player.inventory)
	buns._count_stock()
	buns.guard.stats.damage(1000.0)
	# The Midnight: Oren on his feet, Tetch beaten, the cabinet picked, the
	# wall emptied, and a dose of Glim inside you.
	for flag: String in ["den_saved", "den_beaten", "den_hollow", "den_picked"]:
		DialogueState.set_flag(flag)
	var den := DrugDen.find(self)
	den.cabinet.locked = false
	den.cabinet.picked = true
	den.hollow.searched = true
	den.hollow.contents.clear()
	player.stats.add_boost("glim", Items.DEFS["glim"]["boost"])
	# On the Residents' Association's register, one of three notices put up.
	ResidentsPermits.grant(ResidentsPermits.REGISTERED, player)
	var notices := ResidentsErrands.make_offer("notices")
	notices["places"] = [0, 3, 5]
	notices["done"] = [3]
	ResidentsErrands.book()["job"] = notices
	ResidentsErrands.book()["finished"] = 2
	# Ration Depot 7: something in the pot, a bowl out of it, and a tin found.
	for flag: String in ["depot_seen", "depot_giver", "depot_fed", "depot_ate"]:
		DialogueState.set_flag(flag)
	var depot := RationDepot.find(self)
	depot.forgotten.searched = true
	depot.forgotten.take("canned_food", 1, player.inventory)
	for node in get_nodes_in_group(SaveGame.GROUP):
		if node is VendingMachine:
			node.coils[0]["count"] = 1
			node.jammed = "B2"
	player.global_position = Vector3(6.0, 0.1, 20.0)
	player.drop("inventory", 0)


func _check_world(main: Node) -> void:
	_check(UnclaimedLedger.has("ring") and UnclaimedLedger.has("shoe") and UnclaimedLedger.found() == 2 and UnclaimedLedger.state["closed"] == ["vey"] and UnclaimedLedger.issue() == 3 and UnclaimedLedger.state["tins"] == 7 and UnclaimedLedger.state["owed"] == 10, "what you've had out of the tins comes back")
	_check((main.get_node("PodRaid") as PodRaid).phase == PodRaid.Phase.OVER, "the raid on the pods has been, for tonight")
	var thug := main.get_node("Thug") as Thug
	_check(thug.state == Thug.State.DOWN and thug.visible and thug._body.active, "the thug's body is there to search")
	_check(thug.is_in_group(Thug.BODY_GROUP), "the recyclers will come for him")
	var guard := get_nodes_in_group("sleep_pod_guard")[0] as Thug
	_check(not guard.visible, "the pod guard's been carted off")
	_check(PodMaintenance.find(self).rats_alive() == 0, "the rats are dead")
	_check(not PodMaintenance.find(self).rats[0].visible and PodMaintenance.find(self).rats[1].visible, "one's wasted away, the other's still lying there")
	_check(main.get_node("Megablock/KingsStair").is_open(), "the toll gate's open")
	_check(SleepPods.find(self).rented.status == SleepPod.Status.YOURS, "the pod's still yours")
	var events := main.get_node("Megablock/AtriumEvents") as AtriumEvents
	_check(is_instance_valid(events.fallen) and events.fallen.is_in_group(Thug.BODY_GROUP) and events.fallen._body.contents == {"imperial_kin": 27}, "whoever fell is still lying there")
	var names := HallOfNames.find(self).room
	_check(names.sallow_cell == HallFaces.SCRAMBLED and names._tied.visible and HallLedger.of(0) == HallLedger.KEPT and HallLedger.of(1) == HallLedger.TAKEN and HallLedger.next() == 2 and HallLedger.hours_left() <= 11.5, "who you kept lit in the Hall of Names still is, and who you didn't")
	_check(DialogueState.has_flag("takings_ozzo"), "Ozzo would still like his takings back")
	var player := main.get_node("Player")
	_check(player.flashlight.is_on and absf(player.flashlight.charge - 40.0) < 5.0, "the flashlight's on, its batteries part used")
	_check(player.progression.ink == "crown" and DialogueState.has_flag("inked") and is_equal_approx(player.stats.max_health, SurvivalStats.MAX_VALUE + 2 * Progression.HEALTH_PER_LEVEL + 15.0), "the tattoo's still on, and still worth 15 health")
	_check(int(player.gun.loaded.get("rune_smg", 0)) == 17 and player.equipment.get_item("torso") == "plate_vest", "there are still 17 rounds in the machine pistol")
	var guns := RuneTech.find(self)
	_check(not guns.hours.is_open and guns.shutter.is_secured() and guns.scanner.barred, "RuneTech's locked up, and you're barred")
	_check(int(Traders.stock("runetech")["plate_vest"]) == 0, "and out of plate vests")
	_check(player.equipment.get_item("legs") == SEWN_WORN and player.inventory.count(SEWN_PACKED) == 1 and int(Traders.stock("tailor").get(SEWN_SOLD, 0)) == 1, "what the tailor sewed is still worn, packed and for sale")
	_check(Items.DEFS.has(SEWN_PACKED) and Tailoring.carry(SEWN_WORN) > 0.0, "and still does what it was sewn to do")
	_check(KasugaTailor.is_free() and KasugaTailor.debt_left() == 0 and KasugaTailor.find(self).gate.is_open(), "the tailor's debt is paid and her gate's open")
	_check(player.quests.is_complete("kings_cut") and player.quests.is_active("bad_wiring"), "quests are where they were")
	_check(player.quests.current() == "get_home" and player.quests.chosen == "get_home", "and the one that was picked is still current")
	_check(not (main.find_children("QuestComplete", "", true, false)[0] as QuestComplete).is_busy(), "Quest Complete doesn't show again")
	_check(HiveClock.is_curfew(self), "it's curfew")
	_check(player.stats.boosts.has("numbrel"), "the Numbrel's still working")
	_check(not ShopHours.is_trading(self, "morami"), "Morami's shut for curfew")
	var electrics := ArataDenki.find(self)
	_check(not electrics.hours.is_open and electrics.back_door.is_open() and electrics.alarm.phase == ArataAlarm.Phase.WAITING, "Arata's back door is open and his alarm's pipping")
	_check(int(electrics.drawers.contents["batteries"]) == 5 and int(Traders.stock("electrics")["batteries"]) == 5, "and he's three batteries short")
	var water := NigoriMizu.find(self)
	_check(not water.hours.is_open and water.back_door.is_open() and water.watch.phase == WaterWatch.Phase.ASLEEP and water._sleeper.visible, "Shimizu's back door is open and he's asleep")
	_check(water.watch.rattles == 2 and water.watch.is_shut, "but one more rattle will wake him, for all his hose is dry")
	_check(int(water.shelves.contents["barley_tea"]) == 4 and int(water.shelves.contents["recycled_water"]) == 3 and int(Traders.stock("water")["barley_tea"]) == 4, "and he's three bottles short")
	_check(DialogueState.has_flag("water_robbed"), "which he'll notice")
	_check(DialogueState.has_flag("dagmart_till") and DialogueState.has_flag("dagmart_night") and int(Traders.stock("dagmart")["dag_bento"]) == 6, "Minato's been docked, it's night in the Dag-Mart, and he's two bento short")
	var mart := DagMart.find(self)
	_check(mart.back_door.is_open() and DialogueState.has_flag("dagmart_snuck") and int(mart.flat.write_offs.contents["mystery_rice"]) == 1, "the staff door's been forced, and somebody's been at the write-offs upstairs")
	_check(mart.shutters.all(func(s: RollerShutter) -> bool: return not s.is_open), "and its windows are shuttered")
	var buns := FukuBuns.find(self)
	_check(not buns.hours.is_open and buns.back_door.is_open() and not buns.keeper.visible, "Fuku-Man's shut and its kitchen door's open")
	_check(int(buns.cold_store.contents["rice_ball"]) == 6 and int(Traders.stock("buns")["rice_ball"]) == 6 and DialogueState.has_flag("food_tonight"), "and Fukuda's four rice balls short")
	_check(buns.guard.state == Thug.State.DOWN and buns.guard.visible and DialogueState.has_flag("food_tetsu_dead"), "and Tetsu's still dead")
	var den := DrugDen.find(self)
	_check(den.patient.recovered and den.minder.is_beaten and not DialogueState.has_flag("den_hostile"), "in the Midnight Oren's up and Tetch has had enough")
	_check(not den.cabinet.locked and den.hollow.contents.is_empty(), "the cabinet's still open and the wall's still empty")
	_check(player.stats.boosts.has("glim") and DialogueState.has_flag("den_high"), "and the Glim's still working")
	var job: Dictionary = ResidentsErrands.book()["job"]
	_check(job["places"] == [0, 3, 5] and job["done"] == [3] and ResidentsPermits.held() == [ResidentsPermits.REGISTERED], "one of the Association's three notices is up")
	var depot := RationDepot.find(self)
	_check(depot.forgotten.searched and int(depot.forgotten.contents["canned_food"]) == 1 and DialogueState.has_flag("depot_giver") and DialogueState.has_flag("depot_ate"), "at Ration Depot 7 the pot's been seen to and there's a tin gone")
	_check(not ShopHours.is_trading(self, "ozzo"), "shops are shut for curfew")
	_check(not paused and not main.get_node("Player").input_locked, "the player has control")


## Everything in `a` and `b` the same, but for what moves on by itself.
func _compare(a: Variant, b: Variant, where: String) -> void:
	if a is Dictionary and b is Dictionary:
		for key: Variant in (a as Dictionary).keys() + (b as Dictionary).keys():
			if not (a as Dictionary).has(key) or not (b as Dictionary).has(key):
				_check(false, "%s/%s is only in one of them" % [where, key])
			elif a.has(key):
				_compare(a[key], b[key], "%s/%s" % [where, key])
	elif a is Array and b is Array:
		_check(a.size() == b.size(), "%s sizes %d and %d" % [where, a.size(), b.size()], false)
		for i in mini(a.size(), b.size()):
			_compare(a[i], b[i], "%s/%d" % [where, i])
	elif a is float and b is float:
		_check(absf(a - b) < 1.5, "%s: %s became %s" % [where, a, b], false)
	elif a is Vector3 and b is Vector3:
		_check(a.distance_to(b) < 0.25, "%s: %s became %s" % [where, a, b], false)
	else:
		_check(typeof(a) == typeof(b) and a == b, "%s: %s became %s" % [where, a, b], false)


func _check(ok: bool, what: String, say := true) -> void:
	if not ok:
		_failed += 1
		printerr("FAILED: " + what)
	elif say:
		print("ok: " + what)
