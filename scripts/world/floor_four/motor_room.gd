class_name MotorRoom
extends Node3D
## Where Lift 1's worked from: a room off the run behind the shafts on Floor 4
## (NorthDeck), with the three winding machines in it and the board that feeds
## them. Somebody's changed the lock for a Digi-Lock, and ground its maker's
## badge off. Inside, the feed to the drive's been taken out, tidily, and what
## to put in its place is up to you: the switches are PowerLevers, the choice
## is made on PowerBoard (LiftPower), and PowerStart is what you see of it.
##
## Once it's got power number one's never quite still: her fan and her governor
## go round whether the lift's wanted or not, and the wheel when it is.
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
var levers: PowerLevers
## How far she's got, 0 dead to 1 running (start_up()).
var _up := 0.0
var _brakes: Array[Node3D] = []
var _fan: Node3D
var _governor: Node3D
var _arms: Array[Node3D] = []
var _whirl := 0.0
var _tubes: Array[StandardMaterial3D] = []
var _tells: Array[StandardMaterial3D] = []
var _glow: OmniLight3D
var _rings: Array[StandardMaterial3D] = []
var _dust: CPUParticles3D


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
	_moving_parts()
	_board(q, i)
	_cable()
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
	var running := DialogueState.has_flag(LiftStops.RUNNING)
	light_cable(1.0 if running else 0.0)
	start_up.call_deferred(1.0 if running else 0.0)


func _process(delta: float) -> void:
	if _up <= 0.0:
		return
	var lift := PassengerLift.find(get_tree())
	var wanted := 5.0 if lift and lift.going != "" else 0.0
	if _up < 1.0:
		# Her first turn: slow to start, all that iron, and then not.
		wanted = 3.4 * smoothstep(0.18, 1.0, _up)
		_spin = wanted
	_spin = move_toward(_spin, wanted, delta * 2.2)
	if _spin > 0.01:
		_sheave.rotate_x(_spin * delta)
	_whirl = move_toward(_whirl, (5.0 + _spin * 2.2) * smoothstep(0.1, 0.9, _up), delta * 7.0)
	_fan.rotate_x(_whirl * 2.3 * delta)
	_governor.rotate_y(_whirl * delta)
	for arm in _arms:
		arm.rotation.z = signf(arm.rotation.z) * lerpf(0.34, 1.15, clampf(_whirl / 16.0, 0.0, 1.0))
	_hum.pitch_scale = 0.35 + 0.35 * _up + _spin * 0.09
	_hum.volume_db = lerpf(-26.0, -10.0, sqrt(_up))


## How far on she is with starting, from PowerStart, or 1 if that's long done.
func start_up(share: float) -> void:
	_up = share
	var free := smoothstep(0.02, 0.1, share)
	for k in _brakes.size():
		_brakes[k].rotation.x = (1.0 if k == 1 else -1.0) * 0.13 * free
	for k in _tells.size():
		LiftKit.light_bulb(_tells[k], share > 0.12 + k * 0.17)
	# The tubes catch, one and then the other, the way tubes do.
	var lit := 0.0
	for k in _tubes.size():
		var since := share - 0.2 - k * 0.16
		var on := since > 0.12 or (since > 0.0 and fmod(since * 41.0, 1.0) < 0.45)
		LiftKit.light_bulb(_tubes[k], on)
		lit += 0.5 if on else 0.0
	_lamp.light_color = Color(1.0, 0.34, 0.2).lerp(Color(1.0, 0.84, 0.6), lit)
	_lamp.light_energy = lerpf(2.6, 3.2, lit)
	_glow.light_energy = 1.5 * smoothstep(0.05, 0.4, share)
	if share > 0.0 and not _hum.playing and is_inside_tree():
		_hum.play()


## The power going down the cable: how much of the way it's got.
func light_cable(share: float) -> void:
	for k in _rings.size():
		LiftKit.light_bulb(_rings[k], share * _rings.size() > k)


