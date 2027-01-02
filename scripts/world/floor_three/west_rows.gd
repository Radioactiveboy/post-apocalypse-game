class_name WestRows
extends WarRows
## The west side of Floor 3 (WarRows), south of the flat the Boyz have burned
## already (BoyzFront's WestFlat): 3-31 and 3-32, both open to the gallery.
##
## The tunnel starts at the other end of the Kings' back hall, past a drying
## room, a boiler, and a cupboard where a King and one of the Boyz have stopped
## fighting; jogs round the back of the stair to Floor 4, by the committee's
## records and the plant room; and comes out on the Boyz' back way.
##
## Local +X is south (the world's +Z), and +Z west.

const SIDE := 3
const WAYS: Array = [Vector2(3.4, 6.4), Vector2(13.4, 16.4)]


func _init() -> void:
	transform = Megablock.side_frame(SIDE) * Transform3D(Basis.IDENTITY, Vector3(0.0, ThirdFloor.FLOOR_Y, 0.0))
	rng_seed = 4300
	areas = [
		["Flat3_31", "3-31", Rect2(2.4, 21.4, 7.0, 7.0), HEIGHT],
		["Flat3_32", "3-32", Rect2(9.4, 21.4, 8.0, 7.0), HEIGHT],
		["RunKings", "service", Rect2(32.4, 12.4, 2.0, 16.0), LOW],
		["RunSouth", "service", Rect2(2.4, 28.4, 32.0, 2.0), LOW],
		["Jog", "service", Rect2(2.4, 30.4, 2.0, 4.0), LOW],
		["RunNorth", "service", Rect2(-28.6, 34.4, 33.0, 2.0), LOW],
		["RunBoyz", "service", Rect2(-28.6, 25.4, 2.0, 9.0), LOW],
		["Drying", "drying", Rect2(22.4, 21.4, 8.0, 7.0), HEIGHT],
		["Boiler", "boiler", Rect2(10.4, 30.4, 8.0, 7.0), HEIGHT],
		["Cupboard", "cupboard", Rect2(21.4, 30.4, 7.0, 6.0), HEIGHT],
		["Records", "records", Rect2(-3.6, 36.4, 7.0, 6.0), HEIGHT],
		["Plant", "plant", Rect2(-14.6, 36.4, 9.0, 7.0), HEIGHT],
	]
	doors = [
		[across_z(32.4, 34.4, 12.4), "open"],  # KingsFront has the wall
		[across_z(-28.6, -26.6, 25.4), "open"],  # BoyzFront has the wall
		[across_x(9.4, 25.4, 27.4), "gate"],
		[across_z(4.4, 6.4, 28.4), "door"],
		[across_z(11.4, 13.4, 28.4), "gate"],
		[across_z(25.4, 27.4, 28.4), "door"],
		[across_z(13.4, 15.4, 30.4), "door"],
		[across_z(23.4, 25.4, 30.4), "door"],
		[across_z(-1.6, 0.4, 36.4), "door"],
		[across_z(-11.6, -9.6, 36.4), "door"],
	]
	for way: Vector2 in WAYS:
		doors.append([across_z(way.x, way.y, 21.4), "open"])
	holes = [[9.4, 26.4, 2.0, true], [12.4, 28.4, 2.0, false]]
	swept = ["Cupboard", "Drying"]
	lamps = [
		["Flat3_31", 7.4, 25.0, TUBE, 1.4, PracticalLight.Kind.FLUORESCENT],
		["Flat3_32", 15.0, 26.4, RED, 1.5, PracticalLight.Kind.STEADY],
		["RunKings", 33.4, 16.4, SODIUM, 1.0, PracticalLight.Kind.STEADY],
		["RunKings", 33.4, 25.4, GREEN, 1.0, PracticalLight.Kind.FLUORESCENT],
		["RunSouth", 29.4, 29.4, RED, 1.0, PracticalLight.Kind.STEADY],
		["RunSouth", 18.4, 29.4, SODIUM, 1.0, PracticalLight.Kind.FLUORESCENT],
		["RunSouth", 7.4, 29.4, GREEN, 1.0, PracticalLight.Kind.STEADY],
		["Jog", 3.4, 32.8, TUBE, 0.9, PracticalLight.Kind.FLUORESCENT],
		["RunNorth", -3.6, 35.4, SODIUM, 1.0, PracticalLight.Kind.STEADY],
		["RunNorth", -14.6, 35.4, GREEN, 1.0, PracticalLight.Kind.FLUORESCENT],
		["RunNorth", -24.6, 35.4, SODIUM, 1.0, PracticalLight.Kind.STEADY],
		["RunBoyz", -27.6, 29.4, GREEN, 1.0, PracticalLight.Kind.FLUORESCENT],
		["Drying", 26.4, 24.9, SODIUM, 1.1, PracticalLight.Kind.STEADY],
		["Records", -0.1, 39.4, TUBE, 1.1, PracticalLight.Kind.FLUORESCENT],
		["Plant", -8.0, 39.2, GREEN, 1.1, PracticalLight.Kind.STEADY],
	]
	damage = [
		["Flat3_31", 16, 3, 3], ["Flat3_32", 14, 2, 4], ["RunSouth", 3, 1, 1], ["RunNorth", 2, 0, 1], ["RunBoyz", 3, 0, 1], ["Records", 2, 0, 0], ["Plant", 2, 1, 0],
	]


