class_name KingsFront
extends RoomGrid
## What the Kronos Kings hold of Floor 3 (FloorThree), behind the south
## fronts: nine of them came up the stair and this is as far as they got.
##
##   the stair head   where the way up from Floor 2 comes out, and the last
##                    thing they'd give up
##   the redoubt      Tannis's: a flat with its front blown out, sandbagged,
##                    looking straight across the shaft at the Boyz
##   3-04             the next flat along, knocked through and shot to bits
##   the sick bay     for the ones who can still be hit again
##   the back hall    and off it a burned flat, their stores, and the last
##                    tenants, who've nowhere else to be
##
## In the world's own axes, moved up to the floor: +Z is south, away from the
## shaft. People are WarCrew's.

const SIDE := 0
const HEIGHT := 3.2
## The ways in, as x ranges of the fronts (ThirdFloor.FACADE_OPENINGS).
const STAIR_GATE := Vector2(-2.6, 1.4)
const REDOUBT_BREACH := Vector2(4.4, 8.4)
const FLAT_BREACH := Vector2(14.4, 17.4)
const AID_DOOR := Vector2(-10.6, -8.6)

## The way down: a hole in the stair head's floor.
const WELL := Rect2(-2.6, 27.4, 4.0, 4.0)
const STEPS := 12
const RISE := 1.0 / 6.0
const TREAD := 0.3
const BLANKETS: Array[Color] = [Color(0.4, 0.13, 0.1), Color(0.28, 0.3, 0.24), Color(0.3, 0.27, 0.22)]
## [area, x, z, colour, energy, kind].
const LAMPS: Array = [
	["StairHead", -0.6, 24.4, KingsQuarter.RED, 1.5, PracticalLight.Kind.STEADY],
	["Redoubt", 9.6, 28.4, KingsQuarter.SODIUM, 1.3, PracticalLight.Kind.FLUORESCENT],
	["Flat3_04", 18.4, 28.6, KingsQuarter.TUBE, 0.9, PracticalLight.Kind.FLUORESCENT],
	["SickBay", -8.6, 26.4, KingsQuarter.TUBE, 1.4, PracticalLight.Kind.STEADY],
	["BackHall", -8.0, 32.9, KingsQuarter.RED, 1.2, PracticalLight.Kind.STEADY],
	["BackHall", 3.4, 32.9, KingsQuarter.SODIUM, 1.2, PracticalLight.Kind.FLUORESCENT],
	["BackHall", 15.4, 32.9, KingsQuarter.RED, 1.1, PracticalLight.Kind.FLUORESCENT],
	["Stores", 3.9, 37.4, KingsQuarter.SODIUM, 1.2, PracticalLight.Kind.STEADY],
	["Flat3_09", 13.9, 37.6, KingsQuarter.SODIUM, 1.2, PracticalLight.Kind.STEADY],
]
## [area, lots of holes, burns, blood].
const DAMAGE: Array = [
	["StairHead", 9, 1, 3], ["Redoubt", 16, 2, 4], ["Flat3_04", 15, 3, 3], ["SickBay", 3, 0, 6], ["BackHall", 7, 2, 4], ["Flat3_07", 2, 6, 1], ["Stores", 1, 0, 1], ["Flat3_09", 2, 0, 0],
]


func _init() -> void:
	transform = Megablock.side_frame(SIDE) * Transform3D(Basis.IDENTITY, Vector3(0.0, ThirdFloor.FLOOR_Y, 0.0))
	areas = [
		["StairHead", "stair", Rect2(-4.6, 21.4, 8.0, 10.0), HEIGHT],
		["Redoubt", "redoubt", Rect2(3.4, 21.4, 10.0, 10.0), HEIGHT],
		["Flat3_04", "3-04", Rect2(13.4, 21.4, 8.0, 10.0), HEIGHT],
		["SickBay", "sick", Rect2(-12.6, 21.4, 8.0, 10.0), HEIGHT],
		["BackHall", "corridor", Rect2(-12.6, 31.4, 34.0, 3.0), HEIGHT],
		["Flat3_07", "3-07", Rect2(-9.6, 34.4, 8.0, 7.0), HEIGHT],
		["Stores", "stores", Rect2(0.4, 34.4, 7.0, 6.0), HEIGHT],
		["Flat3_09", "3-09", Rect2(9.4, 34.4, 9.0, 7.0), HEIGHT],
	]
	doors = [
		[across_z(STAIR_GATE.x, STAIR_GATE.y, 21.4), "gate"],
		[across_z(REDOUBT_BREACH.x, REDOUBT_BREACH.y, 21.4), "open"],
		[across_z(FLAT_BREACH.x, FLAT_BREACH.y, 21.4), "open"],
		[across_z(AID_DOOR.x, AID_DOOR.y, 21.4), "gate"],
		[across_x(3.4, 23.4, 26.4), "gate"],
		[across_x(-4.6, 24.4, 26.4), "door"],
		[across_x(13.4, 23.4, 28.4), "open"],
		[across_z(-8.6, -6.6, 31.4), "door"],
		[across_z(9.4, 11.4, 31.4), "door"],
		[across_z(-6.6, -4.6, 34.4), "door"],
		[across_z(2.4, 4.4, 34.4), "door"],
		[across_z(12.4, 14.4, 34.4), "door"],
	]


