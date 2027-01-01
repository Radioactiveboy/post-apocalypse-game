class_name PlantKit
extends RefCounted
## The heavy plant on Floor 4 (FloorFour): boilers, switchgear, the big fan,
## pumps and the tank, and the plate Jakob's Boyz have welded across the
## galleries. Each goes into a MeshBatch at `at`, its front facing `at`'s +Z,
## y 0 on the floor.

const SOUNDS := "res://assets/audio/floor_four/"
const BOILER_RADIUS := 1.55
const BOILER_LONG := 6.4
const FAN_RADIUS := 2.5


static func sound(name: String) -> AudioStream:
	return load(SOUNDS + name + ".ogg")


## A looping player for one of Floor 4's sounds.
static func loop(parent: Node3D, name: String, pos: Vector3, volume_db: float, unit := 6.0, reach := 40.0) -> AudioStreamPlayer3D:
	var stream := sound(name).duplicate() as AudioStreamOggVorbis
	stream.loop = true
	var player := AudioStreamPlayer3D.new()
	player.name = name.to_pascal_case()
	player.stream = stream
	player.bus = &"Ambience"
	player.volume_db = volume_db
	player.unit_size = unit
	player.max_distance = reach
	player.position = pos
	parent.add_child(player, true)
	return player


## A sound made once, in the world, which clears up after itself.
static func once(parent: Node, name: String, at: Vector3, volume_db := 0.0, unit := 8.0, pitch := 1.0) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.stream = sound(name)
	player.bus = &"SFX"
	player.volume_db = volume_db
	player.unit_size = unit
	player.pitch_scale = pitch
	player.max_distance = 90.0
	parent.add_child(player)
	player.global_position = at
	player.finished.connect(player.queue_free)
	player.play()
	return player


## A fire-tube boiler on its cradles. `lit` has a fire in it; otherwise its
## plates are off, and you can see where the rest of Jakob went.
static func boiler(batch: MeshBatch, at: Transform3D, lit: bool) -> void:
	var iron := FurnitureKit.black_iron()
	var shell := FloorGrime.iron(Color(0.5, 0.42, 0.36) if lit else Color(0.3, 0.29, 0.29))
	var r := BOILER_RADIUS
	var y := r + 0.5
	var along := func(z: float) -> Transform3D: return at * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, y, z))
	if lit:
		batch.cylinder(shell, r, BOILER_LONG, along.call(0.0), true, false, 28)
	else:
		# What's left: the back half, the tubes, and the ribs they were bolted to.
		batch.cylinder(shell, r, BOILER_LONG * 0.42, along.call(-BOILER_LONG * 0.29), true, false, 28)
		for k in 19:
			var a := k * 2.4
			var away := 0.28 * sqrt(float(k))
			batch.rod(MegablockKit.rusted_metal(), 0.07, at * Vector3(cos(a) * away, y + sin(a) * away, -0.6), at * Vector3(cos(a) * away, y + sin(a) * away, BOILER_LONG / 2.0 - 0.3), true)
	for k in 6:
		FoundryKit.hoop(batch, iron, r + 0.03, 0.06, along.call(-BOILER_LONG / 2.0 + 0.1 + k * (BOILER_LONG - 0.2) / 5.0))
	batch.add_solid(Vector3(r * 2.0, r * 2.0 + 0.5, BOILER_LONG), at * Transform3D(Basis.IDENTITY, Vector3(0.0, r + 0.25, 0.0)))
	for z: float in [-2.2, 0.0, 2.2]:
		batch.box(MegablockKit.concrete(), Vector3(r * 1.7, 0.95, 0.5), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.47, z)), false)
	# The front plate, with the fire door, and dials over it.
	var face := BOILER_LONG / 2.0
	if lit:
		batch.cylinder(iron, r + 0.08, 0.14, along.call(face + 0.05), true, false, 28)
		batch.box(MegablockKit.glow(Color(1.0, 0.42, 0.1), 3.2), Vector3(0.8, 0.5, 0.03), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.25, face + 0.14)), false)
		for k in 5:
			batch.box(iron, Vector3(0.05, 0.56, 0.05), at * Transform3D(Basis.IDENTITY, Vector3(-0.36 + k * 0.18, 1.25, face + 0.17)), false)
		for x: float in [-0.62, 0.62]:
			batch.box(iron, Vector3(0.14, 0.7, 0.12), at * Transform3D(Basis.IDENTITY, Vector3(x, 1.25, face + 0.17)), false)
	for x: float in [-0.55, 0.0, 0.55]:
		var dial := at * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x, y + 0.55, face + (0.15 if lit else 0.35)))
		batch.cylinder(FurnitureKit.bright_metal(), 0.19, 0.08, dial, true, false, 16)
		batch.cylinder(MegablockKit.glow(Color(0.9, 0.78, 0.5), 0.7) if lit else MegablockKit.flat(Color(0.3, 0.28, 0.24)), 0.16, 0.09, dial, true, false, 16)
		batch.box(MegablockKit.flat(Color(0.05, 0.04, 0.04)), Vector3(0.02, 0.15, 0.02), at * Transform3D(Basis(Vector3.BACK, 0.8 if lit else -2.3), Vector3(x, y + 0.55, face + (0.2 if lit else 0.4))), false)
	# Up and out.
	batch.cylinder(shell, 0.42, 2.2, at * Transform3D(Basis.IDENTITY, Vector3(0.0, y + r + 0.9, -BOILER_LONG * 0.3)), true, false, 18)


