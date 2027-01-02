extends SceneTree
## Checks Floor 4 (FloorFour) in the real game scene: getting up there from
## Floor 3 and back, everyone's standing on a floor with room round them, the
## nothing in a room goes through a wall, a roof or a doorway, the
## night shift can get to all their jobs and not to the Boyz, what they hear
## and what they don't, the whole of "Night shift" from Nan Tallow and back,
## and what's remembered. Exits with 1 if anything's wrong. With a real
## renderer it can save pictures too:
##
##     godot --headless --path . --script res://tools/world/check_floor_four.gd --fixed-fps 60
##     godot --path . --script res://tools/world/check_floor_four.gd --fixed-fps 60 -- shots=/tmp/f4-shots
##     (and again with --rendering-method gl_compatibility)
##
## "only=" picks parts, or the shots whose names start with them, by comma.
## "lit" on a shot has the switchroom on, "torch" the flashlight.

const N := "north"
const E := "east"
const S := "south"
const W := "west"
const SHOTS: Array = [
	["00-arrival", W, Vector3(-10.1, 1.8, 23.6), Vector3(-10.0, 1.3, 18.0), ""],
	["01-gallery", W, Vector3(-17.0, 1.9, 20.6), Vector3(-4.0, 1.2, 19.2), ""],
	["02-mess", N, Vector3(-2.8, 1.9, 22.4), Vector3(2.0, 0.9, 31.0), ""],
	["03-lifts", N, Vector3(2.6, 1.9, 35.4), Vector3(-1.0, 1.3, 44.4), ""],
	["04-bunks", N, Vector3(-4.6, 2.0, 27.4), Vector3(-10.6, 0.7, 24.4), ""],
	["04-bunks-back", N, Vector3(-11.8, 2.0, 22.4), Vector3(-5.0, 0.6, 33.0), ""],
	["05-wash", N, Vector3(-4.4, 1.9, 36.6), Vector3(-10.6, 1.0, 40.0), ""],
	["06-jakobs", N, Vector3(8.8, 1.9, 27.6), Vector3(6.6, 0.7, 22.4), ""],
	["07-little-ones", N, Vector3(13.4, 1.9, 27.8), Vector3(13.2, 0.3, 22.4), ""],
	["08-tallow", N, Vector3(17.2, 1.8, 27.6), Vector3(20.8, 0.9, 25.6), ""],
	["08b-nan", N, Vector3(19.2, 1.65, 29.0), Vector3(20.1, 1.25, 27.2), ""],
	["09-control", N, Vector3(5.4, 1.9, 31.2), Vector3(12.0, 1.0, 35.8), ""],
	["10-heat", N, Vector3(15.6, 2.2, 31.6), Vector3(25.0, 1.6, 40.0), ""],
	["11-hatch", N, Vector3(19.4, 1.8, 42.4), Vector3(15.6, 1.1, 45.6), ""],
	["12-weld", N, Vector3(-8.6, 1.8, 19.4), Vector3(-13.6, 1.5, 19.8), ""],
	["20-run", N, Vector3(11.0, 1.6, 49.4), Vector3(-20.0, 1.2, 49.4), "torch"],
	["21-niche", N, Vector3(-0.3, 1.7, 50.5), Vector3(-2.0, 0.5, 54.0), "torch"],
	["22-light-dark", N, Vector3(-20.0, 1.6, 45.8), Vector3(-33.0, 1.1, 47.0), "torch"],
	["23-light-lit", N, Vector3(-19.4, 2.2, 45.8), Vector3(-33.0, 1.0, 44.0), "lit"],
	["24-fuse", N, Vector3(-16.4, 1.7, 22.6), Vector3(-24.4, 1.2, 26.0), "torch"],
	["30-gallery-east", E, Vector3(16.0, 1.7, 19.6), Vector3(0.0, 1.1, 19.9), "torch"],
	["31-air", E, Vector3(1.0, 1.8, 28.0), Vector3(6.0, 2.6, 44.0), "torch"],
	["32-fan", E, Vector3(2.4, 1.8, 39.0), Vector3(6.0, 2.8, 44.0), "air"],
	["00b-stair-head", W, Vector3(-9.6, 1.7, 20.0), Vector3(-10.3, 1.2, 25.0), ""],
	["33-stair", E, Vector3(-13.1, 1.7, 21.9), Vector3(-14.2, 1.9, 29.6), "torch"],
	["33b-stair-half", E, Vector3(-14.8, 3.7, 30.8), Vector3(-11.6, 4.4, 24.0), "air"],
	["33c-stair-door", E, Vector3(-13.8, 5.8, 26.6), Vector3(-11.6, 5.1, 21.6), "air"],
	["40-rows", S, Vector3(17.6, 1.6, 28.9), Vector3(-4.0, 1.0, 28.9), "torch"],
	["41-beds", S, Vector3(8.8, 1.7, 26.6), Vector3(4.4, 0.6, 22.6), "torch"],
	["42-dorm", S, Vector3(11.6, 1.7, 31.2), Vector3(11.0, 0.5, 37.4), "torch"],
	["42b-sleeper", S, Vector3(9.6, 1.5, 34.9), Vector3(10.7, 0.5, 37.2), "torch"],
	["43-foreman", S, Vector3(0.9, 1.6, 31.4), Vector3(1.8, 1.0, 35.4), "torch seat"],
	["44-fall", S, Vector3(12.0, 1.7, 19.6), Vector3(5.0, 1.2, 19.6), "torch"],
	["45-school", S, Vector3(-6.4, 1.7, 29.4), Vector3(-13.6, 0.7, 24.6), "torch"],
	["46-wick", S, Vector3(-9.4, 1.8, 31.4), Vector3(-14.0, 0.9, 35.6), ""],
	["50-bridge", W, Vector3(7.6, 1.8, 19.4), Vector3(7.6, 0.8, 0.0), "torch"],
	["51-homes", W, Vector3(2.0, 1.7, 22.4), Vector3(5.6, 0.7, 27.0), "torch"],
	["52-water", W, Vector3(14.0, 1.8, 24.4), Vector3(15.0, 1.3, 38.0), "torch"],
	["53-weld-door", W, Vector3(-0.4, 1.7, 20.2), Vector3(-5.0, 1.1, 20.0), "torch"],
]