func _ready() -> void:
	lay_out()
	for i in areas.size():
		match areas[i][0]:
			"StairHead":
				shell(i, GrimeMaterials.concrete_floor(RoomGrid.FLOOR_TINT), WELL, true)
			"BackHall":
				shell(i, GrimeMaterials.concrete_floor(RoomGrid.FLOOR_TINT))
				corridor(i)
			_:
				shell(i, GrimeMaterials.concrete_floor(RoomGrid.FLOOR_TINT))
	_stair_head()
	_redoubt()
	_flat_04()
	_sick_bay()
	_back_hall()
	_burned_flat()
	_stores()
	_tenants()
	for entry: Array in LAMPS:
		lamp(index_of(entry[0]), Vector3(entry[1], HEIGHT - 0.1, entry[2]), entry[3], entry[4], 7.5, entry[5])
	for k in DAMAGE.size():
		WarDamage.ravage(self, index_of(DAMAGE[k][0]), DAMAGE[k][1], DAMAGE[k][2], DAMAGE[k][3], 3300 + k)
	for i in areas.size():
		var r := rect(i).grow(-0.35)
		FloorGrime.strew(self, i, r, int(r.get_area() * 0.6), 3400 + i)
		FloorGrime.cables(self, i, r, 3, 3420 + i)
	finish()


## x -4.6 .. 3.4, z 21.4 .. 31.4; the flight down at the back.
func _stair_head() -> void:
	var i := index_of("StairHead")
	var room := room_root(i)
	var middle := WELL.get_center().x
	var batch := batch_at(i, Vector3(middle, 0.0, WELL.get_center().y))
	var concrete := MegablockKit.concrete()
	for k in STEPS:
		var top := -RISE * (k + 1)
		var z := WELL.position.y + TREAD * (k + 0.5)
		batch.box_at(MegablockKit.concrete_floor(), Vector3(WELL.size.x, 0.4, TREAD), Vector3(middle, top - 0.2, z), false)
		batch.box_at(FurnitureKit.black_iron(), Vector3(WELL.size.x, 0.03, 0.04), Vector3(middle, top - 0.012, z - TREAD * 0.44), false)
	batch.box_at(concrete, Vector3(WELL.size.x, 0.3, 0.6), Vector3(middle, -STEPS * RISE - 0.15, WELL.end.y - 0.2), false)
	for x: float in [WELL.position.x - 0.1, WELL.end.x + 0.1]:
		batch.box_at(concrete, Vector3(0.2, 3.0, WELL.size.y), Vector3(x, -0.5, WELL.get_center().y))
		batch.rod(MegablockKit.rusted_metal(), 0.03, Vector3(x, 1.08, WELL.position.y), Vector3(x, 1.08, WELL.end.y))
	batch.box_at(MegablockKit.flat(Color(0.02, 0.02, 0.022)), Vector3(WELL.size.x, 2.2, 0.05), Vector3(middle, -1.3, WELL.end.y - 0.17), false)
	# The way down's a door, not a drop (FloorThree.exit): nobody walks off it.
	batch.add_solid(Vector3(WELL.size.x, 3.0, WELL.size.y - 0.35), Transform3D(Basis.IDENTITY, Vector3(middle, 1.0, WELL.get_center().y + 0.17)))
	glow_light(i, Vector3(middle, -1.0, 29.4), KingsQuarter.RED, 1.4, 5.0)
	# Sandbags facing the gate, a gap between to walk through.
	for x: Array in [[-4.3, -1.9], [0.7, 3.1]]:
		BrutalistKit.sandbags(batch_at(i, Vector3(x[0], 0.0, 23.4)), Vector3(x[0], 0.0, 23.4), Vector3(x[1], 0.0, 23.4), 5)
	MegablockKit.crate(room, Vector3(2.7, 0.0, 30.6), 8.0, "military")
	MegablockKit.crate(room, Vector3(-4.0, 0.0, 30.5), -14.0, "plastic")
	GrimeKit.model(room, "portable_searchlight", Vector3(-3.9, 0.0, 24.3), 170.0)
	GrimeKit.model(room, "metal_stool_01", Vector3(2.7, 0.0, 28.6), 0.0)
	painted(i, "war_hold", Vector3(-4.6, 1.9, 28.9), 2.4, 90.0)
	painted(i, "war_nine", Vector3(3.4, 1.8, 28.8), 2.3, -90.0)
	mark(i, "kings_crown", Vector3(2.5, 1.7, 21.4), Vector2(1.5, 1.35), 0.0)
	painted(i, "war_duck", Vector3(-0.6, 2.86, 21.4), 1.5, 0.0)
	hook(i, "atmo_dust", Vector3(-0.6, 1.6, 26.0), {"extents": world_extents(Vector3(3.8, 1.5, 4.8)), "strength": 1.8})


