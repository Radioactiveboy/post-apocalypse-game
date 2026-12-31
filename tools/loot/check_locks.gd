extends SceneTree
## Checks the two lock games, LockpickGame and DigilockGame, by playing them
## with real input, and how containers and doors offer them. Exits with 1 if
## anything's wrong. With a real renderer it takes pictures instead:
##
##     godot --headless --path . --script res://tools/loot/check_locks.gd
##     godot --path . --script res://tools/loot/check_locks.gd -- shots=/tmp/lock-shots (with --fixed-fps 60)
##     (and again with --rendering-method gl_compatibility; only=pick, only=digi or only=world for one)

var _shots := ""
var _only := ""
var _failed := 0
var _result := ""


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
	InputSetup.register()
	if _shots != "":
		await _take_shots()
		quit(0)
		return
	if _only in ["", "pick"]:
		for level in [1, 2, 3]:
			await _check_pick(level)
		await _check_snapping()
	if _only in ["", "digi"]:
		_check_glyphs()
		for level in [1, 2, 3]:
			await _check_digi(level)
		await _check_digi_mistakes()
	if _only in ["", "world"]:
		await _check_world()
	print("Locks: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _check(ok: bool, what: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failed += 1


## An empty bag as far as anyone knows, but with the hacking gear in it, which
## isn't a real item yet.
class DeckBag:
	extends Inventory

	func count(id: String) -> int:
		return 1 if id == DigiLock.TOOL else super(id)


func _click(down: bool, at: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = at
	root.push_input(event, true)


func _move(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	root.push_input(event, true)


func _key(code: Key, down := true) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	root.push_input(event, true)


## Waits for `done`, up to so many frames.
func _until(done: Callable, frames := 1500) -> bool:
	for i in frames:
		if done.call():
			return true
		await process_frame
	return false


func _pick_game(level: int, bag: Inventory) -> LockpickGame:
	var game := LockpickGame.new()
	root.add_child(game)
	_result = ""
	game.finished.connect(func(success: bool) -> void: _result = "open" if success else "shut")
	game.start(level, bag, "Test lock")
	await _frames(3)
	return game


## Picks a lock as a person would: point at the binding pin, push it up with
## the mouse until it's in the window, let go; twice if it's a spool. Every
## other pin by keyboard.
func _check_pick(level: int) -> void:
	var bag := _bag(3)
	var game: LockpickGame = await _pick_game(level, bag)
	var spools := 0
	var lifts := 0
	var by_key := false
	while game._state == "play" and lifts < 20:
		var pin: int = game._binding_pin()
		lifts += 1
		_move(game._model.shear_on_screen(pin))
		await _until(func() -> bool: return absf(game._pick_x - pin) < 0.04 and game._pick_in > 0.6)
		var state: Dictionary = game._pins[pin]
		var was_caught: bool = state["caught"]
		# In an array, so the lambda below can move it.
		var hand: Array[Vector2] = [game._model.shear_on_screen(pin)]
		if by_key:
			_key(KEY_W)
		else:
			_click(true, hand[0])
		await _until(func() -> bool:
			if not by_key:
				hand[0].y -= 1.5
				_move(hand[0])
			return not game._lifting or absf(float(state["lift"]) + float(state["key"]) - 1.0) < game._window * 0.6)
		if by_key:
			_key(KEY_W, false)
		else:
			_click(false, hand[0])
		if state["caught"] and not was_caught:
			spools += 1
			_check(not state["set"], "a spool hangs up without setting")
		else:
			by_key = not by_key
		await _frames(2)
	_check(game._state == "won", "level %d picks with mouse and keys in %d lifts" % [level, lifts])
	_check(spools == LockpickGame.SPOOLS[level - 1], "it had %d spools" % spools)
	await _until(func() -> bool: return _result != "")
	_check(_result == "open" and bag.count("lockpick") == 3 and not game.visible, "it opens, and cost no picks")
	game.queue_free()


func _check_snapping() -> void:
	var bag := _bag(2)
	var game: LockpickGame = await _pick_game(1, bag)
	var pin: int = game._binding_pin()
	for left in [1, 0]:
		_move(game._model.shear_on_screen(pin))
		await _until(func() -> bool: return absf(game._pick_x - pin) < 0.04 and game._pick_in > 0.6)
		_key(KEY_SPACE)
		await _until(func() -> bool: return bag.count("lockpick") == left)
		_check(bag.count("lockpick") == left, "holding it past the line snaps the pick, %d left" % left)
		_key(KEY_SPACE, false)
	await _until(func() -> bool: return _result != "")
	_check(_result == "shut", "out of picks, it's over")
	# Loose pins never set, wherever you let go.
	bag.add("lockpick", 1)
	game.start(1, bag, "Test lock")
	var loose := (game._binding_pin() + 1) % 3
	game._target = loose
	await _until(func() -> bool: return absf(game._pick_x - loose) < 0.04 and game._pick_in > 0.6)
	_key(KEY_W)
	await _until(func() -> bool: return float(game._pins[loose]["lift"]) + float(game._pins[loose]["key"]) >= 0.97)
	_key(KEY_W, false)
	_check(not game._pins[loose]["set"], "a loose pin won't set")
	_key(KEY_ESCAPE)
	_result = ""
	await _until(func() -> bool: return _result != "")
	_check(_result == "shut" and bag.count("lockpick") == 1, "Esc gives up for free")
	game.queue_free()


func _check_glyphs() -> void:
	var fine := DigilockGame.GLYPHS.size() >= DigilockGame.MOST_SLOTS + 1
	for a in DigilockGame.GLYPHS.size():
		fine = fine and DigilockGame.GLYPHS[a].length() == 25
		for b in a:
			var apart := 0
			for i in 25:
				apart += 1 if DigilockGame.GLYPHS[a][i] != DigilockGame.GLYPHS[b][i] else 0
			if apart < 5:
				fine = false
				print("  glyphs %d and %d are only %d dots apart" % [a, b, apart])
	_check(fine, "the glyphs are all different enough")


func _digi_game(level: int) -> DigilockGame:
	var game := DigilockGame.new()
	root.add_child(game)
	_result = ""
	game.finished.connect(func(success: bool) -> void: _result = "open" if success else "shut")
	game.start(level, "Test lock")
	await _until(func() -> bool: return game._state == "play")
	return game


## Where on the screen a ring is, out to the right.
func _on_ring(game: DigilockGame, ring: int) -> Vector2:
	var half := game.size.y / 2.0
	return game.size / 2.0 + (game._centre() + Vector2(game._radius(ring), 0.0) * game._zoom()) * half


## Takes the rings from the inside out: brakes as the glyph comes up, lets go
## on it, and keeps its hands off while the sweep's near.
func _check_digi(level: int) -> void:
	var game: DigilockGame = await _digi_game(level)
	for ring in range(game._rings.size() - 1, -1, -1):
		_move(_on_ring(game, ring))
		_check(game._target == ring, "the mouse picks out ring %d" % (ring + 1))
		var state: Dictionary = game._rings[ring]
		for go in 5:
			await _until(func() -> bool: return game._sweep_left() > 1.6 and game._off_gate(state) * signf(state["going"]) < 0.0 and absf(game._off_gate(state)) < 0.4)
			_click(true, Vector2.ZERO)
			await _until(func() -> bool: return absf(game._off_gate(state)) < game._tolerance * 0.7 or not game._holding, 200)
			_click(false, Vector2.ZERO)
			if state["locked"]:
				break
		_check(state["locked"], "ring %d locks" % (ring + 1))
	_check(game._state == "won", "level %d hacked, trace at %d%%" % [level, roundi(game._trace * 100.0)])
	await _until(func() -> bool: return _result != "")
	_check(_result == "open" and not game.visible, "and it opens")
	game.queue_free()


func _check_digi_mistakes() -> void:
	var game: DigilockGame = await _digi_game(2)
	var wide := TAU / DigilockGame.SLOT_COUNTS[1]
	var ring: Dictionary = game._rings[0]
	for off: Array in [[1.0, true, "the wrong glyph jumps the trace"], [0.5, false, "between glyphs costs nothing"]]:
		game._sweep = 1.0
		ring["angle"] = -(int(ring["key"]) + off[0]) * wide
		var before := game._trace
		_key(KEY_SPACE)
		_key(KEY_SPACE, false)
		_check((game._trace - before > 0.1) == off[1] and not ring["locked"], off[2])
	var before := game._trace
	_key(KEY_SPACE)
	game._sweep = TAU - 0.05
	await _until(func() -> bool: return not game._holding, 200)
	_check(not game._holding and game._trace - before > 0.15, "holding through the sweep burns you")
	before = game._trace
	game._sweep = TAU - 0.05
	await _until(func() -> bool: return game._sweep < 1.0, 200)
	_check(game._trace - before < 0.02, "with your hands off, it goes by")
	_key(KEY_S)
	_check(game._target == 1, "the keys change ring")
	game._add_trace(1.0)
	await _until(func() -> bool: return _result != "")
	_check(_result == "shut", "traced, you're out")
	game.queue_free()


## In the game: a box and a gate with a Digi-Lock on, without the gear and with.
func _check_world() -> void:
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	var player: Node = current_scene.get_node("Player")
	await _frames(10)
	var said: Array[String] = []
	player.message.connect(func(text: String) -> void: said.append(text))
	var box := Stash.new()
	box.label = "strongbox"
	box.locked = true
	box.digital = true
	box.contents = {"scrap": 1}
	current_scene.add_child(box)
	_check(box.lock_name().contains("Digi-Lock") and box.examine_text().contains("Digi-Lock"), "the box says what's on it")
	box.interact(player)
	var menu: LootMenu = get_first_node_in_group(LootMenu.GROUP)
	_check(menu._options[0][0] == "digilock" and not menu._options[0][2], "no equipment, no hacking (%s)" % menu._options[0][1])
	menu.close()
	LockPick.open_digital(player, "Gate", 1, func() -> void: said.append("opened"))
	_check(not player.input_locked and not said.is_empty() and not said.has("opened"), "nor at a gate (%s)" % said.back())

	player.inventory = DeckBag.new()
	box.interact(player)
	_check(menu._options[0][2], "with it, there is")
	menu._choose(0)
	_check(menu._digilock.visible, "which starts the game")
	menu._digilock._finish(true)
	await _until(func() -> bool: return menu._mode == "menu")
	_check(not box.locked and box.picked and menu._options[0][0] == "search", "hacked, the box can be searched")
	menu.close()
	var again := Stash.new()
	again.load_state(box.save_state())
	_check(not again.locked and again.picked, "and it's still open after a load")
	again.free()
	LockPick.open_digital(player, "Gate", 1, func() -> void: said.append("opened"))
	var game := current_scene.get_node("LockPick").get_child(0) as DigilockGame
	_check(player.input_locked and game != null, "a gate starts the game too")
	game._finish(true)
	await _until(func() -> bool: return said.has("opened"))
	_check(said.has("opened") and not player.input_locked, "and opens")

	var unit: Dictionary = Apartments.unit("1-01")
	_check(not unit.get("digital", false), "flats have ordinary locks for now")


func _bag(picks: int) -> Inventory:
	var bag := Inventory.new()
	bag.add("lockpick", picks)
	return bag


func _frames(count: int) -> void:
	for i in count:
		await process_frame


## Frames nobody needs to see. Taking pictures wants --fixed-fps 60.
func _skip(count: int) -> void:
	RenderingServer.render_loop_enabled = false
	await _frames(count)
	RenderingServer.render_loop_enabled = true
	await _frames(2)


func _shoot(shot: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_shots, shot])


func _take_shots() -> void:
	# Something for the backdrop to blur.
	var wall := TextureRect.new()
	wall.texture = load("res://assets/ui/character_menu/skill_lockpicking.png")
	wall.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(wall)
	if _only in ["", "pick"]:
		var game := LockpickGame.new()
		root.add_child(game)
		game.start(3, _bag(6), "Document locker")
		await _skip(60)
		await _shoot("pick-1-start")
		for k in 2:
			game._pins[game._order[k]]["set"] = true
		game._bind_step = 2
		game._target = game._order[2]
		await _skip(30)
		game._grab(400.0, true)
		game._pins[game._target]["lift"] = 0.96 - float(game._pins[game._target]["key"])
		game._hand = game._pins[game._target]["lift"]
		game._strain = 0.5
		await _frames(3)
		await _shoot("pick-2-lifting")
		game._lifting = false
		for pin in game._pins:
			pin["set"] = true
		game._bind_step = 5
		game._win()
		await _skip(28)
		await _shoot("pick-3-turning")
		await _skip(40)
		await _shoot("pick-4-open")
		game.queue_free()
	if _only in ["", "digi"]:
		var game := DigilockGame.new()
		root.add_child(game)
		game.start(3, "Pump control")
		await _skip(24)
		await _shoot("digi-1-boot")
		await _skip(80)
		await _shoot("digi-2-start")
		for i: int in [0, 1]:
			game._rings[i]["locked"] = true
		game._target = 2
		await _skip(30)
		game._trace = 0.42
		game._sweep = 2.2
		game._hold()
		var ring := game._rings[2]
		ring["angle"] = -int(ring["key"]) * TAU / 8.0
		await _shoot("digi-3-holding")
		game._sweep = TAU - 0.01
		await _skip(4)
		await _shoot("digi-4-burnt")
		await _skip(40)
		for i: int in [2, 3, 4]:
			game._rings[i]["locked"] = true
		game._win()
		await _skip(22)
		await _shoot("digi-5-burst")
		await _skip(45)
		await _shoot("digi-6-granted")
		game.start(1, "Vending bank")
		await _skip(100)
		await _shoot("digi-7-level-1")
		game._add_trace(1.0)
		await _skip(50)
		await _shoot("digi-8-traced")
		game.queue_free()
	if _only in ["", "bench"]:
		wall.queue_free()
		change_scene_to_file("res://scenes/main_menu.tscn")
		await scene_changed
		await _skip(180)
		current_scene._on_bench()
		await _skip(40)
		await _shoot("bench-1")
		current_scene._bench._try(true, 2)
		await _skip(100)
		await _shoot("bench-2-digi")