## A bank of `count` switchgear cubicles, each with a handle and its lamps.
## The lamps are dead: PlantLamp does what comes on.
static func switchgear(batch: MeshBatch, at: Transform3D, count: int, rng_seed := 0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var steel := FloorGrime.iron(Color(0.34, 0.4, 0.37))
	var iron := FurnitureKit.black_iron()
	for k in count:
		var x := (k - (count - 1) / 2.0) * 1.0
		var tall := 2.3
		batch.bevel_box(steel, Vector3(0.96, tall, 0.7), at * Transform3D(Basis.IDENTITY, Vector3(x, tall / 2.0, 0.0)), 0.02, false)
		var open := rng.randf() < 0.2
		if open:
			batch.box(MegablockKit.flat(Color(0.015, 0.015, 0.015)), Vector3(0.78, 1.5, 0.02), at * Transform3D(Basis.IDENTITY, Vector3(x, 1.0, 0.352)), false)
			for n in 6:
				var from := at * Vector3(x - 0.3 + n * 0.12, 1.7, 0.36)
				batch.rod(FurnitureKit.cloth([Color(0.3, 0.06, 0.05), Color(0.08, 0.08, 0.1), Color(0.3, 0.26, 0.08)][n % 3]), 0.014, from, from + at.basis * Vector3(rng.randf_range(-0.1, 0.1), -rng.randf_range(0.6, 1.2), rng.randf_range(0.02, 0.16)))
		else:
			batch.box(steel, Vector3(0.82, 1.5, 0.03), at * Transform3D(Basis.IDENTITY, Vector3(x, 1.0, 0.36)), false)
			batch.box(iron, Vector3(0.05, 0.3, 0.06), at * Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.5, 0.5)), Vector3(x + 0.3, 1.05, 0.4)), false)
		for n in 4:
			batch.box(MegablockKit.flat(Color(0.12, 0.05, 0.04), 0.3), Vector3(0.05, 0.05, 0.03), at * Transform3D(Basis.IDENTITY, Vector3(x - 0.3 + n * 0.2, 2.05, 0.355)), false)
		batch.box(iron, Vector3(0.98, 0.1, 0.72), at * Transform3D(Basis.IDENTITY, Vector3(x, 0.05, 0.0)), false)
	batch.add_solid(Vector3(count, 2.3, 0.76), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.15, 0.0)))


