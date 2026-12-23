class_name KingsFlats
extends RefCounted
## The flats off Floor 2's back corridors (KingsQuarter), which the Kronos
## Kings have taken over one way or another. Doors are gone or propped open:
## nobody on this floor is allowed one that shuts.
##
##   2-20  the drying-out room, for Kings whose session has crashed
##   2-21  old Osk Tamm, who still lives here and pays for it
##   2-22  the pin store
##   2-23  Tally's counting room
##   2-24  the Crown's own flat, over from Floor 3 until that's settled
##   2-25  the mess: protein paste and a range to burn it on
##   2-26  burned out, and left that way to be looked at


static func dress(q: KingsQuarter) -> void:
	for i in q.areas.size():
		match q.areas[i][1] as String:
			"2-20":
				_drying_out(q, i)
			"2-21":
				_old_tenant(q, i)
			"2-22":
				_pin_store(q, i)
			"2-23":
				_counting_room(q, i)
			"2-24":
				_crowns_flat(q, i)
			"2-25":
				_mess(q, i)
			"2-26":
				_burned_out(q, i)


## Its number on the corridor side of the wall beside the door.
static func _number(q: KingsQuarter, text: String, pos: Vector3, rot_y_deg: float) -> void:
	q.plate(q.index_of("BackHall") if absf(pos.z - 28.9) < 2.0 and pos.x < 26.0 else q.index_of("LongHall"), text, pos, rot_y_deg, Color(0.8, 0.76, 0.62), 0.0035)


## x 21.4 .. 26.4, z 10.4 .. 16.4; door on the +X side, z 12.4 .. 14.4.
static func _drying_out(q: KingsQuarter, i: int) -> void:
	var room := q.room_root(i)
	var batch := q.batch_at(i, Vector3.ZERO)
	q.shell(i, GrimeMaterials.concrete_floor(RoomGrid.FLOOR_TINT))
	_number(q, "2-20", Vector3(26.4, 1.9, 11.8), 90.0)
	for spot: Array in [[Vector3(22.3, 0.0, 11.8), PI / 2.0], [Vector3(22.3, 0.0, 14.8), PI / 2.0], [Vector3(24.9, 0.0, 15.7), PI / 2.0]]:
		KingsBarrack.mattress(batch, Transform3D(Basis(Vector3.UP, spot[1]), spot[0]), Color(0.3, 0.3, 0.28))
	# Straps on the radiator: some of them ask to be tied to it.
	for k in 7:
		batch.bevel_box(FurnitureKit.paint(Color(0.55, 0.52, 0.45)), Vector3(0.09, 0.62, 0.1), Transform3D(Basis.IDENTITY, Vector3(21.72, 0.45, 12.9 + k * 0.11)), 0.03, false)
	batch.rod(FurnitureKit.cloth(Color(0.3, 0.2, 0.12)), 0.018, Vector3(21.8, 0.6, 13.0), Vector3(22.3, 0.24, 13.3))
	GrimeKit.model(room, "metal_trash_can", Vector3(25.7, 0.0, 11.0), 0.0)
	GrimeKit.model(room, "plastic_jerrycan", Vector3(23.8, 0.0, 10.9), 70.0)
	GrimeKit.model(room, "metal_stool_01", Vector3(24.4, 0.0, 12.0), 0.0)
	MegablockKit.decal(room, "puddle", Vector3(24.0, 0.05, 13.6), Vector3(1.8, 0.0, 1.5), 40.0)
	q.mark(i, "den_tally", Vector3(23.9, 1.3, 16.4), Vector2(2.6, 0.85), 180.0)
	q.mark(i, "leak", Vector3(23.6, 2.0, 10.4), Vector2(1.6, 1.8), 0.0)
	q.plate(i, "SHAKE IT OFF\nTHEN GET UP", Vector3(21.4, 2.3, 13.4), 90.0, Color(0.95, 0.75, 0.4), 0.003)
	q.lamp(i, Vector3(24.0, KingsQuarter.HEIGHT - 0.1, 13.4), Color(0.7, 0.8, 0.95), 0.9, 6.0, PracticalLight.Kind.FLUORESCENT)


