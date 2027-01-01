class_name SouthDeck
extends RoomGrid
## The south of Floor 4 (FloorFour): the Rows, where the plant crew slept.
## They were asleep when the air stopped. The gallery's down in the middle
## here, so you go through: in past the first beds, along the corridor between
## the doors, and out past the last ones. Quietly.
##
## Beyond it, the school, and a lit room with Wick in it.
##
## In the world's own frame: +Z into the block.

const SIDE := 0
const HEIGHT := 3.0
const EAST_WAY := Vector2(10.4, 12.4)
const WEST_WAY := Vector2(-4.6, -2.6)
const SCHOOL_DOOR := Vector2(-12.6, -10.6)
## Where the gallery above's come down across this one.
const FALL := Vector2(4.4, 7.6)
const CRANK := Vector3(-2.3, 0.0, 36.9)
const FOREMAN := Vector3(1.9, 0.0, 35.2)
const WICK := Vector3(-13.4, 0.0, 34.6)
## Beds with somebody in them: [area, x, z, which way the head is (degrees)].
const BEDS: Array = [
	["Bed1", 13.4, 22.9, 0.0], ["Bed1", 16.9, 22.9, 0.0], ["Bed1", 17.15, 25.8, -90.0],
	["Bed2", 4.4, 22.9, 0.0], ["Bed2", 8.4, 22.9, 0.0],
	["Bed3", -1.6, 22.9, 0.0], ["Bed3", 2.4, 22.9, 0.0],
	["Dorm", 6.5, 37.2, 180.0], ["Dorm", 8.6, 37.2, 180.0], ["Dorm", 10.7, 37.2, 180.0], ["Dorm", 12.8, 37.2, 180.0], ["Dorm", 14.9, 37.2, 180.0], ["Dorm", 17.0, 37.2, 180.0],
	["Dorm", 17.15, 33.4, -90.0], ["Dorm", 6.65, 33.6, 90.0],
]
## Which of those get up again (NightWatch.RISEN). The rest won't.
const RISERS: Array[int] = [1, 4, 6, 10]
## Little chairs in the school, in rows of four.
const CHAIRS := Vector2i(4, 3)

## The beds somebody's going to get out of, and the same ones once they have
## (NightWatch).
var asleep: Node3D
var risen: Node3D
## The school's chairs, which aren't always facing the same way.
var chairs: Array[Node3D] = []


func _init() -> void:
	transform = Transform3D(Basis.IDENTITY, Vector3(0.0, FourthFloor.FLOOR_Y, 0.0))
	areas = [
		["Rows", "corridor", Rect2(-5.6, 27.4, 24.0, 3.0), HEIGHT],
		["Bed1", "4-21", Rect2(12.4, 21.4, 6.0, 6.0), HEIGHT],
		["EntryE", "ways", Rect2(9.4, 21.4, 3.0, 6.0), HEIGHT],
		["Bed2", "4-22", Rect2(3.4, 21.4, 6.0, 6.0), HEIGHT],
		["Bed3", "4-23", Rect2(-2.6, 21.4, 6.0, 6.0), HEIGHT],
		["EntryW", "wayw", Rect2(-5.6, 21.4, 3.0, 6.0), HEIGHT],
		["Dorm", "dorm", Rect2(5.4, 30.4, 13.0, 8.0), HEIGHT],
		["Foreman", "4-31", Rect2(-3.6, 30.4, 9.0, 8.0), HEIGHT],
		["School", "school", Rect2(-16.6, 21.4, 11.0, 9.0), HEIGHT],
		["Wick", "wick", Rect2(-16.6, 30.4, 8.0, 7.0), HEIGHT],
	]
	doors = [
		[across_z(EAST_WAY.x, EAST_WAY.y, 21.4), "gate"],
		[across_z(WEST_WAY.x, WEST_WAY.y, 21.4), "gate"],
		[across_z(SCHOOL_DOOR.x, SCHOOL_DOOR.y, 21.4), "gate"],
		[across_z(9.4, 12.4, 27.4), "gate"],
		[across_z(-5.6, -2.6, 27.4), "gate"],
		[across_z(14.4, 16.4, 27.4), "door"],
		[across_z(5.4, 7.4, 27.4), "door"],
		[across_z(-0.6, 1.4, 27.4), "door"],
		[across_z(10.4, 13.4, 30.4), "gate"],
		[across_z(0.4, 2.4, 30.4), "door"],
		[across_x(-5.6, 28.4, 30.4), "door"],
		[across_z(-14.6, -12.6, 30.4), "door"],
	]


