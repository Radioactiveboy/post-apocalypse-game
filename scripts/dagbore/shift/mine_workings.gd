class_name MineWorkings
extends Node3D
## The bottom of Deep Shaft 7, eleven kilometres under the depot, loaded as
## its own area behind the cage ride (DagboreShift). This has what any level
## down there is made of: rock, the landing, lamps, track, the great chasm
## with its drawbridge, and the ground shifting overhead. today() gives the
## one to build: DeepShaft for the first shift's story, and a different set of
## OreDrives for every shift after it.
##
## Distances are metres in from the back of the landing, along -Z. What's
## been done is kept by DagboreShift, so leaving and loading put it back.

const AREA := "shaft_7"
const TITLE := "Deep Shaft 7"
const SUBTITLE := "Dagbore Industries // 11,000 m // Main drive"
const GROUP := "deep_shaft"
const SOUNDS := "res://assets/audio/dagbore/"
const CAGE := 2.4
const NEST := "shaft_7"
const RAT_LEVEL := 2
const PIT_DEPTH := 30.0
const BRIDGE_WIDTH := 2.7
## How far the bridge leans back when it's up.
const BRIDGE_UP := 1.32
const DEEP_GLOW := Color(1.0, 0.36, 0.1)
const LAMP_COLOR := Color(1.0, 0.72, 0.42)
## Seconds between the ground's complaints.
const TREMORS := Vector2(38.0, 75.0)

var cage: DagboreSpot
var rats: Array[SubRat] = []
var rock: RockKit.Dug

var _shift: DagboreShift
## Each is [light, what glows, its energy, bank].
var _lamps: Array = []
var _bridge: Node3D
var _bridge_gate: Node3D
var _bridge_long := 10.0
## Where there's no floor (from, to), or both 0.
var chasm := Vector2.ZERO

## Where things stand, for the rock to keep off.
var _taken: Array[Vector3] = []
var _tremor_in := 30.0


## The workings for this shift, ready to go into the tree.
static func today() -> MineWorkings:
	return DeepShaft.new() if DagboreShift.is_story() else OreDrives.new()


static func find(tree: SceneTree) -> MineWorkings:
	return tree.get_first_node_in_group(GROUP) as MineWorkings if tree else null


# --- For each kind to say --------------------------------------------------------

## Middle x, half width and height of the workings at `d` metres in.
func shape(_d: float) -> Vector3:
	return Vector3(0.0, 2.6, 3.5)


## Where the work is now (world space), for the quest's waypoint.
func work_position() -> Vector3:
	return cage.marker_position()


# --- Finding your way ------------------------------------------------------------

## A point `x` metres right of the drive's middle, `d` in.
func at(x: float, d: float, y := 0.0) -> Vector3:
	return Vector3(shape(d).x + x, y, -d)


func arrival() -> Transform3D:
	return global_transform * Transform3D(Basis.IDENTITY, at(0.0, CAGE + 2.4, 0.1))


func _ready() -> void:
	add_to_group(GROUP)
	_shift = DagboreShift.find(get_tree())
	_build()


func _build() -> void:
	pass


func _process(delta: float) -> void:
	_tremor_in -= delta
	if _tremor_in <= 0.0:
		tremor()


# --- The ground ------------------------------------------------------------------

## The weight overhead shifts: a rumble, grit off the roof, lamps dipping.
func tremor(strength := 1.0) -> void:
	_tremor_in = randf_range(TREMORS.x, TREMORS.y)
	var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	if player == null:
		return
	var here := to_local(player.global_position)
	var sound := WorldSounds.emitter(self, 4.0, 8.0, 120.0)
	sound.position = here + Vector3(0.0, 4.0, -6.0)
	sound.stream = load(SOUNDS + "rumble_%d.ogg" % randi_range(1, 2))
	sound.play()
	sound.finished.connect(sound.queue_free)
	player.call("shake", 1.6 * strength)
	for i in 4:
		var d := clampf(-here.z + randf_range(-2.0, 8.0), 1.0, RockKit.RING * (rock.rings.size() - 3))
		var x := shape(d).x + randf_range(-0.6, 0.6) * shape(d).y
		var dust := ShiftFx.dust_burst(18, 0.4)
		dust.direction = Vector3.DOWN
		dust.spread = 25.0
		dust.gravity = Vector3(0.0, -1.6, 0.0)
		dust.lifetime = 2.6
		dust.explosiveness = 0.4
		dust.position = Vector3(x, minf(rock.roof(x, d) - 0.2, 7.0), -d)
		add_child(dust)
		dust.restart()
		dust.finished.connect(dust.queue_free)
	for lamp: Array in _lamps:
		var light := lamp[0] as Light3D
		if light.visible and lamp[2] > 0.0:
			var dip := light.create_tween()
			for k in 3:
				dip.tween_property(light, "light_energy", float(lamp[2]) * randf_range(0.15, 0.6), 0.06)
				dip.tween_property(light, "light_energy", float(lamp[2]), randf_range(0.1, 0.3))


# --- Rats ---------------------------------------------------------------------------

## Sub-Rats at each of `spots` (x, distance in).
func _add_rats(spots: Array[Vector2]) -> void:
	var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	for spot in spots:
		var rat := SubRat.new()
		rat.name = "ShaftRat%d" % (rats.size() + 1)
		rat.level = RAT_LEVEL
		rat.position = at(spot.x, spot.y, 0.05)
		rat.home = to_global(rat.position)
		rat.home_facing = Vector3.BACK
		rat.nest = NEST
		rat.add_to_group(GameMusic.ENEMY_GROUP)
		add_child(rat)
		if player:
			rat.bind(player, player.get("stats"))
		rats.append(rat)


