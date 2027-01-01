class_name Switchroom
extends RefCounted
## The far side of the lift shafts (NorthDeck): the run that goes behind them,
## two metres wide and not quite straight to the eye, and what it comes out
## in, the switchroom that lit fifteen floors. It's dark. There's somebody in
## there, working.

## Where each of the three breakers is, and the way you'd stand to throw it.
const BREAKERS: Array[Vector3] = [Vector3(-34.9, 0.0, 34.4), Vector3(-25.6, 0.0, 47.3), Vector3(-15.9, 0.0, 41.4)]
const BREAKER_TURNS: Array[float] = [90.0, 180.0, -90.0]
## Where the night shift stand when they're not wanted: nose to the wall.
const LINE: Array[Vector3] = [Vector3(-33.4, 0.0, 47.5), Vector3(-32.2, 0.0, 47.5), Vector3(-31.0, 0.0, 47.5), Vector3(-29.8, 0.0, 47.5), Vector3(-28.6, 0.0, 47.5)]
const PHONE := Vector3(-23.9, 0.0, 24.6)


static func dress(q: NorthDeck) -> void:
	_run(q)
	_niche(q)
	_light(q)
	_fuse_store(q)


## x -22.6 .. 16.4, z 48.4 .. 50.4.
static func _run(q: NorthDeck) -> void:
	var i := q.index_of("Run")
	var room := q.room_root(i)
	q.painted(i, "night_dont_run", Vector3(12.0, 1.35, 48.4), 1.5, 0.0)
	q.painted(i, "night_tallies", Vector3(5.6, 1.35, 50.4), 2.3, 180.0)
	q.painted(i, "night_hands", Vector3(-6.0, 1.25, 50.4), 2.2, 180.0)
	q.painted(i, "night_we_slept", Vector3(-11.4, 1.3, 48.4), 1.6, 0.0)
	q.painted(i, "night_scratches", Vector3(-16.4, 1.2, 50.4), 1.7, 180.0)
	q.mark(i, "war_blood_drag", Vector3(-19.0, 0.6, 50.4), Vector2(2.6, 0.7), 180.0)
	GrimeKit.model(room, "trashbag", Vector3(-22.1, 0.0, 49.9), 30.0)
	# One boot. Then, some way on, the other.
	for spot: Array in [[Vector3(2.4, 0.09, 49.0), 0.4], [Vector3(-14.6, 0.09, 49.9), 2.6]]:
		q.batch_at(i, spot[0]).bevel_box(FurnitureKit.vinyl(Color(0.08, 0.06, 0.05)), Vector3(0.11, 0.16, 0.3), Transform3D(Basis(Vector3.UP, spot[1]), spot[0]), 0.04, false)
	PlantLamp.hang(q, i, Vector3(-6.0, 2.4, 49.4), "light", 0.7, 6.5, false, Color(0.9, 0.3, 0.2), true)
	PlantLamp.hang(q, i, Vector3(-18.0, 2.4, 49.4), "light", 0.8, 6.5)
	q.hook(i, "atmo_drip", Vector3(-9.0, 2.4, 49.3))
	q.hook(i, "atmo_drip", Vector3(8.0, 2.4, 49.6))


## Somebody lived in here for a bit, after.
static func _niche(q: NorthDeck) -> void:
	var i := q.index_of("Niche")
	var room := q.room_root(i)
	KingsBarrack.mattress(q.batch_at(i, Vector3(-2.6, 0.0, 53.4)), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-2.2, 0.0, 53.6)), Color(0.2, 0.24, 0.24))
	GrimeKit.model(room, "wooden_lantern_01", Vector3(-0.9, 0.0, 53.9), 0.0)
	GrimeKit.model(room, "can_rusted", Vector3(-0.4, 0.0, 53.2), 0.0)
	GrimeKit.model(room, "can_rusted", Vector3(-0.2, 0.0, 53.5), 70.0)
	q.painted(i, "night_whose", Vector3(-1.1, 1.3, 54.4), 1.9, 180.0)
	q.painted(i, "night_stand_still", Vector3(1.4, 1.35, 52.4), 1.5, -90.0)
	q.stash(i, "bedroll", "A Mechanicator's bedroll, and a note in capitals. THEY DON'T MIND THE LIGHT. THEY CAN'T SEE IT. IT'S YOUR FEET. And under that, smaller: peg i'm sorry i said i'd wait.", {"batteries": 1, "canned_food": 1, "bandage_roll": 1}, Vector3(-3.0, 0.0, 52.2)).is_theirs = false


