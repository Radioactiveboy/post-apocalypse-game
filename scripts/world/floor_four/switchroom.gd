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
	# What's in the wall for the lifts, where it comes through.
	for k in 4:
		var x := -9.4 + k * 4.6
		PlantFittings.conduit(q.batch_at(i, Vector3(x, 0.0, 50.2)), Transform3D(Basis(Vector3.UP, PI), Vector3(x, 0.0, 50.25)), 1.55, 2.5, k % 2 == 0)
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
	PlantFittings.screen(q.batch_at(i, Vector3(-2.2, 0.0, 52.0)), Transform3D(Basis.IDENTITY, Vector3(-2.75, 2.0, 51.5)), 1.1, 1.7, Color(0.2, 0.22, 0.2), 53)
	PlantFittings.boots(q.batch_at(i, Vector3(-1.6, 0.0, 52.8)), Transform3D(Basis(Vector3.UP, 2.6), Vector3(-1.7, 0.0, 52.9)))
	GrimeKit.model(room, "plastic_crate_03", Vector3(0.9, 0.0, 53.95), 8.0)
	GrimeKit.model(room, "modified_thermos", Vector3(0.9, 0.27, 53.95), 0.0, 1.0, false)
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
			# Up out of the top of every other one, to the bars.
			for k in int(bank[1]):
				if k % 2 == 0:
					var x := float(bank[0]) + k - (int(bank[1]) - 1) / 2.0
					var out := 0.1 if row[1] == 0.0 else -0.1
					q.batch_at(i, at).rod(PlantFittings.zinc(), 0.04, Vector3(x, 2.3, row[0] + out), Vector3(x, 4.1, row[0] + out))
	# A tray under the bars for them to go into, hung off the roof.
	for z: float in [35.36, 41.36]:
		for span: Vector2 in [Vector2(-36.4, -25.6), Vector2(-25.6, -14.8)]:
			var mid := Vector3((span.x + span.y) / 2.0, 4.12, z)
			var tray := q.batch_at(i, mid)
			tray.box_at(PlantFittings.zinc(), Vector3(span.y - span.x, 0.02, 0.9), mid, false)
			for s: float in [-0.45, 0.45]:
				tray.box_at(PlantFittings.zinc(), Vector3(span.y - span.x, 0.1, 0.02), mid + Vector3(0.0, 0.05, s), false)
				for x: float in [-3.6, 0.0, 3.6]:
					tray.rod(FurnitureKit.black_iron(), 0.014, mid + Vector3(x, 0.0, s), Vector3(mid.x + x, 5.4, mid.z + s))
			for n in 7:
				tray.rod(GrimeMaterials.rubber(), 0.03, mid + Vector3((span.x - span.y) / 2.0, 0.04, -0.36 + n * 0.11), mid + Vector3((span.y - span.x) / 2.0, 0.04, -0.36 + n * 0.12))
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
		PlantKit.breaker(q.batch_at(i, BREAKERS[k]), at, 5.4)
	for spot: Array in [[-31.0, 32.4], [-20.0, 32.4], [-31.0, 38.4], [-20.4, 38.4], [-31.0, 44.8], [-20.4, 44.8]]:
		PlantLamp.hang(q, i, Vector3(spot[0], 5.1, spot[1]), "light", 1.7, 10.0, false, Color(0.84, 0.95, 0.88), spot[1] == 38.4)
	GrimeKit.model(room, "standing_chalkboard_01", Vector3(-16.4, 0.0, 33.6), -60.0)
	GrimeKit.model(room, "tool_cart", Vector3(-25.6, 0.0, 38.0), 15.0)
	GrimeKit.model(room, "metal_stool_01", Vector3(-24.0, 0.0, 32.0), 0.0)
	GrimeKit.model(room, "metal_office_desk", Vector3(-24.0, 0.0, 31.1), 0.0)
	GrimeKit.model(room, "desk_lamp_arm_01", Vector3(-24.7, 0.88, 31.0), 60.0, 1.0, false)
	GrimeKit.model(room, "binder_notebook", Vector3(-23.9, 0.79, 31.15), 10.0, 1.0, false)
	PlantFittings.mug(q.batch_at(i, Vector3(-24.0, 0.0, 31.1)), Transform3D(Basis.IDENTITY, Vector3(-23.5, 0.79, 31.2)))
	var near := q.batch_at(i, Vector3(-24.0, 0.0, 31.0))
	PlantFittings.board(near, Transform3D(Basis.IDENTITY, Vector3(-24.0, 1.65, 30.55)), Vector2(1.7, 0.9), 470)
	PlantFittings.coats(q.batch_at(i, Vector3(-21.0, 0.0, 30.7)), Transform3D(Basis.IDENTITY, Vector3(-17.9, 1.8, 30.55)), 2.4, 6, 471, 0.7)
	PlantFittings.form(q.batch_at(i, Vector3(-17.9, 0.0, 30.8)), Transform3D(Basis.IDENTITY, Vector3(-17.9, 0.0, 30.9)), 2.0)
	# Relays along the far walls: boxes by the dozen, each with its pipe up.
	for k in 7:
		var x := -34.0 + k * 2.1
		if absf(x - BREAKERS[1].x) > 1.4:
			PlantFittings.conduit(q.batch_at(i, Vector3(x, 0.0, 48.0)), Transform3D(Basis(Vector3.UP, PI), Vector3(x, 0.0, 48.25)), 1.7 if k > 3 else 2.5, 5.4, true)
	for z: float in [32.2, 36.9, 42.6, 45.4]:
		PlantFittings.conduit(q.batch_at(i, Vector3(-36.0, 0.0, z)), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-36.45, 0.0, z)), 1.5, 5.4, true)
	GrimeKit.model(room, "utility_box_02", Vector3(-36.1, 0.0, 47.6), 90.0)
	GrimeKit.model(room, "korean_fire_extinguisher_01", Vector3(-22.6, 0.0, 30.85), 0.0)
	# A cable drum somebody was halfway down.
	var drum := Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, PI / 2.0), Vector3(-18.6, 0.62, 46.6))
	var reel := q.batch_at(i, drum.origin)
	for s: float in [-0.3, 0.3]:
		reel.cylinder(BoozerKit.wood(Color(0.55, 0.46, 0.36), 0.8), 0.62, 0.05, drum * Transform3D(Basis.IDENTITY, Vector3(0.0, s, 0.0)), true, false, 24)
	reel.cylinder(GrimeMaterials.rubber(), 0.44, 0.55, drum, false, false, 24)
	for n in 8:
		FoundryKit.hoop(reel, GrimeMaterials.rubber(), 0.45, 0.03, drum * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.24 + n * 0.068, 0.0)), 20)
	reel.add_solid(Vector3(1.2, 1.24, 0.7), Transform3D(Basis(Vector3.UP, 0.5), drum.origin))
	PlantFittings.hose(reel, drum.origin + Vector3(0.0, -0.3, 0.45), Vector3(-21.6, 0.03, 45.4), 0.03, 0.03)
	q.painted(i, "night_light", Vector3(-28.4, 2.9, 30.4), 3.6, 0.0)
	q.painted(i, "night_fault", Vector3(-36.6, 2.3, 39.4), 3.2, 90.0)
	q.painted(i, "night_fixed", Vector3(-14.6, 1.6, 37.6), 1.1, -90.0)
	q.mark(i, "den_tally", Vector3(-14.6, 1.5, 45.6), Vector2(2.6, 0.85), -90.0)
	q.stash(i, "shift desk", "The night book. The whole night crew's names, and a column for how they slept. Every line of it says WELL.", {"fuse_pack": 1, "imperial_kin": 11, "batteries": 1}, Vector3(-24.0, 0.0, 31.4)).is_theirs = false
	q.hook(i, "atmo_drip", Vector3(-27.0, 5.0, 38.6))
	q.hook(i, "atmo_dust", Vector3(-25.6, 2.2, 39.4), {"extents": q.world_extents(Vector3(10.0, 2.2, 8.5)), "strength": 1.4})