## The housing the big fan turns in: a square frame with a round hole through
## it. The blades are fan_rotor().
static func fan_housing(batch: MeshBatch, at: Transform3D) -> void:
	var steel := FloorGrime.iron(Color(0.42, 0.42, 0.4))
	var iron := FurnitureKit.black_iron()
	var r := FAN_RADIUS
	var middle := Vector3(0.0, r + 0.6, 0.0)
	# The corners between the round and the square.
	for k in 32:
		var a := (k + 0.5) * TAU / 32.0
		var way := Vector3(cos(a), sin(a), 0.0)
		var reach := (r + 0.55) / maxf(absf(way.x), absf(way.y))
		var deep := reach - r
		batch.box(steel, Vector3(deep, r * TAU / 32.0 + 0.24, 0.9), at * Transform3D(Basis(Vector3.BACK, a), middle + way * (r + deep / 2.0)), false)
	FoundryKit.hoop(batch, iron, r, 0.1, at * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), middle + Vector3(0.0, 0.0, 0.48)), 40)
	# A cage over the front, bent where something's leant on it.
	for k in 4:
		FoundryKit.hoop(batch, iron, 0.55 + k * 0.58, 0.02, at * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), middle + Vector3(0.0, 0.0, 0.62)), 32)
	for k in 10:
		var a := k * TAU / 10.0
		batch.rod(iron, 0.022, at * (middle + Vector3(cos(a) * 0.3, sin(a) * 0.3, 0.62)), at * (middle + Vector3(cos(a) * r, sin(a) * r, 0.62)))
	batch.add_solid(Vector3(r * 2.0 + 1.1, r * 2.0 + 1.1, 1.2), at * Transform3D(Basis.IDENTITY, middle))


static func fan_rotor() -> Node3D:
	var rotor := Node3D.new()
	rotor.name = "Rotor"
	var batch := MeshBatch.new()
	var blade := FloorGrime.iron(Color(0.5, 0.49, 0.46))
	for k in 6:
		var turn := Basis(Vector3.BACK, k * TAU / 6.0)
		batch.box(blade, Vector3(0.95, FAN_RADIUS - 0.45, 0.05), Transform3D(turn * Basis(Vector3.UP, 0.55), turn * Vector3(0.0, FAN_RADIUS / 2.0 + 0.1, 0.0)), false)
	batch.cylinder(FurnitureKit.black_iron(), 0.42, 0.7, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), true, false, 20)
	batch.build(rotor, "Blades", false)
	return rotor


## Square ducting from `a` to `b`, flanged every metre and a half.
static func duct(batch: MeshBatch, a: Vector3, b: Vector3, wide := 0.9, tall := 0.7) -> void:
	var skin := MegablockKit.metal_panel(Color(0.46, 0.47, 0.46))
	var along := b - a
	var length := along.length()
	var turn := Basis(Vector3.UP, atan2(along.x, along.z))
	if absf(along.normalized().y) > 0.9:
		turn = Basis(Vector3.RIGHT, PI / 2.0)
	batch.box(skin, Vector3(wide, tall, length), Transform3D(turn, (a + b) / 2.0), false)
	for k in maxi(int(length / 1.5), 1) + 1:
		batch.box(FurnitureKit.black_iron(), Vector3(wide + 0.08, tall + 0.08, 0.05), Transform3D(turn, a.lerp(b, minf(k * 1.5 / length, 1.0))), false)


