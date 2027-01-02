class_name FlatSqueeze
extends RefCounted
## What every first-floor flat has whether the tenant likes it or not, and what
## makes them feel as small as they are (ApartmentInterior, FlatSideRooms): the
## block's air duct boxed in under a low ceiling, the meter that heat and light
## are bought from, the lens over the door, the damp, and everything anybody's
## ever owned stacked to the ceiling because there's nowhere else for it.
##
## Everything's picked from the flat's number, so it's the same on every visit,
## and the floor the tenant, the stashes and the doors need is left alone.

const HALF := ApartmentInterior.HALF_WIDTH
const DEPTH := ApartmentInterior.DEPTH
const HEIGHT := ApartmentInterior.HEIGHT
## Sick green, tired yellow, dishwater: whatever tube the block had.
const TUBES: Array[Color] = [Color(1.0, 0.82, 0.56), Color(0.86, 0.92, 0.7), Color(1.0, 0.74, 0.46), Color(0.8, 0.9, 0.84)]


static func light_of(unit: Dictionary) -> Color:
	return TUBES[_seed(unit) % TUBES.size()]


## Old pipe, gone dark.
static func rust() -> StandardMaterial3D:
	return GrimeMaterials.rusted_metal(Color(0.42, 0.36, 0.33))


static func _seed(unit: Dictionary) -> int:
	return String(unit["id"]).get_slice("-", 1).to_int()


static func main_room(flat: Node3D, unit: Dictionary, wall: Material) -> void:
	var room: Dictionary = unit.get("room", {})
	var rng := RandomNumberGenerator.new()
	rng.seed = 5100 + _seed(unit)
	var batch := MeshBatch.new()
	_duct(flat, batch, wall)
	_meter(flat, batch, unit)
	_damp(flat, rng, room.get("tidy", false))
	_hoard(flat, batch, unit, rng)
	_washing(flat, batch, unit, rng)
	batch.build(flat, "Squeeze")
	# Somebody else's power, on its way to somebody else.
	MegablockKit.cable_run(flat, Vector3(-HALF + 0.06, HEIGHT - 0.05, -1.3), Vector3(HALF - 0.6, HEIGHT - 0.05, -2.6), 0.16, 3)
	MegablockKit.cable_run(flat, Vector3(-HALF + 0.06, HEIGHT - 0.05, -4.6), Vector3(HALF - 0.6, HEIGHT - 0.05, -5.4), 0.13, 2)


