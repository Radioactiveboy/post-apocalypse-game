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


## A fire-tube boiler in its brick setting. `lit` has a fire in it; otherwise
## its plates are off, and you can see where the rest of Jakob went.
static func boiler(batch: MeshBatch, at: Transform3D, lit: bool) -> void:
	var iron := FurnitureKit.black_iron()
	var steel := FurnitureKit.bright_metal()
	var shell := FloorGrime.iron(Color(0.5, 0.42, 0.36) if lit else Color(0.3, 0.29, 0.29))
	var r := BOILER_RADIUS
	var y := r + 0.5
	var long := BOILER_LONG
	var face := long / 2.0
	var along := func(z: float) -> Transform3D: return at * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, y, z))
	var place := func(x: float, up: float, z: float) -> Transform3D: return at * Transform3D(Basis.IDENTITY, Vector3(x, up, z))
	if lit:
		batch.cylinder(shell, r, long, along.call(0.0), true, false, 36)
	else:
		# What's left: the back half, the tubes, and the plate they run to.
		batch.cylinder(shell, r, long * 0.42, along.call(-long * 0.29), true, false, 36)
		for k in 31:
			var a := k * 2.4
			var away := 0.235 * sqrt(float(k))
			batch.rod(FloorGrime.iron(Color(0.42, 0.34, 0.29)), 0.055, at * Vector3(cos(a) * away, y + sin(a) * away, -0.6), at * Vector3(cos(a) * away, y + sin(a) * away, face - 0.3 - 0.25 * (k % 3)), true)
	var hoops := 6 if lit else 3
	for k in hoops:
		FoundryKit.hoop(batch, iron, r + 0.03, 0.05, along.call(-face + 0.1 + k * (long - 0.2) / 5.0), 36)
	batch.add_solid(Vector3(r * 2.0, r * 2.0 + 0.5, long), at * Transform3D(Basis.IDENTITY, Vector3(0.0, r + 0.25, 0.0)))
	# It sits down in a brick trough, with a stone kerb round it.
	var brick := PlantFittings.brick()
	for s: float in [-1.0, 1.0]:
		batch.box(brick, Vector3(0.42, 1.35, long - 0.2), place.call(s * (r - 0.02), 0.675, 0.0), false)
		batch.box(MegablockKit.concrete(), Vector3(0.5, 0.1, long - 0.14), place.call(s * (r - 0.02), 1.4, 0.0), false)
		for z: float in [-2.1, 0.0, 2.1]:
			batch.box(brick, Vector3(0.16, 1.35, 0.44), place.call(s * (r + 0.24), 0.675, z), false)
	batch.box(brick, Vector3(r * 2.0 - 0.1, 1.0, 0.3), place.call(0.0, 0.5, -face + 0.3), false)
	batch.box(brick, Vector3(r * 2.0 - 0.1, 0.62, 0.3), place.call(0.0, 0.31, face - 0.3), false)
	# The steam drum along the top, its valves, and a wheel you'd burn yourself on.
	batch.cylinder(shell, 0.36, 2.3, at * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, y + r + 0.42, -1.5)), true, false, 24)
	for z: float in [-2.3, -0.7]:
		batch.cylinder(shell, 0.17, 0.5, place.call(0.0, y + r + 0.08, z), false, false, 16)
	for s: float in [-1.0, 1.0]:
		batch.rod(steel, 0.05, at * Vector3(s * 0.16, y + r + 0.7, -1.3), at * Vector3(s * 0.16, y + r + 1.0, -1.3), true)
		FoundryKit.hoop(batch, FurnitureKit.paint(Color(0.5, 0.1, 0.07)), 0.12, 0.014, place.call(s * 0.16, y + r + 1.02, -1.3), 16)
	# Up and out.
	batch.cylinder(shell, 0.42, 2.4, place.call(0.0, y + r + 0.9, -long * 0.42), false, false, 24)
	FoundryKit.hoop(batch, iron, 0.44, 0.05, place.call(0.0, y + r + 0.25, -long * 0.42), 24)
	if not lit:
		# Somebody's chalked where the next bit comes off.
		for k in 16:
			var a := k * TAU / 16.0
			batch.box(FloorGrime.soft(), Vector3(0.012, 0.16, 0.01), at * Transform3D(Basis(Vector3.BACK, a + PI / 2.0), Vector3(cos(a) * (r + 0.004), y + sin(a) * (r + 0.004), -0.72)), false, Color(0.7, 0.68, 0.6))
		return
	# The front: a riveted plate, two furnace mouths, and the clocks over them.
	batch.cylinder(iron, r + 0.08, 0.14, along.call(face + 0.05), true, false, 36)
	for k in 28:
		var a := k * TAU / 28.0
		batch.cylinder(steel, 0.028, 0.03, at * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(cos(a) * (r - 0.03), y + sin(a) * (r - 0.03), face + 0.13)), true, false, 6)
	for s: float in [-1.0, 1.0]:
		var mouth := Vector3(s * 0.62, y - 0.42, face + 0.12)
		batch.cylinder(FloorGrime.iron(Color(0.34, 0.28, 0.25)), 0.47, 0.1, at * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), mouth), true, false, 28)
		FoundryKit.hoop(batch, iron, 0.46, 0.035, at * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), mouth + Vector3(0.0, 0.0, 0.05)), 28)
		batch.box(MegablockKit.glow(Color(1.0, 0.42, 0.1), 3.2), Vector3(0.52, 0.26, 0.03), at * Transform3D(Basis.IDENTITY, mouth + Vector3(0.0, 0.04, 0.05)), false)
		for n in 7:
			batch.box(iron, Vector3(0.03, 0.3, 0.05), at * Transform3D(Basis.IDENTITY, mouth + Vector3(-0.24 + n * 0.08, 0.04, 0.065)), false)
		batch.box(iron, Vector3(0.62, 0.05, 0.1), at * Transform3D(Basis.IDENTITY, mouth + Vector3(0.0, 0.2, 0.08)), false)
		batch.box(iron, Vector3(0.62, 0.05, 0.14), at * Transform3D(Basis.IDENTITY, mouth + Vector3(0.0, -0.12, 0.1)), false)
		batch.rod(steel, 0.018, at * (mouth + Vector3(s * 0.34, -0.1, 0.1)), at * (mouth + Vector3(s * 0.34, 0.16, 0.12)), true)
		# A glass either side, half full.
		var glass := Vector3(s * 1.12, y + 0.42, face + 0.19)
		batch.rod(BoozerKit.clear_glass(), 0.03, at * (glass - Vector3.UP * 0.26), at * (glass + Vector3.UP * 0.26))
		batch.rod(MegablockKit.flat(Color(0.2, 0.34, 0.4), 0.1), 0.018, at * (glass - Vector3.UP * 0.26), at * (glass + Vector3.UP * 0.05))
		for e: float in [-0.28, 0.28]:
			batch.box(steel, Vector3(0.08, 0.07, 0.14), at * Transform3D(Basis.IDENTITY, glass + Vector3(0.0, e, -0.04)), false)
	for x: float in [-0.5, 0.0, 0.5]:
		dial(batch, at * Transform3D(Basis.IDENTITY, Vector3(x, y + (0.72 if x == 0.0 else 0.58), face + 0.12)), 0.2 if x == 0.0 else 0.16, 0.8, true)
	batch.box(BoozerKit.brass(), Vector3(0.66, 0.16, 0.02), at * Transform3D(Basis.IDENTITY, Vector3(0.0, y + 1.12, face + 0.13)), false)