func _provoke() -> void:
	for rat in rats:
		rat.provoke()


# --- Lamps ----------------------------------------------------------------------------

## A bulkhead lamp on its flex from the roof.
func _lamp(d: float, bank := 0, energy := 2.8, reach := 10.0, shadow := false, x := 0.0) -> void:
	var y := minf(rock.roof(shape(d).x + x, d) - 0.7, 4.6)
	var bulb := MegablockKit.glow(LAMP_COLOR, 4.0).duplicate() as StandardMaterial3D
	var batch := MeshBatch.new()
	batch.rod(MegablockKit.flat(Color(0.05, 0.05, 0.05)), 0.012, at(x, d, rock.roof(shape(d).x + x, d) + 0.2), at(x, d, y + 0.1))
	batch.cylinder(bulb, 0.07, 0.17, Transform3D(Basis.IDENTITY, at(x, d, y)), true, false, 12)
	batch.cylinder(MegablockKit.metal_panel(Color(0.25, 0.25, 0.24)), 0.15, 0.05, Transform3D(Basis.IDENTITY, at(x, d, y + 0.11)), true, false, 14)
	batch.build(self, "Lamp%d" % _lamps.size(), false)
	var light := OmniLight3D.new()
	light.name = "LampLight%d" % _lamps.size()
	light.light_color = LAMP_COLOR
	light.light_energy = energy
	light.omni_range = reach
	light.shadow_enabled = shadow
	light.position = at(x, d, y - 0.2)
	add_child(light)
	_lamps.append([light, bulb, energy, bank])


## A floodlight on a mast at `pos`, aimed at `target`.
func _flood(pos: Vector3, target: Vector3, bank: int, energy := 17.0, color := Color(1.0, 0.86, 0.66)) -> void:
	const TALL := 3.4
	_taken.append(pos)
	var steel := MegablockKit.metal_panel(Color(0.5, 0.34, 0.12))
	var dark := MegablockKit.metal_panel(Color(0.18, 0.175, 0.17))
	var lens := MegablockKit.glow(color, 8.0).duplicate() as StandardMaterial3D
	var head := pos + Vector3.UP * TALL
	var aim := Basis.looking_at((target - head).normalized())
	var batch := MeshBatch.new()
	for k in 3:
		var a := TAU * k / 3.0
		batch.rod(steel, 0.035, pos + Vector3(cos(a), 0.0, sin(a)) * 0.75, pos + Vector3.UP * 1.5)
	batch.rod(steel, 0.05, pos + Vector3.UP * 0.6, head)
	for x: float in [-0.34, 0.34]:
		batch.box(dark, Vector3(0.6, 0.46, 0.24), Transform3D(aim, head + aim * Vector3(x, 0.0, 0.0)), false)
		batch.box(lens, Vector3(0.52, 0.38, 0.02), Transform3D(aim, head + aim * Vector3(x, 0.0, -0.13)), false)
	batch.build(self, "Flood%d" % _lamps.size(), false)
	var beam := SpotLight3D.new()
	beam.name = "FloodLight%d" % _lamps.size()
	beam.light_color = color
	beam.light_energy = energy
	beam.spot_range = 36.0
	beam.spot_angle = 48.0
	beam.spot_attenuation = 0.8
	beam.transform = Transform3D(aim, head + aim * Vector3(0.0, 0.0, -0.3))
	add_child(beam)
	_lamps.append([beam, lens, energy, bank])


## Every lamp in `bank` (or all of them, for -1), on or off.
func _set_power(on: bool, bank := -1) -> void:
	for lamp: Array in _lamps:
		if bank < 0 or lamp[3] == bank:
			_set_lamp(lamp, on)


func _set_lamp(lamp: Array, on: bool) -> void:
	(lamp[0] as Light3D).visible = on
	(lamp[1] as StandardMaterial3D).emission_energy_multiplier = (8.0 if lamp[0] is SpotLight3D else 4.0) if on else 0.0
	(lamp[1] as StandardMaterial3D).albedo_color = Color(0.9, 0.7, 0.5) if on else Color(0.1, 0.09, 0.08)


## Lamps out one after another, from the cage inward.
func _lamps_die(banks: Array[int]) -> void:
	_say(SOUNDS + "power_cut.ogg", _player_spot() + Vector3(0.0, 2.0, -4.0), 5.0)
	for lamp: Array in _lamps:
		if lamp[3] in banks and (lamp[0] as Light3D).visible:
			_set_lamp(lamp, false)
			await get_tree().create_timer(0.22).timeout


## The sound at `path`, once, from `pos`.
func _say(path: String, pos: Vector3, volume := 3.0, reach := 90.0) -> void:
	var sound := WorldSounds.emitter(self, volume, 3.0, reach)
	sound.position = pos
	sound.stream = load(path)
	sound.play()
	sound.finished.connect(sound.queue_free)


func _player_spot() -> Vector3:
	var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	return to_local(player.global_position) if player else Vector3.ZERO


# --- Fittings ------------------------------------------------------------------------

