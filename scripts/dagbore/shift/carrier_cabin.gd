class_name CarrierCabin
extends Node3D
## The inside of Dagbore's crew carrier, for CarrierRide to film: moulded
## seats with drop-down bars along both sides, racks of helmets over them,
## a lit roof full of cable, and the driver's cab through a bulkhead at the
## front. Its floor is at y = FLOOR and the nose points to -Z.

const FLOOR := 0.8
const CEILING := 3.24
const HALF := 1.56
const BACK := 3.7
## The bulkhead between the hold and the cab, and the windscreen.
const BULKHEAD := -2.2
const SCREEN := -3.95
const BAY := 1.1
const BAYS := 5
const SEAT := 0.46
const OXBLOOD := Color(0.24, 0.07, 0.05)
const SAFETY := Color(0.78, 0.5, 0.1)

## Where it says it's going, over the way through to the cab.
var next_stop := "DEPOT 9"

var _straps: Array[Node3D] = []
var _tubes: OmniLight3D
var _wheel: Node3D
var _time := 0.0


func _ready() -> void:
	name = "Cabin"
	_build_shell()
	_build_windows()
	_build_seats()
	_build_roof()
	_build_bulkhead()
	_build_cab()
	_build_clutter()
	_build_lights()
	_build_crew()


## Everything that swings, by how hard it's being thrown about.
func sway(delta: float, jolt: Vector3) -> void:
	_time += delta
	for i in _straps.size():
		_straps[i].rotation = Vector3(sin(_time * 2.6 + i * 0.7) * 0.1 + jolt.y * 3.0, 0.0, sin(_time * 2.1 + i * 0.4) * 0.16 + jolt.x * 4.0)
	_wheel.rotation.y = sin(_time * 1.1) * 0.12 + jolt.x * 2.0
	# The tubes dip when it hits a joint in the road.
	var dip := exp(-fmod(_time, 3.1) * 9.0)
	_tubes.light_energy = 1.25 * (1.0 - 0.55 * dip * float(fmod(_time * 23.0, 1.0) < 0.6))


# --- The hold -----------------------------------------------------------------

func _build_shell() -> void:
	var steel := FurnitureKit.paint(Color(0.32, 0.3, 0.27))
	var dark := FurnitureKit.gunmetal()
	var iron := FurnitureKit.black_iron()
	var pad := FurnitureKit.cloth(Color(0.15, 0.13, 0.105))
	var amber := MegablockKit.glow(Color(1.0, 0.52, 0.16), 2.4)
	var batch := MeshBatch.new()
	var length := BACK - SCREEN
	var mid := (BACK + SCREEN) / 2.0
	batch.box(MegablockKit.floor_grate(), Vector3(1.0, 0.06, length), _at(0.0, FLOOR - 0.03, mid), false)
	batch.box(steel, Vector3(HALF * 2.0, 0.08, length), _at(0.0, CEILING + 0.04, mid), false)
	for s: float in [-1.0, 1.0]:
		batch.box(dark, Vector3(HALF - 0.5, 0.06, length), _at(s * (0.5 + HALF) / 2.0, FLOOR - 0.02, mid), false)
		batch.box(_safety_paint(), Vector3(0.05, 0.012, BACK - BULKHEAD), _at(s * 0.53, FLOOR + 0.014, (BACK + BULKHEAD) / 2.0), false)
		batch.box(steel, Vector3(0.08, 1.32, length), _at(s * (HALF + 0.04), FLOOR + 0.66, mid), false)
		batch.box(steel, Vector3(0.08, 0.5, length), _at(s * (HALF + 0.04), CEILING - 0.25, mid), false)
		# A light under the lip of the seats, so nobody treads on anybody.
		batch.box(amber, Vector3(0.02, 0.025, BAYS * BAY - 0.2), _at(s * 1.02, FLOOR + 0.3, 0.75), false)
	for k in BAYS + 1:
		var z := BACK - 0.2 - k * BAY
		for s: float in [-1.0, 1.0]:
			# Bent ribs: up the wall, over the shoulder, across the roof.
			batch.bevel_box(dark, Vector3(0.1, CEILING - FLOOR - 0.36, 0.14), _at(s * (HALF - 0.05), (CEILING + FLOOR - 0.36) / 2.0, z), 0.015, false)
			batch.bevel_box(dark, Vector3(0.1, 0.56, 0.14), Transform3D(Basis(Vector3.BACK, s * 0.79), Vector3(s * (HALF - 0.23), CEILING - 0.23, z)), 0.015, false)
			for y: float in [1.1, 1.9, 2.72]:
				batch.cylinder(FurnitureKit.bright_metal(), 0.014, 0.012, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(s * (HALF - 0.105), y, z)), true, false, 6)
		batch.bevel_box(dark, Vector3(HALF * 2.0 - 0.8, 0.08, 0.14), _at(0.0, CEILING - 0.05, z), 0.015, false)
	# Quilting, where there's anything to knock your head on.
	for k in BAYS:
		var z := BACK - 0.2 - (k + 0.5) * BAY
		for s: float in [-1.0, 1.0]:
			for n in 3:
				batch.bevel_box(pad, Vector3(0.05, 0.3, 0.29), _at(s * (HALF - 0.02), 2.86, z + (n - 1) * 0.31), 0.022, false)
	for x: float in [-0.3, 0.3]:
		batch.rod(iron, 0.012, Vector3(x, FLOOR + 0.01, BACK), Vector3(x, FLOOR + 0.01, BULKHEAD))
	batch.build(self, "Shell", false)


