class_name EastDeck
extends RoomGrid
## The east of Floor 4's dark side (FloorFour): the air hall, with the fan
## somebody stopped three nights ago, what they brought up here to do it with,
## and the stair to Floor 5, where the gas is thickest.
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
## The ducts down either wall of the hall.
const DUCT_X := Vector2(-4.88, 15.68)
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
		PlantFittings.roof(self, i, 4720 + i, [], i == 0)
	finish()


## The low front of the hall: lockers, and where they hung their coats up.
func _plenum() -> void:
	var i := index_of("Plenum")
	var room := room_root(i)
	FurnitureKit.locker_bank(room, Vector3(-2.4, 0.0, 21.95), 0.0, 5, Color(0.28, 0.34, 0.32), 20)
	FurnitureKit.locker_bank(room, Vector3(12.4, 0.0, 21.95), 0.0, 6, Color(0.28, 0.34, 0.32), 30)
	PlantFittings.form(batch_at(i, Vector3(-2.4, 0.0, 23.3)), Transform3D(Basis.IDENTITY, Vector3(-2.4, 0.0, 23.3)), 2.2)
	PlantFittings.form(batch_at(i, Vector3(12.4, 0.0, 23.3)), Transform3D(Basis.IDENTITY, Vector3(12.4, 0.0, 23.3)), 2.2)
	for k in 5:
		var foot := Vector3(11.5 + k * 0.42, 0.0, 22.5)
		PlantFittings.boots(batch_at(i, foot), Transform3D(Basis(Vector3.UP, PI), foot))
	# One duct along under the roof, with a grille let into it every so often.
	for a: Array in [[-5.45, 1.8], [1.8, 9.0], [9.0, 16.25]]:
		var run := batch_at(i, Vector3((a[0] + a[1]) / 2.0, 0.0, 25.4))
		PlantKit.duct(run, Vector3(a[0], 2.7, 25.4), Vector3(a[1], 2.7, 25.4), 0.8, 0.5)
		for k in 2:
			var x := lerpf(a[0], a[1], 0.3 + 0.4 * k)
			run.box_at(PlantFittings.dark(), Vector3(0.7, 0.3, 0.01), Vector3(x, 2.7, 24.994), false)
			for n in 5:
				run.box(FloorGrime.iron(Color(0.42, 0.4, 0.38)), Vector3(0.7, 0.05, 0.012), Transform3D(Basis(Vector3.RIGHT, 0.7), Vector3(x, 2.58 + n * 0.06, 24.98)), false)
	# Every coat they came in.
	PlantFittings.coats(batch_at(i, Vector3(16.0, 0.0, 24.0)), Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(16.25, 1.8, 23.9)), 3.2, 9, 540, 1.0)
	PlantFittings.coats(batch_at(i, Vector3(1.0, 0.0, 21.8)), Transform3D(Basis.IDENTITY, Vector3(1.0, 1.8, 21.63)), 3.2, 9, 541, 1.0)
	PlantFittings.board(batch_at(i, Vector3(-5.3, 0.0, 26.2)), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-5.45, 1.6, 26.3)), Vector2(1.2, 0.9), 542)
	PlantFittings.step(batch_at(index_of("Air"), Vector3(0.0, 0.0, 27.6)), Transform3D(Basis.IDENTITY, Vector3(-0.1, 0.0, 27.4)), 11.0, HEIGHT, 7.0)
	PlantFittings.step(batch_at(index_of("Air"), Vector3(10.9, 0.0, 27.6)), Transform3D(Basis.IDENTITY, Vector3(10.9, 0.0, 27.4)), 11.0, HEIGHT, 7.0)
	_cases(i)
	PlantLamp.hang(self, i, Vector3(1.0, 3.1, 23.6), "air", 1.1, 8.0)
	PlantLamp.hang(self, i, Vector3(10.4, 3.1, 23.6), "light", 0.8, 7.0, false, Color(0.9, 0.35, 0.22), true)
	painted(i, "night_air", Vector3(8.6, 1.9, 21.4), 2.0, 0.0)
	painted(i, "night_register", Vector3(-5.6, 1.7, 23.9), 1.5, 90.0)
	stash(i, "coat pockets", "They came to work in them, and nobody's gone home. Every one of them's buttoned up to the neck on its hook, which isn't how you hang up a coat.", {"imperial_kin": 13, "brass_lighter": 1, "bandage_roll": 1}, Vector3(13.0, 0.0, 22.6)).is_theirs = false


