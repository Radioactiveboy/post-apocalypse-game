class_name LiftLanding
extends Node3D
## One floor's end of Lift 1: the shaft as it is here, a pair of doors that
## open with the car's, the surround with its board and call button, and
## whatever's been done to keep it shut until the lift runs: the Kings' bars,
## the Boyz' plates, a chain. Each floor adds its own (place()).
##
## The origin is the middle of the doorway on the floor, in the line of the
## wall the shafts are in; -Z faces out into the lobby.

const GROUP := "lift_landing"
const DOOR := LiftCar.DOOR
const LEAF_Z := 0.3
const SHAFT := Vector2(1.72, 3.5)
const CUT_TIME := 7.0
const GUN_SAFE := "Not with them shooting. You'd be lit up like a shop. Wait for the kettle."

## Its id in LiftStops.
var floor_id := "g"
## How much of the shaft's to be seen, up from the floor and down.
var tall := 3.6
var deep := 3.4
## Whether the wall round the doorway's to be built too (a RoomGrid floor).
var walled := false
## The hole that's been left for it, edge to edge, and what the wall's made of.
var hole := Vector2(-2.0, 1.8)
var wall_look: Material
## Nothing but the shaft and the doors: somebody else has done the surround.
var bare := false

var _leaves: Array = []
var _barrier: CollisionShape3D
var _shut: Node3D
var _number: Label3D
var _state: Label3D
var _spot: DagboreSpot
var _button: StandardMaterial3D
var _was := ""
var _cutting := false
var _ajar := 0.0


## Puts one on a floor, `xform` in `parent`'s space.
static func place(parent: Node3D, id: String, xform: Transform3D, with_wall := false) -> LiftLanding:
	var landing := LiftLanding.new()
	landing.name = "LiftLanding"
	landing.floor_id = id
	landing.walled = with_wall
	landing.transform = xform
	parent.add_child(landing)
	return landing


static func find(tree: SceneTree, id: String) -> LiftLanding:
	for node in tree.get_nodes_in_group(GROUP):
		if (node as LiftLanding).floor_id == id and not node.is_queued_for_deletion():
			return node
	return null


func _ready() -> void:
	add_to_group(GROUP)
	_shaft()
	_doors()
	if walled:
		_wall()
	if not bare:
		_surround()
	_shut = Node3D.new()
	_shut.name = "Shut"
	add_child(_shut)
	_shut_up()
	_spot = DagboreSpot.new()
	_spot.name = "CallSpot"
	_spot.size = Vector3(2.9, 2.3, 1.3)
	_spot.position = Vector3(0.0, 0.0, -0.85)
	_spot.marker = Vector3(-1.45, 1.35, 0.5)
	_spot.use = _use
	add_child(_spot)
	LiftKit.keep(self, 46.0)
	_refresh()


func _process(_delta: float) -> void:
	_refresh()


## Open for business: what's in the way has gone.
func is_clear() -> bool:
	return LiftStops.is_open(LiftStops.at(floor_id))


func _refresh() -> void:
	var lift := PassengerLift.find(get_tree())
	var now := "shut"
	if is_clear():
		now = "here" if lift and lift.is_at(floor_id) else "coming" if lift and lift.is_coming(floor_id) else "clear"
	elif floor_id == "3" and not DialogueState.has_flag(LiftStops.CUT):
		now = "plated"
	if _number and lift:
		_number.text = lift.shown_floor() if DialogueState.has_flag(LiftStops.RUNNING) else ""
	if now == _was:
		return
	_was = now
	_shut.visible = not is_clear()
	for body in _shut.find_children("*", "CollisionShape3D", true, false):
		(body as CollisionShape3D).disabled = not _shut.visible
	_spot.verb = {"plated": "Cut open", "clear": "Call", "coming": "Wait for", "here": "Open"}.get(now, "Try")
	_spot.label = "Landing" if now == "plated" else "Lift"
	_spot.tag = {"shut": "OUT OF SERVICE", "plated": "PLATED OVER"}.get(now, "")
	if _button:
		LiftKit.light_bulb(_button, now in ["clear", "coming", "here"])
	if _state:
		_state.text = {"clear": "呼出 CALL", "coming": "到着中", "here": "開"}.get(now, "運行停止")
		_state.modulate = LiftKit.JADE if now != "shut" and now != "plated" else LiftKit.RED