## A clock face on a pipe or a plate: its back against `at`, `tilt` where the
## needle's got to.
static func dial(batch: MeshBatch, at: Transform3D, radius: float, tilt: float, lit := false) -> void:
	var flat := Basis(Vector3.RIGHT, PI / 2.0)
	batch.cylinder(FurnitureKit.bright_metal(), radius, 0.06, at * Transform3D(flat, Vector3(0.0, 0.0, 0.03)), true, false, 20)
	batch.cylinder(MegablockKit.glow(Color(0.9, 0.78, 0.5), 0.5) if lit else MegablockKit.flat(Color(0.5, 0.47, 0.38), 0.5), radius * 0.86, 0.004, at * Transform3D(flat, Vector3(0.0, 0.0, 0.062)), true, false, 20)
	var black := MegablockKit.flat(Color(0.05, 0.04, 0.04))
	for k in 9:
		var a := lerpf(-2.2, 2.2, k / 8.0)
		batch.box(black, Vector3(radius * 0.05, radius * 0.16, 0.002), at * Transform3D(Basis(Vector3.BACK, a), Vector3(-sin(a) * radius * 0.7, cos(a) * radius * 0.7, 0.066)), false)
	batch.box(FurnitureKit.paint(Color(0.55, 0.1, 0.06)), Vector3(radius * 0.07, radius * 0.72, 0.003), at * Transform3D(Basis(Vector3.BACK, tilt), Vector3(-sin(tilt) * radius * 0.28, cos(tilt) * radius * 0.28, 0.069)), false)
	batch.cylinder(black, radius * 0.1, 0.01, at * Transform3D(flat, Vector3(0.0, 0.0, 0.07)), true, false, 8)


