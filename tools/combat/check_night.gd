extends SceneTree
## Checks the nights in the real game scene: whose side the curfew thugs are
## on, that they come out and fight in twos, and that Dozer sees off the ones
## who come for the sleep pods, with your help or without. Exits with 1 if
## anything's wrong. With a real renderer it takes pictures instead.
##
##     godot --headless --fixed-fps 60 --path . --script res://tools/combat/check_night.gd
##     godot --path . --script res://tools/combat/check_night.gd -- shots=/tmp/night-shots
##     (and again with --rendering-method gl_compatibility)

const FAR := Vector3(0.0, 0.1, 20.0)

var _failed := 0
var _shots := ""
var _only := ""
var _player: Node3D
var _clock: HiveClock
var _prowlers: NightProwlers
var _raid: PodRaid
var _pods: SleepPods


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shots="):
			_shots = arg.trim_prefix("shots=")
			DirAccess.make_dir_recursive_absolute(_shots)
		elif arg.begins_with("only="):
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
	for part: String in ["crew", "raid_alone", "raid_helped", "guard_gone", "guard_wronged", "bystander", "sneaking", "blocking"]:
		if _only == "" or _only == part:
			print("- ", part)
			await _new_game()
			await call("_check_" + part)
	print("Nights: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _new_game() -> void:
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	_player = current_scene.get_node("Player")
	current_scene.get_node("Megablock/AtriumEvents").set_process(false)
	_prowlers = current_scene.get_node("NightProwlers")
	_raid = current_scene.get_node("PodRaid")
	_pods = SleepPods.find(self)
	_clock = HiveClock.find(self)
	_clock.set_process(false)
	_raid.set("_hour", 99.0)  # Started from here, not by the clock.
	_put(FAR)
	await _pause(0.5)


func _check_crew() -> void:
	var crew: Array[NightThug] = _prowlers._thugs
	_check(crew.size() == 5 and crew.all(func(t: NightThug) -> bool: return not t.visible), "five thugs, none of them about by day")
	_clock.advance(5.1)
	await _pause(47.0)
	_check(crew.all(func(t: NightThug) -> bool: return t.visible), "all out after curfew")
	_check(crew.all(func(t: NightThug) -> bool: return t.faction == "local_thugs" and t.nameplate_info()["faction"] == "local_thugs" and not t.display_name.contains("King")), "they're local thugs, not Kings")
	var kits := {}
	for man in crew + (_raid._raiders as Array):
		kits[[man is PodRaider, man.look["kit"]]] = true
	_check(kits.size() == crew.size() + _raid._raiders.size(), "no two of a crew are dressed the same")
	_check_strip()
	_check(ArataDenki.find(self)._crew.all(func(t: AlarmThug) -> bool: return t.faction == "kronos_kings"), "Arata's alarm crew are still Kings")
	var strayed := {}
	for tick in 20:
		await _pause(1.0)
		for man in crew:
			strayed[man] = maxf(strayed.get(man, 0.0), man.global_position.distance_to(man.home))
	for i in crew.size():
		if crew[i].leader:
			var gap := crew[i].global_position.distance_to(crew[i].leader.global_position)
			_check(gap < 5.0, "a pair keep together (%.1f m)" % gap)
			_check(strayed[crew[i].leader] > 4.0, "and walk their beat")
	_toughen()
	var man := crew.filter(func(t: NightThug) -> bool: return t.leader != null)[0] as NightThug
	var health: float = man.stats.health
	man.take_hit(10.0, man.leader, Vector3.FORWARD)
	_check(man.stats.health == health, "they don't hurt each other")
	_put(man.leader.global_position + man.leader._heading * 3.0)
	await _pause(0.6)
	_check(man.is_engaged() and man.leader.is_engaged(), "start on one and you've got both")
	_check(SaveGame.blocked_reason(self) != "", "no saving in the middle of it")


func _check_raid_alone() -> void:
	var relations: Relations = _player.relations
	var before := relations.standing("kronos_kings")
	_clock.advance(6.0)
	_put(_watching())
	_raid._hour = 22.7
	await _until(func() -> bool: return _raid.phase == PodRaid.Phase.ON, "a raid starts by itself")
	_put(FAR)
	var guard := _pods.guard
	await _until(func() -> bool: return guard.is_brawling(), "Dozer goes for them")
	_check(not guard.is_engaged(), "that's not a fight with you")
	_check(SaveGame.blocked_reason(self) == "", "so you can save (%s)" % SaveGame.blocked_reason(self))
	var lowest := 1.0
	var since := 0.0
	while _raid.phase == PodRaid.Phase.ON and since < 180.0:
		await _pause(0.25)
		since += 0.25
		lowest = minf(lowest, guard.stats.health / guard.max_health)
	_check(_raid.phase == PodRaid.Phase.OVER, "he sees them all off (%.0f s, down to %.0f%% health)" % [since, lowest * 100.0])
	_check(guard.state != Thug.State.DOWN and lowest < 1.0, "it costs him, but he's standing")
	await _pause(12.0)
	_check(guard.global_position.distance_to(guard.home) < 1.0 and not guard.is_brawling(), "and goes back to his post")
	_check(relations.standing("kronos_kings") == before and not DialogueState.has_flag("pod_raid_helped"), "you get nothing for watching")


func _check_raid_helped() -> void:
	_clock.advance(6.0)
	_put(_watching())
	var kin: int = _player.inventory.count("imperial_kin")
	var standing: float = _player.relations.standing("kronos_kings")
	_toughen()
	_raid.start()
	var guard := _pods.guard
	await _until(func() -> bool: return guard.is_brawling(), "Dozer's at it")
	var out: Array = _raid._raiders.filter(func(r: PodRaider) -> bool: return r.visible)
	(out[0] as PodRaider).take_hit(8.0, _player, Vector3.FORWARD)
	var health := guard.stats.health
	guard.take_hit(8.0, _player, Vector3.FORWARD)
	guard.take_hit(8.0, _player, Vector3.FORWARD)
	_check(guard.stats.health == health and not guard.is_engaged(), "he forgives a clip or two")
	await _until(func() -> bool: return _raid.phase == PodRaid.Phase.OWED or _raid.phase == PodRaid.Phase.OVER, "the raiders go down", 200.0)
	if _raid.phase == PodRaid.Phase.OWED:
		var owed := _raid.save_state()
		_raid.phase = PodRaid.Phase.WAITING
		_raid.load_state(owed)
		_check(_raid.phase == PodRaid.Phase.OWED, "what he owes you is saved")
	_put(guard.home + _pods.global_basis * Vector3(1.0, 0.1, -2.0))
	await _until(func() -> bool: return _raid.phase == PodRaid.Phase.OVER, "Dozer pays up")
	_check(_player.inventory.count("imperial_kin") == kin + PodRaid.REWARD, "with Kin")
	_check(_player.relations.standing("kronos_kings") > standing and DialogueState.has_flag("pod_raid_helped"), "and remembers it")
	_check(_raid.save_state() == {"owed": false}, "tonight's is done, and that's saved")
	_clock.advance(8.0)
	await _pause(1.0)
	_put(FAR)
	_clock.advance(17.0)
	await _pause(1.0)
	_check(_raid.phase == PodRaid.Phase.WAITING and _raid._raiders.all(func(r: PodRaider) -> bool: return r.state != Thug.State.DOWN and not r.visible), "there'll be more tomorrow")


func _check_guard_gone() -> void:
	_clock.advance(6.0)
	_pods.guard.stats.damage(9999.0)
	_put(FAR)
	_toughen()
	_raid.start()
	await _pause(30.0)
	var raider := _raid._raiders[0]
	_check(raider.global_position.distance_to(raider.home) < 9.0 and not raider.is_brawling(), "with nobody on the door they hang about it")
	_put(raider.global_position + Vector3(0.0, 0.1, 2.0))
	await _pause(0.6)
	_check(raider.is_engaged(), "and you'll do instead")


func _check_guard_wronged() -> void:
	var guard := _pods.guard
	var before: float = _player.relations.standing("kronos_kings")
	_put(guard.home + _pods.global_basis * Vector3(0.0, 0.1, -1.4))
	guard.take_hit(5.0, _player, Vector3.FORWARD)
	_check(guard.is_engaged() and _player.relations.standing("kronos_kings") < before, "hit Dozer and he's after you, and the Kings mind")


## A mugger having a go at you outside the pods is Dozer's business.
func _check_bystander() -> void:
	var guard := _pods.guard
	_put(guard.home + _pods.global_basis * Vector3(1.0, 0.1, -3.0))
	_toughen()
	var mugger := StreetFighter.new(EventLines.MUGGER)
	mugger.position = guard.home + _pods.global_basis * Vector3(2.0, 0.05, -4.0)
	current_scene.add_child(mugger)
	await _pause(1.0)
	_check(not guard.is_brawling(), "he leaves people be who aren't doing anything")
	mugger.start_fight(_player)
	await _until(func() -> bool: return guard.is_brawling(), "he steps in")
	await _until(func() -> bool: return mugger.is_beaten(), "and the mugger's had enough")
	mugger.queue_free()
	await _pause(4.0)
	_check(not guard.is_brawling() and guard.state != Thug.State.DOWN, "he's calm again once the mugger's gone")


## Creep up behind a pair and they don't know it; stand up there and they do.
func _check_sneaking() -> void:
	_clock.advance(5.1)
	await _pause(47.0)
	_toughen()
	var boss := _prowlers._thugs.filter(func(t: NightThug) -> bool: return t.leader != null)[0].leader as NightThug
	var mate := boss.pack[1]
	for thug: NightThug in boss.pack:
		thug.patrol.clear()
	mate.leader = null
	await _pause(1.0)
	# Side by side, facing the same way, with you at their backs.
	mate.global_position = boss.global_position + boss._heading.cross(Vector3.UP) * 1.5
	mate._heading = boss._heading
	mate._model.snap_facing(boss._heading)
	boss._model.snap_facing(boss._heading)
	_player._crouch.toggle()
	_put(boss.global_position - boss._heading * 1.6)
	await _pause(1.5)
	_check(_player.is_crouching() and not boss.is_brawling() and not mate.is_brawling(), "you can creep up behind a pair")
	_player._crouch.stand()
	await _pause(0.4)
	_check(boss.is_engaged() and mate.is_engaged(), "stand up there and they're both on you")


## Curfew thugs, raiders and muggers all meet a guard, a perfect block and a roll.
func _check_blocking() -> void:
	_clock.advance(6.0)
	_player.stats.set_max_health(5000.0)
	var raider := _raid._raiders[0]
	raider.guard = null
	_raid.start()
	var mugger := StreetFighter.new(EventLines.HIGHWAYMAN)
	mugger.position = FAR + Vector3(6.0, 0.0, 0.0)
	current_scene.add_child(mugger)
	var night_thug := _prowlers._thugs[0]
	night_thug.process_mode = Node.PROCESS_MODE_INHERIT
	night_thug.show()
	await _pause(0.3)
	for foe: Node3D in [night_thug, raider, mugger]:
		foe.set_physics_process(false)
		var bare := await _blow(foe, "")
		var guarded := await _blow(foe, "block")
		_check(bare > 0.0 and guarded > 0.0 and guarded < bare * 0.5, "%s: %.1f bare, %.1f on your guard" % [foe.display_name, bare, guarded])
		var parried := await _blow(foe, "parry")
		var reeling: bool = foe.mood == Occupant.Mood.STAGGER if foe is Occupant else foe.state == Thug.State.STAGGER
		_check(parried <= 0.0 and reeling, "a perfect block costs nothing and staggers him")
		_check(await _blow(foe, "dodge") <= 0.0, "and you can roll under it")
		foe.global_position += Vector3(0.0, 0.0, -9.0)


## One jab from `foe`, a step in front of you; how much it hurt.
func _blow(foe: Node3D, answer: String) -> float:
	Input.action_release("block")
	_put(FAR)
	_player._model.snap_facing(Vector3.FORWARD)
	_player._pivot.rotation.y = 0.0
	foe.global_position = Vector3(FAR.x, 0.0, FAR.z - 1.1)
	if foe is Occupant:
		foe.mood = Occupant.Mood.FIGHT
	else:
		foe.state = Thug.State.FIGHT
	var fists: Fists = foe._fists
	fists.cancel()
	foe.stats.stamina = 100.0
	_player.stats.health = 4000.0
	_player.stats.stamina = 100.0
	if answer == "block":
		Input.action_press("block")
	await _pause(1.0)
	_put(FAR)
	_player.stats.health = 4000.0
	fists.punch(Vector3.BACK, "punch_jab")
	var impact := int(float(Fists.MOVES["punch_jab"]["impact"]) / Fists.PLAYBACK * 60.0)
	for i in maxi(impact - 5, 0):
		await physics_frame
	if answer == "parry":
		Input.action_press("block")
	elif answer == "dodge":
		_player._defence.dodge(Vector3.RIGHT, Vector3.FORWARD)
	for i in 14:
		await physics_frame
	Input.action_release("block")
	return 4000.0 - _player.stats.health


func _take_shots() -> void:
	for layer: String in ["QuestTracker", "Hud", "HiveClockDisplay", "KinCounter"]:
		current_scene.get_node(layer).visible = false
	var camera := Camera3D.new()
	camera.fov = 58.0
	current_scene.add_child(camera)
	RenderingServer.render_loop_enabled = false
	if _only != "raid":
		await _shoot_crew(camera)
	await _new_game()
	for layer: String in ["QuestTracker", "Hud", "HiveClockDisplay", "KinCounter"]:
		current_scene.get_node(layer).visible = false
	camera = Camera3D.new()
	camera.fov = 58.0
	current_scene.add_child(camera)
	_clock.advance(6.0)
	_put(_watching())
	_raid.start()
	await _until(func() -> bool: return _pods.guard.is_brawling(), "the raid")
	for i in 4:
		await _pause(2.2)
		await _shoot(camera, "pod-raid-%d" % (i + 1), _pods.guard.global_position, _pods.to_global(Vector3(2.6, 2.3, -7.0)))


func _shoot_crew(camera: Camera3D) -> void:
	_clock.advance(6.0)
	Engine.time_scale = 4.0
	await _pause(50.0)
	Engine.time_scale = 1.0
	var man := _prowlers._thugs.filter(func(t: NightThug) -> bool: return t.leader != null)[0] as NightThug
	_toughen()
	_put(man.leader.global_position + man.leader._heading * 3.0)
	await _until(func() -> bool: return man.is_engaged(), "they've seen you")
	await _pause(1.6)
	var middle := (man.global_position + man.leader.global_position + _player.global_position) / 3.0
	await _shoot(camera, "curfew-thugs", middle, Vector3(middle.x * 0.8, 2.2, middle.z * 0.8))


func _shoot(camera: Camera3D, label: String, at: Vector3, from: Vector3) -> void:
	camera.global_position = from
	camera.look_at(at + Vector3.UP * 1.1)
	camera.make_current()
	Engine.time_scale = 0.05
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [_shots, label], 0.88)
	RenderingServer.render_loop_enabled = false
	Engine.time_scale = 1.0
	print("  %s/%s.jpg" % [_shots, label])


