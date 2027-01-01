class_name BoyzFront
extends RoomGrid
## What Jakob's Boyz have taken of Floor 3 (FloorThree), behind the north and
## west fronts. It was the floor committee's until they came down from the plant deck on four
## and shot the chair's deputy in the middle of an item.
##
##   the line         two flats and a laundry with the front blown out, where
##                    they shoot from
##   the chamber      the committee's hall. Jakob holds it from in front of the chair's chair
##   the lift lobby   at the back of it: three dead shafts, plated over, and
##                    the floor in front of them kept clear (see LiftCore)
##   the workshop     where the guns are made, and the armoury where they're
##                    kept apart from each other
##   the bunks, 3-17  where they sleep, and where somebody was smoking
##   the back way     round the north-west corner to the stair to Floor 4
##                    (FloorFourStair), and a burned flat on the west gallery
##
## In the north side's frame: +Z leads away from the north gallery and +X
## from the west one, so x and z are the world's the other way about.
## People are WarCrew's.

const SIDE := 2
const HEIGHT := 3.2
const STAIR_HEIGHT := 6.8
## The ways in, as x ranges of the fronts in their own side's frame, for
## ThirdFloor.FACADE_OPENINGS. The west side's local x is minus z here.
const LINE_GATE := Vector2(-2.6, 1.4)
const LINE_BREACH := Vector2(3.4, 6.4)
const WORKSHOP_DOOR := Vector2(12.4, 14.4)
const BUNKS_BREACH := Vector2(-13.6, -9.6)
const STAIR_GATE := Vector2(-13.4, -10.4)
const WEST_BREACH := Vector2(-6.4, -3.4)
## The Kings' barrack below has its ceiling down just here (KingsBarrack.HOLE).
const BOARDED := Rect2(-2.2, 33.0, 4.4, 4.4)

const GREEN := Color(0.35, 0.95, 0.75)
const BLANKETS: Array[Color] = [Color(0.2, 0.32, 0.28), Color(0.34, 0.32, 0.26), Color(0.24, 0.24, 0.28), Color(0.36, 0.26, 0.2)]
## [area, x, z, colour, energy, kind].
const LAMPS: Array = [
	["Line", -4.6, 26.6, KingsQuarter.SODIUM, 1.2, PracticalLight.Kind.FLUORESCENT],
	["Line", 3.8, 26.8, GREEN, 1.0, PracticalLight.Kind.STEADY],
	["Chamber", -4.4, 33.0, KingsQuarter.TUBE, 1.3, PracticalLight.Kind.FLUORESCENT],
	["Chamber", 4.6, 33.0, KingsQuarter.TUBE, 1.2, PracticalLight.Kind.STEADY],
	["Chamber", 0.0, 39.4, KingsQuarter.SODIUM, 1.5, PracticalLight.Kind.STEADY],
	["LiftLobby", 0.0, 42.9, GREEN, 0.9, PracticalLight.Kind.FLUORESCENT],
	["Workshop", 12.4, 25.6, KingsQuarter.SODIUM, 1.6, PracticalLight.Kind.STEADY],
	["Armoury", 11.4, 33.4, KingsQuarter.TUBE, 1.2, PracticalLight.Kind.STEADY],
	["Bunks", -12.0, 26.0, KingsQuarter.SODIUM, 1.1, PracticalLight.Kind.FLUORESCENT],
	["BackWay", 21.0, 27.9, GREEN, 1.0, PracticalLight.Kind.FLUORESCENT],
	["BackWayDown", 23.9, 20.4, KingsQuarter.SODIUM, 1.1, PracticalLight.Kind.STEADY],
]
## [area, lots of holes, burns, blood].
const DAMAGE: Array = [
	["Line", 18, 2, 4], ["Chamber", 9, 1, 3], ["LiftLobby", 2, 0, 0], ["Workshop", 5, 2, 1], ["Armoury", 2, 0, 1], ["Bunks", 12, 2, 3],
	["Flat3_17", 3, 6, 1], ["BackWay", 4, 0, 1], ["BackWayDown", 4, 1, 1], ["Stair4", 7, 1, 2], ["WestFlat", 9, 4, 3],
]

## The way up to Floor 4.
var stair: FloorFourStair


