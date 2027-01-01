class_name BoyzQuarter
extends RefCounted
## Where Jakob's Boyz come from, and where the ones who aren't shooting at
## Kings still live: the north-west corner of the plant deck (NorthDeck), by
## the stair, the lifts and the boilers. They've welded the galleries shut
## either side of it. It's the warmest place in the block and the only part of
## Floor 4 with anybody in it who'll say hello.
##
## People are BoyzCrew's.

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
	[-11.9, 23.0, 90.0, true], [-11.9, 25.6, 90.0, true], [-11.9, 28.2, 90.0, false], [-11.9, 30.8, 90.0, true], [-11.9, 33.4, 90.0, true],
	[-4.4, 23.0, -90.0, true], [-4.4, 31.2, -90.0, true], [-4.4, 33.8, -90.0, false],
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
	for k in 2:
		var z := 26.2 + k * 2.9
		FurnitureKit.steel_table(room, Vector3(2.5, 0.0, z), 90.0, Vector2(2.2, 0.9), Color(0.42, 0.36, 0.28))
		for x: float in [1.55, 3.5]:
			FurnitureKit.bench(room, Vector3(x, 0.0, z), 90.0, 2.1)
		GrimeKit.model(room, "wooden_bowl_02", Vector3(2.4, 0.78, z - 0.5), k * 40.0, 1.0, false)
		GrimeKit.model(room, "russian_food_cans_01", Vector3(2.6, 0.78, z + 0.5), k * 70.0, 1.0, false)
	GrimeKit.model(room, "pot_enamel_01", Vector3(2.5, 0.78, 26.3), 20.0, 1.0, false)
	# The range is a boiler door off number two, over a gas ring.
	FurnitureKit.cooking_range(room, Vector3(-2.9, 0.0, 30.2), 90.0, 2.4, 3, true, NorthDeck.HEIGHT)
	FurnitureKit.wall_shelf(room, Vector3(-3.3, 1.7, 32.4), 90.0, 1.3, true, 401)
	GrimeKit.model(room, "metal_trash_can", Vector3(-3.0, 0.0, 28.9), 0.0)
	GrimeKit.burn_barrel(room, Vector3(-2.2, 0.0, 23.4))
	GrimeKit.model(room, "sofa_02", Vector3(3.6, 0.0, 23.0), -90.0)
	GrimeKit.model(room, "wooden_stool_01", Vector3(-1.1, 0.0, 24.3), 10.0)
	GrimeKit.model(room, "old_tyre", Vector3(-2.4, 0.0, 25.2), 0.0)
	q.painted(i, "night_stew", Vector3(-3.6, 2.45, 31.9), 1.0, 90.0)
	q.painted(i, "night_boyz_home", Vector3(4.4, 1.85, 23.1), 2.4, -90.0)
	q.painted(i, "boyz_running", Vector3(4.4, 1.9, 26.4), 2.4, -90.0)
	q.painted(i, "night_rota", Vector3(4.4, 1.75, 32.0), 1.7, -90.0)
	q.stash(i, "tin box", "The mess kitty. Everybody puts in, and everybody knows to the chit what's in it.", {"imperial_kin": 14, "canned_food": 1}, Vector3(3.9, 0.0, 30.9)).is_theirs = false
	MegablockKit.crate(room, Vector3(3.9, 0.0, 30.9), 8.0, "plastic")
	q.hook(i, "atmo_dust", Vector3(0.4, 1.6, 27.4), {"extents": q.world_extents(Vector3(3.8, 1.5, 5.8)), "strength": 0.7})
	q.hook(i, "atmo_steam_vent", Vector3(-2.9, 1.0, 30.2), {"direction": Vector3.UP, "strength": 0.35})


