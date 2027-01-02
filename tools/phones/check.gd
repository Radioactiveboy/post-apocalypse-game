extends SceneTree
## Checks the pay phones on the Wesland landing (PayPhones, PhoneScreen,
## HomeCall) and the empty unit across from them (LandingUnit): that every
## line leads somewhere and fits, and then the thing itself in the real game
## scene. Exits with 1 if anything's wrong. With a real renderer it can save
## pictures too:
##
##     godot --headless --path . --script res://tools/phones/check.gd --fixed-fps 60
##     godot --path . --script res://tools/phones/check.gd --fixed-fps 60 -- shots=/tmp/phones
##     (and again with --rendering-method gl_compatibility)
##
## "only=" picks parts by comma: lines, place, call, others.

var _shots := ""
var _only := ""
var _failed := 0
var _player: CharacterBody3D
var _camera: Camera3D
var _stair: Node3D
var _said: Array[String] = []


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shots="):
			_shots = arg.trim_prefix("shots=")
			DirAccess.make_dir_recursive_absolute(_shots)
		if arg.begins_with("only="):
			_only = arg.trim_prefix("only=")
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_size = Vector2i(1280, 720)
	_run.call_deferred()


func _run() -> void:
	if _wants("lines"):
		_check_lines()
	if _only != "lines":
		SaveGame.prepare_new()
		change_scene_to_file(SaveGame.GAME_SCENE)
		await scene_changed
		current_scene.get_node("AutoSave").set_process(false)
		_player = current_scene.get_node("Player")
		_player.message.connect(func(text: String) -> void: _said.append(text))
		_stair = current_scene.find_child("PayPhones", true, false).get_parent()
		if _shots != "":
			_camera = Camera3D.new()
			_camera.fov = 70.0
			current_scene.add_child(_camera)
			RenderingServer.render_loop_enabled = false
		await _physics(5)
		for part: Array in [["place", _check_place], ["call", _check_call], ["others", _check_others]]:
			if _wants(part[0]):
				print("- ", part[0])
				await part[1].call()
	print("Pay phones: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _wants(part: String) -> bool:
	return _only == "" or part in _only.split(",")


# --- What's said -----------------------------------------------------------------------

func _check_lines() -> void:
	print("- lines")
	var reached := {"hello": true, "cut_back": true, "again": true, "again_night": true, "lift_news": true, "cold_news": true, "menu": true}
	for id: String in HomeCall.NODES:
		var node: Dictionary = HomeCall.NODES[id]
		_check(HomeCall.NAMES.has(node["who"]), "%s: somebody says it" % id)
		_check(CharacterFace.MOODS.has(node.get("mood", "calm")), "%s: a mood there is" % id)
		var ways: Array = [node.get("next", ""), node.get("choices_from", "")]
		ways.append_array((node.get("ways", []) as Array).map(func(way: Array) -> String: return way[1]))
		ways.append_array((node.get("choices", []) as Array).map(func(choice: Dictionary) -> String: return choice["next"]))
		for way: String in ways:
			reached[way] = true
			_check(way == "" or HomeCall.NODES.has(way), "%s goes to %s" % [id, way])
		var said: Array = node["text"] if node["text"] is Array else [node["text"]]
		var font := MenuStyle.font(500, 0)
		for words: String in said:
			var high := font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, PhoneScreen.TALK.size.x - 48.0, 20).y
			_check(high < 90.0, "%s fits in three lines" % id)
	for id: String in HomeCall.NODES:
		_check(reached.has(id), "%s can be got to" % id)
	var numbers := PhoneBook.NUMBERS.map(func(entry: Dictionary) -> String: return entry["number"])
	for number: String in numbers:
		_check(number.length() == 4 and numbers.count(number) == 1, "%s is a number" % number)


# --- The landing ------------------------------------------------------------------------