var _shots := ""
var _only := ""
var _failed := 0
var _player: CharacterBody3D
var _floor: FloorFour
var _watch: NightWatch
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
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	_player = current_scene.get_node("Player")
	_player.message.connect(func(text: String) -> void: _said.append(text))
	await _frames(5)
	if _shots != "":
		RenderingServer.render_loop_enabled = false
		await _go_up()
		await _take_shots()
		quit(0)
		return
	if _wants("stair"):
		print("- stair")
		await _check_stair()
	await _go_up()
	for part: Array in [["place", _check_place], ["climb", _check_climb], ["fit", _check_fit], ["ears", _check_ears], ["quest", _check_quest], ["doors", _check_doors], ["talk", _check_talk], ["people", _check_people], ["day", _check_day.bind([17.0, 20.6, 23.2])], ["night", _check_day.bind([6.6, 8.1, 13.2])], ["thanks", _check_thanks], ["memory", _check_memory]]:
		if _wants(part[0]):
			print("- ", part[0])
			await part[1].call()
	print("Floor 4: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _wants(part: String) -> bool:
	return _only == "" or part in _only.split(",")


func _loader() -> AreaLoader:
	return current_scene.get_node("AreaLoader") as AreaLoader


func _go(area: String) -> void:
	root.disable_3d = true
	_loader().travel(area)
	while _loader().is_busy():
		await process_frame
	root.disable_3d = false
	await _physics(5)


func _go_up() -> void:
	var started := Time.get_ticks_msec()
	await _go(FloorFour.AREA)
	_floor = _loader().interior() as FloorFour
	_watch = _floor.watch
	print("  (up in %.1f s)" % ((Time.get_ticks_msec() - started) / 1000.0))


func _leave() -> void:
	_loader().leave()
	while _loader().is_busy():
		await process_frame
	await _frames(3)


## Along `way` (points in the stair's frame) on foot.
func _walk(stair: BlockStair, way: Array[Vector3]) -> void:
	_player.set_physics_process(false)
	for spot: Vector3 in way:
		for k in 400:
			if not is_instance_valid(stair):
				break
			var left := stair.to_global(spot) - _player.global_position
			left.y = 0.0
			if left.length() < 0.15:
				break
			_player.velocity = left.normalized() * 2.5 + Vector3.DOWN * (0.5 if _player.is_on_floor() else 4.0)
			_player.move_and_slide()
			await physics_frame
	_player.set_physics_process(true)
	await _physics(10)


## Up to the doors to Floor 5, and back.
func _check_climb() -> void:
	_toughen()
	var stair: BlockStair = _floor.east.stair
	var way := stair.way_up()
	_stand(stair.to_global(way[0] + Vector3.UP * 0.05))
	await _walk(stair, way)
	_check(_player.global_position.distance_to(stair.to_global(stair.top())) < 0.4, "you can walk up to the doors to five (%s)" % stair.to_local(_player.global_position).snappedf(0.1))
	var spot := _floor.east.find_child("TopDoor", true, false)
	(_player.get_node("Model") as Node3D).global_rotation.y = _floor.east.global_rotation.y + PI
	await _physics(8)
	_check(_player.focus_target() == spot, "and reach the wheel on them")
	way.reverse()
	await _walk(stair, way)
	_check(_loader().current == FloorFour.AREA and absf(_player.global_position.y - FourthFloor.FLOOR_Y) < 0.2, "and back down")


func _check_stair() -> void:
	await _go(FloorThree.AREA)
	var three := _loader().interior() as FloorThree
	var door := three.find_child("WayUp", true, false) as AreaDoor
	_player.global_position = door.global_position + Vector3.UP * 0.1
	await _physics(5)
	door.interact(_player)
	while _loader().is_busy():
		await process_frame
	_check(_loader().current == FloorFour.AREA, "the stair from three comes up on four")
	_floor = _loader().interior() as FloorFour
	await _physics(20)
	_check(_player.global_position.distance_to(_floor.arrival().origin) < 0.4, "with nothing in your way")
	(_floor.west.get_node("WayDown") as AreaDoor).interact(_player)
	while _loader().is_busy():
		await process_frame
	three = _loader().interior() as FloorThree
	await _physics(20)
	_check(three != null and _player.global_position.distance_to(three.arrival().origin) < 0.4 and absf(_player.global_position.y - ThirdFloor.FLOOR_Y - 4.0) < 0.3, "and down puts you at the top of their stair (%s)" % _player.global_position.snappedf(0.1))
	# Down it on foot, which once left the floor behind (AreaLoader._is_outside).
	var way_down := three.boyz.stair.way_up()
	way_down.reverse()
	await _walk(three.boyz.stair, way_down)
	await _physics(30)
	_check(_loader().current == FloorThree.AREA and _player.is_on_floor() and absf(_player.global_position.y - ThirdFloor.FLOOR_Y) < 0.3, "and you can walk down it onto Floor 3 (in %s, %.1f m above its floor)" % [_loader().current, _player.global_position.y - ThirdFloor.FLOOR_Y])
	# Fallen out of the world, or started from a save made on the way.
	_leave()
	while _loader().is_busy():
		await process_frame
	_player.global_position = Vector3(-300.0, AreaLoader.VOID - 1.0, 0.0)
	await _physics(60)
	_check(_player.is_on_floor() and _player.global_position.y > -1.0, "and if you ever do fall out of the world, you're put back at the gate (%s)" % _player.global_position.snappedf(0.1))


func _map_ready() -> RID:
	for i in 60:
		if NavigationServer3D.map_get_iteration_id(_watch.nav_map()) > 0:
			break
		await _physics(1)
	return _watch.nav_map()


func _check_place() -> void:
	_check(not (get_first_node_in_group(FloorFourFronts.GROUP) as Node3D).visible, "the likeness is put away")
	var space := _floor.get_world_3d().direct_space_state
	for person in _floor.crew.people:
		if not person.anchored:
			continue  # See "people".
		var me := [person.get_rid()]
		var at := person.global_position
		var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.9, at + Vector3.DOWN * 0.6)
		ray.exclude = me
		var hit := space.intersect_ray(ray)
		_check(not hit.is_empty() and absf((hit["position"] as Vector3).y - at.y) < 0.12, "%s is standing on something" % person.name)
		var blocks := space.intersect_shape(_body(at, 0.26, 1.4, me), 4)
		if not blocks.is_empty():
			_check(false, "%s has room (%s, against %s)" % [person.name, _local(at), (blocks[0]["collider"] as Node).get_path()])
	var clear := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(13.0, 2.6, 2.2)
	clear.shape = box
	clear.transform = _floor.north.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, 42.95))
	var lobby := space.intersect_shape(clear, 4)
	_check(lobby.is_empty(), "the lift lobby's clear %s" % [lobby.map(func(hit: Dictionary) -> String: return "%s %s" % [(hit["collider"] as Node).get_path(), (hit["collider"] as Node3D).global_position])])
	var map := await _map_ready()
	# The Boyz' side, and the other, are each all one place, and not the same one.
	var home := _floor.arrival().origin
	var dark := _watch.at("east", 4.9, 19.8)
	for called: String in ["north", "east", "south", "west"]:
		var q := _watch.grid(called)
		for i in q.areas.size():
			# Locked, and the night shift's got no Digi-Deck. Going in's checked
			# by tools/story/check_lift_quest.gd.
			if q.areas[i][0] == "MotorRoom":
				continue
			var middle := q.rect(i).get_center()
			var at := q.to_global(Vector3(middle.x, 0.0, middle.y))
			_check_walk(map, home if _watch.is_boyz_side(at) else dark, at, "%s %s" % [called, q.areas[i][0]], 3.6)
	for spot: Vector3 in [_watch.at("north", 15.4, 47.2), _watch.at("west", 2.4, 19.6)]:
		_check_walk(map, dark, spot, "the far end of the dark", 1.0)
	var over := NavigationServer3D.map_get_path(map, dark, home, true)
	_check(over.is_empty() or not _watch.is_boyz_side(over[-1]), "the night shift can't get to the Boyz")
	for one in _watch.shift:
		for job: Array in one.jobs:
			_check_walk(map, dark, job[0], "%s's job" % one.name, 0.7)
			var blocks := space.intersect_shape(_body(job[0], 0.3, 1.4, _watch.shift.map(func(s: NightShift) -> RID: return s.get_rid())), 1)
			if not blocks.is_empty():
				_check(false, "%s has room at %s (%s)" % [one.name, _local(job[0]), (blocks[0]["collider"] as Node).get_path()])
	_hush()
	for thing: Node3D in _floor.find_children("*", "Area3D", true, false).filter(func(node: Node) -> bool: return node is KingsStash or (node is PlantSwitch and (node as PlantSwitch).label != "")):
		if not await _in_reach(thing):
			_check(false, "%s in reach at %s" % [thing.get_path(), _local(thing.global_position)])
	_check(_boxes().size() >= 18, "%d places to search" % _boxes().size())
	_player.global_position = home


