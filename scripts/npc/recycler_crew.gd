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
## A body takes part by having these methods (see Thug):
##   body_position() -> Vector3: where it lies.
##   cart_away(): it's been bagged; take it out of the world.
##   navigation_map() -> RID (optional): a map covering the ground round it,
##       when it lies outside the townsfolk's.

enum Stage { IDLE, ARRIVING, WAITING, BAGGING, LEAVING }

## Seconds from someone calling for them to the crew arriving.
const RESPONSE_TIME := 45.0
## Seconds a body lies there before they come anyway, called or not.
const FALLBACK_TIME := 150.0
const CHECK_EVERY := 1.0
## How close the player can be before the crew stop and wait for them to go.
const CLEAR_DISTANCE := 2.6
## They only stop for the player once they're this close to the body.
const NEAR_BODY := 7.0
## Time spent crouched over the body, bagging it.
const BAG_TIME := 4.0
## Gives up on a walk that takes longer than this (stuck somewhere) and
## carries on as if they'd got there.
const WALK_TIMEOUT := 60.0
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
const LEAVE_LINES: Array[String] = [
	"Ninety kilos to the vats. Not bad.",
	"Nothing to see. Go about your business.",
	"Emperor provides, citizen.",
]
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
var _bag: Node3D
var _timer := 0.0
var _speak_in := 0.0
## True while the cart rolls along in front of the pusher; false while parked.
var _cart_follow := true
## Which way the cart points (flat, unit); turns after the pusher smoothly.
var _cart_dir := Vector3.FORWARD
## Walking back to the parked cart's push bar before setting off.
var _fetching_cart := false
var _player: Node3D
var _done := {}  # Node3D (a body) -> true, once dealt with


func _ready() -> void:
	_cart = _build_cart()
	_cart.visible = false
	add_child(_cart)


func _physics_process(delta: float) -> void:
	_speak_in -= delta
	match stage:
		Stage.IDLE:
			_check_in -= delta
			if _check_in <= 0.0:
				_check_in = CHECK_EVERY
				var body := _due_body()
				if body:
					_dispatch(body)
		Stage.ARRIVING:
			_timer += delta
			if not is_instance_valid(_body):
				_leave()
			elif _player_in_the_way() and _crew_near_body():
				_hold()
			elif _all_arrived() or _timer > WALK_TIMEOUT:
				_start_bagging()
		Stage.WAITING:
			if not is_instance_valid(_body):
				_leave()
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
		Stage.LEAVING:
			_timer += delta
			if _fetching_cart:
				if not _crew[0].is_walking() or _timer > WALK_TIMEOUT:
					_set_off()
			elif _all_arrived() or _timer > WALK_TIMEOUT:
				_clear_up()
	if stage != Stage.IDLE and not _crew.is_empty():
		if _cart_follow and stage == Stage.ARRIVING and _flat(_crew[0].global_position - _body_position()).length() < CART_PARK:
			_cart_follow = false
		if _cart_follow:
			_push_cart(delta)


# --- Deciding when to come ----------------------------------------------------

## The first body whose time has come, or null.
func _due_body() -> Node3D:
	var now := Time.get_ticks_msec()
	for node in get_tree().get_nodes_in_group(Thug.BODY_GROUP):
		var body := node as Node3D
		if body == null or _done.has(body) or not body.has_method("cart_away"):
			continue
		var died: int = body.get_meta("died_at", now)
		var due := died + int(FALLBACK_TIME * 1000.0)
		if body.has_meta("recyclers_called_at"):
			due = mini(due, int(body.get_meta("recyclers_called_at")) + int(RESPONSE_TIME * 1000.0))
		if now >= due:
			return body
	return null


# --- The job --------------------------------------------------------------------

func _dispatch(body: Node3D) -> void:
	_body = body
	_done[body] = true
	var map := RID()
	if body.has_method("navigation_map"):
		map = body.navigation_map()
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
		if map.is_valid():
			npc.agent.set_navigation_map(map)
		_crew.append(npc)
	_cart_dir = _flat(_body_position() - depot).normalized()
	if _cart_dir.length_squared() < 0.01:
		_cart_dir = Vector3.FORWARD
	_cart_follow = true
	_cart.global_position = _crew[0].global_position + _cart_dir * CART_OFFSET
	_cart.basis = Basis.looking_at(_cart_dir, Vector3.UP)
	_cart.visible = true
	_bag_visible(false)
	_say(_crew[0], ARRIVE_LINES, 2.0)
	# The block's PA warns everyone off while they work.
	PaSystem.announce_event(get_tree(), "recyclers")
	_go_to_body()