func _ready() -> void:
	main_pipe = FloorGrime.iron(Color(0.44, 0.39, 0.36))
	lay_out()
	for i in areas.size():
		shell(i, GrimeMaterials.concrete_floor(RoomGrid.FLOOR_TINT))
	corridor(0)
	_rows()
	_beds()
	_foreman()
	_school()
	_wick()
	for i in areas.size():
		var r := rect(i).grow(-0.35)
		FloorGrime.strew(self, i, r, int(r.get_area() * 0.6), 4800 + i)
		PlantFittings.roof(self, i, 4820 + i)
	finish()


func _rows() -> void:
	painted(0, "night_rows", Vector3(4.4, 1.7, 27.4), 1.8, 0.0)
	painted(0, "night_hush", Vector3(16.9, 1.6, 30.4), 1.7, 180.0)
	painted(0, "night_dont_run", Vector3(7.6, 1.5, 30.4), 1.7, 180.0)
	painted(0, "night_4_31", Vector3(3.3, 1.75, 30.4), 0.85, 180.0)
	painted(0, "night_hands", Vector3(-2.0, 1.1, 30.4), 2.2, 180.0)
	painted(0, "night_scratches", Vector3(17.2, 1.1, 27.4), 1.2, 0.0)
	PlantLamp.hang(self, 0, Vector3(13.6, 2.9, 28.9), "light", 0.7, 7.0, false, Color(0.9, 0.35, 0.22), true)
	PlantLamp.hang(self, 0, Vector3(-1.0, 2.9, 28.9), "light", 0.6, 7.0, false, Color(0.9, 0.35, 0.22), true)
	# Things on the floor that'd make a noise: shoes, all by the doors, in pairs.
	var batch := batch_at(0, Vector3(6.0, 0.0, 29.0))
	for k in 9:
		for s: float in [-0.07, 0.07]:
			batch.bevel_box(FurnitureKit.vinyl(Color(0.07, 0.055, 0.05)), Vector3(0.1, 0.1, 0.27), Transform3D(Basis(Vector3.UP, 0.05 * s), Vector3(-1.4 + (k % 3) * 0.32 + (k / 3) * 6.9 + s, 0.05, 27.75)), 0.03, false)
	var way := index_of("EntryE")
	painted(way, "night_rows", Vector3(9.4, 1.7, 24.4), 1.7, 90.0)
	painted(index_of("EntryW"), "night_let_us", Vector3(-5.6, 1.6, 24.4), 1.9, 90.0)