## Everybody deaf, for looking about.
## Every prop in every room: inside the walls, under the roof, on the floor,
## out of the doorways, and not through the next thing.
func _check_fit() -> void:
	for called: String in [N, E, S, W]:
		var q := _watch.grid(called)
		for i in q.areas.size():
			_check_room(q, i, "%s %s" % [called, q.areas[i][0]])


func _check_room(q: RoomGrid, i: int, where: String) -> void:
	var room := q.room_root(i)
	var r := q.rect(i)
	var half := RoomGrid.WALL / 2.0
	var inside := r.grow(-half)
	# The fronts are thicker than the walls.
	if r.position.y < 21.5:
		inside = Rect2(inside.position + Vector2(0.0, 0.09), inside.size - Vector2(0.0, 0.09))
	var to_grid := q.global_transform.affine_inverse()
	var solids: Array = []
	for body: StaticBody3D in room.find_children("*", "StaticBody3D", true, false):
		var top: Node = body
		while top.get_parent() != room:
			top = top.get_parent()
		for shape: CollisionShape3D in body.find_children("*", "CollisionShape3D", false, false):
			if shape.shape is BoxShape3D:
				var size := (shape.shape as BoxShape3D).size
				solids.append([top, to_grid * shape.global_transform * AABB(-size / 2.0, size)])
	for prop: Node in room.get_children():
		var named := String(prop.name)
		# (A stair is the room.)
		if not prop is Node3D or prop is BlockStair or ["Shell", "Strew", "Litter", "Decal", "Puddle"].any(func(w: String) -> bool: return w in named):
			continue
		var parts: Array[Node] = prop.find_children("*", "MeshInstance3D", true, false)
		if prop is MeshInstance3D:
			parts.append(prop)
		var all := AABB()
		for part: MeshInstance3D in parts:
			if part.mesh == null:
				continue
			var to := to_grid * part.global_transform
			for s in part.mesh.get_surface_count():
				for v: Vector3 in part.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
					all = all.expand(to * v) if all != AABB() else AABB(to * v, Vector3.ONE * 0.0001)
		if all.size.y < 0.04 or (prop is MeshInstance3D and named.begins_with("@")):
			continue
		var flat := Rect2(all.position.x, all.position.z, all.size.x, all.size.z)
		if not inside.grow(0.05).encloses(flat):
			_check(false, "%s: %s is through a wall, at %s to %s" % [where, named, all.position, all.end])
		if all.position.y < -0.06 or all.end.y > q.height(i) + 0.03:
			_check(false, "%s: %s is through the floor or the roof, %.2f to %.2f" % [where, named, all.position.y, all.end.y])
		for door: Array in q.doors:
			var gap: Rect2 = door[0]
			var way := gap.grow_individual(-0.25, 0.5, -0.25, 0.5) if gap.size.x > gap.size.y else gap.grow_individual(0.5, -0.25, 0.5, -0.25)
			if all.position.y < 1.9 and way.intersects(flat):
				_check(false, "%s: %s is in the doorway at %s" % [where, named, gap.get_center()])
		var body := all.grow(-0.03)
		if minf(body.size.x, minf(body.size.y, body.size.z)) <= 0.0 or named == "Rotor":
			continue
		for solid: Array in solids:
			var box: AABB = solid[1]
			# (Walls are long and thin, and a turned one's box is all of the room.)
			if solid[0] == prop or (box.size.y > 2.5 and minf(box.size.x, box.size.z) < 0.45) or not body.intersects(box):
				continue
			var into := body.intersection(box).size
			if into[into.min_axis_index()] > 0.06:
				_check(false, "%s: %s is %.2f into %s at %s" % [where, named, into[into.min_axis_index()], (solid[0] as Node).name, body.get_center()])
	_check(true, "%s: everything's where it can be" % where)


