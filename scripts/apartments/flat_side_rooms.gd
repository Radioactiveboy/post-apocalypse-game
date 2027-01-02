class_name FlatSideRooms
extends RefCounted
## The second room some of the first-floor flats have (ApartmentInterior), on
## the west side through a doorway with no door in it. What's in there is what
## that flat's for: FlatTenants' "side" picks one.
##
## In the flat's own space, in metres:
##   room     x LEFT .. RIGHT, z BACK .. FRONT, ceiling HEIGHT
##   doorway  z DOOR.x .. DOOR.y in the wall at x RIGHT
## Whatever has a "case" stash keeps the corner by LEFT and FRONT clear for it.

const LEFT := -6.0
const RIGHT := -2.7
const BACK := -6.5
const FRONT := -1.5
const HEIGHT := ApartmentInterior.HEIGHT
const WALL := ApartmentInterior.WALL
const DOOR := Vector2(-4.2, -3.2)
const DOOR_HEIGHT := 2.1
const MIDDLE := Vector3((LEFT + RIGHT) / 2.0, 0.0, (BACK + FRONT) / 2.0)
const WARM := Color(1.0, 0.76, 0.48)
const COLD := Color(0.85, 0.95, 0.92)


static func build(flat: Node3D, kind: String, wall: Material) -> void:
	var room := Node3D.new()
	room.name = "SideRoom"
	flat.add_child(room)
	_shell(room, wall)
	var batch := MeshBatch.new()
	match kind:
		"kids":
			_kids(room, batch)
		"wardrobe":
			_wardrobe(room, batch)
		"store":
			_store(room, batch)
		"sons":
			_sons(room, batch)
		"grow":
			_grow(room, batch)
		"beds":
			_beds(room, batch)
		"workshop":
			_workshop(room, batch)
		"aviary":
			_aviary(room, batch)
		"clinic":
			_clinic(room, batch)
		"files":
			_files(room, batch)
		"gym":
			_gym(room, batch)
		"cards":
			_cards(room, batch)
	if not batch.is_empty():
		batch.build(room, "Things")
	FlatSqueeze.side_room(room, kind)


static func _shell(room: Node3D, wall: Material) -> void:
	var batch := MeshBatch.new()
	var wide := RIGHT - LEFT
	var deep := FRONT - BACK
	var dark := MegablockKit.metal_panel(Color(0.2, 0.2, 0.2))
	# The floor and ceiling carry on through the doorway.
	batch.box_at(MegablockKit.old_room(), Vector3(wide + WALL, 0.4, deep), MIDDLE + Vector3(WALL / 2.0, -0.2, 0.0))
	batch.box_at(MegablockKit.old_room(), Vector3(wide, 0.3, deep), MIDDLE + Vector3(0.0, HEIGHT + 0.15, 0.0))
	batch.box_at(wall, Vector3(WALL, HEIGHT, deep + WALL * 2.0), Vector3(LEFT - WALL / 2.0, HEIGHT / 2.0, MIDDLE.z))
	for z: float in [BACK - WALL / 2.0, FRONT + WALL / 2.0]:
		batch.box_at(wall, Vector3(wide, HEIGHT, WALL), Vector3(MIDDLE.x, HEIGHT / 2.0, z))
	for z: float in [BACK + 0.015, FRONT - 0.015]:
		batch.box_at(dark, Vector3(wide, 0.25, 0.03), Vector3(MIDDLE.x, 0.125, z), false)
	batch.box_at(dark, Vector3(0.03, 0.25, deep), Vector3(LEFT + 0.015, 0.125, MIDDLE.z), false)
	batch.bevel_box(FurnitureKit.cast_concrete(), Vector3(wide, 0.24, 0.28), Transform3D(Basis.IDENTITY, Vector3(MIDDLE.x, HEIGHT - 0.12, MIDDLE.z)), 0.03, false)
	batch.rod(FlatSqueeze.rust(), 0.05, Vector3(LEFT + 0.18, HEIGHT - 0.3, BACK), Vector3(LEFT + 0.18, HEIGHT - 0.3, FRONT))
	batch.build(room, "Shell")


static func _lamp(room: Node3D, x: float, z: float, color := WARM, energy := 1.4, kind := PracticalLight.Kind.STEADY) -> void:
	FlatSqueeze.caged_tube(room, Vector3(x, HEIGHT, z), color)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = 5.0
	light.shadow_enabled = true
	light.position = Vector3(x, HEIGHT - 0.3, z)
	room.add_child(PracticalLight.make(light, kind))


static func _words(room: Node3D, text: String, pos: Vector3, rot: float, size: float, color: Color, font := UnclaimedKit.TYPED) -> void:
	UnclaimedKit.words(room, text, pos, rot, size, color, font)


## Open steel shelving, its back to the wall behind `pos`; `turned` runs it
## along Z. The tops of its boards are at SHELVES.
const SHELVES: Array[float] = [0.35, 0.95, 1.55]
static func _shelving(batch: MeshBatch, pos: Vector3, width: float, turned: bool, depth := 0.44) -> void:
	var steel := FurnitureKit.gunmetal()
	var turn := Basis(Vector3.UP, PI / 2.0) if turned else Basis.IDENTITY
	for x: float in [-width / 2.0, width / 2.0]:
		for z: float in [-depth / 2.0, depth / 2.0]:
			batch.box(steel, Vector3(0.04, 1.95, 0.04), Transform3D(turn, pos + turn * Vector3(x, 0.975, z)), false)
	for y in SHELVES:
		batch.box(steel, Vector3(width, 0.03, depth), Transform3D(turn, pos + Vector3(0.0, y - 0.015, 0.0)), false)
	batch.add_solid(Vector3(width, 1.95, depth), Transform3D(turn, pos + Vector3(0.0, 0.975, 0.0)))


# --- South -------------------------------------------------------------------

