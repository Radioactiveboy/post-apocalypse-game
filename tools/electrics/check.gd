extends SceneTree
## Checks Arata Denki in the real game scene: trading, the curfew, robbing it
## by the back door quietly and loudly, holding Arata up, and paying for it.
## Exits with 1 if anything's wrong. With a real renderer it can save
## pictures too:
##
##     godot --headless --path . --script res://tools/electrics/check.gd
##     godot --path . --script res://tools/electrics/check.gd -- shots=/tmp/electrics-shots
##     (and again with --rendering-method gl_compatibility)

const NIGHT := 5.5
const MORNING := 8.5

var _shots := ""
var _only := ""
var _failed := 0
var _player: Node3D
var _shop: ArataDenki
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
	if _shots != "":
		await _new_game()
		await _take_shots()
		quit(0)
		return
	for part: Array in [["trade", _check_trade], ["quiet", _check_quiet_night], ["loud", _check_loud_night], ["till", _check_stick_up]]:
		if _only == "" or _only == part[0]:
			print("- ", part[0])
			await _new_game()
			await part[1].call()
	print("Arata Denki: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _new_game() -> void:
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	_player = current_scene.get_node("Player")
	_clock = HiveClock.find(self)
	_shop = ArataDenki.find(self)
	_said.clear()
	_player.message.connect(func(text: String) -> void: _said.append(text))
	await _frames(10)


func _check_trade() -> void:
	var bag: Inventory = _player.inventory
	for id: String in ["fuse_pack", "copper_coil", "circuit_board", "soldering_iron", "pocket_vox"]:
		_check(ItemIcons.icons.has(id) and Traders.stock("electrics").has(id), "%s has art and is in stock" % id)
	_check(_shop.keeper != null and _shop.keeper.visible, "Arata's in")
	_check(_shop.to_local(_shop.keeper.global_position).z > ArataDenki.COUNTER_Z, "behind his counter")
	bag.add(Traders.KIN, 60)
	var cells := bag.count("batteries")
	_check(Traders.buy("electrics", "batteries", 2, bag) == 2 and bag.count("batteries") == cells + 2, "he sells batteries, %d Kin each" % Traders.buy_price("electrics", "batteries"))
	_check(Traders.buys("electrics", "scrap") and Traders.buys("electrics", "copper_coil") and not Traders.buys("electrics", "canned_food"), "he buys electrics and scrap, not beans")
	_check(not DialogueLibrary.get_conversation("electrician").is_empty() and not DialogueLibrary.get_conversation("cook").is_empty() and not DialogueLibrary.get_conversation("boozer_landlord").is_empty(), "everyone still has something to say")
	_check(NpcErrands.is_open(self, "buy_parts"), "townsfolk can shop there")
	_put(Vector3(0.6, 0.05, 3.2))
	await _physics(20)
	_check(_player.focus_target() != null and _player.focus_target().get_parent() == _shop.keeper, "you can talk to him through the hatch (%s)" % _player.focus_target())
	# Under the shutter at closing time.
	_clock.advance(NIGHT)
	await _seconds(1.5)
	_check(_shop.hours.is_open and _said.any(func(t: String) -> bool: return t.contains("Curfew")), "he waits for you to leave at curfew")
	_put(Vector3(0.0, 0.05, -4.0))
	await _seconds(2.6)
	_check(not _shop.hours.is_open and not ShopHours.is_trading(self, "electrics"), "then the shutter comes down")
	_check(not _shop.keeper.visible, "and he goes home")
	_clock.advance(MORNING)
	await _seconds(2.6)
	_check(_shop.hours.is_open and _shop.keeper.visible and _shop.alarm.phase == ArataAlarm.Phase.OFF, "open again in the morning")
	_check(not DialogueState.has_flag("electrics_forced") and not _shop.back_door.is_sealed(), "a quiet night leaves no mark")


## In by the back, the box picked in time, everything taken, nobody the wiser.
func _check_quiet_night() -> void:
	var door := _shop.back_door
	_check(door.pick_blocked() != "", "no picking the back door while he's in")
	_player.inventory.add("lockpick", 3)
	_put(Vector3(-2.4, 0.05, 10.0))
	_clock.advance(NIGHT)
	await _seconds(1.2)
	_check(door.pick_blocked() == "" and not door.is_sealed() and not door.is_open(), "after curfew it can be picked")
	_check(int(_shop.drawers.contents.get("batteries", 0)) == 8 and int(_shop.cabinet.contents.get("soldering_iron", 0)) == 1, "his stock's in the drawers and the cabinet")
	Apartments.state_of(ArataBackDoor.UNIT)["unlocked"] = true
	door.enter()
	await _seconds(0.9)
	_check(_shop.alarm.phase == ArataAlarm.Phase.WAITING, "opening it starts the alarm pipping")
	_put(Vector3(-2.6, 0.05, 7.2))
	await _physics(10)
	_check(_player.focus_target() is AlarmBox, "the box is in reach (%s)" % _player.focus_target())
	(_shop.find_child("AlarmBox", true, false) as AlarmBox).interact(_player)
	await _frames(2)
	_check(_player.input_locked and current_scene.has_node("LockPick"), "picking it opens the lock game")
	current_scene.get_node("LockPick").call("_done", true)
	await _physics(3)
	_check(not _player.input_locked and _shop.alarm.phase == ArataAlarm.Phase.CUT, "and picked, the alarm's dead")
	_put(Vector3(0.2, 0.05, 6.5))
	var health: float = _player.stats.health
	await _seconds(2.5)
	_check(is_equal_approx(_player.stats.health, health) or _player.stats.health > health - 1.0, "so is the floor")
	for stash: Stash in [_shop.till, _shop.drawers, _shop.cabinet]:
		_put(stash.position + Vector3(0.0 if stash != _shop.cabinet else -0.6, 0.05, 0.4 if stash == _shop.till else (-0.6 if stash == _shop.drawers else 0.0)))
		await _physics(12)
		_check(_player.focus_target() == stash, "the %s in reach (%s)" % [stash.label, _player.focus_target()])
	_shop.till.take(Traders.KIN, 999, _player.inventory)
	_shop.drawers.take("batteries", 5, _player.inventory)
	_shop.cabinet.take("pocket_vox", 1, _player.inventory)
	await _seconds(0.8)
	_check(Traders.stock("electrics")["batteries"] == 3 and Traders.stock("electrics")["pocket_vox"] == 1, "what you took is what he's short of")
	_check(DialogueState.has_flag("electrics_robbed") and not DialogueState.has_flag("electrics_barred"), "robbed, but he doesn't know by whom")
	_put(Vector3(-2.4, 0.05, 10.6))
	_clock.advance(MORNING)
	await _seconds(1.5)
	_check(door.is_sealed() and not door.is_open() and _shop.keeper.visible, "in the morning he welds the door")
	_check(int(door.unit()["lock"]) == 0, "and there's nothing left to pick")


## The alarm goes: the floor bites, the camera flashes, the Kings turn up.
func _check_loud_night() -> void:
	var alarm := _shop.alarm
	_put(Vector3(-2.4, 0.05, 10.0))
	_clock.advance(NIGHT)
	await _seconds(1.2)
	_check(_shop._crew.size() == 2 and not _shop._crew[0].visible, "the crew's waiting out of sight")
	_shop.back_door.enter()
	await _seconds(0.8)
	_put(Vector3(0.2, 0.05, 6.5))
	var health: float = _player.stats.health
	await _seconds(2.4)
	_check(_player.stats.health < health - 8.0, "the floor bites (%.0f to %.0f)" % [health, _player.stats.health])
	_player.stats.health = 100.0
	# Saved while it's pipping, it's still pipping when you come back.
	var kept := alarm.save_state()
	_check(kept["phase"] == ArataAlarm.Phase.WAITING, "the alarm's in the save")
	_put(Vector3(2.4, 0.05, 6.5))
	alarm.left = 0.1
	await _physics(20)
	_check(alarm.phase == ArataAlarm.Phase.RINGING and DialogueState.has_flag("electrics_barred"), "it rings, and the camera gets you")
	_check(not _shop._crew[0].visible, "you've a few seconds' start")
	await _seconds(ArataDenki.CREW_DELAY)
	_check(_shop._crew[0].visible and _shop._crew[0].is_engaged(), "then the Kings set off")
	var nearest := INF
	for i in 900:
		await physics_frame
		_player.stats.health = 100.0
		for thug in _shop._crew:
			nearest = minf(nearest, thug.global_position.distance_to(_player.global_position))
		if nearest < 2.5:
			print("  (reached after %d physics frames)" % i)
			break
	_check(nearest < 2.5, "and get to you (%.1f m)" % nearest)
	_clock.advance(MORNING)
	await _seconds(1.5)
	_check(_shop.back_door.is_open(), "the door stays open while you're still in there")
	_player.stats.health = 100.0
	_put(Vector3(0.0, 0.05, -12.0))
	await _seconds(1.5)
	_check(_shop.back_door.is_sealed(), "and is welded once you're out")
	_player.inventory.add(Traders.KIN, 70)
	_shop.dialogue_action("electrics_square", _player)
	_check(not DialogueState.has_flag("electrics_barred"), "paying up squares it")
	# Back from the save.
	alarm.load_state(kept)
	_check(alarm.phase == ArataAlarm.Phase.WAITING and alarm.left > 1.0, "and loads")


## To his face.
func _check_stick_up() -> void:
	_put(Vector3(0.6, 0.05, 3.2))
	_player.stats.health = 20.0
	await _physics(5)
	var kin: int = _player.inventory.count(Traders.KIN)
	_shop.dialogue_action("electrics_shock", _player)
	_check(_player.stats.health > 1.0 and _player.stats.health < 12.0, "the mat hurts but doesn't kill (%.0f)" % _player.stats.health)
	_player.input_locked = true
	_shop.dialogue_action("electrics_stick_up", _player)
	_check(_player.inventory.count(Traders.KIN) == kin + ArataDenki.TILL, "he empties the till")
	_check(DialogueState.has_flag("electrics_barred") and DialogueState.has_flag("electrics_stuckup"), "and won't forget it")
	await _seconds(0.5)
	var dozer := SleepPods.find(self).guard
	_check(not dozer.is_engaged(), "Dozer waits till you've finished talking")
	_player.input_locked = false
	await _seconds(0.3)
	_check(dozer.is_engaged(), "then he comes")


# --- Pictures ------------------------------------------------------------------------

func _take_shots() -> void:
	(current_scene.find_children("*", "QuestTracker", true, false)[0] as CanvasLayer).visible = false
	_camera = Camera3D.new()
	_camera.fov = 62.0
	current_scene.add_child(_camera)
	_camera.make_current()
	_put(Vector3(-14.0, 0.05, -8.0))
	var day: Array[Array] = [
		["01-front", Vector3(-2.6, 2.0, -8.5), Vector3(0.2, 3.3, 0.0)],
		["02-window", Vector3(-0.8, 1.7, -2.9), Vector3(1.1, 1.6, 0.4)],
		["03-inside", Vector3(-2.7, 1.8, 0.9), Vector3(1.4, 1.5, 4.6)],
		["04-counter", Vector3(0.5, 1.7, 3.2), Vector3(0.65, 1.35, 5.0)],
		["05-drawers", Vector3(2.6, 1.7, 1.3), Vector3(-3.6, 1.3, 3.2)],
		["06-with-pods", Vector3(-9.0, 2.2, -9.0), Vector3(3.0, 2.6, -1.0)],
	]
	for shot in day:
		if _wanted(shot[0]):
			await _look(shot[0], shot[1], shot[2])
	if _only.begins_with("0") and _only < "07":
		return
	_clock.advance(NIGHT)
	await _seconds(3.0)
	for shot: Array in [["07-shut", Vector3(-2.6, 2.0, -8.5), Vector3(0.2, 3.0, 0.0)], ["08-back-door", Vector3(-3.6, 1.7, 11.6), Vector3(-2.3, 1.6, 8.8)]]:
		if _wanted(shot[0]):
			await _look(shot[0], shot[1], shot[2])
	_shop.back_door.enter()
	await _seconds(1.0)
	_shop.alarm.left = 500.0
	for shot: Array in [["09-floor", Vector3(-3.0, 1.75, 8.2), Vector3(1.6, 0.6, 5.6)], ["10-workshop", Vector3(-2.6, 1.8, 5.2), Vector3(2.6, 1.1, 8.0)], ["11-box", Vector3(-1.9, 1.7, 6.5), Vector3(-3.7, 1.4, 7.3)]]:
		if _wanted(shot[0]):
			await _look(shot[0], shot[1], shot[2])
	if _wanted("12-crew"):
		_put(Vector3(0.9, 0.05, 7.0))
		_shop.alarm.left = 0.05
		_player.stats.health = 100.0
		await _seconds(ArataDenki.CREW_DELAY + 3.4)
		await _look("12-crew", Vector3(2.9, 1.9, 5.4), Vector3(-2.4, 1.2, 8.4))


func _wanted(shot: String) -> bool:
	return _only == "" or shot.begins_with(_only)


func _look(shot: String, from: Vector3, at: Vector3) -> void:
	_camera.look_at_from_position(_shop.to_global(from), _shop.to_global(at))
	await _frames(8)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_shots.path_join(shot + ".png"))
	print("saved ", shot)


# --- Helpers -------------------------------------------------------------------------

## Stands the player at a point in the shop's space.
func _put(at: Vector3) -> void:
	_player.global_position = _shop.to_global(at)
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
