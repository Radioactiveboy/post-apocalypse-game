class_name MotorRoom
extends Node3D
## Where Lift 1's worked from: a room off the run behind the shafts on Floor 4
## (NorthDeck), with the three winding machines in it and the board that feeds
## them. Somebody's changed the lock for a Digi-Lock, and ground its maker's
## badge off. Inside, the feed to the drive's been taken out, tidily, and what
## to put in its place is up to you (PowerBoard, LiftPower).
##
## Flags: OPEN, and LiftPower's.

const RECT := Rect2(6.4, 50.4, 9.0, 7.0)
const HEIGHT := 3.6
const DOOR := Vector2(9.4, 11.4)
const OPEN := "motor_open"
## The old key's been tried in it.
const TRIED := "motor_key_tried"
const KEY := "motor_key"
const SEEN := "motor_seen"
## The machines: across, and how far in.
const MACHINES: Array[float] = [13.4, 10.6, 7.9]
const BACK := 55.3
const BOARD := Vector3(15.15, 0.0, 52.6)
const LOCK_LEVEL := 1

signal changed

var _door: PlantDoor
var _spot: DagboreSpot
var _sheave: Node3D
var _spin := 0.0
var _lamp: OmniLight3D
var _hum: AudioStreamPlayer3D
var _needle: Array[StandardMaterial3D] = []


static func find(tree: SceneTree) -> MotorRoom:
	return tree.get_first_node_in_group("motor_room") as MotorRoom


static func dress(q: NorthDeck) -> void:
	var room := MotorRoom.new()
	room.name = "MotorRoomWorks"
	room.add_to_group("motor_room")
	q.add_child(room)
	room._build(q)


func _build(q: NorthDeck) -> void:
	var i := q.index_of("MotorRoom")
	for k in MACHINES.size():
		_machine(q.batch_at(i, Vector3(MACHINES[k], 0.0, BACK)), MACHINES[k], k)
	_sheave = Node3D.new()
	_sheave.name = "Sheave"
	_sheave.position = Vector3(MACHINES[0], 1.35, BACK)
	add_child(_sheave)
	_wheel(_sheave, true)
	_board(q, i)
	_fittings(q, i)
	_lamp = OmniLight3D.new()
	_lamp.name = "WorkLamp"
	_lamp.position = Vector3(11.4, 3.0, 53.2)
	_lamp.omni_range = 8.5
	_lamp.distance_fade_enabled = true
	_lamp.distance_fade_begin = 22.0
	_lamp.distance_fade_length = 4.0
	add_child(_lamp)
	_hum = WorldSounds.emitter(self, -10.0, 4.0, 18.0)
	_hum.position = Vector3(MACHINES[0], 1.0, BACK)
	_hum.stream = CargoLift._looped("res://assets/audio/lift/winder_loop.ogg")
	_way_in()
	_light_up()


func _process(delta: float) -> void:
	var lift := PassengerLift.find(get_tree())
	var wanted := 0.0
	if lift and lift.going != "":
		wanted = 5.0
	_spin = move_toward(_spin, wanted, delta * 2.2)
	if _spin > 0.01:
		_sheave.rotate_x(_spin * delta)
	_hum.pitch_scale = 0.7 + _spin * 0.09
	for k in _needle.size():
		var lit := LiftPower.choice() == LiftPower.ALL[k] or (LiftPower.choice() == "" and fmod(Time.get_ticks_msec() / 1000.0 + k * 0.4, 1.2) < 0.6)
		LiftKit.light_bulb(_needle[k], lit)


func _light_up() -> void:
	var running := DialogueState.has_flag(LiftStops.RUNNING)
	_lamp.light_color = Color(1.0, 0.8, 0.52) if running else Color(1.0, 0.34, 0.2)
	_lamp.light_energy = 2.8 if running else 2.6
	if running and not _hum.playing:
		_hum.play.call_deferred()


# --- Getting in --------------------------------------------------------------------------