## x 21.4 .. 26.4, z 16.4 .. 22.4; door on the +X side, z 18.4 .. 20.4.
static func _old_tenant(q: KingsQuarter, i: int) -> void:
	var room := q.room_root(i)
	var batch := q.batch_at(i, Vector3.ZERO)
	q.shell(i, Scenery.wood(Color(0.42, 0.34, 0.26)))
	_number(q, "2-21", Vector3(26.4, 1.9, 20.95), 90.0)
	FurnitureKit.bunk(room, Vector3(22.5, 0.0, 17.75), 0.0, Color(0.34, 0.4, 0.42))
	FurnitureKit.curtain(room, Vector3(23.5, 2.3, 16.6), Vector3(23.5, 2.3, 19.0), 2.05, Color(0.42, 0.38, 0.28))
	FurnitureKit.rug(room, Vector3(24.3, 0.0, 19.9), Vector2(2.2, 1.5), 90.0, Color(0.2, 0.26, 0.3), Color(0.6, 0.52, 0.36))
	GrimeKit.model(room, "sofa_02", Vector3(22.2, 0.0, 20.6), 90.0)
	FurnitureKit.steel_table(room, Vector3(24.8, 0.0, 21.8), 0.0, Vector2(1.4, 0.7), Color(0.5, 0.42, 0.32))
	GrimeKit.model(room, "pot_enamel_01", Vector3(24.4, 0.78, 21.8), 0.0, 1.0, false)
	GrimeKit.model(room, "Television_01", Vector3(25.2, 0.78, 21.85), 180.0, 0.7, false)
	GrimeKit.model(room, "drawer_cabinet", Vector3(25.9, 0.0, 17.2), -90.0)
	GrimeKit.model(room, "wall_clock", Vector3(24.2, 2.2, 22.22), 180.0, 1.0, false)
	FurnitureKit.wall_shelf(room, Vector3(21.64, 1.7, 21.8), 90.0, 1.0, true, 61)
	# Photographs, and a lighter square where one used to be.
	for k in 4:
		var at := Vector3(24.4 + k * 0.42, 1.65 + 0.12 * (k % 2), 16.56)
		batch.box_at(MegablockKit.flat(Color(0.25, 0.17, 0.1), 0.7), Vector3(0.3, 0.36, 0.02), at, false)
		batch.box_at(MegablockKit.flat([Color(0.6, 0.55, 0.45), Color(0.5, 0.46, 0.42), Color(0.55, 0.5, 0.36), Color(0.42, 0.42, 0.4)][k], 0.5), Vector3(0.23, 0.29, 0.022), at + Vector3(0.0, 0.0, 0.002), false)
	q.stash(i, "biscuit tin", "A biscuit tin with a loose lid. Rent money, counted out in fives with a rubber band round each. He'll be short without it.", {"imperial_kin": 20}, Vector3(25.7, 0.0, 17.2)).is_theirs = false
	FurnitureKit.pendant_lamp(room, Vector3(24.2, KingsQuarter.HEIGHT, 20.0), 0.6, Color(1.0, 0.74, 0.45), 1.5, 6.0)


