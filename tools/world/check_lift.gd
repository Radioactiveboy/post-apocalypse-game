extends SceneTree
## Checks Lift 1 (PassengerLift) in the real game scene: it's shut till it has
## power, then it comes when it's called, takes whoever's in it to each floor
## and lets them out on the landing, won't shut on a fight, and is remembered.
## Exits with 1 if anything's wrong. With a real renderer it can save pictures:
##
##     godot --headless --path . --script res://tools/world/check_lift.gd --fixed-fps 60
##     godot --path . --script res://tools/world/check_lift.gd --fixed-fps 60 -- shots=/tmp/lift-shots
##     (and again with --rendering-method gl_compatibility)
##
## "only=" picks shots whose names start with one of a list, by comma. "to="
## picks the trips, so "to=4,3" and "to=2,g" can be run side by side.

const INSIDE := Vector3(-0.3, 0.05, 0.3)

var _shots := ""
var _only := ""
var _to := "1,4,3,2,g"
var _failed := 0
var _player: CharacterBody3D
var _lift: PassengerLift
var _camera: Camera3D
var _said: Array[String] = []


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shots="):
			_shots = arg.trim_prefix("shots=")
			DirAccess.make_dir_recursive_absolute(_shots)
		if arg.begins_with("only="):
			_only = arg.trim_prefix("only=")
		if arg.begins_with("to="):
			_to = arg.trim_prefix("to=")
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = Vector2i(1280, 720)
	_run.call_deferred()


