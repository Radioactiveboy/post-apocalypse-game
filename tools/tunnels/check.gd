extends SceneTree
## Plays through what goes on behind Floor 1's flats, without drawing it:
##   godot --headless --fixed-fps 60 --path . --script tools/tunnels/check.gd [-- only=people,quests]
## Everybody's spawned and can walk to every place in their day; the night
## market opens, is raided, scatters and comes back; every conversation's links
## go somewhere; and each quest is run to each of its ends. Exits 1 if not.

## Times as fast as it happens, for the parts with a lot of walking in.
const HASTE := 2.5
const PARTS: Array[String] = ["lines", "people", "market", "quests", "walk"]

var _failed := 0
var _life: TunnelLife
var _player: Node3D
var _clock: HiveClock


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		print("FAIL: ", what)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _stand(x: float, z: float) -> void:
	_player.global_position = _life.to_global(Vector3(x, TunnelLooks.Y + 0.05, z))


func _run() -> void:
	var only: PackedStringArray = PARTS
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("only="):
			only = arg.trim_prefix("only=").split(",")
	if "lines" in only:
		_lines()
	if only.size() > 1 or only[0] != "lines":
		await _start()
		for part: String in only:
			if part != "lines":
				await call("_" + part)
	print("Tunnels: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _start() -> void:
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	# Nobody downstairs is needed for this.
	for called: String in ["Megablock/Townsfolk", "Atmosphere", "Nameplates", "DrawDistance", "QuestTracker", "NightProwlers", "PodRaid", "FoundryShift", "RecyclerCrew", "Hud"]:
		var node := current_scene.get_node_or_null(called)
		if node:
			node.process_mode = Node.PROCESS_MODE_DISABLED
	_player = current_scene.get_node("Player")
	_player.set_physics_process(false)
	_clock = HiveClock.find(self)
	_clock.hour = 15.0
	_life = TunnelLife.find(self)
	_stand(27.4, 36.0)
	await _frames(90)
	_check(_life.routines.size() == TunnelFolk.PEOPLE.size(), "%d of %d people" % [_life.routines.size(), TunnelFolk.PEOPLE.size()])


# --- Lines --------------------------------------------------------------------------------------

func _lines() -> void:
	var ids: Array = TunnelLines.CONVERSATIONS.keys() + TunnelLines.EXTRA.keys()
	for id: String in ids:
		var talk := DialogueLibrary.get_conversation(id)
		_check(talk.has("start"), id + " has no start")
		for opening: Dictionary in talk.get("openings", []):
			_check(talk.has(opening["next"]), "%s opens at %s" % [id, opening["next"]])
		for key: String in talk:
			if key == "openings":
				continue
			var node: Dictionary = talk[key]
			for next: String in [node.get("next", ""), node.get("choices_from", "")]:
				_check(next == "" or talk.has(next), "%s/%s goes to %s" % [id, key, next])
			for item: String in node.get("give", {}):
				_check(Items.DEFS.has(item), "%s gives %s" % [id, item])
			for choice: Dictionary in node.get("choices", []):
				_check(choice.get("next", "") == "" or talk.has(choice["next"]), "%s/%s choice goes to %s" % [id, key, choice.get("next", "")])
				if choice.has("shop"):
					_check(Traders.DEFS.has(choice["shop"]), "no shop " + str(choice["shop"]))
				if choice.has("option"):
					_check(not QuestLog.option(choice["option"][0], choice["option"][1]).is_empty(), "no option %s" % [choice["option"]])
				for item: String in choice.get("cost", {}):
					_check(Items.DEFS.has(item), "%s costs %s" % [id, item])
	for id: String in TunnelFolk.PEOPLE:
		var who: Dictionary = TunnelFolk.PEOPLE[id]
		_check(not who.has("dialogue") or not DialogueLibrary.get_conversation(who["dialogue"]).is_empty(), id + " has nothing to say")
		for block: Array in TunnelFolk.plan_of(id):
			for place: String in block[1]:
				_check(TunnelFolk.PLACES.has(place), "%s goes to %s" % [id, place])
	for id: String in Traders.DEFS:
		if id.begins_with("tun_"):
			for item: String in Traders.DEFS[id]["stock"]:
				_check(Items.DEFS.has(item), "%s sells %s" % [id, item])
	for chat: Dictionary in TunnelLines.CHATS:
		for id: String in chat["who"]:
			_check(TunnelFolk.PEOPLE.has(id) or TunnelLife.VOICES.has(id), "nobody called " + id)
	for quest: String in TunnelQuests.STEPS:
		var stages: Array = QuestLog.QUESTS[quest]["stages"].map(func(stage: Dictionary) -> String: return stage["id"])
		for step: Array in (TunnelQuests.STEPS[quest] as Array).slice(1):
			_check(step[0] in stages, "%s has no stage %s" % [quest, step[0]])
		for end: String in (TunnelQuests.ENDS[quest] as Dictionary).values():
			_check(end in stages, "%s has no end %s" % [quest, end])


# --- People -------------------------------------------------------------------------------------------

func _people() -> void:
	var map := _life.nav_map()
	var from := NavigationServer3D.map_get_closest_point(map, _life.to_global(Vector3(31.4, TunnelLooks.Y, 29.0)))
	for id: String in TunnelFolk.PLACES:
		var spec: Dictionary = TunnelFolk.PLACES[id]
		if id.begins_with("hatch_"):
			continue
		var to := _life.to_global(TunnelRoutine._way_in(id))
		var path := NavigationServer3D.map_get_path(map, from, to, true)
		var short := path[-1].distance_to(Vector3(to.x, path[-1].y, to.z)) if not path.is_empty() else INF
		_check(short < 0.45, "can't walk to %s: %.2f m short" % [id, short])
		_check(spec.has("at") and spec.has("look"), id)
	for hour: float in [3.0, 12.0, 19.0, 23.0]:
		_clock.hour = hour
		await _frames(30)
		for spot: Vector2 in [Vector2(14.0, 35.2), Vector2(27.4, 36.0), Vector2(27.0, 20.4), Vector2(36.0, 9.0)]:
			_stand(spot.x, spot.y)
			await _frames(40)
		var about: PackedStringArray = []
		for routine in _life.routines:
			if not routine.is_gone():
				about.append(routine.person.npc_id.trim_prefix("tun_"))
			var q := _life.to_local(routine.person.global_position)
			_check(absf(q.y - TunnelLooks.Y) < 0.6, "%s is at height %.2f (%s)" % [routine.person.npc_id, q.y - TunnelLooks.Y, routine.place])
		print("%04.1f  %d about: %s" % [hour, about.size(), ", ".join(about)])


# --- The night market ---------------------------------------------------------------------------------------

func _market() -> void:
	Engine.time_scale = HASTE
	_clock.hour = 22.4
	_stand(27.4, 36.0)
	await _until(func() -> bool: return _stalls() == 5, 25)
	var out := _stalls()
	_check(out == 5, "%d stalls out" % out)
	_life.market.raid()
	await _frames(roundi(60 * 8.5 / HASTE))
	_check(not _life.market.is_open(), "the market's still out with a patrol coming")
	await _until(func() -> bool: return not _life.market.is_raided(), 75)
	_check(not _life.market.is_raided(), "the patrol never finished")
	_check(DialogueState.has_flag("tun_raided"), "nobody noticed the raid")
	_clock.hour = 23.0
	await _until(_life.market.is_open, 25)
	_check(_life.market.is_open(), "the market never came back")
	DialogueState.set_flag("tun_market_false")
	_stand(50.0, 33.4)
	await _frames(60 * 2)
	var sump := _life.routine_of("tun_dolly").place
	_check(sump == "sump_0", "Dolly's at %s, not the Sump" % sump)
	DialogueState.clear_flag("tun_market_false")
	DialogueState.clear_flag("tun_raided")


func _stalls() -> int:
	return _life.market._goods.filter(func(goods: Node3D) -> bool: return goods.visible).size()


## Until something's so, or it's been this many seconds.
func _until(done: Callable, seconds: int) -> void:
	for i in ceili(seconds * 4 / Engine.time_scale):
		if done.call():
			return
		await _frames(15)


# --- Quests ---------------------------------------------------------------------------------------------------

func _quests() -> void:
	var log: QuestLog = _player.get("quests")
	for quest: String in TunnelQuests.STEPS:
		for end: String in TunnelQuests.ENDS[quest]:
			DialogueState.flags = {}
			log.load_state([])
			var steps: Array = TunnelQuests.STEPS[quest]
			DialogueState.set_flag(steps[0])
			await create_timer(0.5).timeout
			for k in range(1, steps.size()):
				_check(log.stage(quest) == steps[k][0], "%s is at %s, not %s" % [quest, log.stage(quest), steps[k][0]])
				if k == steps.size() - 1:
					DialogueState.set_flag(end)
				DialogueState.set_flag(steps[k][1])
				await create_timer(0.5).timeout
			_check(log.stage(quest) == TunnelQuests.ENDS[quest][end], "%s ended at %s, not %s" % [quest, log.stage(quest), TunnelQuests.ENDS[quest][end]])
			_check(log.is_complete(quest), "%s / %s isn't complete" % [quest, end])
	DialogueState.flags = {}
	log.load_state([])
	_life.props.refresh()


# --- Wen's walk home ----------------------------------------------------------------------------------------------

func _walk() -> void:
	Engine.time_scale = HASTE
	DialogueState.set_flag("tun_steam_shut")
	DialogueState.set_flag("tun_panel_off")
	_life.props.refresh()
	for night: bool in [true, false]:
		DialogueState.clear_flag("tun_wen_home")
		_clock.hour = 20.0 if night else 12.0
		_stand(25.5, 26.4)
		await _until(func() -> bool: return _life.watcher().is_there() and _life.watcher().place == ("watch_north" if night else "watch_east"), 60)
		# Straight past him first.
		_life.dialogue_action("tun_walk", _player)
		await _frames(10)
		_check(_life.walking, "Wen won't come")
		var bad := TunnelLife.WAYS_OUT[1] if night else TunnelLife.WAYS_OUT[0]
		print("watcher at ", _life.to_local(_life.watcher().person.global_position), " ", _life.watcher().place, " ", _clock.hour, " Wen at ", _life.to_local(_life.person("tun_wen").global_position))
		await _lead(bad)
		print("you got to ", _life.to_local(_player.global_position), ", Wen ", _life.to_local(_life.person("tun_wen").global_position), " walking ", _life.walking)
		_check(not DialogueState.has_flag("tun_wen_home") and not _life.walking, "he walked past the watcher (%s)" % ("night" if night else "day"))
		_stand(25.5, 26.4)
		await _frames(60)
		_life.dialogue_action("tun_walk", _player)
		await _frames(10)
		_check(_life.clear_way() != bad, "sent the wrong way out")
		await _lead(_life.clear_way())
		_check(DialogueState.has_flag("tun_wen_home"), "Wen never got out (%s), he's at %s" % ["night" if night else "day", _life.to_local(_life.person("tun_wen").global_position)])


## Walks you there at a stroll along the floor's own paths, till it's settled.
func _lead(to: Vector2) -> void:
	var map := _life.nav_map()
	var path := NavigationServer3D.map_get_path(map, _player.global_position, _life.to_global(Vector3(to.x, TunnelLooks.Y, to.y)), true)
	for point in path:
		while _player.global_position.distance_to(Vector3(point.x, _player.global_position.y, point.z)) > 0.05:
			_player.global_position = _player.global_position.move_toward(Vector3(point.x, _player.global_position.y, point.z), 2.2 * HASTE / 60.0)
			await physics_frame
			if not _life.walking:
				return
	for i in 60 * 12:
		await physics_frame
		if not _life.walking:
			return
