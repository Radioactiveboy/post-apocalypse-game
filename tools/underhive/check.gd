extends SceneTree
## Plays "Below the Baseline" through in the real game scene, on foot: Goro's
## plate, down the hole, both sluices, the drained main, the culvert, the brood
## mother, back up and paid. Exits with 1 if anything's wrong. With a real
## renderer it can save pictures too:
##
##     godot --headless --fixed-fps 60 --path . --script res://tools/underhive/check.gd
##     godot --path . --script res://tools/underhive/check.gd -- shots=/tmp/sewers
##     (and again with --rendering-method gl_compatibility; only=03,12 for some)

## name, wheels open, where the camera is, what it looks at, flashlight.
const SHOTS: Array = [
	["01_landing", 0, Vector3(1.2, 2.0, -0.7), Vector3(-0.3, 1.7, -5.0)],
	["02_main_flooded", 0, Vector3(1.0, 1.9, -7.0), Vector3(-16.0, 0.4, -11.5)],
	["03_main_east", 0, Vector3(-8.5, 2.6, -14.9), Vector3(14.0, 0.2, -10.0)],
	["04_outfall", 0, Vector3(-19.5, 1.7, -8.4), Vector3(-30.0, 0.2, -11.5)],
	["05_nezu", 0, Vector3(-14.9, 1.8, -4.3), Vector3(-18.6, 1.1, -2.0)],
	["06_filter_hall", 0, Vector3(-9.0, 1.9, -17.6), Vector3(-11.0, 1.0, -27.0)],
	["07_filter_wheel", 0, Vector3(-8.4, 1.7, -26.0), Vector3(-10.3, 0.9, -28.4)],
	["08_pump_room", 0, Vector3(20.8, 2.1, -17.8), Vector3(13.6, 0.9, -24.0)],
	["09_steps_flooded", 0, Vector3(18.6, 2.0, -6.8), Vector3(26.0, -0.8, -9.8)],
	["10_steps_drained", 2, Vector3(18.6, 2.0, -6.8), Vector3(26.0, -1.6, -9.8)],
	["11_main_drained", 2, Vector3(3.0, -0.6, -11.6), Vector3(32.0, -1.0, -11.0)],
	["12_culvert", 2, Vector3(33.6, -1.0, -11.2), Vector3(46.0, -1.6, -11.0)],
	["13_nest", 2, Vector3(51.8, 0.1, -12.2), Vector3(61.0, -1.8, -10.4)],
	["14_shaft", 2, Vector3(66.0, 0.2, -12.4), Vector3(74.0, -3.4, -10.6)],
	["15_raise", 0, Vector3(-25.4, 1.7, -8.0), Vector3(-28.2, 1.6, -6.0)],
	["17_filter_door", 0, Vector3(-7.0, 1.8, -10.6), Vector3(-10.4, 1.4, -16.0)],
	["16_door_418", 0, Vector3(9.9, 1.7, -8.6), Vector3(7.3, 1.5, -6.0)],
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
	print("Sewers: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _play() -> void:
	var quests: QuestLog = _player.quests
	for flag: String in ["toilets_job", "toilets_clear", "toilets_paid"]:
		DialogueState.set_flag(flag)
	await _travel(BoozerToilets.AREA)
	_check(not _main.find_child("WayDown", true, false), "no going down through a bolted plate")
	await _travel(BaselineBoozer.AREA)
	var lines := DialogueLibrary.get_conversation("boozer_landlord")
	_check(lines["plate_job"]["quest"] == ["below_baseline", "go_down"], "Goro has the job")
	DialogueState.set_flag("sewers_job")
	quests.set_stage("below_baseline", "go_down")
	await _travel(BoozerToilets.AREA)
	_check(_main.find_child("Hatch", true, false) != null, "there's a hatch in the plate")
	var way := _main.find_child("WayDown", true, false) as AreaDoor
	_player.global_position = way.global_position + Vector3(-1.3, 0.1, 0.8)
	await _physics(20)
	_check(_player.focus_target() == way, "and it can be climbed down")
	way.interact(_player)
	await _travelled(Sewers.AREA)
	var sewers := Sewers.find(self)
	_check(quests.stage("below_baseline") == "sluices", "down it, and the job moves on")
	_check(sewers.mother == null and sewers.rats.size() == 4, "the nest's under water")
	for rat in sewers.rats:
		_check(_on_the_map(rat), "%s has floor to run on" % rat.name)
	# All of it on foot, the rats dealt with as they're met.
	_check(await _walk([Vector2(0.0, -6.8), Vector2(-16.8, -6.9), Vector2(-17.0, -4.0)]), "to Nezu's room")
	_check(_player.focus_target() is NpcTalkZone, "who can be talked to")
	_check(await _walk([Vector2(-17.0, -6.9), Vector2(21.3, -6.9)]), "along to the steps")
	_check(not await _walk([Vector2(21.3, -8.6)], 2.0), "which are chained off")
	_check(not await _walk([Vector2(16.0, -6.9), Vector2(16.0, -9.0)], 3.0) and _here().y > -0.3, "nobody falls in")
	_check(await _walk([Vector2(12.0, -6.9), Vector2(12.0, -15.0), Vector2(8.0, -15.0)]), "over the east bridge")
	_check(not await _walk([Vector2(0.0, -15.0)], 3.0), "the far walk's fallen in")
	await _kill(sewers, "PumpRat")
	_check(await _walk([Vector2(16.0, -15.0), Vector2(16.0, -19.0), Vector2(19.4, -20.5), Vector2(19.7, -24.6)]), "through the pump room")
	await _turn(sewers, "pumps")
	_check(is_equal_approx(sewers.water_level(), Sewers.LEVELS[1]) and not Sewers.is_drained(), "one wheel lets half of it out")
	await _kill(sewers, "FilterRat")
	_check(await _walk([Vector2(19.4, -20.5), Vector2(16.0, -19.0), Vector2(16.0, -15.0), Vector2(12.0, -15.0), Vector2(12.0, -6.9), Vector2(-6.0, -6.9), Vector2(-6.0, -15.0), Vector2(-10.0, -15.0), Vector2(-10.0, -27.3)]), "round to the filter hall")
	await _turn(sewers, "filter")
	_check(is_equal_approx(sewers.water_level(), Sewers.LEVELS[2]) and quests.stage("below_baseline") == "nest", "the other empties it")
	_check(sewers.mother != null and sewers.rats.size() == 7 and _on_the_map(sewers.mother), "there's something in the culvert")
	_check(await _walk([Vector2(-10.0, -15.0), Vector2(-6.0, -15.0), Vector2(-6.0, -6.9), Vector2(21.3, -6.9), Vector2(21.3, -8.45), Vector2(27.0, -8.45), Vector2(28.0, -11.0)]) and _here().y < -2.4, "down the steps")
	_check(await _walk([Vector2(-28.0, -11.0), Vector2(30.0, -11.0)], 60.0), "the length of the bottom")
	_check(await _walk([Vector2(45.0, -11.0), Vector2(49.0, -11.0)]), "through the culvert")
	var before: float = _player.stats.health
	_player.global_position = sewers.to_global(sewers.cave(0.5, 9.0, 0.1))
	await _until(func() -> bool: return _player.stats.health < before, 12.0)
	_check(sewers.mother.is_engaged() and _player.stats.health < before, "the nest comes for you")
	_check(sewers.mother.max_health > 100.0 and sewers.mother.nameplate_info()["title"] == "Brood Mother", "and she's a big one")
	_player.stats.health = 100.0
	await _kill(sewers, "NestRat")
	await _kill(sewers, Sewers.MOTHER)
	_check(quests.stage("below_baseline") == "report", "she's dead, and that's the job")
	_check(await _walk([_flat(sewers.cave(-3.4, 14.5)), _flat(sewers.cave(-1.0, 20.8))]), "past the nest to the shaft")
	await _until(func() -> bool: return DialogueState.has_flag("sewers_called"), 3.0)
	_check(DialogueState.has_flag("sewers_called"), "something calls")
	_check(not await _walk([_flat(sewers.cave(-1.0, 26.0))], 3.0) and _here().y > -3.0, "nobody falls down that either")
	for id: String in sewers._stashes:
		_check(not sewers._stashes[id].contents.is_empty() and Array(sewers._stashes[id].contents.keys()).all(func(item: String) -> bool: return Items.DEFS.has(item)), "something in the %s stash" % id)
	_player.global_position = sewers.arrival().origin
	await _physics(20)
	(sewers.get_node("Exit") as AreaDoor).interact(_player)
	await _travelled(BoozerToilets.AREA)
	_check(_player.global_position.distance_to(BoozerToilets.find(self).to_global(BoozerToilets.HOLE)) < 2.5, "out of the hole")
	# And again: it's as it was left.
	await _travel(Sewers.AREA)
	sewers = Sewers.find(self)
	_check(Sewers.is_drained() and sewers.rats.size() == 7 and sewers.rats.all(func(rat: SubRat) -> bool: return rat.is_dead()), "it stays drained, and they stay dead")
	_check(quests.stage("below_baseline") == "report", "Goro's still to be told")


# --- Doing things ------------------------------------------------------------------------

func _turn(sewers: Sewers, id: String) -> void:
	var wheel: SluiceWheel = sewers.wheels[id]
	await _physics(5)
	_check(_player.focus_target() == wheel.spot, "the %s wheel's in reach" % id)
	for i in SluiceWheel.TURNS:
		wheel._turn(_player)
		await _until(func() -> bool: return not wheel._busy, 4.0)
	_check(wheel.is_open, "and turns")
	await _wait(10.0)


func _kill(sewers: Sewers, prefix: String) -> void:
	for rat in sewers.rats:
		if String(rat.name).begins_with(prefix) and not rat.is_dead():
			rat.stats.damage(1000.0)
	await _physics(5)
	_player.stats.health = _player.stats.max_health


## Walks (runs) through each point in turn, by the controls. False if it
## doesn't get there.
func _walk(points: Array, seconds := 40.0) -> bool:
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
	return Sewers.find(self).to_local(_player.global_position)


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

func _take_shots() -> void:
	for layer: String in ["QuestTracker", "Hud", "KinCounter", "HiveClockDisplay", "FlashlightGauge", "Nameplates"]:
		var node := _main.get_node_or_null(layer)
		if node and node is CanvasLayer:
			(node as CanvasLayer).visible = false
	var camera := Camera3D.new()
	camera.fov = 68.0
	_main.add_child(camera)
	if _only.is_empty() or "00" in _only:
		DialogueState.set_flag("toilets_clear")
		DialogueState.set_flag("toilets_paid")
		DialogueState.set_flag("sewers_job")
		await _travel(BoozerToilets.AREA)
		_player.set_physics_process(false)
		_player.visible = false
		var hole := (_main.find_child("WayDown", true, false) as Node3D).get_parent_node_3d().to_global(BoozerToilets.HOLE)
		camera.make_current()
		camera.look_at_from_position(hole + Vector3(-1.5, 1.6, 1.5), hole)
		await _picture("00_hatch")
	for open: int in [0, 2]:
		Sewers.state = {"wheels": {"filter": true, "pumps": true}} if open else {}
		if _loader.current != "megablock":
			_loader.leave()
			await _until(func() -> bool: return not _loader.is_busy(), 20.0)
		var mine := SHOTS.filter(func(shot: Array) -> bool: return shot[1] == open and (_only.is_empty() or (shot[0] as String).left(2) in _only))
		if mine.is_empty():
			continue
		_loader.travel(Sewers.AREA)
		await _until(func() -> bool: return _loader.current == Sewers.AREA and not _loader.is_busy(), 60.0)
		var sewers := Sewers.find(self)
		_player.set_physics_process(false)
		_player.visible = false
		camera.make_current()
		for shot: Array in mine:
			camera.look_at_from_position(sewers.to_global(shot[2]), sewers.to_global(shot[3]))
			_player.global_position = sewers.to_global(shot[2]) + Vector3(0.0, -1.0, 0.0) + camera.global_basis.z * 9.0
			await _picture(shot[0])
		root.disable_3d = true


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