func _hush() -> void:
	for one in _watch.shift:
		one.set_physics_process(false)
		one.state = NightShift.State.STILL


func _check_ears() -> void:
	await _map_ready()
	_toughen()
	# (Coughing's a noise.)
	_watch.gas.set_process(false)
	_watch.gas.set_physics_process(false)
	var one: NightShift = _watch.shift.filter(func(s: NightShift) -> bool: return s.name == &"Fitter0")[0]
	one.set_physics_process(true)
	for other in _watch.shift:
		if other != one:
			other.set_physics_process(false)
			other.state = NightShift.State.STILL
	var spot := _watch.at("east", 2.4, 24.6)
	var work := func() -> void:
		one.global_position = spot
		one.jobs = [[spot, Vector3.FORWARD]]
		one._job = 0
		one._start_work()
		one._halted = 0.0
	var beside := spot + Vector3(1.4, 0.05, 0.0)
	_stand(beside)
	await _physics(20)
	work.call()
	await _seconds(4.0)
	_check(one.state == NightShift.State.WORK, "stood still a pace away, it goes on working (%s)" % NightShift.State.keys()[one.state])
	_watch.noise(spot + Vector3(3.0, 0.0, 0.0), NightWatch.CREEP)
	_check(one.state == NightShift.State.WORK, "it doesn't hear you creep three metres off")
	_watch.noise(spot + Vector3(0.0, 0.0, 4.0), NightWatch.TREAD)
	_check(one.state == NightShift.State.LISTEN, "it stops for a footstep at four (%s)" % NightShift.State.keys()[one.state])
	await _seconds(0.9)
	_watch.noise(spot + Vector3(0.0, 0.0, 4.0), NightWatch.TREAD)
	_check(one.state == NightShift.State.SEEK, "and comes for a second (%s)" % NightShift.State.keys()[one.state])
	_stand(_watch.at("east", 12.0, 24.4) + Vector3.UP * 0.05)
	await _seconds(14.0)
	_check(one.state in [NightShift.State.WORK, NightShift.State.WALK], "finds nothing, and goes back (%s)" % NightShift.State.keys()[one.state])
	work.call()
	_watch.noise(spot + Vector3(0.0, 0.0, 4.0), NightWatch.SPRINT)
	_check(one.state == NightShift.State.RUSH and one.is_engaged(), "it runs at somebody running")
	work.call()
	one.halt(5.0)
	_watch.noise(spot + Vector3(0.0, 0.0, 2.0), NightWatch.SPRINT)
	_check(one.state == NightShift.State.WORK, "but hears nothing under the hooter")
	work.call()
	var before: float = _player.stats.health
	_stand(beside)
	_watch.noise(beside, NightWatch.SPRINT)
	await _seconds(0.3)
	_check(one.state == NightShift.State.SWING and _player.stats.health == before, "right beside it, it swings, and you've a moment")
	await _seconds(0.6)
	_check(_player.stats.health < before, "and then it's hit you (%.0f)" % (before - _player.stats.health))
	_stand(_watch.at("east", 12.0, 24.4) + Vector3.UP * 0.05)
	one.take_hit(500.0, _player, Vector3.RIGHT)
	_check(one.state == NightShift.State.DOWN and not one.is_engaged(), "you can put one down")
	await _seconds(NightShift.DOWN_FOR + 0.5)
	_check(one.is_up() and not one.stats.dead, "and it gets up (%s)" % NightShift.State.keys()[one.state])
	var sleeper := _watch._enlist("Test", 30, [["east", 10.4, 24.4, 0.0]], true, true)
	_watch.noise(_watch.at("east", 12.4, 24.4), NightWatch.CREEP)
	_check(sleeper.state == NightShift.State.STILL, "you can creep past the ones in the Rows")
	_watch.noise(_watch.at("east", 12.4, 24.4), NightWatch.TREAD)
	_check(sleeper.state == NightShift.State.RUSH, "and not walk")
	_watch.shift.erase(sleeper)
	sleeper.queue_free()
	_watch.gas.set_process(true)
	_watch.gas.set_physics_process(true)


