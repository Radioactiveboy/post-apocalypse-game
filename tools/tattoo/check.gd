extends SceneTree
## Checks the Sumi-ba in the real game scene: Sumire at her mats, getting up
## onto them, being turned down, each tattoo and what it does, the mirror and
## the curfew. Exits with 1 if anything's wrong. With a real renderer it can
## save pictures too:
##
##     godot --headless --fixed-fps 60 --path . --script res://tools/tattoo/check.gd
##     godot --path . --script res://tools/tattoo/check.gd -- shots=/tmp/sumi-ba-shots
##     (and again with --rendering-method gl_compatibility)
##
## only=NAME runs one part (shop, refusals, tattoo, crown, curfew), or takes one picture.

const NIGHT := 23.0
const MORNING := 9.0

var _shots := ""
var _only := ""
var _failed := 0
var _player: Node3D
var _shop: SumiBa
var _clock: HiveClock
var _camera: Camera3D
var _said: Array[String] = []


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
	if _shots != "":
		await _new_game()
		await _take_shots()
		quit(0)
		return
	for part: Array in [["shop", _check_shop], ["refusals", _check_refusals], ["tattoo", _check_tattoo], ["crown", _check_crown], ["curfew", _check_curfew]]:
		if _only == "" or _only == part[0]:
			print("- ", part[0])
			await _new_game()
			await part[1].call()
	print("Sumi-ba: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _new_game() -> void:
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	_player = current_scene.get_node("Player")
	_clock = HiveClock.find(self)
	_shop = SumiBa.find(self)
	_said.clear()
	_player.message.connect(func(text: String) -> void: _said.append(text))
	_clock.advance(fposmod(MORNING - _clock.hour, 24.0))
	await _frames(10)


func _check_shop() -> void:
	await _seconds(0.6)
	_check(_shop.hours.is_open and _shop.keeper != null and _shop.keeper.visible, "Sumire's in")
	var stands := _shop.to_local(_shop.keeper.global_position)
	_check(stands.z > SumiBa.MATS_Z and absf(stands.y - SumiBa.MATS_UP) < 0.1, "up on her mats (%s)" % stands)
	_check(not DialogueLibrary.get_conversation("tattooist").is_empty(), "with something to say")
	_check(NpcErrands.is_open(self, "see_flash"), "townsfolk can come and look")
	for design: String in Tattoos.ORDER:
		_check(TattooInk.texture(design) != null, "%s has its art" % Tattoos.title(design))
		var node: Dictionary = SumiLines.CONVERSATIONS["tattooist"][design]
		var cost: Dictionary = node["choices"][0]["cost"]
		_check(cost == Tattoos.DEFS[design]["cost"], "%s costs what she says" % Tattoos.title(design))
	# In by the door and up the step, on foot.
	_put(Vector3((SumiBa.DOOR.x + SumiBa.DOOR.y) / 2.0, 0.05, -1.2))
	await _physics(10)
	_player._pivot.rotation.y = _shop.global_rotation.y + PI
	Input.action_press("move_forward")
	await _physics(260)
	Input.action_release("move_forward")
	var got := _shop.to_local(_player.global_position)
	_check(got.z > SumiBa.MATS_Z + 0.5 and got.y > SumiBa.MATS_UP - 0.05, "you can walk in and up onto the mats (%s)" % got)
	_put(Vector3(-0.35, 0.05, 2.2))
	await _physics(20)
	_check(_player.focus_target() != null and _player.focus_target().get_parent() == _shop.keeper, "and talk to her from the door side (%s)" % _player.focus_target())
	_put(SumiBa.MIRROR + Vector3(-0.8, 0.05, 0.0))
	await _physics(20)
	_check(_player.focus_target() == _shop.mirror, "and look in the glass (%s)" % _player.focus_target())
	_shop.mirror.interact(_player)
	_check(_said.any(func(t: String) -> bool: return t.contains("Scars")) and not _player.input_locked, "where there's nothing to see yet")


func _check_refusals() -> void:
	_check(_shop.dialogue_action("sumi_ask", _player) == "", "she'll start in the morning")
	_clock.advance(17.0 - _clock.hour)
	_check(_shop.dialogue_action("sumi_ask", _player) == "too_late", "but not at five")
	_clock.advance(fposmod(MORNING - _clock.hour, 24.0))
	_player.progression.ink = "carp"
	_check(_shop.dialogue_action("sumi_ask", _player) == "one_only", "nor a second one")
	for node: String in ["too_late", "one_only", "trouble"]:
		_check(SumiLines.CONVERSATIONS["tattooist"].has(node), "she has a line for %s" % node)


func _check_tattoo() -> void:
	await _seconds(0.6)
	var bag: Inventory = _player.inventory
	bag.add(Traders.KIN, 40)
	bag.add("veyrite", 5)
	var kin := bag.count(Traders.KIN)
	_put(Vector3(-0.35, 0.05, 2.2))
	await _physics(20)
	_player.focus_target().interact(_player)
	await _frames(5)
	var box := root.find_children("*", "DialogueBox", true, false)[0] as DialogueBox
	_check(box.is_open(), "she talks")
	for wanted: String in ["I want one.", "The dragon.", "Do it."]:
		for i in box._choices.size():
			if (box._choices[i][0]["text"] as String).begins_with(wanted):
				box._pick(i)
				break
		await _frames(3)
	_check(not box.is_open() and bag.count("veyrite") == 1 and bag.count(Traders.KIN) == kin - 40, "she takes the ore and the Kin")
	var session := current_scene.get_node_or_null("TattooSession") as TattooSession
	_check(session != null and _player.input_locked, "and you're on the mat")
	if session == null:
		return
	var hour := _clock.hour
	var punch: float = _player._fists.damage_scale
	await _until(func() -> bool: return session._waiting, 60.0)
	_check(session._waiting and absf(_clock.hour - hour - SumiBa.SITTING) < 0.2, "five hours go by (%.2f)" % (_clock.hour - hour))
	await _key(KEY_E)
	await _until(_no_session, 10.0)
	_check(not _player.input_locked and _player._model.visible and _player._camera.current, "then you're up again")
	_check(_player.progression.ink == "dragon" and DialogueState.has_flag("inked"), "with a dragon on you")
	_check(absf(_player._fists.damage_scale - punch - 0.08) < 0.001, "that hits harder")
	_check(_is_inked(_player._model, "dragon"), "and shows on your skin")
	_check(_said.any(func(t: String) -> bool: return t.contains("+8% punch damage")), "and says so")
	_check(_shop.keeper.visible, "Sumire's back on her feet")
	_shop.mirror.interact(_player)
	session = current_scene.get_node_or_null("TattooSession") as TattooSession
	hour = _clock.hour
	await _until(func() -> bool: return session._waiting, 10.0)
	await _key(KEY_E)
	await _until(_no_session, 10.0)
	_check(not _player.input_locked and _clock.hour - hour < 0.3, "the glass shows it again, in no time")
	SaveGame.prepare_new()


func _check_crown() -> void:
	var relations: Relations = _player.relations
	var kings := relations.standing("kronos_kings")
	var most: float = _player.stats.max_health
	_shop.finish(_player, "crown")
	_check(absf(_player.stats.max_health - most - 15.0) < 0.01, "the crown's worth 15 health")
	_check(relations.standing("kronos_kings") > kings, "and the Kings like it")
	var regen: float = _player.stats.stamina_regen_scale
	_player.progression.ink = "carp"
	_check(absf(_player.stats.stamina_regen_scale - regen - 0.16) < 0.001 and absf(_player.stats.max_health - most) < 0.01, "the carp gets your breath back instead")
	_player.progression.ink = "tortoise"
	_check(absf(_player.progression.bonus("toughness") - 0.05) < 0.001, "and the tortoise takes a knock")


func _check_curfew() -> void:
	_put(Vector3(0.0, 0.05, 1.8))
	_clock.advance(NIGHT - _clock.hour)
	await _seconds(1.5)
	_check(_shop.hours.is_open and _said.any(func(t: String) -> bool: return t.contains("Shoes on")), "she asks you to leave at curfew")
	_put(Vector3(0.0, 0.05, -5.0))
	await _seconds(3.5)
	_check(not _shop.hours.is_open and not _shop.keeper.visible, "then shuts and goes home")
	_clock.advance(fposmod(MORNING - _clock.hour, 24.0))
	await _seconds(3.0)
	_check(_shop.hours.is_open and _shop.keeper.visible, "and she's back in the morning")


func _is_inked(model: Node, design: String) -> bool:
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.mesh == null:
			continue
		for surface in part.mesh.get_surface_count():
			var skin := part.get_active_material(surface)
			if skin and skin.has_meta(TattooInk.OURS) and str(skin.get_meta(TattooInk.OURS)) == design:
				return true
	return false


# --- Pictures ---------------------------------------------------------------------------

func _take_shots() -> void:
	for node in root.find_children("*", "CanvasLayer", true, false):
		if node is QuestTracker or node is Hud or node is KinCounter or node is Nameplates or node is HiveClockDisplay:
			(node as CanvasLayer).visible = false
	_camera = Camera3D.new()
	_camera.fov = 62.0
	current_scene.add_child(_camera)
	_camera.make_current()
	_put(Vector3(-14.0, 0.05, -8.0))
	await _physics(40)
	for shot: Array in [
		["01-front", Vector3(-2.2, 1.9, -9.5), Vector3(0.2, 3.9, 0.0)],
		["02-door", Vector3(-1.4, 1.75, -4.2), Vector3(-0.5, 1.9, 0.0)],
		["03-inside", Vector3(-2.7, 1.9, 0.9), Vector3(1.4, 1.35, 6.0)],
		["04-sumire", Vector3(-0.9, 1.75, 2.3), Vector3(-0.35, 1.62, 3.95)],
		["05-futon", Vector3(-0.7, 1.75, 4.6), Vector3(1.8, 0.65, 6.6)],
		["06-alcove", Vector3(0.2, 1.85, 4.9), Vector3(-2.9, 1.35, 7.2)],
		["07-right", Vector3(-1.4, 1.9, 5.2), Vector3(4.0, 1.5, 3.4)],
		["08-back-out", Vector3(2.8, 2.0, 7.4), Vector3(-1.8, 1.4, 0.8)],
		["09-stones", FUTON_CLOSE, SumiBa.FUTON + Vector3(0.1, 0.0, 0.75)],
	]:
		await _snap(shot[0], shot[1], shot[2])
	for design: String in ["dragon", "carp", "tortoise", "crown"]:
		if not _wanted("1-" + design):
			continue
		var session := TattooSession.begin(_shop, _player, design)
		if design == "dragon":
			for t: float in [0.18, 0.5, 0.85]:
				await _until(func() -> bool: return is_instance_valid(session._survivor) and _done(session) >= t, 60.0)
				_save("1-dragon-mat-%d" % roundi(t * 100.0))
		else:
			session._only_look = true
		await _until(func() -> bool: return session._waiting, 90.0)
		for k in 150:
			await process_frame
		_save("1-%s-glass" % design)
		await _key(KEY_E)
		await _until(_no_session, 20.0)
	_camera.make_current()
	if _wanted("2-worn"):
		_player.progression.ink = "dragon"
		_put(Vector3(-0.2, 0.05, -5.0))
		_player._pivot.rotation.y = _shop.global_rotation.y + PI
		_player._camera.make_current()
		await _physics(30)
		_save("2-worn")
		_camera.make_current()
		_put(Vector3(-14.0, 0.05, -8.0))
	if _wanted("4-skills"):
		_player.progression.ink = "dragon"
		var menu := root.find_children("*", "CharacterMenu", true, false)[0] as CharacterMenu
		menu.set_open(true)
		for page: Array in [["4-skills", CharacterMenu.Page.SKILLS], ["4-equipment", CharacterMenu.Page.EQUIPMENT], ["4-map", CharacterMenu.Page.MAP]]:
			menu.show_page(page[1])
			await _frames(20)
			_save(page[0])
		menu.set_open(false)
	if _wanted("3-shut"):
		_clock.advance(fposmod(NIGHT - _clock.hour, 24.0))
		await _seconds(6.0)
		await _snap("3-shut", Vector3(-2.2, 1.9, -9.5), Vector3(0.2, 3.9, 0.0))


const FUTON_CLOSE := Vector3(0.9, 1.0, 5.35)


func _done(session: TattooSession) -> float:
	return fposmod(_clock.hour - MORNING, 24.0) / SumiBa.SITTING if session._clock_label.modulate.a > 0.5 else 0.0


func _no_session() -> bool:
	return current_scene.get_node_or_null("TattooSession") == null


func _wanted(shot: String) -> bool:
	return _only == "" or shot.begins_with(_only)


func _snap(shot: String, from: Vector3, to: Vector3) -> void:
	if not _wanted(shot):
		return
	_camera.look_at_from_position(_shop.to_global(from), _shop.to_global(to))
	await _frames(4)
	_save(shot)


func _save(shot: String) -> void:
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [_shots, shot], 0.92)
	print("  ", shot)


# --- Bits -----------------------------------------------------------------------------------

func _put(at: Vector3) -> void:
	_player.global_position = _shop.to_global(at)
	_player.velocity = Vector3.ZERO


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _until(what: Callable, most: float) -> void:
	var left := most
	while left > 0.0 and not what.call():
		await process_frame
		left -= root.get_process_delta_time()


func _seconds(time: float) -> void:
	# (Nothing to see meanwhile, and drawing it is slow without a GPU.)
	root.disable_3d = true
	await create_timer(time).timeout
	root.disable_3d = false


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _physics(count: int) -> void:
	for i in count:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failed += 1
