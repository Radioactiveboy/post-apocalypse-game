class_name BoyzQuarter
extends RefCounted
## Where Jakob's Boyz come from, and where the ones who aren't shooting at
## Kings still live: the north-west corner of the plant deck (NorthDeck), by
## the stair, the lifts and the boilers. They've welded the galleries shut
## either side of it. It's the warmest place in the block and the only part of
## Floor 4 with anybody in it who'll say hello.
##
## People are BoyzCrew's.

## Off number two's shell, rolled up against the wall.
const BOILER_HOOP := PlantKit.BOILER_RADIUS
const GREEN := BoyzFront.GREEN
const SODIUM := KingsQuarter.SODIUM
const TUBE := KingsQuarter.TUBE
const WARM := Color(1.0, 0.62, 0.32)
## [area, x, z, colour, energy, kind].
const LAMPS: Array = [
	["Mess", -1.6, 24.6, SODIUM, 1.5, PracticalLight.Kind.STEADY],
	["Mess", 1.8, 29.6, SODIUM, 1.5, PracticalLight.Kind.STEADY],
	["LiftHall", 0.4, 37.0, TUBE, 1.2, PracticalLight.Kind.FLUORESCENT],
	["LiftLobby", 0.0, 42.9, GREEN, 1.0, PracticalLight.Kind.FLUORESCENT],
	["Bunks", -8.0, 24.8, SODIUM, 1.2, PracticalLight.Kind.STEADY],
	["Bunks", -8.4, 31.4, WARM, 0.9, PracticalLight.Kind.STEADY],
	["Wash", -8.0, 38.0, TUBE, 1.3, PracticalLight.Kind.FLUORESCENT],
	["Row", 9.4, 29.4, SODIUM, 1.0, PracticalLight.Kind.STEADY],
	["Row", 17.6, 29.4, GREEN, 0.9, PracticalLight.Kind.FLUORESCENT],
	["Control", 8.6, 33.8, GREEN, 1.1, PracticalLight.Kind.STEADY],
	["Pantry", 8.8, 39.4, TUBE, 1.1, PracticalLight.Kind.STEADY],
	["Hatch", 15.0, 47.2, Color(1.0, 0.3, 0.15), 0.9, PracticalLight.Kind.STEADY],
]
const BUNKS: Array = [
	# x, z, turn, double.
	[-11.35, 22.4, 90.0, true], [-11.35, 25.0, 90.0, true], [-11.35, 27.6, 90.0, false], [-11.35, 31.4, 90.0, true], [-11.35, 34.1, 90.0, true],
	[-4.85, 22.4, -90.0, true], [-4.85, 31.6, -90.0, true], [-4.85, 34.1, -90.0, false],
]


static func dress(q: NorthDeck) -> void:
	for entry: Array in LAMPS:
		q.lamp(q.index_of(entry[0]), Vector3(entry[1], q.height(q.index_of(entry[0])) - 0.1, entry[2]), entry[3], entry[4], 7.5, entry[5])
	_mess(q)
	_lifts(q)
	_bunks(q)
	_wash(q)
	_jakobs(q)
	_little_ones(q)
	_tallow(q)
	_row(q)
	_control(q)
	_pantry(q)
	_heat(q)
	_hatch(q)


## x -3.6 .. 4.4, z 21.4 .. 33.4. In off the gallery, straight into dinner.
static func _mess(q: NorthDeck) -> void:
	var i := q.index_of("Mess")
	var room := q.room_root(i)
	var rng := RandomNumberGenerator.new()
	rng.seed = 402
	for k in 2:
		var z := 24.6 + k * 2.75
		var batch := q.batch_at(i, Vector3(2.5, 0.0, z))
		PlantFittings.table(batch, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(2.5, 0.0, z)), Vector2(2.3, 0.9))
		for x: float in [1.75, 3.25]:
			PlantFittings.form(batch, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(x, 0.0, z)), 2.1)
		# A place for everybody, and a few who aren't coming.
		for n in 6:
			var at := Vector3(2.5 + (0.27 if n % 2 == 0 else -0.27), 0.78, z - 0.75 + (n / 2) * 0.75)
			GrimeKit.model(room, "wooden_bowl_02", at, n * 40.0, 1.3, false)
			PlantFittings.mug(batch, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), at + Vector3(rng.randf_range(-0.05, 0.05), 0.0, 0.17)), [Color(0.5, 0.49, 0.44), Color(0.16, 0.28, 0.25), Color(0.42, 0.2, 0.14)][n % 3])
		GrimeKit.model(room, "russian_food_cans_01", Vector3(2.55, 0.78, z + 0.38), k * 70.0, 1.0, false)
	GrimeKit.model(room, "pot_enamel_01", Vector3(2.5, 0.78, 24.2), 20.0, 1.4, false)
	# The range is a boiler door off number two, over a gas ring.
	var stove := Vector3(-2.96, 0.0, 30.9)
	FurnitureKit.cooking_range(room, stove, 90.0, 2.4, 3, true, NorthDeck.HEIGHT)
	GrimeKit.model(room, "pot_enamel_01", stove + Vector3(0.0, 0.94, 0.8), 70.0, 1.7, false)
	GrimeKit.model(room, "pot_enamel_01", stove + Vector3(0.0, 0.94, 0.0), 250.0, 1.2, false)
	var kitchen := q.batch_at(i, Vector3(-3.0, 0.0, 29.0))
	PlantFittings.table(kitchen, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-3.0, 0.0, 25.2)), Vector2(1.9, 0.7), Color(0.5, 0.42, 0.34))
	GrimeKit.model(room, "sweet_potato", Vector3(-3.0, 0.86, 25.5), 30.0, 1.6, false)
	GrimeKit.model(room, "sweet_potato", Vector3(-2.85, 0.86, 25.62), 110.0, 1.6, false)
	GrimeKit.model(room, "wicker_basket_01", Vector3(-3.05, 0.78, 24.8), 80.0, 1.3, false)
	GrimeKit.model(room, "multi_cleaner_5_litre", Vector3(-3.2, 0.8, 25.95), 90.0, 1.0, false)
	FurnitureKit.wall_shelf(room, Vector3(-3.45, 1.62, 25.2), 90.0, 1.7, true, 401)
	GrimeKit.model(room, "wooden_bucket_02", Vector3(-3.05, 0.0, 29.3), 0.0)
	GrimeKit.model(room, "trashbag", Vector3(-2.9, 0.0, 32.8), 130.0)
	# Round the barrel: a sofa, two stools, and a tyre with a board on it.
	GrimeKit.burn_barrel(room, Vector3(-2.3, 0.0, 22.5))
	GrimeKit.model(room, "sofa_02", Vector3(3.75, 0.0, 22.5), -90.0)
	GrimeKit.model(room, "wooden_stool_01", Vector3(-3.05, 0.0, 23.3), 10.0)
	GrimeKit.model(room, "korean_fire_extinguisher_01", Vector3(-3.2, 0.0, 28.85), 90.0)
	PlantFittings.radiator(q.batch_at(i, Vector3(4.2, 0.0, 31.0)), Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(4.25, 0.0, 31.4)), 11)
	PlantFittings.coats(q.batch_at(i, Vector3(4.2, 0.0, 32.6)), Transform3D(Basis(Vector3.UP, PI), Vector3(3.3, 1.75, 33.25)), 1.7, 4, 403)
	q.painted(i, "night_stew", Vector3(-3.6, 2.45, 32.75), 0.8, 90.0)
	q.painted(i, "night_boyz_home", Vector3(4.4, 1.95, 23.1), 2.4, -90.0)
	q.painted(i, "boyz_running", Vector3(4.4, 1.9, 26.4), 2.4, -90.0)
	q.painted(i, "night_rota", Vector3(4.4, 1.85, 31.4), 1.5, -90.0)
	q.stash(i, "tin box", "The mess kitty. Everybody puts in, and everybody knows to the chit what's in it.", {"imperial_kin": 14, "canned_food": 1}, Vector3(3.9, 0.0, 32.75)).is_theirs = false
	MegablockKit.crate(room, Vector3(3.95, 0.0, 32.85), 8.0, "plastic")
	q.hook(i, "atmo_dust", Vector3(0.4, 1.6, 27.4), {"extents": q.world_extents(Vector3(3.8, 1.5, 5.8)), "strength": 0.7})
	q.hook(i, "atmo_steam_vent", stove + Vector3(0.0, 1.0, 0.0), {"direction": Vector3.UP, "strength": 0.35})