func _go_to_body() -> void:
	stage = Stage.ARRIVING
	_timer = 0.0
	var spots := _spots_by_body()
	for i in _crew.size():
		_crew[i].walk_to(spots[i])


## Where each of them stands to lift the body: one at the head end and one at
## the feet, on the side they come from.
func _spots_by_body() -> Array[Vector3]:
	var at := _body_position()
	var from := _flat(depot - at)
	if from.length_squared() < 0.01:
		from = Vector3.BACK
	from = from.normalized()
	var side := from.cross(Vector3.UP).normalized()
	var spots: Array[Vector3] = []
	spots.append(at + from * 0.9 + side * 0.55)
	spots.append(at + from * 0.9 - side * 0.55)
	return spots


func _hold() -> void:
	stage = Stage.WAITING
	for npc in _crew:
		npc.stop()
	_say(_crew[0], WAIT_LINES)


func _start_bagging() -> void:
	stage = Stage.BAGGING
	_timer = BAG_TIME
	var at := _body_position()
	for npc in _crew:
		npc.stop()
		npc.face(at)
		npc.play_action("crouch")
	_say(_crew[1], BAG_LINES, 1.0)


func _load_body() -> void:
	if is_instance_valid(_body):
		_body.cart_away()
	_bag_visible(true)
	for npc in _crew:
		npc.stop_action()
		npc.play_action("pick_up")
	_say(_crew[0], LEAVE_LINES, 2.5)
	_leave.call_deferred()


## Back to the cart first, if it was left parked, then off home.
func _leave() -> void:
	stage = Stage.LEAVING
	_timer = 0.0
	if _cart_follow:
		_set_off()
		return
	_fetching_cart = true
	_crew[0].walk_to(_cart.global_position - _cart_dir * CART_OFFSET)
	_crew[1].walk_to(_cart.global_position - _cart_dir * CART_OFFSET + _cart_dir.cross(Vector3.UP) * 1.0)


func _set_off() -> void:
	_fetching_cart = false
	_cart_follow = true
	_timer = 0.0
	for i in _crew.size():
		_crew[i].walk_to(depot + Vector3(-0.7 + 1.4 * i, 0.0, 0.0))


## Back at the depot: the crew and the cart go, ready for the next one.
func _clear_up() -> void:
	for npc in _crew:
		npc.queue_free()
	_crew.clear()
	_cart.visible = false
	_body = null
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
	var player := _get_player()
	if player == null or not is_instance_valid(_body):
		return false
	return _flat(player.global_position - _body_position()).length() < CLEAR_DISTANCE


func _player_position() -> Vector3:
	var player := _get_player()
	return player.global_position if player else global_position


func _get_player() -> Node3D:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	return _player


func _body_position() -> Vector3:
	if is_instance_valid(_body):
		if _body.has_method("body_position"):
			return _body.body_position()
		return _body.global_position
	return depot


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


func _bag_visible(on: bool) -> void:
	if _bag:
		_bag.visible = on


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
	# The body bag, shown once someone's in it.
	_bag = Node3D.new()
	_bag.name = "BodyBag"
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
	var bag := MeshInstance3D.new()
	bag.mesh = bag_mesh
	bag.rotation.x = PI / 2.0
	bag.scale = Vector3(1.0, 0.92, 0.6)
	bag.position = Vector3(0.0, deck_y + 0.17, -length / 2.0)
	_bag.add_child(bag)
	# Zip down the middle and a toe tag.
	_bag.add_child(_box(Vector3(0.02, 0.01, 1.3), Vector3(0.0, deck_y + 0.32, -length / 2.0), MegablockKit.flat(Color(0.5, 0.48, 0.42), 0.5, 0.8)))
	_bag.add_child(_box(Vector3(0.07, 0.005, 0.04), Vector3(0.08, deck_y + 0.3, -length + 0.12), MegablockKit.flat(Color(0.8, 0.7, 0.4))))
	cart.add_child(_bag)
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