## x 29.4 .. 37.4, z 10.4 .. 16.4; door on the -X side, z 12.4 .. 14.4.
static func _pin_store(q: KingsQuarter, i: int) -> void:
	var room := q.room_root(i)
	var batch := q.batch_at(i, Vector3.ZERO)
	q.shell(i, GrimeMaterials.concrete_floor(RoomGrid.FLOOR_TINT))
	_number(q, "2-22  ·  STORES", Vector3(29.4, 1.9, 15.3), -90.0)
	for k in 3:
		var rack := Vector3(32.0 + k * 1.9, 0.0, 15.9)
		_shelves(batch, rack, 1.7)
		for shelf in 3:
			KingsDistillery.pin_rack(batch, Transform3D(Basis(Vector3.UP, PI), rack + Vector3(-0.35, 0.52 + shelf * 0.6, 0.0)), 6 - (k + shelf) % 3)
			KingsDistillery.pin_rack(batch, Transform3D(Basis(Vector3.UP, PI), rack + Vector3(0.4, 0.52 + shelf * 0.6, 0.0)), 6 - (k * 2 + shelf) % 4)
	q.glow_light(i, Vector3(33.8, 1.5, 15.0), BrutalistKit.KRONOS_AMBER, 1.2, 4.5)
	for k in 5:
		MegablockKit.crate(room, Vector3(36.6 - (k % 3) * 1.15, 0.0 if k < 3 else 0.62, 11.2), k * 17.0, "military" if k % 2 == 0 else "plastic")
	for z: float in [12.7, 13.5]:
		BrutalistKit.kronos_tank(batch, Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(36.9, 0.0, z)), 1.3)
	FurnitureKit.steel_table(room, Vector3(33.2, 0.0, 12.9), 0.0, Vector2(1.8, 0.9), Color(0.45, 0.42, 0.38))
	KingsDistillery.pin_rack(batch, Transform3D(Basis.IDENTITY, Vector3(33.4, 0.78, 12.9)), 7)
	GrimeKit.model(room, "cardboard_box_01", Vector3(32.7, 0.78, 12.8), 12.0, 0.6, false)
	GrimeKit.model(room, "tool_cart", Vector3(30.2, 0.0, 11.1), 90.0)
	q.mark(i, "kings_crown", Vector3(37.4, 1.8, 14.6), Vector2(1.5, 1.35), -90.0)
	q.mark(i, "kings_skinnies", Vector3(31.4, 1.8, 10.4), Vector2(2.6, 1.3), 0.0)
	q.stash(i, "pin locker", "The good ones, in a steel locker with a proper lock: brass caps, no clouding, a crown stamped on every one.", {"kronos": 4, "imperial_kin": 12}, Vector3(36.6, 0.0, 14.9), 2)
	FurnitureKit.locker_bank(room, Vector3(37.0, 0.0, 14.9), -90.0, 1, Color(0.42, 0.16, 0.13), 4)
	q.lamp(i, Vector3(33.4, KingsQuarter.HEIGHT - 0.1, 13.2), KingsQuarter.SODIUM, 1.2, 6.5)


## Steel shelving `width` wide against a wall behind it, five boards.
static func _shelves(batch: MeshBatch, pos: Vector3, width: float) -> void:
	var steel := FurnitureKit.gunmetal()
	for x: float in [-width / 2.0, width / 2.0]:
		for z: float in [-0.2, 0.2]:
			batch.box_at(steel, Vector3(0.04, 2.2, 0.04), pos + Vector3(x, 1.1, z), false)
	for k in 4:
		batch.box_at(steel, Vector3(width, 0.03, 0.44), pos + Vector3(0.0, 0.5 + k * 0.6 - 0.02, 0.0), false)
	batch.add_solid(Vector3(width, 2.2, 0.46), Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 1.1, 0.0)))