func _init() -> void:
	transform = Megablock.side_frame(SIDE) * Transform3D(Basis.IDENTITY, Vector3(0.0, ThirdFloor.FLOOR_Y, 0.0))
	areas = [
		["Line", "line", Rect2(-7.6, 21.4, 15.0, 8.0), HEIGHT],
		["Chamber", "chamber", Rect2(-7.6, 29.4, 15.0, 12.0), HEIGHT],
		["LiftLobby", "chamber", Rect2(-7.6, 41.4, 15.0, 3.0), HEIGHT],
		["Workshop", "workshop", Rect2(7.4, 21.4, 10.0, 8.0), HEIGHT],
		["Armoury", "armoury", Rect2(7.4, 29.4, 8.0, 8.0), HEIGHT],
		["Bunks", "bunks", Rect2(-16.6, 21.4, 9.0, 8.0), HEIGHT],
		["Flat3_17", "3-17", Rect2(-15.6, 29.4, 8.0, 8.0), HEIGHT],
		["BackWay", "corridor", Rect2(17.4, 26.4, 8.0, 3.0), HEIGHT],
		["BackWayDown", "corridor", Rect2(22.4, 16.4, 3.0, 10.0), HEIGHT],
		["Stair4", "stair", Rect2(21.4, 8.4, 12.0, 8.0), STAIR_HEIGHT],
		["WestFlat", "west", Rect2(21.4, -1.6, 8.0, 9.0), HEIGHT],
	]
	doors = [
		[across_z(LINE_GATE.x, LINE_GATE.y, 21.4), "gate"],
		[across_z(LINE_BREACH.x, LINE_BREACH.y, 21.4), "open"],
		[across_z(WORKSHOP_DOOR.x, WORKSHOP_DOOR.y, 21.4), "gate"],
		[across_z(BUNKS_BREACH.x, BUNKS_BREACH.y, 21.4), "open"],
		[across_x(21.4, -STAIR_GATE.y, -STAIR_GATE.x), "gate"],
		[across_x(21.4, -WEST_BREACH.y, -WEST_BREACH.x), "open"],
		[across_z(-2.6, 1.4, 29.4), "gate"],
		[across_x(-16.6, 25.4, 27.4), "door"],  # Maintenance, east (EastRows)
		[across_x(25.4, 26.4, 28.4), "door"],  # and west (WestRows)
		[across_x(7.4, 24.4, 26.4), "door"],
		[across_x(-7.6, 23.4, 27.4), "open"],
		[across_x(7.4, 31.4, 33.4), "door"],
		[across_x(-7.6, 32.4, 34.4), "door"],
		[across_x(17.4, 27.4, 29.4), "door"],
		[across_z(22.4, 25.4, 16.4), "gate"],
		[across_z(2.4, 6.4, LiftCore.FRONT_Z), "open"],  # Lift 1 (LiftLanding walls it)
	]


func _ready() -> void:
	lay_out()
	for i in areas.size():
		shell(i, GrimeMaterials.concrete_floor(RoomGrid.FLOOR_TINT))
		if areas[i][1] == "corridor":
			corridor(i)
	_line()
	_chamber()
	_key_hook()
	_lift_lobby()
	_workshop()
	_armoury()
	_bunks()
	_flat_17()
	_back_way()
	_west_flat()
	stair = FloorFourStair.new()
	stair.name = "FloorFourStair"
	room_root(index_of("Stair4")).add_child(stair)
	for entry: Array in LAMPS:
		lamp(index_of(entry[0]), Vector3(entry[1], HEIGHT - 0.1, entry[2]), entry[3], entry[4], 7.5, entry[5])
	for k in DAMAGE.size():
		WarDamage.ravage(self, index_of(DAMAGE[k][0]), DAMAGE[k][1], DAMAGE[k][2], DAMAGE[k][3], 3500 + k)
	for i in areas.size():
		if areas[i][0] == "LiftLobby":
			continue
		var r := rect(i).grow(-0.35)
		FloorGrime.strew(self, i, r, int(r.get_area() * 0.6), 3600 + i)
		if areas[i][0] != "Stair4":
			FloorGrime.cables(self, i, r, 3, 3620 + i)
	finish()


