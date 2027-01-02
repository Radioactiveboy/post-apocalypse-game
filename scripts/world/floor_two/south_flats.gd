class_name SouthFlats
extends RefCounted
## The flats on the south side of Floor 2 (SouthRows), where people who aren't
## Kings still live and pay for it:
##
##   2-31  Marta Voss, who sews for the Kings instead of rent
##   2-32  nobody's: something came through the ceiling from Floor 3
##   2-33  Hask Orlin, the last maintenance man, and his tools
##   2-34  what the Kings have taken off people who couldn't pay
##   2-35  three families in one room
##   2-36  Etta Dray, whose brother kept the lifts running
##   2-37  empty since last Friday

## Where somebody still sweeps.
const SWEPT: Array[String] = ["Flat2_31", "Flat2_33", "Flat2_35", "Flat2_36"]
const WARM := Color(1.0, 0.74, 0.45)


static func dress(q: SouthRows) -> void:
	for i in q.areas.size():
		match q.areas[i][1] as String:
			"2-31":
				_marta(q, i)
			"2-32":
				_hit(q, i)
			"2-33":
				_hask(q, i)
			"2-34":
				_held(q, i)
			"2-35":
				_shared(q, i)
			"2-36":
				_etta(q, i)
			"2-37":
				_gone(q, i)


## Its enamel number by the door: `pos` on the wall line, `rot` facing out
## into the corridor.
static func _number(q: SouthRows, corridor: String, number: String, pos: Vector3, rot: float) -> void:
	var out := Basis(Vector3.UP, deg_to_rad(rot)) * Vector3.BACK
	var at := pos + out * (RoomGrid.WALL / 2.0 + 0.02)
	var i := q.index_of(corridor)
	q.batch_at(i, at).box(MegablockKit.flat(Color(0.1, 0.16, 0.24), 0.35), Vector3(0.46, 0.24, 0.02), Transform3D(Basis(Vector3.UP, deg_to_rad(rot)), at), false)
	UnclaimedKit.words(q.room_root(i), number, at + out * 0.014, rot, 0.15, Color(0.86, 0.83, 0.72), UnclaimedKit.STENCIL)


## Lino or boards, and a light. Everything else is each flat's own.
static func _room(q: SouthRows, i: int, floor_material: Material, lamp_at: Vector2, color := WARM, energy := 1.5) -> void:
	q.shell(i, floor_material)
	FurnitureKit.pendant_lamp(q.room_root(i), Vector3(lamp_at.x, SouthRows.HEIGHT, lamp_at.y), 0.15, color, energy, 6.5)


## A ring, a sink and a shelf of tins, `length` 1.8 along a wall behind it.
static func _kitchen(q: SouthRows, i: int, pos: Vector3, rot: float, rng_seed: int) -> void:
	var room := q.room_root(i)
	var frame := Transform3D(Basis(Vector3.UP, deg_to_rad(rot)), pos)
	var batch := q.batch_at(i, pos)
	batch.bevel_box(FurnitureKit.paint(Color(0.34, 0.4, 0.36)), Vector3(1.8, 0.86, 0.55), frame * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.43, 0.0)), 0.02)
	batch.bevel_box(FurnitureKit.steel(), Vector3(1.86, 0.04, 0.6), frame * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.88, 0.0)), 0.01, false)
	batch.box(MegablockKit.flat(Color(0.05, 0.05, 0.05), 0.4), Vector3(0.5, 0.012, 0.36), frame * Transform3D(Basis.IDENTITY, Vector3(0.5, 0.902, 0.02)), false)
	batch.rod(FurnitureKit.bright_metal(), 0.016, frame * Vector3(0.5, 0.9, -0.2), frame * Vector3(0.5, 1.14, -0.2))
	batch.rod(FurnitureKit.bright_metal(), 0.014, frame * Vector3(0.5, 1.14, -0.2), frame * Vector3(0.5, 1.12, -0.02))
	batch.cylinder(FurnitureKit.black_iron(), 0.12, 0.05, frame * Transform3D(Basis.IDENTITY, Vector3(-0.5, 0.925, 0.0)), true, false, 14)
	batch.box(MegablockKit.glow(Color(1.0, 0.35, 0.1), 2.0), Vector3(0.12, 0.012, 0.12), frame * Transform3D(Basis.IDENTITY, Vector3(-0.5, 0.955, 0.0)), false)
	GrimeKit.model(room, "pot_enamel_01", frame * Vector3(-0.5, 0.96, 0.0), rot, 1.0, false)
	FurnitureKit.wall_shelf(room, frame * Vector3(0.0, 1.65, -0.27), rot, 1.5, true, rng_seed)