## x -36.6 .. -14.6, z 30.4 .. 48.4, 5.4 high.
static func _light(q: NorthDeck) -> void:
	var i := q.index_of("Light")
	var room := q.room_root(i)
	# Two aisles of switchgear down the middle, back to back, with gaps.
	for row: Array in [[35.0, 0.0], [35.72, PI], [41.0, 0.0], [41.72, PI]]:
		for bank: Array in [[-30.4, 6], [-21.0, 5]]:
			var at := Vector3(bank[0], 0.0, row[0])
			PlantKit.switchgear(q.batch_at(i, at), Transform3D(Basis(Vector3.UP, row[1] + PI), at), bank[1], int(bank[0] * 7.0 + row[0]))
	# Busbars overhead, on porcelain.
	for z: float in [35.4, 41.4]:
		for k in 3:
			var at := Vector3(-25.6, 4.3 + 0.22 * k, z - 0.3 + 0.3 * k)
			q.batch_at(i, at + Vector3(-5.0, 0.0, 0.0)).rod(MegablockKit.flat(Color(0.42, 0.2, 0.1), 0.35, 0.9), 0.035, Vector3(-36.2, at.y, at.z), Vector3(-25.6, at.y, at.z))
			q.batch_at(i, at + Vector3(5.0, 0.0, 0.0)).rod(MegablockKit.flat(Color(0.42, 0.2, 0.1), 0.35, 0.9), 0.035, Vector3(-25.6, at.y, at.z), Vector3(-15.0, at.y, at.z))
			for x: float in [-33.0, -27.0, -21.0, -16.5]:
				q.batch_at(i, Vector3(x, 0.0, z)).cylinder(MegablockKit.flat(Color(0.5, 0.48, 0.42), 0.2), 0.07, 0.3, Transform3D(Basis.IDENTITY, Vector3(x, at.y + 0.18, at.z)), true, false, 10)
	# The three breakers: each a door with a handle as long as your arm.
	for k in 3:
		var at := Transform3D(Basis(Vector3.UP, deg_to_rad(BREAKER_TURNS[k])), BREAKERS[k])
		var batch := q.batch_at(i, BREAKERS[k])
		batch.bevel_box(FloorGrime.iron(Color(0.42, 0.18, 0.12)), Vector3(1.5, 2.5, 0.6), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.25, -0.4)), 0.03)
		batch.box(MegablockKit.hazard_stripes(), Vector3(1.5, 0.16, 0.02), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.3, -0.09)), false)
		batch.box(FurnitureKit.black_iron(), Vector3(0.3, 1.1, 0.06), at * Transform3D(Basis.IDENTITY, Vector3(0.3, 1.25, -0.08)), false)
	for spot: Array in [[-31.0, 32.4], [-20.0, 32.4], [-31.0, 38.4], [-20.4, 38.4], [-31.0, 44.8], [-20.4, 44.8]]:
		PlantLamp.hang(q, i, Vector3(spot[0], 5.1, spot[1]), "light", 1.7, 10.0, false, Color(0.84, 0.95, 0.88), spot[1] == 38.4)
	GrimeKit.model(room, "standing_chalkboard_01", Vector3(-16.4, 0.0, 33.6), -60.0)
	GrimeKit.model(room, "tool_cart", Vector3(-25.6, 0.0, 38.0), 15.0)
	GrimeKit.model(room, "metal_stool_01", Vector3(-26.0, 0.0, 33.4), 0.0)
	GrimeKit.model(room, "metal_office_desk", Vector3(-24.0, 0.0, 31.2), 0.0)
	q.painted(i, "night_light", Vector3(-28.4, 2.9, 30.4), 3.6, 0.0)
	q.painted(i, "night_fault", Vector3(-36.6, 2.3, 39.4), 3.2, 90.0)
	q.painted(i, "night_fixed", Vector3(-14.6, 1.6, 37.6), 1.1, -90.0)
	q.mark(i, "den_tally", Vector3(-14.6, 1.5, 45.6), Vector2(2.6, 0.85), -90.0)
	q.stash(i, "shift desk", "The night book. Forty-one names and a column for how they slept. Every line of it says WELL.", {"fuse_pack": 1, "imperial_kin": 11, "batteries": 1}, Vector3(-24.0, 0.0, 31.4)).is_theirs = false
	q.hook(i, "atmo_drip", Vector3(-27.0, 5.0, 38.6))
	q.hook(i, "atmo_dust", Vector3(-25.6, 2.2, 39.4), {"extents": q.world_extents(Vector3(10.0, 2.2, 8.5)), "strength": 1.4})


## x -24.6 .. -14.6, z 21.4 .. 30.4, and out onto the gallery.
static func _fuse_store(q: NorthDeck) -> void:
	var i := q.index_of("FuseStore")
	var room := q.room_root(i)
	for k in 3:
		GrimeKit.model(room, "worn_metal_rack", Vector3(-15.2, 0.0, 23.6 + k * 2.2), -90.0)
	for k in 2:
		GrimeKit.model(room, "steel_frame_shelves_01", Vector3(-24.0, 0.0, 27.0 + k * 2.0), 90.0)
	GrimeKit.model(room, "wooden_ladder_02", Vector3(-22.4, 0.0, 22.0), 0.0)
	GrimeKit.model(room, "utility_box_01", Vector3(-18.0, 0.0, 29.9), 180.0)
	for k in 6:
		MegablockKit.crate(room, Vector3(-16.0 - 0.95 * (k % 2), 0.62 * (k / 4), 29.4 - 1.0 * ((k % 4) / 2)), k * 11.0, ["military", "plastic"][k % 2])
	PlantKit.telephone(q.batch_at(i, PHONE), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-24.45, 0.0, PHONE.z)))
	q.painted(i, "night_let_us", Vector3(-20.6, 1.6, 21.4), 2.1, 0.0)
	q.painted(i, "night_plant", Vector3(-22.8, 1.9, 30.4), 1.6, 180.0)
	PlantLamp.hang(q, i, Vector3(-19.6, 3.1, 25.6), "light", 1.2, 8.0, false, Color(0.9, 0.3, 0.2), true)
	q.stash(i, "fuse locker", "Fuses in felt, like jewellery. And a lunch, with a bite out of it, set down carefully on a clean cloth a good while ago.", {"fuse_pack": 2, "copper_coil": 1, "batteries": 1}, Vector3(-15.6, 0.0, 26.8), 1).is_theirs = false
