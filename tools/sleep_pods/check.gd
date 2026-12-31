extends SceneTree
## Checks Crake's Sleep Pods in the real game scene: that you can walk in,
## reach the counter and every pod, that a rented pod opens onto clear floor,
## that nothing new stands in the way of the guard or the townsfolk, and that
## the lights fail and mend. Exits with 1 if anything's wrong. With a real
## renderer it can save pictures too:
##
##     godot --headless --path . --script res://tools/sleep_pods/check.gd
##     godot --path . --script res://tools/sleep_pods/check.gd -- shots=/tmp/pod-shots
##     (and again with --rendering-method gl_compatibility; only=01,04 for some)

## [name, eye, look-at], in the shop's space.
const SHOTS: Array = [
	["01-front", Vector3(-1.6, 1.9, -8.5), Vector3(0.1, 3.3, 0.0)],
	["02-street", Vector3(6.5, 1.8, -6.0), Vector3(0.0, 2.6, 0.0)],
	["03-inside", Vector3(-1.5, 1.75, 0.7), Vector3(1.0, 1.5, 5.4)],
	["04-counter", Vector3(-0.4, 1.7, 1.6), Vector3(-2.5, 1.35, 5.4)],
	["05-pods", Vector3(-2.2, 1.7, 1.5), Vector3(1.9, 1.45, 5.0)],
	["06-pod-close", Vector3(-0.1, 1.5, 3.4), Vector3(1.8, 1.4, 4.5)],
	["07-lobby", Vector3(1.0, 1.75, 5.4), Vector3(-3.4, 1.5, 1.4)],
	["08-back", Vector3(0.4, 1.7, 3.0), Vector3(0.4, 1.9, 8.8)],
	["09-door-out", Vector3(-0.2, 1.7, 5.6), Vector3(-1.0, 1.7, 0.0)],
	["13-up", Vector3(0.4, 3.0, -6.0), Vector3(0.0, 6.0, 0.0)],
	["14-corridor", Vector3(-2.6, 1.7, 11.4), Vector3(-1.2, 1.6, 8.8)],
	["10-ceiling", Vector3(-1.4, 1.6, 0.8), Vector3(0.6, 3.6, 5.0)],
]

