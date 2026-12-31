class_name SouthRows
extends RoomGrid
## The south side of Floor 2: what's left of the people who lived here before
## the Kings, in two rows of flats either side of the stair to Floor 3, and
## the maintenance corridors behind them. FloorTwo builds it in place, and
## SecondFloor cuts the two ways in through the south fronts.
##
##   east rows     2-31 to 2-35 off a hall east of the stair (SouthFlats)
##   west rows     2-36 and 2-37, by the south-west corner
##   maintenance   narrow, low and full of pipes: from the west rows round the
##                 back of the stair to the hall, out past the pump room, and
##                 up the back of the Court to a locked gate (KingsGate) on
##                 the alley, by the King's delivery door
##
## Built in the south side's frame, which is the world's: +X east, +Z out from
## the atrium. People and their boxes are SouthFolk's. Sabo's, the shop in the
## front between the way in and 2-31, is its own area (Sabos).

const SIDE := 0
const HEIGHT := KingsQuarter.HEIGHT
const LOW := 2.8
## The ways in, for SecondFloor.FACADE_OPENINGS.
const EAST_WAY := Vector2(4.4, 7.4)
const WEST_WAY := Vector2(-13.6, -10.6)
## The maintenance corridors' way out to the alley: in KingsQuarter's x, and
## where the gate hangs here.
const ALLEY_DOOR := Vector2(10.4, 12.4)
const ALLEY_GATE := Vector3(44.6, 0.0, -10.56)
const ALLEY_KEY := "service_gate"
const KEY_FLAG := "south_service_key"

const TUBE := KingsQuarter.TUBE
const SODIUM := KingsQuarter.SODIUM
const RED := KingsQuarter.RED
const GREEN := Color(0.5, 1.0, 0.65)
## [area, x, z, colour, kind].
const LAMPS: Array = [
	["EastWay", 5.9, 24.2, SODIUM, PracticalLight.Kind.STEADY],
	["SouthHall", 9.4, 28.9, TUBE, PracticalLight.Kind.FLUORESCENT],
	["SouthHall", 17.4, 28.9, SODIUM, PracticalLight.Kind.STEADY],
	["SouthHall", 25.4, 28.9, TUBE, PracticalLight.Kind.STEADY],
	["WestWay", -12.1, 23.6, TUBE, PracticalLight.Kind.FLUORESCENT],
	["WestWay", -12.1, 28.2, RED, PracticalLight.Kind.STEADY],
	["RunSouth", 1.4, 35.4, GREEN, PracticalLight.Kind.FLUORESCENT],
	["RunSouth", -8.4, 35.4, SODIUM, PracticalLight.Kind.STEADY],
	["TurnWest", -11.6, 31.6, GREEN, PracticalLight.Kind.STEADY],
	["TurnHall", 5.4, 32.6, SODIUM, PracticalLight.Kind.FLUORESCENT],
	["RunEast", 32.4, 29.4, GREEN, PracticalLight.Kind.STEADY],
	["RunEast", 43.4, 29.4, SODIUM, PracticalLight.Kind.FLUORESCENT],
	["RunCourt", 46.4, 21.4, TUBE, PracticalLight.Kind.FLUORESCENT],
	["JogOut", 47.4, 11.4, RED, PracticalLight.Kind.STEADY],
	["RunBack", 49.4, 3.4, GREEN, PracticalLight.Kind.FLUORESCENT],
	["JogIn", 47.4, -6.6, SODIUM, PracticalLight.Kind.STEADY],
	["RunEnd", 46.4, -11.2, RED, PracticalLight.Kind.FLUORESCENT],
]

var gate: KingsGate


