extends SceneTree
## Checks the first person view (FirstPerson) in the real game scene: that V
## goes in and out of it, the camera stays at the eyes and out of the walls,
## and dying and talking are seen from outside. Exits with 1 if anything's
## wrong. With a real renderer it saves pictures instead:
##
##     godot --headless --fixed-fps 60 --path . --script res://tools/character/first_person_check.gd
##     godot --fixed-fps 60 --path . --script res://tools/character/first_person_check.gd -- shots=/tmp/first-person parts=fists,rune_smg
##     (and again with --rendering-method gl_compatibility)

## Open concourse floor.
const SPOT := Vector3(-16.0, 0.1, 27.0)

var _shots := ""
## Only these of the pictures' parts (see _take_shots).
var _only: PackedStringArray = []
var _failed := 0
var _player: Node3D
## Untyped: naming the class here would load it before the autoloads it uses.
var _view: Node
var _stats: SurvivalStats
var _settings: Node


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("parts="):
			_only = arg.trim_prefix("parts=").split(",")
		elif arg.begins_with("shots="):
			_shots = arg.trim_prefix("shots=")
			DirAccess.make_dir_recursive_absolute(_shots)
			# Only drawn for a picture (_shot). Needs --fixed-fps.
			RenderingServer.render_loop_enabled = false
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = Vector2i(1280, 720)
	_run.call_deferred()