## Four children in two bunks, and everything they've drawn.
static func _kids(room: Node3D, batch: MeshBatch) -> void:
	_lamp(room, MIDDLE.x, -3.4)
	FurnitureKit.bunk(room, Vector3(LEFT + 0.6, 0.0, BACK + 1.2), 0.0, Color(0.5, 0.36, 0.14), true)
	FurnitureKit.bunk(room, Vector3(RIGHT - 0.6, 0.0, BACK + 1.2), 0.0, Color(0.2, 0.34, 0.42), true)
	FurnitureKit.rug(room, Vector3(MIDDLE.x, 0.0, -3.2), Vector2(2.0, 1.5), 12.0, Color(0.27, 0.16, 0.1), Color(0.2, 0.25, 0.22))
	# Tuck's drawing of the whole block, floor by floor, with a tree on top.
	var at := Vector3(MIDDLE.x, -0.15, BACK + 0.008)
	var chalk: Array[Color] = [Color(0.86, 0.84, 0.76), Color(0.86, 0.62, 0.3), Color(0.46, 0.68, 0.74), Color(0.8, 0.42, 0.38)]
	for side: float in [-0.42, 0.42]:
		batch.box_at(MegablockKit.flat(chalk[0]), Vector3(0.018, 1.5, 0.004), at + Vector3(side, 1.15, 0.0), false)
	for k in 11:
		var y := 0.4 + k * 0.15
		batch.box_at(MegablockKit.flat(chalk[0]), Vector3(0.84, 0.012, 0.004), at + Vector3(0.0, y, 0.0), false)
		if k < 10:
			for w in 4:
				if (k * 3 + w * 5) % 7 < 4:
					batch.box_at(MegablockKit.flat(chalk[1 + (k + w) % 3]), Vector3(0.09, 0.07, 0.004), at + Vector3(-0.28 + w * 0.19, y + 0.075, 0.0), false)
	batch.box_at(MegablockKit.flat(Color(0.5, 0.34, 0.2)), Vector3(0.05, 0.2, 0.004), at + Vector3(0.1, 2.0, 0.0), false)
	batch.cylinder(MegablockKit.flat(Color(0.34, 0.56, 0.3)), 0.17, 0.004, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(0.1, 2.2, 0.0)), true)
	# Smaller works, on ration paper, along the front wall.
	for k in 7:
		var tone := chalk[(k * 2 + 1) % 4]
		var spot := Vector3(LEFT + 0.4 + k * 0.4, 1.25 + 0.16 * ((k * 2) % 3), FRONT - 0.008)
		batch.box(MegablockKit.flat(Color(0.74, 0.7, 0.58)), Vector3(0.28, 0.22, 0.004), Transform3D(Basis(Vector3.BACK, 0.06 * (k % 3 - 1)), spot), false)
		batch.box_at(MegablockKit.flat(tone), Vector3(0.1, 0.08, 0.004), spot + Vector3(-0.03, -0.02, -0.003), false)
		batch.box_at(MegablockKit.flat(tone.darkened(0.4)), Vector3(0.16, 0.01, 0.004), spot + Vector3(0.0, -0.07, -0.003), false)
	# A castle of boxes, and a hoop of wheel.
	GrimeKit.model(room, "cardboard_box_01", Vector3(LEFT + 0.5, 0.0, -3.2), 10.0)
	GrimeKit.model(room, "cardboard_box_01", Vector3(LEFT + 0.52, 0.0, -2.55), -14.0)
	GrimeKit.model(room, "wooden_bucket_01", Vector3(LEFT + 0.5, 0.0, -1.95), 0.0)
	GrimeKit.model(room, "folding_wooden_stool", Vector3(RIGHT - 0.5, 0.0, -1.95), 30.0)
	GrimeKit.model(room, "wicker_basket_01", Vector3(MIDDLE.x + 0.3, 0.0, -1.85), 50.0)
	for k in 5:
		batch.cylinder(MegablockKit.flat(chalk[k % 4], 0.5), 0.035, 0.07, Transform3D(Basis.IDENTITY, Vector3(MIDDLE.x - 0.5 + 0.17 * k, 0.05, -3.1 + 0.12 * (k % 2))), true)


## Everybody's washing but his own, on rails, with the tickets still on.
static func _wardrobe(room: Node3D, batch: MeshBatch) -> void:
	_lamp(room, MIDDLE.x, -3.6, WARM, 1.5)
	var pole := FurnitureKit.bright_metal()
	for row in 2:
		var x := LEFT + 0.6 + row * 1.3
		batch.rod(pole, 0.02, Vector3(x, 2.2, BACK), Vector3(x, 2.2, -2.6))
		batch.rod(pole, 0.014, Vector3(x, 2.2, -2.6), Vector3(x, HEIGHT, -2.6))
		for k in 7:
			var coat := MeshInstance3D.new()
			coat.mesh = UnclaimedKit.clothes(k + row * 3)
			coat.position = Vector3(x, 2.18, BACK + 0.45 + k * 0.5)
			coat.rotation.y = PI / 2.0 + 0.12 * ((k * 2) % 3 - 1)
			room.add_child(coat)
			batch.box(MegablockKit.flat([Color(0.8, 0.72, 0.4), Color(0.72, 0.5, 0.48), Color(0.5, 0.66, 0.7)][k % 3]), Vector3(0.006, 0.12, 0.08), Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(x + 0.17, 1.57, coat.position.z + 0.08)), false)
	for k in 3:
		GrimeKit.model(room, "wicker_basket_01", Vector3(RIGHT - 0.35, 0.0, BACK + 0.5 + k * 0.72), k * 40.0)
		for j in 4:
			batch.bevel_box(FurnitureKit.cloth([Color(0.6, 0.56, 0.5), Color(0.3, 0.2, 0.2), Color(0.22, 0.3, 0.36), Color(0.5, 0.42, 0.24)][(j + k) % 4]), Vector3(0.26, 0.06, 0.2), Transform3D(Basis(Vector3.UP, j * 0.7), Vector3(RIGHT - 0.35, 0.24 + j * 0.05, BACK + 0.5 + k * 0.72)), 0.02, false)
	GrimeKit.model(room, "ornate_mirror_01", Vector3(MIDDLE.x + 0.4, 0.0, FRONT - 0.2), 180.0)
	_words(room, "MINE", Vector3(RIGHT - 0.01, 1.7, BACK + 1.2), -90.0, 0.2, Color(0.7, 0.2, 0.16), UnclaimedKit.BRUSH)