func _init() -> void:
	transform = Megablock.side_frame(SIDE) * Transform3D(Basis.IDENTITY, Vector3(0.0, SecondFloor.FLOOR_Y, 0.0))
	areas = [
		["EastWay", "corridor", Rect2(4.4, 21.4, 3.0, 6.0), HEIGHT],
		["SouthHall", "corridor", Rect2(4.4, 27.4, 24.0, 3.0), HEIGHT],
		["WestWay", "west", Rect2(-13.6, 21.4, 3.0, 8.0), HEIGHT],
		["Flat2_31", "2-31", Rect2(15.4, 21.4, 6.0, 6.0), HEIGHT],
		["Flat2_32", "2-32", Rect2(22.4, 21.4, 6.0, 6.0), HEIGHT],
		["Flat2_33", "2-33", Rect2(7.4, 30.4, 6.0, 6.0), HEIGHT],
		["Flat2_34", "2-34", Rect2(14.4, 30.4, 6.0, 6.0), HEIGHT],
		["Flat2_35", "2-35", Rect2(21.4, 30.4, 7.0, 6.0), HEIGHT],
		["Flat2_36", "2-36", Rect2(-20.6, 21.4, 7.0, 6.0), HEIGHT],
		["Flat2_37", "2-37", Rect2(-10.6, 21.4, 5.0, 6.0), HEIGHT],
		["TurnHall", "service", Rect2(4.4, 30.4, 2.0, 4.0), LOW],
		["RunSouth", "service", Rect2(-12.6, 34.4, 19.0, 2.0), LOW],
		["TurnWest", "service", Rect2(-12.6, 29.4, 2.0, 5.0), LOW],
		["RunEast", "service", Rect2(28.4, 28.4, 19.0, 2.0), LOW],
		["RunCourt", "service", Rect2(45.4, 12.4, 2.0, 16.0), LOW],
		["JogOut", "service", Rect2(45.4, 10.4, 5.0, 2.0), LOW],
		["RunBack", "service", Rect2(48.4, -5.6, 2.0, 16.0), LOW],
		["JogIn", "service", Rect2(45.4, -7.6, 5.0, 2.0), LOW],
		["RunEnd", "service", Rect2(45.4, -12.6, 2.0, 5.0), LOW],
		["GateEnd", "service", Rect2(44.4, -12.6, 1.0, 2.0), LOW],
		["BoilerRoom", "boiler", Rect2(-6.6, 36.4, 8.0, 6.0), HEIGHT],
		["PumpRoom", "pumps", Rect2(34.4, 22.4, 8.0, 6.0), HEIGHT],
		["SwitchRoom", "switches", Rect2(50.4, -2.6, 5.0, 6.0), HEIGHT],
	]
	doors = [
		[across_z(EAST_WAY.x, EAST_WAY.y, 21.4), "open"],
		[across_z(WEST_WAY.x, WEST_WAY.y, 21.4), "open"],
		[across_z(17.4, 19.4, 27.4), "door"],  # 2-31
		[across_z(24.4, 26.4, 27.4), "door"],  # 2-32
		[across_z(9.4, 11.4, 30.4), "door"],  # 2-33
		[across_z(16.4, 18.4, 30.4), "door"],  # 2-34
		[across_z(23.4, 25.4, 30.4), "door"],  # 2-35
		[across_x(-13.6, 23.4, 25.4), "door"],  # 2-36
		[across_x(-10.6, 23.4, 25.4), "door"],  # 2-37
		[across_z(4.4, 6.4, 30.4), "door"],  # Hall -> maintenance, west
		[across_x(28.4, 28.4, 30.4), "door"],  # Hall -> maintenance, east
		[across_z(-12.6, -10.6, 29.4), "door"],  # West way -> maintenance
		[across_z(-3.6, -1.6, 36.4), "door"],  # Boiler room
		[across_z(37.4, 39.4, 28.4), "door"],  # Pump room
		[across_x(50.4, -0.6, 1.4), "door"],  # Switch room
		[across_x(44.4, -12.6, -10.6), "open"],  # KingsQuarter has the wall
	]


func _ready() -> void:
	lay_out()
	for i in areas.size():
		if areas[i][1] in ["corridor", "west", "service"]:
			shell(i, GrimeMaterials.concrete_floor(FLOOR_TINT))
			corridor(i)
			if areas[i][1] == "service":
				_pipework(i)
	_dress_ways()
	_dress_service()
	SouthFlats.dress(self)
	_pump_room(index_of("PumpRoom"))
	_boiler_room(index_of("BoilerRoom"))
	_switch_room(index_of("SwitchRoom"))
	for flat: String in ["Flat2_31", "Flat2_32", "Flat2_36", "Flat2_37"]:
		var r := rect(index_of(flat))
		BoardedDoors.inside(self, index_of(flat), SIDE, Vector2(r.position.x, r.end.x))
	for entry: Array in LAMPS:
		var i := index_of(entry[0])
		var r := rect(i)
		var service: bool = areas[i][1] == "service"
		lamp(i, Vector3(entry[1], height(i) - 0.1, entry[2]), entry[3], 1.0 if service else 1.25, 6.5, entry[4], r.size.y > r.size.x)
	for i in areas.size():
		var r := rect(i).grow(-0.35)
		if r.size.x <= 0.4 or r.size.y <= 0.4:
			continue
		FloorGrime.strew(self, i, r, int(r.get_area() * (0.5 if areas[i][0] in SouthFlats.SWEPT else 0.9)), 2600 + i)
		FloorGrime.cables(self, i, r, 2, 2640 + i)
	_alley_gate()
	finish()