## Eight rooms' worth of beds, all of them taken.
func _beds() -> void:
	asleep = Node3D.new()
	asleep.name = "Asleep"
	add_child(asleep)
	risen = Node3D.new()
	risen.name = "Risen"
	risen.visible = false
	add_child(risen)
	var still := Node3D.new()
	still.name = "Still"
	add_child(still)
	var batches: Dictionary[String, Array] = {}
	for k in BEDS.size():
		var bed: Array = BEDS[k]
		var area: String = bed[0]
		var i := index_of(area)
		var at := Vector3(bed[1], 0.0, bed[2])
		var tint: Color = BoyzFront.BLANKETS[k % 4].darkened(0.25)
		FurnitureKit.bunk(room_root(i), at, bed[3], tint)
		if not batches.has(area):
			batches[area] = [MeshBatch.new(), MeshBatch.new(), MeshBatch.new()]
		var on := Transform3D(Basis(Vector3.UP, deg_to_rad(float(bed[3]))), at + Vector3.UP * 0.5)
		PlantKit.sleeper(batches[area][0 if k in RISERS else 2], on, tint)
		if k not in RISERS:
			continue
		# Got up, and folded it back.
		var empty: MeshBatch = batches[area][1]
		for n in 3:
			empty.bevel_box(FurnitureKit.cloth(tint), Vector3(0.72 - n * 0.05, 0.05, 0.3), on * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.06 + n * 0.045, 0.72)), 0.02, false)
	for area: String in batches:
		(batches[area][0] as MeshBatch).build(asleep, area, false)
		(batches[area][1] as MeshBatch).build(risen, area, false)
		(batches[area][2] as MeshBatch).build(still, area, false)
	_by_the_beds()
	for area: String in ["Bed1", "Bed2", "Bed3", "Dorm"]:
		var i := index_of(area)
		var r := rect(i)
		hook(i, "atmo_dust", Vector3(r.get_center().x, 1.4, r.get_center().y), {"extents": world_extents(Vector3(r.size.x / 2.0, 1.4, r.size.y / 2.0)), "strength": 0.6})
	var dorm := index_of("Dorm")
	FurnitureKit.locker_bank(room_root(dorm), Vector3(15.6, 0.0, 30.95), 0.0, 4, Color(0.28, 0.34, 0.32), 50)
	painted(dorm, "night_awake", Vector3(5.4, 1.7, 35.8), 1.8, 90.0)
	painted(index_of("Bed2"), "night_ten_past", Vector3(3.4, 1.7, 26.2), 1.4, 90.0)
	painted(index_of("Bed3"), "night_tallies", Vector3(3.4, 1.6, 25.9), 1.8, -90.0)
	stash(dorm, "night locker", "Somebody's good shirt, ironed. In the pocket: a wage slip for a week that hasn't been paid, and a note. 'Woke up. Everyone's up. Nobody's talking. Going to ask Em.'", {"imperial_kin": 22, "batteries": 1, "plant_filter": 1}, Vector3(15.6, 0.0, 31.3)).is_theirs = false
	stash(index_of("Bed1"), "bedside tin", "Cough sweets, a ring on a string, and a photograph of a fan.", {"imperial_kin": 9, "water": 1}, Vector3(15.15, 0.0, 22.3)).is_theirs = false
	GrimeKit.model(room_root(index_of("Bed1")), "drawer_cabinet", Vector3(15.15, 0.0, 21.92), 0.0)
	stash(index_of("Bed3"), "pillowcase", "Stuffed with tins, all of them opened from the wrong end.", {"canned_food": 2}, Vector3(0.4, 0.0, 22.4)).is_theirs = false