## A water pump on a plinth, with its motor and its wheel.
static func pump(batch: MeshBatch, at: Transform3D) -> void:
	var paint := FloorGrime.iron(Color(0.24, 0.38, 0.42))
	var iron := FurnitureKit.black_iron()
	batch.box(MegablockKit.concrete(), Vector3(1.3, 0.3, 2.6), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.15, 0.0)), false)
	batch.cylinder(paint, 0.42, 1.2, at * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, 0.8, -0.6)), true, false, 20)
	for k in 7:
		FoundryKit.hoop(batch, paint, 0.45, 0.02, at * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, 0.8, -1.1 + k * 0.17)), 20)
	batch.cylinder(paint, 0.55, 0.45, at * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, 0.85, 0.55)), true, false, 20)
	batch.rod(iron, 0.07, at * Vector3(0.0, 0.8, 0.0), at * Vector3(0.0, 0.8, 0.5))
	batch.rod(MegablockKit.rusted_metal(), 0.14, at * Vector3(0.0, 1.3, 0.55), at * Vector3(0.0, 3.0, 0.55))
	batch.rod(MegablockKit.rusted_metal(), 0.16, at * Vector3(0.0, 0.85, 0.7), at * Vector3(0.0, 0.85, 1.9))
	FoundryKit.hoop(batch, FurnitureKit.paint(Color(0.5, 0.1, 0.07)), 0.24, 0.025, at * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, 1.7, 0.78)), 20)
	batch.add_solid(Vector3(1.3, 1.5, 2.6), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.75, 0.0)))


## The header tank: riveted plate on legs, `size` across, up and back.
static func tank(batch: MeshBatch, at: Transform3D, size: Vector3) -> void:
	var plate := FloorGrime.iron(Color(0.42, 0.34, 0.28))
	var iron := FurnitureKit.black_iron()
	batch.box(plate, size, at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.5 + size.y / 2.0, 0.0)))
	for k in int(size.x / 1.5) + 1:
		var x := -size.x / 2.0 + k * size.x / int(size.x / 1.5)
		batch.box(iron, Vector3(0.1, size.y, 0.06), at * Transform3D(Basis.IDENTITY, Vector3(x, 0.5 + size.y / 2.0, size.z / 2.0 + 0.03)), false)
		for n in 8:
			batch.box(iron, Vector3(0.05, 0.05, 0.05), at * Transform3D(Basis.IDENTITY, Vector3(x + 0.1, 0.7 + n * (size.y - 0.4) / 7.0, size.z / 2.0 + 0.02)), false)
	for y: float in [0.5, 0.5 + size.y / 2.0, 0.5 + size.y]:
		batch.box(iron, Vector3(size.x + 0.1, 0.1, 0.08), at * Transform3D(Basis.IDENTITY, Vector3(0.0, y, size.z / 2.0 + 0.03)), false)
	batch.box(MegablockKit.concrete(), Vector3(size.x - 0.3, 0.5, size.z - 0.3), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.25, 0.0)))


## The weld: plate, doors, bunk frames and boiler ends, laid on till there
## wasn't a gap left, from x `from` to `to` and `tall` high. `hot` still has
## a line of orange in it somewhere.
static func weld(batch: MeshBatch, at: Transform3D, from: float, to: float, tall: float, rng_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var sheets: Array[Material] = [GrimeMaterials.rusted_metal(), FloorGrime.iron(Color(0.4, 0.37, 0.34)), MegablockKit.metal_panel(Color(0.3, 0.34, 0.32)), FloorGrime.iron(Color(0.28, 0.27, 0.28)), GrimeMaterials.floor_plate()]
	var wide := to - from
	var middle := (from + to) / 2.0
	batch.box(sheets[1], Vector3(wide, tall, 0.12), at * Transform3D(Basis.IDENTITY, Vector3(middle, tall / 2.0, 0.0)))
	for face: float in [-1.0, 1.0]:
		for k in int(wide * tall * 1.1):
			var size := Vector3(rng.randf_range(0.6, 1.5), rng.randf_range(0.5, 1.9), 0.035)
			size.x = minf(size.x, wide)
			size.y = minf(size.y, tall)
			var spot := Vector3(rng.randf_range(from + size.x / 2.0, to - size.x / 2.0), rng.randf_range(size.y / 2.0, tall - size.y / 2.0), face * (0.08 + 0.012 * (k % 9)))
			batch.box(sheets[rng.randi() % sheets.size()], size, at * Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.05, 0.05)), spot), false)
			# The bead round it, laid on thick.
			for s: float in [-1.0, 1.0]:
				batch.box(MegablockKit.flat(Color(0.2, 0.18, 0.17), 0.4, 0.75), Vector3(0.035, size.y, 0.03), at * Transform3D(Basis.IDENTITY, spot + Vector3(s * size.x / 2.0, 0.0, face * 0.02)), false)
		# Girders across the lot.
		for y: float in [0.5, 1.5, 2.6]:
			if y < tall:
				batch.box(FurnitureKit.black_iron(), Vector3(wide, 0.16, 0.1), at * Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.03, 0.03)), Vector3(middle, y, face * 0.22)), false)