## The hall to the lifts, and the lobby: kept clear, as on every floor.
static func _lifts(q: NorthDeck) -> void:
	var hall := q.index_of("LiftHall")
	var room := q.room_root(hall)
	# A month's barricade, stacked and ready to go across.
	for k in 5:
		MegablockKit.crate(room, Vector3(3.7, 0.62 * (k / 3), 34.2 + (k % 3) * 1.05), k * 7.0, ["military", "cargo"][k % 2])
	GrimeKit.model(room, "hand_truck", Vector3(-3.0, 0.0, 34.4), 100.0)
	q.painted(hall, "boyz_mark", Vector3(-3.6, 1.8, 35.9), 1.7, 90.0)
	q.painted(hall, "night_plant", Vector3(4.4, 2.0, 36.0), 1.9, -90.0)
	var i := q.index_of("LiftLobby")
	var face := LiftCore.FRONT_Z - RoomGrid.WALL / 2.0
	var frame := MegablockKit.metal_panel(Color(0.34, 0.33, 0.3))
	# Lift 1 has a landing of its own (LiftLanding), chain and all.
	LiftLanding.place(q, "4", Transform3D(Basis.IDENTITY, Vector3(LiftCore.ACROSS[0], 0.0, LiftCore.FRONT_Z)), true)
	for k in range(1, LiftCore.ACROSS.size()):
		var x := LiftCore.ACROSS[k]
		var batch := q.batch_at(i, Vector3(x, 0.0, face))
		for s: float in [-1.0, 1.0]:
			batch.box_at(frame, Vector3(0.26, 2.9, 0.14), Vector3(x + s * (LiftCore.WIDTH / 2.0 - 0.13), 1.45, face - 0.07), false)
			# Doors shut, and chained. Nobody's plated these: this is where you'd mend them from.
			batch.box_at(FloorGrime.iron(Color(0.5, 0.46, 0.38)), Vector3(LiftCore.WIDTH / 2.0 - 0.3, 2.7, 0.05), Vector3(x + s * (LiftCore.WIDTH / 4.0 - 0.13), 1.35, face - 0.03), false)
		batch.box_at(frame, Vector3(LiftCore.WIDTH, 0.3, 0.14), Vector3(x, 2.85, face - 0.07), false)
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
	# Jackets on nails, one per bed. Some of them have been there a month.
	for k in 5:
		var z := 23.0 + k * 2.6
		q.batch_at(i, Vector3(-12.3, 1.5, z)).bevel_box(FurnitureKit.cloth([Color(0.3, 0.4, 0.37), Color(0.3, 0.27, 0.22), Color(0.2, 0.22, 0.24)][k % 3]), Vector3(0.1, 0.72, 0.42), Transform3D(Basis(Vector3.RIGHT, 0.04 * (k % 3 - 1)), Vector3(-12.36, 2.35, z + 1.15)), 0.04, false)
	FurnitureKit.rug(room, Vector3(-8.0, 0.0, 25.2), Vector2(3.4, 2.4), 4.0, Color(0.16, 0.3, 0.27), Color(0.55, 0.5, 0.4))
	FurnitureKit.round_table(room, Vector3(-8.0, 0.0, 25.2), Color(0.34, 0.25, 0.16))
	for at: Array in [[-8.9, 25.0, 80.0], [-7.2, 25.7, -60.0], [-8.2, 24.2, 10.0]]:
		GrimeKit.model(room, "metal_stool_01", Vector3(at[0], 0.0, at[1]), at[2])
	FurnitureKit.locker_bank(room, Vector3(-8.0, 0.0, 21.95), 0.0, 5, Color(0.3, 0.38, 0.35), 1)
	GrimeKit.model(room, "vintage_suitcase", Vector3(-9.2, 0.0, 33.9), 24.0)
	GrimeKit.model(room, "plastic_crate_03", Vector3(-6.2, 0.0, 34.6), 0.0)
	GrimeKit.model(room, "Television_01", Vector3(-6.2, 0.36, 34.6), 160.0, 0.8, false)
	q.painted(i, "night_bunks", Vector3(-5.9, 2.35, 35.4), 2.3, 180.0)
	q.painted(i, "boyz_tag", Vector3(-12.6, 2.45, 33.2), 1.6, 90.0)
	q.stash(i, "footlocker", "Socks, a green scarf and a letter to somebody called Dot that gets as far as 'we had to'.", {"imperial_kin": 9, "bandage_roll": 1}, Vector3(-10.4, 0.0, 30.6)).is_theirs = false
	MegablockKit.crate(room, Vector3(-10.4, 0.0, 30.6), 84.0, "military")
	q.stash(i, "empty bed", "Made up tight, boots under it. He went down to three the first night. They keep his bed.", {"pistol_rounds": 6, "brass_lighter": 1}, Vector3(-5.6, 0.0, 31.2)).is_theirs = false
	q.hook(i, "atmo_dust", Vector3(-8.0, 1.6, 28.4), {"extents": q.world_extents(Vector3(4.3, 1.5, 6.8)), "strength": 0.7})