## x 15.4 .. 21.4, z 21.4 .. 27.4; door on the +Z side, x 17.4 .. 19.4.
static func _marta(q: SouthRows, i: int) -> void:
	var room := q.room_root(i)
	_room(q, i, Scenery.wood(Color(0.4, 0.32, 0.25)), Vector2(18.2, 24.0))
	_number(q, "SouthHall", "2-31", Vector3(16.9, 1.9, 27.4), 0.0)
	# The sewing table, with the Kings' rags on it by the armful.
	FurnitureKit.steel_table(room, Vector3(18.4, 0.0, 22.6), 0.0, Vector2(1.9, 0.8), Color(0.46, 0.36, 0.26))
	var batch := q.batch_at(i, Vector3(18.4, 0.0, 22.6))
	var iron := FurnitureKit.black_iron()
	var machine := Vector3(18.0, 0.78, 22.6)
	batch.bevel_box(iron, Vector3(0.42, 0.05, 0.18), Transform3D(Basis.IDENTITY, machine + Vector3(0.0, 0.025, 0.0)), 0.01, false)
	batch.bevel_box(iron, Vector3(0.08, 0.3, 0.1), Transform3D(Basis.IDENTITY, machine + Vector3(0.16, 0.18, 0.0)), 0.02, false)
	batch.bevel_box(iron, Vector3(0.4, 0.08, 0.09), Transform3D(Basis.IDENTITY, machine + Vector3(0.0, 0.31, 0.0)), 0.02, false)
	batch.rod(FurnitureKit.bright_metal(), 0.008, machine + Vector3(-0.17, 0.3, 0.0), machine + Vector3(-0.17, 0.06, 0.0))
	batch.cylinder(FurnitureKit.bright_metal(), 0.08, 0.02, Transform3D(Basis(Vector3.BACK, PI / 2.0), machine + Vector3(0.22, 0.24, 0.0)), true, false, 14)
	for k in 6:
		batch.bevel_box(FurnitureKit.cloth(BrutalistKit.KINGS_RED.darkened(0.08 * (k % 3))), Vector3(0.34, 0.04, 0.26), Transform3D(Basis(Vector3.UP, 0.12 * (k % 4) - 0.2), Vector3(18.85, 0.8 + k * 0.042, 22.55)), 0.015, false)
	GrimeKit.model(room, "wicker_basket_01", Vector3(19.8, 0.0, 22.4), 15.0)
	GrimeKit.model(room, "wooden_stool_01", Vector3(18.1, 0.0, 23.4), 0.0)
	# What's done, on a rail.
	batch = q.batch_at(i, Vector3(15.9, 0.0, 24.6))
	batch.rod(FurnitureKit.bright_metal(), 0.018, Vector3(15.95, 1.75, 23.4), Vector3(15.95, 1.75, 25.6))
	for z: float in [23.4, 25.6]:
		batch.rod(FurnitureKit.bright_metal(), 0.018, Vector3(15.95, 0.0, z), Vector3(15.95, 1.75, z))
	for k in 8:
		batch.box(FurnitureKit.cloth([BrutalistKit.KINGS_RED, Color(0.14, 0.14, 0.15), Color(0.42, 0.4, 0.36)][k % 3]), Vector3(0.42, 0.62, 0.05), Transform3D(Basis(Vector3.UP, 0.1 * (k % 3) - 0.1), Vector3(15.97, 1.4, 23.6 + k * 0.26)), false)
	batch.add_solid(Vector3(0.4, 1.8, 2.3), Transform3D(Basis.IDENTITY, Vector3(15.95, 0.9, 24.5)))
	FurnitureKit.bunk(room, Vector3(20.75, 0.0, 25.9), 180.0, Color(0.36, 0.3, 0.4))
	FurnitureKit.curtain(room, Vector3(19.75, 2.3, 24.7), Vector3(21.2, 2.3, 24.7), 2.05, Color(0.4, 0.3, 0.26))
	_kitchen(q, i, Vector3(20.95, 0.0, 23.2), -90.0, 3101)
	FurnitureKit.rug(room, Vector3(17.8, 0.0, 25.2), Vector2(2.2, 1.5), 8.0, Color(0.34, 0.14, 0.12), Color(0.62, 0.52, 0.34))
	GrimeKit.model(room, "potted_plant_04", Vector3(16.0, 0.0, 26.7), 0.0)
	GrimeKit.model(room, "hanging_picture_frame_01", Vector3(16.6, 1.6, 27.22), 180.0, 1.0, false)
	q.stash(i, "button jar", "A jar of buttons, no two the same. There's Kin at the bottom, where you'd have to want buttons to find it.", {"imperial_kin": 12, "lockpick": 1}, Vector3(19.2, 0.8, 22.7)).is_theirs = false