## The same for the second room: damp, a pipe too low, and the overflow.
static func side_room(room: Node3D, kind: String) -> void:
	var left := FlatSideRooms.LEFT
	var right := FlatSideRooms.RIGHT
	var back := FlatSideRooms.BACK
	var front := FlatSideRooms.FRONT
	var batch := MeshBatch.new()
	# A soil pipe from the flat above, down the corner by the doorway.
	batch.cylinder(rust(), 0.09, HEIGHT, Transform3D(Basis.IDENTITY, Vector3(right - 0.11, HEIGHT / 2.0, front - 0.11)), false, false, 12)
	for y: float in [0.5, 1.7]:
		batch.cylinder(FurnitureKit.black_iron(), 0.11, 0.06, Transform3D(Basis.IDENTITY, Vector3(right - 0.11, y, front - 0.11)), false, false, 12)
	MegablockKit.wall_decal(room, "leak", Vector3(left + 0.8, HEIGHT - 0.55, front - 0.012), Vector2(0.9, 1.1), 180.0)
	MegablockKit.cable_run(room, Vector3(left + 0.3, HEIGHT - 0.05, back + 0.06), Vector3(right - 0.2, HEIGHT - 0.05, front - 0.06), 0.14, 3)
	MegablockKit.wall_decal(room, "water_mould", Vector3(left + 1.9, 0.55, front - 0.014), Vector2(1.5, 1.0), 180.0)
	MegablockKit.wall_decal(room, "dirt", Vector3(left + 0.012, 0.7, (back + front) / 2.0), Vector2(2.6, 1.3), 90.0)
	MegablockKit.wall_decal(room, "dirt", Vector3(right - 0.012, 0.7, back + 1.0), Vector2(1.6, 1.3), -90.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = kind.hash()
	if kind in ["store", "wardrobe", "kids", "sons", "workshop", "aviary", "gym"]:
		# As high as it'll go, on a board over the front wall.
		_overhead(room, batch, Vector3((left + right) / 2.0 - 0.1, 1.8, front - 0.27), 2.6, false, kind.hash(), kind == "sons")
	if kind in ["store", "workshop", "aviary", "gym", "files"]:
		_stack(room, Vector3((left + right) / 2.0 + 0.1, 0.0, front - 0.34), rng, false, 1.5)
	batch.build(room, "Squeeze")


## A fluorescent tube in a wire guard, flat to the ceiling at `pos`.
static func caged_tube(parent: Node3D, pos: Vector3, color: Color) -> void:
	var batch := MeshBatch.new()
	var iron := FurnitureKit.black_iron()
	batch.box_at(FurnitureKit.gunmetal(), Vector3(0.16, 0.05, 1.1), pos + Vector3(0.0, -0.025, 0.0), false)
	batch.cylinder(MegablockKit.glow(color, 2.6), 0.022, 0.96, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), pos + Vector3(0.0, -0.085, 0.0)), true, false, 10)
	for k in 6:
		var z := -0.5 + k * 0.2
		batch.rod(iron, 0.005, pos + Vector3(-0.07, -0.04, z), pos + Vector3(-0.05, -0.13, z))
		batch.rod(iron, 0.005, pos + Vector3(0.07, -0.04, z), pos + Vector3(0.05, -0.13, z))
		batch.rod(iron, 0.005, pos + Vector3(-0.05, -0.13, z), pos + Vector3(0.05, -0.13, z))
	for x: float in [-0.05, 0.05]:
		batch.rod(iron, 0.005, pos + Vector3(x, -0.13, -0.5), pos + Vector3(x, -0.13, 0.5))
	batch.build(parent, "Tube", false)


## The block's air, going past: a square duct the length of the room over the
## kitchen, seamed and strapped, with one grille that doesn't do much.
static func _duct(flat: Node3D, batch: MeshBatch, _wall: Material) -> void:
	var size := Vector2(0.52, 0.34)
	var x := HALF - size.x / 2.0
	var y := HEIGHT - size.y / 2.0
	var tin := MegablockKit.metal_panel(Color(0.4, 0.4, 0.37))
	batch.box_at(tin, Vector3(size.x, size.y, DEPTH), Vector3(x, y, -DEPTH / 2.0), false)
	for k in 6:
		batch.box_at(FurnitureKit.gunmetal(), Vector3(size.x + 0.02, size.y + 0.03, 0.04), Vector3(x - 0.01, y - 0.01, -0.6 - k * 1.16), false)
	var grille := Vector3(HALF - size.x - 0.006, y, -4.9)
	batch.box_at(MegablockKit.flat(Color(0.05, 0.05, 0.05)), Vector3(0.012, 0.2, 0.44), grille, false)
	for k in 5:
		batch.box_at(FurnitureKit.bright_metal(), Vector3(0.02, 0.012, 0.44), grille + Vector3(-0.006, -0.08 + k * 0.04, 0.0), false)
	# A rag tied to it, to show when there's any air.
	batch.box(FurnitureKit.cloth(Color(0.5, 0.2, 0.16)), Vector3(0.006, 0.24, 0.035), Transform3D(Basis(Vector3.BACK, -0.25), grille + Vector3(-0.045, -0.2, 0.05)), false)
	batch.rod(rust(), 0.045, Vector3(HALF - size.x - 0.09, HEIGHT - 0.08, 0.0), Vector3(HALF - size.x - 0.09, HEIGHT - 0.08, -DEPTH))
	MegablockKit.wall_decal(flat, "rust_streak", Vector3(HALF - 0.012, 1.35, -5.9), Vector2(0.5, 1.2), -90.0)