## A bank of `count` switchgear cubicles, each with a handle, a meter and its
## lamps. The lamps are dead: PlantLamp does what comes on.
static func switchgear(batch: MeshBatch, at: Transform3D, count: int, rng_seed := 0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var steel := PlantFittings.enamel(Color(0.22, 0.28, 0.25), 0.2, 0.55)
	var door := PlantFittings.enamel(Color(0.26, 0.32, 0.285), 0.2, 0.5)
	var iron := FurnitureKit.black_iron()
	var tall := 2.1
	var place := func(x: float, y: float, z: float) -> Transform3D: return at * Transform3D(Basis.IDENTITY, Vector3(x, y, z))
	batch.box(iron, Vector3(count - 0.06, 0.1, 0.62), place.call(0.0, 0.05, -0.02), false)
	batch.bevel_box(steel, Vector3(count - 0.02, tall - 0.1, 0.7), place.call(0.0, 0.1 + (tall - 0.1) / 2.0, 0.0), 0.02, false)
	# Trunking along the top, and the cables that go up out of it.
	batch.bevel_box(steel, Vector3(count - 0.1, 0.2, 0.42), place.call(0.0, tall + 0.1, -0.06), 0.015, false)
	for k in count:
		var x := (k - (count - 1) / 2.0) * 1.0
		var open := rng.randf() < 0.2
		# The meter compartment over, the breaker under.
		batch.bevel_box(door, Vector3(0.9, 0.5, 0.025), place.call(x, 1.77, 0.36), 0.008, false)
		dial(batch, at * Transform3D(Basis.IDENTITY, Vector3(x - 0.22, 1.82, 0.372)), 0.11, 2.1)
		for n in 3:
			batch.cylinder(MegablockKit.flat([Color(0.22, 0.04, 0.03), Color(0.2, 0.15, 0.03), Color(0.04, 0.14, 0.06)][n], 0.2), 0.028, 0.03, at * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x + 0.08 + n * 0.11, 1.86, 0.38)), true, false, 10)
		batch.box(MegablockKit.flat(Color(0.5, 0.48, 0.42)), Vector3(0.28, 0.06, 0.004), place.call(x + 0.18, 1.7, 0.375), false)
		if open:
			batch.box(PlantFittings.dark(), Vector3(0.84, 1.3, 0.02), place.call(x, 0.82, 0.346), false)
			for y: float in [0.5, 0.85, 1.2]:
				batch.box(BoozerKit.brass(), Vector3(0.66, 0.05, 0.02), place.call(x, y, 0.362), false)
				for n in 3:
					batch.cylinder(MegablockKit.flat(Color(0.42, 0.4, 0.34), 0.25), 0.04, 0.05, at * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x - 0.24 + n * 0.24, y, 0.375)), true, false, 10)
			for n in 7:
				var from := at * Vector3(x - 0.3 + n * 0.1, 1.42, 0.37)
				batch.rod(FurnitureKit.cloth([Color(0.3, 0.06, 0.05), Color(0.08, 0.08, 0.1), Color(0.3, 0.26, 0.08)][n % 3]), 0.012, from, from + at.basis * Vector3(rng.randf_range(-0.06, 0.06), -rng.randf_range(0.5, 1.1), rng.randf_range(0.02, 0.1)))
			# Its door, swung right back against the next one along.
			batch.bevel_box(door, Vector3(0.03, 1.3, 0.86), place.call(x - 0.45, 0.82, 0.78), 0.008, false)
			continue
		batch.bevel_box(door, Vector3(0.9, 1.34, 0.025), place.call(x, 0.82, 0.36), 0.008, false)
		batch.bevel_box(iron, Vector3(0.17, 0.3, 0.03), place.call(x + 0.26, 1.0, 0.385), 0.008, false)
		batch.bevel_box(iron, Vector3(0.045, 0.3, 0.05), at * Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.6, 0.6)), Vector3(x + 0.26, 1.0, 0.43)), 0.012, false)
		for n in 6:
			batch.box(PlantFittings.dark(), Vector3(0.4, 0.014, 0.004), place.call(x - 0.12, 0.3 + n * 0.04, 0.3745), false)
		batch.box(FurnitureKit.paint(Color(0.62, 0.46, 0.06)), Vector3(0.13, 0.13, 0.003), at * Transform3D(Basis(Vector3.BACK, PI / 4.0), Vector3(x - 0.2, 1.1, 0.375)), false)
		for y: float in [0.35, 1.28]:
			batch.cylinder(iron, 0.014, 0.1, place.call(x - 0.44, y, 0.378), true, false, 6)
	batch.add_solid(Vector3(count, tall + 0.2, 0.76), at * Transform3D(Basis.IDENTITY, Vector3(0.0, tall / 2.0 + 0.1, 0.0)))


## The big breaker one of those banks feeds: as wide as a door, red, with a
## handle as long as your arm. Its back to the wall, and its cables up to
## `roof`.
static func breaker(batch: MeshBatch, at: Transform3D, roof: float) -> void:
	var red := PlantFittings.enamel(Color(0.3, 0.07, 0.05), 0.2, 0.45)
	var iron := FurnitureKit.black_iron()
	var steel := FurnitureKit.bright_metal()
	var place := func(x: float, y: float, z: float) -> Transform3D: return at * Transform3D(Basis.IDENTITY, Vector3(x, y, z))
	batch.box(iron, Vector3(1.46, 0.12, 0.56), place.call(0.0, 0.06, -0.4), false)
	batch.bevel_box(red, Vector3(1.5, 2.3, 0.6), place.call(0.0, 1.27, -0.4), 0.03)
	batch.bevel_box(red, Vector3(1.34, 1.5, 0.03), place.call(0.0, 0.95, -0.09), 0.01, false)
	batch.bevel_box(red, Vector3(1.34, 0.5, 0.03), place.call(0.0, 2.02, -0.09), 0.01, false)
	for x: float in [-0.42, 0.0, 0.42]:
		dial(batch, at * Transform3D(Basis.IDENTITY, Vector3(x, 2.04, -0.075)), 0.15, 2.1)
	batch.box(MegablockKit.hazard_stripes(), Vector3(1.34, 0.1, 0.008), place.call(0.0, 1.73, -0.084), false)
	# The handle's slot, its two ends, and the handle.
	batch.bevel_box(iron, Vector3(0.26, 1.16, 0.05), place.call(0.3, 1.0, -0.06), 0.012, false)
	batch.box(PlantFittings.dark(), Vector3(0.06, 1.0, 0.006), place.call(0.3, 1.0, -0.033), false)
	batch.rod(steel, 0.022, at * Vector3(0.3, 0.72, -0.05), at * Vector3(0.3, 0.6, 0.2), true)
	batch.rod(FurnitureKit.paint(Color(0.08, 0.08, 0.08)), 0.034, at * Vector3(0.12, 0.6, 0.2), at * Vector3(0.48, 0.6, 0.2), true)
	batch.box(MegablockKit.flat(Color(0.56, 0.54, 0.46)), Vector3(0.44, 0.3, 0.004), place.call(-0.34, 1.3, -0.073), false)
	for n in 4:
		batch.box(MegablockKit.flat(Color(0.1, 0.1, 0.1)), Vector3(0.36 - 0.07 * (n % 2), 0.02, 0.002), place.call(-0.34, 1.39 - n * 0.06, -0.07), false)
	for n in 8:
		batch.box(PlantFittings.dark(), Vector3(0.5, 0.016, 0.004), place.call(-0.34, 0.34 + n * 0.045, -0.074), false)
	for x: float in [-0.5, -0.3, -0.1, 0.1]:
		batch.rod(PlantFittings.zinc(), 0.045, at * Vector3(x, 2.4, -0.55), at * Vector3(x, roof, -0.55))


