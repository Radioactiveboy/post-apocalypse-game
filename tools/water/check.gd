extends SceneTree
## Checks Nigori Mizu in the real game scene: trading, bad water, the curfew,
## robbing it by the back door quietly and loudly, holding Shimizu up, paying
## for it, and every event (WaterEvents). Exits with 1 if anything's wrong.
## With a real renderer it can save pictures too:
##
##     godot --headless --path . --script res://tools/water/check.gd
##     godot --headless --path . --script res://tools/water/check.gd -- only=burst
##     godot --path . --script res://tools/water/check.gd -- shots=/tmp/water-shots
##     (and again with --rendering-method gl_compatibility; only=05,12 for some)

const NIGHT := 5.5
const MORNING := 8.5

var _shots := ""
var _only := ""
var _failed := 0
var _player: Node3D
var _shop: NigoriMizu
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
	for part: Array in [["trade", _check_trade], ["quiet", _check_quiet_night], ["loud", _check_loud_night], ["till", _check_stick_up], ["burst", _check_burst], ["thirsty", _check_thirsty], ["bad", _check_bad_water], ["inspector", _check_inspector], ["snitch", _check_snitch], ["cover", _check_cover], ["camera", _check_camera]]:
		if _only == "" or _only == part[0]:
			print("- ", part[0])
			await _new_game()
			await part[1].call()
	print("Nigori Mizu: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _new_game() -> void:
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	_player = current_scene.get_node("Player")
	_clock = HiveClock.find(self)
	_shop = NigoriMizu.find(self)
	# Only the events this starts.
	_shop.events._next = INF
	AtriumEvents.find(self).set_process(false)
	_said.clear()
	_player.message.connect(func(text: String) -> void: _said.append(text))
	await _frames(10)


func _check_trade() -> void:
	var bag: Inventory = _player.inventory
	for id: String in ["recycled_water", "siphoned_water", "barley_tea", "water_jug"]:
		_check(ItemIcons.icons.has(id) and Traders.stock("water").has(id), "%s has art and is in stock" % id)
	_check(_shop.keeper != null and _shop.keeper.visible, "Shimizu's in")
	_check(_shop.to_local(_shop.keeper.global_position).z > NigoriMizu.COUNTER_Z, "behind his counter")
	bag.add(Traders.KIN, 60)
	_check(Traders.buy("water", "recycled_water", 3, bag) == 3 and bag.count("recycled_water") == 3, "he sells cloudy, %d Kin each" % Traders.buy_price("water", "recycled_water"))
	for id: String in ["recycled_water", "siphoned_water"]:
		_check(Traders.buy_price("water", id) < Items.DEFS["water"]["value"], "%s is cheaper than the clean stuff" % id)
	_check(Traders.buys("water", "water") and not Traders.buys("water", "canned_food"), "he buys drinks, not beans")
	for id: String in ["water_seller", "water_parched", "water_inspector", "electrician", "cook"]:
		_check(not DialogueLibrary.get_conversation(id).is_empty(), "%s has something to say" % id)
	_check(NpcErrands.is_open(self, "buy_water"), "townsfolk can shop there")
	# One bottle in four. Never the last of your health.
	var stats: SurvivalStats = _player.stats
	stats.health = 3.0
	stats.upset_stomach()
	_check(is_equal_approx(stats.health, 1.0) and _said.any(func(t: String) -> bool: return t.contains("stomach")), "a bad bottle hurts but doesn't kill")
	stats.health = 100.0
	_put(Vector3(1.0, 0.05, 3.3))
	await _physics(20)
	_check(_player.focus_target() != null and _player.focus_target().get_parent() == _shop.keeper, "you can talk to him over the counter (%s)" % _player.focus_target())
	# Under the shutter at closing time.
	_clock.advance(NIGHT)
	await _seconds(1.5)
	_check(_shop.hours.is_open and _said.any(func(t: String) -> bool: return t.contains("Curfew")), "he waits for you to leave at curfew")
	_put(Vector3(0.0, 0.05, -4.0))
	await _seconds(2.6)
	_check(not _shop.hours.is_open and not ShopHours.is_trading(self, "water"), "then the shutter comes down")
	_check(not _shop.keeper.visible and _shop._sleeper.visible, "and he goes up to his bunk")
	Traders.stock("water")["barley_tea"] = 0
	_clock.advance(MORNING)
	await _seconds(2.6)
	_check(_shop.hours.is_open and _shop.keeper.visible and not _shop._sleeper.visible and _shop.watch.phase == WaterWatch.Phase.OFF, "open again in the morning")
	_check(int(Traders.stock("water")["barley_tea"]) == 6, "with more tea brewed")
	_check(not DialogueState.has_flag("water_forced") and not _shop.back_door.is_sealed(), "a quiet night leaves no mark")


## Round the shop at a walk, and turning on the spot: the camera never lurches
## and never ends up through a wall.
func _check_camera() -> void:
	# [what, from, to, which way they face (0 is into the shop), degrees a second]
	for way: Array in [
		["in past the drums", Vector3(-7.0, 0.05, -1.5), Vector3(7.0, 0.05, -1.5), 90.0, 0.0],
		["along the counter", Vector3(-2.4, 0.05, 3.2), Vector3(2.2, 0.05, 3.2), 0.0, 0.0],
		["between the shelves and the tanks", Vector3(-2.4, 0.05, 0.4), Vector3(2.2, 0.05, 3.2), -40.0, 0.0],
		["turning round at the counter", Vector3(0.8, 0.05, 3.2), Vector3(0.8, 0.05, 3.2), 0.0, 60.0],
		["turning round in the doorway", Vector3(0.0, 0.05, 0.1), Vector3(0.0, 0.05, 0.1), 0.0, 60.0],
		["while someone walks by behind", Vector3(0.0, 0.05, 3.2), Vector3(0.0, 0.05, 3.2), 0.0, 0.0],
	]:
		await _camera_walk(way[0], way[1], way[2], way[3], way[4])


func _camera_walk(what: String, from: Vector3, to: Vector3, facing: float, turn: float) -> void:
	var passer_by: Node3D = null
	if from == to and turn == 0.0:
		passer_by = Npc.new()
		current_scene.add_child(passer_by)
		passer_by.set_physics_process(false)
	_player._pivot.global_rotation.y = _shop.global_rotation.y + PI + deg_to_rad(facing)
	for i in 60:
		_put(from)
		await physics_frame
	var ticks := 360 if from == to else roundi(from.distance_to(to) / 4.5 * 60.0)
	var lurch := 0.0
	var through := 0
	var last: float = _player._camera_length
	for i in ticks:
		_put(from.lerp(to, float(i) / ticks))
		_player._pivot.rotation.y += deg_to_rad(turn) / 60.0
		if passer_by != null:
			passer_by.global_position = _shop.to_global(Vector3(-4.0 + i * 0.022, 0.05, 1.2))
		await physics_frame
		await process_frame
		lurch = maxf(lurch, absf(_player._camera_length - last))
		last = _player._camera_length
		# From the head out to the shoulder, then back to the camera.
		var eye: Vector3 = _player._camera.global_position
		var shoulder: Vector3 = eye - _player._boom.global_basis.z * _player._camera_length
		for leg: Array in [[_player._pivot.global_position, shoulder], [shoulder, eye]]:
			var ray := PhysicsRayQueryParameters3D.create(leg[0], leg[1], 1, _player._camera_passes_through())
			if not _player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				through += 1
	if passer_by != null:
		passer_by.queue_free()
	_check(lurch < 0.6 and through == 0, "camera steady %s (%.2f m at most in a tick, %d ticks through a wall)" % [what, lurch, through])


## In by the back, over the cords, everything taken, nobody the wiser.
func _check_quiet_night() -> void:
	var door := _shop.back_door
	_check(door.pick_blocked() != "", "no picking the back door while he's in")
	_put(Vector3(-2.4, 0.05, 10.3))
	await _physics(20)
	_check(_player.focus_target() == door or (_player.focus_target() != null and door.is_ancestor_of(_player.focus_target())), "you can reach the back door (%s)" % _player.focus_target())
	_player.inventory.add("lockpick", 3)
	_clock.advance(NIGHT)
	await _seconds(1.2)
	_check(door.pick_blocked() == "" and not door.is_sealed() and not door.is_open(), "after curfew it's locked, and can be picked")
	_check(int(_shop.shelves.contents.get("barley_tea", 0)) == 6 and int(_shop.shelves.contents.get("recycled_water", 0)) == 4, "tomorrow's water's on the shelves")
	Apartments.state_of(WaterBackDoor.UNIT)["unlocked"] = true
	door.enter()
	await _seconds(0.9)
	_check(door.is_open(), "and opened")
	_put(Vector3(-2.7, 0.05, 7.1))
	await _physics(12)
	_check(_player.focus_target() is WaterStopcock, "the stopcock's in reach (%s)" % _player.focus_target())
	# Jumped, a cord says nothing; walked through, it does, the once.
	var watch := _shop.watch
	await _cross(-1.2, 0.6)
	_check(watch.rattles == 0, "over a cord, not a sound")
	await _cross(-1.2, 0.05)
	_check(watch.rattles == 1 and watch.phase == WaterWatch.Phase.ASLEEP and _said[-1].contains("bunk"), "through one and he stirs (%d)" % watch.rattles)
	for stash: Stash in [_shop.till, _shop.shelves, _shop.toolbox]:
		var reach: Vector3 = {_shop.till: Vector3(0.0, 0.05, 0.6), _shop.shelves: Vector3(-0.7, 0.05, 0.0), _shop.toolbox: Vector3(0.0, 0.05, -0.8)}[stash]
		_put(stash.position + reach)
		await _physics(12)
		_check(_player.focus_target() == stash, "the %s in reach (%s)" % [stash.label, _player.focus_target()])
	_shop.till.take(Traders.KIN, 999, _player.inventory)
	_shop.shelves.take("barley_tea", 4, _player.inventory)
	await _seconds(0.8)
	_check(int(Traders.stock("water")["barley_tea"]) == 2, "what you took is what he's short of")
	_check(DialogueState.has_flag("water_robbed") and not DialogueState.has_flag("water_barred"), "robbed, but he doesn't know by whom")
	_put(Vector3(-2.4, 0.05, 10.8))
	_clock.advance(MORNING)
	await _seconds(1.5)
	_check(door.is_sealed() and not door.is_open() and _shop.keeper.visible, "in the morning he boards the door up")
	_check(int(door.unit()["lock"]) == 0, "and there's nothing left to pick")


## Three rattles and he's up, with a hose.
func _check_loud_night() -> void:
	var watch := _shop.watch
	_put(Vector3(-2.4, 0.05, 10.3))
	_clock.advance(NIGHT)
	await _seconds(1.2)
	_shop.back_door.enter()
	await _seconds(0.8)
	for i in 3:
		await _cross(-1.2, 0.05)
	_check(watch.phase == WaterWatch.Phase.AWAKE and _shop.keeper.visible and not _shop._sleeper.visible, "the third rattle gets him up (%d)" % watch.rattles)
	_check(DialogueState.has_flag("water_barred"), "and he's seen you")
	var kept := watch.save_state()
	_check(kept.get("phase", 0) == WaterWatch.Phase.AWAKE, "which is in the save")
	_put(Vector3(-2.3, 0.05, 6.0))
	var health: float = _player.stats.health
	await _seconds(3.0)
	_check(_player.stats.health < health - 5.0, "stand still and you're hosed (%.0f to %.0f)" % [health, _player.stats.health])
	_player.stats.health = 100.0
	for i in 60 * 6:
		_player.global_position = _shop.to_global(Vector3(-2.5 + 0.9 * sin(i * 0.05), 0.05, 6.4))
		_player.velocity = Vector3.ZERO
		await physics_frame
	print("  (dodging for 6 s: %.0f health left)" % _player.stats.health)
	_put(Vector3(-2.7, 0.05, 7.1))
	(_shop.find_child("Stopcock", true, false) as WaterStopcock).interact(_player)
	_check(watch.is_shut and DialogueState.has_flag("water_saw_pipe") and _said[-1].contains("MORAMI"), "shutting the main shows you whose it is")
	_player.stats.health = 100.0
	await _seconds(3.5)
	_check(_player.stats.health > 95.0, "and there's nothing in the hose")
	_clock.advance(MORNING)
	await _seconds(1.5)
	_check(_shop.back_door.is_open(), "the door stays open while you're still in there")
	_put(Vector3(0.0, 0.05, -12.0))
	await _seconds(1.5)
	_check(_shop.back_door.is_sealed() and watch.phase == WaterWatch.Phase.OFF, "and is boarded once you're out")
	_shop.dialogue_action("water_square", _player)
	_check(not DialogueState.has_flag("water_barred"), "paying up squares it")
	watch.load_state(kept)
	_check(watch.phase == WaterWatch.Phase.AWAKE and watch.rattles == 3, "and it loads")


## To his face.
func _check_stick_up() -> void:
	_put(Vector3(1.0, 0.05, 3.2))
	_player.stats.health = 12.0
	await _physics(5)
	var kin: int = _player.inventory.count(Traders.KIN)
	_shop.dialogue_action("water_hose", _player)
	_check(_player.stats.health >= 4.0 and _player.stats.health < 12.0, "the hose hurts but doesn't kill (%.0f)" % _player.stats.health)
	_shop.dialogue_action("water_stick_up", _player)
	_check(_player.inventory.count(Traders.KIN) == kin + NigoriMizu.TILL, "he empties the tin")
	_check(DialogueState.has_flag("water_barred") and DialogueState.has_flag("water_stuckup"), "and won't forget it")
	await _seconds(1.5)
	_check(not _shop.watch._jet.visible, "the hose goes off again")


# The events, helped with and not.

func _check_burst() -> void:
	var events := _shop.events
	_put(Vector3(-1.2, 0.05, 2.9))
	await _physics(10)
	_check(events._can_happen(), "something can happen while you're in the shop")
	# The pipe, shut off by you.
	_check(events.start("burst"), "a pipe bursts")
	await _seconds(1.6)
	_put(Vector3(-2.8, 0.05, 3.3))
	await _physics(12)
	_check(_player.focus_target() is BurstValve, "the valve's in reach (%s)" % _player.focus_target())
	if _player.focus_target() is BurstValve:
		(_player.focus_target() as BurstValve).interact(_player)
	await _over(20.0)
	_check(_player.inventory.count("barley_tea") == 1, "shutting it earns you a tea")
	# And left to him.
	events.start("burst")
	_put(Vector3(-1.2, 0.05, 2.9))
	await _over(50.0)
	_check(events.current == null, "or he does it himself")


## Hobb, all four ways.
func _check_thirsty() -> void:
	var events := _shop.events
	_put(Vector3(-1.2, 0.05, 2.9))
	await _physics(10)
	_player.inventory.add(Traders.KIN, 5)
	for way: String in ["event_paid", "event_clean", "event_work", ""]:
		_check(events.start("parched"), "Hobb comes in thirsty")
		var hobb: Npc = null
		for i in 60:
			await _seconds(0.5)
			hobb = events.current.get("_hobb")
			if hobb:
				break
		if hobb == null:
			_check(false, "and gets there")
			events.call_off()
			continue
		await _seconds(2.0)
		_check(_shop.to_local(hobb.global_position).distance_to(WaterEvent.AT_TAPS) < 1.2, "up to the counter (%s)" % _shop.to_local(hobb.global_position))
		if way != "":
			_shop.dialogue_action("water_" + way, _player)
		await _over(150.0)
		_check(events.current == null, "and that's settled (%s)" % (way if way != "" else "nothing said"))


func _check_bad_water() -> void:
	var events := _shop.events
	_put(Vector3(-1.2, 0.05, 2.9))
	await _physics(10)
	_check(events.start("red"), "the tanks go red")
	await _seconds(3.0)
	_check(_shop.tank_water[2].albedo_color.r > 0.5, "all of them")
	await _over(40.0)
	_check(_shop.tank_water[2].albedo_color.is_equal_approx(NigoriMizu.TANK_COLORS[2]), "and back")
	var free := current_scene.get_children().filter(func(node: Node) -> bool: return node is Pickup and (node as Pickup).item_id == "recycled_water")
	_check(free.size() == 1 and _shop.to_local(free[0].global_position).y > 0.9, "leaving two bottles on the counter")
	_check(events.start("drinker"), "a regular has the fourth bottle")
	await _over(150.0)
	_check(events.current == null, "and lives")
	# Closing time in the middle of one.
	events.start("red")
	_put(Vector3(0.0, 0.05, -6.0))
	_clock.advance(NIGHT)
	await _seconds(3.0)
	_check(events.current == null and _shop.tank_water[2].albedo_color.is_equal_approx(NigoriMizu.TANK_COLORS[2]), "curfew calls it off")


func _check_inspector() -> void:
	var events := _shop.events
	_put(Vector3(-1.2, 0.05, 2.9))
	for way: String in ["", "event_shrug"]:
		_check(events.start("inspector"), "Morami's auditor calls")
		await _seconds(14.0)
		if way != "":
			_shop.dialogue_action("water_" + way, _player)
		await _over(150.0)
		_check(events.current == null and not DialogueState.has_flag("water_cut"), "and goes away none the wiser")


func _check_snitch() -> void:
	var events := _shop.events
	_put(Vector3(-1.2, 0.05, 2.9))
	DialogueState.set_flag("water_saw_pipe")
	var kin: int = _player.inventory.count(Traders.KIN)
	events.start("inspector")
	await _seconds(6.0)
	_shop.dialogue_action("water_event_snitch", _player)
	await _over(150.0)
	_check(_player.inventory.count(Traders.KIN) == kin + 40, "forty Kin for a pipe")
	_check(DialogueState.has_flag("water_cut") and Traders.stock("water")["siphoned_water"] == 0 and Traders.stock("water")["water_jug"] == 0, "and he's off the main")
	_check(DialogueState.has_flag("water_barred") and not events.start("inspector"), "which he won't forgive, and Morami don't come back")
	_put(Vector3(0.0, 0.05, -8.0))
	_clock.advance(NIGHT)
	await _seconds(2.0)
	_clock.advance(MORNING)
	await _seconds(2.6)
	_check(Traders.stock("water")["siphoned_water"] == 0 and int(Traders.stock("water")["barley_tea"]) == 6, "a night doesn't bring the main back")


func _check_cover() -> void:
	var events := _shop.events
	_put(Vector3(-1.2, 0.05, 2.9))
	events.start("inspector")
	await _seconds(6.0)
	_shop.dialogue_action("water_event_cover", _player)
	await _over(150.0)
	_check(DialogueState.has_flag("water_covered") and _player.inventory.count("water_jug") == 1, "lying for him earns you a jug")
	_check(not events.start("inspector"), "and Morami don't come back")


# --- Pictures ------------------------------------------------------------------------

func _take_shots() -> void:
	(current_scene.find_children("*", "QuestTracker", true, false)[0] as CanvasLayer).visible = false
	_camera = Camera3D.new()
	_camera.fov = 62.0
	current_scene.add_child(_camera)
	_camera.make_current()
	_put(Vector3(-14.0, 0.05, -8.0))
	for shot: Array in [
		["01-front", Vector3(-1.6, 2.0, -8.5), Vector3(0.1, 3.4, 0.0)],
		["02-basin", Vector3(0.9, 1.6, -3.0), Vector3(2.8, 0.7, -0.6)],
		["03-inside", Vector3(-1.8, 1.8, 0.7), Vector3(1.6, 1.4, 4.4)],
		["04-counter", Vector3(0.3, 1.7, 2.6), Vector3(0.5, 1.45, 5.0)],
		["05-tanks", Vector3(-0.6, 1.7, 1.2), Vector3(3.4, 1.5, 2.2)],
		["06-bottles", Vector3(1.6, 1.8, 1.0), Vector3(-3.6, 1.3, 2.6)],
		["07-with-boozer", Vector3(-9.0, 2.2, -10.0), Vector3(3.0, 2.8, -1.0)],
	]:
		if _wanted(shot[0]):
			await _look(shot[0], shot[1], shot[2])
	if _wanted("08-burst"):
		_put(Vector3(-2.6, 0.05, 0.9))
		_shop.events.start("burst")
		await _seconds(2.2)
		await _look("08-burst", Vector3(1.9, 1.8, 0.7), Vector3(-1.4, 1.5, 3.2))
		_shop.events.call_off()
	if _wanted("09-inspector"):
		_put(Vector3(-2.6, 0.05, 0.9))
		_shop.events.start("inspector")
		await _seconds(10.0)
		await _look("09-inspector", Vector3(-1.2, 1.75, 1.3), Vector3(1.0, 1.5, 4.0))
		_shop.events.call_off()
	# (Night comes after these.)
	if _only != "" and Array(_only.split(",")).all(func(start: String) -> bool: return start.begins_with("0")):
		return
	_put(Vector3(-14.0, 0.05, -8.0))
	_clock.advance(NIGHT)
	await _seconds(3.0)
	for shot: Array in [["10-shut", Vector3(-1.6, 2.0, -8.5), Vector3(0.1, 3.1, 0.0)], ["11-back-door", Vector3(-2.6, 1.7, 12.6), Vector3(-1.1, 1.7, 8.8)]]:
		if _wanted(shot[0]):
			await _look(shot[0], shot[1], shot[2])
	_shop.back_door.enter()
	await _seconds(1.0)
	for shot: Array in [["12-cords", Vector3(-3.0, 1.75, 8.2), Vector3(1.6, 0.7, 5.8)], ["13-bunk", Vector3(-1.0, 1.8, 5.1), Vector3(3.2, 1.5, 7.9)], ["14-stopcock", Vector3(-1.6, 1.7, 6.2), Vector3(-3.6, 1.2, 7.3)]]:
		if _wanted(shot[0]):
			await _look(shot[0], shot[1], shot[2])
	if _wanted("15-hose"):
		_put(Vector3(-2.4, 0.05, 7.6))
		await _physics(5)
		_shop.watch.wake()
		_shop.watch.hose(_player, 1.0)
		_shop.watch._jet_left = 9.0
		await _look("15-hose", Vector3(-2.9, 1.8, 8.3), Vector3(1.0, 1.2, 5.0))
		_shop.watch._stop_jet()
	if _wanted("16-boarded"):
		_put(Vector3(-14.0, 0.05, -8.0))
		_clock.advance(MORNING)
		await _seconds(2.6)
		await _look("16-boarded", Vector3(-3.6, 1.7, 11.6), Vector3(-2.3, 1.6, 8.8))


func _wanted(shot: String) -> bool:
	return _only == "" or Array(_only.split(",")).any(func(start: String) -> bool: return shot.begins_with(start))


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


## Moves the player over the cord at `x`, at a height, and clear of it.
func _cross(x: float, height: float) -> void:
	for i in 21:
		_put(Vector3(x - 0.7 + i * 0.07, height, 7.9))
		await physics_frame
	_put(Vector3(x - 0.9, 0.05, 7.1))
	await _physics(3)


## Till the event's finished with, or this long.
func _over(time: float) -> void:
	for i in roundi(time * Engine.physics_ticks_per_second):
		if _shop.events.current == null:
			return
		await physics_frame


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