## x -7.6 .. 7.4, z 21.4 .. 29.4. They shoot out of it all day.
func _line() -> void:
	var i := index_of("Line")
	var room := room_root(i)
	var rng := RandomNumberGenerator.new()
	rng.seed = 311
	KingsBarrack.broken_wall(self, i, [Vector2(2.4, 21.8), Vector2(2.4, 29.2), [Vector2(0.0, 1.6), Vector2(5.6, 7.4)], Color(0.5, 0.42, 0.3), Color(0.34, 0.42, 0.36)], rng)
	BrutalistKit.sandbags(batch_at(i, Vector3(4.8, 0.0, 23.0)), Vector3(3.2, 0.0, 23.0), Vector3(6.8, 0.0, 23.0), 5)
	# Washing machines make good cover. Nobody's using them.
	for k in 4:
		FurnitureKit.washing_machine(room, Vector3(-6.9 + k * 0.82, 0.0, 23.4 + 0.12 * (k % 2)), 180.0 + k * 6.0, Color(0.7, 0.68, 0.6), false, true, k + 1, 350 + k)
	FurnitureKit.plate_barricade(room, Vector3(-4.6, 0.0, 28.6), 180.0, 3.0, 1.6, 351)
	GrimeKit.model(room, "sofa_02", Vector3(6.4, 0.0, 28.4), -90.0)
	GrimeKit.model(room, "old_tyre", Vector3(1.4, 0.0, 28.4), 0.0)
	GrimeKit.model(room, "old_tyre", Vector3(1.5, 0.2, 28.4), 40.0)
	MegablockKit.crate(room, Vector3(3.6, 0.0, 27.2), 14.0, "military")
	painted(i, "boyz_tag", Vector3(-7.6, 1.9, 28.4), 1.9, 90.0)
	painted(i, "boyz_three", Vector3(4.6, 1.9, 29.4), 2.8, 180.0)
	painted(i, "boyz_mark", Vector3(-5.8, 1.9, 29.4), 1.4, 180.0)
	stash(i, "crate of cartridges", "Loose rounds in an army crate, sorted by nobody. Some of them have teeth marks.", {"pistol_rounds": 12, "shotgun_shells": 4}, Vector3(3.6, 0.0, 27.2)).is_theirs = false
	WarDamage.fire(room, Vector3(-2.2, 0.0, 27.9), 0.3)
	hook(i, "atmo_dust", Vector3(0.0, 1.6, 25.4), {"extents": world_extents(Vector3(7.0, 1.5, 3.8)), "strength": 2.0})


## x -7.6 .. 7.4, z 29.4 .. 41.4. Meetings were every second Tuesday.
func _chamber() -> void:
	var i := index_of("Chamber")
	var room := room_root(i)
	# The committee's table, on a step, with one good chair behind it. The
	# lobby's kept clear, so it's this side of that.
	var dais := batch_at(i, Vector3(0.0, 0.0, 39.0))
	dais.box_at(Scenery.wood(Color(0.24, 0.17, 0.12)), Vector3(7.0, 0.14, 2.6), Vector3(0.0, 0.07, 39.6))
	var wood := Scenery.wood(Color(0.36, 0.23, 0.14))
	dais.bevel_box(wood, Vector3(4.4, 0.08, 1.0), _at(Vector3(0.0, 0.9, 39.0)), 0.015, false)
	dais.bevel_box(wood, Vector3(4.2, 0.72, 0.06), _at(Vector3(0.0, 0.5, 38.62)), 0.01, false)
	for x: float in [-2.0, 2.0]:
		dais.bevel_box(wood, Vector3(0.1, 0.76, 0.9), _at(Vector3(x, 0.52, 39.0)), 0.01, false)
	dais.add_solid(Vector3(4.4, 0.95, 1.0), _at(Vector3(0.0, 0.47, 39.0)))
	# The chair's chair: high back, green leather, a hole in it.
	var leather := FurnitureKit.vinyl(Color(0.1, 0.2, 0.16))
	dais.bevel_box(leather, Vector3(0.8, 0.14, 0.7), _at(Vector3(0.0, 0.62, 40.35)), 0.05, false)
	dais.bevel_box(leather, Vector3(0.84, 1.1, 0.14), Transform3D(Basis(Vector3.RIGHT, 0.08), Vector3(0.0, 1.2, 40.72)), 0.05, false)
	dais.box_at(wood, Vector3(0.7, 0.42, 0.6), Vector3(0.0, 0.35, 40.4))
	for x: float in [-0.44, 0.44]:
		dais.bevel_box(leather, Vector3(0.12, 0.3, 0.66), _at(Vector3(x, 0.8, 40.38)), 0.04, false)
	# What the meetings left: benches shoved about, papers, a gavel.
	for spot: Array in [[-5.2, 35.8, 84.0], [-5.0, 38.0, 96.0], [5.2, 36.6, 97.0], [4.4, 31.6, 10.0], [-4.2, 31.0, -12.0]]:
		FurnitureKit.bench(room, Vector3(spot[0], 0.0, spot[1]), spot[2], 2.2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 312
	for k in 40:
		var at := Vector3(rng.randf_range(-6.8, 6.8), 0.03 + k * 0.0004, rng.randf_range(30.0, 38.0))
		batch_at(i, at).box(MegablockKit.flat(Color(0.62, 0.59, 0.5).darkened(rng.randf() * 0.3), 0.95), Vector3(0.21, 0.002, 0.29), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), at), false)
	dais.box_at(MegablockKit.flat(Color(0.6, 0.57, 0.48), 0.95), Vector3(0.6, 0.05, 0.3), Vector3(1.2, 0.965, 39.0), false)
	dais.rod(wood, 0.035, Vector3(-0.9, 0.98, 38.9), Vector3(-0.72, 0.98, 38.96), true)
	dais.rod(wood, 0.012, Vector3(-0.81, 0.98, 38.93), Vector3(-0.9, 0.96, 39.2))
	GrimeKit.model(room, "metal_office_desk", Vector3(6.5, 0.0, 39.8), -90.0)
	GrimeKit.model(room, "drawer_cabinet", Vector3(-6.9, 0.0, 40.4), 90.0)
	GrimeKit.model(room, "standing_chalkboard_01", Vector3(-6.5, 0.0, 30.8), 50.0)
	GrimeKit.burn_barrel(room, Vector3(4.4, 0.0, 34.6))
	painted(i, "boyz_vote", Vector3(-7.6, 1.9, 37.6), 3.0, 90.0)
	painted(i, "boyz_out", Vector3(7.4, 1.9, 36.4), 2.8, -90.0)
	painted(i, "boyz_tag", Vector3(4.6, 1.9, 29.4), 2.8, 0.0)
	painted(i, "boyz_running", Vector3(-5.2, 1.9, 29.4), 2.8, 0.0)
	painted(i, "boyz_count", Vector3(7.4, 2.0, 39.6), 2.6, -90.0)
	_boarded_hole(i)
	stash(i, "chair's desk", "The top drawer has minutes in it, forty years of them, tied in ribbon. The bottom drawer has what the committee called contingency.", {"imperial_kin": 36, "kaff_can": 1}, Vector3(6.4, 0.0, 39.8), 2).is_theirs = false
	hook(i, "atmo_dust", Vector3(0.0, 1.6, 35.4), {"extents": world_extents(Vector3(7.0, 1.5, 5.6)), "strength": 1.0})


