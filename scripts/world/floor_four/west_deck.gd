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
	FloorGrime.cables(self, 1, rect(1).grow(-0.35), 2, 4920)
	finish()


func _stair_head() -> void:
	var batch := batch_at(0, Vector3(-15.1, 0.0, 24.0))
	# The top of the flight, going down into the dark behind a half-open plate.
	batch.box_at(MegablockKit.flat(Color(0.012, 0.012, 0.014)), Vector3(2.3, 2.3, 0.05), Vector3(-15.1, 1.15, 25.21), false)
	batch.bevel_box(FloorGrime.iron(Color(0.36, 0.38, 0.35)), Vector3(1.3, 2.3, 0.1), Transform3D(Basis(Vector3.UP, 0.5), Vector3(-16.0, 1.15, 24.8)), 0.02, false)
	for k in 3:
		batch.box_at(MegablockKit.concrete_floor(), Vector3(2.2, 0.04, 0.26), Vector3(-15.1, 0.03 - 0.0 * k, 24.3 + k * 0.28), false)
		batch.box_at(FurnitureKit.black_iron(), Vector3(2.2, 0.045, 0.03), Vector3(-15.1, 0.035, 24.18 + k * 0.28), false)
	BrutalistKit.sandbags(batch, Vector3(-14.2, 0.0, 22.2), Vector3(-14.2, 0.0, 23.4), 3)
	lamp(0, Vector3(-15.1, HEIGHT - 0.1, 23.2), BoyzFront.GREEN, 1.2, 6.5, PracticalLight.Kind.STEADY, true)
	painted(0, "boyz_four", Vector3(-16.6, 1.7, 23.4), 1.4, 90.0)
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
	for spot: Array in [["painted_wooden_cabinet", -2.9, 22.6, 90.0], ["wooden_bookshelf_worn", -3.0, 24.6, 90.0], ["sofa_02", -2.4, 27.2, 70.0]]:
		GrimeKit.model(room, spot[0], Vector3(spot[1], 0.0, spot[2]), spot[3])
	FurnitureKit.bunk(room, Vector3(-1.9, 0.0, 30.2), 90.0, Color(0.34, 0.26, 0.2))
	FurnitureKit.round_table(room, Vector3(5.4, 0.0, 26.0), Color(0.34, 0.25, 0.16))
	for at: Array in [[4.5, 26.2, 90.0], [6.3, 25.7, -80.0], [5.5, 27.0, 190.0]]:
		GrimeKit.model(room, "wooden_stool_01", Vector3(at[0], 0.0, at[1]), at[2])
	# Dinner for three, still laid.
	for k in 3:
		GrimeKit.model(room, "wooden_bowl_02", Vector3(5.4 + cos(k * 2.1) * 0.27, 0.78, 26.0 + sin(k * 2.1) * 0.27), k * 50.0, 0.9, false)
	GrimeKit.model(room, "Television_01", Vector3(7.8, 0.0, 28.4), -90.0)
	KingsBarrack.mattress(batch_at(i, Vector3(6.4, 0.0, 30.3)), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(6.4, 0.0, 30.4)), Color(0.4, 0.3, 0.34))
	painted(i, "night_let_us", Vector3(-3.6, 1.7, 29.0), 2.4, 90.0)
	painted(i, "night_scratches", Vector3(-3.6, 1.1, 25.8), 2.0, 90.0)
	painted(i, "night_hands", Vector3(0.0, 1.2, 21.4), 1.9, 0.0)
	painted(i, "night_whose", Vector3(8.4, 1.6, 24.8), 1.8, -90.0)
	PlantLamp.hang(self, i, Vector3(5.2, 3.1, 26.0), "light", 0.8, 7.0, false, Color(1.0, 0.6, 0.35), true)
	stash(i, "packed bag", "Three toothbrushes, a tin of peaches and the keys. Packed by somebody who thought they'd be let through.", {"canned_food": 1, "water": 1, "imperial_kin": 16}, Vector3(1.0, 0.0, 22.4)).is_theirs = false
	GrimeKit.model(room, "vintage_suitcase", Vector3(1.0, 0.0, 22.4), 24.0)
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
	GrimeKit.pipe_run(room_root(i), Vector3(9.9, 3.0, 32.55), Vector3(20.0, 3.0, 32.55), 0.16)
	GrimeKit.pipe_run(room_root(i), Vector3(9.9, 4.6, 36.0), Vector3(20.0, 4.6, 36.0), 0.22)
	# An inch of it on the floor, and it's not all water.
	var sheet := MegablockKit.flat(Color(0.03, 0.045, 0.05), 0.04, 0.3)
	batch_at(i, Vector3(14.9, 0.0, 30.0)).box_at(sheet, Vector3(8.6, 0.01, 8.0), Vector3(15.2, 0.035, 32.0), false)
	FurnitureKit.locker_bank(room_root(front), Vector3(18.6, 0.0, 21.95), 0.0, 3, Color(0.28, 0.34, 0.32), 60)
	GrimeKit.model(room_root(front), "wooden_bucket_01", Vector3(10.2, 0.0, 22.2), 0.0)
	for k in 4:
		GrimeKit.model(room_root(front), "plastic_jerrycan", Vector3(10.0 + 0.45 * k, 0.0, 24.6), k * 70.0)
	for spot: Array in [[12.4, 28.4, false], [17.4, 28.4, true], [14.9, 34.8, false]]:
		PlantLamp.hang(self, i, Vector3(spot[0], 5.0, spot[1]), "water", 1.5, 9.0, false, Color(0.66, 0.9, 0.95), spot[2])
	PlantLamp.hang(self, front, Vector3(15.0, 3.1, 23.4), "light", 0.7, 7.0, false, Color(0.9, 0.35, 0.22), true)
	painted(i, "night_water", Vector3(9.4, 2.9, 30.4), 3.4, 90.0)
	painted(i, "night_whose", Vector3(20.4, 1.7, 33.4), 2.2, -90.0)
	painted(front, "night_water", Vector3(10.6, 1.8, 21.4), 1.5, 0.0)
	stash(i, "filter trap", "Hair, mostly.", {"scrap": 2, "imperial_kin": 5}, Vector3(19.6, 0.0, 35.6)).is_theirs = false
	hook(i, "atmo_drip", Vector3(12.0, 5.6, 34.6))
	hook(i, "atmo_drip", Vector3(17.6, 5.6, 29.4))
	hook(front, "atmo_drip", Vector3(13.6, 3.0, 24.4))
