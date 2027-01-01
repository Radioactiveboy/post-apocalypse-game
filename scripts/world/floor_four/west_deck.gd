class_name WestDeck
extends RoomGrid
## The west of Floor 4 (FloorFour). At the north end of it, on the Boyz' side
## of the weld, the stair up from Floor 3 comes out. On the other side are two
## flats people tried to get out of, and the water.
##
## The west side's frame: +Z into the block, and +X is the world's south.

const SIDE := 3
const HEIGHT := 3.2
const STAIR_GATE := Vector2(-16.6, -13.6)
const HOME_BREACH := Vector2(1.4, 3.4)
const WATER_GATE := Vector2(12.4, 15.4)
## Where the weld crosses, and the door in it.
const WELD_X := -5.0
const WELD_DOOR_Z := 20.35
const PUMP := Vector3(13.0, 0.0, 30.6)


func _init() -> void:
	transform = Megablock.side_frame(SIDE) * Transform3D(Basis.IDENTITY, Vector3(0.0, FourthFloor.FLOOR_Y, 0.0))
	areas = [
		["StairHead", "stair", Rect2(-16.6, 21.4, 3.0, 4.0), HEIGHT],
		["Homes", "homes", Rect2(-3.6, 21.4, 12.0, 10.0), HEIGHT],
		["WaterFront", "water", Rect2(9.4, 21.4, 11.0, 4.0), HEIGHT],
		["Water", "water", Rect2(9.4, 25.4, 11.0, 16.0), 6.0],
	]
	doors = [
		[across_z(STAIR_GATE.x, STAIR_GATE.y, 21.4), "gate"],
		[across_z(HOME_BREACH.x, HOME_BREACH.y, 21.4), "gate"],
		[across_z(WATER_GATE.x, WATER_GATE.y, 21.4), "gate"],
	]


func _ready() -> void:
	lay_out()
	for i in areas.size():
		shell(i, GrimeMaterials.concrete_floor(RoomGrid.FLOOR_TINT))
	_stair_head()
	_homes()
	_water()
	for i in areas.size():
		var r := rect(i).grow(-0.35)
		FloorGrime.strew(self, i, r, int(r.get_area() * 0.5), 4900 + i)
		PlantFittings.roof(self, i, 4920 + i, [], i == 1)
	finish()


func _stair_head() -> void:
	var batch := batch_at(0, Vector3(-15.1, 0.0, 24.0))
	# The top of the flight, going down into the dark behind a half-open plate.
	batch.box_at(MegablockKit.flat(Color(0.012, 0.012, 0.014)), Vector3(2.3, 2.3, 0.05), Vector3(-15.1, 1.15, 25.21), false)
	var iron := FloorGrime.iron(Color(0.4, 0.38, 0.36))
	for s: float in [-1.0, 1.0]:
		batch.box_at(iron, Vector3(0.16, 2.46, 0.24), Vector3(-15.1 + s * 1.2, 1.23, 25.13), false)
	batch.box_at(iron, Vector3(2.56, 0.18, 0.24), Vector3(-15.1, 2.38, 25.13), false)
	batch.box_at(MegablockKit.hazard_stripes(), Vector3(2.24, 0.02, 0.2), Vector3(-15.1, 0.035, 25.05), false)
	# The first few treads of it, before the light gives out, and the rail.
	for k in 5:
		var near := 1.0 - k * 0.17
		batch.box_at(MegablockKit.flat(Color(0.2, 0.19, 0.17) * near * near), Vector3(2.16 - 0.16 * k, 0.03, 0.01), Vector3(-15.1, 0.08 + k * 0.105, 25.175), false)
	for s: float in [-1.0, 1.0]:
		batch.rod(FurnitureKit.bright_metal(), 0.022, Vector3(-15.1 + s * 0.98, 1.0, 24.75), Vector3(-15.1 + s * 0.98, 1.0, 25.18), true)
		batch.rod(FurnitureKit.bright_metal(), 0.022, Vector3(-15.1 + s * 0.98, 1.0, 24.75), Vector3(-15.1 + s * 0.98, 0.0, 24.75), true)
	# Its plate, on hinges, stood open against the wall.
	var leaf := Transform3D(Basis(Vector3.UP, 1.36), Vector3(-16.17, 1.15, 24.42))
	batch.bevel_box(PlantFittings.enamel(Color(0.2, 0.25, 0.23), 0.25), Vector3(1.15, 2.26, 0.07), leaf, 0.015, false)
	for y: float in [-0.8, 0.0, 0.8]:
		batch.box(iron, Vector3(1.08, 0.1, 0.03), leaf * Transform3D(Basis.IDENTITY, Vector3(0.0, y, 0.045)), false)
	batch.box(FurnitureKit.bright_metal(), Vector3(0.05, 0.3, 0.06), leaf * Transform3D(Basis.IDENTITY, Vector3(0.45, 0.0, 0.08)), false)
	BrutalistKit.sandbags(batch, Vector3(-14.2, 0.0, 22.2), Vector3(-14.2, 0.0, 23.4), 3)
	lamp(0, Vector3(-15.1, HEIGHT - 0.1, 23.2), BoyzFront.GREEN, 1.2, 6.5, PracticalLight.Kind.STEADY, true)
	painted(0, "boyz_four", Vector3(-16.41, 1.7, 23.4), 1.4, 90.0)
	var door := AreaDoor.new()
	door.name = "WayDown"
	door.label = "Down to Floor 3"
	door.target = FloorThree.AREA
	door.position = Vector3(-15.1, 0.0, 24.8)
	door.size = Vector3(2.4, 2.2, 1.0)
	add_child(door)