## Doors and plate over where the floor went through into the Kings' barrack.
## You can see their light round the edges.
func _boarded_hole(i: int) -> void:
	var c := Vector3(BOARDED.get_center().x, 0.0, BOARDED.get_center().y)
	var batch := batch_at(i, c)
	batch.box_at(MegablockKit.glow(Color(1.0, 0.4, 0.12), 0.9), Vector3(BOARDED.size.x - 0.5, 0.012, BOARDED.size.y - 0.5), c + Vector3.UP * 0.034, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 313
	var sheets: Array[Material] = [Scenery.wood(Color(0.42, 0.32, 0.22)), GrimeMaterials.rusted_metal(), Scenery.wood(Color(0.3, 0.33, 0.31)), MegablockKit.metal_panel(Color(0.36, 0.34, 0.3))]
	for k in 10:
		var at := c + Vector3(-1.75 + (k % 5) * 0.88 + rng.randf_range(-0.05, 0.05), 0.05 + 0.012 * (k % 3), -1.15 + 2.2 * (k / 5) + rng.randf_range(-0.1, 0.1))
		batch.box(sheets[rng.randi() % sheets.size()], Vector3(0.84, 0.035, 2.3), Transform3D(Basis(Vector3.UP, rng.randf_range(-0.05, 0.05)), at), false)
	for z: float in [-1.0, 1.1]:
		batch.box(Scenery.wood(Color(0.3, 0.22, 0.15)), Vector3(4.6, 0.04, 0.2), Transform3D(Basis(Vector3.UP, 0.03), c + Vector3(0.0, 0.1, z)), false)


## x -7.6 .. 7.4, z 41.4 .. 44.4. Kept clear for the lifts: only the dead
## fronts on the back wall, and what's painted there.
## Where Jakob keeps the lift motor room's key, if you don't care to ask him:
## on a nail, in plain sight of anybody who's looking your way.
func _key_hook() -> void:
	var i := index_of("Chamber")
	var at := Vector3(-7.42, 1.5, 38.8)
	var batch := batch_at(i, at)
	batch.bevel_box(FurnitureKit.black_iron(), Vector3(0.04, 0.34, 0.6), Transform3D(Basis.IDENTITY, at), 0.01, false)
	for k in 4:
		batch.rod(FurnitureKit.bright_metal(), 0.006, at + Vector3(0.02, 0.06, -0.21 + 0.14 * k), at + Vector3(0.06, 0.08, -0.21 + 0.14 * k))
	if DialogueState.has_flag(MotorRoom.KEY) or DialogueState.has_flag(WarCrew.JAKOB_DEAD):
		return
	var key := Node3D.new()
	key.name = "MotorKey"
	key.position = at + Vector3(0.045, 0.0, 0.07)
	add_child(key)
	var hung := MeshBatch.new()
	hung.cylinder(FurnitureKit.bright_metal(), 0.022, 0.006, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.0, 0.05, 0.0)), true, false, 12)
	hung.box_at(FurnitureKit.bright_metal(), Vector3(0.006, 0.13, 0.012), Vector3(0.0, -0.03, 0.0), false)
	hung.box_at(FurnitureKit.bright_metal(), Vector3(0.006, 0.014, 0.034), Vector3(0.0, -0.085, 0.012), false)
	hung.box_at(MegablockKit.flat(Color(0.14, 0.5, 0.3), 0.7), Vector3(0.008, 0.09, 0.05), Vector3(0.01, -0.02, 0.05), false)
	hung.build(key, "Key", false)
	var spot := DagboreSpot.new()
	spot.name = "KeyHook"
	spot.verb = "Take"
	spot.label = "Key with a green tag"
	spot.size = Vector3(1.5, 2.0, 1.5)
	spot.position = Vector3(-6.8, 0.0, 38.87)
	spot.marker = Vector3(-0.6, 1.5, 0.0)
	spot.use = func(player: Node) -> void:
		if not DialogueState.has_flag("motor_asked"):
			player.message.emit("A nail board, and one key on it, on a green tag. MOTOR RM. Jakob's hung it where he can see it.")
			return
		if DialogueState.has_flag(MotorRoom.KEY):
			return
		DialogueState.set_flag(MotorRoom.KEY)
		(player.inventory as Inventory).add(MotorRoom.KEY, 1)
		(player.karma as Karma).record("Stole a key off Jakob's wall", -2)
		key.queue_free()
		spot.queue_free()
		var crew := WarCrew.find(get_tree())
		if crew:
			crew.missed_something(player)
	add_child(spot)


