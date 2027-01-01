class_name EastRows
extends WarRows
## The east side of Floor 3 (WarRows), from the Kings' end to the Boyz':
##
##   3-21   blown out, and last held by the Kings
##   3-22   Odile Marsh's, who hasn't noticed
##   3-23   nobody's, in front of where the two sides meet
##   3-24   left in a hurry, and a hole from there into
##   3-25   blown out, and last held by the Boyz, with 3-26 behind it
##
## The tunnel starts behind the Kings' back hall, past the riser shaft up to
## Floor 4, the cistern and the shelter, jogs round 3-23, and comes out in the
## Boyz' bunks, by way of the meters and the store they keep the lights in.
##
## Local +X is north (the world's -Z), and +Z east.

const SIDE := 1
## For ThirdFloor.FACADE_OPENINGS.
const WAYS: Array = [Vector2(-14.6, -10.6), Vector2(-7.6, -5.6), Vector2(-0.6, 3.4), Vector2(6.4, 8.4), Vector2(12.4, 15.4)]
## The shaft up to Floor 4, its hatch shut for now: HATCH_TO is where it goes
## once it isn't.
const HATCH_TO := ""
const RISER_HEIGHT := 5.6
const HATCH := "The ladder's sound. The hatch at the top of it isn't shut so much as buried: something's been dragged across it from above, and it's still dripping. There's no shifting it from here."


func _init() -> void:
	transform = Megablock.side_frame(SIDE) * Transform3D(Basis.IDENTITY, Vector3(0.0, ThirdFloor.FLOOR_Y, 0.0))
	rng_seed = 4100
	areas = [
		["Flat3_21", "3-21", Rect2(-16.6, 21.4, 8.0, 7.0), HEIGHT],
		["Flat3_22", "3-22", Rect2(-8.6, 21.4, 6.0, 7.0), HEIGHT],
		["Flat3_23", "3-23", Rect2(-2.6, 21.4, 7.0, 7.0), HEIGHT],
		["Flat3_24", "3-24", Rect2(4.4, 21.4, 7.0, 7.0), HEIGHT],
		["Flat3_25", "3-25", Rect2(11.4, 21.4, 6.0, 7.0), HEIGHT],
		["Flat3_26", "3-26", Rect2(11.4, 28.4, 7.0, 6.0), HEIGHT],
		["RunKings", "service", Rect2(-34.6, 21.4, 2.0, 7.0), LOW],
		["RunSouth", "service", Rect2(-34.6, 28.4, 36.0, 2.0), LOW],
		["Jog", "service", Rect2(-0.6, 30.4, 2.0, 4.0), LOW],
		["RunNorth", "service", Rect2(-0.6, 34.4, 28.0, 2.0), LOW],
		["RunBoyz", "service", Rect2(25.4, 16.4, 2.0, 18.0), LOW],
		["Riser", "riser", Rect2(-33.6, 30.4, 4.0, 4.0), RISER_HEIGHT],
		["Cistern", "cistern", Rect2(-26.6, 30.4, 9.0, 7.0), HEIGHT],
		["Shelter", "shelter", Rect2(-14.6, 30.4, 8.0, 6.0), HEIGHT],
		["Meters", "meters", Rect2(4.4, 28.4, 6.0, 6.0), HEIGHT],
		["LampStore", "lamps", Rect2(9.4, 36.4, 8.0, 6.0), HEIGHT],
	]
	doors = [
		[across_z(-34.6, -32.6, 21.4), "open"],  # KingsFront has the wall
		[across_z(25.4, 27.4, 16.4), "open"],  # BoyzFront has the wall
		[across_x(-2.6, 24.4, 26.4), "gate"],
		[across_x(11.4, 23.4, 25.4), "gate"],
		[across_z(-11.6, -9.6, 28.4), "door"],
		[across_z(-1.6, 0.4, 28.4), "gate"],
		[across_z(5.4, 7.4, 28.4), "door"],
		[across_z(13.4, 15.4, 28.4), "gate"],
		[across_z(-32.6, -30.6, 30.4), "door"],
		[across_z(-23.6, -21.6, 30.4), "door"],
		[across_z(-11.6, -9.6, 30.4), "door"],
		[across_z(6.4, 8.4, 34.4), "door"],
		[across_z(15.4, 17.4, 34.4), "door"],
		[across_z(12.4, 14.4, 36.4), "door"],
	]
	for k in WAYS.size():
		doors.append([across_z(WAYS[k].x, WAYS[k].y, 21.4), "open" if WAYS[k].y - WAYS[k].x > 2.2 else "gate"])
	holes = [[-2.6, 25.4, 2.0, true], [11.4, 24.4, 2.0, true], [-0.6, 28.4, 2.0, false], [14.4, 28.4, 2.0, false]]
	swept = ["Flat3_22", "Shelter"]
	lamps = [
		["Flat3_21", -10.2, 26.4, RED, 1.3, PracticalLight.Kind.FLUORESCENT],
		["Flat3_23", 2.6, 25.6, TUBE, 1.3, PracticalLight.Kind.FLUORESCENT],
		["Flat3_25", 14.4, 25.8, GREEN, 1.3, PracticalLight.Kind.FLUORESCENT],
		["Flat3_26", 15.0, 31.6, SODIUM, 1.0, PracticalLight.Kind.STEADY],
		["RunKings", -33.6, 24.4, SODIUM, 1.0, PracticalLight.Kind.FLUORESCENT],
		["RunSouth", -27.4, 29.4, GREEN, 1.0, PracticalLight.Kind.STEADY],
		["RunSouth", -16.4, 29.4, RED, 1.0, PracticalLight.Kind.STEADY],
		["RunSouth", -5.4, 29.4, SODIUM, 1.0, PracticalLight.Kind.FLUORESCENT],
		["Jog", 0.4, 33.0, TUBE, 0.9, PracticalLight.Kind.FLUORESCENT],
		["RunNorth", 9.4, 35.4, GREEN, 1.0, PracticalLight.Kind.STEADY],
		["RunNorth", 21.4, 35.4, SODIUM, 1.0, PracticalLight.Kind.FLUORESCENT],
		["RunBoyz", 26.4, 28.4, GREEN, 1.0, PracticalLight.Kind.FLUORESCENT],
		["RunBoyz", 26.4, 19.4, SODIUM, 1.0, PracticalLight.Kind.STEADY],
		["Cistern", -22.1, 34.4, GREEN, 1.1, PracticalLight.Kind.STEADY],
		["Meters", 7.4, 31.4, TUBE, 1.0, PracticalLight.Kind.FLUORESCENT],
	]
	damage = [
		["Flat3_21", 14, 2, 3], ["Flat3_22", 2, 0, 0], ["Flat3_23", 18, 3, 4], ["Flat3_24", 6, 1, 1], ["Flat3_25", 14, 2, 2], ["Flat3_26", 4, 1, 1],
		["RunSouth", 3, 0, 1], ["RunNorth", 3, 1, 1], ["RunBoyz", 4, 0, 1],
	]