## x -12.6 .. -3.6, z 35.4 .. 40.4. The hot water's the good bit of living here.
static func _wash(q: NorthDeck) -> void:
	var i := q.index_of("Wash")
	var room := q.room_root(i)
	var batch := q.batch_at(i, Vector3(-9.0, 0.0, 40.0))
	batch.quad(BoozerKit.tiles(Color(0.42, 0.5, 0.44)), Vector2(8.6, 1.5), Transform3D(Basis(Vector3.UP, PI), Vector3(-8.1, 0.95, 40.21)))
	batch.box_at(MegablockKit.metal_panel(Color(0.55, 0.56, 0.54)), Vector3(5.2, 0.3, 0.6), Vector3(-9.2, 0.8, 39.9))
	for k in 5:
		batch.rod(FurnitureKit.bright_metal(), 0.02, Vector3(-11.3 + k * 1.05, 0.95, 40.15), Vector3(-11.3 + k * 1.05, 1.2, 39.95), true)
		batch.box_at(MegablockKit.flat(Color(0.34, 0.37, 0.38), 0.08, 0.7), Vector3(0.5, 0.6, 0.02), Vector3(-11.3 + k * 1.05, 1.75, 40.21), false)
	GrimeKit.pipe_run(room, Vector3(-12.2, 2.6, 39.9), Vector3(-4.0, 2.6, 39.9), 0.07)
	FurnitureKit.washing_machine(room, Vector3(-12.1, 0.0, 36.3), 90.0, Color(0.7, 0.7, 0.64), true, false, 1, 412)
	FurnitureKit.washing_machine(room, Vector3(-12.1, 0.0, 37.2), 90.0, Color(0.66, 0.66, 0.6), false, false, 2, 413)
	FurnitureKit.bench(room, Vector3(-5.8, 0.0, 36.1), 0.0, 2.0)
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
	GrimeKit.model(room, "metal_office_desk", Vector3(9.5, 0.0, 23.2), -90.0)
	GrimeKit.model(room, "desk_lamp_arm_01", Vector3(9.5, 0.76, 22.6), 30.0, 1.0, false)
	GrimeKit.model(room, "metal_stool_02", Vector3(8.5, 0.0, 23.3), 0.0)
	FurnitureKit.rug(room, Vector3(7.3, 0.0, 25.0), Vector2(2.4, 1.6), 0.0, Color(0.3, 0.1, 0.08), Color(0.6, 0.5, 0.3))
	# His dinner from the night he went down. Somebody's put a plate over it.
	GrimeKit.model(room, "small_wooden_table_01", Vector3(7.4, 0.0, 25.0), 0.0)
	GrimeKit.model(room, "wooden_bowl_02", Vector3(7.4, 0.56, 25.0), 0.0, 1.0, false)
	GrimeKit.model(room, "chinese_stool", Vector3(7.3, 0.0, 26.0), 10.0)
	GrimeKit.model(room, "wooden_bookshelf_worn", Vector3(7.4, 0.0, 21.85), 0.0)
	# Where the plate was cut: boiler two in outline on the floor, and the bits over.
	for k in 7:
		batch.box(MegablockKit.flat(Color(0.1, 0.1, 0.11), 0.35, 0.8), Vector3(0.5 + 0.06 * k, 0.03, 0.34), Transform3D(Basis.from_euler(Vector3(1.25, 0.1 * (k - 3), 0.0)), Vector3(5.1 + k * 0.1, 0.3, 27.6 - k * 0.07)), false)
	GrimeKit.model(room, "propane_tank", Vector3(4.9, 0.0, 26.4), 0.0)
	GrimeKit.model(room, "metal_tool_chest", Vector3(9.9, 0.0, 26.0), -90.0)
	GrimeKit.model(room, "hanging_picture_frame_01", Vector3(8.9, 1.75, 21.62), 0.0, 1.0, false)
	q.painted(i, "night_awake", Vector3(4.4, 1.7, 25.6), 1.5, 90.0)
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
	GrimeKit.model(room, "painted_wooden_cabinet", Vector3(13.4, 0.0, 21.95), 0.0)
	GrimeKit.model(room, "wicker_basket_01", Vector3(14.4, 0.0, 27.9), 0.0)
	FurnitureKit.rug(room, Vector3(13.4, 0.0, 25.2), Vector2(1.6, 2.6), 0.0, Color(0.5, 0.36, 0.16), Color(0.2, 0.4, 0.36))
	q.painted(i, "night_hands", Vector3(10.4, 1.0, 27.3), 1.4, 90.0)
	q.stash(i, "toy box", "A cog with a face painted on it. Four blocks. A drawing of the plant deck with everybody on it, holding hands, and a grey crayon line down the middle with more people on the other side. Somebody's started colouring those in and been stopped.", {"scrap": 1}, Vector3(14.4, 0.0, 27.7)).is_theirs = false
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
	GrimeKit.model(room, "vintage_electric_kettle", Vector3(20.5, 0.56, 25.9), 30.0, 1.0, false)
	for x: float in [20.35, 20.85]:
		batch.cylinder(MegablockKit.flat(Color(0.62, 0.6, 0.54), 0.3), 0.04, 0.08, Transform3D(Basis.IDENTITY, Vector3(x, 0.61, 26.25)), true, false, 12)
	# His, with his coat still over it.
	for spot: Array in [[21.5, 26.2, -90.0], [19.5, 26.5, 90.0]]:
		GrimeKit.model(room, "chinese_stool", Vector3(spot[0], 0.0, spot[1]), spot[2])
	batch.bevel_box(FurnitureKit.cloth(Color(0.2, 0.26, 0.25)), Vector3(0.52, 0.8, 0.12), Transform3D(Basis.IDENTITY, Vector3(21.9, 1.5, 28.14)), 0.05, false)
	GrimeKit.model(room, "drawer_cabinet", Vector3(21.9, 0.0, 22.3), -90.0)
	GrimeKit.model(room, "wall_clock", Vector3(19.4, 2.15, 21.64), 0.0, 1.0, false)
	q.painted(i, "night_ten_past", Vector3(22.4, 1.75, 24.6), 1.7, -90.0)
	FurnitureKit.pendant_lamp(room, Vector3(20.2, NorthDeck.HEIGHT, 25.8), 0.55, Color(1.0, 0.72, 0.42), 4.5, 8.5)