func _dress() -> void:
	_corner_flat(index_of("Flat3_31"))
	_long_flat(index_of("Flat3_32"))
	_drying(index_of("Drying"))
	_boiler(index_of("Boiler"))
	_cupboard(index_of("Cupboard"))
	_records(index_of("Records"))
	_plant(index_of("Plant"))
	_tunnels()


## x 2.4 .. 9.4, z 21.4 .. 28.4; the front open from 3.4 to 6.4.
func _corner_flat(i: int) -> void:
	var room := room_root(i)
	_gutted(i, 6.6, [Vector2(0.0, 1.3), Vector2(2.6, 4.9)], [Color(0.42, 0.34, 0.38), Color(0.36, 0.42, 0.34)], 4331)
	BrutalistKit.sandbags(batch_at(i, Vector3(3.4, 0.0, 23.1)), Vector3(2.9, 0.0, 23.1), Vector3(4.4, 0.0, 23.1), 5)
	GrimeKit.model(room, "sofa_02", Vector3(8.6, 0.0, 23.2), -90.0)
	GrimeKit.model(room, "Television_01", Vector3(7.5, 0.0, 22.2), 20.0)
	WarDamage.fire(room, Vector3(3.2, 0.0, 27.6), 0.4)
	painted(i, "boyz_bleed", Vector3(2.4, 1.8, 25.4), 2.0, 90.0)
	_box(i, "kicked-in wardrobe", "Coats, mostly, and a smell of smoke. They'd sewn what they had into a hem.", {"imperial_kin": 21}, Vector3(8.5, 0.0, 25.0))
	GrimeKit.model(room, "painted_wooden_cabinet", Vector3(8.9, 0.0, 24.9), -90.0)


## x 9.4 .. 17.4, z 21.4 .. 28.4; the front open from 13.4 to 16.4.
func _long_flat(i: int) -> void:
	var room := room_root(i)
	_gutted(i, 13.0, [Vector2(0.0, 1.4), Vector2(2.7, 5.0)], [Color(0.34, 0.4, 0.46), Color(0.5, 0.44, 0.34)], 4332)
	_upended(i, Vector3(14.6, 0.0, 23.3), 4.0)
	FurnitureKit.bunk(room, Vector3(16.6, 0.0, 27.0), 0.0, Color(0.36, 0.2, 0.2))
	FurnitureKit.washing_machine(room, Vector3(10.0, 0.0, 22.2), 20.0, Color(0.7, 0.68, 0.6), false, true, 0, 4332)
	GrimeKit.model(room, "SchoolChair_01", Vector3(11.4, 0.0, 24.4), 70.0)
	GrimeKit.model(room, "wooden_bookshelf_worn", Vector3(9.8, 0.0, 24.2), 90.0)
	painted(i, "war_hold", Vector3(17.4, 1.9, 24.4), 2.0, -90.0)
	_box(i, "medicine cabinet", "Off its wall, on its back, and shut. Whoever lived here took everything but the plasters.", {"bandage_roll": 2}, Vector3(10.2, 0.0, 27.8))
	MegablockKit.crate(room, Vector3(10.2, 0.0, 27.8), 14.0, "plastic")