## The shaft cage, standing open at the landing, and what's left about it.
func _build_landing() -> void:
	DagboreDepot.build_cage(self, at(0.0, CAGE), true, 4.2)
	cage = DagboreSpot.new()
	cage.name = "CageUp"
	cage.verb = "Ride"
	cage.label = "Cage up"
	cage.size = Vector3(2.6, 2.4, 2.4)
	cage.position = at(0.0, CAGE)
	cage.use = func(player: Node) -> void: _shift.ride_up(player)
	add_child(cage)
	# The headgear: the frame the cage comes down through, and the number on it.
	var steel := MegablockKit.rusted_metal()
	var batch := MeshBatch.new()
	for s: float in [-1.0, 1.0]:
		batch.box(steel, Vector3(0.3, 5.4, 0.3), Transform3D(Basis(Vector3.BACK, s * 0.07), at(s * 1.9, CAGE + 1.75, 2.6)))
		batch.rod(steel, 0.07, at(s * 1.85, CAGE + 1.75, 3.2), at(-s * 1.7, CAGE + 1.75, 5.0))
	batch.box(steel, Vector3(3.9, 0.36, 0.36), Transform3D(Basis.IDENTITY, at(0.0, CAGE + 1.75, 3.15)), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(3.5, 0.22, 0.38), Transform3D(Basis.IDENTITY, at(0.0, CAGE + 1.75, 3.15)), false)
	batch.bevel_box(MegablockKit.metal_panel(Color(0.2, 0.19, 0.18)), Vector3(1.4, 1.4, 0.08), Transform3D(Basis.IDENTITY, at(0.0, CAGE + 1.9, 4.05)), 0.03, false)
	batch.build(self, "Headgear")
	_label("7", at(0.0, CAGE + 1.96, 4.05), 180.0, 190, Color(1.0, 0.62, 0.25))
	FurnitureKit.bench(self, at(-4.2, 6.6), 80.0, 1.8)
	GrimeKit.model(self, "portable_generator", at(4.2, 3.6), -60.0)
	GrimeKit.model(self, "metal_tool_chest", at(-4.3, 4.2), 80.0)
	_ore_tub(at(3.4, 7.4), 20.0, true)


## Steel sets holding the roof up between two distances: legs, a cap and
## lagging boards. None within a couple of metres of any of `clear`.
func _build_supports(from: float, to: float, clear: Array[float]) -> void:
	var steel := MegablockKit.rusted_metal()
	var timber := MegablockKit.flat(Color(0.23, 0.17, 0.12), 0.9)
	var d := from
	var i := 0
	while d < to:
		if clear.all(func(spot: float) -> bool: return absf(spot - d) > 1.7):
			var here := shape(d)
			var batch := MeshBatch.new()
			var half := here.y - 0.45
			var top := here.z - 0.55
			for s: float in [-1.0, 1.0]:
				batch.box(steel, Vector3(0.18, top, 0.2), Transform3D(Basis(Vector3.BACK, s * 0.05), at(s * half, d, top / 2.0)))
				batch.box(steel, Vector3(0.34, 0.05, 0.36), Transform3D(Basis.IDENTITY, at(s * half, d, 0.03)), false)
			batch.box(steel, Vector3(half * 2.0 + 0.4, 0.2, 0.22), Transform3D(Basis(Vector3.BACK, 0.02 * (i % 3 - 1)), at(0.0, d, top + 0.08)), false)
			for k in 4:
				batch.box(timber, Vector3(0.24, 0.05, 1.7), Transform3D(Basis(Vector3.UP, 0.03 * (k - 1)), at(-half * 0.7 + k * half * 0.47, d - 0.2, top + 0.21)), false)
			batch.build(self, "Set%d" % int(d * 10.0), false)
		d += 3.4
		i += 1


## Rails along the floor between two distances, and with `pipes`, a pipe and
## cable along the left wall.
func _build_track(from: float, to: float, pipes := true) -> void:
	var rail := MegablockKit.metal_panel(Color(0.42, 0.38, 0.34))
	var sleeper := MegablockKit.flat(Color(0.17, 0.13, 0.1), 0.95)
	var pipe := MegablockKit.rusted_metal()
	var cable := MegablockKit.flat(Color(0.05, 0.05, 0.055), 0.7)
	var batch := MeshBatch.new()
	var d := from
	while d < to - 0.1:
		var next := minf(d + 1.5, to)
		for x: float in [-0.42, 0.42]:
			batch.rod(rail, 0.035, at(x, d, 0.07), at(x, next, 0.07))
		for k in 2:
			batch.box(sleeper, Vector3(1.25, 0.06, 0.18), Transform3D(Basis.IDENTITY, at(0.0, d + k * 0.75, 0.02)), false)
		if pipes and shape(d).y < 3.0 and shape(next).y < 3.0:
			for y: float in [1.9, 2.12]:
				batch.rod(pipe if y > 2.0 else cable, 0.06 if y > 2.0 else 0.03, at(-shape(d).y + 0.42, d, y), at(-shape(next).y + 0.42, next, y))
		d = next
	batch.build(self, "Track%d" % int(from), false)