## x 22.4 .. 28.4, z 21.4 .. 27.4; door on the +Z side, x 24.4 .. 26.4. One
## night's work from upstairs: holes in a line across the wall, and the
## ceiling down in the corner.
static func _hit(q: SouthRows, i: int) -> void:
	var room := q.room_root(i)
	q.shell(i, GrimeMaterials.concrete_floor(RoomGrid.FLOOR_TINT))
	_number(q, "SouthHall", "2-32", Vector3(23.9, 1.9, 27.4), 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3202
	var heap := Vector3(27.0, 0.0, 23.0)
	var batch := q.batch_at(i, heap)
	for k in 20:
		var spot := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.1, 1.2)
		var s := Vector3(rng.randf_range(0.2, 0.7), rng.randf_range(0.1, 0.3), rng.randf_range(0.2, 0.6))
		batch.box(MegablockKit.concrete(), s, Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))), heap + Vector3(spot.x, s.y * 0.4 + 0.25 * maxf(0.0, 0.8 - spot.length()), spot.y)), k % 2 == 0)
	batch.box_at(MegablockKit.flat(Color(0.015, 0.015, 0.018)), Vector3(1.9, 0.02, 1.7), heap + Vector3(0.1, SouthRows.HEIGHT - 0.012, 0.1), false)
	for k in 7:
		var tip := heap + Vector3(rng.randf_range(-0.9, 1.0), SouthRows.HEIGHT, rng.randf_range(-0.8, 0.9))
		batch.rod(MegablockKit.rusted_metal(), 0.012, tip, tip + Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.7, -0.25), rng.randf_range(-0.2, 0.2)))
	# Holes across the wall and what was in the way.
	var hole := MegablockKit.flat(Color(0.02, 0.018, 0.016))
	var chip := MegablockKit.flat(Color(0.5, 0.47, 0.42), 0.95)
	for k in 16:
		var at := Vector3(22.565, 0.9 + 0.045 * k + rng.randf_range(-0.12, 0.12), 26.6 - k * 0.3)
		var turn := Basis(Vector3.BACK, PI / 2.0)
		var near := q.batch_at(i, at)
		near.cylinder(chip, rng.randf_range(0.05, 0.09), 0.012, Transform3D(turn, at), true, false, 7)
		near.cylinder(hole, 0.022, 0.018, Transform3D(turn, at), true, false, 7)
	GrimeKit.model(room, "sofa_02", Vector3(23.4, 0.0, 23.2), 100.0)
	GrimeKit.model(room, "wooden_bookshelf_worn", Vector3(27.9, 0.0, 26.0), -90.0)
	GrimeKit.model(room, "Television_01", Vector3(24.6, 0.05, 21.9), 25.0, 0.8, false)
	q.mark(i, "scorch", Vector3(28.4, 1.4, 23.2), Vector2(2.4, 2.2), -90.0)
	q.mark(i, "leak", Vector3(25.8, 2.0, 21.4), Vector2(1.6, 1.8), 0.0)
	MegablockKit.decal(room, "scorch", Vector3(26.0, 0.05, 24.2), Vector3(2.4, 0.0, 2.2), 30.0)
	MegablockKit.decal(room, "puddle", Vector3(24.6, 0.05, 25.4), Vector3(1.6, 0.0, 1.3), 60.0)
	MegablockKit.litter(room, Vector3(25.2, 0.03, 24.6), 2.2, 40, 3203)
	q.stash(i, "bookshelf", "Books, swollen shut with damp. Someone's hollowed one out, and someone else was in too much of a hurry to look.", {"imperial_kin": 9, "bandage_roll": 1, "shiv": 1}, Vector3(27.5, 0.0, 26.0)).is_theirs = false
	q.lamp(i, Vector3(24.8, SouthRows.HEIGHT - 0.1, 25.2), SouthRows.TUBE, 0.9, 6.0, PracticalLight.Kind.FLUORESCENT)
	q.glow_light(i, heap + Vector3(0.0, 2.7, 0.0), Color(0.5, 0.65, 0.95), 0.9, 4.0)