func _build_windows() -> void:
	var frame := FurnitureKit.gunmetal()
	var iron := FurnitureKit.black_iron()
	var batch := MeshBatch.new()
	for k in BAYS:
		var z := BACK - 0.2 - (k + 0.5) * BAY
		for s: float in [-1.0, 1.0]:
			for y: float in [2.13, 2.66]:
				batch.bevel_box(frame, Vector3(0.12, 0.06, BAY - 0.12), _at(s * (HALF - 0.01), y, z), 0.012, false)
			for n: float in [-1.0, 1.0]:
				batch.bevel_box(frame, Vector3(0.12, 0.5, 0.05), _at(s * (HALF - 0.01), 2.4, z + n * (BAY / 2.0 - 0.09)), 0.012, false)
			# Bars outside; a shutter half down on some of them.
			for n in 3:
				batch.rod(iron, 0.013, Vector3(s * (HALF + 0.07), 2.12, z + (n - 1) * 0.24), Vector3(s * (HALF + 0.07), 2.66, z + (n - 1) * 0.24))
			if (k * 2 + int(s > 0.0)) % 5 == 1:
				for n in 5:
					batch.box(frame, Vector3(0.02, 0.045, BAY - 0.24), Transform3D(Basis(Vector3.BACK, s * 0.4), Vector3(s * (HALF + 0.02), 2.61 - n * 0.05, z)), false)
	batch.build(self, "Windows", false)
	var panes := MeshBatch.new()
	for s: float in [-1.0, 1.0]:
		panes.box(FurnitureKit.glass(), Vector3(0.01, 0.5, BAYS * BAY), _at(s * (HALF + 0.045), 2.4, BACK - 0.2 - BAYS * BAY / 2.0), false)
	panes.build(self, "Panes", false)


func _build_seats() -> void:
	var shell := FurnitureKit.paint(Color(0.25, 0.25, 0.24))
	var vinyl := MegablockKit.flat(OXBLOOD, 0.45)
	var bar := FurnitureKit.paint(SAFETY)
	var iron := FurnitureKit.black_iron()
	var grip := GrimeMaterials.rubber()
	for k in BAYS:
		var batch := MeshBatch.new()
		var z := BACK - 0.2 - (k + 0.5) * BAY
		for s: float in [-1.0, 1.0]:
			# Two to a bay, a rib between every pair.
			batch.box(iron, Vector3(0.08, SEAT - 0.08, BAY - 0.3), _at(s * 1.32, FLOOR + (SEAT - 0.08) / 2.0, z), false)
			batch.bevel_box(shell, Vector3(0.52, 0.07, BAY - 0.14), _at(s * 1.27, FLOOR + SEAT - 0.08, z), 0.02, false)
			for n: float in [-0.25, 0.25]:
				batch.bevel_box(vinyl, Vector3(0.44, 0.07, 0.43), _at(s * 1.25, FLOOR + SEAT - 0.02, z + n), 0.028, false)
				var back := Transform3D(Basis(Vector3.BACK, -s * 0.1), Vector3(s * 1.485, FLOOR + SEAT + 0.36, z + n))
				batch.bevel_box(shell, Vector3(0.05, 0.74, 0.47), back, 0.02, false)
				batch.bevel_box(vinyl, Vector3(0.06, 0.4, 0.38), back * _at(-s * 0.035, -0.06, 0.0), 0.028, false)
				batch.bevel_box(vinyl, Vector3(0.08, 0.16, 0.26), back * _at(-s * 0.035, 0.28, 0.0), 0.03, false)
				# The bar: down over whoever's under it, up out of the way if nobody is.
				var taken := _is_taken(s, k, n)
				for e: float in [-0.17, 0.17]:
					var top := Vector3(s * 1.47, 2.02, z + n + e)
					var knee := top + (Vector3(-s * 0.34, -0.03, 0.0) if taken else Vector3(-s * 0.2, 0.42, 0.0))
					var foot := knee + (Vector3(-s * 0.05, -0.42, -e * 0.35) if taken else Vector3(-s * 0.26, 0.22, -e * 0.35))
					batch.rod(bar, 0.024, top, knee, true)
					batch.rod(grip, 0.034, knee, foot, true)
				if taken:
					batch.rod(bar, 0.02, Vector3(s * 1.08, 1.57, z + n - 0.11), Vector3(s * 1.08, 1.57, z + n + 0.11), true)
		batch.build(self, "Seats%d" % k, false)