## A desk of dials and levers.
static func console(batch: MeshBatch, at: Transform3D, wide: float, lit: bool) -> void:
	var steel := FloorGrime.iron(Color(0.36, 0.38, 0.35))
	batch.box(steel, Vector3(wide, 0.85, 0.7), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.42, 0.0)))
	batch.box(steel, Vector3(wide, 0.06, 0.75), at * Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0.0, 0.98, -0.02)), false)
	batch.box(steel, Vector3(wide, 0.9, 0.14), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.4, -0.3)), false)
	for k in int(wide / 0.32):
		var x := -wide / 2.0 + 0.2 + k * 0.32
		batch.cylinder(MegablockKit.glow(Color(0.9, 0.78, 0.5), 0.6) if lit else MegablockKit.flat(Color(0.28, 0.26, 0.22)), 0.11, 0.05, at * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x, 1.5, -0.22)), true, false, 14)
		batch.rod(FurnitureKit.black_iron(), 0.015, at * Vector3(x, 1.0, 0.1), at * Vector3(x, 1.24, 0.16 + 0.08 * (k % 3)))
		batch.box(FurnitureKit.paint([Color(0.5, 0.1, 0.07), Color(0.12, 0.12, 0.12), Color(0.5, 0.4, 0.1)][k % 3]), Vector3(0.05, 0.07, 0.05), at * Transform3D(Basis.IDENTITY, Vector3(x, 1.26, 0.165 + 0.08 * (k % 3))), false)


## A wall telephone.
static func telephone(batch: MeshBatch, at: Transform3D) -> void:
	var black := MegablockKit.flat(Color(0.035, 0.035, 0.04), 0.25, 0.1)
	batch.bevel_box(black, Vector3(0.24, 0.34, 0.12), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.45, 0.06)), 0.02, false)
	batch.cylinder(MegablockKit.flat(Color(0.6, 0.57, 0.48), 0.5), 0.08, 0.02, at * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, 1.4, 0.125)), true, false, 16)
	batch.bevel_box(black, Vector3(0.27, 0.05, 0.06), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.63, 0.13)), 0.015, false)
	for x: float in [-0.11, 0.11]:
		batch.bevel_box(black, Vector3(0.07, 0.08, 0.08), at * Transform3D(Basis.IDENTITY, Vector3(x, 1.6, 0.13)), 0.015, false)
	batch.rod(black, 0.008, at * Vector3(-0.1, 1.3, 0.06), at * Vector3(-0.06, 1.05, 0.05))