func _way_in() -> void:
	_door = PlantDoor.new()
	_door.name = "MotorDoor"
	_door.wide = DOOR.y - DOOR.x
	_door.position = Vector3((DOOR.x + DOOR.y) / 2.0, 0.0, RECT.position.y)
	_door.is_open = DialogueState.has_flag(OPEN)
	_door.label = ""
	_door.refuses = func(_player: Node) -> String: return "It doesn't shift. It's the lock."
	add_child(_door)
	# The lock: new, white, and too good for the door it's on.
	var at := Vector3(DOOR.x - 0.34, 1.3, RECT.position.y - 0.17)
	var batch := MeshBatch.new()
	batch.bevel_box(DraxKit.bone(), Vector3(0.24, 0.36, 0.07), Transform3D(Basis.IDENTITY, at), 0.02, false)
	batch.box_at(LiftKit.void_black(), Vector3(0.18, 0.1, 0.01), at + Vector3(0.0, 0.1, -0.037), false)
	for k in 9:
		batch.bevel_box(LiftKit.dark(), Vector3(0.042, 0.03, 0.012), Transform3D(Basis.IDENTITY, at + Vector3(-0.055 + 0.055 * (k % 3), 0.01 - 0.042 * (k / 3), -0.038)), 0.004, false)
	batch.build(self, "Lock", false)
	LiftKit.led(self, "LOCKED" if not DialogueState.has_flag(OPEN) else "OPEN", at + Vector3(0.0, 0.1, -0.045), 180.0, 0.06, LiftKit.RED if not DialogueState.has_flag(OPEN) else LiftKit.JADE).name = "LockWords"
	DraxKit.patch(self, at + Vector3(0.0, -0.13, -0.04), 180.0, 0.07)
	LiftKit.plate(self, Vector3(10.4, 2.46, RECT.position.y - 0.16), 180.0, "昇降機械室", "LIFT MOTOR ROOM  4-A", 1.2, LiftKit.GREEN, LiftKit.CREAM)
	_spot = DagboreSpot.new()
	_spot.name = "LockSpot"
	_spot.size = Vector3(2.4, 2.2, 1.5)
	_spot.position = Vector3(10.0, 0.0, RECT.position.y - 0.9)
	_spot.marker = Vector3(-0.9, 1.35, 0.7)
	_spot.verb = "Open"
	_spot.label = "Motor room"
	_spot.tag = "DIGI-LOCK"
	_spot.use = _try_lock
	add_child(_spot)
	if DialogueState.has_flag(OPEN):
		_spot.position.y = -30.0


func _try_lock(player: Node) -> void:
	if not DigiLock.has_tool(player.inventory):
		if DialogueState.has_flag(KEY) and not DialogueState.has_flag(TRIED):
			DialogueState.set_flag(TRIED)
			player.message.emit("Jakob's key turns in a hole that isn't there. Somebody's taken the old lock out and put a Digi-Lock in, new and white, with its maker's badge ground off. There's a bright patch where it was. You'll want something to hack it with. Ma Spanner, down on three, makes things.")
			changed.emit()
		else:
			player.message.emit("A Digi-Lock. It's newer than anything else on this deck, and somebody's ground the maker's badge off it." if not DialogueState.has_flag(KEY) else "The key's no good to it. It wants hacking. Ma Spanner, on three.")
		return
	LockPick.open_digital(player, "Motor room", LOCK_LEVEL, func() -> void: unlock())


func unlock() -> void:
	DialogueState.set_flag(OPEN)
	var words := get_node("LockWords") as Label3D
	words.text = "OPEN"
	words.modulate = LiftKit.JADE
	_spot.position.y = -30.0
	_door.open()
	changed.emit()


# --- The machines --------------------------------------------------------------------------

## A winding machine: a motor, a brake and a wheel as tall as you are, on a
## bed of girders. The ropes go down through the floor.
func _machine(batch: MeshBatch, x: float, k: int) -> void:
	var green := LiftKit.green() if k == 0 else MegablockKit.metal_panel(Color(0.22, 0.26, 0.23))
	var iron := LiftKit.dark()
	var brass := LiftKit.brass()
	batch.bevel_box(MegablockKit.old_concrete(), Vector3(2.1, 0.24, 3.0), Transform3D(Basis.IDENTITY, Vector3(x, 0.12, BACK)), 0.03)
	for s: float in [-1.0, 1.0]:
		batch.bevel_box(iron, Vector3(0.22, 0.3, 2.8), Transform3D(Basis.IDENTITY, Vector3(x + s * 0.5, 0.39, BACK)), 0.02, false)
		# The bearings.
		batch.prism(green, PackedVector2Array([Vector2(-0.42, 0.0), Vector2(0.42, 0.0), Vector2(0.2, 0.9), Vector2(-0.2, 0.9)]), 0.16, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(x + s * 0.38, 0.5, BACK)), false)
		batch.cylinder(brass, 0.17, 0.2, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(x + s * 0.4, 1.35, BACK)), true, false, 18)
	# The motor, round and ribbed, out to one side.
	var lie := Basis(Vector3.BACK, PI / 2.0)
	batch.cylinder(green, 0.46, 0.5, Transform3D(lie, Vector3(x - 0.76, 1.35, BACK)), true, false, 24)
	for n in 5:
		batch.cylinder(iron, 0.48, 0.03, Transform3D(lie, Vector3(x - 0.58 - n * 0.09, 1.35, BACK)), true, false, 24)
	batch.bevel_box(green, Vector3(0.44, 0.7, 0.7), Transform3D(Basis.IDENTITY, Vector3(x - 0.76, 0.68, BACK)), 0.04, false)
	# The brake: a pair of jaws, and a spring you can see the coils of.
	batch.cylinder(FurnitureKit.bright_metal(), 0.42, 0.14, Transform3D(lie, Vector3(x + 0.64, 1.35, BACK)), true, false, 24)
	for s: float in [-1.0, 1.0]:
		batch.bevel_box(LiftKit.vermilion(), Vector3(0.18, 0.72, 0.14), Transform3D(Basis(Vector3.RIGHT, s * 0.16), Vector3(x + 0.64, 1.28, BACK + s * 0.49)), 0.03, false)
	for n in 7:
		batch.cylinder(FurnitureKit.bright_metal(), 0.06, 0.016, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x + 0.64, 1.84, BACK - 0.27 + n * 0.09)), false, false, 12)
	# Ropes, down through the slab.
	for n in 5:
		for s: float in [-1.0, 1.0]:
			batch.rod(iron, 0.011, Vector3(x - 0.1 + n * 0.05, 1.35, BACK + s * 0.9), Vector3(x - 0.1 + n * 0.05, 0.0, BACK + s * 0.9))
	batch.add_solid(Vector3(2.0, 2.2, 2.6), Transform3D(Basis.IDENTITY, Vector3(x, 1.1, BACK)))
	LiftKit.led(self, str(k + 1), Vector3(x - 0.76, 0.72, BACK - 0.36), 180.0, 0.34, LiftKit.CYAN if k == 0 else LiftKit.RED.darkened(0.4))
	if k > 0:
		var still := Node3D.new()
		still.position = Vector3(x, 1.35, BACK)
		add_child(still)
		_wheel(still, false)


