extends SceneTree
## Checks Floor 3 (FloorThree) in the real game scene: getting up there past
## Brick, everyone's standing on a floor with room round them, everybody can
## walk everywhere, the lifts' space is clear, both sides shoot, push and lose
## people and get them back, what it takes to set a side on you, and what's
## remembered. Exits with 1 if anything's wrong. With a real renderer it can save
## pictures, and stills of the climb, too:
##
##     godot --headless --path . --script res://tools/world/check_floor_three.gd --fixed-fps 60
##     godot --path . --script res://tools/world/check_floor_three.gd --fixed-fps 60 -- shots=/tmp/f3-shots
##     (and again with --rendering-method gl_compatibility)
##
## "only=" picks parts, or the shots whose names start with them, by comma.

const K := "kings"
const B := "boyz"
const W := "world"
const E := "east"
const V := "west"
const SHOTS: Array = [
	["00-arrival", K, Vector3(0.4, 1.9, 25.6), Vector3(-0.6, 1.4, 20.0)],
	["01-stair-head", K, Vector3(-3.6, 1.9, 22.4), Vector3(1.6, 0.8, 30.0)],
	["01b-down-the-stair", K, Vector3(0.6, 1.9, 24.0), Vector3(0.2, -1.4, 29.0)],
	["02-gallery-south", K, Vector3(-9.4, 1.8, 20.2), Vector3(8.0, 1.2, 18.8)],
	["03-across", K, Vector3(3.4, 1.9, 20.6), Vector3(-2.0, 1.2, -18.0)],
	["04-redoubt", K, Vector3(4.2, 1.9, 30.4), Vector3(9.4, 0.9, 23.0)],
	["05-tannis", K, Vector3(8.2, 1.7, 25.6), Vector3(8.8, 1.3, 28.6)],
	["06-flat-04", K, Vector3(14.2, 1.9, 30.2), Vector3(18.6, 0.9, 23.0)],
	["07-sick-bay", K, Vector3(-5.4, 1.9, 22.4), Vector3(-11.0, 0.7, 28.0)],
	["08-back-hall", K, Vector3(-11.8, 1.8, 32.9), Vector3(8.0, 1.3, 32.9)],
	["09-burned", K, Vector3(-2.4, 1.9, 35.2), Vector3(-7.8, 0.6, 40.0)],
	["10-tenants", K, Vector3(16.8, 1.9, 35.2), Vector3(12.2, 0.8, 39.4)],
	["11-stores", K, Vector3(1.2, 1.9, 35.0), Vector3(6.4, 0.7, 39.8)],
	["20-gallery-north", B, Vector3(-9.0, 1.8, 20.2), Vector3(9.0, 1.2, 18.8)],
	["21-line", B, Vector3(-6.8, 1.9, 28.4), Vector3(4.6, 0.8, 22.0)],
	["22-line-front", B, Vector3(4.8, 1.8, 27.4), Vector3(4.6, 1.2, 18.0)],
	["23-chamber", B, Vector3(-0.6, 2.0, 30.0), Vector3(0.0, 0.9, 40.6)],
	["24-jakob", B, Vector3(-1.0, 1.7, 35.0), Vector3(-1.4, 1.3, 38.0)],
	["25-lifts", B, Vector3(3.2, 1.9, 37.6), Vector3(-1.4, 1.3, 44.4)],
	["26-boarded", B, Vector3(-4.0, 2.2, 31.2), Vector3(0.4, 0.1, 35.4)],
	["27-workshop", B, Vector3(8.4, 1.9, 22.2), Vector3(13.6, 0.9, 27.6)],
	["28-spanner", B, Vector3(12.0, 1.6, 24.4), Vector3(12.3, 1.1, 27.2)],
	["29-armoury", B, Vector3(8.2, 1.9, 36.0), Vector3(13.4, 0.8, 31.0)],
	["30-chair", B, Vector3(10.8, 1.6, 32.6), Vector3(8.6, 1.0, 30.4)],
	["31-bunks", B, Vector3(-8.4, 1.9, 28.6), Vector3(-14.6, 0.8, 23.0)],
	["32-flat-17", B, Vector3(-8.2, 1.9, 36.6), Vector3(-14.4, 0.7, 31.4)],
	["33-back-way", B, Vector3(18.0, 1.8, 28.4), Vector3(25.0, 1.3, 27.6)],
	["34-stair-4", V, Vector3(-9.2, 1.9, 22.2), Vector3(-15.0, 2.6, 29.6)],
	["35-stair-4-post", V, Vector3(-11.0, 3.6, 28.2), Vector3(-14.0, 2.9, 32.6)],
	["35b-stair-4-door", V, Vector3(-15.3, 5.0, 26.9), Vector3(-15.25, 5.1, 21.6)],
	["36-west-flat", B, Vector3(28.6, 1.9, 6.6), Vector3(22.0, 0.8, 0.4)],
	["40-west", W, Vector3(-20.4, 1.8, 15.4), Vector3(-19.0, 1.2, -8.0)],
	["41-east", W, Vector3(20.4, 1.8, -15.4), Vector3(19.0, 1.2, 8.0)],
	["42-shaft", W, Vector3(-16.6, 3.4, 16.8), Vector3(10.0, 0.4, -14.0)],
	["43-line-out", W, Vector3(3.0, 1.7, 26.8), Vector3(3.0, 1.0, -20.0)],
	# The sides.
	["60-flat-21", E, Vector3(-9.4, 1.9, 22.2), Vector3(-15.4, 0.8, 26.6)],
	["61-flat-22", E, Vector3(-8.0, 1.8, 22.2), Vector3(-3.6, 0.9, 27.6)],
	["62-flat-23", E, Vector3(3.8, 1.9, 27.6), Vector3(-1.6, 0.8, 22.4)],
	["63-flat-24", E, Vector3(5.0, 1.9, 22.2), Vector3(10.0, 0.7, 27.4)],
	["64-flat-25", E, Vector3(12.0, 1.9, 27.6), Vector3(16.6, 0.8, 22.6)],
	["65-flat-26", E, Vector3(17.6, 1.9, 34.0), Vector3(12.6, 0.7, 29.8)],
	["66-run-south", E, Vector3(-31.0, 1.7, 29.4), Vector3(-10.0, 1.2, 29.4)],
	["67-riser", E, Vector3(-33.1, 1.7, 30.8), Vector3(-31.2, 2.7, 34.2)],
	["68-cistern", E, Vector3(-18.4, 1.9, 31.0), Vector3(-24.0, 1.0, 35.6)],
	["69-shelter", E, Vector3(-7.4, 1.8, 30.9), Vector3(-12.0, 0.8, 34.4)],
	["70-meters", E, Vector3(9.8, 1.8, 33.8), Vector3(5.0, 1.2, 30.2)],
	["71-run-north", E, Vector3(2.0, 1.7, 35.4), Vector3(20.0, 1.2, 35.4)],
	["72-lamp-store", E, Vector3(16.6, 1.9, 37.0), Vector3(11.0, 0.7, 41.0)],
	["73-run-boyz", E, Vector3(26.4, 1.7, 33.0), Vector3(26.4, 1.2, 20.0)],
	["80-flat-31", V, Vector3(8.8, 1.9, 27.6), Vector3(3.6, 0.8, 22.6)],
	["81-flat-32", V, Vector3(10.0, 1.9, 27.4), Vector3(16.0, 0.8, 23.0)],
	["82-drying", V, Vector3(29.6, 1.8, 27.8), Vector3(24.0, 1.1, 22.6)],
	["83-boiler", V, Vector3(17.6, 1.9, 31.0), Vector3(13.0, 1.0, 36.0)],
	["84-cupboard", V, Vector3(22.0, 1.8, 30.9), Vector3(25.6, 0.8, 34.6)],
	["85-records", V, Vector3(-2.9, 1.9, 37.0), Vector3(1.6, 0.7, 41.4)],
	["86-plant", V, Vector3(-6.4, 1.9, 37.0), Vector3(-12.4, 1.1, 41.4)],
	["87-run-west", V, Vector3(3.0, 1.7, 35.4), Vector3(-20.0, 1.2, 35.4)],
	["88-east-front", W, Vector3(17.8, 1.8, 9.0), Vector3(21.4, 1.5, -3.0)],
	["89-west-front", W, Vector3(-18.0, 1.8, 1.0), Vector3(-21.4, 1.4, 11.0)],
	# What the Boyz have painted along their front.
	["44-mural", W, Vector3(6.8, 1.9, -16.2), Vector3(6.8, 1.6, -21.2)],
	["45-warnings", W, Vector3(-9.4, 1.9, -15.4), Vector3(-9.4, 1.7, -21.2)],
]
## How far along the climb its stills are taken.
const FILM: Array[float] = [0.13, 0.26, 0.34, 0.44, 0.52, 0.6, 0.67, 0.74, 0.82, 0.98]

