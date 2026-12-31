class_name RecyclerCrew
extends Node3D
## The Recycler Crew: two workers in grimy orange coveralls and respirators
## who come with a flatbed cart to take away the dead (bodies in
## Thug.BODY_GROUP), so nothing lies about the hab for long. In Happy Heights
## a body is rendered down for its water and protein; the crew are paid by
## the kilo.
##
## Once a townsperson has called for them (Townsfolk.call_recyclers marks the
## body), they turn up RESPONSE_TIME later; if nobody does, they come anyway
## after FALLBACK_TIME. They walk in from `depot` (somewhere out of sight),
## one pushing the cart, crouch by the body, bag it and load it, and wheel it
## back the way they came. If the player is still standing over the body
## they wait, and tell them to move along.
##
## One trip is a sweep: they go round everybody who's lying about, nearest
## first, stacking the cart, before they head home. Then they rest for
## TRIP_REST. During curfew, when people drop all night, they let it build up
## first (CURFEW_HOLD, or SWEEP_AT bodies), so it's one big round and not a
## visit each. The PA is only told about them every PA_GAP.
##
## They walk on a navigation map of their own, which covers the whole ground
## floor and the back lane. A body they can't get to (up on the Kings'
## gallery) goes while the player's nowhere near.
##
## A body takes part by having these methods (see Thug):
##   body_position() -> Vector3: where it lies.
##   cart_away(): it's been bagged; take it out of the world.

enum Stage { IDLE, ARRIVING, WAITING, BAGGING, FETCHING, LEAVING }

## Seconds from someone calling for them to the crew arriving.
const RESPONSE_TIME := 45.0
## Seconds a body lies there before they come anyway, called or not.
const FALLBACK_TIME := 150.0
const CHECK_EVERY := 1.0
## Seconds after getting back before they'll set out again.
const TRIP_REST := 240.0
## During curfew they let the bodies build up until the first has been due
## this long (seconds), or there are SWEEP_AT of them.
const CURFEW_HOLD := 210.0
const SWEEP_AT := 5
## From this many bodies on, they talk like it's a busy night.
const BUSY := 3
## Least time between PA announcements about them, in seconds.
const PA_GAP := 600.0
## A body they can't reach is taken when the player's at least this far off.
const UNSEEN_DISTANCE := 25.0
## Times they'll try to walk to a body before it counts as out of reach.
const TRIES := 2
## They have to have got this close to a body to bag it.
const REACH := 3.0
## How close the player can be before the crew stop and wait for them to go.
const CLEAR_DISTANCE := 2.6
## They only stop for the player once they're this close to the body.
const NEAR_BODY := 7.0
## Time spent crouched over the body, bagging it.
const BAG_TIME := 4.0
## Gives up on a walk that takes this many times longer than it should, and
## WALK_GRACE seconds on top (stuck somewhere).
const WALK_SLACK := 1.6
const WALK_GRACE := 15.0
## The ground they can walk on: from just under the floor to head height.
const NAV_BOUNDS := AABB(Vector3(-Megablock.BACK_OUTER - 1.0, -0.5, -Megablock.BACK_OUTER - 1.0), Vector3(Megablock.BACK_OUTER * 2.0 + 2.0, 3.5, Megablock.BACK_OUTER * 2.0 + 2.0))
## The cart's back end sits this far in front of whoever's pushing it.
const CART_OFFSET := 0.5
## The pusher leaves the cart this far short of the body and walks the rest.
const CART_PARK := 3.2
## How quickly the cart swings round to follow the pusher (per second).
const CART_TURN := 3.0
const WHEEL_RADIUS := 0.14
const SPEECH_GAP := 7.0
## The crew while they're out (they go when they get back to the depot).
const GROUP := "recyclers"
const ARRIVE_LINES: Array[String] = [
	"Recyclers. Stand clear.",
	"Right, where's our customer?",
	"Another one for the vats.",
]
const WAIT_LINES: Array[String] = [
	"Done picking him over? Step back, citizen.",
	"Move along. This one's ours now.",
	"We're on the clock, friend. Shift.",
]
const BAG_LINES: Array[String] = [
	"Grab his feet. On three.",
	"Heavy one. Good water in him.",
	"Bag him and tag him.",
]
const BUSY_ARRIVE_LINES: Array[String] = [
	"Recyclers. Stand clear, we'll be a while.",
	"Emperor's teeth. Bring the big straps.",
	"All of them? One trip. We're doing it in one trip.",
]
const BUSY_LEAVE_LINES: Array[String] = [
	"That's a full cart. That's a bonus, that is.",
	"Mind the stack. If one goes, they all go.",
	"Good night for the vats.",
]
const LEAVE_LINES: Array[String] = [
	"Ninety kilos to the vats. Not bad.",
	"Nothing to see. Go about your business.",
	"Emperor provides, citizen.",
]
## Bags on the cart: how far each is off the middle, and which layer it's in.
## One lies in the middle until there's a second.
const STACK: Array[Vector2] = [Vector2(-0.18, 0), Vector2(0.18, 0), Vector2(-0.17, 1), Vector2(0.17, 1), Vector2(-0.15, 2), Vector2(0.15, 2), Vector2(0.0, 3)]
const BAG_WIDTH := 0.72
const LAYER := 0.25
## The two of them: how they look and sound (see NpcLook, DialogueVoice).
const CREW: Array = [
	{
		"id": "recycler_vosk", "name": "Vosk",
		"face": {"seed": 31, "race": "caucasian", "age": 0.5},
		"look": {
			"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "toigo_gloves_short", "joepal_medical_mouth_protection"],
			"top": Color(1.45, 0.72, 0.32), "mask": Color(0.35, 0.36, 0.33), "wraps": Color(0.3, 0.3, 0.28),
			"height": 1.04, "build": 1.1,
			"gear": [["goggles", Color(0.25, 0.24, 0.22)], ["beanie", Color(0.28, 0.27, 0.24)]],
		},
		"voice": {"pitch": 88.0, "vowels": "ou", "rasp": 0.5, "rate": 0.9},
	},
	{
		"id": "recycler_mae", "name": "Mae",
		"face": {"seed": 44, "race": "african", "age": 0.35},
		"look": {
			"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "toigo_gloves_short"],
			"top": Color(1.3, 0.62, 0.28), "wraps": Color(0.3, 0.3, 0.28),
			"height": 0.95, "build": 0.95,
			"gear": [["respirator", Color(0.3, 0.3, 0.28)], ["hood_wrap", Color(0.4, 0.36, 0.3)]],
		},
		"voice": {"pitch": 140.0, "vowels": "eo", "rasp": 0.35, "rate": 1.05},
	},
]

