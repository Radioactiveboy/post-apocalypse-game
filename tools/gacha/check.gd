extends SceneTree
## Checks the gacha alley in the real game scene: the machines and what's in
## them, paying, finishing sets, swapping spares, the cabinet, the jingles in
## a power cut and the townsfolk's spots. Exits with 1 if anything's wrong.
## With a real renderer it can save pictures too:
##
##     godot --headless --path . --script res://tools/gacha/check.gd
##     godot --path . --script res://tools/gacha/check.gd -- shots=/tmp/gacha-shots
##     (and again with --rendering-method gl_compatibility)

## Where to stand, and what to look at, in the alley's own space.
const VIEWS := {
	"front": [Vector3(0.6, 2.2, -8.4), Vector3(0.0, 3.9, 0.0), 62.0],
	"front_side": [Vector3(6.0, 1.7, -6.0), Vector3(-0.4, 3.2, 1.0), 62.0],
	"inside": [Vector3(-1.5, 1.7, 0.2), Vector3(0.6, 1.5, 7.0), 74.0],
	"left": [Vector3(-0.8, 1.6, 6.3), Vector3(-3.7, 1.5, 2.4), 70.0],
	"right": [Vector3(0.9, 1.6, 0.9), Vector3(4.0, 1.5, 4.6), 70.0],
	"back": [Vector3(0.9, 1.6, 5.1), Vector3(0.3, 1.6, 8.4), 70.0],
	"cabinet": [Vector3(-0.45, 1.6, 6.35), Vector3(-0.45, 1.5, 8.4), 62.0],
	"machine": [Vector3(-1.75, 1.45, 2.4), Vector3(-3.4, 1.05, 2.43), 62.0],
	"out": [Vector3(1.6, 1.7, 7.3), Vector3(-0.6, 1.8, 0.0), 72.0],
}

