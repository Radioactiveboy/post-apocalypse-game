extends SceneTree
## Checks the Kawaraban in the real game scene: buying a tile and
## reading it, the board outside, the televisions, that every story there is fits, what makes the
## news and in what order, notices, Fude's tips, curfew, saving, and the
## camera. Exits with 1 if anything's wrong. With a real renderer it can save
## pictures too:
##
##     godot --headless --path . --script res://tools/news/check.gd
##     godot --headless --path . --script res://tools/news/check.gd -- only=fit
##     godot --path . --script res://tools/news/check.gd -- shots=/tmp/news-shots
##     (and again with --rendering-method gl_compatibility; only=05,12 for some)

const NIGHT := 5.5
const MORNING := 8.5

var _shots := ""
var _only := ""
var _failed := 0
var _player: Node3D
var _shop: NewsShop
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
	for part: Array in [["trade", _check_trade], ["read", _check_reading], ["sets", _check_sets], ["fit", _check_fit], ["news", _check_news], ["deeds", _check_deeds], ["notices", _check_notices], ["tips", _check_tips], ["night", _check_night], ["save", _check_save], ["camera", _check_camera]]:
		if _only == "" or _only == part[0]:
			print("- ", part[0])
			await _new_game()
			await part[1].call()
	print("Kawaraban: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _new_game() -> void:
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	_player = current_scene.get_node("Player")
	_clock = HiveClock.find(self)
	_shop = NewsShop.find(self)
	AtriumEvents.find(self).set_process(false)
	_said.clear()
	_player.message.connect(func(text: String) -> void: _said.append(text))
	await _seconds(0.7)


func _check_trade() -> void:
	var bag: Inventory = _player.inventory
	_check(ItemIcons.icons.has("news_tile"), "the tile has art")
	_check(_shop.keeper != null and _shop.keeper.visible, "Fude's in")
	_check(_shop.to_local(_shop.keeper.global_position).z > NewsShop.COUNTER_Z, "behind the counter")
	bag.add(Traders.KIN, 40)
	_check(Traders.buy_price("news", "news_tile") == 12, "a tile's twelve Kin (%d)" % Traders.buy_price("news", "news_tile"))
	_check(Traders.buy("news", "news_tile", 1, bag) == 1 and bag.count("news_tile") == 1, "you can buy one")
	_check(NewsDesk.owned() == [NewsDesk.FIRST_NUMBER], "and today's comes on it")
	_check(Traders.buys("news", "scrap") and not Traders.buys("news", "canned_food"), "Fude buys metal, not beans")
	for id: String in ["news_seller", "water_seller", "electrician"]:
		_check(not DialogueLibrary.get_conversation(id).is_empty(), "%s has something to say" % id)
	_check(NpcErrands.is_open(self, "buy_news"), "townsfolk can shop there")
	_put(Vector3(-2.2, 0.05, 1.85), 0.0)
	await _physics(20)
	_check(_player.focus_target() != null and _player.focus_target().get_parent() == _shop.keeper, "you can talk over the counter (%s)" % _player.focus_target())


func _check_reading() -> void:
	var bag: Inventory = _player.inventory
	bag.add(Traders.KIN, 13)
	Traders.buy("news", "news_tile", 1, bag)
	_player.use_slot(_slot_of("news_tile"))
	var reader := _reader()
	_check(reader != null and _player.input_locked, "using it opens it")
	if reader == null:
		return
	_check(bag.count("news_tile") == 1, "and doesn't use it up")
	_check(reader.numbers == [NewsDesk.FIRST_NUMBER] and not reader.is_locked(), "at today's, paid for")
	await _seconds(0.4)
	for i in NewsReader.TAGS.size():
		_check(reader.page == i and reader._page.get_child_count() > 2, "page %d's there" % (i + 1), true)
		_press(KEY_S)
		await _frames(2)
	_check(reader.page == NewsReader.TOP, "S goes round the pages")
	_press(KEY_5)
	await _frames(2)
	_check(reader.reel != null and reader._voice.playing, "5 is the newsreel, and it talks")
	_press(KEY_W)
	await _frames(2)
	_check(reader.reel == null and not reader._voice.playing, "until you go somewhere else")
	_press(KEY_E)
	await _frames(3)
	_check(_reader() == null and not _player.input_locked, "E puts it away")
	# Out of the pack, over the character menu.
	_player.input_locked = true
	NewsReader.open_for(_player)
	await _seconds(0.4)
	_press(KEY_ESCAPE)
	await _frames(3)
	_check(_reader() == null and _player.input_locked, "Esc goes back to the menu it was opened from")
	_player.input_locked = false
	# The next day's has to be paid for: there's one Kin left.
	_shop.new_edition()
	NewsReader.open_for(_player)
	await _seconds(0.4)
	reader = _reader()
	_check(reader.numbers == [NewsDesk.FIRST_NUMBER, NewsDesk.FIRST_NUMBER + 1] and reader.at == 1 and reader.is_locked(), "tomorrow it opens at the new one, with only the front to read")
	_press(KEY_E)
	await _frames(2)
	_check(_reader() == reader and reader.is_locked() and bag.count(Traders.KIN) == 1, "one Kin won't do it")
	bag.add(Traders.KIN, 3)
	_press(KEY_E)
	await _frames(2)
	_check(not reader.is_locked() and reader.page == NewsReader.BLOCK and bag.count(Traders.KIN) == 2, "two does, and the rest comes up")
	reader.pay()
	_check(bag.count(Traders.KIN) == 2, "you can't pay twice")
	_press(KEY_A)
	await _frames(2)
	_check(reader.at == 0 and not reader.is_locked(), "A turns to an older one")
	_press(KEY_A)
	_press(KEY_D)
	await _frames(2)
	_check(reader.at == 1, "and D back")
	reader.close()
	await _frames(3)
	# The board outside.
	_put_at(_shop.to_global(NewsShop.BOARD + Vector3(-0.1, 0.05, -1.3)), _shop.global_rotation.y)
	await _physics(20)
	_check(_player.focus_target() == _shop.board, "you can walk up to the board (%s)" % _player.focus_target())
	_shop.board.interact(_player)
	reader = _reader()
	_check(reader != null and reader.on_board and reader.is_locked(), "and read the front for nothing")
	reader.pay()
	_check(bag.count(Traders.KIN) == 2, "there's no slot on it")
	reader.close()
	await _frames(2)


## The televisions, and what's on them.
func _check_sets() -> void:
	var ids := {}
	for item: Dictionary in [NewsBulletins.OPENING, NewsBulletins.HELLO, NewsBulletins.CLOSING] + NewsBulletins.STANDING:
		ids[item["id"]] = item
	for art: String in NewsBulletins.OFFICIAL:
		ids[art] = NewsBulletins.official(art)
	for id: String in ids:
		_check(ResourceLoader.exists(NewsBulletins.clip(id)), "%s is read aloud" % id, true)
		_check(not ids[id].has("art") or ResourceLoader.exists(NewsReader.CUT % ids[id]["art"]), "%s has a picture" % id, true)
	for of: Dictionary in [NewsStories.DEEDS, NewsStories.FLAGS, NewsStories.EVENTS, NewsStories.FILLERS]:
		for key: String in of:
			_check(NewsBulletins.OFFICIAL.has(of[key]["art"]), "the Administration has a version of %s" % key, true)
	_check(true, "all %d items are there" % ids.size())
	await _seconds(0.6)
	var reel := _shop.sets.reel
	_check(reel.items.size() - int(reel.items.has(NewsBulletins.HELLO)) == 3 + NewsBulletins.EACH, "a bulletin's on")
	_put(Vector3(1.4, 0.05, 2.6), 0.0)
	await _seconds(0.5)
	var was := reel.time
	await _seconds(0.5)
	_check(reel.time > was and _shop.sets.voice.playing, "it plays while you're there")
	var seen := {}
	for i in 900:
		reel.advance(0.1)
		seen[reel.at] = true
	_check(seen.size() >= 4 + NewsBulletins.EACH, "all of it, then the test card, and round again")
	var hellos := 0
	for i in NewsReel.HELLOS:
		reel._begin(0)
		hellos += int(reel.items[1] == NewsBulletins.HELLO)
	_check(hellos == 1, "and he says who he is one time in %d" % NewsReel.HELLOS)
	_put(Vector3(0.0, 150.0, -32.0), 0.0)
	await _seconds(1.0)
	was = reel.time
	await _seconds(0.4)
	_check(reel.time == was, "and it isn't drawn for nobody")


## Every story as the lead, in second place, and on page two; every notice,
## verse and part of the serial.
func _check_fit() -> void:
	var keys: Array = NewsStories.DEEDS.keys().map(func(k: String) -> String: return "deed/" + k)
	keys.append("deed/Took Crake's stolen takings back")
	keys.append_array(NewsStories.FLAGS.keys().map(func(k: String) -> String: return "flag/" + k))
	keys.append_array(NewsStories.EVENTS.keys().map(func(k: String) -> String: return "event/" + k))
	keys.append_array(NewsStories.FILLERS.keys().map(func(k: String) -> String: return "fill/" + k))
	var notices := NewsStories.NOTICES.keys()
	NewsDesk.today(_player)
	NewsDesk.bought()
	var reader := NewsReader.open_for(_player)
	var edition := NewsDesk.edition(NewsDesk.FIRST_NUMBER)
	var small := {}
	for i in keys.size():
		var story := NewsStories.find(keys[i])
		_check(story.has_all(["kanji", "head", "text", "art", "rank"]), "%s is all there" % keys[i], true)
		_check(ResourceLoader.exists(NewsReader.CUT % story.get("art", "")), "%s has a picture" % keys[i], true)
		edition["stories"] = [keys[i], keys[(i + 1) % keys.size()], keys[(i + 2) % keys.size()], keys[(i + 3) % keys.size()]]
		edition["notices"] = range(4).map(func(k: int) -> String: return notices[(i + k) % notices.size()])
		edition["drip"] = i % NewsStories.DRIPS.size()
		edition["verse"] = i % NewsStories.VERSES.size()
		edition["correction"] = i % NewsStories.CORRECTIONS.size()
		edition["serial"] = i % (NewsStories.SERIAL.size() + 1) - 1
		for which in NewsReader.REEL:
			reader.show_page(which)
			for words in reader.overset:
				small[words] = true
	for words: String in small:
		_check(false, "fits the page: %s" % words)
	_check(small.is_empty(), "all %d stories fit wherever they go" % keys.size())
	# The fonts are cut down to what's used (tools/news/fonts.py).
	var missing := {}
	var said := ""
	for script: String in ["news_stories", "news_reader", "news_shop", "news_board", "news_bulletins", "news_reel", "news_core"]:
		said += FileAccess.get_file_as_string("res://scripts/news/%s.gd" % script)
	for face: String in [NewsKit.HEAVY, NewsKit.BRUSH, NewsKit.DOTS]:
		var font: Font = load(NewsReader.FONTS % face)
		for c in said:
			if c.unicode_at(0) > 0x2E7F and not font.has_char(c.unicode_at(0)):
				missing[c] = true
	_check(missing.is_empty(), "the fonts have every character (%s)" % "".join(missing.keys()))
	reader.close()
	await _frames(2)


func _check_news() -> void:
	var first := NewsDesk.today(_player)
	_check(first["stories"].size() == NewsDesk.STORIES and first["stories"].all(func(k: String) -> bool: return k.begins_with("fill/")), "with nothing to report, it's the usual")
	_check(NewsDesk.today(_player) == first, "today's news stays today's")
	var karma: Karma = _player.karma
	karma.record("Tipped a busker", 1)
	karma.record("Held up Fuku-Man", -8)
	DialogueState.set_flag("kings_rep")
	AtriumEvents.find(self)._recent.append("blackout")
	var next := NewsDesk.publish(_player)
	_check(next["no"] == int(first["no"]) + 1, "tomorrow's is a new number")
	_check(next["stories"][0] == "deed/Held up Fuku-Man", "the worst thing you did leads (%s)" % [next["stories"]])
	_check("flag/kings_rep" in next["stories"] and "event/blackout" in next["stories"], "with what else happened under it")
	_check(not "deed/Tipped a busker" in next["stories"], "and no room for the small stuff")
	var after := NewsDesk.publish(_player)
	_check(after["stories"].all(func(k: String) -> bool: return k.begins_with("fill/")), "none of it's news twice (%s)" % [after["stories"]])
	karma.record("Tipped a busker", 1)
	karma.record("Something the paper's never heard of", 3)
	_check(NewsDesk.publish(_player)["stories"].has("deed/Tipped a busker"), "a quiet day has room for small stuff, and it doesn't trip over the rest")
	# A busy one: what doesn't fit and still matters keeps a day.
	for deed: String in ["Held up Arata Denki", "Held up Nigori Mizu", "Caused an incident at RuneTech", "Burgled Fuku-Man", "Heckled a holy man"]:
		karma.record(deed, -3)
	NewsDesk.publish(_player)
	var late: Array = NewsDesk.publish(_player)["stories"]
	_check("deed/Burgled Fuku-Man" in late and not "deed/Heckled a holy man" in late, "a big story that didn't fit runs a day late (%s)" % [late])
	var seen := {}
	for i in 40:
		var made := NewsDesk.publish(_player)
		_check(made["stories"].size() == 4 and _different(made["stories"]) and _different(made["notices"]), "edition %d repeats nothing" % made["no"], true)
		for key: String in made["stories"]:
			seen[key] = true
	_check(seen.size() == NewsStories.FILLERS.size(), "every standby gets its turn")
	_check(NewsDesk.state["editions"].size() == NewsDesk.KEEP, "and old editions are let go")


## The ledger's words and the paper's have to match exactly.
func _check_deeds() -> void:
	var source := ""
	for path in _scripts("res://scripts"):
		if not path.begins_with("res://scripts/news/"):
			source += FileAccess.get_file_as_string(path)
	for deed: String in NewsStories.DEEDS:
		_check(source.contains('"%s"' % deed), "\"%s\" is something you can do" % deed, true)
	for flag: String in NewsStories.FLAGS:
		_check(source.contains('"%s"' % flag) or DialogueLibrary.get_conversation("news_seller").values().any(func(node: Variant) -> bool: return node is Dictionary and node.get("set", "") == flag), "the flag %s gets set" % flag, true)
	for id: String in NewsStories.EVENTS:
		_check(source.contains('"%s"' % id), "the event %s happens" % id, true)
	_check(true, "every story's about something that can happen")


func _check_notices() -> void:
	var first: Array = NewsDesk.today(_player)["notices"]
	var jobs := func(ids: Array) -> int: return ids.filter(func(id: String) -> bool: return NewsStories.NOTICES[id].has("unless")).size()
	_check(jobs.call(first) == 2, "two of the four notices are work you've not found (%s)" % [first])
	for id: String in NewsStories.NOTICES:
		var unless: Variant = NewsStories.NOTICES[id].get("unless", [])
		for flag: String in (unless if unless is Array else [unless]):
			DialogueState.set_flag(flag)
	_check(jobs.call(NewsDesk.publish(_player)["notices"]) == 0, "once you've found it all, they stop")


func _check_tips() -> void:
	var conversation := DialogueLibrary.get_conversation("news_seller")
	for id: String in conversation:
		if conversation[id] is Array:
			continue
		for choice: Dictionary in conversation[id].get("choices", []):
			_check(choice.get("next", "") == "" or conversation.has(choice["next"]), "\"%s\" leads somewhere" % choice["text"], true)
	NewsDesk.today(_player)
	for tip: String in ["news_tip_rats", "news_tip_king", "news_tip_osk", "news_tip_flushers", "news_tip_gate"]:
		_check(NewsStories.FLAGS.has(tip) and conversation[tip.trim_prefix("news_")]["set"] == tip, "%s has a story" % tip, true)
	DialogueState.set_flag("news_tip_gate")
	_check(NewsDesk.publish(_player)["stories"][0] == "flag/news_tip_gate", "what you tell Fude leads tomorrow's")


func _check_night() -> void:
	var before: int = NewsDesk.today(_player)["no"]
	Traders.stock("news")["news_tile"] = 1
	_put(Vector3(0.0, 0.05, 2.0), 0.0)
	_clock.advance(NIGHT)
	await _seconds(1.5)
	_check(_shop.hours.is_open and _said.any(func(t: String) -> bool: return t.contains("Curfew")), "Fude waits for you to leave at curfew")
	_put(Vector3(0.0, 0.05, -4.0), PI)
	await _seconds(2.6)
	_check(not _shop.hours.is_open and not ShopHours.is_trading(self, "news"), "then the shutter comes down")
	_check(not _shop.keeper.visible, "and Fude's gone")
	_check(_shop.core.sound.playing and _shop.sets.muted, "but Granny isn't")
	_clock.advance(MORNING)
	await _seconds(2.6)
	_check(_shop.hours.is_open and _shop.keeper.visible and not _shop.sets.muted, "open again in the morning")
	_check(NewsDesk.today(_player)["no"] == before + 1, "with a new edition")
	_check(int(Traders.stock("news")["news_tile"]) == 4, "and more tiles to read it on")
	_check(_shop.board._number == before + 1, "and it's on the board")
	# Straight past the night, asleep.
	_clock.advance(12.0)
	_clock.sleep(11.0)
	await _seconds(1.2)
	_check(NewsDesk.today(_player)["no"] == before + 2, "sleep through the night and there's still one")


func _check_save() -> void:
	NewsDesk.today(_player)
	NewsDesk.bought()
	_player.karma.record("Held up Fuku-Man", -8)
	_shop.new_edition()
	var before := NewsDesk.save_state()
	var saved: Dictionary = bytes_to_var(var_to_bytes(SaveGame._capture_statics()))
	SaveGame._apply_statics({})
	_check(NewsDesk.state.is_empty(), "a new run starts with no news")
	SaveGame._apply_statics(saved)
	_check(NewsDesk.state == before, "a save keeps every edition and which you own")


## Round the shop at a walk: the camera never lurches or ends up in a wall.
func _check_camera() -> void:
	for way: Array in [
		["past the front", Vector3(-6.0, 0.05, -2.4), Vector3(6.0, 0.05, -2.4), PI / 2.0],
		["in to the counter", Vector3(0.0, 0.05, -3.0), Vector3(-1.6, 0.05, 1.9), 0.0],
		["up the aisle to the mats", Vector3(0.2, 0.05, 0.6), Vector3(0.1, 0.05, 5.6), 0.0],
		["along the televisions", Vector3(2.0, 0.05, 3.6), Vector3(1.9, 0.05, 0.8), PI / 2.0],
	]:
		var from: Vector3 = way[1]
		var to: Vector3 = way[2]
		_put(from, way[3])
		await _physics(40)
		var camera := root.get_camera_3d()
		var last := camera.global_position
		var worst := 0.0
		var steps := maxi(int(from.distance_to(to) / 0.05), 1)
		for i in steps:
			_player.global_position = _shop.to_global(from.lerp(to, float(i + 1) / steps))
			_player.velocity = Vector3.ZERO
			await physics_frame
			await process_frame
			if i > 3:
				worst = maxf(worst, camera.global_position.distance_to(last))
			last = camera.global_position
		_check(worst < 0.75, "the camera's steady %s (%.2f m)" % [way[0], worst])


# --- Pictures ---------------------------------------------------------------------------------

func _take_shots() -> void:
	_camera = Camera3D.new()
	_camera.fov = 62.0
	current_scene.add_child(_camera)
	_camera.make_current()
	_clock.advance(-7.0)
	_clock.set_process(false)
	for node in current_scene.find_children("*", "CanvasLayer", true, false):
		(node as CanvasLayer).visible = false
	_put(Vector3(0.0, 0.05, -14.0), 0.0)
	await _seconds(1.5)
	for i in 45:
		_shop.sets.reel.advance(0.1)
	# [name, from, at, lens]
	for shot: Array in [
		["01_front", Vector3(0.0, 2.2, -8.2), Vector3(0.0, 3.3, 0.0), 66.0],
		["02_front_left", Vector3(-4.6, 1.7, -4.6), Vector3(0.4, 1.9, 1.0), 66.0],
		["03_board", Vector3(1.7, 1.6, -3.0), Vector3(2.75, 1.4, -1.1), 55.0],
		["04_inside", Vector3(0.6, 1.75, -0.4), Vector3(-0.3, 1.45, 6.0), 72.0],
		["05_counter", Vector3(-0.9, 1.65, 0.7), Vector3(-2.3, 1.35, 3.8), 62.0],
		["06_granny", Vector3(0.6, 1.7, 2.7), Vector3(2.25, 1.35, 5.5), 62.0],
		["07_mats", Vector3(0.5, 1.7, 4.3), Vector3(-1.1, 1.0, 8.0), 66.0],
		["08_sets", Vector3(0.3, 1.65, 2.4), Vector3(3.8, 1.75, 2.6), 66.0],
		["09_stand", Vector3(-1.9, 1.6, -3.1), Vector3(-2.2, 0.9, -0.8), 58.0],
		["10_lines", Vector3(0.4, 1.3, 0.4), Vector3(0.2, 3.1, 3.0), 72.0],
	]:
		if _wanted(shot[0]):
			await _shoot(shot[0], shot[1], shot[2], shot[3])
	if _wanted("11_tile"):
		_player.karma.record("Held up Fuku-Man", -8)
		_player.karma.record("Walked a lost child back to their mum", 4)
		DialogueState.set_flag("news_tip_gate")
		DialogueState.set_flag("kings_rep")
		_shop.new_edition()
		NewsReader.open_for(_player)
		await _seconds(0.7)
		for i in NewsReader.TAGS.size() + 1:
			var reader := _reader()
			if i == 1:
				reader.show_page(NewsReader.BLOCK)
				await _save("11_tile_locked")
				NewsDesk.bought()
			if i > 0:
				reader.show_page(i - 1)
			if reader.page == NewsReader.REEL:
				reader.reel.advance(8.8)
				await _seconds(1.5)
			await _frames(3)
			await _save("11_tile_%d" % i)
		_reader().close()
		await _frames(2)
		NewsReader.open_board(_player)
		await _seconds(0.7)
		await _save("11_tile_board")
		_reader().close()
	if _wanted("14_night"):
		_put(Vector3(0.0, 0.05, -14.0), 0.0)
		_clock.advance(fposmod(23.5 - _clock.hour, 24.0))
		await _seconds(4.0)
		await _shoot("14_night", Vector3(-2.6, 1.7, -6.6), Vector3(0.3, 2.4, 0.0), 66.0)


func _wanted(shot: String) -> bool:
	if _only == "":
		return true
	return Array(_only.split(",")).any(func(part: String) -> bool: return shot.begins_with(part))


func _shoot(shot: String, from: Vector3, at: Vector3, lens: float) -> void:
	_camera.fov = lens
	_camera.look_at_from_position(_shop.to_global(from), _shop.to_global(at))
	await _seconds(0.5)
	await _save(shot)


func _save(shot: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_shots.path_join(shot + ".png"))
	print("saved ", shot)


# --- Helpers -----------------------------------------------------------------------------------

## `quiet`: only say so if it's wrong.
func _check(ok: bool, what: String, quiet := false) -> void:
	if not ok:
		_failed += 1
	if not ok or not quiet:
		print("  %s %s" % ["ok  " if ok else "FAIL", what])


func _different(list: Array) -> bool:
	for i in list.size():
		if list.find(list[i]) != i:
			return false
	return true


func _reader() -> NewsReader:
	for node in current_scene.get_children():
		if node is NewsReader and not node.is_queued_for_deletion():
			return node
	return null


func _slot_of(id: String) -> int:
	for i in 60:
		if String((_player.inventory as Inventory).get_slot(i).get("id", "")) == id:
			return i
	return -1


func _press(key: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = down
		root.push_input(event)


func _put(at: Vector3, facing: float) -> void:
	_put_at(_shop.to_global(at), _shop.global_rotation.y + PI + facing)


func _put_at(at: Vector3, yaw: float) -> void:
	_player.global_position = at
	_player.velocity = Vector3.ZERO
	_player.rotation.y = yaw


func _scripts(dir: String) -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(dir):
		if file.ends_with(".gd"):
			found.append(dir.path_join(file))
	for folder in DirAccess.get_directories_at(dir):
		found.append_array(_scripts(dir.path_join(folder)))
	return found


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _physics(count: int) -> void:
	for i in count:
		await physics_frame


func _seconds(time: float) -> void:
	await create_timer(time).timeout