# --- The ways in and the hall ---------------------------------------------------------

func _dress_ways() -> void:
	var way := index_of("EastWay")
	painted(way, "kings_south", Vector3(7.4, 1.75, 24.2), 2.4, -90.0)
	mark(way, "kings_crown", Vector3(4.4, 1.7, 23.6), Vector2(1.5, 1.35), 90.0)
	MegablockKit.rubbish_pile(room_root(way), Vector3(4.95, 0.0, 26.6), 0.5, 2701)
	var hall := index_of("SouthHall")
	var room := room_root(hall)
	# What people put out in a corridor when it's the only room they've got spare.
	FurnitureKit.bench(room, Vector3(13.9, 0.0, 27.85), 0.0, 1.6)
	GrimeKit.model(room, "potted_plant_04", Vector3(12.7, 0.0, 27.9), 40.0)
	GrimeKit.model(room, "plastic_monobloc_chair_01", Vector3(8.4, 0.0, 29.9), 170.0)
	GrimeKit.model(room, "wooden_bucket_01", Vector3(20.3, 0.0, 27.85), 0.0)
	GrimeKit.model(room, "hand_truck", Vector3(27.6, 0.0, 27.9), 10.0)
	MegablockKit.crate(room, Vector3(22.0, 0.0, 29.9), 4.0, "plastic")
	_washing(hall, Vector3(8.0, 2.55, 27.65), Vector3(8.0, 2.5, 30.15), 2711)
	_washing(hall, Vector3(21.2, 2.55, 27.65), Vector3(21.2, 2.5, 30.15), 2712)
	mark(hall, "kings_tax", Vector3(11.6, 1.6, 27.4), Vector2(1.6, 1.0), 0.0)
	mark(hall, "leak", Vector3(22.0, 2.0, 27.4), Vector2(1.5, 1.8), 0.0)
	mark(hall, "kings_count", Vector3(14.0, 1.5, 30.4), Vector2(1.6, 1.0), 180.0)
	mark(hall, "stencil_warning", Vector3(28.4, 1.9, 27.9), Vector2(0.7, 0.5), -90.0)
	var west := index_of("WestWay")
	mark(west, "kings_two", Vector3(-13.6, 1.75, 27.4), Vector2(2.6, 1.3), 90.0)
	mark(west, "rust_streak", Vector3(-10.6, 2.0, 22.4), Vector2(1.2, 1.7), -90.0)
	painted(west, "kings_go_round", Vector3(-13.1, 1.6, 29.4), 0.7, 180.0)
	GrimeKit.model(room_root(west), "trashbag", Vector3(-13.1, 0.0, 28.8), 80.0)
	GrimeKit.model(room_root(west), "wooden_crate_01", Vector3(-11.1, 0.0, 26.9), 12.0)
	var signs := {"SERVICE": [Vector3(5.4, 2.62, 30.4), hall], "SERVICE E": [Vector3(28.4, 2.62, 29.4), hall], "SERVICE W": [Vector3(-11.6, 2.62, 29.4), west]}
	for words: String in signs:
		var at: Vector3 = signs[words][0]
		var turn := -90.0 if words == "SERVICE E" else 180.0
		var out := Basis(Vector3.UP, deg_to_rad(turn)) * Vector3.BACK
		UnclaimedKit.words(room_root(signs[words][1]), words, at + out * 0.2, turn, 0.16, SealedLifts.YELLOW, UnclaimedKit.STENCIL)