func _build_roof() -> void:
	var iron := FurnitureKit.black_iron()
	var dark := FurnitureKit.gunmetal()
	var tube := MegablockKit.glow(Color(1.0, 0.8, 0.55), 4.5)
	var rail := FurnitureKit.paint(SAFETY)
	var batch := MeshBatch.new()
	for k in 3:
		var z := 2.75 - k * 1.8
		batch.bevel_box(dark, Vector3(0.3, 0.07, 1.25), _at(0.0, CEILING - 0.05, z), 0.02, false)
		batch.box(tube, Vector3(0.14, 0.03, 1.1), _at(0.0, CEILING - 0.1, z), false)
		for n in 6:
			batch.rod(iron, 0.006, Vector3(-0.12, CEILING - 0.13, z - 0.5 + n * 0.2), Vector3(0.12, CEILING - 0.13, z - 0.5 + n * 0.2))
	# A duct down one side and conduit down the other.
	batch.bevel_box(FurnitureKit.steel(), Vector3(0.34, 0.2, BACK - BULKHEAD), _at(0.62, CEILING - 0.13, (BACK + BULKHEAD) / 2.0), 0.03, false)
	for k in 5:
		batch.box(iron, Vector3(0.24, 0.012, 0.26), _at(0.62, CEILING - 0.235, 3.1 - k * 1.1), false)
		batch.box(dark, Vector3(0.38, 0.24, 0.05), _at(0.62, CEILING - 0.13, 2.55 - k * 1.1), false)
	for k in 4:
		batch.rod(MegablockKit.rusted_metal() if k % 2 == 0 else GrimeMaterials.rubber(), 0.022 + 0.008 * (k % 2), Vector3(-0.48 - k * 0.075, CEILING - 0.06, BACK), Vector3(-0.48 - k * 0.075, CEILING - 0.06, BULKHEAD))
	for s: float in [-1.0, 1.0]:
		batch.rod(rail, 0.018, Vector3(s * 0.42, CEILING - 0.3, BACK - 0.2), Vector3(s * 0.42, CEILING - 0.3, BULKHEAD + 0.1))
		# The rack: rods, a lip, and what's been slung up there.
		for n in 4:
			batch.rod(iron, 0.009, Vector3(s * (0.98 + n * 0.12), 2.78, BACK - 0.3), Vector3(s * (0.98 + n * 0.12), 2.78, BULKHEAD + 0.15))
		batch.box(iron, Vector3(0.02, 0.09, BACK - BULKHEAD - 0.4), _at(s * 0.96, 2.81, (BACK + BULKHEAD) / 2.0), false)
	batch.build(self, "Roof", false)
	var things := MeshBatch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 40
	for s: float in [-1.0, 1.0]:
		var z := BACK - 0.6
		while z > BULKHEAD + 0.4:
			var at := Vector3(s * 1.16, 2.79, z)
			match rng.randi() % 4:
				0, 1:
					_helmet(things, at, [SAFETY, Color(0.5, 0.18, 0.09), Color(0.5, 0.48, 0.42)][rng.randi() % 3])
				2:
					things.bevel_box(FurnitureKit.paint(Color(0.22, 0.27, 0.2)), Vector3(0.3, 0.16, 0.38), _turned(at + Vector3.UP * 0.08, rng.randf_range(-0.2, 0.2)), 0.02, false)
				3:
					things.cylinder(FurnitureKit.cloth(Color(0.3, 0.25, 0.17)), 0.1, 0.42, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at + Vector3.UP * 0.1), true, false, 12)
			z -= rng.randf_range(0.42, 0.75)
	things.build(self, "Racked", false)
	# Straps for whoever's left standing.
	for k in 8:
		var s := -1.0 if k % 2 == 0 else 1.0
		var strap := Node3D.new()
		strap.position = Vector3(s * 0.42, CEILING - 0.3, 2.9 - k * 0.62)
		add_child(strap)
		var loop := MeshBatch.new()
		loop.box(FurnitureKit.cloth(Color(0.07, 0.065, 0.06)), Vector3(0.012, 0.2, 0.035), _at(0.0, -0.1, 0.0), false)
		for n in 8:
			var a := TAU * n / 8.0
			var b := TAU * (n + 1) / 8.0
			loop.rod(rail, 0.011, Vector3(0.0, -0.265 + cos(a) * 0.065, sin(a) * 0.065), Vector3(0.0, -0.265 + cos(b) * 0.065, sin(b) * 0.065), true)
		loop.build(strap, "Strap", false)
		_straps.append(strap)