func _use(called: String, on: Node) -> void:
	var spot := on.find_child(called, true, false) as PlantSwitch
	_stand(spot.global_position + Vector3.UP * 0.05)
	spot.interact(_player)
	await _physics(3)


func _stage() -> String:
	return _player.quests.stage("night_shift")


## All of it, with the shift told to mind their own business.
func _check_quest() -> void:
	await _map_ready()
	_toughen()
	var box := get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	_stand(_watch.at("north", 15.4, 44.6) + Vector3.UP * 0.05)
	_watch.hatch.handle().interact(_player)
	_check(not _watch.hatch.is_open, "Peg won't shift till Nan Tallow's said")
	var tallow := _floor.crew.people.filter(func(p: BoozerPatron) -> bool: return p.npc_id == "four_tallow")[0] as BoozerPatron
	DialogueBox.open_for(tallow, _player)
	await _frames(2)
	box = get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	box._go("rules")
	box.close()
	_check(_stage() == "run", "she asks (%s)" % _stage())
	_check(_player.inventory.count(PlantGas.MASK) == 1 and _player.inventory.count(PlantGas.FILTER) == 4, "and gives you a respirator and four filters")
	await _use("TopDoor", _floor.east)
	_check(not DialogueState.has_flag("four_stair"), "the top door's no use yet")
	var health: float = _player.stats.health
	await _seconds(1.5)
	_check(_player.stats.health == health and _player.equipment.get_item("face") == PlantGas.MASK, "the respirator goes on by itself, and nothing gets in")
	_watch.gas.charge = 0.001
	await _seconds(0.5)
	_check(_watch.gas._changing > 0.0 and _player.inventory.count(PlantGas.FILTER) == 3, "a dead filter's changed for the next")
	await _seconds(PlantGas.CHANGE_TIME)
	_check(_watch.gas.charge > 0.95, "and the next one's whole")
	_player.equipment.unequip(_player.inventory, "face")
	await _seconds(2.5)
	_check(_player.stats.health < health, "without it, it hurts")
	_player.inventory.remove(PlantGas.MASK, 1)
	_stand(_watch.at("north", 15.4, 44.6) + Vector3.UP * 0.05)
	_watch.hatch.handle().interact(_player)
	_check(not _watch.hatch.is_open, "Peg won't let you in without a mask")
	await _seconds(0.4)
	await _use("FilterBox", _floor.north)
	_check(_player.inventory.count(PlantGas.MASK) == 1 and _player.inventory.count(PlantGas.FILTER) == 4, "there's another in her box, and filters")
	_stand(_watch.at("north", 15.4, 44.6) + Vector3.UP * 0.05)
	_watch.hatch.handle().interact(_player)
	await _seconds(1.5)
	_check(_watch.hatch.is_open, "the plate slides back")
	_stand(_watch.at("north", 12.0, 49.4) + Vector3.UP * 0.05)
	await _seconds(1.0)
	_check(_watch.figure.visible, "there's somebody at the end of the run")
	await _seconds(4.0)
	_check(not _watch.hatch.is_open and _stage() == "light", "and shuts behind you (%s)" % _stage())
	_stand(_watch.at("north", -8.0, 49.4) + Vector3.UP * 0.05)
	await _seconds(1.5)
	_check(not _watch.figure.visible and DialogueState.has_flag("four_seen_run"), "and then there isn't")
	_hush()
	await _use("FanCrank", _floor.east)
	_check("switchroom" in _said[-1], "the fan's dead with no light")
	for k in 3:
		await _use("Breaker%d" % k, _floor.north)
	_check(DialogueState.has_flag("four_light") and _stage() == "crank", "three breakers and the light's on (%s)" % _stage())
	await _seconds(9.0)
	_check((get_nodes_in_group("plant_light") as Array).all(func(lamp: PlantLamp) -> bool: return lamp.is_on), "all of it")
	await _use("FanCrank", _floor.east)
	_check("4-31" in _said[-1], "the fan wants its crank")
	_stand(_watch.at("north", -20.0, 25.0) + Vector3.UP * 0.05)
	_watch._phone_wait = 0.0
	await _seconds(0.5)
	_check(_watch._phone.playing, "the telephone rings")
	await _use("Phone", _floor.north)
	_check(not _watch._phone.playing and DialogueState.has_flag("four_seen_phone"), "till you answer it")
	var many := _watch.shift.size()
	_stand(_watch.at("south", 1.4, 31.6) + Vector3.UP * 0.05)
	await _seconds(0.3)
	_check(_watch.figure.visible, "somebody's sat in 4-31")
	await _use("CrankHook", _floor.south)
	_check(_stage() == "air" and _watch.shift.size() == many + NightWatch.RISEN.size() and not _floor.south.asleep.visible, "with the crank, the beds are empty (%s)" % _stage())
	_camera_away()
	await _seconds(1.0)
	_check(not _watch.figure.visible and DialogueState.has_flag("four_seen_seat"), "and so's the chair")
	await _use("WatchBench", _floor.south)
	_check(DialogueState.has_flag("four_watch"), "he's left his clipboard, and a watch")
	_hush()
	for k in 4:
		await _use("FanCrank", _floor.east)
		await _seconds(1.7)
	await _seconds(NightWatch.FAN_TIME)
	_check(DialogueState.has_flag("four_air") and _stage() == "report", "three turns, the button, and it runs (%s)" % _stage())
	await _seconds(NightWatch.TILL_SCREAMS + 2.0)
	_check(_watch.shift.all(func(s: NightShift) -> bool: return s.state in [NightShift.State.AGONY, NightShift.State.DOWN]), "they all scream")
	_check(not _watch.shift.any(func(s: NightShift) -> bool: return s.is_engaged()), "and forget about you")
	for one in _watch.shift:
		one.set_physics_process(true)
	var counts: Array[int] = []
	for k in 30:
		await _seconds(2.5)
		counts.append(_watch.shift.filter(func(s: NightShift) -> bool: return s.state == NightShift.State.DEAD).size())
		if DialogueState.has_flag("four_quiet"):
			break
	_check(counts[-1] == _watch.shift.size() and range(1, counts.size()).all(func(k: int) -> bool: return counts[k] - counts[k - 1] <= 3), "then they drop, one by one %s" % [counts])
	await _seconds(3.0)
	_check(_watch.shift.all(func(s: NightShift) -> bool: return absf(s.global_position.y - FourthFloor.FLOOR_Y) < 0.5), "and lie on the floor they fell on")
	_check(_watch.gas.left == 0.0, "the gas is gone")
	health = _player.stats.health
	await _use("TopDoor", _floor.east)
	_player.equipment.unequip(_player.inventory, "face")
	await _seconds(1.0)
	_check(DialogueState.has_flag("four_stair") and _player.stats.health >= health, "you can go up to the door to five, and breathe")
	_stand(_watch.at("west", -7.0, 20.3) + Vector3.UP * 0.05)
	_floor.gallery.door.handle().interact(_player)
	_check(not _floor.gallery.door.is_open, "the weld's door has no handle on the Boyz' side")
	_stand(_watch.at("west", -3.6, 20.3) + Vector3.UP * 0.05)
	_floor.gallery.door.handle().interact(_player)
	await _seconds(1.5)
	_check(_floor.gallery.door.is_open and DialogueState.has_flag("four_weld_open"), "and opens from the other")
	await _use("Pumps", _floor.west)
	_check(DialogueState.has_flag("four_pump"), "the pumps start")
	DialogueBox.open_for(tallow, _player)
	await _frames(2)
	_check(box._node == FloorFourLines.CONVERSATIONS["four_tallow"]["report"], "Nan Tallow's heard them")
	box._go("told")
	box._go("watch")
	box._go("next")
	box.close()
	await _frames(2)
	_check(_stage() == "tell", "she sends you to Ines (%s)" % _stage())
	DialogueBox.open_for(_floor.crew.people.filter(func(p: BoozerPatron) -> bool: return p.npc_id == "four_dials")[0], _player)
	await _frames(2)
	_check(box._node == FloorFourLines.CONVERSATIONS["four_dials"]["news"], "who wants to hear it too")
	box._go("lead_2")
	box.close()
	_check(_player.quests.is_complete("night_shift"), "and wants her lifts back")