## x -5.6 .. 16.4, z 27.4 .. 45.4, seven metres high.
func _air() -> void:
	var i := index_of("Air")
	var room := room_root(i)
	var face := Transform3D(Basis(Vector3.UP, PI), FAN)
	PlantKit.fan_housing(batch_at(i, FAN), face)
	rotor = PlantKit.fan_rotor()
	rotor.transform = face * Transform3D(Basis.IDENTITY, Vector3(0.0, PlantKit.FAN_RADIUS + 0.6, 0.05))
	room.add_child(rotor)
	# Where it's cleaned, either side, and the way up out of the top of each.
	for x: float in [-3.1, 13.9]:
		PlantKit.air_box(batch_at(i, Vector3(x, 0.0, 44.0)), Transform3D(Basis(Vector3.UP, PI), Vector3(x, 0.0, 44.25)))
		PlantKit.duct(batch_at(i, Vector3(x, 0.0, 44.0)), Vector3(x, 3.25, 44.2), Vector3(x, 5.68, 44.2), 1.0, 1.0)
		PlantKit.duct(batch_at(i, Vector3(x, 0.0, 44.0)), Vector3(x, 6.2, 44.7), Vector3(x, 6.2, 42.6), 1.0, 1.0)
	# The crank's own stand.
	var stand := batch_at(i, CRANK)
	stand.bevel_box(FloorGrime.iron(Color(0.5, 0.36, 0.14)), Vector3(0.7, 1.1, 0.7), Transform3D(Basis.IDENTITY, CRANK + Vector3(0.0, 0.55, 0.3)), 0.03)
	PlantKit.dial(stand, Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - 0.0) * Basis(Vector3.RIGHT, -PI / 2.0) * Basis(Vector3.UP, PI), CRANK + Vector3(0.0, 1.3, 0.1)), 0.13, 2.1)
	stand.bevel_box(FloorGrime.iron(Color(0.5, 0.36, 0.14)), Vector3(0.36, 0.42, 0.2), Transform3D(Basis.IDENTITY, CRANK + Vector3(0.0, 1.28, 0.2)), 0.02, false)
	stand.rod(FurnitureKit.bright_metal(), 0.05, CRANK + Vector3(0.0, 0.95, 0.0), CRANK + Vector3(0.0, 0.95, -0.14), true)
	# One trunk across over the fan, and a run from it down the length of the
	# hall on each side, with a leg to the floor every so often.
	PlantKit.duct(batch_at(i, Vector3(0.0, 0.0, 42.0)), Vector3(-5.4, 6.2, 42.0), Vector3(5.4, 6.2, 42.0), 1.1, 1.0)
	PlantKit.duct(batch_at(i, Vector3(10.0, 0.0, 42.0)), Vector3(5.4, 6.2, 42.0), Vector3(16.2, 6.2, 42.0), 1.1, 1.0)
	for x: float in [DUCT_X.x, 2.0, 8.8, DUCT_X.y]:
		PlantKit.duct(batch_at(i, Vector3(x, 0.0, 31.0)), Vector3(x, 6.2, 27.6), Vector3(x, 6.2, 34.6), 1.1, 1.0)
		PlantKit.duct(batch_at(i, Vector3(x, 0.0, 38.0)), Vector3(x, 6.2, 34.6), Vector3(x, 6.2, 41.43), 1.1, 1.0)
		for z: float in [29.6, 34.0, 38.4]:
			for s: float in [-0.62, 0.62]:
				batch_at(i, Vector3(x, 0.0, z)).rod(FurnitureKit.black_iron(), 0.014, Vector3(x + s, 5.66, z), Vector3(x + s, 7.0, z))
			batch_at(i, Vector3(x, 0.0, z)).box_at(FurnitureKit.black_iron(), Vector3(1.34, 0.05, 0.05), Vector3(x, 5.66, z), false)
	for x: float in [DUCT_X.x, DUCT_X.y]:
		for z: float in [31.0, 37.0]:
			_grille(batch_at(i, Vector3(x, 0.0, z)), Vector3(x, 0.0, z), signf(5.4 - x))
			PlantKit.duct(batch_at(i, Vector3(x, 0.0, z)), Vector3(x, 0.0, z), Vector3(x, 5.68, z), 1.0, 1.0)
			batch_at(i, Vector3(x, 0.0, z)).add_solid(Vector3(1.0, 4.0, 1.0), Transform3D(Basis.IDENTITY, Vector3(x, 2.0, z)))
	# Filter frames in rows, which is a maze if you're in a hurry.
	for spot: Array in [[0.4, 31.4, 4.0], [10.6, 31.4, 4.4], [5.4, 35.2, 5.2], [-1.6, 38.4, 3.0], [12.0, 38.6, 3.6]]:
		_filters(batch_at(i, Vector3(spot[0], 0.0, spot[1])), Vector3(spot[0], 0.0, spot[1]), spot[2], int(spot[0] * 3.0 + spot[1]))
	GrimeKit.model(room, "tool_cart", Vector3(8.6, 0.0, 33.2), 40.0)
	GrimeKit.model(room, "metal_tool_chest", Vector3(15.95, 0.0, 40.2), -90.0)
	GrimeKit.model(room, "wooden_ladder_02", Vector3(-4.9, 0.0, 40.0), 90.0)
	for z: float in [33.4, 35.2]:
		PlantFittings.conduit(batch_at(i, Vector3(16.0, 0.0, z)), Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(16.25, 0.0, z)), 1.5, 5.6, true)
	PlantFittings.conduit(batch_at(i, CRANK), Transform3D(Basis(Vector3.UP, PI), Vector3(0.9, 0.0, 45.25)), 1.6, 5.6, true)
	GrimeKit.model(room, "hand_truck", Vector3(-4.9, 0.0, 33.6), 90.0)
	GrimeKit.model(room, "WetFloorSign_01", Vector3(8.2, 0.0, 38.6), 30.0)
	for spot: Array in [[0.4, 29.6, false], [10.4, 29.6, false], [5.4, 38.0, false], [-1.0, 41.4, true], [12.4, 41.6, false]]:
		PlantLamp.hang(self, i, Vector3(spot[0], 5.4, spot[1]), "air", 1.8, 10.5, false, Color(0.82, 0.94, 0.92), spot[2])
	painted(i, "night_air", Vector3(16.4, 3.0, 34.0), 4.0, -90.0)
	painted(i, "night_ten_past", Vector3(-5.6, 2.2, 34.0), 2.8, 90.0)
	painted(i, "night_we_slept", Vector3(9.9, 1.6, 45.4), 2.0, 180.0)
	stash(i, "fitter's chest", "Every tool in it's been cleaned, oiled and put back in the wrong place, in size order, by somebody who couldn't see.", {"scrap": 3, "copper_coil": 1, "fuse_pack": 1}, Vector3(15.7, 0.0, 40.2), 1).is_theirs = false
	hook(i, "atmo_dust", Vector3(5.4, 2.6, 36.0), {"extents": world_extents(Vector3(10.0, 2.6, 8.5)), "strength": 1.6})
	hook(i, "atmo_drip", Vector3(8.0, 6.6, 37.0))