## What they'd put down for the night, within reach. It's all still there.
func _by_the_beds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 512
	for k in BEDS.size():
		var bed: Array = BEDS[k]
		var i := index_of(bed[0])
		var turn := Basis(Vector3.UP, deg_to_rad(float(bed[3])))
		var at := Vector3(bed[1], 0.0, bed[2])
		var foot := at + turn * Vector3(0.68 if k != 2 else -0.68, 0.0, 0.35)
		PlantFittings.boots(batch_at(i, foot), Transform3D(turn * Basis(Vector3.UP, PI / 2.0 + rng.randf_range(-0.2, 0.2)), foot))
		if k in [3, 6, 8, 11, 13]:
			var by := at + turn * Vector3(0.78, 0.0, -0.72)
			if k == 6:
				by = at + turn * Vector3(-0.8, 0.0, -0.72)
			GrimeKit.model(room_root(i), "wooden_stool_01", by, k * 30.0)
			PlantFittings.mug(batch_at(i, by), Transform3D(Basis(Vector3.UP, k), by + Vector3.UP * 0.44))
	# A nail each, and a sheet on a wire, where somebody wanted a room.
	PlantFittings.coats(batch_at(index_of("Bed1"), Vector3(12.7, 0.0, 25.4)), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(12.55, 1.8, 25.6)), 1.5, 3, 513, 1.0)
	PlantFittings.coats(batch_at(index_of("Bed2"), Vector3(6.4, 0.0, 21.8)), Transform3D(Basis.IDENTITY, Vector3(6.4, 1.8, 21.63)), 1.6, 4, 514, 0.75)
	PlantFittings.coats(batch_at(index_of("Bed3"), Vector3(0.4, 0.0, 21.8)), Transform3D(Basis.IDENTITY, Vector3(0.4, 1.8, 21.63)), 1.6, 4, 515, 0.75)
	PlantFittings.radiator(batch_at(index_of("Bed2"), Vector3(9.0, 0.0, 26.0)), Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(9.25, 0.0, 25.6)), 9)
	PlantFittings.radiator(batch_at(index_of("Bed3"), Vector3(-2.3, 0.0, 26.0)), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-2.45, 0.0, 25.6)), 9)
	GrimeKit.model(room_root(index_of("Bed2")), "vintage_wooden_drawer_01", Vector3(8.7, 0.0, 27.0), 180.0, 0.55)
	GrimeKit.model(room_root(index_of("Bed3")), "wooden_crate_01", Vector3(2.7, 0.0, 26.95), 180.0)
	PlantFittings.screen(batch_at(index_of("Bed1"), Vector3(17.0, 0.0, 25.4)), Transform3D(Basis.IDENTITY, Vector3(17.2, 2.1, 25.0)), 1.9, 1.5, Color(0.25, 0.215, 0.15), 1)
	var dorm := index_of("Dorm")
	for k in 3:
		PlantFittings.screen(batch_at(dorm, Vector3(9.65 + k * 4.2, 0.0, 37.1)), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(9.65 + k * 3.15, 2.1, 37.1)), 1.9, 1.5, [Color(0.25, 0.215, 0.15), Color(0.14, 0.2, 0.2), Color(0.27, 0.14, 0.1)][k], k)
	PlantFittings.coats(batch_at(dorm, Vector3(8.0, 0.0, 30.8)), Transform3D(Basis.IDENTITY, Vector3(7.6, 1.8, 30.55)), 2.8, 7, 516)
	PlantFittings.form(batch_at(dorm, Vector3(8.0, 0.0, 30.8)), Transform3D(Basis.IDENTITY, Vector3(7.6, 0.0, 30.9)), 2.4)
	PlantFittings.radiator(batch_at(dorm, Vector3(18.0, 0.0, 35.4)), Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(18.25, 0.0, 35.2)), 13)
	PlantFittings.table(batch_at(dorm, Vector3(11.4, 0.0, 33.9)), Transform3D(Basis.IDENTITY, Vector3(13.6, 0.0, 33.7)), Vector2(1.9, 0.8))
	for s: float in [-1.0, 1.0]:
		PlantFittings.form(batch_at(dorm, Vector3(11.4, 0.0, 33.9)), Transform3D(Basis.IDENTITY, Vector3(13.6, 0.0, 33.7 + s * 0.66)), 1.7)
	PlantFittings.mug(batch_at(dorm, Vector3(13.6, 0.0, 33.7)), Transform3D(Basis.IDENTITY, Vector3(13.2, 0.78, 33.6)))
	PlantFittings.mug(batch_at(dorm, Vector3(13.6, 0.0, 33.7)), Transform3D(Basis(Vector3.UP, 2.0), Vector3(13.95, 0.78, 33.85)))