# --- Helpers -------------------------------------------------------------------------

## Out on the north concourse, in sight of the pods and out of the way.
func _watching() -> Vector3:
	return _pods.to_global(Vector3(-9.0, 0.1, -9.0)) if absf(_pods.to_global(Vector3(-9.0, 0.0, -9.0)).x) < 27.0 else _pods.to_global(Vector3(9.0, 0.1, -9.0))


func _toughen() -> void:
	_player.stats.set_max_health(5000.0)
	_player.stats.health = 5000.0


func _put(at: Vector3) -> void:
	_player.global_position = Vector3(at.x, 0.1, at.z)
	_player.set("velocity", Vector3.ZERO)


func _pause(seconds: float) -> void:
	for i in roundi(seconds * 60.0 / Engine.time_scale):
		await physics_frame


func _until(done: Callable, what: String, limit := 60.0) -> void:
	var left := limit
	while left > 0.0:
		if done.call():
			_check(true, what)
			return
		await _pause(0.1)
		left -= 0.1
	_check(false, what)


func _check(ok: bool, what: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failed += 1


## Every kit's clothes come off a body one at a time, and leave the rest.
func _check_strip() -> void:
	var left_on := []
	for k in ThugLook.KITS.size():
		var man := NightThug.new()
		man.look = ThugLook.kitted(k)
		man.home = Vector3(0.0, -50.0, 0.0)
		man.position = man.home
		current_scene.add_child(man)
		for slot: String in man.look["wear"]:
			var part: String = man.look["wear"][slot][1]
			var shown := func() -> bool: return man._model.find_child(NpcOutfit.PREFIX + part, true, false) != null or man._model.find_child(part.to_pascal_case(), true, false) != null
			var was: bool = shown.call()
			man._body.equipment.clear_slot(slot)
			if not was or shown.call():
				left_on.append([k, slot])
		if man._model.find_children(NpcOutfit.PREFIX + NpcOutfit.BODY, "", true, false).size() != 1:
			left_on.append([k, "body"])
		man.free()
	_check(left_on.is_empty(), "a thug's clothes can be stripped off him, whichever he's in %s" % [left_on if left_on else ""])