## What people who owed Dunmore used to sit on.
static func _store(room: Node3D, batch: MeshBatch) -> void:
	_lamp(room, MIDDLE.x + 0.4, -3.6, COLD, 1.3, PracticalLight.Kind.FLUORESCENT)
	for thing: Array in [
		["sofa_02", LEFT + 0.6, -4.55, 90.0], ["vintage_wooden_drawer_01", LEFT + 0.55, BACK + 0.5, 0.0], ["Television_01", LEFT + 1.3, BACK + 0.4, 10.0],
		["wooden_bookshelf_worn", RIGHT - 1.0, BACK + 0.3, 0.0], ["painted_wooden_bench", LEFT + 0.5, -2.95, 90.0], ["SchoolChair_01", RIGHT - 0.45, BACK + 1.0, 200.0],
		["SchoolChair_01", RIGHT - 0.5, BACK + 1.6, 260.0], ["ceramic_vase_01", RIGHT - 0.4, FRONT - 0.3, 0.0], ["wooden_lantern_01", RIGHT - 0.9, FRONT - 0.3, 20.0], ["wicker_basket_01", RIGHT - 1.5, FRONT - 0.3, 0.0],
	]:
		GrimeKit.model(room, thing[0], Vector3(thing[1], 0.0, thing[2]), thing[3])
	# A tag on each of them, facing whoever's come to ask for it back.
	var n := 0
	for at: Vector3 in [Vector3(LEFT + 1.05, 0.62, -4.25), Vector3(LEFT + 0.6, 0.72, BACK + 1.07), Vector3(RIGHT - 1.0, 1.1, BACK + 0.56), Vector3(LEFT + 0.78, 0.5, -2.85)]:
		var turn := 90.0 if n % 3 == 0 else 0.0
		batch.box(MegablockKit.flat(Color(0.8, 0.74, 0.54)), Vector3(0.2, 0.13, 0.006), Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), at), false)
		_words(room, ["1-17  22", "1-20  41", "1-02  9", "1-10  60"][n], at + Basis(Vector3.UP, deg_to_rad(turn)) * Vector3(0.0, 0.0, 0.006), turn, 0.045, Color(0.5, 0.08, 0.06))
		n += 1
	_words(room, "THURSDAY", Vector3(LEFT + 0.82, 1.6, BACK + 0.01), 0.0, 0.26, Color(0.62, 0.58, 0.5), UnclaimedKit.STENCIL)


## Three beds, made, and nobody's slept in them.
static func _sons(room: Node3D, batch: MeshBatch) -> void:
	_lamp(room, MIDDLE.x, -2.9, WARM, 1.1)
	var names: Array[String] = ["TED", "WIL", "DAV"]
	for k in 3:
		var x := LEFT + 0.55 + k * 1.1
		FurnitureKit.bunk(room, Vector3(x, 0.0, BACK + 1.15), 0.0, Color(0.26, 0.32, 0.4))
		_words(room, names[k], Vector3(x, 1.35, BACK + 0.01), 0.0, 0.13, Color(0.72, 0.68, 0.58), UnclaimedKit.STENCIL)
		# A hook for each, a helmet on it, and boots under the bed's foot.
		batch.box_at(FurnitureKit.black_iron(), Vector3(0.03, 0.05, 0.12), Vector3(x, 1.72, BACK + 0.06), false)
		var hat := Vector3(x, 1.72, BACK + 0.16)
		batch.lathe(MegablockKit.flat(Color(0.5, 0.36, 0.1), 0.6), PackedVector2Array([Vector2(0.17, -0.1), Vector2(0.165, -0.09), Vector2(0.13, -0.08), Vector2(0.12, 0.0), Vector2(0.075, 0.07), Vector2(0.0001, 0.09)]), Transform3D(Basis(Vector3.RIGHT, 0.5), hat))
		batch.box_at(FurnitureKit.bright_metal(), Vector3(0.07, 0.06, 0.05), hat + Vector3(0.0, -0.01, 0.13), false)
		for side: float in [-0.08, 0.08]:
			batch.bevel_box(MegablockKit.flat(Color(0.14, 0.1, 0.07)), Vector3(0.1, 0.1, 0.27), Transform3D(Basis.IDENTITY, Vector3(x + side, 0.05, BACK + 2.4)), 0.03, false)
			batch.bevel_box(MegablockKit.flat(Color(0.14, 0.1, 0.07)), Vector3(0.1, 0.22, 0.11), Transform3D(Basis.IDENTITY, Vector3(x + side, 0.15, BACK + 2.32)), 0.03, false)
	# The lamp he keeps in, on a table by itself.
	GrimeKit.model(room, "small_wooden_table_01", Vector3(MIDDLE.x, 0.0, FRONT - 0.45), 0.0)
	GrimeKit.model(room, "wooden_lantern_01", Vector3(MIDDLE.x, 0.5, FRONT - 0.45), 0.0, 0.6, false)
	FurnitureKit.rug(room, Vector3(MIDDLE.x, 0.0, -2.8), Vector2(2.4, 1.0), 0.0, Color(0.13, 0.14, 0.17), Color(0.25, 0.23, 0.2))
	# The three of them, off their Dagbore passes, in one frame.
	batch.box_at(Scenery.wood(Color(0.3, 0.21, 0.14)), Vector3(0.03, 0.46, 0.96), Vector3(LEFT + 0.016, 1.5, -2.7), false)
	for k in 3:
		batch.quad_from_sheet(UnclaimedKit.portraits(), Vector2(0.26, 0.35), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(LEFT + 0.034, 1.5, -2.41 - k * 0.29)), UnclaimedKit.photo_uv([1, 4, 9][k]))


# --- North -------------------------------------------------------------------