## x 29.4 .. 37.4, z 16.4 .. 22.4; door on the -X side, z 18.4 .. 20.4.
static func _counting_room(q: KingsQuarter, i: int) -> void:
	var room := q.room_root(i)
	var batch := q.batch_at(i, Vector3.ZERO)
	q.shell(i, GrimeMaterials.concrete_floor(RoomGrid.FLOOR_TINT))
	_number(q, "2-23  ·  TALLY", Vector3(29.4, 1.9, 21.3), -90.0)
	FurnitureKit.rug(room, Vector3(33.6, 0.0, 19.4), Vector2(3.6, 2.4), 0.0, Color(0.32, 0.1, 0.09), Color(0.75, 0.58, 0.25))
	GrimeKit.model(room, "metal_office_desk", Vector3(35.2, 0.0, 19.4), -90.0)
	var top := Vector3(35.2, 0.76, 19.4)
	# Coins in tens, the ledger, a lamp and an abacus nobody else can work.
	var brass := MegablockKit.flat(Color(0.72, 0.52, 0.2), 0.35, 0.8)
	for k in 14:
		batch.cylinder(brass, 0.016, 0.03 + 0.012 * (k % 4), Transform3D(Basis.IDENTITY, top + Vector3(-0.22 + 0.05 * (k / 5), 0.04, 0.35 + 0.05 * (k % 5))), true, false, 8)
	batch.box(MegablockKit.flat(Color(0.75, 0.7, 0.56), 0.9), Vector3(0.3, 0.02, 0.42), Transform3D(Basis(Vector3.UP, 0.1), top + Vector3(-0.1, 0.03, -0.05)), false)
	batch.box(MegablockKit.flat(Color(0.3, 0.07, 0.06), 0.7), Vector3(0.32, 0.015, 0.46), Transform3D(Basis(Vector3.UP, 0.1), top + Vector3(-0.1, 0.015, -0.05)), false)
	for wire in 5:
		var z := -0.62 + wire * 0.07
		batch.rod(brass, 0.004, top + Vector3(0.05, 0.05, z), top + Vector3(0.05, 0.3, z))
		for bead in 3 + wire % 3:
			batch.cylinder(MegablockKit.flat(Color(0.5, 0.1, 0.08), 0.4), 0.02, 0.025, Transform3D(Basis.IDENTITY, top + Vector3(0.05, 0.07 + bead * 0.03, z)), true, false, 8)
	GrimeKit.model(room, "metal_stool_02", Vector3(33.4, 0.0, 19.2), 0.0)
	# The books, going back further than most of the Kings do.
	for row: float in [17.0, 21.8]:
		_shelves(batch, Vector3(35.4, 0.0, row), 2.6)
		for shelf in 3:
			var x := 34.2
			var k := 0
			while x < 36.5:
				var w := 0.05 + 0.03 * ((k * 7 + shelf) % 3)
				var tall := 0.28 + 0.05 * ((k * 5) % 3)
				batch.box_at(MegablockKit.flat([Color(0.3, 0.1, 0.08), Color(0.2, 0.22, 0.2), Color(0.42, 0.34, 0.2), Color(0.16, 0.18, 0.26)][(k + shelf) % 4], 0.85), Vector3(w, tall, 0.26), Vector3(x, 0.5 + shelf * 0.6 + tall / 2.0, row), false)
				x += w + 0.012
				k += 1
				if k % 11 == 0:
					x += 0.35
	q.plate(i, "OWED\n\nLAUNDRETTE        3 WKS\nBOILER ROOM       PAID\nOSK, 2-21         LATE\nFLOOR 1           ALL OF IT", Vector3(31.7, 1.8, 22.4), 180.0, Color(0.8, 0.78, 0.68), 0.0026)
	batch.box_at(MegablockKit.flat(Color(0.06, 0.08, 0.07), 0.95), Vector3(2.4, 1.3, 0.014), Vector3(31.7, 1.8, 22.24), false)
	q.mark(i, "kings_crown", Vector3(31.4, 1.7, 16.4), Vector2(1.5, 1.35), 0.0)
	batch.bevel_box(FurnitureKit.black_iron(), Vector3(0.7, 0.95, 0.7), Transform3D(Basis.IDENTITY, Vector3(36.8, 0.48, 18.0)), 0.04)
	batch.cylinder(FurnitureKit.bright_metal(), 0.1, 0.04, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(36.44, 0.6, 18.0)), true)
	q.stash(i, "strongbox", "The takings off three floors, in a corp safe with the door re-hung by somebody who knew how. TALLY'S. DON'T. is painted on it, neatly.", {"imperial_kin": 95, "kronos": 1}, Vector3(36.2, 0.0, 18.0), 3)
	FurnitureKit.pendant_lamp(room, Vector3(34.4, KingsQuarter.HEIGHT, 19.4), 0.7, Color(1.0, 0.76, 0.46), 1.7, 7.0)