## 4-31, Emery Tallow's. The only room on the row with one bed.
func _foreman() -> void:
	var i := index_of("Foreman")
	var room := room_root(i)
	FurnitureKit.bunk(room, Vector3(4.3, 0.0, 36.8), 180.0, Color(0.24, 0.3, 0.4))
	FurnitureKit.rug(room, Vector3(1.6, 0.0, 34.4), Vector2(3.0, 2.0), 0.0, Color(0.26, 0.16, 0.24), Color(0.6, 0.5, 0.34))
	FurnitureKit.bench(room, FOREMAN + Vector3(0.0, 0.0, 0.1), 0.0, 1.4)
	GrimeKit.model(room, "metal_office_desk", Vector3(-2.9, 0.0, 33.2), 90.0)
	GrimeKit.model(room, "desk_lamp_arm_01", Vector3(-3.0, 0.88, 32.5), 120.0, 1.0, false)
	GrimeKit.model(room, "metal_stool_02", Vector3(-2.1, 0.0, 33.3), 20.0)
	GrimeKit.model(room, "binder_notebook", Vector3(-2.85, 0.79, 33.3), 80.0, 1.0, false)
	GrimeKit.model(room, "wooden_bookshelf_worn", Vector3(4.9, 0.0, 33.0), -90.0)
	for k in 5:
		PlantFittings.goods(batch_at(i, Vector3(4.9, 0.0, 33.0)), Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(4.9, [0.11, 0.39, 0.67, 0.96, 1.28][k], 33.0)), 1.15, 0.34, 0.2, 520 + k, 0.65)
	PlantFittings.board(batch_at(i, Vector3(-3.3, 0.0, 33.0)), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-3.45, 1.6, 33.1)), Vector2(1.7, 0.95), 521)
	PlantFittings.radiator(batch_at(i, Vector3(1.0, 0.0, 38.0)), Transform3D(Basis(Vector3.UP, PI), Vector3(0.6, 0.0, 38.25)), 12)
	var by_bed := batch_at(i, Vector3(3.0, 0.0, 36.0))
	PlantFittings.boots(by_bed, Transform3D(Basis(Vector3.UP, -1.4), Vector3(3.45, 0.0, 36.6)))
	GrimeKit.model(room, "drawer_cabinet", Vector3(2.55, 0.0, 37.95), 180.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 522
	for k in 3:
		PlantFittings.coat(by_bed, Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(5.25, 1.85, 34.2 + k * 0.5)), PlantFittings.COATS[k], rng)
	GrimeKit.model(room, "sofa_02", Vector3(-1.9, 0.0, 30.95), 0.0)
	GrimeKit.model(room, "hanging_picture_frame_01", Vector3(-1.4, 1.75, 30.56), 0.0, 1.0, false)
	PlantFittings.picture(batch_at(i, Vector3(-1.4, 0.0, 30.8)), Transform3D(Basis.IDENTITY, Vector3(-1.4, 1.75, 30.56)))
	GrimeKit.model(room, "wall_clock", Vector3(1.4, 2.1, 38.24), 180.0, 1.0, false)
	# The crank hangs on two nails over a bench of its own.
	GrimeKit.model(room, "painted_wooden_cabinet", Vector3(CRANK.x, 0.0, 37.85), 180.0)
	painted(i, "night_register", Vector3(-3.6, 1.7, 35.4), 1.7, 90.0)
	painted(i, "night_awake", Vector3(4.3, 1.7, 38.4), 1.1, 180.0)
	PlantLamp.hang(self, i, Vector3(1.0, 2.9, 34.2), "light", 0.7, 6.0, false, Color(1.0, 0.66, 0.4), true)
	stash(i, "foreman's desk", "The shift register, in a neat hand, up to the night the air stopped. Then the same hand, bigger. Then three strokes, one a night, pressed right through to the desk.", {"imperial_kin": 24, "data_slate": 1, "plant_filter": 1}, Vector3(-2.7, 0.0, 33.2), 1).is_theirs = false


