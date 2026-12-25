extends SceneTree
## Checks Unclaimed Effects in the real game scene: the dispensers and what's in
## the tins, paying, closing files, handing in issue, the rack, the hum in a
## power cut and the townsfolk's spots. Exits with 1 if anything's wrong.
## With a real renderer it can save pictures too:
##
##     godot --headless --path . --script res://tools/unclaimed/check.gd
##     godot --path . --script res://tools/unclaimed/check.gd -- shots=/tmp/unclaimed-shots
##     (and again with --rendering-method gl_compatibility)

## Where to stand, and what to look at, in the office's own space.
const VIEWS := {
	"front": [Vector3(0.6, 2.0, -8.4), Vector3(0.0, 3.6, 0.0), 62.0],
	"front_side": [Vector3(6.0, 1.7, -6.0), Vector3(-0.4, 3.2, 1.0), 62.0],
	"inside": [Vector3(-1.2, 1.7, 0.3), Vector3(0.5, 1.9, 7.0), 76.0],
	"left": [Vector3(0.6, 1.65, 6.9), Vector3(-3.6, 1.5, 3.0), 70.0],
	"right": [Vector3(-0.8, 1.65, 1.0), Vector3(4.0, 1.6, 4.6), 70.0],
	"back": [Vector3(0.9, 1.65, 4.9), Vector3(0.4, 1.6, 8.4), 72.0],
	"rack": [Vector3(-0.35, 1.55, 5.7), Vector3(-0.35, 1.6, 8.4), 66.0],
	"photographs": [Vector3(-2.4, 1.6, 6.5), Vector3(-2.35, 1.6, 8.4), 62.0],
	"clothes": [Vector3(-1.3, 1.6, 1.0), Vector3(0.4, 3.9, 4.6), 75.0],
	"dispenser": [Vector3(-1.6, 1.5, 3.6), Vector3(-3.3, 1.15, 4.1), 62.0],
	"out": [Vector3(1.7, 1.7, 7.0), Vector3(-0.6, 1.8, 0.0), 74.0],
}