## x 22.4 .. 30.4, z 21.4 .. 28.4. Three weeks' washing, and nobody's fetched it.
func _drying(i: int) -> void:
	var room := room_root(i)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4333
	for row in 4:
		var z := 22.4 + row * 1.2
		WashingLine.hang(batch_at(i, Vector3(26.4, 0.0, z)), Vector3(22.6, 2.4, z), Vector3(29.3, 2.4, z), rng, 0.14, 0.8)
	for k in 3:
		FurnitureKit.dryer_stack(room, Vector3(29.9, 0.0, 23.4 + k * 0.95), -90.0, Color(0.6, 0.6, 0.54), false, k + 1)
	FurnitureKit.bench(room, Vector3(23.2, 0.0, 27.9), 180.0, 1.3)
	GrimeKit.model(room, "wicker_basket_01", Vector3(22.9, 0.0, 26.6), 20.0)
	_box(i, "lost property", "Gloves, all lefts. Something's been pushed down the thumb of one.", {"imperial_kin": 10, "lockpick": 1}, Vector3(23.4, 0.0, 26.9))
	FurnitureKit.washing_machine(room, Vector3(28.6, 0.0, 28.0), 180.0, Color(0.66, 0.66, 0.6), false, false, 7, 4334)
	GrimeKit.model(room, "wicker_basket_01", Vector3(27.9, 0.0, 23.0), 70.0)
	GrimeKit.model(room, "wooden_bucket_01", Vector3(26.0, 0.0, 24.6), 0.0)
	MegablockKit.decal(room, "puddle", Vector3(25.6, 0.05, 25.0), Vector3(2.4, 0.0, 1.8), 30.0)
	hook(i, "atmo_drip", Vector3(26.0, 2.9, 24.6))