## The housing the big fan turns in: a square casing with a round throat
## through it, caged at the front, and the motor that drives it standing
## alongside with a belt up to the hub. The blades are fan_rotor().
static func fan_housing(batch: MeshBatch, at: Transform3D) -> void:
	var steel := PlantFittings.enamel(Color(0.28, 0.33, 0.33), 0.3, 0.5)
	var bare := FloorGrime.iron(Color(0.4, 0.39, 0.38))
	var iron := FurnitureKit.black_iron()
	var r := FAN_RADIUS
	var half := r + 0.55
	var deep := 0.9
	var middle := Vector3(0.0, r + 0.6, 0.0)
	var upright := Basis(Vector3.RIGHT, PI / 2.0)
	# Front and back plates, from the round out to the square, and the throat.
	var hole := PackedVector3Array()
	var edge := PackedVector3Array()
	for k in 65:
		var a := -TAU * k / 64.0
		var way := Vector3(cos(a), sin(a), 0.0)
		hole.append(way * r)
		edge.append(way * half / maxf(absf(way.x), absf(way.y)))
	for s: float in [-1.0, 1.0]:
		var out := Vector3(0.0, 0.0, s * deep / 2.0)
		var inner := PackedVector3Array()
		var outer := PackedVector3Array()
		for k in 65:
			inner.append(hole[k] + out)
			outer.append(edge[k] + out)
		var plate: Array[PackedVector3Array] = [outer, inner]
		if s > 0.0:
			plate.reverse()
		batch.skin(steel, plate, at * Transform3D(Basis.IDENTITY, middle))
	var back := PackedVector3Array()
	var front := PackedVector3Array()
	for k in 65:
		back.append(hole[k] - Vector3(0.0, 0.0, deep / 2.0))
		front.append(hole[k] + Vector3(0.0, 0.0, deep / 2.0))
	var throat: Array[PackedVector3Array] = [front, back]
	batch.skin(bare, throat, at * Transform3D(Basis.IDENTITY, middle))
	for s: float in [-1.0, 1.0]:
		batch.box(steel, Vector3(0.05, half * 2.0, deep), at * Transform3D(Basis.IDENTITY, middle + Vector3(s * (half - 0.025), 0.0, 0.0)), false)
		batch.box(steel, Vector3(half * 2.0, 0.05, deep), at * Transform3D(Basis.IDENTITY, middle + Vector3(0.0, s * (half - 0.025), 0.0)), false)
		# Angle iron down the edges, bolted.
		for e: float in [-1.0, 1.0]:
			batch.box(bare, Vector3(0.12, half * 2.0 + 0.04, 0.02), at * Transform3D(Basis.IDENTITY, middle + Vector3(s * (half - 0.05), 0.0, e * (deep / 2.0 + 0.01))), false)
			batch.box(bare, Vector3(half * 2.0 + 0.04, 0.12, 0.02), at * Transform3D(Basis.IDENTITY, middle + Vector3(0.0, s * (half - 0.05), e * (deep / 2.0 + 0.012))), false)
		for k in 12:
			var d := lerpf(-half + 0.2, half - 0.2, k / 11.0)
			batch.box(iron, Vector3(0.04, 0.04, 0.02), at * Transform3D(Basis.IDENTITY, middle + Vector3(s * (half - 0.05), d, deep / 2.0 + 0.03)), false)
			batch.box(iron, Vector3(0.04, 0.04, 0.02), at * Transform3D(Basis.IDENTITY, middle + Vector3(d, s * (half - 0.05), deep / 2.0 + 0.032)), false)
		batch.box(MegablockKit.concrete(), Vector3(0.7, 0.05, deep + 0.1), at * Transform3D(Basis.IDENTITY, Vector3(s * (half - 0.4), 0.025, 0.0)), false)
	FoundryKit.hoop(batch, iron, r + 0.03, 0.07, at * Transform3D(upright, middle + Vector3(0.0, 0.0, deep / 2.0 + 0.01)), 48)
	# A cage over the front.
	var cage := deep / 2.0 + 0.17
	for k in 6:
		FoundryKit.hoop(batch, iron, 0.5 + k * 0.4, 0.013, at * Transform3D(upright, middle + Vector3(0.0, 0.0, cage)), 40)
	for k in 12:
		var a := (k + 0.5) * TAU / 12.0
		var way := Vector3(cos(a), sin(a), 0.0)
		batch.rod(iron, 0.018, at * (middle + way * 0.45 + Vector3(0.0, 0.0, cage)), at * (middle + way * (r - 0.05) + Vector3(0.0, 0.0, cage)))
		batch.rod(iron, 0.018, at * (middle + way * (r - 0.05) + Vector3(0.0, 0.0, cage)), at * (middle + way * (r + 0.02) + Vector3(0.0, 0.0, deep / 2.0)))
	batch.add_solid(Vector3(half * 2.0, half * 2.0, 1.2), at * Transform3D(Basis.IDENTITY, middle))
	# Its bearing, held across the throat on two girders, and the shaft out to
	# the pulley.
	for s: float in [-1.0, 1.0]:
		batch.box(bare, Vector3(0.14, r * 2.0 - 0.1, 0.1), at * Transform3D(Basis.IDENTITY, middle + Vector3(s * 0.3, 0.0, cage + 0.09)), false)
	batch.bevel_box(bare, Vector3(0.8, 0.5, 0.16), at * Transform3D(Basis.IDENTITY, middle + Vector3(0.0, 0.0, cage + 0.12)), 0.03, false)
	batch.rod(FurnitureKit.bright_metal(), 0.07, at * (middle + Vector3(0.0, 0.0, 0.3)), at * (middle + Vector3(0.0, 0.0, cage + 0.44)), true)
	_drive(batch, at, middle + Vector3(0.0, 0.0, cage + 0.33))