func _ore_tub(pos: Vector3, rot_y_deg: float, full: bool) -> void:
	var root := Node3D.new()
	root.name = "OreTub"
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	add_child(root)
	var batch := MeshBatch.new()
	var steel := MegablockKit.metal_panel(Color(0.4, 0.26, 0.14))
	var dark := MegablockKit.metal_panel(Color(0.2, 0.19, 0.18))
	for s: float in [-1.0, 1.0]:
		batch.box(steel, Vector3(0.06, 0.75, 1.7), Transform3D(Basis(Vector3.BACK, -s * 0.22), Vector3(s * 0.56, 0.78, 0.0)))
		batch.box(steel, Vector3(1.12, 0.75, 0.06), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.78, s * 0.84)))
		for z: float in [-0.5, 0.5]:
			batch.cylinder(dark, 0.17, 0.08, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(s * 0.42, 0.25, z)), true, false, 14)
	batch.box(dark, Vector3(0.9, 0.1, 1.7), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.42, 0.0)))
	batch.build(root, "Tub")
	if full:
		var rng := RandomNumberGenerator.new()
		rng.seed = 12
		var rocks: Array = []
		for i in 14:
			rocks.append([Vector3(rng.randf_range(-0.42, 0.42), rng.randf_range(0.75, 1.15), rng.randf_range(-0.65, 0.65)), rng.randf_range(0.14, 0.28)])
		RockKit.boulders(root, "Ore", rocks, rng)


## A dead cutter with its head in the rock, `turned` (radians) from the drive.
func _build_cutter(pos: Vector3, turned: float) -> void:
	_taken.append(pos)
	var batch := MeshBatch.new()
	var steel := MegablockKit.metal_panel(Color(0.62, 0.4, 0.16))
	var dark := MegablockKit.metal_panel(Color(0.2, 0.19, 0.18))
	var tooth := MegablockKit.metal_panel(Color(0.55, 0.53, 0.5))
	var body := Transform3D(Basis(Vector3.UP, turned), pos)
	batch.bevel_box(steel, Vector3(1.7, 1.3, 3.0), body * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.0, 0.0)), 0.08)
	batch.box(dark, Vector3(1.2, 0.5, 1.0), body * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.85, 0.7)), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(1.72, 0.2, 3.02), body * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.45, 0.0)), false)
	batch.box(MegablockKit.glow(Color(1.0, 0.7, 0.36), 1.4), Vector3(0.9, 0.22, 0.03), body * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.92, 1.21)), false)
	batch.rod(MegablockKit.rusted_metal(), 0.08, body * Vector3(0.6, 1.6, 0.9), body * Vector3(0.6, 2.7, 0.9), true)
	for s: float in [-1.0, 1.0]:
		batch.bevel_box(dark, Vector3(0.45, 0.65, 3.4), body * Transform3D(Basis.IDENTITY, Vector3(s * 1.05, 0.33, 0.0)), 0.12)
	batch.rod(dark, 0.22, body * Vector3(0.0, 1.2, -1.4), body * Vector3(0.0, 1.7, -2.7), true)
	var drum := body * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.0, 1.7, -2.9))
	batch.cylinder(dark, 0.62, 1.9, drum, true, false, 18)
	for row in 7:
		for k in 9:
			var a := TAU * k / 9.0 + row * 0.35
			var out := Vector3(cos(a), 0.0, sin(a))
			batch.rod(tooth, 0.045, drum * (out * 0.6 + Vector3.UP * (-0.8 + row * 0.27)), drum * (out * 0.8 + Vector3.UP * (-0.8 + row * 0.27)), true)
	batch.build(self, "Cutter")