## Left of the front door as you leave: the meter you feed for heat and light,
## what the flat's allowed, and the eye over it.
static func _meter(flat: Node3D, batch: MeshBatch, unit: Dictionary) -> void:
	var at := Vector3(-1.85, 1.35, 0.0)
	var facing := Basis(Vector3.UP, PI)
	batch.bevel_box(MegablockKit.metal_panel(Color(0.3, 0.34, 0.32)), Vector3(0.34, 0.46, 0.14), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.0, -0.07)), 0.015, false)
	batch.cylinder(MegablockKit.flat(Color(0.8, 0.77, 0.66), 0.4), 0.085, 0.01, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(0.0, 0.1, -0.143)), true, false, 18)
	batch.box(MegablockKit.flat(Color(0.6, 0.08, 0.05)), Vector3(0.008, 0.07, 0.004), Transform3D(Basis(Vector3.BACK, 1.2), at + Vector3(-0.03, 0.09, -0.15)), false)
	batch.box_at(MegablockKit.flat(Color(0.03, 0.03, 0.03)), Vector3(0.07, 0.012, 0.006), at + Vector3(0.0, -0.06, -0.142), false)
	batch.box_at(MegablockKit.glow(Color(1.0, 0.16, 0.08), 3.0), Vector3(0.018, 0.018, 0.01), at + Vector3(0.11, -0.06, -0.142), false)
	batch.rod(FurnitureKit.gunmetal(), 0.018, at + Vector3(0.0, 0.23, -0.05), Vector3(at.x, HEIGHT, -0.05))
	UnclaimedKit.words(flat, "HEAT  LIGHT  AIR\nCOINS ONLY", at + Vector3(0.0, -0.145, -0.145), 180.0, 0.04, Color(0.82, 0.76, 0.58), UnclaimedKit.STENCIL)
	# What the block thinks should fit in here.
	var plate := Vector3(1.55, 1.45, -0.012)
	batch.box_at(MegablockKit.flat(Color(0.62, 0.56, 0.38), 0.7), Vector3(0.78, 0.26, 0.012), plate + Vector3(0.0, 0.0, 0.004), false)
	UnclaimedKit.words(flat, "UNIT %s\nAIR FOR ONE ADULT" % unit["id"], plate + Vector3(0.0, 0.0, -0.005), 180.0, 0.058, Color(0.14, 0.1, 0.08), UnclaimedKit.STENCIL)
	# A lens in a cage, and a speaker with no knob on it.
	var eye := Vector3(-1.1, 2.02, 0.0)
	batch.bevel_box(FurnitureKit.black_iron(), Vector3(0.36, 0.2, 0.12), Transform3D(Basis.IDENTITY, eye + Vector3(0.0, 0.0, -0.06)), 0.02, false)
	batch.cylinder(MegablockKit.flat(Color(0.05, 0.06, 0.09), 0.1, 0.6), 0.05, 0.04, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), eye + Vector3(-0.09, 0.0, -0.135)), true, false, 16)
	batch.box_at(MegablockKit.glow(Color(1.0, 0.1, 0.06), 3.5), Vector3(0.014, 0.014, 0.01), eye + Vector3(-0.09, 0.0, -0.157), false)
	for k in 4:
		batch.box(FurnitureKit.bright_metal(), Vector3(0.13, 0.008, 0.01), Transform3D(facing, eye + Vector3(0.08, -0.05 + k * 0.032, -0.122)), false)


static func _damp(flat: Node3D, rng: RandomNumberGenerator, tidy: bool) -> void:
	# It comes through the ceiling at the back, whoever lives here.
	MegablockKit.wall_decal(flat, "leak", Vector3(0.9 + rng.randf() * 0.6, HEIGHT - 0.62, -DEPTH + 0.012), Vector2(1.2, 1.2), 0.0)
	MegablockKit.wall_decal(flat, "leak", Vector3(-HALF + 0.012, HEIGHT - 0.6, -5.4), Vector2(1.4, 1.15), 90.0)
	for z: float in [-5.6, -1.6]:
		MegablockKit.wall_decal(flat, "dirt", Vector3(HALF - 0.014, 1.0, z), Vector2(2.2, 1.7), -90.0)
	MegablockKit.wall_decal(flat, "water_mould", Vector3(0.3, 0.6, -DEPTH + 0.014), Vector2(1.9, 1.1), 0.0)
	MegablockKit.wall_decal(flat, "water_mould", Vector3(-1.5, 0.55, -0.014), Vector2(1.6, 1.0), 180.0)
	if tidy:
		return
	MegablockKit.wall_decal(flat, "dirt", Vector3(HALF - 0.012, 0.6, -4.3), Vector2(1.1, 1.0), -90.0)
	MegablockKit.decal(flat, "puddle" if rng.randf() < 0.5 else "oil", Vector3(1.3, 0.0, -5.9), Vector3(1.1, 0.0, 0.9), rng.randf() * 360.0)