## The fan's motor on its plinth, and the belt from it to `hub`.
static func _drive(batch: MeshBatch, at: Transform3D, hub: Vector3) -> void:
	var paint := PlantFittings.enamel(Color(0.1, 0.22, 0.25), 0.2, 0.45)
	var iron := FurnitureKit.black_iron()
	var upright := Basis(Vector3.RIGHT, PI / 2.0)
	var shaft := Vector3(2.25, 0.85, hub.z)
	batch.box(MegablockKit.concrete(), Vector3(1.1, 0.4, 1.3), at * Transform3D(Basis.IDENTITY, Vector3(shaft.x, 0.2, shaft.z + 0.75)))
	var body := Vector3(shaft.x, shaft.y, shaft.z + 0.72)
	batch.cylinder(paint, 0.33, 0.8, at * Transform3D(upright, body), true, false, 28)
	for k in 20:
		var a := k * TAU / 20.0
		batch.box(paint, Vector3(0.05, 0.018, 0.7), at * Transform3D(Basis(Vector3.BACK, a), body + Vector3(cos(a) * 0.345, sin(a) * 0.345, 0.0)), false)
	batch.cylinder(iron, 0.3, 0.14, at * Transform3D(upright, body + Vector3(0.0, 0.0, 0.46)), true, false, 24)
	batch.bevel_box(paint, Vector3(0.26, 0.2, 0.3), at * Transform3D(Basis.IDENTITY, body + Vector3(0.0, 0.42, 0.0)), 0.02, false)
	for s: float in [-1.0, 1.0]:
		batch.box(iron, Vector3(0.16, 0.16, 0.6), at * Transform3D(Basis.IDENTITY, body + Vector3(s * 0.28, -0.37, 0.0)), false)
	batch.add_solid(Vector3(0.9, 0.9, 1.1), at * Transform3D(Basis.IDENTITY, body))
	batch.rod(FurnitureKit.bright_metal(), 0.04, at * (shaft - Vector3(0.0, 0.0, 0.08)), at * (shaft + Vector3(0.0, 0.0, 0.4)), true)
	var big := 0.48
	var small := 0.2
	batch.cylinder(iron, small, 0.22, at * Transform3D(upright, shaft), true, false, 24)
	batch.cylinder(iron, big, 0.2, at * Transform3D(upright, hub), true, false, 32)
	FoundryKit.hoop(batch, FloorGrime.iron(Color(0.5, 0.47, 0.44)), big, 0.03, at * Transform3D(upright, hub + Vector3(0.0, 0.0, 0.1)), 32)
	for k in 5:
		var a := k * TAU / 5.0
		batch.cylinder(PlantFittings.dark(), 0.09, 0.004, at * Transform3D(upright, hub + Vector3(cos(a) * 0.27, sin(a) * 0.27, 0.101)), true, false, 14)
	# The belt: round the outside of both, in three ropes.
	var way := Vector2(shaft.x - hub.x, shaft.y - hub.y)
	var lean := way.angle()
	var open := acos((big - small) / way.length())
	var loop := PackedVector3Array()
	for k in 19:
		var a := lean + open + (TAU - 2.0 * open) * k / 18.0
		loop.append(Vector3(hub.x + cos(a) * (big + 0.012), hub.y + sin(a) * (big + 0.012), hub.z))
	for k in 13:
		var a := lean - open + 2.0 * open * k / 12.0
		loop.append(Vector3(shaft.x + cos(a) * (small + 0.012), shaft.y + sin(a) * (small + 0.012), hub.z))
	loop.append(loop[0])
	for z: float in [-0.06, 0.0, 0.06]:
		for k in loop.size() - 1:
			batch.rod(MegablockKit.flat(Color(0.035, 0.033, 0.03), 0.7), 0.022, at * (loop[k] + Vector3(0.0, 0.0, z)), at * (loop[k + 1] + Vector3(0.0, 0.0, z)), true)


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


## Square ducting from `a` to `b`, flanged every metre and a half, each length
## creased across so it doesn't drum.
static func duct(batch: MeshBatch, a: Vector3, b: Vector3, wide := 0.9, tall := 0.7) -> void:
	var skin := PlantFittings.zinc()
	var flange := FloorGrime.iron(Color(0.42, 0.4, 0.38))
	var along := b - a
	var length := along.length()
	var turn := Basis(Vector3.UP, atan2(along.x, along.z))
	if absf(along.normalized().y) > 0.9:
		turn = Basis(Vector3.RIGHT, PI / 2.0)
	batch.box(skin, Vector3(wide, tall, length), Transform3D(turn, (a + b) / 2.0), false)
	var pieces := maxi(roundi(length / 1.5), 1)
	for k in pieces + 1:
		batch.box(flange, Vector3(wide + 0.08, tall + 0.08, 0.05), Transform3D(turn, a.lerp(b, float(k) / pieces)), false)
	for k in pieces:
		var mid := Transform3D(turn, a.lerp(b, (k + 0.5) / pieces))
		var long := length / pieces - 0.1
		for s: float in [-1.0, 1.0]:
			batch.box(skin, Vector3(0.012, tall * 0.9, 0.03), mid * Transform3D(Basis(Vector3.RIGHT, s * atan2(long * 0.8, tall)), Vector3(wide / 2.0, 0.0, 0.0)), false)
			batch.box(skin, Vector3(0.012, tall * 0.9, 0.03), mid * Transform3D(Basis(Vector3.RIGHT, s * atan2(long * 0.8, tall)), Vector3(-wide / 2.0, 0.0, 0.0)), false)