## Trays of mushrooms under purple lamps, in racks, on power he isn't paying for.
static func _grow(room: Node3D, batch: MeshBatch) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 116
	var purple := Color(0.66, 0.3, 1.0)
	var soil := MegablockKit.flat(Color(0.11, 0.075, 0.05), 1.0)
	var caps: Array[Material] = [MegablockKit.flat(Color(0.78, 0.7, 0.58), 0.7), MegablockKit.flat(Color(0.6, 0.42, 0.28), 0.6), MegablockKit.flat(Color(0.7, 0.62, 0.72), 0.6)]
	var stalk := MegablockKit.flat(Color(0.8, 0.77, 0.68), 0.8)
	for rack: Array in [[Vector3(LEFT + 0.28, 0.0, -5.0), 2.7, true], [Vector3(LEFT + 0.28, 0.0, -2.55), 1.7, true], [Vector3(MIDDLE.x + 0.4, 0.0, BACK + 0.28), 2.2, false]]:
		var at: Vector3 = rack[0]
		var width: float = rack[1]
		var turn := Basis(Vector3.UP, PI / 2.0) if rack[2] else Basis.IDENTITY
		_shelving(batch, at, width, rack[2])
		for shelf in SHELVES.size():
			var y := SHELVES[shelf]
			batch.box(soil, Vector3(width - 0.12, 0.08, 0.38), Transform3D(turn, at + Vector3(0.0, y + 0.04, 0.0)), false)
			# A tube under the board above, and one over the top.
			batch.box(MegablockKit.glow(purple, 2.6), Vector3(width - 0.3, 0.025, 0.04), Transform3D(turn, at + Vector3(0.0, y + 0.53 if shelf < 2 else y + 0.4, 0.0)), false)
			for k in int(width * 9.0):
				var spot := at + turn * Vector3(rng.randf_range(-width / 2.0 + 0.12, width / 2.0 - 0.12), 0.0, rng.randf_range(-0.14, 0.14))
				var tall := rng.randf_range(0.05, 0.14)
				batch.cylinder(stalk, 0.012, tall, Transform3D(Basis.IDENTITY, spot + Vector3(0.0, y + 0.08 + tall / 2.0, 0.0)), false, false, 6)
				var size := rng.randf_range(0.03, 0.055)
				batch.lathe(caps[(shelf + k / 5) % 3], PackedVector2Array([Vector2(size, 0.0), Vector2(size * 0.85, size * 0.45), Vector2(size * 0.4, size * 0.75), Vector2(0.0001, size * 0.85)]), Transform3D(Basis.IDENTITY, spot + Vector3(0.0, y + 0.07 + tall, 0.0)), 8)
	for z: float in [-5.0, -2.6]:
		var light := OmniLight3D.new()
		light.light_color = purple
		light.light_energy = 2.2
		light.omni_range = 4.2
		light.position = Vector3(MIDDLE.x - 0.5, 1.9, z)
		room.add_child(PracticalLight.make(light, PracticalLight.Kind.STEADY))
	# Where the water and the power come from, which isn't his meter.
	GrimeKit.model(room, "plastic_jerrycan", Vector3(RIGHT - 0.4, 0.0, BACK + 1.1), 20.0)
	GrimeKit.model(room, "plastic_jerrycan", Vector3(RIGHT - 0.42, 0.0, BACK + 1.5), -15.0)
	GrimeKit.model(room, "wooden_bucket_02", Vector3(RIGHT - 0.4, 0.0, -2.2), 0.0)
	GrimeKit.model(room, "utility_box_01", Vector3(MIDDLE.x + 0.6, 1.3, FRONT - 0.12), 180.0, 1.0, false)
	MegablockKit.cable_run(room, Vector3(MIDDLE.x + 0.6, 1.5, FRONT - 0.1), Vector3(LEFT + 0.3, 2.2, -2.9), 0.25, 3)
	MegablockKit.decal(room, "puddle", Vector3(MIDDLE.x + 0.3, 0.0, -3.6), Vector3(1.8, 0.0, 1.5), 30.0)
	MegablockKit.decal(room, "dirt", Vector3(MIDDLE.x - 0.5, 0.0, -4.8), Vector3(2.0, 0.0, 1.8), 80.0)


## Six beds let by the shift, still warm.
static func _beds(room: Node3D, batch: MeshBatch) -> void:
	_lamp(room, MIDDLE.x, -3.7, WARM, 0.9, PracticalLight.Kind.FLUORESCENT)
	var blankets: Array[Color] = [Color(0.34, 0.33, 0.28), Color(0.28, 0.3, 0.34), Color(0.4, 0.3, 0.22)]
	for k in 3:
		var x := LEFT + 0.55 + k * 1.1
		FurnitureKit.bunk(room, Vector3(x, 0.0, BACK + 1.15), 0.0, blankets[k], true)
		if k < 2:
			FurnitureKit.curtain(room, Vector3(x + 0.55, 2.2, BACK), Vector3(x + 0.55, 2.2, BACK + 1.9), 1.9, Color(0.4, 0.36, 0.3))
		_words(room, "%d  %d" % [k * 2 + 1, k * 2 + 2], Vector3(x, 2.15, BACK + 0.01), 0.0, 0.14, Color(0.74, 0.68, 0.52), UnclaimedKit.STENCIL)
	# The rules, and who's on which shift.
	batch.box_at(MegablockKit.flat(Color(0.1, 0.13, 0.12)), Vector3(1.5, 0.9, 0.02), Vector3(MIDDLE.x, 1.6, FRONT - 0.01), false)
	_words(room, "0600  1  2  3\n1400  4  5  6\n2200  ALL CHANGE\nYOUR BED IS YOURS\nUNTIL IT ISN'T", Vector3(MIDDLE.x, 1.6, FRONT - 0.025), 180.0, 0.11, Color(0.78, 0.76, 0.68))
	GrimeKit.model(room, "painted_wooden_bench", Vector3(LEFT + 0.42, 0.0, -2.6), 90.0)
	for k in 4:
		for side: float in [-0.07, 0.07]:
			batch.bevel_box(MegablockKit.flat([Color(0.16, 0.11, 0.07), Color(0.1, 0.1, 0.1)][k % 2]), Vector3(0.1, 0.13, 0.27), Transform3D(Basis(Vector3.UP, 0.1 * (k % 3)), Vector3(RIGHT - 1.7 + k * 0.38 + side, 0.065, FRONT - 0.25)), 0.03, false)
	GrimeKit.model(room, "metal_trash_can", Vector3(RIGHT - 0.35, 0.0, -2.7), 0.0)