func _use(player: Node) -> void:
	var lift := PassengerLift.find(get_tree())
	match _was:
		"plated":
			_cut(player)
		"shut":
			var stop := LiftStops.at(floor_id)
			player.message.emit(stop.get("why", "") if DialogueState.has_flag(LiftStops.RUNNING) and stop.has("why") else "Dead. The lift's stopped, and the drive that works it is up on Floor 4.")
		_:
			LiftKit.sound(self, "relay_1", Vector3(-1.4, 1.2, -0.3), -4.0)
			if lift:
				lift.call_to(floor_id)


# --- Doors ------------------------------------------------------------------------

func move_doors(open: bool) -> void:
	if not open:
		_barrier.set_deferred("disabled", false)
	var move := create_tween()
	move.tween_method(_slide, _ajar, 1.0 if open else 0.0, LiftCar.OPEN_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await move.finished
	if open:
		_barrier.set_deferred("disabled", true)


func put_doors(open: bool) -> void:
	_slide(1.0 if open else 0.0)
	_barrier.set_deferred("disabled", open)


func _slide(ajar: float) -> void:
	_ajar = ajar
	for leaf: Array in _leaves:
		(leaf[0] as Node3D).position.x = lerpf(leaf[1], leaf[2], ajar)


func _doors() -> void:
	for s: float in [-1.0, 1.0]:
		for k in 2:
			var leaf := Node3D.new()
			leaf.name = "Leaf"
			add_child(leaf)
			var batch := MeshBatch.new()
			batch.bevel_box(LiftHall._door_steel(), Vector3(0.55, DOOR.y, 0.04), Transform3D(Basis.IDENTITY, Vector3(0.0, DOOR.y / 2.0, 0.0)), 0.008, false)
			for y: float in [0.5, 1.72]:
				batch.bevel_box(LiftKit.green(), Vector3(0.42, 0.76 if y < 1.0 else 0.9, 0.016), Transform3D(Basis.IDENTITY, Vector3(0.0, y, -0.022)), 0.008, false)
			if k == 0:
				batch.box_at(MegablockKit.hazard_stripes(), Vector3(0.07, DOOR.y - 0.02, 0.012), Vector3(-s * 0.235, DOOR.y / 2.0, -0.026), false)
			batch.build(leaf, "Steel", false)
			var shut := s * (0.275 + 0.55 * k)
			leaf.position = Vector3(shut, 0.0, LEAF_Z + 0.05 * k)
			_leaves.append([leaf, shut, s * (1.385 + 0.03 * k)])
	var body := StaticBody3D.new()
	body.name = "DoorBody"
	_barrier = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(DOOR.x, 2.8, 0.14)
	_barrier.shape = box
	_barrier.position = Vector3(0.0, 1.4, LEAF_Z)
	body.add_child(_barrier)
	add_child(body)


# --- The shaft ----------------------------------------------------------------------

func _shaft() -> void:
	var batch := MeshBatch.new()
	var dark := GrimeMaterials.dirty_concrete(Color(0.24, 0.22, 0.2))
	var iron := LiftKit.dark()
	var whole := tall + deep
	var mid := (tall - deep) / 2.0
	var near := 0.2
	var along := SHAFT.y - near
	for s: float in [-1.0, 1.0]:
		batch.box_at(dark, Vector3(0.1, whole, along), Vector3(s * (SHAFT.x + 0.05), mid, near + along / 2.0), false)
		batch.box_at(FurnitureKit.bright_metal(), Vector3(0.06, whole, 0.1), Vector3(s * (SHAFT.x - 0.03), mid, near + along / 2.0 + 0.2), false)
		# The wall beside the doors, from the inside.
		batch.box_at(dark, Vector3(SHAFT.x - DOOR.x / 2.0 - 0.32, whole, 0.04), Vector3(s * (SHAFT.x + DOOR.x / 2.0 + 0.32) / 2.0, mid, near), false)
	batch.box_at(dark, Vector3(SHAFT.x * 2.0, whole, 0.1), Vector3(0.0, mid, SHAFT.y + 0.05), false)
	for y: float in [tall, -deep]:
		batch.box_at(LiftKit.void_black(), Vector3(SHAFT.x * 2.0, 0.04, along), Vector3(0.0, y, near + along / 2.0), false)
	# The sill, from the lobby's floor right through the wall to the car's, a
	# hair proud of both: the floors stop at the wall's middle, and whatever
	# isn't covered here is a hole out of the world (check_lift_gaps.gd).
	# What's stood on is level with them, so nobody trips.
	batch.box_at(iron, Vector3(DOOR.x + 0.7, 0.124, 0.66), Vector3(0.0, -0.058, 0.17), false)
	batch.add_solid(Vector3(DOOR.x + 0.7, 0.12, 0.66), Transform3D(Basis.IDENTITY, Vector3(0.0, -0.06, 0.17)))
	# The track the doors hang from, which shuts the gap over them.
	batch.box_at(iron, Vector3(DOOR.x + 0.3, 0.06, 0.32), Vector3(0.0, DOOR.y + 0.04, 0.35), false)
	batch.box_at(FurnitureKit.bright_metal(), Vector3(DOOR.x, 0.012, 0.3), Vector3(0.0, 0.005, 0.3), false)
	batch.box_at(dark, Vector3(SHAFT.x * 2.0, deep, 0.05), Vector3(0.0, -deep / 2.0 - 0.12, near), false)
	batch.box_at(dark, Vector3(SHAFT.x * 2.0, maxf(tall - DOOR.y, 0.1), 0.05), Vector3(0.0, (tall + DOOR.y) / 2.0, near), false)
	var z := SHAFT.y - 0.06
	for k in int(whole / 1.3):
		batch.box_at(iron, Vector3(SHAFT.x * 2.0, 0.1, 0.1), Vector3(0.0, -deep + 0.7 + 1.3 * k, z), false)
	for p in 3:
		batch.cylinder(ServiceFittings.rusty(), 0.06 + 0.015 * p, whole, Transform3D(Basis.IDENTITY, Vector3(0.8 + 0.25 * p, mid, z - 0.1)), false, false, 10)
	batch.bevel_box(iron, Vector3(0.44, 0.18, 0.12), Transform3D(Basis.IDENTITY, Vector3(-0.7, 1.9, z - 0.05)), 0.02, false)
	batch.box_at(MegablockKit.glow(LiftKit.LAMP, 3.5), Vector3(0.34, 0.07, 0.03), Vector3(-0.7, 1.9, z - 0.12), false)
	batch.build(self, "Shaft", false)
	LiftKit.led(self, LiftStops.at(floor_id)["label"], Vector3(0.0, 1.55, z - 0.06), 180.0, 0.9, LiftKit.LAMP.darkened(0.35))


## The lobby's own back wall, round the doorway.
func _wall() -> void:
	var batch := MeshBatch.new()
	var concrete := wall_look if wall_look else MegablockKit.concrete()
	var high := NorthDeck.HEIGHT + RoomGrid.ROOF
	# Out to the posts at either side of the hole.
	for span: Vector2 in [Vector2(hole.x, -DOOR.x / 2.0), Vector2(DOOR.x / 2.0, hole.y)]:
		batch.box_at(concrete, Vector3(span.y - span.x, high, RoomGrid.WALL), Vector3((span.x + span.y) / 2.0, high / 2.0, 0.0))
	batch.box_at(concrete, Vector3(DOOR.x, high - DOOR.y, RoomGrid.WALL), Vector3(0.0, (high + DOOR.y) / 2.0, 0.0))
	batch.build(self, "Wall")


# --- The surround ---------------------------------------------------------------------

func _surround() -> void:
	var batch := MeshBatch.new()
	var iron := LiftKit.dark()
	var green := LiftKit.green()
	var face := -0.15
	for s: float in [-1.0, 1.0]:
		var jamb := PackedVector2Array([Vector2(0.0, 0.34), Vector2(0.42, 0.14), Vector2(0.42, -0.06), Vector2(0.3, -0.16), Vector2(0.1, -0.16), Vector2(0.0, -0.06)])
		if s < 0.0:
			for k in jamb.size():
				jamb[k].x = -jamb[k].x
		batch.prism(green, jamb, DOOR.y + 0.4, Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Vector3(s * DOOR.x / 2.0, (DOOR.y + 0.4) / 2.0, face)), false)
		batch.box_at(MegablockKit.hazard_stripes(), Vector3(0.18, 0.6, 0.012), Vector3(s * (DOOR.x / 2.0 + 0.2), 0.4, face - 0.165), false)
		batch.box_at(MegablockKit.glow(LiftKit.JADE, 1.2), Vector3(0.02, 1.3, 0.012), Vector3(s * (DOOR.x / 2.0 + 0.2), 1.6, face - 0.165), false)
	batch.bevel_box(green, Vector3(DOOR.x + 0.84, 0.5, 0.24), Transform3D(Basis.IDENTITY, Vector3(0.0, DOOR.y + 0.27, face - 0.1)), 0.05, false)
	batch.bevel_box(iron, Vector3(1.9, 0.36, 0.05), Transform3D(Basis.IDENTITY, Vector3(0.0, DOOR.y + 0.27, face - 0.23)), 0.02, false)
	batch.box_at(LiftKit.void_black(), Vector3(1.8, 0.28, 0.01), Vector3(0.0, DOOR.y + 0.27, face - 0.258), false)
	# The liner through the wall.
	for s: float in [-1.0, 1.0]:
		batch.box_at(iron, Vector3(0.04, DOOR.y, 0.42), Vector3(s * (DOOR.x / 2.0 + 0.01), DOOR.y / 2.0, 0.04), false)
	batch.box_at(iron, Vector3(DOOR.x, 0.04, 0.42), Vector3(0.0, DOOR.y + 0.01, 0.04), false)
	batch.box_at(MegablockKit.hazard_stripes(), Vector3(DOOR.x, 0.01, 0.3), Vector3(0.0, 0.03, face - 0.2), false)
	# The call plate.
	_button = LiftKit.bulb(LiftKit.JADE, false, 3.4)
	var at := Vector3(-DOOR.x / 2.0 - 0.2, 1.24, face - 0.16)
	batch.bevel_box(iron, Vector3(0.24, 0.42, 0.05), Transform3D(Basis.IDENTITY, at), 0.02, false)
	batch.bevel_box(LiftKit.brass(), Vector3(0.19, 0.36, 0.02), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.0, -0.03)), 0.01, false)
	var turn := Basis(Vector3.RIGHT, PI / 2.0)
	batch.cylinder(iron, 0.06, 0.02, Transform3D(turn, at + Vector3(0.0, 0.04, -0.045)), true, false, 18)
	batch.cylinder(_button, 0.045, 0.028, Transform3D(turn, at + Vector3(0.0, 0.04, -0.05)), true, false, 18)
	batch.build(self, "Surround", false)
	var board := Vector3(0.0, DOOR.y + 0.27, face - 0.266)
	_number = LiftKit.led(self, "", board + Vector3(0.66, 0.0, 0.0), 180.0, 0.27, LiftKit.LAMP)
	_state = LiftKit.led(self, "運行停止", board + Vector3(-0.2, 0.0, 0.0), 180.0, 0.17, LiftKit.RED)