## x 10.4 .. 18.4, z 30.4 .. 37.4. It's the reason the Boyz came.
func _boiler(i: int) -> void:
	var room := room_root(i)
	var rust := GrimeMaterials.rusted_metal(Color(0.42, 0.36, 0.32))
	var iron := FurnitureKit.black_iron()
	for k in 2:
		var at := Vector3(12.6 + k * 3.4, 0.0, 35.6)
		var batch := batch_at(i, at)
		var lying := Basis(Vector3.RIGHT, PI / 2.0)
		batch.bevel_box(FurnitureKit.cast_concrete(), Vector3(2.0, 0.35, 2.8), _at(at + Vector3.UP * 0.17), 0.03)
		batch.cylinder(rust, 0.95, 2.6, Transform3D(lying, at + Vector3.UP * 1.3), true, true, 24)
		for z: float in [-1.2, -0.4, 0.4, 1.2]:
			batch.cylinder(iron, 0.99, 0.07, Transform3D(lying, at + Vector3(0.0, 1.3, z)), true, false, 24)
		batch.cylinder(iron, 0.4, 0.1, Transform3D(lying, at + Vector3(0.0, 1.2, -1.34)), true, false, 16)
		batch.cylinder(MegablockKit.glow(Color(1.0, 0.42, 0.1), 2.6 if k == 0 else 0.05), 0.16, 0.03, Transform3D(lying, at + Vector3(0.0, 1.2, -1.4)), true, false, 14)
		batch.rod(rust, 0.16, at + Vector3(0.0, 2.2, 0.6), at + Vector3(0.0, HEIGHT, 0.6))
	glow_light(i, Vector3(12.6, 1.3, 33.5), Color(1.0, 0.5, 0.2), 1.7, 6.0, PracticalLight.Kind.FIRE)
	GrimeKit.model(room, "metal_tool_chest", Vector3(17.9, 0.0, 32.0), -90.0)
	GrimeKit.model(room, "metal_stool_01", Vector3(14.3, 0.0, 33.0), 0.0)
	# Out through the wall, and what they've been feeding it.
	for entry: Array in [[2.5, 0.13], [2.8, 0.08]]:
		batch_at(i, Vector3(14.4, 0.0, 37.0)).rod(rust, entry[1], Vector3(10.6, entry[0], 37.1), Vector3(18.2, entry[0], 37.1))
	for k in 3:
		GrimeKit.model(room, "barrel_03", Vector3(17.8, 0.0, 33.4 + k * 0.75), k * 70.0)
	MegablockKit.rubbish_pile(room, Vector3(11.1, 0.0, 33.6), 0.6, 4335)
	GrimeKit.model(room, "wooden_crate_01", Vector3(11.0, 0.0, 31.4), 14.0)
	MegablockKit.decal(room, "oil", Vector3(15.6, 0.05, 32.6), Vector3(2.2, 0.0, 1.8), 50.0)
	painted(i, "boyz_vote", Vector3(10.4, 1.9, 32.6), 2.4, 90.0)
	_box(i, "boilerman's chest", "A Mechanicator's tools, oiled and wrapped. The name's been filed off every one, and the wrapping's new.", {"soldering_iron": 1, "scrap": 3, "copper_coil": 1}, Vector3(17.6, 0.0, 32.0), 1)
	hook(i, "atmo_steam_vent", Vector3(15.9, 2.3, 34.4), {"direction": Vector3.UP, "strength": 0.5})
	hook(i, "atmo_hum", Vector3(12.6, 1.3, 35.0), {"strength": 1.0})


## x 21.4 .. 28.4, z 30.4 .. 36.4. Neutral ground, about four metres of it.
func _cupboard(i: int) -> void:
	var room := room_root(i)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4336
	FurnitureKit.round_table(room, Vector3(25.0, 0.0, 33.6), Color(0.36, 0.3, 0.24), 0.45)
	for at: Vector3 in [Vector3(24.05, 0.0, 33.9), Vector3(25.95, 0.0, 33.3)]:
		GrimeKit.model(room, "folding_wooden_stool", at, at.x * 40.0)
	var batch := batch_at(i, Vector3(25.0, 0.0, 33.6))
	for k in 9:
		batch.box(MegablockKit.flat(Color(0.78, 0.74, 0.62) if k % 4 else Color(0.5, 0.1, 0.08), 0.8), Vector3(0.06, 0.003, 0.09), Transform3D(Basis(Vector3.UP, k * 1.3), Vector3(24.8 + 0.05 * k, 0.765 + 0.002 * k, 33.5 + 0.07 * (k % 4))), false)
	GrimeKit.model(room, "wooden_lantern_01", Vector3(25.05, 0.76, 33.85), 0.0, 1.0, false)
	glow_light(i, Vector3(25.0, 1.6, 33.6), WARM, 1.6, 6.0, PracticalLight.Kind.FIRE)
	for x: float in [22.3, 27.5]:
		KingsBarrack.mattress(batch_at(i, Vector3(x, 0.0, 35.2)), Transform3D(Basis.IDENTITY, Vector3(x, 0.0, 35.2)), Color(0.4, 0.12, 0.1) if x < 25.0 else Color(0.2, 0.34, 0.3))
	# A line down the middle of the floor. It's been scuffed out.
	batch.box_at(MegablockKit.flat(Color(0.66, 0.62, 0.54), 0.95), Vector3(0.05, 0.004, 1.1), Vector3(25.0, 0.036, 35.6), false)
	mark(i, "kings_crown", Vector3(22.3, 1.6, 36.4), Vector2(0.9, 0.8), 180.0)
	painted(i, "boyz_mark", Vector3(27.5, 1.6, 36.4), 0.9, 180.0)
	GrimeKit.model(room, "steel_frame_shelves_01", Vector3(28.0, 0.0, 32.0), -90.0)
	GrimeKit.model(room, "wooden_bucket_02", Vector3(22.0, 0.0, 33.6), 0.0)
	GrimeKit.model(room, "russian_food_cans_01", Vector3(26.4, 0.0, 34.9), 30.0, 1.0, false)
	FurnitureKit.rug(room, Vector3(25.0, 0.02, 33.6), Vector2(2.6, 2.0), 4.0, Color(0.34, 0.2, 0.16), Color(0.5, 0.44, 0.3))
	GrimeKit.model(room, "trashbag", Vector3(28.0, 0.0, 33.3), 0.0)
	WashingLine.hang(batch_at(i, Vector3(25.0, 0.0, 36.0)), Vector3(21.6, 2.4, 34.3), Vector3(21.9, 2.4, 36.2), rng, 0.1, 0.9)
	_box(i, "shared kitbag", "Two of everything, and one pair of scissors.", {"ration_bar": 2, "kaff_can": 1}, Vector3(21.9, 0.0, 32.2))
	MegablockKit.crate(room, Vector3(21.9, 0.0, 32.2), 5.0, "plastic")