func _run() -> void:
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	_player = current_scene.get_node("Player")
	_player.message.connect(func(text: String) -> void: _said.append(text))
	_lift = PassengerLift.find(self)
	await _physics(5)
	if _shots != "":
		RenderingServer.render_loop_enabled = false
		await _take_shots()
		quit(0)
		return
	await _check_shut()
	await _check_ride()
	if _lift.at == "g":
		await _check_memory()
	print("The lift: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


# --- Checks ---------------------------------------------------------------------------

func _check_shut() -> void:
	var landing := LiftLanding.find(self, "g")
	_check(landing != null, "there's a landing on the ground floor")
	_stand(landing.to_global(Vector3(0.0, 0.05, -1.0)))
	await _physics(5)
	_call("g")
	_check(_said.size() > 0 and "Dead" in _said[-1], "without power the button does nothing")
	_check(not _lift.car.visible, "and there's no car")
	_check(_lift.send("g") != "", "nor anywhere to send it")
	_check(not await _walk_to(landing, Vector3(0.0, 0.0, 1.9)), "and you can't get through the doors")


func _check_ride() -> void:
	DialogueState.set_flag(LiftStops.RUNNING)
	var landing := LiftLanding.find(self, "g")
	_stand(landing.to_global(Vector3(0.0, 0.05, -1.0)))
	await _physics(3)
	_call("g")
	await _until(func() -> bool: return _lift.state == PassengerLift.State.OPEN and _lift.at == "g", 20.0)
	_check(_lift.at == "g" and _lift.state == PassengerLift.State.OPEN, "called, it comes, and opens")
	_check(await _walk_to(landing, Vector3(0.0, 0.0, 1.9)), "you can walk in")
	_check(_lift.holds_player(), "and you're in it")
	_check(_lift.send("2") != "", "the Kings' floor wants its toll first")
	_check(_lift.send("3") != "", "and the Front's landing is plated over")
	DialogueState.set_flag("kings_lift_paid")
	DialogueState.set_flag(LiftStops.CUT)
	DialogueState.set_flag(LiftStops.QUEUE)
	for to: String in _to.split(","):
		await _ride(to)


func _ride(to: String) -> void:
	var place := _lift.car.to_local(_player.global_position)
	var why := _lift.send(to)
	_check(why == "", "it goes to %s %s" % [to, why])
	var lowest := 0.0
	var started := Time.get_ticks_msec()
	var ticks := Engine.get_physics_frames()
	while _lift.state != PassengerLift.State.OPEN or _lift.at != to or _lift.going != "":
		await physics_frame
		lowest = minf(lowest, _lift.car.to_local(_player.global_position).y)
		if Engine.get_physics_frames() - ticks > 60 * 30:
			break
	print("  (%s in %.1f s of play, %.1f s here)" % [to, (Engine.get_physics_frames() - ticks) / 60.0, (Time.get_ticks_msec() - started) / 1000.0])
	_check(_lift.at == to, "gets to %s" % to)
	_check(lowest > -0.1, "the floor stays under you (%.2f)" % lowest)
	_check(_lift.car.to_local(_player.global_position).distance_to(place) < 0.3, "and you're where you stood")
	_check(not _player.get("input_locked"), "with your hands free")
	_check((current_scene.get_node("AreaLoader") as AreaLoader).current == LiftStops.at(to)["area"], "on the right floor")
	var landing := LiftLanding.find(self, to)
	_check(landing != null, "which has a landing")
	if landing == null:
		return
	_check(landing.global_position.distance_to(_lift.car.to_global(Vector3(0.0, 0.0, -1.9))) < 0.05, "in line with the car")
	# Let whoever's getting on or off do it.
	await _until(func() -> bool: return not _lift.riders.is_boarding(), 30.0)
	_check(not _lift.riders.is_boarding(), "nobody's stuck in the doors")
	print("  (on and off done, %.1f s here)" % ((Time.get_ticks_msec() - started) / 1000.0))
	_check(await _walk_to(landing, Vector3(0.0, 0.0, -1.4)), "you can walk out on %s" % to)
	# The doors shut by themselves if the ones getting on and off took their
	# time, so press the button, as you would.
	await _until(func() -> bool: return not _lift._busy, 5.0)
	_call(to)
	await _until(func() -> bool: return _lift.state == PassengerLift.State.OPEN and not _lift._busy, 20.0)
	_check(await _walk_to(landing, Vector3(0.0, 0.0, 1.9)), "and back in")


func _check_memory() -> void:
	var saved := _lift.save_state()
	_check(saved.get("at", "") == "g", "it's saved where it is")
	_lift.load_state({"at": "2"})
	_check(_lift.at == "2", "and put back there")
	_lift.load_state(saved)


# --- Pictures -------------------------------------------------------------------------

func _take_shots() -> void:
	_camera = Camera3D.new()
	_camera.fov = 72.0
	current_scene.add_child(_camera)
	await _shot("00-dead", "g", Vector3(-1.6, 1.7, -4.6), Vector3(0.3, 1.5, 0.3))
	DialogueState.set_flag(LiftStops.RUNNING)
	DialogueState.set_flag(LiftPower.PREFIX + LiftPower.LAB)
	DialogueState.set_flag(LiftStops.QUEUE)
	for flag: String in ["four_run", "four_light", "four_crank", "four_air", "four_done"]:
		DialogueState.set_flag(flag)
	_lift.call_to("g")
	await _until(func() -> bool: return _lift.state == PassengerLift.State.OPEN, 20.0)
	await _shot("01-open", "g", Vector3(-1.6, 1.7, -4.6), Vector3(0.3, 1.4, 1.0))
	await _shot("02-doorway", "g", Vector3(0.0, 1.65, -1.2), Vector3(0.0, 1.45, 3.0))
	_stand(_lift.car.to_global(INSIDE))
	await _shot_car("03-panel", Vector3(-0.75, 1.62, 0.55), Vector3(1.3, 1.3, -0.8))
	await _shot_car("04-out", Vector3(0.3, 1.65, 1.0), Vector3(0.0, 1.4, -4.0))
	if _wants("05"):
		LiftPanel.open_for(_lift, _player)
		await _seconds(2.0)
		await _save("05-screen")
		var panel := get_first_node_in_group(MachineScreen.GROUP) as LiftPanel
		if panel:
			panel._pick(4)
			await _seconds(1.6)
			await _save("05-screen-four")
			panel._pick(6)
			await _seconds(1.6)
			await _save("05-screen-six")
			panel.shut()
			await _seconds(0.6)
	_lift.send("4")
	await _seconds(6.0)
	await _shot_car("06-riding", Vector3(0.2, 1.65, -0.9), Vector3(-0.1, 1.6, 2.5))
	await _shot_car("07-riding-corner", Vector3(-1.0, 1.75, -0.9), Vector3(0.9, 1.3, 1.2))
	await _until(func() -> bool: return _lift.state == PassengerLift.State.OPEN and _lift.at == "4", 60.0)
	await _seconds(6.0)
	await _shot("08-four", "4", Vector3(-1.4, 1.7, -2.7), Vector3(0.3, 1.4, 1.0))
	DialogueState.set_flag(LiftStops.CUT)
	DialogueState.set_flag("kings_lift_paid")
	for floor_id: String in ["3", "2"]:
		if not _wants("09-" + floor_id):
			continue
		_stand(_lift.car.to_global(INSIDE))
		await _physics(3)
		_lift.send(floor_id)
		await _until(func() -> bool: return _lift.state == PassengerLift.State.OPEN and _lift.at == floor_id, 60.0)
		await _seconds(5.0)
		await _shot("09-" + floor_id, floor_id, Vector3(-1.4, 1.7, -2.7), Vector3(0.3, 1.4, 1.0))


func _wants(shot: String) -> bool:
	return _only == "" or Array(_only.split(",")).any(func(start: String) -> bool: return shot.begins_with(start))


func _shot(called: String, floor_id: String, from: Vector3, to: Vector3) -> void:
	if not _wants(called):
		return
	var landing := LiftLanding.find(self, floor_id)
	_camera.look_at_from_position(landing.to_global(from), landing.to_global(to))
	await _save(called, true)


func _shot_car(called: String, from: Vector3, to: Vector3) -> void:
	if not _wants(called):
		return
	_camera.look_at_from_position(_lift.car.to_global(from), _lift.car.to_global(to))
	await _save(called, true)


func _save(called: String, mine := false) -> void:
	_player.visible = not mine
	var over: Array = current_scene.find_children("*", "CanvasLayer", true, false).filter(func(layer: CanvasLayer) -> bool: return layer.visible) if mine else []
	if mine:
		_camera.make_current()
		for layer: CanvasLayer in over:
			layer.hide()
	RenderingServer.render_loop_enabled = true
	for k in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_shots.path_join(called + ".png"))
	RenderingServer.render_loop_enabled = false
	_player.visible = true
	for layer: CanvasLayer in over:
		layer.show()


# --- Helpers --------------------------------------------------------------------------

func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		print("  FAILED: ", what)


func _call(floor_id: String) -> void:
	(LiftLanding.find(self, floor_id).get_node("CallSpot") as DagboreSpot).interact(_player)


func _stand(at: Vector3) -> void:
	_player.global_position = at
	_player.velocity = Vector3.ZERO


## Pushes the player along to a place in a landing's space, as walking would.
func _walk_to(landing: LiftLanding, to: Vector3) -> bool:
	for k in 240:
		var gap := landing.to_global(to) - _player.global_position
		gap.y = 0.0
		if gap.length() < 0.15:
			return true
		_player.velocity = gap.normalized() * 2.0
		_player.move_and_slide()
		await physics_frame
	return false


func _until(done: Callable, most: float) -> void:
	for k in int(most * 60.0):
		if done.call():
			return
		await physics_frame


func _seconds(time: float) -> void:
	await _physics(int(time * 60.0))


func _physics(count: int) -> void:
	for k in count:
		await physics_frame