## x -3.6 .. 8.4, z 21.4 .. 31.4. Two flats, this side of the line by about
## three metres.
func _homes() -> void:
	var i := index_of("Homes")
	var room := room_root(i)
	var rng := RandomNumberGenerator.new()
	rng.seed = 431
	KingsBarrack.broken_wall(self, i, [Vector2(2.4, 24.4), Vector2(2.4, 31.2), [Vector2(0.0, 2.2), Vector2(3.9, 6.8)], Color(0.42, 0.34, 0.24), Color(0.3, 0.38, 0.4)], rng)
	# Everything they had, stacked against the side nearest the weld. Then not.
	for spot: Array in [["painted_wooden_cabinet", -3.05, 22.4, 90.0], ["wooden_bookshelf_worn", -3.1, 24.2, 90.0], ["sofa_02", -2.75, 27.3, 84.0]]:
		GrimeKit.model(room, spot[0], Vector3(spot[1], 0.0, spot[2]), spot[3])
	GrimeKit.model(room, "small_wooden_table_01", Vector3(-2.5, 0.71, 27.3), 84.0, 1.0, false)
	GrimeKit.model(room, "plastic_monobloc_chair_01", Vector3(-1.9, 0.0, 22.3), 200.0)
	for k in 5:
		PlantFittings.goods(batch_at(i, Vector3(-3.1, 0.0, 24.2)), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-3.1, [0.11, 0.39, 0.67, 0.96, 1.28][k], 24.2)), 1.15, 0.34, 0.2, 560 + k, 0.35)
	FurnitureKit.bunk(room, Vector3(-2.3, 0.0, 30.7), 90.0, Color(0.34, 0.26, 0.2))
	GrimeKit.model(room, "drawer_cabinet", Vector3(0.2, 0.0, 30.95), 180.0)
	FurnitureKit.rug(room, Vector3(5.4, 0.0, 26.0), Vector2(3.0, 2.4), 4.0, Color(0.3, 0.14, 0.1), Color(0.5, 0.42, 0.28))
	# A kitchen along the far wall.
	PlantFittings.table(batch_at(i, Vector3(7.9, 0.0, 23.2)), Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(7.85, 0.0, 22.9)), Vector2(1.9, 0.7), Color(0.5, 0.42, 0.34))
	GrimeKit.model(room, "pot_enamel_01", Vector3(7.85, 0.78, 22.6), 20.0, 1.3, false)
	GrimeKit.model(room, "vintage_electric_kettle", Vector3(7.9, 0.78, 23.3), 200.0, 1.0, false)
	GrimeKit.model(room, "wooden_bucket_02", Vector3(6.4, 0.0, 22.05), 0.0)
	PlantFittings.radiator(batch_at(i, Vector3(8.0, 0.0, 26.6)), Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(8.25, 0.0, 26.6)), 11)
	PlantFittings.coats(batch_at(i, Vector3(5.2, 0.0, 21.8)), Transform3D(Basis.IDENTITY, Vector3(5.0, 1.8, 21.63)), 1.5, 3, 561, 1.0)
	PlantFittings.boots(batch_at(i, Vector3(4.6, 0.0, 21.9)), Transform3D(Basis.IDENTITY, Vector3(4.6, 0.0, 21.85)))
	PlantFittings.boots(batch_at(i, Vector3(5.1, 0.0, 21.9)), Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.65), Vector3(5.1, 0.0, 21.8)))
	FurnitureKit.round_table(room, Vector3(5.4, 0.0, 26.0), Color(0.34, 0.25, 0.16))
	for at: Array in [[4.5, 26.2, 90.0], [6.3, 25.7, -80.0], [5.5, 27.0, 190.0]]:
		GrimeKit.model(room, "wooden_stool_01", Vector3(at[0], 0.0, at[1]), at[2])
	# Dinner for three, still laid.
	for k in 3:
		GrimeKit.model(room, "wooden_bowl_02", Vector3(5.4 + cos(k * 2.1) * 0.27, 0.78, 26.0 + sin(k * 2.1) * 0.27), k * 50.0, 0.9, false)
	GrimeKit.model(room, "small_wooden_table_01", Vector3(7.95, 0.0, 28.6), -90.0)
	GrimeKit.model(room, "Television_01", Vector3(7.95, 0.53, 28.6), -90.0, 1.0, false)
	KingsBarrack.mattress(batch_at(i, Vector3(6.4, 0.0, 30.3)), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(6.4, 0.0, 30.7)), Color(0.4, 0.3, 0.34))
	painted(i, "night_let_us", Vector3(-3.6, 1.95, 28.6), 2.2, 90.0)
	painted(i, "night_scratches", Vector3(-3.6, 1.3, 25.9), 1.4, 90.0)
	painted(i, "night_hands", Vector3(0.0, 1.2, 21.4), 1.9, 0.0)
	painted(i, "night_whose", Vector3(8.4, 1.6, 25.1), 1.7, -90.0)
	PlantLamp.hang(self, i, Vector3(5.2, 3.1, 26.0), "light", 0.8, 7.0, false, Color(1.0, 0.6, 0.35), true)
	stash(i, "packed bag", "Three toothbrushes, a tin of peaches and the keys. Packed by somebody who thought they'd be let through.", {"canned_food": 1, "water": 1, "imperial_kin": 16}, Vector3(0.6, 0.0, 22.2)).is_theirs = false
	GrimeKit.model(room, "vintage_suitcase", Vector3(0.6, 0.0, 22.2), 24.0)
	hook(i, "atmo_drip", Vector3(7.2, 3.0, 29.6))