## A casing for cleaning air in: doors with wheels on, a gauge, and louvres
## along the bottom. 3.4 across and up, 1.8 back.
static func air_box(batch: MeshBatch, at: Transform3D) -> void:
	var steel := PlantFittings.enamel(Color(0.28, 0.33, 0.33), 0.3, 0.5)
	var iron := FurnitureKit.black_iron()
	var size := Vector3(3.4, 3.1, 1.8)
	var face := size.z / 2.0
	var place := func(x: float, y: float, z: float) -> Transform3D: return at * Transform3D(Basis.IDENTITY, Vector3(x, y, z))
	batch.box(MegablockKit.concrete(), Vector3(size.x + 0.2, 0.15, size.z + 0.1), place.call(0.0, 0.075, 0.0), false)
	batch.bevel_box(steel, size, place.call(0.0, 0.15 + size.y / 2.0, 0.0), 0.03)
	for x: float in [-1.68, 0.0, 1.68]:
		batch.box(iron, Vector3(0.07, size.y, 0.03), place.call(x, 0.15 + size.y / 2.0, face + 0.015), false)
	for s: float in [-1.0, 1.0]:
		batch.bevel_box(steel, Vector3(1.1, 1.8, 0.07), place.call(s * 0.84, 1.95, face + 0.035), 0.02, false)
		FoundryKit.hoop(batch, FurnitureKit.bright_metal(), 0.15, 0.014, at * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(s * 0.84 + 0.25, 1.95, face + 0.14)), 18)
		batch.rod(FurnitureKit.bright_metal(), 0.02, at * Vector3(s * 0.84 + 0.25, 1.95, face + 0.05), at * Vector3(s * 0.84 + 0.25, 1.95, face + 0.15), true)
		for y: float in [1.35, 2.55]:
			batch.box(iron, Vector3(0.16, 0.06, 0.03), place.call(s * 0.84 - 0.5, y, face + 0.08), false)
		batch.box(PlantFittings.dark(), Vector3(1.2, 0.55, 0.01), place.call(s * 0.84, 0.55, face + 0.006), false)
		for n in 7:
			batch.box(steel, Vector3(1.2, 0.07, 0.012), at * Transform3D(Basis(Vector3.RIGHT, -0.7), Vector3(s * 0.84, 0.32 + n * 0.08, face + 0.025)), false)
	dial(batch, at * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.5, face + 0.03)), 0.13, 2.1)


## A water pump on a plinth, with its motor and its wheel.
static func pump(batch: MeshBatch, at: Transform3D) -> void:
	var paint := PlantFittings.enamel(Color(0.1, 0.2, 0.24), 0.2, 0.4)
	var iron := FurnitureKit.black_iron()
	var steel := FurnitureKit.bright_metal()
	var pipe := FloorGrime.iron(Color(0.5, 0.45, 0.42))
	var upright := Basis(Vector3.RIGHT, PI / 2.0)
	batch.box(MegablockKit.concrete(), Vector3(1.3, 0.3, 2.6), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.15, 0.0)), false)
	for s: float in [-1.0, 1.0]:
		batch.box(iron, Vector3(0.12, 0.12, 2.3), at * Transform3D(Basis.IDENTITY, Vector3(s * 0.36, 0.36, 0.0)), false)
	# The motor: finned, with its fan cowl at the back and a box on top.
	batch.cylinder(paint, 0.34, 0.95, at * Transform3D(upright, Vector3(0.0, 0.82, -0.58)), true, false, 28)
	for k in 24:
		var a := k * TAU / 24.0
		batch.box(paint, Vector3(0.06, 0.016, 0.86), at * Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a) * 0.36, 0.82 + sin(a) * 0.36, -0.58)), false)
	batch.lathe(iron, PackedVector2Array([Vector2(0.36, 0.0), Vector2(0.37, 0.14), Vector2(0.31, 0.2), Vector2(0.0, 0.2)]), at * Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0.0, 0.82, -1.0)), 24)
	batch.bevel_box(paint, Vector3(0.26, 0.18, 0.3), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.24, -0.55)), 0.02, false)
	batch.box(iron, Vector3(0.66, 0.14, 0.7), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.46, -0.58)), false)
	# The coupling, under its guard.
	batch.rod(steel, 0.05, at * Vector3(0.0, 0.82, -0.2), at * Vector3(0.0, 0.82, 0.4))
	batch.cylinder(FurnitureKit.paint(Color(0.6, 0.44, 0.06)), 0.17, 0.3, at * Transform3D(upright, Vector3(0.0, 0.82, 0.08)), true, false, 18)
	# The pump: a snail of a casing, and a flange either end.
	batch.cylinder(paint, 0.46, 0.3, at * Transform3D(upright, Vector3(0.0, 0.84, 0.55)), true, false, 30)
	FoundryKit.hoop(batch, paint, 0.42, 0.11, at * Transform3D(upright, Vector3(0.0, 0.84, 0.55)), 30)
	for k in 10:
		var a := k * TAU / 10.0
		batch.cylinder(steel, 0.022, 0.05, at * Transform3D(upright, Vector3(cos(a) * 0.38, 0.84 + sin(a) * 0.38, 0.71)), true, false, 6)
	batch.box(iron, Vector3(0.66, 0.1, 0.4), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.42, 0.55)), false)
	batch.rod(pipe, 0.14, at * Vector3(0.0, 1.2, 0.55), at * Vector3(0.0, 3.0, 0.55))
	batch.rod(pipe, 0.16, at * Vector3(0.0, 0.84, 0.7), at * Vector3(0.0, 0.84, 1.75))
	batch.rod(pipe, 0.16, at * Vector3(0.0, 0.92, 1.72), at * Vector3(0.0, 0.0, 1.72), true)
	for spot: Vector3 in [Vector3(0.0, 1.42, 0.55), Vector3(0.0, 2.2, 0.55)]:
		batch.cylinder(iron, 0.22, 0.06, at * Transform3D(Basis.IDENTITY, spot), true, false, 20)
	batch.cylinder(iron, 0.24, 0.06, at * Transform3D(upright, Vector3(0.0, 0.84, 1.0)), true, false, 20)
	# A valve on the way up, with its wheel, and a clock.
	batch.bevel_box(paint, Vector3(0.36, 0.34, 0.36), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.8, 0.55)), 0.06, false)
	batch.rod(steel, 0.025, at * Vector3(0.0, 1.8, 0.7), at * Vector3(0.0, 1.8, 0.92), true)
	var wheel := at * Transform3D(upright, Vector3(0.0, 1.8, 0.9))
	FoundryKit.hoop(batch, FurnitureKit.paint(Color(0.5, 0.1, 0.07)), 0.2, 0.02, wheel, 24)
	for k in 3:
		var a := k * PI / 3.0
		var way := Vector3(cos(a), sin(a), 0.0) * 0.2
		batch.rod(FurnitureKit.paint(Color(0.5, 0.1, 0.07)), 0.012, at * (Vector3(0.0, 1.8, 0.9) - way), at * (Vector3(0.0, 1.8, 0.9) + way))
	dial(batch, at * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.45, 0.68)), 0.11, 2.1)
	batch.add_solid(Vector3(1.3, 1.5, 2.6), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.75, 0.0)))