static func _row(q: NorthDeck) -> void:
	var i := q.index_of("Row")
	for k in 3:
		q.painted(i, "night_4_0%d" % (k + 1), Vector3(5.5 + k * 6.0, 1.75, 28.4), 0.85, 0.0)
	GrimeKit.model(q.room_root(i), "wicker_basket_01", Vector3(11.4, 0.0, 28.9), 0.0)
	GrimeKit.model(q.room_root(i), "wooden_bucket_01", Vector3(21.9, 0.0, 28.9), 0.0)
	q.painted(i, "boyz_mark", Vector3(22.4, 1.7, 29.4), 1.3, -90.0)


## x 4.4 .. 13.4, z 30.4 .. 37.4. Every dial for the whole floor. Half the
## needles are lying down.
static func _control(q: NorthDeck) -> void:
	var i := q.index_of("Control")
	var room := q.room_root(i)
	PlantKit.console(q.batch_at(i, Vector3(12.4, 0.0, 34.0)), Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(12.8, 0.0, 34.0)), 4.6, true)
	PlantKit.console(q.batch_at(i, Vector3(9.0, 0.0, 36.8)), Transform3D(Basis(Vector3.UP, PI), Vector3(8.8, 0.0, 36.8)), 4.2, false)
	GrimeKit.model(room, "metal_stool_02", Vector3(11.7, 0.0, 33.4), 0.0)
	GrimeKit.model(room, "metal_office_desk", Vector3(5.1, 0.0, 33.4), 90.0)
	GrimeKit.model(room, "binder_notebook", Vector3(5.2, 0.77, 33.2), 80.0, 1.0, false)
	FurnitureKit.terminal(room, Vector3(5.1, 0.0, 35.8), 90.0, Color(0.35, 0.95, 0.75), "HEAT     OK\nLIGHT    --\nAIR      --\nWATER    --\nCREW  41/41", true)
	q.painted(i, "night_fault", Vector3(4.4, 2.0, 31.6), 1.9, 90.0)
	q.painted(i, "night_heat", Vector3(10.6, 2.1, 30.4), 1.5, 0.0)
	q.stash(i, "logbook drawer", "The plant log. It's all initials and pressures till three nights ago, when it says FAN OFF 04:10. LIFT DRIVE OFF 04:11. In the proper order, and signed for, in a name that isn't on the crew list. Under that, in a shaking hand, SWEET SMELL, and then nobody's written anything.", {"fuse_pack": 1, "imperial_kin": 6}, Vector3(5.2, 0.0, 33.4)).is_theirs = false
	q.hook(i, "atmo_hum", Vector3(9.0, 1.4, 35.0), {"strength": 0.5})