## x -16.6 .. -5.6, z 21.4 .. 30.4. Twelve chairs and a blackboard.
func _school() -> void:
	var i := index_of("School")
	var room := room_root(i)
	for row in CHAIRS.y:
		for k in CHAIRS.x:
			var chair := Node3D.new()
			chair.name = "Chair%d%d" % [row, k]
			chair.position = Vector3(-14.4 + k * 1.5, 0.0, 24.0 + row * 1.5)
			chair.rotation_degrees.y = -90.0
			room.add_child(chair)
			GrimeKit.model(chair, "SchoolChair_01", Vector3.ZERO, 180.0, 0.9, false)
			chairs.append(chair)
	GrimeKit.model(room, "standing_chalkboard_01", Vector3(-15.8, 0.0, 25.6), 90.0)
	GrimeKit.model(room, "wooden_bookshelf_worn", Vector3(-7.4, 0.0, 21.95), 0.0)
	for k in 5:
		PlantFittings.goods(batch_at(i, Vector3(-7.4, 0.0, 22.0)), Transform3D(Basis.IDENTITY, Vector3(-7.4, [0.11, 0.39, 0.67, 0.96, 1.28][k], 21.95)), 1.15, 0.34, 0.2, 530 + k, 0.5)
	# The teacher's desk, up by the board, and a mat for the little ones.
	GrimeKit.model(room, "metal_office_desk", Vector3(-15.95, 0.0, 28.2), 90.0)
	GrimeKit.model(room, "metal_stool_02", Vector3(-15.2, 0.0, 28.9), 0.0)
	GrimeKit.model(room, "binder_notebook", Vector3(-15.9, 0.79, 28.0), 70.0, 1.0, false)
	GrimeKit.model(room, "ceramic_vase_01", Vector3(-16.1, 0.79, 28.9), 0.0, 0.7, false)
	FurnitureKit.rug(room, Vector3(-7.6, 0.0, 28.2), Vector2(2.6, 2.4), 3.0, Color(0.42, 0.3, 0.12), Color(0.18, 0.34, 0.3))
	GrimeKit.model(room, "wicker_basket_01", Vector3(-10.6, 0.0, 29.95), 20.0, 1.7)
	var far := batch_at(i, Vector3(-7.0, 0.0, 29.0))
	for k in 9:
		far.bevel_box(FurnitureKit.paint([Color(0.5, 0.16, 0.12), Color(0.16, 0.4, 0.34), Color(0.55, 0.44, 0.16)][k % 3]), Vector3.ONE * 0.11, Transform3D(Basis(Vector3.UP, k * 0.9), Vector3(-7.9 + 0.13 * (k % 4) + (0.05 if k > 5 else 0.0), 0.075 + (0.11 if k > 5 else 0.0), 28.3 + 0.14 * (k / 4))), 0.01, false)
	PlantFittings.coats(far, Transform3D(Basis(Vector3.UP, -PI / 2.0).scaled(Vector3.ONE * 0.7), Vector3(-5.75, 1.25, 26.4)), 2.6, 8, 536, 0.6)
	PlantFittings.radiator(batch_at(i, Vector3(-16.0, 0.0, 22.6)), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-16.45, 0.0, 22.8)), 12)
	painted(i, "night_drawings", Vector3(-8.9, 1.5, 30.4), 2.6, 180.0)
	painted(i, "night_register", Vector3(-16.6, 1.85, 28.3), 1.6, 90.0)
	painted(i, "night_hands", Vector3(-15.6, 1.1, 30.4), 1.7, 180.0)
	painted(i, "night_five", Vector3(-5.6, 1.6, 24.0), 1.5, -90.0)
	PlantLamp.hang(self, i, Vector3(-11.0, 2.9, 25.6), "light", 0.9, 8.0, false, Color(0.86, 0.95, 0.88), true)
	stash(i, "lost property", "Mittens, one shoe, and nineteen drawings of the same man. He's in a suit, he's got a snout and two round eyes, and he's never holding anybody's hand.", {"scrap": 1, "ration_bar": 2}, Vector3(-10.6, 0.0, 29.8)).is_theirs = false
	hook(i, "atmo_dust", Vector3(-11.0, 1.4, 25.8), {"extents": world_extents(Vector3(5.3, 1.4, 4.3)), "strength": 0.8})


