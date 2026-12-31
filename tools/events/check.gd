extends SceneTree
## Plays the atrium's random events (scripts/events) through in the real game
## scene, answering their conversations, and checks what they leave you with.
## Exits with 1 if anything's wrong. Naming the ones to run lets several of
## these go at once; --fixed-fps lets it run faster than real time.
##
##     godot --headless --fixed-fps 60 --path . --script res://tools/events/check.gd
##     godot --headless --fixed-fps 60 --path . --script res://tools/events/check.gd -- only=brawl,busker
##
## With a real renderer it takes pictures instead (both ways of drawing):
##
##     godot --path . --script res://tools/events/check.gd -- shots=/tmp/event-shots
##     (and again with --rendering-method gl_compatibility)

const SPEED := 5.0
## Real seconds any one wait may take.
const LIMIT := 60.0
## A clear bit of the atrium floor.
const HERE := Vector3(3.0, 0.1, 13.0)

var _failed := 0
var _shots := ""
var _only: PackedStringArray = []
var _player: Node3D
var _events: AtriumEvents
var _said: Array[String] = []


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("only="):
			_only = arg.trim_prefix("only=").split(",")
		elif arg.begins_with("shots="):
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
	_events = current_scene.get_node("Megablock/AtriumEvents")
	_events.set_process(false)  # Started from here, not by the clock.
	HiveClock.find(self).set_process(false)
	_player.message.connect(func(text: String) -> void: _said.append(text))
	await _stand(HERE)
	await _pause(1.0)
	if _shots != "":
		await _take_shots()
	else:
		Engine.time_scale = SPEED
		await _pause(6.0)
		for check: String in ["pickpocket", "robbery", "shakedown", "brawl", "protection", "blackout", "falling", "preacher", "busker", "lost_child", "courier", "stickup", "turf_war", "director"]:
			if _only.is_empty() or _only.has(check):
				await call("_check_" + check)
		print("Events: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	Engine.time_scale = 1.0
	quit(0 if _failed == 0 else 1)


# --- Crime --------------------------------------------------------------------------

func _check_pickpocket() -> void:
	_kin(100)
	await _start("pickpocket")
	await _until(func() -> bool: return _heard("lifted"), "the pickpocket gets to you")
	_check(_count("imperial_kin") == 85, "he takes 15 of 100 Kin (%d left)" % _count("imperial_kin"))
	await _catch()
	await _answer("event_take_back")
	await _over()
	_check(_count("imperial_kin") == 100, "you get it back (%d)" % _count("imperial_kin"))

	var good: int = _player.karma.good
	await _start("pickpocket")
	await _until(func() -> bool: return _heard("lifted"), "another gets to you")
	await _catch()
	await _answer("event_let_keep")
	await _over()
	_check(_count("imperial_kin") == 85 and _player.karma.good == good + 3, "letting him keep it is good for your karma")

	await _start("pickpocket")
	await _until(func() -> bool: return _heard("lifted"), "a third gets to you")
	await _until(func() -> bool: return _heard("He's away"), "left alone, he gets away")
	await _over()


func _check_robbery() -> void:
	for shop: String in ["ozzo", "grue"]:
		var keeper := _events.town().person(shop)
		await _stand(Vector3(2.0, 0.1, -9.5) if shop == "ozzo" else Vector3(-9.0, 0.1, 24.0))
		var kin := _count("imperial_kin")
		var event := _events._make("robbery")
		_events.add_child(event)
		event.set("_shop", shop)
		_adopt("robbery", event)
		await _until(func() -> bool: return _heard("robbed"), "%s is robbed" % shop)
		await _catch()
		await _answer("event_return")
		await _over()
		_check(_count("till_takings") == 1 and DialogueState.has_flag("takings_" + shop), "you have %s's takings" % shop)
		DialogueBox.open_for(keeper, _player)
		await _answer("event_takings_" + shop)
		_check(_count("till_takings") == 0 and _count("imperial_kin") == kin + 10 and not DialogueState.has_flag("takings_" + shop), "%s takes them back and pays you" % shop)
	_player.inventory.add("till_takings", 1)
	var before := _count("imperial_kin")
	_use("till_takings")
	_check(_count("till_takings") == 0 and _count("imperial_kin") > before + 10, "a bag of takings can be opened")


func _check_shakedown() -> void:
	_toughen()
	await _stand(HERE)
	var kin := _count("imperial_kin")
	await _start("shakedown")
	await _until(func() -> bool: return _person("Skiv") != null and _person("Skiv").dialogue_id != "", "Skiv and Mott corner somebody")
	_stand_by(_person("Skiv"))
	DialogueBox.open_for(_person("Skiv"), _player)
	await _answer("event_fight")
	await _until(func() -> bool: return _person("Skiv") != null and _person("Skiv").is_engaged(), "standing up to them starts a fight")
	_check(SaveGame.blocked_reason(self) != "", "no saving during it")
	await _beat(["Skiv", "Mott"])
	await _over()
	_check(_count("imperial_kin") == kin + 8, "the victim pays you what they can")

	_kin(30)
	await _start("shakedown")
	await _until(func() -> bool: return _person("Skiv") != null and _person("Skiv").dialogue_id != "", "they're back")
	_stand_by(_person("Skiv"))
	DialogueBox.open_for(_person("Skiv"), _player)
	await _answer("event_pay")
	await _over()
	_check(_count("imperial_kin") == 20, "you can pay them off")

	await _start("shakedown")
	await _until(func() -> bool: return _person("Skiv") != null and _person("Skiv").dialogue_id != "", "and again")
	_stand_by(_person("Skiv"))
	DialogueBox.open_for(_person("Skiv"), _player)
	await _answer("event_join")
	await _over()
	_check(_count("imperial_kin") > 20 and _player.karma.bad >= 4, "you can join in, and it counts against you")


func _check_brawl() -> void:
	_toughen()
	await _stand(HERE)
	_kin(50)
	await _start("brawl")
	await _until(func() -> bool: return _events.current.crowd().size() >= 3, "a crowd gathers")
	_stand_by(_person("Bookie"))
	DialogueBox.open_for(_person("Bookie"), _player)
	await _answer("event_bet_king_10")
	_check(_count("imperial_kin") == 40, "a bet's taken")
	await _until(func() -> bool: return _person("Tusk").is_fighting() and _person("Corrigan").is_fighting(), "they fight each other")
	_check(SaveGame.blocked_reason(self) == "", "you can save while you watch")
	await _over()
	_check(_count("imperial_kin") in [40, 50, 60], "the bet's settled (%d)" % _count("imperial_kin"))

	_kin(50)
	await _start("brawl")
	await _until(func() -> bool: return _person("Bookie") != null and _events.current.crowd().size() >= 3, "another brawl")
	_stand_by(_person("Bookie"))
	DialogueBox.open_for(_person("Bookie"), _player)
	await _answer("event_bet_dock_5")
	_person("Tusk").take_hit(5.0, _player, Vector3.FORWARD)
	await _until(func() -> bool: return _person("Tusk").is_engaged(), "hit one and he turns on you")
	await _beat(["Tusk"])
	await _over()
	_check(_count("imperial_kin") == 50, "and the bet's void (%d)" % _count("imperial_kin"))


func _check_protection() -> void:
	_toughen()
	for stand: Vector3 in [Vector3(0.0, 0.1, -9.0), Vector3(-9.0, 0.1, 24.0), Vector3(0.0, 0.1, -24.0)]:
		await _stand(stand)
		_kin(30)
		await _start("protection")
		await _until(func() -> bool: return DialogueState.has_flag("event_short"), "the collector finds somebody short")
		await _pause(0.5)
		_stand_by(_person("Rusk"))
		await _pause(0.5)
		DialogueBox.open_for(_person("Rusk"), _player)
		if stand.z == -9.0:
			await _answer("event_cover")
			await _over()
			_check(_count("imperial_kin") == 22, "you can cover the eight Kin")
		elif stand.z == 24.0:
			await _answer("event_lean")
			await _over()
			_check(_count("imperial_kin") == 35, "or inform on them")
		else:
			await _answer("event_fight")
			await _beat(["Rusk", "Dreg"])
			await _over()
			_check(_heard("Received"), "or run them off, and the keeper's grateful")


# --- After curfew -----------------------------------------------------------------------

func _check_stickup() -> void:
	for way: String in ["pay", "empty", "fight"]:
		await _stand(HERE)
		_kin(0 if way == "empty" else 40)
		await _start("stickup")
		await _answer("event_" + way)
		if way == "fight":
			await _beat(["Vex", "Hobb"])
		await _over()
		var left := _count("imperial_kin")
		if way == "pay":
			_check(left == 25, "fifteen Kin and they go (%d left)" % left)
		elif way == "empty":
			_check(left == 0 and _player.stats.health > 0.0, "nothing to take, so they don't")
		else:
			_check(left > 40, "beat them and they leave some behind (%d)" % left)
	await _start("stickup")
	await _until(func() -> bool: return _person("Vex") != null, "they're coming")
	_person("Hobb").take_hit(5.0, _player, Vector3.FORWARD)
	await _beat(["Vex", "Hobb"])
	await _over()


func _check_turf_war() -> void:
	await _stand(HERE)
	_kin(0)
	await _start("turf_war")
	await _until(func() -> bool: return _person("Tusk") != null and _person("Tusk").is_fighting() and _person("Skiv").is_fighting(), "Kings and thugs go at it")
	_check(not _person("Tusk").is_engaged() and not _person("Skiv").is_engaged(), "and not at you")
	var before: int = _player.relations.standing("kronos_kings")
	# They only thank, or turn on, somebody who's near.
	_stand_by(_person("Tusk"))
	for who: String in ["Skiv", "Mott", "Mugger"]:
		_person(who).take_hit(500.0, _player, Vector3.FORWARD)
	await _over()
	_check(_player.relations.standing("kronos_kings") > before and _count("imperial_kin") > 0, "the Kings are grateful for a hand")
	await _stand(HERE)
	await _start("turf_war")
	await _over()
	_check(true, "left to themselves, it ends")
	await _start("turf_war")
	await _until(func() -> bool: return _person("Tusk") != null and _person("Tusk").is_fighting(), "another")
	_stand_by(_person("Skiv"))
	for who: String in ["Tusk", "Dreg"]:
		_person(who).take_hit(500.0, _person("Skiv"), Vector3.FORWARD)
	await _until(func() -> bool: return ["Skiv", "Mott", "Mugger"].any(func(who: String) -> bool: return _person(who) != null and (_person(who) as StreetFighter).is_engaged()), "if the thugs win, you're next")
	await _beat(["Skiv", "Mott", "Mugger"])
	await _over()


# --- Accidents --------------------------------------------------------------------------

func _check_blackout() -> void:
	_toughen()
	await _stand(HERE)
	var lamps := _lit()
	var event := _events._make("blackout")
	_events.add_child(event)
	event.has_mugger = true
	_adopt("blackout", event)
	await _until(func() -> bool: return event.cut != null and event.cut.is_out and event.cut._lamps[0].visible, "the lights go out")
	var dark := _lit()
	_check(dark < lamps / 3, "most of the lamps are out (%d of %d still lit)" % [dark, lamps])
	var atmosphere: Atmosphere = get_first_node_in_group("atmosphere")
	_check(atmosphere.outage == 1.0, "and it's dark")
	await _until(func() -> bool: return is_instance_valid(event._creel) and event._creel.is_engaged(), "somebody jumps you in the dark")
	await _beat(["Mugger"])
	await _over()
	_check(_lit() == lamps and atmosphere.outage == 0.0, "the lights come back (%d of %d)" % [_lit(), lamps])

	await _check_dark_upstairs()

	# Called off half way.
	event = _events._make("blackout")
	_events.add_child(event)
	_adopt("blackout", event)
	await _until(func() -> bool: return event.cut != null and event.cut.is_out and event.cut._lamps[0].visible, "out again")
	_events.call_off()
	await _pause(0.5)
	_check(_lit() == lamps and atmosphere.outage == 0.0, "calling it off puts them back on")


## Through a loading screen and back in a blackout: Floor 2 and the block's
## other rooms are dark too, places off the block aren't, and nothing's left
## dead or red afterwards.
func _check_dark_upstairs() -> void:
	var areas: Array[String] = ["floor_two", "kings_gym", "wesland"]
	var loader := _events.loader
	var normal := {"megablock": _brightness(current_scene.get_node("Megablock"))}
	for area in areas:
		await _go_to(area)
		normal[area] = _brightness(loader.interior())
	await _go_to("megablock")
	await _stand(HERE)

	var event := _events._make("blackout")
	_events.add_child(event)
	event.has_mugger = false
	_adopt("blackout", event)
	await _until(func() -> bool: return event.cut != null and event.cut.lamps_on, "one more blackout")
	var atmosphere: Atmosphere = get_first_node_in_group("atmosphere")
	for area: String in ["floor_two", "megablock", "kings_gym", "wesland", "megablock", "floor_two"]:
		await _go_to(area)
		if _events.current != event or not event.cut.is_out:
			_check(false, "it's still going in %s" % area)
			return
		var now := _brightness(loader.interior() if area != "megablock" else current_scene.get_node("Megablock"))
		var was: Vector2 = normal[area]
		if area == "wesland":
			_check(atmosphere.outage == 0.0 and _same(now, was), "%s has its own power (%s, usually %s)" % [area, now, was])
		else:
			_check(atmosphere.outage == 1.0 and now.x < was.x * 0.5 and now.y < was.y * 0.5, "%s is dark (%s, usually %s)" % [area, now, was])
	_check(event.cut._gallery_lamps.size() == 8 and event.cut._gallery_lamps[0].visible, "with red lamps along the gallery")
	await _until(func() -> bool: return _events.current != event or not event.cut.is_out, "the power comes back while you're up there", 100.0)
	await _over()
	var after := _brightness(loader.interior())
	_check(atmosphere.outage == 0.0 and _same(after, normal["floor_two"]), "Floor 2's as it was (%s, usually %s)" % [after, normal["floor_two"]])
	await _go_to("megablock")
	after = _brightness(current_scene.get_node("Megablock"))
	_check(_same(after, normal["megablock"]), "and so's the block (%s, usually %s)" % [after, normal["megablock"]])
	await _stand(HERE)


func _go_to(area: String) -> void:
	var loader := _events.loader
	while loader.is_busy():
		await process_frame
	loader.travel(area)
	while loader.is_busy():
		await process_frame


## Worn-out signs flicker, so not to the last decimal.
func _same(a: Vector2, b: Vector2) -> bool:
	return is_equal_approx(a.x, b.x) and absf(a.y - b.y) < b.y * 0.02


## How many lamps are lit under `node`, leaving out ones that come and go, and
## how brightly everything glows, all told.
func _brightness(node: Node) -> Vector2:
	var total := Vector2.ZERO
	var seen := {}
	for child in node.find_children("*", "Node3D", true, false):
		if child is Light3D and child.visible and child.light_color != PowerCut.LAMP_COLOR and not child is FlickerLight:
			total.x += 1.0
		var part := child as MeshInstance3D
		if part == null or part.mesh == null or _events.is_ancestor_of(part):
			continue
		for i in part.mesh.get_surface_count():
			var material := part.get_active_material(i) as StandardMaterial3D
			if material and material.emission_enabled and not seen.has(material):
				seen[material] = true
				total.y += material.emission_energy_multiplier
	return total


func _check_falling() -> void:
	await _stand(HERE)
	for what: String in ["crate", "washer", "clerk"]:
		var event := _events._make("falling")
		_events.add_child(event)
		event.what = what
		_check(event.can_start(), "there's room for a %s to fall" % what)
		_adopt("falling", event)
		await _until(func() -> bool: return _events.fallen != null and _events.fallen.landed, "a %s lands" % what)
		await _pause(6.0)
		_check(_events.current.crowd().size() > 0, "people come to look (%d)" % _events.current.crowd().size())
		if what != "clerk":
			_check(_events.fallen.stash() != null, "there's something to go through")
			await _stand(Vector3(-15.0, 0.1, -9.0) if _events.fallen.position.z > 0.0 else HERE)
			await _over()
			await _pause(1.0)
			_check(not is_instance_valid(_events.fallen), "the wreck's cleared away")
			await _stand(HERE)
			continue
		var body: Corpse = _events.fallen.get_node("Body")
		_check(body.prompt() != "" and body.contents.has("imperial_kin"), "you can go through his pockets")
		await _over()
		_check(_events.fallen.has_meta("recyclers_called_at"), "somebody calls the Recyclers")
		await _stand(Vector3(-15.0, 0.1, 26.0))
		await _until(func() -> bool: return not is_instance_valid(_events.fallen), "and they take him away", 90.0)
	# Stood under it.
	await _stand(HERE)
	_player.stats.health = 100.0
	var thing := FallenThing.new()
	thing.setup("crate")
	thing.position = Vector3(HERE.x + 0.3, 0.0, HERE.z)
	_events.add_child(thing)
	thing.fall()
	await _until(func() -> bool: return thing.landed, "one lands on you")
	_check(_player.stats.health < 90.0, "it hurts (%d)" % _player.stats.health)
	thing.queue_free()


# --- People --------------------------------------------------------------------------------

func _check_preacher() -> void:
	await _stand(HERE)
	_kin(20)
	await _start("preacher")
	await _until(func() -> bool: return _events.current.crowd().size() >= 3, "the preacher draws a crowd")
	_stand_by(_person("Preacher"))
	DialogueBox.open_for(_person("Preacher"), _player)
	var good: int = _player.karma.good
	await _answer("event_donate")
	_check(_count("imperial_kin") == 17 and _player.karma.good == good + 2, "you can give him something")
	await _over()
	_check(not DialogueState.has_flag("event_gave"), "and the next one won't remember")


func _check_busker() -> void:
	await _stand(HERE)
	_kin(20)
	await _start("busker")
	await _until(func() -> bool: return _person("Busker") != null and _person("Busker").get_node_or_null("MouthOrgan") != null, "the busker plays")
	var good: int = _player.karma.good
	_stand_by(_person("Busker"))
	DialogueBox.open_for(_person("Busker"), _player)
	await _answer("event_tip_5")
	_check(_count("imperial_kin") == 15 and _player.karma.good == good + 3, "a tip helps your karma")
	await _over()


func _check_lost_child() -> void:
	await _stand(HERE)
	var kin := _count("imperial_kin")
	await _start("lost_child")
	await _until(func() -> bool: return _person("Child") != null and not _person("Child").is_walking(), "Wick stops near you")
	_stand_by(_person("Child"))
	DialogueBox.open_for(_person("Child"), _player)
	await _answer("event_help")
	await _until(func() -> bool: return _person("Parent") != null, "somebody's calling for Wick")
	# Walk there in steps, as you would.
	var to: Vector3 = _person("Parent").global_position
	for leg in 40:
		if _events.current == null or _person("Parent") == null or _events.current.flat(_player.global_position, to) < 2.5:
			break
		var map := _player.get_world_3d().navigation_map
		var path := NavigationServer3D.map_get_path(map, _player.global_position, to, true)
		var left := 2.4
		var at := _player.global_position
		for point in path:
			var step := point - at
			step.y = 0.0
			var take := minf(step.length(), left)
			at += step.normalized() * take
			left -= take
			if left <= 0.01:
				break
		_player.global_position = Vector3(at.x, 0.1, at.z)
		await _pause(1.3)
	await _go_home_together("they go home together")
	await _over()
	_check(_count("imperial_kin") == kin + 6 and _player.karma.good >= 5, "the two of them find each other")

	await _start("lost_child")
	await _until(func() -> bool: return _person("Child") != null, "Wick's lost again")
	# Nobody helps: Wick hears Mum, runs to her, and they go together.
	await _until(func() -> bool: return _person("Parent") != null, "Mum turns up by herself", 100.0)
	await _go_home_together("and they go home together")
	await _over()


## From the parent setting off till one of them's gone, they're never apart,
## and neither's left behind.
func _go_home_together(what: String) -> void:
	await _until(func() -> bool: return _person("Parent") == null or _person("Parent").is_walking(), "Mum sets off", 100.0)
	var steps := 0
	var furthest := 0.0
	while _person("Parent") != null and _person("Child") != null:
		furthest = maxf(furthest, _events.current.flat(_person("Parent").global_position, _person("Child").global_position))
		steps += 1
		await _pause(0.2)
	await _pause(0.6)
	_check(steps > 5 and furthest < 3.0 and _person("Child") == null and _person("Parent") == null, "%s (never over %.1f m apart, %d looks)" % [what, furthest, steps])


func _check_courier() -> void:
	await _stand(HERE)
	for keep: bool in [false, true]:
		var kin := _count("imperial_kin")
		await _start("courier")
		await _until(func() -> bool: return _parcel() != null, "the courier drops something")
		_player._pick_up(_parcel())
		_check(_count("courier_parcel") == 1, "you can pick it up")
		await _until(func() -> bool: return _person("Courier") != null and _person("Courier").dialogue_id != "", "Dash misses it")
		if keep:
			var bad: int = _player.karma.bad
			_use("courier_parcel")
			_check(_count("courier_parcel") == 0 and _player.karma.bad == bad + 2 and _heard("Inside"), "you can open it")
			await _over()
			continue
		_stand_by(_person("Courier"))
		DialogueBox.open_for(_person("Courier"), _player)
		await _answer("event_return")
		await _over()
		_check(_count("courier_parcel") == 0 and _count("imperial_kin") == kin + 8, "giving it back pays")
	await _start("courier")
	await _until(func() -> bool: return _parcel() != null, "he drops another")
	await _over()
	_check(_parcel() == null, "left alone, Dash finds it")


# --- The director ----------------------------------------------------------------------------

func _check_director() -> void:
	await _stand(HERE)
	_kin(50)
	_events._recent.clear()
	var ran: Array[String] = []
	var worst := 0
	for i in 8:
		var began := Time.get_ticks_usec()
		_events.start_any()
		worst = maxi(worst, Time.get_ticks_usec() - began)
		_check(_events.current != null, "something can always happen (%s)" % _events.current_id)
		_check(not ran.slice(-AtriumEvents.REMEMBER).has(_events.current_id), "not one of the last few")
		ran.append(_events.current_id)
		await _pause(2.0)
		_events.call_off()
		if is_instance_valid(_events.fallen):
			_events.fallen.queue_free()
		await _pause(1.0)
	print("  %s; at worst %.1f ms to start one" % [", ".join(ran), worst / 1000.0])
	_events.set_process(true)
	_events._next = 0.5
	_player.input_locked = true
	await _pause(2.0)
	_check(_events.current == null, "nothing starts while you're busy")
	_player.input_locked = false
	await _until(func() -> bool: return _events.current != null, "and it does once you're not")
	var loader := current_scene.get_node("AreaLoader") as AreaLoader
	loader.go_back_to("laundrette")
	while loader.is_busy():
		await process_frame
	await _pause(1.0)
	_check(_events.current == null, "going indoors calls it off")
	_events._next = 0.1
	await _pause(2.0)
	_check(_events.current == null, "and nothing starts while you're in there")
	loader.leave()
	while loader.is_busy():
		await process_frame
	HiveClock.find(self).hour = 1.0
	_events._recent.clear()
	await _stand(HERE)
	_events._next = 0.1
	await _until(func() -> bool: return _events.current != null, "things happen at night")
	_check(AtriumEvents.EVENTS[_events.current_id].get("night", false), "but only some of them (%s)" % _events.current_id)
	_events.call_off()


# --- Pictures -----------------------------------------------------------------------------------

## The moment each event's pictured at (done.call(event)), what's in the
## middle of it, and how far back and how high the camera stands.
func _take_shots() -> void:
	for layer: String in ["QuestTracker", "Hud", "HiveClockDisplay", "KinCounter"]:
		current_scene.get_node(layer).visible = false
	_toughen()
	_kin(200)
	var camera := Camera3D.new()
	camera.fov = 55.0
	current_scene.add_child(camera)
	Engine.time_scale = SPEED
	RenderingServer.render_loop_enabled = false
	await _pause(8.0)
	var plans := {
		"pickpocket": [func(event: AtriumEvent) -> bool: return _heard("lifted"), "Pickpocket", 3.4, 1.9, 0.5],
		"shakedown": [func(event: AtriumEvent) -> bool: return _person("Skiv") != null and _person("Skiv").dialogue_id != "", "Skiv", 4.6, 2.0, 7.0],
		"brawl": [func(event: AtriumEvent) -> bool: return _person("Tusk") != null and _person("Tusk").is_fighting(), "Tusk", 7.0, 3.2, 5.0],
		"robbery": [func(event: AtriumEvent) -> bool: return _heard("robbed"), "Robber", 4.0, 2.0, 1.0],
		"protection": [func(event: AtriumEvent) -> bool: return DialogueState.has_flag("event_short"), "Rusk", 4.6, 2.2, 5.0],
		"blackout": [func(event: AtriumEvent) -> bool: return event.cut != null and event.cut.is_out and event.cut._lamps[0].visible, "", 0.0, 2.2, 9.0],
		"falling": [func(event: AtriumEvent) -> bool: return _events.fallen != null and _events.fallen.landed, "Fallen", 5.4, 2.8, 14.0],
		"preacher": [func(event: AtriumEvent) -> bool: return event.crowd().size() >= 4, "Preacher", 6.4, 2.8, 14.0],
		"busker": [func(event: AtriumEvent) -> bool: return _person("Busker") != null and _person("Busker").get_node_or_null("MouthOrgan") != null, "Busker", 2.6, 1.7, 14.0],
		"lost_child": [func(event: AtriumEvent) -> bool: return _person("Child") != null and event._sobs > 0.0, "Child", 2.6, 1.3, 1.5],
		"courier": [func(event: AtriumEvent) -> bool: return _parcel() != null and _person("Courier").dialogue_id != "", "Courier", 3.6, 1.8, 2.0],
		"stickup": [func(event: AtriumEvent) -> bool: return _person("Vex") != null and _person("Vex").in_conversation, "Vex", 4.4, 2.0, 0.5],
		"turf_war": [func(event: AtriumEvent) -> bool: return _person("Tusk") != null and _person("Tusk").is_fighting(), "Tusk", 6.4, 2.8, 3.0],
	}
	for id: String in plans:
		if not _only.is_empty() and not _only.has(id):
			continue
		var plan: Array = plans[id]
		await _stand(HERE)
		if id == "blackout":
			camera.global_position = Vector3(6.0, 3.0, 17.0)
			camera.look_at(Vector3(-5.0, 2.0, -6.0))
			await _shoot(camera, "blackout_before")
		await _start(id)
		if _events.current == null:
			continue
		if id == "falling":
			_events.fallen.queue_free()
			_events.call_off()
			var event := _events._make(id)
			_events.add_child(event)
			event.can_start()
			event.what = "gentleman"
			_adopt(id, event)
		await _until((plan[0] as Callable).bind(_events.current), id)
		await _pause(plan[4])
		if id == "blackout":
			await _shoot(camera, "blackout_dark")
			_player.flashlight.toggle()
			_player._camera.make_current()
			await _shoot(null, "blackout_flashlight")
			for area: String in ["floor_two", "kings_gym"]:
				await _go_to(area)
				await _pause(1.0)
				await _shoot(null, "blackout_" + area)
			await _go_to("megablock")
			_player.flashlight.toggle()
		else:
			var subject: Node3D = _events.fallen if id == "falling" else _person(plan[1])
			if subject == null:
				_check(false, "%s is there to photograph" % plan[1])
				continue
			_frame(camera, subject.global_position, plan[2], plan[3])
			await _shoot(camera, id)
		var box := get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
		if box and box.is_open():
			box.close()
		_events.call_off()
		await _pause(1.0)


## Stands the camera where it can see what it's pointed at.
func _frame(camera: Camera3D, at: Vector3, back: float, height: float) -> void:
	var space := camera.get_world_3d().direct_space_state
	var best := -INF
	for k in 12:
		var from := at + Vector3.BACK.rotated(Vector3.UP, TAU * k / 12.0) * back + Vector3.UP * height
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.2, from, 1 | 2))
		var clear := back if hit.is_empty() else at.distance_to(hit["position"])
		var feet := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.3, from, 1))
		if not feet.is_empty():
			clear = minf(clear, at.distance_to(feet["position"]))
		# From in front of them, if there's a choice.
		var score := clear + 0.4 * Vector3.BACK.rotated(Vector3.UP, TAU * k / 12.0).dot((_player.global_position - at).normalized())
		for node in get_nodes_in_group("npcs"):
			# Nobody's head in the way.
			var near := Geometry3D.get_closest_point_to_segment((node as Node3D).global_position + Vector3.UP * 1.5, from, at.lerp(from, 0.4) + Vector3.UP * 1.3)
			if near.distance_to((node as Node3D).global_position + Vector3.UP * 1.5) < 0.6:
				score -= 2.0
		if score > best:
			best = score
			camera.global_position = from
	camera.look_at(at + Vector3.UP * minf(1.0, height * 0.6))