static func _pantry(q: NorthDeck) -> void:
	var i := q.index_of("Pantry")
	var room := q.room_root(i)
	for k in 3:
		GrimeKit.model(room, "steel_frame_shelves_01", Vector3(6.6 + k * 2.2, 0.0, 40.9), 180.0)
	for k in 5:
		MegablockKit.crate(room, Vector3(12.7 - 0.95 * (k % 3), 0.62 * (k / 3), 38.0), k * 6.0, ["cargo", "plastic"][k % 2])
	for k in 3:
		GrimeKit.model(room, "plastic_jerrycan", Vector3(8.0 + k * 0.5, 0.0, 37.9), k * 50.0)
	GrimeKit.model(room, "long_life_food", Vector3(6.6, 0.92, 40.9), 0.0, 1.0, false)
	q.stash(i, "stores", "Tins with the labels soaked off. It's a surprise every night, and never a good one.", {"canned_food": 3, "water": 2, "ration_bar": 1}, Vector3(12.7, 0.0, 38.1), 1).is_theirs = false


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
		GrimeKit.pipe_run(room, Vector3(13.8, y, 31.0 + k * 0.5), Vector3(35.0, y, 31.0 + k * 0.5), 0.17 - k * 0.025)
	for x: float in [21.4, 28.6]:
		q.batch_at(i, Vector3(x, 0.0, 41.8)).rod(FloorGrime.iron(Color(0.45, 0.38, 0.32)), 0.34, Vector3(x, 4.4, 41.9), Vector3(x, 6.3, 41.9))
	for k in 6:
		var x := 14.2 + k * 0.38
		q.batch_at(i, Vector3(x, 0.0, 44.0)).rod(MegablockKit.rusted_metal(), 0.1, Vector3(35.1, 0.5 + k * 0.5, 32.0 + k * 0.2), Vector3(35.1, 0.5 + k * 0.5, 45.0))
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
	GrimeKit.model(room, "metal_tool_chest", Vector3(14.0, 0.0, 36.0), 90.0)
	GrimeKit.model(room, "tool_cart", Vector3(31.0, 0.0, 34.6), 20.0)
	GrimeKit.model(room, "propane_tank", Vector3(30.4, 0.0, 35.4), 0.0)
	FurnitureKit.bench(room, Vector3(16.0, 0.0, 31.2), 0.0, 2.2)
	GrimeKit.model(room, "sofa_02", Vector3(34.4, 0.0, 38.0), -90.0)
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
	q.painted(i, "night_scratches", Vector3(13.9, 1.2, 45.4), 0.9, 0.0)
