extends SceneTree
## Plays the lift hall through in the real game scene and checks it: the
## lifts, the office, the crowd and what they tell you, the PA, curfew and the
## morning after, and the cargo lift. Exits with 1 if anything's wrong.
##
##     godot --headless --fixed-fps 60 --path . --script res://tools/lifts/check.gd
##     (add -- only=talk,days to run some of it)

## Real seconds any one wait may take.
const LIMIT := 40.0
const SPEED := 4.0

var _failed := 0
var _only: PackedStringArray = []
var _player: Node3D
var _crowd: LiftCommotion
var _hall: LiftHall
var _clock: HiveClock
var _heard: Array[String] = []
var _messages: Array[String] = []


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("only="):
			_only = arg.trim_prefix("only=").split(",")
	_run.call_deferred()


func _run() -> void:
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	current_scene.get_node("Megablock/AtriumEvents").set_process(false)
	_player = current_scene.get_node("Player")
	_crowd = current_scene.get_node("Megablock/LiftCommotion")
	_hall = current_scene.get_node("Megablock/LiftLobby/LiftHall")
	_clock = HiveClock.find(self)
	_clock.set_process(false)
	_player.message.connect(func(text: String) -> void: _messages.append(text))
	await _stand(Vector3(3.0, 0.1, 40.2))
	await _pause(1.5)
	for check: String in ["lines", "lifts", "posts", "pa", "talk", "office", "cargo", "days"]:
		if _only.is_empty() or _only.has(check):
			await call("_check_" + check)
	print("Lift hall: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


## Every conversation goes somewhere, and every exchange has its people.
func _check_lines() -> void:
	var ids: Array[String] = ["lift_clerk", "lift_super"]
	for spec in LiftLines.PEOPLE:
		ids.append(spec["id"])
		if spec.has("dialogue"):
			_check(LiftLines.CONVERSATIONS.has(spec["dialogue"]), "%s has something to say" % spec["id"])
	for id: String in LiftLines.CONVERSATIONS:
		var nodes: Dictionary = LiftLines.CONVERSATIONS[id]
		var links: Array = []
		for key: String in nodes:
			if key == "openings":
				links.append_array((nodes[key] as Array).map(func(o: Dictionary) -> String: return o["next"]))
				continue
			var node: Dictionary = nodes[key]
			links.append_array([node.get("next", ""), node.get("choices_from", "")])
			links.append_array((node.get("choices", []) as Array).map(func(c: Dictionary) -> String: return c["next"]))
		for link: String in links:
			if link != "" and not nodes.has(link):
				_check(false, "%s has no node '%s'" % [id, link])
	for exchange: Array in LiftLines.EXCHANGES + [LiftLines.AFTER_KNOCK]:
		for line: Array in exchange:
			if line[0] not in ids:
				_check(false, "nobody's called %s" % line[0])
	_check(true, "the conversations join up")


## The lifts are where the shafts above are, can't be walked into, and say so.
func _check_lifts() -> void:
	for i in 3:
		var x := LiftCore.ACROSS[i]
		_check(_blocked(Vector3(x, 1.2, 43.2), Vector3(x, 1.2, 46.0)), "lift %d's doorway is blocked" % (i + 1))
		if i == 0:
			# It's going to run one day, so it has a landing, which says what's
			# wrong itself (LiftLanding). tools/world/check_lift.gd tries it.
			_check(LiftLanding.find(self, "g") != null, "lift 1's got a landing")
			continue
		await _stand(Vector3(x, 0.1, 43.0) if i != 1 else Vector3(x - 0.5, 0.1, 43.0))
		var spot := _hall.get_node("Lift%d" % (i + 1)) as DagboreSpot
		_messages.clear()
		spot.interact(_player)
		_check(_messages == [LiftHall.TRIED[i]], "lift %d can be tried" % (i + 1))
	_check(_player.quests.stage("get_home") == "find_way_up", "which sends you to find another way up")
	_check(DialogueState.has_flag(LiftHall.SMELL_FLAG) and _lead().contains("sweet") == false and _lead().contains("Sweet"), "the smell's in the journal")
	_check(_blocked(Vector3(-2.5, 1.2, 36.0), Vector3(-5.0, 1.2, 36.0)) and _blocked(Vector3(-5.3, 1.2, 32.5), Vector3(-5.3, 1.2, 36.0)), "nor can the cargo lift be walked into")
	_check(_blocked(Vector3(6.0, 1.8, 37.3), Vector3(9.0, 1.8, 37.3)), "nor the office")
	_check(_blocked(Vector3(6.0, 1.2, 33.4), Vector3(9.0, 1.2, 33.4)), "its door's shut")


## Everybody's stood on the floor where they should be.
func _check_posts() -> void:
	await _pause(2.0)
	var count := 0
	for person in _crowd._people:
		var at := _crowd.to_local(person.npc.global_position)
		var post: Vector3 = person.spec["post"]
		if person.state != "here" or at.distance_to(post) > 0.3:
			_check(false, "%s is at %s, not %s (%s)" % [person.id, at, post, person.state])
			continue
		var toward: Vector3 = person.spec["look_at"] - post
		toward.y = 0.0
		var facing := _crowd.global_basis.inverse() * -person.npc.model.global_basis.z
		if facing.angle_to(toward) > deg_to_rad(60.0) and not person.npc.in_conversation:
			_check(false, "%s has their back to it" % person.id)
		count += 1
	_check(count == LiftLines.PEOPLE.size() + 2, "%d people are in their places" % count)


func _check_pa() -> void:
	var takes: Array[int] = []
	var pa := get_first_node_in_group(PaSystem.GROUP) as PaSystem
	pa.event_announced.connect(func(event: String, take: int) -> void:
		if event == "lifts":
			takes.append(take))
	_heard.clear()
	_crowd._pa_wait = 0.0
	await _until(func() -> bool: return not takes.is_empty(), "the PA says the lifts are out")
	await _until(func() -> bool: return _said("Tannoy"), "with a caption")
	_crowd._exchange_wait = 0.0
	await _until(func() -> bool: return _heard.any(func(who: String) -> bool: return who.begins_with("Lift")), "and people answer it, or each other")
	_crowd._bang_wait = 0.0
	await _until(func() -> bool: return _crowd._banging, "Brack knocks")
	await _until(func() -> bool: return not _crowd._banging, "and stops to listen")


## Talking to the clerk through the glass, and getting the rumour.
func _check_talk() -> void:
	await _stand(Vector3(6.75, 0.1, 37.5))
	await _pause(0.5)
	var clerk := _crowd._find("lift_clerk").npc
	var zone := clerk.get_node("TalkZone") as Area3D
	_check(_player._interact_area.get_overlapping_areas().has(zone), "the clerk's in reach through the glass")
	await _converse("lift_deke", ["Nobody on Floor Four", "keep an eye out"])
	_check(DialogueState.has_flag("lift_rumour") and DialogueState.has_flag("lift_promise"), "Deke tells you the rumour")
	_check(_lead().contains("Mechanicators") and _lead().contains("Corrin"), "and it's in the journal")
	await _converse("lift_agnes", ["anything odd", "tell anybody"])
	_check(_lead().contains("Agnes Coil"), "with what Agnes saw")


## Percy gives you the code if you've asked him the right thing, the door
## lets you in and shuts behind you, and there's something to find.
func _check_office() -> void:
	var door := (_hall.get_node("LiftOffice") as LiftOffice).door
	await _stand(Vector3(6.3, 0.1, 33.55))
	await _pause(0.3)
	_check(_player._interact_area.get_overlapping_areas().has(door), "the office door's in reach")
	door.interact(_player)
	var menu := get_first_node_in_group(DoorMenu.GROUP) as DoorMenu
	_check(menu != null and menu.is_open() and menu._is_digital(), "it has a Digi-Lock")
	menu.close()
	await _converse("lift_clerk", ["spoken to Floor Four", "Let me in", "breathing"])
	_check(DialogueState.has_flag(LiftOfficeDoor.CODE_FLAG), "the clerk tells you the code")
	await _stand(Vector3(6.3, 0.1, 33.55))
	door.interact(_player)
	await _until(func() -> bool: return door.is_open(), "which opens it")
	await _pause(1.0)
	var body := _player as CharacterBody3D
	var in_way := KinematicCollision3D.new()
	if body.test_move(body.global_transform.translated(Vector3.UP * 0.1), Megablock.side_frame(LiftCore.SIDE).basis * Vector3(2.4, 0.0, 0.0), in_way):
		print("        ", in_way.get_collider(), " ", _crowd.to_local(in_way.get_position()))
		_check(false, "wide enough to walk in")
	_check(Apartments.state_of(LiftOfficeDoor.UNIT)["unlocked"], "and it's saved as unlocked")
	await _until(func() -> bool: return _said("LiftMaud"), "they all see you go")
	await _stand(Vector3(9.3, 0.1, 35.2))
	await _until(func() -> bool: return not door.is_open(), "it shuts behind you")
	await _pause(1.0)
	_check(_blocked(Vector3(6.0, 1.2, 33.4), Vector3(9.0, 1.2, 33.4)), "right to")
	var office := _hall.get_node("LiftOffice")
	_messages.clear()
	for spot: String in ["BoardSpot", "LogSpot", "LineSpot"]:
		(office.get_node(spot) as DagboreSpot).interact(_player)
	_check(_messages.size() == 3 and _lead().contains("night log") and _lead().contains("speaking line"), "what's in there goes in the journal")
	_check((office.get_node("LostProperty") as Stash).contents.size() == 3, "and there's the lost property")
	await _stand(Vector3(10.2, 0.1, 39.15))
	await _pause(0.5)
	var fell := _crowd._find("lift_super").npc.get_node("TalkZone") as Area3D
	_check(_player._interact_area.get_overlapping_areas().has(fell), "you can find Mr Fell")
	await _stand(Vector3(8.6, 0.1, 33.55))
	door.interact(_player)
	await _until(func() -> bool: return door.is_open(), "and it lets you out")


## It goes up into the store and comes back down with something else on.
func _check_cargo() -> void:
	var lift := _hall.get_node("CargoLift") as CargoLift
	lift._enter(CargoLift.Phase.WARNING_UP)
	var load_before: int = lift._load
	await _until(func() -> bool: return lift.phase == CargoLift.Phase.AWAY, "the cargo lift goes up")
	_check(is_equal_approx(lift._deck.position.y, CargoLift.HIGH) and lift._load != load_before, "all the way, for another load")
	lift._clock = CargoLift.AWAY
	await _until(func() -> bool: return lift.phase == CargoLift.Phase.LOADING, "and comes down")
	_check(is_equal_approx(lift._deck.position.y, CargoLift.LOW), "to the floor")


## They walk out at curfew, and only the regulars come back.
func _check_days() -> void:
	await _stand(Vector3(2.0, 0.1, 39.0))
	_clock.advance(fposmod(22.05 - _clock.hour, 24.0))
	await _pause(1.5)
	_check(DialogueState.has_flag(LiftCommotion.DAY_DONE), "the first day's over at curfew")
	_check(_state("lift_maud") == "going", "they set off while you're watching")
	await _until(func() -> bool: return _count("gone") == LiftLines.PEOPLE.size(), "everybody gets out of the hall")
	for person in _crowd._people:
		if person.state == "going":
			print("        %s is at %s, %s" % [person.id, _crowd.to_local(person.npc.global_position), "walking" if person.npc.is_walking() else "stood"])
	_check(_state("lift_clerk") == "here" and _state("lift_super") == "here", "the two in the office stay put")
	await _stand(Vector3(0.0, 0.1, 0.0))
	_clock.advance(fposmod(9.0 - _clock.hour, 24.0))
	await _pause(3.0)
	for spec in LiftLines.PEOPLE:
		var want := "here" if spec.get("stays", false) else "gone"
		if _state(spec["id"]) != want:
			_check(false, "%s is %s in the morning, not %s" % [spec["id"], _state(spec["id"]), want])
	_check(_count("here") == 2 + LiftLines.PEOPLE.filter(func(s: Dictionary) -> bool: return s.get("stays", false)).size(), "the regulars are back in the morning")


# --- Help ---------------------------------------------------------------------------

func _converse(id: String, picks: Array) -> void:
	var person := _crowd._find(id)
	if person == null:
		_check(false, "%s is there to talk to" % id)
		return
	var post: Vector3 = person.spec["post"]
	await _stand(post + (HEARTWARD - post).normalized() * 1.0)
	DialogueBox.open_for(person.npc, _player)
	var box := get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	for pick: String in picks:
		for step in 4:
			await _pause(0.6)
			box._finish_reveal()
			await process_frame
			var found := -1
			for i in box._choices.size():
				if String(box._choices[i][0]["text"]).contains(pick):
					found = i
			if found >= 0:
				box._pick(found)
				break
			box._advance()
	await _pause(0.2)
	box.close()
	await _pause(0.3)


const HEARTWARD := Vector3(2.0, 0.1, 38.6)


func _lead() -> String:
	for entry: Dictionary in _player.journal.entries:
		if entry["id"] == LiftCommotion.NOTE_ID:
			return entry["text"]
	return ""


func _state(id: String) -> String:
	for person in _crowd._people:
		if person.id == id:
			return person.state
	return ""


func _count(state: String) -> int:
	return _crowd._people.filter(func(p: LiftCommotion.Person) -> bool: return p.state == state).size()


func _said(who: String) -> bool:
	return _heard.has(who)


func _blocked(from: Vector3, to: Vector3) -> bool:
	var frame := Megablock.side_frame(LiftCore.SIDE)
	var query := PhysicsRayQueryParameters3D.create(frame * from, frame * to, 1)
	var bodies: Array[RID] = [(_player as CollisionObject3D).get_rid()]
	for person in _crowd._people:
		bodies.append(person.npc.get_rid())
	query.exclude = bodies
	return not _player.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Puts you somewhere in the hall (the north side's frame).
func _stand(at: Vector3) -> void:
	_player.global_position = Megablock.side_frame(LiftCore.SIDE) * at
	_player.velocity = Vector3.ZERO
	for i in 3:
		await physics_frame


func _pause(seconds: float) -> void:
	await create_timer(seconds).timeout


func _listen() -> void:
	var layer := get_first_node_in_group(OverheardLines.GROUP) as OverheardLines
	if layer:
		for line in layer._lines:
			if is_instance_valid(line.speaker) and line.speaker.name not in _heard:
				_heard.append(line.speaker.name)


func _until(what: Callable, label: String) -> void:
	var started := Time.get_ticks_msec()
	Engine.time_scale = SPEED
	while not what.call():
		_listen()
		if Time.get_ticks_msec() - started > LIMIT * 1000.0:
			break
		await process_frame
	Engine.time_scale = 1.0
	_check(what.call(), label)


func _check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failed += 1