## Somebody asleep under a blanket, head and all.
static func sleeper(batch: MeshBatch, at: Transform3D, blanket: Color) -> void:
	# [how far down the bed, half as wide, how high]: head, shoulders, hips, knees, feet.
	var shape: Array = [[-0.98, 0.1, 0.0], [-0.8, 0.13, 0.2], [-0.62, 0.16, 0.15], [-0.45, 0.29, 0.25], [-0.1, 0.24, 0.2], [0.15, 0.25, 0.21], [0.5, 0.19, 0.18], [0.75, 0.13, 0.13], [0.9, 0.13, 0.2], [1.0, 0.1, 0.0]]
	var rows: Array[PackedVector3Array] = []
	for n in 27:
		var z := lerpf(-0.98, 1.0, n / 26.0)
		var k := 0
		while k < shape.size() - 2 and z > float(shape[k + 1][0]):
			k += 1
		var t := smoothstep(float(shape[k][0]), float(shape[k + 1][0]), z)
		var wide := lerpf(shape[k][1], shape[k + 1][1], t)
		var tall := lerpf(shape[k][2], shape[k + 1][2], t)
		var row := PackedVector3Array()
		for m in 17:
			var x := lerpf(-0.47, 0.47, m / 16.0)
			# Falls away in a slope either side, as a sheet does, in folds.
			var over := exp(-pow(absf(x) / (wide * 1.25), 3.0))
			var fold := 0.008 * sin(x * 31.0 + z * 9.0) + 0.006 * sin(z * 23.0 - x * 12.0)
			row.append(Vector3(x, 0.055 + tall * over + fold, z))
		rows.append(row)
	batch.skin(FurnitureKit.cloth(blanket), rows, at)


## The Boyz' respirator, off anybody's face: about as big as a head, looking
## along +Z, its middle at the origin.
static func mask_model() -> Node3D:
	var root := Node3D.new()
	root.name = "Respirator"
	var batch := MeshBatch.new()
	var rubber := MegablockKit.flat(Color(0.05, 0.052, 0.046), 0.55)
	var steel := FurnitureKit.bright_metal()
	var face := SphereMesh.new()
	face.radius = 0.5
	face.height = 1.0
	face.radial_segments = 28
	face.rings = 16
	var shell := MeshInstance3D.new()
	shell.name = "Shell"
	shell.mesh = face
	shell.material_override = rubber
	shell.scale = Vector3(0.23, 0.31, 0.2)
	root.add_child(shell)
	for s: float in [-1.0, 1.0]:
		var eye := Transform3D(Basis(Vector3.UP, s * 0.35) * Basis(Vector3.RIGHT, PI / 2.0), Vector3(s * 0.053, 0.045, 0.082))
		batch.cylinder(steel, 0.04, 0.02, eye, true, false, 20)
		batch.cylinder(MegablockKit.flat(Color(0.12, 0.16, 0.1), 0.06, 0.4), 0.033, 0.024, eye, true, false, 20)
		batch.rod(rubber, 0.008, Vector3(s * 0.1, 0.06, 0.0), Vector3(s * 0.07, 0.1, -0.12))
		batch.rod(rubber, 0.008, Vector3(s * 0.1, -0.05, 0.0), Vector3(s * 0.07, -0.02, -0.12))
	var can := Transform3D(Basis(Vector3.RIGHT, PI / 2.0 + 0.45), Vector3(0.0, -0.1, 0.11))
	_can(batch, can)
	batch.build(root, "Mesh", false)
	return root


static func filter_model() -> Node3D:
	var root := Node3D.new()
	root.name = "Filter"
	var batch := MeshBatch.new()
	_can(batch, Transform3D(Basis.from_scale(Vector3.ONE * 1.5), Vector3(0.0, 0.06, 0.0)))
	batch.build(root, "Mesh", false)
	return root


## A charcoal filter, standing on its thread.
static func _can(batch: MeshBatch, at: Transform3D) -> void:
	var tin := FurnitureKit.paint(Color(0.36, 0.4, 0.24))
	batch.cylinder(tin, 0.048, 0.07, at, true, false, 20)
	batch.cylinder(FurnitureKit.bright_metal(), 0.05, 0.008, at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.034, 0.0)), true, false, 20)
	batch.cylinder(FurnitureKit.bright_metal(), 0.05, 0.008, at * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.034, 0.0)), true, false, 20)
	batch.cylinder(MegablockKit.flat(Color(0.03, 0.03, 0.03)), 0.036, 0.004, at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.039, 0.0)), true, false, 20)
	batch.cylinder(FurnitureKit.paint(Color(0.6, 0.42, 0.08)), 0.0485, 0.012, at, true, false, 20)
