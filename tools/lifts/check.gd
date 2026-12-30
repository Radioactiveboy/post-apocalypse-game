extends SceneTree
## Plays "Going up" through in the real game scene, on foot: Dunmore, the lift
## works, the gate, the fuses, the relays, the wheel, the rope, the lever, and
## then riding Lift 2 to every floor it goes to. Exits with 1 if anything's
## wrong. With a real renderer it can save pictures too:
##
##     godot --headless --fixed-fps 60 --path . --script res://tools/lifts/check.gd
##     godot --path . --script res://tools/lifts/check.gd -- shots=/tmp/lifts
##     (and again with --rendering-method gl_compatibility; only=03,12 for some)

const F := LiftWorks.FLOOR
## Everything done, in order, for the pictures and to go back to a stage.
const FLAGS: Array[String] = ["lift_told", "lift_gate", "lift_fuses", "lift_power", "lift_parts", "lift_relays", "lift_geared", "lift_slung", "lift_roped", "lift_running"]
## name, how many of FLAGS are set, where the camera is, what it looks at.
const SHOTS: Array = [
	["01_desk_dark", 0, Vector3(2.4, 1.8, -0.6), Vector3(-1.6, 1.3, -8.0)],
	["02_yone", 0, Vector3(1.6, 1.6, -4.4), Vector3(3.3, 1.25, -6.6)],
	["03_hall_dark", 2, Vector3(5.0, 1.8, -8.8), Vector3(-3.0, -1.4, -24.0)],
	["04_desk_lit", 4, Vector3(2.4, 1.8, -0.6), Vector3(-1.6, 1.3, -8.0)],
	["05_racks", 4, Vector3(-2.2, 1.7, -1.6), Vector3(-7.0, 1.5, -4.2)],
	["06_corner", 4, Vector3(2.2, 1.7, -3.4), Vector3(6.6, 1.2, -1.0)],
	["07_hall", 5, Vector3(5.0, 1.6, -8.8), Vector3(-3.0, -1.4, -24.0)],
	["08_hall_floor", 5, Vector3(12.0, F + 1.7, -12.0), Vector3(-8.0, F + 2.2, -26.0)],
	["09_winder", 5, Vector3(4.6, F + 1.9, -13.6), Vector3(-0.4, F + 1.7, -17.4)],
	["10_shrine", 5, Vector3(-3.0, F + 1.7, -16.0), Vector3(-4.3, F + 1.2, -21.0)],
	["11_shafts", 5, Vector3(-4.4, F + 1.8, -23.6), Vector3(4.0, F + 2.8, -31.0)],
	["12_substation", 4, Vector3(-15.0, F + 1.8, -13.2), Vector3(-22.0, F + 1.4, -21.5)],
	["13_store", 5, Vector3(15.2, F + 1.8, -14.4), Vector3(22.0, F + 1.2, -23.0)],
	["14_hall_done", 10, Vector3(-11.6, F + 2.4, -10.2), Vector3(3.0, F + 2.4, -24.0)],
	["15_winder_done", 10, Vector3(3.8, F + 1.8, -14.2), Vector3(0.0, F + 2.0, -17.6)],
	["16_desk_done", 10, Vector3(0.6, 1.75, -4.2), Vector3(-3.4, 1.5, -8.0)],
]

var _shots := ""
var _only: PackedStringArray = []
var _failed := 0
var _main: Node
var _player: CharacterBody3D
var _loader: AreaLoader


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shots="):
			_shots = arg.trim_prefix("shots=")
			DirAccess.make_dir_recursive_absolute(_shots)
		if arg.begins_with("only="):
			_only = arg.trim_prefix("only=").split(",")
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = Vector2i(1280, 720)
	_run.call_deferred()