## Where they come from and go back to: out of sight, but reachable on the
## navigation the body offers (or the townsfolk's).
@export var depot := Vector3.ZERO

var stage := Stage.IDLE

var _check_in := 0.0
var _body: Node3D
var _crew: Array[Npc] = []
var _cart: Node3D
var _bags: Array[Node3D] = []
## How many they've loaded this trip.
var _loaded := 0
var _timer := 0.0
var _speak_in := 0.0
## True while the cart rolls along in front of the pusher; false while parked.
var _cart_follow := true
## Which way the cart points (flat, unit); turns after the pusher smoothly.
var _cart_dir := Vector3.FORWARD
var _player: Node3D
## Longest the walk they're on should take.
var _walk_limit := 0.0
var _rest := 0.0
var _pa_in := 0.0
var _tries := {}  # a body's instance id -> walks to it that came to nothing
var _nav_map := RID()
var _nav_region := RID()


func _ready() -> void:
	_cart = _build_cart()
	_cart.visible = false
	add_child(_cart)
	# Once the rest of the level is in the tree.
	_build_navigation.call_deferred()


func _exit_tree() -> void:
	for rid: RID in [_nav_region, _nav_map]:
		if rid.is_valid():
			NavigationServer3D.free_rid(rid)
	_nav_region = RID()
	_nav_map = RID()


func _build_navigation() -> void:
	if get_parent() == null:
		return
	_nav_map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(_nav_map, NpcNavigation.CELL_SIZE)
	NavigationServer3D.map_set_cell_height(_nav_map, NpcNavigation.CELL_HEIGHT)
	NavigationServer3D.map_set_active(_nav_map, true)
	_nav_region = NavigationServer3D.region_create()
	NavigationServer3D.region_set_map(_nav_region, _nav_map)
	NavigationServer3D.region_set_navigation_mesh(_nav_region, NpcNavigation.bake_mesh(get_parent(), NAV_BOUNDS))