func _lift_lobby() -> void:
	var i := index_of("LiftLobby")
	var face := LiftCore.FRONT_Z - RoomGrid.WALL / 2.0
	var frame := MegablockKit.metal_panel(Color(0.34, 0.33, 0.3))
	var plates: Array[Material] = [GrimeMaterials.rusted_metal(Color(0.5, 0.44, 0.4)), MegablockKit.metal_panel(Color(0.32, 0.35, 0.33))]
	# Lift 1 has a landing of its own, behind plates of its own.
	LiftLanding.place(self, "3", Transform3D(Basis.IDENTITY, Vector3(LiftCore.ACROSS[0], 0.0, LiftCore.FRONT_Z)), true)
	for k in range(1, LiftCore.ACROSS.size()):
		var x := LiftCore.ACROSS[k]
		var batch := batch_at(i, Vector3(x, 0.0, face))
		for s: float in [-1.0, 1.0]:
			batch.box_at(frame, Vector3(0.26, 2.9, 0.14), Vector3(x + s * (LiftCore.WIDTH / 2.0 - 0.13), 1.45, face - 0.07), false)
		batch.box_at(frame, Vector3(LiftCore.WIDTH, 0.3, 0.14), Vector3(x, 2.85, face - 0.07), false)
		for row in 3:
			batch.box(plates[(row + k) % 2], Vector3(LiftCore.WIDTH - 0.5, 0.96, 0.04), Transform3D(Basis(Vector3.BACK, 0.012 * ((row + k) % 3 - 1)), Vector3(x, 0.5 + row * 0.93, face - 0.03 - 0.02 * (row % 2))), false)
			for s: float in [-1.0, 1.0]:
				for n in 3:
					batch.cylinder(FurnitureKit.black_iron(), 0.03, 0.03, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x + s * 1.22, 0.16 + row * 0.93 + n * 0.32, face - 0.075)), true, false, 6)
		batch.box_at(MegablockKit.hazard_stripes(), Vector3(LiftCore.WIDTH - 0.5, 0.16, 0.02), Vector3(x, 0.1, face - 0.085), false)
	mark(i, "boyz_lift", Vector3(0.0, 1.7, LiftCore.FRONT_Z - 0.09), RoomGrid.painted_size("boyz_lift", 1.9), 180.0)