func _camera_away() -> void:
	(_player._pivot as Node3D).rotation.y = PI


## Walks the player through both doors to the dark side, and back.
func _check_doors() -> void:
	_toughen()
	_hush()
	DialogueState.set_flag("four_asked")
	_player.inventory.add(PlantGas.MASK, 1)
	for t: Array in [["out of the weld", "west", Vector3(-3.0, 0.1, 20.35), Vector3(-8.0, 0.1, 20.35)], ["back in at the weld", "west", Vector3(-7.5, 0.1, 20.35), Vector3(-2.8, 0.1, 20.35)], ["in at the hatch", "north", Vector3(15.4, 0.1, 43.6), Vector3(15.4, 0.1, 47.6)], ["out at the hatch", "north", Vector3(15.4, 0.1, 47.4), Vector3(15.4, 0.1, 42.6)]]:
		var q := _watch.grid(t[1])
		var door: PlantDoor = _watch.hatch if t[1] == "north" else _floor.gallery.door
		_stand(q.to_global(t[2]))
		await _seconds(1.0)
		door.handle().interact(_player)
		await _seconds(2.0)
		var to := q.to_global(t[3])
		var short := INF
		_player.set_physics_process(false)
		for k in 200:
			var way := to - _player.global_position
			way.y = 0.0
			short = way.length()
			if short < 0.15:
				break
			_player.velocity = way.normalized() * 2.5 + Vector3.DOWN
			_player.move_and_slide()
			await physics_frame
		_player.set_physics_process(true)
		_check(short < 0.2, "you can walk %s (%.1f m short)" % [t[0], short])


func _check_talk() -> void:
	for id: String in FloorFourLines.CONVERSATIONS:
		_talk_check(id)
		_check(_floor.crew.people.any(func(p: BoozerPatron) -> bool: return p.dialogue_id == id), "somebody says %s" % id)