## The Great Cutter: a bucket wheel three storeys high on a boom, standing at
## `pos` with its wheel against the rock on `side`. Returns the wheel.
func _build_great_cutter(pos: Vector3, side: float) -> KitSpinner:
	const RADIUS := 4.4
	_taken.append_array([pos, pos + Vector3(4.0 * side, 0.0, 0.0), pos + Vector3(-3.0 * side, 0.0, 0.0)])
	var steel := MegablockKit.metal_panel(Color(0.46, 0.3, 0.15))
	var dark := MegablockKit.metal_panel(Color(0.17, 0.165, 0.16))
	var rust := MegablockKit.rusted_metal()
	var root := Node3D.new()
	root.name = "GreatCutter"
	root.position = pos
	root.rotation.y = 0.0 if side < 0.0 else PI
	add_child(root)
	var batch := MeshBatch.new()
	# Tracks, a house, a boom out to the wheel, and stays holding it up.
	for z: float in [-2.0, 2.0]:
		batch.bevel_box(dark, Vector3(6.4, 1.5, 1.3), _put(1.4, 0.75, z), 0.35)
		for k in 6:
			batch.cylinder(rust, 0.42, 1.4, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(-1.1 + k * 1.0, 0.62, z)), true, false, 14)
	batch.box(steel, Vector3(5.2, 0.6, 4.0), _put(1.4, 1.7, 0.0))
	batch.bevel_box(steel, Vector3(3.6, 2.8, 3.2), _put(2.0, 3.3, 0.0), 0.12)
	batch.box(MegablockKit.glow(Color(1.0, 0.7, 0.36), 1.6), Vector3(0.06, 0.8, 2.2), _put(0.18, 3.9, 0.0), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(3.64, 0.3, 3.24), _put(2.0, 2.2, 0.0), false)
	batch.cylinder(rust, 0.2, 2.4, _put(3.3, 5.6, 1.0), true, false, 12)
	for z: float in [-1.0, 1.0]:
		batch.rod(steel, 0.24, Vector3(1.4, 3.6, z), Vector3(-4.4, 5.0, z * 0.95), true)
		batch.rod(steel, 0.12, Vector3(1.4, 7.2, z * 0.6), Vector3(-4.0, 5.1, z * 0.95))
		batch.rod(steel, 0.16, Vector3(2.0, 4.6, z), Vector3(1.4, 7.4, z * 0.6))
		for k in 5:
			batch.rod(rust, 0.06, Vector3(0.6 - k * 1.0, 3.8 + k * 0.24, -1.0), Vector3(0.1 - k * 1.0, 3.92 + k * 0.24, 1.0))
	batch.build(root, "Carriage", false)
	Scenery.blocker(root, Vector3(7.0, 5.0, 5.6), Vector3(1.4, 2.5, 0.0))
	Scenery.blocker(root, Vector3(3.0, 3.0, 3.0), Vector3(-4.6, 1.5, 0.0))
	var wheel := KitSpinner.new()
	wheel.name = "Wheel"
	wheel.position = Vector3(-4.6, 5.0, 0.0)
	wheel.axis = Vector3.BACK
	wheel.turns_per_second = 0.0
	root.add_child(wheel)
	var buckets := MeshBatch.new()
	for z: float in [-0.6, 0.6]:
		for i in 28:
			var a := TAU * i / 28.0
			var b := TAU * (i + 1) / 28.0
			buckets.rod(steel, 0.16, Vector3(cos(a), sin(a), 0.0) * RADIUS + Vector3.BACK * z, Vector3(cos(b), sin(b), 0.0) * RADIUS + Vector3.BACK * z)
			if i % 4 == 0:
				buckets.rod(rust, 0.11, Vector3.BACK * z * 0.6, Vector3(cos(a), sin(a), 0.0) * RADIUS + Vector3.BACK * z)
	for i in 12:
		var turn := Basis(Vector3.BACK, TAU * i / 12.0)
		buckets.box(dark, Vector3(0.9, 1.1, 1.7), Transform3D(turn, turn * Vector3(RADIUS + 0.35, 0.0, 0.0)), false)
		for k in 4:
			buckets.rod(MegablockKit.metal_panel(Color(0.6, 0.58, 0.55)), 0.07, turn * Vector3(RADIUS + 0.7, 0.5, -0.6 + k * 0.4), turn * Vector3(RADIUS + 1.0, 0.95, -0.6 + k * 0.4), true)
	buckets.cylinder(dark, 0.8, 1.7, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), true, false, 20)
	buckets.build(wheel, "Buckets", false)
	return wheel


# --- Rooms -----------------------------------------------------------------------------

## Stone hanging from the roof and standing on the floor between two
## distances, out of the way of the middle `clear` metres.
func _drips(from: float, to: float, count: int, clear: float, rng: RandomNumberGenerator) -> void:
	var cones := MeshBatch.new()
	var stone := RockKit.rock()
	for i in count:
		var d := rng.randf_range(from, to)
		var here := shape(d)
		var x := here.x + rng.randf_range(-0.85, 0.85) * here.y
		var top := rock.roof(x, d)
		var long := rng.randf_range(0.12, 0.34) * top
		var thick := long * rng.randf_range(0.1, 0.17)
		var lean := Basis.from_euler(Vector3(rng.randf_range(-0.06, 0.06), 0.0, rng.randf_range(-0.06, 0.06)))
		_cone(cones, stone, Transform3D(lean, Vector3(x, top + 0.3, -d)), thick, -long, rng)
		if i % 3 == 0 and absf(x - here.x) > clear and (d < chasm.x - 1.0 or d > chasm.y + 1.0) and _taken.all(func(spot: Vector3) -> bool: return Vector2(spot.x - x, spot.z + d).length() > 3.0):
			_cone(cones, stone, Transform3D(lean, Vector3(x, -0.05, -d)), thick * 1.3, long * 0.6, rng)
	cones.build(self, "Drips%d" % int(from), false)


func _cone(batch: MeshBatch, material: Material, frame: Transform3D, radius: float, tall: float, rng: RandomNumberGenerator) -> void:
	const AROUND := 9
	const UP := 5
	var rows: Array[PackedVector3Array] = []
	for r in UP + 1:
		var row := PackedVector3Array()
		for k in AROUND:
			var a := TAU * k / AROUND
			# Flared at the root and drawn out to a point.
			var wide := radius * pow(1.0 - float(r) / UP, 1.5) * rng.randf_range(0.8, 1.2)
			row.append(Vector3(cos(a) * wide, tall * r / UP, sin(a) * wide))
		rows.append(row)
	for r in UP:
		for k in AROUND:
			var n := (k + 1) % AROUND
			# Wound so the outside shows, whichever way up it is.
			if tall > 0.0:
				batch.triangle(material, rows[r][k], rows[r + 1][k], rows[r][n], frame)
				batch.triangle(material, rows[r][n], rows[r + 1][k], rows[r + 1][n], frame)
			else:
				batch.triangle(material, rows[r][k], rows[r][n], rows[r + 1][k], frame)
				batch.triangle(material, rows[r][n], rows[r + 1][n], rows[r + 1][k], frame)


## Broken rock along the foot of both walls between two distances.
func _rubble(from: float, to: float, count: int, biggest: float, rng: RandomNumberGenerator) -> void:
	var rocks: Array = []
	for i in count:
		var d := rng.randf_range(from, to)
		var side := -1.0 if i % 2 == 0 else 1.0
		var foot := rock.wall(d, side, 0.1).origin
		var size := rng.randf_range(0.2, 1.0) * biggest
		rocks.append([foot + Vector3(-side * rng.randf_range(0.0, size), size * 0.25, 0.0), size])
	RockKit.boulders(self, "Rubble%d" % int(from), rocks, rng)


