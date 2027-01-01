class_name EastDeck
extends RoomGrid
## The east of Floor 4's dark side (FloorFour): the air hall, with the fan
## that stopped one night in the spring, and the stair to Floor 5, which has
## been full of whatever the fan used to take away ever since.
##
## The east side's frame: +Z into the block, and +X is the world's north.

const SIDE := 1
const HEIGHT := 3.2
const AIR_GATE := Vector2(3.4, 6.4)
const STAIR_GATE := Vector2(-14.6, -11.6)
## The fan's middle, its front facing -Z, out into the hall.
const FAN := Vector3(5.4, 0.0, 44.0)
## The hand crank, and the button that starts it once it's turned over.
const CRANK := Vector3(0.9, 0.0, 42.6)
## How long the gas takes to clear off the stair, and where it hangs.
const GAS := Rect2(-18.4, 24.4, 9.6, 8.8)
const FLIGHT_X := Vector2(-15.6, -11.6)
const FOOT_Z := 25.6
const STEPS := 12
const RISE := 1.0 / 6.0
const TREAD := 0.3
const LANDING_Z := FOOT_Z + STEPS * TREAD
const LANDING_Y := STEPS * RISE
## The door at the top of it, in front.
const TOP := Vector3(-13.6, LANDING_Y, 32.2)

var rotor: Node3D


func _init() -> void:
	transform = Megablock.side_frame(SIDE) * Transform3D(Basis.IDENTITY, Vector3(0.0, FourthFloor.FLOOR_Y, 0.0))
	areas = [
		["Plenum", "air", Rect2(-5.6, 21.4, 22.0, 6.0), HEIGHT],
		["Air", "air", Rect2(-5.6, 27.4, 22.0, 18.0), 7.0],
		["Stair5", "stair", Rect2(-18.6, 21.4, 10.0, 12.0), 5.6],
	]
	doors = [
		[across_z(AIR_GATE.x, AIR_GATE.y, 21.4), "gate"],
		[across_z(STAIR_GATE.x, STAIR_GATE.y, 21.4), "gate"],
	]


func _ready() -> void:
	lay_out()
	for i in areas.size():
		shell(i, GrimeMaterials.concrete_floor(RoomGrid.FLOOR_TINT))
	_plenum()
	_air()
	_stair()
	for i in areas.size():
		var r := rect(i).grow(-0.35)
		FloorGrime.strew(self, i, r, int(r.get_area() * 0.3), 4700 + i)
	FloorGrime.cables(self, 0, rect(0).grow(-0.35), 3, 4720)
	finish()


## The low front of the hall: lockers, and where they hung their coats up.
func _plenum() -> void:
	var i := index_of("Plenum")
	var room := room_root(i)
	FurnitureKit.locker_bank(room, Vector3(-2.4, 0.0, 21.95), 0.0, 5, Color(0.28, 0.34, 0.32), 20)
	FurnitureKit.locker_bank(room, Vector3(12.4, 0.0, 21.95), 0.0, 6, Color(0.28, 0.34, 0.32), 30)
	FurnitureKit.bench(room, Vector3(-2.4, 0.0, 23.3), 0.0, 2.4)
	FurnitureKit.bench(room, Vector3(12.4, 0.0, 23.3), 0.0, 2.4)
	for x: float in [-4.0, 15.0]:
		MegablockKit.crate(room, Vector3(x, 0.0, 26.0), x * 9.0, "cargo")
	for a: Array in [[-5.2, 1.2], [1.6, 8.2], [9.0, 16.0]]:
		PlantKit.duct(batch_at(i, Vector3(a[0], 0.0, 25.0)), Vector3(a[0], 2.75, 25.0), Vector3(a[1], 2.75, 25.0), 0.9, 0.7)
	PlantLamp.hang(self, i, Vector3(1.0, 3.1, 23.6), "air", 1.1, 8.0)
	PlantLamp.hang(self, i, Vector3(10.4, 3.1, 23.6), "light", 0.8, 7.0, false, Color(0.9, 0.35, 0.22), true)
	painted(i, "night_air", Vector3(8.6, 1.9, 21.4), 2.0, 0.0)
	painted(i, "night_register", Vector3(-5.6, 1.7, 24.4), 1.6, 90.0)
	stash(i, "coat pockets", "Forty-one coats on forty-one hooks. They came to work in them and nobody's gone home.", {"imperial_kin": 13, "brass_lighter": 1, "bandage_roll": 1}, Vector3(13.0, 0.0, 22.6)).is_theirs = false


