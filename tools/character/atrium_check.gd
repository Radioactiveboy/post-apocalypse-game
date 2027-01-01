extends SceneTree
## Watches the townsfolk get on with it in the real atrium, and counts what
## they do and what goes wrong: nobody should be stuck, every bench and pillar
## should be used, and people sat down should get up for a chat with you, an
## event or curfew. People pass through, look round at each other and keep
## clear of a fight. Exits with 1 if anything's wrong.
##
##     godot --headless --fixed-fps 60 --path . --script res://tools/character/atrium_check.gd
##
## With a real renderer, "shots=/folder" takes pictures of the new spots.

const WATCH := 120.0
## Setting off but still on the same spot after this long is stuck.
const STUCK := 6.0

var _failed := 0
var _town: Townsfolk
var _shots := ""


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shots="):
			_shots = arg.trim_prefix("shots=")
			DirAccess.make_dir_recursive_absolute(_shots)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = Vector2i(1280, 720)
	_run.call_deferred()


func _run() -> void:
	seed(7)
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	current_scene.get_node("Megablock/AtriumEvents").set_process(false)
	var clock := HiveClock.find(self)
	clock.set_process(false)
	clock.hour = 13.0
	await _pause(1.0)
	_town = root.find_children("*", "Townsfolk", true, false)[0]
	if _shots != "":
		await _take_shots()
		quit()
		return
	_check_spots()
	await _check_life()
	await _check_haul()
	await _check_talk()
	await _check_called()
	await _check_fight()
	await _check_curfew(clock)
	print("Atrium: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


## Every spot for the townsfolk can be walked to.
func _check_spots() -> void:
	var map := _town.get_world_3d().navigation_map
	var far: Array[String] = []
	for spot in _town._spots:
		if not _town.bounds.has_point(spot.global_position):
			continue
		var off := NavigationServer3D.map_get_closest_point(map, spot.global_position) - spot.global_position
		if Vector2(off.x, off.z).length() > 0.3 and spot.get_meta("task") in ["sit", "lean", "haul"]:
			far.append("%s %s off by %.2f" % [spot.get_meta("task"), spot.global_position, off.length()])
	_check(far.is_empty(), "every seat, pillar and stack can be reached %s" % ", ".join(far))


func _check_life() -> void:
	var tasks := {}
	var blocked := [0]
	var was := {}
	var still := {}
	var stuck := {}
	var worst := 0.0
	var passed := {}
	var most := 0
	var far := {}  # Passer-by -> how far they've gone
	for i in _town._doors.size():
		_check(_town._doors[i].distance_to(Townsfolk.HOME_DOORS[i]) < Townsfolk.DOOR_NEAR, "doorway %d can be reached" % i)
	var glances := 0
	for routine in _town.routines():
		routine.npc.blocked.connect(func() -> void: blocked[0] += 1)
	for second in int(WATCH):
		await _pause(1.0)
		var passers := _town._passers.out()
		most = maxi(most, passers.size())
		for npc: Npc in get_nodes_in_group("npcs"):
			if npc.is_glancing():
				glances += 1
		for npc in passers:
			if was.has(npc):
				far[npc] = far.get(npc, 0.0) + npc.global_position.distance_to(was[npc])
			if far.get(npc, 0.0) > 15.0:
				passed[npc] = true
			if npc.is_walking() and was.has(npc) and npc.global_position.distance_to(was[npc]) < 0.05:
				still[npc] = still.get(npc, 0) + 1
				if still[npc] >= STUCK:
					stuck[npc.name] = npc.global_position
			else:
				still[npc] = 0
			was[npc] = npc.global_position
		for routine in _town.routines():
			var npc := routine.npc
			if routine._state == "task" and routine._spot:
				var task: String = routine._spot.get_meta("task")
				(tasks.get_or_add(task, {}) as Dictionary)[npc.npc_id] = true
				if npc.is_perched() and npc._perch == "held":
					var off: Vector3 = npc.global_position - routine._spot.get_meta("perch")
					worst = maxf(worst, Vector2(off.x, off.z).length())
			if npc.is_walking() and was.has(npc) and npc.global_position.distance_to(was[npc]) < 0.05:
				still[npc] = still.get(npc, 0) + 1
				if still[npc] >= STUCK:
					stuck[npc.npc_id] = npc.global_position
			else:
				still[npc] = 0
			was[npc] = npc.global_position
	for task: String in tasks:
		print("  %-10s %s" % [task, ", ".join(tasks[task].keys())])
	print("  gave up on a walk %d times in %d minutes" % [blocked[0], WATCH / 60.0])
	print("  %d people passed through, %d at once at most; somebody was looking round %d times" % [passed.size(), most, glances])
	_check(passed.size() >= 4 and most >= 3, "people pass through")
	_check(glances > 10, "people look round at each other")
	_check(stuck.is_empty(), "nobody gets stuck %s" % stuck)
	# They choose by chance, so two minutes can go by without a chat.
	for second in int(WATCH * 4.0):
		if tasks.has("sit") and tasks.has("lean") and tasks.has("chat"):
			break
		await _pause(1.0)
		for routine in _town.routines():
			if routine.task_name() != "":
				tasks.get_or_add(routine.task_name(), {})[routine.npc.name] = true
	for task: String in ["sit", "lean", "chat"]:
		_check(tasks.has(task), "somebody goes to \"%s\"" % task)
	_check(worst < 0.1, "they sit and lean where they should (%.2f m off at worst)" % worst)


## A crate is picked up at one stack and put down at the other.
## They may be off for a meal across the block first, so it gets a while.
func _check_haul() -> void:
	var routine := _town.routine_of("dunmore")
	routine.npc.forget_perch()
	routine._leave_spot()
	routine.likes = ["haul"]
	routine.wander_chance = 0.0
	routine._wait(0.1)
	var carried := false
	for i in 160:
		await _pause(1.0)
		if routine.npc.carried() == "crate":
			carried = true
		elif carried:
			break
	_check(carried and routine.npc.carried() == "" and routine._state != "walk", "a crate gets carried from one stack to the other")


## Two people fighting next to somebody: they get out of the way, watch, and
## go back to what they were doing.
func _check_fight() -> void:
	var routine: NpcRoutine = null
	for other in _town.routines():
		if other.is_free() and not other.npc.is_perched():
			routine = other
			break
	if routine == null:
		_check(false, "somebody's free to see a fight")
		return
	var thug := Thug.new()
	thug.add_to_group(GameMusic.ENEMY_GROUP)
	current_scene.add_child(thug)
	thug.set_physics_process(false)
	thug.set_process(false)
	thug.global_position = routine.npc.global_position + Vector3(1.5, 0.0, 0.0)
	thug._engaged = true
	var watched := false
	var clear := false
	for i in 12:
		await _pause(1.0)
		thug._engaged = true
		watched = watched or routine.npc.is_glancing()
		clear = clear or routine.npc.global_position.distance_to(thug.global_position) > CrowdSense.FIGHT_CLOSE
	_check(watched and clear, "they back off from a fight and watch it")
	thug.free()
	await _pause(8.0)
	_check(not routine.is_attending(), "and get on with things once it's over")


## Talking to someone on a bench: they stay put, and carry on after.
func _check_talk() -> void:
	var sat := await _somebody_sat()
	if sat == null:
		return
	var at := sat.npc.global_position
	sat.npc.in_conversation = true  # As the DialogueBox does it.
	sat.npc.talk_started.emit()
	await _pause(3.0)
	_check(sat.npc.is_perched() and sat.npc.global_position.distance_to(at) < 0.1, "someone sat down stays there to talk")
	sat.npc.in_conversation = false
	sat.npc.talk_ended.emit()
	await _pause(1.0)
	_check(sat._state != "" and not sat.npc.in_conversation, "and gets on with it after")


## Called over to see something.
func _check_called() -> void:
	var sat := await _somebody_sat()
	if sat == null:
		return
	sat.attend(Vector3(3.0, 0.0, 13.0), Vector3(0.0, 1.0, 13.0))
	for i in 75:  # The farthest bench is a 48 second walk.
		await _pause(1.0)
		if sat.has_joined():
			break
	_check(sat.has_joined() and not sat.npc.is_perched(), "someone sat down gets up to join a crowd")
	sat.dismiss()


func _check_curfew(clock: HiveClock) -> void:
	await _somebody_sat()
	clock.hour = HiveClock.CURFEW_START
	clock.curfew = true
	for i in 130:
		await _pause(1.0)
		if _town._homebodies.all(func(routine: NpcRoutine) -> bool: return routine._state in ["away", "asleep", "bed"]):
			break
	var out := _town._homebodies.filter(func(routine: NpcRoutine) -> bool: return not routine._state in ["away", "asleep", "bed"])
	_check(out.is_empty(), "everyone's home by curfew (%d still out)" % out.size())
	clock.hour = 8.0
	clock.curfew = false
	await _pause(90.0)
	var back := _town._homebodies.filter(func(routine: NpcRoutine) -> bool: return routine.npc.visible and not routine.npc.is_perched() or routine._state == "task")
	_check(back.size() >= _town._homebodies.size() * 0.8, "and out again in the morning (%d of %d)" % [back.size(), _town._homebodies.size()])


func _somebody_sat() -> NpcRoutine:
	for i in 200:
		for routine in _town.routines():
			if routine.npc.is_perched() and routine.npc._perch == "held":
				return routine
		await _pause(1.0)
	_check(false, "somebody sits down")
	return null


func _take_shots() -> void:
	var camera := Camera3D.new()
	current_scene.add_child(camera)
	camera.fov = 55.0
	camera.make_current()
	for layer in root.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).hide()
	for spot in _town._spots.duplicate():
		if not spot.get_meta("task") in ["sit", "lean", "haul"]:
			continue
		if _town.is_taken(spot):
			continue
		var who: NpcRoutine = null
		for routine in _town.routines():
			if routine.post == null and not routine.npc.anchored and not routine.npc.is_perched():
				who = routine
				break
		if who == null:
			for routine in _town.routines():
				if routine.npc.is_perched():
					routine.npc.forget_perch()
					who = routine
					break
		if who == null:
			continue
		who._leave_spot()
		_town._claims[spot] = who.npc
		who.npc.global_position = spot.global_position
		who.begin_at(spot)
		if spot.has_meta("perch"):
			var out: Vector3 = (spot.global_position - (spot.get_meta("perch") as Vector3)).normalized()
			camera.look_at_from_position(spot.global_position + out * 2.4 + out.cross(Vector3.UP) * 1.6 + Vector3.UP * 1.5, spot.global_position + Vector3.UP * 0.8)
		else:
			camera.look_at_from_position(spot.global_position + Vector3(0.6, 1.6, 3.2), spot.global_position + Vector3.UP * 0.8)
			await _pause(2.0)
		await _pause(0.7)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [_shots, spot.get_meta("task"), spot.get_index()], 0.9)


func _check(ok: bool, what: String) -> void:
	print("%s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failed += 1


func _pause(seconds: float) -> void:
	for i in int(seconds * 60.0):
		await physics_frame
