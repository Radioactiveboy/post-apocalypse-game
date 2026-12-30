extends SceneTree
## Checks the Tengoku pachinko parlour in the real game scene: the books, the
## counter, a go on a machine, the hatch round the back, curfew, a power cut
## and the morning after. Exits with 1 if anything's wrong. With a real
## renderer it can save pictures too:
##
##     godot --headless --path . --script res://tools/pachinko/check.gd
##     godot --path . --script res://tools/pachinko/check.gd -- shots=/tmp/tengoku-shots [only=03]
##     (and again with --rendering-method gl_compatibility)

const NIGHT := 5.5
const MORNING := 8.5

var _shots := ""
var _only := ""
var _failed := 0
var _player: Node3D
var _parlour: TengokuParlour
var _clock: HiveClock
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
	await _new_game()
	if _shots != "":
		await _take_shots()
		quit(0)
		return
	for part: Array in [["place", _check_place], ["counter", _check_counter], ["machine", _check_machine], ["minder", _check_minder], ["hatch", _check_hatch], ["night", _check_night]]:
		if _only == "" or _only == part[0]:
			print("- ", part[0])
			await part[1].call()
	print("Tengoku: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _new_game() -> void:
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	_player = current_scene.get_node("Player")
	_clock = HiveClock.find(self)
	_parlour = TengokuParlour.find(self)
	_player.message.connect(func(text: String) -> void: _said.append(text))
	await _frames(10)


func _banri() -> Npc:
	for npc: Node in current_scene.find_children("*", "", true, false):
		if npc is Npc and (npc as Npc).npc_id == "banri":
			return npc
	return null


func _check_place() -> void:
	_check(_parlour != null and _parlour.machines.size() == TengokuParlour.playable_numbers().size(), "%d machines free" % _parlour.machines.size())
	_check(Tengoku.balls() == 0 and Tengoku.day() == 0, "a new run starts with no balls")
	var banri := _banri()
	_check(banri != null and _parlour.to_local(banri.global_position).z > ParlourBack.COUNTER_Z, "Banri's behind his counter")
	_put(Vector3(ParlourBack.BANRI.x, 0.05, 5.6), PI)
	await _physics(20)
	_check(_player.focus_target() != null and _player.focus_target().get_parent() == banri, "you can talk to him (%s)" % _player.focus_target())
	for id: String in ["pachinko_manager", "pachinko_hachi", "pachinko_teague", "pachinko_clerk"]:
		var talk := DialogueLibrary.get_conversation(id)
		_check(not talk.is_empty(), "%s has something to say" % id)
		for node: Dictionary in talk.values():
			for choice: Dictionary in node.get("choices", []):
				_check(talk.has(choice["next"]) if choice.has("next") else choice.has("do"), "\"%s\" goes somewhere" % choice["text"])
	_check(not DialogueLibrary.get_conversation("cook").is_empty(), "and so has everyone else")
	_check(NpcErrands.is_open(self, "pachinko"), "townsfolk can have a go")
	for punter in _parlour.punters:
		_check(punter.visible != punter.night_only, "%s is %s" % [punter.display_name, "in" if punter.visible else "out till curfew"])


func _check_counter() -> void:
	var bag: Inventory = _player.inventory
	bag.add(Tengoku.KIN, 40)
	_parlour.dialogue_action("tengoku_counter", _player)
	await _frames(3)
	var counter := _screen("PrizeCounter")
	_check(counter != null and _player.input_locked, "the prize counter opens")
	var kin := bag.count(Tengoku.KIN)
	counter.call("buy")
	_check(Tengoku.balls() == Tengoku.TRAY_BALLS and bag.count(Tengoku.KIN) == kin - Tengoku.TRAY_KIN, "a tray's %d balls for %d Kin" % [Tengoku.TRAY_BALLS, Tengoku.TRAY_KIN])
	_check(Tengoku.claim(8, bag) == "short", "not enough for the gold plaque")
	Tengoku.add_balls(1200)
	_check(Tengoku.claim(8, bag) == "" and Tengoku.claim(7, bag) == "" and Tengoku.balls() == 100, "balls buy plaques")
	counter.call("close")
	await _seconds(0.6)
	_check(not _player.input_locked, "and it closes")


func _check_machine() -> void:
	Tengoku.state["balls"] = 60
	var machine: PachinkoMachine = _parlour.machines[1]
	_put(machine.transform * Vector3(0.0, 0.05, 1.0), machine.rotation.y)
	await _physics(20)
	_check(_player.focus_target() == machine, "a machine's in reach (%s)" % _player.focus_target())
	machine.interact(_player)
	await _frames(3)
	var screen := _screen("PachinkoScreen")
	_check(screen != null and _player.input_locked, "it opens")
	screen.call("_set_power", 0.4)
	screen.call("_toggle_wedge")
	var before := Tengoku.balls()
	await _seconds(6.0)
	_check(Tengoku.balls() != before, "a coin in the dial keeps the balls going (%d to %d)" % [before, Tengoku.balls()])
	screen.call("close")
	await _seconds(0.6)
	_check(not _player.input_locked, "you can get up")
	Tengoku.count(machine.number, Tengoku.FULL + 200)
	_check(machine.is_done() and machine.prompt_info()["tag"] == "SHUT TILL MORNING", "one that's paid out is shut")
	_clock.advance(MORNING + NIGHT)
	await _seconds(0.5)
	Tengoku.new_day()
	_check(not machine.is_done(), "till morning")


## The Kings' man on the step.
func _check_minder() -> void:
	# In Bench's half of the day (TengokuMinder.HOURS), whatever's gone before.
	_clock.advance(fposmod(15.0 - _clock.hour, 24.0))
	await _seconds(0.6)
	var minder := _parlour.minder
	_check(minder != null and minder.is_in_group("tengoku_minder") and minder.display_name == "Bench", "there's a King on the step, and it's Bench")
	_put(TengokuMinder.POST + Vector3(-0.2, 0.05, -1.4), PI)
	await _physics(20)
	_check(_player.focus_target() != null and _player.focus_target().get_parent() == minder, "you can talk to him (%s)" % _player.focus_target())
	for id: String in ["pachinko_minder", "pachinko_manager"]:
		var talk: Dictionary = DialogueLibrary.get_conversation(id)
		var lost: Array[String] = []
		for choice: Dictionary in (talk["menu"] as Dictionary)["choices"]:
			if choice.has("next") and not talk.has(choice["next"]):
				lost.append(choice["next"])
		_check(lost.is_empty(), "%s has an answer to everything %s" % [id, lost])
	# A shot out on the concourse is nobody's business. One indoors is his.
	_put(Vector3(-1.8, 0.05, 3.2), PI)
	await _physics(20)
	_parlour.heard_shot(_parlour.to_global(Vector3(0.0, 1.0, -6.0)), _player)
	_check(not minder.is_fighting(), "a shot outside doesn't bother him")
	var before := minder.global_position.distance_to(_player.global_position)
	_parlour.heard_shot(_player.global_position, _player)
	_check(minder.is_fighting(), "one inside does")
	await _seconds(2.5)
	var after := minder.global_position.distance_to(_player.global_position)
	_check(after < 2.6, "he comes in after you (%.1f m, then %.1f)" % [before, after])
	minder.stats.damage(1000.0)
	await _seconds(0.3)
	_check(DialogueState.has_flag(TengokuMinder.DEAD_FLAG) and minder.save_state().size() > 0, "killed, he stays dead, and Banri knows")
	_player.stats.heal(100.0)


func _check_hatch() -> void:
	var bag: Inventory = _player.inventory
	bag.add("heaven_plaque", 3)
	bag.add("heaven_plaque_gold", 1)
	var hatch := _parlour.get_node("PrizeHatch") as PrizeHatch
	_put(hatch.position + Vector3(0.0, 0.05, 1.1), 0.0)
	await _physics(20)
	_check(_player.focus_target() == hatch, "the hatch is in reach from the corridor (%s)" % _player.focus_target())
	var stood := _parlour.to_local(_player.global_position)
	_check(absf(stood.y) < 0.3, "there's a floor to stand on (%s)" % stood)
	var trader := PrizeHatch.trader()
	_check(Traders.buys(trader, "heaven_plaque") and not Traders.buys(trader, "scrap"), "it buys plaques and nothing else")
	var plain := Traders.sell_price(trader, "heaven_plaque")
	_check(plain == 16 and Traders.sell_price(trader, "heaven_plaque_gold") == 80, "at a fifth off for the Kings (%d)" % plain)
	DialogueState.set_flag(PrizeHatch.REP_FLAG)
	_check(Traders.sell_price(PrizeHatch.trader(), "heaven_plaque") > plain, "and less off for one of theirs")
	DialogueState.flags.erase(PrizeHatch.REP_FLAG)


func _check_night() -> void:
	_put(Vector3(-1.9, 0.05, 2.5), 0.0)
	var day := Tengoku.day()
	while not _clock.curfew:
		_clock.advance(1.0)
		await _physics(2)
	await _seconds(0.5)
	_check(_parlour.has_power() and _banri() != null and _banri().visible, "open through curfew, Banri and all")
	_check(_parlour.punters.all(func(p: Punter) -> bool: return p.visible), "and Mr Isobe's in")
	# The power goes.
	for light: Light3D in _parlour.find_children("*", "Light3D", true, false):
		light.visible = false
	_said.clear()
	_parlour.machines[0].interact(_player)
	_check(_said.size() == 1 and _screen("PachinkoScreen") == null, "nothing to play in a power cut")
	for light: Light3D in _parlour.find_children("*", "Light3D", true, false):
		light.visible = true
	while _clock.curfew:
		_clock.advance(1.0)
		await _physics(2)
	_check(Tengoku.day() == day + 1, "in the morning he goes round with the hammer")
	_check(DialogueState.words.get("loose", "") == str(Tengoku.loosest()), "and Hachi knows which (No. %d)" % Tengoku.loosest())


# --- Pictures ------------------------------------------------------------------------

func _take_shots() -> void:
	(current_scene.find_children("*", "QuestTracker", true, false)[0] as CanvasLayer).visible = false
	_camera = Camera3D.new()
	_camera.fov = 66.0
	current_scene.add_child(_camera)
	_camera.make_current()
	_put(Vector3(-14.0, 0.05, -9.0), 0.0)
	for shot: Array in [
		["01-front", Vector3(1.6, 1.8, -9.0), Vector3(-0.2, 3.5, 0.0)],
		["09-minder", Vector3(-1.5, 1.65, -3.6), Vector3(-0.2, 1.35, 0.0)],
		["02-door", Vector3(-2.0, 1.65, -3.0), Vector3(-1.0, 1.6, 4.0)],
		["03-left", Vector3(-1.75, 1.65, 0.7), Vector3(-1.9, 1.35, 6.0)],
		["04-right", Vector3(2.1, 1.65, 0.7), Vector3(2.2, 1.3, 6.0)],
		["05-counter", Vector3(-1.9, 1.65, 4.9), Vector3(-1.25, 1.4, 8.0)],
		["06-hachi", Vector3(-1.9, 1.5, 1.2), Vector3(-0.5, 1.05, 2.4)],
		["07-hatch", Vector3(2.0, 1.6, 10.6), Vector3(2.75, 1.5, 8.8)],
	]:
		await _look(shot[0], shot[1], shot[2])
	if _only != "" and _only != "08":
		return
	while not _clock.curfew:
		_clock.advance(1.0)
		await _physics(2)
	await _seconds(2.0)
	await _look("08-curfew", Vector3(4.6, 1.9, -8.5), Vector3(-0.8, 3.0, 0.0))


func _look(shot: String, from: Vector3, at: Vector3) -> void:
	if _only != "" and not shot.begins_with(_only):
		return
	_camera.look_at_from_position(_parlour.to_global(from), _parlour.to_global(at))
	await _frames(8)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_shots.path_join(shot + ".png"))
	print("saved ", shot)


# --- Helpers -------------------------------------------------------------------------

func _screen(kind: String) -> CanvasLayer:
	for layer: Node in root.find_children("*", "CanvasLayer", true, false):
		if layer.get_script() and (layer.get_script() as Script).get_global_name() == kind and not layer.is_queued_for_deletion() and layer.call("is_open"):
			return layer
	return null


## Stands the player at a point in the parlour's space, looking along its -Z
## turned by `turn`.
func _put(at: Vector3, turn: float) -> void:
	_player.global_position = _parlour.to_global(at)
	_player.velocity = Vector3.ZERO
	var ahead := _parlour.global_basis * Basis(Vector3.UP, turn) * Vector3.FORWARD
	_player.rotation.y = atan2(-ahead.x, -ahead.z)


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