func _physics_process(delta: float) -> void:
	_speak_in -= delta
	_pa_in -= delta
	match stage:
		Stage.IDLE:
			_rest -= delta
			_check_in -= delta
			if _check_in <= 0.0:
				_check_in = CHECK_EVERY
				_look_for_work()
		Stage.ARRIVING:
			_timer += delta
			if not _still_there(_body):
				_next_stop()
			elif _player_in_the_way() and _crew_near_body():
				_hold()
			elif _all_arrived() or _timer > _walk_limit:
				_start_bagging()
		Stage.WAITING:
			if not _still_there(_body):
				_next_stop()
			elif not _player_in_the_way():
				_go_to_body()
			else:
				for npc in _crew:
					npc.face(_player_position())
				if _speak_in <= 0.0:
					_say(_crew[0], WAIT_LINES)
		Stage.BAGGING:
			_timer -= delta
			if _timer <= 0.0:
				_load_body()
		Stage.FETCHING:
			_timer += delta
			if not _crew[0].is_walking() or _timer > _walk_limit:
				_next_stop()
		Stage.LEAVING:
			_timer += delta
			if _all_arrived() or _timer > _walk_limit:
				_clear_up()
	if stage != Stage.IDLE and not _crew.is_empty():
		if _cart_follow and stage == Stage.ARRIVING and _flat(_crew[0].global_position - _body_position()).length() < CART_PARK:
			_cart_follow = false
		if _cart_follow:
			_push_cart(delta)


# --- Deciding when to come ----------------------------------------------------

## Sets out if it's time to; sees to anybody they can't get to.
func _look_for_work() -> void:
	var overdue := -1.0
	var waiting := 0
	for body in _bodies():
		var late := _overdue(body)
		if _distance_to(body, depot) == INF:
			var player := _get_player()
			if late >= 0.0 and (player == null or player.global_position.distance_to(_position_of(body)) > UNSEEN_DISTANCE):
				body.cart_away()
			continue
		waiting += 1
		overdue = maxf(overdue, late)
	if overdue < 0.0 or _rest > 0.0:
		return
	if HiveClock.is_curfew(get_tree()) and waiting < SWEEP_AT and overdue < CURFEW_HOLD:
		return
	_dispatch(waiting)


## Everybody who's been lying there long enough to be fetched.
func _bodies() -> Array[Node3D]:
	var found: Array[Node3D] = []
	for node in get_tree().get_nodes_in_group(Thug.BODY_GROUP):
		var body := node as Node3D
		if body and body.has_method("cart_away") and _lain_for(body) >= RESPONSE_TIME:
			found.append(body)
	return found


func _lain_for(body: Node3D) -> float:
	if not body.has_meta("died_at"):
		body.set_meta("died_at", Time.get_ticks_msec())
	return (Time.get_ticks_msec() - int(body.get_meta("died_at"))) / 1000.0


## Seconds since they should have come for this one; less than 0 if it's not time.
func _overdue(body: Node3D) -> float:
	var late := _lain_for(body) - FALLBACK_TIME
	if body.has_meta("recyclers_called_at"):
		late = maxf(late, (Time.get_ticks_msec() - int(body.get_meta("recyclers_called_at"))) / 1000.0 - RESPONSE_TIME)
	return late


## How far they'd walk from `from` to a body, or INF if they can't get to it.
func _distance_to(body: Node3D, from: Vector3) -> float:
	if int(_tries.get(body.get_instance_id(), 0)) >= TRIES:
		return INF
	var at := _position_of(body)
	var path := NavigationServer3D.map_get_path(_nav_map, from, at, true)
	if path.is_empty() or _flat(path[-1] - at).length() > REACH - 1.0 or absf(path[-1].y - at.y) > 1.5:
		return INF
	return _length_of(path)


## The nearest body left on this sweep, or null. One the player's standing
## over is left until last.
func _nearest_body() -> Node3D:
	var best: Node3D = null
	var best_distance := INF
	for body in _bodies():
		var distance := _distance_to(body, _crew[0].global_position)
		if distance == INF:
			continue
		if _player_over(body):
			distance += 10000.0
		if distance < best_distance:
			best = body
			best_distance = distance
	return best


# --- The job --------------------------------------------------------------------