## The hall to the lifts, and the lobby: kept clear, as on every floor.
static func _lifts(q: NorthDeck) -> void:
	var hall := q.index_of("LiftHall")
	var room := q.room_root(hall)
	# A month's barricade, stacked and ready to go across.
	for k in 3:
		MegablockKit.crate(room, Vector3(3.7, 0.0, 34.25 + k * 1.28), 90.0 + [3.0, -4.0, 2.0][k], "cargo")
	MegablockKit.crate(room, Vector3(3.72, 1.0, 34.85), 92.0, "cargo")
	MegablockKit.crate(room, Vector3(3.7, 1.0, 36.6), 84.0, "military")
	GrimeKit.model(room, "hand_truck", Vector3(-3.1, 0.0, 34.2), 90.0)
	GrimeKit.model(room, "barrel_03", Vector3(-3.05, 0.0, 35.0), 20.0)
	GrimeKit.model(room, "barrel_03", Vector3(-3.05, 0.0, 40.95), 70.0)
	var west := q.batch_at(hall, Vector3(-3.4, 0.0, 36.0))
	PlantFittings.form(west, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-3.2, 0.0, 36.4)), 1.5)
	PlantFittings.conduit(west, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-3.45, 0.0, 40.95)), 1.45, NorthDeck.HEIGHT, true)
	PlantFittings.board(q.batch_at(hall, Vector3(4.2, 0.0, 41.0)), Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(4.25, 1.6, 37.85)), Vector2(0.9, 0.9), 404)
	q.painted(hall, "boyz_mark", Vector3(-3.6, 1.8, 35.9), 1.7, 90.0)
	q.painted(hall, "night_plant", Vector3(4.4, 2.35, 36.3), 1.5, -90.0)
	var i := q.index_of("LiftLobby")
	var face := LiftCore.FRONT_Z - RoomGrid.WALL / 2.0
	var frame := PlantFittings.enamel(Color(0.17, 0.19, 0.18), 0.3)
	var door := PlantFittings.enamel(Color(0.36, 0.33, 0.25), 0.35, 0.42)
	# Lift 1 has a landing of its own (LiftLanding), chain and all.
	LiftLanding.place(q, "4", Transform3D(Basis.IDENTITY, Vector3(LiftCore.ACROSS[0], 0.0, LiftCore.FRONT_Z)), true)
	for k in range(1, LiftCore.ACROSS.size()):
		var x := LiftCore.ACROSS[k]
		var batch := q.batch_at(i, Vector3(x, 0.0, face))
		for s: float in [-1.0, 1.0]:
			batch.box_at(frame, Vector3(0.26, 2.9, 0.14), Vector3(x + s * (LiftCore.WIDTH / 2.0 - 0.13), 1.45, face - 0.07), false)
			# Doors shut, and chained. Nobody's plated these: this is where you'd mend them from.
			var leaf := Vector3(x + s * (LiftCore.WIDTH / 4.0 - 0.13), 1.35, face - 0.03)
			var wide := LiftCore.WIDTH / 2.0 - 0.27
			batch.box_at(door, Vector3(wide, 2.7, 0.05), leaf, false)
			# Pressed panels in it, a kick plate, and the rubber down the middle.
			for y: float in [-0.42, 0.72]:
				batch.bevel_box(door, Vector3(wide - 0.2, 1.0, 0.02), Transform3D(Basis.IDENTITY, leaf + Vector3(0.0, y, -0.03)), 0.008, false)
			batch.box_at(FurnitureKit.bright_metal(), Vector3(wide - 0.04, 0.22, 0.012), leaf + Vector3(0.0, -1.1, -0.03), false)
			batch.box_at(MegablockKit.flat(Color(0.03, 0.03, 0.03)), Vector3(0.025, 2.7, 0.06), Vector3(x + s * 0.0125, 1.35, face - 0.03), false)
		batch.box_at(frame, Vector3(LiftCore.WIDTH, 0.3, 0.14), Vector3(x, 2.85, face - 0.07), false)
		# Where it says what floor the car's on. It doesn't.
		batch.bevel_box(FurnitureKit.black_iron(), Vector3(0.56, 0.2, 0.05), Transform3D(Basis.IDENTITY, Vector3(x, 2.86, face - 0.16)), 0.012, false)
		for n in 3:
			batch.cylinder(MegablockKit.flat(Color(0.16, 0.07, 0.03), 0.2), 0.045, 0.02, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x - 0.16 + n * 0.16, 2.86, face - 0.19)), true, false, 14)
		batch.box_at(MegablockKit.hazard_stripes(), Vector3(LiftCore.WIDTH - 0.5, 0.16, 0.02), Vector3(x, 0.1, face - 0.065), false)
		for n in 9:
			batch.box(FurnitureKit.bright_metal(), Vector3(0.09, 0.05, 0.03), Transform3D(Basis(Vector3.BACK, 0.9 if n % 2 == 0 else -0.5), Vector3(x - 0.3 + n * 0.075, 1.25 - sin(n * PI / 8.0) * 0.1, face - 0.075)), false)
	q.mark(i, "boyz_lift", Vector3(0.0, 2.2, LiftCore.FRONT_Z - 0.09), RoomGrid.painted_size("boyz_lift", 1.7), 180.0)