func _check_place() -> void:
	var y := EastStair.LANDING_Y + 0.05
	_check(not _player.quests.is_active("ring_home"), "no mention of it downstairs")
	_check(await _walk(Vector3(-2.0, y, 39.8), Vector3(0.75, y, 39.8)), "you can walk into the empty unit")
	_check(await _walk(Vector3(0.76, y, 39.6), Vector3(0.76, y, 37.0)), "past the counter")
	_check(await _walk(Vector3(1.4, y, 37.0), Vector3(1.4, y, 34.8)), "and through to the back")
	_check(absf(_player.global_position.y - EastStair.LANDING_Y) < 0.2, "on a floor (%.2f)" % _player.global_position.y)
	_check(not await _walk(Vector3(1.5, y, 39.0), Vector3(3.2, y, 39.0)), "but not out of the far side")
	_check(await _walk(Vector3(-5.9, y, 39.4), Vector3(-5.9, y, 42.9)), "there's room past the phones")
	await _physics(40)
	_check(_player.quests.stage("ring_home") == "ring", "seeing them puts it in the journal (%s)" % _player.quests.stage("ring_home"))
	for spot: String in ["PostSpot", "ShelvesSpot", "DeadPhone1", "DeadPhone2", "DeadPhone4"]:
		var found := _stair.find_child(spot, true, false)
		_check(found != null, "%s is there" % spot)
		if found:
			found.call("interact", _player)
	_check(_said.size() == 5 and not "" in _said, "and each says something")
	if _shots == "":
		return
	_player.global_position = _stair.to_global(Vector3(-4.0, y, 41.0))
	await _seconds(1.5)
	await _shot("01-landing", Vector3(-4.0, y + 1.75, 38.3), Vector3(-4.3, y + 1.2, 44.0), 85.0)
	await _shot("02-phones", Vector3(-4.3, y + 1.6, 41.4), Vector3(-7.7, y + 1.35, 41.2))
	await _shot("03-working", Vector3(-6.3, y + 1.65, 41.15), Vector3(-7.7, y + 1.4, 40.8), 60.0)
	await _shot("04-doorway", Vector3(-4.4, y + 1.6, 40.6), Vector3(0.0, y + 1.4, 39.8))
	await _shot("05-front", Vector3(0.45, y + 1.65, 40.2), Vector3(1.4, y + 0.9, 37.2), 80.0)
	await _shot("06-back", Vector3(1.4, y + 1.65, 36.8), Vector3(1.1, y + 0.8, 33.4), 80.0)
	await _shot("07-alley", Vector3(4.0, 6.5, 36.0), Vector3(0.0, 6.4, 39.0), 80.0)


# --- Ringing home -----------------------------------------------------------------------

func _check_call() -> void:
	var bank := PayPhones.find(self)
	var phone := bank.get_node("PayPhone") as PayPhone
	_stand()
	await _physics(40)
	_check(phone.prompt() == "[E] Use the pay phone", "it can be used")
	var kin: int = _player.inventory.count("imperial_kin")
	phone.interact(_player)
	var screen := _screen()
	_check(screen != null and _player.input_locked, "and holds you still")
	await _seconds(1.2)
	await _save("10-directory")
	# Every key, and a number nobody has.
	for key in "9998":
		screen._press(key)
	_check(screen.state == PhoneScreen.State.RINGING and screen._entry["name"] == "NO SUCH NUMBER", "a wrong number rings")
	_check(_player.inventory.count("imperial_kin") == kin - (PhoneBook.COST if kin >= PhoneBook.COST else 0), "and costs the same")
	await _until(func() -> bool: return screen.state == PhoneScreen.State.RECORDING, 6.0)
	await _seconds(2.0)
	await _save("11-recording")
	screen._act("no")
	_check(screen.state == PhoneScreen.State.OVER, "you can hang up on a recording")
	screen._act("yes")
	screen._act("yes")
	await _seconds(3.4)
	_check(screen.state == PhoneScreen.State.RINGING and screen._digits == PhoneBook.HOME, "home's the first in the book")
	await _save("12-ringing")
	# With nothing to pay with, it's still put through.
	_player.inventory.remove("imperial_kin", _player.inventory.count("imperial_kin"))
	await _until(func() -> bool: return screen.state == PhoneScreen.State.TALK, 6.0)
	_check(screen.state == PhoneScreen.State.TALK and screen._node == HomeCall.NODES["hello"], "Mum picks up")
	await _until(func() -> bool: return screen._is_said(), 12.0)
	await _seconds(0.4)
	await _save("13-hello")
	screen._answer(0)
	await _seconds(1.5)
	# Cut off: they ring you back.
	screen._act("no")
	_check(screen.state == PhoneScreen.State.TALK, "once isn't enough to hang up on them")
	screen._act("no")
	_check(screen.state == PhoneScreen.State.OVER and DialogueState.has_flag(HomeCall.CUT_OFF), "twice is")
	await _seconds(1.5)
	await _save("14-hung-up")
	screen.shut()
	await _seconds(0.6)
	_check(not _player.input_locked and _screen() == null, "and it lets go of you")
	await _until(func() -> bool: return bank.ringing, PayPhones.RESTS + 2.0)
	_check(bank.ringing and phone.prompt() == "[E] Answer the phone", "it rings")
	if _shots != "":
		await _shot("15-rings", Vector3(-5.6, 7.1, 41.9), Vector3(-7.7, 7.2, 40.8))
	phone.interact(_player)
	screen = _screen()
	await _until(func() -> bool: return screen.state == PhoneScreen.State.TALK, 4.0)
	_check(screen._node == HomeCall.NODES["cut_back"], "and it's them")
	# The rest of it, a bit at a time, to where the line goes.
	var seen := {}
	await _talk(screen, seen, func() -> bool: return screen._tuning)
	_check(seen.has("vital") and seen.has("show_you"), "they want you home, and have something to show you")
	_check(screen._tuning, "then the line goes")
	await _seconds(1.0)
	_check(screen._shown == 0.0, "and there's nothing to hear")
	await _save("16-lost")
	screen._act("yes")
	_check(screen._tuning, "which can't be skipped")
	screen.tune = screen.station
	await _seconds(2.2)
	_check(screen._shown > 10.0, "till you find them")
	await _save("17-found")
	await _until(func() -> bool: return screen._is_said(), 20.0)
	_check(not screen._tuning, "and then it holds")
	await _talk(screen, seen, func() -> bool: return screen.state == PhoneScreen.State.OVER)
	_check(DialogueState.has_flag(HomeCall.CALLED) and DialogueState.has_flag("home_promised"), "you said you'd come")
	screen.shut()
	await _seconds(1.5)
	_check(_player.quests.is_complete("ring_home"), "and that's that done")
	_check(_player.quests.stage("get_home") == "find_way_up", "no use waiting for a lift (%s)" % _player.quests.stage("get_home"))
	_check(not HomeCall.wants_you(), "they've nothing to ring for")