func _dispatch(waiting: int) -> void:
	for i in CREW.size():
		var entry: Dictionary = CREW[i]
		var npc := Npc.new()
		npc.name = String(entry["name"])
		npc.npc_id = entry["id"]
		npc.display_name = entry["name"]
		npc.role = "Recycler"
		npc.faction = "recyclers"
		var look: Dictionary = (entry["look"] as Dictionary).duplicate(true)
		look["face"] = NpcCast.face_for(entry["face"])
		npc.look = look
		npc.idle = "Idle"
		npc.voice = entry["voice"]
		npc.add_to_group(GROUP)
		# Side by side, the cart pusher on the left.
		npc.position = to_local(depot + Vector3(-0.7 + 1.4 * i, 0.05, 0.0))
		add_child(npc)
		npc.agent.set_navigation_map(_nav_map)
		_crew.append(npc)
	_loaded = 0
	_show_bags()
	_body = _nearest_body()
	_cart_dir = _flat(_body_position() - depot).normalized()
	if _cart_dir.length_squared() < 0.01:
		_cart_dir = Vector3.FORWARD
	_cart_follow = true
	_cart.global_position = _crew[0].global_position + _cart_dir * CART_OFFSET
	_cart.basis = Basis.looking_at(_cart_dir, Vector3.UP)
	_cart.visible = true
	_say(_crew[0], BUSY_ARRIVE_LINES if waiting >= BUSY else ARRIVE_LINES, 2.0)
	# The block's PA warns everyone off while they work.
	if _pa_in <= 0.0:
		_pa_in = PA_GAP
		PaSystem.announce_event(get_tree(), "recyclers")
	_go_to_body()


## On to whoever's next, or home if that's everybody.
func _next_stop() -> void:
	_cart_follow = true
	_body = _nearest_body()
	if _body:
		_go_to_body()
	else:
		_head_home()


func _go_to_body() -> void:
	stage = Stage.ARRIVING
	_walk_crew(_spots_by_body())


## Sends each of them to their spot, and works out how long that should take.
func _walk_crew(spots: Array[Vector3]) -> void:
	_timer = 0.0
	_walk_limit = WALK_GRACE
	for i in _crew.size():
		var path := NavigationServer3D.map_get_path(_nav_map, _crew[i].global_position, spots[i], true)
		_walk_limit = maxf(_walk_limit, _length_of(path) / _crew[i].pace() * WALK_SLACK + WALK_GRACE)
		_crew[i].walk_to(spots[i])


## Where each of them stands to lift the body: one at the head end and one at
## the feet, on the side they come from.
func _spots_by_body() -> Array[Vector3]:
	var at := _body_position()
	var from := _flat(_crew[0].global_position - at)
	if from.length_squared() < 0.01:
		from = Vector3.BACK
	from = from.normalized()
	var side := from.cross(Vector3.UP).normalized()
	var spots: Array[Vector3] = []
	spots.append(at + from * 0.9 + side * 0.55)
	spots.append(at + from * 0.9 - side * 0.55)
	return spots


## The player's standing over this one: see to the others first, or wait.
func _hold() -> void:
	var other := _nearest_body()
	if other and other != _body and not _player_over(other):
		_say(_crew[0], WAIT_LINES)
		_body = other
		_fetch_cart()
		return
	stage = Stage.WAITING
	for npc in _crew:
		npc.stop()
	_say(_crew[0], WAIT_LINES)


func _start_bagging() -> void:
	var at := _body_position()
	if _flat(_crew[0].global_position - at).length() > REACH:
		# Something's in the way. Somebody else first.
		var id := _body.get_instance_id()
		_tries[id] = int(_tries.get(id, 0)) + 1
		_fetch_cart()
		return
	stage = Stage.BAGGING
	_timer = BAG_TIME
	for npc in _crew:
		npc.stop()
		npc.face(at)
		npc.play_action("crouch")
	if _speak_in <= 0.0:
		_say(_crew[1], BAG_LINES, 1.0)


func _load_body() -> void:
	if _still_there(_body):
		_body.cart_away()
		_loaded += 1
		_show_bags()
	for npc in _crew:
		npc.stop_action()
	_fetch_cart()


## Back to the cart first, if it was left parked, then on.
func _fetch_cart() -> void:
	if _cart_follow:
		_next_stop()
		return
	stage = Stage.FETCHING
	var bar := _cart.global_position - _cart_dir * CART_OFFSET
	_walk_crew([bar, bar + _cart_dir.cross(Vector3.UP) * 1.0])