## x 7.4 .. 13.4, z 30.4 .. 36.4; door on the -Z side, x 9.4 .. 11.4.
static func _hask(q: SouthRows, i: int) -> void:
	var room := q.room_root(i)
	_room(q, i, GrimeMaterials.concrete_floor(RoomGrid.FLOOR_TINT), Vector2(10.6, 33.4))
	_number(q, "SouthHall", "2-33", Vector3(8.9, 1.9, 30.4), 180.0)
	GrimeKit.model(room, "metal_office_desk", Vector3(12.7, 0.0, 33.0), -90.0)
	GrimeKit.model(room, "desk_lamp_arm_01", Vector3(12.8, 0.76, 32.5), -120.0, 1.0, false)
	GrimeKit.model(room, "metal_stool_02", Vector3(11.7, 0.0, 33.1), 0.0)
	GrimeKit.model(room, "metal_tool_chest", Vector3(12.8, 0.0, 31.2), -90.0)
	GrimeKit.model(room, "steel_frame_shelves_01", Vector3(12.8, 0.0, 35.4), -90.0)
	# Every key to every door that isn't there any more.
	var board := Vector3(7.56, 1.65, 32.6)
	var batch := q.batch_at(i, board)
	batch.box_at(Scenery.wood(Color(0.34, 0.25, 0.17)), Vector3(0.03, 1.0, 1.6), board, false)
	for row in 4:
		for k in 9:
			if (row * 9 + k) % 5 == 3:
				continue
			var peg := board + Vector3(0.03, 0.36 - row * 0.24, -0.68 + k * 0.17)
			batch.box_at(FurnitureKit.bright_metal(), Vector3(0.03, 0.012, 0.012), peg, false)
			batch.box_at(MegablockKit.flat([Color(0.62, 0.48, 0.2), Color(0.45, 0.44, 0.42)][(row + k) % 2], 0.4, 0.7), Vector3(0.008, 0.085, 0.024), peg + Vector3(0.01, -0.05, 0.0), false)
	UnclaimedKit.words(room, "KEYS", board + Vector3(0.02, 0.62, 0.0), 90.0, 0.12, Color(0.8, 0.74, 0.58), UnclaimedKit.STENCIL)
	FurnitureKit.bunk(room, Vector3(8.0, 0.0, 35.2), 0.0, Color(0.26, 0.3, 0.34))
	_kitchen(q, i, Vector3(10.4, 0.0, 36.0), 180.0, 3301)
	FurnitureKit.rug(room, Vector3(10.0, 0.0, 33.4), Vector2(1.8, 1.2), 0.0, Color(0.2, 0.24, 0.22), Color(0.5, 0.46, 0.34))
	# The floor on a wall: every pipe on it, in four colours of pencil.
	batch.box_at(MegablockKit.flat(Color(0.62, 0.58, 0.46), 0.95), Vector3(1.5, 0.95, 0.012), Vector3(12.4, 1.7, 30.57), false)
	for k in 9:
		var tone: Color = [Color(0.5, 0.12, 0.1), Color(0.12, 0.2, 0.42), Color(0.16, 0.34, 0.2), Color(0.1, 0.1, 0.1)][k % 4]
		batch.box_at(MegablockKit.flat(tone), Vector3(0.3 + 0.12 * ((k * 3) % 7), 0.012, 0.014), Vector3(12.4 - 0.2 + 0.05 * k, 1.33 + k * 0.09, 30.572), false)
	q.stash(i, "tool chest", "Oiled, sorted and labelled in a hand that's got smaller over the years. You could build a floor out of this.", {"soldering_iron": 1, "copper_coil": 1, "lockpick": 2}, Vector3(12.4, 0.0, 31.3), 1).is_theirs = false