## x -12.6 .. -3.6, z 21.4 .. 35.4. Two flats with the wall out, and a bed for
## everybody who's gone down to three as well as everybody who hasn't.
static func _bunks(q: NorthDeck) -> void:
	var i := q.index_of("Bunks")
	var room := q.room_root(i)
	var rng := RandomNumberGenerator.new()
	rng.seed = 411
	KingsBarrack.broken_wall(q, i, [Vector2(-12.2, 29.4), Vector2(-4.0, 29.4), [Vector2(0.0, 2.2), Vector2(6.4, 8.2)], Color(0.34, 0.44, 0.4), Color(0.5, 0.42, 0.32)], rng)
	for k in BUNKS.size():
		var bunk: Array = BUNKS[k]
		FurnitureKit.bunk(room, Vector3(bunk[0], 0.0, bunk[1]), bunk[2], BoyzFront.BLANKETS[k % 4], bunk[3])
	# Jackets on nails and boots under, one lot per bed. Some of them have been
	# there a month.
	for z: float in [23.7, 26.3, 28.5, 32.75]:
		var wall := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-12.45, 1.8, z))
		PlantFittings.coat(q.batch_at(i, wall.origin), wall, PlantFittings.COATS[int(z) % 5], rng)
	for k in BUNKS.size():
		var out := 1.25 if float(BUNKS[k][0]) < -8.0 else -1.25
		var foot := Vector3(float(BUNKS[k][0]) + out, 0.0, float(BUNKS[k][1]) + rng.randf_range(-0.3, 0.3))
		if k != 6:
			PlantFittings.boots(q.batch_at(i, foot), Transform3D(Basis(Vector3.UP, rng.randf_range(0.9, 2.2)), foot))
	GrimeKit.model(room, "painted_wooden_cabinet", Vector3(-4.38, 0.0, 29.95), 180.0)
	PlantFittings.radiator(q.batch_at(i, Vector3(-5.0, 0.0, 35.0)), Transform3D(Basis(Vector3.UP, PI), Vector3(-6.3, 0.0, 35.25)), 12)
	PlantFittings.board(q.batch_at(i, Vector3(-3.9, 0.0, 24.6)), Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(-3.75, 1.6, 24.8)), Vector2(1.5, 1.0), 412)
	# Cards, and what they're playing for.
	for k in 14:
		var a := k * 2.4
		PlantFittings.paper(q.batch_at(i, Vector3(-8.0, 0.0, 25.2)), Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -PI / 2.0), Vector3(-8.0 + cos(a) * 0.05 * sqrt(float(k)), 0.784 + 0.0012 * k, 25.2 + sin(a) * 0.09 * sqrt(float(k)))), Vector2(0.06, 0.09), Color(0.72, 0.7, 0.62), rng)
	FurnitureKit.rug(room, Vector3(-8.0, 0.0, 25.2), Vector2(3.4, 2.4), 4.0, Color(0.16, 0.3, 0.27), Color(0.55, 0.5, 0.4))
	FurnitureKit.round_table(room, Vector3(-8.0, 0.0, 25.2), Color(0.34, 0.25, 0.16))
	for at: Array in [[-8.9, 25.0, 80.0], [-7.2, 25.7, -60.0], [-8.1, 24.3, 10.0]]:
		GrimeKit.model(room, "metal_stool_02", Vector3(at[0], 0.0, at[1]), at[2])
	FurnitureKit.locker_bank(room, Vector3(-8.0, 0.0, 21.95), 0.0, 5, Color(0.3, 0.38, 0.35), 1)
	GrimeKit.model(room, "wooden_crate_01", Vector3(-10.0, 0.0, 34.9), 180.0)
	# The set, on its own table, and two seats saved.
	GrimeKit.model(room, "small_wooden_table_01", Vector3(-8.0, 0.0, 29.95), 180.0)
	GrimeKit.model(room, "Television_01", Vector3(-8.0, 0.53, 29.95), 0.0, 0.9, false)
	GrimeKit.model(room, "sofa_02", Vector3(-8.0, 0.0, 32.1), 180.0)
	q.painted(i, "night_bunks", Vector3(-5.9, 2.2, 35.4), 2.3, 180.0)
	q.painted(i, "boyz_tag", Vector3(-12.6, 2.45, 33.2), 1.6, 90.0)
	q.stash(i, "footlocker", "Socks, a green scarf and a letter to somebody called Dot that gets as far as 'we had to'.", {"imperial_kin": 9, "bandage_roll": 1}, Vector3(-9.85, 0.0, 31.4)).is_theirs = false
	MegablockKit.crate(room, Vector3(-9.85, 0.0, 31.4), 84.0, "military")
	q.stash(i, "empty bed", "Made up tight, boots under it. He went down to three the first night. They keep his bed.", {"pistol_rounds": 6, "brass_lighter": 1}, Vector3(-5.9, 0.0, 31.6)).is_theirs = false
	q.hook(i, "atmo_dust", Vector3(-8.0, 1.6, 28.4), {"extents": q.world_extents(Vector3(4.3, 1.5, 6.8)), "strength": 0.7})