## Everywhere they go in a day (FourRoutine): there's something to sit on where
## they sit, room where they stand, and a way there. Then a day of it.
func _check_people() -> void:
	var map := await _map_ready()
	var space := _floor.get_world_3d().direct_space_state
	var crew := _floor.crew
	var bodies := crew.people.map(func(p: BoozerPatron) -> RID: return p.get_rid())
	bodies.append((_player as CharacterBody3D).get_rid())
	var home := _floor.arrival().origin
	for id: String in FourRoutine.PLACES:
		var spec: Dictionary = FourRoutine.PLACES[id]
		var q := _watch.grid(spec.get("grid", "north"))
		var way_in := q.to_global(FourRoutine.way_in(id))
		_check_walk(map, home, way_in, "%s can be walked to" % id, 0.45)
		if spec.has("sit") or spec.has("bed"):
			var at := q.to_global(spec["at"])
			var top := _top_of(at)
			var want := Vector2(0.44, 0.6) if spec.has("bed") else Vector2(0.38, 0.49)
			_check(top >= want.x and top <= want.y, "%s has something under it (%.2f m)" % [id, top])
		else:
			var blocks := space.intersect_shape(_body(way_in, 0.2, 1.4, bodies), 2)
			_check(blocks.is_empty(), "%s has room %s" % [id, blocks.map(func(b: Dictionary) -> String: return String((b["collider"] as Node).get_path()))])
	for who: String in FourRoutine.PLANS:
		_check(crew.routine_of(who) != null, "%s is somebody" % who)


## Round the clock, watched, with time to get where they're going.
func _check_day(hours: Array) -> void:
	await _map_ready()
	var crew := _floor.crew
	_toughen()
	_hush()
	_stand(_watch.at("north", 3.9, 30.6) + Vector3.UP * 0.05)
	var clock := HiveClock.find(self)
	for hour: float in hours:
		clock.hour = hour
		await _seconds(45.0)
		for routine in crew._routines:
			var person := routine.person
			_check(routine.is_settled() or routine.state == FourRoutine.State.GOING and (person.velocity.length() > 0.2 or routine._timer > FourRoutine.TRIP - 8.0), "%s at %s: %s (%s, %s)" % [person.npc_id, HiveClock.format(clock.hour), routine.place, FourRoutine.State.keys()[routine.state], _watch.grid("north").to_local(person.global_position).snappedf(0.1)])


## They stop you to say so once you've cleared the air, and drink to you the
## first time you're in the mess after telling Ines, and again with a lift.
func _check_thanks() -> void:
	await _map_ready()
	_toughen()
	_hush()
	var crew := _floor.crew
	# The quest's been done by now, if it was asked for.
	for flag: String in ["four_air", "four_told_nan", "four_done", "four_cheered", LiftStops.RUNNING, "four_cheered_lift"]:
		DialogueState.clear_flag(flag)
	_stand(_watch.at("north", 3.9, 30.6) + Vector3.UP * 0.05)
	_check(not crew._greet(), "nobody thanks you for nothing")
	for flag: String in ["four_air", "four_told_nan"]:
		DialogueState.set_flag(flag)
	var hobb := crew.routine_of("four_hobb")
	hobb._put_at("stoke")
	_stand(hobb.person.global_position + _floor.north.global_basis * Vector3(1.6, 0.05, 0.0))
	await _physics(5)
	_check(crew._greet() and hobb.state == FourRoutine.State.GREET, "going past, you're thanked")
	await _seconds(6.0)
	_check(hobb.state != FourRoutine.State.GREET, "and then they get on")
	for kind: Array in [["four_done", "four_cheered"], [LiftStops.RUNNING, "four_cheered_lift"]]:
		DialogueState.set_flag(kind[0])
		_stand(_watch.at("north", 20.0, 29.4) + Vector3.UP * 0.05)
		await _seconds(40.0)
		_check(not DialogueState.has_flag(kind[1]), "they wait for you (%s)" % [crew._routines.map(func(r: FourRoutine) -> String: return r.place)])
		_stand(_watch.at("north", 0.2, 23.0) + Vector3.UP * 0.05)
		await _seconds(4.5)
		_check(DialogueState.has_flag(kind[1]), "you walk in, and it starts")
		_check(crew.people.filter(func(p: BoozerPatron) -> bool: return p.pose != null).size() >= 4, "cups up")
		await _seconds(20.0)
		_check(crew._toast == "" and crew.people.all(func(p: BoozerPatron) -> bool: return p.pose == null), "and down, and back to it")


## How high the nearest thing under a spot is, drawn or solid.
func _top_of(at: Vector3) -> float:
	var top := 0.0
	for node: Node in _floor.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or not (mesh.global_transform * mesh.get_aabb()).grow(0.1).has_point(at + Vector3.UP * 0.4) or mesh.find_parent("Crew"):
			continue
		var faces := mesh.mesh.get_faces()
		for k in range(0, faces.size(), 3):
			var hit: Variant = Geometry3D.ray_intersects_triangle(at + Vector3(0.02, 0.75, 0.03), Vector3.DOWN, mesh.global_transform * faces[k], mesh.global_transform * faces[k + 1], mesh.global_transform * faces[k + 2])
			if hit != null:
				top = maxf(top, (hit as Vector3).y - at.y)
	return top


func _check_memory() -> void:
	for flag: String in NightWatch.ALL_BREAKERS + ["four_light", "four_crank", "four_air", "four_pump"]:
		DialogueState.set_flag(flag)
	var box := _boxes()[0]
	var called := String(_floor.get_path_to(box))
	box.contents = {"canned_food": 7}
	box.searched = true
	_watch.gas.charge = 0.4
	var lay := _watch.shift[3].global_position
	var fell := _watch.shift[3].state == NightShift.State.DEAD
	await _leave()
	_check((get_first_node_in_group(FloorFourFronts.GROUP) as Node3D).visible, "the likeness is back")
	_check((current_scene.get_node("Atmosphere") as Atmosphere).gloom == 0.0 if current_scene.has_node("Atmosphere") else true, "and the daylight")
	await _go_up()
	_check((_floor.get_node(called) as KingsStash).contents.get("canned_food", 0) == 7, "a box has in it what you left in it")
	_check(_floor.south.risen.visible and not _floor.south.asleep.visible and _watch.shift.size() == NightWatch.SHIFT.size() + NightWatch.RISEN.size(), "the beds are still empty")
	_check((get_nodes_in_group("plant_light") as Array).all(func(lamp: PlantLamp) -> bool: return lamp.is_on) and _watch._fan_speed > 5.0, "the lights are on and the fan's going")
	_check(_watch.shift.all(func(s: NightShift) -> bool: return s.state == NightShift.State.DEAD), "and the night shift are all dead")
	_check(not fell or _watch.shift[3].global_position.distance_to(lay) < 0.1, "where they fell")
	_check(is_equal_approx(_watch.gas.charge, 0.4), "the filter's as spent as it was")


