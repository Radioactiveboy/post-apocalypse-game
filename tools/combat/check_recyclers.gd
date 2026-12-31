extends SceneTree
## Checks the Recycler Crew in the real game scene: that they come for one
## body by day, let them build up during curfew and take the lot in one round,
## and don't have the PA go on about it. Exits with 1 if anything's wrong.
## With a real renderer and shots= it takes pictures of the round as well.
## Each part starts its own game, so they can be run side by side with only=.
##
##     godot --headless --fixed-fps 60 --path . --script res://tools/combat/check_recyclers.gd -- only=sweep
##     godot --path . --fixed-fps 30 --script res://tools/combat/check_recyclers.gd -- only=sweep shots=/tmp/shots

const PARTS: Array[String] = ["day", "holding", "sweep", "in_the_way", "gallery"]

var _failed := 0
var _only := ""
var _shots := ""
var _player: Node3D
var _crew: RecyclerCrew
var _clock: HiveClock
var _pa: PaSystem


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("only="):
			_only = arg.trim_prefix("only=")
		elif arg.begins_with("shots="):
			_shots = arg.trim_prefix("shots=")
			DirAccess.make_dir_recursive_absolute(_shots)
	_run.call_deferred()


func _run() -> void:
	for part in PARTS:
		if _only == "" or _only == part:
			print("- ", part)
			await _new_game()
			await call("_check_" + part)
	print("Recyclers: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _new_game() -> void:
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	current_scene.get_node("Megablock/AtriumEvents").set_process(false)
	current_scene.get_node("PodRaid").set_process(false)
	_player = current_scene.get_node("Player")
	_player.global_position = Vector3(0.0, 0.1, 20.0)
	_crew = current_scene.get_node("RecyclerCrew")
	_clock = HiveClock.find(self)
	_clock.set_process(false)
	_pa = get_first_node_in_group(PaSystem.GROUP)
	await _pause(0.5)


## One body by day: they come, they get right up to it, and they go.
func _check_day() -> void:
	var thug: Thug = current_scene.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is Thug and n.name == "Thug")[0]
	_kill(thug)
	await _pause(2.0)
	_check(_crew.stage == RecyclerCrew.Stage.IDLE, "nobody comes straight away")
	_age(thug, 46.0, true)
	await _pause(2.0)
	_check(_crew.stage == RecyclerCrew.Stage.ARRIVING, "called for, they come")
	_check(_pa._pending == "recyclers" or _pa._player.playing, "and the PA says so")
	await _round(1)
	_check(_crew._rest > 200.0, "then they rest")
	var other := _night_thugs()[0]
	_kill(other)
	_age(other, 200.0)
	await _pause(3.0)
	_check(_crew.stage == RecyclerCrew.Stage.IDLE, "even if there's another by then")
	_crew._rest = 0.0
	_pa._pending = ""
	await _pause(2.0)
	_check(_crew.stage != RecyclerCrew.Stage.IDLE and _pa._pending == "", "they come for him after, without the PA")


## At curfew a few bodies can wait; a lot can't, and nor can they all night.
func _check_holding() -> void:
	_clock.advance(5.5)
	var men := _night_thugs()
	for i in 2:
		_kill(men[i])
		_age(men[i], 60.0, true)
	await _pause(3.0)
	_check(_crew.stage == RecyclerCrew.Stage.IDLE, "two at curfew wait")
	_age(men[0], RecyclerCrew.RESPONSE_TIME + RecyclerCrew.CURFEW_HOLD + 1.0, true)
	await _pause(2.0)
	_check(_crew.stage != RecyclerCrew.Stage.IDLE, "but not all night")


## Bodies all over the ground floor, gone in one round.
func _check_sweep() -> void:
	_clock.advance(5.5)
	var men := _night_thugs()
	for man in men:
		_kill(man)
		_age(man, 60.0)
	_age(men[0], 60.0, true)
	await _pause(2.0)
	_check(_crew.stage != RecyclerCrew.Stage.IDLE, "five at curfew and they come at once")
	await _round(men.size())
	_check(get_nodes_in_group(Thug.BODY_GROUP).is_empty(), "nobody's left lying")