## Boxes, tins and everybody's old things down the west wall, and a board over
## them with more on. Neat people stack it neatly. It's the same amount.
static func _hoard(flat: Node3D, batch: MeshBatch, unit: Dictionary, rng: RandomNumberGenerator) -> void:
	var room: Dictionary = unit.get("room", {})
	var tidy: bool = room.get("tidy", false)
	if not room.get("rack", false):
		_overhead(flat, batch, Vector3(-HALF + 0.27, 1.82, -2.15), 1.7, true, rng.seed, tidy)
	else:
		# What he means to sell: tins, tools, half a radio, somebody's boots.
		var rack := Vector3(-HALF + 0.35, 0.0, -2.3)
		for thing: Array in [["cardboard_box_01", -0.22, 0.42, 0.9], ["plastic_jerrycan", 0.2, 0.42, 1.0], ["can_rusted", -0.3, 0.92, 1.0], ["russian_food_cans_01", 0.0, 0.92, 1.0], ["vintage_electric_kettle", 0.3, 0.92, 1.0], ["plastic_crate_03", -0.15, 1.41, 0.9], ["modified_thermos", 0.28, 1.41, 1.0], ["cardboard_box_01", 0.1, 1.91, 0.8]]:
			GrimeKit.model(flat, thing[0], rack + Vector3(0.0, thing[2], thing[1]), 90.0 + rng.randf_range(-15.0, 15.0), thing[3], false)
	# Under the board: whichever end the tenant's own things leave free.
	if not (room.get("sofa", false) or room.get("mirror", false) or room.get("rack", false) or room.get("weights", false)):
		_stack(flat, Vector3(-HALF + 0.36, 0.0, -2.6), rng, tidy, 1.7)
		if not room.get("tv", false):
			_stack(flat, Vector3(-HALF + 0.38, 0.0, -1.95), rng, tidy, 1.5)
	# And at the foot of the bunk, and in the back corner past the locker.
	_stack(flat, Vector3(HALF - 0.36, 0.0, -6.55), rng, tidy, 1.75)
	# A blanket box of tins under the table, where your feet should go.
	GrimeKit.model(flat, "plastic_crate_03", Vector3(0.35, 0.0, -3.65), rng.randf_range(-8.0, 8.0), 1.0, false)


## Things on top of things, about `tall`.
static func _stack(parent: Node3D, at: Vector3, rng: RandomNumberGenerator, tidy: bool, tall: float) -> void:
	var y := 0.0
	var first := true
	while y < tall - 0.3:
		var pick := rng.randi() % 4
		var turn := 90.0 + (rng.randf_range(-3.0, 3.0) if tidy else rng.randf_range(-16.0, 16.0))
		match pick:
			0, 1:
				GrimeKit.model(parent, "cardboard_box_01", at + Vector3(0.0, y + 0.007, 0.0), turn - 90.0, 1.1, first)
				y += 0.375
			2:
				GrimeKit.model(parent, "metal_tool_chest" if first else "plastic_crate_03", at + Vector3(0.0, y, 0.0), turn, 0.85 if first else 1.15, first)
				y += 0.55 if first else 0.3
			_:
				GrimeKit.model(parent, "plastic_crate_03", at + Vector3(0.0, y, 0.0), turn, 1.2, first)
				y += 0.32
		first = false
	# One solid block: you can't climb it or walk into the top of it.
	var body := StaticBody3D.new()
	body.name = "Stack"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.5, y, 0.5)
	shape.shape = box
	shape.position = Vector3(0.0, y / 2.0, 0.0)
	body.position = at
	body.add_child(shape)
	parent.add_child(body)