# --- Pictures ------------------------------------------------------------------------

func _still(called: String, drawn := 4) -> void:
	RenderingServer.render_loop_enabled = true
	await _frames(drawn)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_shots.path_join(called + ".png"))
	print("saved %s, %d draw calls, %d MB" % [called, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
	RenderingServer.render_loop_enabled = false


func _take_shots() -> void:
	for layer: Node in current_scene.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	_camera = Camera3D.new()
	_camera.fov = 72.0
	current_scene.add_child(_camera)
	_camera.make_current()
	(_player.get_node("Model") as Node3D).visible = false
	_player.set_physics_process(false)
	_player.collision_layer = 0
	_player.flashlight._camera = _camera
	await _map_ready()
	for shot: Array in SHOTS:
		if _only != "" and not Array(_only.split(",")).any(func(start: String) -> bool: return (shot[0] as String).begins_with(start)):
			continue
		var wants: String = shot[4]
		if "lit" in wants:
			DialogueState.set_flag("four_light")
			_watch._set_the_lamps()
		if "air" in wants:
			DialogueState.set_flag("four_air")
			_watch._set_the_lamps()
		_player.flashlight.is_on = "torch" in wants
		var q := _watch.grid(shot[1])
		var from := q.to_global(shot[2])
		_stand(Vector3(from.x, from.y - 1.6, from.z))
		_camera.look_at_from_position(from, q.to_global(shot[3]))
		await _seconds(1.8)
		if "seat" in wants:
			_camera.look_at_from_position(from, q.to_global(shot[3]))
		await _still(shot[0])


# --- Helpers -------------------------------------------------------------------------

func _local(at: Vector3) -> Vector3:
	return (at - Vector3(0.0, FourthFloor.FLOOR_Y, 0.0)).snappedf(0.01)


func _body(at: Vector3, radius: float, tall: float, exclude: Array) -> PhysicsShapeQueryParameters3D:
	var shape := CapsuleShape3D.new()
	shape.radius = radius
	shape.height = tall
	var body := PhysicsShapeQueryParameters3D.new()
	body.shape = shape
	body.transform.origin = at + Vector3.UP * (tall / 2.0 + 0.3)
	var skip: Array[RID] = [(_player as CollisionObject3D).get_rid()]
	skip.append_array(exclude)
	body.exclude = skip
	return body


func _talk_check(id: String) -> void:
	var talk := DialogueLibrary.get_conversation(id)
	var lost: Array[String] = []
	for key: String in talk:
		if key == "openings":
			for opening: Dictionary in talk[key]:
				if not talk.has(opening["next"]):
					lost.append(opening["next"])
			continue
		var node: Dictionary = talk[key]
		for next: String in [node.get("next", ""), node.get("choices_from", "")]:
			if next != "" and not talk.has(next):
				lost.append(next)
		for choice: Dictionary in node.get("choices", []):
			if choice.has("next") and not talk.has(choice["next"]):
				lost.append(choice["next"])
	_check(talk.size() > 3 and lost.is_empty(), "%s hangs together %s" % [id, lost])


func _check_walk(map: RID, from: Vector3, to: Vector3, what: String, near := 1.2) -> void:
	var path := NavigationServer3D.map_get_path(map, from, to, true)
	var short := 99.0 if path.is_empty() else Vector2(path[-1].x - to.x, path[-1].z - to.z).length()
	if short > near:
		_check(false, "can walk to %s (%s, stops %.1f m short at %s)" % [what, _local(to), short, _local(path[-1]) if not path.is_empty() else "nowhere"])


func _in_reach(target: Node3D) -> bool:
	var space := _floor.get_world_3d().direct_space_state
	for step in 16:
		var away := Vector3.FORWARD.rotated(Vector3.UP, step * TAU / 8.0) * (0.9 if step < 8 else 1.3)
		var at := target.global_position + away
		var ground := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.2, at + Vector3.DOWN * 2.5)
		ground.exclude = [(_player as CollisionObject3D).get_rid()]
		var hit := space.intersect_ray(ground)
		if hit.is_empty():
			continue
		at.y = hit["position"].y + 0.06
		var shape := CapsuleShape3D.new()
		shape.radius = 0.3
		shape.height = 1.5
		var body := PhysicsShapeQueryParameters3D.new()
		body.shape = shape
		body.transform.origin = at + Vector3.UP * 0.95
		body.exclude = [(_player as CollisionObject3D).get_rid()]
		if not space.intersect_shape(body, 1).is_empty():
			continue
		_player.global_position = at
		_player.velocity = Vector3.ZERO
		await _physics(3)
		if _player.focus_target() == target:
			return true
	return false


func _toughen() -> void:
	_player.stats.max_health = 100000.0
	_player.stats.health = 100000.0


func _boxes() -> Array[KingsStash]:
	var result: Array[KingsStash] = []
	for node in _floor.find_children("*", "Area3D", true, false):
		if node is KingsStash:
			result.append(node)
	return result


func _stand(at: Vector3) -> void:
	_player.global_position = at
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