## x 29.4 .. 37.4, z 23.4 .. 30.4; door on the -X side, z 26.4 .. 28.4.
static func _crowns_flat(q: KingsQuarter, i: int) -> void:
	var room := q.room_root(i)
	var batch := q.batch_at(i, Vector3.ZERO)
	q.shell(i, GrimeMaterials.concrete_floor(RoomGrid.FLOOR_TINT))
	_number(q, "2-24  ·  KNOCK", Vector3(29.4, 1.9, 26.6), -90.0)
	FurnitureKit.rug(room, Vector3(33.6, 0.0, 26.8), Vector2(4.2, 3.0), 0.0, Color(0.35, 0.07, 0.06), Color(0.85, 0.65, 0.25))
	# A bed made of two, on weight plates, under the banner.
	var bed := Vector3(36.1, 0.0, 26.8)
	for x: float in [-0.8, 0.8]:
		for z: float in [-0.8, 0.8]:
			for k in 3:
				batch.cylinder(MegablockKit.flat(Color(0.09, 0.09, 0.1), 0.55, 0.6), 0.2, 0.05, Transform3D(Basis.IDENTITY, bed + Vector3(x, 0.03 + k * 0.055, z)), true)
	batch.bevel_box(FurnitureKit.gunmetal(), Vector3(2.1, 0.08, 2.0), Transform3D(Basis.IDENTITY, bed + Vector3(0.0, 0.22, 0.0)), 0.02, false)
	batch.bevel_box(FurnitureKit.cloth(Color(0.55, 0.5, 0.42)), Vector3(2.05, 0.2, 1.95), Transform3D(Basis.IDENTITY, bed + Vector3(0.0, 0.36, 0.0)), 0.06, false)
	batch.bevel_box(FurnitureKit.cloth(Color(0.42, 0.08, 0.07)), Vector3(1.4, 0.05, 2.05), Transform3D(Basis.IDENTITY, bed + Vector3(-0.32, 0.47, 0.0)), 0.02, false)
	for z: float in [-0.5, 0.5]:
		batch.bevel_box(FurnitureKit.cloth(Color(0.68, 0.62, 0.5)), Vector3(0.4, 0.14, 0.75), Transform3D(Basis(Vector3.BACK, 0.15), bed + Vector3(0.75, 0.52, z)), 0.05, false)
	batch.add_solid(Vector3(2.1, 0.6, 2.0), Transform3D(Basis.IDENTITY, bed + Vector3(0.0, 0.3, 0.0)))
	FurnitureKit.banner(room, Vector3(37.18, 3.0, 26.8), -90.0, Color(0.38, 0.05, 0.05), Color(0.9, 0.65, 0.2), 1.6, 2.0, "KK")
	# Trophies: what people were holding when they lost.
	var board := Vector3(33.4, 1.6, 23.56)
	batch.bevel_box(FurnitureKit.gunmetal(), Vector3(2.6, 1.2, 0.05), Transform3D(Basis.IDENTITY, board + Vector3(0.0, 0.0, 0.02)), 0.02, false)
	for k in 6:
		var x := -1.05 + k * 0.42
		batch.rod(FurnitureKit.bright_metal() if k % 2 == 0 else MegablockKit.rusted_metal(), 0.018 + 0.006 * (k % 3), board + Vector3(x - 0.08, -0.42, 0.08), board + Vector3(x + 0.1, 0.36, 0.08), true)
		batch.box_at(FurnitureKit.cloth([Color(0.3, 0.4, 0.5), Color(0.5, 0.45, 0.2), Color(0.3, 0.12, 0.3)][k % 3]), Vector3(0.06, 0.16, 0.05), board + Vector3(x - 0.05, -0.28, 0.08), false)
	q.plate(i, "THEY WERE HOLDING THESE", Vector3(33.4, 2.45, 23.4), 0.0, Color(0.95, 0.75, 0.4), 0.0024)
	FurnitureKit.locker_bank(room, Vector3(31.0, 0.0, 23.9), 0.0, 2, Color(0.42, 0.16, 0.13), 1)
	GrimeKit.model(room, "sofa_02", Vector3(33.2, 0.0, 29.7), 180.0)
	FurnitureKit.wall_screen(room, Vector3(36.0, 1.9, 23.55), 0.0, Vector2(1.1, 0.7), KingsQuarter.AMBER, "FLOOR 3\nSTAIR: HELD\nHALLS: NOT HELD\nCROWN: OUT", 0.002)
	batch.bevel_box(FurnitureKit.vinyl(Color(0.35, 0.08, 0.07)), Vector3(0.36, 0.09, 1.3), Transform3D(Basis(Vector3.UP, 0.4), Vector3(36.0, 0.46, 29.0)), 0.03)
	batch.box(FurnitureKit.black_iron(), Vector3(0.3, 0.42, 1.0), Transform3D(Basis(Vector3.UP, 0.4), Vector3(36.0, 0.21, 29.0)), false)
	BrutalistKit.barbell(batch, Transform3D(Basis(Vector3.UP, 0.2), Vector3(34.2, 0.24, 24.9)), 1.8, 3)
	q.mark(i, "kings_three", Vector3(33.4, 1.75, 30.4), Vector2(2.5, 1.55), 180.0)
	q.stash(i, "Crown's locker", "A Crown's locker: clean, squared away, and booby-trapped once by the look of the scorch. Not today.", {"imperial_kin": 40, "kronos": 2, "medkit": 1}, Vector3(31.0, 0.0, 24.5), 3)
	q.lamp(i, Vector3(33.4, KingsQuarter.HEIGHT - 0.1, 27.0), KingsQuarter.RED, 1.5, 7.0)
	q.glow_light(i, Vector3(35.6, 1.6, 24.6), KingsQuarter.AMBER, 0.8, 4.0)