func _shoot(camera: Camera3D, label: String) -> void:
	if camera:
		camera.make_current()
	Engine.time_scale = 0.05
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [_shots, label], 0.88)
	RenderingServer.render_loop_enabled = false
	Engine.time_scale = SPEED
	print("  %s/%s.jpg" % [_shots, label])


# --- Helpers -------------------------------------------------------------------------------------

func _start(id: String) -> void:
	_said.clear()
	_toughen()
	var ok := false
	for attempt in 12:
		ok = _events.start(id)
		if ok:
			break
		await _pause(2.0)
	_check(ok, "%s starts" % id)


func _adopt(id: String, event: AtriumEvent) -> void:
	_said.clear()
	_events.current = event
	_events.current_id = id
	event.begin()


func _over() -> void:
	await _until(func() -> bool: return _events.current == null or _events.current.over, "it's over", 100.0)
	_events.call_off()
	await _pause(0.5)


## Chases the thief down.
func _catch() -> void:
	var thief: Runner = null
	for node in _events.current.get_children():
		if node is Runner:
			thief = node
	await _pause(0.6)
	_check(thief != null and thief.fleeing, "he runs")
	if thief == null:
		return
	_player.global_position = thief.global_position + Vector3(0.9, 0.1, 0.0)
	await _pause(0.05)
	var grab: Area3D = thief.get_node("Grab")
	_check(grab.prompt() != "", "you can grab him")
	grab.interact(_player)