## Years of dust, off everything at once.
func puff() -> void:
	_dust.restart()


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
		if k > 0:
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


## What goes round on number one, or lets go: her brakes, the fan on the end of
## the motor, the governor on top of it, and her lamps.
func _moving_parts() -> void:
	var x := MACHINES[0]
	var iron := LiftKit.dark()
	var brass := LiftKit.brass()
	for s: float in [-1.0, 1.0]:
		var jaw := Node3D.new()
		jaw.name = "Brake"
		jaw.position = Vector3(x + 0.64, 0.86, BACK + s * 0.55)
		add_child(jaw)
		_brakes.append(jaw)
		var shoe := MeshBatch.new()
		shoe.bevel_box(LiftKit.vermilion(), Vector3(0.18, 0.72, 0.14), Transform3D(Basis(Vector3.RIGHT, s * 0.16), Vector3(0.0, 0.42, -s * 0.06)), 0.03, false)
		shoe.bevel_box(FurnitureKit.vinyl(Color(0.05, 0.045, 0.04)), Vector3(0.14, 0.34, 0.05), Transform3D(Basis(Vector3.RIGHT, s * 0.16), Vector3(0.0, 0.46, -s * 0.14)), 0.01, false)
		shoe.cylinder(brass, 0.035, 0.24, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO), true, false, 14)
		shoe.build(jaw, "Shoe", false)
	_fan = Node3D.new()
	_fan.name = "Fan"
	_fan.position = Vector3(x - 1.07, 1.35, BACK)
	add_child(_fan)
	var blades := MeshBatch.new()
	var lie := Basis(Vector3.BACK, PI / 2.0)
	blades.cylinder(brass, 0.07, 0.1, Transform3D(lie, Vector3.ZERO), true, false, 16)
	for n in 7:
		blades.bevel_box(LiftKit.vermilion() if n == 0 else brass, Vector3(0.012, 0.3, 0.11), Transform3D(Basis(Vector3.RIGHT, n * TAU / 7.0), Vector3.ZERO) * Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.0, 0.2, 0.0)), 0.004, false)
	blades.build(_fan, "Blades", false)
	# A cage over it, for what good that is.
	var cage := MeshBatch.new()
	for ring: float in [0.16, 0.28, 0.4]:
		for n in 24:
			var a := Vector3(x - 1.16, 1.35 + ring * cos(n * TAU / 24.0), BACK + ring * sin(n * TAU / 24.0))
			var b := Vector3(x - 1.16, 1.35 + ring * cos((n + 1) * TAU / 24.0), BACK + ring * sin((n + 1) * TAU / 24.0))
			cage.rod(iron, 0.006, a, b)
	for n in 6:
		var way := Vector3(0.0, cos(n * TAU / 6.0), sin(n * TAU / 6.0))
		cage.rod(iron, 0.008, Vector3(x - 1.16, 1.35, BACK) + way * 0.1, Vector3(x - 1.16, 1.35, BACK) + way * 0.43)
		cage.rod(iron, 0.008, Vector3(x - 1.16, 1.35, BACK) + way * 0.43, Vector3(x - 1.0, 1.35, BACK) + way * 0.43)
	# What the governor stands on.
	cage.cylinder(LiftKit.green(), 0.11, 0.08, Transform3D(Basis.IDENTITY, Vector3(x - 0.76, 1.84, BACK)), true, false, 18)
	cage.bevel_box(iron, Vector3(0.05, 0.16, 0.5), Transform3D(Basis.IDENTITY, Vector3(x - 0.76, 0.9, BACK - 0.37)), 0.01, false)
	for n in 3:
		var tell := LiftKit.bulb([LiftKit.RED, LiftKit.LAMP, LiftKit.JADE][n], false, 3.0)
		_tells.append(tell)
		cage.cylinder(tell, 0.028, 0.03, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x - 0.88 + n * 0.12, 0.94, BACK - 0.41)), true, false, 14)
	for z: float in [52.4, 55.0]:
		var tube := LiftKit.bulb(Color(1.0, 0.86, 0.64), false, 2.6)
		_tubes.append(tube)
		cage.bevel_box(iron, Vector3(1.6, 0.05, 0.16), Transform3D(Basis.IDENTITY, Vector3(11.6, HEIGHT - 0.2, z)), 0.01, false)
		cage.cylinder(tube, 0.025, 1.5, Transform3D(lie, Vector3(11.6, HEIGHT - 0.25, z)), true, false, 10)
		for s: float in [-0.6, 0.6]:
			cage.rod(iron, 0.008, Vector3(11.6 + s, HEIGHT, z), Vector3(11.6 + s, HEIGHT - 0.18, z))
	cage.build(self, "NumberOne", false)
	# Two balls on arms: the faster she goes the further out they fly.
	_governor = Node3D.new()
	_governor.name = "Governor"
	_governor.position = Vector3(x - 0.76, 1.88, BACK)
	add_child(_governor)
	var post := MeshBatch.new()
	post.cylinder(brass, 0.014, 0.42, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.21, 0.0)), true, false, 12)
	post.cylinder(brass, 0.035, 0.04, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.4, 0.0)), true, false, 14)
	post.build(_governor, "Post", false)
	for s: float in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.name = "Arm"
		arm.position = Vector3(0.0, 0.39, 0.0)
		arm.rotation.z = s * 0.34
		_governor.add_child(arm)
		_arms.append(arm)
		var ball := MeshBatch.new()
		ball.rod(brass, 0.008, Vector3.ZERO, Vector3(0.0, -0.27, 0.0))
		ball.lathe(LiftKit.vermilion(), PackedVector2Array([Vector2(0.0, -0.055), Vector2(0.03, -0.046), Vector2(0.052, -0.018), Vector2(0.052, 0.018), Vector2(0.03, 0.046), Vector2(0.0, 0.055)]), Transform3D(Basis.IDENTITY, Vector3(0.0, -0.29, 0.0)), 16)
		ball.build(arm, "Ball", false)
	_glow = OmniLight3D.new()
	_glow.name = "MotorGlow"
	_glow.position = Vector3(x - 1.2, 1.1, BACK - 0.7)
	_glow.light_color = Color(1.0, 0.5, 0.18)
	_glow.omni_range = 3.2
	_glow.light_energy = 0.0
	_glow.distance_fade_enabled = true
	_glow.distance_fade_begin = 18.0
	_glow.distance_fade_length = 4.0
	add_child(_glow)
	_dust = CPUParticles3D.new()
	_dust.name = "Dust"
	_dust.position = Vector3(x, 1.5, BACK)
	_dust.emitting = false
	_dust.one_shot = true
	_dust.explosiveness = 0.8
	_dust.amount = 40
	_dust.lifetime = 2.6
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(0.9, 0.8, 0.9)
	_dust.spread = 180.0
	_dust.initial_velocity_min = 0.1
	_dust.initial_velocity_max = 0.6
	_dust.gravity = Vector3(0.0, -0.25, 0.0)
	_dust.scale_amount_min = 0.5
	_dust.scale_amount_max = 1.6
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	fade.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	_dust.color_ramp = fade
	var mote := QuadMesh.new()
	mote.size = Vector2(0.5, 0.5)
	mote.material = _dust_material()
	_dust.mesh = mote
	add_child(_dust)


