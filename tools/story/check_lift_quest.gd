extends SceneTree
## Checks "Hold the doors" (LiftQuest): that everything anybody says leads
## somewhere, and the quests themselves in the real game scene, from Ines
## Vold's list to who gets told. Exits with 1 if anything's wrong. With a real
## renderer it can save pictures too:
##
##     godot --headless --path . --script res://tools/story/check_lift_quest.gd --fixed-fps 60
##     godot --path . --script res://tools/story/check_lift_quest.gd --fixed-fps 60 -- shots=/tmp/quest-shots
##     (and again with --rendering-method gl_compatibility)
##
## "only=" picks parts by comma (lines, motor, ground, cold, peace, lab): they don't
## depend on each other, so they can be run side by side.

var _shots := ""
var _only := ""
var _failed := 0
var _player: CharacterBody3D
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
	if _wants("lines"):
		print("- lines")
		_check_lines()
	if _only != "lines":
		SaveGame.prepare_new()
		change_scene_to_file(SaveGame.GAME_SCENE)
		await scene_changed
		current_scene.get_node("AutoSave").set_process(false)
		_player = current_scene.get_node("Player")
		_player.message.connect(func(text: String) -> void: _said.append(text))
		await _physics(5)
		if _shots != "":
			_camera = Camera3D.new()
			_camera.fov = 70.0
			current_scene.add_child(_camera)
			RenderingServer.render_loop_enabled = false
		for part: Array in [["motor", _check_motor], ["ground", _check_ground], ["cold", _check_cold], ["peace", _check_peace], ["lab", _check_lab]]:
			if _wants(part[0]):
				print("- ", part[0])
				await part[1].call()
	print("Hold the doors: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _wants(part: String) -> bool:
	return _only == "" or part in _only.split(",")


# --- What's said -----------------------------------------------------------------------

func _check_lines() -> void:
	for id: String in LiftQuestLines.EXTRA.keys() + LiftQuestLines.CONVERSATIONS.keys():
		var lines := DialogueLibrary.get_conversation(id)
		_check(lines.has("start"), "%s has something to say" % id)
		for node: String in lines:
			if node == "openings":
				for opening: Dictionary in lines[node]:
					_check(lines.has(opening["next"]), "%s opens with %s" % [id, opening["next"]])
				continue
			var said: Dictionary = lines[node]
			for key: String in ["next", "choices_from"]:
				_check(not said.has(key) or lines.has(said[key]), "%s/%s: %s" % [id, node, said.get(key, "")])
			for item: String in said.get("give", {}):
				_check(Items.DEFS.has(item), "%s/%s gives %s" % [id, node, item])
			_check_step(said, "%s/%s" % [id, node])
			for choice: Dictionary in said.get("choices", []):
				_check(choice.has("shop") or lines.has(choice.get("next", "")), "%s/%s: \"%s\" goes to %s" % [id, node, choice["text"], choice.get("next", "nowhere")])
				_check_step(choice, "%s/%s" % [id, node])
				for item: String in choice.get("cost", {}):
					_check(Items.DEFS.has(item), "%s/%s costs %s" % [id, node, item])
	for quest: String in LiftQuest.STEPS:
		var ids: Array = (QuestLog.QUESTS[quest]["stages"] as Array).map(func(stage: Dictionary) -> String: return stage["id"])
		_check(ids == (LiftQuest.STEPS[quest] as Array).map(func(step: Array) -> String: return step[0]) + ["done"], "%s has a stage for each step" % quest)


func _check_step(entry: Dictionary, where: String) -> void:
	if entry.has("quest"):
		var step: Array = entry["quest"]
		_check(QuestLog.QUESTS.has(step[0]) and (QuestLog.QUESTS[step[0]]["stages"] as Array).any(func(stage: Dictionary) -> bool: return stage["id"] == step[1]), "%s moves %s on to %s" % [where, step[0], step[1]])
	for faction: String in entry.get("relation", {}):
		_check(Factions.DEFS.has(faction), "%s changes what %s think" % [where, faction])


# --- The motor room ---------------------------------------------------------------------

func _check_motor() -> void:
	for flag: String in ["four_told", "four_asked", "four_run", "four_light", "four_crank", "four_air", "four_told_nan", "four_done", NightWatch.ALL_BREAKERS[0], NightWatch.ALL_BREAKERS[1], NightWatch.ALL_BREAKERS[2]]:
		DialogueState.set_flag(flag)
	await _go(FloorFour.AREA)
	var four := _loader().interior() as FloorFour
	_say("four_dials", "lq_key")
	await _physics(30)
	_check(_stage("motor_room") == "key", "Ines starts it (%s)" % _stage("motor_room"))
	var room := MotorRoom.find(self)
	var lock := room.get_node("LockSpot") as DagboreSpot
	lock.interact(_player)
	_check("Digi-Lock" in _said[-1], "the door's got a Digi-Lock in it")
	_say("three_jakob", "lq_clear")
	await _physics(30)
	_check(_stage("motor_room") == "lock", "with the key, try it (%s)" % _stage("motor_room"))
	lock.interact(_player)
	await _physics(30)
	_check(_stage("motor_room") == "deck", "it's the wrong lock (%s)" % _stage("motor_room"))
	_say("three_spanner", "lq_deck")
	_say("three_spanner", "lq_made")
	await _physics(30)
	_check(DigiLock.has_tool(_player.inventory) and _stage("motor_room") == "hack", "Ma Spanner makes a deck (%s)" % _stage("motor_room"))
	var within := four.north.to_global(Vector3(10.4, 0.1, 52.0))
	_check(not await _walk(four.north.to_global(Vector3(10.4, 0.1, 49.3)), within), "the door's shut")
	lock.interact(_player)
	await _physics(3)
	_check(current_scene.has_node("LockPick"), "the deck works on it")
	(current_scene.get_node("LockPick") as Node).queue_free()
	_player.input_locked = false
	if _shots != "":
		await _shot("00-door", four.north, Vector3(8.2, 1.6, 48.8), Vector3(10.2, 1.3, 50.4))
	room.unlock()
	await _seconds(2.0)
	_check(_stage("motor_room") == "power", "it's open (%s)" % _stage("motor_room"))
	_check(await _walk(four.north.to_global(Vector3(10.4, 0.1, 49.3)), within), "and you can walk in")
	if _shots != "":
		await _shot("01-motor-room", four.north, Vector3(9.0, 1.7, 51.0), Vector3(13.0, 1.2, 55.4))
		await _shot("02-board", four.north, Vector3(12.0, 1.6, 52.4), Vector3(15.2, 1.4, 52.7))
	var karma: int = _player.karma.balance()
	var board := PowerBoard.open_for(_player)
	board.thrown.connect(room._on_thrown.bind(_player))
	await _seconds(1.5)
	if _shots != "":
		await _save("03-power-lab")
		for k: int in [0, 2]:
			board._pick(k)
			await _seconds(1.0)
			await _save("03-power-%s" % LiftPower.ALL[k])
	board._pick(0)
	await _seconds(0.5)
	_check(LiftPower.choice() == "", "looking at it does nothing")
	board._throw()
	await _seconds(2.2)
	if _shots != "":
		await _save("04-power-thrown")
	_check(LiftPower.choice() == LiftPower.HEATING and DialogueState.has_flag(LiftStops.RUNNING), "throwing it runs the lift")
	_check(_player.karma.balance() < karma, "and it's on your scales (%d, %d)" % [karma, _player.karma.balance()])
	_check(_player.input_locked and not is_instance_valid(board), "you watch it start")
	var health: float = _player.stats.health
	if _shots != "":
		for part: Array in [["04-power-cable", 0.8], ["04-power-machine", 2.5], ["04-power-cost", 5.0]]:
			await _seconds(part[1])
			await _save(part[0])
	await _until(func() -> bool: return not _player.input_locked, 20.0)
	_check(not _player.input_locked and _player.visible and not current_scene.has_node("PowerStart"), "and it lets go of you")
	_check(_player.stats.health > health - 1.0, "no worse for it (%.1f, %.1f)" % [health, _player.stats.health])
	_check(_player.get_viewport().get_camera_3d() == _player.find_children("*", "Camera3D", true, false)[0], "with your own eyes back")
	await _physics(30)
	_check(_stage("motor_room") == "ride", "now ride it (%s)" % _stage("motor_room"))
	if _shots != "":
		await _shot("05-motor-running", four.north, Vector3(9.0, 1.7, 51.0), Vector3(13.0, 1.2, 55.4))
		_say("four_dials", "lq_running")
	var lift := PassengerLift.find(self)
	_player.global_position = lift.car.to_global(Vector3(-0.3, 0.05, 0.3))
	await _physics(3)
	_check(lift.send("g") == "", "the lift goes")
	await _until(func() -> bool: return lift.state == PassengerLift.State.OPEN and lift.at == "g", 40.0)
	await _physics(40)
	_check(_player.quests.is_complete("motor_room") and _stage("every_floor") == "queue", "that's the first of it done, and the next begun (%s)" % _stage("every_floor"))
	for step: Array in [["lift_queue", "two"], ["kings_lift_paid", "three"], [LiftStops.CUT, "done"]]:
		DialogueState.set_flag(step[0])
		await _physics(30)
		_check(_stage("every_floor") == step[1], "then %s (%s)" % [step[1], _stage("every_floor")])


# --- Downstairs -------------------------------------------------------------------------

func _check_ground() -> void:
	for flag: String in [LiftStops.RUNNING, LiftPower.PREFIX + LiftPower.HEATING, "four_done", "motor_log", LiftStops.QUEUE]:
		DialogueState.set_flag(flag)
	var hall := current_scene.get_node("Megablock/DraxVisit") as DraxVisit
	_say("lift_clerk", "lq_sheet")
	await _physics(30)
	_check(_stage("who_signed") == "meet", "Percy's booking sheet starts it (%s)" % _stage("who_signed"))
	var cargo := current_scene.find_child("CargoLift", true, false) as CargoLift
	var gate := cargo.get_node("Gate") as DagboreSpot
	gate.interact(_player)
	_check(not DialogueState.has_flag(LiftQuest.TECH_FOUND), "nothing in it by day")
	var clock := HiveClock.find(self)
	clock.advance(22.5 - clock.hour)
	cargo._enter(CargoLift.Phase.AWAY)
	await _physics(3)
	_check(is_instance_valid(cargo._technician), "after curfew there's somebody in it")
	cargo._enter(CargoLift.Phase.LOADING)
	await _seconds(0.5)
	if _shots != "":
		await _shot("10-technician", current_scene, cargo.to_global(Vector3(-1.1, 2.0, -1.7)), cargo.to_global(Vector3(0.8, 0.1, 0.1)))
	gate.interact(_player)
	await _physics(30)
	_check(_player.inventory.count("drax_case") == 1 and _stage("who_signed") == "badge", "you find the case (%s)" % _stage("who_signed"))
	(current_scene.find_child("DraxAdvert", true, false) as DagboreSpot).interact(_player)
	await _physics(30)
	_check(_stage("who_signed") == "pell", "the advert's got their badge on (%s)" % _stage("who_signed"))
	if _shots != "":
		await _shot("11-advert", hall, Vector3(-5.0, 2.6, 39.9), Vector3(-7.6, 3.2, 40.6))
	_say("kings_two_pell", "lq_badge")
	await _physics(30)
	_check(_stage("who_signed") == "rep", "Doc Pell knows what it is (%s)" % _stage("who_signed"))
	_player.global_position = Vector3(0.0, 0.1, 14.0)
	await _seconds(1.5)
	_check(not is_instance_valid(hall._rep), "nobody comes at night")
	# The first time, and first thing in the morning, you can watch them come.
	_player.global_position = Vector3(5.0, 0.1, 24.0)
	var called: Array[String] = []
	var pa := get_first_node_in_group(PaSystem.GROUP) as PaSystem
	pa.event_announced.connect(func(event: String, _take: int) -> void: called.append(event))
	clock.advance(32.5 - clock.hour)
	await _until(func() -> bool: return hall.stage == "gate", 5.0)
	var blast := TransitGate.find(self)
	_check(hall.stage == "gate" and blast._visitors.visible and not blast._carrier.visible and hall._squad.size() == 2, "in the morning the transit gate opens, and it's not Dagbore's carrier (%s)" % hall.stage)
	_check(hall._rep.global_position.z > TransitGate.TRACK_Z, "there's a man in white on the far side of it, and two more")
	await _until(func() -> bool: return hall.stage == "in" and hall._rep.global_position.z < 41.5, 15.0)
	# Jumping the clock has it still saying good morning: cut that short.
	if DraxVisit.PA_EVENT not in called and pa._pending == DraxVisit.PA_EVENT:
		pa._player.stop()
		pa._announce()
	await _seconds(2.0)
	_check(DraxVisit.PA_EVENT in called and OverheardLines.is_speaking(hall._tannoy), "the PA tells people to keep clear of them, in writing too (%s)" % [called])
	if _shots != "":
		await _shot("12-gate", current_scene, Vector3(-1.6, 1.7, 35.0), Vector3(0.4, 1.5, 44.0))
	var worst := 0.0
	var began := Time.get_ticks_msec()
	var marks := [22.0, 2.0, -18.0]
	while hall.stage == "in" and Time.get_ticks_msec() - began < 200000:
		await _physics(10)
		for one in hall._squad:
			worst = maxf(worst, one.global_position.distance_to(hall._rep.global_position))
		if _shots != "" and not marks.is_empty() and hall._rep.global_position.z < float(marks[0]):
			marks.pop_front()
			var at := hall._rep.global_position
			await _shot("12-walk-%d" % marks.size(), current_scene, at + Vector3(1.6, 1.6, -4.2), at + Vector3(0.0, 1.2, 0.4))
	_check(hall.stage == "here", "they walk the length of the atrium to the lifts (%s)" % hall.stage)
	_check(worst < 7.0, "and the two keep up with him (%.1f m at most)" % worst)
	_check(not blast._lock.visible, "the gate's shut again")
	await _seconds(6.0)
	for one in hall._squad:
		_check(one.is_inside_tree() and absf(one.global_position.y) < 0.3 and one.global_position.distance_to(hall._post(one)) < 0.4 and not one.is_engaged() and (-one._model.global_basis.z).dot(one.post_facing) > 0.9, "stood there with their backs to the lifts, and not at your throat (%s)" % one.global_position)
	if _shots != "":
		await _shot("13-drax", hall, Vector3(0.4, 1.7, 34.0), Vector3(1.1, 1.2, 38.2))
		await _shot("13-drax-wide", hall, Vector3(-2.6, 2.3, 32.0), Vector3(2.0, 1.6, 41.0))
	# Out at curfew, the way they came, and there already if you come down late.
	_player.global_position = Vector3(5.0, 0.1, 24.0)
	clock.advance(46.2 - clock.hour)
	await _until(func() -> bool: return hall.stage == "out", 5.0)
	_check(hall.stage == "out", "at curfew they go (%s)" % hall.stage)
	hall._rep.global_position = Vector3(0.0, 0.05, 26.0)
	await _until(func() -> bool: return hall.stage == "gate_out", 40.0)
	_check(hall.stage == "gate_out", "back to the gate, which opens")
	await _until(func() -> bool: return hall.stage == "away", 60.0)
	_check(hall.stage == "away" and hall._squad.is_empty(), "and through it (%s)" % hall.stage)
	clock.advance(36.0 - clock.hour)
	_player.global_position = Vector3(0.0, 0.1, 14.0)
	await _until(func() -> bool: return hall.stage == "here", 5.0)
	_check(hall.stage == "here" and not blast._lock.visible, "by noon they've been there all morning (%s)" % hall.stage)
	_say("drax_rep", "sold")
	await _physics(30)
	_check(_player.quests.is_complete("who_signed"), "somebody gets it, and that's that (%s)" % _stage("who_signed"))
	_check(_player.inventory.count("drax_carbine") == 1, "and he's as good as his word")
	_check(_player.relations.standing("drax") > 0, "which goes in the book, under friends (%d)" % _player.relations.standing("drax"))


## Upstairs there's no heating.
func _check_cold() -> void:
	DialogueState.set_flag(LiftStops.RUNNING)
	DialogueState.set_flag(LiftPower.PREFIX + LiftPower.HEATING)
	_player.global_position = Vector3(0.0, 0.1, 15.0)
	await _seconds(1.0)
	var events := AtriumEvents.find(self)
	_check(LiftPower.is_cold() and events.start("cold_night"), "people come down to get warm")
	events.current.lasts = 3.0
	await _physics(3)
	events.current._who.global_position = events.current._spot + Vector3(1.0, 0.05, 1.0)
	await _until(func() -> bool: return is_instance_valid(events.fallen), 70.0)
	_check(is_instance_valid(events.fallen) and events.fallen.is_body(), "and don't always get up")
	if is_instance_valid(events.fallen):
		_check((events.save_state() as Dictionary).has("body"), "which is remembered")
		if _shots != "":
			await _seconds(4.0)
			var at := events.fallen.global_position
			_camera.look_at_from_position(at + Vector3(1.6, 1.7, 2.4), at + Vector3(0.0, 0.3, 0.0))
			await _save("13-cold", true)
	DialogueState.set_flag(LiftPower.MENDED)
	_check(not LiftPower.is_cold(), "till it's mended")


# --- Floor 3 -----------------------------------------------------------------------------

func _check_peace() -> void:
	await _go(FloorThree.AREA)
	var crew := WarCrew.find(self)
	crew.open_fire()
	await _seconds(1.0)
	DialogueState.set_flag("motor_asked")
	_player.global_position = (crew.boyz as Node3D).to_global(Vector3(-6.6, 0.1, 38.8))
	await _physics(5)
	(crew.boyz.find_child("KeyHook", true, false) as DagboreSpot).interact(_player)
	_check(_player.inventory.count("motor_key") == 1 and DialogueState.has_flag("motor_key"), "the key can be taken off the wall")
	DialogueState.set_flag("pell_told")
	_say("three_jakob", "lq_proof_2")
	await _seconds(0.5)
	_check(DialogueState.has_flag(WarCrew.WAR_OVER) and crew.is_quiet(), "told, Jakob stops it")
	_check(crew.fighters.all(func(one: WarFighter) -> bool: return not one.firing), "nobody's shooting")
	var middle := Vector3(WarCrew.KETTLE.x, ThirdFloor.FLOOR_Y, WarCrew.KETTLE.y)
	var near := func(side: String) -> int: return crew.side_of(side).filter(func(one: WarFighter) -> bool: return one.global_position.distance_to(middle) < 3.0).size()
	await _until(func() -> bool: return near.call(WarFighter.KINGS) > 1 and near.call(WarFighter.BOYZ) > 1, 45.0)
	_check(crew.phase == WarCrew.Phase.PEACE, "and nobody starts again")
	_check(near.call(WarFighter.KINGS) > 1 and near.call(WarFighter.BOYZ) > 1, "some of each are round the same kettle (%d, %d)" % [near.call(WarFighter.KINGS), near.call(WarFighter.BOYZ)])
	if _shots != "":
		_camera.look_at_from_position(middle + Vector3(0.5, 2.3, -3.4), middle + Vector3(0.0, 0.7, 0.0))
		await _save("20-kettle", true)
	await _go("megablock")
	await _go(FloorThree.AREA)
	crew = WarCrew.find(self)
	_check(crew.phase == WarCrew.Phase.PEACE, "it's still over when you come back")


func _check_lab() -> void:
	DialogueState.set_flag(LiftStops.RUNNING)
	DialogueState.set_flag(LiftPower.PREFIX + LiftPower.LAB)
	await _go(FloorTwo.AREA)
	var lab := current_scene.find_child("Lab1", true, false) as Node3D
	_check(lab != null, "the lab's there")
	var lit := lab.get_parent().find_children("*", "OmniLight3D", true, false).filter(func(light: OmniLight3D) -> bool: return light.visible and light.light_energy > 1.0 and light.position.distance_to(Vector3(light.position.x, light.position.y, 29.0)) < 9.0)
	print("  (%d lamps still going in the distillery)" % lit.size())
	if _shots != "":
		var q := lab.get_parent().get_parent() as Node3D
		# What's lit goes by where you are.
		_player.global_position = q.to_global(Vector3(-0.6, 0.1, 30.0))
		await _seconds(2.0)
		for k in 2:
			_camera.look_at_from_position(q.to_global(Vector3(KingsDistillery.LAB_X + 1.4, 1.7, KingsDistillery.LABS[k] + 0.6)), q.to_global(Vector3(KingsDistillery.LAB_X + KingsDistillery.LAB.x - 0.6, 1.2, KingsDistillery.LABS[k] + 3.4)))
			await _save("30-lab-%d" % (k + 1), true)
		_camera.look_at_from_position(q.to_global(Vector3(-0.6, 2.0, 40.0)), q.to_global(Vector3(-2.0, 1.6, 30.0)))
		await _save("31-distillery", true)


# --- Helpers ------------------------------------------------------------------------------

func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		print("  FAILED: ", what)


## Somebody says it to you, and what comes of it does.
func _say(id: String, node: String) -> void:
	var who := Npc.new()
	who.npc_id = "check_" + id
	who.display_name = id
	who.dialogue_id = id
	who.process_mode = Node.PROCESS_MODE_DISABLED
	current_scene.add_child(who)
	who.global_position = _player.global_position + Vector3(0.0, -60.0, 0.0)
	DialogueBox.open_for(who, _player)
	var box := get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	box._go(node)
	box.close()
	_player.input_locked = false
	who.queue_free()


func _stage(quest: String) -> String:
	return _player.quests.stage(quest)


func _loader() -> AreaLoader:
	return current_scene.get_node("AreaLoader") as AreaLoader


func _go(area: String) -> void:
	_loader().travel(area)
	while _loader().is_busy():
		await process_frame
	await _physics(5)


func _walk(from: Vector3, to: Vector3) -> bool:
	_player.global_position = from
	_player.velocity = Vector3.ZERO
	for k in 240:
		var gap := to - _player.global_position
		gap.y = 0.0
		if gap.length() < 0.2:
			return true
		_player.velocity = gap.normalized() * 2.5
		_player.move_and_slide()
		await physics_frame
	return false


func _shot(called: String, frame: Node3D, from: Vector3, to: Vector3) -> void:
	_camera.look_at_from_position(frame.to_global(from), frame.to_global(to))
	await _save(called, true)


func _save(called: String, mine := false) -> void:
	_player.visible = not mine
	# Nothing over the picture, unless it's what the picture's of.
	var over: Array = current_scene.find_children("*", "CanvasLayer", true, false).filter(func(layer: CanvasLayer) -> bool: return layer.visible) if mine else []
	if mine:
		_camera.make_current()
		for layer: CanvasLayer in over:
			layer.hide()
	RenderingServer.render_loop_enabled = true
	for k in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_shots.path_join(called + ".png"))
	RenderingServer.render_loop_enabled = false
	_player.visible = true
	for layer: CanvasLayer in over:
		layer.show()


func _until(done: Callable, most: float) -> void:
	for k in int(most * 60.0):
		if done.call():
			return
		await physics_frame


func _seconds(time: float) -> void:
	await _physics(int(time * 60.0))


func _physics(count: int) -> void:
	for k in count:
		await physics_frame
