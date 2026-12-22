extends SceneTree
## Plays a Dagbore hand's shifts through in code: signs on, rides out through
## the transit gate, draws a pick, digs out Deep Shaft 7, finds the last crew,
## answers Vetch, goes home and does a second, ordinary shift. Exits with 1 if
## anything's not as it should be.
##
##     godot --headless --path . --script res://tools/dagbore/shift_play.gd
##
## After `--`: "report" to turn the crew in instead of covering for them;
## "shots=<folder>" (with a display) to save a picture at each place.

var _failed := 0
var _main: Node
var _player: Node3D
var _loader: AreaLoader
var _shots := ""
var _report := false


func _initialize() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = Vector2i(1280, 720)
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("shots="):
			_shots = argument.trim_prefix("shots=")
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
	DagboreLabour.enrol("foundry", "shaft")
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
	await _travelled(DeepShaft.AREA)
	_check(_stage() == "dig", "down the shaft")
	await _shot("landing")
	var shaft := DeepShaft.find(self)
	_check(not _way_through(shaft, 4.0, 20.0), "the first fall's in the way")
	await _dig(shaft.falls[0], "dig")
	_check(DagboreShift.cleared() == 1 and _way_through(shaft, 4.0, 26.0), "the first fall's dug out")
	await _dig(shaft.falls[1])
	await _dig(shaft.falls[2])
	await _until(func() -> bool: return _stage() == "rats", 12.0)
	_check(shaft.rats.size() == 3 and shaft.rats[0].is_in_group(GameMusic.ENEMY_GROUP), "the lights go and the rats come")
	await _wait(2.2)
	_check(shaft.rats.any(func(rat: SubRat) -> bool: return rat.state != SubRat.State.GNAW), "the rats are after you")
	_player.stats.health = _player.stats.max_health
	await _shot("rats")
	for rat in shaft.rats:
		rat.stats.damage(1000.0)
	await _frames(5)
	_check(_stage() == "tapping", "knocking behind the rock")
	await _wait(0.5)
	_put(shaft, 0.0, 47.0)
	await _shot("face")
	await _dig(shaft.hideout_fall)
	_check(DagboreShift.flag("shaft_opened") and shaft.leader != null, "there's somebody behind it")
	_check(_way_through(shaft, 4.0, 66.0), "the whole drive's clear")
	_put(shaft, 0.0, 65.3)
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

	# Another day, another hole.
	kin = _kin()
	await _ride_out(false)
	depot = DagboreDepot.find(self)
	depot.stores.interact(_player)
	depot.cage.interact(_player)
	await _travelled(DeepShaft.AREA)
	shaft = DeepShaft.find(self)
	_check(shaft.falls.all(func(fall: RockFall) -> bool: return not fall.is_clear), "the roof's come in again")
	_check(shaft.leader == null, "nobody home")
	for fall in shaft.falls:
		await _dig(fall)
	_check(DagboreShift.flag("shaft_done"), "a shift's work done")
	_put(shaft, 0.0, 57.0)
	await _shot("hideout_after")
	shaft.cage.interact(_player)
	await _travelled(DagboreDepot.AREA)
	depot = DagboreDepot.find(self)
	box = await _talk(depot.boss)
	_choose(box, "Thanks.")
	_check(_kin() - kin == (18 if _report else 15), "paid again")
	box.close()
	await _ride_home(depot)
	_check(DagboreShift.shifts() == 2 and DagboreShift.cleared() == 0 and not DagboreShift.flag("shaft_kit"), "clocked off")
	print("Dagbore shift: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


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


func _put(shaft: DeepShaft, x: float, d: float) -> void:
	_player.global_position = shaft.to_global(DeepShaft.at(x, d, 0.1))
	_player.velocity = Vector3.ZERO


## Keeps the player on somebody's heels.
func _follow(boss: CrewBoss) -> bool:
	if _player.global_position.distance_to(boss.global_position) > 3.0:
		_player.global_position = _player.global_position.move_toward(boss.global_position, 0.05)
	return false


## Whether a body fits all the way along the drive between two distances.
func _way_through(shaft: DeepShaft, from: float, to: float) -> bool:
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
			query.transform = Transform3D(Basis.IDENTITY, shaft.to_global(DeepShaft.at(x, d, 1.0)))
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