# --- Shut ------------------------------------------------------------------------------

## What's in the way until the lift's running, and it's dealt with.
func _shut_up() -> void:
	var batch := MeshBatch.new()
	match floor_id:
		"3":
			var plates: Array[Material] = [GrimeMaterials.rusted_metal(Color(0.5, 0.44, 0.4)), MegablockKit.metal_panel(Color(0.32, 0.35, 0.33))]
			for row in 3:
				batch.box(plates[row % 2], Vector3(2.5, 0.84, 0.04), Transform3D(Basis(Vector3.BACK, 0.012 * (row % 3 - 1)), Vector3(0.0, 0.44 + row * 0.82, -0.36 - 0.02 * (row % 2))), false)
				for s: float in [-1.0, 1.0]:
					for n in 3:
						batch.cylinder(FurnitureKit.black_iron(), 0.03, 0.03, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(s * 1.14, 0.16 + row * 0.82 + n * 0.28, -0.4)), true, false, 6)
			batch.add_solid(Vector3(2.5, 2.5, 0.06), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.25, -0.31)))
		"4":
			for n in 15:
				batch.box(FurnitureKit.bright_metal(), Vector3(0.09, 0.05, 0.03), Transform3D(Basis(Vector3.BACK, 0.9 if n % 2 == 0 else -0.5), Vector3(-0.55 + n * 0.078, 1.3 - sin(n * PI / 14.0) * 0.16, 0.24)), false)
			batch.bevel_box(LiftKit.brass(), Vector3(0.09, 0.11, 0.05), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.06, 0.23)), 0.015, false)
		"2":
			var iron := FloorGrime.iron(Color(0.4, 0.35, 0.31))
			for k in 9:
				batch.rod(iron, 0.022, Vector3(-1.04 + 0.26 * k, 0.0, 0.12), Vector3(-1.04 + 0.26 * k, DOOR.y, 0.12))
			for y: float in [0.3, 1.2, 2.1]:
				batch.box_at(iron, Vector3(DOOR.x, 0.07, 0.03), Vector3(0.0, y, 0.09), false)
			BrutalistKit.crown_tag(batch, Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 1.5, 0.07)), 0.6)
			batch.add_solid(Vector3(DOOR.x, DOOR.y, 0.1), Transform3D(Basis.IDENTITY, Vector3(0.0, DOOR.y / 2.0, 0.12)))
		"1":
			# The residents have been round with tape, and then with paper.
			for k in 3:
				batch.box(MegablockKit.hazard_stripes(), Vector3(2.5, 0.07, 0.006), Transform3D(Basis(Vector3.BACK, [0.34, -0.28, 0.05][k]), Vector3(0.0, 1.0 + 0.32 * k, 0.1 + 0.01 * k)), false)
			for n in 5:
				batch.box(MegablockKit.flat(Color(0.74, 0.7, 0.6).darkened(0.06 * n), 0.95), Vector3(0.2, 0.28, 0.004), Transform3D(Basis(Vector3.BACK, 0.07 * (n % 3 - 1)), Vector3(-0.78 + 0.38 * n, 1.62 + 0.11 * (n % 2), 0.255)), false)
			UnclaimedKit.words(_shut, "NO LIFT\nMIND THE OLD ONES\nON THE STAIRS", Vector3(0.55, 0.62, 0.26), 180.0, 0.12, Color(0.6, 0.55, 0.42), UnclaimedKit.STENCIL)
		"g":
			UnclaimedKit.words(_shut, "WHO'S", Vector3(0.57, 2.0, 0.26), 180.0, 0.26, Color(0.62, 0.06, 0.04), UnclaimedKit.STENCIL)
			UnclaimedKit.words(_shut, "UP THERE?", Vector3(-0.55, 1.98, 0.26), 180.0, 0.17, Color(0.62, 0.06, 0.04), UnclaimedKit.STENCIL)
			UnclaimedKit.words(_shut, "MY KIDS\nARE ON 22", Vector3(0.56, 0.56, 0.26), 180.0, 0.16, Color(0.6, 0.55, 0.42), UnclaimedKit.STENCIL)
	if not batch.is_empty():
		batch.build(_shut, "InTheWay", false)