## Every clock on one wall stopped at ten past four. The others don't agree.
static func _workshop(room: Node3D, batch: MeshBatch) -> void:
	_lamp(room, MIDDLE.x + 0.3, -4.3, WARM, 1.5)
	var wood := Scenery.wood(Color(0.4, 0.28, 0.18))
	# Her bench, under the lamp, with something in pieces on it.
	batch.box_at(wood, Vector3(2.3, 0.06, 0.7), Vector3(MIDDLE.x - 0.5, 0.85, BACK + 0.4))
	for x: float in [-1.55, 0.55]:
		batch.box_at(wood, Vector3(0.08, 0.82, 0.6), Vector3(MIDDLE.x + x, 0.41, BACK + 0.4))
	GrimeKit.model(room, "desk_lamp_arm_01", Vector3(MIDDLE.x - 1.3, 0.88, BACK + 0.35), 30.0, 1.0, false)
	GrimeKit.model(room, "wooden_stool_01", Vector3(MIDDLE.x - 0.5, 0.0, BACK + 1.1), 0.0)
	var brass := MegablockKit.flat(Color(0.7, 0.52, 0.24), 0.35, 0.8)
	for k in 12:
		batch.cylinder(brass, 0.02 + 0.012 * (k % 4), 0.01, Transform3D(Basis.IDENTITY, Vector3(MIDDLE.x - 1.0 + 0.11 * k, 0.887, BACK + 0.3 + 0.09 * ((k * 2) % 3))), true, false, 12)
	for k in 9:
		_clock(batch, Vector3(MIDDLE.x - 1.5 + (k % 5) * 0.52 + (0.26 if k > 4 else 0.0), 1.55 + 0.5 * floorf(k / 5.0), BACK), 0.0, 0.17 + 0.02 * (k % 3), 4.0 + 10.0 / 60.0)
	_words(room, "04:10", Vector3(MIDDLE.x + 1.3, 2.1, BACK + 0.01), 0.0, 0.12, Color(0.72, 0.66, 0.5))
	# The wound ones, down the far wall.
	for k in 7:
		_clock(batch, Vector3(LEFT, 1.3 + 0.45 * (k % 2), BACK + 1.1 + k * 0.45), 90.0, 0.13 + 0.03 * ((k * 2) % 3), fmod(7.0 + k * 0.021, 12.0))
	_shelving(batch, Vector3(RIGHT - 0.27, 0.0, BACK + 1.2), 1.7, true)
	for shelf in SHELVES.size():
		for k in 4:
			var at := Vector3(RIGHT - 0.27, SHELVES[shelf], BACK + 0.6 + k * 0.4)
			batch.bevel_box([wood, FurnitureKit.black_iron(), brass][(shelf + k) % 3], Vector3(0.2, 0.2 + 0.05 * ((k + shelf) % 3), 0.26), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.1 + 0.025 * ((k + shelf) % 3), 0.0)), 0.02, false)
			batch.cylinder(MegablockKit.flat(Color(0.82, 0.78, 0.66), 0.5), 0.075, 0.01, Transform3D(Basis(Vector3.BACK, PI / 2.0), at + Vector3(-0.103, 0.11, 0.0)), true, false, 14)
	GrimeKit.model(room, "metal_tool_chest", Vector3(RIGHT - 0.5, 0.0, FRONT - 0.45), 180.0)
	FurnitureKit.rug(room, Vector3(MIDDLE.x, 0.0, -3.5), Vector2(1.9, 1.3), 90.0, Color(0.17, 0.08, 0.07), Color(0.3, 0.23, 0.14))


## A dial on a wall at `pos`, facing `rot` (0 is +Z), reading `hours`.
static func _clock(batch: MeshBatch, pos: Vector3, rot: float, radius: float, hours: float) -> void:
	var face := Transform3D(Basis(Vector3.UP, deg_to_rad(rot)), pos)
	var flat_on := Basis(Vector3.RIGHT, PI / 2.0)
	batch.cylinder(FurnitureKit.black_iron(), radius, 0.05, face * Transform3D(flat_on, Vector3(0.0, 0.0, 0.025)), true, false, 20)
	batch.cylinder(MegablockKit.flat(Color(0.82, 0.78, 0.66), 0.5), radius * 0.88, 0.006, face * Transform3D(flat_on, Vector3(0.0, 0.0, 0.052)), true, false, 20)
	var ink := MegablockKit.flat(Color(0.06, 0.05, 0.05), 0.5)
	for k in 12:
		var a := TAU * k / 12.0
		batch.box(ink, Vector3(0.008, radius * 0.14, 0.003), face * Transform3D(Basis(Vector3.BACK, -a), Vector3(sin(a), cos(a), 0.0) * radius * 0.75 + Vector3(0.0, 0.0, 0.056)), false)
	for hand: Array in [[hours / 12.0, 0.45, 0.016], [fmod(hours, 1.0), 0.7, 0.01]]:
		var a := TAU * float(hand[0])
		var long := radius * float(hand[1])
		batch.box(ink, Vector3(hand[2], long, 0.003), face * Transform3D(Basis(Vector3.BACK, -a), Vector3(sin(a), cos(a), 0.0) * long / 2.0 + Vector3(0.0, 0.0, 0.059)), false)