## Stand over one and they do the others first.
func _check_in_the_way() -> void:
	var men := _night_thugs()
	for i in 2:
		_kill(men[i])
		_age(men[i], 200.0)
	_player.stats.set_max_health(5000.0)
	_player.global_position = men[0].body_position() + Vector3(0.8, 0.1, 0.0)
	await _until(func() -> bool: return not men[1].is_in_group(Thug.BODY_GROUP), "they see to the one you're not standing over", 200.0)
	_check(men[0].is_in_group(Thug.BODY_GROUP), "before the one you are")
	await _until(func() -> bool: return _crew.stage == RecyclerCrew.Stage.WAITING, "then wait for you", 200.0)
	_player.global_position = Vector3(0.0, 0.1, 20.0)
	await _until(func() -> bool: return not men[0].is_in_group(Thug.BODY_GROUP), "and take him once you've moved", 60.0)


## Up on the Kings' gallery the cart can't go.
func _check_gallery() -> void:
	var king: Thug = current_scene.find_children("KingsEnforcer1", "", true, false)[0]
	_kill(king)
	_age(king, 200.0)
	_player.global_position = king.global_position + Vector3(0.0, 0.1, 3.0)
	await _pause(2.0)
	_check(king.is_in_group(Thug.BODY_GROUP), "he doesn't vanish in front of you")
	_player.global_position = Vector3(20.0, 0.1, 20.0)
	await _pause(2.0)
	_check(not king.is_in_group(Thug.BODY_GROUP) and _crew.stage == RecyclerCrew.Stage.IDLE, "he's gone when you're not about")


# --- Helpers -------------------------------------------------------------------------

## Follows a round to its end: each body has to be bagged from beside it.
func _round(expected: int) -> void:
	var trips := 0
	var farthest := 0.0
	var seconds := 0.0
	var was := _crew.stage
	var pictures := 0
	var on_the_move := 0.0
	while _crew.stage != RecyclerCrew.Stage.IDLE and seconds < 900.0:
		await physics_frame
		seconds += 1.0 / Engine.physics_ticks_per_second
		if _crew.stage == RecyclerCrew.Stage.BAGGING and was != RecyclerCrew.Stage.BAGGING:
			trips += 1
			for npc in _crew._crew:
				farthest = maxf(farthest, RecyclerCrew._flat(npc.global_position - _crew._body_position()).length())
			print("  %.0f s: bagging %s" % [seconds, _crew._body.name])
		was = _crew.stage
		on_the_move = on_the_move + 1.0 / Engine.physics_ticks_per_second if _crew._cart_follow else 0.0
		if _shots != "" and _crew._loaded > pictures and on_the_move > 1.5:
			pictures = _crew._loaded
			await _shoot("cart-with-%d" % pictures)
	_check(trips == expected and _crew._loaded == expected, "%d bagged in one round (%d, %.0f s)" % [expected, _crew._loaded, seconds])
	_check(farthest < 2.5, "from right beside them (%.1f m)" % farthest)


func _shoot(label: String) -> void:
	var camera := Camera3D.new()
	camera.fov = 50.0
	current_scene.add_child(camera)
	var at := _crew._cart.global_position
	camera.global_position = at + _crew._cart_dir * 3.0 + _crew._cart_dir.cross(Vector3.UP) * 2.2 + Vector3.UP * 1.7
	camera.look_at(at + Vector3.UP * 0.8)
	camera.make_current()
	for i in 4:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [_shots, label], 0.9)
	camera.queue_free()


func _night_thugs() -> Array[NightThug]:
	var men: Array[NightThug] = []
	men.assign(current_scene.get_node("NightProwlers")._thugs)
	return men


## Out on his beat, and dead on it.
func _kill(man: Thug) -> void:
	man.process_mode = Node.PROCESS_MODE_INHERIT
	man.show()
	man.stats.damage(9999.0)


## Makes out he's been lying there `seconds`, and somebody's sent for them.
func _age(man: Thug, seconds: float, called := false) -> void:
	var at := Time.get_ticks_msec() - int(seconds * 1000.0)
	man.set_meta("died_at", at)
	if called:
		man.set_meta("recyclers_called_at", at)


func _pause(seconds: float) -> void:
	for i in roundi(seconds * Engine.physics_ticks_per_second):
		await physics_frame


func _until(done: Callable, what: String, limit: float) -> void:
	var left := limit
	while left > 0.0 and not done.call():
		await _pause(0.1)
		left -= 0.1
	_check(left > 0.0, what)


func _check(ok: bool, what: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failed += 1