func _head_home() -> void:
	stage = Stage.LEAVING
	if _loaded > 0:
		_say(_crew[0], BUSY_LEAVE_LINES if _loaded >= BUSY else LEAVE_LINES, 2.5)
	_walk_crew([depot + Vector3(-0.7, 0.0, 0.0), depot + Vector3(0.7, 0.0, 0.0)])


## Back at the depot: the crew and the cart go, ready for the next one.
func _clear_up() -> void:
	for npc in _crew:
		npc.queue_free()
	_crew.clear()
	_cart.visible = false
	_body = null
	_rest = TRIP_REST
	stage = Stage.IDLE


# --- Helpers ----------------------------------------------------------------------

func _all_arrived() -> bool:
	for npc in _crew:
		if npc.is_walking():
			return false
	return true


## True once the first of them is close enough to the body to see who's
## standing over it.
func _crew_near_body() -> bool:
	return _flat(_crew[0].global_position - _body_position()).length() < NEAR_BODY


func _player_in_the_way() -> bool:
	return is_instance_valid(_body) and _player_over(_body)


func _player_over(body: Node3D) -> bool:
	var player := _get_player()
	return player != null and _flat(player.global_position - _position_of(body)).length() < CLEAR_DISTANCE


## False once it's gone, or somebody's taken it already.
func _still_there(body: Node3D) -> bool:
	return is_instance_valid(body) and body.is_in_group(Thug.BODY_GROUP)


func _player_position() -> Vector3:
	var player := _get_player()
	return player.global_position if player else global_position


func _get_player() -> Node3D:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	return _player


func _body_position() -> Vector3:
	return _position_of(_body) if is_instance_valid(_body) else depot


func _position_of(body: Node3D) -> Vector3:
	return body.body_position() if body.has_method("body_position") else body.global_position


static func _length_of(path: PackedVector3Array) -> float:
	var total := 0.0
	for i in range(1, path.size()):
		total += path[i].distance_to(path[i - 1])
	return total


func _say(npc: Npc, lines: Array[String], seconds := 3.5) -> void:
	if not is_instance_valid(npc):
		return
	npc.say(lines.pick_random(), seconds)
	_speak_in = SPEECH_GAP


## Keeps the cart in front of the pusher, swinging round after them as they
## turn, its wheels rolling as it goes.
func _push_cart(delta: float) -> void:
	var pusher := _crew[0]
	if not is_instance_valid(pusher):
		return
	var facing := _flat(pusher.model.global_transform.basis * Vector3.FORWARD).normalized()
	if facing.length_squared() > 0.01:
		_cart_dir = _cart_dir.slerp(facing, clampf(CART_TURN * delta, 0.0, 1.0)).normalized()
	var target := pusher.global_position + _cart_dir * CART_OFFSET
	target.y = pusher.global_position.y - 0.05
	var moved := _flat(target - _cart.global_position).length()
	_cart.global_position = target
	_cart.basis = Basis.looking_at(_cart_dir, Vector3.UP)
	for wheel: Node3D in _cart.get_meta("wheels", []):
		wheel.rotate_object_local(Vector3.UP, -moved / WHEEL_RADIUS)


## As many bags as they've loaded, side by side and stacked once there's more
## than one (as many as the cart takes; nobody's counting past that).
func _show_bags() -> void:
	for i in _bags.size():
		var bag := _bags[i]
		bag.visible = i < _loaded
		var alone := _loaded == 1
		bag.scale.x = 1.0 if alone else BAG_WIDTH
		bag.position = Vector3(0.0 if alone else STACK[i].x, STACK[i].y * LAYER, 0.0)


# --- The cart ----------------------------------------------------------------------