## Cages to the ceiling, and who's in them.
static func _aviary(room: Node3D, batch: MeshBatch) -> void:
	_lamp(room, MIDDLE.x + 0.3, -3.6, WARM, 1.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 121
	var wire := FurnitureKit.bright_metal()
	var wood := Scenery.wood(Color(0.46, 0.34, 0.22))
	for cage: Array in [[Vector3(LEFT + 0.42, 0.0, -5.35), Vector3(0.8, 2.25, 2.2)], [Vector3(LEFT + 0.42, 0.0, -2.9), Vector3(0.8, 2.25, 2.5)], [Vector3(MIDDLE.x + 0.48, 0.0, BACK + 0.45), Vector3(2.0, 2.0, 0.8)]]:
		var at: Vector3 = cage[0]
		var size: Vector3 = cage[1]
		batch.box_at(wood, Vector3(size.x, 0.35, size.z), at + Vector3(0.0, 0.175, 0.0), false)
		batch.box_at(wood, Vector3(size.x, 0.05, size.z), at + Vector3(0.0, size.y, 0.0), false)
		batch.add_solid(size, Transform3D(Basis.IDENTITY, at + Vector3(0.0, size.y / 2.0, 0.0)))
		for side: float in [-1.0, 1.0]:
			for end: float in [-1.0, 1.0]:
				batch.box_at(wood, Vector3(0.05, size.y, 0.05), at + Vector3(side * (size.x / 2.0 - 0.025), size.y / 2.0, end * (size.z / 2.0 - 0.025)), false)
		# Wires up the sides you can see.
		var along_z := size.z > size.x
		var long := size.z if along_z else size.x
		for k in int(long / 0.07):
			var s := -long / 2.0 + 0.05 + k * 0.07
			var foot := at + (Vector3(size.x / 2.0 - 0.02, 0.35, s) if along_z else Vector3(s, 0.35, size.z / 2.0 - 0.02))
			batch.rod(wire, 0.004, foot, foot + Vector3(0.0, size.y - 0.37, 0.0))
		for y: float in [0.9, 1.4]:
			var middle := at + (Vector3(size.x / 2.0 - 0.02, y, 0.0) if along_z else Vector3(0.0, y, size.z / 2.0 - 0.02))
			batch.box_at(wire, Vector3(0.008, 0.008, long - 0.06) if along_z else Vector3(long - 0.06, 0.008, 0.008), middle, false)
		# Perches, and birds on them.
		for level in 3:
			var y := 0.7 + level * 0.42
			var off := 0.14 * (level % 2) - 0.07
			var half := long / 2.0 - 0.04
			var a := at + (Vector3(off, y, -half) if along_z else Vector3(-half, y, off))
			var b := at + (Vector3(off, y, half) if along_z else Vector3(half, y, off))
			batch.rod(wood, 0.012, a, b)
			for k in 3:
				_bird(batch, a.lerp(b, clampf(0.2 + k * 0.3 + rng.randf_range(-0.1, 0.1), 0.08, 0.92)), rng)
	# The net, down the wall, the handle of a broom and then another broom.
	batch.rod(wood, 0.016, Vector3(RIGHT - 0.12, 0.0, -2.5), Vector3(RIGHT - 0.1, 2.1, -1.95))
	for k in 10:
		var a := TAU * k / 10.0
		var b := TAU * (k + 1) / 10.0
		batch.rod(wire, 0.008, Vector3(RIGHT - 0.1, 2.05 + sin(a) * 0.2, -1.8 + cos(a) * 0.2), Vector3(RIGHT - 0.1, 2.05 + sin(b) * 0.2, -1.8 + cos(b) * 0.2))
	GrimeKit.model(room, "wooden_bucket_01", Vector3(RIGHT - 0.5, 0.0, -2.0), 0.0)
	GrimeKit.model(room, "potted_plant_04", Vector3(MIDDLE.x + 0.5, 0.0, FRONT - 0.4), 0.0)
	for k in 26:
		batch.box(MegablockKit.flat([Color(0.72, 0.68, 0.58), Color(0.44, 0.34, 0.24), Color(0.5, 0.52, 0.54)][k % 3]), Vector3(0.05, 0.003, 0.014), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(rng.randf_range(LEFT + 1.0, RIGHT - 0.2), 0.005, rng.randf_range(BACK + 1.0, FRONT - 0.3))), false)


static func _bird(batch: MeshBatch, at: Vector3, rng: RandomNumberGenerator) -> void:
	var tone: Color = [Color(0.42, 0.3, 0.19), Color(0.5, 0.5, 0.52), Color(0.62, 0.52, 0.26), Color(0.34, 0.36, 0.3)][rng.randi() % 4]
	var coat := MegablockKit.flat(tone, 0.9)
	var turn := Transform3D(Basis(Vector3.UP, rng.randf() * TAU), at + Vector3(0.0, 0.012, 0.0))
	batch.lathe(coat, PackedVector2Array([Vector2(0.0001, 0.0), Vector2(0.03, 0.014), Vector2(0.042, 0.045), Vector2(0.034, 0.08), Vector2(0.0001, 0.1)]), turn * Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3.ZERO), 9)
	batch.lathe(coat, PackedVector2Array([Vector2(0.0001, -0.026), Vector2(0.022, -0.014), Vector2(0.027, 0.0), Vector2(0.02, 0.018), Vector2(0.0001, 0.027)]), turn * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.108, 0.05)), 9)
	batch.box(MegablockKit.flat(Color(0.82, 0.5, 0.16), 0.5), Vector3(0.01, 0.009, 0.026), turn * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.104, 0.084)), false)
	batch.box(MegablockKit.flat(tone.darkened(0.4), 0.9), Vector3(0.026, 0.008, 0.085), turn * Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0.0, 0.02, -0.055)), false)


# --- West --------------------------------------------------------------------