## A shift helmet, sat on its brim.
static func _helmet(batch: MeshBatch, pos: Vector3, color: Color) -> void:
	var paint := FurnitureKit.paint(color)
	for ring: Vector3 in [Vector3(0.15, 0.012, 0.006), Vector3(0.122, 0.06, 0.04), Vector3(0.108, 0.04, 0.09), Vector3(0.078, 0.03, 0.12), Vector3(0.04, 0.014, 0.14)]:
		batch.cylinder(paint, ring.x, ring.y, Transform3D(Basis.IDENTITY, pos + Vector3.UP * ring.z), true, false, 14)
	batch.box(MegablockKit.flat(Color(0.8, 0.75, 0.6), 0.3), Vector3(0.06, 0.05, 0.05), Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.07, 0.125)), false)


# --- The front ------------------------------------------------------------------

func _build_bulkhead() -> void:
	var steel := FurnitureKit.paint(Color(0.32, 0.3, 0.27))
	var dark := FurnitureKit.gunmetal()
	var batch := MeshBatch.new()
	var high := CEILING - FLOOR
	for s: float in [-1.0, 1.0]:
		batch.box(steel, Vector3(HALF - 0.62, high, 0.08), _at(s * (HALF + 0.62) / 2.0, FLOOR + high / 2.0, BULKHEAD), false)
		batch.bevel_box(dark, Vector3(0.1, high - 0.4, 0.16), _at(s * 0.62, FLOOR + (high - 0.4) / 2.0, BULKHEAD), 0.02, false)
		batch.box(MegablockKit.hazard_stripes(), Vector3(0.09, high - 0.45, 0.012), _at(s * 0.725, FLOOR + (high - 0.4) / 2.0, BULKHEAD + 0.05), false)
	batch.box(steel, Vector3(1.24, 0.4, 0.08), _at(0.0, CEILING - 0.2, BULKHEAD), false)
	batch.bevel_box(FurnitureKit.black_iron(), Vector3(1.2, 0.26, 0.08), _at(0.0, CEILING - 0.24, BULKHEAD + 0.08), 0.02, false)
	# The heater, which works.
	batch.bevel_box(dark, Vector3(0.62, 0.5, 0.2), _at(1.12, FLOOR + 0.32, BULKHEAD + 0.13), 0.03, false)
	for k in 5:
		batch.box(MegablockKit.glow(Color(1.0, 0.27, 0.06), 3.4), Vector3(0.5, 0.022, 0.02), _at(1.12, FLOOR + 0.17 + k * 0.075, BULKHEAD + 0.235), false)
		batch.box(FurnitureKit.black_iron(), Vector3(0.54, 0.012, 0.03), _at(1.12, FLOOR + 0.205 + k * 0.075, BULKHEAD + 0.24), false)
	# Something for a fire, and something for after it.
	batch.cylinder(FurnitureKit.paint(Color(0.55, 0.06, 0.04)), 0.075, 0.42, _at(-0.92, FLOOR + 0.42, BULKHEAD + 0.13), true, false, 14)
	batch.cylinder(FurnitureKit.black_iron(), 0.03, 0.1, _at(-0.92, FLOOR + 0.67, BULKHEAD + 0.13), true, false, 8)
	batch.bevel_box(FurnitureKit.paint(Color(0.7, 0.68, 0.6)), Vector3(0.36, 0.28, 0.14), _at(-1.24, FLOOR + 0.82, BULKHEAD + 0.11), 0.02, false)
	for size: Vector3 in [Vector3(0.16, 0.05, 0.01), Vector3(0.05, 0.16, 0.01)]:
		batch.box(MegablockKit.glow(Color(0.8, 0.08, 0.05), 0.6), size, _at(-1.24, FLOOR + 0.82, BULKHEAD + 0.185), false)
	batch.build(self, "Bulkhead", false)
	DagboreEmblem.relief(self, Vector3(-1.1, 2.42, BULKHEAD + 0.05), 0.3, 0.0, 0.0)
	_words("NEXT  %s" % next_stop, Vector3(0.0, CEILING - 0.24, BULKHEAD + 0.125), 0.0, Vector2(1.08, 0.15), Color(1.0, 0.55, 0.14) * 1.8)
	_words("40 HANDS SEATED\n60 STANDING", Vector3(1.12, 2.62, BULKHEAD + 0.05), 0.0, Vector2(0.62, 0.22), Color(0.85, 0.78, 0.62))
	_words("DO NOT SPEAK\nTO THE DRIVER", Vector3(1.12, 2.25, BULKHEAD + 0.05), 0.0, Vector2(0.62, 0.22), Color(0.92, 0.58, 0.16))
	# Somebody's tally. It stops at nineteen.
	var tally := MeshBatch.new()
	var chalk := MegablockKit.flat(Color(0.72, 0.68, 0.58), 1.0)
	for n in 19:
		var group := n / 5
		var at := Vector3(0.9 + (group % 2) * 0.24 + (n % 5) * 0.035, 1.93 - (group / 2) * 0.14, BULKHEAD + 0.044)
		if n % 5 == 4:
			tally.box(chalk, Vector3(0.008, 0.16, 0.002), Transform3D(Basis(Vector3.BACK, 1.05), at + Vector3(-0.09, 0.0, 0.0)), false)
		else:
			tally.box(chalk, Vector3(0.008, 0.1, 0.002), Transform3D(Basis(Vector3.BACK, 0.06 * sin(n * 2.3)), at), false)
	tally.build(self, "Tally", false)