## x -3.6 .. 3.4, z 36.4 .. 42.4. The committee's, back to the beginning.
func _records(i: int) -> void:
	var room := room_root(i)
	for k in 4:
		GrimeKit.model(room, "drawer_cabinet", Vector3(-3.1, 0.0, 38.2 + k * 0.95), 90.0)
	for x: float in [-0.9, 1.4]:
		GrimeKit.model(room, "steel_frame_shelves_01", Vector3(x, 0.0, 42.0), 180.0)
	GrimeKit.model(room, "metal_office_desk", Vector3(2.6, 0.0, 39.4), -90.0)
	GrimeKit.model(room, "desk_lamp_arm_01", Vector3(2.7, 0.76, 38.9), -120.0, 1.0, false)
	GrimeKit.model(room, "SchoolChair_01", Vector3(1.6, 0.0, 39.5), 90.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4341
	for k in 5:
		MegablockKit.crate(room, [Vector3(-2.9, 0.0, 42.0), Vector3(0.25, 0.0, 41.9), Vector3(0.2, 0.45, 41.9), Vector3(3.0, 0.0, 41.9), Vector3(2.9, 0.0, 37.2)][k], k * 7.0 - 12.0, "cardboard")
	for k in 46:
		var at := Vector3(rng.randf_range(-2.4, 2.9), 0.034 + k * 0.0004, rng.randf_range(37.0, 41.4))
		batch_at(i, at).box(MegablockKit.flat(Color(0.64, 0.6, 0.5).darkened(rng.randf() * 0.3), 0.95), Vector3(0.21, 0.002, 0.29), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), at), false)
	painted(i, "boyz_out", Vector3(3.4, 1.9, 41.2), 1.8, -90.0)
	_box(i, "filing cabinet", "REPAIRS, OUTSTANDING. It takes up the whole cabinet. The last folder's lift four, and it's still got somebody's lunch money in it.", {"imperial_kin": 16, "data_slate": 1}, Vector3(-2.7, 0.0, 41.0), 1)


