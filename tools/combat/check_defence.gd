extends SceneTree
## Checks blocking, dodging and crouching in the real game scene, against a
## real thug's fists. Exits with 1 if anything's wrong. With a real renderer
## it can save pictures too:
##
##     godot --headless --fixed-fps 60 --path . --script res://tools/combat/check_defence.gd
##     godot --path . --script res://tools/combat/check_defence.gd -- shots=/tmp/defence-shots only=guard
##     (and again with --rendering-method gl_compatibility)

## Open concourse floor.
const SPOT := Vector3(-16.0, 0.1, 27.0)

var _shots := ""
## Only the pictures whose names start with this.
var _only := ""
var _failed := 0
var _player: Node3D
var _defence: Defence
var _crouch: Crouch
var _stats: SurvivalStats
var _thug: Thug


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("only="):
			_only = arg.trim_prefix("only=")
		if arg.begins_with("shots="):
			_shots = arg.trim_prefix("shots=")
			DirAccess.make_dir_recursive_absolute(_shots)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = Vector2i(1280, 720)
	_run.call_deferred()


func _run() -> void:
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	_player = current_scene.get_node("Player")
	_defence = _player._defence
	_crouch = _player._crouch
	_stats = _player.stats
	await _ticks(20)
	_place()
	await _ticks(30)
	if _shots != "":
		await _take_shots()
	else:
		await _check_dodge()
		await _check_block()
		await _check_crouch()
		await _check_noticing()
		await _check_sneak_attack()
		await _check_apartment()
		_check_save()
		print("Defence: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


# --- Checks -------------------------------------------------------------------------

func _check_dodge() -> void:
	_key(KEY_Q, true)
	await _ticks(2)
	_key(KEY_Q, false)
	_check(_player.is_dodging() and _stats.stamina < 90.0, "Q dodges and costs stamina (%.0f left)" % _stats.stamina)
	await _ticks(6)
	var health := _stats.health
	var thug := _add_thug(1.2)
	_player.take_hit(20.0, thug, Vector3.BACK)
	_check(_stats.health >= health, "a blow goes over a dodge")
	await _ticks(40)
	var moved := Vector2(_player.global_position.x - SPOT.x, _player.global_position.z - SPOT.z).length()
	_check(not _player.is_dodging() and moved > 2.0 and moved < 4.5, "it carries you %.1f m" % moved)
	_player.take_hit(20.0, thug, Vector3.BACK)
	_check(_stats.health < health, "and then you can be hit again")
	thug.queue_free()
	_place()
	await _ticks(20)
	_stats.stamina = 0.0
	_stats.exhausted = true
	_player._dodge()
	_check(not _player.is_dodging(), "no dodging out of breath")
	_place()


func _check_block() -> void:
	var thug := _add_thug(1.3)
	await _ticks(2)
	var bare := await _blow(thug, false)
	_check(bare > 0.0, "his jab does %.1f with your hands down" % bare)
	_place()
	await _ticks(60)
	var blocked := await _blow(thug, true)
	_check(blocked > 0.0 and blocked < bare * 0.5 and _stats.stamina < 100.0, "%.1f on your guard, for %.0f stamina" % [blocked, 100.0 - _stats.stamina])
	_check(_player.is_blocking(), "the guard holds")
	_player.equipment.wear("weapon", "lead_pipe")
	_place()
	await _ticks(60)
	var armed := await _blow(thug, true)
	_check(armed < blocked and armed > 0.0, "%.1f on a lead pipe" % armed)
	_player.equipment.clear_slot("weapon")
	_place()
	await _guard_up(true)
	var health := _stats.health
	_player.take_hit(10.0, thug, Vector3.FORWARD)
	_check(health - _stats.health > 9.0, "a blow from behind gets past it")
	_place()
	await _guard_up(true)
	_stats.stamina = 5.0
	health = _stats.health
	_player.take_hit(20.0, thug, Vector3.BACK)
	_check(not _player.is_blocking() and health - _stats.health > 10.0, "out of breath, the guard breaks")
	await _guard_up(true, 4)
	_check(not _player.is_blocking(), "and stays down a moment")
	await _guard_up(false, 80)
	_place()
	thug.state = Thug.State.FIGHT
	await _guard_up(true, 3)
	health = _stats.health
	_player.take_hit(20.0, thug, Vector3.BACK)
	await _ticks(1)
	_check(_stats.health >= health and thug.state == Thug.State.STAGGER, "a perfect block costs nothing and staggers him")
	for i in 4:
		await _guard_up(false, 4)
		await _guard_up(true, 4)
	health = _stats.health
	_player.take_hit(10.0, thug, Vector3.BACK)
	_check(_stats.health < health, "tapping away at it isn't a perfect block")
	await _guard_up(false, 30)
	thug.queue_free()
	_place()
	await _ticks(2)


func _check_crouch() -> void:
	await _tap(KEY_C)
	await _ticks(30)
	var capsule := (_player.get_node("Collision") as CollisionShape3D).shape as CapsuleShape3D
	_check(_player.is_crouching() and capsule.height < 1.3 and _player._pivot.position.y < 1.3, "C crouches")
	var head: float = _head_height()
	_check(head < 1.25, "the body goes down with it (head at %.2f m)" % head)
	var from := _player.global_position
	_key(KEY_W, true)
	await _ticks(60)
	var crept := from.distance_to(_player.global_position)
	_check(crept > 0.8 and crept < 1.6, "creeping covers %.2f m a second" % crept)
	_key(KEY_W, false)
	var slab := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(3.0, 0.2, 3.0)
	slab.add_child(shape)
	current_scene.add_child(slab)
	slab.global_position = _player.global_position + Vector3.UP * 1.45
	await _ticks(3)
	await _tap(KEY_C)
	_check(_player.is_crouching(), "no standing up under a low pipe")
	slab.queue_free()
	await _ticks(3)
	await _tap(KEY_C)
	await _ticks(30)
	_check(not _player.is_crouching() and is_equal_approx(capsule.height, 1.8) and _head_height() > 1.4, "up again once it's clear")


func _check_noticing() -> void:
	var thug := NightThug.new()
	thug.level = 3
	thug.position = SPOT + Vector3(0.0, 0.0, -8.0)
	thug.home = thug.position
	current_scene.add_child(thug)
	thug.set_physics_process(false)
	thug.bind(_player, _stats)
	thug._heading = Vector3.BACK
	_place()
	await _ticks(3)
	_check(thug._spots_player(), "a night thug sees you 8 m off, standing")
	_crouch.toggle()
	_check(not thug._spots_player(), "but not crouched")
	thug.global_position = SPOT + Vector3(0.0, 0.0, -3.0)
	await _ticks(2)
	_check(thug._spots_player(), "crouched right in front of him he does")
	thug._heading = Vector3.FORWARD
	_check(not thug._spots_player(), "and not from behind")
	_crouch.stand()
	_check(thug._spots_player(), "unless you stand up")
	thug.queue_free()
	_place()
	await _ticks(2)


func _check_sneak_attack() -> void:
	var damage: Array[float] = []
	await _ticks(20)
	for crouched: bool in [false, true]:
		var thug := _add_thug(1.2)
		thug._model.snap_facing(Vector3.FORWARD)
		await _ticks(3)
		if crouched:
			_crouch.toggle()
		var health := thug.stats.health
		_player._attack()
		_check(_player.is_sneak_attack() == crouched, "a punch from %s" % ("a crouch is a sneak attack" if crouched else "standing isn't one"))
		await _ticks(20)
		damage.append(health - thug.stats.health)
		_check(not _crouch.is_down, "you're on your feet after it")
		thug.queue_free()
		_place()
		await _ticks(60)
	_check(damage[0] > 0.0 and absf(damage[1] - damage[0] * Thug.SNEAK_DAMAGE) < 0.5, "it does double: %.0f, not %.0f" % [damage[1], damage[0]])


func _check_apartment() -> void:
	var tenant := Occupant.new()
	tenant.setup("veteran", "1-02")
	tenant.position = SPOT + Vector3(0.0, 0.0, -3.0)
	current_scene.add_child(tenant)
	await _ticks(2)
	_crouch.toggle()
	tenant.creep_past(_player, false, tenant.global_position + Vector3(0.0, 1.5, -4.0))
	await _ticks(120)
	_check(tenant.mood == Occupant.Mood.CALM and tenant._creeper != null, "a tenant with their back turned doesn't hear you creep in")
	_crouch.stand()
	await _ticks(90)
	_check(tenant.mood == Occupant.Mood.FIGHT, "but does when you stand up")
	tenant.queue_free()
	Apartments.state_of("1-02")["occupant"] = ""
	_place()
	await _ticks(2)


func _check_save() -> void:
	_check(_player.save_state().get("defence_hinted", false), "being told how to block is saved")


# --- Pictures -----------------------------------------------------------------------

func _take_shots() -> void:
	RenderingServer.render_loop_enabled = false
	(current_scene.find_children("*", "QuestTracker", true, false)[0] as CanvasLayer).visible = false
	var camera := Camera3D.new()
	camera.fov = 45.0
	current_scene.add_child(camera)
	var lamp := OmniLight3D.new()
	lamp.omni_range = 9.0
	lamp.light_energy = 1.5
	current_scene.add_child(lamp)
	lamp.global_position = SPOT + Vector3(-1.5, 3.0, -2.0)
	await _ticks(90)  # Until the landing's over.
	var front := SPOT + Vector3(-1.6, 1.5, -2.6)
	await _guard_up(true, 30)
	await _look(camera, front, "guard-front")
	await _look(camera, SPOT + Vector3(-3.0, 1.4, 0.0), "guard-side")
	for id: String in ["lead_pipe", "nail_bat", "shiv"]:
		_player.equipment.wear("weapon", id)
		await _guard_up(true, 20)
		await _look(camera, front, "guard-" + id)
	_player.equipment.clear_slot("weapon")
	await _guard_up(false, 20)
	_crouch.toggle()
	await _ticks(30)
	await _look(camera, front, "crouch-front")
	await _look(camera, SPOT + Vector3(-3.0, 1.0, 0.0), "crouch-side")
	_player._camera.make_current()
	await _ticks(10)
	await _shot("crouch-in-game")
	_key(KEY_W, true)
	await _ticks(40)
	await _look(camera, _player.global_position + Vector3(-3.0, 1.0, 0.0), "crouch-walk")
	_key(KEY_W, false)
	_crouch.stand()
	_place()
	await _ticks(90)
	_defence.dodge(Vector3.FORWARD, Vector3.FORWARD)
	for i in 6:
		await _ticks(6)
		await _look(camera, _player.global_position + Vector3(-3.6, 1.2, 0.0), "roll-%d" % i)
	_place()
	_player._camera.make_current()
	var thug := _add_thug(1.3)
	await _ticks(90)
	await _guard_up(true, 40)
	thug._fists.punch(Vector3.BACK)
	await _ticks(11)
	await _shot("block-in-game")


func _look(camera: Camera3D, from: Vector3, shot: String) -> void:
	camera.make_current()
	camera.look_at_from_position(from, _player.global_position + Vector3.UP * 0.95)
	await _shot(shot)


## Nothing's drawn between pictures, so a software renderer gets through them.
func _shot(shot: String) -> void:
	if not shot.begins_with(_only):
		return
	RenderingServer.render_loop_enabled = true
	await process_frame
	await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [_shots, shot], 0.92)