## x 3.4 .. 13.4, z 21.4 .. 31.4. Tannis's place: the front's gone.
func _redoubt() -> void:
	var i := index_of("Redoubt")
	var room := room_root(i)
	var near := batch_at(i, Vector3(6.0, 0.0, 23.0))
	BrutalistKit.sandbags(near, Vector3(4.0, 0.0, 23.0), Vector3(8.2, 0.0, 23.0), 5)
	FurnitureKit.plate_barricade(room, Vector3(11.4, 0.0, 23.2), 180.0, 3.2, 1.9, 341)
	# A table with the floor drawn on it, held down with shell cases.
	FurnitureKit.steel_table(room, Vector3(8.6, 0.0, 27.4), 6.0, Vector2(1.8, 1.0), Color(0.4, 0.36, 0.3))
	var table := batch_at(i, Vector3(8.6, 0.0, 27.4))
	table.box(MegablockKit.flat(Color(0.6, 0.56, 0.44), 0.95), Vector3(1.2, 0.006, 0.8), Transform3D(Basis(Vector3.UP, 0.16), Vector3(8.6, 0.915, 27.4)), false)
	table.box(MegablockKit.flat(Color(0.45, 0.06, 0.05), 0.9), Vector3(0.5, 0.008, 0.14), Transform3D(Basis(Vector3.UP, 0.16), Vector3(8.6, 0.917, 27.68)), false)
	table.box(MegablockKit.flat(Color(0.1, 0.36, 0.3), 0.9), Vector3(0.6, 0.008, 0.16), Transform3D(Basis(Vector3.UP, 0.16), Vector3(8.5, 0.917, 27.1)), false)
	for k in 5:
		table.cylinder(MegablockKit.flat(WarDamage.RED_CARD, 0.7), 0.012, 0.06, Transform3D(Basis.IDENTITY, Vector3(8.1 + k * 0.24, 0.945, 27.05 + 0.6 * (k % 2))), true, false, 8)
	FurnitureKit.bunk(room, Vector3(12.6, 0.0, 29.9), 0.0, BLANKETS[0])
	FurnitureKit.locker_bank(room, Vector3(6.6, 0.0, 31.1), 180.0, 2, Color(0.4, 0.2, 0.16), 31)
	GrimeKit.model(room, "sofa_02", Vector3(4.2, 0.0, 29.0), 90.0)
	MegablockKit.crate(room, Vector3(12.7, 0.0, 26.4), -8.0, "military")
	FurnitureKit.banner(room, Vector3(8.4, 3.0, 31.1), 180.0, Color(0.38, 0.05, 0.05), Color(0.9, 0.65, 0.2), 1.6, 2.0, "KK")
	mark(i, "kings_three", Vector3(3.4, 1.8, 29.2), Vector2(2.4, 1.5), 90.0)
	stash(i, "Crown's ammo box", "An army box with a crown scratched in the lid. Half of what's in it was dug out of the walls and put back in cases by hand.", {"pistol_rounds": 14, "shotgun_shells": 5, "bandage_roll": 1}, Vector3(12.7, 0.0, 26.4), 2)
	WarDamage.fire(room, Vector3(11.8, 0.0, 22.0), 0.3)
	hook(i, "atmo_dust", Vector3(8.4, 1.6, 26.4), {"extents": world_extents(Vector3(4.8, 1.5, 4.8)), "strength": 2.0})