## Somebody's washing across the hall, over head height.
func _washing(i: int, a: Vector3, b: Vector3, rng_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var batch := batch_at(i, a)
	batch.rod(FurnitureKit.black_iron(), 0.006, a, b)
	var along := (b - a).normalized()
	var turn := Basis(Vector3.UP, atan2(along.x, along.z) + PI / 2.0)
	var d := 0.35
	while d < a.distance_to(b) - 0.4:
		var size := Vector2(rng.randf_range(0.28, 0.5), rng.randf_range(0.35, 0.6))
		var tone: Color = [Color(0.5, 0.46, 0.38), Color(0.32, 0.1, 0.09), Color(0.24, 0.3, 0.34), Color(0.44, 0.4, 0.3)][rng.randi() % 4]
		batch.box(FurnitureKit.cloth(tone), Vector3(size.x, size.y, 0.015), Transform3D(turn * Basis(Vector3.RIGHT, rng.randf_range(-0.06, 0.06)), a + along * d + Vector3.DOWN * size.y / 2.0), false)
		d += size.x + rng.randf_range(0.05, 0.2)


# --- Maintenance ----------------------------------------------------------------------

## More pipes than RoomGrid's corridors have: a fat lagged one and its valves
## at head height on the other wall, and cable along the roof.
func _pipework(i: int) -> void:
	var r := rect(i)
	var along_x := r.size.x >= r.size.y
	var length := maxf(r.size.x, r.size.y)
	if length < 4.0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 2750 + i
	var lagging := FurnitureKit.cloth(Color(0.42, 0.4, 0.34))
	var step := Vector3.RIGHT if along_x else Vector3.BACK
	# (The corridor's own pipes are on the -Z or +X wall.)
	var a := Vector3(r.position.x + 0.2, height(i) - 0.32, r.end.y - 0.3) if along_x else Vector3(r.position.x + 0.3, height(i) - 0.32, r.position.y + 0.2)
	var d := 0.0
	while d < length - 0.5:
		var piece := minf(3.0, length - 0.4 - d)
		var from := a + step * d
		var batch := batch_at(i, from + step * piece / 2.0)
		batch.rod(lagging if rng.randf() < 0.7 else MegablockKit.rusted_metal(), 0.13, from, from + step * piece)
		batch.cylinder(MegablockKit.rusted_metal(), 0.17, 0.05, Transform3D(Basis(Vector3.BACK, PI / 2.0) if along_x else Basis(Vector3.RIGHT, PI / 2.0), from + step * 0.05), true, false, 10)
		if rng.randf() < 0.5:
			var valve := from + step * piece * 0.5 + Vector3.DOWN * 0.16
			batch.rod(FurnitureKit.black_iron(), 0.015, valve + Vector3.UP * 0.1, valve + Vector3.DOWN * 0.08)
			batch.cylinder(MegablockKit.flat(Color(0.45, 0.08, 0.05), 0.6), 0.08, 0.02, Transform3D(Basis.IDENTITY, valve + Vector3.DOWN * 0.08), true, false, 10)
		d += 3.0
	var cable := batch_at(i, Vector3(r.get_center().x, 0.0, r.get_center().y))
	var middle := Vector3(r.get_center().x, height(i) - 0.05, r.get_center().y)
	for k in 3:
		var off := (Vector3.BACK if along_x else Vector3.RIGHT) * (0.25 + 0.06 * k)
		cable.rod(FurnitureKit.black_iron(), 0.014, middle + off - step * (length / 2.0 - 0.3), middle + off + step * (length / 2.0 - 0.3))
	var leak := a + step * length * 0.6 + Vector3.DOWN * 0.3
	if i % 2 == 0:
		hook(i, "atmo_steam_vent", leak, {"direction": Vector3.DOWN, "strength": 0.35})
	else:
		hook(i, "atmo_hum", leak)


func _dress_service() -> void:
	var south := index_of("RunSouth")
	painted(south, "kings_keep_out", Vector3(-9.6, 1.5, 36.4), 1.5, 180.0)
	mark(south, "leak", Vector3(3.0, 1.8, 34.4), Vector2(1.4, 1.7), 0.0)
	GrimeKit.model(room_root(south), "wooden_ladder_02", Vector3(-10.3, 0.0, 36.0), 90.0)
	GrimeKit.model(room_root(south), "plastic_jerrycan", Vector3(3.6, 0.0, 36.05), 20.0)
	GrimeKit.model(room_root(south), "street_rat", Vector3(0.6, 0.0, 35.0), 250.0, 1.0, false)
	var east := index_of("RunEast")
	mark(east, "stencil_sector", Vector3(31.6, 1.6, 30.4), Vector2(1.4, 0.9), 180.0)
	GrimeKit.model(room_root(east), "plastic_jerrycan", Vector3(34.0, 0.0, 30.1), 160.0)
	GrimeKit.model(room_root(east), "trashbag", Vector3(47.0, 0.0, 30.0), 10.0)
	mark(east, "rust_streak", Vector3(41.4, 1.8, 30.4), Vector2(1.3, 1.6), 180.0)
	var court := index_of("RunCourt")
	# The other side of this wall's the King's.
	mark(court, "kings_scrawl_2", Vector3(45.4, 1.5, 17.0), Vector2(3.4, 1.7), 90.0)
	mark(court, "scorch", Vector3(47.4, 1.2, 23.4), Vector2(1.4, 1.4), -90.0)
	GrimeKit.model(room_root(index_of("PumpRoom")), "barrel_03", Vector3(41.8, 0.0, 23.2), 40.0)
	GrimeKit.model(room_root(court), "can_rusted", Vector3(45.8, 0.0, 14.4), 40.0, 1.0, false)
	var back := index_of("RunBack")
	mark(back, "graffiti_2", Vector3(48.4, 1.5, 6.6), Vector2(1.8, 1.3), 90.0)
	GrimeKit.model(room_root(back), "plastic_crate_03", Vector3(50.0, 0.0, 12.0), 8.0)
	var end := index_of("RunEnd")
	painted(end, "kings_deliveries", Vector3(47.4, 1.75, -11.0), 1.3, -90.0)
	MegablockKit.rubbish_pile(room_root(end), Vector3(47.0, 0.0, -12.2), 0.4, 2761)
	stash(index_of("TurnWest"), "junction box", "A dead junction box with the door hanging. Whoever stripped the copper out left what was behind it.", {"copper_coil": 1, "fuse_pack": 1}, Vector3(-11.0, 0.5, 33.2)).is_theirs = false
	GrimeKit.junction_box(room_root(index_of("TurnWest")), Vector3(-10.76, 1.2, 33.2), -90.0)


## Locked, between the corridor and the alley behind the Court.
func _alley_gate() -> void:
	gate = KingsGate.new()
	gate.name = "ServiceGate"
	gate.state_key = ALLEY_KEY
	gate.title = "Service gate"
	gate.lock_level = 2
	gate.key_flag = KEY_FLAG
	gate.wide = 1.62
	gate.plated = false
	gate.swing = 1.55
	gate.transform = Transform3D(Basis(Vector3.UP, PI / 2.0), ALLEY_GATE)
	add_child(gate)


## x 34.4 .. 42.4, z 22.4 .. 28.4; door on the +Z side.
func _pump_room(i: int) -> void:
	var room := room_root(i)
	shell(i, GrimeMaterials.concrete_floor(FLOOR_TINT))
	var rust := MegablockKit.rusted_metal()
	var paint := FurnitureKit.paint(Color(0.2, 0.32, 0.3))
	for k in 3:
		var at := Vector3(36.0 + k * 2.4, 0.0, 24.2)
		var batch := batch_at(i, at)
		batch.bevel_box(FurnitureKit.cast_concrete(), Vector3(1.5, 0.3, 1.7), Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.15), 0.03)
		var lying := Basis(Vector3.RIGHT, PI / 2.0)
		batch.cylinder(paint if k != 1 else rust, 0.42, 0.9, Transform3D(lying, at + Vector3(0.0, 0.8, 0.2)), true, true, 18)
		batch.cylinder(FurnitureKit.gunmetal(), 0.3, 0.5, Transform3D(lying, at + Vector3(0.0, 0.8, -0.48)), true, false, 16)
		for fin in 6:
			batch.cylinder(FurnitureKit.gunmetal(), 0.45, 0.02, Transform3D(lying, at + Vector3(0.0, 0.8, 0.0 + fin * 0.09)), true, false, 18)
		batch.rod(rust, 0.12, at + Vector3(0.0, 1.1, -0.6), at + Vector3(0.0, HEIGHT, -0.6))
		batch.cylinder(rust, 0.18, 0.05, Transform3D(Basis.IDENTITY, at + Vector3(0.0, 1.9, -0.6)), true, false, 12)
		batch.cylinder(MegablockKit.flat(Color(0.5, 0.09, 0.05), 0.6), 0.16, 0.025, Transform3D(lying, at + Vector3(0.0, 1.5, -0.44)), true, false, 14)
		batch.box_at(MegablockKit.glow([Color(0.3, 1.0, 0.4), Color(1.0, 0.2, 0.1), Color(0.3, 1.0, 0.4)][k], 3.0), Vector3(0.05, 0.05, 0.03), at + Vector3(0.3, 1.12, 0.66), false)
	var main := batch_at(i, Vector3(38.4, 0.0, 22.8))
	main.rod(rust, 0.2, Vector3(34.7, 2.6, 22.95), Vector3(42.1, 2.6, 22.95))
	main.rod(FurnitureKit.cloth(Color(0.42, 0.4, 0.34)), 0.12, Vector3(34.7, 2.15, 22.8), Vector3(42.1, 2.15, 22.8))
	main.box_at(MegablockKit.floor_grate(), Vector3(6.6, 0.03, 0.7), Vector3(38.4, 0.03, 26.1), false)
	GrimeKit.model(room, "tool_cart", Vector3(41.7, 0.0, 27.6), 180.0)
	GrimeKit.model(room, "metal_stool_01", Vector3(35.4, 0.0, 27.4), 0.0)
	GrimeKit.model(room, "wooden_bucket_02", Vector3(37.2, 0.0, 25.7), 0.0)
	MegablockKit.decal(room, "puddle", Vector3(38.2, 0.05, 25.6), Vector3(2.8, 0.0, 1.6), 10.0)
	mark(i, "water_mould", Vector3(34.4, 1.4, 25.4), Vector2(2.4, 2.0), 90.0)
	mark(i, "leak", Vector3(42.4, 2.0, 24.2), Vector2(1.6, 1.9), -90.0)
	stash(i, "tool cart", "A mechanic's cart, drawers rusted half open. The good spanners are chalk outlines.", {"scrap": 2, "copper_coil": 1, "lockpick": 2}, Vector3(41.4, 0.0, 27.2)).is_theirs = false
	lamp(i, Vector3(38.4, HEIGHT - 0.1, 26.2), TUBE, 1.3, 7.0, PracticalLight.Kind.FLUORESCENT)
	hook(i, "atmo_hum", Vector3(38.4, 1.2, 24.2), {"strength": 0.8})
	hook(i, "atmo_drip", Vector3(38.0, 2.9, 25.6))