# --- Helpers ------------------------------------------------------------------------

## The player back on the spot, rested, facing -Z.
func _place() -> void:
	_player.global_position = SPOT
	_player.velocity = Vector3.ZERO
	_player._knockback = Vector3.ZERO
	_player._pivot.rotation.y = 0.0
	_player._boom.rotation.x = -0.12
	_player._model.snap_facing(Vector3.FORWARD)
	_stats.health = _stats.max_health
	_stats.stamina = 100.0
	_stats.exhausted = false


## A thug who only does what he's told, `away` in front of the player and
## facing them.
func _add_thug(away: float) -> Thug:
	var thug := Thug.new()
	thug.position = SPOT + Vector3(0.0, 0.0, -away)
	thug.home = thug.position
	thug.lurk_facing = Vector3.BACK
	current_scene.add_child(thug)
	thug.bind(_player, _stats)
	thug.set_physics_process(false)
	return thug


## Has the thug throw a jab; how much health it cost.
func _blow(thug: Thug, guard: bool) -> float:
	await _guard_up(guard)
	var health := _stats.health
	thug.velocity = Vector3.DOWN * 8.0
	thug.move_and_slide()  # So he knows he's on the floor.
	thug._fists.cancel()
	thug._fists.punch(Vector3.BACK)
	await _guard_up(guard, 20)
	return health - _stats.health


## Holds the block button or lets go of it, for so many ticks.
func _guard_up(up: bool, ticks := 30) -> void:
	for i in ticks:
		if up:
			Input.action_press("block")
		else:
			Input.action_release("block")
		await physics_frame


func _head_height() -> float:
	var skeleton: Skeleton3D = _player._model.get_skeleton()
	return (skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("head")).origin).y - _player.global_position.y


func _tap(key: Key) -> void:
	_key(key, true)
	await _ticks(2)
	_key(key, false)
	await _ticks(2)


func _key(key: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = down
	Input.parse_input_event(event)


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
	print(("ok: " if ok else "FAILED: ") + what)
