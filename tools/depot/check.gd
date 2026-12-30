extends SceneTree
## Checks Ration Depot 7 (RationDepot) in the real game scene: everyone's
## there and has something to say, the pot, what's behind the counter, the
## curfew shutter and a townsperson bringing food. Exits with 1 if anything's
## wrong. With a real renderer it can save pictures too:
##
##     godot --headless --path . --script res://tools/depot/check.gd
##     godot --path . --script res://tools/depot/check.gd -- shots=/tmp/depot-shots
##     (and again with --rendering-method gl_compatibility)
##
## "only=" picks one part, or the shots whose names start with it.

var _shots := ""
var _only := ""
var _failed := 0
var _player: Node3D
var _depot: RationDepot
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
		root.disable_3d = true
		await _new_game()
		await _take_shots()
		quit(0)
		return
	for part: Array in [["people", _check_people], ["pot", _check_pot], ["hours", _check_hours], ["visitor", _check_visitor]]:
		if _only == "" or _only == part[0]:
			print("- ", part[0])
			await _new_game()
			await part[1].call()
	print("Ration Depot 7: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _new_game() -> void:
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	_player = current_scene.get_node("Player")
	_depot = RationDepot.find(self)
	_said.clear()
	_player.message.connect(func(text: String) -> void: _said.append(text))
	await _frames(10)


func _check_people() -> void:
	_check(not _depot.fumi.visible, "nobody's up while you're elsewhere")
	for id: String in ["depot_fumi", "depot_toku", "depot_dorrin", "depot_mame"]:
		_talk_check(id)
	_put(Vector3(-0.8, 0.05, 1.2))
	await _seconds(1.0)
	_check(_depot.fumi.visible and _depot.has_point(_player.global_position), "they're there when you are")
	_check(DialogueState.has_flag("depot_seen") and _player.journal.has("ration_depot"), "the journal notes the place")
	for reach: Array in [
		[Vector3(2.75, 0.05, 4.75), _depot.fumi], [Vector3(-0.3, 0.05, 4.7), _depot.toku], [Vector3(0.3, 0.05, 1.1), _depot.dorrin],
		[Vector3(-1.3, 0.05, 2.7), _depot.mame], [Vector3(1.75, 0.05, 1.5), _depot.pot], [Vector3(2.7, 0.05, 6.6), _depot.forgotten],
	]:
		_put(reach[0])
		await _physics(15)
		var target: Node = _player.focus_target()
		_check(target != null and (target == reach[1] or target.get_parent() == reach[1]), "%s in reach (%s)" % [reach[1].name, target])
	# In at the door, past the beds and round behind the hatches.
	var way: Array[Vector3] = [Vector3(-0.8, 0.05, -1.0), Vector3(-0.8, 0.05, 1.2), Vector3(-2.0, 0.05, 2.4), Vector3(-2.0, 0.05, 4.8), Vector3(-2.0, 0.05, 6.7), Vector3(2.6, 0.05, 6.7)]
	var body := _player as CharacterBody3D
	for i in way.size() - 1:
		var from := _depot.global_transform * Transform3D(Basis.IDENTITY, way[i])
		_check(not body.test_move(from, _depot.global_basis * (way[i + 1] - way[i])), "clear from %s to %s" % [way[i], way[i + 1]])


## Every line goes somewhere that exists.
func _talk_check(id: String) -> void:
	var talk := DialogueLibrary.get_conversation(id)
	var lost: Array[String] = []
	for key: String in talk:
		if key == "openings":
			for opening: Dictionary in talk[key]:
				if not talk.has(opening["next"]):
					lost.append(opening["next"])
			continue
		var node: Dictionary = talk[key]
		for next: String in [node.get("next", ""), node.get("choices_from", "")]:
			if next != "" and not talk.has(next):
				lost.append(next)
		for choice: Dictionary in node.get("choices", []):
			if choice.has("next") and not talk.has(choice["next"]):
				lost.append(choice["next"])
	_check(talk.size() > 3 and lost.is_empty(), "%s hangs together %s" % [id, lost])


func _check_pot() -> void:
	_put(Vector3(1.75, 0.05, 1.5))
	await _seconds(0.3)
	for id in RationDepot.FOODS:
		_player.inventory.remove(id, _player.inventory.count(id))
	_depot.pot.interact(_player)
	await _frames(2)
	_choose(0)
	_check(not DialogueState.has_flag("depot_fed"), "nothing to put in, nothing goes in")
	var stats: SurvivalStats = _player.stats
	stats.hunger = 20.0
	_choose(1)
	await _frames(2)
	_check(stats.hunger > 45.0 and DialogueState.has_flag("depot_ate") and not _player.input_locked, "a bowl anyway (hunger %.0f)" % stats.hunger)
	_player.inventory.add("canned_food", 2)
	var karma: int = _player.karma.balance()
	_depot.pot.interact(_player)
	await _frames(2)
	_choose(0)
	await _frames(2)
	_check(DialogueState.has_flag("depot_fed") and _player.inventory.count("canned_food") == 1 and _player.karma.balance() > karma, "a tin goes in, and it's a good deed")
	_depot.pot.interact(_player)
	await _frames(2)
	_choose(0)
	_choose(1)
	_check(_player.inventory.count("canned_food") == 1 and stats.hunger < 60.0, "once a day, both of them")
	_choose(3)
	await _frames(2)
	_check(not _player.input_locked, "and it lets go of you")
	var clock := HiveClock.find(self)
	clock.sleep(fposmod(23.0 - clock.hour, 24.0))
	clock.sleep(8.0)
	_check(not DialogueState.has_flag("depot_fed") and not DialogueState.has_flag("depot_ate") and DialogueState.has_flag("depot_giver"), "a new pot in the morning")


func _check_hours() -> void:
	var clock := HiveClock.find(self)
	_put(Vector3(-0.8, 0.05, -4.0))
	clock.sleep(fposmod(12.0 - clock.hour, 24.0))
	await _seconds(2.5)
	_check(_depot.hours.is_open, "open at noon")
	_put(Vector3(-0.8, 0.05, 2.0))
	clock.sleep(fposmod(23.0 - clock.hour, 24.0))
	await _seconds(2.5)
	_check(_depot.hours.is_open and _said.any(func(t: String) -> bool: return t.contains("Curfew, love")), "at curfew they ask you out first")
	_put(Vector3(-0.8, 0.05, -4.0))
	await _seconds(3.0)
	_check(not _depot.hours.is_open, "and then it's down")
	_check((_player as CharacterBody3D).test_move(_player.global_transform, _depot.global_basis * Vector3(0.0, 0.0, 5.0)), "all the way")
	# Loading a game in there at night mustn't lock you in.
	_put(Vector3(-0.8, 0.05, 2.0))
	_depot.hours._set_open(false, false)
	await _seconds(1.0)
	_check(_depot.hours.is_open, "it won't shut on you")
	_put(Vector3(-0.8, 0.05, -4.0))
	await _seconds(3.0)
	_check(not _depot.hours.is_open, "but does once you're out")


func _check_visitor() -> void:
	var town := current_scene.find_children("*", "Townsfolk", true, false)[0] as Townsfolk
	var clock := HiveClock.find(self)
	clock.sleep(fposmod(12.0 - clock.hour, 24.0))
	_put(Vector3(3.2, 0.05, -6.0))
	await _seconds(2.0)
	_check(NpcErrands.is_open(self, "feed_pot"), "townsfolk can drop in")
	var pip := town.person("pip")
	for routine in town._routines:
		if routine.npc == pip:
			routine.day = NpcDay.new([{"at": 11.9, "do": "feed_pot"}])
			# Whatever he's at, that's enough. (He walks from there: he may be sat down.)
			routine._timer = minf(routine._timer, 1.0)
	await _until(func() -> bool: return _depot.has_point(pip.global_position) and pip.global_position.distance_to(_depot.pot.global_position) < 2.0, 90)
	_check(_depot.has_point(pip.global_position), "Pip brings something for the pot (%s)" % _depot.to_local(pip.global_position))
	await _until(func() -> bool: return not _depot.has_point(pip.global_position), 60)
	_check(not _depot.has_point(pip.global_position), "and gets on with the day (%s)" % _depot.to_local(pip.global_position))


func _until(done: Callable, seconds: int) -> void:
	for i in seconds * 2:
		if done.call():
			return
		await _seconds(0.5)


## Picks an option in the open ChoiceMenu.
func _choose(index: int) -> void:
	(get_first_node_in_group(ChoiceMenu.GROUP) as ChoiceMenu).call("_choose", index)


# --- Pictures ------------------------------------------------------------------------

func _take_shots() -> void:
	for tracker: Node in current_scene.find_children("*", "QuestTracker", true, false):
		(tracker as CanvasLayer).visible = false
	for hud: Node in current_scene.find_children("*", "Hud", true, false):
		(hud as CanvasLayer).visible = false
	_camera = Camera3D.new()
	_camera.fov = 68.0
	current_scene.add_child(_camera)
	_camera.make_current()
	_put(Vector3(-2.2, 0.05, 6.9))
	await _seconds(1.5)
	(_player.get_node("Model") as Node3D).visible = false
	for shot: Array in [
		["01-front", Vector3(-1.2, 1.7, -8.2), Vector3(0.0, 3.3, 0.0)],
		["02-door", Vector3(-1.6, 1.7, -3.2), Vector3(0.3, 2.0, 4.0)],
		["03-hall", Vector3(-1.7, 1.75, 0.8), Vector3(1.6, 1.9, 5.6)],
		["04-fire", Vector3(0.5, 1.6, 0.85), Vector3(2.4, 1.1, 4.0)],
		["05-racks", Vector3(2.6, 1.8, 1.2), Vector3(-3.2, 2.2, 3.6)],
		["06-hatches", Vector3(-0.6, 1.7, 2.2), Vector3(1.4, 2.4, 6.0)],
		["07-wall", Vector3(-0.9, 1.7, 3.2), Vector3(4.0, 1.7, 2.7)],
		["08-behind", Vector3(-1.9, 1.75, 5.9), Vector3(2.6, 1.6, 7.6)],
		["09-out", Vector3(-0.2, 1.8, 5.1), Vector3(-0.6, 1.5, -2.0)],
		["10-hatch-street", Vector3(2.0, 1.65, -2.4), Vector3(3.0, 1.9, 0.0)],
		["11-toku", Vector3(-0.5, 1.5, 4.1), Vector3(0.8, 1.05, 4.7)],
		["12-mame", Vector3(-1.2, 1.3, 2.3), Vector3(-1.5, 0.75, 4.0)],
		["13-shrine", Vector3(2.5, 1.8, 3.9), Vector3(4.0, 2.0, 4.4)],
		["14-back", Vector3(-1.4, 1.75, 5.7), Vector3(-3.0, 1.2, 8.4)],
		["15-up", Vector3(-2.3, 1.7, 1.0), Vector3(2.0, 4.6, 5.0)],
	]:
		if _wanted(shot[0]):
			await _look(shot[0], shot[1], shot[2])


func _wanted(shot: String) -> bool:
	return _only == "" or Array(_only.split(",")).any(func(start: String) -> bool: return shot.begins_with(start))


func _look(shot: String, from: Vector3, at: Vector3) -> void:
	_camera.look_at_from_position(_depot.to_global(from), _depot.to_global(at))
	await _frames(8)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_shots.path_join(shot + ".png"))
	print("saved ", shot)


# --- Helpers -------------------------------------------------------------------------

## Stands the player at a point in the depot's space.
func _put(at: Vector3) -> void:
	_player.global_position = _depot.to_global(at)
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
