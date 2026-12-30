extends SceneTree
## Checks the Hall of Names in the real game scene. Exits with 1 if anything's
## wrong. With a real renderer it can save pictures too:
##
##     godot --headless --path . --script res://tools/names/check.gd
##     godot --path . --script res://tools/names/check.gd -- shots=/tmp/names-shots
##     (and again with --rendering-method gl_compatibility)

var _shots := ""
var _only := ""
var _failed := 0
var _player: Node3D
var _shop: HallOfNames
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
	_check_luck()
	_check_words()
	await _new_game()
	await _check_hall()
	await _check_box()
	await _check_rack()
	await _check_loft()
	await _check_fortunes()
	await _check_names()
	print("Hall of Names: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _new_game() -> void:
	root.disable_3d = true  # (Until there's a picture to take.)
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	_player = current_scene.get_node("Player")
	_clock = HiveClock.find(self)
	_shop = HallOfNames.find(self)
	_said.clear()
	_player.message.connect(func(text: String) -> void: _said.append(text))
	await _frames(10)


func _check_luck() -> void:
	print("- luck")
	Luck.state = {}
	_check(Luck.bad(0.45) == 0.45 and Luck.good(0.3) == 0.3 and Luck.extra_kin(0.0) == 0, "no fortune, no difference")
	for tilt: float in [-1.0, 0.0, 1.0]:
		var odds := Luck.odds(tilt)
		var total := 0.0
		for chance in odds:
			total += chance
		_check(is_equal_approx(total, 1.0), "at karma %+.0f: %s" % [tilt, " ".join(odds.map(func(c: float) -> String: return "%.0f%%" % (c * 100.0)))])
	_check(Luck.odds(1.0)[0] > Luck.odds(0.0)[0] and Luck.odds(-1.0)[5] > Luck.odds(0.0)[5], "good karma draws better ones, bad karma worse")
	var plain := Luck.odds(0.0)[0]
	Luck.state["grace"] = Luck.INCENSE_GRACE
	_check(Luck.odds(0.0)[0] > plain, "incense helps")
	Luck.draw(0.0, 0.0)
	_check(Luck.value() == 1.0 and not Luck.state.has("grace"), "the best one: %s" % Luck.title())
	_check(Luck.bad(0.4) < 0.4 and Luck.good(0.4) > 0.4 and Luck.extra_kin(0.0) > 0 and Luck.extra_kin(0.99) == 0, "chances go your way")
	_check(not Luck.can_tie(), "nobody ties up a good one")
	Luck.pass_hours(23.5)
	_check(Luck.has_fortune() and Luck.hours_left() == 1, "still going after 23 and a half hours")
	Luck.pass_hours(1.0)
	_check(not Luck.has_fortune() and Luck.state.is_empty(), "gone after 24")
	Luck.draw(0.0, 0.9999)
	_check(Luck.value() == -1.0 and Luck.bad(0.4) > 0.4, "the worst one: %s" % Luck.title())
	Luck.tie()
	_check(Luck.value() == -0.5 and not Luck.can_tie(), "half as bad once it's tied")
	_check(FortuneSlip.numeral(41) == "四十一" and FortuneSlip.numeral(10) == "十" and FortuneSlip.numeral(7) == "七", "numbers are written properly")


## Every line leads somewhere, and the font has everything it's asked for.
func _check_words() -> void:
	print("- words")
	for id: String in NamesLines.CONVERSATIONS:
		var talk: Dictionary = DialogueLibrary.get_conversation(id)
		var reached := {"start": true, "again": true, "menu": true}
		for opening: Dictionary in talk.get("openings", []):
			reached[opening["next"]] = true
		for key: String in talk:
			if key == "openings":
				continue
			var node: Dictionary = talk[key]
			for choice: Dictionary in node.get("choices", []):
				reached[choice.get("next", "")] = true
			reached[node.get("next", "")] = true
			if node.has("choices_from"):
				reached[node["choices_from"]] = true
		for key: String in reached:
			if key != "":
				_check(talk.has(key), "%s: %s" % [id, key])
		for key: String in talk:
			_check(key == "openings" or reached.has(key), "%s gets to %s" % [id, key])
	var missing := ""
	for file in DirAccess.get_files_at("res://scripts/names"):
		if file.ends_with(".gd"):
			for letter in FileAccess.get_file_as_string("res://scripts/names/" + file):
				for font: String in [HallKit.FONT, HallKit.DOTS, HallKit.BLOCK]:
					if letter.unicode_at(0) > 0x2E7F and not (load(font) as Font).has_char(letter.unicode_at(0)):
						missing += letter
	_check(missing == "", "every character's in the fonts %s" % missing)


func _check_hall() -> void:
	print("- the hall")
	_check(_shop != null, "it's there")
	_put(Vector3(0.0, 0.05, -1.8))
	await _physics(5)
	for i in 110:
		_player.velocity = _shop.global_basis * Vector3(0.0, 0.0, 2.5)
		_player.move_and_slide()
		await physics_frame
	_check(_shop.to_local(_player.global_position).z > 1.8, "you can walk in (z %.1f)" % _shop.to_local(_player.global_position).z)
	await _focus(Vector3(1.8, 0.05, 2.4), "sogabe", "Ren's at the desk")
	await _focus(Vector3(1.55, 0.05, 4.7), "quill", "Harl's at the board")
	await _focus(Vector3(0.2, 0.05, 2.1), "OfferingBox", "the box is in reach")
	await _focus(Vector3(2.5, 0.05, 0.95), "Fortunes", "so is the machine")
	await _focus(Vector3(-2.7, 0.05, 6.75), "Arrears", "and the drawers in arrears")
	await _physics(30)
	var map: RID = _shop.get_world_3d().navigation_map
	var from := _shop.to_global(Vector3(0.0, 0.0, -6.0))
	for spot: Node in _shop.find_children("PayRespects*", "Marker3D", true, false):
		var to: Vector3 = (spot as Node3D).global_position
		var path := NavigationServer3D.map_get_path(map, from, to, true)
		_check(not path.is_empty() and path[path.size() - 1].distance_to(to) < 0.6, "townsfolk can get to %s" % spot.name)
	_clock.advance(6.0)
	await _physics(30)
	_check(_clock.curfew and _shop._find_keeper().visible, "it's open after curfew, and Ren's still up")


func _focus(at: Vector3, who: String, what: String) -> void:
	_put(at)
	await _physics(20)
	var target: Area3D = _player.focus_target()
	var found := ""
	if target:
		var npc := target.get_parent() as Npc
		found = npc.npc_id if npc else String(target.name)
	_check(found == who, "%s (%s)" % [what, found])


func _check_box() -> void:
	print("- the offering box")
	var bag: Inventory = _player.inventory
	var karma: Karma = _player.karma
	bag.add(Traders.KIN, 20)
	var good := karma.good
	_put(Vector3(0.2, 0.05, 2.1))
	await _physics(20)
	_player.interact_focused()
	await _frames(3)
	var menu := ChoiceMenu.current(self)
	_check(menu != null, "opens its menu")
	menu._choose(0)
	_check(bag.count(Traders.KIN) == 19 and karma.good == good + HallOfNames.INCENSE_KARMA and Luck.state.has("grace"), "a stick of incense is a Kin")
	menu._choose(0)
	_check(bag.count(Traders.KIN) == 19, "one's enough")
	menu._choose(1)
	await _frames(2)
	_check(not menu.is_open() and bag.count(Traders.KIN) == 19 + HallOfNames.LID_KIN and karma.bad == -HallOfNames.LID_KARMA, "the lid comes off")
	_check(Luck.value() == -1.0 and DialogueState.has_flag("names_robbed"), "and it costs you")
	_check(_shop._box_options(_player).all(func(option: Array) -> bool: return option[0] != "force"), "once")
	_shop.dialogue_action("names_square", _player)
	_check(DialogueState.has_flag("names_squared"), "you can put it back")


func _check_rack() -> void:
	print("- drawers in arrears")
	var bag: Inventory = _player.inventory
	var karma: Karma = _player.karma
	_check(HallLedger.next() == 0 and HallLedger.hours_left() > 40.0, "nobody's been wiped yet (%.0f hours)" % HallLedger.hours_left())
	_put(Vector3(-2.7, 0.05, 6.75))
	await _physics(20)
	_player.interact_focused()
	await _frames(3)
	var menu := ChoiceMenu.current(self)
	_check(menu != null and menu._title.text == "YUTAKA ISHIKAWA", "the first of them's up")
	var kin := bag.count(Traders.KIN)
	var good := karma.good
	menu._choose(1)
	_check(HallLedger.of(0) == HallLedger.KEPT and bag.count(Traders.KIN) == kin - 5 and karma.good == good + HallOfNames.NAME_KARMA, "five Kin keeps them lit")
	menu._choose(1)
	_check(bag.count(Traders.KIN) == kin - 5, "once")
	menu._choose(3)
	_check(menu._title.text == "T. VOSS" and menu._selected == 3, "on to the next")
	var bad := karma.bad
	menu._choose(2)
	_check(HallLedger.of(1) == HallLedger.TAKEN and bag.count(HallLedger.CORE) == 1 and karma.bad == bad - HallOfNames.CORE_KARMA, "or you can have the core out")
	_check(Traders.sell_price("electrics", HallLedger.CORE) == 14, "Arata gives %d for it" % Traders.sell_price("electrics", HallLedger.CORE))
	menu._choose(1)
	_check(HallLedger.of(1) == HallLedger.KEPT and bag.count(HallLedger.CORE) == 0, "and put it back")
	menu._choose(0)
	await _frames(3)
	_check(ChoiceMenu.current(self) == null and _shop.room.ghost.who == 29 and _shop.room.ghost._materials.size() > 3, "they stand up over the projector (%d parts)" % _shop.room.ghost._materials.size())
	await _physics(660)
	_check(_shop.room.ghost.who != 29, "and sit down again")
	HallLedger.state["left"] = 1.0
	_clock.advance(1.5)
	_check(HallLedger.of(2) == HallLedger.WIPED and HallLedger.next() == 3, "time runs out for the next one")
	HallLedger.pass_hours(1000.0)
	_check(HallLedger.next() == -1 and HallLedger.count(HallLedger.WIPED) == 14, "and in the end for all of them but yours")
	_shop.refresh()


func _check_loft() -> void:
	print("- upstairs")
	_put(Vector3(HallRoom.STAIR_X, 0.05, 1.3))
	await _physics(5)
	for i in 190:
		_player.velocity = _shop.global_basis * Vector3(0.0, _player.velocity.y - 0.3, 2.4)
		_player.move_and_slide()
		await physics_frame
	var at := _shop.to_local(_player.global_position)
	_check(at.y > HallLoft.FLOOR - 0.1 and at.z > HallRoom.LOFT_Z, "you can walk up (%.1f, %.1f)" % [at.y, at.z])
	await _focus(Vector3(-1.6, HallLoft.FLOOR + 0.05, 5.95), "itsuki", "Itsuki's at the terminal")


func _check_fortunes() -> void:
	print("- fortunes")
	var bag: Inventory = _player.inventory
	_check(not _shop._kin(_player) == 0, "you've Kin to draw with")
	Luck.state["left"] = Luck.DAY
	_clock.advance(23.0)
	_check(Luck.hours_left() == 1, "the clock wears it off (%d left)" % Luck.hours_left())
	_clock.advance(1.5)
	_check(not Luck.has_fortune(), "till it's gone")
	var kin := bag.count(Traders.KIN)
	_shop.draw_fortune(_player)
	_check(Luck.has_fortune() and bag.count(Traders.KIN) == kin - 1, "drew one: %s" % Luck.title())
	var slip := get_first_node_in_group(FortuneSlip.GROUP) as FortuneSlip
	_check(slip != null and _player.input_locked, "and it's in your hand")
	_shop.draw_fortune(_player)
	_check(bag.count(Traders.KIN) == kin - 1, "one a day")
	await create_timer(2.8).timeout
	slip._close()
	_check(not _player.input_locked, "put away again")
	Luck.state.clear()
	_shop.kick_machine(_player)
	_check(Luck.has_fortune() and bag.count(Traders.KIN) == kin - 1, "a kick's free: %s" % Luck.title())
	get_first_node_in_group(FortuneSlip.GROUP).free()
	_player.input_locked = false
	Luck.state["fortune"] = Luck.CURSED
	_shop.tie_fortune()
	_check(Luck.value() == -0.5 and _shop.room._tied.visible, "a bad one goes on the cables")
	Luck.state["fortune"] = 0
	Luck.state.erase("tied")
	var stash := {}
	for i in 60:
		Luck.sweeten(stash)
	_check(int(stash.get(Traders.KIN, 0)) > 10, "a good one finds you Kin (%d in 60)" % int(stash.get(Traders.KIN, 0)))


func _check_names() -> void:
	print("- the names")
	_check(_shop.room.sallow_cell == HallFaces.VACANT and not _shop.room._threads.visible, "nothing up yet")
	_shop.dialogue_action("names_sallow_wall", _player)
	_check(_shop.room.sallow_cell == HallFaces.SCRAMBLED, "Emric can be lit with no face on")
	_shop.dialogue_action("names_sallow_turn", _player)
	_check(_shop.room.sallow_cell == HallFaces.SALLOW, "and have it put back")
	_shop.dialogue_action("names_crew_tell", _player)
	_check(_shop.room._threads.visible, "Ren marks the ones who've been in")
	DialogueState.set_flag("shaft_reported")
	_shop.refresh()
	_check(not _shop.room._threads.visible, "but not if Dagbore have them")


func _take_shots() -> void:
	(current_scene.find_children("*", "QuestTracker", true, false)[0] as CanvasLayer).visible = false
	_camera = Camera3D.new()
	_camera.fov = 62.0
	current_scene.add_child(_camera)
	_camera.make_current()
	_put(Vector3(-14.0, 0.05, -8.0))
	root.disable_3d = false
	await _frames(8)
	for shot: Array in [
		["01-front", Vector3(-2.6, 1.9, -9.5), Vector3(0.0, 4.0, 0.0)],
		["02-door", Vector3(0.6, 1.7, -2.4), Vector3(0.1, 2.5, 4.0)],
		["03-inside", Vector3(0.9, 1.7, 0.6), Vector3(-0.1, 2.9, 8.0)],
		["04-desk", Vector3(-0.4, 1.7, 1.4), Vector3(3.6, 1.5, 2.8)],
		["05-machine", Vector3(0.8, 1.6, 1.3), Vector3(3.9, 1.5, 0.9)],
		["06-crew", Vector3(1.2, 1.7, 5.2), Vector3(3.9, 1.8, 4.2)],
		["07-shrine", Vector3(-1.2, 1.6, 5.2), Vector3(0.5, 1.4, 8.0)],
		["08-rack", Vector3(-1.5, 1.6, 6.4), Vector3(-3.7, 1.5, 6.8)],
		["09-street", Vector3(-9.0, 2.2, -8.0), Vector3(2.0, 3.8, 0.0)],
		["10-loft", Vector3(-2.7, 4.9, 5.7), Vector3(2.2, 3.7, 7.6)],
		["12-down", Vector3(0.9, 4.7, 5.75), Vector3(-1.4, 2.4, 1.0)],
		["14-ghost", Vector3(-0.8, 1.6, 2.3), Vector3(0.2, 1.75, 4.2)],
		["13-up", Vector3(1.0, 1.6, 3.2), Vector3(-1.5, 6.5, 6.5)],
	]:
		if shot[0] in ["02-door", "03-inside", "12-down", "14-ghost"]:
			_shop.room.ghost.play([29, 4, 28][int(shot[0]) % 3], "", 60.0)
			_shop.room.ghost._shown = 1.0
		if _wanted(shot[0]):
			await _look(shot[0], shot[1], shot[2])
	if _wanted("11"):
		_player.inventory.add(Traders.KIN, 9)
		_shop.light_incense(_player)
		_shop.draw_fortune(_player)
		Luck.state["fortune"] = 5
		(get_first_node_in_group(FortuneSlip.GROUP) as Node).free()
		FortuneSlip.open_for(_player, _shop.tie_fortune)
		await create_timer(1.2).timeout
		await _look("11-slip", Vector3(1.2, 1.7, 1.3), Vector3(3.9, 1.5, 0.9))
	print("shots done")


func _wanted(shot: String) -> bool:
	return _only == "" or shot.substr(0, 2) in _only.split(",")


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