func _dress() -> void:
	_kings_hole(index_of("Flat3_21"))
	_odile(index_of("Flat3_22"))
	_middle(index_of("Flat3_23"))
	_left_it(index_of("Flat3_24"))
	_boyz_hole(index_of("Flat3_25"))
	_back_room(index_of("Flat3_26"))
	_riser(index_of("Riser"))
	_cistern(index_of("Cistern"))
	_shelter(index_of("Shelter"))
	_meters(index_of("Meters"))
	_lamp_store(index_of("LampStore"))
	_tunnels()


## x -16.6 .. -8.6, z 21.4 .. 28.4; the front open from -14.6 to -10.6.
func _kings_hole(i: int) -> void:
	var room := room_root(i)
	_gutted(i, -12.6, [Vector2(2.2, 4.8)], [Color(0.44, 0.36, 0.3), Color(0.34, 0.4, 0.42)], 4121)
	BrutalistKit.sandbags(batch_at(i, Vector3(-14.0, 0.0, 23.0)), Vector3(-16.0, 0.0, 23.0), Vector3(-13.4, 0.0, 23.0), 5)
	GrimeKit.model(room, "sofa_02", Vector3(-15.6, 0.0, 26.6), 90.0)
	GrimeKit.model(room, "metal_stool_01", Vector3(-14.4, 0.0, 24.2), 0.0)
	_upended(i, Vector3(-9.8, 0.0, 23.4), 8.0)
	painted(i, "kings_three", Vector3(-16.6, 1.8, 25.0), 2.2, 90.0)
	WarDamage.fire(room, Vector3(-9.4, 0.0, 27.4), 0.3)
	MegablockKit.crate(room, Vector3(-15.9, 0.0, 24.4), 6.0, "military")
	_box(i, "left ammo box", "A crown scratched in the lid and a line under it, and under the line, LAST ONE OUT TAKES THIS. Nobody did.", {"pistol_rounds": 9, "shotgun_shells": 3}, Vector3(-15.9, 0.0, 24.4))