## x -12.6 .. -3.6, z 35.4 .. 40.4. The hot water's the good bit of living here.
static func _wash(q: NorthDeck) -> void:
	var i := q.index_of("Wash")
	var room := q.room_root(i)
	var batch := q.batch_at(i, Vector3(-9.0, 0.0, 40.0))
	batch.quad(BoozerKit.tiles(Color(0.42, 0.5, 0.44)), Vector2(8.6, 1.5), Transform3D(Basis(Vector3.UP, PI), Vector3(-8.1, 0.95, 40.21)))
	# One long trough, enamelled, on brick piers, with its waste under.
	var white := PlantFittings.enamel(Color(0.46, 0.47, 0.44), 0.0, 0.3)
	for z: float in [39.63, 40.16]:
		batch.bevel_box(white, Vector3(5.2, 0.28, 0.05), Transform3D(Basis.IDENTITY, Vector3(-9.2, 0.82, z)), 0.02, false)
	for x: float in [-11.78, -6.62]:
		batch.bevel_box(white, Vector3(0.05, 0.28, 0.56), Transform3D(Basis.IDENTITY, Vector3(x, 0.82, 39.9)), 0.02, false)
	batch.box_at(white, Vector3(5.16, 0.04, 0.52), Vector3(-9.2, 0.72, 39.9), false)
	batch.box_at(MegablockKit.flat(Color(0.1, 0.13, 0.12), 0.05, 0.2), Vector3(5.1, 0.005, 0.48), Vector3(-9.2, 0.765, 39.9), false)
	batch.add_solid(Vector3(5.2, 0.96, 0.6), Transform3D(Basis.IDENTITY, Vector3(-9.2, 0.48, 39.9)))
	for x: float in [-11.5, -9.2, -6.9]:
		batch.box_at(PlantFittings.brick(), Vector3(0.24, 0.7, 0.46), Vector3(x, 0.35, 39.9), false)
	batch.rod(FloorGrime.iron(Color(0.45, 0.42, 0.4)), 0.05, Vector3(-11.4, 0.5, 40.05), Vector3(-6.0, 0.4, 40.05), true)
	batch.rod(FloorGrime.iron(Color(0.45, 0.42, 0.4)), 0.05, Vector3(-6.0, 0.4, 40.05), Vector3(-6.0, 0.0, 40.05), true)
	batch.rod(FloorGrime.iron(Color(0.5, 0.42, 0.34)), 0.025, Vector3(-11.9, 1.22, 40.17), Vector3(-6.4, 1.22, 40.17), true)
	for k in 5:
		var x := -11.3 + k * 1.05
		batch.rod(FurnitureKit.bright_metal(), 0.016, Vector3(x, 1.22, 40.17), Vector3(x, 1.18, 39.92), true)
		batch.rod(FurnitureKit.bright_metal(), 0.014, Vector3(x, 1.18, 39.92), Vector3(x, 1.08, 39.92), true)
		batch.cylinder(BoozerKit.brass(), 0.03, 0.02, Transform3D(Basis.IDENTITY, Vector3(x, 1.26, 40.02)), true, false, 8)
		PlantFittings.mirror(batch, Transform3D(Basis(Vector3.UP, PI), Vector3(x, 1.75, 40.24)), Vector2(0.44, 0.56))
	for k in 3:
		GrimeKit.model(room, "bleach_bottle", Vector3(-7.2 + 0.09 * k, 0.96, 40.17), k * 50.0, 0.8, false)
	# Two showers in the corner, behind a sheet.
	var showers := q.batch_at(i, Vector3(-4.4, 0.0, 39.6))
	showers.quad(BoozerKit.tiles(Color(0.42, 0.5, 0.44)), Vector2(2.1, 2.2), Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(-3.765, 1.15, 36.65)))
	for z: float in [36.1, 37.0]:
		showers.rod(FurnitureKit.bright_metal(), 0.016, Vector3(-3.81, 1.0, z), Vector3(-3.81, 2.2, z), true)
		showers.rod(FurnitureKit.bright_metal(), 0.016, Vector3(-3.81, 2.2, z), Vector3(-4.06, 2.24, z), true)
		showers.lathe(FurnitureKit.bright_metal(), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.08, 0.0), Vector2(0.075, 0.02), Vector2(0.02, 0.07)]), Transform3D(Basis.IDENTITY, Vector3(-4.06, 2.17, z)), 14)
	PlantFittings.screen(showers, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-4.85, 2.05, 36.1)), 1.0, 1.75, Color(0.42, 0.44, 0.38), 415)
	FurnitureKit.dryer_stack(room, Vector3(-12.1, 0.0, 38.1), 90.0, Color(0.6, 0.6, 0.55), false, 3)
	GrimeKit.model(room, "wicker_basket_01", Vector3(-11.3, 0.0, 36.1), 70.0, 1.6)
	FurnitureKit.washing_machine(room, Vector3(-12.1, 0.0, 36.3), 90.0, Color(0.7, 0.7, 0.64), true, false, 1, 412)
	FurnitureKit.washing_machine(room, Vector3(-12.1, 0.0, 37.2), 90.0, Color(0.66, 0.66, 0.6), false, false, 2, 413)
	PlantFittings.form(q.batch_at(i, Vector3(-6.3, 0.0, 35.8)), Transform3D(Basis.IDENTITY, Vector3(-6.3, 0.0, 35.85)), 1.8)
	PlantFittings.coats(q.batch_at(i, Vector3(-6.3, 0.0, 35.8)), Transform3D(Basis.IDENTITY, Vector3(-6.3, 1.8, 35.55)), 1.8, 4, 414, 0.5)
	MegablockKit.decal(room, "puddle", Vector3(-8.8, 0.05, 38.6), Vector3(2.2, 0.0, 1.6), 20.0)
	q.hook(i, "atmo_steam_vent", Vector3(-9.0, 1.1, 39.8), {"direction": Vector3.UP, "strength": 0.4})
	q.hook(i, "atmo_drip", Vector3(-7.0, 3.0, 38.4))


## 4-01. He's not been up since he started the war, and nobody's touched it.
static func _jakobs(q: NorthDeck) -> void:
	var i := q.index_of("Flat4_01")
	var room := q.room_root(i)
	var batch := q.batch_at(i, Vector3(7.4, 0.0, 24.4))
	FurnitureKit.bunk(room, Vector3(5.3, 0.0, 22.9), 0.0, BoyzFront.BLANKETS[0])
	# The bed's been put back up on oil drums twice. He was a big man before the plate.
	GrimeKit.model(room, "metal_office_desk", Vector3(9.7, 0.0, 23.1), -90.0)
	GrimeKit.model(room, "desk_lamp_arm_01", Vector3(9.75, 0.88, 22.4), 30.0, 1.0, false)
	GrimeKit.model(room, "binder_notebook", Vector3(9.6, 0.79, 23.2), 100.0, 1.0, false)
	PlantFittings.mug(q.batch_at(i, Vector3(9.6, 0.0, 23.6)), Transform3D(Basis.IDENTITY, Vector3(9.55, 0.79, 23.65)))
	var desk_rng := RandomNumberGenerator.new()
	desk_rng.seed = 420
	for k in 4:
		PlantFittings.paper(q.batch_at(i, Vector3(9.6, 0.0, 23.2)), Transform3D(Basis(Vector3.UP, -PI / 2.0 + 0.3 * (k - 1)) * Basis(Vector3.RIGHT, -PI / 2.0), Vector3(9.5 + 0.07 * (k % 2), 0.793 + k * 0.002, 22.85 + k * 0.05)), Vector2(0.21, 0.29), PlantFittings.PAPERS[k], desk_rng)
	# The plant, drawn out in full, over the desk.
	PlantFittings.board(q.batch_at(i, Vector3(10.0, 0.0, 23.2)), Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(10.25, 1.65, 23.1)), Vector2(1.7, 0.95), 421)
	PlantFittings.picture(batch, Transform3D(Basis.IDENTITY, Vector3(8.9, 1.75, 21.66)))
	PlantFittings.boots(batch, Transform3D(Basis(Vector3.UP, 1.7), Vector3(6.05, 0.0, 23.4)))
	PlantFittings.coat(batch, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(4.55, 1.9, 24.5)), Color(0.17, 0.25, 0.22), desk_rng)
	PlantFittings.radiator(batch, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(4.55, 0.0, 25.5)), 10)
	GrimeKit.model(room, "metal_stool_02", Vector3(8.5, 0.0, 23.3), 0.0)
	FurnitureKit.rug(room, Vector3(7.3, 0.0, 25.0), Vector2(2.4, 1.6), 0.0, Color(0.3, 0.1, 0.08), Color(0.6, 0.5, 0.3))
	# His dinner from the night he went down. Somebody's put a plate over it.
	GrimeKit.model(room, "small_wooden_table_01", Vector3(7.4, 0.0, 25.0), 0.0)
	GrimeKit.model(room, "wooden_bowl_02", Vector3(7.4, 0.56, 25.0), 0.0, 1.0, false)
	GrimeKit.model(room, "chinese_stool", Vector3(7.3, 0.0, 26.0), 10.0)
	GrimeKit.model(room, "wooden_bookshelf_worn", Vector3(7.4, 0.0, 21.95), 0.0)
	for k in 5:
		PlantFittings.goods(batch, Transform3D(Basis.IDENTITY, Vector3(7.4, [0.11, 0.39, 0.67, 0.96, 1.28][k], 21.95)), 1.15, 0.34, 0.2, 430 + k, 0.6)
	# Where the plate was cut: boiler two in outline on the floor, and the bits over.
	for k in 7:
		batch.box(MegablockKit.flat(Color(0.1, 0.1, 0.11), 0.35, 0.8), Vector3(0.5 + 0.06 * k, 0.03, 0.34), Transform3D(Basis.from_euler(Vector3(1.25, 0.1 * (k - 3), 0.0)), Vector3(5.1 + k * 0.1, 0.3, 27.7 - k * 0.07)), false)
	GrimeKit.model(room, "propane_tank", Vector3(4.85, 0.0, 26.7), 0.0)
	GrimeKit.model(room, "metal_tool_chest", Vector3(9.95, 0.0, 25.6), -90.0)
	GrimeKit.model(room, "hanging_picture_frame_01", Vector3(8.9, 1.75, 21.66), 0.0, 1.0, false)
	q.painted(i, "night_awake", Vector3(4.4, 1.55, 25.7), 1.3, 90.0)
	q.stash(i, "first class locker", "MECHANICATOR FIRST CLASS, on a brass plate, polished till the letters have gone soft. Inside: one clean shirt, a commendation for thirty years without a cold night, and a bill for the frame.", {"rivets": 12, "imperial_kin": 30, "data_slate": 1}, Vector3(9.6, 0.0, 27.4), 2).is_theirs = false
	FurnitureKit.locker_bank(room, Vector3(10.0, 0.0, 27.4), -90.0, 1, Color(0.2, 0.26, 0.24), 1)
	FurnitureKit.pendant_lamp(room, Vector3(7.4, NorthDeck.HEIGHT, 24.4), 0.55, WARM, 4.5, 8.5)