## A plank on brackets at `at`, loaded to the ceiling. `turned` runs it along Z
## on the west wall; otherwise it's along X on a front wall.
static func _overhead(parent: Node3D, batch: MeshBatch, at: Vector3, length: float, turned: bool, rng_seed: int, tidy: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var turn := Basis(Vector3.UP, PI / 2.0) if turned else Basis(Vector3.UP, PI)
	var place := Transform3D(turn, at)
	batch.box(Scenery.wood(Color(0.34, 0.26, 0.18)), Vector3(length, 0.03, 0.48), place, false)
	for x: float in [-length / 2.0 + 0.12, 0.0, length / 2.0 - 0.12]:
		batch.rod(FurnitureKit.black_iron(), 0.012, place * Vector3(x, -0.3, -0.235), place * Vector3(x, -0.02, 0.18))
	var x := -length / 2.0 + 0.2
	while x < length / 2.0 - 0.15:
		var spin := rad_to_deg(turn.get_euler().y) + (0.0 if tidy else rng.randf_range(-14.0, 14.0))
		var spot := place * Vector3(x, 0.016, 0.0)
		match rng.randi() % 5:
			0, 1:
				GrimeKit.model(parent, "cardboard_box_01", spot + Vector3.UP * 0.007, spin, 0.95, false)
				x += 0.42
			2:
				GrimeKit.model(parent, "plastic_jerrycan", spot, spin, 1.0, false)
				x += 0.33
			3:
				GrimeKit.model(parent, "plastic_crate_03", spot, spin, 1.0, false)
				if HEIGHT - spot.y > 0.5:
					GrimeKit.model(parent, "plastic_crate_03", spot + Vector3.UP * 0.266, spin + 4.0, 0.85, false)
				x += 0.52
			_:
				# Bedding, rolled and tied.
				var roll := FurnitureKit.cloth([Color(0.36, 0.33, 0.27), Color(0.26, 0.3, 0.32), Color(0.4, 0.26, 0.2)][rng.randi() % 3])
				batch.cylinder(roll, 0.15, 0.44, Transform3D(turn * Basis(Vector3.RIGHT, PI / 2.0), spot + Vector3.UP * 0.15), true, false, 12)
				batch.cylinder(MegablockKit.flat(Color(0.5, 0.44, 0.3)), 0.154, 0.025, Transform3D(turn * Basis(Vector3.RIGHT, PI / 2.0), spot + Vector3.UP * 0.15), false, false, 12)
				x += 0.36


## A line of washing across the back, which never dries.
static func _washing(_flat: Node3D, batch: MeshBatch, unit: Dictionary, rng: RandomNumberGenerator) -> void:
	var room: Dictionary = unit.get("room", {})
	if room.get("terminal", false) or room.get("shrine", false) or unit["occupant"] == "":
		return
	var from := Vector3(0.35, 2.12, -DEPTH + 0.02)
	var to := Vector3(0.95, 2.12, -4.5)
	batch.rod(MegablockKit.flat(Color(0.5, 0.46, 0.36)), 0.005, from, to)
	var along := (to - from).normalized()
	var turn := Basis(Vector3.UP, atan2(along.x, along.z) + PI / 2.0)
	for k in 4:
		var long := rng.randf_range(0.35, 0.62)
		var tone: Color = [Color(0.56, 0.53, 0.46), Color(0.3, 0.33, 0.36), Color(0.42, 0.3, 0.24), Color(0.36, 0.38, 0.3)][rng.randi() % 4]
		batch.box(FurnitureKit.cloth(tone), Vector3(0.38, long, 0.012), Transform3D(turn * Basis(Vector3.RIGHT, rng.randf_range(-0.05, 0.05)), from.lerp(to, 0.18 + k * 0.21) + Vector3(0.0, -long / 2.0, 0.0)), false)