var _shots := ""
var _only := ""
var _failed := 0
var _player: Node3D
var _office: UnclaimedOffice
var _bag: Inventory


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
	root.disable_3d = true
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	_player = current_scene.get_node("Player")
	_bag = _player.inventory
	_office = UnclaimedOffice.find(self)
	await _frames(10)
	if _shots != "":
		await _take_shots()
		quit(0)
		return
	_check_goods()
	await _check_machine()
	_check_files()
	await _check_room()
	print("Unclaimed Effects: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _check_goods() -> void:
	_check(UnclaimedLedger.size() == 36, "thirty-six things to find")
	var bare: Array[String] = []
	for id: String in _everything() + UnclaimedFiles.ISSUE.keys():
		if UnclaimedThings.mesh(id).get_surface_count() == 0 or UnclaimedKit.picture(id) == null:
			bare.append(id)
	_check(bare.is_empty(), "all of them have a model and a picture %s" % [bare])


func _check_machine() -> void:
	var kin := Traders.KIN
	_check(UnclaimedLedger.state.is_empty() and UnclaimedLedger.found() == 0, "a new run starts with nothing")
	var machine := _office.dispensers[0]
	_put(Vector3(-2.0, 0.05, machine.position.z), machine.position)
	await _physics(20)
	_check(_player.focus_target() == machine, "you can walk up to a dispenser (%s)" % _player.focus_target())
	_bag.remove(kin, _bag.count(kin))
	machine.interact(_player)
	var screen := get_first_node_in_group(UnclaimedScreen.GROUP) as UnclaimedScreen
	_check(screen.is_open() and _player.input_locked, "it opens up close")
	screen.next()
	_check(screen.step == UnclaimedScreen.Step.READY and UnclaimedLedger.state.is_empty(), "no Kin, no tin")
	_bag.add(kin, 3)
	screen.next()
	_check(_bag.count(kin) == 2 and UnclaimedLedger.found("krail") + UnclaimedLedger.issue() == 1, "a tin's one Kin, and it's yours at once")
	await _until(func() -> bool: return screen.step == UnclaimedScreen.Step.HOLDING)
	_check(screen.step == UnclaimedScreen.Step.HOLDING, "a tin comes out")
	screen.next()
	await _until(func() -> bool: return screen.step == UnclaimedScreen.Step.SHOWING)
	_check(screen.step == UnclaimedScreen.Step.SHOWING, "and opens")
	screen.next()
	screen.next()
	screen.close()
	_check(not screen.is_open() and not _player.input_locked and UnclaimedLedger.state["tins"] == 2, "you can walk off half way through the next")
	await _frames(3)
	_office.dispensers[1].interact(_player)
	_check(screen.is_open(), "and go straight to another one")
	screen.close()
	await _frames(3)


func _check_files() -> void:
	var kin := Traders.KIN
	UnclaimedLedger.load_state({})
	seed(7)
	_bag.add(kin, 200)
	var paid := 0
	var tins := 0
	var things := 0
	while not UnclaimedLedger.is_closed("dray") and tins < 150:
		var got := UnclaimedLedger.buy("dray", _bag)
		paid += int(got["paid"])
		things += 0 if got["issue"] else 1
		tins += 1
	_check(things == 6 and UnclaimedLedger.issue() == tins - 6, "nothing of anybody's turns up twice (%d tins)" % tins)
	_check(paid == UnclaimedLedger.CLOSING, "closing a file pays %d Kin, once" % paid)
	_check(_office.dispensers[5].prompt_info()["tag"] == "FILE CLOSED", "and its dispenser says so")
	var purse := _bag.count(kin)
	_check(UnclaimedLedger.buy("dray", _bag).is_empty() and _bag.count(kin) == purse, "it won't sell you any more tins")
	_check(_office.rack.get_node("OnShow").has_node("candle_5"), "there's a candle lit for them")
	UnclaimedLedger.load_state({"found": ["ring"], "issue": 5})
	var got := UnclaimedLedger.hand_in(_bag)
	_check(not got["issue"] and UnclaimedLedger.found() == 2 and UnclaimedLedger.issue() == 0, "five pieces of issue get you something of somebody's")
	_check(UnclaimedLedger.hand_in(_bag).is_empty(), "and fewer don't")
	# One short of the lot.
	var most := _everything()
	most.erase("shoe")
	UnclaimedLedger.load_state({"found": most, "issue": 5, "closed": ["krail", "vey", "renn", "nishida", "stack"]})
	_check(UnclaimedLedger.hand_in(_bag)["paid"] == UnclaimedLedger.CLOSING + UnclaimedLedger.ALL_CLOSED, "the last one pays for them all")
	_check(_office.rack.get_node("OnShow").has_node("altar") and _office.rack.get_node("OnShow").has_node("shoe"), "and the altar's lit")
	UnclaimedLedger.load_state({"found": ["nonsense", "ring"], "closed": ["nobody"]})
	_check(UnclaimedLedger.found() == 1 and (UnclaimedLedger.state["found"] as Array).size() == 1 and (UnclaimedLedger.state["closed"] as Array).is_empty(), "a save with things that are gone still loads")
	UnclaimedLedger.load_state({})
	call_group(UnclaimedLedger.GROUP, "refresh")
	_check(not _office.rack.get_node("OnShow").has_node("altar"), "a new run empties the rack")


func _check_room() -> void:
	# In at the front on foot, and all the way to the rack.
	_put(Vector3(-1.1, 0.05, -1.6), Vector3(-1.1, 0.0, 5.0))
	await _physics(5)
	for i in 230:
		_player.velocity = _office.global_basis * Vector3(0.0, 0.0, 2.2)
		_player.move_and_slide()
		await physics_frame
	_check(_office.to_local(_player.global_position).z > 6.4, "you can walk in past the table (z %.1f)" % _office.to_local(_player.global_position).z)
	_put(Vector3(-0.45, 0.05, 6.6), Vector3(-0.45, 0.0, 8.4))
	await _physics(20)
	_check(_player.focus_target() == _office.rack, "and look at the rack (%s)" % _player.focus_target())
	_office.rack.interact(_player)
	var book := get_first_node_in_group(UnclaimedBook.GROUP) as UnclaimedBook
	_check(book.is_open() and book.picked == "lamp_tag", "which opens with nothing on it")
	book.close()
	_put(Vector3(2.75, 0.05, 6.9), Vector3(2.75, 0.0, 8.4))
	await _physics(20)
	_check(_player.focus_target() == _office.dispensers[-1], "the hopper's in reach (%s)" % _player.focus_target())
	await _seconds(0.6)
	_check(_office.is_humming(), "the room hums")
	_office.get_node("DoorLamp").visible = false
	await _seconds(0.6)
	_check(not _office.is_humming(), "but not in a power cut")
	_office.get_node("DoorLamp").visible = true
	var spots := get_nodes_in_group(Townsfolk.SPOT_GROUP).filter(func(spot: Node) -> bool: return spot.get_meta("task", "") == "unclaimed")
	_check(spots.size() == 2, "townsfolk have drawers to go through")
	var map := _office.get_world_3d().navigation_map
	var frame := _office.global_transform
	for spot: Node3D in spots:
		var way := NavigationServer3D.map_get_path(map, frame * Vector3(0.0, 0.0, -5.0), spot.global_position, true)
		var off := way[-1].distance_to(spot.global_position) if not way.is_empty() else INF
		_check(off < 1.0, "and can get to them (%.1f m off)" % off)


func _everything() -> Array:
	var all := []
	for hand: String in UnclaimedFiles.ids():
		all += UnclaimedFiles.items(hand)
	return all


# --- Pictures ---------------------------------------------------------------------------

func _take_shots() -> void:
	seed(3)
	var found := []
	for hand: String in UnclaimedFiles.ids():
		var things := UnclaimedFiles.items(hand)
		for i in things.size():
			if hand in ["krail", "nishida"] or (i * 7 + hand.length()) % 3 != 0:
				found.append(things[i])
	UnclaimedLedger.load_state({"found": found, "closed": ["krail", "nishida"], "issue": 7})
	call_group(UnclaimedLedger.GROUP, "refresh")
	_bag.add(Traders.KIN, 40)
	_put(Vector3(-1.2, 0.05, 5.9), Vector3(-0.8, 0.0, 0.0))
	_player.visible = false
	for layer in current_scene.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	var camera := Camera3D.new()
	current_scene.add_child(camera)
	await _seconds(2.0)
	for view: String in VIEWS:
		if _only != "" and not view in _only.split(","):
			continue
		camera.fov = VIEWS[view][2]
		camera.global_position = _office.to_global(VIEWS[view][0])
		camera.look_at(_office.to_global(VIEWS[view][1]))
		camera.make_current()
		await _save(view)
	if _only == "" or "altar" in _only:
		var state := UnclaimedLedger.state.duplicate(true)
		UnclaimedLedger.load_state({"found": _everything(), "closed": UnclaimedFiles.ids()})
		call_group(UnclaimedLedger.GROUP, "refresh")
		camera.fov = VIEWS["back"][2]
		camera.global_position = _office.to_global(VIEWS["back"][0])
		camera.look_at(_office.to_global(VIEWS["back"][1]))
		camera.make_current()
		await _save("altar")
		UnclaimedLedger.load_state(state)
		call_group(UnclaimedLedger.GROUP, "refresh")
	if _only != "" and not "screen" in _only:
		return
	_office.dispensers[1].interact(_player)
	var screen := get_first_node_in_group(UnclaimedScreen.GROUP) as UnclaimedScreen
	await _save("screen_ready")
	# Fixed, so that it's always the last of Vey's and never a spoon.
	UnclaimedLedger.load_state({"found": found.filter(func(id: String) -> bool: return UnclaimedFiles.hand_of(id) != "vey") + ["glove", "goggles", "flask", "brass_bull", "slag_bead"], "closed": ["krail", "nishida"], "issue": 5})
	while not UnclaimedLedger.has("ring"):
		screen.step = UnclaimedScreen.Step.READY
		screen.next()
	await _until(func() -> bool: return screen.step == UnclaimedScreen.Step.HOLDING)
	await _save("screen_tin")
	screen.next()
	await _until(func() -> bool: return screen.step == UnclaimedScreen.Step.SHOWING)
	await _seconds(0.5)
	await _save("screen_thing")
	screen.close()
	await _frames(3)
	_office.dispensers[-1].interact(_player)
	await _save("screen_hopper")
	screen.close()
	await _frames(3)
	_office.rack.interact(_player)
	(get_first_node_in_group(UnclaimedBook.GROUP) as UnclaimedBook).pick("teacup")
	await _save("screen_book")


func _save(shot: String) -> void:
	root.disable_3d = false
	await _frames(4)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_shots.path_join(shot + ".png"))
	print(shot)
	root.disable_3d = true  # (Slow without a GPU.)


# --- Helpers ----------------------------------------------------------------------------

func _check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failed += 1


func _put(at: Vector3, look: Vector3) -> void:
	_player.global_position = _office.to_global(at)
	_player.velocity = Vector3.ZERO
	var way := _office.to_global(look) - _player.global_position
	_player.rotation.y = atan2(-way.x, -way.z)


func _until(done: Callable) -> void:
	var limit := Time.get_ticks_msec() + 8000
	while not done.call() and Time.get_ticks_msec() < limit:
		await process_frame


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _physics(count: int) -> void:
	for i in count:
		await physics_frame


func _seconds(time: float) -> void:
	await create_timer(time).timeout