## x -6.6 .. 1.4, z 36.4 .. 42.4; door on the -Z side. Warm, dry and off
## the Kings' rounds, so there's somebody in it (SouthFolk).
func _boiler_room(i: int) -> void:
	var room := room_root(i)
	shell(i, GrimeMaterials.concrete_floor(FLOOR_TINT))
	var rust := MegablockKit.rusted_metal()
	var iron := FurnitureKit.black_iron()
	var at := Vector3(-4.6, 0.0, 40.9)
	var batch := batch_at(i, at)
	batch.cylinder(rust, 1.0, 2.3, Transform3D(Basis.IDENTITY, at + Vector3.UP * 1.25), true, true, 24)
	for y: float in [0.35, 1.2, 2.1]:
		batch.cylinder(iron, 1.04, 0.07, Transform3D(Basis.IDENTITY, at + Vector3.UP * y), true, false, 24)
	batch.rod(rust, 0.2, at + Vector3.UP * 2.3, at + Vector3.UP * HEIGHT)
	var door := at + Vector3(0.35, 0.75, -1.0)
	batch.bevel_box(iron, Vector3(0.7, 0.55, 0.14), Transform3D(Basis(Vector3.UP, 0.12), door), 0.03, false)
	batch.box_at(MegablockKit.glow(Color(1.0, 0.42, 0.1), 2.6), Vector3(0.42, 0.07, 0.03), door + Vector3(0.0, 0.05, -0.08), false)
	glow_light(i, door + Vector3(0.2, 0.3, -0.7), Color(1.0, 0.5, 0.2), 1.5, 5.5, PracticalLight.Kind.FIRE)
	batch.rod(rust, 0.12, at + Vector3(0.9, 2.15, 0.0), Vector3(1.1, 2.15, 40.9))
	batch.rod(rust, 0.12, Vector3(1.1, 2.15, 40.9), Vector3(1.1, HEIGHT, 40.9))
	# A bed behind the boiler, and three weeks of tins.
	KingsBarrack.mattress(batch_at(i, Vector3(-1.0, 0.0, 41.4)), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-0.9, 0.0, 41.7)), Color(0.38, 0.12, 0.1))
	GrimeKit.model(room, "old_military_crate", Vector3(0.8, 0.0, 41.8), 0.0)
	GrimeKit.model(room, "russian_food_cans_01", Vector3(-2.6, 0.0, 42.0), 30.0, 1.0, false)
	GrimeKit.model(room, "modified_thermos", Vector3(0.7, 0.6, 41.7), 0.0, 1.0, false)
	GrimeKit.model(room, "wooden_crate_01", Vector3(-6.0, 0.0, 37.1), 12.0)
	BrutalistKit.barbell(batch_at(i, Vector3(-1.4, 0.0, 39.2)), Transform3D(Basis(Vector3.UP, 0.4), Vector3(-0.6, 0.24, 37.6)), 1.5, 1)
	mark(i, "den_tally", Vector3(-1.0, 1.3, 42.4), Vector2(1.9, 0.62), 180.0)
	mark(i, "scorch", Vector3(-4.6, 1.8, 42.4), Vector2(2.2, 2.0), 180.0)
	MegablockKit.litter(room, Vector3(-1.4, 0.03, 40.4), 1.8, 24, 2771)
	stash(i, "bundle", "A red singlet, folded small and pushed right to the back behind the boiler. There's a crown on it. It's been hidden, not stored.", {"numbrel": 1, "kronos": 1, "imperial_kin": 11}, Vector3(0.8, 0.5, 41.8)).is_theirs = false
	lamp(i, Vector3(-1.6, HEIGHT - 0.1, 38.6), SODIUM, 0.9, 6.0)
	hook(i, "atmo_steam_vent", at + Vector3(0.9, 1.7, -0.3), {"direction": Vector3.UP, "strength": 0.4})
	hook(i, "atmo_hum", at + Vector3.UP, {"strength": 0.9})