## x -8.6 .. -2.6, z 21.4 .. 28.4; door -7.6 .. -5.6, and the new hole.
func _odile(i: int) -> void:
	var room := room_root(i)
	FurnitureKit.pendant_lamp(room, Vector3(-5.6, HEIGHT, 25.0), 0.3, WARM, 1.4, 6.5)
	_number(i, "3-22", Vector3(-4.6, 1.8, 21.4), 0.0)
	FurnitureKit.rug(room, Vector3(-5.8, 0.02, 25.0), Vector2(2.6, 1.9), 6.0, Color(0.2, 0.26, 0.34), Color(0.66, 0.56, 0.36))
	FurnitureKit.bunk(room, Vector3(-7.9, 0.0, 27.1), 0.0, Color(0.42, 0.3, 0.36))
	FurnitureKit.round_table(room, Vector3(-5.8, 0.0, 25.0), Color(0.42, 0.3, 0.2), 0.5)
	GrimeKit.model(room, "folding_wooden_stool", Vector3(-6.7, 0.0, 25.2), 80.0)
	GrimeKit.model(room, "pot_enamel_01", Vector3(-5.7, 0.76, 25.1), 20.0, 1.0, false)
	GrimeKit.model(room, "painted_wooden_cabinet", Vector3(-5.0, 0.0, 28.0), 180.0)
	GrimeKit.model(room, "wooden_bookshelf_worn", Vector3(-8.2, 0.0, 24.4), 90.0)
	GrimeKit.model(room, "potted_plant_04", Vector3(-3.1, 0.0, 22.2), 0.0)
	GrimeKit.model(room, "hanging_picture_frame_01", Vector3(-6.6, 1.7, 28.22), 180.0, 1.0, false)
	FurnitureKit.curtain(room, Vector3(-3.0, 2.35, 24.5), Vector3(-3.0, 2.35, 25.2), 2.2, Color(0.46, 0.3, 0.26))
	# What came out of the wall, in a heap, with a broom on it.
	var heap := batch_at(i, Vector3(-3.4, 0.0, 27.4))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4122
	WarDamage.rubble(heap, Rect2(-3.6, 27.0, 0.7, 0.9), 26, rng)
	heap.rod(Scenery.wood(Color(0.5, 0.38, 0.24)), 0.014, Vector3(-3.3, 0.1, 27.0), Vector3(-2.82, 1.45, 27.1), true)
	_box(i, "biscuit tin", "Buttons, string, a ration book and a letter to the committee about the noise. It's dated last year.", {"imperial_kin": 8, "ration_bar": 1}, Vector3(-4.9, 0.0, 27.5))


## x -2.6 .. 4.4, z 21.4 .. 28.4; the front open from -0.6 to 3.4.
func _middle(i: int) -> void:
	var room := room_root(i)
	_gutted(i, 1.4, [Vector2(4.6, 6.5)], [Color(0.5, 0.42, 0.34), Color(0.3, 0.38, 0.36)], 4123)
	_upended(i, Vector3(-1.2, 0.0, 23.2), -6.0)
	FurnitureKit.plate_barricade(room, Vector3(3.1, 0.0, 23.3), 180.0, 1.9, 1.3, 4123)
	WarDamage.fire(room, Vector3(3.6, 0.0, 27.4), 0.45)
	# The bath's come through from next door, or from upstairs.
	batch_at(i, Vector3(-1.9, 0.0, 26.9)).bevel_box(FurnitureKit.paint(Color(0.62, 0.62, 0.55)), Vector3(0.7, 0.6, 1.6), Transform3D(Basis.from_euler(Vector3(0.0, 0.3, 0.35)), Vector3(-1.95, 0.36, 22.6)), 0.06)
	painted(i, "war_duck", Vector3(4.4, 1.9, 24.6), 1.5, -90.0)
	_box(i, "dropped satchel", "Somebody ran this far with it.", {"imperial_kin": 15, "bandage_roll": 1, "pistol_rounds": 4}, Vector3(3.5, 0.0, 25.4))
	GrimeKit.model(room, "vintage_suitcase", Vector3(3.5, 0.0, 25.4), 60.0)