## x 14.4 .. 20.4, z 30.4 .. 36.4; door on the -Z side, x 16.4 .. 18.4.
static func _held(q: SouthRows, i: int) -> void:
	var room := q.room_root(i)
	q.shell(i, GrimeMaterials.concrete_floor(RoomGrid.FLOOR_TINT))
	_number(q, "SouthHall", "2-34", Vector3(15.9, 1.9, 30.4), 180.0)
	q.painted(i, "kings_held", Vector3(17.4, 1.9, 36.4), 2.2, 180.0)
	q.mark(i, "kings_crown", Vector3(20.4, 1.8, 32.0), Vector2(1.4, 1.26), -90.0)
	# Other people's homes, in a heap.
	for entry: Array in [
		["vintage_wooden_drawer_01", 14.95, 32.0, 90.0], ["chinese_screen_panels", 15.1, 33.9, 70.0], ["ornate_mirror_01", 14.9, 35.2, 80.0], ["sofa_02", 16.2, 35.8, 180.0],
		["Television_01", 18.9, 35.7, 200.0], ["vintage_suitcase", 19.6, 34.6, 30.0], ["painted_wooden_bench", 19.8, 33.0, -90.0], ["wooden_bookshelf_worn", 18.4, 36.1, 180.0],
		["SchoolChair_01", 15.9, 34.4, 140.0], ["wicker_basket_01", 16.2, 33.0, 10.0], ["wooden_lantern_01", 19.7, 31.2, 0.0],
	]:
		GrimeKit.model(room, entry[0], Vector3(entry[1], 0.0, entry[2]), entry[3])
	for k in 5:
		MegablockKit.crate(room, Vector3(17.6 + (k % 2) * 1.0, 0.0 if k < 2 else 0.62, 34.6 - (k / 4) * 0.4), k * 13.0, "plastic" if k % 2 else "cardboard")
		if k == 3:
			break
	var batch := q.batch_at(i, Vector3(17.4, 0.0, 34.0))
	# A tag on each, so they know what to say it'll cost.
	for at: Vector3 in [Vector3(15.3, 0.8, 32.1), Vector3(16.4, 0.7, 35.3), Vector3(19.4, 0.6, 34.4), Vector3(19.5, 0.6, 33.1)]:
		batch.box(MegablockKit.flat(Color(0.75, 0.68, 0.5), 0.95), Vector3(0.12, 0.17, 0.006), Transform3D(Basis.from_euler(Vector3(0.0, at.x, 0.15)), at), false)
	MegablockKit.litter(room, Vector3(17.2, 0.03, 32.6), 1.8, 18, 3401)
	q.stash(i, "taken goods", "Clocks, rings, a good coat, somebody's teeth. Each with a tag on it: a flat number, and a sum that's been crossed out and made bigger.", {"imperial_kin": 22, "wrist_chrono": 1, "brass_lighter": 1}, Vector3(17.5, 0.0, 34.0), 2)
	q.lamp(i, Vector3(17.4, SouthRows.HEIGHT - 0.1, 33.0), SouthRows.SODIUM, 1.3, 6.5)


