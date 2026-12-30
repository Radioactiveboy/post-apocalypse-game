extends SceneTree
## Checks the Dag-Mart in the real game scene: trading, the doors, that it
## stays open through curfew, the morning's delivery, what Minato can be
## talked into, the flat out the back, and the Militia's night patrol. Exits with 1 if anything's wrong. With a real renderer it can
## save pictures too:
##
##     godot --headless --fixed-fps 60 --path . --script res://tools/dagmart/check.gd
##     (add "-- part=1" to "part=3" to do a third of it, so they can run side by side)
##     godot --path . --script res://tools/dagmart/check.gd -- shots=/tmp/mart-shots
##     (and again with --rendering-method gl_compatibility)

const NIGHT := 5.5
const MORNING := 8.5

var _shots := ""
var _only := ""
var _part := ""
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
		if arg.begins_with("part="):
			_part = arg.trim_prefix("part=")
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = Vector2i(1280, 720)
	_run.call_deferred()


func _run() -> void:
	await _new_game()
	if _shots != "":
		await _take_shots()
		quit(0)
		return
	if _part in ["", "1"]:
		await _check_day()
		await _check_customer()
	if _part in ["", "2"]:
		await _check_night()
		await _check_talk()
		await _check_out_back()
	if _part in ["", "3"]:
		await _check_patrol()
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
		if npc.get("npc_id") == "minato":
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
	_check(_shop.shutters.all(func(s: RollerShutter) -> bool: return s.is_open) and not _shop.patrol.out, "the windows aren't shuttered, and nobody's on patrol")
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
	_check(_shop.shutters.size() == 2 and _shop.shutters.all(func(s: RollerShutter) -> bool: return not s.is_open and s.locked), "the shutters are down over the windows")
	_put(Vector3(1.05, 0.05, -0.9))
	await _seconds(1.0)
	_check(_shop.doors.opened == 1.0, "the doors still open")
	_put(Vector3(1.7, 0.05, 2.6))
	Traders.stock("dagmart")["water"] = 0
	_clock.advance(MORNING)
	await _seconds(1.0)
	await _seconds(2.0)
	_check(_shop.shutters.all(func(s: RollerShutter) -> bool: return s.is_open), "the shutters go up in the morning")
	_check(not DialogueState.has_flag("dagmart_night") and int(Traders.stock("dagmart")["water"]) == 10, "the delivery comes in the morning")


func _check_talk() -> void:
	print("- talk")
	for who: String in ["dagmart_clerk", "dagmart_relief", "militia_osk", "militia_bray"]:
		_check_lines(who, DialogueLibrary.get_conversation(who))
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


func _check_lines(who: String, lines: Dictionary) -> void:
	for id: String in lines:
		if id == "openings":
			_check((lines[id] as Array).all(func(o: Dictionary) -> bool: return lines.has(o["next"])), "%s's openings lead somewhere" % who)
			continue
		var node: Dictionary = lines[id]
		var next: Array = node.get("choices", []).filter(func(c: Dictionary) -> bool: return c.has("next")).map(func(c: Dictionary) -> String: return c["next"])
		if node.has("choices_from"):
			next.append(node["choices_from"])
		_check(next.all(func(to: String) -> bool: return lines.has(to)), "%s's \"%s\" leads somewhere" % [who, id])


## Round the back, in at the staff door, and up the ladder.
func _check_out_back() -> void:
	print("- out the back")
	var door := _shop.back_door
	_put(Vector3(DagMart.BACK_DOOR_X, 0.05, 9.9))
	await _physics(5)
	_check(not door.is_open(), "the staff door's shut")
	_check(Apartments.state_of(DagMartBackDoor.UNIT)["unlocked"], "but he's left it off the latch, since you fed him")
	var aim: Node = _player.focus_target()
	_check(aim == door, "you can use it from the corridor (%s)" % aim)
	door.enter()
	await _seconds(1.0)
	_check(door.is_open() and not DialogueState.has_flag("dagmart_snuck"), "it opens, and you were asked")
	await _walk(Vector3(0.0, 0.0, -1.0), 70)
	var at := _shop.to_local(_player.global_position)
	_check(at.z < 7.8, "you can walk in (%s)" % at)
	aim = _player.focus_target()
	_check(aim is DagMartLadder, "and use the ladder (%s)" % aim)
	_shop.get_node("LadderUp").interact(_player)
	await _seconds(1.5)
	at = _shop.to_local(_player.global_position)
	_check(at.y > 3.3 and at.y < 3.8 and _player.is_on_floor() and not _player.input_locked, "it takes you up to the flat (%s)" % at)
	_check(_shop.flat.visible and not (_shop.get_node("TillLight") as Light3D).visible, "which is lit, and the shop isn't")
	await _walk(Vector3(-0.35, 0.0, -1.0), 90)
	at = _shop.to_local(_player.global_position)
	_check(at.z < 3.6 and at.y > 3.3, "you can walk about up there (%s)" % at)
	var relief: Node3D = null
	for npc: Node in get_nodes_in_group("npcs"):
		if npc.get("npc_id") == "minato_relief":
			relief = npc
	_check(relief != null and _shop.to_local(relief.global_position).distance_to(DagMartFlat.STOVE + Vector3(0.17, DagMartFlat.FLOOR, 0.0)) < 0.5, "the other Minato's at the stove (%s)" % _shop.to_local(relief.global_position))
	_player.global_position = relief.global_position + Vector3(0.0, 0.05, -1.3)
	await _physics(5)
	aim = _player.focus_target()
	_check(aim != null and aim.get_parent() == relief, "and you can talk to them (%s)" % aim)
	_check(_shop.flat.locker.locked and not _shop.flat.write_offs.locked, "the locker's locked, the write-offs aren't")
	for stash: Stash in [_shop.flat.locker, _shop.flat.write_offs]:
		_check(stash.contents.keys().all(func(id: String) -> bool: return Items.DEFS.has(id)), "what's in the %s exists" % stash.label)
	_player.global_position = _shop.flat.to_global(DagMartFlat.LANDING)
	await _physics(5)
	aim = _player.focus_target()
	_check(aim is DagMartLadder, "the ladder's in reach from the top (%s)" % aim)
	_shop.get_node("LadderDown").interact(_player)
	await _seconds(1.5)
	at = _shop.to_local(_player.global_position)
	_check(at.y < 0.3 and at.z > DagMart.HALL.y and at.z < DagMart.DEPTH, "and takes you down again (%s)" % at)
	# Somebody who wasn't asked.
	DialogueState.clear_flag("dagmart_fed")
	door.opened.emit()
	_check(DialogueState.has_flag("dagmart_snuck"), "getting in without being asked is noted")
	DialogueState.set_flag("dagmart_fed")