## x 4.4 .. 11.4, z 21.4 .. 28.4; door 6.4 .. 8.4. Dinner's still out.
func _left_it(i: int) -> void:
	var room := room_root(i)
	FurnitureKit.pendant_lamp(room, Vector3(8.0, HEIGHT, 25.4), 0.4, Color(1.0, 0.7, 0.42), 1.0, 6.0, PracticalLight.Kind.FLUORESCENT)
	_number(i, "3-24", Vector3(5.6, 1.8, 21.4), 0.0)
	FurnitureKit.rug(room, Vector3(7.8, 0.02, 25.4), Vector2(2.8, 2.0), -7.0)
	FurnitureKit.steel_table(room, Vector3(8.0, 0.0, 25.4), 8.0, Vector2(1.5, 0.8), Color(0.44, 0.32, 0.22))
	GrimeKit.model(room, "pot_enamel_01", Vector3(8.2, 0.78, 25.4), 0.0, 1.0, false)
	GrimeKit.model(room, "russian_food_cans_01", Vector3(7.7, 0.78, 25.3), 30.0, 1.0, false)
	GrimeKit.model(room, "SchoolChair_01", Vector3(7.5, 0.0, 26.3), 170.0)
	GrimeKit.model(room, "SchoolChair_01", Vector3(9.3, 0.0, 25.0), 250.0)
	FurnitureKit.bunk(room, Vector3(5.2, 0.0, 26.0), 0.0, Color(0.3, 0.36, 0.3), true)
	GrimeKit.model(room, "Television_01", Vector3(10.7, 0.0, 27.6), 215.0)
	GrimeKit.model(room, "vintage_wooden_drawer_01", Vector3(9.4, 0.0, 28.0), 180.0)
	GrimeKit.model(room, "hanging_picture_frame_01", Vector3(4.58, 1.7, 23.4), 90.0, 1.0, false)
	painted(i, "boyz_mark", Vector3(10.2, 1.7, 21.4), 1.4, 0.0)
	_box(i, "chest of drawers", "Every drawer's been pulled but the bottom one, which sticks. You have to know to lift it.", {"imperial_kin": 19, "batteries": 1, "canned_food": 1}, Vector3(9.4, 0.0, 27.7))


## x 11.4 .. 17.4, z 21.4 .. 28.4; the front open from 12.4 to 15.4.
func _boyz_hole(i: int) -> void:
	var room := room_root(i)
	_gutted(i, 14.9, [Vector2(2.5, 4.8)], [Color(0.32, 0.4, 0.36), Color(0.46, 0.4, 0.3)], 4125)
	BrutalistKit.sandbags(batch_at(i, Vector3(16.2, 0.0, 23.0)), Vector3(15.3, 0.0, 23.0), Vector3(17.0, 0.0, 23.0), 5)
	painted(i, "boyz_tag", Vector3(17.4, 1.8, 25.4), 2.2, -90.0)
	GrimeKit.model(room, "propane_tank", Vector3(16.8, 0.0, 27.9), 0.0)
	GrimeKit.model(room, "old_tyre", Vector3(12.1, 0.0, 27.7), 0.0)
	GrimeKit.model(room, "metal_stool_02", Vector3(16.3, 0.0, 24.2), 30.0)
	_box(i, "toolbag", "Spanners in order of size, and a gun in order of size between two of them.", {"scrap": 3, "pipe_pistol": 1}, Vector3(16.8, 0.0, 26.8))
	MegablockKit.crate(room, Vector3(16.8, 0.0, 26.8), 10.0, "plastic")


## x 11.4 .. 18.4, z 28.4 .. 34.4. Through the hole from 3-25.
func _back_room(i: int) -> void:
	var room := room_root(i)
	FurnitureKit.bunk(room, Vector3(12.3, 0.0, 33.0), 0.0, BoyzFront.BLANKETS[1])
	FurnitureKit.bunk(room, Vector3(17.6, 0.0, 30.2), 0.0, BoyzFront.BLANKETS[3], true)
	GrimeKit.burn_barrel(room, Vector3(14.4, 0.0, 32.4))
	GrimeKit.model(room, "old_tyre", Vector3(13.2, 0.0, 31.2), 0.0)
	GrimeKit.model(room, "old_tyre", Vector3(15.8, 0.0, 31.6), 20.0)
	GrimeKit.model(room, "trashbag", Vector3(12.0, 0.0, 29.1), 60.0)
	painted(i, "boyz_running", Vector3(18.4, 1.9, 32.6), 2.4, -90.0)
	_box(i, "footlocker", "It says HANDS OFF and then, lower down and smaller, PLEASE.", {"imperial_kin": 14, "shiv": 1, "kaff_can": 1}, Vector3(12.3, 0.0, 31.4))
	MegablockKit.crate(room, Vector3(12.3, 0.0, 31.4), -5.0, "military")