## x 7.4 .. 17.4, z 21.4 .. 29.4. Pipe goes in one end.
func _workshop() -> void:
	var i := index_of("Workshop")
	var room := room_root(i)
	var steel := MegablockKit.rusted_metal()
	FurnitureKit.steel_table(room, Vector3(12.4, 0.0, 26.0), 0.0, Vector2(3.0, 1.1), Color(0.38, 0.36, 0.33))
	FurnitureKit.steel_table(room, Vector3(10.4, 0.0, 28.85), 0.0, Vector2(3.4, 0.8), Color(0.42, 0.34, 0.26))
	var bench := batch_at(i, Vector3(12.4, 0.0, 26.0))
	# Pipe, cut and not, and guns at every stage of being made.
	for k in 9:
		bench.rod(steel, 0.013 + 0.003 * (k % 3), Vector3(11.1 + 0.05 * k, 0.93, 25.66 + 0.055 * k), Vector3(11.75 + 0.08 * ((k * 5) % 7), 0.93, 25.64 + 0.055 * k), true)
	for entry: Array in [["pipe_pistol", 12.5, 26.1, 0.4], ["pipe_pistol", 13.1, 25.8, 2.2], ["rattler", 13.4, 26.3, 1.2], ["slam_gun", 12.6, 26.36, 1.7]]:
		_lay_gun(room, entry[0], Vector3(entry[1], 0.935, entry[2]), entry[3])
	# A rack of the ones that worked.
	bench.box_at(Scenery.wood(Color(0.3, 0.22, 0.14)), Vector3(2.6, 0.12, 0.05), Vector3(10.6, 1.9, 29.2), false)
	for k in 4:
		var gun := Weapons.make_model(["slam_gun", "rattler", "slam_gun", "pipe_pistol"][k])
		gun.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0) * Basis(Vector3.BACK, PI / 2.0), Vector3(9.7 + k * 0.62, 1.62, 29.1))
		room.add_child(gun)
	# A rack of pipe that came out of the walls, and the walls it came out of.
	for k in 14:
		var from := Vector3(16.9 - 0.07 * (k % 5), 0.1 + 0.09 * (k / 5), 22.2 + 0.04 * k)
		batch_at(i, from).rod(steel, 0.03, from, from + Vector3(0.0, 0.02, 3.2), true)
	batch_at(i, Vector3(17.2, 0.0, 25.8)).box_at(MegablockKit.flat(Color(0.02, 0.02, 0.02)), Vector3(0.02, 1.6, 0.5), Vector3(17.24, 1.3, 26.4), false)
	GrimeKit.model(room, "metal_tool_chest", Vector3(8.0, 0.0, 28.7), 180.0)
	GrimeKit.model(room, "tool_cart", Vector3(15.2, 0.0, 27.4), 70.0)
	GrimeKit.model(room, "propane_tank", Vector3(16.8, 0.0, 28.4), 0.0)
	GrimeKit.model(room, "propane_tank", Vector3(16.3, 0.0, 28.7), 50.0)
	GrimeKit.model(room, "metal_stool_01", Vector3(14.4, 0.0, 27.4), 0.0)
	# What it was tested on.
	batch_at(i, Vector3(8.2, 0.0, 22.6)).box(Scenery.wood(Color(0.36, 0.28, 0.2)), Vector3(0.06, 1.9, 0.9), Transform3D(Basis(Vector3.BACK, 0.14), Vector3(8.0, 0.94, 23.0)))
	painted(i, "boyz_bang", Vector3(14.6, 2.0, 29.4), 1.7, 180.0)
	painted(i, "boyz_mark", Vector3(9.4, 1.9, 21.4), 1.8, 0.0)
	painted(i, "boyz_danger", Vector3(17.4, 1.9, 24.2), 2.4, -90.0)
	stash(i, "gunsmith's tin", "A biscuit tin of springs, pins and the bits left over from every gun on this floor. You'd think there'd be fewer.", {"scrap": 4, "pistol_rounds": 8, "copper_coil": 1}, Vector3(8.0, 0.0, 28.6), 1).is_theirs = false
	glow_light(i, Vector3(12.4, 1.9, 26.0), Color(1.0, 0.8, 0.55), 0.8, 4.5)
	hook(i, "atmo_steam_vent", Vector3(16.6, 0.6, 28.0), {"direction": Vector3.UP, "strength": 0.4})


## A gun lying on its side at `at`, turned `turn` round.
static func _lay_gun(parent: Node3D, id: String, at: Vector3, turn: float) -> void:
	var gun := Weapons.make_model(id)
	gun.transform = Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.BACK, PI / 2.0), at)
	parent.add_child(gun)


