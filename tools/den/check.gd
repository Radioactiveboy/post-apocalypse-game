extends SceneTree
## Checks the Midnight (DrugDen) in the real game scene: Suda's trade, Glim
## and its comedown, saving Oren, robbing him, the still, a night on the
## mattress and Halo's wall. Exits with 1 if anything's wrong. With a real
## renderer it can save pictures too:
##
##     godot --headless --path . --script res://tools/den/check.gd
##     godot --path . --script res://tools/den/check.gd -- shots=/tmp/den-shots
##     (and again with --rendering-method gl_compatibility)
##
## "only=" picks one part, or the shots whose names start with it.

var _shots := ""
var _only := ""
var _failed := 0
var _player: Node3D
var _den: DrugDen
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
	for part: Array in [["trade", _check_trade], ["glim", _check_glim], ["save", _check_saving_him], ["rob", _check_robbing], ["still", _check_still], ["sleep", _check_sleep]]:
		if _only == "" or _only == part[0]:
			print("- ", part[0])
			await _new_game()
			await part[1].call()
	print("The Midnight: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _new_game() -> void:
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	_player = current_scene.get_node("Player")
	_den = DrugDen.find(self)
	_said.clear()
	_player.message.connect(func(text: String) -> void: _said.append(text))
	await _frames(10)


func _check_trade() -> void:
	_check(not _den.keeper.visible, "nobody's up while you're elsewhere")
	_check(ItemIcons.icons.has("glim"), "Glim has art")
	_check(Traders.buys("den", "medkit") and Traders.buys("den", "glim") and not Traders.buys("den", "scrap"), "Suda buys medicine, not scrap")
	_check(Traders.sell_price("den", "medkit") > Traders.sell_price("morami", "medkit"), "and pays better than Morami (%d to %d)" % [Traders.sell_price("den", "medkit"), Traders.sell_price("morami", "medkit")])
	_check(not Traders.buys("morami", "glim"), "who won't touch Glim")
	_talk_check("den_keeper")
	_talk_check("den_minder")
	_talk_check("den_dreamer")
	_talk_check("den_patient")
	_put(Vector3(0.8, 0.05, -2.6))
	await _seconds(1.0)
	_check(_den.keeper.visible and _den.has_point(_player.global_position), "they're there when you are")
	_check(DialogueState.has_flag("den_seen") and _player.journal.has("the_midnight"), "the journal notes the place")
	for reach: Array in [
		[Vector3(-3.0, 0.05, 1.3), _den.keeper], [Vector3(-3.55, 0.05, -2.2), _den.cot], [Vector3(-3.6, 0.05, 1.1), _den.mattress],
		[Vector3(-2.0, 0.05, -2.6), _den.cabinet], [Vector3(-1.5, 0.05, 3.0), _den.still], [Vector3(1.2, 0.05, 2.3), _den.dreamer], [Vector3(0.1, 0.05, -1.1), _den.minder],
	]:
		_put(reach[0])
		await _physics(15)
		var target: Node = _player.focus_target()
		_check(target != null and (target == reach[1] or target.get_parent() == reach[1]), "%s in reach (%s)" % [reach[1].name, target])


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


func _check_glim() -> void:
	var stats: SurvivalStats = _player.stats
	_put(Vector3(0.8, 0.05, -2.6))
	await _frames(5)
	_check(not DialogueState.has_flag("den_high"), "sober to start with")
	_den.dialogue_action("den_dose", _player)
	await _frames(3)
	_check(DialogueState.has_flag("den_high") and stats.boost_scale("hurt") < 1.0, "Glim dulls the pain, and Halo makes sense")
	var health := stats.health
	stats.add_boost("glim", Items.DEFS["glim"]["boost"])
	_check(stats.health <= health - 30.0, "two at once hurts (%.0f to %.0f)" % [health, stats.health])
	stats.health = 5.0
	stats.add_boost("glim", Items.DEFS["glim"]["boost"])
	_check(stats.health >= 1.0 and not stats.dead, "but doesn't kill")
	await _frames(3)
	_check(_said.any(func(t: String) -> bool: return t.contains("Too much")), "and says so")
	var kept := stats.save_state()
	stats.boosts["glim"]["left"] = 0.01
	var thirst := stats.thirst
	await _seconds(0.3)
	_check(not DialogueState.has_flag("den_high") and stats.boosts.has("glim_comedown"), "then you come down")
	_check(stats.boost_scale("wind") < 1.0 and stats.thirst < thirst - 5.0, "short of breath and thirsty")
	stats.load_state(kept)
	_check(stats.boosts.has("glim") and stats.boosts["glim"].has("after"), "a dose carries on after loading")
	# Halo's wall.
	_check(_den.hollow.prompt() == "", "nothing to see in the wall")
	DialogueState.set_flag("den_hollow")
	_put(Vector3(4.6, 0.05, 0.9))
	await _physics(15)
	_check(_player.focus_target() == _den.hollow, "till she's told you (%s)" % _player.focus_target())
	_den.hollow.searched = true
	await _frames(3)
	_check(not _den._brick.visible, "and the block comes out")


func _check_saving_him() -> void:
	_put(Vector3(-3.55, 0.05, -2.2))
	await _seconds(0.3)
	_check(_den.cabinet.locked, "the cabinet's locked")
	_player.inventory.add("medkit", 1)
	var karma: int = _player.karma.balance()
	var kits: int = _player.inventory.count("medkit")
	_den.cot.interact(_player)
	await _frames(2)
	_choose(1)
	_check(DialogueState.has_flag("den_saved") and _player.inventory.count("medkit") == kits - 1, "a kit brings him round")
	_check(not _player.input_locked, "and lets go of you")
	_check(_player.karma.balance() > karma, "it's a good deed")
	await _seconds(2.0)
	_check(_den.patient.recovered and _den.patient.has_node("TalkZone") and _den.patient.dialogue_id == "den_patient", "he gets up, and talks")
	_check(_den.patient.global_position.y < _den.global_position.y + 0.3, "with his feet on the floor")
	_check(_den.cot.prompt() == "", "nobody on the cot")
	DialogueState.set_flag("den_trusted")
	await _frames(3)
	_check(not _den.cabinet.locked, "Suda's key opens the cabinet")
	_den.provoke("skim")
	DialogueState.clear_flag("den_hostile")


func _check_robbing() -> void:
	_put(Vector3(-3.55, 0.05, -2.2))
	await _seconds(0.3)
	var kin: int = _player.inventory.count(Traders.KIN)
	_den.cot.interact(_player)
	await _frames(2)
	_choose(2)
	_check(_player.inventory.count(Traders.KIN) == kin + 11 and DialogueState.has_flag("den_robbed"), "his pockets are yours")
	_check(DialogueState.has_flag("den_hostile"), "and they saw")
	await _seconds(0.3)
	_check(_den.minder.is_engaged(), "Tetch comes for you")
	var health: float = _player.stats.health
	await _seconds(4.0)
	_check(_player.stats.health < health, "and lands one (%.0f to %.0f)" % [health, _player.stats.health])
	_player.stats.health = 100.0
	_put(Vector3(0.5, 0.05, -7.5))
	await _seconds(1.0)
	_check(not _den.minder.is_engaged(), "but not past the door")
	await _seconds(6.0)
	_check(_den.minder.global_position.distance_to(_den.minder.post) < 0.5, "he goes back to his fire (%.1f m off)" % _den.minder.global_position.distance_to(_den.minder.post))
	_put(Vector3(0.8, 0.05, -2.0))
	await _seconds(0.5)
	_check(_den.minder.is_engaged(), "till you come back")
	for i in 30:
		if _den.minder.is_beaten:
			break
		_den.minder.take_hit(12.0, _player, Vector3.RIGHT)
	await _seconds(0.3)
	_check(DialogueState.has_flag("den_beaten") and not DialogueState.has_flag("den_hostile") and not _den.minder.is_engaged(), "he gives up before it kills him")
	await _seconds(4.0)
	_check(_den.minder._crouched, "and cowers")
	DialogueState.clear_flag("den_beaten")
	DialogueState.set_flag("den_hostile")
	DialogueState.set_flag("den_skimmed")
	var clock := HiveClock.find(self)
	clock.sleep(fposmod(23.0 - clock.hour, 24.0))
	clock.sleep(8.0)
	_check(not DialogueState.has_flag("den_hostile") and not DialogueState.has_flag("den_skimmed"), "by morning it's forgotten")


func _check_still() -> void:
	_put(Vector3(-1.5, 0.05, 2.9))
	await _seconds(0.3)
	DialogueState.set_flag("den_trusted")
	_den.still.interact(_player)
	await _frames(2)
	_choose(1)
	_check(_player.inventory.count("glim") == 1 and DialogueState.has_flag("den_skimmed"), "a dose skimmed")
	_check(not DialogueState.has_flag("den_hostile"), "and a friend can get away with it")
	await _seconds(0.3)
	_den.still.interact(_player)
	await _frames(2)
	_choose(2)
	await _frames(3)
	_check(DialogueState.has_flag("den_smashed") and _den._broken.visible and not _den._whole.visible, "smashed")
	_check(DialogueState.has_flag("den_high") and _den.still.prompt() == "", "you breathe it in, and there's no still left to use")
	_check(_den.minder.is_engaged(), "Tetch takes it badly")
	_put(Vector3(0.5, 0.05, -34.0))
	await _seconds(0.5)
	_check(DialogueState.has_flag("den_gone") and _den.keeper == null, "they're gone when you're out of sight")
	_put(Vector3(-3.6, 0.05, 1.1))
	await _seconds(0.5)
	_check(_den.mattress.prompt() != "" and _den.cot.prompt() == "" and not _den.cabinet.locked, "the room's yours")


func _check_sleep() -> void:
	_put(Vector3(-3.6, 0.05, 1.1))
	await _seconds(0.3)
	_check(DenSleep.stolen(0, 1.0) == 0 and DenSleep.stolen(40, 1.0) == 16 and DenSleep.stolen(1000, 1.0) == DenSleep.ROB_MOST, "what they'd take adds up")
	_player.stats.health = 40.0
	_player.inventory.add(Traders.KIN, 40)
	var kin: int = _player.inventory.count(Traders.KIN)
	var clock := HiveClock.find(self)
	var hour := clock.hour
	DialogueState.set_flag("den_trusted")
	_den.mattress.interact(_player)
	await _frames(2)
	_choose(0)
	await _frames(2)
	_check(PodSleep.asleep and _player.input_locked, "asleep")
	await _seconds(9.0)
	_check(not PodSleep.asleep and not _player.input_locked, "and up again")
	_check(absf(fposmod(clock.hour - hour, 24.0) - 4.0) < 0.4, "four hours on")
	_check(_player.stats.health > 60.0 and _player.stats.health < 70.0, "half mended (%.0f)" % _player.stats.health)
	_check(_player.inventory.count(Traders.KIN) == kin, "pockets untouched, with a friend about")


## Picks an option in the open ChoiceMenu.
func _choose(index: int) -> void:
	(get_first_node_in_group(ChoiceMenu.GROUP) as ChoiceMenu).call("_choose", index)


# --- Pictures ------------------------------------------------------------------------

func _take_shots() -> void:
	for tracker: Node in current_scene.find_children("*", "QuestTracker", true, false):
		(tracker as CanvasLayer).visible = false
	_camera = Camera3D.new()
	_camera.fov = 68.0
	current_scene.add_child(_camera)
	_camera.make_current()
	_put(Vector3(2.6, 0.05, 0.6))
	await _seconds(1.5)
	(_player.get_node("Model") as Node3D).visible = false
	for shot: Array in [
		["01-room", Vector3(2.4, 1.75, -3.3), Vector3(-3.4, 1.0, 1.6)],
		["02-still", Vector3(-1.3, 1.65, 1.35), Vector3(-3.2, 1.05, 3.6)],
		["03-cot", Vector3(-3.0, 1.75, -1.7), Vector3(-4.9, 0.55, -2.9)],
		["04-sofa", Vector3(-0.7, 1.55, 1.0), Vector3(1.1, 0.75, 3.6)],
		["05-tetch", Vector3(0.9, 1.4, -1.6), Vector3(-1.2, 0.6, 0.2)],
		["06-cabinet", Vector3(-1.2, 1.65, -1.3), Vector3(-2.2, 1.0, -3.8)],
		["07-mattress", Vector3(-2.8, 1.7, 0.2), Vector3(-5.2, 0.8, 1.3)],
		["08-from-lane", Vector3(3.4, 1.75, 3.6), Vector3(-2.4, 1.1, -1.4)],
		["16-writing", Vector3(1.4, 1.7, -1.6), Vector3(3.1, 1.7, -4.0)],
		["17-name", Vector3(-1.9, 1.9, -0.5), Vector3(-5.5, 2.6, 0.5)],
		["18-rule", Vector3(0.3, 1.6, 1.4), Vector3(-1.1, 1.75, 4.0)],
		["15-suda", Vector3(-1.75, 1.6, 3.0), Vector3(-3.0, 1.35, 2.5)],
		["09-door", Vector3(1.4, 1.7, -7.0), Vector3(-0.7, 1.6, -4.6)],
		["10-east", Vector3(1.6, 1.7, -0.3), Vector3(5.4, 0.8, 0.0)],
	]:
		if _wanted(shot[0]):
			await _look(shot[0], shot[1], shot[2])
	if _wanted("11-high"):
		_den.dialogue_action("den_dose", _player)
		await _seconds(4.0)
		await _look("11-high", Vector3(2.4, 1.75, -3.3), Vector3(-3.4, 1.0, 1.6))
		_player.stats.boosts.clear()
		await _seconds(4.0)
	if _wanted("12-oren-up"):
		_den.patient.bring_round()
		await _seconds(3.0)
		await _look("12-oren-up", Vector3(-1.8, 1.65, -0.8), Vector3(-3.8, 1.1, -2.2))
	if _wanted("13-hollow"):
		DialogueState.set_flag("den_hollow")
		await _look("13-hollow", Vector3(3.6, 1.6, 0.2), Vector3(5.5, 1.0, 0.9))
	if _wanted("14-smashed"):
		_den.smash(_player)
		_player.stats.boosts.clear()
		await _look("14-smashed", Vector3(-1.3, 1.65, 1.35), Vector3(-3.2, 0.9, 3.4))


func _wanted(shot: String) -> bool:
	return _only == "" or Array(_only.split(",")).any(func(start: String) -> bool: return shot.begins_with(start))


func _look(shot: String, from: Vector3, at: Vector3) -> void:
	_camera.look_at_from_position(_den.to_global(from), _den.to_global(at))
	await _frames(8)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_shots.path_join(shot + ".png"))
	print("saved ", shot)


# --- Helpers -------------------------------------------------------------------------

## Stands the player at a point in the den's space.
func _put(at: Vector3) -> void:
	_player.global_position = _den.to_global(at)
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