func _check_patrol() -> void:
	print("- the patrol")
	_put(Vector3(1.7, 0.05, 2.6))
	while not _clock.curfew:
		_clock.advance(1.0)
		await _physics(2)
	await _seconds(20.0)
	var men := _shop.patrol.men
	_check(_clock.curfew and _shop.patrol.out and men[0].visible and men[1].visible, "two of the Militia turn out at curfew")
	# All the way round.
	var seen: Array[bool] = [false, false, false]
	var furthest := 0.0
	for i in 60 * 80:
		await physics_frame
		var at := _shop.to_local(men[0].global_position)
		seen[0] = seen[0] or (at.z < 0.0 and absf(at.x) < 5.0)
		seen[1] = seen[1] or at.x > 14.0
		seen[2] = seen[2] or (at.z > 9.0 and absf(at.x - 3.0) < 3.0)
		furthest = maxf(furthest, men[0].global_position.distance_to(men[1].global_position))
		if seen.all(func(s: bool) -> bool: return s):
			break
	_check(seen.all(func(s: bool) -> bool: return s), "they go along the front, down the alley and round the back %s" % [seen])
	_check(furthest < 9.0, "and stay together (%.1f m apart at most)" % furthest)
	_player.global_position = men[0].global_position + Vector3(0.0, 0.05, 1.6)
	await _physics(60)
	_check(not men[0].is_fighting() and not men[1].is_fighting(), "they leave you be")
	_check(_shop.patrol.notice(_player.global_position), "they notice trouble in front of them")
	_player.input_locked = true
	await _physics(20)
	_check(not men[0].is_fighting(), "wait for you to stop talking")
	_player.input_locked = false
	await _physics(20)
	_check(men[0].is_fighting() and men[1].is_fighting(), "and then both come for you")
	for man in men:
		man.reset_to_home()
	_put(Vector3(-0.5, 0.05, 30.0))
	await _seconds(12.0)
	_put(Vector3(1.7, 0.05, 2.6))
	_clock.advance(MORNING)
	for i in 60:
		await _seconds(1.0)
		if not _shop.patrol.out:
			break
	_check(not _shop.patrol.out and not men[0].visible, "they go home in the morning")


func _walk(way: Vector3, count: int) -> void:
	for i in count:
		_player.velocity = _shop.global_basis * way.normalized() * 2.2 + Vector3.DOWN
		_player.move_and_slide()
		await physics_frame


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
	# Upstairs, with somebody up there for it to be lit for.
	_player.visible = false
	_shop.back_door.open(false)
	_put(Vector3(2.62, DagMartFlat.FLOOR + 0.05, 5.6))
	await _frames(20)
	var up := Vector3(0.0, DagMartFlat.FLOOR, 0.0)
	for shot: Array in [
		["11-flat", up + Vector3(3.2, 1.85, 5.9), up + Vector3(-1.6, 0.9, 2.6)], ["12-bunks", up + Vector3(1.6, 1.7, 2.2), up + Vector3(-3.0, 0.9, 3.6)],
		["13-kitchen", up + Vector3(1.4, 1.65, 4.7), up + Vector3(-1.0, 1.1, 8.0)], ["14-wall", up + Vector3(-1.0, 1.65, 4.6), up + Vector3(3.8, 1.3, 2.6)],
		["15-hatch", up + Vector3(0.9, 1.8, 4.6), up + Vector3(3.0, 0.5, 7.6)], ["16-hall", Vector3(3.5, 1.7, 10.2), Vector3(2.7, 1.5, 7.0)],
	]:
		if _wanted(shot[0]):
			await _look(shot[0], shot[1], shot[2])
	if _only != "" and _only < "1":
		return
	_put(Vector3(14.0, 0.05, -8.0))
	_clock.advance(NIGHT)
	await _seconds(3.0)
	var patrol := _shop.patrol
	patrol._set_out(true)
	for i in 2:
		patrol.men[i].patrol.clear()
	patrol.men[0].global_position = _shop.to_global(Vector3(2.9, 0.05, -2.6))
	patrol.men[1].global_position = _shop.to_global(Vector3(3.9, 0.05, -1.8))
	for man in patrol.men:
		man.lurk_facing = _shop.global_basis * Vector3(-0.3, 0.0, -1.0).normalized()
	await _seconds(1.0)
	for shot: Array in [["20-curfew", Vector3(6.5, 1.9, -9.0), Vector3(-0.2, 2.5, 0.0)], ["21-patrol", Vector3(2.6, 1.5, -4.9), Vector3(3.4, 1.15, -2.2)]]:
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