## Two beds, a table you'd rather not look at, and everything boiled.
static func _clinic(room: Node3D, batch: MeshBatch) -> void:
	_lamp(room, MIDDLE.x + 0.1, -3.5, COLD, 1.7)
	for k in 2:
		var x := LEFT + 0.55 + k * 1.5
		FurnitureKit.bunk(room, Vector3(x, 0.0, BACK + 1.15), 0.0, Color(0.6, 0.6, 0.55))
		FurnitureKit.curtain(room, Vector3(x + 0.72, 2.2, BACK), Vector3(x + 0.72, 2.2, BACK + 2.2), 1.9, Color(0.62, 0.66, 0.6))
	# The table, steel, with straps, and a bucket under the end that drains.
	FurnitureKit.steel_table(room, Vector3(MIDDLE.x + 0.2, 0.0, -2.25), 0.0, Vector2(1.7, 0.75), Color(0.66, 0.68, 0.66))
	for x: float in [-0.45, 0.5]:
		batch.box_at(FurnitureKit.cloth(Color(0.3, 0.2, 0.12)), Vector3(0.06, 0.012, 0.79), Vector3(MIDDLE.x + 0.2 + x, 0.79, -2.25), false)
	batch.box_at(FurnitureKit.cloth(Color(0.66, 0.66, 0.6)), Vector3(0.36, 0.06, 0.4), Vector3(MIDDLE.x + 0.85, 0.81, -2.25), false)
	GrimeKit.model(room, "wooden_bucket_02", Vector3(MIDDLE.x - 0.85, 0.0, -2.4), 0.0)
	GrimeKit.model(room, "tool_cart", Vector3(LEFT + 0.45, 0.0, -3.3), 90.0)
	GrimeKit.model(room, "painted_wooden_cabinet", Vector3(LEFT + 0.33, 0.0, -2.0), 90.0)
	FurnitureKit.wall_shelf(room, Vector3(MIDDLE.x + 0.2, 1.6, FRONT), 180.0, 1.5, true, 124)
	GrimeKit.model(room, "bleach_bottle", Vector3(RIGHT - 0.3, 0.0, FRONT - 0.2), 0.0)
	GrimeKit.model(room, "bleach_bottle", Vector3(RIGHT - 0.5, 0.0, FRONT - 0.15), 40.0)
	batch.box_at(MegablockKit.flat(Color(0.62, 0.12, 0.1)), Vector3(0.5, 0.14, 0.008), Vector3(MIDDLE.x - 1.35, 1.75, FRONT - 0.005), false)
	batch.box_at(MegablockKit.flat(Color(0.62, 0.12, 0.1)), Vector3(0.14, 0.5, 0.01), Vector3(MIDDLE.x - 1.35, 1.75, FRONT - 0.005), false)
	MegablockKit.decal(room, "dirt", Vector3(MIDDLE.x - 0.6, 0.0, -2.3), Vector3(1.2, 0.0, 1.0), 20.0)


## Everyone on the landing, with string between them.
static func _files(room: Node3D, batch: MeshBatch) -> void:
	_lamp(room, MIDDLE.x, -4.2, COLD, 1.3, PracticalLight.Kind.FLUORESCENT)
	for k in 3:
		GrimeKit.model(room, "drawer_cabinet", Vector3(LEFT + 0.4, 0.0, BACK + 0.6 + k * 0.95), 90.0)
	GrimeKit.model(room, "metal_office_desk", Vector3(MIDDLE.x + 0.7, 0.0, BACK + 0.55), 0.0)
	GrimeKit.model(room, "desk_lamp_arm_01", Vector3(MIDDLE.x + 1.25, 0.76, BACK + 0.45), -30.0, 1.0, false)
	GrimeKit.model(room, "SchoolChair_01", Vector3(MIDDLE.x + 0.7, 0.0, BACK + 1.4), 180.0)
	# The tape machine: two reels, a level, and an ear for each flat.
	var deck := Vector3(MIDDLE.x + 0.35, 0.76, BACK + 0.45)
	batch.bevel_box(FurnitureKit.gunmetal(), Vector3(0.52, 0.34, 0.24), Transform3D(Basis.IDENTITY, deck + Vector3(0.0, 0.17, 0.0)), 0.015, false)
	for side: float in [-0.12, 0.12]:
		batch.cylinder(MegablockKit.flat(Color(0.2, 0.13, 0.09), 0.4), 0.09, 0.015, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), deck + Vector3(side, 0.21, 0.128)), true, false, 18)
		batch.cylinder(FurnitureKit.bright_metal(), 0.025, 0.02, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), deck + Vector3(side, 0.21, 0.13)), true, false, 10)
	batch.box_at(MegablockKit.glow(Color(1.0, 0.2, 0.1), 3.0), Vector3(0.02, 0.02, 0.01), deck + Vector3(0.2, 0.06, 0.122), false)
	# The board. Every flat, a photograph, and who she's seen talking.
	var board := Vector3(MIDDLE.x, 1.55, FRONT - 0.02)
	batch.box_at(Scenery.wood(Color(0.44, 0.33, 0.22)), Vector3(2.5, 1.35, 0.03), board, false)
	var spots: Array[Vector3] = []
	var flats: Array[String] = ["1-02", "1-03", "1-10", "1-13", "1-16", "1-20", "1-21", "1-24", "1-28", "1-15"]
	for k in flats.size():
		var at := board + Vector3(1.0 - (k % 5) * 0.5, 0.33 - 0.62 * floorf(k / 5.0) + 0.05 * (k % 2), -0.02)
		spots.append(at)
		batch.box(MegablockKit.flat(Color(0.8, 0.77, 0.68)), Vector3(0.24, 0.3, 0.004), Transform3D(Basis(Vector3.BACK, 0.05 * (k % 3 - 1)), at), false)
		batch.box_at(MegablockKit.flat([Color(0.3, 0.27, 0.24), Color(0.42, 0.36, 0.3), Color(0.22, 0.24, 0.26)][k % 3]), Vector3(0.19, 0.18, 0.004), at + Vector3(0.0, 0.035, -0.003), false)
		_words(room, flats[k], at + Vector3(0.0, -0.1, -0.006), 180.0, 0.06, Color(0.1, 0.08, 0.08))
	var string := MegablockKit.flat(Color(0.62, 0.1, 0.08))
	for pair: Vector2i in [Vector2i(2, 9), Vector2i(2, 4), Vector2i(7, 9), Vector2i(7, 0), Vector2i(4, 7), Vector2i(3, 0), Vector2i(8, 1)]:
		batch.rod(string, 0.004, spots[pair.x] + Vector3(0.0, 0.13, -0.014), spots[pair.y] + Vector3(0.0, 0.13, -0.014))
	GrimeKit.model(room, "binder_notebook", Vector3(MIDDLE.x + 0.9, 0.76, BACK + 0.6), 10.0, 1.0, false)
	GrimeKit.model(room, "cardboard_box_01", Vector3(RIGHT - 0.4, 0.0, -2.55), 5.0)
	GrimeKit.model(room, "cardboard_box_01", Vector3(RIGHT - 0.4, 0.0, -1.95), 88.0)