## The header tank: riveted plate on a plinth, `size` across, up and back,
## with a ladder up it, a glass to read it by, and its stopcocks.
static func tank(batch: MeshBatch, at: Transform3D, size: Vector3) -> void:
	var plate := FloorGrime.iron(Color(0.4, 0.36, 0.33))
	var iron := FurnitureKit.black_iron()
	var steel := FurnitureKit.bright_metal()
	var face := size.z / 2.0
	var place := func(x: float, y: float, z: float) -> Transform3D: return at * Transform3D(Basis.IDENTITY, Vector3(x, y, z))
	batch.box(plate, size, place.call(0.0, 0.5 + size.y / 2.0, 0.0))
	var panels := maxi(roundi(size.x / 1.6), 1)
	for k in panels + 1:
		var x := -size.x / 2.0 + 0.05 + k * (size.x - 0.1) / panels
		batch.box(plate, Vector3(0.14, size.y, 0.03), place.call(x, 0.5 + size.y / 2.0, face + 0.015), false)
		for n in 14:
			var y := 0.62 + n * (size.y - 0.24) / 13.0
			for s: float in [-0.045, 0.045]:
				batch.box(iron, Vector3(0.03, 0.03, 0.02), place.call(x + s, y, face + 0.035), false)
	for k in panels:
		var x := -size.x / 2.0 + (k + 0.5) * size.x / panels
		for y: float in [0.5 + size.y * 0.25, 0.5 + size.y * 0.75]:
			for s: float in [-1.0, 1.0]:
				batch.box(plate, Vector3(0.05, size.y * 0.5, 0.025), at * Transform3D(Basis(Vector3.BACK, s * atan2(size.x / panels - 0.2, size.y * 0.5)), Vector3(x, y, face + 0.01)), false)
	for y: float in [0.52, 0.5 + size.y / 2.0, 0.46 + size.y]:
		batch.box(iron, Vector3(size.x + 0.08, 0.1, 0.06), place.call(0.0, y, face + 0.035), false)
	batch.box(MegablockKit.concrete(), Vector3(size.x - 0.3, 0.5, size.z - 0.3), place.call(0.0, 0.25, 0.0))
	# A ladder, for whoever had to look in it.
	var x := size.x / 2.0 - 1.0
	for s: float in [-0.22, 0.22]:
		batch.rod(steel, 0.022, at * Vector3(x + s, 0.0, face + 0.24), at * Vector3(x + s, size.y + 1.0, face + 0.24), true)
		for y: float in [1.2, size.y + 0.3]:
			batch.rod(steel, 0.016, at * Vector3(x + s, y, face), at * Vector3(x + s, y, face + 0.24))
	for n in int((size.y + 0.8) / 0.3):
		batch.rod(steel, 0.015, at * Vector3(x - 0.22, 0.3 + n * 0.3, face + 0.24), at * Vector3(x + 0.22, 0.3 + n * 0.3, face + 0.24))
	# The glass.
	x = -size.x / 2.0 + 0.8
	batch.rod(BoozerKit.clear_glass(), 0.035, at * Vector3(x, 0.9, face + 0.12), at * Vector3(x, size.y + 0.1, face + 0.12))
	batch.rod(MegablockKit.flat(Color(0.12, 0.17, 0.1), 0.1), 0.022, at * Vector3(x, 0.9, face + 0.12), at * Vector3(x, 0.9 + size.y * 0.45, face + 0.12))
	for y: float in [0.86, size.y + 0.14]:
		batch.box(steel, Vector3(0.1, 0.08, 0.17), place.call(x, y, face + 0.07), false)
	# Out at the bottom, twice.
	for s: float in [-0.9, 0.9]:
		batch.rod(FloorGrime.iron(Color(0.5, 0.45, 0.42)), 0.12, at * Vector3(s, 0.85, face), at * Vector3(s, 0.85, face + 0.5), true)
		batch.cylinder(iron, 0.18, 0.05, at * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(s, 0.85, face + 0.48)), true, false, 18)
		FoundryKit.hoop(batch, FurnitureKit.paint(Color(0.5, 0.1, 0.07)), 0.13, 0.016, place.call(s, 1.14, face + 0.25), 18)
		batch.rod(steel, 0.02, at * Vector3(s, 0.9, face + 0.25), at * Vector3(s, 1.14, face + 0.25))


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