static func _dust_material() -> StandardMaterial3D:
	var soft := Gradient.new()
	soft.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var blot := GradientTexture2D.new()
	blot.gradient = soft
	blot.fill = GradientTexture2D.FILL_RADIAL
	blot.fill_from = Vector2(0.5, 0.5)
	blot.fill_to = Vector2(1.0, 0.5)
	blot.width = 64
	blot.height = 64
	var dust := StandardMaterial3D.new()
	dust.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dust.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	dust.vertex_color_use_as_albedo = true
	dust.albedo_texture = blot
	dust.albedo_color = Color(0.5, 0.4, 0.3, 0.16)
	return dust


# --- The board -----------------------------------------------------------------------------

## Against the end wall (PowerLevers), with something to stop you walking
## through it.
func _board(q: NorthDeck, i: int) -> void:
	q.batch_at(i, BOARD).add_solid(Vector3(0.24, 2.6, PowerLevers.WIDE), Transform3D(Basis.IDENTITY, BOARD + Vector3(0.08, 1.5, 0.0)))
	levers = PowerLevers.new()
	levers.name = "Levers"
	levers.position = BOARD
	levers.rotation.y = PI / 2.0
	add_child(levers)
	var spot := DagboreSpot.new()
	spot.name = "BoardSpot"
	spot.size = Vector3(1.9, 2.2, 3.2)
	spot.position = BOARD + Vector3(-0.9, 0.0, 0.0)
	spot.marker = Vector3(0.6, 1.5, 0.0)
	spot.verb = "Use"
	spot.label = "Power board"
	spot.use = _use_board
	add_child(spot)