## x 16.4 .. 24.4, z 30.4 .. 37.4; door on the -Z side, x 19.4 .. 21.4.
static func _mess(q: KingsQuarter, i: int) -> void:
	var room := q.room_root(i)
	var batch := q.batch_at(i, Vector3.ZERO)
	q.shell(i, MegablockKit.metal_panel(Color(0.3, 0.32, 0.3)))
	_number(q, "2-25  ·  EAT", Vector3(22.0, 1.9, 30.4), 180.0)
	FurnitureKit.cooking_range(room, Vector3(20.4, 0.0, 36.85), 180.0, 2.4, 3, true, KingsQuarter.HEIGHT)
	for x: float in [19.7, 21.1]:
		GrimeKit.model(room, "pot_enamel_01", Vector3(x, 0.94, 36.8), x * 50.0, 1.4, false)
	FurnitureKit.steel_table(room, Vector3(17.8, 0.0, 36.6), 0.0, Vector2(1.8, 0.8))
	for k in 6:
		# Protein paste, by the tub.
		var at := Vector3(17.1 + (k % 3) * 0.32, 0.92 + (k / 3) * 0.24, 36.6)
		batch.cylinder(MegablockKit.flat(Color(0.36, 0.33, 0.27), 0.5), 0.13, 0.22, Transform3D(Basis.IDENTITY, at), true)
		batch.cylinder(MegablockKit.flat(Color(0.55, 0.12, 0.1), 0.6), 0.133, 0.1, Transform3D(Basis.IDENTITY, at), false)
	for z: float in [32.6, 34.6]:
		FurnitureKit.steel_table(room, Vector3(22.3, 0.0, z), 0.0, Vector2(2.4, 0.8), Color(0.5, 0.45, 0.38))
		for side: float in [-1.0, 1.0]:
			FurnitureKit.bench(room, Vector3(22.3, 0.0, z + side * 0.72), 0.0, 2.2)
		for k in 4:
			batch.cylinder(FurnitureKit.bright_metal(), 0.11, 0.02, Transform3D(Basis.IDENTITY, Vector3(21.5 + k * 0.5, 0.79, z + 0.15 * (1.0 if k % 2 == 0 else -1.0))), true)
	GrimeKit.model(room, "metal_trash_can", Vector3(16.95, 0.0, 34.2), 0.0)
	GrimeKit.model(room, "trashbag", Vector3(17.0, 0.0, 33.4), 80.0)
	GrimeKit.model(room, "russian_food_cans_01", Vector3(22.8, 0.78, 32.5), 40.0, 1.0, false)
	FurnitureKit.wall_shelf(room, Vector3(16.55, 1.7, 31.7), 90.0, 1.4, true, 63)
	q.mark(i, "kings_crown", Vector3(24.4, 1.7, 33.6), Vector2(1.8, 1.6), -90.0)
	q.plate(i, "EAT BIG\nNO SEKONDS TILL YOU LIFTED", Vector3(17.6, 2.2, 37.4), 180.0, Color(0.95, 0.75, 0.4), 0.0024)
	q.stash(i, "mess crate", "Tins with the labels off. Meal time in the Kings' mess is a surprise for everyone, the cook included.", {"canned_food": 3, "water": 2}, Vector3(17.1, 0.0, 32.4))
	MegablockKit.crate(room, Vector3(17.1, 0.0, 32.4), 6.0, "plastic")
	q.hook(i, "atmo_steam_vent", Vector3(20.4, 1.3, 36.7), {"direction": Vector3.UP, "strength": 0.3})
	q.lamp(i, Vector3(20.6, KingsQuarter.HEIGHT - 0.1, 33.6), KingsQuarter.SODIUM, 1.4, 7.0)