## A palace of strength, built by somebody who can't lift it.
static func _gym(room: Node3D, batch: MeshBatch) -> void:
	_lamp(room, MIDDLE.x, -3.9, Color(1.0, 0.6, 0.3), 1.5)
	FurnitureKit.bench(room, Vector3(MIDDLE.x, 0.0, -4.4), 90.0, 1.8)
	var iron := FurnitureKit.black_iron()
	var bar := Vector3(MIDDLE.x, 1.05, -5.1)
	batch.rod(FurnitureKit.bright_metal(), 0.018, bar + Vector3(-1.0, 0.0, 0.0), bar + Vector3(1.0, 0.0, 0.0))
	for side: float in [-1.0, 1.0]:
		batch.box_at(iron, Vector3(0.07, 1.05, 0.07), Vector3(MIDDLE.x + side * 0.55, 0.525, -5.1))
		# Cardboard, painted black. One's been left out in the wet.
		batch.cylinder(MegablockKit.flat(Color(0.09, 0.09, 0.09)), 0.24, 0.09, Transform3D(Basis(Vector3.BACK, PI / 2.0), bar + Vector3(side * 0.82, 0.0, 0.0)), true, false, 18)
		batch.cylinder(MegablockKit.flat(Color(0.4, 0.3, 0.19)), 0.235, 0.012, Transform3D(Basis(Vector3.BACK, PI / 2.0), bar + Vector3(side * 0.87, 0.0, 0.0)), true, false, 18)
		_words(room, "200", bar + Vector3(side * 0.88, 0.1, 0.0), 90.0 * side, 0.1, Color(0.9, 0.86, 0.78), UnclaimedKit.STENCIL)
	for k in 3:
		batch.cylinder(iron, 0.07, 0.05, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(LEFT + 0.5 + k * 0.32, 0.07, FRONT - 0.3)), true, false, 12)
	FurnitureKit.banner(room, Vector3(LEFT + 0.06, 1.95, -4.0), 90.0, Color(0.3, 0.06, 0.05), Color(0.6, 0.44, 0.16), 1.0, 1.4, "KK")
	MegablockKit.wall_decal(room, "graffiti_1", Vector3(MIDDLE.x, 1.5, BACK + 0.012), Vector2(2.6, 1.4), 0.0)
	GrimeKit.model(room, "ornate_mirror_01", Vector3(MIDDLE.x - 0.6, 0.0, FRONT - 0.2), 180.0)
	GrimeKit.model(room, "metal_trash_can", Vector3(RIGHT - 0.4, 0.0, BACK + 0.5), 0.0)
	GrimeKit.model(room, "metal_stool_01", Vector3(RIGHT - 0.4, 0.0, FRONT - 0.4), 0.0)
	MegablockKit.litter(room, Vector3(MIDDLE.x, 0.0, -2.6), 1.3, 14, 128)


## Green cloth, one low light and six chairs that don't match.
static func _cards(room: Node3D, batch: MeshBatch) -> void:
	FurnitureKit.pendant_lamp(room, Vector3(MIDDLE.x + 0.1, HEIGHT, -4.3), 0.25, Color(1.0, 0.82, 0.5), 1.9, 4.8)
	var table := Vector3(MIDDLE.x + 0.1, 0.0, -4.3)
	FurnitureKit.round_table(room, table, Color(0.1, 0.3, 0.18), 0.72)
	var chairs: Array[String] = ["SchoolChair_01", "wooden_stool_01", "plastic_monobloc_chair_01", "metal_stool_02", "SchoolChair_01", "metal_stool_01"]
	for k in chairs.size():
		var a := TAU * k / 6.0 + 0.5
		var out := Vector3(sin(a), 0.0, cos(a))
		GrimeKit.model(room, chairs[k], table + out * 1.0, rad_to_deg(a) + 180.0)
		# A hand face down in front of each, and what they've got left.
		var hand := table + out * 0.48 + Vector3(0.0, 0.775, 0.0)
		for j in 3:
			batch.box(MegablockKit.flat(Color(0.5, 0.1, 0.1), 0.5), Vector3(0.06, 0.002, 0.09), Transform3D(Basis(Vector3.UP, a + 0.25 * (j - 1)), hand + Vector3(0.035 * (j - 1), 0.002 * j, 0.0)), false)
		for j in 1 + (k * 5) % 7:
			batch.cylinder(MegablockKit.flat([Color(0.7, 0.55, 0.22), Color(0.58, 0.6, 0.6)][k % 2], 0.4, 0.6), 0.016, 0.007, Transform3D(Basis.IDENTITY, hand - out * 0.13 + Vector3(0.0, 0.004 + j * 0.008, 0.0)), true, false, 10)
	GrimeKit.model(room, "chinese_cabinet", Vector3(LEFT + 0.3, 0.0, BACK + 0.55), 90.0, 0.78)
	GrimeKit.model(room, "standing_chalkboard_01", Vector3(RIGHT - 0.5, 0.0, FRONT - 0.5), 200.0)
	GrimeKit.model(room, "metal_trash_can", Vector3(RIGHT - 0.4, 0.0, BACK + 0.45), 0.0)
	_words(room, "NO NAMES\nNO CREDIT\nNO CRYING", Vector3(MIDDLE.x, 1.75, BACK + 0.01), 0.0, 0.2, Color(0.74, 0.62, 0.34), UnclaimedKit.STENCIL)
	FurnitureKit.curtain(room, Vector3(MIDDLE.x - 0.8, 2.25, FRONT - 0.06), Vector3(MIDDLE.x + 1.6, 2.25, FRONT - 0.06), 2.1, Color(0.28, 0.08, 0.08))
