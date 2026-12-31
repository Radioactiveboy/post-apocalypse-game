extends SceneTree
## Checks Floor 2 (FloorTwo) in the real game scene: everyone's standing on
## a floor, everything's in reach, the Kings can walk to each other, what
## they'll stand for in the distillery and out of their boxes, the King, the
## stair to Floor 3 and what's remembered. Exits with 1 if anything's wrong.
## With a real renderer it can save pictures too:
##
##     godot --headless --path . --script res://tools/world/check_floor_two.gd
##     godot --path . --script res://tools/world/check_floor_two.gd -- shots=/tmp/f2-shots
##     (and again with --rendering-method gl_compatibility)
##
## "only=" picks parts, or the shots whose names start with them, by comma.

const Q := "quarter"
const S := "stair"
const R := "rows"
const P := "shop"
const W := "world"
const SHOTS: Array = [
	["00-arrival", Q, Vector3(-6.4, 2.1, -20.0), Vector3(0.6, 1.5, -17.6)],
	["00-landing", Q, Vector3(-3.6, 1.8, -19.2), Vector3(4.0, 1.7, -19.2)],
	["00-over", Q, Vector3(-3.6, 1.9, -18.2), Vector3(-0.6, 2.4, 17.0)],
	["01-breach", Q, Vector3(18.1, 1.8, -1.6), Vector3(23.0, 1.3, -8.0)],
	["02-barrack", Q, Vector3(22.6, 2.2, 7.6), Vector3(33.0, 1.0, -10.0)],
	["03-barrack-fire", Q, Vector3(29.4, 1.8, -6.4), Vector3(25.0, 0.8, -10.4)],
	["04-junkies", Q, Vector3(29.2, 1.8, -12.4), Vector3(24.0, 0.4, -17.4)],
	["05-pins", Q, Vector3(30.2, 1.7, -14.4), Vector3(36.4, 1.1, -16.8)],
	["06-iron", Q, Vector3(30.4, 1.7, -2.6), Vector3(23.4, 1.0, 1.6)],
	["07-sofa", Q, Vector3(33.0, 1.7, 8.6), Vector3(38.0, 0.9, 7.6)],
	["08-barrack-back", Q, Vector3(39.6, 2.0, -17.0), Vector3(26.0, 1.2, 2.0)],
	["09-hole", Q, Vector3(31.4, 1.7, 3.6), Vector3(35.6, 2.9, -0.6)],
	["10-gate", Q, Vector3(-4.6, 1.8, 17.8), Vector3(0.2, 1.8, 21.4)],
	["11-still-in", Q, Vector3(-0.6, 1.8, 22.6), Vector3(-1.0, 1.8, 40.0)],
	["12-stills", Q, Vector3(-3.4, 1.9, 29.0), Vector3(-15.0, 2.2, 34.0)],
	["13-vats", Q, Vector3(-5.6, 2.2, 38.6), Vector3(-16.0, 1.6, 27.0)],
	["18c-bunks", Q, Vector3(-9.4, 1.9, 39.8), Vector3(-8.0, 0.6, 43.4)],
	["14-labs", Q, Vector3(1.6, 1.9, 28.0), Vector3(8.0, 1.0, 25.6)],
	["14b-curtain", Q, Vector3(2.0, 1.7, 29.4), Vector3(5.4, 1.2, 27.6)],
	["15b-behind", Q, Vector3(7.0, 1.7, 30.4), Vector3(3.6, 1.2, 27.4)],
	["15c-row", Q, Vector3(0.6, 1.8, 24.0), Vector3(5.0, 1.2, 38.0)],
	["15d-reactor", Q, Vector3(5.6, 1.7, 25.3), Vector3(7.8, 1.05, 24.1)],
	["15e-packing", Q, Vector3(4.6, 1.75, 38.9), Vector3(7.8, 0.95, 37.9)],
	["15f-boil", Q, Vector3(5.2, 1.7, 28.4), Vector3(7.8, 0.9, 29.4)],
	["15-lab", Q, Vector3(4.4, 1.7, 33.2), Vector3(7.9, 1.1, 34.4)],
	["16-king", Q, Vector3(-0.6, 1.7, 34.6), Vector3(-0.6, 1.5, 41.4)],
	["17-king-close", Q, Vector3(0.6, 1.9, 37.8), Vector3(-0.7, 1.75, 41.2)],
	["18b-back", Q, Vector3(-4.0, 2.4, 38.6), Vector3(-12.0, 0.8, 43.6)],
	["18-still-back", Q, Vector3(5.0, 2.4, 43.6), Vector3(-6.0, 1.6, 26.0)],
	["20-long-hall", Q, Vector3(27.8, 1.8, 26.6), Vector3(27.9, 1.4, 10.0)],
	["21-back-hall", Q, Vector3(10.4, 1.8, 28.8), Vector3(28.0, 1.3, 28.8)],
	["22-alley", Q, Vector3(12.0, 1.8, 31.0), Vector3(11.6, 0.9, 41.4)],
	["23-alley-door", Q, Vector3(12.6, 1.8, 42.9), Vector3(8.4, 1.1, 43.4)],
	["24-east-door", Q, Vector3(9.4, 1.8, 17.8), Vector3(13.4, 1.6, 21.4)],
	["25-drying-out", Q, Vector3(25.8, 1.8, 10.9), Vector3(21.9, 0.6, 14.8)],
	["26-osk", Q, Vector3(26.0, 1.8, 21.8), Vector3(22.6, 1.0, 17.4)],
	["27-pin-store", Q, Vector3(29.9, 1.8, 13.4), Vector3(36.0, 1.0, 12.8)],
	["28-tally", Q, Vector3(30.2, 1.8, 21.6), Vector3(36.8, 1.1, 18.8)],
	["29-crown", Q, Vector3(29.9, 1.8, 24.0), Vector3(36.0, 0.9, 28.6)],
	["30-mess", Q, Vector3(23.9, 1.8, 30.9), Vector3(18.0, 1.0, 35.6)],
	["31-burned", Q, Vector3(20.9, 1.8, 26.9), Vector3(16.0, 0.8, 23.0)],
	["40-stair3", S, Vector3(2.4, 1.8, 17.8), Vector3(-0.8, 1.8, 24.0)],
	["41-stair3-close", S, Vector3(-0.2, 1.7, 20.8), Vector3(-1.2, 1.9, 26.6)],
	["50-atrium", W, Vector3(-16.0, 18.4, 14.0), Vector3(16.0, 16.4, -14.0)],
	["53-shut", Q, Vector3(18.4, 1.7, 2.6), Vector3(21.2, 1.2, 0.4)],
	["54-shut-in", Q, Vector3(-14.6, 1.8, 25.0), Vector3(-13.0, 1.2, 21.4)],
	["55-shut-east", Q, Vector3(-9.6, 1.7, 17.9), Vector3(-9.8, 1.2, 21.2)],
	["60-rail", Q, Vector3(-9.6, 1.6, 20.4), Vector3(-7.6, 0.9, 18.0)],
	["61-pillar", Q, Vector3(-3.0, 1.7, 18.6), Vector3(-5.6, 1.4, 21.0)],
	["62-corner", Q, Vector3(17.0, 1.7, 17.4), Vector3(19.8, 1.2, 20.6)],
	["63-partition", Q, Vector3(27.0, 1.7, -4.8), Vector3(29.4, 1.3, -2.9)],
	["64-hall-wall", Q, Vector3(28.4, 1.7, 13.4), Vector3(26.4, 1.2, 10.6)],
	["70-toll", Q, Vector3(35.6, 1.8, -4.2), Vector3(40.0, 1.35, -0.6)],
	["71-toll-close", Q, Vector3(37.5, 1.65, -0.2), Vector3(41.6, 1.35, -0.6)],
	["70b-sandbags", Q, Vector3(37.0, 1.35, -3.5), Vector3(38.5, 0.3, -2.9)],
	["70c-sandbags-side", Q, Vector3(37.2, 1.5, -1.0), Vector3(38.4, 0.6, -3.2)],
	["70d-still-gate", Q, Vector3(0.6, 1.6, 26.8), Vector3(2.1, 0.6, 24.6)],
	["70e-post", Q, Vector3(2.6, 1.7, -18.3), Vector3(4.4, 0.6, -17.0)],
	["70f-barrack-bags", Q, Vector3(31.8, 1.7, -14.6), Vector3(33.2, 0.3, -16.3)],
	["70g-stair3-bags", S, Vector3(0.0, 1.6, 21.9), Vector3(2.6, 0.3, 23.1)],
	["72-bay", Q, Vector3(42.0, 1.8, 5.4), Vector3(44.4, 1.3, -3.6)],
	["73-shaft", Q, Vector3(42.3, 1.7, 0.6), Vector3(45.6, 0.9, 0.0)],
	["74-from-behind", Q, Vector3(41.0, 2.3, -4.6), Vector3(37.0, 0.9, 0.6)],
	["80-east-way", R, Vector3(5.6, 1.8, 18.6), Vector3(6.0, 1.5, 26.0)],
	["81-hall", R, Vector3(5.2, 1.8, 28.6), Vector3(24.0, 1.3, 28.9)],
	["81b-hall-back", R, Vector3(27.6, 1.8, 29.2), Vector3(8.0, 1.3, 28.8)],
	["82-marta", R, Vector3(20.8, 1.8, 26.9), Vector3(16.4, 0.9, 22.2)],
	["83-hit", R, Vector3(25.4, 1.8, 26.9), Vector3(24.6, 0.8, 22.4)],
	["84-hask", R, Vector3(8.0, 1.8, 31.0), Vector3(12.6, 0.9, 35.8)],
	["85-held", R, Vector3(20.0, 1.8, 31.0), Vector3(15.2, 0.9, 35.8)],
	["86-shared", R, Vector3(27.9, 1.8, 31.0), Vector3(22.2, 0.8, 35.8)],
	["87-etta", R, Vector3(-14.2, 1.8, 24.2), Vector3(-19.4, 1.0, 23.6)],
	["88-gone", R, Vector3(-6.1, 1.8, 26.9), Vector3(-10.0, 0.8, 22.2)],
	["89-west-way", R, Vector3(-12.1, 1.8, 18.8), Vector3(-12.1, 1.4, 28.6)],
	["90-run", R, Vector3(5.6, 1.7, 35.4), Vector3(-8.0, 1.3, 35.4)],
	["91-boiler", R, Vector3(0.9, 1.8, 36.9), Vector3(-3.6, 1.0, 41.8)],
	["92-pumps", R, Vector3(41.9, 1.8, 27.9), Vector3(35.6, 1.0, 23.6)],
	["93-run-court", R, Vector3(46.4, 1.7, 27.8), Vector3(46.4, 1.3, 13.0)],
	["94-switches", R, Vector3(50.9, 1.8, -2.1), Vector3(54.8, 1.0, 2.6)],
	["95-gate", R, Vector3(46.9, 1.7, -10.4), Vector3(44.4, 1.2, -11.8)],
	["96-sabos-front", R, Vector3(10.2, 1.7, 17.8), Vector3(12.5, 1.5, 21.4)],
	["97-south-gallery", R, Vector3(15.6, 1.9, 18.4), Vector3(4.0, 1.5, 21.0)],
	["98-across", R, Vector3(6.0, 2.4, -17.4), Vector3(6.0, 1.6, 21.0)],
	["s1-shop", P, Vector3(-3.3, 1.75, -0.5), Vector3(1.6, 1.0, -5.4)],
	["s2-kings-shelf", P, Vector3(-0.8, 1.7, -4.2), Vector3(4.0, 1.2, -2.6)],
	["s3-counter", P, Vector3(1.9, 1.6, -3.0), Vector3(0.7, 1.25, -6.4)],
	["s4-back-room", P, Vector3(-2.7, 1.65, -4.2), Vector3(-3.1, 0.9, -7.8)],
	["s5-door", P, Vector3(2.6, 1.8, -4.3), Vector3(-2.0, 1.1, -0.4)],
	["99-signs", R, Vector3(5.8, 1.7, 26.6), Vector3(5.6, 1.9, 30.6)],
	["52-doors", Q, Vector3(18.0, 1.8, 9.0), Vector3(21.4, 1.5, 4.0)],
	["65-hall-box", Q, Vector3(27.5, 1.6, 9.6), Vector3(29.3, 1.7, 11.4)],
	["66-hall-pipes", Q, Vector3(27.0, 1.8, 13.4), Vector3(29.3, 2.7, 10.6)],
	["51-gallery-north", W, Vector3(10.0, 17.0, -19.4), Vector3(-6.0, 16.6, -21.0)],
	# Last, as it's still night after it.
	["79-bunks-night", Q, Vector3(-9.4, 1.9, 39.8), Vector3(-8.0, 0.6, 43.4)],
]