## x -33.6 .. -29.6, z 30.4 .. 34.4, and up past Floor 4's floor: a second way
## there, once there's somewhere to go.
func _riser(i: int) -> void:
	var room := room_root(i)
	var iron := FurnitureKit.black_iron()
	var rust := GrimeMaterials.rusted_metal(Color(0.5, 0.44, 0.4))
	var foot := Vector3(-31.6, 0.0, 34.1)
	var batch := batch_at(i, foot)
	for s: float in [-0.24, 0.24]:
		batch.rod(rust, 0.028, foot + Vector3(s, 0.0, 0.0), foot + Vector3(s, RISER_HEIGHT, 0.0))
		for y: float in [0.8, 2.6, 4.4]:
			batch.rod(rust, 0.018, foot + Vector3(s, y, 0.0), foot + Vector3(s, y, 0.16))
	for k in 18:
		batch.rod(iron, 0.016, foot + Vector3(-0.24, 0.3 + k * 0.29, 0.0), foot + Vector3(0.24, 0.3 + k * 0.29, 0.0))
	# A cage round it from head height.
	for k in 7:
		var y := 2.3 + k * 0.5
		for n in 6:
			var a := PI + PI * n / 6.0
			var b := PI + PI * (n + 1) / 6.0
			batch.rod(rust, 0.012, foot + Vector3(cos(a) * 0.4, y, sin(a) * 0.62), foot + Vector3(cos(b) * 0.4, y, sin(b) * 0.62))
	for n in 5:
		var a := PI + PI * (n + 1) / 6.0
		batch.rod(rust, 0.01, foot + Vector3(cos(a) * 0.4, 2.3, sin(a) * 0.62), foot + Vector3(cos(a) * 0.4, 5.3, sin(a) * 0.62))
	batch.bevel_box(rust, Vector3(1.2, 0.08, 1.2), _at(Vector3(-31.6, RISER_HEIGHT - 0.05, 33.6)), 0.02, false)
	batch.box_at(MegablockKit.hazard_stripes(), Vector3(1.4, 0.03, 0.12), Vector3(-31.6, RISER_HEIGHT - 0.04, 32.9), false)
	batch.cylinder(iron, 0.14, 0.05, Transform3D(Basis.IDENTITY, Vector3(-31.6, RISER_HEIGHT - 0.14, 33.5)), true, false, 12)
	# The mains, going up.
	for entry: Array in [[-33.1, 33.9, 0.2], [-32.6, 34.0, 0.11], [-30.1, 33.9, 0.24], [-30.0, 33.2, 0.1]]:
		batch.rod(rust, entry[2], Vector3(entry[0], 0.0, entry[1]), Vector3(entry[0], RISER_HEIGHT, entry[1]))
		batch.cylinder(rust, float(entry[2]) + 0.05, 0.06, _at(Vector3(entry[0], 1.6, entry[1])), true, false, 12)
	batch.add_solid(Vector3(0.8, 3.0, 0.7), _at(Vector3(-32.95, 1.5, 33.9)))
	batch.add_solid(Vector3(0.7, 3.0, 1.1), _at(Vector3(-30.05, 1.5, 33.6)))
	UnclaimedKit.words(room, "RISER 4  ^", Vector3(-29.78, 2.0, 31.9), -90.0, 0.26, SealedLifts.YELLOW, UnclaimedKit.STENCIL)
	mark(i, "leak", Vector3(-33.6, 2.0, 32.0), Vector2(1.5, 2.2), 90.0)
	MegablockKit.decal(room, "puddle", Vector3(-31.4, 0.05, 32.8), Vector3(2.0, 0.0, 1.7), 20.0)
	glow_light(i, Vector3(-31.6, 2.6, 31.6), SODIUM, 1.1, 5.0)
	GrimeKit.cage_lamp(room, Vector3(-31.9, RISER_HEIGHT - 0.05, 31.6), SODIUM)
	glow_light(i, Vector3(-31.6, 5.0, 32.4), RED, 1.3, 4.5)
	hook(i, "atmo_drip", Vector3(-31.4, 5.2, 32.8))
	var hatch := AreaDoor.new()
	hatch.name = "Hatch"
	hatch.label = "Climb to Floor 4"
	hatch.target = HATCH_TO
	hatch.locked_message = HATCH if HATCH_TO == "" else ""
	hatch.position = Vector3(-31.6, 0.0, 33.4)
	hatch.size = Vector3(1.3, 2.2, 1.3)
	add_child(hatch)