## Alien metal grown big, for looks: too high or too deep to have out.
func _crystals(id: String, spot: Transform3D, size: float, count: int, rng: RandomNumberGenerator, light := 2.2) -> void:
	var root := Node3D.new()
	root.transform = spot
	add_child(root)
	var host: Array = []
	for i in 9:
		var a := TAU * i / 9.0
		host.append([Vector3(cos(a) * 1.5, sin(a), -0.35) * size * (1.0 if i % 2 == 0 else 0.45), size * rng.randf_range(0.55, 0.95)])
	RockKit.boulders(root, "Host", host, rng, MegablockKit.flat(Color(0.13, 0.11, 0.1), 0.9))
	Ores.growth(root, id, count, size * 1.3, size, rng).position.z = size * 0.25
	if light > 0.0:
		var glow := OmniLight3D.new()
		glow.light_color = Ores.color(id)
		glow.light_energy = light
		glow.omni_range = 6.0 + size * 5.0
		glow.position.z = 1.4 + size * 1.6
		root.add_child(glow)


## Water coming down the rock at `spot`, from `top` metres up to `foot`: the
## floor, or on down into a chasm.
func _waterfall(spot: Transform3D, wide: float, top: float, foot := 0.0) -> void:
	var sheet := MeshInstance3D.new()
	sheet.name = "Water"
	var quad := QuadMesh.new()
	quad.size = Vector2(wide, top - foot)
	quad.material = _water_material()
	sheet.mesh = quad
	# Hangs plumb, whatever the rock behind it does.
	var facing := (spot.basis.z * Vector3(1.0, 0.0, 1.0)).normalized()
	var out := spot.origin + facing * 0.7
	sheet.transform = Transform3D(Basis.looking_at(-facing), Vector3(out.x, (top + foot) / 2.0, out.z))
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)
	if foot < 0.0:
		return
	var spray := SteamVent.new()
	spray.pulse = false
	spray.strength = 0.8
	spray.color = Color(0.62, 0.72, 0.78, 0.2)
	spray.position = Vector3(out.x, 0.1, out.z)
	add_child(spray)
	MegablockKit.decal(self, "puddle", Vector3(out.x, 0.0, out.z) + spot.basis.z * 0.6, Vector3(wide * 1.8, 0.0, 2.6), 0.0)


static var _water: ShaderMaterial


static func _water_material() -> ShaderMaterial:
	if _water == null:
		var shader := Shader.new()
		shader.code = """
shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_disabled;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float streaks(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float fall = TIME * 5.0;
	float run = streaks(vec2(UV.x * 26.0, UV.y * 5.0 - fall)) * 0.6 + streaks(vec2(UV.x * 60.0, UV.y * 11.0 - fall * 1.7)) * 0.4;
	float edge = smoothstep(0.0, 0.22, UV.x) * smoothstep(1.0, 0.78, UV.x);
	ALBEDO = vec3(0.5, 0.62, 0.7);
	ALPHA = clamp(smoothstep(0.35, 0.8, run) * edge * 0.6, 0.0, 1.0);
	EMISSION = vec3(0.05, 0.07, 0.085) * run;
	ROUGHNESS = 0.3;
}
"""
		_water = ShaderMaterial.new()
		_water.shader = shader
	return _water


# --- The chasm --------------------------------------------------------------------------

