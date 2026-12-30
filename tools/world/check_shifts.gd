extends SceneTree
## Checks the shop guards' shifts (GuardRota) in the real game scene: that the
## one on the door is relieved, that both get where they're going on foot, and
## that nothing's upset by sleeping, saving, fighting or somebody dying. Exits
## with 1 if anything's wrong.
##
##     godot --headless --fixed-fps 60 --path . --script res://tools/world/check_shifts.gd
##     ... -- only=pods,companies     (some of PARTS, which don't depend on each other)

const PARTS: Array[String] = ["pods", "companies", "tengoku", "hours", "gate", "rush", "killed", "saved", "resting", "fight"]
const FAR := Vector3(0.0, 0.1, 20.0)
const SLOT := "slot_5"

var _failed := 0
var _only: PackedStringArray = []
var _player: Node3D
var _clock: HiveClock
var _pods: SleepPods


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("only="):
			_only = arg.trim_prefix("only=").split(",")
	_run.call_deferred()


func _run() -> void:
	for part in PARTS:
		if _only.is_empty() or part in _only:
			print("- ", part)
			SaveGame.prepare_new()
			await _start()
			await call("_check_" + part)
	print("Shifts: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _start() -> void:
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	current_scene.get_node("Megablock/AtriumEvents").set_process(false)
	(current_scene.get_node("PodRaid") as PodRaid).set("_hour", 99.0)
	_player = current_scene.get_node("Player")
	_player.stats.set_max_health(5000.0)
	_clock = HiveClock.find(self)
	_clock.set_process(false)
	_pods = SleepPods.find(self)
	_put(FAR)
	await _pause(0.6)


## The Kings' three, by foot from the pods to Floor 2 and the other way.
func _check_pods() -> void:
	var rota := _pods.rota
	_check(rota.way_home.size() > 10, "there's a way from the pods to the Kings' floor (%d points)" % rota.way_home.size())
	var tired := _pods.guard
	_check(tired.display_name == "Gantry" and rota.members.filter(func(m: Node3D) -> bool: return m.visible).size() == 1, "Gantry's on in the afternoon, and nobody else is about")
	_check(rota.tiredness() > GuardRota.TIRED, "he's been at it a while")
	_check(tired._model._clips["idle"].ends_with("Idle_Weary"), "and it shows")
	_player.global_position = rota.post + rota.facing * 3.0 + Vector3.UP * 0.1
	_check(rota.coming == -1, "nobody comes early")
	await _hours(2.1)
	await _pause(0.6)
	_check(rota.coming >= 0 and rota.members[rota.coming].display_name == "Dozer", "at seven Dozer sets off")
	_check(_pods.guard == tired and not tired.is_on_the_way(), "Gantry waits for him")
	var dozer := rota.members[0] as PodGuard
	_check(dozer.global_position.y > KingsStair.TOP_Y - 0.5, "from up on Floor 2")
	var took := await _until(func() -> bool: return rota.on == 0, "Dozer takes over", 200.0)
	print("       (%.0f s on the way)" % took)
	_check(_pods.guard == dozer, "the shop knows who's on")
	await _until(func() -> bool: return not rota._stepping_up, "he's on his post", 12.0)
	_check(dozer.global_position.distance_to(rota.post) < 0.3 and dozer.nameplate_detail == "Minding the pods", "right on it, and minding the pods")
	_check(tired.is_on_the_way() and tired.nameplate_detail.begins_with("Off shift"), "Gantry's off home")
	_check(not dozer._tired, "Dozer's fresh")
	var highest := [0.0]
	took = await _until(func() -> bool:
		highest[0] = maxf(highest[0], tired.global_position.y)
		return rota.going == -1, "Gantry gets home", 200.0)
	print("       (%.0f s on the way)" % took)
	_check(highest[0] > KingsStair.TOP_Y - 0.5 and not tired.visible, "all the way up to Floor 2, and he's gone")
	_check(tired.dialogue_id == "pod_guard_gantry" and dozer.dialogue_id == "pod_guard", "everyone's got his own words back")
	var stair := current_scene.get_node("Megablock/KingsStair") as KingsStair
	await _pause(2.0)
	_check(not stair.is_open() and stair._ajar <= 0.0 and stair._keep_out.disabled, "and the gate's shut behind him")


## The pachinko parlour's two, who live where the pods' three do.
func _check_tengoku() -> void:
	var parlour := TengokuParlour.find(self)
	var rota := parlour.get_node("TengokuRota") as GuardRota
	var bench := rota.members[0] as TengokuMinder
	var shim := rota.members[1] as TengokuMinder
	_check(parlour.minder == bench and bench.visible and not shim.visible, "Bench has the step in the afternoon")
	_check(rota.way_home.size() > 10, "there's a way to the Kings' floor (%d points)" % rota.way_home.size())
	rota._due = true
	rota.hours[1] = 16.9
	await _pause(0.6)
	_check(rota.coming == 1, "Shim sets off")
	var took := await _until(func() -> bool: return rota.on == 1 and not rota._stepping_up, "Shim takes over", 200.0)
	_check(parlour.minder == shim and shim.global_position.distance_to(rota.post) < 0.3, "right on the step, and the parlour knows it (%.0f s)" % took)
	await _until(func() -> bool: return rota.going == -1, "Bench gets home", 200.0)
	shim.stats.damage(9999.0)
	await _pause(0.6)
	_check(shim.is_lost() and not DialogueState.has_flag(TengokuMinder.DEAD_FLAG), "Shim killed, Banri doesn't think it's Bench")


## Wesland's, Dagbore's, RuneTech's and Morami's, all at once.
func _check_companies() -> void:
	var rotas: Array[GuardRota] = []
	for node in get_nodes_in_group(SaveGame.GROUP):
		if node is GuardRota and (node as GuardRota).id in GuardCast.COMPANIES:
			rotas.append(node)
	_check(rotas.size() == 4, "four companies post guards by turns")
	var was := {}
	for rota in rotas:
		was[rota] = rota.on
		_check(rota.on >= 0 and rota.members[rota.on].global_position.distance_to(rota.post) < 0.1 and not rota.members[1 - rota.on].visible, "%s: one on the door, one off" % rota.id)
		# Everybody's shift's over together.
		rota._due = true
		rota.hours[1 - rota.on] = 16.9
		rota.hours[rota.on] = 4.0
	await _pause(0.6)
	_check(rotas.all(func(r: GuardRota) -> bool: return r.coming == 1 - was[r]), "all four reliefs set off")
	await _until(func() -> bool: return rotas.all(func(r: GuardRota) -> bool: return r.on == 1 - was[r]), "all four take over", 120.0)
	await _until(func() -> bool: return rotas.all(func(r: GuardRota) -> bool: return not r.is_changing()), "and all four are off home", 120.0)
	for rota in rotas:
		var man := rota.members[rota.on] as SecurityOfficer
		_check(man.global_position.distance_to(rota.post) < 0.1 and man.anchored and not man.is_fighting() and (-man.model.global_basis.z).dot(rota.facing) > 0.95, "%s: stood on the post, facing out" % rota.id)
		_check(not rota.members[was[rota]].visible, "%s: the other one's gone" % rota.id)
	var talker := rotas[0].members[rotas[0].on]
	talker.emit_signal("talk_started")
	_check(DialogueState.words.get("relief", "") == rotas[0].members[was[rotas[0]]].display_name, "they'll tell you who's next")
	# Morami's goes in for the night, whichever it is.
	var morami: Node = rotas.filter(func(r: GuardRota) -> bool: return r.id == "morami")[0].get_parent()
	_clock.advance(5.2)
	await _until(func() -> bool: return morami.to_local(morami._guard.global_position).z > 2.0 and not morami._guard.is_marching(), "Morami's goes inside at curfew", 40.0)
	await _pause(4.0)
	_check(morami.to_local(morami._guard.global_position).z > 2.0, "and stays there")


## Whoever ought to be there is, whatever the clock does.
func _check_hours() -> void:
	var rota := _pods.rota
	for entry: Array in [[20.0, "Dozer"], [2.5, "Dozer"], [4.0, "Rivet"], [12.0, "Gantry"], [18.9, "Gantry"], [23.0, "Dozer"]]:
		_clock.advance(fposmod(entry[0] - _clock.hour, 24.0))
		await _pause(0.6)
		_check(_pods.guard.display_name == entry[1] and _pods.guard.visible and not rota.is_changing(), "%s at %s, with no walking about" % [entry[1], HiveClock.format(entry[0])])
	_check(rota.members.filter(func(m: Node3D) -> bool: return m.visible).size() == 1, "one at a time")
	_check(get_nodes_in_group("sleep_pod_guard").size() == 1, "and only he'll join a fight")


## It opens for them and not for you.
func _check_gate() -> void:
	var stair := current_scene.get_node("Megablock/KingsStair") as KingsStair
	var man := _pods.rota.members[0] as PodGuard
	man.turn_out(stair.to_global(Vector3(0.0, KingsStair.FLOOR_Y, 18.9)))
	man.set_off(stair.way_up(), "")
	await _until(func() -> bool: return stair._ajar > 0.95, "the gate opens for a King", 15.0)
	_player.global_position = stair.to_global(Vector3(0.0, KingsStair.FLOOR_Y + 0.1, 19.6))
	var inward := stair.global_basis * Vector3.BACK
	for i in 40:
		_player.velocity = inward * 5.0
		_player.move_and_slide()
		await physics_frame
	_check(stair.to_local(_player.global_position).z < KingsStair.GATE_Z, "and you can't slip in after him")
	await _until(func() -> bool: return not man.is_on_the_way(), "he's up the stair", 40.0)
	_check(not stair.is_open(), "it still wants paying")
	stair.open_gate()
	await _pause(2.5)
	for i in 60:
		_player.velocity = inward * 5.0
		_player.move_and_slide()
		await physics_frame
	_check(stair.to_local(_player.global_position).z > KingsStair.GATE_Z + 0.5, "paid, you can go in")


## Every way of getting in behind one of them without paying: running, jumping
## and rolling at the gate while it opens, while he's stood talking inside it
## and while it shuts, from the middle and both sides.
func _check_rush() -> void:
	var stair := current_scene.get_node("Megablock/KingsStair") as KingsStair
	var man := _pods.rota.members[0] as PodGuard
	_pods.rota.set_process(false)
	var way: Array[Vector3] = [stair.to_global(Vector3(0.0, KingsStair.FLOOR_Y, KingsStair.GATE_Z + 1.5)), stair.to_global(Vector3(0.0, KingsStair.FLOOR_Y, KingsStair.GATE_Z + 5.0))]
	var pivot := _player.get("_pivot") as Node3D
	var inward := stair.global_basis * Vector3.BACK
	for x: float in [-1.1, 0.0, 1.1]:
		man.turn_out(stair.to_global(Vector3(0.0, KingsStair.FLOOR_Y, KingsStair.GATE_Z - 0.8)))
		man.set_off(way, "")
		var start := stair.to_global(Vector3(x, KingsStair.FLOOR_Y + 0.1, KingsStair.GATE_Z - 1.9))
		_put(start)
		pivot.global_rotation.y = atan2(-inward.x, -inward.z)
		Input.action_press("move_forward")
		Input.action_press("sprint")
		var furthest := [-INF, 0.0, 0]
		for i in 60 * 12:
			_player.stats.stamina = 100.0
			man.in_conversation = i > 60 * 2 and i < 60 * 6
			if i % 50 == 0:
				Input.action_press("dodge" if i % 100 == 0 else "jump")
			elif i % 50 == 5:
				Input.action_release("dodge")
				Input.action_release("jump")
			if i % 180 == 170:
				_put(start)
			await physics_frame
			furthest[0] = maxf(furthest[0], stair.to_local(_player.global_position).z)
			furthest[1] = maxf(furthest[1], stair._ajar)
			if stair._ajar >= 1.0:
				furthest[2] += 1
		for action: String in ["move_forward", "sprint", "dodge", "jump"]:
			Input.action_release(action)
		_check(furthest[1] >= 1.0 and furthest[2] > 180, "from %.1f: it was wide open for %.1f s" % [x, furthest[2] / 60.0])
		_check(furthest[0] > KingsStair.GATE_Z - 0.8 and furthest[0] < KingsStair.GATE_Z, "you got to %.2f m short of it and no further" % (KingsStair.GATE_Z - furthest[0]))
		_check(stair._ajar <= 0.0 and not stair.is_open(), "and it's shut behind him, still wanting paying")
	# Killed in the gateway, he doesn't prop it open.
	_put(FAR)
	man.turn_out(stair.to_global(Vector3(0.0, KingsStair.FLOOR_Y, KingsStair.GATE_Z - 0.8)))
	man.set_off(way, "")
	await _until(func() -> bool: return stair._ajar >= 1.0, "it opens again", 10.0)
	man.stats.damage(9999.0)
	await _until(func() -> bool: return stair._ajar <= 0.0, "kill him in the gateway and it shuts", 6.0)


func _check_killed() -> void:
	var rota := _pods.rota
	_pods.guard.stats.damage(9999.0)
	await _pause(0.6)
	_check(rota.on == -1 and rota._vacant, "kill the one on the door and there's nobody on it")
	await _hours(1.5)
	await _pause(0.6)
	_check(rota.on == -1 and not rota.is_changing(), "till the next is due")
	await _hours(0.6)
	await _until(func() -> bool: return rota.on == 0 and not rota.is_changing(), "Dozer comes at seven all the same", 200.0)
	_clock.advance(17.0)
	await _pause(0.6)
	_check(_pods.guard.display_name == "Rivet", "with Gantry dead, Rivet stands his turn too")
	for man in rota.members:
		man.stats.damage(9999.0)
	_clock.advance(9.0)
	await _pause(0.6)
	_check(rota.on == -1, "with all three dead there's nobody")


func _check_saved() -> void:
	var rota := _pods.rota
	await _hours(2.1)
	await _pause(8.0)
	_check(rota.coming == 0, "somebody's on his way")
	_check(SaveGame.save(self, SLOT) == "", "you can save")
	SaveGame.prepare(SLOT)
	await _start()
	_check(_pods.guard.display_name == "Dozer" and not _pods.rota.is_changing(), "loaded, he's there")
	_pods.guard.stats.damage(9999.0)
	await _pause(0.6)
	SaveGame.save(self, SLOT)
	SaveGame.prepare(SLOT)
	await _start()
	_check(_pods.rota.on == -1 and _pods.rota.members[0].is_lost(), "killed and saved, the post's still empty")
	_clock.advance(8.0)
	await _pause(0.6)
	_check(_pods.guard.display_name == "Rivet", "Rivet comes on at three")
	_clock.advance(16.0)
	await _pause(0.6)
	_check(_pods.guard.display_name == "Gantry", "and Gantry stands Dozer's turn")
	SaveGame.save(self, SLOT)
	SaveGame.prepare(SLOT)
	await _start()
	_check(_pods.guard.display_name == "Gantry" and _pods.guard.visible, "which is saved too")
	SaveGame.delete(SLOT)


## The other two are sat down up on Floor 2.
func _check_resting() -> void:
	var loader := current_scene.get_node("AreaLoader") as AreaLoader
	loader.travel(FloorTwo.AREA)
	await _until(func() -> bool: return loader.current == FloorTwo.AREA and not loader.is_busy(), "up to Floor 2", 30.0)
	var crew := KingsCrew.find(self)
	var resting := crew.people.filter(func(p: Npc) -> bool: return p.dialogue_id == "pod_guard_resting").map(func(p: Npc) -> String: return p.display_name)
	resting.sort()
	var tengoku := crew.people.filter(func(p: Npc) -> bool: return p.dialogue_id == "pachinko_minder_resting")
	_check(tengoku.size() == 1 and tengoku[0].display_name == "Shim", "so has Tengoku's Shim")
	_check(resting == ["Dozer", "Rivet"], "Dozer and Rivet have their feet up %s" % [resting])


## Start on somebody on his way home and he finishes that first.
func _check_fight() -> void:
	var rota := _pods.rota
	rota._due = true
	rota.hours[0] = 16.9
	await _pause(0.6)
	var man := rota.members[0] as PodGuard
	await _pause(12.0)
	_player.global_position = man.global_position + Vector3(0.6, 0.1, 1.2)
	man.take_hit(5.0, _player, Vector3.FORWARD)
	_check(man.is_engaged() and rota.coming == 0, "hit him on the stair and he's after you")
	await _pause(4.0)
	_put(FAR)
	_player.global_position = Vector3(0.0, 0.1, 39.0)
	await _until(func() -> bool: return rota.on == 0 and not rota.is_changing(), "he gives up and gets to work", 300.0)


# --- Helpers -------------------------------------------------------------------------

## The clock going on in steps nobody would call a jump.
func _hours(hours: float) -> void:
	while hours > 0.0:
		_clock.advance(minf(hours, 0.2))
		hours -= 0.2
		await _pause(0.3)


func _put(at: Vector3) -> void:
	_player.global_position = at
	_player.set("velocity", Vector3.ZERO)


func _pause(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		await physics_frame


func _until(done: Callable, what: String, limit := 60.0) -> float:
	var waited := 0.0
	while waited < limit:
		if done.call():
			_check(true, what)
			return waited
		await _pause(0.1)
		waited += 0.1
	_check(false, what)
	return waited


func _check(ok: bool, what: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failed += 1