func _build_cab() -> void:
	var steel := FurnitureKit.paint(Color(0.32, 0.3, 0.27))
	var dark := FurnitureKit.gunmetal()
	var iron := FurnitureKit.black_iron()
	var batch := MeshBatch.new()
	# Round the windscreen: a sill, a brow, posts.
	batch.box(steel, Vector3(HALF * 2.0, 1.0, 0.1), _at(0.0, FLOOR + 0.5, SCREEN), false)
	batch.box(steel, Vector3(HALF * 2.0, 0.42, 0.1), _at(0.0, CEILING - 0.21, SCREEN), false)
	for x: float in [-HALF + 0.05, 0.0, HALF - 0.05]:
		batch.bevel_box(dark, Vector3(0.1, 1.1, 0.12), _at(x, 2.3, SCREEN), 0.02, false)
	for s: float in [-1.0, 1.0]:
		batch.box(steel, Vector3(0.08, 0.6, BULKHEAD - SCREEN), _at(s * (HALF + 0.04), 2.9, (BULKHEAD + SCREEN) / 2.0), false)
		batch.rod(iron, 0.01, Vector3(s * 0.7, 1.84, SCREEN - 0.07), Vector3(s * 0.25, 2.4, SCREEN - 0.07))
	# The dash, raked, with everything lit that ever breaks.
	batch.bevel_box(dark, Vector3(HALF * 2.0 - 0.1, 0.5, 0.5), _at(0.0, 1.58, SCREEN + 0.3), 0.04, false)
	var face := Transform3D(Basis(Vector3.RIGHT, -0.62), Vector3(0.0, 1.8, SCREEN + 0.5))
	batch.bevel_box(iron, Vector3(HALF * 2.0 - 0.2, 0.34, 0.05), face, 0.015, false)
	for spot: Array in [[-1.12, 0.38, Color(1.0, 0.55, 0.15)], [-0.24, 0.3, Color(0.3, 1.0, 0.6)], [0.32, 0.5, Color(0.25, 0.85, 1.0)], [1.0, 0.46, Color(1.0, 0.55, 0.15)]]:
		batch.quad(FurnitureKit.screen(spot[2], 1.5), Vector2(spot[1], 0.2), face * _at(spot[0], 0.02, 0.03))
	var dots: Array[Color] = [Color(1.0, 0.5, 0.12), Color(0.3, 1.0, 0.55), Color(1.0, 0.15, 0.07), Color(0.9, 0.85, 0.7)]
	for k in 22:
		batch.box(MegablockKit.glow(dots[(k * 7 + k / 3) % 4], 2.6), Vector3(0.022, 0.016, 0.01), face * _at(-1.3 + k * 0.122, -0.125, 0.03), false)
	# Overhead: rows of switches nobody's labelled.
	batch.bevel_box(iron, Vector3(1.0, 0.07, 0.42), Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(-0.2, CEILING - 0.2, SCREEN + 0.55)), 0.02, false)
	for k in 24:
		batch.box(MegablockKit.glow(dots[(k * 5 + k / 4) % 4], 2.2 if k % 3 else 0.3), Vector3(0.03, 0.012, 0.02), Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(-0.62 + (k % 8) * 0.12, CEILING - 0.245 - (k / 8) * 0.036, SCREEN + 0.67 - (k / 8) * 0.1)), false)
	# The driver's chair.
	batch.cylinder(iron, 0.07, 0.4, _at(-0.62, FLOOR + 0.2, -2.86), true, false, 10)
	batch.bevel_box(MegablockKit.flat(OXBLOOD, 0.45), Vector3(0.5, 0.1, 0.48), _at(-0.62, FLOOR + SEAT - 0.04, -2.9), 0.03, false)
	batch.bevel_box(dark, Vector3(0.5, 0.62, 0.08), _at(-0.62, FLOOR + 0.8, -2.63), 0.03, false)
	batch.bevel_box(MegablockKit.flat(OXBLOOD, 0.45), Vector3(0.26, 0.17, 0.08), _at(-0.62, FLOOR + 1.24, -2.63), 0.03, false)
	# Gear levers, and a charm hung off the brow.
	for x: float in [-0.12, 0.0, 0.12]:
		batch.rod(iron, 0.012, Vector3(x, 1.3, -3.2), Vector3(x * 1.3, 1.62, -3.05), true)
		batch.cylinder(MegablockKit.flat(Color(0.5, 0.07, 0.04), 0.4), 0.028, 0.05, _at(x * 1.3, 1.64, -3.05), true, false, 10)
	batch.build(self, "Cab", false)
	var pane := MeshBatch.new()
	pane.box(FurnitureKit.glass(), Vector3(HALF * 2.0, 1.1, 0.01), _at(0.0, 2.3, SCREEN - 0.02), false)
	pane.build(self, "Windscreen", false)
	_wheel = Node3D.new()
	_wheel.transform = Transform3D(Basis(Vector3.RIGHT, 1.0), Vector3(-0.62, 1.66, -3.3))
	add_child(_wheel)
	var wheel := MeshBatch.new()
	for n in 16:
		var a := TAU * n / 16.0
		var b := TAU * (n + 1) / 16.0
		wheel.rod(GrimeMaterials.rubber(), 0.018, Vector3(cos(a), 0.0, sin(a)) * 0.23, Vector3(cos(b), 0.0, sin(b)) * 0.23, true)
	for n in 3:
		var a := TAU * n / 3.0 + PI / 2.0
		wheel.rod(iron, 0.012, Vector3.ZERO, Vector3(cos(a), 0.0, sin(a)) * 0.23)
	wheel.build(_wheel, "Wheel", false)