## x -24.6 .. -14.6, z 21.4 .. 30.4, and out onto the gallery.
static func _fuse_store(q: NorthDeck) -> void:
	var i := q.index_of("FuseStore")
	var room := q.room_root(i)
	for k in 3:
		var z := 23.6 + k * 1.15
		GrimeKit.model(room, "worn_metal_rack", Vector3(-15.1, 0.0, z), -90.0)
		for s in 3:
			PlantFittings.goods(q.batch_at(i, Vector3(-15.1, 0.0, z)), Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(-15.1, 0.435 + s * 0.49, z)), 0.8, 0.42, 0.34, 480 + k * 4 + s, 0.8)
	for k in 2:
		var z := 27.0 + k * 1.3
		GrimeKit.model(room, "steel_frame_shelves_01", Vector3(-24.15, 0.0, z), 90.0)
		for s in 4:
			PlantFittings.goods(q.batch_at(i, Vector3(-24.1, 0.0, z)), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-24.15, 0.135 + s * 0.505, z)), 0.95, 0.38, 0.36, 495 + k * 5 + s, 0.55)
	# The counter you asked at, and the cage behind it.
	PlantFittings.table(q.batch_at(i, Vector3(-20.4, 0.0, 27.2)), Transform3D(Basis.IDENTITY, Vector3(-20.6, 0.0, 27.3)), Vector2(2.6, 0.75), Color(0.45, 0.37, 0.3))
	GrimeKit.model(room, "binder_notebook", Vector3(-20.3, 0.78, 27.2), 190.0, 1.0, false)
	GrimeKit.model(room, "desk_lamp_arm_01", Vector3(-21.5, 0.87, 27.35), 200.0, 1.0, false)
	GrimeKit.model(room, "cardboard_box_01", Vector3(-19.8, 0.96, 27.35), 24.0, 1.0, false)
	GrimeKit.model(room, "metal_stool_01", Vector3(-20.5, 0.0, 28.3), 30.0)
	PlantFittings.board(q.batch_at(i, Vector3(-24.3, 0.0, 22.6)), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-24.45, 1.6, 22.9)), Vector2(0.9, 0.9), 472)
	PlantFittings.radiator(q.batch_at(i, Vector3(-14.9, 0.0, 29.6)), Transform3D(Basis(Vector3.UP, PI), Vector3(-15.8, 0.0, 30.25)), 9)
	GrimeKit.model(room, "wooden_ladder_02", Vector3(-22.4, 0.0, 22.0), 0.0)
	GrimeKit.model(room, "utility_box_01", Vector3(-18.0, 0.0, 30.0), 180.0)
	MegablockKit.crate(room, Vector3(-17.0, 0.0, 29.85), 4.0, "military")
	MegablockKit.crate(room, Vector3(-16.95, 0.36, 29.85), -6.0, "military")
	PlantKit.telephone(q.batch_at(i, PHONE), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-24.45, 0.0, PHONE.z)))
	q.painted(i, "night_let_us", Vector3(-20.6, 1.6, 21.4), 2.1, 0.0)
	q.painted(i, "night_plant", Vector3(-22.8, 1.9, 30.4), 1.6, 180.0)
	FurnitureKit.locker_bank(room, Vector3(-15.0, 0.0, 27.35), -90.0, 2, Color(0.28, 0.34, 0.32), 8)
	PlantLamp.hang(q, i, Vector3(-19.6, 3.1, 25.6), "light", 1.2, 8.0, false, Color(0.9, 0.3, 0.2), true)
	q.stash(i, "fuse locker", "Fuses in felt, like jewellery. And a lunch, with a bite out of it, set down carefully on a clean cloth a good while ago.", {"fuse_pack": 2, "copper_coil": 1, "batteries": 1, "plant_filter": 1}, Vector3(-15.3, 0.0, 27.35), 1).is_theirs = false