## x 13.4 .. 21.4, z 21.4 .. 31.4. Somebody's flat, lately.
func _flat_04() -> void:
	var i := index_of("Flat3_04")
	var room := room_root(i)
	var rng := RandomNumberGenerator.new()
	rng.seed = 304
	var paint := Color(0.36, 0.44, 0.48)
	KingsBarrack.broken_wall(self, i, [Vector2(17.4, 24.6), Vector2(17.4, 31.2), [Vector2(0.0, 1.0), Vector2(4.6, 6.6)], paint, Color(0.52, 0.42, 0.32)], rng)
	BrutalistKit.sandbags(batch_at(i, Vector3(15.0, 0.0, 23.2)), Vector3(14.2, 0.0, 23.2), Vector3(17.2, 0.0, 23.2), 5)
	# What they lived with, turned over to hide behind.
	var batch := batch_at(i, Vector3(19.4, 0.0, 26.0))
	batch.bevel_box(Scenery.wood(Color(0.4, 0.28, 0.18)), Vector3(1.7, 1.0, 0.08), Transform3D(Basis.from_euler(Vector3(-0.12, 0.3, 0.0)), Vector3(19.4, 0.5, 24.6)), 0.01)
	for leg: float in [-0.75, 0.75]:
		for y: float in [0.12, 0.88]:
			var from := Vector3(19.4, y, 24.6) + Basis(Vector3.UP, 0.3) * Vector3(leg, 0.0, 0.05)
			batch.rod(Scenery.wood(Color(0.32, 0.22, 0.14)), 0.03, from, from + Basis(Vector3.UP, 0.3) * Vector3(0.0, 0.05, 0.68))
	batch.bevel_box(FurnitureKit.paint(Color(0.62, 0.62, 0.55)), Vector3(0.7, 0.68, 1.6), Transform3D(Basis(Vector3.UP, -0.2), Vector3(20.6, 0.34, 27.4)), 0.05)
	GrimeKit.model(room, "sofa_02", Vector3(15.2, 0.0, 30.6), 184.0)
	GrimeKit.model(room, "Television_01", Vector3(18.6, 0.0, 30.6), 150.0)
	GrimeKit.model(room, "SchoolChair_01", Vector3(16.4, 0.0, 27.4), 40.0)
	GrimeKit.model(room, "hanging_picture_frame_01", Vector3(21.22, 1.7, 29.4), -90.0, 1.0, false)
	WarDamage.fire(room, Vector3(20.2, 0.0, 22.4), 0.4)
	stash(i, "kitchen drawer", "The kitchen's gone and the drawer hasn't. Forks, string, a school photo, and what they'd saved.", {"imperial_kin": 13, "canned_food": 1, "scrap": 1}, Vector3(19.0, 0.0, 28.4)).is_theirs = false
	hook(i, "atmo_dust", Vector3(17.4, 1.6, 26.4), {"extents": world_extents(Vector3(3.8, 1.5, 4.8)), "strength": 2.0})


## x -12.6 .. -4.6, z 21.4 .. 31.4. Tables with mattresses on.
func _sick_bay() -> void:
	var i := index_of("SickBay")
	var room := room_root(i)
	for k in 3:
		FurnitureKit.bunk(room, Vector3(-11.4, 0.0, 24.2 + k * 2.5), 90.0, BLANKETS[k])
	FurnitureKit.steel_table(room, Vector3(-6.2, 0.0, 28.9), 90.0, Vector2(2.0, 0.8), Color(0.5, 0.5, 0.48))
	FurnitureKit.wall_shelf(room, Vector3(-4.78, 1.6, 28.9), -90.0, 1.4, true, 342)
	FurnitureKit.curtain(room, Vector3(-12.3, 2.3, 27.95), Vector3(-9.6, 2.3, 27.95), 1.9, Color(0.5, 0.47, 0.4))
	GrimeKit.model(room, "wooden_bucket_01", Vector3(-9.6, 0.0, 25.2), 30.0)
	GrimeKit.model(room, "bleach_bottle", Vector3(-6.3, 0.92, 28.2), 20.0, 1.0, false)
	painted(i, "war_quiet", Vector3(-4.6, 1.9, 22.9), 1.7, -90.0)
	stash(i, "medicine crate", "A crate that used to be fruit. Bandages boiled so often they've gone grey, and one good box somebody's written TANNIS on.", {"bandage_roll": 2, "medkit": 1}, Vector3(-5.3, 0.0, 30.7), 1)
	MegablockKit.crate(room, Vector3(-5.3, 0.0, 30.7), 0.0, "plastic")
	hook(i, "atmo_drip", Vector3(-8.0, 3.0, 28.4))