## 4-02. Six small beds. They went down to three with Ma Spanner, and somebody
## dusts.
static func _little_ones(q: NorthDeck) -> void:
	var i := q.index_of("Flat4_02")
	var room := q.room_root(i)
	for k in 6:
		var at := Vector3(11.3 if k < 3 else 15.5, 0.0, 22.7 + (k % 3) * 1.9)
		var turn := Basis(Vector3.UP, PI / 2.0 if k < 3 else -PI / 2.0)
		KingsBarrack.mattress(q.batch_at(i, at), Transform3D(turn.scaled(Vector3(0.8, 1.0, 0.8)), at), BoyzFront.BLANKETS[(k + 1) % 4].lightened(0.15))
	# What got left: a cog with a face on it, blocks, a boat.
	var batch := q.batch_at(i, Vector3(13.4, 0.0, 24.6))
	for k in 9:
		batch.bevel_box(FurnitureKit.paint([Color(0.5, 0.16, 0.12), Color(0.16, 0.4, 0.34), Color(0.55, 0.44, 0.16)][k % 3]), Vector3.ONE * 0.11, Transform3D(Basis(Vector3.UP, k * 0.9), Vector3(13.2 + 0.13 * (k % 4) + (0.05 if k > 5 else 0.0), 0.07 + (0.11 if k > 5 else 0.0), 24.9 + 0.14 * (k / 4))), 0.01, false)
	GrimeKit.model(room, "painted_wooden_cabinet", Vector3(13.4, 0.0, 21.97), 0.0)
	GrimeKit.model(room, "wicker_basket_01", Vector3(15.3, 0.0, 27.85), 0.0, 1.8)
	# A peg each, low down, and what they'd drawn.
	PlantFittings.coats(q.batch_at(i, Vector3(11.2, 0.0, 28.2)), Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * 0.7), Vector3(11.35, 1.25, 28.25)), 1.9, 6, 422, 0.35)
	for k in 6:
		var foot := Vector3(10.85 + k * 0.2, 0.0, 28.05)
		if k % 3 != 1:
			PlantFittings.boots(q.batch_at(i, foot), Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * 0.62), foot), Color(0.2, 0.09, 0.06) if k == 2 else Color(0.07, 0.055, 0.045))
	PlantFittings.radiator(q.batch_at(i, Vector3(16.1, 0.0, 27.6)), Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(16.25, 0.0, 27.4)), 8)
	q.painted(i, "night_drawings", Vector3(16.4, 1.35, 24.6), 2.6, -90.0)
	# Paper chains, from when there was something to have them for.
	for k in 40:
		var t := k / 39.0
		var link := Vector3(lerpf(10.7, 16.1, t), 2.75 - 0.9 * t * (1.0 - t), 25.9)
		q.batch_at(i, link).box(FloorGrime.soft(), Vector3(0.09, 0.07, 0.035), Transform3D(Basis(Vector3.RIGHT, PI / 2.0 * (k % 2)), link), false, [Color(0.45, 0.12, 0.09), Color(0.14, 0.34, 0.28), Color(0.5, 0.38, 0.12)][k % 3])
	FurnitureKit.rug(room, Vector3(13.4, 0.0, 25.2), Vector2(1.6, 2.6), 0.0, Color(0.5, 0.36, 0.16), Color(0.2, 0.4, 0.36))
	q.painted(i, "night_hands", Vector3(10.4, 1.0, 27.3), 1.4, 90.0)
	q.stash(i, "toy box", "A cog with a face painted on it. Four blocks. A drawing of the plant deck with everybody on it, holding hands, and a grey crayon line down the middle with more people on the other side. Somebody's started colouring those in and been stopped.", {"scrap": 1}, Vector3(15.3, 0.0, 27.7)).is_theirs = false
	FurnitureKit.pendant_lamp(room, Vector3(13.4, NorthDeck.HEIGHT, 24.9), 0.55, WARM, 3.6, 8.5)


## 4-03. Two chairs, two cups, two hooks on the door. She's in the one chair.
static func _tallow(q: NorthDeck) -> void:
	var i := q.index_of("Flat4_03")
	var room := q.room_root(i)
	var batch := q.batch_at(i, Vector3(19.4, 0.0, 24.4))
	FurnitureKit.bunk(room, Vector3(17.4, 0.0, 22.9), 0.0, Color(0.4, 0.2, 0.2))
	FurnitureKit.bunk(room, Vector3(19.0, 0.0, 22.9), 0.0, Color(0.24, 0.3, 0.4))
	FurnitureKit.rug(room, Vector3(20.2, 0.0, 26.3), Vector2(2.6, 1.8), 0.0, Color(0.26, 0.16, 0.24), Color(0.6, 0.5, 0.34))
	GrimeKit.model(room, "small_wooden_table_01", Vector3(20.6, 0.0, 26.0), 0.0)
	GrimeKit.model(room, "vintage_electric_kettle", Vector3(20.5, 0.53, 25.9), 30.0, 1.0, false)
	for x: float in [20.35, 20.85]:
		PlantFittings.mug(batch, Transform3D(Basis(Vector3.UP, x), Vector3(x, 0.53, 26.1)))
	# His, with his coat still over it.
	for spot: Array in [[21.5, 26.2, -90.0], [19.5, 26.5, 90.0]]:
		GrimeKit.model(room, "wooden_stool_01", Vector3(spot[0], 0.0, spot[1]), spot[2])
	var rng := RandomNumberGenerator.new()
	rng.seed = 423
	PlantFittings.coat(batch, Transform3D(Basis(Vector3.UP, PI), Vector3(21.7, 1.85, 28.25)), Color(0.2, 0.27, 0.25), rng)
	PlantFittings.coat(batch, Transform3D(Basis(Vector3.UP, PI), Vector3(21.1, 1.85, 28.25)), Color(0.3, 0.17, 0.22), rng)
	GrimeKit.model(room, "drawer_cabinet", Vector3(21.98, 0.0, 22.4), -90.0)
	PlantFittings.picture(batch, Transform3D(Basis.IDENTITY, Vector3(20.6, 1.7, 21.66)))
	PlantFittings.radiator(batch, Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(22.25, 0.0, 26.9)), 10)
	# His boots, where he'd want them. And what she grows, which likes the heat.
	PlantFittings.boots(batch, Transform3D(Basis(Vector3.UP, PI), Vector3(21.7, 0.0, 27.95)))
	FurnitureKit.wall_shelf(room, Vector3(16.55, 1.5, 25.4), 90.0, 1.5, true, 424)
	for k in 3:
		GrimeKit.model(room, "potted_plant_04", Vector3(16.75, 0.0, 24.9 + k * 0.45), k * 80.0, 1.5 + 0.2 * k)
	GrimeKit.model(room, "painted_wooden_cabinet", Vector3(16.95, 0.0, 27.3), 90.0)
	GrimeKit.model(room, "hanging_picture_frame_01", Vector3(20.6, 1.7, 21.66), 0.0, 1.0, false)
	GrimeKit.model(room, "wall_clock", Vector3(18.2, 2.1, 21.66), 0.0, 1.0, false)
	q.painted(i, "night_ten_past", Vector3(22.4, 1.75, 24.6), 1.7, -90.0)
	FurnitureKit.pendant_lamp(room, Vector3(20.2, NorthDeck.HEIGHT, 25.8), 0.55, Color(1.0, 0.72, 0.42), 4.5, 8.5)