## The new cable from the board to number one, along the floor, with a collar
## every so often that lights when there's something in it.
func _cable() -> void:
	var batch := MeshBatch.new()
	var rubber := FurnitureKit.vinyl(Color(0.05, 0.045, 0.045))
	var way: Array[Vector3] = [Vector3(15.05, 0.5, 54.04), Vector3(15.0, 0.12, 54.0), Vector3(14.7, 0.06, 53.72), Vector3(13.4, 0.06, 53.6), Vector3(12.75, 0.06, 53.66), Vector3(12.64, 0.1, 54.3), Vector3(12.64, 0.5, 54.92)]
	for n in way.size() - 1:
		for s: float in [-0.035, 0.035]:
			var off := Vector3(0.0, absf(s) * 0.2, s) if n < 4 else Vector3(s, 0.0, 0.0)
			batch.rod(rubber, 0.03, way[n] + off, way[n + 1] + off, true)
	var total := 0.0
	for n in way.size() - 1:
		total += way[n].distance_to(way[n + 1])
	const COUNT := 13
	for k in COUNT:
		var left := total * (k + 0.5) / COUNT
		for n in way.size() - 1:
			var leg := way[n].distance_to(way[n + 1])
			if left > leg:
				left -= leg
				continue
			var along := (way[n + 1] - way[n]).normalized()
			var ring := LiftKit.bulb(Color(1.0, 0.5, 0.16), false, 3.2)
			_rings.append(ring)
			batch.rod(LiftKit.dark(), 0.078, way[n] + along * (left - 0.035), way[n] + along * (left + 0.035), true)
			batch.rod(ring, 0.082, way[n] + along * (left - 0.011), way[n] + along * (left + 0.011), true)
			break
	batch.build(self, "Cable", false)


func _use_board(player: Node) -> void:
	if LiftPower.choice() != "":
		player.message.emit("%s. That's what it's running on. One feed to a drive, it says, never two. The other switches are hot to the touch. You don't touch them." % LiftPower.DEFS[LiftPower.choice()]["title"])
		return
	DialogueState.set_flag(SEEN)
	var board := PowerBoard.open_for(player)
	if board:
		board.thrown.connect(_on_thrown.bind(player))


func _on_thrown(feed: String, player: Node) -> void:
	PowerStart.play(self, player, LiftPower.ALL.find(feed))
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
		player.message.emit("Year after year of the same few names. Then the last line, in a neat hand: 04:10. MAIN FAN ISOLATED. 04:10. LIFT DRIVE ISOLATED, FEED WITHDRAWN. RELEASE NOMINAL. J. ASHGROVE. It's got a full stop after it. Nobody up here uses full stops. Inside the cover there's a sum, in pencil, older: 240 KW OR SHE WON'T TURN. ONE CABLE. NEVER TWO.")
	add_child(book)
	q.hook(i, "atmo_dust", Vector3(11.0, 1.8, 53.6), {"extents": q.world_extents(Vector3(4.0, 1.6, 3.0)), "strength": 1.0})