## x 50.4 .. 55.4, z -2.6 .. 3.4; door on the -X side.
func _switch_room(i: int) -> void:
	var room := room_root(i)
	shell(i, GrimeMaterials.concrete_floor(FLOOR_TINT))
	var steel := MegablockKit.metal_panel(Color(0.34, 0.37, 0.35))
	for k in 5:
		var at := Vector3(54.85, 0.0, -1.7 + k * 0.95)
		var batch := batch_at(i, at)
		batch.bevel_box(steel, Vector3(0.6, 2.1, 0.9), Transform3D(Basis.IDENTITY, at + Vector3.UP * 1.05), 0.015)
		batch.box_at(MegablockKit.flat(Color(0.05, 0.05, 0.05)), Vector3(0.02, 0.5, 0.6), at + Vector3(-0.31, 1.6, 0.0), false)
		for d in 6:
			var live := (k * 5 + d * 3) % 7 < 3
			batch.box_at(MegablockKit.glow([Color(0.3, 1.0, 0.4), Color(1.0, 0.55, 0.1), Color(1.0, 0.2, 0.1)][(k + d) % 3], 3.0 if live else 0.1), Vector3(0.02, 0.035, 0.035), at + Vector3(-0.325, 1.7 - 0.2 * (d / 3), -0.18 + 0.18 * (d % 3)), false)
		batch.rod(FurnitureKit.bright_metal(), 0.02, at + Vector3(-0.32, 1.0, 0.0), at + Vector3(-0.46, 1.12 if k != 2 else 0.86, 0.0))
		batch.rod(FurnitureKit.black_iron(), 0.05, at + Vector3(0.0, 2.1, 0.0), at + Vector3(0.0, HEIGHT, 0.0))
	mark(i, "stencil_warning", Vector3(52.8, 1.7, 3.4), Vector2(1.2, 0.85), 180.0)
	mark(i, "scorch", Vector3(52.4, 1.2, -2.6), Vector2(1.7, 1.7), 0.0)
	GrimeKit.model(room, "sofa_02", Vector3(51.9, 0.0, 2.8), 180.0)
	GrimeKit.model(room, "wooden_crate_01", Vector3(53.4, 0.0, 2.8), 5.0)
	GrimeKit.model(room, "trashbag", Vector3(51.0, 0.0, -2.0), 45.0)
	stash(i, "spares tin", "A biscuit tin marked SPARES, on top of the biggest switch in the room. Nobody's been back for them.", {"fuse_pack": 2, "circuit_board": 1, "batteries": 1}, Vector3(53.4, 0.5, 2.6)).is_theirs = false
	lamp(i, Vector3(52.6, HEIGHT - 0.1, 0.4), GREEN, 1.1, 6.0, PracticalLight.Kind.FLUORESCENT, true)
	hook(i, "atmo_hum", Vector3(54.6, 1.4, 0.4), {"strength": 0.9})
