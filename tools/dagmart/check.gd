extends SceneTree
## Checks the Dag-Mart in the real game scene: trading, the doors, that it
## stays open through curfew, the morning's delivery, and what Minato can be
## talked into. Exits with 1 if anything's wrong. With a real renderer it can
## save pictures too:
##
##     godot --headless --fixed-fps 60 --path . --script res://tools/dagmart/check.gd
##     godot --path . --script res://tools/dagmart/check.gd -- shots=/tmp/mart-shots
##     (and again with --rendering-method gl_compatibility)

const NIGHT := 5.5
const MORNING := 8.5

var _shots := ""
var _only := ""
var _failed := 0
var _player: Node3D
var _shop: DagMart
var _clock: HiveClock
var _camera: Camera3D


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
	await _check_day()
	await _check_customer()
	await _check_night()
	await _check_talk()
	print("Dag-Mart: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _new_game() -> void:
	root.disable_3d = true  # (Until there's a picture to take.)
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	_player = current_scene.get_node("Player")
	_clock = HiveClock.find(self)
	_shop = DagMart.find(self)
	await _frames(10)


func _clerk() -> Node3D:
	for npc: Node in get_nodes_in_group("npcs"):
		if npc.get("display_name") == "Minato":
			return npc
	return null


func _check_day() -> void:
	print("- day")
	var bag: Inventory = _player.inventory
	var stock := Traders.stock("dagmart")
	for id: String in stock:
		_check(Items.DEFS.has(id) and ItemIcons.icons.has(id), "%s exists and has art" % id)
	bag.add(Traders.KIN, 60)
	_check(Traders.buy("dagmart", "dag_bento", 2, bag) == 2 and int(stock["dag_bento"]) == 6, "he sells bento, %d Kin each" % Traders.buy_price("dagmart", "dag_bento"))
	_check(Traders.buy_price("dagmart", "water") > Traders.buy_price("water", "water") if Traders.stock("water").has("water") else true, "at worse prices than the water man")
	_check(Traders.buys("dagmart", "canned_food") and not Traders.buys("dagmart", "scrap"), "he buys food, not scrap")
	_check(Traders.sell_price("dagmart", "canned_food") < Traders.buy_price("dagmart", "canned_food"), "for less than he sells it")
	_check(NpcErrands.is_open(self, "buy_basics"), "townsfolk can shop there")
	_check(not DialogueState.has_flag("dagmart_night"), "it's day")
	_check(_shop.doors.opened == 0.0, "the doors are shut")
	# In at the door on foot.
	_put(Vector3(1.05, 0.05, -1.7))
	await _physics(5)
	for i in 100:
		_player.velocity = _shop.global_basis * Vector3(0.0, 0.0, 2.2)
		_player.move_and_slide()
		await physics_frame
	_check(_shop.to_local(_player.global_position).z > 1.2, "they open, and you can walk in (z %.1f)" % _shop.to_local(_player.global_position).z)
	_put(Vector3(DagMart.COUNTER_X - 0.6, 0.05, DagMart.CLERK_Z))
	await _physics(70)
	_check(_shop.doors.opened == 0.0, "and they shut behind you")
	var facing: Node = _player.focus_target()
	_check(facing != null and facing.get_parent().get("display_name") == "Minato", "you can talk to Minato over the counter (%s)" % facing)
	# Every aisle's wide enough to walk down.
	for aisle: Array in [[Vector3(-2.3, 0.05, 2.0), Vector3(0.0, 0.0, 1.0)], [Vector3(-0.34, 0.05, 2.0), Vector3(0.0, 0.0, 1.0)], [Vector3(1.7, 0.05, 2.0), Vector3(0.0, 0.0, 1.0)], [Vector3(-2.2, 0.05, 6.75), Vector3(1.0, 0.0, 0.0)]]:
		_put(aisle[0])
		await _physics(3)
		for i in 90:
			_player.velocity = _shop.global_basis * (aisle[1] as Vector3) * 3.0
			_player.move_and_slide()
			await physics_frame
		var gone := _shop.to_local(_player.global_position).distance_to(aisle[0])
		_check(gone > 3.0, "you can walk the aisle at %s (%.1f m)" % [aisle[0], gone])


## One of the townsfolk comes in, is served, and gets out again.
func _check_customer() -> void:
	print("- customer")
	_put(Vector3(6.0, 0.05, -3.0))
	var town: Townsfolk = get_first_node_in_group("npcs").get_parent() as Townsfolk
	if town == null:
		town = current_scene.find_children("*", "Townsfolk", true, false)[0]
	var routine: NpcRoutine = null
	for one in town._routines:
		if one.day != null and one.is_free() and one.npc._perch == "":
			routine = one
			break
	routine.day = NpcDay.new([{"at": _clock.hour, "do": "buy_basics"}])
	routine._leave_spot()
	routine.npc.global_position = _shop.to_global(Vector3(3.0, 0.05, -4.0))
	await _physics(3)
	_check(routine._set_out(), "%s sets out for the Dag-Mart" % routine.npc.display_name)
	var stock := Traders.stock("dagmart")
	var before := 0
	for id: String in stock:
		before += int(stock[id])
	for i in 2400:
		await physics_frame
		if routine.day._tries[0] == NpcDay.TRIES:
			break
	var after := 0
	for id: String in stock:
		after += int(stock[id])
	var at := _shop.to_local(routine.npc.global_position)
	_check(at.z > 2.5 and after == before - 1, "gets to the counter and buys something (%s)" % at)
	for i in 2400:
		await physics_frame
		if _shop.to_local(routine.npc.global_position).z < -1.0:
			break
	_check(_shop.to_local(routine.npc.global_position).z < -1.0, "and goes out again")


func _check_night() -> void:
	print("- night")
	_put(Vector3(1.7, 0.05, 2.6))
	_clock.advance(NIGHT)
	await _seconds(2.0)
	_check(_clock.curfew, "it's curfew")
	_check(DialogueState.has_flag("dagmart_night") and ShopHours.is_trading(self, "dagmart"), "and the Dag-Mart's open")
	var facing: Node3D = _clerk()
	_check(facing != null and facing.visible, "with Minato still on")
	_put(Vector3(1.05, 0.05, -0.9))
	await _seconds(1.0)
	_check(_shop.doors.opened == 1.0, "the doors still open")
	_put(Vector3(1.7, 0.05, 2.6))
	Traders.stock("dagmart")["water"] = 0
	_clock.advance(MORNING)
	await _seconds(1.0)
	_check(not DialogueState.has_flag("dagmart_night") and int(Traders.stock("dagmart")["water"]) == 10, "the delivery comes in the morning")


func _check_talk() -> void:
	print("- talk")
	var lines := DialogueLibrary.get_conversation("dagmart_clerk")
	for id: String in lines:
		if id == "openings":
			continue
		var node: Dictionary = lines[id]
		var next: Array = node.get("choices", []).filter(func(c: Dictionary) -> bool: return c.has("next")).map(func(c: Dictionary) -> String: return c["next"])
		if node.has("choices_from"):
			next.append(node["choices_from"])
		_check(next.all(func(to: String) -> bool: return lines.has(to)), "\"%s\" leads somewhere" % id)
	var karma: Karma = _player.karma
	var was := karma.good - karma.bad
	_shop.dialogue_action("dagmart_fed", _player)
	_check(DialogueState.has_flag("dagmart_fed") and karma.good - karma.bad > was, "feeding him is noted")
	was = karma.good - karma.bad
	_shop.dialogue_action("dagmart_till", _player)
	_check(DialogueState.has_flag("dagmart_till") and karma.good - karma.bad < was, "so is taking his wages")
	was = karma.good - karma.bad
	_shop.dialogue_action("dagmart_square", _player)
	_check(DialogueState.has_flag("dagmart_squared") and karma.good - karma.bad > was, "and giving them back")


# --- Pictures ------------------------------------------------------------------------

func _take_shots() -> void:
	(current_scene.find_children("*", "QuestTracker", true, false)[0] as CanvasLayer).visible = false
	_camera = Camera3D.new()
	_camera.fov = 65.0
	current_scene.add_child(_camera)
	_camera.make_current()
	_put(Vector3(14.0, 0.05, -8.0))
	root.disable_3d = false
	await _frames(8)
	for shot: Array in [
		["01-front", Vector3(1.6, 1.9, -9.0), Vector3(-0.2, 3.7, 0.0)],
		["02-street", Vector3(9.0, 2.0, -7.5), Vector3(-1.5, 3.4, 0.0)],
		["03-inside", Vector3(1.2, 1.75, 0.9), Vector3(-1.2, 1.15, 5.5)],
		["04-counter", Vector3(0.9, 1.7, 1.2), Vector3(3.3, 1.25, 4.4)],
		["05-chiller", Vector3(-1.95, 1.7, 1.5), Vector3(-3.1, 1.2, 5.0)],
		["06-drinks", Vector3(1.6, 1.65, 5.6), Vector3(-1.4, 1.2, 8.0)],
		["07-till", Vector3(1.55, 1.65, 3.2), Vector3(3.6, 1.35, 3.7)],
		["08-out", Vector3(1.9, 1.8, 7.2), Vector3(0.0, 1.2, 0.0)],
		["09-hatch", Vector3(0.6, 1.7, 11.4), Vector3(-1.6, 1.6, 8.8)],
	]:
		if _wanted(shot[0]):
			await _look(shot[0], shot[1], shot[2])
	if _only != "" and _only < "1":
		return
	_clock.advance(NIGHT)
	await _seconds(3.0)
	for shot: Array in [["10-curfew", Vector3(7.0, 1.9, -10.0), Vector3(-0.5, 2.9, 0.0)]]:
		if _wanted(shot[0]):
			await _look(shot[0], shot[1], shot[2])


func _wanted(shot: String) -> bool:
	return _only == "" or shot.begins_with(_only)


func _look(shot: String, from: Vector3, at: Vector3) -> void:
	_camera.look_at_from_position(_shop.to_global(from), _shop.to_global(at))
	root.disable_3d = false
	await _frames(6)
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
