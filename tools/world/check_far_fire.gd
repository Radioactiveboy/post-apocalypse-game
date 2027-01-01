extends SceneTree
## Checks the war on Floor 3 as it's seen from everywhere else (FarFire), and
## the boards that keep it off Floors 1 and 2 (KingsBoards): there are tracers
## in plain view from every floor up to 6, they stop for a lull, and for good when the war does, they're put
## away while you're up there yourself, and a shot down from Floor 3 at
## somebody on 1 or 2 hits wood. Exits with 1 if anything's wrong:
##
##     godot --headless --path . --script res://tools/world/check_far_fire.gd --fixed-fps 60

## [floor, where somebody's eyes are]. At the looking holes on 1 and 2; 5 and
## 6 aren't built yet, so those are where their railings will be.
const EYES: Array = [
	["the ground", Vector3(8.0, 1.7, 10.0)], ["the ground, by the stall", Vector3(-12.0, 1.7, -6.0)],
	["Floor 1", Vector3(-7.5, 12.45, 18.6)], ["Floor 2", Vector3(-4.5, 16.5, 18.6)],
	["Floor 4", Vector3(-3.0, 24.5, -18.4)], ["Floor 5", Vector3(-12.0, 28.5, -18.4)], ["Floor 6", Vector3(18.4, 32.5, 3.0)],
]
## The share of shots at people behind the boards that have to stop in them. The
## rest are at heads in front of a looking slot, which is what it says on the wall.
const STOPPED := 0.87

var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	for i in 5:
		await physics_frame
	var fronts := current_scene.find_child("FloorThreeFronts", true, false) as FloorThreeFronts
	await _check_boards()
	await _check_seen(fronts.fire)
	await _check_rounds(fronts.fire)
	await _check_put_away(fronts)
	print("Far fire: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


## From each side's railing on three, at people all along the two galleries.
func _check_boards() -> void:
	var space := (current_scene as Node3D).get_world_3d().direct_space_state
	for level in 2:
		var shots := 0
		var stopped := 0
		for side in 4:
			var theirs := Megablock.side_frame(side)
			for k in 40:
				var who := theirs * Vector3(-17.0 + k * 0.87, FirstFloor.FLOOR_Y + level * Megablock.FLOOR_HEIGHT + [0.7, 1.3, 1.65][k % 3], 18.9)
				for other: int in [1, 2, 3]:
					var from := Megablock.side_frame(side + other) * Vector3(-12.0 + (k * 7) % 24, ThirdFloor.FLOOR_Y + 1.42, 17.9)
					var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, who, 1))
					shots += 1
					if not hit.is_empty() and (hit["collider"] as Node).get_parent().get_parent() is KingsBoards:
						stopped += 1
		_check(stopped >= shots * STOPPED, "the boards on Floor %d stop %d shots in %d" % [level + 1, stopped, shots])


func _check_seen(fire: FarFire) -> void:
	var space := fire.get_world_3d().direct_space_state
	var seen := {}
	fire.open_fire()
	for k in 720:
		await physics_frame
		if fire.phase != FarFire.Phase.FIREFIGHT:
			fire.open_fire()
		for tracer in fire._tracers:
			if not tracer.visible:
				continue
			for entry: Array in EYES:
				if not seen.get(entry[0], {}).has(tracer) and space.intersect_ray(PhysicsRayQueryParameters3D.create(entry[1], tracer.global_position, 1)).is_empty():
					seen.get_or_add(entry[0], {})[tracer] = true
	for entry: Array in EYES:
		_check(seen.get(entry[0], {}).size() >= 8, "from %s you can see it (%d tracers)" % [entry[0], seen.get(entry[0], {}).size()])
	# One burst in three or so of the Boyz' goes down at the boards.
	for k in 1200:
		if fire._holes.any(func(hole: Node3D) -> bool: return hole.visible):
			break
		if fire.phase != FarFire.Phase.FIREFIGHT:
			fire.open_fire()
		await physics_frame
	_check(fire._holes.any(func(hole: Node3D) -> bool: return hole.visible), "some of it goes into the boards")


func _check_rounds(fire: FarFire) -> void:
	fire.hold_fire()
	var before := fire.fired
	for k in 120:
		await physics_frame
	_check(fire.fired == before and not fire._tracers.any(func(one: Node3D) -> bool: return one.visible), "it stops for a lull")
	fire._left = 0.05
	for k in 240:
		await physics_frame
	_check(fire.fired > before, "and starts again")
	DialogueState.set_flag(WarCrew.WAR_OVER)
	await physics_frame
	before = fire.fired
	fire._left = 0.05
	for k in 240:
		await physics_frame
	_check(fire.fired == before and not fire._smoke.any(func(one: CPUParticles3D) -> bool: return one.emitting), "and stops for good when the war's over")
	DialogueState.clear_flag(WarCrew.WAR_OVER)


func _check_put_away(fronts: FloorThreeFronts) -> void:
	var loader := current_scene.get_node("AreaLoader") as AreaLoader
	for stop: Array in [[FloorThree.AREA, false], [FloorFour.AREA, true]]:
		loader.travel(stop[0])
		while loader.is_busy():
			await process_frame
		fronts.fire.open_fire()
		var before := fronts.fire.fired
		for k in 90:
			await physics_frame
		_check((fronts.fire.fired > before) == stop[1], "on %s it's %s" % [stop[0], "going on below" if stop[1] else "left to the real one"])


func _check(ok: bool, what: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failed += 1