## At the foot of the ladder, facing the door out.
func riser_foot() -> Transform3D:
	return global_transform * Transform3D(Basis.IDENTITY, Vector3(-31.6, 0.1, 32.6))


## x -26.6 .. -17.6, z 30.4 .. 37.4. The floor's water, what there is.
func _cistern(i: int) -> void:
	var room := room_root(i)
	var rust := GrimeMaterials.rusted_metal(Color(0.5, 0.44, 0.4))
	var at := Vector3(-23.6, 0.0, 35.2)
	var batch := batch_at(i, at)
	batch.cylinder(rust, 1.5, 2.5, _at(at + Vector3.UP * 1.25), true, true, 28)
	for y: float in [0.12, 0.9, 1.7, 2.45]:
		batch.cylinder(FurnitureKit.black_iron(), 1.54, 0.07, _at(at + Vector3.UP * y), true, false, 28)
	batch.rod(rust, 0.14, at + Vector3.UP * 2.4, at + Vector3.UP * HEIGHT)
	batch.rod(rust, 0.1, at + Vector3(1.4, 0.5, -0.4), Vector3(-18.0, 0.5, 34.8), true)
	# Plugged where it's been shot, one rag to a hole.
	for k in 5:
		var out := Vector3.BACK.rotated(Vector3.UP, PI + 0.5 - 0.27 * k)
		var hole := at + out * 1.5 + Vector3.UP * (0.8 + 0.23 * ((k * 3) % 5))
		batch.cylinder(FurnitureKit.cloth([Color(0.5, 0.1, 0.08), Color(0.6, 0.55, 0.45)][k % 2]), 0.035, 0.1, Transform3D(Basis(Quaternion(Vector3.UP, out)), hole), true, false, 8)
	for k in 4:
		GrimeKit.model(room, ["wooden_bucket_01", "plastic_jerrycan", "wooden_bucket_02", "plastic_jerrycan"][k], Vector3(-21.4 + k * 0.75, 0.0, 36.7), k * 40.0)
	GrimeKit.model(room, "tool_cart", Vector3(-18.3, 0.0, 31.4), -90.0)
	MegablockKit.decal(room, "puddle", at + Vector3(0.4, 0.05, -2.0), Vector3(3.2, 0.0, 2.2), 15.0)
	mark(i, "water_mould", Vector3(-26.6, 1.4, 33.0), Vector2(2.6, 2.0), 90.0)
	_box(i, "water shelf", "Bottles, filled and dated. The dates are in three different hands and they've all kept to the same rota.", {"water": 2}, Vector3(-18.4, 0.0, 35.9))
	MegablockKit.crate(room, Vector3(-18.4, 0.0, 35.9), 3.0, "plastic")
	hook(i, "atmo_drip", at + Vector3(0.6, 2.8, -1.9))
	hook(i, "atmo_hum", at + Vector3.UP, {"strength": 0.5})


