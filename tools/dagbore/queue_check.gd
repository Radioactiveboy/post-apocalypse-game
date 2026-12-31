extends SceneTree
## Checks that the people queueing at the Dagbore Employment Centre go home at
## curfew and are back in the same places in the morning, on foot and when the
## clock jumps (sleeping, loading). Exits with 1 if anything's wrong.
##
##     godot --headless --fixed-fps 60 --path . --script res://tools/dagbore/queue_check.gd

const SLOT := "slot_5"

var _failed := 0
var _clock: HiveClock
var _town: Townsfolk
var _queue: Array[NpcRoutine] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveGame.prepare_new()
	await _start()
	_check(_queue.size() == 3 and _all_there(), "three in the queue at 17:00")
	for routine in _queue:
		_check(not routine.npc.anchored and routine.npc.is_on_floor(), "%s is stood on the floor" % routine.npc.display_name)
	# On foot. (The clock goes on in steps too small to be a jump.)
	while _clock.hour < 21.6:
		_clock.advance(0.35)
		await _pause(1.02)
	_check(_queue.any(func(r: NpcRoutine) -> bool: return r.npc.visible), "nobody's just vanished at the warning")
	await _until(func() -> bool: return _queue.all(func(r: NpcRoutine) -> bool: return r._state == "away"), "they walk home", 120.0)
	for routine in _queue:
		_check(routine.npc.global_position.distance_to(_town.nearest_door(routine.npc.global_position)) < 1.5, "%s got to a way out" % routine.npc.display_name)
	_check(_town.person("thrale").visible, "the clerk's still there")
	while _clock.hour > 20.0 or _clock.hour < 6.0:
		_clock.advance(0.35)
		await _pause(1.02)
	await _until(_all_there, "and walk back in the morning", 180.0)
	await _pause(1.0)
	_check(_queue.all(_faces_the_desk), "facing the desks")
	# Jumps.
	_clock.sleep(14.0 + 7.0 - (_clock.hour - 2.0))
	await _pause(1.5)
	_check(_clock.curfew and _queue.all(func(r: NpcRoutine) -> bool: return not r.npc.visible), "sleep till %s and they've gone" % HiveClock.format(_clock.hour))
	_check(SaveGame.save(self, SLOT) == "", "you can save")
	SaveGame.prepare(SLOT)
	await _start(false)
	await _pause(1.5)
	_check(_clock.curfew and _queue.all(func(r: NpcRoutine) -> bool: return not r.npc.visible), "loaded at %s, nobody's queueing" % HiveClock.format(_clock.hour))
	_clock.sleep(8.0)
	# (Too soon for anybody to have walked it.)
	await _until(_all_there, "sleep till %s and they're back" % HiveClock.format(_clock.hour), 4.0)
	print("Queue: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _start(_new := true) -> void:
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	current_scene.get_node("Megablock/AtriumEvents").set_process(false)
	(current_scene.get_node("PodRaid") as PodRaid).set("_hour", 99.0)
	_clock = HiveClock.find(self)
	_clock.set_process(false)
	await _pause(2.0)
	_town = current_scene.find_children("*", "Townsfolk", true, false)[0]
	_queue.assign(_town.routines().filter(func(r: NpcRoutine) -> bool: return r.commutes()))


func _all_there() -> bool:
	return _queue.all(func(r: NpcRoutine) -> bool: return r.npc.visible and r._state == "task" and r._is_at_post())


func _faces_the_desk(routine: NpcRoutine) -> bool:
	var to: Vector3 = (routine.post.get_meta("face") as Vector3) - routine.npc.global_position
	to.y = 0.0
	return (-routine.npc.model.global_basis.z).dot(to.normalized()) > 0.8


func _pause(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		await physics_frame


func _until(done: Callable, what: String, limit: float) -> void:
	var left := limit
	while left > 0.0 and not done.call():
		await _pause(0.1)
		left -= 0.1
	_check(done.call(), "%s (%.0f s)" % [what, limit - left])
	if not done.call():
		for r in _queue:
			print("       ", r.npc.display_name, " ", r._state, " ", r.npc.global_position, " post ", r.post.global_position)


func _check(ok: bool, what: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failed += 1