## x 7.4 .. 15.4, z 29.4 .. 37.4.
func _armoury() -> void:
	var i := index_of("Armoury")
	var room := room_root(i)
	for k in 5:
		MegablockKit.crate(room, Vector3(14.6, 0.0 if k < 3 else 0.62, 30.4 + (k % 3) * 1.5), k * 9.0 - 12.0, ["military", "cargo"][k % 2])
	painted(i, "boyz_shells", Vector3(15.4, 2.35, 32.0), 1.1, -90.0)
	painted(i, "boyz_shells_2", Vector3(12.6, 2.2, 37.4), 1.1, 180.0)
	for k in 4:
		MegablockKit.crate(room, Vector3(11.6 + k * 0.95, 0.0, 36.7), k * 5.0, "plastic")
	GrimeKit.model(room, "worn_metal_rack", Vector3(8.4, 0.0, 36.8), 180.0)
	GrimeKit.model(room, "propane_tank", Vector3(8.0, 0.0, 34.4), 0.0)
	painted(i, "boyz_mark", Vector3(11.2, 1.8, 29.4), 1.8, 0.0)
	painted(i, "boyz_scrap", Vector3(7.4, 1.8, 35.4), 1.8, 90.0)
	# The issue table, with today's on it, and the ones along the wall that
	# somebody's already bled on.
	var batch := batch_at(i, Vector3(11.4, 0.0, 33.6))
	var plank := Scenery.wood(Color(0.3, 0.22, 0.14))
	batch.box_at(plank, Vector3(2.8, 0.06, 0.9), Vector3(11.4, 0.86, 33.6))
	for x: float in [10.3, 12.5]:
		batch.box_at(plank, Vector3(0.08, 0.84, 0.8), Vector3(x, 0.42, 33.6), false)
	for k in 5:
		_lay_gun(room, ["pipe_pistol", "rattler", "pipe_pistol", "slam_gun", "pipe_pistol"][k], Vector3(10.4 + k * 0.5, 0.905, 33.5 + 0.12 * (k % 2)), 1.3 + 0.35 * (k % 3))
	batch.box_at(plank, Vector3(3.4, 0.12, 0.05), Vector3(10.4, 1.9, 37.2), false)
	for k in 5:
		var gun := Weapons.make_model(["slam_gun", "rattler", "slam_gun", "slam_gun", "rattler"][k])
		gun.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0) * Basis(Vector3.BACK, PI / 2.0), Vector3(9.1 + k * 0.62, 1.62, 37.1))
		room.add_child(gun)
	stash(i, "good ones", "A crate marked GOOD ONES. By weight, about half.", {"pipe_pistol": 1, "pistol_rounds": 20, "shotgun_shells": 8}, Vector3(14.4, 0.0, 33.4), 3).is_theirs = false
	stash(i, "other ones", "A crate marked OTHER ONES. They're the ones that didn't go off, waiting to be put in with the good ones.", {"pistol_rounds": 6, "scrap": 3}, Vector3(12.6, 0.0, 36.5)).is_theirs = false


## x -16.6 .. -7.6, z 21.4 .. 29.4. The front's out here too.
func _bunks() -> void:
	var i := index_of("Bunks")
	var room := room_root(i)
	BrutalistKit.sandbags(batch_at(i, Vector3(-11.6, 0.0, 23.0)), Vector3(-13.8, 0.0, 23.0), Vector3(-9.6, 0.0, 23.0), 5)
	for k in 3:
		FurnitureKit.bunk(room, Vector3(-15.8 + k * 2.4, 0.0, 28.3), 180.0, BLANKETS[k], k == 1)
	FurnitureKit.bunk(room, Vector3(-15.5, 0.0, 24.6), 90.0, BLANKETS[3])
	GrimeKit.model(room, "trashbag", Vector3(-8.6, 0.0, 28.8), 20.0)
	GrimeKit.model(room, "plastic_crate_03", Vector3(-9.9, 0.0, 28.6), 12.0)
	painted(i, "boyz_bleed", Vector3(-15.2, 1.9, 21.4), 2.0, 0.0)
	painted(i, "boyz_tag", Vector3(-9.8, 2.1, 29.4), 2.0, 180.0)
	stash(i, "kitbag", "A docker's kitbag with somebody else's name on it, under that somebody else's, and under that yours if you leave it long enough.", {"imperial_kin": 17, "shiv": 1, "ration_bar": 1}, Vector3(-13.6, 0.0, 24.4)).is_theirs = false
	GrimeKit.model(room, "vintage_suitcase", Vector3(-13.6, 0.0, 24.4), 30.0)
	hook(i, "atmo_dust", Vector3(-12.0, 1.6, 25.4), {"extents": world_extents(Vector3(4.3, 1.5, 3.8)), "strength": 1.8})