var _shots := ""
var _only := ""
var _failed := 0
var _player: Node3D
var _alley: GachaAlley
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
	_alley = GachaAlley.find(self)
	await _frames(10)
	if _shots != "":
		await _take_shots()
		quit(0)
		return
	_check_goods()
	await _check_machine()
	_check_sets()
	await _check_room()
	print("Gacha alley: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _check_goods() -> void:
	_check(GachaCollection.size() == 36, "thirty-six things to find")
	var bare: Array[String] = []
	for set_id: String in GachaSets.ids():
		for id: String in GachaSets.items(set_id):
			if GachaToys.mesh(id).get_surface_count() == 0 or GachaKit.picture(id) == null:
				bare.append(id)
	_check(bare.is_empty(), "all of them have a model and a picture %s" % [bare])
	seed(7)
	var tally := {}
	for i in 1900:
		var id := GachaSets.draw("folk_1")
		tally[id] = int(tally.get(id, 0)) + 1
	_check(tally.size() == 6 and tally["shimizu"] < tally["arata"] and tally["arata"] < tally["ozzo"], "the rare one's rare (%s)" % tally)


func _check_machine() -> void:
	var kin := Traders.KIN
	_check(GachaCollection.state.is_empty() and GachaCollection.found() == 0, "a new run starts with nothing")
	var machine := _alley.machines[0]
	_put(Vector3(-2.3, 0.05, machine.position.z), machine.position)
	await _physics(20)
	_check(_player.focus_target() == machine, "you can walk up to a machine (%s)" % _player.focus_target())
	_bag.remove(kin, _bag.count(kin))
	machine.interact(_player)
	var screen := get_first_node_in_group(GachaScreen.GROUP) as GachaScreen
	_check(screen.is_open() and _player.input_locked, "it opens up close")
	screen.next()
	_check(screen.step == GachaScreen.Step.READY and GachaCollection.found() == 0, "no Kin, no capsule")
	_bag.add(kin, 3)
	screen.next()
	_check(_bag.count(kin) == 2 and GachaCollection.found("folk_1") == 1, "a turn's one Kin, and it's yours at once")
	await _until(func() -> bool: return screen.step == GachaScreen.Step.HOLDING)
	_check(screen.step == GachaScreen.Step.HOLDING, "a capsule comes out")
	screen.next()
	await _until(func() -> bool: return screen.step == GachaScreen.Step.SHOWING)
	_check(screen.step == GachaScreen.Step.SHOWING, "and cracks open")
	screen.next()
	screen.next()
	screen.close()
	_check(not screen.is_open() and not _player.input_locked and GachaCollection.state["turns"] == 2, "you can walk off half way through a turn")
	await _frames(3)
	_alley.machines[1].interact(_player)
	_check(screen.is_open(), "and go straight to another machine")
	screen.close()
	await _frames(3)


func _check_sets() -> void:
	var kin := Traders.KIN
	GachaCollection.load_state({})
	_bag.add(kin, 200)
	var paid := 0
	var turns := 0
	while not GachaCollection.is_finished("charms") and turns < 150:
		paid += int(GachaCollection.turn("charms", _bag)["prize"])
		turns += 1
	_check(paid == GachaCollection.SET_PRIZE, "finishing a set pays %d Kin, once (%d turns)" % [paid, turns])
	_check(_alley.machines[5].prompt_info()["tag"] == "SET COMPLETE", "and its machine says so")
	GachaCollection.load_state({"have": {"rat": 4, "ozzo": 3}})
	_check(GachaCollection.spares() == 5, "second copies are spares")
	var got := GachaCollection.swap(_bag)
	_check(got["new"] and GachaCollection.found() == 3 and GachaCollection.spares() == 0, "five spares swap for something new")
	_check(GachaCollection.swap(_bag).is_empty(), "and not for fewer")
	# One short of the lot, with a full bag.
	var have := {}
	for set_id: String in GachaSets.ids():
		for id: String in GachaSets.items(set_id):
			have[id] = 1
	have.erase("cat")
	have["rat"] = 6
	GachaCollection.load_state({"have": have, "sets": ["folk_1", "folk_2", "vermin", "badges", "cards"]})
	_check(GachaCollection.swap(_bag)["prize"] == GachaCollection.SET_PRIZE + GachaCollection.ALL_PRIZE, "the last one pays for the whole collection")
	_check(_alley.cabinet.get_node("OnShow").has_node("cat") and _alley.cabinet.get_node("OnShow").has_node("gold_5"), "and the gold cat comes out")
	GachaCollection.load_state({"have": {"nonsense": 2, "rat": 1}, "sets": ["nope"]})
	_check(GachaCollection.found() == 1 and (GachaCollection.state["sets"] as Array).is_empty(), "a save with things that are gone still loads")
	GachaCollection.load_state({})
	call_group(GachaCollection.GROUP, "refresh")
	_check(not _alley.cabinet.get_node("OnShow").has_node("gold_5"), "a new run empties the cabinet")


func _check_room() -> void:
	# In at the front on foot, and all the way to the cabinet.
	_put(Vector3(-1.4, 0.05, -1.6), Vector3(-1.4, 0.0, 5.0))
	await _physics(5)
	for i in 230:
		_player.velocity = _alley.global_basis * Vector3(0.0, 0.0, 2.2)
		_player.move_and_slide()
		await physics_frame
	_check(_alley.to_local(_player.global_position).z > 6.4, "you can walk in past the island (z %.1f)" % _alley.to_local(_player.global_position).z)
	_put(Vector3(-0.45, 0.05, 6.8), Vector3(-0.45, 0.0, 8.4))
	await _physics(20)
	_check(_player.focus_target() == _alley.cabinet, "and look in the cabinet (%s)" % _player.focus_target())
	_alley.cabinet.interact(_player)
	var album := get_first_node_in_group(GachaAlbum.GROUP) as GachaAlbum
	_check(album.is_open() and album.picked == "ozzo", "the album opens with nothing in it")
	album.close()
	_put(Vector3(1.75, 0.05, 7.0), Vector3(1.75, 0.0, 8.4))
	await _physics(20)
	_check(_player.focus_target() == _alley.machines[-1], "the swap machine's in reach (%s)" % _player.focus_target())
	await _seconds(0.6)
	_check(_alley.is_playing(), "six tunes at once")
	_alley.get_node("DoorLamp").visible = false
	await _seconds(0.6)
	_check(not _alley.is_playing(), "but not in a power cut")
	_alley.get_node("DoorLamp").visible = true
	var spots := get_nodes_in_group(Townsfolk.SPOT_GROUP).filter(func(spot: Node) -> bool: return spot.get_meta("task", "") == "gacha")
	_check(spots.size() == 2, "townsfolk have somewhere to play")
	var map := _alley.get_world_3d().navigation_map
	var frame := _alley.global_transform
	for spot: Node3D in spots:
		var way := NavigationServer3D.map_get_path(map, frame * Vector3(0.0, 0.0, -5.0), spot.global_position, true)
		var off := way[-1].distance_to(spot.global_position) if not way.is_empty() else INF
		_check(off < 1.0, "and can get to it (%.1f m off)" % off)


# --- Pictures ---------------------------------------------------------------------------

func _take_shots() -> void:
	seed(3)
	var have := {}
	for set_id: String in GachaSets.ids():
		var things := GachaSets.items(set_id)
		for i in things.size():
			if set_id in ["charms", "folk_1"] or (i * 7 + set_id.length()) % 3 != 0:
				have[things[i]] = 1 + (i % 3)
	GachaCollection.load_state({"have": have, "sets": ["charms", "folk_1"]})
	call_group(GachaCollection.GROUP, "refresh")
	_bag.add(Traders.KIN, 40)
	_put(Vector3(-0.8, 0.05, 5.9), Vector3(-0.8, 0.0, 0.0))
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
		camera.global_position = _alley.to_global(VIEWS[view][0])
		camera.look_at(_alley.to_global(VIEWS[view][1]))
		camera.make_current()
		await _save(view)
	if _only != "" and not "screen" in _only:
		return
	_alley.machines[0].interact(_player)
	var screen := get_first_node_in_group(GachaScreen.GROUP) as GachaScreen
	await _save("screen_ready")
	GachaCollection.state["have"].erase("shimizu")
	seed(1)
	screen.next()
	await _until(func() -> bool: return screen.step == GachaScreen.Step.HOLDING)
	await _save("screen_capsule")
	screen._got = {"item": "shimizu", "new": true, "prize": 10}
	GachaCollection.state["have"]["shimizu"] = 1
	screen.next()
	await _until(func() -> bool: return screen.step == GachaScreen.Step.SHOWING)
	await _seconds(0.5)
	await _save("screen_toy")
	screen.close()
	await _frames(3)
	_alley.machines[-1].interact(_player)
	await _save("screen_swap")
	screen.close()
	await _frames(3)
	_alley.cabinet.interact(_player)
	(get_first_node_in_group(GachaAlbum.GROUP) as GachaAlbum).pick("rat")
	await _save("screen_album")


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
	_player.global_position = _alley.to_global(at)
	_player.velocity = Vector3.ZERO
	var way := _alley.to_global(look) - _player.global_position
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