## x -16.6 .. -8.6, z 30.4 .. 37.4: carpets on the walls, and the only light on
## this side that's always on. They can't hear you in here.
func _wick() -> void:
	var i := index_of("Wick")
	var room := room_root(i)
	for k in 5:
		FurnitureKit.curtain(room, Vector3(-16.38 + k * 1.52, 2.7, 37.16), Vector3(-15.02 + k * 1.52, 2.7, 37.16), 2.55, [Color(0.36, 0.14, 0.12), Color(0.2, 0.26, 0.3), Color(0.34, 0.28, 0.16)][k % 3])
	for side: float in [-16.36, -8.84]:
		for k in 4:
			FurnitureKit.curtain(room, Vector3(side, 2.7, 30.8 + k * 1.55), Vector3(side, 2.7, 32.2 + k * 1.55), 2.55, [Color(0.2, 0.26, 0.3), Color(0.36, 0.14, 0.12)][k % 2])
	FurnitureKit.rug(room, Vector3(-12.6, 0.0, 34.0), Vector2(5.6, 4.6), 3.0, Color(0.34, 0.12, 0.1), Color(0.6, 0.5, 0.3))
	FurnitureKit.rug(room, Vector3(-11.0, 0.01, 35.0), Vector2(3.0, 2.2), -12.0, Color(0.16, 0.22, 0.3), Color(0.5, 0.46, 0.36))
	KingsBarrack.mattress(batch_at(i, Vector3(-9.8, 0.0, 36.0)), Transform3D(Basis.IDENTITY, Vector3(-9.8, 0.0, 35.9)), Color(0.3, 0.2, 0.26))
	# The telescope: a length of boiler gauge glass and two lenses, at the hole
	# they look across the shaft through.
	var batch := batch_at(i, Vector3(-15.0, 0.0, 33.0))
	for a: float in [0.0, 2.1, 4.2]:
		batch.rod(FurnitureKit.black_iron(), 0.015, Vector3(-15.4, 1.15, 32.0), Vector3(-15.4 + cos(a) * 0.42, 0.0, 32.0 + sin(a) * 0.42))
	batch.rod(FurnitureKit.paint(Color(0.5, 0.36, 0.1)), 0.05, Vector3(-15.1, 1.05, 32.5), Vector3(-15.6, 1.3, 31.6), true)
	# Everything they need, and all of it standing on something soft.
	FurnitureKit.wall_shelf(room, Vector3(-9.02, 1.35, 31.7), -90.0, 1.5, true, 540)
	PlantFittings.table(batch_at(i, Vector3(-9.3, 0.0, 31.7)), Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(-9.25, 0.0, 31.7)), Vector2(1.6, 0.6), Color(0.5, 0.4, 0.32))
	GrimeKit.model(room, "Megaphone_01", Vector3(-9.3, 0.97, 31.3), 200.0, 1.0, false)
	GrimeKit.model(room, "pot_enamel_01", Vector3(-9.25, 0.78, 31.9), 40.0, 1.3, false)
	PlantFittings.boots(batch_at(i, Vector3(-10.8, 0.0, 36.4)), Transform3D(Basis(Vector3.UP, 0.4), Vector3(-10.7, 0.03, 36.5)))
	GrimeKit.model(room, "chinese_tea_table", Vector3(-12.2, 0.02, 35.9), 20.0)
	GrimeKit.model(room, "vintage_electric_kettle", Vector3(-12.2, 0.52, 35.9), 60.0, 1.0, false)
	GrimeKit.model(room, "small_wooden_table_01", Vector3(-15.4, 0.0, 35.8), 0.0)
	GrimeKit.model(room, "wooden_lantern_01", Vector3(-15.4, 0.69, 35.8), 0.0, 1.0, false)
	GrimeKit.model(room, "long_life_food", Vector3(-15.05, 0.53, 35.85), 30.0, 1.0, false)
	GrimeKit.model(room, "metal_stool_01", Vector3(-14.6, 0.0, 36.4), 0.0)
	painted(i, "night_hush", Vector3(-10.6, 1.6, 30.4), 1.8, 0.0)
	painted(i, "night_stand_still", Vector3(-15.6, 1.6, 30.4), 1.5, 0.0)
	FurnitureKit.pendant_lamp(room, Vector3(-12.6, HEIGHT, 34.0), 0.8, Color(1.0, 0.66, 0.34), 2.0, 7.5)
	stash(i, "biscuit tin", "HELP YOURSELF, in chalk. QUIETLY.", {"canned_food": 2, "water": 2, "bandage_roll": 2, "batteries": 1, "plant_filter": 2}, Vector3(-9.6, 0.0, 33.4)).is_theirs = false
	MegablockKit.crate(room, Vector3(-9.6, 0.0, 33.2), 4.0, "plastic")
