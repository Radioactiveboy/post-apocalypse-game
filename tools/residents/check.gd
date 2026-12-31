extends SceneTree
## Checks the Residents' Association in the real game scene: the register,
## every kind of job done where it says, the board changing overnight,
## permits, complaints, tea and the curfew. Exits with 1 if anything's
## wrong. With a real renderer it can save pictures too:
##
##     godot --headless --path . --script res://tools/residents/check.gd
##     godot --path . --script res://tools/residents/check.gd -- shots=/tmp/residents-shots
##     (and again with --rendering-method gl_compatibility)

const NIGHT := 5.5
const MORNING := 8.5

var _shots := ""
var _only := ""
var _failed := 0
var _player: Node3D
var _office: Residents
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
	for part: Array in [["office", _check_office], ["places", _check_places], ["jobs", _check_jobs], ["permits", _check_permits], ["days", _check_days], ["hall", _check_hall]]:
		if _only == "" or _only == part[0]:
			print("- ", part[0])
			await _new_game()
			await part[1].call()
	print("Residents' Association: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _new_game() -> void:
	root.disable_3d = true  # (Until there's a picture to take.)
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	_player = current_scene.get_node("Player")
	_clock = HiveClock.find(self)
	_office = Residents.find(self)
	_said.clear()
	_player.message.connect(func(text: String) -> void: _said.append(text))
	await _frames(10)


func _check_office() -> void:
	_check(_office.keeper != null and _office.keeper.visible, "Hanada's in")
	_check(_office.to_local(_office.keeper.global_position).z > Residents.COUNTER_Z + Residents.COUNTER_DEEP, "behind her counter")
	_check(_office.regular != null and _office.to_local(_office.regular.global_position).z < Residents.COUNTER_Z, "and Tull's waiting")
	_check(NpcErrands.is_open(self, "permit"), "townsfolk can call")
	_check(ItemIcons.icons.has(ResidentsPermits.BOOK), "the permit book has art")
	for id: String in ["residents_chair", "residents_regular"]:
		_check_conversation(id)
	# In at the door on foot.
	var door := (Residents.DOOR.x + Residents.DOOR.y) / 2.0
	_put(Vector3(door, 0.05, -1.6))
	await _physics(5)
	for i in 100:
		_player.velocity = _office.global_basis * Vector3(0.0, 0.0, 2.0)
		_player.move_and_slide()
		await physics_frame
	_check(_office.to_local(_player.global_position).z > 1.4, "you can walk in at the door (z %.1f)" % _office.to_local(_player.global_position).z)
	# Up the step and onto the mats.
	_put(Vector3(1.0, 0.05, 2.55))
	for i in 60:
		_player.velocity = _office.global_basis * Vector3(1.5, -1.0, 0.0)
		_player.move_and_slide()
		await physics_frame
	var at := _office.to_local(_player.global_position)
	_check(at.x > Residents.MATS.position.x and at.y > 0.25, "and step up onto the mats (%s)" % at)
	for spot: Array in [["window 1", Residents.WINDOW_ONE, _office.keeper], ["the board", Vector3(-2.8, 0.0, 2.6), _office.get_node("JobBoard")], ["the ticket machine", Vector3(-0.4, 0.0, 1.4), _office.get_node("Tickets")], ["the slips outside", Vector3(-3.35, 0.0, -0.9), _office.get_node("MissingBoard")], ["the table", Vector3(2.0, 0.4, 2.5), _office.get_node("Tea")]]:
		_put((spot[1] as Vector3) + Vector3.UP * 0.05)
		await _physics(15)
		var target: Node = _player.focus_target()
		_check(target != null and (target == spot[2] or target.get_parent() == spot[2]), "%s is in reach (%s)" % [spot[0], target])
	_office.get_node("Tickets").interact(_player)
	_check(_said.any(func(t: String) -> bool: return t.contains("Number")), "you can take a ticket")
	_office.get_node("Tea").interact(_player)
	_check(_said[-1].contains("rude"), "no tea for strangers")


## Every "next" and "choices_from" goes somewhere.
func _check_conversation(id: String) -> void:
	var talk := DialogueLibrary.get_conversation(id)
	var lost: Array[String] = []
	for key: String in talk:
		if key == "openings":
			continue
		var node: Dictionary = talk[key]
		var ways: Array = [node.get("next", ""), node.get("choices_from", "")]
		for choice: Dictionary in node.get("choices", []):
			ways.append(choice.get("next", ""))
		for way: String in ways:
			if way != "" and not talk.has(way):
				lost.append(way)
	_check(not talk.is_empty() and lost.is_empty(), "%s all joins up %s" % [id, lost])


## Everywhere a job can send you: on a wall, and somewhere you can stand.
func _check_places() -> void:
	DialogueState.set_flag(ResidentsPermits.REGISTERED)
	var space := _player.get_world_3d().direct_space_state
	for kind: String in ResidentsErrands.PLACES:
		for index in (ResidentsErrands.PLACES[kind] as Array).size():
			var place: Array = ResidentsErrands.PLACES[kind][index]
			var frame: Transform3D = Megablock.side_frame(place[0]) * Transform3D(Basis(Vector3.UP, deg_to_rad(place[2])), place[1])
			var out := frame.basis.z
			var name := "%s %d (%s)" % [kind, index, place[3]]
			if kind != "rubbish":
				var fits := true
				for corner: Vector2 in [Vector2(-0.24, -0.25), Vector2(0.24, -0.25), Vector2(0.24, 0.25), Vector2(-0.24, 0.25)]:
					var from := frame * Vector3(corner.x, corner.y, 0.0)
					var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from + out * 1.2, from - out * 0.3, 1))
					fits = fits and not hit.is_empty() and absf((hit["position"] - from).dot(out)) < 0.08
				_check(fits, name + " is flat on a wall")
			var job := ResidentsErrands.make_offer(kind)
			job["places"] = [index]
			ResidentsErrands.book()["job"] = job
			_office.errands.refresh()
			var spot: ResidentsErrandSpot
			for other in _office.errands._spots:
				if other.kind == kind and other.index == index:
					spot = other
			_player.global_position = spot.global_position + (spot.global_basis * Vector3(0.9, 0.05, 0.0) if kind == "rubbish" else Vector3.UP * 0.05)
			_player.velocity = Vector3.ZERO
			var stood := _player.global_position
			await _physics(20)
			_check(_player.focus_target() == spot and _player.global_position.distance_to(stood) < 0.5, "%s can be got at (%s, moved %.2f)" % [name, _player.focus_target(), _player.global_position.distance_to(stood)])