var _shots := ""
var _only := ""
var _failed := 0
var _player: Node3D
var _floor: FloorTwo
var _quarter: KingsQuarter
var _crew: KingsCrew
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
	if _shots == "":
		_check(_front_showing(), "the gaps are sheeted over from below")
	await _go_up()
	if _shots != "":
		await _take_shots()
		quit(0)
		return
	for part: Array in [["place", _check_place], ["talk", _check_talk], ["gate", _check_gate], ["curtains", _check_curtains], ["still", _check_still], ["boxes", _check_boxes], ["theft", _check_theft], ["rounds", _check_rounds], ["night", _check_night], ["fight", _check_fight], ["south", _check_south], ["toll", _check_toll], ["shop", _check_shop], ["memory", _check_memory]]:
		if _only == "" or part[0] in _only.split(","):
			print("- ", part[0])
			await part[1].call()
	print("Floor 2: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _go_up() -> void:
	var loader := current_scene.get_node("AreaLoader") as AreaLoader
	root.disable_3d = true
	loader.travel(FloorTwo.AREA)
	while loader.is_busy():
		await process_frame
	root.disable_3d = false
	_find_floor()
	await _physics(5)


func _find_floor() -> void:
	_floor = current_scene.find_child("FloorTwo", true, false) as FloorTwo
	_quarter = _floor.quarter
	_crew = _floor.crew


func _leave() -> void:
	var loader := current_scene.get_node("AreaLoader") as AreaLoader
	loader.leave()
	while loader.is_busy():
		await process_frame
	await _frames(3)


func _front_showing() -> bool:
	return (get_first_node_in_group(FloorTwoFronts.GROUP) as Node3D).visible


func _check_place() -> void:
	_check(not _front_showing(), "and open once you're up")
	_check(_in_view_on_arrival() >= 2, "there are Kings in plain sight as you come out of the doors")
	# Nobody's floating, sunk or inside anything.
	var space := _floor.get_world_3d().direct_space_state
	for person: Node3D in (_crew.guards as Array) + (_crew.people as Array):
		var at := person.global_position
		var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.9, at + Vector3.DOWN * 0.6)
		ray.exclude = [(person as CollisionObject3D).get_rid()]
		var hit := space.intersect_ray(ray)
		var seated: bool = person is BoozerPatron and (person as BoozerPatron).seat > 0.0
		var lying := (person as CollisionObject3D).collision_layer == 0
		if hit.is_empty() or (not seated and not lying and absf((hit["position"] as Vector3).y - at.y) > 0.12):
			_check(false, "%s is standing on something (%s, floor %s)" % [person.name, _local(at), hit.get("position", "none")])
		if not seated and not lying:
			var shape := CapsuleShape3D.new()
			shape.radius = 0.26
			shape.height = 1.4
			var body := PhysicsShapeQueryParameters3D.new()
			body.shape = shape
			body.transform.origin = at + Vector3.UP * 1.0
			body.exclude = [(person as CollisionObject3D).get_rid()]
			var blocks := space.intersect_shape(body, 4)
			if not blocks.is_empty():
				_check(false, "%s has room (%s, against %s)" % [person.name, _local(at), (blocks[0]["collider"] as Node).get_path()])
	_check(_way_round() == "", "you can walk right round the gallery without squeezing past anyone %s" % _way_round())
	# Every King can get to the way in, on the one mesh.
	var map := _crew.nav_map()
	for i in 30:
		if NavigationServer3D.map_get_iteration_id(map) > 0:
			break
		await _physics(1)
	var landing := _floor.arrival().origin
	for guard in _crew.guards:
		_check_walk(map, landing, guard.global_position, guard.name)
	for grid: RoomGrid in [_quarter, _floor.south]:
		for i in grid.areas.size():
			var room: Rect2 = grid.rect(i)
			if grid.areas[i][0] != "LiftBay":  # Shut (_check_toll).
				_check_walk(map, landing, grid.to_global(Vector3(room.get_center().x, 0.0, room.get_center().y)), grid.areas[i][0], 2.6)
	# Everything with things in it can be got at.
	for box in _boxes() + _boxes(_floor.south):
		if not await _in_reach(box):
			_check(false, "%s in reach at %s" % [box.name, _local(box.global_position)])
	_check(_boxes().size() >= 12, "%d places to search" % _boxes().size())


## Kings near the doors, ahead of the way you're facing, with nothing between.
func _in_view_on_arrival() -> int:
	var arrival := _floor.arrival()
	var eye := arrival.origin + Vector3.UP * 1.6
	var seen := 0
	for guard in _crew.guards:
		var to := guard.global_position + Vector3.UP * 1.5 - eye
		if to.length() > 9.0 or (-arrival.basis.z).angle_to(to) > deg_to_rad(50.0):
			continue
		var ray := PhysicsRayQueryParameters3D.create(eye, eye + to)
		ray.exclude = [guard.get_rid(), (_player as CollisionObject3D).get_rid()]
		if _floor.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			seen += 1
	return seen


## Walks somebody with their elbows out round all four sides of the gallery
## from the stair doors. Says where they got stuck, or nothing.
func _way_round() -> String:
	var space := _floor.get_world_3d().direct_space_state
	var shape := CapsuleShape3D.new()
	shape.radius = 0.5
	shape.height = 1.5
	var body := PhysicsShapeQueryParameters3D.new()
	body.shape = shape
	body.exclude = [(_player as CollisionObject3D).get_rid()]
	var start := _quarter.to_local(_floor.arrival().origin)
	var queue: Array[Vector2i] = [Vector2i(roundi(start.x * 5.0), roundi(start.z * 5.0))]
	var been := {queue[0]: true}
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + step
			var at := Vector2(next) / 5.0
			var out := maxf(absf(at.x), absf(at.y))
			if been.has(next) or out < SecondFloor.EDGE_Z or out > SecondFloor.FACADE_Z:
				continue
			body.transform.origin = _quarter.to_global(Vector3(at.x, 1.05, at.y))
			been[next] = space.intersect_shape(body, 1).is_empty()
			if been[next]:
				queue.append(next)
	for side in 4:
		var clear := false
		for k in range(roundi(SecondFloor.EDGE_Z * 5.0), roundi(SecondFloor.FACADE_Z * 5.0)):
			var spot: Vector2i = [Vector2i(0, k), Vector2i(k, 0), Vector2i(0, -k), Vector2i(-k, 0)][side]
			clear = clear or been.get(spot, false)
		if not clear:
			return "(never got to the %s side)" % ["east", "north", "west", "south"][side]
	# Both ways past the Kings at the doors, not just the long way about.
	for x: float in [2.0, 4.4]:
		var clear := false
		for k in range(roundi(SecondFloor.EDGE_Z * 5.0), roundi(SecondFloor.FACADE_Z * 5.0)):
			clear = clear or been.get(Vector2i(roundi(x * 5.0), -k), false)
		if not clear:
			return "(stuck at the post, x %.1f)" % x
	return ""


func _check_walk(map: RID, from: Vector3, to: Vector3, what: String, near := 1.2) -> void:
	var path := NavigationServer3D.map_get_path(map, from, to, true)
	var short := 99.0 if path.is_empty() else Vector2(path[-1].x - to.x, path[-1].z - to.z).length()
	if short > near:
		_check(false, "can walk to %s (%s, stops %.1f m short)" % [what, _local(to), short])


## Tries standing round it on each side.
func _in_reach(target: Node3D) -> bool:
	var space := _player.get_world_3d().direct_space_state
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


func _check_talk() -> void:
	var lines := FloorTwoLines.CONVERSATIONS.keys() + SouthLines.CONVERSATIONS.keys()
	for id: String in lines:
		_talk_check(id)
	var spoken: Array[String] = []
	for person: Node3D in (_crew.guards as Array) + (_crew.people as Array):
		var id: String = person.get("dialogue_id")
		if id != "":
			spoken.append(id)
	for id: String in lines:
		_check(id in spoken or id == KingsTheft.TALK, "somebody says %s" % id)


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


## Slate stops you on the way in, says why, and you can't slip past him.
func _check_gate() -> void:
	var slate: KingsSentry = _crew.get_node("F2GateLeft")
	DialogueState.clear_flag(KingsCrew.PASS_FLAG)
	DialogueState.clear_flag("kings_gate_told")
	_put(Vector3(-0.6, 0.1, 18.8))
	await _physics(30)
	_check(_box() == null or not _box().is_open(), "you can walk past the King's gate")
	_put(Vector3(-0.6, 0.1, 20.8))
	await _physics(30)
	_check(_box() != null and _box().is_open() and slate.in_conversation, "step up to it and Slate stops you")
	_check(DialogueState.has_flag("kings_gate_told"), "and tells you the first time")
	_check(_quarter.to_local(_player.global_position).z < KingsCrew.GATE_Z.x, "from back outside it (%s)" % _local(_player.global_position))
	_box().close()
	await _physics(5)
	_put(Vector3(1.0, 0.1, 21.4))
	await _physics(30)
	_check(_box().is_open(), "and again if you try it again")
	_box()._go("held_menu")
	var choices: Array = _box()._choices
	for n in choices.size():
		if choices[n][0].get("do", "") == "gate_dare":
			_box()._pick(n)
			break
	_box().close()
	await _physics(5)
	_put(Vector3(-0.6, 0.1, 21.4))
	await _physics(30)
	_check(not _box().is_open(), "you can go in anyway if you tell him so")
	_put(Vector3(-0.6, 0.1, 6.0))
	_crew._dared = false
	DialogueState.set_flag(KingsCrew.PASS_FLAG)
	_put(Vector3(-0.6, 0.1, 18.8))
	await _physics(10)
	_put(Vector3(-0.6, 0.1, 21.4))
	await _physics(30)
	_check(not _box().is_open(), "with a pass he lets you by")
	await _fresh()


func _box() -> DialogueBox:
	return get_first_node_in_group(DialogueBox.GROUP) as DialogueBox


## The curtains give when you walk through, and hang still again after.
func _check_curtains() -> void:
	var curtains := _quarter.find_children("Curtain*", "Node3D", true, false).filter(func(node: Node) -> bool: return node is StripCurtain)
	_check(curtains.size() == 4, "%d labs have a curtain" % curtains.size())
	var curtain: StripCurtain = curtains[0]
	DialogueState.set_flag(KingsCrew.PASS_FLAG)
	_player.global_position = curtain.to_global(Vector3(0.0, 0.0, -1.0)) * Vector3(1, 0, 1) + Vector3.UP * (SecondFloor.FLOOR_Y + 0.1)
	await _frames(5)
	var most := 0.0
	var gone := 0.0
	while gone < 2.0:
		await _frames(1)
		var step := minf(root.get_process_delta_time(), 0.05) * 3.5
		_player.global_position += curtain.global_basis.z * step
		gone += step
		most = maxf(most, absf(curtain.swing()))
	_check(most > 0.03, "a curtain swings when you go through it (%.2f m)" % most)
	await _seconds(6.0)
	_check(absf(curtain.swing()) < 0.02, "and hangs still after")
	await _fresh()


func _check_still() -> void:
	var standing: int = _player.relations.standing(KingsCrew.FACTION)
	DialogueState.set_flag(KingsCrew.PASS_FLAG)
	_put(Vector3(-0.6, 0.1, 29.0))
	await _seconds(KingsCrew.WARNING_TIME + 3.0)
	_check(_crew.in_distillery() and not _anyone_engaged(), "with a pass you can stand about in the distillery")
	DialogueState.clear_flag(KingsCrew.PASS_FLAG)
	await _seconds(2.0)
	_check(_crew._warned > 0.0 and not _anyone_engaged(), "without one you're warned first")
	_put(Vector3(-0.6, 0.1, 18.6))
	await _seconds(KingsCrew.WARNING_TIME + 1.0)
	_check(not _anyone_engaged(), "and left alone if you go")
	_put(Vector3(-0.6, 0.1, 29.0))
	_toughen()
	for i in 40:
		if _crew.king.is_engaged():
			break
		await _seconds(0.25)
	_check(_crew.king.is_engaged(), "stay, and the King gets up")
	_check(not _crew.guards.any(func(g: KingsSentry) -> bool: return g.crew == KingsCrew.BARRACK and g.is_engaged()), "the barrack doesn't hear it")
	_check(_player.relations.standing(KingsCrew.FACTION) == standing + KingsCrew.FIGHT_STANDING, "it costs you with the Kings once")
	await _fresh()


func _check_boxes() -> void:
	var theirs: Array = _boxes().filter(func(box: KingsStash) -> bool: return box.is_theirs)
	_check(theirs.size() >= 8 and theirs.size() < _boxes().size(), "%d of %d boxes are the Kings'" % [theirs.size(), _boxes().size()])
	var guard: KingsSentry = _crew.get_node("F2PinMan")
	var box: KingsStash
	for each: KingsStash in theirs:
		if box == null or each.global_position.distance_to(guard.global_position) < box.global_position.distance_to(guard.global_position):
			box = each
	_put(Vector3(-0.6, 0.1, 18.6))
	await _physics(20)
	box.contents.clear()
	await _seconds(0.6)
	_check(not _anyone_engaged(), "unseen, nobody minds")
	box.contents = {"kronos": 1}
	await _seconds(0.4)
	_player.global_position = guard.global_position + guard.lurk_facing * 2.0 + Vector3.UP * 0.1
	await _physics(20)
	box.contents.clear()
	await _seconds(0.6)
	_check(guard.is_engaged(), "seen, the pin man goes for you (from %s, %s)" % [_local(box.global_position), box.name])
	await _fresh()


## Robbing the King with his back to you, being told to take your hand out of
## it, and what comes of it when nobody saw.
func _check_theft() -> void:
	var coffer: KingsStash = _boxes().filter(func(each: KingsStash) -> bool: return each.label == "King's coffer")[0]
	var king := _crew.king
	DialogueState.set_flag(KingsCrew.PASS_FLAG)
	_toughen()
	_put(Vector3(2.9, KingsDistillery.DAIS_Y + 0.1, 40.5))
	king.beat = []
	await _physics(20)
	king._model.snap_facing(Vector3(king.global_position - _player.global_position) * Vector3(1, 0, 1))
	king.lurk_facing = -king._model.global_basis.z
	LootMenu.open_for(coffer, _player)
	await _seconds(0.5)
	_check(_crew.theft._told_off == coffer and not _anyone_engaged(), "go in the King's coffer and you're told to get out of it")
	coffer.take("imperial_kin", 20, _player.inventory)
	(get_first_node_in_group(LootMenu.GROUP) as LootMenu).close()
	await _seconds(0.5)
	_check(king.is_engaged(), "take from it behind the King's back and he goes for you")
	_check(_crew.theft.owed(KingsCrew.STILL) == 0, "and that's it settled")
	await _fresh()
	# Nobody there to see: it's missed, and then you're asked.
	for way_out: String in ["theft_pay", "theft_deny", "caught", "leave"]:
		var box: KingsStash = _boxes().filter(func(each: KingsStash) -> bool: return each.label == "Crown's locker")[0]
		_put(Vector3(-0.6, 0.1, 18.6))
		await _physics(20)
		_player.inventory.add("imperial_kin", 500)
		_player.inventory.remove("kronos", _player.inventory.count("kronos"))
		box.take("imperial_kin", 30, _player.inventory)
		if way_out == "caught":
			box.take("kronos", 1, _player.inventory)
		await _seconds(0.5)
		var due := 30 if way_out != "caught" else 30 + Items.value("kronos")
		_check(not _anyone_engaged() and _crew.theft.owed(KingsCrew.HALLS) == due, "%s: taken unseen, %d Kin gone" % [way_out, due])
		_crew.theft._missed_in[KingsCrew.HALLS] = 0.1
		await _seconds(0.5)
		var guard: KingsSentry = _crew.get_node("F2TallysMan")
		_player.global_position = guard.global_position + guard.lurk_facing * 2.0 + Vector3.UP * 0.1
		await _seconds(0.6)
		_check(_box() != null and _box().is_open() and guard.in_conversation, "a man off that post stops you")
		var kin: int = _player.inventory.count("imperial_kin")
		if way_out == "leave":
			_box().close()
		else:
			var action := "theft_deny" if way_out == "caught" else way_out
			for n in _box()._choices.size():
				if _box()._choices[n][0].get("do", "") == action:
					_box()._pick(n)
					break
			if way_out == "theft_pay":
				_check(_player.inventory.count("imperial_kin") == kin - due, "it costs what it was worth")
			_box().close()
		await _seconds(0.5)
		var fights: bool = way_out in ["caught", "leave"]
		_check(guard.is_engaged() == fights and _crew.theft.owed(KingsCrew.HALLS) == 0, "%s: %s" % [way_out, "he goes for you" if fights else "he lets you go"])
		_check(guard.dialogue_id != KingsTheft.TALK, "and has his own say back")
		await _fresh()


## Everywhere anyone goes has room to stand and a way there, and they go.
func _check_rounds() -> void:
	var space := _floor.get_world_3d().direct_space_state
	var everyone := _crew.bodies()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.24
	shape.height = 1.4
	var body := PhysicsShapeQueryParameters3D.new()
	body.shape = shape
	body.exclude = everyone
	await _physics(30)
	var places := 0
	for person: Node3D in (_crew.guards as Array) + (_crew.people as Array):
		var stops: Array = []
		if person is KingsSentry:
			for stop: Array in (person as KingsSentry).beat:
				stops.append(stop[0])
		elif person is KingsHand:
			for stop: Dictionary in (person as KingsHand).rounds:
				stops.append(stop["at"])
			if not (person as KingsHand).bed.is_empty():
				stops.append((person as KingsHand).bed["at"])
		for a in stops.size():
			var b: int = (a + 1) % stops.size()
			if a == b:
				continue
			places += 1
			body.transform.origin = stops[b] + Vector3.UP * 1.0
			var on := space.intersect_shape(body, 1)
			if not on.is_empty():
				_check(false, "%s has room at stop %d %s (%s)" % [person.name, b, _local(stops[b]), (on[0]["collider"] as Node).get_path()])
			var points: Array[Vector3] = (person.get("way") as Callable).call(stops[a], stops[b])
			var last: Vector3 = stops[a]
			for point in points:
				var length := _flat(last, point)
				for step in ceili(length / 0.2):
					var at := last.lerp(point, step * 0.2 / length)
					body.transform.origin = Vector3(at.x, SecondFloor.FLOOR_Y + 1.35 if person == _crew.king else SecondFloor.FLOOR_Y + 1.0, at.z)
					var hit := space.intersect_shape(body, 1)
					if not hit.is_empty():
						_check(false, "%s has a clear way from stop %d to %d (%s hits %s)" % [person.name, a, b, _local(at), (hit[0]["collider"] as Node).get_path()])
						last = Vector3.INF
						break
				if last == Vector3.INF:
					break
				last = point
	_check(places > 50, "%d places people go" % places)
	# Half a minute by the doors, and half in with the cooks.
	for where: Array in [[Vector3(-3.6, 0.1, -19.6), "by the stair doors"], [Vector3(1.4, 0.1, 30.0), "at the labs"]]:
		DialogueState.set_flag(KingsCrew.PASS_FLAG)
		_put(where[0])
		await _seconds(0.5)
		var from := {}
		var near: Array = ((_crew.guards as Array) + (_crew.people as Array)).filter(func(each: Node3D) -> bool: return each.global_position.distance_to(_player.global_position) < 13.0 and (each is KingsHand or (each is KingsSentry and not (each as KingsSentry).beat.is_empty())))
		for person: Node3D in near:
			from[person] = person.global_position
		var moved := {}
		for k in 30:
			await _seconds(1.0)
			for person: Node3D in near:
				if _flat(person.global_position, from[person]) > 0.4:
					moved[person] = true
		_check(moved.size() >= ceili(near.size() * 0.7), "%s, %d of %d move about in half a minute" % [where[1], moved.size(), near.size()])
	# And they get where they're going.
	for hand: KingsHand in get_nodes_in_group(KingsHand.GROUP):
		if hand.name.begins_with("KingsCook") or hand.npc_id == "kings_doc_pell":
			for k in 40:
				if not hand.is_going():
					break
				await _seconds(1.0)
			_check(not hand.is_going(), "%s gets there (%s)" % [hand.name, _local(hand.global_position)])


## Late, the cooks turn in; in the morning they're back at it.
func _check_night() -> void:
	var clock := HiveClock.find(self)
	var cooks: Array = get_nodes_in_group(KingsHand.GROUP).filter(func(hand: KingsHand) -> bool: return not hand.bed.is_empty())
	_check(cooks.size() == 4, "%d cooks have a bed" % cooks.size())
	DialogueState.set_flag(KingsCrew.PASS_FLAG)
	_put(Vector3(-0.6, 0.1, 37.0))
	await _seconds(0.5)
	_check(cooks.all(func(hand: KingsHand) -> bool: return not hand.is_asleep()), "they're up in the day")
	clock.set_process(false)
	clock.sleep(fposmod(23.0 - clock.hour, 24.0))
	for k in 60:
		await _seconds(1.0)
		if cooks.all(func(hand: KingsHand) -> bool: return hand._night == "asleep"):
			break
	for hand: KingsHand in cooks:
		_check(hand._night == "asleep", "%s goes to bed (%s)" % [hand.name, _local(hand.global_position)])
	clock.sleep(8.0)
	await _seconds(4.0)
	_check(cooks.all(func(hand: KingsHand) -> bool: return not hand.is_asleep() and hand.collision_layer == 1), "and they're up again in the morning")
	clock.sleep(16.5)
	await _fresh()
	_put(Vector3(-0.6, 0.1, 17.0))
	await _seconds(0.5)
	_check(get_nodes_in_group(KingsHand.GROUP).filter(func(hand: KingsHand) -> bool: return hand._night == "asleep").size() == 4, "come up late and they're in bed already")
	clock.set_process(true)


func _check_fight() -> void:
	# The King can be beaten, and stays beaten.
	_put(Vector3(-0.6, 0.1, 37.0))
	_crew.king.provoke()
	_toughen()
	for i in 40:
		if _crew.king.global_position.y < SecondFloor.FLOOR_Y + 0.2:
			break
		await _seconds(0.25)
	_check(_crew.king.global_position.y < SecondFloor.FLOOR_Y + 0.2, "the King comes down off his dais (%s)" % _local(_crew.king.global_position))
	_crew.king.take_hit(99999.0, _player, Vector3.FORWARD)
	await _seconds(0.5)
	_check(not _crew.king.is_up() and DialogueState.has_flag("king_dead"), "and can be put down")


## Tenants mind their things, the Kings mind what they've taken, and Hask's
## key opens the gate to the alley.
func _check_south() -> void:
	var rows := _floor.south
	var hask := _crew.get_node("SouthHask") as BoozerPatron
	var karma: Karma = _player.karma
	var chest: KingsStash = rows.find_child("ToolChestStash", true, false)
	_player.global_position = hask.global_position + Vector3(0.0, 0.1, -1.6)
	await _physics(20)
	var before := (karma.good - karma.bad)
	chest.contents.clear()
	await _seconds(0.6)
	_check((karma.good - karma.bad) < before and not _anyone_engaged(), "robbing Hask in front of him's on your conscience (%d to %d)" % [before, (karma.good - karma.bad)])
	var held: KingsStash = rows.find_child("TakenGoodsStash", true, false)
	var man := _crew.get_node("F2HeldMan") as KingsSentry
	_player.global_position = man.global_position + man.lurk_facing * 1.8 + Vector3.UP * 0.1
	await _physics(20)
	held.contents.clear()
	await _seconds(0.6)
	_check(man.is_engaged(), "taking back what they're holding is a fight")
	await _fresh()
	rows = _floor.south
	var alley := _quarter.to_global(Vector3(11.4, 0.0, 42.4))
	_check(not rows.gate.is_open(), "the service gate starts locked")
	DialogueState.set_flag(SouthRows.KEY_FLAG)
	rows.gate._try(_player)
	_check(rows.gate.is_open(), "Hask's key opens it")
	await _seconds(1.5)
	var end := rows.to_global(Vector3(46.4, 0.0, -11.6))
	var path := NavigationServer3D.map_get_path(_crew.nav_map(), end, alley, true)
	var long := 0.0
	for k in range(1, path.size()):
		long += path[k].distance_to(path[k - 1])
	_check(long > 0.0 and long < 12.0 and _flat(path[-1], alley) < 1.2, "and it's a way through to the alley (%.1f m)" % long)
	await _fresh()


## Nobody gets to the lifts without paying, picking it unseen or a fight.
func _check_toll() -> void:
	var gate := _quarter.lift_gate
	var toll := _crew.get_node("F2TollMan") as KingsSentry
	var bay := _quarter.to_global(Vector3(42.9, 0.0, 0.0))
	_check(not gate.is_open(), "the toll gate's shut")
	var path := NavigationServer3D.map_get_path(_crew.nav_map(), _floor.arrival().origin, bay, true)
	_check(path.is_empty() or _flat(path[-1], bay) > 0.9, "and it's the only way to the lifts")
	_player.inventory.add("lockpick", 1)
	_put(Vector3(40.9, 0.1, 0.5))
	await _physics(20)
	_check(not _floor.folk._may_pick(), "you can't pick it with the toll men looking")
	_check(not _anyone_engaged(), "but they only tell you so")
	DialogueState.set_flag(LiftBay.PAID_FLAG)
	_floor.folk.dialogue_action("lift_toll", _player)
	await _seconds(1.5)
	_check(gate.is_open(), "pay and it's opened")
	_check_walk(_crew.nav_map(), toll.global_position, bay, "the lifts, once it's open")
	# Through it on foot, round the barrier.
	var space := _floor.get_world_3d().direct_space_state
	var shape := CapsuleShape3D.new()
	shape.radius = 0.34
	shape.height = 1.6
	var route := NavigationServer3D.map_get_path(_crew.nav_map(), _quarter.to_global(Vector3(37.4, 0.0, -1.6)), bay, true)
	var stuck := ""
	for k in range(1, route.size()):
		for s in 5:
			var body := PhysicsShapeQueryParameters3D.new()
			body.shape = shape
			body.exclude = [(_player as CollisionObject3D).get_rid()]
			var at := route[k - 1].lerp(route[k], s / 4.0)
			body.transform.origin = Vector3(at.x, SecondFloor.FLOOR_Y + 0.95, at.z)
			for hit in space.intersect_shape(body, 2):
				if not hit["collider"] is KingsSentry:
					stuck = "%s against %s" % [_local(at), (hit["collider"] as Node).get_path()]
	_check(stuck == "", "with room to walk it %s" % stuck)
	await _fresh()
	_check(not _quarter.lift_gate.is_open(), "(and shut again for a new run)")
	# The tin's the toll men's to miss, and nobody else's.
	_put(Vector3(-0.6, 0.1, 18.6))
	await _physics(20)
	(_quarter.find_child("LiftTollTinStash", true, false) as KingsStash).take("imperial_kin", 5, _player.inventory)
	await _seconds(0.5)
	_check(_crew.theft.owed(KingsCrew.LIFTS) == 5 and _crew.theft._ledger().size() == 1 and not _anyone_engaged(), "rob the toll tin unseen and it's the toll men who'll miss it")
	await _fresh()


func _check_shop() -> void:
	await _go_to(Sabos.AREA)
	var shop := current_scene.find_child("Sabos", true, false) as Sabos
	_check(shop != null and not (current_scene.get_node("AreaLoader") as AreaLoader).megablock.visible, "Sabo's is its own place, behind a loading screen")
	for id: String in SabosLines.CONVERSATIONS:
		_talk_check(id)
	_check(shop.people.size() == 3 and shop.minder.is_up(), "the family's in, and so is Haunch")
	_check(Traders.listing("sabos").size() >= 6, "%d things for sale" % Traders.listing("sabos").size())
	var space := shop.get_world_3d().direct_space_state
	for person: Node3D in [shop.minder] + shop.people:
		if person is BoozerPatron and (person as BoozerPatron).seat > 0.0:
			continue
		var shape := CapsuleShape3D.new()
		shape.radius = 0.26
		shape.height = 1.4
		var body := PhysicsShapeQueryParameters3D.new()
		body.shape = shape
		body.transform.origin = person.global_position + Vector3.UP
		body.exclude = [(person as CollisionObject3D).get_rid()]
		var blocks := space.intersect_shape(body, 2)
		_check(blocks.is_empty(), "%s has room %s" % [person.name, blocks.map(func(b: Dictionary) -> String: return str((b["collider"] as Node).get_path()))])
	_check_walk(shop._map, shop.arrival().origin, shop.minder.global_position, "Haunch")
	_check_walk(shop._map, shop.minder.global_position, shop.to_global(Vector3(0.9, 0.0, -4.1)), "the counter")
	for box: KingsStash in shop._theirs:
		_check(await _in_reach(box), "%s in reach" % box.name)
	var tin: KingsStash = shop.find_child("KingsTinStash", true, false)
	_player.global_position = shop.to_global(Vector3(1.8, 0.1, -4.0))
	await _physics(20)
	tin.contents.clear()
	tin.searched = true
	await _seconds(0.6)
	_check(shop.minder.is_engaged(), "empty the tin in front of Haunch and he goes for you")
	_toughen()
	shop.minder.take_hit(99999.0, _player, Vector3.FORWARD)
	await _seconds(0.5)
	await _go_to(FloorTwo.AREA)
	_find_floor()
	_check((current_scene.get_node("AreaLoader") as AreaLoader).megablock.visible, "back out on Floor 2 with the block round it")
	_check(_flat(_player.global_position, Sabos.outside().origin) < 1.0, "outside the shop, not at the stair")
	await _go_to(Sabos.AREA)
	shop = current_scene.find_child("Sabos", true, false) as Sabos
	_check(not shop.minder.is_up() and DialogueState.has_flag(Sabos.MINDER_DEAD_FLAG), "Haunch stays dead")
	_check((shop.find_child("KingsTinStash", true, false) as KingsStash).contents.is_empty(), "and the tin stays empty")
	await _go_to(FloorTwo.AREA)
	_find_floor()
	await _fresh()


func _go_to(area: String) -> void:
	var loader := current_scene.get_node("AreaLoader") as AreaLoader
	loader.travel(area)
	while loader.is_busy():
		await process_frame
	await _physics(5)


func _check_memory() -> void:
	var box: KingsStash = _boxes()[0]
	var key := box.save_key()
	box.contents.clear()
	box.searched = true
	_quarter.distillery.open_back_door()
	if _crew.king.is_up():
		_crew.king.take_hit(99999.0, _player, Vector3.FORWARD)
	await _leave()
	_check(_front_showing(), "sheeted over again from below")
	_check(FloorTwo.state.has(key), "what's taken is remembered")
	await _go_up()
	var again: Array = _boxes().filter(func(each: KingsStash) -> bool: return each.save_key() == key)
	_check(again.size() == 1 and again[0].contents.is_empty(), "%s is still empty" % key)
	_check(not _crew.king.is_up(), "the King's still dead")
	_check(not _anyone_engaged(), "and nobody's still fighting")
	_check(FloorTwo.state.get(KingsDistillery.BACK_KEY, false), "the back way in is still open")
	SaveGame.prepare_new()
	SaveGame.begin_run()
	_check(FloorTwo.state.is_empty(), "a new run starts clean")


## Down and up again, with nothing held against you.
func _fresh() -> void:
	await _leave()
	FloorTwo.state = {}
	await _go_up()


## Enough health to stand there while eight Kings hit you.
func _toughen() -> void:
	_player.stats.max_health = 100000.0
	_player.stats.health = 100000.0


func _boxes(where: Node = _quarter) -> Array[KingsStash]:
	var result: Array[KingsStash] = []
	for node in where.find_children("*", "Area3D", true, false):
		if node is KingsStash:
			result.append(node)
	return result


func _anyone_engaged() -> bool:
	return _crew.guards.any(func(guard: KingsSentry) -> bool: return guard.is_engaged())


# --- Pictures ------------------------------------------------------------------------

func _take_shots() -> void:
	for layer: Node in current_scene.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	_camera = Camera3D.new()
	_camera.fov = 72.0
	current_scene.add_child(_camera)
	_camera.make_current()
	(_player.get_node("Model") as Node3D).visible = false
	DialogueState.set_flag(KingsCrew.PASS_FLAG)
	var in_shop := false
	for shot: Array in SHOTS:
		if _only != "" and not Array(_only.split(",")).any(func(start: String) -> bool: return (shot[0] as String).begins_with(start)):
			continue
		if (shot[1] == P) != in_shop:
			in_shop = not in_shop
			await _go_to(Sabos.AREA if in_shop else FloorTwo.AREA)
			if not in_shop:
				_find_floor()
		var frame := Transform3D.IDENTITY
		if shot[1] == Q:
			frame = _quarter.global_transform
		elif shot[1] == S:
			frame = _floor.stair.global_transform
		elif shot[1] == R:
			frame = _floor.south.global_transform
		if in_shop:
			frame = (current_scene.find_child("Sabos", true, false) as Node3D).global_transform
		var from: Vector3 = frame * (shot[2] as Vector3)
		var at: Vector3 = frame * (shot[3] as Vector3)
		# The player goes along, out of sight behind, so people are drawn.
		_player.global_position = Vector3(from.x, from.y - 1.6, from.z)
		_player.velocity = Vector3.ZERO
		_player.set_physics_process(false)
		_camera.look_at_from_position(from, at)
		if (shot[0] as String).ends_with("-night"):
			_player.global_position.x += 70.0
			await _physics(2)
			HiveClock.find(self).sleep(fposmod(23.5 - HiveClock.find(self).hour, 24.0))
			await _physics(4)
			_player.global_position.x -= 70.0
		await _seconds(0.5)
		await _frames(6)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(_shots.path_join(shot[0] + ".png"))
		print("saved %s, %d draw calls" % [shot[0], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])


# --- Helpers -------------------------------------------------------------------------

func _local(at: Vector3) -> Vector3:
	if not is_instance_valid(_quarter):  # In the shop.
		return at.snappedf(0.01)
	return (_quarter.global_transform.affine_inverse() * at).snappedf(0.01)


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Stands the player at a point in the quarter's space.
func _put(at: Vector3) -> void:
	_player.global_position = _quarter.to_global(at)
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
