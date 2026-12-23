extends SceneTree
## Plays a Dagbore hand's shifts through in code: signs on, rides out through
## the transit gate, draws a pick, opens up Deep Shaft 7 (dig, steam, generator,
## bridge, blast, dig), finds the last crew, answers Vetch, goes home and does
## two ordinary shifts in the ore drives. Exits with 1 if anything's not as it
## should be.
##
##     godot --headless --path . --script res://tools/dagbore/shift_play.gd
##
## After `--`: "report" to turn the crew in instead of covering for them;
## "shots=<folder>" (with a display) to save a picture at each place;
## "seed=<number>" to say which drives the first ordinary shift gets.

var _failed := 0
## Seams the pack had no room for, this shift.
var _left := 0
var _seed := 0
var _main: Node
var _player: Node3D
var _loader: AreaLoader
var _shots := ""
var _report := false
var _paid_right := false


func _initialize() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = Vector2i(1280, 720)
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("shots="):
			_shots = argument.trim_prefix("shots=")
		if argument.begins_with("seed="):
			_seed = int(argument.trim_prefix("seed="))
		_report = _report or argument == "report"
	_run.call_deferred()


func _run() -> void:
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	_main = current_scene
	_main.get_node("AutoSave").set_process(false)
	_player = _main.get_node("Player")
	_loader = _main.get_node("AreaLoader")
	await _frames(20)
	DagboreLabour.enrol("haulage", "shaft")
	await _wait(0.6)
	_check(DagboreLabour.line() == "shaft", "a hand on a closed line is moved to the shaft")
	_check(_stage() == "report", "signing on starts the quest")
	_player.global_position = Vector3(0.6, 0.1, 40.2)
	await _frames(5)
	await _shot("gate_shut")
	var kin := _kin()
	await _ride_out()

	var depot := DagboreDepot.find(self)
	_check(_stage() == "kit", "the depot moves it on")
	_check(_player.global_position.distance_to(depot.arrival().origin) < 1.0, "off the carrier")
	await _shot("depot")
	await _until(func() -> bool: return not depot.boss.is_leading() or _follow(depot.boss), 25.0)
	_check(depot.boss.global_position.distance_to(depot.to_global(DagboreDepot.BOSS_AT_STORES)) < 0.6, "Vetch leads the way to the stores")
	depot.cage.interact(_player)
	_check(not _loader.is_busy(), "no going down without a pick")
	depot.stores.interact(_player)
	_check(_stage() == "cage", "a pick's drawn")
	await _shot("depot_stores")
	await _until(func() -> bool: return not depot.boss.is_leading() or _follow(depot.boss), 25.0)
	_check(depot.boss.global_position.distance_to(depot.to_global(DagboreDepot.BOSS_AT_CAGE)) < 0.6, "Vetch leads the way to the cage")
	await _shot("depot_cage")
	depot.cage.interact(_player)
	await _shot("ride_cage", 3.0)
	await _shot("ride_cavern", 3.5)
	await _travelled(MineWorkings.AREA)
	_check(_stage() == "dig", "down the shaft")
	await _shot("landing")
	var shaft := MineWorkings.find(self) as DeepShaft
	_check(not _way_through(shaft, 4.0, 20.0), "the first fall's in the way")
	await _dig(shaft.falls[0], "dig")
	_check(DagboreShift.cleared() == 1 and _way_through(shaft, 4.0, 24.0), "the first fall's dug out")
	_check(not _way_through(shaft, 20.0, 32.0), "the steam's in the way")
	_put(shaft, 0.0, 21.5)
	await _shot("steam")
	_player.global_position = shaft.steam.valve.global_position + Vector3.UP * 0.1
	for i in SteamLeak.TURNS:
		shaft.steam.valve.interact(_player)
		await _until(func() -> bool: return not shaft.steam._busy, 4.0)
	_check(shaft.steam.is_shut and _stage() == "power" and _way_through(shaft, 4.0, 44.0), "the steam's shut off")
	_check(not _way_through(shaft, 40.0, 62.0), "the bridge is up")
	_put(shaft, 0.8, 38.0)
	await _shot("chasm_dark")
	_player.global_position = shaft.generator.global_position + Vector3.UP * 0.1
	for i in MineGenerator.PULLS:
		_check(not shaft.generator.is_running, "the generator isn't going yet")
		shaft.generator.interact(_player)
		await _until(func() -> bool: return not shaft.generator._busy, 4.0)
	_check(_stage() == "blast", "the generator's running")
	await _until(func() -> bool: return _player.input_locked, 4.0)
	await _shot("reveal", 6.5)
	await _until(func() -> bool: return not _player.input_locked, 15.0)
	_check(_way_through(shaft, 4.0, 76.0), "the bridge is down")
	_check(get_root().get_camera_3d().name != "RevealCamera", "the camera's back")
	_put(shaft, 0.0, 77.6)
	shaft.falls[1].interact(_player)
	_check(not (shaft.falls[1] as BlastFall).is_lit, "a pick won't do it")
	shaft.charges.interact(_player)
	_check(DagboreShift.flag("shaft_charge"), "a charge in hand")
	shaft.falls[1].interact(_player)
	_put(shaft, 0.0, 68.0)
	var health: float = _player.stats.health
	await _until(func() -> bool: return shaft.falls[1].is_clear, 9.0)
	await _shot("blast", 0.15)
	_check(_stage() == "last_fall" and _way_through(shaft, 4.0, 87.0) and _player.stats.health >= health - 1.0, "blown, from a safe distance")
	await _dig(shaft.falls[2])
	await _until(func() -> bool: return _stage() == "rats", 12.0)
	_check(shaft.rats.size() == 3 and shaft.rats[0].is_in_group(GameMusic.ENEMY_GROUP), "the lights go and the rats come")
	await _wait(2.2)
	_check(shaft.rats.any(func(rat: SubRat) -> bool: return rat.state != SubRat.State.GNAW), "the rats are after you")
	_player.stats.health = _player.stats.max_health
	await _shot("rats")
	for rat in shaft.rats:
		rat.stats.damage(1000.0)
	await _until(func() -> bool: return _stage() == "tapping", 3.0)
	_check(_stage() == "tapping", "knocking behind the rock")
	await _wait(0.5)
	_put(shaft, 0.0, 95.0)
	await _shot("face")
	await _dig(shaft.hideout_fall)
	_check(DagboreShift.flag("shaft_opened") and shaft.leader != null, "there's somebody behind it")
	_check(_way_through(shaft, 4.0, 116.0), "the whole drive's clear")
	_put(shaft, 0.0, 115.3)
	await _wait(0.5)
	await _shot("hideout")
	var box := await _talk(shaft.leader)
	_check(_stage() == "answer", "they tell you their side")
	await _shot("hideout_talk")
	box.close()
	shaft.cage.interact(_player)
	await _travelled(DagboreDepot.AREA)
	depot = DagboreDepot.find(self)
	_check(_player.global_position.distance_to(depot.to_global(DagboreDepot.CAGE_AT)) < 4.0, "out of the cage")
	box = await _talk(depot.boss)
	await _shot("answer")
	_choose(box, "They're alive." if _report else "Lamps.")
	_check(_stage() == ("reported" if _report else "covered"), "Vetch has his answer")
	_check(_kin() - kin == (40 if _report else 15), "paid for it")
	_check((_player.relations.standing("heights_dwellers") < 0) == _report, "the Heights hear about it")
	box.close()
	await _ride_home(depot)
	await _wait(1.0)
	await _shot("gate_home")

	# Another day, another hole. Everything that can happen in one, in turn.
	var first := await _ore_shift(false)
	_check(_paid_right, "paid for the ore")
	var second := await _ore_shift(true)
	_check(first[0] != second[0], "somewhere else each time: %s, then %s" % [first, second])
	_check(DagboreShift.shifts() == 3 and DagboreShift.mined() == 0 and not DagboreShift.flag("shaft_seed"), "clocked off")
	print("Dagbore shift: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


## An ordinary shift: out, down, the quota, up, paid, home. The rooms it had.
func _ore_shift(hold: bool) -> Array:
	var kin := _kin()
	if _seed > 0:
		DialogueState.flags["shaft_seed"] = _seed
		_seed = 0
	await _ride_out(false)
	var depot := DagboreDepot.find(self)
	depot.stores.interact(_player)
	depot.cage.interact(_player)
	await _travelled(MineWorkings.AREA)
	var drives := MineWorkings.find(self) as OreDrives
	var kinds := drives.rooms.map(func(room: Dictionary) -> String: return room["kind"])
	print("%s: %s, events %s" % [OreDrives.drive_name(), kinds, drives.events])
	await _shot("drives_%d" % DagboreShift.shifts())
	var strange := 0
	_left = 0
	for seam in drives.seams:
		if drives.big_fall and not drives.big_fall.is_clear and -seam.position.z > -drives.big_fall.position.z:
			await _blast_through(drives)
		if drives.steam and not drives.steam.is_shut and seam.position.z < drives.steam.position.z:
			for i in SteamLeak.TURNS:
				drives.steam.valve.interact(_player)
				await _until(func() -> bool: return not drives.steam._busy, 4.0)
			_check(drives.steam.is_shut, "the steam's off")
		if drives.generator and not drives.generator.is_running and (drives._is_dark() or seam.position.z < drives.generator.position.z):
			await _start(drives)
		await _mine(seam)
		strange += seam.pieces if seam.is_mined and Ores.is_alien(seam.ore) else 0
		for rat in drives.rats:
			if not rat.is_dead():
				rat.stats.damage(1000.0)
		_player.stats.health = _player.stats.max_health
	_check(drives.seams.size() >= 12 and _mined_in(drives) == drives.seams.size() - _left, "every seam's mined out")
	_check(DagboreShift.flag("shaft_done"), "the quota's met")
	var given := 0
	if drives.hand:
		_player.global_position = drives.hand.to_global(Vector3(0.0, 0.1, 1.6))
		for i in TrappedHand.STRIKES:
			_player.stats.stamina = 100.0
			drives.hand.interact(_player)
			await _until(func() -> bool: return not drives.hand._busy, 4.0)
		given = 1
		_check(drives.hand.is_free, "somebody's dug out")
	if drives.stash:
		drives.stash.interact(_player)
		_check(OreDrives._happened(OreDrives.Event.STASH), "a stash turned over")
	if drives.chasm != Vector2.ZERO:
		await _wait(0.2)
	_check(_way_through(drives, 4.0, drives.length - 4.0), "clear all the way along")
	var pieces := Ores.carried(_player.inventory)
	_check(pieces == DagboreShift.mined(), "it's all in the pack: %d" % pieces)
	# Going up and straight back down finds it as it was left.
	var number := OreDrives.todays_seed()
	drives.cage.interact(_player)
	await _travelled(DagboreDepot.AREA)
	depot = DagboreDepot.find(self)
	if not hold:
		depot.cage.interact(_player)
		await _travelled(MineWorkings.AREA)
		drives = MineWorkings.find(self) as OreDrives
		_check(OreDrives.todays_seed() == number and _mined_in(drives) == drives.seams.size() - _left, "it's as you left it")
		drives.cage.interact(_player)
		await _travelled(DagboreDepot.AREA)
		depot = DagboreDepot.find(self)
	var box := await _talk(depot.boss)
	if hold and strange + given > 0:
		_choose(box, "(Keep")
		_check(_kin() > kin and _player.inventory.count("iron_ore") == 0, "paid for the plain ore")
		for id in Ores.ALIEN:
			_player.inventory.remove(id, _player.inventory.count(id))
	else:
		_choose(box, "That's everything.")
		var due := (18 if _report else 15) + (pieces - DagboreShift.QUOTA) * DagboreShift.PAY_OVER + (strange + given) * DagboreShift.PAY_STRANGE
		_paid_right = _kin() - kin == due and Ores.carried(_player.inventory) == 0
	box.close()
	await _ride_home(depot)
	return kinds


func _mined_in(drives: OreDrives) -> int:
	return drives.seams.filter(func(seam: OreSeam) -> bool: return seam.is_mined).size()


func _mine(seam: OreSeam) -> void:
	var room: int = _player.inventory.how_many_fit(seam.ore, seam.pieces)
	_player.global_position = seam.to_global(Vector3(0.0, 0.0, 1.3)) * Vector3(1.0, 0.0, 1.0) + Vector3.UP * 0.1
	for i in OreSeam.STRIKES:
		_player.stats.stamina = 100.0
		seam.interact(_player)
		await _until(func() -> bool: return not seam._busy, 4.0)
	# A rich day's ore can weigh more than you can carry: then it stays put.
	if room < seam.pieces:
		_left += 1
		_check(not seam.is_mined, "no room for %s: %.1f carried" % [seam.name, _player.inventory.total_weight()])
	elif not seam.is_mined:
		_check(false, "mined %s" % seam.name)


func _start(drives: OreDrives) -> void:
	_player.global_position = drives.generator.global_position + Vector3.UP * 0.1
	for i in MineGenerator.PULLS:
		drives.generator.interact(_player)
		await _until(func() -> bool: return not drives.generator._busy, 4.0)
	await _wait(3.0)
	await _until(func() -> bool: return not _player.input_locked, 15.0)
	_check(not drives._is_dark(), "the lamps are back")


func _blast_through(drives: OreDrives) -> void:
	drives.charges.interact(_player)
	drives.big_fall.interact(_player)
	_check(drives.big_fall.is_lit, "a charge set")
	_player.global_position = drives.to_global(drives.at(0.0, -drives.big_fall.position.z - 11.0, 0.1))
	await _until(func() -> bool: return drives.big_fall.is_clear, 9.0)


func _ride_out(shots := true) -> void:
	await _until(func() -> bool: return _main.has_node("Megablock/GateVetch"), 3.0)
	var boss: CrewBoss = _main.get_node("Megablock/GateVetch")
	_player.global_position = Vector3(0.6, 0.1, 40.2)
	var box := await _talk(boss)
	_choose(box, "I'm ready.")
	box.close()
	if shots:
		await _shot("gate_open", 7.6)
		await _until(func() -> bool: return _loader.is_busy(), 10.0)
		await _shot("ride_carrier", 3.5)
		await _shot("ride_arrive", 6.5)
	await _travelled(DagboreDepot.AREA)
	await _frames(3)
	_check(not _player.input_locked, "in the depot with control")


func _ride_home(depot: DagboreDepot) -> void:
	depot.ride_home.interact(_player)
	await _travelled("megablock")
	_check(_player.global_position.distance_to(TransitGate.set_down().origin) < 1.0, "set down inside the gate")
	await _wait(5.5)
	_check(not _player.input_locked and not TransitGate.find(self)._lock.visible, "the gate's shut behind you")


func _dig(fall: RockFall, shot := "") -> void:
	_player.global_position = fall.to_global(Vector3(0.0, 0.1, 1.9))
	for i in RockFall.STRIKES:
		_player.stats.stamina = 100.0
		fall.interact(_player)
		if i == 2 and shot != "":
			await _shot(shot, 0.35)
		await _until(func() -> bool: return not fall._busy, 4.0)
	_check(fall.is_clear and not _player.input_locked, "dug out %s" % fall.name)


func _put(shaft: MineWorkings, x: float, d: float) -> void:
	_player.global_position = shaft.to_global(shaft.at(x, d, 0.1))
	_player.velocity = Vector3.ZERO


## Keeps the player on somebody's heels.
func _follow(boss: CrewBoss) -> bool:
	if _player.global_position.distance_to(boss.global_position) > 3.0:
		_player.global_position = _player.global_position.move_toward(boss.global_position, 0.05)
	return false


## Whether a body fits all the way along the drive between two distances.
func _way_through(shaft: MineWorkings, from: float, to: float) -> bool:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.7
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.exclude = [(_player as CollisionObject3D).get_rid()]
	var space := _player.get_world_3d().direct_space_state
	var d := from
	while d < to:
		var fits := false
		for x: float in [0.0, -0.8, 0.8, -1.5, 1.5]:
			query.transform = Transform3D(Basis.IDENTITY, shaft.to_global(shaft.at(x, d, 1.0)))
			fits = fits or space.intersect_shape(query, 1).is_empty()
		if not fits:
			return false
		d += 0.4
	return true


func _talk(npc: Node3D) -> DialogueBox:
	await _until(func() -> bool: return not _player.input_locked, 5.0)
	DialogueBox.open_for(npc, _player)
	await _wait(0.7)
	var box := get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	_check(box.is_open(), "%s will talk" % npc.name)
	box._finish_reveal()
	return box


func _choose(box: DialogueBox, starts: String) -> void:
	for i in box._choices.size():
		if String(box._choices[i][0]["text"]).begins_with(starts):
			box._pick(i)
			return
	_check(false, "offered \"%s\"" % starts)


func _travelled(area: String) -> void:
	await _until(func() -> bool: return _loader.current == area and not _loader.is_busy(), 40.0)
	_check(_loader.current == area, "reached %s" % area)


func _stage() -> String:
	return _player.quests.stage(DagboreShift.QUEST)


func _kin() -> int:
	return _player.inventory.count("imperial_kin")


func _shot(shot: String, after := 0.6) -> void:
	await _wait(after if _shots != "" else 0.05)
	if _shots != "":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%s.jpg" % [_shots, shot], 0.9)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _until(done: Callable, seconds: float) -> void:
	var left := seconds
	while left > 0.0 and not done.call():
		await physics_frame
		left -= 1.0 / Engine.physics_ticks_per_second


func _check(ok: bool, what: String) -> void:
	if ok:
		print("ok: " + what)
	else:
		_failed += 1
		printerr("FAILED: " + what)