func _check_jobs() -> void:
	var bag: Inventory = _player.inventory
	var errands := _office.errands
	_check((ResidentsErrands.book()["offers"] as Array).size() == ResidentsErrands.SLIPS, "%d slips on the board" % ResidentsErrands.SLIPS)
	_check(ResidentsErrands.blocked(0) != "", "not for strangers")
	_office.dialogue_action("residents_register", _player)
	_check(bag.count(ResidentsPermits.BOOK) == 1 and ResidentsErrands.blocked(0) == "", "for residents, who get a permit book")
	var done := 0
	for kind: String in ResidentsErrands.KINDS:
		ResidentsErrands.book()["offers"] = [ResidentsErrands.make_offer(kind)]
		errands.accept(0, _player)
		var job := ResidentsErrands.job()
		_check(DialogueState.has_flag("residents_job") and not DialogueState.has_flag("residents_job_ready"), "%s: taken" % kind)
		_check(ResidentsErrands.blocked(0) != "", "%s: one at a time" % kind)
		var kin := bag.count(Traders.KIN)
		var standing: int = _player.relations.standing("heights_dwellers")
		var next := ""
		if kind == "supplies":
			bag.remove(job["item"], bag.count(job["item"]))
			_check(_office.dialogue_action("residents_bring", _player) == "not_brought", "supplies: she notices if you've brought nothing")
			bag.add(job["item"], int(job["count"]))
			next = _office.dialogue_action("residents_bring", _player)
		else:
			_check(errands.targets().size() == int(ResidentsErrands.KINDS[kind]["count"]), "%s: somewhere to go" % kind)
			for spot in errands._spots.filter(func(s: ResidentsErrandSpot) -> bool: return s.wanted):
				if kind == "fuse":
					bag.remove("fuse_pack", bag.count("fuse_pack"))
					spot.interact(_player)
					_check(spot.wanted, "fuse: not without fuses")
					bag.add("fuse_pack", 1)
				spot.interact(_player)
				_check(not spot.wanted, "%s: one done" % kind)
			_check(DialogueState.has_flag("residents_job_ready"), "%s: ready to be paid" % kind)
			next = _office.dialogue_action("residents_pay", _player)
		done += 1
		_check(bag.count(Traders.KIN) == kin + int(job["kin"]) and _player.relations.standing("heights_dwellers") > standing, "%s: paid %d Kin and some standing" % [kind, int(job["kin"])])
		_check(next == ("helper" if done == ResidentsErrands.HELPER_AFTER else "paid"), "%s: \"%s\"" % [kind, next])
		_check(ResidentsErrands.job().is_empty() and not DialogueState.has_flag("residents_job"), "%s: and that's that" % kind)
	_check(_office.dialogue_action("residents_pay", _player) == "not_done", "no being paid twice")
	_player.stats.thirst = 40.0
	_office.get_node("Tea").interact(_player)
	_check(_player.stats.thirst > 60.0, "there's tea after five")
	_player.stats.thirst = 40.0
	_office.get_node("Tea").interact(_player)
	_check(_player.stats.thirst < 45.0, "once a day")
	_check(_player.journal.has("residents_jobs") and _player.journal.has("permit_book"), "it's in the journal")