## A low steel flatbed on four solid wheels with a push bar, its sides
## stencilled with the crew's number. Forward is -Z (away from the pusher).
func _build_cart() -> Node3D:
	var cart := Node3D.new()
	cart.name = "RecyclerCart"
	var steel := MegablockKit.rusted_metal()
	var paint := MegablockKit.metal_panel(Color(0.55, 0.3, 0.08))
	var dark := MegablockKit.flat(Color(0.05, 0.05, 0.05), 0.8)
	var length := 1.5
	var width := 0.72
	var deck_y := 0.42
	# The bed and its low sides.
	cart.add_child(_box(Vector3(width, 0.06, length), Vector3(0.0, deck_y, -length / 2.0), steel))
	for side: float in [-1.0, 1.0]:
		cart.add_child(_box(Vector3(0.04, 0.18, length), Vector3(side * (width / 2.0 - 0.02), deck_y + 0.12, -length / 2.0), paint))
	cart.add_child(_box(Vector3(width, 0.18, 0.04), Vector3(0.0, deck_y + 0.12, -length + 0.02), paint))
	# Hazard band across the front.
	cart.add_child(_box(Vector3(width + 0.01, 0.06, 0.045), Vector3(0.0, deck_y + 0.16, -length + 0.02), MegablockKit.hazard_stripes()))
	# Wheels on short axles under the bed.
	var wheels: Array[Node3D] = []
	for z: float in [-0.2, -length + 0.2]:
		for side: float in [-1.0, 1.0]:
			var wheel := MeshInstance3D.new()
			var tyre := CylinderMesh.new()
			tyre.top_radius = WHEEL_RADIUS
			tyre.bottom_radius = WHEEL_RADIUS
			tyre.height = 0.08
			tyre.radial_segments = 14
			tyre.material = dark
			wheel.mesh = tyre
			wheel.position = Vector3(side * (width / 2.0 - 0.06), WHEEL_RADIUS, z)
			wheel.rotation.z = PI / 2.0
			cart.add_child(wheel)
			wheels.append(wheel)
		cart.add_child(_box(Vector3(width - 0.1, 0.05, 0.05), Vector3(0.0, 0.14, z), steel))
		cart.add_child(_box(Vector3(0.06, deck_y - 0.14, 0.06), Vector3(0.0, (deck_y + 0.14) / 2.0, z), steel))
	cart.set_meta("wheels", wheels)
	# Push bar at the back, at hand height.
	for side: float in [-1.0, 1.0]:
		var upright := _box(Vector3(0.035, 0.6, 0.035), Vector3(side * 0.3, deck_y + 0.3, 0.08), steel)
		upright.rotation.x = -0.35
		cart.add_child(upright)
	cart.add_child(_box(Vector3(0.66, 0.04, 0.04), Vector3(0.0, deck_y + 0.56, 0.18), dark))
	# Crew number on both sides.
	for side: float in [-1.0, 1.0]:
		var label := Label3D.new()
		label.text = "RECYCLER 7"
		label.font_size = 48
		label.pixel_size = 0.0035
		label.modulate = Color(0.85, 0.8, 0.7, 0.85)
		label.outline_size = 0
		label.position = Vector3(side * (width / 2.0 + 0.003), deck_y + 0.12, -length / 2.0)
		label.rotation.y = side * PI / 2.0
		cart.add_child(label)
	# The body bags, shown once someone's in them.
	var bag_mesh := CapsuleMesh.new()
	bag_mesh.radius = 0.24
	bag_mesh.height = 1.55
	bag_mesh.radial_segments = 16
	bag_mesh.rings = 6
	var bag_material := StandardMaterial3D.new()
	bag_material.albedo_color = Color(0.12, 0.13, 0.11)
	bag_material.roughness = 0.35
	bag_material.metallic_specular = 0.6
	bag_mesh.material = bag_material
	for i in STACK.size():
		var holder := Node3D.new()
		holder.name = "BodyBag%d" % (i + 1)
		var bag := MeshInstance3D.new()
		bag.mesh = bag_mesh
		bag.rotation.x = PI / 2.0
		bag.scale = Vector3(1.0, 0.92, 0.6)
		bag.position = Vector3(0.0, deck_y + 0.17, -length / 2.0)
		holder.add_child(bag)
		# Zip down the middle and a toe tag.
		holder.add_child(_box(Vector3(0.02, 0.01, 1.3), Vector3(0.0, deck_y + 0.32, -length / 2.0), MegablockKit.flat(Color(0.5, 0.48, 0.42), 0.5, 0.8)))
		holder.add_child(_box(Vector3(0.07, 0.005, 0.04), Vector3(0.08, deck_y + 0.3, -length + 0.12), MegablockKit.flat(Color(0.8, 0.7, 0.4))))
		cart.add_child(holder)
		_bags.append(holder)
	_show_bags()
	return cart


static func _box(size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	return instance


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