static func _wheel(parent: Node3D, kept: bool) -> void:
	var batch := MeshBatch.new()
	var lie := Basis(Vector3.BACK, PI / 2.0)
	var iron := FurnitureKit.black_iron() if kept else ServiceFittings.rusty()
	for s: float in [-1.0, 1.0]:
		batch.cylinder(iron, 0.95, 0.03, Transform3D(lie, Vector3(s * 0.16, 0.0, 0.0)), false, false, 36)
		for a in 6:
			batch.box(LiftKit.vermilion() if kept else iron, Vector3(0.05, 0.86, 0.1), Transform3D(Basis(Vector3.RIGHT, a * TAU / 6.0), Vector3(s * 0.12, 0.0, 0.0)) * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.43, 0.0)), false)
	batch.cylinder(iron, 0.9, 0.3, Transform3D(lie, Vector3.ZERO), false, false, 36)
	for n in 5:
		batch.cylinder(FurnitureKit.bright_metal(), 0.912, 0.02, Transform3D(lie, Vector3(-0.1 + n * 0.05, 0.0, 0.0)), false, false, 36)
	batch.cylinder(LiftKit.brass(), 0.14, 0.42, Transform3D(lie, Vector3.ZERO), true, false, 18)
	batch.build(parent, "Wheel", false)


# --- The board -----------------------------------------------------------------------------

## Against the end wall: marble, brass and three knife switches, with one
## empty place where a feed's been taken out.
func _board(q: NorthDeck, i: int) -> void:
	var batch := q.batch_at(i, BOARD)
	var at := Transform3D(Basis(Vector3.UP, PI / 2.0), BOARD)
	# (In the board's own space it faces -Z, into the room; x runs along the wall.)
	batch.bevel_box(LiftKit.dark(), Vector3(3.3, 2.3, 0.16), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.35, 0.1)), 0.03)
	batch.bevel_box(MegablockKit.flat(Color(0.16, 0.2, 0.19), 0.25, 0.1), Vector3(3.1, 2.1, 0.05), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.35, 0.0)), 0.01, false)
	for k in 3:
		var x := 1.0 - k * 1.0
		var def: Dictionary = LiftPower.DEFS[LiftPower.ALL[k]]
		for s: float in [-1.0, 1.0]:
			batch.bevel_box(LiftKit.brass(), Vector3(0.05, 0.16, 0.1), at * Transform3D(Basis.IDENTITY, Vector3(x + s * 0.13, 1.16, -0.06)), 0.01, false)
			batch.bevel_box(LiftKit.brass(), Vector3(0.05, 0.16, 0.1), at * Transform3D(Basis.IDENTITY, Vector3(x + s * 0.13, 1.62, -0.06)), 0.01, false)
			batch.box(FurnitureKit.bright_metal(), Vector3(0.025, 0.52, 0.05), at * Transform3D(Basis(Vector3.RIGHT, 0.42), Vector3(x + s * 0.13, 1.4, -0.17)), false)
		batch.bevel_box(FurnitureKit.vinyl(Color(0.1, 0.05, 0.04)), Vector3(0.4, 0.06, 0.07), at * Transform3D(Basis.IDENTITY, Vector3(x, 1.66, -0.3)), 0.02, false)
		var lamp := LiftKit.bulb(def["color"], false, 3.5)
		_needle.append(lamp)
		batch.cylinder(lamp, 0.05, 0.05, at * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x, 2.05, -0.04)), true, false, 16)
		var word := LiftKit.led(self, ["HEATING", "FLOOR 2", "FLOOR 6"][k], at * Vector3(x, 0.84, -0.035), 90.0, 0.11, def["color"])
		word.rotation_degrees.y = -90.0
	var head := LiftKit.led(self, "動力盤  DRIVE 4-A", at * Vector3(0.0, 2.28, -0.035), 90.0, 0.13, LiftKit.JADE)
	head.rotation_degrees.y = -90.0
	# Where the old feed was: four clean holes, and the ends of the cable taped.
	for s: float in [-1.0, 1.0]:
		batch.rod(FurnitureKit.vinyl(Color(0.06, 0.06, 0.06)), 0.035, at * Vector3(s * 0.2, 0.5, -0.04), at * Vector3(s * 0.28, 0.06, -0.2))
		batch.rod(FurnitureKit.vinyl(Color(0.7, 0.7, 0.66)), 0.04, at * Vector3(s * 0.2, 0.44, -0.05), at * Vector3(s * 0.2, 0.54, -0.05))
	var spot := DagboreSpot.new()
	spot.name = "BoardSpot"
	spot.size = Vector3(1.9, 2.2, 3.2)
	spot.position = BOARD + Vector3(-0.9, 0.0, 0.0)
	spot.marker = Vector3(0.6, 1.5, 0.0)
	spot.verb = "Use"
	spot.label = "Power board"
	spot.use = _use_board
	add_child(spot)