var _shots := ""
var _only := ""
var _failed := 0
var _player: Node3D
var _shop: SleepPods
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
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	root.disable_3d = true
	current_scene.get_node("AutoSave").set_process(false)
	_player = current_scene.get_node("Player")
	_shop = SleepPods.find(self)
	AtriumEvents.find(self).set_process(false)
	await _frames(10)
	root.disable_3d = false
	if _shots != "":
		await _take_shots()
		quit(0)
		return
	await _check_lights()
	await _check_board()
	await _check_room()
	await _check_renting()
	print("Sleep pods: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


## Stuttering till they're mended, and the windows and signs with them.
func _check_lights() -> void:
	_put(Vector3(-1.1, 0.05, 2.0))
	var seen := PackedFloat32Array()
	for i in 60:
		await process_frame
		seen.append(_shop._panes[0].emission_energy_multiplier)
	var low := Array(seen).min() as float
	var high := Array(seen).max() as float
	_check(high - low > 0.02, "the windows stutter with the wiring gone (%.2f to %.2f)" % [low, high])
	_check(_shop._readout.text.contains("FAULT"), "and the terminal says so")
	_shop.set_lights_fixed()
	await _frames(5)
	_check(_shop._panes.all(func(pane: StandardMaterial3D) -> bool: return is_equal_approx(pane.emission_energy_multiplier, 0.03 + SleepPods.PANE_GLOW)), "they hold steady once it's mended")
	_check(_shop._readout.text.contains("OK"), "and the terminal says that")


## The board of lamps over the bench says what the drawers' own lamps do, and
## the windows show who's in.
func _check_board() -> void:
	var board := _shop.get_node("Vacancies")
	var free: SleepPod = null
	for pod in _shop.pods:
		if pod.status == SleepPod.Status.VACANT:
			free = pod
	var empty := free._window.mesh
	free.status = SleepPod.Status.OCCUPIED
	_check(free._window.mesh != empty, "there's somebody in the window of a drawer that's taken")
	free.status = SleepPod.Status.VACANT
	_check(free._window.mesh == empty, "and nobody once they've gone")
	_check(_shop.pods.all(func(pod: SleepPod) -> bool: return (board.get_node("Lamp%02d" % pod.number) as MeshInstance3D).material_override == pod._lamp.material_override), "the board agrees with the drawers")


## Nothing solid where people walk or drawers run.
func _check_room() -> void:
	await _physics(3)
	var walk: Array[Vector3] = [Vector3(-1.1, 0.0, -1.5), Vector3(-1.1, 0.0, 1.4), Vector3(-1.35, 0.0, 3.7), Vector3(-0.4, 0.0, 3.6), Vector3(-0.35, 0.0, 6.0), Vector3(0.2, 0.0, 7.9)]
	var body := CapsuleShape3D.new()
	body.radius = 0.32
	body.height = 1.7
	_check(_solid_at(body, Vector3(-2.0, 0.95, SleepPods.COUNTER_Z)) != "", "the counter's solid")
	var hit := ""
	for i in walk.size() - 1:
		for k in 11:
			hit += _solid_at(body, walk[i].lerp(walk[i + 1], k / 10.0) + Vector3.UP * 0.95)
	_check(hit == "", "clear from the street to the counter and the back door%s" % hit)
	hit = ""
	var tray := BoxShape3D.new()
	tray.size = Vector3(SleepPod.TRAVEL - 0.1, SleepPod.HEIGHT - 0.1, SleepPod.WIDTH)
	for pod in _shop.pods:
		var way := _shop.to_local(pod.global_position) + Vector3(-SleepPod.TRAVEL / 2.0 - 0.02, SleepPod.HEIGHT / 2.0, 0.0)
		hit += _solid_at(tray, way)
		hit += _solid_at(body, _shop.to_local(NpcBed.beside(pod)) + Vector3.UP * 0.95)
	_check(hit == "", "all fifteen drawers run out, with room to stand beside them%s" % hit)


## What's solid and in the way of `shape` there, or "".
func _solid_at(shape: Shape3D, at: Vector3) -> String:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(_shop.global_basis, _shop.to_global(at))
	query.collision_mask = 1
	var found := ""
	for hit: Dictionary in _shop.get_world_3d().direct_space_state.intersect_shape(query):
		if hit["collider"] is StaticBody3D:
			found += " [%s at %s]" % [(hit["collider"] as Node).name, at.snappedf(0.1)]
	return found


## You can rent one, get to it, get in it and get out.
func _check_renting() -> void:
	var pod := _shop.assign()
	_check(pod != null and pod.status == SleepPod.Status.YOURS, "Crake has a drawer for you")
	_put(_shop.to_local(pod.to_global(Vector3(0.0, 0.05 - pod.position.y, -0.6))))
	await _physics(20)
	_check(_player.focus_target() == pod, "you can get at it (%s)" % _player.focus_target())
	pod.interact(_player)
	_check(PodSleep.asleep, "and into it")
	await _seconds(5.0)
	_check(_player.get("input_locked"), "the drawer shuts on you")
	var sleep := current_scene.get_node("PodSleep") as PodSleep
	sleep._leave()
	await sleep.finished
	_check(not _player.get("input_locked") and pod.status == SleepPod.Status.YOURS, "out again, and it's still yours")


func _take_shots() -> void:
	_put(Vector3(-3.2, 0.05, -5.5))
	_camera = Camera3D.new()
	_camera.fov = 70.0
	current_scene.add_child(_camera)
	_camera.make_current()
	_shop.set_lights_fixed()
	for shot: Array in SHOTS:
		if _wanted(shot[0]):
			await _look(shot[0], shot[1], shot[2])
	if _wanted("12-boots"):
		await _look("12-boots", Vector3(-1.9, 1.6, 2.0), Vector3(-3.7, 1.2, 1.1))
	if _wanted("11-open"):
		_shop.pods[4].slide(true)
		await _seconds(1.3)
		await _look("11-open", Vector3(-0.3, 1.9, 2.0), Vector3(1.4, 1.0, 3.8))


func _wanted(shot: String) -> bool:
	return _only == "" or Array(_only.split(",")).any(func(start: String) -> bool: return shot.begins_with(start))


func _look(shot: String, from: Vector3, at: Vector3) -> void:
	for layer: Node in root.find_children("*", "CanvasLayer", true, false):
		# (Not the grain and grading over the picture.)
		if layer.name != "ScreenEffects":
			(layer as CanvasLayer).hide()
	_camera.look_at_from_position(_shop.to_global(from), _shop.to_global(at))
	# What's in sight is worked out as the camera moves (DrawDistance), which
	# needs no drawing: that's slow without a GPU.
	root.disable_3d = true
	await _frames(12)
	root.disable_3d = false
	await _frames(3)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_shots.path_join(shot + ".png"))
	print("saved %s (%d draws)" % [shot, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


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