## x 21.4 .. 28.4, z 30.4 .. 36.4; door on the -Z side, x 23.4 .. 25.4.
static func _shared(q: SouthRows, i: int) -> void:
	var room := q.room_root(i)
	_room(q, i, Scenery.wood(Color(0.36, 0.3, 0.24)), Vector2(24.8, 33.0))
	_number(q, "SouthHall", "2-35", Vector3(22.9, 1.9, 30.4), 180.0)
	for k in 3:
		FurnitureKit.bunk(room, Vector3(22.5 + k * 2.4, 0.0, 35.2), 0.0, [Color(0.4, 0.34, 0.22), Color(0.24, 0.32, 0.36), Color(0.38, 0.2, 0.18)][k], true)
		if k < 2:
			FurnitureKit.curtain(room, Vector3(23.7 + k * 2.4, 2.3, 34.0), Vector3(23.7 + k * 2.4, 2.3, 36.2), 2.0, [Color(0.42, 0.38, 0.28), Color(0.3, 0.22, 0.24)][k])
	_kitchen(q, i, Vector3(27.95, 0.0, 32.2), -90.0, 3501)
	var table := Vector3(24.6, 0.0, 32.8)
	FurnitureKit.round_table(room, table, Color(0.36, 0.28, 0.2), 0.55)
	GrimeKit.model(room, "SchoolChair_01", table + Vector3(-1.0, 0.0, 0.2), 80.0)
	GrimeKit.model(room, "folding_wooden_stool", table + Vector3(0.4, 0.0, -0.95), 200.0)
	GrimeKit.model(room, "wooden_bowl_02", table + Vector3(0.1, 0.78, 0.1), 0.0, 1.0, false)
	FurnitureKit.rug(room, table, Vector2(2.8, 2.0), 0.0, Color(0.18, 0.24, 0.26), Color(0.55, 0.44, 0.28))
	GrimeKit.model(room, "vintage_suitcase", Vector3(21.9, 0.0, 33.2), 90.0)
	GrimeKit.model(room, "vintage_suitcase", Vector3(21.95, 0.42, 33.2), 84.0, 0.85, false)
	GrimeKit.model(room, "wall_clock", Vector3(22.2, 2.2, 30.58), 0.0, 1.0, false)
	# Heights up the wall by the door, three hands' worth.
	var batch := q.batch_at(i, Vector3(26.4, 0.0, 30.7))
	for k in 11:
		batch.box_at(MegablockKit.flat([Color(0.1, 0.1, 0.12), Color(0.4, 0.1, 0.08), Color(0.12, 0.22, 0.4)][k % 3]), Vector3(0.16, 0.009, 0.006), Vector3(26.1 + 0.2 * (k % 3), 0.72 + k * 0.066, 30.556), false)
	q.stash(i, "suitcase", "Packed, and kept packed. Three sets of clothes, three tins, and a map of a floor with grass on it.", {"canned_food": 2, "imperial_kin": 8}, Vector3(22.2, 0.0, 33.2)).is_theirs = false


## x -20.6 .. -13.6, z 21.4 .. 27.4; door on the +X side, z 23.4 .. 25.4.
static func _etta(q: SouthRows, i: int) -> void:
	var room := q.room_root(i)
	_room(q, i, Scenery.wood(Color(0.42, 0.34, 0.26)), Vector2(-16.8, 24.6))
	_number(q, "WestWay", "2-36", Vector3(-13.6, 1.9, 22.9), 90.0)
	FurnitureKit.bunk(room, Vector3(-19.9, 0.0, 26.2), 180.0, Color(0.3, 0.36, 0.3))
	FurnitureKit.curtain(room, Vector3(-20.4, 2.3, 24.9), Vector3(-18.9, 2.3, 24.9), 2.05, Color(0.32, 0.36, 0.34))
	_kitchen(q, i, Vector3(-20.15, 0.0, 23.2), 90.0, 3601)
	GrimeKit.model(room, "sofa_02", Vector3(-17.2, 0.0, 26.7), 180.0)
	GrimeKit.model(room, "small_wooden_table_01", Vector3(-17.2, 0.0, 25.3), 0.0)
	GrimeKit.model(room, "vintage_electric_kettle", Vector3(-17.1, 0.5, 25.3), 30.0, 1.0, false)
	FurnitureKit.rug(room, Vector3(-17.0, 0.0, 25.0), Vector2(2.8, 1.9), 0.0, Color(0.26, 0.12, 0.12), Color(0.66, 0.54, 0.32))
	GrimeKit.model(room, "wooden_bookshelf_worn", Vector3(-14.1, 0.0, 26.7), -90.0)
	GrimeKit.model(room, "ceramic_vase_01", Vector3(-14.2, 0.0, 22.2), 0.0)
	# Her brother's: the brass indicator off the middle lift, his lamp and his picture.
	var dial := Vector3(-16.6, 1.75, 21.68)
	var batch := q.batch_at(i, dial)
	var brass := MegablockKit.flat(Color(0.66, 0.48, 0.2), 0.35, 0.8)
	batch.box_at(Scenery.wood(Color(0.24, 0.17, 0.11)), Vector3(1.3, 0.78, 0.04), dial, false)
	for k in 13:
		var a := PI * k / 12.0
		var tick := dial + Vector3(cos(a) * 0.48, -0.22 + sin(a) * 0.48, 0.03)
		batch.box(brass, Vector3(0.07, 0.014, 0.012), Transform3D(Basis(Vector3.BACK, a), tick), false)
	batch.rod(brass, 0.012, dial + Vector3(0.0, -0.22, 0.04), dial + Vector3(-0.27, 0.12, 0.04))
	batch.cylinder(brass, 0.045, 0.03, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), dial + Vector3(0.0, -0.22, 0.04)), true, false, 14)
	GrimeKit.model(room, "small_wooden_table_01", Vector3(-16.6, 0.0, 22.05), 0.0)
	GrimeKit.model(room, "wooden_lantern_01", Vector3(-16.85, 0.5, 22.05), 0.0, 0.6, false)
	UnclaimedKit.candle(batch, Vector3(-16.35, 0.5, 22.1), 0.09)
	GrimeKit.model(room, "hanging_picture_frame_01", Vector3(-15.4, 1.7, 21.72), 0.0, 1.0, false)
	q.stash(i, "bookshelf", "Lift inspection logs, a whole career of them, in order. Behind 0962 there's an envelope.", {"imperial_kin": 15}, Vector3(-14.5, 0.0, 26.6)).is_theirs = false