static func _row(q: NorthDeck) -> void:
	var i := q.index_of("Row")
	for k in 3:
		q.painted(i, "night_4_0%d" % (k + 1), Vector3(5.5 + k * 6.0, 1.75, 28.4), 0.85, 0.0)
	GrimeKit.model(q.room_root(i), "wooden_bucket_01", Vector3(21.9, 0.0, 28.85), 0.0)
	PlantFittings.boots(q.batch_at(i, Vector3(21.0, 0.0, 28.8)), Transform3D(Basis.IDENTITY, Vector3(20.9, 0.0, 28.75)))
	PlantFittings.boots(q.batch_at(i, Vector3(9.0, 0.0, 28.8)), Transform3D(Basis.IDENTITY, Vector3(8.8, 0.0, 28.75)))
	PlantFittings.radiator(q.batch_at(i, Vector3(10.4, 0.0, 30.2)), Transform3D(Basis(Vector3.UP, PI), Vector3(10.4, 0.0, 30.25)), 14)
	q.painted(i, "boyz_mark", Vector3(22.4, 1.7, 29.4), 1.3, -90.0)


## x 4.4 .. 13.4, z 30.4 .. 37.4. Every dial for the whole floor. Half the
## needles are lying down.
static func _control(q: NorthDeck) -> void:
	var i := q.index_of("Control")
	var room := q.room_root(i)
	PlantKit.console(q.batch_at(i, Vector3(12.4, 0.0, 34.0)), Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(12.8, 0.0, 34.0)), 4.6, true)
	PlantKit.console(q.batch_at(i, Vector3(9.0, 0.0, 36.8)), Transform3D(Basis(Vector3.UP, PI), Vector3(8.8, 0.0, 36.8)), 4.2, false)
	GrimeKit.model(room, "metal_stool_02", Vector3(11.7, 0.0, 33.4), 0.0)
	GrimeKit.model(room, "metal_stool_02", Vector3(8.2, 0.0, 35.7), 40.0)
	GrimeKit.model(room, "metal_office_desk", Vector3(5.1, 0.0, 33.4), 90.0)
	GrimeKit.model(room, "binder_notebook", Vector3(5.2, 0.79, 33.2), 80.0, 1.0, false)
	GrimeKit.model(room, "desk_lamp_arm_01", Vector3(4.95, 0.88, 34.05), 150.0, 1.0, false)
	GrimeKit.model(room, "modified_thermos", Vector3(5.25, 0.79, 32.7), 20.0, 1.0, false)
	# What goes where: every main on the floor, drawn out in pipe.
	var chart := q.batch_at(i, Vector3(8.0, 0.0, 30.8))
	PlantFittings.board(q.batch_at(i, Vector3(4.8, 0.0, 33.4)), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(4.55, 1.7, 33.5)), Vector2(1.2, 1.0), 425)
	chart.bevel_box(PlantFittings.enamel(Color(0.12, 0.15, 0.14)), Vector3(1.5, 1.2, 0.03), Transform3D(Basis.IDENTITY, Vector3(8.5, 1.65, 30.565)), 0.01, false)
	for n in 11:
		var colour: Color = [Color(0.5, 0.12, 0.08), Color(0.5, 0.4, 0.12), Color(0.16, 0.4, 0.44)][n % 3]
		var y := 1.17 + 0.095 * n
		var bend := 7.95 + 0.11 * ((n * 7) % 11)
		chart.rod(FurnitureKit.paint(colour), 0.008, Vector3(7.82, y, 30.59), Vector3(bend, y, 30.59), true)
		chart.rod(FurnitureKit.paint(colour), 0.008, Vector3(bend, y, 30.59), Vector3(bend, 1.17 + 0.095 * ((n * 4) % 11), 30.59), true)
		chart.cylinder(MegablockKit.flat(Color(0.5, 0.47, 0.38), 0.4), 0.028, 0.014, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(bend, y, 30.595)), true, false, 10)
	PlantFittings.conduit(q.batch_at(i, Vector3(13.0, 0.0, 31.0)), Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(13.25, 0.0, 31.1)), 1.5, NorthDeck.HEIGHT, true)
	GrimeKit.model(room, "drawer_cabinet", Vector3(12.0, 0.0, 30.85), 0.0)
	FurnitureKit.terminal(room, Vector3(5.2, 0.0, 35.8), 90.0, Color(0.35, 0.95, 0.75), "HEAT     OK\nLIGHT    --\nAIR      --\nWATER    --\nCREW  ALL ON", true)
	q.painted(i, "night_fault", Vector3(4.4, 1.8, 31.7), 1.7, 90.0)
	q.painted(i, "night_heat", Vector3(10.35, 1.95, 30.4), 1.3, 0.0)
	q.stash(i, "logbook drawer", "The plant log. It's all initials and pressures till three nights ago, when it says FAN OFF 04:10. LIFT DRIVE OFF 04:11. In the proper order, and signed for, in a name that isn't on the crew list. Under that, in a shaking hand, SWEET SMELL, and then nobody's written anything.", {"fuse_pack": 1, "imperial_kin": 6}, Vector3(5.2, 0.0, 33.4)).is_theirs = false
	q.hook(i, "atmo_hum", Vector3(9.0, 1.4, 35.0), {"strength": 0.5})