## x 9.4 .. 20.4, z 21.4 .. 41.4. Three pumps, and the tank everybody below
## has been drinking out of.
func _water() -> void:
	var i := index_of("Water")
	var front := index_of("WaterFront")
	for k in 3:
		var at := Vector3(11.4 + k * 3.5, 0.0, 32.0)
		PlantKit.pump(batch_at(i, at), Transform3D(Basis.IDENTITY, at))
	PlantKit.tank(batch_at(i, Vector3(14.9, 0.0, 39.4)), Transform3D(Basis(Vector3.UP, PI), Vector3(14.9, 0.0, 39.0)), Vector3(9.6, 4.2, 4.2))
	PlantFittings.step(batch_at(i, Vector3(14.9, 0.0, 25.6)), Transform3D(Basis.IDENTITY, Vector3(14.9, 0.0, 25.4)), 11.0, HEIGHT, 6.0)
	var main := FloorGrime.iron(Color(0.5, 0.45, 0.42))
	GrimeKit.pipe_run(room_root(i), Vector3(9.6, 3.0, 32.55), Vector3(20.2, 3.0, 32.55), 0.16, main)
	GrimeKit.pipe_run(room_root(i), Vector3(9.6, 4.9, 35.6), Vector3(20.2, 4.9, 35.6), 0.22, main)
	for x: float in [11.0, 14.9, 18.8]:
		batch_at(i, Vector3(x, 0.0, 33.0)).rod(FurnitureKit.black_iron(), 0.014, Vector3(x, 3.0, 32.55), Vector3(x, 6.0, 32.55))
		batch_at(i, Vector3(x, 0.0, 35.6)).rod(FurnitureKit.black_iron(), 0.014, Vector3(x, 4.9, 35.6), Vector3(x, 6.0, 35.6))
	# The starters for them, by the way in, and somewhere to sit and listen.
	var near := batch_at(i, Vector3(20.0, 0.0, 28.0))
	PlantKit.switchgear(near, Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(19.88, 0.0, 28.0)), 3, 571)
	for k in 3:
		near.rod(PlantFittings.zinc(), 0.04, Vector3(19.94, 2.3, 27.0 + k), Vector3(19.94, 6.0, 27.0 + k))
	GrimeKit.model(room_root(i), "metal_stool_01", Vector3(19.4, 0.0, 30.6), 0.0)
	GrimeKit.model(room_root(i), "barrel_03", Vector3(9.95, 0.0, 26.2), 0.0)
	GrimeKit.model(room_root(i), "barrel_03", Vector3(10.0, 0.0, 26.95), 50.0)
	GrimeKit.model(room_root(i), "wooden_ladder_02", Vector3(10.1, 0.0, 34.6), 90.0)
	# An inch of it on the floor, and it's not all water.
	MegablockKit.decal(room_root(i), "puddle", Vector3(12.4, 0.05, 28.6), Vector3(3.4, 0.0, 2.6), 20.0)
	MegablockKit.decal(room_root(i), "puddle", Vector3(17.4, 0.05, 35.6), Vector3(3.0, 0.0, 2.2), 200.0)
	var sheet := MegablockKit.flat(Color(0.06, 0.085, 0.07), 0.05, 0.2)
	batch_at(i, Vector3(14.9, 0.0, 30.0)).skin(sheet, _pool(), Transform3D(Basis.IDENTITY, Vector3(14.9, 0.036, 32.2)))
	FurnitureKit.locker_bank(room_root(front), Vector3(18.6, 0.0, 21.95), 0.0, 3, Color(0.28, 0.34, 0.32), 60)
	GrimeKit.model(room_root(front), "wooden_bucket_01", Vector3(10.2, 0.0, 22.2), 0.0)
	PlantFittings.form(batch_at(front, Vector3(18.6, 0.0, 23.2)), Transform3D(Basis.IDENTITY, Vector3(18.6, 0.0, 23.2)), 1.5)
	PlantFittings.coats(batch_at(front, Vector3(20.0, 0.0, 23.6)), Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(20.25, 1.8, 23.9)), 1.6, 4, 572)
	GrimeKit.model(room_root(front), "WetFloorSign_01", Vector3(16.3, 0.0, 24.6), 20.0)
	for k in 4:
		GrimeKit.model(room_root(front), "plastic_jerrycan", Vector3(10.0 + 0.45 * k, 0.0, 24.6), k * 70.0)
	for spot: Array in [[12.4, 28.4, false], [17.4, 28.4, true], [14.9, 34.8, false]]:
		PlantLamp.hang(self, i, Vector3(spot[0], 5.0, spot[1]), "water", 1.5, 9.0, false, Color(0.66, 0.9, 0.95), spot[2])
	PlantLamp.hang(self, front, Vector3(15.0, 3.1, 23.4), "light", 0.7, 7.0, false, Color(0.9, 0.35, 0.22), true)
	painted(i, "night_water", Vector3(9.4, 2.9, 30.4), 3.4, 90.0)
	painted(i, "night_whose", Vector3(20.4, 1.7, 33.0), 2.0, -90.0)
	painted(front, "night_water", Vector3(10.6, 1.8, 21.4), 1.5, 0.0)
	stash(i, "filter trap", "Hair, mostly. And a clean filter, in its wrapper, that somebody fished out and dried.", {"scrap": 2, "imperial_kin": 5, "plant_filter": 1}, Vector3(19.6, 0.0, 35.6)).is_theirs = false
	hook(i, "atmo_drip", Vector3(12.0, 5.6, 34.6))
	hook(i, "atmo_drip", Vector3(17.6, 5.6, 29.4))
	hook(front, "atmo_drip", Vector3(13.6, 3.0, 24.4))


## The edge of standing water: a ring that wanders, round a middle.
func _pool() -> Array[PackedVector3Array]:
	var middle := PackedVector3Array()
	var edge := PackedVector3Array()
	for k in 49:
		var a := -TAU * k / 48.0
		var away := 1.0 + 0.12 * sin(a * 3.0 + 1.0) + 0.07 * sin(a * 7.0)
		middle.append(Vector3.ZERO)
		edge.append(Vector3(cos(a) * 4.4 * away, 0.0, sin(a) * 3.0 * away))
	return [middle, edge]