func _back_hall() -> void:
	var i := index_of("BackHall")
	var room := room_root(i)
	mark(i, "kings_crown", Vector3(-12.6, 1.7, 32.9), Vector2(1.6, 1.44), 90.0)
	mark(i, "kings_tax", Vector3(6.4, 1.7, 34.4), Vector2(2.2, 1.4), 180.0)
	painted(i, "boyz_bleed", Vector3(17.4, 1.8, 34.4), 2.2, 180.0)
	BrutalistKit.sandbags(batch_at(i, Vector3(18.6, 0.0, 32.0)), Vector3(18.6, 0.0, 31.7), Vector3(18.6, 0.0, 32.9), 4)
	GrimeKit.model(room, "vintage_suitcase", Vector3(11.8, 0.0, 31.9), 24.0)
	GrimeKit.model(room, "trashbag", Vector3(-3.0, 0.0, 34.0), 24.0)
	MegablockKit.rubbish_pile(room, Vector3(20.6, 0.0, 33.8), 0.7, 343)
	# The far end's down.
	var batch := batch_at(i, Vector3(20.6, 0.0, 32.6))
	var rng := RandomNumberGenerator.new()
	rng.seed = 344
	for k in 20:
		var s := Vector3(rng.randf_range(0.4, 1.1), rng.randf_range(0.2, 0.5), rng.randf_range(0.4, 0.9))
		batch.box(MegablockKit.concrete(), s, Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5))), Vector3(20.6 + rng.randf_range(-0.5, 0.5), 0.15 + 0.11 * k, 32.9 + rng.randf_range(-1.1, 1.1))), k % 4 == 0)


## x -9.6 .. -1.6, z 34.4 .. 41.4. Somebody threw something through it.
func _burned_flat() -> void:
	var i := index_of("Flat3_07")
	var room := room_root(i)
	var batch := batch_at(i, Vector3(-5.6, 0.0, 38.0))
	var burnt := MegablockKit.flat(Color(0.035, 0.033, 0.03), 0.98)
	var rng := RandomNumberGenerator.new()
	rng.seed = 307
	batch.box(burnt, Vector3(0.95, 0.14, 1.95), Transform3D(Basis(Vector3.BACK, 0.14), Vector3(-8.6, 0.32, 39.8)))
	batch.box(burnt, Vector3(1.4, 0.06, 0.8), Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(-4.4, 0.35, 38.4)))
	for k in 46:
		batch.box(burnt, Vector3(rng.randf_range(0.1, 0.8), rng.randf_range(0.03, 0.1), rng.randf_range(0.05, 0.22)), Transform3D(Basis.from_euler(Vector3(0.0, rng.randf() * TAU, rng.randf_range(-0.2, 0.2))), Vector3(rng.randf_range(-9.2, -2.0), 0.05, rng.randf_range(34.8, 41.0))), false)
	for k in 4:
		var foot := Vector3(-8.0 + k * 1.5, 0.0, 40.9)
		batch.rod(burnt, 0.05, foot, foot + Vector3(-0.7 + k * 0.35, 2.8, -0.2))
	for corner: Vector3 in [Vector3(-9.0, 0.05, 35.4), Vector3(-3.0, 0.05, 40.4), Vector3(-6.0, 0.052, 37.8)]:
		MegablockKit.decal(room, "scorch", corner, Vector3(3.4, 0.0, 3.2), corner.x * 40.0)
	WarDamage.fire(room, Vector3(-2.7, 0.0, 40.3), 0.45)
	glow_light(i, Vector3(-5.6, 2.4, 37.4), Color(0.6, 0.7, 0.9), 0.6, 5.5, PracticalLight.Kind.FLUORESCENT)
	stash(i, "burned strongbox", "Fireproof, it says, and it was. The people who bought it weren't home, or that's what everybody's decided.", {"imperial_kin": 31, "data_slate": 1}, Vector3(-8.7, 0.0, 36.6), 2).is_theirs = false
	MegablockKit.crate(room, Vector3(-8.7, 0.0, 36.6), 20.0, "military")
	hook(i, "atmo_dust", Vector3(-5.6, 1.6, 37.9), {"extents": world_extents(Vector3(3.8, 1.5, 3.3)), "strength": 1.8})