func _check_permits() -> void:
	var usual := Traders.sell_price("pawnbroker", "wrist_chrono")
	_office.dialogue_action("residents_permit_trade", _player)
	_check(Traders.sell_price("pawnbroker", "wrist_chrono") > usual, "Grue pays more with a trader's permit (%d, was %d)" % [Traders.sell_price("pawnbroker", "wrist_chrono"), usual])
	for trader: String in ResidentsPermits.TRADE_SHOPS:
		for id: String in Traders.DEFS[trader]["stock"]:
			_check(Traders.sell_price(trader, id) <= Traders.buy_price(trader, id), "no money to be made selling %s back to %s" % [id, trader])
	for flag: String in ["curfew", "toll"]:
		_office.dialogue_action("residents_permit_" + flag, _player)
		_check(DialogueState.has_flag("permit_" + flag), "a %s permit" % flag)
	_check(_player.inventory.count(ResidentsPermits.BOOK) == 1, "all in the one book")
	_check(not DialogueLibrary.get_conversation("kings_enforcer")["exempt"].is_empty(), "the Kings have an answer to it")


func _check_days() -> void:
	DialogueState.set_flag(ResidentsPermits.REGISTERED)
	var before: Array = ResidentsErrands.book()["offers"].duplicate(true)
	var day := int(ResidentsErrands.book()["day"])
	ResidentsErrands.book()["offers"] = [ResidentsErrands.make_offer("notices")]
	_office.errands.accept(0, _player)
	for spot in _office.errands._spots.filter(func(s: ResidentsErrandSpot) -> bool: return s.wanted):
		spot.interact(_player)
	_check(_office.errands._posted.get_child_count() > 0, "the notices are up")
	_office.dialogue_action("residents_complain_toll", _player)
	_check(ResidentsErrands.complaints()[0][1] == "NOTED.", "a complaint's noted")
	_put(Vector3(0.0, 0.05, 2.5))
	_clock.advance(NIGHT)
	await _seconds(1.5)
	_check(_office.hours.is_open and _said.any(func(t: String) -> bool: return t.contains("curfew")), "she waits for you to leave at curfew")
	_put(Vector3(0.0, 0.05, -5.0))
	await _seconds(2.6)
	_check(not _office.hours.is_open and not _office.keeper.visible and not _office.regular.visible, "then everybody goes home")
	_clock.advance(MORNING)
	await _seconds(2.6)
	_check(_office.hours.is_open and _office.keeper.visible, "open again in the morning")
	_check(int(ResidentsErrands.book()["day"]) == day + 1 and (ResidentsErrands.book()["offers"] as Array).size() == ResidentsErrands.SLIPS, "with a new day's slips")
	_check(_office.errands._posted.get_child_count() == 0 and DialogueState.has_flag("residents_torn"), "and the notices torn down")
	_check(ResidentsErrands.is_ready(), "you still get paid for them")
	_check(ResidentsErrands.complaints()[0][1] != "NOTED.", "the complaint's come back: %s" % ResidentsErrands.complaints()[0][1])
	_check(before != ResidentsErrands.book()["offers"], "different slips")