## Goes through the conversation that's open (or about to be), picking the
## choice that does `what` as soon as it's offered.
func _answer(what: String) -> void:
	var box: DialogueBox = null
	var since := Time.get_ticks_msec()
	while box == null or not box.is_open():
		await process_frame
		box = get_first_node_in_group(DialogueBox.GROUP)
		if Time.get_ticks_msec() - since > LIMIT * 500.0:
			_check(false, "a conversation opens for %s" % what)
			return
	var said := false
	for turn in 12:
		if not box.is_open():
			break
		await _pause(0.4)
		box._finish_reveal()
		await process_frame
		var picked := false
		if not said:
			for i in box._choices.size():
				if box._choices[i][0].get("do", "") == what:
					_check(box._choices[i][1], "you can afford to (%s)" % what)
					box._pick(i)
					said = true
					picked = true
					break
		if picked:
			continue
		if box._choices.is_empty():
			box._advance()
		else:
			box.close()
	_check(said, "\"%s\" is offered" % what)


func _beat(names: Array) -> void:
	var left := 60.0
	while left > 0.0:
		await _pause(0.3)
		left -= 0.3
		var standing := 0
		for who: String in names:
			var fighter := _person(who) as StreetFighter
			if fighter and not fighter.is_beaten():
				standing += 1
				fighter.take_hit(18.0, _player, Vector3.FORWARD)
		if standing == 0:
			return
	_check(false, "%s can be beaten" % [names])