## x -14.6 .. -6.6, z 30.4 .. 36.4. Whoever's flats those were (WarCrew).
func _shelter(i: int) -> void:
	var room := room_root(i)
	for k in 3:
		KingsBarrack.mattress(batch_at(i, Vector3(-13.6 + k * 1.5, 0.0, 35.2)), Transform3D(Basis.IDENTITY, Vector3(-9.9 + k * 1.15, 0.0, 35.3)), [Color(0.3, 0.34, 0.3), Color(0.4, 0.2, 0.18), Color(0.28, 0.28, 0.36)][k])
	FurnitureKit.round_table(room, Vector3(-11.0, 0.0, 33.6), Color(0.4, 0.3, 0.2), 0.42)
	GrimeKit.model(room, "wooden_lantern_01", Vector3(-11.0, 0.76, 33.6), 0.0, 1.0, false)
	glow_light(i, Vector3(-11.0, 1.5, 33.5), WARM, 1.6, 6.5, PracticalLight.Kind.FIRE)
	GrimeKit.model(room, "folding_wooden_stool", Vector3(-12.15, 0.0, 34.0), 100.0)
	GrimeKit.model(room, "steel_frame_shelves_01", Vector3(-14.1, 0.0, 32.6), 90.0)
	# The mattresses are behind the curtain. This is what they've got.
	for k in 3:
		GrimeKit.model(room, "russian_food_cans_01", Vector3(-13.5, 0.0, 31.3 + k * 0.35), k * 50.0, 1.0, false)
	GrimeKit.model(room, "plastic_jerrycan", Vector3(-14.1, 0.0, 33.6), 80.0)
	GrimeKit.model(room, "SchoolChair_01", Vector3(-9.9, 0.0, 33.5), -100.0)
	FurnitureKit.rug(room, Vector3(-11.0, 0.02, 33.4), Vector2(2.6, 1.8), -5.0, Color(0.24, 0.3, 0.3), Color(0.56, 0.5, 0.36))
	for k in 3:
		GrimeKit.model(room, "vintage_suitcase", Vector3(-7.3, 0.3 * k, 31.6), 8.0 * k - 6.0, 1.0, k == 0)
	FurnitureKit.curtain(room, Vector3(-10.6, 2.3, 34.2), Vector3(-6.9, 2.3, 34.2), 1.9, Color(0.38, 0.36, 0.3))
	GrimeKit.model(room, "wicker_basket_01", Vector3(-13.8, 0.0, 35.7), 0.0)
	mark(i, "den_tally", Vector3(-13.0, 1.4, 36.4), Vector2(1.9, 0.62), 180.0)
	_box(i, "communal shelf", "Tins with names on. Somebody called GREV has eaten somebody called ANNIE's, and there's a note about it.", {"canned_food": 1, "rice_ball": 1}, Vector3(-13.9, 0.0, 32.6))


## x 4.4 .. 10.4, z 28.4 .. 34.4. What everybody owes.
func _meters(i: int) -> void:
	var room := room_root(i)
	var steel := MegablockKit.metal_panel(Color(0.34, 0.37, 0.35))
	for k in 12:
		var at := Vector3(4.66, 1.0 + 0.75 * (k % 2), 29.4 + 0.72 * (k / 2))
		var batch := batch_at(i, at)
		batch.bevel_box(steel, Vector3(0.2, 0.6, 0.5), _at(at), 0.012, false)
		batch.box_at(MegablockKit.flat(Color(0.75, 0.72, 0.6), 0.5), Vector3(0.012, 0.16, 0.3), at + Vector3(0.105, 0.12, 0.0), false)
		batch.box_at(MegablockKit.glow(Color(1.0, 0.2, 0.1) if k % 5 else Color(0.3, 1.0, 0.4), 2.4 if k % 3 else 0.1), Vector3(0.012, 0.03, 0.03), at + Vector3(0.106, -0.14, 0.14), false)
		batch.rod(FurnitureKit.black_iron(), 0.018, at + Vector3(-0.04, 0.3, 0.1), Vector3(at.x - 0.04, HEIGHT, at.z + 0.1))
	GrimeKit.model(room, "metal_office_desk", Vector3(9.7, 0.0, 32.2), -90.0)
	GrimeKit.model(room, "drawer_cabinet", Vector3(9.9, 0.0, 29.1), -90.0)
	GrimeKit.model(room, "metal_stool_02", Vector3(8.7, 0.0, 32.0), 0.0)
	mark(i, "stencil_warning", Vector3(10.4, 1.8, 30.6), Vector2(1.1, 0.8), -90.0)
	_box(i, "coin box", "The meters took coin. Somebody's had most of it and then, going by the screwdriver, had a shock.", {"imperial_kin": 24, "fuse_pack": 1}, Vector3(9.5, 0.0, 29.3), 1)
	hook(i, "atmo_hum", Vector3(5.0, 1.4, 31.4), {"strength": 0.8})