## x 15.4 .. 21.4, z 22.4 .. 27.4; door on the +Z side, x 17.4 .. 19.4.
static func _burned_out(q: KingsQuarter, i: int) -> void:
	var room := q.room_root(i)
	var batch := q.batch_at(i, Vector3.ZERO)
	var charred := MegablockKit.flat(Color(0.035, 0.033, 0.03), 0.98)
	q.shell(i, GrimeMaterials.concrete_floor(RoomGrid.FLOOR_TINT))
	_number(q, "2-26  ·  DIDNT PAY", Vector3(16.3, 1.9, 27.4), 0.0)
	for k in 5:
		MegablockKit.decal(room, "scorch", Vector3(16.6 + (k * 1.7) - (4.0 if k > 2 else 0.0), 0.05, 23.6 + (k % 3) * 1.3), Vector3(2.8, 0.0, 2.6), k * 70.0)
	# Bed frame, a chair and what fell off the walls, all one colour now.
	batch.box(charred, Vector3(0.9, 0.12, 1.9), Transform3D(Basis(Vector3.BACK, 0.1), Vector3(16.3, 0.3, 23.8)))
	for at: Vector3 in [Vector3(15.9, 0.0, 22.95), Vector3(16.7, 0.0, 22.95), Vector3(15.9, 0.0, 24.7), Vector3(16.7, 0.0, 24.7)]:
		batch.rod(charred, 0.025, at, at + Vector3.UP * 0.7)
	var rng := RandomNumberGenerator.new()
	rng.seed = 226
	for k in 34:
		var at := Vector3(rng.randf_range(15.8, 21.0), 0.03, rng.randf_range(22.8, 26.0))
		batch.box(charred, Vector3(rng.randf_range(0.1, 0.7), rng.randf_range(0.03, 0.1), rng.randf_range(0.05, 0.2)), Transform3D(Basis.from_euler(Vector3(0.0, rng.randf() * TAU, rng.randf_range(-0.2, 0.2))), at), false)
	for k in 3:
		var foot := Vector3(18.6 + k * 0.9, 0.0, 22.75)
		batch.rod(charred, 0.05, foot, foot + Vector3(-0.6 + k * 0.3, 2.6, 0.1))
	GrimeKit.model(room, "metal_office_desk", Vector3(20.3, 0.0, 23.3), 184.0)
	q.mark(i, "kings_tax", Vector3(15.4, 1.6, 25.4), Vector2(2.6, 1.6), 90.0)
	q.mark(i, "leak", Vector3(18.4, 1.9, 22.4), Vector2(3.0, 2.2), 0.0)
	q.stash(i, "scorched desk", "The top's gone to charcoal, but the bottom drawer's steel. Whoever lived here kept something in it they never went back for.", {"imperial_kin": 11, "lockpick": 1, "scrap": 2}, Vector3(20.3, 0.0, 24.1)).is_theirs = false
	q.hook(i, "atmo_dust", Vector3(18.4, 1.6, 24.9), {"extents": q.world_extents(Vector3(2.8, 1.5, 2.3)), "strength": 1.2})
	q.glow_light(i, Vector3(18.4, 2.4, 25.4), Color(0.6, 0.7, 0.9), 0.6, 5.0, PracticalLight.Kind.FLUORESCENT)