## The hole the last ten years' digging went into, right across the workings
## from `gap`.x to `gap`.y, and the drawbridge over it. RockKit.tunnel()
## leaves the floor out; this does the rest. Nobody can fall in.
func _build_chasm(gap: Vector2, rng_seed: int) -> void:
	chasm = gap
	RockKit.pit(self, rock, gap, PIT_DEPTH, rng_seed)
	var middle := (gap.x + gap.y) / 2.0
	var wide := shape(middle).y
	var pool := MeshBatch.new()
	pool.box(MegablockKit.glow(DEEP_GLOW, 2.6), Vector3(wide * 2.4, 0.2, gap.y - gap.x + 3.0), Transform3D(Basis.IDENTITY, at(0.0, middle, -PIT_DEPTH + 1.0)), false)
	pool.build(self, "Molten", false)
	for s: float in [-1.0, 1.0]:
		var glow := OmniLight3D.new()
		glow.light_color = DEEP_GLOW
		glow.light_energy = 9.0
		glow.omni_range = 26.0
		glow.position = at(s * wide * 0.5, middle, -11.0)
		add_child(glow)
	var heat := CPUParticles3D.new()
	heat.amount = 60
	heat.lifetime = 7.0
	heat.preprocess = 7.0
	heat.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	heat.emission_box_extents = Vector3(wide * 0.8, 1.0, (gap.y - gap.x) * 0.4)
	heat.direction = Vector3.UP
	heat.spread = 12.0
	heat.gravity = Vector3.ZERO
	heat.initial_velocity_min = 1.6
	heat.initial_velocity_max = 4.2
	heat.scale_amount_min = 0.03
	heat.scale_amount_max = 0.09
	heat.color = Color(1.0, 0.5, 0.18)
	heat.color_ramp = AtmosphereFx.fade_ramp(Color.WHITE, 0.1, 0.5)
	heat.mesh = ShiftFx.fire_mesh()
	heat.position = at(0.0, middle, -14.0)
	add_child(heat)
	var steel := MegablockKit.rusted_metal()
	var paint := MegablockKit.hazard_stripes()
	# Rails along both edges, with the bridge's way left open.
	var rails := MeshBatch.new()
	for lip: Array in [[gap.x - 0.5, 1.0], [gap.y + 0.5, -1.0]]:
		var d: float = lip[0]
		for s: float in [-1.0, 1.0]:
			var long := shape(d).y + 1.0 - BRIDGE_WIDTH / 2.0
			var mid := s * (BRIDGE_WIDTH / 2.0 + long / 2.0)
			for y: float in [0.55, 1.05]:
				rails.rod(steel, 0.035, at(mid - long / 2.0, d, y), at(mid + long / 2.0, d, y))
			for k in int(long / 1.6) + 1:
				rails.rod(steel, 0.04, at(s * (BRIDGE_WIDTH / 2.0 + k * 1.6), d, 0.0), at(s * (BRIDGE_WIDTH / 2.0 + k * 1.6), d, 1.08))
			rails.box(paint, Vector3(long, 0.14, 0.04), Transform3D(Basis.IDENTITY, at(mid, d, 0.09)), false)
			Scenery.blocker(self, Vector3(long, 6.0, 0.3), at(mid, d, 3.0))
	# Towers at the far side that the bridge hangs from.
	for s: float in [-1.0, 1.0]:
		rails.box(steel, Vector3(0.42, 6.4, 0.42), Transform3D(Basis.IDENTITY, at(s * (BRIDGE_WIDTH / 2.0 + 0.4), gap.y + 0.9, 3.2)))
		rails.cylinder(steel, 0.42, 0.24, Transform3D(Basis(Vector3.BACK, PI / 2.0), at(s * (BRIDGE_WIDTH / 2.0 + 0.4), gap.y + 0.9, 6.5)), true, false, 16)
	rails.box(steel, Vector3(BRIDGE_WIDTH + 1.4, 0.4, 0.5), Transform3D(Basis.IDENTITY, at(0.0, gap.y + 0.9, 5.7)), false)
	rails.build(self, "ChasmRails", false)
	_build_bridge(gap)


func _build_bridge(gap: Vector2) -> void:
	# Hinged at the far edge, it reaches back toward the cage along local +Z.
	var hinge := at(0.0, gap.y + 0.35, 0.0)
	var reach := at(0.0, gap.x - 0.6, 0.0) - hinge
	var long := reach.length()
	_bridge_long = long
	_bridge = Node3D.new()
	_bridge.name = "Bridge"
	_bridge.transform = Transform3D(Basis.looking_at(-reach.normalized()), hinge)
	add_child(_bridge)
	var leaf := Node3D.new()
	leaf.name = "Leaf"
	_bridge.add_child(leaf)
	var steel := MegablockKit.metal_panel(Color(0.42, 0.29, 0.17))
	var dark := MegablockKit.metal_panel(Color(0.2, 0.19, 0.18))
	var half := BRIDGE_WIDTH / 2.0
	var batch := MeshBatch.new()
	batch.box(MegablockKit.floor_grate(), Vector3(BRIDGE_WIDTH, 0.06, long), _put(0.0, 0.0, long / 2.0), false)
	for s: float in [-1.0, 1.0]:
		batch.box(steel, Vector3(0.16, 0.42, long), _put(s * half, -0.12, long / 2.0), false)
		batch.rod(steel, 0.045, Vector3(s * half, 1.1, 0.2), Vector3(s * half, 1.1, long - 0.2))
		batch.rod(steel, 0.03, Vector3(s * half, 0.6, 0.2), Vector3(s * half, 0.6, long - 0.2))
		var k := 0
		while 0.2 + k * 1.5 < long:
			batch.rod(steel, 0.04, Vector3(s * half, 0.0, 0.2 + k * 1.5), Vector3(s * half, 1.1, 0.2 + k * 1.5))
			batch.box(dark, Vector3(BRIDGE_WIDTH, 0.16, 0.14), _put(0.0, -0.14, 0.2 + k * 1.5), false)
			k += 1
		batch.box(MegablockKit.hazard_stripes(), Vector3(0.18, 0.12, long), _put(s * half, 0.1, long / 2.0), false)
	batch.build(leaf, "Deck")
	# What you stand on, and what keeps you on it, is there only once it's down.
	var solid := StaticBody3D.new()
	solid.name = "Solid"
	for part: Array in [[Vector3(BRIDGE_WIDTH, 0.4, long), Vector3(0.0, -0.18, long / 2.0)], [Vector3(0.2, 6.0, long), Vector3(half + 0.05, 3.0, long / 2.0)], [Vector3(0.2, 6.0, long), Vector3(-half - 0.05, 3.0, long / 2.0)]]:
		var shape_node := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = part[0]
		shape_node.shape = box
		shape_node.position = part[1]
		shape_node.disabled = true
		solid.add_child(shape_node)
	_bridge.add_child(solid)
	_bridge_gate = Node3D.new()
	add_child(_bridge_gate)
	Scenery.blocker(_bridge_gate, Vector3(BRIDGE_WIDTH + 0.4, 6.0, 0.3), at(0.0, gap.x - 0.5, 3.0))
	leaf.rotation.x = -BRIDGE_UP


## Down already.
func _set_bridge_down() -> void:
	(_bridge.get_node("Leaf") as Node3D).rotation.x = 0.0
	for shape_node in _bridge.get_node("Solid").get_children():
		(shape_node as CollisionShape3D).set_deferred("disabled", false)
	if is_instance_valid(_bridge_gate):
		_bridge_gate.queue_free()