## x 0.4 .. 7.4, z 34.4 .. 40.4. Not enough of anything.
func _stores() -> void:
	var i := index_of("Stores")
	var room := room_root(i)
	GrimeKit.model(room, "steel_frame_shelves_01", Vector3(3.9, 0.0, 40.0), 180.0)
	GrimeKit.model(room, "steel_frame_shelves_01", Vector3(6.2, 0.0, 40.0), 180.0)
	for k in 3:
		MegablockKit.barrel(room, Vector3(1.0, 0.0, 36.4 + k * 0.75), k * 50.0)
	for k in 4:
		MegablockKit.crate(room, Vector3(6.7, 0.62 * (k / 2), 35.4 + (k % 2) * 1.1), k * 7.0, ["cargo", "plastic"][k % 2])
	BrutalistKit.sandbags(batch_at(i, Vector3(2.0, 0.0, 39.4)), Vector3(0.9, 0.0, 39.6), Vector3(2.6, 0.0, 39.6), 4)
	painted(i, "kings_eat", Vector3(0.4, 2.0, 38.4), 1.5, 90.0)
	stash(i, "ration crate", "What's left of what nine Kings brought up for a week. That was three weeks ago.", {"canned_food": 3, "water": 2}, Vector3(6.6, 0.0, 38.2))
	MegablockKit.crate(room, Vector3(6.6, 0.0, 38.2), 4.0, "military")


## x 9.4 .. 18.4, z 34.4 .. 41.4. The last tenants on the south side, and
## everything they could carry through the wall.
func _tenants() -> void:
	var i := index_of("Flat3_09")
	var room := room_root(i)
	FurnitureKit.rug(room, Vector3(13.8, 0.02, 38.6), Vector2(3.0, 2.2), 8.0)
	FurnitureKit.bunk(room, Vector3(17.5, 0.0, 39.6), 180.0, Color(0.3, 0.36, 0.42), true)
	FurnitureKit.bunk(room, Vector3(10.3, 0.0, 39.6), 180.0, Color(0.42, 0.34, 0.22))
	FurnitureKit.round_table(room, Vector3(13.8, 0.0, 38.4), Color(0.4, 0.28, 0.18), 0.55)
	for k in 3:
		GrimeKit.model(room, "folding_wooden_stool", Vector3(13.8, 0.0, 38.4) + Basis(Vector3.UP, k * 2.1 + 0.4) * Vector3(0.95, 0.0, 0.0), k * 120.0)
	GrimeKit.model(room, "wooden_lantern_01", Vector3(13.8, 0.76, 38.4), 0.0, 1.0, false)
	GrimeKit.model(room, "vintage_suitcase", Vector3(15.4, 0.0, 40.8), 10.0)
	GrimeKit.model(room, "vintage_suitcase", Vector3(15.3, 0.32, 40.8), -6.0, 1.0, false)
	GrimeKit.model(room, "painted_wooden_cabinet", Vector3(12.4, 0.0, 41.0), 180.0)
	GrimeKit.model(room, "pot_enamel_01", Vector3(14.1, 0.76, 38.2), 0.0, 1.0, false)
	# The door's got a mattress ready to go across it.
	batch_at(i, Vector3(15.5, 0.0, 34.8)).bevel_box(FurnitureKit.cloth(Color(0.5, 0.46, 0.38)), Vector3(1.5, 1.9, 0.22), Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(15.6, 0.96, 34.85)), 0.06)
	stash(i, "tenants' bundle", "Tied up in a bedsheet, by the door, for when they have to go. It isn't much and it's all of it.", {"imperial_kin": 9, "rice_ball": 2}, Vector3(10.2, 0.0, 35.4)).is_theirs = false
	GrimeKit.model(room, "wicker_basket_01", Vector3(10.2, 0.0, 35.4), 0.0)
	hook(i, "atmo_crowd", Vector3(13.9, 1.6, 37.9), {"strength": 0.2})