func _person(who: String) -> Npc:
	return _events.current.get_node_or_null(who) as Npc if _events.current else null


func _parcel() -> Pickup:
	for node in get_nodes_in_group(Pickup.GROUP):
		if node is Pickup and (node as Pickup).item_id == "courier_parcel" and not node.is_queued_for_deletion():
			return node
	return null


func _lit() -> int:
	var count := 0
	for node in current_scene.get_node("Megablock").find_children("*", "Light3D", true, false):
		if (node as Light3D).visible and not node.get_parent().name.begins_with("EmergencyLamp") and node.name != "Muzzle":
			count += 1
	return count


func _heard(part: String) -> bool:
	return _said.any(func(text: String) -> bool: return text.contains(part))



func _use(id: String) -> void:
	for i in 60:
		if _player.inventory.get_slot(i).get("id", "") == id:
			_player.use_slot(i)
			return


func _count(id: String) -> int:
	return _player.inventory.count(id)


func _kin(amount: int) -> void:
	_player.inventory.remove("imperial_kin", _count("imperial_kin"))
	_player.inventory.add("imperial_kin", amount)


## Can't be killed, and isn't hungry: the checks run for hours of game time.
func _toughen() -> void:
	_player.stats.max_health = 100000.0
	_player.stats.health = 100000.0
	_player.stats.hunger = 100.0
	_player.stats.thirst = 100.0


func _stand(at: Vector3) -> void:
	_player.global_position = at
	_player.velocity = Vector3.ZERO
	await _pause(0.3)


func _stand_by(npc: Node3D) -> void:
	_player.global_position = npc.global_position + Vector3(0.0, 0.1, 1.2)


func _pause(seconds: float) -> void:
	await create_timer(seconds, true, false, false).timeout


func _until(done: Callable, what: String, limit := LIMIT) -> void:
	var since := Time.get_ticks_msec()
	while not done.call():
		await process_frame
		if Time.get_ticks_msec() - since > limit * 1000.0:
			_check(false, "%s (gave up waiting)" % what)
			return
	_check(true, what)


func _check(ok: bool, what: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failed += 1