## Lets the bridge down. Await it landing.
func _lower_bridge() -> void:
	var sound := WorldSounds.emitter(self, 8.0, 8.0, 120.0)
	sound.position = _bridge.position
	sound.stream = load(SOUNDS + "bridge_down.ogg")
	sound.play()
	var leaf := _bridge.get_node("Leaf") as Node3D
	var fall := create_tween()
	fall.tween_property(leaf, "rotation:x", 0.0, 3.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await fall.finished
	_set_bridge_down()
	var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP)
	if player:
		player.call("shake", 1.6)
	var dust := ShiftFx.dust_burst(50, 1.6)
	dust.position = _bridge.transform * Vector3(0.0, 0.1, _bridge_long)
	add_child(dust)
	dust.restart()


## The lights come up over the great chamber, bank by bank, and the bridge
## comes down: seen from `eye`, looking at `target`, with your hands off the
## controls for it.
func _reveal(eye: Vector3, target: Vector3, banks: Array[int], and_then: Callable) -> void:
	var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	player.set("input_locked", true)
	var before := get_viewport().get_camera_3d()
	var camera := Camera3D.new()
	camera.name = "RevealCamera"
	camera.fov = 68.0
	camera.far = 400.0
	add_child(camera)
	camera.look_at_from_position(to_global(eye), to_global(target))
	camera.make_current()
	var drift := camera.create_tween()
	drift.tween_property(camera, "position", eye.lerp(target, 0.13) + Vector3.UP * 0.6, 8.5).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(0.9).timeout
	for bank in banks:
		for lamp: Array in _lamps:
			if lamp[3] == bank:
				_set_lamp(lamp, true)
				if lamp[0] is SpotLight3D:
					_say(SOUNDS + "flood_on.ogg", (lamp[0] as Node3D).position, 4.0, 120.0)
					await get_tree().create_timer(0.42).timeout
	and_then.call()
	await _lower_bridge()
	await get_tree().create_timer(1.1).timeout
	if is_instance_valid(before):
		before.make_current()
	camera.queue_free()
	if not (player.get("stats") as SurvivalStats).dead:
		player.set("input_locked", false)


# --- Helpers ----------------------------------------------------------------------------

func _fall(d: float, rng_seed: int, fall: RockFall = null) -> RockFall:
	var here := shape(d)
	if fall == null:
		fall = RockFall.new()
	fall.name = "RockFall%d" % int(d)
	fall.half_width = here.y + 0.1
	fall.height = here.z - 0.2
	fall.rng_seed = rng_seed
	fall.position = at(0.0, d)
	add_child(fall)
	return fall


## A burst main across the drive at `d`, its valve on the right a few metres
## back toward the cage.
func _steam_leak(d: float) -> SteamLeak:
	var leak := SteamLeak.new()
	leak.name = "SteamLeak"
	leak.half_width = shape(d).y
	leak.height = shape(d).z
	leak.position = at(0.0, d)
	var spot := rock.wall(d - 3.8, 1.0, 1.3)
	leak.wheel_at = Transform3D(Basis(Vector3.UP, -PI / 2.0), spot.origin - leak.position + spot.basis.z * 0.5)
	# The main stands clear of the rock at whichever height sticks out most.
	leak.main_x = -INF
	for y: float in [0.4, 1.3, 2.2]:
		leak.main_x = maxf(leak.main_x, rock.wall(d, -1.0, y).origin.x - leak.position.x + 0.32)
	add_child(leak)
	return leak


## A crate of cutting charges at `pos`; `taken` is called when one's lifted.
func _charge_crate(pos: Vector3, rot_y_deg: float, taken: Callable) -> DagboreSpot:
	MegablockKit.crate(self, pos, rot_y_deg)
	var spare := MeshBatch.new()
	for x: float in [-0.24, 0.24]:
		BlastFall.charge_mesh(spare, Transform3D(Basis(Vector3.UP, deg_to_rad(rot_y_deg)) * Basis(Vector3.RIGHT, -PI / 2.0), pos + Vector3(x, 1.08, 0.0)))
	spare.build(self, "Charges", false)
	var spot := DagboreSpot.new()
	spot.name = "ChargeCrate"
	spot.verb = "Take"
	spot.label = "Cutting charge"
	spot.size = Vector3(1.9, 2.0, 1.9)
	spot.position = pos
	spot.use = taken
	add_child(spot)
	return spot


static func _lamp_on_floor(batch: MeshBatch, pos: Vector3) -> void:
	batch.cylinder(MegablockKit.metal_panel(Color(0.6, 0.42, 0.18)), 0.075, 0.1, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.05, 0.0)), true, false, 12)
	batch.cylinder(MegablockKit.glow(Color(1.0, 0.8, 0.5), 5.0), 0.055, 0.13, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.16, 0.0)), true, false, 12)
	batch.cylinder(MegablockKit.metal_panel(Color(0.6, 0.42, 0.18)), 0.08, 0.04, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.245, 0.0)), true, false, 12)


func _label(text: String, pos: Vector3, rot_y_deg: float, font_size: int, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = font_size
	label.pixel_size = 0.005
	label.modulate = color
	label.outline_size = 0
	label.position = pos
	label.rotation_degrees.y = rot_y_deg
	add_child(label)


static func _put(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))
