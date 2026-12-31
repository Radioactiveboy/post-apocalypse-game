extends SceneTree
## Checks Brask's trial (KingsTrialQuest, KingsBout, PitFighter) in the real
## game scene: the offer, the bout won and lost, what's in your hand, the
## pin, and whether an ordinary scrapper can win it; and that everyone in the
## gym and its Sweatbox has their feet on the ground. Exits with 1 if anything's
## wrong. With a real renderer it can save pictures too:
##
##     godot --headless --fixed-fps 60 --path . --script res://tools/kings/check.gd
##     godot --path . --script res://tools/kings/check.gd -- shots=/tmp/kings-shots
##     (and again with --rendering-method gl_compatibility)
##
## "only=" picks one part (gym, offer, win, lose, pin, bot).

const BOT_BOUTS := 6
const BOT_LIMIT := 150.0

var _shots := ""
var _only := ""
var _failed := 0
var _player: Node3D
var _loader: AreaLoader
var _gym: KingsGym
var _rep: PitFighter
var _bout: KingsBout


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
	for part: Array in [["gym", _check_gym], ["offer", _check_offer], ["win", _check_win], ["lose", _check_lose], ["pin", _check_pin], ["bot", _check_bot]]:
		if _only == "" or _only == part[0]:
			print("- ", part[0])
			await _new_game()
			await part[1].call()
	print("The Kings' trial: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


## A new run, stood in the gym.
func _new_game() -> void:
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	_player = current_scene.get_node("Player")
	_loader = current_scene.get_node("AreaLoader")
	await _frames(5)
	await _enter()


func _enter() -> void:
	_loader.travel(KingsGym.AREA)
	while _loader.is_busy():
		await process_frame
	_gym = current_scene.get_node("KingsGym")
	_bout = _gym.bout
	_rep = _bout.fighter


# --- Parts ---------------------------------------------------------------------------

func _check_gym() -> void:
	# Through a round or so of sparring.
	var highest := {}
	var lowest := {}
	var closest := INF
	var roamed := 0.0
	var pair: SparringPair = _gym._pairs[0]
	var from := pair.a.global_position
	var everyone: Array[Node] = _gym.find_children("*", "Npc", true, false)
	everyone.append(_rep)
	var skipped := [_gym.sweatbox._loaf]
	for npc in _gym.sweatbox.people:
		# (Sitting down, or with a foot up on the wall.)
		if npc.name.contains("Sofa") or npc.name.contains("Wall"):
			skipped.append(npc)
	for i in 300:
		await _physics(4)
		for npc: Node3D in everyone:
			if npc in skipped:
				continue
			var off := _off_ground(npc)
			highest[npc.name] = maxf(highest.get(npc.name, -INF), off)
			lowest[npc.name] = minf(lowest.get(npc.name, INF), off)
		closest = minf(closest, pair.a.global_position.distance_to(pair.b.global_position))
		roamed = maxf(roamed, pair.a.global_position.distance_to(from))
	var floating := highest.keys().filter(func(who: String) -> bool: return highest[who] > 0.12).map(func(who: String) -> String: return "%s %.2f" % [who, highest[who]])
	var sunk := lowest.keys().filter(func(who: String) -> bool: return lowest[who] < -0.1)
	_check(highest.size() > 18 and floating.is_empty(), "all %d of them on the ground, and not above it %s" % [highest.size(), floating])
	_check(sunk.is_empty(), "nor in it %s" % [sunk])
	_check(roamed > 0.5 and closest > 0.7, "sparring takes them round the pit (%.1f m), not through each other (%.1f m)" % [roamed, closest])
	# In and out of the Sweatbox on foot.
	var sweatbox := _gym.sweatbox
	_player.global_position = _gym.to_global(Vector3(14.0, KingsGym.COURT_Y + 0.05, KingsSweatbox.DOOR_Z))
	_player._pivot.rotation.y = -PI / 2.0
	await _physics(10)
	_check(sweatbox.sound.inside() < 0.1, "out in the gym you only hear the thump")
	_hold("move_forward", true)
	await _seconds(3.0)
	_hold("move_forward", false)
	await _frames(2)
	_check(_gym.to_local(_player.global_position).x > KingsSweatbox.ROOM.position.x + 1.0 and sweatbox.sound.inside() > 0.9, "you can walk into the Sweatbox, and there it's loud (%s, %.2f)" % [_gym.to_local(_player.global_position), sweatbox.sound.inside()])
	_check(sweatbox.people.all(func(npc: Npc) -> bool: return npc.visible), "with everybody in")
	_talk_check("kings_subs")
	var track := sweatbox.sound.track
	DialogueBox.open_for(sweatbox.subs, _player)
	sweatbox.dialogue_action("sweatbox_next", _player)
	_check(sweatbox.sound.track != track, "Subs puts another one on")
	var uneven: Array[String] = []
	for entry: Array in SweatboxSound.TRACKS:
		var loud: AudioStream = load("%s%s.ogg" % [SweatboxSound.DIR, entry[0]])
		var wall: AudioStream = load("%s%s_wall.ogg" % [SweatboxSound.DIR, entry[0]])
		if loud == null or wall == null or absf(loud.get_length() - wall.get_length()) > 0.02:
			uneven.append(entry[0])
	_check(uneven.is_empty(), "all %d tracks come through the wall in time %s" % [SweatboxSound.TRACKS.size(), uneven])
	_box().close()


## How far the lowest of their feet is off what's under them (m).
func _off_ground(npc: Node3D) -> float:
	var skeleton: Skeleton3D = npc.model.get_skeleton()
	var low := INF
	for bone in skeleton.get_bone_count():
		var part := skeleton.get_bone_name(bone).to_lower()
		if part.contains("foot") or part.contains("ball") or part.contains("toe"):
			low = minf(low, (skeleton.global_transform * skeleton.get_bone_global_pose(bone)).origin.y)
	var query := PhysicsRayQueryParameters3D.create(npc.global_position + Vector3.UP * 0.5, npc.global_position + Vector3.DOWN * 5.0, 1, [npc.get_rid()])
	var hit := npc.get_world_3d().direct_space_state.intersect_ray(query)
	return low - (hit["position"] as Vector3).y if hit else INF


func _check_offer() -> void:
	_talk_check("kings_crown")
	_talk_check("kings_pit_rep")
	_check(not _offers(_rep, "ready"), "Eleventy won't fight just anyone")
	_rep.take_hit(20.0, _player, Vector3.RIGHT)
	_check(_rep.stats.health == _rep.max_health and not _rep.is_engaged(), "or be picked a fight with")
	_player.quests.set_stage("kings_cut", "return")
	DialogueState.set_flag("kings_job_taken")
	_player.inventory.add("kings_dues", 1)
	DialogueBox.open_for(_gym.brask, _player)
	var box := _box()
	_say_reply(box, "Here's Fenn's money.")
	_check(_player.quests.is_complete("kings_cut") and _player.inventory.count("kronos") == 2, "Brask pays for the last job")
	box._finish_reveal()
	box._advance()
	_check(box._node == DialogueLibrary.get_conversation("kings_crown")["offer"], "and goes straight on to the offer")
	_say_reply(box, "Not today.")
	_say_reply(box, "Any more work?")
	_check(box._node == DialogueLibrary.get_conversation("kings_crown")["offer"], "which stands if you turn it down")
	_say_reply(box, "I want in.")
	_check(_player.quests.stage("kings_trial") == "fight", "wanting in starts the quest")
	box.close()
	var waypoint: Vector3 = current_scene.get_node("QuestTracker")._waypoints["kings_trial"]
	_check(waypoint.distance_to(_rep.global_position) < 3.0, "which points at Eleventy")
	_player.global_position = _rep.global_position + Vector3(-1.1, 0.0, 0.0)
	await _physics(20)
	var target: Node = _player.focus_target()
	_check(target != null and target.get_parent() == _rep, "he's in reach (%s)" % target)
	_check(_offers(_rep, "ready"), "and ready when you are")
	# Out of the pit on foot, up the steps.
	_player.global_position = _gym.to_global(KingsGym.pit_floor(KingsGym.BOUT_PIT) + Vector3(-1.2, 0.05, 0.0))
	_player._pivot.rotation.y = PI / 2.0
	Input.action_press("move_forward")
	await _seconds(3.5)
	Input.action_release("move_forward")
	_check(_player.global_position.y > _gym.to_global(Vector3(0.0, KingsGym.COURT_Y - 0.1, 0.0)).y, "you can walk back up the steps")


func _check_win() -> void:
	_player.inventory.add("lead_pipe", 1)
	_equip("lead_pipe")
	await _ring_the_bell()
	_check(_rep.level == 2 and _rep.is_engaged(), "he fights at your level")
	_check(_player.equipment.get_item("weapon") == "" and _player._fists.weapon == "", "the pipe's taken off you")
	_player.inventory.add("shiv", 1)
	_equip("shiv")
	_check(_player.equipment.get_item("weapon") == "", "and so's the one in your boot")
	_check(SaveGame.blocked_reason(self) != "", "no saving in the middle of it")
	# Try to leave.
	_player.global_position = _gym.to_global(KingsGym.pit_floor(KingsGym.BOUT_PIT) + Vector3(-1.2, 0.05, 0.0))
	_player.stats.health = 100.0
	_player._pivot.rotation.y = PI / 2.0
	Input.action_press("move_forward")
	Input.action_press("jump")
	for i in 12:
		await _seconds(0.25)
		_player.stats.health = 100.0
	Input.action_release("move_forward")
	Input.action_release("jump")
	_check(absf(_gym.to_local(_player.global_position).y - KingsGym.pit_floor(KingsGym.BOUT_PIT).y) < 1.6 and absf(_rep.global_position.y - _gym.to_global(KingsGym.pit_floor(KingsGym.BOUT_PIT)).y) < 0.8, "both on the pit floor")
	_check(_bout.is_on and absf(_gym.to_local(_player.global_position).x + 3.6) < 2.9, "and no leaving")
	_check(_rep.is_engaged(), "he's still at it")
	var xp: int = _player.progression.xp + _player.progression.level * 1000
	await _beat_him()
	_check(DialogueState.has_flag("kings_trial_won") and _player.quests.stage("kings_trial") == "report", "putting him down wins it")
	await _bout.over
	_check(_player.progression.xp + _player.progression.level * 1000 > xp, "and is worth experience")
	_check(not _player.input_locked and not _player.stats.knockout_only, "you're let go")
	_check(_player.equipment.get_item("weapon") == "lead_pipe" and _player.inventory.count("shiv") == 1, "with your things back")
	_check(_gym.to_local(_player.global_position).distance_to(KingsGym.BEFORE_BRASK) < 0.5, "in front of Brask")
	_check(_rep.state == Thug.State.LURK and not _rep.is_in_group(Thug.BODY_GROUP), "Eleventy gets up")
	_check(_gym.get_node_or_null("BoutCage") == null or _gym.get_node("BoutCage").is_queued_for_deletion(), "the ropes come down")
	_check(SaveGame.blocked_reason(self) == "", "and you can save")
	var at := _gym.to_local(_gym.watchers[0][0].global_position)
	_check(at.distance_to(_gym.watchers[0][1]) < 0.1, "the crowd goes back")
	await _seconds(3.0)
	var pair: SparringPair = _gym._pairs[0]
	_check(not pair.watching and absf(_gym.to_local(pair.a.global_position).y - KingsGym.pit_floor(0).y) < 0.1, "and the boxers to their pit")
	await _physics(20)
	DialogueBox.open_for(_gym.brask, _player)
	var box := _box()
	box._finish_reveal()
	box._advance()
	_check(_player.quests.is_complete("kings_trial") and DialogueState.has_flag("kings_rep"), "Brask makes you a Rep")
	_check(_player.inventory.count("kings_rag") == 1 and _player.inventory.count("imperial_kin") == 40, "and pays up")
	box.close()
	_check(not _offers(_rep, "ready"), "Eleventy's had enough")


func _check_lose() -> void:
	var things: Array = _player.inventory.save_state()
	await _ring_the_bell()
	_player.stats.health = 3.0
	for i in 6:
		if not _rep.is_engaged():
			break
		_player.take_hit(50.0, _rep, Vector3.FORWARD)
		await _physics(1)
	_check(not _player.stats.dead and _player.input_locked, "you're knocked out, not dead")
	await _bout.over
	_check(not _player.input_locked and not _player.stats.knockout_only and not _bout.is_on, "and come round")
	_check(absf(_player.stats.health - _player.stats.max_health * KingsBout.HEALTH_AFTER) < 3.0, "sore (%.0f)" % _player.stats.health)
	_check(_player.inventory.save_state() == things, "with everything you had")
	_check(_player.quests.stage("kings_trial") == "fight" and _offers(_rep, "ready"), "and can go again")
	_check(_loader.current == KingsGym.AREA, "still in the gym")
	_player.stats.damage(1000.0)
	_check(_player.stats.dead, "though the rest of the world still kills you")
	_player._respawn()
	await _new_game()
	# Leaving some other way in the middle of one, and starting again.
	await _ring_the_bell()
	_player.stats._die("STARVATION")
	_player._respawn()
	await _seconds(1.0)
	_check(_loader.current == "megablock" and not _player.stats.knockout_only, "dying of something else ends it cleanly")
	await _enter()
	await _ring_the_bell()
	_check(_rep.is_engaged(), "and you can come back for another")


func _check_pin() -> void:
	await _ring_the_bell()
	for i in 200:
		_player.stats.health = 100.0
		if _rep.stats.health > _rep.max_health * PitFighter.PIN_AT:
			_rep.stats.health = _rep.max_health * PitFighter.PIN_AT - 1.0
		if _rep._pin_left >= 0.0:
			break
		await _physics(3)
	_check(_rep._pin_left >= 0.0, "losing, he goes for a pin")
	_rep.take_hit(5.0, _player, Vector3.FORWARD)
	_check(_rep._pin_left < 0.0 and _rep._pin_used and _rep.stats.stim_left == 0.0, "which a punch knocks out of his hand")
	_check(_rep.state == Thug.State.STAGGER, "and staggers him")
	_rep._pin_used = false
	_player._pivot.position.y = 1.6
	for i in 400:
		_player.stats.health = 100.0
		if _rep.stats.stim_left > 0.0:
			break
		await _physics(3)
	_check(_rep.stats.strength_scale() > 1.0 and _rep._glow.visible, "left alone, it goes in")
	_rep.stats.stim_left = 0.01
	await _physics(4)
	_check(_rep.stats.exhausted and not _rep._glow.visible, "and then he crashes")
	_player.stats.health = 100.0
	await _beat_him()
	await _bout.over


## An ordinary scrapper, no block or dodge: closes in, throws ones and twos,
## steps off when short of breath.
func _check_bot() -> void:
	var wins := 0
	var left := 0.0
	var log: Array[String] = []
	for n in BOT_BOUTS:
		DialogueState.clear_flag("kings_trial_won")
		await _ring_the_bell()
		var time := 0.0
		var resting := false
		while _bout.is_on and _rep.is_engaged() and time < BOT_LIMIT:
			var to_rep := _rep.global_position - _player.global_position
			to_rep.y = 0.0
			_player._pivot.rotation.y = atan2(-to_rep.x, -to_rep.z)
			var stats: SurvivalStats = _player.stats
			resting = stats.stamina < (60.0 if resting else 18.0)
			_hold("move_back", resting and to_rep.length() < 2.6)
			_hold("move_forward", not resting and to_rep.length() > 1.25)
			if not resting and to_rep.length() < 1.5 and not _player._fists.is_swinging():
				_player._fists.punch(to_rep)
			time += 1.0 / Engine.physics_ticks_per_second
			await physics_frame
		_hold("move_back", false)
		_hold("move_forward", false)
		var won := _rep.stats.dead
		wins += int(won)
		left += _player.stats.health / BOT_BOUTS
		log.append("%s in %.0f s, you %.0f, him %.0f" % ["won" if won else "lost", time, _player.stats.health, _rep.stats.health])
		_check(time < BOT_LIMIT, "bout %d ends: %s" % [n + 1, log[-1]])
		if time >= BOT_LIMIT:
			return
		await _bout.over
	_check(wins > 0, "it can be won: %d of %d" % [wins, BOT_BOUTS])
	_check(left < 50.0, "and it's no walkover: %.0f health left on average" % left)


# --- Pictures ------------------------------------------------------------------------

func _take_shots() -> void:
	_player.global_position = _gym.to_global(Vector3(-8.6, KingsGym.COURT_Y + 0.05, -13.6))
	_player._pivot.rotation.y = -1.9 + PI / 2.0
	await _seconds(1.0)
	await _save("1-eleventy-waiting")
	DialogueState.set_flag("kings_job_done")
	KingsBout.stand(_player, _gym.to_global(KingsGym.BEFORE_BRASK + Vector3(0.0, 0.0, -0.9)), Vector3.FORWARD)
	await _seconds(0.5)
	DialogueBox.open_for(_gym.brask, _player)
	_player.quests.start("kings_trial")
	_box()._go("offer")
	_box()._finish_reveal()
	await _seconds(0.6)
	await _save("2-the-offer")
	_box().close()
	await _seconds(6.5)
	await _ring_the_bell(false)
	await _seconds(0.9)
	await _save("3-count")
	while _player.input_locked:
		await process_frame
	for i in 3:
		await _seconds(1.1)
		_player.stats.health = 80.0
		var to_rep := _rep.global_position - _player.global_position
		_player._pivot.rotation.y = atan2(-to_rep.x, -to_rep.z)
		_player._fists.punch(to_rep)
		await _physics(9)
		await _save("4-fight-%d" % i)
	var camera := Camera3D.new()
	camera.fov = 62.0
	current_scene.add_child(camera)
	camera.look_at_from_position(_gym.to_global(Vector3(3.6, 0.6, -9.6)), _gym.to_global(Vector3(-3.6, -3.4, -15.2)))
	camera.make_current()
	await _physics(6)
	await _save("5-ringside")
	_player._camera.make_current()
	_rep.stats.health = _rep.max_health * 0.4
	for i in 300:
		_player.stats.health = 80.0
		if _rep.stats.stim_left > 0.0:
			break
		await physics_frame
	var to_rep := _rep.global_position - _player.global_position
	_player._pivot.rotation.y = atan2(-to_rep.x, -to_rep.z)
	await _physics(20)
	await _save("6-on-the-pin")
	await _beat_him()
	await _seconds(1.2)
	await _save("7-knocked-out")
	await _bout.over
	await _seconds(1.0)
	await _save("8-before-brask")


func _save(shot: String) -> void:
	await _frames(4)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_shots.path_join(shot + ".png"))
	print("saved ", shot)