## In at the back, round the counter, up the stair, and the meeting.
func _check_hall() -> void:
	var up := Residents.UPSTAIRS
	var door := _office.corner.door
	_put(Vector3(7.4, 0.05, 6.7))
	await _physics(10)
	_check(_player.focus_target() == door, "the back door's in reach from the alley (%s)" % _player.focus_target())
	await _walk([Vector3(5.6, 0.0, 6.7)])
	_check(_where().x > Residents.EDGE, "and shut (%s)" % _where())
	door.interact(_player)
	await _seconds(1.0)
	await _walk([Vector3(5.2, 0.0, 6.7), Vector3(2.6, 0.0, 6.3), Vector3(0.4, 0.0, 6.45), Vector3(-2.2, 0.0, 6.0), Vector3(-3.2, 0.0, 5.4), Vector3(-3.2, 0.0, 3.5)])
	_check(_where().distance_to(Vector3(-3.2, _where().y, 3.5)) < 0.4, "through the back office and out by the staff way (%s)" % _where())
	_check(_office._remarked, "which Hanada mentions")
	await _walk([Vector3(-1.2, 0.0, 2.6), Vector3(0.7, 0.0, 1.6), Vector3(1.4, 0.0, 1.05), Vector3(3.3, 0.0, 0.9), Vector3(4.9, 0.0, 0.95), Vector3(5.1, 0.0, 2.0), Vector3(5.1, 0.0, 7.4), Vector3(3.3, 0.0, 7.4), Vector3(2.9, 0.0, 6.5)])
	_check(_where().y > up - 0.1 and _where().x < 3.6, "through the arch and up the stair to the hall (%s)" % _where())
	_check(_office.hall.has_player() and _office.hall.visible, "which knows you're there")
	for spot: Array in [["the minutes", Vector3(-0.2, up + 0.2, 7.95), "Minutes"], ["the ballot box", Vector3(2.4, up, 7.3), "BallotBox"], ["the past chairs", Vector3(-3.0, up, 4.1), "PastChairs"]]:
		_put((spot[1] as Vector3) + Vector3.UP * 0.05)
		await _physics(15)
		_check(_player.focus_target() == _office.get_node(spot[2] as String), "%s in reach (%s)" % [spot[0], _player.focus_target()])
	for id: String in ["residents_minutes", "residents_biscuits", "residents_tamsin"]:
		_check_conversation(id)
	for id: String in ResidentsMeeting.TOPICS:
		var said := (ResidentsMeeting.TOPICS[id]["lines"] as Array).map(func(line: Array) -> String: return line[0])
		_check(said.all(func(who: String) -> bool: return who == "chair" or ResidentsMeeting.MEMBERS.any(func(m: Dictionary) -> bool: return m["id"] == who)), "\"%s\" is said by members" % id)
	# Six o'clock.
	var meeting := _office.meeting
	_check(not meeting.in_session, "nobody meets before six")
	_clock.advance(1.5)
	await _seconds(1.0)
	_check(not meeting.in_session, "nor sits down out of thin air")
	_put(Vector3(8.0, 0.05, -14.0))
	await _seconds(1.0)
	_check(meeting.in_session and meeting.members.all(func(m: Npc) -> bool: return m.visible), "they're in once you've looked away")
	_put(Vector3(3.0, up + 0.05, 5.6))
	await _seconds(0.6)
	var first := ResidentsMeeting.agenda()[0]
	await _hear_out(meeting)
	_check(DialogueState.has_flag("residents_sat_in") and ResidentsMeeting.heard() == [first], "sit through an item and it's minuted (%s)" % [ResidentsMeeting.heard()])
	_check(_player.global_position.y > up - 0.2, "with the floor still under you")
	_clock.advance(2.7)
	await _seconds(1.0)
	_check(meeting.in_session, "nobody vanishes at nine with you looking")
	_put(Vector3(8.0, 0.05, -14.0))
	await _seconds(1.0)
	_check(not meeting.in_session, "but they do go home")
	meeting.call_meeting("toll")
	_check(meeting.in_session and ResidentsMeeting.agenda()[0] == "toll", "a meeting can be called")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(ResidentsErrands.book()))
	ResidentsErrands.load_state(kept)
	_check(ResidentsMeeting.agenda()[0] == "toll" and ResidentsMeeting.heard() == [first], "and that's all saved")
	_put(Vector3(3.0, up + 0.05, 5.6))
	await _seconds(0.6)
	await _hear_out(meeting)
	_check("toll" in ResidentsMeeting.heard() and String(ResidentsErrands.book()["called"]) == "", "until it's been heard")
	# Curfew.
	_clock.advance(2.0)
	await _seconds(1.5)
	_check(_office.hours.is_open, "she won't lock you in the hall")
	_put(Vector3(7.4, 0.05, 6.7))
	await _seconds(2.6)
	_check(not _office.hours.is_open and door.locked and not door.is_open, "then the back door's bolted")
	door.interact(_player)
	_check(not door.is_open and _said[-1].contains("Bolted"), "from the alley")
	_put(Vector3(5.2, 0.05, 6.7))
	door.interact(_player)
	_check(door.is_open, "but not from inside")


func _hear_out(meeting: ResidentsMeeting) -> void:
	var done := [false]
	meeting.topic_done.connect(func(_id: String, _heard: bool) -> void: done[0] = true, CONNECT_ONE_SHOT)
	for i in 40:
		meeting._wait = 0.0
		await _physics(4)
		if done[0]:
			return


## Walks the player through `points`, in the office's space, as far as they'll go.
func _walk(points: Array) -> void:
	for point: Vector3 in points:
		for i in 260:
			var way := point - _where()
			way.y = 0.0
			if way.length() < 0.12:
				break
			_player.velocity = _office.global_basis * (way.normalized() * 3.0) + Vector3(0.0, -2.0, 0.0)
			_player.move_and_slide()
			await physics_frame


func _where() -> Vector3:
	return _office.to_local(_player.global_position)


# --- Pictures ------------------------------------------------------------------------

func _take_shots() -> void:
	(current_scene.find_children("*", "QuestTracker", true, false)[0] as CanvasLayer).visible = false
	_camera = Camera3D.new()
	_camera.fov = 62.0
	current_scene.add_child(_camera)
	_camera.make_current()
	_put(Vector3(8.0, 0.05, -14.0))
	root.disable_3d = false
	await _frames(8)
	for shot: Array in [
		["01-front", Vector3(-2.4, 1.9, -9.0), Vector3(0.2, 3.5, 0.0)],
		["02-door", Vector3(-3.0, 1.7, -3.6), Vector3(-0.6, 1.7, 0.4)],
		["03-inside", Vector3(-1.7, 1.85, 0.7), Vector3(0.7, 1.25, 4.8)],
		["04-window", Vector3(0.35, 1.65, 2.5), Vector3(0.3, 1.45, 5.4)],
		["05-mats", Vector3(-0.6, 1.8, 1.3), Vector3(3.0, 0.9, 2.7)],
		["06-board", Vector3(-1.2, 1.7, 1.5), Vector3(-3.7, 1.5, 2.8)],
		["07-street", Vector3(8.5, 2.2, -8.5), Vector3(-2.0, 2.8, -0.5)],
		["08-sign", Vector3(1.6, 1.7, -5.4), Vector3(0.0, 5.2, 0.0)],
		["09-back", Vector3(0.6, 1.8, 4.0), Vector3(-1.2, 1.6, 8.5)],
		["10-door-from-in", Vector3(1.2, 1.7, 3.9), Vector3(-1.6, 1.4, 0.2)],
		["11-chair", Residents.WINDOW_ONE + Vector3(-0.35, 1.45, 0.75), Residents.WINDOW_ONE + Vector3(0.0, 1.35, 2.2)],
	]:
		if _wanted(shot[0]):
			await _look(shot[0], _office.to_global(shot[1]), _office.to_global(shot[2]))
	if _wanted("5"):
		await _shoot_corner()
	DialogueState.set_flag(ResidentsPermits.REGISTERED)
	if _wanted("2"):
		var number := 20
		for kind: String in ["notices", "meters", "rubbish", "post", "fuse"]:
			var job := ResidentsErrands.make_offer(kind)
			job["places"] = range((ResidentsErrands.PLACES[kind] as Array).size())
			ResidentsErrands.book()["job"] = job
			_office.errands.refresh()
			var spots := _office.errands._spots.filter(func(s: ResidentsErrandSpot) -> bool: return s.kind == kind)
			if kind in ["notices", "fuse"]:
				_player.inventory.add("fuse_pack", 5)
				(spots[0] as ResidentsErrandSpot).interact(_player)
			for spot: ResidentsErrandSpot in spots.slice(0, 2):
				var at := spot.marker_position()
				await _look("%d-%s-%d" % [number, kind, spot.index], at + spot.global_basis * Vector3(0.9, 0.35, 2.0), at)
			number += 1
		ResidentsErrands.book()["job"] = {}
		_office.errands.refresh()
	if _wanted("3"):
		_camera.look_at_from_position(_office.to_global(Vector3(-1.2, 1.7, 1.5)), _office.to_global(Vector3(-3.7, 1.5, 2.8)))
		var screens: Array = [["34-minutes", func() -> void: ResidentsPapersScreen.open_for(_player, "minutes")], ["30-board", func() -> void: ResidentsBoardScreen.open_for(_player)], ["31-missing", func() -> void: ResidentsPapersScreen.open_for(_player, "missing")], ["32-complaints", func() -> void: ResidentsPapersScreen.open_for(_player, "complaints")]]
		_office.dialogue_action("residents_complain_toll", _player)
		for screen: Array in screens:
			if not _wanted(screen[0]):
				continue
			(screen[1] as Callable).call()
			await _frames(6)
			await _save(screen[0])
			for node in current_scene.get_children():
				if node is DagboreScreen and (node as DagboreScreen).is_open():
					(node as DagboreScreen).close()
			await _frames(3)
		if _wanted("33-talk"):
			_put(Residents.WINDOW_ONE + Vector3.UP * 0.05)
			root.disable_3d = true
			await _frames(5)
			DialogueBox.open_for(_office.keeper, _player)
			await create_timer(4.0).timeout
			root.disable_3d = false
			await _frames(4)
			await _save("33-talk")
	if _wanted("4"):
		_put(Vector3(8.0, 0.05, -14.0))
		_clock.advance(NIGHT)
		await _seconds(3.0)
		await _look("40-shut", _office.to_global(Vector3(-2.4, 1.9, -9.0)), _office.to_global(Vector3(0.2, 3.5, 0.0)))


## The corner, the way in at the back, and the hall upstairs in session.
func _shoot_corner() -> void:
	var up := Residents.UPSTAIRS
	for shot: Array in [
		["50-corner", Vector3(12.0, 1.9, -8.0), Vector3(3.6, 3.7, 0.5)],
		["51-alley", Vector3(9.0, 1.7, -1.6), Vector3(6.2, 2.6, 5.0)],
		["52-back-door", Vector3(8.6, 1.7, 4.2), Vector3(6.3, 1.5, 6.9)],
		["53-over", Vector3(1.2, 1.9, -11.5), Vector3(1.2, 4.6, 0.0)],
	]:
		if _wanted(shot[0]):
			await _look(shot[0], _office.to_global(shot[1]), _office.to_global(shot[2]))
	if _only != "" and Array(_only.split(",")).all(func(want: String) -> bool: return want in ["50", "51", "52", "53"] or not want.begins_with("5")):
		return
	_clock.advance(2.0)
	await _seconds(1.0)
	_put(Vector3(3.0, up + 0.05, 5.2))
	await _seconds(0.5)
	for shot: Array in [
		["54-office", Vector3(3.5, 1.75, 6.7), Vector3(-2.0, 1.2, 6.3)],
		["55-lobby", Vector3(5.7, 1.7, 8.0), Vector3(3.9, 1.3, 6.2)],
		["56-foot", Vector3(2.9, 1.7, 0.75), Vector3(5.6, 1.5, 1.6)],
		["57-stair", Vector3(5.1, 1.7, 0.6), Vector3(5.1, 3.2, 5.0)],
		["58-hall", Vector3(3.3, up + 1.75, 7.9), Vector3(-1.2, up + 0.75, 3.2)],
		["59-stage", Vector3(1.8, up + 1.7, 1.2), Vector3(-0.8, up + 1.1, 7.5)],
		["5a-nook", Vector3(2.0, up + 1.7, 4.4), Vector3(5.6, up + 1.0, 1.2)],
		["5b-table", Vector3(-0.4, up + 1.35, 1.0), Vector3(0.2, up + 0.7, 4.6)],
		["5c-chairs", Vector3(1.0, up + 1.7, 5.6), Vector3(-3.7, up + 1.5, 4.0)],
		["5d-staff", Vector3(-2.2, 1.7, 2.4), Vector3(-3.0, 1.4, 5.0)],
	]:
		if _wanted(shot[0]):
			if shot[0] in ["55-lobby", "57-stair"]:
				# (What the web lights depends on where the player is.)
				_put(Vector3(4.2, 0.05, 0.9) if shot[0] == "55-lobby" else Vector3(5.4, 0.05, 8.0))
				await _seconds(0.5)
			await _look(shot[0], _office.to_global(shot[1]), _office.to_global(shot[2]))


func _wanted(shot: String) -> bool:
	return _only == "" or Array(_only.split(",")).any(func(want: String) -> bool: return shot.begins_with(want) or (shot.length() == 1 and want.begins_with(shot)))


func _look(shot: String, from: Vector3, at: Vector3) -> void:
	_camera.look_at_from_position(from, at)
	root.disable_3d = false
	await _frames(6)
	await _save(shot)


func _save(shot: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_shots.path_join(shot + ".png"))
	print("saved ", shot)


# --- Helpers -------------------------------------------------------------------------

## Stands the player at a point in the office's space.
func _put(at: Vector3) -> void:
	_player.global_position = _office.to_global(at)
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
