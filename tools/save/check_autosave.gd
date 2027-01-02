extends SceneTree
## Checks when the game saves by itself (AutoSave) and what dying goes back to.
## Exits with 1 if anything's wrong. Puts back any saves it writes over.
##
##     godot --headless --path . --script res://tools/save/check_autosave.gd --fixed-fps 20

const MANUAL := "slot_5"
## Longer than AutoSave takes to save once it's been asked (s).
const A_WHILE := AutoSave.DELAY + AutoSave.RETRY + 1.0

var _failed := 0
## What was in the slots this uses, by slot.
var _kept := {}
var _main: Node
var _player: CharacterBody3D
var _loader: AreaLoader
var _saver: AutoSave


func _initialize() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = Vector2i(1280, 720)
	_run.call_deferred()


func _run() -> void:
	for slot: String in SaveGame.OWN_SLOTS + [MANUAL]:
		if FileAccess.file_exists(SaveGame.path_of(slot)):
			_kept[slot] = FileAccess.get_file_as_bytes(SaveGame.path_of(slot))
		SaveGame.delete(slot)
	await _check_all()
	for slot: String in SaveGame.OWN_SLOTS + [MANUAL]:
		SaveGame.delete(slot)
		if _kept.has(slot):
			var file := FileAccess.open(SaveGame.path_of(slot), FileAccess.WRITE)
			file.store_buffer(_kept[slot])
			file.close()
	print("Autosave: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _check_all() -> void:
	SaveGame.prepare_new()
	await _start()
	await _wait(A_WHILE)  # The first quest starting.

	# Milestones.
	_mark()
	await _go(FloorThree.AREA)
	_check(await _autosaved(), "getting to Floor 3 autosaves")
	_mark()
	await _go(FloorFour.AREA)
	_check(await _autosaved(), "getting to Floor 4 autosaves")
	_mark()
	_player.get("quests").set_stage("night_shift", "done")
	_check(await _autosaved(), "handing a quest in autosaves")

	# Everything else leaves it where it was.
	_mark()
	var inventory := _player.get("inventory") as Inventory
	inventory.add(Traders.KIN, 50)
	_check(not await _autosaved(), "Kin changing hands doesn't")
	_saver._left_in = 0.0
	_check(not await _autosaved(), "nor does playing on")
	_check(_time(SaveGame.LEFT_SLOT) > 0.0, "but it keeps your place")
	SaveGame.delete(SaveGame.LEFT_SLOT)
	AutoSave.save_now(self)
	_check(not await _autosaved() and _time(SaveGame.LEFT_SLOT) > 0.0, "quitting keeps your place, and leaves the autosave be")
	_check(SaveGame.latest_slot() == SaveGame.LEFT_SLOT, "Continue picks up where you left off")
	_check(SaveGame.latest_of_run() == SaveGame.AUTO_SLOT, "and dying goes back to the autosave")

	# Carrying on from there, and dying.
	await _load(SaveGame.LEFT_SLOT)
	_check(_loader.current == FloorFour.AREA and _kin() >= 50, "carries on where they left off")
	_check(not await _autosaved(), "loading a save on Floor 4 doesn't autosave")
	await _die_and_load()
	_check(_loader.current == FloorFour.AREA and _player.get("quests").is_complete("night_shift") and _kin() < 50, "dying goes back to handing the quest in")

	# A milestone reached in the fight that kills you isn't saved after it.
	_mark()
	AutoSave.request(self)
	(_player.get("stats") as SurvivalStats).damage(1000.0)
	_player.call("_respawn")
	_check(not await _autosaved(), "dying and starting again with nothing doesn't autosave")
	_check(_loader.current == "megablock", "though they're back at the gate")

	# Falling off a floor, till AreaLoader catches them and puts them at the gate.
	await _go(FloorThree.AREA)
	_check(await _autosaved(), "getting back up to Floor 3 autosaves")
	_mark()
	var left := _time(SaveGame.LEFT_SLOT)
	_player.global_position = Vector3(300.0, 0.0, 300.0)  # Nothing under it.
	AutoSave.request(self)
	var fell_for := 0.0
	while _player.global_position.y <= 0.0 and _player.global_position.x > 200.0 and fell_for < 20.0:
		if _saver._in_air >= AutoSave.FALLING:
			AutoSave.save_now(self)
		await process_frame
		fell_for += _player.get_process_delta_time()
	_check(fell_for > AutoSave.DELAY and _time(SaveGame.AUTO_SLOT) == _marked, "falling out of the world doesn't autosave (%.1f s of it)" % fell_for)
	_check(fell_for > AutoSave.FALLING and _time(SaveGame.LEFT_SLOT) == left, "nor keep your place half way down")
	_saver._due_in = -1.0  # What was asked for above could be saved now.
	_check(_loader.current == "megablock" and not await _autosaved(), "being put back at the gate isn't a milestone either")

	# An older save of their own: dying goes back to that, not to an autosave
	# from what they've thrown away by loading it.
	await _load(SaveGame.AUTO_SLOT)
	_check(SaveGame.save(self, MANUAL) == "" and SaveGame.latest_of_run() == MANUAL, "dying goes back to a save of your own, if that's the last")
	await _go(FloorFour.AREA)
	_check(await _autosaved() and SaveGame.latest_of_run() == SaveGame.AUTO_SLOT, "or to an autosave since")
	await _load(MANUAL)
	_check(SaveGame.latest_of_run() == MANUAL, "or to the save you loaded")
	await _die_and_load()
	_check(_loader.current == FloorThree.AREA, "and does")
	AutoSave.save_now(self)
	await _load(SaveGame.LEFT_SLOT)
	_check(SaveGame.latest_of_run() == MANUAL, "and still would after quitting and carrying on")

	# A shop's no milestone.
	_loader.leave()
	await _arrived()
	_check(await _autosaved(), "getting back down to the ground floor autosaves")
	_mark()
	await _go(Laundrette.AREA)
	_check(not await _autosaved(), "going into the laundrette doesn't")

	# A new run keeps the last one's.
	AutoSave.save_now(self)
	var run := SaveGame.run_id
	SaveGame.prepare_new()
	await _start()
	_check(SaveGame.latest_of_run() == "", "a new run has no save to go back to")
	await _wait(A_WHILE)
	AutoSave.save_now(self)
	for slot: String in [SaveGame.OLD_AUTO_SLOT, SaveGame.OLD_LEFT_SLOT]:
		_check(int(SaveGame.summary(slot).get("run", 0)) == run, "a new run leaves the last run's %s" % slot)


func _die_and_load() -> void:
	for screen in _main.find_children("*", "Control", true, false):
		if screen is DeathScreen:
			screen._prompt.hide()  # Headless, there are no key names to draw.
	(_player.get("stats") as SurvivalStats).damage(1000.0)
	_player.call("_load_last_save")
	await _settle()


func _load(slot: String) -> void:
	_check(SaveGame.prepare(slot) == "", "reads %s" % slot)
	await _start()


func _start() -> void:
	change_scene_to_file(SaveGame.GAME_SCENE)
	await _settle()


func _settle() -> void:
	await scene_changed
	_main = current_scene
	_player = _main.get_node("Player")
	_loader = _main.get_node("AreaLoader")
	_saver = _main.get_node("AutoSave")
	for i in 10:
		await process_frame
	while _main.has_node("SaveRestorer"):
		await process_frame
	await _arrived()
	# Nobody to pick a fight, which would hold saving up.
	for enemy in get_nodes_in_group(GameMusic.ENEMY_GROUP):
		enemy.process_mode = Node.PROCESS_MODE_DISABLED
	_mark()


func _go(area: String) -> void:
	_loader.travel(area)
	await _arrived()
	for enemy in get_nodes_in_group(GameMusic.ENEMY_GROUP):
		enemy.process_mode = Node.PROCESS_MODE_DISABLED


func _arrived() -> void:
	while _loader.is_busy():
		await process_frame


## Forgets any autosave so far, by its time.
var _marked := 0.0
func _mark() -> void:
	_marked = _time(SaveGame.AUTO_SLOT)


## Whether there's been an autosave since _mark(), given time for one.
func _autosaved() -> bool:
	await _wait(A_WHILE)
	return _time(SaveGame.AUTO_SLOT) > _marked


func _time(slot: String) -> float:
	return float(SaveGame.summary(slot).get("time", 0.0))


func _kin() -> int:
	return (_player.get("inventory") as Inventory).count(Traders.KIN)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failed += 1