func _run() -> void:
	_settings = root.get_node("GameSettings")
	# Whatever was chosen on this machine is put back at the end.
	var chosen: bool = _settings.first_person
	_settings.first_person = false
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	_player = current_scene.get_node("Player")
	_view = _player._first_person
	_stats = _player.stats
	await _ticks(20)
	_place()
	await _ticks(60)
	if _shots != "":
		await _take_shots()
	else:
		await _check_switching()
		await _check_moving()
		await _check_steady()
		await _check_walls()
		await _check_roll()
		await _check_focus()
		await _check_other_cameras()
		await _check_death()
		print("First person: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	_settings.first_person = chosen
	_settings.save()
	quit(0 if _failed == 0 else 1)


# --- Checks -------------------------------------------------------------------------

func _check_switching() -> void:
	_check(_from_eyes() > 1.5 and not _view._tuck.tucked, "starts over the shoulder, %.1f m back" % _from_eyes())
	await _press(KEY_V)
	await _ticks(40)
	_check(_settings.first_person and _from_eyes() < 0.15 and _view._tuck.tucked, "V goes in to the eyes (%.2f m off them)" % _from_eyes())
	await _press(KEY_V)
	await _ticks(90)
	_check(not _settings.first_person and _from_eyes() > 1.5 and not _view._tuck.tucked, "and V comes back out, %.1f m" % _from_eyes())
	await _press(KEY_V)
	await _ticks(40)


func _check_moving() -> void:
	for part: Array in [["walking", [KEY_W]], ["running", [KEY_W, KEY_SHIFT]], ["sidestepping", [KEY_A]], ["backing off", [KEY_S, KEY_SHIFT]]]:
		_place()
		await _ticks(30)
		for key: Key in part[1]:
			_key(key, true)
		var worst := 0.0
		var off := 0.0
		var fastest := 0.0
		for i in 60:
			await physics_frame
			worst = maxf(worst, _from_eyes())
			off = maxf(off, _view._off_view())
			fastest = maxf(fastest, Vector2(_player.velocity.x, _player.velocity.z).length())
		for key: Key in part[1]:
			_key(key, false)
		_check(worst < 0.2 and off < 0.1, "%s, the camera keeps within %.2f m of the eyes and the body faces ahead" % [part[0], worst])
		if part[0] == "backing off":
			_check(fastest < 2.5, "there's no running backwards (%.1f m/s)" % fastest)
	_place()
	await _ticks(20)
	_player._pivot.rotation.y = PI
	await _ticks(1)
	_check(_view._off_view() <= _view.LAG + 0.01, "a quick look behind brings the body round")
	await _ticks(30)
	_check(_view._off_view() < 0.05, "all the way")


## Fists up, the body bounces on its toes: the view mustn't.
func _check_steady() -> void:
	_place()
	await _ticks(90)
	_player._fists.put_up()
	await _ticks(60)
	var seen := AABB(_player._camera.global_position, Vector3.ZERO)
	var body := AABB(_player._model.global_transform * _view._tuck.eyes, Vector3.ZERO)
	for i in 120:
		await physics_frame
		seen = seen.expand(_player._camera.global_position)
		body = body.expand(_player._model.global_transform * _view._tuck.eyes)
	_check(seen.size.y < 0.03 and seen.size.length() < 0.12, "with fists up the view bobs %.0f mm, the head %.0f" % [seen.size.y * 1000.0, body.size.y * 1000.0])


## Punching at a wall with your nose against it.
func _check_walls() -> void:
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(4.0, 4.0, 0.2)
	wall.add_child(shape)
	current_scene.add_child(wall)
	wall.global_position = SPOT + Vector3(0.0, 2.0, -0.6)
	_place()
	await _ticks(20)
	var face := wall.global_position.z + 0.1
	var nearest := INF
	_key(KEY_W, true)
	for i in 150:
		if i % 25 == 10:
			_player._attack()
		_stats.stamina = 100.0
		await physics_frame
		nearest = minf(nearest, _player._camera.global_position.z - face)
	_key(KEY_W, false)
	_check(nearest > 0.1, "the eyes stay %.2f m off a wall being punched" % nearest)
	wall.queue_free()
	await _ticks(30)


func _check_roll() -> void:
	_place()
	await _ticks(60)
	await _press(KEY_Q)
	var lowest := INF
	var showed := false
	for i in 30:
		await physics_frame
		lowest = minf(lowest, _player._camera.global_position.y - _player.global_position.y)
		await process_frame
		showed = showed or (_player.is_dodging() and _player._camera.get_cull_mask_value(CharacterModel.PLAYER_LAYER_NUMBER))
	_check(lowest < 1.1 and lowest > 0.5, "a roll dips to %.2f m" % lowest)
	_check(not showed, "with the body out of the way")
	await _ticks(60)
	_check(_player._camera.get_cull_mask_value(CharacterModel.PLAYER_LAYER_NUMBER) and _view._off_view() < 0.05, "and it's back afterwards")


## Of two things in reach, E goes for the one you're looking at.
func _check_focus() -> void:
	_place()
	var pickups: Array[Pickup] = []
	for z: float in [-1.0, 0.8]:
		var pickup := Pickup.new()
		pickup.item_id = "batteries"
		pickup.amount = 1
		current_scene.add_child(pickup)
		pickup.global_position = SPOT + Vector3(0.0, 0.0, z)
		pickups.append(pickup)
	await _ticks(10)
	_check(_player.focus_target() == pickups[0], "E is for what's in front, not what's nearer behind")
	for pickup in pickups:
		pickup.queue_free()
	await _ticks(5)


func _check_other_cameras() -> void:
	var camera := Camera3D.new()
	current_scene.add_child(camera)
	camera.make_current()
	await _ticks(3)
	_check(not _view._tuck.tucked, "through any other camera they've got a head")
	_player._camera.make_current()
	camera.queue_free()
	_player.input_locked = true
	_player._model.snap_facing(Vector3.RIGHT)
	await _ticks(60)
	_check(_view._off_view() < 0.05, "turned to something, the view goes round too")
	_player.input_locked = false


func _check_death() -> void:
	_place()
	await _ticks(20)
	_player.take_hit(1000.0, _player, Vector3.BACK)
	await _ticks(90)
	_check(_stats.dead and not _view._tuck.tucked and _player._camera.global_position.distance_to(_player.global_position) > 2.0, "dying's seen from outside")
	_player._respawn()
	await _ticks(60)
	_check(_from_eyes() < 0.15 and _view._tuck.tucked, "and a new life from inside again (%.2f m off the eyes)" % _from_eyes())


# --- Pictures -----------------------------------------------------------------------

## Each on its own, so several of these can run at once.
func _take_shots() -> void:
	(current_scene.find_children("*", "QuestTracker", true, false)[0] as CanvasLayer).visible = false
	if _wants("third"):
		await _shot("third")
	await _press(KEY_V)
	await _ticks(60)
	if _wants("move"):
		await _show_moving()
	if _wants("fists"):
		await _show_fists()
	for id: String in ["nail_bat", "lead_pipe", "shiv", "scaffold_pole"]:
		if _wants(id):
			await _show_melee(id)
	for id: String in ["rune_pistol", "rune_smg", "rune_shotgun"]:
		if _wants(id):
			await _show_gun(id)
	if _wants("crouch"):
		await _show_crouch()
	if _wants("dead"):
		_player.take_hit(1000.0, _player, Vector3.BACK)
		await _ticks(100)
		await _shot("dead")


func _show_moving() -> void:
	await _shot("still")
	for pitch: int in [-35, -70, 40]:
		_look(pitch)
		await _ticks(40)
		await _shot("look_%d" % pitch)
	# Down the length of the concourse.
	_player._pivot.rotation.y = -PI / 2.0
	_look(-40)
	_key(KEY_W, true)
	await _ticks(60)
	await _shot("walk_down")
	_look(-7)
	_key(KEY_SHIFT, true)
	await _ticks(40)
	for i in 2:
		await _ticks(12)
		await _shot("run_%d" % i)
	_key(KEY_SHIFT, false)
	_key(KEY_W, false)


func _show_fists() -> void:
	var thug := _stand_thug()
	await _ticks(60)
	for i in 4:
		_player._attack()
		for step in 2:
			await _ticks(8)
			await _shot("fists_%d_%d" % [i, step])
		await _ticks(10)
	await _ticks(30)
	_hold(["block"], true)
	await _ticks(30)
	await _shot("fists_guard")
	await _ticks(25)
	await _shot("fists_guard_later")
	_look(-30)
	await _ticks(20)
	await _shot("fists_guard_down")
	_hold(["block"], false)
	thug.queue_free()


func _show_melee(id: String) -> void:
	var thug := _stand_thug()
	_player.equipment.wear("weapon", id)
	await _ticks(110)  # Until the landing's over.
	await _shot(id)
	_player._attack()
	for step in 3:
		await _ticks(9)
		await _shot("%s_%d" % [id, step])
	_hold(["block"], true)
	await _ticks(70)
	await _shot("%s_guard" % id)
	_hold(["block"], false)
	thug.queue_free()


func _show_gun(id: String) -> void:
	_player.equipment.wear("weapon", id)
	_player.gun.loaded[id] = 3
	_player.inventory.add(Guns.DEFS[id]["ammo"], 10)
	await _ticks(60)
	await _shot("%s_carried" % id)
	_player.gun.pull()
	await _ticks(14)
	await _shot("%s_hip" % id)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_hold(["aim"], true)
	await _ticks(40)
	await _shot("%s_aimed" % id)
	_look(-45)
	await _ticks(20)
	await _shot("%s_aimed_down" % id)
	_look(-7)
	_player.gun.reload()
	await _ticks(40)
	await _shot("%s_reload" % id)
	_hold(["aim"], false)


func _show_crouch() -> void:
	await _press(KEY_C)
	await _ticks(50)
	await _shot("crouch")
	_look(-50)
	await _ticks(20)
	await _shot("crouch_down")


## A thug who only stands there.
func _stand_thug() -> Thug:
	_place()
	var thug := Thug.new()
	thug.position = SPOT + Vector3(0.0, 0.0, -1.3)
	thug.home = thug.position
	thug.lurk_facing = Vector3.BACK
	current_scene.add_child(thug)
	thug.set_physics_process(false)
	return thug


func _wants(part: String) -> bool:
	return _only.is_empty() or part in _only


## Nothing's drawn between pictures, so a software renderer gets through them.
func _shot(shot: String) -> void:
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
	_player._pivot.rotation.y = 0.0
	_look(-7)
	_player._model.snap_facing(Vector3.FORWARD)
	_stats.health = _stats.max_health
	_stats.stamina = 100.0
	_stats.exhausted = false


func _look(pitch: float) -> void:
	_player._boom.rotation.x = deg_to_rad(pitch)


## From the camera to where the eyes are (m).
func _from_eyes() -> float:
	return _player._camera.global_position.distance_to(_player._model.global_transform * _view._tuck.eyes)


func _check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failed += 1


func _press(key: Key) -> void:
	_key(key, true)
	await _ticks(2)
	_key(key, false)


func _key(key: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = down
	Input.parse_input_event(event)


## Straight to the actions: a click would grab the mouse instead.
func _hold(actions: Array[String], down: bool) -> void:
	for action in actions:
		if down:
			Input.action_press(action)
		else:
			Input.action_release(action)


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame
