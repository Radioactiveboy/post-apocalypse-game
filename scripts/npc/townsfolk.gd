class_name Townsfolk
extends Node3D
## Brings a level to life: bakes the navigation mesh NPCs walk on, spawns the
## people in NpcCast, and hands out the spots they go to (Marker3Ds in the
## "npc_spot" group, with a "task" meta and a "face" meta for where to look),
## one person per spot.
##
## Curfew (HiveClock): from the PA's warning half an hour before, everyone
## but the stall keepers (and Rook, a King) drifts off home, one by one, through the nearest of
## the doorways off the concourse (the hab lift lobby and the service alleys,
## HOME_DOORS) and is gone for the night. When curfew lifts they come back
## out, one by one. So do the people queueing at Dagbore ("commutes" in
## NpcCast), who go back to the same place in the queue.
##
## By day some of them keep a round of errands (NpcDay, NpcErrands): shops on
## the concourse with an NpcInterior get navigation of their own, joined on
## through the doorway, and a few people sleep at the pods instead of going
## home.
##
## Add it as the last child of a level, after the level has placed its
## spots. Everything happens a frame later, once the level is in the tree.

const SPOT_GROUP := "npc_spot"
## Time between any two NPCs calling out, so they don't all shout at once.
const BARK_GAP_MS := 6000
## How far from a spot a loiterer stands to watch it (metres, min and max).
const LOITER_DISTANCE := Vector2(2.2, 3.5)
## A loiterer walks at least this far, so they don't shuffle a step at a time.
const LOITER_MIN_TRIP := 6.0

## Doorways people go home through at curfew (world space, on the floor): the
## mouth of the hab lift lobby, and the service alleys off the east, north
## and west concourses (not the Kings' alley, nor the sealed gate).
const HOME_DOORS: Array[Vector3] = [
	Vector3(0.0, 0.0, -31.0),
	Vector3(31.0, 0.0, -4.0),
	Vector3(-14.05, 0.0, -31.0),
	Vector3(-31.0, 0.0, -20.0),
]
## The mesh comes at least this near each of them (m).
const DOOR_NEAR := 3.0
## Spread of real seconds over which people set off home, and come back.
const LEAVE_SPREAD := 50.0
const RETURN_SPREAD := 70.0
const CLOCK_CHECK := 1.0
## The clock going on by more than this between checks (hours) is a jump: you
## slept, or loaded.
const JUMP := 0.4

## Where NPCs can walk: the navigation mesh is only baked inside this box.
@export var bounds := AABB(Vector3(-31.5, -0.5, -31.5), Vector3(63.0, 3.5, 63.0))
## Random wander points are picked inside this square (half-size, metres).
@export var wander_half_size := 17.0

var player: Node3D
var region: NavigationRegion3D

var _spots: Array[Marker3D] = []
var _claims := {}  # Marker3D -> Npc
var _last_bark := -BARK_GAP_MS
var _witnesses := {}  # Node3D (a body) -> how many have seen it
var _recyclers_called := {}  # Node3D (a body) -> true
var _speakers := {}  # Node3D (a body) -> how many have spoken up about it
var _said := {}  # Node3D (a body) -> lines already said about it
## The townsfolk who go home at night, and when each is next due to set off
## or come back (seconds; -1 when settled).
var _routines: Array[NpcRoutine] = []
var _homebodies: Array[NpcRoutine] = []
var _due: Array[float] = []
var _night := false
var _clock_check := 0.0
var _hour := -1.0
## HOME_DOORS moved onto the navigation mesh, once it's ready.
var _doors: Array[Vector3] = []
var _by_npc := {}  # Npc -> their NpcRoutine
var _passers: PassersBy


func _ready() -> void:
	_setup.call_deferred()


func _setup() -> void:
	player = get_tree().current_scene.get_node_or_null("Player") as Node3D
	var source := NpcNavigation.parse(get_parent())
	region = NavigationRegion3D.new()
	region.name = "Navigation"
	region.navigation_mesh = NpcNavigation.bake_from(source, bounds)
	add_child(region)
	for node in get_tree().get_nodes_in_group(NpcInterior.GROUP):
		if node is NpcInterior and get_parent().is_ancestor_of(node):
			_open_interior(node, source)
	for node in get_tree().get_nodes_in_group(SPOT_GROUP):
		if node is Marker3D and get_parent().is_ancestor_of(node):
			_spots.append(node)
	_spawn(NpcCast.atrium())
	_passers = PassersBy.new()
	_passers.name = "PassersBy"
	_passers.town = self
	add_child(_passers)
	var sense := CrowdSense.new()
	sense.name = "CrowdSense"
	sense.town = self
	add_child(sense)
	_doors_on_mesh.call_deferred()


## Navigation for a room off the concourse, and the way in.
func _open_interior(interior: NpcInterior, source: NavigationMeshSourceGeometryData3D) -> void:
	var frame := (interior.get_parent() as Node3D).global_transform
	var room := NavigationRegion3D.new()
	room.name = "Interior"
	room.navigation_mesh = NpcNavigation.bake_from(source, frame * interior.bounds, interior.clearance, 1.0)
	add_child(room, true)
	var doorway := NavigationLink3D.new()
	doorway.name = "Doorway"
	doorway.start_position = frame * interior.outside
	doorway.end_position = frame * interior.inside
	add_child(doorway, true)


## Puts a spot in a shop as it builds: `pos` and `face` in the shop's space.
static func add_spot(shop: Node3D, task: String, pos: Vector3, look: Vector3) -> Marker3D:
	var spot := Marker3D.new()
	spot.name = task.to_pascal_case()
	spot.position = pos
	spot.set_meta("task", task)
	shop.add_child(spot, true)
	spot.set_meta("face", shop.to_global(look))
	spot.add_to_group(SPOT_GROUP)
	return spot


## Somewhere to sit or lean, in `level`'s space: `at` is where their feet go
## (Npc.perch), `toward` what they face. They walk up to `reach` metres in
## front of it, then back on to it.
static func add_perch(level: Node3D, task: String, at: Vector3, toward: Vector3, reach := 0.45) -> Marker3D:
	var out := toward - at
	out.y = 0.0
	var spot := add_spot(level, task, at + out.normalized() * reach, toward)
	spot.set_meta("perch", level.to_global(at))
	return spot


func _doors_on_mesh() -> void:
	var map := get_world_3d().navigation_map
	# Till the new mesh is in the map, everywhere's nearest to nowhere.
	for i in 300:
		if NavigationServer3D.map_get_iteration_id(map) > 0 and NavigationServer3D.map_get_closest_point(map, HOME_DOORS[0]).distance_to(HOME_DOORS[0]) < DOOR_NEAR:
			break
		await get_tree().physics_frame
		if not is_inside_tree():
			return
	for door in HOME_DOORS:
		var point := NavigationServer3D.map_get_closest_point(map, door)
		_doors.append(point if point.distance_to(door) < DOOR_NEAR else door)
	_passers.begin(_is_late(HiveClock.find(get_tree())))


func _is_late(clock: HiveClock) -> bool:
	return clock != null and (clock.curfew or clock.hour >= HiveClock.CURFEW_START - HiveClock.WARNING_LEAD)


## From the curfew warning till it lifts.
func is_night() -> bool:
	return _night


func _process(delta: float) -> void:
	if _homebodies.is_empty():
		return
	_clock_check -= delta
	if _clock_check <= 0.0:
		_clock_check = CLOCK_CHECK
		var clock := HiveClock.find(get_tree())
		var night := _is_late(clock)
		if night != _night:
			_night = night
			for i in _due.size():
				_due[i] = randf_range(0.0, LEAVE_SPREAD if night else RETURN_SPREAD)
				if night and _homebodies[i].in_shop() and not _homebodies[i].commutes():
					_due[i] = 0.0  # Before the shutter comes down.
		if clock:
			if _hour < 0.0 or fposmod(clock.hour - _hour, 24.0) > JUMP:
				_settle_commuters()
			_hour = clock.hour
			for routine in _routines:
				routine.check_bed(clock.hour)
	for i in _due.size():
		if _due[i] < 0.0:
			continue
		_due[i] -= delta
		if _due[i] > 0.0:
			continue
		var routine := _homebodies[i]
		_due[i] = -1.0
		if not is_instance_valid(routine):
			continue
		if not _night:
			routine.come_back()
		elif not routine.go_home(nearest_door(routine.npc.global_position)):
			_due[i] = 3.0  # Talking: try again in a bit.


func _settle_commuters() -> void:
	for i in _homebodies.size():
		var routine := _homebodies[i]
		if is_instance_valid(routine) and routine.commutes() and not routine.npc.in_conversation:
			routine.settle(_night, nearest_door(routine.npc.global_position))
			_due[i] = -1.0


## True for someone who's up and about but should have gone home by now.
func is_out_late(routine: NpcRoutine) -> bool:
	var i := _homebodies.find(routine)
	return _night and i != -1 and _due[i] < 0.0


## The townsperson with this npc_id, or null.
func person(id: String) -> Npc:
	for routine in _routines:
		if is_instance_valid(routine) and routine.npc.npc_id == id:
			return routine.npc
	return null


## Up to `count` people free to come and look at something (NpcRoutine.attend),
## the nearest to `at` first, from no further than `reach` metres.
func onlookers(at: Vector3, count: int, reach := 30.0) -> Array[NpcRoutine]:
	var free: Array[NpcRoutine] = []
	for routine in _routines:
		if is_instance_valid(routine) and routine.is_free() and routine.npc.global_position.distance_to(at) < reach:
			free.append(routine)
	free.sort_custom(func(a: NpcRoutine, b: NpcRoutine) -> bool:
		return a.npc.global_position.distance_squared_to(at) < b.npc.global_position.distance_squared_to(at))
	return free.slice(0, count)


## The routine of the townsperson with this npc_id, or null.
func routine_of(id: String) -> NpcRoutine:
	for routine in _routines:
		if is_instance_valid(routine) and routine.npc.npc_id == id:
			return routine
	return null


func routines() -> Array[NpcRoutine]:
	return _routines


func nearest_door(from: Vector3) -> Vector3:
	var doors := _doors if not _doors.is_empty() else HOME_DOORS
	var best := doors[0]
	for door in doors:
		if door.distance_squared_to(from) < best.distance_squared_to(from):
			best = door
	return best


## One of the doorways off the concourse, but not one by `but_not`.
func any_door(but_not := Vector3.INF) -> Vector3:
	var doors := (_doors if not _doors.is_empty() else HOME_DOORS).duplicate()
	doors.shuffle()
	for door: Vector3 in doors:
		if but_not == Vector3.INF or door.distance_to(but_not) > 6.0:
			return door
	return doors[0]


## The routine of one of the townsfolk, or null for anybody else.
func routine_for(npc: Npc) -> NpcRoutine:
	return _by_npc.get(npc)


## Claims a free spot whose task is one of `tasks` (repeats weigh more), but
## not `but_not`. Returns null if they're all taken.
func claim_spot(tasks: Array[String], npc: Npc, but_not: Marker3D = null) -> Marker3D:
	var free: Array[Marker3D] = []
	for spot in _spots:
		if _claims.has(spot) or spot == but_not:
			continue
		var task: String = spot.get_meta("task", "")
		for i in tasks.count(task):
			free.append(spot)
	if free.is_empty():
		return null
	var spot: Marker3D = free.pick_random()
	_claims[spot] = npc
	return spot


## Somebody's there, or on their way.
func is_taken(spot: Marker3D) -> bool:
	return _claims.has(spot)


func release_spot(spot: Marker3D) -> void:
	_claims.erase(spot)


## Somewhere to drift over to when there's nothing to do: a reachable point a
## few metres off one of the spots, at least LOITER_MIN_TRIP away from `from`,
## so a wanderer goes to stand and watch something (the noodle counter, the
## fire, someone at work) instead of shuffling to an empty patch of floor.
## Spots someone is busy at come up more often. Returns {"point", "look"}, the
## look being where to face once there.
func loiter_point(from: Vector3) -> Dictionary:
	var map := get_world_3d().navigation_map
	var picks: Array[Marker3D] = []
	for spot in _spots:
		if not bounds.has_point(spot.global_position):
			continue  # Nobody stands about in a shop's lobby.
		if Vector2(spot.global_position.x - from.x, spot.global_position.z - from.z).length() < LOITER_MIN_TRIP:
			continue
		picks.append(spot)
		if _claims.has(spot):
			picks.append(spot)
	picks.shuffle()
	for spot: Marker3D in picks.slice(0, 6):
		var angle := randf() * TAU
		var distance := randf_range(LOITER_DISTANCE.x, LOITER_DISTANCE.y)
		var target := spot.global_position + Vector3(cos(angle), 0.0, sin(angle)) * distance
		var point := NavigationServer3D.map_get_closest_point(map, target)
		if Vector2(point.x - target.x, point.z - target.z).length() < 0.6:
			return {"point": point, "look": spot.global_position + Vector3.UP * 1.2}
	var point := random_point()
	return {"point": point, "look": point + (point - from).normalized() * 4.0 + Vector3.UP * 1.6}


## A random reachable point near the middle of the level.
func random_point() -> Vector3:
	var map := get_world_3d().navigation_map
	for attempt in 12:
		var target := Vector3(randf_range(-wander_half_size, wander_half_size), 0.0, randf_range(-wander_half_size, wander_half_size))
		var point := NavigationServer3D.map_get_closest_point(map, target)
		if point.distance_to(target) < 1.0:
			return point
	return NavigationServer3D.map_get_random_point(map, 1, true)


## How many townsfolk have already seen this body (see NpcRoutine).
func witness_count(body: Node3D) -> int:
	return _witnesses.get(body, 0)


## Counts one more witness to a body; returns how many saw it before.
func witness(body: Node3D) -> int:
	var count: int = _witnesses.get(body, 0)
	_witnesses[body] = count + 1
	return count


## True for the first to ask about this body: they're the one who says to
## send for a Recycler Crew.
## Also marks the body (meta "recyclers_called_at", in ms) so the RecyclerCrew
## know to come.
func call_recyclers(body: Node3D) -> bool:
	if _recyclers_called.has(body):
		return false
	_recyclers_called[body] = true
	body.set_meta("recyclers_called_at", Time.get_ticks_msec())
	return true


## Counts one more person speaking up about a body; returns how many did before.
func speak_about(body: Node3D) -> int:
	var count: int = _speakers.get(body, 0)
	_speakers[body] = count + 1
	return count


## A line from `lines` nobody has said about this body yet, if there's one left.
func pick_line(body: Node3D, lines: Array[String]) -> String:
	var said: Array = _said.get_or_add(body, [])
	var fresh := lines.filter(func(line: String) -> bool: return not said.has(line))
	var line: String = (fresh if not fresh.is_empty() else lines).pick_random()
	said.append(line)
	return line


## Someone's just said something that matters: no idle shouts over it.
func hold_barks() -> void:
	_last_bark = Time.get_ticks_msec()


## True if nobody has called out for a while; reserves the next shout.
func can_bark() -> bool:
	var now := Time.get_ticks_msec()
	if now - _last_bark < BARK_GAP_MS:
		return false
	_last_bark = now
	return true


func _spawn(people: Array) -> void:
	var people_node := Node3D.new()
	people_node.name = "People"
	add_child(people_node)
	for entry: Dictionary in people:
		var npc := Npc.new()
		npc.name = String(entry["name"]).to_pascal_case()
		npc.npc_id = entry["id"]
		npc.display_name = entry["name"]
		npc.role = entry["role"]
		npc.dialogue_id = entry.get("dialogue", "")
		npc.faction = entry.get("faction", npc.faction)
		npc.look = entry.get("look", {})
		npc.idle = entry.get("idle", "")
		npc.walk = entry.get("walk", "")
		npc.voice = entry.get("voice", {})
		var routine := NpcRoutine.new()
		routine.name = "Routine"
		routine.town = self
		routine.likes.assign(entry.get("likes", []))
		routine.wander_chance = entry.get("wander", 0.25)
		if entry.has("day"):
			routine.day = NpcDay.new(entry["day"])
		_routines.append(routine)
		_by_npc[npc] = routine
		var spot: Marker3D = null
		if entry.has("post"):
			spot = _first_spot(entry["post"])
			routine.post = spot
			npc.anchored = not entry.get("commutes", false)
			if not npc.anchored:
				_homebodies.append(routine)
				_due.append(-1.0)
			if spot:
				_claims[spot] = npc
		else:
			spot = claim_spot(routine.likes, npc)
			if not entry.get("night_owl", false):
				_homebodies.append(routine)
				_due.append(-1.0)
		if spot:
			npc.position = to_local(spot.global_position)
		else:
			npc.position = Vector3(randf_range(-10.0, 10.0), 0.05, randf_range(-10.0, 10.0))
		npc.add_child(routine)
		people_node.add_child(npc)
		if spot:
			var facing: Vector3 = spot.get_meta("face", spot.global_position + Vector3.FORWARD)
			var to_face := facing - spot.global_position
			npc.model.rotation.y = atan2(-to_face.x, -to_face.z)
			routine.begin_at(spot)


func _first_spot(task: String) -> Marker3D:
	for spot in _spots:
		if spot.get_meta("task", "") == task and not _claims.has(spot):
			return spot
	return null
