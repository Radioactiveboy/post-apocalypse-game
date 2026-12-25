extends SceneTree
## Plays a Dagbore hand's shifts at Foundry 9 through in code: signs on for
## the foundry, rides out, draws an apron, works both heats at every station
## (blast, skim, pour, stack), rams a breakout shut, settles the tally with
## Kolvane, goes home and does an ordinary shift, badly. Exits with 1 if
## anything's not as it should be.
##
##     godot --headless --path . --script res://tools/dagbore/foundry_play.gd
##
## After `--`: "hand" to turn the tally in instead of keeping quiet;
## "shots=<folder>" (with a display) to save a picture at each place.

const MOST := 60.0

var _failed := 0
var _main: Node
var _player: Node3D
var _loader: AreaLoader
var _shots := ""
var _hand_in := false


func _initialize() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = Vector2i(1280, 720)
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("shots="):
			_shots = argument.trim_prefix("shots=")
		_hand_in = _hand_in or argument == "hand"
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
	DagboreLabour.enrol("foundry", "foundry")
	await _wait(0.6)
	_check(FoundryShift.on_line() and _stage() == "report", "signing on for the foundry starts its quest")
	_check(_player.quests.stage(DagboreShift.QUEST) == "", "and not the shaft's")
	# There and back between the lines, at the gate.
	var box := await _talk(_main.get_node("Megablock/GateVetch"))
	_choose(box, "Put me on Shaft 7")
	_check(DagboreLabour.line() == "shaft" and not DagboreShift.flag("dagbore_foundry"), "Vetch moves you to the shaft")
	box._finish_reveal()
	_choose(box, "Put me on the foundry")
	_check(FoundryShift.on_line(), "and back again")
	box.close()
	var kin := _kin()
	await _ride_out()

	var depot := DagboreDepot.find(self)
	_check(_stage() == "kit", "the depot moves it on")
	depot.cage.interact(_player)
	depot.foundry.interact(_player)
	_check(not _loader.is_busy(), "no cage for the foundry's hands, and no foundry without an apron")
	depot.stores.interact(_player)
	_check(_stage() == "door" and FoundryShift.flag("foundry_kit"), "an apron's drawn")
	await _until(func() -> bool: return not depot.boss.is_leading() or _follow(depot.boss), 30.0)
	_check(depot.boss.global_position.distance_to(depot.to_global(DagboreDepot.BOSS_AT_FOUNDRY)) < 0.6, "Vetch leads the way to the door")
	_player.global_position = depot.to_global(DagboreDepot.FOUNDRY_DOOR + Vector3(-1.6, 0.1, 0.4))
	await _shot("depot_door")
	depot.foundry.interact(_player)
	await _travelled(FoundryFloor.AREA)
	var works := FoundryFloor.find(self)
	_check(_stage() == "first_heat", "on the foundry floor")
	await _shot("floor")
	_check(works.work_position() == works.spots[0].marker_position(), "the furnace is first")
	works.spots[2].interact(_player)
	_check(not works.pour.is_open(), "nothing to pour yet")
	# Stepping away starts it over and gives the controls back.
	works.spots[0].interact(_player)
	await _wait(0.4)
	_check(works.blast.is_open() and _player.input_locked, "at the blast valve")
	works.blast.leave()
	_check(not _player.input_locked and FoundryShift.step() == FoundryShift.Step.BLAST, "stepped away")

	await _heat(works, true)
	_check(FoundryShift.number("foundry_heat") == 1 and FoundryShift.number("foundry_stacked") >= 4, "a heat done: %d stacked" % FoundryShift.number("foundry_stacked"))
	_check(works.breakout.is_running and _stage() == "breakout", "the furnace lets go")
	await _wait(2.4)
	works.spots[0].interact(_player)
	_check(not works.blast.is_open(), "no working through it")
	var health: float = _player.stats.health
	_player.global_position = works.breakout.to_global(Breakout.HOLE * Vector3(1.0, 0.0, 1.0) + Vector3(0.0, 0.1, 1.6))
	await _wait(0.8)
	_check(_player.stats.health < health, "the metal's hot")
	_player.global_position = works.breakout.to_global(Vector3(-0.3, 0.1, 0.5))
	await _shot("breakout")
	# Loaded part way through, it's still going.
	works.refresh()
	_check(works.breakout.is_running, "still running after a reload")
	for i in Breakout.PUSHES:
		_player.stats.stamina = 100.0
		works.breakout.interact(_player)
		await _until(func() -> bool: return not works.breakout._busy, 4.0)
	_check(not works.breakout.is_running and not FoundryShift.flag("foundry_docked") and _stage() == "second_heat", "rammed shut in time")
	_player.stats.health = _player.stats.max_health
	await _heat(works, false)
	_check(FoundryShift.flag("foundry_tally") and _stage() == "tally", "a tally in the slag")
	_check(FoundryShift.flag("foundry_done") and FoundryShift.flag("foundry_good"), "the shift's done: %d stacked" % FoundryShift.number("foundry_stacked"))
	works.way_out.interact(_player)
	_check(not _loader.is_busy(), "not without your pay")
	var due := FoundryShift.due() + (FoundryShift.BOUNTY if _hand_in else 0)
	box = await _talk(works.foreman)
	await _shot("answer")
	_choose(box, "Sallow's tally." if _hand_in else "Slag.")
	_check(_stage() == ("handed" if _hand_in else "kept"), "Kolvane has her answer")
	_check(_kin() - kin == due and due >= FoundryShift.PAY, "paid %d for it" % due)
	_check((_player.relations.standing("heights_dwellers") < 0) == _hand_in, "the Heights hear about it")
	box.close()
	await _go_home(works)
	_check(not FoundryShift.flag("foundry_kit") and FoundryShift.number("foundry_shifts") == 1, "clocked off")

	# Another day, and nobody's concentrating.
	kin = _kin()
	await _ride_out()
	depot = DagboreDepot.find(self)
	depot.stores.interact(_player)
	depot.foundry.interact(_player)
	await _travelled(FoundryFloor.AREA)
	works = FoundryFloor.find(self)
	await _blast(works, false)
	_check(FoundryShift.grade("foundry_melt") < 0.5, "a cold melt: %.2f" % FoundryShift.grade("foundry_melt"))
	await _until(func() -> bool: return not works._waiting, 8.0)
	works.spots[1].interact(_player)
	await _until(func() -> bool: return not works.skim.is_open(), MOST)
	_check(FoundryShift.grade("foundry_skim") < 0.1 and works.pour.band().x > 0.92, "unskimmed, so there's less room for error")
	await _until(func() -> bool: return not works._waiting, 8.0)
	# Nothing poured is nothing to stack.
	works.spots[2].interact(_player)
	await _until(func() -> bool: return not works.pour.is_open(), MOST)
	_check(FoundryShift.number("foundry_heat") == 1 and FoundryShift.step() == FoundryShift.Step.BLAST, "nothing sound, so back to the furnace")
	if not FoundryShift.flag("foundry_breaking"):
		_shift().set_incident(FoundryShift.Incident.BREAKOUT)
		works._start_breakout()
	works.breakout._left = 0.5
	await _until(func() -> bool: return not works.breakout.is_running, 3.0)
	_check(FoundryShift.flag("foundry_docked"), "too slow with the clay")
	_shift().set_incident(FoundryShift.Incident.FAINT)
	works._show_incident()
	_player.inventory.add("water", 1)
	await _wait(0.5)
	box = await _talk(works.fainted)
	await _shot("fainted")
	_choose(box, "Here.")
	_check(FoundryShift.flag("foundry_helped"), "gave them some water")
	box.close()
	# Out to the depot and back finds it as it was left.
	await _until(func() -> bool: return not works._waiting, 8.0)
	await _blast(works, true)
	await _until(func() -> bool: return not works._waiting, 8.0)
	works.way_out.interact(_player)
	await _travelled(DagboreDepot.AREA)
	depot = DagboreDepot.find(self)
	_check(_player.global_position.distance_to(depot.to_global(DagboreDepot.FOUNDRY_DOOR)) < 2.0, "out by the foundry door")
	depot.foundry.interact(_player)
	await _travelled(FoundryFloor.AREA)
	works = FoundryFloor.find(self)
	_check(FoundryShift.step() == FoundryShift.Step.SKIM and works.ladle.level > 0.8 and works.skim.crusts.size() == SkimGame.COUNT, "the ladle's as it was left")
	await _skim(works)
	await _pour(works)
	await _stack(works)
	var stacked := FoundryShift.number("foundry_stacked")
	_check(FoundryShift.flag("foundry_done") and not FoundryShift.flag("foundry_good") and stacked > 0, "short of the quota: %d" % stacked)
	box = await _talk(works.foreman)
	_choose(box, "Fair enough.")
	_check(_kin() - kin == maxi(stacked - FoundryShift.DOCKED, 0), "piece work, docked: %d" % (_kin() - kin))
	box.close()
	await _go_home(works)
	print("Foundry shift: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


# --- The work -------------------------------------------------------------------------

func _heat(works: FoundryFloor, shots: bool) -> void:
	await _blast(works, true, shots)
	_check(FoundryShift.grade("foundry_melt") > 0.8, "melted: %.2f" % FoundryShift.grade("foundry_melt"))
	if shots:
		await _wait(0.5)
		_player.global_position = works.to_global(Vector3(-2.0, 0.1, -14.0))
		await _shot("tapping", 0.6)
	await _skim(works, shots)
	_check(FoundryShift.grade("foundry_skim") > 0.7, "skimmed: %.2f" % FoundryShift.grade("foundry_skim"))
	if shots:
		_player.global_position = works.to_global(Vector3(-1.0, 0.1, -13.0))
		await _shot("ladle_crossing", 2.4)
	await _pour(works, shots)
	_check(FoundryShift.number("foundry_sound") >= 4, "poured: %d sound" % FoundryShift.number("foundry_sound"))
	await _stack(works, shots)


## Rides the valve to keep it in the green, or doesn't.
func _blast(works: FoundryFloor, well: bool, shots := false) -> void:
	var game := works.blast
	works.spots[0].interact(_player)
	_check(game.is_open(), "working the blast")
	var shot := false
	var left := MOST
	while game.is_open() and left > 0.0:
		if game.state == StationGame.State.PLAY:
			var middle := (game.band().x + game.band().y) / 2.0
			game.holding = well and game.temperature + game._rate * 0.22 < middle or not well and game.time < 1.4
			if shots and not shot and game.melted > 0.5:
				shot = true
				await _shot("blast", 0.0)
		await physics_frame
		left -= 1.0 / Engine.physics_ticks_per_second
	_check(not _player.input_locked, "hands back from the blast")


## Gets behind each piece in turn and walks it to the lip.
func _skim(works: FoundryFloor, shots := false) -> void:
	await _until(func() -> bool: return not works._waiting, 8.0)
	var game := works.skim
	works.spots[1].interact(_player)
	_check(game.is_open(), "raking the ladle")
	var shot := false
	var left := MOST
	while game.is_open() and left > 0.0:
		if game.state == StationGame.State.PLAY and not game.crusts.is_empty():
			var piece := game.crusts[0]
			for crust in game.crusts:
				if (crust["at"] as Vector2).x > (piece["at"] as Vector2).x:
					piece = crust
			var at: Vector2 = piece["at"]
			var way := (Vector2(1.0, 0.0) - at).normalized()
			var behind := at - way * (float(piece["r"]) + SkimGame.RAKE * 0.7)
			var apart := game.rake - at
			var ready: bool = apart.length() < float(piece["r"]) + SkimGame.RAKE + 0.08 and apart.normalized().dot(way) < -0.85
			game.holding = ready
			var step := 2.4 / Engine.physics_ticks_per_second
			var goal := at + way * 0.1 if ready else behind
			game.nudge((goal - game._wanted).limit_length(step))
			if shots and not shot and game.cleared() > 0.35 and ready:
				shot = true
				await _shot("skim", 0.0)
		await physics_frame
		left -= 1.0 / Engine.physics_ticks_per_second


## Lets go in time for what's still running to bring it up to the mark.
func _pour(works: FoundryFloor, shots := false) -> void:
	await _until(func() -> bool: return not works._waiting, 9.0)
	var game := works.pour
	works.spots[2].interact(_player)
	_check(game.is_open(), "at the pouring lever")
	var shot := false
	var left := MOST
	while game.is_open() and left > 0.0:
		if game.state == StationGame.State.PLAY:
			var ready := game._moving <= 0.0 and game.current < game.moulds.size()
			if ready:
				var mould := game.moulds[game.current]
				var lag := lerpf(0.8, 0.46, game.melt)
				var after := lag * 0.34 * PourGame.RATE / float(mould["wide"]) * game.ladle.tilt
				game.holding = float(mould["fill"]) + after < (game.band().x + 1.0) / 2.0 and (float(mould["fill"]) < 0.1 or game.ladle.tilt > 0.7)
				if shots and not shot and game.current == 2 and float(mould["fill"]) > 0.5:
					shot = true
					await _shot("pour", 0.0)
			else:
				game.holding = false
		await physics_frame
		left -= 1.0 / Engine.physics_ticks_per_second


func _stack(works: FoundryFloor, shots := false) -> void:
	if FoundryShift.step() != FoundryShift.Step.STACK:
		return
	await _until(func() -> bool: return not works._waiting, 9.0)
	var game := works.stack
	works.spots[3].interact(_player)
	_check(game.is_open(), "at the crane")
	var shot := false
	var left := MOST
	while game.is_open() and left > 0.0:
		if game.state == StationGame.State.PLAY and game._hung and not game._falling:
			game.holding = absf(game.crane_x - game.target_x()) < 0.1
			if shots and not shot and game.kept == 3:
				shot = true
				await _shot("stack", 0.0)
		await physics_frame
		left -= 1.0 / Engine.physics_ticks_per_second


# --- Getting about ----------------------------------------------------------------------

func _shift() -> FoundryShift:
	return FoundryShift.find(self)


func _ride_out() -> void:
	await _until(func() -> bool: return _main.has_node("Megablock/GateVetch"), 3.0)
	_player.global_position = Vector3(0.6, 0.1, 40.2)
	var box := await _talk(_main.get_node("Megablock/GateVetch"))
	_choose(box, "I'm ready.")
	box.close()
	await _travelled(DagboreDepot.AREA)
	await _frames(3)


func _go_home(works: FoundryFloor) -> void:
	works.way_out.interact(_player)
	await _travelled(DagboreDepot.AREA)
	DagboreDepot.find(self).ride_home.interact(_player)
	await _travelled("megablock")
	await _wait(5.5)


func _follow(boss: CrewBoss) -> bool:
	if _player.global_position.distance_to(boss.global_position) > 3.0:
		_player.global_position = _player.global_position.move_toward(boss.global_position, 0.05)
	return false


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
	return _player.quests.stage(FoundryShift.QUEST)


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