func _run() -> void:
	# Nothing worth drawing till there's a picture to take.
	root.disable_3d = _shots != ""
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	_main = current_scene
	_main.get_node("AutoSave").set_process(false)
	_player = _main.get_node("Player")
	_loader = _main.get_node("AreaLoader")
	await _physics(20)
	if _shots != "":
		await _take_shots()
		quit(0)
		return
	await _play()
	print("Lifts: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _play() -> void:
	var quests: QuestLog = _player.quests
	var bag: Inventory = _player.inventory
	DialogueState.set_flag("asked_lifts")
	var lines := DialogueLibrary.get_conversation("mechanic")
	_check(lines["lift_works"]["quest"] == ["going_up", "look_in"], "Dunmore has the job")
	quests.set_stage("going_up", "look_in")
	var call := _main.find_child("LiftCall2", true, false) as LiftCallPanel
	_check(call != null and not call.prompt().contains("Ride"), "Lift 2's dead")
	var door := _main.find_child("LiftWorksDoor", true, false) as AreaDoor
	_player.global_position = LiftWorksFront.outside().origin
	await _physics(20)
	_check(_player.global_position.y > -0.2, "there's a step to stand on")
	var out := door.global_basis * Vector3(0.0, 0.0, -0.7)
	_player.global_position = door.global_position + out + Vector3(0.0, 0.1, 0.0)
	await _physics(20)
	_check(_player.focus_target() == door, "and a door to go in by")
	door.interact(_player)
	await _travelled(LiftWorks.AREA)
	var works := LiftWorks.find(self)
	await _wait(0.6)
	_check(quests.stage("going_up") == "attendant", "somebody's in")
	for rat in works.rats:
		_check(_on_the_map(rat), "%s has floor to run on" % rat.name)
	_check(await _walk([Vector2(2.6, -4.9)]), "up to Yone")
	_check(_player.focus_target() is NpcTalkZone, "who can be talked to")
	DialogueState.set_flag("lift_told")
	await _wait(0.6)
	_check(quests.stage("going_up") == "gate", "and knows what's wrong")
	_check(not await _walk([Vector2(5.0, -6.6), Vector2(5.0, -9.4)], 3.0), "the gate's shut")
	await _use(works, "gate")
	_check(DialogueState.has_flag("lift_permit_wanted"), "and wants a permit")
	_press_away()
	await _physics(10)
	DialogueState.set_flag("permit_lift_works")
	works.spots["gate"].interact(_player)
	await _wait(1.4)
	_check(quests.stage("going_up") == "power", "which opens it")
	# All of it on foot, the rats dealt with as they're met.
	await _kill(works)
	_check(await _walk([Vector2(5.0, -9.4), Vector2(11.0, -9.4), Vector2(12.6, -12.6)]) and _here().y > F - 0.3 and _here().y < F + 0.6, "down to the hall")
	_check(await _walk([Vector2(4.2, -12.6), Vector2(-11.0, -12.9), Vector2(-12.6, -16.0), Vector2(-15.6, -16.2), Vector2(-15.8, -19.4)]), "along to the substation")
	bag.remove("fuse_pack", bag.count("fuse_pack"))
	await _use(works, "fuses")
	_check(not LiftWorks.has("fuses"), "no fuses, no mending")
	bag.add("fuse_pack", 2)
	await _use(works, "fuses")
	_check(LiftWorks.has("fuses") and bag.count("fuse_pack") == 0, "two packs fill the board")
	_check(await _walk([Vector2(-20.4, -20.6)]), "over to the switches")
	works._switch_feeder(_player, "sign")
	await _wait(4.0)
	_check(LiftWorks.has("power") and quests.stage("going_up") == "relays", "the lights are on")
	_check(await _walk([Vector2(-15.8, -19.0), Vector2(-15.6, -16.2), Vector2(-12.6, -16.0), Vector2(-11.0, -12.9), Vector2(12.6, -12.6), Vector2(11.0, -9.4), Vector2(5.0, -9.4), Vector2(5.0, -6.6), Vector2(-1.0, -4.0), Vector2(-5.2, -2.6)]), "back up to the racks")
	bag.add("copper_coil", 2)
	bag.add("circuit_board", 1)
	await _use(works, "relays")
	var board := _main.find_child("RelayBoard", true, false) as RelayBoard
	if board == null:
		board = root.find_child("RelayBoard", true, false) as RelayBoard
	_check(board != null, "there's a circuit to make")
	if board:
		await _make_circuit(board)
	await _wait(2.5)
	_check(LiftWorks.has("relays") and quests.stage("going_up") == "gear", "and it can be made")
	_check(await _walk([Vector2(-1.0, -4.0), Vector2(5.0, -6.6), Vector2(5.0, -9.4), Vector2(11.0, -9.4), Vector2(12.6, -12.6), Vector2(4.2, -13.0), Vector2(3.4, -17.2)]), "down to the gearbox")
	await _use(works, "gear")
	_check(DialogueState.has_flag("lift_gear_wanted"), "which wants a wheel")
	_check(await _walk([Vector2(4.2, -13.0), Vector2(-4.6, -13.0), Vector2(-5.1, -17.2)]), "over to Lift 1's")
	works._take_wheel(_player)
	_check(bag.count(LiftWorks.GEAR) == 1 and LiftWorks.has("salvaged"), "which has one")
	_check(await _walk([Vector2(-4.6, -13.0), Vector2(4.2, -13.0), Vector2(3.4, -17.2)]), "and back")
	await _use(works, "gear")
	await _wait(0.6)
	_check(LiftWorks.has("geared") and quests.stage("going_up") == "rope", "and it goes in")
	_check(await _walk([Vector2(3.4, -19.2), Vector2(12.4, -19.2), Vector2(15.6, -19.2), Vector2(19.6, -20.9)]), "through to the rope store")
	await _use(works, "reel")
	_check(LiftWorks.has("slung"), "the rope's on the crane")
	_check(await _walk([Vector2(15.6, -19.2), Vector2(12.4, -19.2), Vector2(4.2, -19.2), Vector2(4.2, -14.2), Vector2(0.0, -14.4)]), "and there's room at the drum")
	for i in LiftWorks.HAULS:
		await _use(works, "haul")
		await _until(func() -> bool: return not works._busy, 5.0)
	await _wait(0.6)
	_check(LiftWorks.has("roped") and quests.stage("going_up") == "test", "three hauls hang it")
	_check(await _walk([Vector2(4.2, -13.0), Vector2(12.6, -12.6), Vector2(11.0, -9.4), Vector2(5.0, -9.4), Vector2(5.0, -6.2), Vector2(1.0, -4.4), Vector2(-1.4, -4.6), Vector2(-1.4, -5.7)]), "back up to the lever")
	await _use(works, "lever")
	var test := root.find_child("LevellingGame", true, false) as LevellingGame
	_check(test != null, "to test it")
	if test:
		await _drive(test, works)
	await _wait(2.6)
	_check(LiftWorks.has("running") and quests.stage("going_up") == "ride", "it runs")
	_check(await _walk([Vector2(0.0, -1.2)]), "to the way out")
	(works.get_node("Exit") as AreaDoor).interact(_player)
	await _travelled("megablock")
	# The rides: everywhere it goes, both ways.
	_check(await _ride(1), "up to Floor 1")
	_check(quests.stage("going_up") == "done", "and that's the job")
	_check(not LiftService.may_stop(2), "the Kings want paying before Floor 2")
	DialogueState.set_flag(KingsToll.PAID_FLAG)
	for to: int in [2, 0, 2, 1, 0]:
		_check(await _ride(to), "on to %s" % LiftService.STOPS[to]["name"])
	# And again: it's as it was left.
	await _travel(LiftWorks.AREA)
	works = LiftWorks.find(self)
	_check(works.rats.all(func(rat: SubRat) -> bool: return rat.is_dead()) and works.lift_at < 0.1, "it's all as it was left")


# --- Doing things ------------------------------------------------------------------------

## Presses E on the spot it's stood at.
func _use(works: LiftWorks, id: String) -> void:
	var spot: Node3D = works.spots[id]
	await _physics(6)
	_check(_player.focus_target() == spot, "the %s spot's in reach" % id)
	spot.call("interact", _player)
	await _physics(6)


func _press_away() -> void:
	for node in root.find_children("*", "", true, false):
		if node is ChoiceMenu:
			(node as ChoiceMenu).close()


## Turns every link to the way it was laid out.
func _make_circuit(board: RelayBoard) -> void:
	for i in board.links.size():
		for turn in 4:
			if board.links[i] != board.answer[i]:
				@warning_ignore("integer_division")
				board.turn(Vector2i(i % RelayBoard.COLUMNS, i / RelayBoard.COLUMNS))
	_check(board.solved, "every board has an answer")
	for i in 40:
		var other := RelayBoard.new()
		other._rng.seed = i
		other.lay_out()
		other.links = other.answer.duplicate()
		other.trace()
		if other.live_outputs() != RelayBoard.OUTPUTS.size():
			_check(false, "board %d has too" % i)
		other.free()
	await _physics(1)


func _drive(test: LevellingGame, works: LiftWorks) -> void:
	var left := 90.0
	while left > 0.0 and is_instance_valid(test) and not test.is_finished():
		await physics_frame
		left -= 1.0 / Engine.physics_ticks_per_second
		var gap: float = LevellingGame.STOPS[mini(test.stop, 2)] - works.lift_at
		# Let go in time to drift the rest.
		var drift := test.speed * test.speed / (2.0 * LevellingGame.DRIFT)
		test.by_script = int(signf(gap)) if absf(gap) > drift + 0.015 else 0
	_check(left > 0.0, "gently")


func _kill(works: LiftWorks) -> void:
	for rat in works.rats:
		rat.stats.damage(1000.0)
	await _physics(5)


## Rides from wherever it is to a floor, by the panel there.
func _ride(to: int) -> bool:
	var from := 0
	for stop: int in LiftService.STOPS:
		if absf(_player.global_position.y - LiftFront.frame(2, stop).origin.y) < 1.0:
			from = stop
	var front: LiftFront
	for node in root.find_children("Lift2Floor%d" % from, "", true, false):
		if not node.is_queued_for_deletion():
			front = node
	_player.global_position = front.global_transform * Vector3(0.7, 0.1, 1.1)
	await _physics(20)
	var panel := front.get_node("LiftCall2") as LiftCallPanel
	_check(_player.focus_target() == panel and panel.prompt().contains("Ride"), "the panel's in reach")
	panel.interact(_player)
	await _physics(3)
	var buttons := root.find_child("FloorPanel", true, false) as FloorPanel
	if buttons == null:
		return false
	buttons.press(to)
	await _wait(2.0)
	await _until(func() -> bool: return not _loader.is_busy(), 30.0)
	await _physics(30)
	var there := LiftService.landing(to).origin
	return _player.global_position.distance_to(there) < 0.8 and _loader.current == (FloorTwo.AREA if to == 2 else "megablock")


## Walks (runs) through each point in turn, by the controls. False if it
## doesn't get there.
func _walk(points: Array, seconds := 14.0) -> bool:
	var got_there := true
	for point: Vector2 in points:
		var left := seconds
		while left > 0.0:
			var to := point - _flat(_here())
			if to.length() < 0.3:
				break
			_player._pivot.rotation.y = atan2(-to.x, -to.y)
			Input.action_press("move_forward")
			Input.action_press("sprint")
			_player.stats.stamina = 100.0
			_player.stats.health = maxf(_player.stats.health, 60.0)
			await physics_frame
			left -= 1.0 / Engine.physics_ticks_per_second
		if left <= 0.0:
			got_there = false
			break
	Input.action_release("move_forward")
	Input.action_release("sprint")
	await _physics(12)
	if not got_there and seconds > 5.0:
		print("  stuck at %.2v" % _here())
	return got_there


func _here() -> Vector3:
	return LiftWorks.find(self).to_local(_player.global_position)


func _flat(at: Vector3) -> Vector2:
	return Vector2(at.x, at.z)


func _on_the_map(rat: SubRat) -> bool:
	var spot := NavigationServer3D.map_get_closest_point(rat.nav_map, rat.home)
	return _flat(spot).distance_to(_flat(rat.home)) < 0.6 and absf(spot.y - rat.home.y) < 0.8


func _travel(area: String) -> void:
	_loader.travel(area)
	await _travelled(area)


func _travelled(area: String) -> void:
	await _until(func() -> bool: return _loader.current == area and not _loader.is_busy(), 30.0)
	_check(_loader.current == area, "in %s" % area)
	await _physics(5)


# --- Pictures ------------------------------------------------------------------------------

func _wants(title: String) -> bool:
	return _only.is_empty() or title.left(2) in _only


func _take_shots() -> void:
	for layer: String in ["QuestTracker", "Hud", "KinCounter", "HiveClockDisplay", "FlashlightGauge", "Nameplates"]:
		var node := _main.get_node_or_null(layer)
		if node and node is CanvasLayer:
			(node as CanvasLayer).visible = false
	var camera := Camera3D.new()
	camera.fov = 68.0
	_main.add_child(camera)
	var side := Megablock.side_frame(2)
	_player.set_physics_process(false)
	_player.visible = false
	# From outside, before and after.
	for spec: Array in [
		["20_front", 0, Vector3(20.5, 2.2, 20.5), Vector3(24.0, 4.2, 31.0)],
		["21_front_door", 0, Vector3(23.0, 1.7, 26.4), Vector3(24.4, 1.9, 31.0)],
		["22_lobby", 0, Vector3(1.6, 1.9, 34.5), Vector3(-0.4, 1.8, 44.0)],
		["23_front_running", 10, Vector3(20.5, 2.2, 20.5), Vector3(24.0, 4.2, 31.0)],
		["24_lobby_running", 10, Vector3(1.6, 1.9, 38.0), Vector3(-0.2, 1.8, 44.0)],
		["25_floor_one", 10, Vector3(3.4, FirstFloor.FLOOR_Y + 1.8, 18.4), Vector3(0.0, FirstFloor.FLOOR_Y + 1.5, 21.4)],
	]:
		if not _wants(spec[0]):
			continue
		_done_so_far(spec[1])
		for front in root.find_children("*", "", true, false):
			if front is LiftFront or front is LiftWorksFront:
				front.call("refresh")
		camera.make_current()
		camera.look_at_from_position(side * (spec[2] as Vector3), side * (spec[3] as Vector3))
		_player.global_position = camera.global_position + camera.global_basis.z * 3.0
		await _picture(spec[0])
	root.disable_3d = true
	for done: int in [0, 2, 4, 5, 10]:
		var mine := SHOTS.filter(func(shot: Array) -> bool: return shot[1] == done and _wants(shot[0]))
		if mine.is_empty():
			continue
		_done_so_far(done)
		if _loader.current != "megablock":
			_loader.leave()
			await _until(func() -> bool: return not _loader.is_busy(), 20.0)
		_loader.travel(LiftWorks.AREA)
		await _until(func() -> bool: return _loader.current == LiftWorks.AREA and not _loader.is_busy(), 60.0)
		var works := LiftWorks.find(self)
		camera.make_current()
		for shot: Array in mine:
			camera.look_at_from_position(works.to_global(shot[2]), works.to_global(shot[3]))
			_player.global_position = works.to_global(shot[2]) + Vector3(0.0, -1.0, 0.0) + camera.global_basis.z * 9.0
			await _picture(shot[0])
		if done == 5 and _wants("30_relays"):
			var board := RelayBoard.open_for(_player, func() -> void: pass)
			await _picture("30_relays")
			board.close()
		if done == 10 and _wants("31_levelling"):
			var test := LevellingGame.open_for(_player, works, func(_ok: bool) -> void: pass)
			await _picture("31_levelling")
			test.close()
		root.disable_3d = true
	if _wants("26_floor_two"):
		_done_so_far(10)
		_loader.travel(FloorTwo.AREA)
		await _until(func() -> bool: return _loader.current == FloorTwo.AREA and not _loader.is_busy(), 60.0)
		camera.look_at_from_position(side * Vector3(3.4, SecondFloor.FLOOR_Y + 1.8, 18.4), side * Vector3(0.0, SecondFloor.FLOOR_Y + 1.5, 21.4))
		await _picture("26_floor_two")
		root.disable_3d = true
	if _wants("32_panel"):
		_done_so_far(10)
		if _loader.current != "megablock":
			_loader.leave()
			await _until(func() -> bool: return not _loader.is_busy(), 20.0)
		var front := _main.find_child("Lift2Floor0", true, false) as LiftFront
		front.refresh()
		camera.look_at_from_position(side * Vector3(1.6, 1.9, 38.0), side * Vector3(-0.2, 1.8, 44.0))
		var panel := FloorPanel.open_for(_player, 0, front)
		await _picture("32_panel")
		panel.close()
	if _wants("33_ride"):
		root.disable_3d = false
		var ride := RideScreen.lift(0.0, 2.0)
		_main.add_child(ride)
		ride.show_card("Floor 2", "Kronos Kings territory")
		ride.progress(1.0, ride.seconds)
		for part: float in [0.1, 0.45, 0.97]:
			ride.set_process(false)
			ride._running.kill()
			(ride.stage as LiftRide).move(part, 0.1)
			await _picture("33_ride_%d" % int(part * 100.0))


## The first `count` of FLAGS set, and no others.
func _done_so_far(count: int) -> void:
	for i in FLAGS.size():
		DialogueState.flags.erase(FLAGS[i])
		if i < count:
			DialogueState.set_flag(FLAGS[i])
	LiftWorks.state = {}


func _picture(title: String) -> void:
	root.disable_3d = false
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [_shots, title], 0.9)
	print(title)


# --- Waiting --------------------------------------------------------------------------------

func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _physics(count: int) -> void:
	for i in count:
		await physics_frame


func _until(done: Callable, seconds: float) -> void:
	var left := seconds
	while left > 0.0 and not done.call():
		await physics_frame
		left -= 1.0 / Engine.physics_ticks_per_second


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  WRONG ") + what)
	if not ok:
		_failed += 1