## x -15.6 .. -7.6, z 29.4 .. 37.4. A crate of the other ones went up in it.
func _flat_17() -> void:
	var i := index_of("Flat3_17")
	var room := room_root(i)
	var rng := RandomNumberGenerator.new()
	rng.seed = 317
	KingsBarrack.broken_wall(self, i, [Vector2(-11.6, 29.8), Vector2(-11.6, 37.2), [Vector2(0.0, 1.4), Vector2(5.8, 7.4)], Color(0.14, 0.13, 0.12), Color(0.2, 0.17, 0.14)], rng)
	var burnt := MegablockKit.flat(Color(0.035, 0.033, 0.03), 0.98)
	for k in 50:
		var at := Vector3(rng.randf_range(-15.2, -8.0), 0.05, rng.randf_range(29.8, 37.0))
		batch_at(i, at).box(burnt, Vector3(rng.randf_range(0.1, 0.9), rng.randf_range(0.03, 0.12), rng.randf_range(0.05, 0.22)), Transform3D(Basis.from_euler(Vector3(0.0, rng.randf() * TAU, rng.randf_range(-0.25, 0.25))), at), false)
	for spot: Vector3 in [Vector3(-13.6, 0.05, 33.4), Vector3(-9.6, 0.052, 35.0)]:
		MegablockKit.decal(room, "scorch", spot, Vector3(4.0, 0.0, 3.8), spot.x * 30.0)
	WarDamage.fire(room, Vector3(-14.6, 0.0, 36.4), 0.5)
	WarDamage.fire(room, Vector3(-9.0, 0.0, 30.3), 0.3)
	stash(i, "melted locker", "The door's run down the front of it like wax and set. There's a gap at the top you could get an arm in.", {"imperial_kin": 22, "brass_lighter": 1}, Vector3(-14.9, 0.0, 31.0)).is_theirs = false
	FurnitureKit.locker_bank(room, Vector3(-15.1, 0.0, 31.0), 90.0, 2, Color(0.12, 0.11, 0.1), 7)
	hook(i, "atmo_dust", Vector3(-11.6, 1.6, 33.4), {"extents": world_extents(Vector3(3.8, 1.5, 3.8)), "strength": 1.8})


func _back_way() -> void:
	var i := index_of("BackWay")
	mark(i, "boyz_mark", Vector3(21.0, 1.7, 26.4), Vector2(1.5, 1.5), 0.0)
	GrimeKit.model(room_root(i), "trashbag", Vector3(20.0, 0.0, 28.8), 40.0)
	var down := index_of("BackWayDown")
	painted(down, "boyz_three", Vector3(25.4, 1.8, 22.0), 2.6, -90.0)
	BrutalistKit.sandbags(batch_at(down, Vector3(23.2, 0.0, 18.2)), Vector3(22.7, 0.0, 18.2), Vector3(23.9, 0.0, 18.2), 4)
	MegablockKit.rubbish_pile(room_root(down), Vector3(24.8, 0.0, 24.6), 0.6, 360)


## x 21.4 .. 29.4, z -1.6 .. 7.4. It's changed hands four times and there's
## nothing left of it to want.
func _west_flat() -> void:
	var i := index_of("WestFlat")
	var room := room_root(i)
	var rng := RandomNumberGenerator.new()
	rng.seed = 319
	KingsBarrack.broken_wall(self, i, [Vector2(21.8, 1.8), Vector2(29.2, 1.8), [Vector2(0.0, 1.2), Vector2(4.4, 7.4)], Color(0.44, 0.36, 0.4), Color(0.4, 0.46, 0.42)], rng)
	var burnt := MegablockKit.flat(Color(0.035, 0.033, 0.03), 0.98)
	batch_at(i, Vector3(27.0, 0.0, 5.4)).box(burnt, Vector3(1.9, 0.5, 0.9), Transform3D(Basis(Vector3.UP, 0.2), Vector3(27.4, 0.25, 5.8)))
	for k in 30:
		var at := Vector3(rng.randf_range(21.9, 29.0), 0.05, rng.randf_range(-1.2, 7.0))
		batch_at(i, at).box(burnt, Vector3(rng.randf_range(0.1, 0.8), rng.randf_range(0.03, 0.1), rng.randf_range(0.05, 0.2)), Transform3D(Basis.from_euler(Vector3(0.0, rng.randf() * TAU, 0.0)), at), false)
	painted(i, "boyz_scrap", Vector3(29.4, 1.7, 4.2), 2.5, -90.0)
	WarDamage.fire(room, Vector3(28.6, 0.0, -0.8), 0.45)
	glow_light(i, Vector3(24.6, 2.3, 4.4), Color(0.6, 0.7, 0.9), 0.7, 6.0, PracticalLight.Kind.FLUORESCENT)
	stash(i, "blown-open safe", "Somebody used too much of whatever they used. A few notes made it.", {"imperial_kin": 12}, Vector3(28.6, 0.0, 6.6)).is_theirs = false
	MegablockKit.crate(room, Vector3(28.6, 0.0, 6.6), 30.0, "military")
	hook(i, "atmo_dust", Vector3(25.4, 1.6, 2.9), {"extents": world_extents(Vector3(3.8, 1.5, 4.3)), "strength": 1.8})


static func _at(pos: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, pos)