static func _pantry(q: NorthDeck) -> void:
	var i := q.index_of("Pantry")
	var room := q.room_root(i)
	for k in 3:
		GrimeKit.model(room, "steel_frame_shelves_01", Vector3(6.6 + k * 2.2, 0.0, 40.9), 180.0)
		for s in 4:
			PlantFittings.goods(q.batch_at(i, Vector3(6.6 + k * 2.2, 0.0, 40.9)), Transform3D(Basis(Vector3.UP, PI), Vector3(6.6 + k * 2.2, 0.135 + s * 0.505, 40.9)), 0.95, 0.38, 0.36, 440 + k * 5 + s, 0.85 if s != 2 else 0.4)
	GrimeKit.model(room, "drawer_cabinet", Vector3(12.95, 0.0, 39.6), -90.0)
	MegablockKit.crate(room, Vector3(12.5, 0.0, 38.1), 2.0, "cargo")
	MegablockKit.crate(room, Vector3(11.2, 0.0, 38.1), -3.0, "cargo")
	GrimeKit.model(room, "wooden_crate_01", Vector3(12.45, 1.0, 38.1), 8.0)
	for k in 3:
		MegablockKit.crate(room, Vector3(11.1 + 0.02 * k, 1.0 + 0.27 * k, 38.15), [4.0, -5.0, 9.0][k], "plastic")
	for k in 3:
		GrimeKit.model(room, "plastic_jerrycan", Vector3(8.6 + k * 0.36, 0.0, 37.8), 6.0 * k)
	# Sacks, leant on one another.
	var sacks := RandomNumberGenerator.new()
	sacks.seed = 426
	for k in 5:
		BrutalistKit.sandbag(q.batch_at(i, Vector3(6.4, 0.0, 37.9)), Vector3(0.62, 0.2, 0.4), Transform3D(Basis(Vector3.UP, 0.15 * (k % 3 - 1)), Vector3(5.5 + 0.7 * (k % 2), 0.19 * (k / 2), 37.9)), sacks)
	q.stash(i, "stores", "Tins with the labels soaked off. It's a surprise every night, and never a good one.", {"canned_food": 3, "water": 2, "ration_bar": 1}, Vector3(12.5, 0.0, 38.3), 1).is_theirs = false


## x 13.4 .. 35.4, z 30.4 .. 45.4, two storeys. Number one's never been out.
static func _heat(q: NorthDeck) -> void:
	var i := q.index_of("Heat")
	var room := q.room_root(i)
	var away := Basis(Vector3.UP, PI)
	PlantKit.boiler(q.batch_at(i, Vector3(21.4, 0.0, 39.8)), Transform3D(away, Vector3(21.4, 0.0, 40.0)), true)
	PlantKit.boiler(q.batch_at(i, Vector3(28.6, 0.0, 39.8)), Transform3D(away, Vector3(28.6, 0.0, 40.0)), false)
	var heat := q.glow_light(i, Vector3(21.4, 1.4, 35.6), Color(1.0, 0.45, 0.14), 3.4, 10.0, PracticalLight.Kind.FIRE)
	heat.shadow_enabled = true
	heat.set_meta("optional_shadow", true)
	for spot: Vector3 in [Vector3(17.0, 5.2, 33.6), Vector3(25.0, 5.2, 34.0), Vector3(32.6, 5.2, 34.0), Vector3(16.4, 5.2, 42.0), Vector3(32.8, 5.2, 42.6)]:
		q.lamp(i, spot, WARM if spot.x < 30.0 else SODIUM, 1.5, 9.0)
	# Pipes, lagged and bare, all going somewhere else.
	for k in 4:
		var y := 5.9 - k * 0.42
		GrimeKit.pipe_run(room, Vector3(13.62, y, 31.0 + k * 0.5), Vector3(35.18, y, 31.0 + k * 0.5), 0.17 - k * 0.025, FloorGrime.iron(Color(0.5, 0.45, 0.42)) if k % 2 else PlantFittings.enamel(Color(0.36, 0.34, 0.28), 0.0, 0.8))
		# Hung off the roof on straps.
		for n in 6:
			var x := 15.6 + n * 3.6
			q.batch_at(i, Vector3(x, 0.0, 31.0)).rod(FurnitureKit.black_iron(), 0.012, Vector3(x, y, 31.0 + k * 0.5), Vector3(x, 6.4, 31.0 + k * 0.5))
	for x: float in [21.4, 28.6]:
		q.batch_at(i, Vector3(x, 0.0, 41.8)).rod(FloorGrime.iron(Color(0.45, 0.38, 0.32)), 0.34, Vector3(x, 4.4, 42.69), Vector3(x, 6.4, 42.69))
	var mains := FloorGrime.iron(Color(0.5, 0.45, 0.42))
	for k in 5:
		var y := 0.45 + k * 0.42
		var batch := q.batch_at(i, Vector3(35.0, 0.0, 41.0))
		batch.rod(mains, 0.09, Vector3(35.08, y, 40.2), Vector3(35.08, y, 45.2))
		batch.cylinder(FurnitureKit.black_iron(), 0.14, 0.05, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(35.08, y, 42.4)), true, false, 14)
		batch.cylinder(FurnitureKit.black_iron(), 0.14, 0.05, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(35.08, y, 40.22)), true, false, 14)
		if k % 2 == 0:
			batch.rod(FurnitureKit.bright_metal(), 0.018, Vector3(35.08, y, 43.6), Vector3(34.86, y, 43.6), true)
			FoundryKit.hoop(batch, FurnitureKit.paint(Color(0.5, 0.1, 0.07)), 0.13, 0.014, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(34.86, y, 43.6)), 16)
	for z: float in [40.9, 44.4]:
		q.batch_at(i, Vector3(35.0, 0.0, z)).box_at(FurnitureKit.black_iron(), Vector3(0.05, 2.5, 0.08), Vector3(35.2, 1.25, z), false)
	# Coal, and how it gets there.
	var rng := RandomNumberGenerator.new()
	rng.seed = 421
	var coal := MegablockKit.flat(Color(0.03, 0.03, 0.035), 0.45, 0.2)
	for k in 170:
		var away_by := rng.randf() ** 0.6 * 1.7
		var a := rng.randf() * TAU
		var lump := rng.randf_range(0.12, 0.34)
		var at := Vector3(25.0 + cos(a) * away_by, maxf(1.15 * (1.0 - away_by / 1.8), 0.05) * rng.randf_range(0.5, 1.0), 36.4 + sin(a) * away_by)
		q.batch_at(i, at).box(coal, Vector3(lump, lump * 0.8, lump * 0.9), Transform3D(Basis.from_euler(Vector3(rng.randf() * 3.0, rng.randf() * 3.0, 0.0)), at), false)
	q.batch_at(i, Vector3(25.0, 0.0, 36.4)).add_solid(Vector3(2.4, 1.2, 2.4), Transform3D(Basis.IDENTITY, Vector3(25.0, 0.4, 36.4)))
	GrimeKit.model(room, "hand_truck", Vector3(23.2, 0.0, 34.4), 30.0)
	# The workbench along the near wall, and everything that lives on it.
	var shop := q.batch_at(i, Vector3(14.0, 0.0, 35.0))
	PlantFittings.table(shop, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(14.0, 0.0, 35.0)), Vector2(3.0, 0.8), Color(0.42, 0.35, 0.28))
	GrimeKit.model(room, "metal_tool_chest", Vector3(13.9, 0.97, 34.2), 90.0)
	GrimeKit.model(room, "can_rusted", Vector3(14.1, 0.78, 34.9), 0.0, 1.0, false)
	GrimeKit.model(room, "spray_paint_bottles_02", Vector3(13.8, 0.78, 35.1), 30.0, 1.0, false)
	GrimeKit.model(room, "rusted_wheel_rim_01", Vector3(13.95, 0.98, 35.9), 90.0, 1.0, false)
	shop.bevel_box(BoozerKit.wood(Color(0.36, 0.3, 0.24)), Vector3(0.03, 1.0, 2.6), Transform3D(Basis.IDENTITY, Vector3(13.565, 1.6, 35.0)), 0.008, false)
	for n in 9:
		var z := 33.95 + n * 0.26
		var long := 0.22 + 0.08 * (n * 5 % 4)
		shop.rod(FurnitureKit.bright_metal(), 0.013, Vector3(13.6, 1.95, z), Vector3(13.6, 1.95 - long, z), true)
		shop.bevel_box(FurnitureKit.black_iron() if n % 2 else FurnitureKit.bright_metal(), Vector3(0.025, 0.07, 0.07 + 0.03 * (n % 3)), Transform3D(Basis.IDENTITY, Vector3(13.6, 1.95 - long, z)), 0.008, false)
	GrimeKit.model(room, "worn_metal_rack", Vector3(13.9, 0.0, 37.6), 90.0)
	for s in 3:
		PlantFittings.goods(shop, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(13.9, 0.435 + 0.49 * s, 37.6)), 0.8, 0.42, 0.34, 460 + s)
	# What's come off number two already, set out in the order it'll go down in.
	var bits := q.batch_at(i, Vector3(31.8, 0.0, 41.0))
	for k in 5:
		bits.rod(FloorGrime.iron(Color(0.42, 0.34, 0.29)), 0.055, Vector3(31.3 + k * 0.13, 0.06, 38.4 + 0.05 * (k % 3)), Vector3(31.3 + k * 0.13, 0.06, 41.6), true)
	for k in 4:
		bits.rod(FloorGrime.iron(Color(0.42, 0.34, 0.29)), 0.055, Vector3(31.36 + k * 0.13, 0.17, 38.6), Vector3(31.36 + k * 0.13, 0.17, 41.5 - 0.1 * (k % 2)), true)
	for k in 3:
		bits.box(FloorGrime.iron(Color(0.3, 0.29, 0.29)), Vector3(1.3, 0.04, 1.0), Transform3D(Basis(Vector3.UP, 0.1 * (k - 1)), Vector3(32.9, 0.03 + k * 0.045, 41.2)), false)
	GrimeKit.model(room, "portable_generator", Vector3(32.8, 0.0, 39.4), 20.0)
	FoundryKit.hoop(bits, FurnitureKit.black_iron(), BOILER_HOOP, 0.05, Transform3D(Basis(Vector3.BACK, PI / 2.0 - 0.12), Vector3(34.9, BOILER_HOOP * 0.99, 36.3)), 36)
	GrimeKit.model(room, "tool_cart", Vector3(31.0, 0.0, 34.6), 20.0)
	GrimeKit.model(room, "propane_tank", Vector3(31.9, 0.0, 35.3), 0.0)
	PlantFittings.form(q.batch_at(i, Vector3(14.9, 0.0, 31.0)), Transform3D(Basis.IDENTITY, Vector3(14.9, 0.0, 30.85)), 1.9)
	PlantFittings.coats(q.batch_at(i, Vector3(14.9, 0.0, 31.0)), Transform3D(Basis.IDENTITY, Vector3(14.9, 1.8, 30.55)), 2.0, 5, 427)
	GrimeKit.model(room, "sofa_02", Vector3(34.3, 0.0, 33.0), -90.0)
	GrimeKit.model(room, "chinese_tea_table", Vector3(33.0, 0.0, 33.0), 0.0)
	GrimeKit.model(room, "vintage_electric_kettle", Vector3(33.0, 0.5, 33.0), 30.0, 1.0, false)
	# Shovels, by the coal.
	for k in 2:
		var at := Vector3(23.4 + 0.3 * k, 0.0, 36.8)
		q.batch_at(i, at).rod(BoozerKit.wood(Color(0.6, 0.5, 0.4)), 0.018, at + Vector3(0.2, 0.3, 0.0), at + Vector3(0.72, 1.3, 0.1 * k), true)
		q.batch_at(i, at).box(FurnitureKit.black_iron(), Vector3(0.24, 0.34, 0.03), Transform3D(Basis(Vector3.BACK, -0.48) * Basis(Vector3.UP, PI / 2.0), at + Vector3(0.11, 0.13, 0.0)), false)
	q.painted(i, "night_heat", Vector3(24.8, 3.2, 30.4), 3.4, 0.0)
	q.painted(i, "boyz_mural", Vector3(13.4, 3.1, 40.4), 4.2, 90.0)
	q.painted(i, "night_ears", Vector3(17.9, 1.8, 45.4), 1.5, 180.0)
	q.stash(i, "ash pan", "Hot, and something in it that won't burn: brass buttons, off a Mechanicator's jacket. Somebody's been sorting through what comes in from the other side.", {"scrap": 3, "imperial_kin": 8}, Vector3(23.4, 0.0, 37.6)).is_theirs = false
	q.hook(i, "atmo_hum", Vector3(21.4, 2.0, 38.0), {"strength": 1.6})
	q.hook(i, "atmo_steam_vent", Vector3(19.4, 3.9, 42.0), {"direction": Vector3.UP, "strength": 0.8})
	q.hook(i, "atmo_steam_vent", Vector3(34.6, 1.0, 43.6), {"direction": Vector3(-1.0, 0.3, 0.0), "strength": 0.5})
	q.hook(i, "atmo_dust", Vector3(24.4, 2.6, 38.0), {"extents": q.world_extents(Vector3(10.5, 2.5, 7.0)), "strength": 1.2})