func _use_board(player: Node) -> void:
	if LiftPower.choice() != "":
		player.message.emit("%s. That's what it's running on. The other two switches are hot to the touch. You don't touch them." % LiftPower.DEFS[LiftPower.choice()]["title"])
		return
	DialogueState.set_flag(SEEN)
	var board := PowerBoard.open_for(player)
	if board:
		board.thrown.connect(_on_thrown)


func _on_thrown(_feed: String) -> void:
	_light_up()
	LiftKit.sound(self, "gear_home", Vector3(MACHINES[0], 1.3, BACK), 2.0, 20.0)
	_spin = 3.0
	changed.emit()


# --- The rest of it ---------------------------------------------------------------------------

func _fittings(q: NorthDeck, i: int) -> void:
	var room := q.room_root(i)
	GrimeKit.model(room, "tool_cart", Vector3(7.3, 0.0, 51.5), 20.0)
	GrimeKit.model(room, "metal_stool_01", Vector3(12.9, 0.0, 51.85), 0.0)
	GrimeKit.model(room, "metal_office_desk", Vector3(12.7, 0.0, 51.0), 0.0)
	LiftKit.plate(self, Vector3(7.9, 2.7, RECT.end.y - 0.17), 180.0, "触ルナ", "DO NOT TOUCH. DO NOT LEAN.", 1.3, LiftKit.VERMILION, LiftKit.CREAM)
	LiftKit.plate(self, Vector3(12.0, 2.7, RECT.end.y - 0.17), 180.0, "機関士組合", "WOUND BY HAND. MIND THE HAND.", 1.3, LiftKit.GREEN, LiftKit.CREAM)
	# The book that was signed.
	var batch := q.batch_at(i, Vector3(12.7, 0.0, 51.0))
	batch.box_at(FurnitureKit.vinyl(Color(0.35, 0.08, 0.06)), Vector3(0.44, 0.02, 0.3), Vector3(12.6, 0.79, 51.0), false)
	batch.box_at(MegablockKit.flat(Color(0.82, 0.78, 0.66), 0.9), Vector3(0.41, 0.02, 0.27), Vector3(12.6, 0.803, 51.0), false)
	var book := DagboreSpot.new()
	book.name = "LogBook"
	book.size = Vector3(1.2, 1.6, 1.2)
	book.position = Vector3(12.5, 0.0, 51.7)
	book.marker = Vector3(0.1, 0.95, -0.6)
	book.verb = "Read"
	book.label = "Motor room log"
	book.use = func(player: Node) -> void:
		DialogueState.set_flag("motor_log")
		player.message.emit("Year after year of the same few names. Then the last line, in a neat hand: 04:10. MAIN FAN ISOLATED. 04:10. LIFT DRIVE ISOLATED, FEED WITHDRAWN. RELEASE NOMINAL. J. ASHGROVE. It's got a full stop after it. Nobody up here uses full stops.")
	add_child(book)
	q.hook(i, "atmo_dust", Vector3(11.0, 1.8, 53.6), {"extents": q.world_extents(Vector3(4.0, 1.6, 3.0)), "strength": 1.0})
