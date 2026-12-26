extends SceneTree
## Checks Wounds in the real game scene: blows from every sort of attacker leave
## their marks on the player and on others, blocked ones don't, and they heal,
## wash off and are saved. Exits with 1 if anything's wrong. With a real
## renderer it takes pictures instead:
##
##     godot --headless --fixed-fps 60 --path . --script res://tools/combat/check_wounds.gd
##     godot --path . --script res://tools/combat/check_wounds.gd -- shots=/tmp/wound-shots
##     ("--fixed-fps 8" makes that quicker with no graphics card; and again with --rendering-method gl_compatibility)

## Open concourse floor.
const SPOT := Vector3(-16.0, 0.1, 27.0)

var _shots := ""
## "thug" or "player", for only those pictures.
var _only := ""
var _failed := 0
var _player: Node3D
var _stats: SurvivalStats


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
	seed(11)
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	_player = current_scene.get_node("Player")
	_stats = _player.stats
	_player.global_position = SPOT
	await _ticks(40)
	if _shots != "":
		await _take_shots()
	else:
		await _check_player()
		await _check_healing()
		await _check_thug()
		await _check_fists()
		await _check_others()
		_check_save()
		print("Wounds: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


# --- Checks -------------------------------------------------------------------------

func _check_player() -> void:
	var thug := _add_thug(1.2)
	await _ticks(3)
	_check(_marks(_player).is_empty(), "nobody starts out hurt")
	Wounds.strike(_player, 12.0, thug, Vector3.BACK, "", _head(_player) + Vector3(0.0, 0.05, -0.12))
	_check(_marks(_player).size() == 1 and (_marks(_player)[0]["at"] as Vector3).y > 1.6, "a punch in the face marks the face: %s" % [_kinds(_player)])
	for how: String in ["bullet", "slash", "bite", "burn", "graze"]:
		Wounds.strike(_player, 6.0, thug, Vector3.BACK, how, _player.global_position + Vector3(randf_range(-0.2, 0.2), randf_range(0.4, 1.4), -0.3))
		_stats.heal(6.0)
	_check(["bullet", "slash", "bite", "burn", "graze"].all(func(how: String) -> bool: return how in _kinds(_player)), "each kind of blow leaves its own: %s" % [_kinds(_player)])
	var wounds := Wounds.find(_player)
	_check(wounds._covered.size() > 0 and wounds._covered.all(func(part: MeshInstance3D) -> bool: return Wounds._is_ours(part.material_overlay)), "they show on %d of the player's meshes" % wounds._covered.size())
	# A shock over the top of them comes and goes, and leaves them there.
	ShockJolt.play(_player, Color.CYAN, 0.3)
	var part := wounds._covered[0]
	_check(Wounds._is_ours(part.material_overlay) and part.material_overlay.next_pass != null, "a shock shows over them")
	await _ticks(60)
	_check(Wounds._is_ours(part.material_overlay) and part.material_overlay.next_pass == null, "and goes")
	# Nothing gets through a dodge.
	var before := _marks(_player).size()
	_stats.stamina = 100.0
	_player._dodge()
	await _ticks(6)
	Wounds.strike(_player, 20.0, thug, Vector3.BACK)
	_check(_marks(_player).size() == before, "a blow that misses leaves nothing")
	thug.queue_free()
	await _ticks(60)


func _check_healing() -> void:
	var wounds := Wounds.find(_player)
	wounds.clear()
	await _ticks(2)
	Wounds.strike(_player, 30.0, null, Vector3.BACK, "slash", _player.global_position + Vector3(0.0, 1.3, -0.3))
	var bad: float = _marks(_player)[0]["bad"]
	_check(wounds.is_bleeding(), "a slash bleeds")
	_check(wounds.wash() and not wounds.is_bleeding() and _marks(_player).size() == 1, "washing gets the blood off, not the cut")
	Items.apply("bandage_roll", _stats)
	await _ticks(90)
	_check(not _marks(_player).is_empty() and float(_marks(_player)[0]["bad"]) < bad - 0.1, "a bandage closes it some (%.2f to %.2f)" % [bad, _marks(_player)[0]["bad"] if not _marks(_player).is_empty() else 0.0])
	_stats.heal(100.0)
	Items.apply("renewal_serum", _stats)
	for i in 6:
		_stats.health = 40.0
		await _ticks(20)
		_stats.heal(100.0)
		await _ticks(30)
	_check(_marks(_player).is_empty() and wounds._covered.is_empty(), "health all the way back closes everything")


func _check_thug() -> void:
	var thug := _add_thug(1.4)
	await _ticks(3)
	for i in 12:
		if not thug.stats.dead:
			Wounds.strike(thug, 14.0, _player, Vector3.FORWARD, "bullet", thug.global_position + Vector3(randf_range(-0.15, 0.15), 1.0 + randf() * 0.5, 0.25))
			await _ticks(4)
	_check(thug.stats.dead and _marks(thug).size() > 2, "a thug shot down has %d wounds" % _marks(thug).size())
	await _ticks(260)
	var fx := thug.get_parent().get_node_or_null(BloodFx.NODE_NAME) as BloodFx
	_check(fx != null and fx._stains.any(func(stain: Dictionary) -> bool: return stain["grows"] > 0.0), "and lies in a pool, with %d stains about" % (fx._stains.size() if fx else 0))
	var saved := thug.save_state()
	var again := _add_thug(3.0)
	await _ticks(3)
	again.load_state(bytes_to_var(var_to_bytes(saved)))
	await _ticks(30)
	_check(_marks(again).size() == _marks(thug).size(), "saved and loaded, he still has them")
	_check(again.stats.dead and Wounds.find(again)._pool_laid, "and the pool")
	# His picture on the loot window.
	var preview := CharacterPreview.new(again._body.model_path, again._body.equipment, Vector2i(64, 64))
	preview.dress = again._body.look
	preview.wounds_of = again
	root.add_child(preview)
	await _ticks(5)
	_check(Wounds.find(preview._model) != null and not Wounds.find(preview._model)._covered.is_empty(), "they show on the loot window")
	preview.queue_free()
	thug.queue_free()
	again.queue_free()
	await _ticks(3)


## Real swings, not strike().
func _check_fists() -> void:
	var thug := _add_thug(1.0)
	await _ticks(3)
	thug.set_physics_process(false)
	for weapon: String in ["", "shiv", "lead_pipe", "meat_cleaver", "nail_bat"]:
		thug.stats.health = 500.0
		if Wounds.find(thug):
			Wounds.find(thug).clear()
		if weapon == "":
			_player.equipment.clear_slot("weapon")
		else:
			_player.equipment.wear("weapon", weapon)
		for i in 4:
			_stats.stamina = 100.0
			_player.global_position = SPOT
			_player._fists.punch(Vector3.FORWARD)
			await _ticks(70)
		var highs := _marks(thug).map(func(wound: Dictionary) -> float: return snappedf((wound["at"] as Vector3).y, 0.01))
		_check(highs.size() > 0 and highs.min() > 0.8, "%s leaves %s at %s m up" % [weapon if weapon != "" else "fists", _kinds(thug), highs])
	_player.equipment.clear_slot("weapon")
	thug.queue_free()
	await _ticks(3)


func _check_others() -> void:
	var rat := SubRat.new()
	current_scene.add_child(rat)
	rat.global_position = SPOT + Vector3(0.0, 0.1, -1.0)
	await _ticks(3)
	Wounds.strike(rat, 3.0, _player, Vector3.FORWARD)
	Wounds.find(_player).clear()
	Wounds.strike(_player, 5.0, rat, Vector3.BACK, "", _player.global_position + Vector3(0.1, 0.4, -0.2))
	_check(_kinds(_player) == ["bite"] and (_marks(_player)[0]["at"] as Vector3).y < 0.8, "a rat bites the leg")
	rat.queue_free()
	for person in get_nodes_in_group("npcs"):
		if person is SecurityOfficer:
			var officer := person as SecurityOfficer
			Wounds.strike(officer, 20.0, _player, Vector3.FORWARD, "bullet", officer.global_position + Vector3(0.0, 1.3, 0.3))
			_check(_kinds(officer).all(func(kind: String) -> bool: return kind == "graze") and not Wounds.find(officer).is_bleeding(), "an officer's plate is only scored: %s" % [_kinds(officer)])
			officer._give_up()
			break
	await _ticks(3)


func _check_save() -> void:
	Wounds.strike(_player, 9.0, null, Vector3.BACK, "stab", _player.global_position + Vector3(0.0, 1.2, -0.3))
	var saved: Dictionary = bytes_to_var(var_to_bytes(_player.save_state()))
	var had := _kinds(_player)
	Wounds.find(_player).clear()
	_player.load_state(saved)
	_check(_kinds(_player) == had, "the player's are saved: %s" % [had])
	saved.erase("wounds")
	_player.load_state(saved)
	_check(_marks(_player).is_empty(), "an older save has none")


# --- Pictures -------------------------------------------------------------------------

func _take_shots() -> void:
	_player.set_physics_process(false)
	_player.get_node("Model").snap_facing(Vector3(0.35, 0.0, 1.0))
	var camera := Camera3D.new()
	camera.fov = 40.0
	current_scene.add_child(camera)
	camera.make_current()
	(current_scene.find_child("Hud", true, false) as CanvasLayer).visible = false
	if _only != "player":
		await _shoot_thug(camera)
	if _only != "thug":
		await _shoot_player(camera)


## Hurt, and then down.
func _shoot_thug(camera: Camera3D) -> void:
	var thug := _add_thug(2.0, ThugLook.kitted(4))
	thug.set_physics_process(false)
	await _ticks(10)
	thug._model.snap_facing(Vector3.BACK)
	for blow: Array in [["", 12.0, 1.72], ["", 10.0, 1.62], ["slash", 18.0, 1.35], ["bullet", 16.0, 1.15], ["graze", 9.0, 0.8]]:
		Wounds.strike(thug, blow[1], _player, Vector3.FORWARD, blow[0], thug.global_position + Vector3(randf_range(-0.1, 0.1), blow[2], 0.3))
	print("thug: ", _marks(thug).map(func(wound: Dictionary) -> Array: return [wound["kind"], (wound["at"] as Vector3).snappedf(0.01), (wound["out"] as Vector3).snappedf(0.1), snappedf(wound["bad"], 0.01)]))
	camera.look_at_from_position(SPOT + Vector3(0.5, 1.6, -0.3), thug.global_position + Vector3(0.0, 1.25, 0.0))
	await _ticks(2)
	await _shoot("thug-just-hit")
	await create_timer(5.0).timeout
	await _shoot("thug")
	var health: float = thug.stats.health
	Wounds.strike(thug, health + 1.0, _player, Vector3.FORWARD, "shot", thug.global_position + Vector3(0.0, 1.2, 0.3))
	await create_timer(16.0).timeout
	camera.look_at_from_position(thug.global_position + Vector3(1.6, 2.3, 1.6), thug.body_position() + Vector3(0.0, 0.1, 0.0))
	await _shoot("thug-down")


func _shoot_player(camera: Camera3D) -> void:
	var attacker := _add_thug(6.0)
	attacker.set_physics_process(false)
	for blow: Array in [["", 12.0, Wounds.FACE["eye_l"]], ["", 12.0, Wounds.FACE["nose"]], ["slash", 14.0, Vector3(-0.1, 1.35, 0.2)], ["bite", 6.0, Vector3(0.14, 0.5, 0.2)], ["", 14.0, Vector3(-0.04, 1.83, 0.15)], ["bullet", 12.0, Vector3(0.12, 1.2, 0.2)]]:
		var model := _player.get_node("Model") as Node3D
		var at: Vector3 = blow[2]
		Wounds.strike(_player, blow[1], attacker, model.global_basis.z, blow[0], model.global_transform * Vector3(-at.x, at.y, -at.z))
	camera.look_at_from_position(SPOT + Vector3(0.7, 1.75, 1.7), SPOT + Vector3(0.0, 1.45, 0.0))
	await create_timer(1.2).timeout
	await _shoot("player-just-hit")
	await create_timer(4.0).timeout
	await _shoot("player")
	(current_scene.find_child("Hud", true, false) as CanvasLayer).visible = true
	(_player.get("_camera") as Camera3D).make_current()
	_player.hurt.emit(24.0)
	await _ticks(20)
	await _shoot("player-own-view")
	print("player: ", _kinds(_player), " health ", _stats.health)


func _shoot(as_name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(_shots.path_join(as_name + ".jpg"), 0.92)


# --- Helpers ----------------------------------------------------------------------------

func _add_thug(away: float, look := {}) -> Thug:
	var thug := Thug.new()
	thug.look = look
	thug.home = SPOT + Vector3(0.0, 0.0, -away)
	thug.position = thug.home
	thug.lurk_facing = Vector3.BACK
	current_scene.add_child(thug)
	thug.bind(_player, _stats)
	return thug


func _marks(who: Node) -> Array[Dictionary]:
	var wounds := Wounds.find(who)
	var none: Array[Dictionary] = []
	return wounds.list if wounds else none


func _kinds(who: Node) -> Array:
	return _marks(who).map(func(wound: Dictionary) -> String: return wound["kind"])


func _head(who: Node) -> Vector3:
	var skeleton := Wounds._skeleton_of(who)
	return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("head")).origin


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failed += 1