## x -14.6 .. -5.6, z 36.4 .. 43.4. Air for the floor, when there was any.
func _plant(i: int) -> void:
	var room := room_root(i)
	var rust := GrimeMaterials.rusted_metal(Color(0.55, 0.48, 0.44))
	var steel := MegablockKit.metal_panel(Color(0.36, 0.38, 0.36))
	var at := Vector3(-12.2, 0.0, 41.2)
	var batch := batch_at(i, at)
	batch.bevel_box(FurnitureKit.cast_concrete(), Vector3(4.0, 0.22, 3.0), _at(at + Vector3.UP * 0.11), 0.03)
	batch.bevel_box(steel, Vector3(3.6, 2.0, 2.6), _at(at + Vector3.UP * 1.2), 0.03)
	batch.box_at(steel, Vector3(1.2, HEIGHT - 2.2, 1.2), at + Vector3(0.6, (HEIGHT + 2.2) / 2.0, 0.2), false)
	batch.cylinder(MegablockKit.flat(Color(0.02, 0.02, 0.02)), 0.8, 0.04, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(-0.5, 1.15, -1.31)), true, false, 24)
	for k in 6:
		batch.box(rust, Vector3(1.4, 0.16, 0.03), Transform3D(Basis(Vector3.BACK, k * PI / 6.0), at + Vector3(-0.5, 1.15, -1.34)), false)
	batch.rod(rust, 0.2, Vector3(-10.4, 2.7, 41.6), Vector3(-5.9, 2.7, 41.6))
	for k in 3:
		GrimeKit.model(room, "barrel_03", Vector3(-6.3, 0.0, 39.2 + k * 0.8), k * 50.0)
	GrimeKit.model(room, "tool_cart", Vector3(-13.9, 0.0, 37.6), 90.0)
	GrimeKit.model(room, "wooden_ladder_02", Vector3(-8.4, 0.0, 42.9), 0.0)
	mark(i, "stencil_sector", Vector3(-14.6, 1.7, 39.2), Vector2(1.4, 0.9), 90.0)
	MegablockKit.decal(room, "oil", Vector3(-9.4, 0.05, 39.8), Vector3(2.4, 0.0, 1.9), 30.0)
	_box(i, "filter locker", "A heap of filters, black as boots, and one in its wrapper with SAVE THIS ONE on it.", {"batteries": 2, "scrap": 2}, Vector3(-6.5, 0.0, 37.6))
	MegablockKit.crate(room, Vector3(-6.5, 0.0, 37.6), 0.0, "military")
	hook(i, "atmo_hum", at + Vector3.UP, {"strength": 0.9})


func _tunnels() -> void:
	_way_sign("RunKings", "SERVICE WEST", Vector3(34.4, 1.9, 19.4), -90.0)
	_way_sign("RunSouth", "DRYING", Vector3(24.6, 1.7, 28.4), 0.0)
	_way_sign("RunSouth", "BOILERS", Vector3(12.5, 1.9, 30.4), 180.0)
	_way_sign("RunNorth", "RECORDS", Vector3(-2.5, 1.9, 36.4), 180.0)
	_way_sign("RunNorth", "AIR PLANT", Vector3(-12.6, 1.9, 36.4), 180.0)
	var south := index_of("RunSouth")
	GrimeKit.model(room_root(south), "wooden_crate_01", Vector3(20.0, 0.0, 30.0), 12.0)
	GrimeKit.model(room_root(south), "trashbag", Vector3(8.6, 0.0, 30.0), 80.0)
	mark(south, "rust_streak", Vector3(8.0, 1.8, 28.4), Vector2(1.2, 1.6), 0.0)
	var north := index_of("RunNorth")
	GrimeKit.model(room_root(north), "plastic_crate_03", Vector3(-18.6, 0.0, 36.0), 8.0)
	GrimeKit.model(room_root(north), "street_rat", Vector3(-21.0, 0.0, 35.2), 70.0, 1.0, false)
	painted(north, "boyz_danger", Vector3(-22.0, 1.6, 36.4), 1.9, 180.0)
	mark(north, "leak", Vector3(-5.4, 1.7, 34.4), Vector2(1.4, 1.7), 0.0)
	var kings := index_of("RunKings")
	painted(kings, "kings_keep_out", Vector3(32.4, 1.5, 22.4), 1.5, 90.0)
	GrimeKit.model(room_root(kings), "hand_truck", Vector3(33.9, 0.0, 27.6), -90.0)