## x -10.6 .. -5.6, z 21.4 .. 27.4; door on the -X side, z 23.4 .. 25.4.
static func _gone(q: SouthRows, i: int) -> void:
	var room := q.room_root(i)
	q.shell(i, Scenery.wood(Color(0.38, 0.31, 0.25)))
	_number(q, "WestWay", "2-37", Vector3(-10.6, 1.9, 22.9), -90.0)
	q.painted(i, "kings_rents", Vector3(-8.1, 1.9, 27.4), 2.4, 180.0)
	q.mark(i, "kings_tax", Vector3(-5.6, 1.6, 23.6), Vector2(1.9, 1.2), -90.0)
	# Cleaner patches where the furniture was, and what wasn't worth taking.
	var batch := q.batch_at(i, Vector3(-8.0, 0.0, 24.4))
	for k in 4:
		var at: Vector3 = [Vector3(-6.2, 0.028, 26.4), Vector3(-9.6, 0.028, 26.6), Vector3(-6.3, 0.028, 22.6), Vector3(-9.0, 0.028, 22.2)][k]
		batch.box_at(Scenery.wood(Color(0.5, 0.42, 0.33)), [Vector3(1.0, 0.004, 1.9), Vector3(1.4, 0.004, 0.6), Vector3(0.9, 0.004, 1.2), Vector3(1.6, 0.004, 0.6)][k], at, false)
	KingsBarrack.mattress(batch, Transform3D(Basis(Vector3.UP, 0.5), Vector3(-7.0, 0.0, 25.4)), Color(0.36, 0.34, 0.28))
	GrimeKit.model(room, "SchoolChair_01", Vector3(-9.4, 0.0, 23.0), 215.0)
	GrimeKit.model(room, "cardboard_box_01", Vector3(-6.3, 0.0, 22.4), 25.0)
	GrimeKit.model(room, "wicker_basket_01", Vector3(-9.7, 0.0, 26.8), 0.0)
	MegablockKit.litter(room, Vector3(-8.0, 0.03, 24.6), 1.9, 34, 3701)
	q.stash(i, "loose board", "One floorboard's been up and down more than the rest. Whoever lived here never got the chance to come back for it.", {"imperial_kin": 26, "bandage_roll": 1}, Vector3(-9.0, 0.0, 22.3)).is_theirs = false
	q.lamp(i, Vector3(-8.1, SouthRows.HEIGHT - 0.1, 24.4), SouthRows.TUBE, 0.8, 6.0, PracticalLight.Kind.FLUORESCENT)