## The plate into the run. Peg minds it (BoyzCrew); the door's NightWatch's.
static func _hatch(q: NorthDeck) -> void:
	var i := q.index_of("Hatch")
	q.painted(i, "night_sealed", Vector3(13.4, 1.6, 47.0), 1.6, 90.0)
	# What Peg sits on, and the lot's filters, in a box with a lid.
	PlantFittings.conduit(q.batch_at(i, Vector3(16.1, 0.0, 47.9)), Transform3D(Basis(Vector3.UP, PI), Vector3(16.0, 0.0, 48.25)), 1.4, 2.5)
	var heat := q.index_of("Heat")
	var box := NorthDeck.FILTER_BOX
	var batch := q.batch_at(heat, box)
	var wood := BoozerKit.wood(Color(0.44, 0.38, 0.3), 0.8)
	for s: float in [-1.0, 1.0]:
		batch.bevel_box(wood, Vector3(0.04, 0.5, 0.9), Transform3D(Basis.IDENTITY, box + Vector3(s * 0.28, 0.25, 0.0)), 0.006, false)
		batch.bevel_box(wood, Vector3(0.6, 0.5, 0.04), Transform3D(Basis.IDENTITY, box + Vector3(0.0, 0.25, s * 0.45)), 0.006, false)
	batch.box_at(wood, Vector3(0.54, 0.3, 0.86), box + Vector3(0.0, 0.16, 0.0), false)
	batch.bevel_box(wood, Vector3(0.05, 0.6, 0.94), Transform3D(Basis(Vector3.BACK, 0.03), box + Vector3(-0.305, 0.8, 0.0)), 0.006, false)
	batch.add_solid(Vector3(0.6, 0.5, 0.94), Transform3D(Basis.IDENTITY, box + Vector3(0.0, 0.25, 0.0)))
	for k in 11:
		var can := PlantKit.filter_model()
		can.position = box + Vector3(-0.15 + 0.15 * (k % 3), 0.31, -0.33 + 0.16 * (k / 3))
		q.room_root(heat).add_child(can)