## The mouth a duct takes the hall's air in by, facing x `way`.
func _grille(batch: MeshBatch, foot: Vector3, way: float) -> void:
	var at := Transform3D(Basis(Vector3.UP, way * PI / 2.0), foot + Vector3(way * 0.5, 0.0, 0.0))
	batch.box(PlantFittings.dark(), Vector3(0.74, 0.9, 0.01), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.85, 0.006)), false)
	for n in 10:
		batch.box(FloorGrime.iron(Color(0.42, 0.4, 0.38)), Vector3(0.74, 0.07, 0.012), at * Transform3D(Basis(Vector3.RIGHT, -0.7), Vector3(0.0, 0.45 + n * 0.09, 0.025)), false)


## What was carried up here the day before, and what came out of it: the cases
## stacked empty by the lockers, and the cylinders still piped into the duct.
## Nobody's been back for any of it. The camera's pointed at the fan.
func _cases(i: int) -> void:
	var room := room_root(i)
	var near := batch_at(i, Vector3(-3.0, 0.0, 26.4))
	for spot: Array in [[-2.9, 0.0, 26.6, PI, true], [-2.86, 0.57, 26.62, PI + 0.06, true], [-1.3, 0.0, 26.55, PI - 0.1, false]]:
		var at := Transform3D(Basis(Vector3.UP, spot[3]), Vector3(spot[0], spot[1], spot[2]))
		PlantFittings.case(near, at, spot[4])
		var face := at * Vector3(0.0, 0.27, 0.385)
		MegablockKit.wall_decal(room, "night_scraped", face, Vector2(0.62, 0.62 * 420.0 / 1024.0), rad_to_deg(float(spot[3])))
	# The band off one of them, cut, on the floor.
	var band := Transform3D(Basis(Vector3.UP, PI), Vector3(-2.9, 1.17, 26.25))
	MegablockKit.wall_decal(room, "night_customs", Vector3(-2.87, 0.94, 26.226), Vector2(1.0, 1.0 * 200.0 / 1280.0), rad_to_deg(PI + 0.06))
	near.box(FloorGrime.soft(), Vector3(0.02, 0.6, 0.004), band * Transform3D(Basis.IDENTITY, Vector3(0.52, -0.3, 0.0)), false, Color(0.4, 0.07, 0.06))
	var hall := index_of("Air")
	var duct := batch_at(hall, Vector3(DUCT_X.x, 0.0, 31.0))
	for k in 4:
		var foot := Vector3(DUCT_X.x + 0.75 + 0.05 * (k % 2), 0.0, 31.85 + k * 0.27)
		PlantFittings.canister(duct, Transform3D(Basis(Vector3.UP, 0.4 * k), foot))
		PlantFittings.hose(duct, foot + Vector3(0.0, 1.0, 0.0), Vector3(DUCT_X.x + 0.1 * k, 1.5, 31.52), 0.35)
	duct.box_at(FurnitureKit.bright_metal(), Vector3(0.6, 0.2, 0.03), Vector3(DUCT_X.x + 0.15, 1.5, 31.515), false)
	# One that got knocked over.
	PlantFittings.canister(duct, Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.RIGHT, PI / 2.0), Vector3(-2.9, 0.105, 32.6)), false)
	PlantFittings.camera(batch_at(hall, Vector3(7.9, 0.0, 28.6)), Transform3D(Basis(Vector3.UP, -0.15), Vector3(7.9, 0.0, 28.5)))
	# Where they stood, in tape.
	var spot := batch_at(hall, Vector3(7.9, 0.0, 28.6))
	for s: float in [-1.0, 1.0]:
		spot.box(FloorGrime.soft(), Vector3(0.05, 0.003, 0.5), Transform3D(Basis(Vector3.UP, s * 0.8), Vector3(8.9, 0.036, 28.5)), false, Color(0.55, 0.42, 0.06))
	stash(hall, "camera", "Somebody else's, and worth more than the lift. The film's gone, and it's been wiped down. On the back of it, in pencil, in a list: 1 MIN. 10 MIN. 1 HR. 1 DAY. 3 DAYS. The last one hasn't been ticked.", {"batteries": 2, "copper_coil": 1}, Vector3(7.9, 0.0, 28.3)).is_theirs = false