## What people brought aboard with them.
func _build_clutter() -> void:
	var batch := MeshBatch.new()
	var canvas := FurnitureKit.cloth(Color(0.27, 0.22, 0.15))
	batch.bevel_box(canvas, Vector3(0.3, 0.3, 0.46), _turned(Vector3(0.8, FLOOR + 0.15, 0.62), 0.3), 0.08, false)
	batch.bevel_box(canvas, Vector3(0.32, 0.09, 0.4), _turned(Vector3(0.8, FLOOR + 0.33, 0.62), 0.24), 0.04, false)
	batch.bevel_box(FurnitureKit.paint(Color(0.5, 0.16, 0.08)), Vector3(0.24, 0.2, 0.44), _turned(Vector3(-0.86, FLOOR + 0.1, -1.55), 0.1), 0.02, false)
	batch.rod(FurnitureKit.black_iron(), 0.012, Vector3(-0.86, FLOOR + 0.26, -1.7), Vector3(-0.86, FLOOR + 0.26, -1.4), true)
	batch.build(self, "Clutter", false)
	# Picks, strapped up by the bulkhead.
	for k in 3:
		var pick := Node3D.new()
		pick.position = Vector3(-1.38 + k * 0.17, FLOOR + 1.32, BULKHEAD + 0.09)
		pick.rotation = Vector3(0.0, 0.0, 0.05 * (k - 1))
		pick.scale = Vector3.ONE * 0.8
		add_child(pick)
		PickWork.build(pick)