## Anything they're waiting to talk about, and everything you can ask.
func _check_others() -> void:
	_stand()
	for flag: String in [HomeCall.CUT_OFF, HomeCall.CALLED]:
		DialogueState.set_flag(flag)
	_check(HomeCall.news() == "", "no news")
	DialogueState.set_flag("drax_known")
	DialogueState.set_flag("lift_running")
	DialogueState.set_flag(LiftPower.PREFIX + LiftPower.HEATING)
	_check(HomeCall.opening(self) == "lift_news", "they've heard the lift")
	for round_k in 2:
		var screen := PhoneScreen.open_for(_player, round_k == 0)
		if round_k == 1:
			await _seconds(0.9)
			await _save("20-later")
			screen._dial(PhoneBook.HOME)
		await _until(func() -> bool: return screen.state == PhoneScreen.State.TALK, 8.0)
		var seen := {}
		if round_k == 0:
			await _talk(screen, seen, func() -> bool: return screen._offered.size() > 3)
			_check(seen.has("lift_news_2") and seen.has("cold_news"), "the lift, and then the cold")
			await _seconds(0.3)
			await _save("21-menu")
		await _talk(screen, seen, func() -> bool: return screen.state == PhoneScreen.State.OVER)
		_check(seen.has("bye"), "and you can say goodbye (%s)" % [seen.keys()])
		screen.shut()
		await _seconds(0.6)
	_check(DialogueState.has_flag("home_warned") and DialogueState.has_flag("home_asked_clue"), "everything got asked")
	_check(HomeCall.news() == "", "nothing left to ring about")


## Goes through a call taking whatever's offered first, hurrying them along.
func _talk(screen: PhoneScreen, seen: Dictionary, done: Callable) -> void:
	for k in 400:
		if done.call() or not is_instance_valid(screen) or screen.closing:
			return
		if screen.state == PhoneScreen.State.TALK:
			seen[HomeCall.NODES.find_key(screen._node)] = true
			if screen._tuning:
				screen.tune = screen.station
			else:
				screen._act("yes")
		await _physics(3)
	_check(false, "the call got stuck at %s" % HomeCall.NODES.find_key(screen._node))


# --- Helpers ------------------------------------------------------------------------------

func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		print("  FAILED: ", what)


func _screen() -> PhoneScreen:
	return get_first_node_in_group(MachineScreen.GROUP) as PhoneScreen


func _stand() -> void:
	_player.global_position = _stair.to_global(Vector3(-6.6, EastStair.LANDING_Y + 0.05, 40.8))
	_player.velocity = Vector3.ZERO


func _walk(from: Vector3, to: Vector3) -> bool:
	_player.global_position = _stair.to_global(from)
	to = _stair.to_global(to)
	for k in 200:
		var gap := to - _player.global_position
		gap.y = 0.0
		if gap.length() < 0.2:
			return true
		_player.velocity = gap.normalized() * 2.5 + Vector3.DOWN
		_player.move_and_slide()
		await physics_frame
	return false


func _shot(called: String, from: Vector3, to: Vector3, fov := 70.0) -> void:
	_camera.fov = fov
	_camera.look_at_from_position(_stair.to_global(from), _stair.to_global(to))
	_camera.make_current()
	await _seconds(0.5)
	await _save(called, true)


func _save(called: String, mine := false) -> void:
	if _shots == "":
		return
	_player.visible = not mine
	var over: Array = current_scene.find_children("*", "CanvasLayer", true, false).filter(func(layer: CanvasLayer) -> bool: return layer.visible) if mine else []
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