## x -5.6 .. 16.4, z 27.4 .. 45.4, seven metres high.
func _air() -> void:
	var i := index_of("Air")
	var room := room_root(i)
	var face := Transform3D(Basis(Vector3.UP, PI), FAN)
	PlantKit.fan_housing(batch_at(i, FAN), face)
	rotor = PlantKit.fan_rotor()
	rotor.transform = face * Transform3D(Basis.IDENTITY, Vector3(0.0, PlantKit.FAN_RADIUS + 0.6, 0.05))
	room.add_child(rotor)
	# Two dead ones, either side, with things grown over them.
	for x: float in [-2.6, 13.4]:
		PlantKit.tank(batch_at(i, Vector3(x, 0.0, 44.0)), Transform3D(Basis(Vector3.UP, PI), Vector3(x, 0.0, 44.1)), Vector3(3.4, 3.4, 1.8))
	# The crank's own stand.
	var stand := batch_at(i, CRANK)
	stand.bevel_box(FloorGrime.iron(Color(0.5, 0.36, 0.14)), Vector3(0.7, 1.1, 0.7), Transform3D(Basis.IDENTITY, CRANK + Vector3(0.0, 0.55, 0.3)), 0.03)
	stand.rod(FurnitureKit.bright_metal(), 0.05, CRANK + Vector3(0.0, 0.95, 0.0), CRANK + Vector3(0.0, 0.95, -0.14), true)
	# Trunks of duct up the walls and over.
	for k in 4:
		var x := -4.6 + k * 6.4
		PlantKit.duct(batch_at(i, Vector3(x, 0.0, 34.0)), Vector3(x, 6.2, 28.2), Vector3(x, 6.2, 44.8), 1.2, 1.0)
	for x: float in [-4.9, 15.7]:
		for z: float in [31.0, 37.0]:
			PlantKit.duct(batch_at(i, Vector3(x, 0.0, z)), Vector3(x, 0.0, z), Vector3(x, 5.7, z), 1.0, 1.0)
			batch_at(i, Vector3(x, 0.0, z)).add_solid(Vector3(1.0, 4.0, 1.0), Transform3D(Basis.IDENTITY, Vector3(x, 2.0, z)))
	# Filter frames in rows, which is a maze if you're in a hurry.
	for spot: Array in [[0.4, 31.4, 4.0], [10.6, 31.4, 4.4], [5.4, 35.2, 5.2], [-1.6, 38.4, 3.0], [12.0, 38.6, 3.6]]:
		_filters(batch_at(i, Vector3(spot[0], 0.0, spot[1])), Vector3(spot[0], 0.0, spot[1]), spot[2], int(spot[0] * 3.0 + spot[1]))
	GrimeKit.model(room, "tool_cart", Vector3(8.6, 0.0, 33.2), 40.0)
	GrimeKit.model(room, "metal_tool_chest", Vector3(15.6, 0.0, 41.6), -90.0)
	GrimeKit.model(room, "wooden_ladder_02", Vector3(-4.6, 0.0, 41.4), 90.0)
	for spot: Array in [[0.4, 29.6, false], [10.4, 29.6, false], [5.4, 38.0, false], [-1.0, 41.4, true], [12.4, 41.6, false]]:
		PlantLamp.hang(self, i, Vector3(spot[0], 5.4, spot[1]), "air", 1.8, 10.5, false, Color(0.82, 0.94, 0.92), spot[2])
	painted(i, "night_air", Vector3(16.4, 3.0, 34.0), 4.0, -90.0)
	painted(i, "night_ten_past", Vector3(-5.6, 2.2, 34.0), 2.8, 90.0)
	painted(i, "night_we_slept", Vector3(9.9, 1.6, 45.4), 2.0, 180.0)
	stash(i, "fitter's chest", "Every tool in it's been cleaned, oiled and put back in the wrong place, in size order, by somebody who couldn't see.", {"scrap": 3, "copper_coil": 1, "fuse_pack": 1}, Vector3(15.2, 0.0, 41.6), 1).is_theirs = false
	hook(i, "atmo_dust", Vector3(5.4, 2.6, 36.0), {"extents": world_extents(Vector3(10.0, 2.6, 8.5)), "strength": 1.6})
	hook(i, "atmo_drip", Vector3(8.0, 6.6, 37.0))