func _build_lights() -> void:
	_tubes = RideStage.lamp(self, Vector3(0.0, CEILING - 0.35, 1.3), Color(1.0, 0.74, 0.48), 1.25, 4.6)
	RideStage.lamp(self, Vector3(1.0, FLOOR + 0.5, BULKHEAD + 0.6), Color(1.0, 0.28, 0.07), 1.3, 2.4)
	RideStage.lamp(self, Vector3(0.0, 2.15, SCREEN + 0.9), Color(0.35, 0.9, 0.85), 1.5, 2.6)


# --- Who's aboard -----------------------------------------------------------------

## Which seats have somebody in them: side, bay, which of the two, who, how sleepy.
const TAKEN: Array = [
	[-1.0, 1, 0.25, 11, 0.0], [-1.0, 1, -0.25, 58, 1.0], [-1.0, 2, -0.25, 37, 0.15], [-1.0, 3, -0.25, 72, 0.7],
	[1.0, 1, -0.25, 24, 0.2], [1.0, 2, 0.25, 45, 0.9], [1.0, 3, 0.25, 63, 0.0], [1.0, 4, 0.25, 84, 0.4],
]


static func _is_taken(side: float, bay: int, which: float) -> bool:
	return TAKEN.any(func(who: Array) -> bool: return who[0] == side and who[1] == bay and who[2] == which)


func _build_crew() -> void:
	for who: Array in TAKEN:
		var z: float = BACK - 0.2 - (int(who[1]) + 0.5) * BAY + float(who[2])
		var pose := _seat(Vector3(float(who[0]) * 1.27, FLOOR, z), 90.0 * float(who[0]), who[3])
		pose.nod = who[4]
		# The wakeful ones hold on to the bar.
		if float(who[4]) < 0.3:
			pose.right_grip = Vector3(-0.13, 0.98, 0.26)
			pose.left_grip = Vector3(0.13, 0.98, 0.26)
	var driver := _seat(Vector3(-0.62, FLOOR, -2.9), 0.0, 91)
	driver.right_grip = Vector3(-0.21, 0.93, 0.36)
	driver.left_grip = Vector3(0.21, 0.93, 0.36)


func _seat(pos: Vector3, facing_deg: float, rng_seed: int) -> RidePose:
	var model := RideStage.hand(self, pos, facing_deg, rng_seed, "Idle")
	var pose := RidePose.new()
	pose.name = "RidePose"
	pose.character = model
	pose.seat = SEAT + 0.02
	pose.lean = -0.06
	model.get_skeleton().add_child(pose)
	return pose


# --- Bits -----------------------------------------------------------------------------

static func _safety_paint() -> Material:
	return MegablockKit.flat(SAFETY, 0.8)


func _words(text: String, pos: Vector3, rot_y_deg: float, space: Vector2, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = MenuStyle.font(800)
	label.font_size = 64
	label.pixel_size = 0.01
	label.modulate = color
	label.outline_size = 0
	label.position = pos
	label.rotation_degrees.y = rot_y_deg
	FurnitureKit.fit_label(label, space)
	add_child(label)


static func _turned(pos: Vector3, turn: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn), pos)


static func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))