# --- Helpers -------------------------------------------------------------------------

func _ring_the_bell(wait := true) -> void:
	DialogueState.set_flag("kings_trial")
	_player.quests.start("kings_trial")
	_bout.dialogue_action(KingsBout.ACTION, _player)
	if wait:
		await _frames(3)
		while _player.input_locked:
			await process_frame


## Hits him till he drops.
func _beat_him() -> void:
	for i in 60:
		if not _rep.is_engaged():
			return
		_rep.take_hit(12.0, _player, Vector3.FORWARD)
		if _rep.stats.dead:
			_player._on_punch_landed(_rep, 12.0)
		await _physics(1)


func _equip(id: String) -> void:
	for i in Inventory.SLOT_COUNT:
		if _player.inventory.get_slot(i).get("id", "") == id:
			_player.equipment.equip_from(_player.inventory, i)
			return


func _box() -> DialogueBox:
	return get_first_node_in_group(DialogueBox.GROUP) as DialogueBox


## Gives the reply that starts with `text`.
func _say_reply(box: DialogueBox, text: String) -> void:
	box._finish_reveal()
	for i in box._choices.size():
		if String(box._choices[i][0]["text"]).begins_with(text):
			box._pick(i)
			return
	_check(false, "no reply '%s'" % text)


## Is there a reply with `word` in it on offer when you talk to them?
func _offers(npc: Node3D, word: String) -> bool:
	DialogueBox.open_for(npc, _player)
	var box := _box()
	box._go("menu")
	var found := box._choices.any(func(row: Array) -> bool: return String(row[0]["text"]).contains(word))
	box.close()
	return found


## Every line goes somewhere that exists.
func _talk_check(id: String) -> void:
	var talk := DialogueLibrary.get_conversation(id)
	var lost: Array[String] = []
	for key: String in talk:
		var entries: Array = talk[key] if key == "openings" else [talk[key]] + (talk[key].get("choices", []) as Array)
		for entry: Dictionary in entries:
			for next: String in [entry.get("next", ""), entry.get("choices_from", "")]:
				if next != "" and not talk.has(next):
					lost.append(next)
	_check(talk.size() > 3 and lost.is_empty(), "%s hangs together %s" % [id, lost])


func _hold(action: String, held: bool) -> void:
	if held:
		Input.action_press(action)
	else:
		Input.action_release(action)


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