## A rack of air filters gone black, about head high: pleated cloth, in frames,
## with a wire across each to hold it.
func _filters(batch: MeshBatch, at: Vector3, wide: float, rng_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var iron := FloorGrime.iron(Color(0.4, 0.38, 0.36))
	var bays := int(wide)
	var span := wide / bays
	for k in bays:
		var x := at.x - wide / 2.0 + (k + 0.5) * span
		for row in 2:
			if rng.randf() < 0.12:
				continue
			var cloth := Color(0.15, 0.145, 0.125).lightened(rng.randf() * 0.12)
			var y := 0.62 + row * 1.03
			batch.box(FloorGrime.soft(), Vector3(span - 0.1, 0.92, 0.07), Transform3D(Basis.IDENTITY, Vector3(x, y, at.z)), false, cloth.darkened(0.5))
			var folds := int((span - 0.1) / 0.075)
			for n in folds:
				var fx := x - (span - 0.1) / 2.0 + (n + 0.5) * (span - 0.1) / folds
				for s: float in [-1.0, 1.0]:
					batch.box(FloorGrime.soft(), Vector3(0.05, 0.9, 0.05), Transform3D(Basis(Vector3.UP, PI / 4.0), Vector3(fx, y, at.z + s * 0.045)), false, cloth)
			for s: float in [-1.0, 1.0]:
				for wire: float in [-0.25, 0.25]:
					batch.rod(iron, 0.006, Vector3(x - span / 2.0, y + wire, at.z + s * 0.092), Vector3(x + span / 2.0, y + wire, at.z + s * 0.092))
	for k in bays + 1:
		var x := at.x - wide / 2.0 + k * span
		batch.box_at(iron, Vector3(0.07, 2.24, 0.2), Vector3(x, 1.12, at.z), false)
		# A foot each, splayed and bolted down.
		batch.box_at(iron, Vector3(0.1, 0.03, 0.7), Vector3(x, 0.035, at.z), false)
		for s: float in [-1.0, 1.0]:
			batch.rod(iron, 0.018, Vector3(x, 0.05, at.z + s * 0.32), Vector3(x, 0.55, at.z + s * 0.09))
	for y: float in [0.1, 1.135, 2.2]:
		batch.box_at(iron, Vector3(wide, 0.07, 0.2), Vector3(at.x, y, at.z), false)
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
	# Handrails, and boxes up the near wall.
	for s: float in [FLIGHT_X.x - 0.1, FLIGHT_X.y + 0.1]:
		batch.rod(FurnitureKit.bright_metal(), 0.025, Vector3(s, 1.15, FOOT_Z), Vector3(s, LANDING_Y + 1.1, LANDING_Z), true)
	for z: float in [23.4, 26.6]:
		PlantFittings.conduit(batch, Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(-8.75, 0.0, z)), 1.5, 5.6, true)
	PlantFittings.radiator(batch, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-18.45, 0.0, 25.0)), 16)
	painted(i, "night_five", Vector3(-10.1, LANDING_Y + 1.7, 33.4), 2.0, 180.0)
	painted(i, "night_scratches", Vector3(-16.9, LANDING_Y + 1.3, 33.4), 1.4, 180.0)
	GrimeKit.model(room_root(i), "trashbag", Vector3(-17.6, 0.0, 23.0), 0.0)
	hook(i, "atmo_drip", Vector3(-17.4, 5.2, 26.4))