## A desk of dials and levers: a sloped top you lean over, and a board of
## clocks behind it.
static func console(batch: MeshBatch, at: Transform3D, wide: float, lit: bool) -> void:
	var steel := PlantFittings.enamel(Color(0.27, 0.32, 0.29), 0.2, 0.5)
	var panel := PlantFittings.enamel(Color(0.34, 0.37, 0.32), 0.15, 0.45)
	var iron := FurnitureKit.black_iron()
	var desk := PackedVector2Array([Vector2(-0.35, 0.1), Vector2(0.24, 0.1), Vector2(0.24, 0.74), Vector2(0.4, 0.8), Vector2(0.4, 0.86), Vector2(-0.12, 1.02), Vector2(-0.12, 1.08), Vector2(-0.18, 1.95), Vector2(-0.35, 1.95)])
	batch.prism(steel, desk, wide, at * Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3.ZERO), false)
	batch.box(iron, Vector3(wide - 0.06, 0.1, 0.5), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, -0.07)), false)
	batch.add_solid(Vector3(wide, 1.0, 0.75), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.5, 0.02)))
	batch.add_solid(Vector3(wide, 1.0, 0.2), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.45, -0.25)))
	var bays := maxi(roundi(wide / 1.05), 1)
	var span := wide / bays
	for b in bays:
		var x := -wide / 2.0 + span * (b + 0.5)
		# Cupboard doors under.
		for s: float in [-1.0, 1.0]:
			batch.bevel_box(steel, Vector3(span / 2.0 - 0.05, 0.54, 0.02), at * Transform3D(Basis.IDENTITY, Vector3(x + s * span / 4.0, 0.42, 0.25)), 0.006, false)
			batch.box(FurnitureKit.bright_metal(), Vector3(0.018, 0.09, 0.02), at * Transform3D(Basis.IDENTITY, Vector3(x + s * 0.05, 0.5, 0.27)), false)
		# The board: one big clock and four little ones, and a row of lamps.
		var board := at * Transform3D(Basis(Vector3.RIGHT, -0.069), Vector3(x, 1.52, -0.148))
		batch.bevel_box(panel, Vector3(span - 0.06, 0.78, 0.014), board, 0.005, false)
		var down := 2.1 if not lit else 0.4 - 0.5 * (b % 3)
		dial(batch, board * Transform3D(Basis.IDENTITY, Vector3(-span * 0.22, 0.1, 0.007)), 0.19, down, lit)
		for n in 4:
			dial(batch, board * Transform3D(Basis.IDENTITY, Vector3(span * (0.1 + 0.24 * (n % 2)), 0.2 - 0.24 * (n / 2), 0.007)), 0.085, 2.1 if (not lit or (n + b) % 3 == 0) else -0.6 + 0.4 * n, lit)
		for n in 6:
			var on := lit and (n + b) % 4 == 0
			var colour: Color = [Color(0.9, 0.12, 0.05), Color(0.9, 0.6, 0.1), Color(0.15, 0.8, 0.3)][(n + b) % 3]
			batch.cylinder(MegablockKit.glow(colour, 1.8) if on else MegablockKit.flat(colour.darkened(0.75), 0.25), 0.022, 0.02, board * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(-span * 0.38 + n * span * 0.15, -0.26, 0.012)), true, false, 10)
		# On the slope: a row of switches, and two levers in their slots.
		var slope := at * Transform3D(Basis(Vector3.RIGHT, atan2(0.16, 0.52)), Vector3(x, 0.945, 0.14))
		batch.bevel_box(panel, Vector3(span - 0.06, 0.012, 0.46), slope, 0.004, false)
		for n in 7:
			var flick := slope * Transform3D(Basis.IDENTITY, Vector3(-span * 0.38 + n * 0.075, 0.006, -0.1))
			batch.box(iron, Vector3(0.04, 0.008, 0.055), flick, false)
			batch.rod(FurnitureKit.bright_metal(), 0.007, flick * Vector3.ZERO, flick * Vector3(0.0, 0.04, 0.012 if (n * 5 + b) % 3 else -0.012), true)
		for n in 2:
			var slot := slope * Transform3D(Basis.IDENTITY, Vector3(span * (0.18 + 0.18 * n), 0.006, 0.02))
			batch.box(iron, Vector3(0.075, 0.012, 0.3), slot, false)
			var top := Vector3(0.0, 0.17, 0.08 if (n + b) % 2 else -0.06)
			batch.rod(FurnitureKit.bright_metal(), 0.011, slot * Vector3(0.0, 0.0, top.z * 0.4), slot * top)
			batch.bevel_box(FurnitureKit.paint([Color(0.5, 0.1, 0.07), Color(0.1, 0.1, 0.1), Color(0.5, 0.4, 0.1)][(n + b) % 3]), Vector3(0.045, 0.07, 0.045), slot * Transform3D(Basis.IDENTITY, top), 0.014, false)
		batch.box(MegablockKit.flat(Color(0.5, 0.48, 0.42)), Vector3(span * 0.4, 0.003, 0.035), slope * Transform3D(Basis.IDENTITY, Vector3(-span * 0.18, 0.007, 0.04)), false)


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