## Floor 3's plates, with the cutter off the workshop wall. It takes a while,
## and everybody can see you.
func _cut(player: Node) -> void:
	if _cutting:
		return
	if not DialogueState.has_flag(LiftStops.RUNNING):
		player.message.emit("You could cut it. There's nothing behind it but a long way down.")
		return
	var crew := WarCrew.find(get_tree())
	if crew and not crew.is_quiet():
		player.message.emit(GUN_SAFE)
		return
	_cutting = true
	player.message.emit("You borrow the Boyz' cutter. It won't take long. It'll only feel it.")
	var sparks := CPUParticles3D.new()
	sparks.amount = 50
	sparks.lifetime = 0.5
	sparks.direction = Vector3(0.0, 0.2, -1.0)
	sparks.spread = 50.0
	sparks.initial_velocity_min = 1.5
	sparks.initial_velocity_max = 4.5
	sparks.scale_amount_min = 0.5
	var bit := BoxMesh.new()
	bit.size = Vector3.ONE * 0.016
	bit.material = MegablockKit.glow(Color(1.0, 0.7, 0.3), 7.0)
	sparks.mesh = bit
	add_child(sparks)
	var light := OmniLight3D.new()
	light.light_color = Color(0.7, 0.85, 1.0)
	light.omni_range = 5.0
	sparks.add_child(light)
	var hiss := WorldSounds.emitter(self, -4.0, 0.0, 26.0)
	hiss.stream = load("res://assets/audio/dagbore/valve_turn.ogg")
	var at := create_tween()
	for corner: Vector3 in [Vector3(-1.1, 0.1, -0.44), Vector3(-1.1, 2.4, -0.44), Vector3(1.1, 2.4, -0.44), Vector3(1.1, 0.1, -0.44)]:
		at.tween_callback(hiss.play)
		at.tween_property(sparks, "position", corner, CUT_TIME / 4.0 if corner.x + corner.y > -0.9 else 0.01)
	at.parallel().tween_method(func(_t: float) -> void: light.light_energy = randf_range(1.0, 5.0), 0.0, 1.0, CUT_TIME / 4.0)
	await at.finished
	sparks.queue_free()
	hiss.queue_free()
	LiftKit.sound(self, "contactor", Vector3(0.0, 1.0, -0.5), 0.0)
	DialogueState.set_flag(LiftStops.CUT)
	_cutting = false
	player.message.emit("The plates go down like a dropped tray. Behind them the landing doors are clean as the day they were hung. Floor 3's on the lift.")