var _shots := ""
var _only := ""
var _failed := 0
var _player: Node3D
var _floor: FloorThree
var _crew: WarCrew
var _camera: Camera3D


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
	await _frames(5)
	if _shots != "":
		# Only the frames that get saved are drawn, which is what makes this
		# quick on a machine with no graphics card. Needs --fixed-fps 60, and
		# has to go if the game ever gets GPU particles (they only move when
		# they're drawn).
		RenderingServer.render_loop_enabled = false
		await _go_up()
		if _only == "" or "film" in _only:
			await _film()
		await _take_shots()
		quit(0)
		return
	if _wants("stair"):
		print("- stair")
		await _check_stair()
	await _go_up()
	for part: Array in [["place", _check_place], ["climb", _check_climb], ["truce", _check_truce], ["talk", _check_talk], ["war", _check_war], ["sides", _check_sides], ["chair", _check_chair], ["labels", _check_labels], ["memory", _check_memory]]:
		if _wants(part[0]):
			print("- ", part[0])
			await part[1].call()
	print("Floor 3: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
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
	await _go(FloorThree.AREA)
	_floor = current_scene.find_child("FloorThree", true, false) as FloorThree
	_crew = _floor.crew


func _leave() -> void:
	_loader().leave()
	while _loader().is_busy():
		await process_frame
	await _frames(3)


## Up from Floor 2: Brick has to be asked, then it's the climb.
func _check_stair() -> void:
	await _go(FloorTwo.AREA)
	var two := current_scene.find_child("FloorTwo", true, false) as FloorTwo
	var door := two.stair.get_node("WayUp") as AreaDoor
	_player.global_position = two.stair.to_global(Vector3(-1.4, 0.1, 23.6))
	await _physics(10)
	door.interact(_player)
	await _physics(5)
	var box := get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	_check(box.is_open() and _loader().current == FloorTwo.AREA, "Brick wants a word before you go up")
	box._go("let_up")
	box.close()
	await _physics(5)
	_check(DialogueState.has_flag(FloorThreeStair.UP_FLAG), "and then he lets you")
	door.interact(_player)
	await process_frame
	var ride := _loader().find_child("RideScreen", true, false) as RideScreen
	_check(ride != null, "it's a climb, not a card")
	var climb := ride.stage as StairClimb
	var nearest := INF
	var widest := 0.0
	var ended := Vector3.INF
	while _loader().is_busy():
		if is_instance_valid(climb) and climb.hall:
			# Where he is from the gate, as it stands: +Z is behind it.
			nearest = minf(nearest, climb.hall.gate.to_local(climb.hauler.global_position).z)
			widest = maxf(widest, climb.hall.gate.rotation.y)
			ended = climb.camera.global_position
		await process_frame
	_check(widest > 1.5 and nearest > 0.45, "the gate's opened and the King's kept behind it (%.2f m)" % nearest)
	var arrived := current_scene.find_child("FloorThree", true, false) as FloorThree
	_check(ended.distance_to(arrived.arrival().origin + Vector3.UP * 1.6) < 0.5, "the film stops where you're stood (%.2f m)" % ended.distance_to(arrived.arrival().origin + Vector3.UP * 1.6))
	_check(_player.visible and root.get_camera_3d() != null and root.get_camera_3d().name != &"RideCamera" and arrived.kings.well.foot.visible and get_nodes_in_group(Nameplates.GROUP).size() > 0, "and it puts everything back")
	await _physics(20)
	_check(_player.global_position.distance_to(arrived.arrival().origin) < 0.4, "with nothing in your way")
	_check(_loader().current == FloorThree.AREA, "and you're on Floor 3")
	await _go(FloorTwo.AREA)
	two = current_scene.find_child("FloorTwo", true, false) as FloorTwo
	var at := two.stair.to_local(_player.global_position)
	_check(Rect2(-4.0, 21.6, 7.0, 3.5).has_point(Vector2(at.x, at.z)) and absf(at.y) < 0.4, "going down puts you at the foot of the stair (%s)" % at.snappedf(0.01))


func _check_place() -> void:
	_check(not (get_first_node_in_group(FloorThreeFronts.GROUP) as Node3D).visible, "the likeness is put away")
	var space := _floor.get_world_3d().direct_space_state
	for person: Node3D in (_crew.fighters as Array) + (_crew.people as Array):
		if (person as CollisionObject3D).collision_layer == 0:
			continue
		var at: Vector3 = person.post if person is WarFighter else person.global_position
		var me := [(person as CollisionObject3D).get_rid()]
		var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.9, at + Vector3.DOWN * 0.6)
		ray.exclude = me
		var hit := space.intersect_ray(ray)
		var seated: bool = person is BoozerPatron and (person as BoozerPatron).seat > 0.0
		if hit.is_empty() or (not seated and absf((hit["position"] as Vector3).y - at.y) > 0.12):
			_check(false, "%s is standing on something (%s, floor %s)" % [person.name, _local(at), hit.get("position", "none")])
		if seated:
			continue
		var blocks := space.intersect_shape(_body(at, 0.26, 1.4, me), 4)
		if not blocks.is_empty():
			_check(false, "%s has room (%s, against %s)" % [person.name, _local(at), (blocks[0]["collider"] as Node).get_path()])
	# Whoever's in bed is all of him in the bed, and not in the wall.
	for person: Npc in _crew.people:
		if not String(person.npc_id).begins_with("three_hurt"):
			continue
		var skeleton := person.model.get_skeleton()
		var span := Vector2(INF, -INF)
		for bone in skeleton.get_bone_count():
			var x := _floor.kings.to_local(skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin).x
			span = Vector2(minf(span.x, x), maxf(span.y, x))
		_check(span.x > -12.5 and span.y < -10.0, "%s is on his bunk (x %.2f to %.2f)" % [person.npc_id, span.x, span.y])
	# The lifts' shafts and the lobby before them.
	var clear := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(13.0, 2.6, 2.6)
	clear.shape = box
	clear.transform = _floor.boyz.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, 42.75))
	var lobby := space.intersect_shape(clear, 4)
	_check(lobby.is_empty(), "the lift lobby's clear %s" % [lobby.map(func(hit: Dictionary) -> String: return "%s %s" % [(hit["collider"] as Node).get_path(), (hit["collider"] as Node3D).global_position])])
	_check(_way_round() == "", "you can walk right round the gallery %s" % _way_round())
	var map := _crew.nav_map()
	for i in 30:
		if NavigationServer3D.map_get_iteration_id(map) > 0:
			break
		await _physics(1)
	var start := _floor.arrival().origin
	for fighter in _crew.fighters:
		_check_walk(map, start, fighter.post, fighter.name)
	for front: RoomGrid in [_floor.kings, _floor.boyz, _floor.east, _floor.west]:
		for i in front.areas.size():
			var middle := front.rect(i).get_center()
			_check_walk(map, start, front.to_global(Vector3(middle.x, 0.0, middle.y)), front.areas[i][0], 1.0 if front.areas[i][1] == "service" else 3.4)
	for spot in WarCrew.CONTESTED:
		_check_walk(map, start, Vector3(spot.x, ThirdFloor.FLOOR_Y, spot.y), "the fighting", 0.8)
	_quiet()
	for box_node in _boxes():
		if not await _in_reach(box_node):
			_check(false, "%s in reach at %s" % [box_node.name, _local(box_node.global_position)])
	_check(_boxes().size() >= 31, "%d places to search" % _boxes().size())
	_player.global_position = _floor.arrival().origin


## On foot to the top of the stair, and to the foot of the riser.
func _check_climb() -> void:
	_quiet()
	var stair := _floor.find_child("FloorFourStair", true, false) as FloorFourStair
	_stand(stair.to_global(Vector3(-15.4, 0.1, 23.9)))
	_player.set_physics_process(false)
	for spot: Vector3 in [Vector3(-12.6, 0.0, 23.8), Vector3(-12.6, 2.0, 28.9), Vector3(-14.0, 2.0, 29.1), Vector3(-14.0, 2.0, 31.5), Vector3(-15.5, 2.0, 31.3), Vector3(-15.5, 2.0, 28.9), Vector3(-15.5, 4.0, 24.8), Vector3(-15.3, 4.0, 22.5)]:
		var short := await _walk_to(stair.to_global(spot))
		if short > 0.35:
			_check(false, "stuck on the way up, at %s going to %s" % [stair.to_local(_player.global_position).snappedf(0.01), spot])
			break
	_check(absf(_player.global_position.y - ThirdFloor.FLOOR_Y - 4.0) < 0.15, "you can walk to the top (%.2f m up)" % (_player.global_position.y - ThirdFloor.FLOOR_Y))
	_player.set_physics_process(true)
	for entry: Array in [[stair, "WayUp", stair.to_global(Vector3(-15.2, 4.05, 22.6)), Vector3.FORWARD], [_floor.east, "Hatch", _floor.east.to_global(Vector3(-31.6, 0.05, 32.4)), Vector3.BACK]]:
		var door := (entry[0] as Node).find_child(entry[1], true, false) as AreaDoor
		_stand(entry[2])
		(_player.get_node("Model") as Node3D).global_rotation.y = 0.0
		await _physics(8)
		_check(_player.focus_target() == door, "%s is in reach" % entry[1])
		if door == stair.find_child("WayUp", true, false):
			_check(door.locked_message == "" and door.target == FloorFour.AREA, "and it goes up to Floor 4")
			continue
		var said: Array[String] = []
		var heard := func(text: String) -> void: said.append(text)
		_player.connect("message", heard)
		door.interact(_player)
		_player.disconnect("message", heard)
		_check(said.size() == 1 and _loader().current == FloorThree.AREA, "and %s stays shut, and says so" % entry[1])


## In a straight line, as the player would. How far short it stopped.
func _walk_to(spot: Vector3) -> float:
	var body := _player as CharacterBody3D
	for k in 400:
		var way := Vector3(spot.x - body.global_position.x, 0.0, spot.z - body.global_position.z)
		if way.length() < 0.15:
			break
		way = way.normalized() * 2.5
		body.velocity = Vector3(way.x, body.velocity.y - 9.8 / 60.0 if not body.is_on_floor() else -0.5, way.z)
		body.move_and_slide()
		await physics_frame
	return body.global_position.distance_to(spot)


## They stop, they stay stopped, they're told, and they start again.
func _check_truce() -> void:
	_stand(_floor.arrival().origin)
	_crew.open_fire()
	for k in _crew._rounds:
		_check(_crew.phase != WarCrew.Phase.TRUCE, "there's fighting first")
		_crew.open_fire()
		_crew._round_over()
	_check(_crew.phase == WarCrew.Phase.TRUCE and _crew._phase_left >= 60.0 and _crew._bell.playing, "then a bell, and it stops (%d s)" % roundi(_crew._phase_left))
	await _seconds(3.0)
	var rounds := {}
	for fighter in _crew.fighters:
		rounds[fighter] = fighter._shots
	await _seconds(12.0)
	_check(_crew.fighters.all(func(f: WarFighter) -> bool: return not f.firing and not f.is_brawling()), "nobody's at it")
	_check(_crew.fighters.all(func(f: WarFighter) -> bool: return not rounds.has(f) or f._shots >= rounds[f]), "nobody fires")
	_crew._phase_left = WarCrew.LAST_ORDERS + 0.5
	await _seconds(1.5)
	_check(_crew._warned and _crew.phase == WarCrew.Phase.TRUCE, "they're told before it's over")
	await _seconds(WarCrew.LAST_ORDERS + 0.5)
	_check(_crew.phase == WarCrew.Phase.FIREFIGHT and _crew._rounds >= WarCrew.ROUNDS.x, "and then it starts again")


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


## Walks somebody round all four sides of the gallery from the stair head.
## Says where they got stuck, or nothing. (Other people move over.)
func _way_round() -> String:
	var space := _floor.get_world_3d().direct_space_state
	var start := _floor.arrival().origin + Vector3(0.0, 0.0, -6.4)
	var queue: Array[Vector2i] = [Vector2i(roundi(start.x * 5.0), roundi(start.z * 5.0))]
	var been := {queue[0]: true}
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + step
			var at := Vector2(next) / 5.0
			var out := maxf(absf(at.x), absf(at.y))
			if been.has(next) or out < ThirdFloor.EDGE_Z or out > ThirdFloor.FACADE_Z:
				continue
			var body := _body(Vector3(at.x, ThirdFloor.FLOOR_Y, at.y), 0.4, 1.5, [])
			body.collision_mask = 1
			been[next] = space.intersect_shape(body, 1).is_empty()
			if been[next]:
				queue.append(next)
	for side in 4:
		var clear := false
		for k in range(roundi(ThirdFloor.EDGE_Z * 5.0), roundi(ThirdFloor.FACADE_Z * 5.0)):
			clear = clear or been.get([Vector2i(0, k), Vector2i(k, 0), Vector2i(0, -k), Vector2i(-k, 0)][side], false)
		if not clear:
			return "(never got to the %s side)" % ["south", "east", "north", "west"][side]
	return ""


func _check_talk() -> void:
	for id: String in FloorThreeLines.CONVERSATIONS:
		_talk_check(id)
	_talk_check("kings_two_stair")
	var spoken: Array[String] = []
	for person: Node3D in (_crew.fighters as Array) + (_crew.people as Array):
		spoken.append(person.get("dialogue_id"))
	for id: String in FloorThreeLines.CONVERSATIONS:
		_check(id in spoken, "somebody says %s" % id)
	_check(Traders.DEFS.has("three_spanner"), "Ma Spanner's got a shop")


## A minute and three quarters of it, watched from the redoubt.
func _check_war() -> void:
	_stand(_floor.kings.to_global(Vector3(11.4, 0.1, 29.0)))
	# (An earlier part may have held it off.)
	_crew._phase_left = minf(_crew._phase_left, 5.0)
	# Half the steps, or it takes longer than it lasts.
	Engine.physics_ticks_per_second = 30
	var started := {WarCrew.Phase.LULL: 0, WarCrew.Phase.FIREFIGHT: 0, WarCrew.Phase.PUSH: 0, WarCrew.Phase.TRUCE: 0}
	var last := -1
	var lost := {WarCrew.KINGS: 0, WarCrew.BOYZ: 0}
	var brawls := 0
	var brawled := false
	var counted := {}
	var hurt := 0.0
	var ducked := false
	var fewest := 99
	var log: Array[String] = []
	for k in 105:
		await _seconds(1.0)
		if _crew.phase != last:
			last = _crew.phase
			started[_crew.phase] += 1
			brawled = false
		for fighter in _crew.fighters:
			if not fighter.is_up() and not counted.has(fighter):
				counted[fighter] = true
				lost[fighter.faction] += 1
				log.append("%d %s" % [k, fighter.name])
			elif fighter.is_up() and fighter.stats.health < fighter.max_health:
				hurt += 1.0
			if fighter.is_up() and fighter.global_position.y < ThirdFloor.FLOOR_Y - 0.5:
				_check(false, "%s fell off (%s)" % [fighter.name, _local(fighter.global_position)])
			ducked = ducked or fighter._low > 0.9
			if fighter.is_brawling() and not fighter.is_engaged() and not brawled:
				brawled = true
				brawls += 1
		fewest = mini(fewest, mini(_crew.side_of(WarCrew.KINGS).size(), _crew.side_of(WarCrew.BOYZ).size()))
	Engine.physics_ticks_per_second = 60
	print("  ", started, " brawls ", brawls, " lost ", lost, " fewest up ", fewest, " ", log)
	_check(started[WarCrew.Phase.FIREFIGHT] >= 2, "they open up on each other again and again")
	_check(brawls >= 1, "and go at each other hand to hand")
	_check(ducked and hurt > 0.0, "they get down behind the bags, and get hit anyway")
	_check(lost[WarCrew.KINGS] + lost[WarCrew.BOYZ] >= 1, "people get killed")
	_check(fewest >= 5, "and neither side runs out")
	_check(not _crew.fighters.any(func(f: WarFighter) -> bool: return f.is_engaged()), "nobody minds you being there")


func _check_sides() -> void:
	var relations: Relations = _player.relations
	var before := relations.standing(WarCrew.BOYZ)
	_toughen()
	_stand(_floor.boyz.to_global(Vector3(0.0, 0.1, 27.4)))
	await _seconds(2.0)
	_check(not _hostile(WarCrew.BOYZ), "you can walk in among the Boyz")
	var boy: WarFighter = _crew.side_of(WarCrew.BOYZ).filter(func(f: WarFighter) -> bool: return not f.is_named and f.piece == "" and f.is_free())[0]
	boy.take_hit(5.0, _player, Vector3.FORWARD)
	await _seconds(1.5)
	_check(_hostile(WarCrew.BOYZ), "hit one and they turn on you")
	_check(not _hostile(WarCrew.KINGS), "the Kings don't")
	_check(relations.standing(WarCrew.BOYZ) == before + WarCrew.FIGHT_STANDING, "it costs you with the Boyz, once")
	_check(relations.standing(WarCrew.KINGS) > 0, "and the Kings like it")
	var health: float = _player.stats.health
	_stand(_floor.boyz.to_global(Vector3(-0.6, 0.1, 20.6)))
	await _seconds(8.0)
	_check(_player.stats.health < health, "and they can hurt you (%d)" % roundi(health - _player.stats.health))
	await _fresh()


func _check_chair() -> void:
	_quiet()
	var chair: BoozerPatron = _crew._chair
	_stand(chair.global_position + _floor.boyz.global_basis * Vector3(1.4, 0.1, 1.0))
	await _seconds(0.5)
	DialogueBox.open_for(chair, _player)
	_crew.dialogue_action("three_free_chair", _player)
	var box := get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	box._go("freed")
	box.close()
	_check(DialogueState.has_flag(WarCrew.FREED), "you can cut Orrin Vale loose")
	_stand(_floor.kings.to_global(Vector3(8.0, 0.1, 30.0)))
	await _seconds(1.0)
	_check(_floor.kings.to_local(chair.global_position).z > 34.0, "and he turns up with the tenants")
	await _fresh()


func _check_memory() -> void:
	var box: KingsStash = _boxes()[0]
	var key := box.save_key()
	box.contents.clear()
	box.searched = true
	_crew.jakob.take_hit(99999.0, _player, Vector3.FORWARD)
	await _seconds(0.3)
	_check(DialogueState.has_flag(WarCrew.JAKOB_DEAD), "Jakob can be killed")
	await _leave()
	_check((get_first_node_in_group(FloorThreeFronts.GROUP) as Node3D).visible, "the likeness is back from below")
	_check(FloorThree.state.has(key), "what's taken is remembered")
	await _go_up()
	var again: Array = _boxes().filter(func(each: KingsStash) -> bool: return each.save_key() == key)
	_check(again.size() == 1 and again[0].contents.is_empty(), "%s is still empty" % key)
	_check(not _crew.jakob.is_up() and _crew.tannis.is_up(), "Jakob's still dead, and Tannis isn't")
	SaveGame.prepare_new()
	SaveGame.begin_run()
	_check(FloorThree.state.is_empty(), "a new run starts clean")


func _hostile(side: String) -> bool:
	return _crew.fighters.any(func(f: WarFighter) -> bool: return f.faction == side and f.is_engaged())


## How a fight's going only shows from close to.
func _check_labels() -> void:
	var plates := root.find_children("*", "CanvasLayer", true, false).filter(func(node: Node) -> bool: return node is Nameplates)[0] as Nameplates
	var who: WarFighter = _crew.side_of(WarCrew.KINGS)[0]
	_quiet()
	for gap: float in [12.0, 3.0]:
		_stand(who.global_position + Vector3(0.0, 0.0, gap))
		_player.set_physics_process(false)
		var before := who.find_children("*", "Label3D", true, false).size()
		CombatText.popup(who, "7", Color.WHITE)
		var shown := who.find_children("*", "Label3D", true, false).size() > before
		_check(shown == (gap < CombatText.SEEN_FROM), "a hit %d m away %s a number" % [gap, "has" if shown else "hasn't"])
	_player.set_physics_process(true)
	# Stood back from it, with them at each other's throats.
	_stand(_floor.arrival().origin)
	_crew.push()
	var far := 0
	var fights := 0
	for k in 900:
		await process_frame
		for fighter in _crew.fighters:
			fights += int(fighter.is_brawling())
			var entry: Dictionary = plates._entries.get(fighter, {})
			var gap := fighter.global_position.distance_to(_player.global_position)
			if not entry.is_empty() and (entry["plate"] as Nameplate)._wanted and gap > Nameplates.PLATE_RANGE * Nameplates.RANGE_SLACK:
				far += 1
	_check(far == 0 and fights > 0, "nobody's label shows from across the floor (%d fighting, %d shown)" % [fights, far])


## Nobody shooting for a while.
func _quiet() -> void:
	_crew.cease_fire()
	_crew._phase_left = 999.0


func _fresh() -> void:
	await _leave()
	FloorThree.state = {}
	_player.relations.set_standing(WarCrew.KINGS, 0)
	_player.relations.set_standing(WarCrew.BOYZ, 0)
	await _go_up()


## Every line goes somewhere that exists.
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
		_check(false, "can walk to %s (%s, stops %.1f m short)" % [what, _local(to), short])


## Tries standing round it on each side.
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


## Enough health to stand there while eight Kings hit you.
func _toughen() -> void:
	_player.stats.max_health = 100000.0
	_player.stats.health = 100000.0


func _boxes() -> Array[KingsStash]:
	var result: Array[KingsStash] = []
	for node in _floor.find_children("*", "Area3D", true, false):
		if node is KingsStash:
			result.append(node)
	return result


# --- Pictures ------------------------------------------------------------------------

func _film() -> void:
	var stage := StairClimb.new()
	current_scene.add_child(stage)
	stage.set_up(_floor, _player)
	for along in FILM:
		var from := stage.floor_three.get_meta("along", 0.1) as float
		for k in 24:
			stage.move(lerpf(from, along, (k + 1) / 24.0), 1.0 / 20.0)
			await _frames(1)
		stage.floor_three.set_meta("along", along)
		stage.blink = 0.0
		var called := "film-%02d" % roundi(along * 100.0)
		if _wants("film") or _wants(called):
			await _still(called)
	stage.finish()
	stage.queue_free()
	await _frames(2)


func _still(called: String, drawn := 4) -> void:
	RenderingServer.render_loop_enabled = true
	await _frames(drawn)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_shots.path_join(called + ".png"))
	print("saved %s, %d draw calls" % [called, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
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
	(_player as CollisionObject3D).collision_layer = 0
	for shot: Array in SHOTS:
		if _only != "" and not Array(_only.split(",")).any(func(start: String) -> bool: return (shot[0] as String).begins_with(start)):
			continue
		var frame := Transform3D.IDENTITY
		if shot[1] == K:
			frame = _floor.kings.global_transform
		elif shot[1] == E:
			frame = _floor.east.global_transform
		elif shot[1] == V:
			frame = _floor.west.global_transform
		elif shot[1] == B:
			frame = _floor.boyz.global_transform
		else:
			frame.origin.y = ThirdFloor.FLOOR_Y
		var from: Vector3 = frame * (shot[2] as Vector3)
		_player.global_position = Vector3(from.x, from.y - 1.6, from.z)
		_camera.look_at_from_position(from, frame * (shot[3] as Vector3))
		if _crew.phase == WarCrew.Phase.LULL:
			_crew.open_fire()
		await _seconds(1.2)
		await _still(shot[0])


	if _wants("action"):
		await _shoot_the_shooting()
		await _shoot_the_brawl()


## Over the shoulder of one from each side, as he fires.
func _shoot_the_shooting() -> void:
	for side: String in [WarCrew.KINGS, WarCrew.BOYZ]:
		_crew.open_fire()
		_crew._phase_left = 60.0
		var south := 1.0 if side == WarCrew.KINGS else -1.0
		var who: WarFighter = _crew.side_of(side).filter(func(f: WarFighter) -> bool: return f.piece == "rattler" and absf(f.global_position.z) < 21.0)[0]
		var at := who.post + Vector3(south * 1.3, 1.75, south * 2.0)
		_player.global_position = at + Vector3.DOWN * 1.6
		_camera.look_at_from_position(at, who.post + Vector3(south * -1.2, 1.1, south * -5.0))
		for k in 1800:
			var before := who._shots
			await physics_frame
			if who._up and who._shots < before and who._raise > 0.8:
				break
		await _still("50-firing-" + side, 1)


## The nearest thing to a referee.
func _shoot_the_brawl() -> void:
	_player.global_position = Vector3(19.0, ThirdFloor.FLOOR_Y + 0.2, 9.0)
	_crew.push()
	for k in 1500:
		await physics_frame
		if _crew._met:
			break
	await _seconds(2.5)
	for k in 3:
		await _seconds(1.0)
		var middle := Vector3.ZERO
		for fighter in _crew._pushing:
			middle += fighter.global_position / _crew._pushing.size()
		_camera.look_at_from_position(Vector3(20.7, middle.y + 1.9, middle.z + 3.6), middle + Vector3.UP * 0.9)
		await _still("51-brawl-%d" % k)


# --- Helpers -------------------------------------------------------------------------

func _local(at: Vector3) -> Vector3:
	return (at - Vector3(0.0, ThirdFloor.FLOOR_Y, 0.0)).snappedf(0.01)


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