## A rack of air filters gone black, about head high.
func _filters(batch: MeshBatch, at: Vector3, wide: float, rng_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var iron := FurnitureKit.black_iron()
	for k in int(wide):
		var x := at.x - wide / 2.0 + (k + 0.5) * wide / int(wide)
		for row in 2:
			if rng.randf() < 0.12:
				continue
			batch.box_at(FurnitureKit.cloth(Color(0.12, 0.12, 0.11).lightened(rng.randf() * 0.08)), Vector3(wide / int(wide) - 0.1, 0.94, 0.16), Vector3(x, 0.6 + row * 1.02, at.z), false)
		batch.box_at(iron, Vector3(0.06, 2.2, 0.24), Vector3(x - wide / int(wide) / 2.0, 1.1, at.z), false)
	for y: float in [0.08, 1.1, 2.16]:
		batch.box_at(iron, Vector3(wide, 0.06, 0.24), Vector3(at.x, y, at.z), false)
	batch.add_solid(Vector3(wide, 2.2, 0.26), Transform3D(Basis.IDENTITY, at + Vector3.UP * 1.1))


## x -18.6 .. -8.6, z 21.4 .. 33.4: up twelve steps to a door.
func _stair() -> void:
	var i := index_of("Stair5")
	var batch := batch_at(i, Vector3(-13.6, 0.0, 28.0))
	var concrete := MegablockKit.concrete()
	var wide := FLIGHT_X.y - FLIGHT_X.x
	var x := (FLIGHT_X.x + FLIGHT_X.y) / 2.0
	for k in STEPS:
		var top := RISE * (k + 1)
		batch.box_at(MegablockKit.concrete_floor(), Vector3(wide, top, TREAD), Vector3(x, top / 2.0, FOOT_Z + TREAD * (k + 0.5)), false)
		batch.box_at(FurnitureKit.black_iron(), Vector3(wide, 0.03, 0.04), Vector3(x, top - 0.012, FOOT_Z + TREAD * k + 0.018), false)
	var run := Vector2(STEPS * TREAD, LANDING_Y)
	var tilt := Basis(Vector3.RIGHT, -atan2(run.y, run.x))
	batch.add_solid(Vector3(wide, 0.3, run.length()), Transform3D(tilt, Vector3(x, LANDING_Y / 2.0, FOOT_Z + run.x / 2.0) - tilt.y * 0.15))
	batch.box_at(concrete, Vector3(9.7, LANDING_Y, 33.25 - LANDING_Z), Vector3(-13.6, LANDING_Y / 2.0, (LANDING_Z + 33.25) / 2.0))
	for s: float in [FLIGHT_X.x - 0.1, FLIGHT_X.y + 0.1]:
		var profile := PackedVector2Array([Vector2(FOOT_Z - 0.1, 0.0), Vector2(LANDING_Z, 0.0), Vector2(LANDING_Z, LANDING_Y + 0.95), Vector2(FOOT_Z - 0.1, 0.95)])
		batch.prism(concrete, profile, 0.2, Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(s, 0.0, 0.0)), false)
		batch.add_solid(Vector3(0.2, LANDING_Y + 1.0, LANDING_Z - FOOT_Z), Transform3D(Basis.IDENTITY, Vector3(s, (LANDING_Y + 1.0) / 2.0, (FOOT_Z + LANDING_Z) / 2.0)))
	# The door at the top: wheel, two bars, and not a scratch on this side.
	batch.bevel_box(FloorGrime.iron(Color(0.36, 0.4, 0.38)), Vector3(2.4, 2.6, 0.16), Transform3D(Basis.IDENTITY, TOP + Vector3(0.0, 1.3, 0.95)), 0.03, false)
	FoundryKit.hoop(batch, FurnitureKit.bright_metal(), 0.3, 0.03, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), TOP + Vector3(0.0, 1.35, 0.8)), 24)
	for y: float in [0.6, 2.1]:
		batch.box_at(FurnitureKit.black_iron(), Vector3(2.9, 0.14, 0.1), TOP + Vector3(0.0, y, 0.84), false)
	PlantLamp.hang(self, i, Vector3(-13.6, 5.5, 24.2), "air", 1.2, 8.5)
	PlantLamp.hang(self, i, Vector3(-13.6, 5.5, 31.0), "air", 1.3, 7.5)
	painted(i, "night_five", Vector3(-10.1, LANDING_Y + 1.7, 33.4), 2.0, 180.0)
	painted(i, "night_scratches", Vector3(-16.9, LANDING_Y + 1.3, 33.4), 1.4, 180.0)
	GrimeKit.model(room_root(i), "trashbag", Vector3(-17.6, 0.0, 23.0), 0.0)
	hook(i, "atmo_drip", Vector3(-17.4, 5.2, 26.4))