## x 9.4 .. 17.4, z 36.4 .. 42.4. Every bulb off the east side, in rows, and
## the Boyz' word that they'll put them back.
func _lamp_store(i: int) -> void:
	var room := room_root(i)
	var tones: Array[Color] = [Color(1.0, 0.72, 0.4), Color(0.6, 1.0, 0.8), Color(1.0, 0.4, 0.25), Color(0.85, 0.9, 1.0)]
	for row in 3:
		var z := 38.3 + row * 1.5
		var plank := Scenery.wood(Color(0.34, 0.25, 0.17))
		for y: float in [0.5, 1.15]:
			batch_at(i, Vector3(11.0, 0.0, z)).box_at(plank, Vector3(3.0, 0.05, 0.4), Vector3(11.3, y, z), false)
			for k in 9:
				var at := Vector3(10.0 + k * 0.32, y + 0.1, z + 0.05 * ((k * 3) % 3 - 1))
				var lit := (k * 7 + row * 5 + int(y * 10.0)) % 4 == 0
				batch_at(i, at).cylinder(MegablockKit.glow(tones[(k + row) % 4], 2.2 if lit else 0.12), 0.05, 0.12, _at(at), true, false, 10)
		for x: float in [9.85, 12.75]:
			batch_at(i, Vector3(11.0, 0.0, z)).box_at(plank, Vector3(0.06, 1.3, 0.4), Vector3(x, 0.65, z), false)
		batch_at(i, Vector3(11.0, 0.0, z)).add_solid(Vector3(3.0, 1.3, 0.42), _at(Vector3(11.3, 0.65, z)))
	glow_light(i, Vector3(11.4, 1.7, 39.0), Color(1.0, 0.75, 0.5), 1.2, 5.0)
	glow_light(i, Vector3(14.9, 2.2, 40.6), Color(0.6, 1.0, 0.8), 0.9, 5.0, PracticalLight.Kind.FLUORESCENT)
	for k in 4:
		MegablockKit.crate(room, Vector3(16.6, 0.62 * (k / 3), 38.0 + (k % 3) * 1.2), k * 8.0, "cardboard")
	painted(i, "boyz_danger", Vector3(14.9, 1.9, 42.4), 2.2, 180.0)
	_box(i, "fuse drawer", "Sorted by amps. The Boyz steal like people who mean to put it back.", {"fuse_pack": 1, "copper_coil": 2, "circuit_board": 1}, Vector3(16.4, 0.0, 41.6), 1)
	MegablockKit.crate(room, Vector3(16.4, 0.0, 41.6), 0.0, "military")


func _tunnels() -> void:
	_way_sign("RunKings", "SERVICE EAST  >", Vector3(-34.6, 1.9, 24.6), 90.0)
	_way_sign("RunSouth", "RISER 4", Vector3(-29.2, 1.9, 30.4), 180.0)
	_way_sign("RunSouth", "CISTERN", Vector3(-24.6, 1.9, 30.4), 180.0)
	_way_sign("RunNorth", "METERS", Vector3(5.2, 1.7, 34.4), 0.0)
	_way_sign("RunBoyz", "<  SERVICE EAST", Vector3(25.4, 1.9, 22.4), 90.0)
	var south := index_of("RunSouth")
	GrimeKit.model(room_root(south), "trashbag", Vector3(-17.0, 0.0, 30.0), 10.0)
	GrimeKit.model(room_root(south), "street_rat", Vector3(-19.4, 0.0, 29.1), 250.0, 1.0, false)
	GrimeKit.model(room_root(south), "plastic_jerrycan", Vector3(-7.6, 0.0, 30.05), 20.0)
	mark(south, "leak", Vector3(-6.0, 1.7, 30.4), Vector2(1.4, 1.7), 180.0)
	painted(south, "kings_keep_out", Vector3(-28.0, 1.5, 28.4), 1.5, 0.0)
	var north := index_of("RunNorth")
	GrimeKit.model(room_root(north), "trashbag", Vector3(19.4, 0.0, 36.1), 180.0)
	painted(north, "boyz_scrap", Vector3(21.4, 1.6, 36.4), 1.8, 180.0)
	GrimeKit.model(room_root(index_of("Flat3_26")), "barrel_03", Vector3(17.9, 0.0, 33.9), 0.0)
	# The Boyz know about this end.
	BrutalistKit.sandbags(batch_at(index_of("RunBoyz"), Vector3(25.9, 0.0, 24.0)), Vector3(25.7, 0.0, 24.0), Vector3(25.9, 0.0, 24.0), 4)
	painted(index_of("RunBoyz"), "boyz_mark", Vector3(27.4, 1.7, 21.0), 1.5, -90.0)
