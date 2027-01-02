class_name DagboreDepot
extends Node3D
## Dagbore Depot 9: where crew carriers unload and hands are sent on to
## wherever they're wanted. Loaded as its own area behind the carrier ride
## (DagboreShift). A long concrete muster hall: the carrier bay by the way
## in, the stores cage on the left, the head of Deep Shaft 7 at the far end,
## and down the right-hand wall the doors to Dagbore's other sites: Foundry 9
## (FoundryShift), which is taking hands, and the rest waiting on vacancies.
##
## Rurik Vetch (CrewBoss) meets you off the carrier and walks you to the
## stores for a pick, then on to the cage (or an apron, and the foundry door).
##
## Local layout, in metres: x ±HALF, z 0 (the way in) to -DEPTH.

const AREA := "dagbore_depot"
const TITLE := "Dagbore Depot 9"
const SUBTITLE := "Sector 14 // Cargo spine // Labour muster"
const GROUP := "dagbore_depot"
const HALF := 12.0
const DEPTH := 34.0
const HEIGHT := 8.4
const CARRIER := Vector3(-5.6, 0.0, -6.0)
const ARRIVAL := Vector3(-2.4, 0.1, -9.8)
const BOSS := Vector3(-1.4, 0.0, -12.4)
const STORES_Z := -16.0
const STORES_X := -7.6
const CAGE_AT := Vector3(0.0, 0.0, -30.4)
const BOSS_AT_STORES := Vector3(-5.2, 0.0, -14.0)
const BOSS_AT_CAGE := Vector3(-2.3, 0.0, -26.6)
const BOSS_AT_FOUNDRY := Vector3(8.6, 0.0, -4.9)
const FOUNDRY_DOOR := Vector3(HALF - 1.0, 0.0, -7.0)
## The other sites: [line id, z, what's on the door].
const DOORS: Array = [["foundry", -7.0, "FOUNDRY 9"], ["haulage", -13.0, "CARGO SPINE"], ["slag", -19.0, "EAST TIP"], ["watch", -25.0, "GATES & STORES"]]

var boss: CrewBoss
var stores: DagboreSpot
var cage: DagboreSpot
var ride_home: DagboreSpot
var foundry: DagboreSpot

var _shift: DagboreShift


static func find(tree: SceneTree) -> DagboreDepot:
	return tree.get_first_node_in_group(GROUP) as DagboreDepot if tree else null


func _init() -> void:
	name = "DagboreDepot"


func _ready() -> void:
	add_to_group(GROUP)
	_shift = DagboreShift.find(get_tree())
	_build_hall()
	_build_carrier_bay()
	_build_stores()
	_build_doors()
	_build_headframe()
	_build_muster()
	_build_lights()
	_add_people()


func arrival() -> Transform3D:
	# Off the carrier, or out of the foundry or the cage.
	if FoundryShift.flag("foundry_up"):
		return global_transform * Transform3D(Basis(Vector3.UP, PI / 2.0), FOUNDRY_DOOR + Vector3(-1.4, 0.1, 0.0))
	if DagboreShift.flag("shaft_up"):
		return global_transform * Transform3D(Basis(Vector3.UP, PI), CAGE_AT + Vector3(0.0, 0.1, 2.6))
	return global_transform * Transform3D(Basis(Vector3.UP, -0.35), ARRIVAL)


## Vetch walks on to wherever you're wanted next.
func escort() -> void:
	var points: Array[Vector3] = []
	if FoundryShift.flag("foundry_kit"):
		points = [to_global(Vector3(1.0, 0.0, -9.0)), to_global(BOSS_AT_FOUNDRY)]
	elif DagboreShift.flag("shaft_kit"):
		points = [to_global(Vector3(-3.0, 0.0, -20.0)), to_global(BOSS_AT_CAGE)]
	else:
		points = [to_global(BOSS_AT_STORES)]
	boss.lead(points)


## Where to go next (world space), for the quest's waypoint.
func next_position() -> Vector3:
	if FoundryShift.on_line():
		if FoundryShift.flag("foundry_paid"):
			return ride_home.marker_position()
		return foundry.marker_position() if FoundryShift.flag("foundry_kit") else stores.marker_position()
	if DagboreShift.owes_word():
		return boss.global_position + Vector3.UP * 1.5
	return cage.marker_position() if DagboreShift.flag("shaft_kit") else stores.marker_position()


# --- The hall --------------------------------------------------------------------

func _build_hall() -> void:
	var concrete := MegablockKit.concrete()
	var steel := MegablockKit.metal_panel(Color(0.33, 0.32, 0.3))
	var bronze := MegablockKit.metal_panel(Color(0.42, 0.28, 0.15))
	# In bays, so no one mesh takes more lamps than the web renderer allows.
	var bays := 4
	var bay := DEPTH / bays
	for i in bays:
		var z := -bay * (i + 0.5)
		var batch := MeshBatch.new()
		batch.box(MegablockKit.concrete_floor(), Vector3(HALF * 2.0, 0.4, bay), _at(0.0, -0.2, z))
		batch.box(concrete, Vector3(HALF * 2.0, 0.4, bay), _at(0.0, HEIGHT + 0.2, z))
		for s: float in [-1.0, 1.0]:
			batch.box(concrete, Vector3(0.4, HEIGHT, bay), _at(s * (HALF + 0.2), HEIGHT / 2.0, z))
			batch.box(bronze, Vector3(0.05, 1.3, bay), _at(s * (HALF - 0.02), 0.65, z), false)
			batch.box(steel, Vector3(0.7, HEIGHT, 0.7), _at(s * (HALF - 0.35), HEIGHT / 2.0, z - bay / 2.0 + 0.35))
			batch.box(steel, Vector3(0.2, 0.3, bay), _at(s * 7.0, HEIGHT - 1.5, z), false)
		# Roof trusses across.
		batch.box(steel, Vector3(HALF * 2.0, 0.35, 0.3), _at(0.0, HEIGHT - 0.7, z), false)
		batch.box(steel, Vector3(HALF * 2.0, 0.2, 0.3), _at(0.0, HEIGHT - 1.8, z), false)
		for k in 8:
			var x := -HALF + 1.5 + k * 3.0
			batch.rod(steel, 0.06, Vector3(x - 1.4, HEIGHT - 1.75, z), Vector3(x, HEIGHT - 0.75, z))
			batch.rod(steel, 0.06, Vector3(x, HEIGHT - 0.75, z), Vector3(x + 1.4, HEIGHT - 1.75, z))
		batch.build(self, "Bay%d" % i)
	var ends := MeshBatch.new()
	for z: float in [0.2, -DEPTH - 0.2]:
		ends.box(concrete, Vector3(HALF * 2.0 + 0.8, HEIGHT, 0.4), _at(0.0, HEIGHT / 2.0, z))
	# The way hands walk, painted on the floor, from the bay to the cage.
	var paint := MegablockKit.flat(Color(0.62, 0.42, 0.1), 0.85)
	for run: Array in [[-3.6, -9.0, -13.0], [-3.6, -18.5, -26.0]]:
		for x: float in [0.0, 1.5]:
			ends.box(paint, Vector3(0.1, 0.006, absf(run[2] - run[1])), _at(run[0] + x, 0.004, (run[1] + run[2]) / 2.0), false)
	ends.build(self, "Ends")
	MegablockKit.decal(self, "oil", Vector3(-5.6, 0.0, -9.8), Vector3(3.4, 0.0, 2.6), 15.0)
	MegablockKit.decal(self, "dirt", Vector3(1.0, 0.0, -20.0), Vector3(6.0, 0.0, 5.0), 40.0)
	MegablockKit.decal(self, "puddle", Vector3(6.4, 0.0, -21.8), Vector3(2.6, 0.0, 1.8), 0.0)
	MegablockKit.litter(self, Vector3(4.0, 0.0, -10.0), 6.0, 30, 909)


## The carrier backed in at the roll door, and the way home on it.
func _build_carrier_bay() -> void:
	CrewCarrier.build(self, CARRIER, 180.0, false)
	var batch := MeshBatch.new()
	var shutter := MegablockKit.metal_panel(Color(0.36, 0.34, 0.3))
	for k in 14:
		batch.box(shutter, Vector3(5.4, 0.34, 0.12), Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(CARRIER.x, 0.2 + k * 0.36, -0.12)), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(6.2, 0.4, 0.3), _at(CARRIER.x, 5.4, -0.15), false)
	for s: float in [-1.0, 1.0]:
		batch.box(MegablockKit.hazard_stripes(), Vector3(0.4, 5.4, 0.3), _at(CARRIER.x + s * 2.9, 2.7, -0.15), false)
	batch.build(self, "RollDoor")
	ride_home = DagboreSpot.new()
	ride_home.name = "RideHome"
	ride_home.verb = "Ride"
	ride_home.label = "Carrier home"
	ride_home.size = Vector3(2.0, 2.2, 2.2)
	ride_home.position = Vector3(CARRIER.x + 2.3, 0.0, -3.4)
	ride_home.use = func(player: Node) -> void: _shift.ride_home(player)
	add_child(ride_home)
	_sign("HAPPY HEIGHTS\nRETURNING HANDS", Vector3(CARRIER.x + 4.6, 2.4, -0.03), 180.0, 60)
	GrimeKit.model(self, "old_tyre", Vector3(-10.8, 0.0, -1.6), 0.0)
	GrimeKit.model(self, "old_tyre", Vector3(-10.7, 0.22, -1.7), 50.0, 1.0, false)
	MegablockKit.barrel(self, Vector3(-10.9, 0.0, -3.2), 20.0)
	MegablockKit.barrel(self, Vector3(-10.8, 0.0, -4.1), 80.0)


## The stores: a caged corner with a hatch, racks of picks and lamps.
func _build_stores() -> void:
	var batch := MeshBatch.new()
	var steel := MegablockKit.metal_panel(Color(0.3, 0.3, 0.28))
	var mesh := MegablockKit.railing_mesh()
	var x0 := -HALF
	var width := STORES_X - x0
	var z0 := STORES_Z + 3.2
	var z1 := STORES_Z - 3.2
	batch.bevel_box(FurnitureKit.paint(Color(0.42, 0.28, 0.14)), Vector3(0.7, 1.05, 6.4), _at(STORES_X, 0.525, STORES_Z), 0.03)
	batch.box(steel, Vector3(0.9, 0.06, 6.5), _at(STORES_X, 1.08, STORES_Z), false)
	for z: float in [z0, z1]:
		batch.box(steel, Vector3(width, 1.0, 0.12), _at(x0 + width / 2.0, 0.5, z))
		batch.quad(mesh, Vector2(width, 2.4), _at(x0 + width / 2.0, 2.2, z), Color.WHITE, true)
		batch.add_solid(Vector3(width, 2.4, 0.08), _at(x0 + width / 2.0, 2.2, z))
	# Mesh over the counter, with a hatch left open in the middle.
	var side_on := Basis(Vector3.UP, PI / 2.0)
	for s: float in [-1.0, 1.0]:
		batch.quad(mesh, Vector2(2.3, 2.3), Transform3D(side_on, Vector3(STORES_X, 2.25, STORES_Z + s * 2.05)), Color.WHITE, true)
		batch.box(steel, Vector3(0.12, 2.4, 0.12), _at(STORES_X, 2.3, STORES_Z + s * 0.9), false)
	batch.box(steel, Vector3(0.14, 0.14, 6.5), _at(STORES_X, 3.42, STORES_Z), false)
	batch.box(steel, Vector3(0.12, 0.12, 1.9), _at(STORES_X, 2.6, STORES_Z), false)
	for z: float in [z0, z1]:
		batch.box(steel, Vector3(0.14, 3.4, 0.14), _at(STORES_X, 1.7, z), false)
	batch.build(self, "Stores")
	# Picks hung along the back wall, and a shelf of lamps.
	var rack := Node3D.new()
	rack.name = "PickRack"
	add_child(rack)
	for i in 9:
		var hung := Node3D.new()
		hung.position = Vector3(-HALF + 0.12, 1.5, STORES_Z - 2.4 + i * 0.6)
		hung.rotation_degrees = Vector3(0.0, 0.0, 180.0 if i % 2 == 0 else 176.0)
		rack.add_child(hung)
		if i != 4:
			PickWork.build(hung)
	var lamps := MeshBatch.new()
	lamps.box(steel, Vector3(0.4, 0.05, 5.6), _at(-HALF + 0.25, 2.3, STORES_Z), false)
	for i in 10:
		MineWorkings._lamp_on_floor(lamps, Vector3(-HALF + 0.28, 2.325, STORES_Z - 2.5 + i * 0.55))
	lamps.build(self, "LampShelf", false)
	GrimeKit.model(self, "steel_frame_shelves_01", Vector3(-10.0, 0.0, z1 + 0.5), 0.0)
	_sign("STORES\nALL ISSUE ON CREDIT", Vector3(STORES_X + 0.08, 3.85, STORES_Z), 90.0, 64)
	stores = DagboreSpot.new()
	stores.name = "StoresHatch"
	stores.verb = "Draw"
	stores.label = "Apron and gloves" if FoundryShift.on_line() else "Lamp and pick"
	stores.size = Vector3(1.8, 2.2, 2.4)
	stores.position = Vector3(STORES_X + 1.2, 0.0, STORES_Z)
	stores.marker = Vector3(-0.9, 1.3, 0.0)
	stores.use = func(player: Node) -> void:
		if FoundryShift.on_line():
			FoundryShift.find(get_tree()).draw_kit(player)
		else:
			_shift.draw_kit(player)
	add_child(stores)


## Doors to the other sites. The lamp's green over one you can go through.
func _build_doors() -> void:
	var steel := MegablockKit.metal_panel(Color(0.3, 0.3, 0.29))
	var leaf := MegablockKit.metal_panel(Color(0.38, 0.27, 0.17))
	var batch := MeshBatch.new()
	for door: Array in DOORS:
		var z: float = door[1]
		batch.box(leaf, Vector3(0.16, 3.2, 2.8), _at(HALF - 0.08, 1.6, z), false)
		for k in 3:
			batch.box(steel, Vector3(0.08, 0.14, 2.7), _at(HALF - 0.18, 0.7 + k * 0.95, z), false)
		for s: float in [-1.0, 1.0]:
			batch.box(steel, Vector3(0.5, 3.5, 0.3), _at(HALF - 0.2, 1.75, z + s * 1.55), false)
		batch.box(steel, Vector3(0.5, 0.35, 3.4), _at(HALF - 0.2, 3.4, z), false)
		var hiring := DagboreLabour.is_open(door[0])
		var lit := hiring and FoundryShift.on_line()
		batch.box(MegablockKit.glow(Color(0.3, 1.0, 0.3) if lit else Color(1.0, 0.16, 0.06), 3.0), Vector3(0.06, 0.12, 0.5), _at(HALF - 0.47, 3.4, z), false)
		_sign(door[2], Vector3(HALF - 0.04, 4.35, z), -90.0, 80)
		if hiring:
			_sign("HANDS WANTED", Vector3(HALF - 0.04, 3.88, z), -90.0, 34, Color(0.5, 1.0, 0.45))
			_build_foundry_door()
			continue
		_sign(DagboreLabour.PENDING.to_upper(), Vector3(HALF - 0.04, 3.88, z), -90.0, 34, Color(1.0, 0.34, 0.14))
		var way := AreaDoor.new()
		way.name = "Way_" + door[0]
		way.label = "Try the %s door" % String(door[2]).capitalize()
		way.locked_message = "%s. The lamp over the door stays red." % DagboreLabour.PENDING
		way.position = Vector3(HALF - 0.7, 0.0, z)
		way.size = Vector3(1.4, 2.4, 2.6)
		add_child(way)
	batch.build(self, "SiteDoors", false)


func _build_foundry_door() -> void:
	foundry = DagboreSpot.new()
	foundry.name = "FoundryDoor"
	foundry.verb = "Go through to"
	foundry.label = "Foundry 9"
	foundry.size = Vector3(1.8, 2.4, 2.6)
	foundry.position = FOUNDRY_DOOR
	foundry.marker = Vector3(0.6, 1.5, 0.0)
	foundry.use = func(player: Node) -> void: FoundryShift.find(get_tree()).go_in(player)
	add_child(foundry)


## The head of the shaft: the cage under its frame, the wheel turning over
## it, and the board that says who's down.
func _build_headframe() -> void:
	var batch := MeshBatch.new()
	var steel := MegablockKit.rusted_metal()
	var dark := MegablockKit.metal_panel(Color(0.22, 0.21, 0.2))
	for s: float in [-1.0, 1.0]:
		batch.box(steel, Vector3(0.35, HEIGHT - 0.6, 0.35), _at(s * 2.4, (HEIGHT - 0.6) / 2.0, CAGE_AT.z + 1.7))
		batch.box(steel, Vector3(0.3, HEIGHT, 0.3), Transform3D(Basis(Vector3.BACK, s * 0.28), Vector3(s * 3.6, 3.5, CAGE_AT.z + 1.2)), false)
		batch.rod(steel, 0.07, Vector3(s * 2.4, 3.3, CAGE_AT.z + 1.7), Vector3(-s * 2.4, 5.4, CAGE_AT.z + 1.7))
		# Kerbs and railings that funnel hands to the gate.
		batch.box(dark, Vector3(0.1, 1.05, 3.4), _at(s * 1.75, 0.52, CAGE_AT.z + 3.6))
	batch.box(steel, Vector3(5.4, 0.4, 0.4), _at(0.0, 5.6, CAGE_AT.z + 1.7), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(4.6, 0.5, 0.42), _at(0.0, 3.35, CAGE_AT.z + 1.72), false)
	batch.bevel_box(dark, Vector3(5.3, 1.0, 0.1), _at(0.0, 4.35, CAGE_AT.z + 1.94), 0.03, false)
	batch.box(MegablockKit.concrete(), Vector3(9.0, HEIGHT, 0.3), _at(0.0, HEIGHT / 2.0, CAGE_AT.z - 2.0))
	batch.rod(dark, 0.05, Vector3(0.0, 3.6, CAGE_AT.z), Vector3(0.0, HEIGHT - 1.2, CAGE_AT.z))
	batch.build(self, "Headframe")
	var wheel := KitSpinner.new()
	wheel.name = "WindingWheel"
	wheel.position = Vector3(0.0, 6.6, CAGE_AT.z + 1.75)
	wheel.turns_per_second = 0.18
	add_child(wheel)
	var spokes := MeshBatch.new()
	for i in 24:
		var a := TAU * i / 24.0
		var b := TAU * (i + 1) / 24.0
		spokes.rod(steel, 0.08, Vector3(cos(a), sin(a), 0.0) * 1.15, Vector3(cos(b), sin(b), 0.0) * 1.15)
		if i % 4 == 0:
			spokes.rod(steel, 0.045, Vector3.ZERO, Vector3(cos(a), sin(a), 0.0) * 1.12)
	spokes.cylinder(dark, 0.2, 0.3, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), true, false, 14)
	spokes.build(wheel, "Wheel")
	build_cage(self, CAGE_AT, false, 3.2)
	_sign("DEEP SHAFT 7", Vector3(0.0, 4.35, CAGE_AT.z + 2.0), 0.0, 116)
	var out := DagboreShift.shifts()
	FurnitureKit.wall_screen(self, Vector3(-7.4, 3.2, -DEPTH + 0.06), 0.0, Vector2(4.6, 2.3), Color(1.0, 0.6, 0.22),
		"DEEP SHAFT 7      DOWN   UP\nCREW 4 ............ 32   28\nCREW 5 ............ 32   23\nCREW 6 ............ 32   20\nBRANNICK'S ........ 32   --\nCREW %d ........... 01   %s" % [8 + out, "--"], 0.0032)
	DagboreEmblem.relief(self, Vector3(7.4, 4.0, -DEPTH + 0.2), 1.7, 0.0, 0.03)
	cage = DagboreSpot.new()
	cage.name = "CageDown"
	cage.verb = "Ride"
	cage.label = "Cage down"
	cage.size = Vector3(2.6, 2.4, 2.6)
	cage.position = CAGE_AT + Vector3(0.0, 0.0, 0.4)
	cage.use = func(player: Node) -> void: _shift.ride_down(player)
	add_child(cage)


## A shaft cage standing open toward +Z (or -Z, `down_there`): a lattice
## box with a plate roof and a lamp in it.
static func build_cage(parent: Node3D, pos: Vector3, down_there: bool, _headroom: float) -> void:
	var root := Node3D.new()
	root.name = "Cage"
	root.position = pos
	root.rotation.y = PI if down_there else 0.0
	parent.add_child(root)
	var batch := MeshBatch.new()
	var steel := MegablockKit.metal_panel(Color(0.36, 0.26, 0.17))
	var bar := MegablockKit.metal_panel(Color(0.28, 0.27, 0.26))
	batch.box(MegablockKit.floor_grate(), Vector3(2.8, 0.04, 2.8), _at(0.0, 0.02, 0.0), false)
	batch.box(steel, Vector3(2.9, 0.12, 2.9), _at(0.0, 2.95, 0.0))
	for x: float in [-1.4, 1.4]:
		for z: float in [-1.4, 1.4]:
			batch.box(steel, Vector3(0.12, 2.95, 0.12), _at(x, 1.47, z))
	for s: float in [-1.0, 1.0]:
		batch.add_solid(Vector3(0.08, 2.9, 2.8), _at(s * 1.4, 1.45, 0.0))
		for k in 10:
			batch.box(bar, Vector3(0.03, 2.9, 0.03), _at(s * 1.4, 1.45, -1.25 + k * 0.28), false)
		batch.box(bar, Vector3(0.05, 0.08, 2.8), _at(s * 1.4, 1.05, 0.0), false)
	batch.add_solid(Vector3(2.8, 2.9, 0.08), _at(0.0, 1.45, -1.4))
	for k in 10:
		batch.box(bar, Vector3(0.03, 2.9, 0.03), _at(-1.25 + k * 0.28, 1.45, -1.4), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(2.8, 0.12, 0.13), _at(0.0, 2.85, 1.41), false)
	batch.box(MegablockKit.glow(Color(1.0, 0.7, 0.36), 4.0), Vector3(0.6, 0.05, 0.14), _at(0.0, 2.87, 0.0), false)
	batch.build(root, "Cage")
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.7, 0.4)
	lamp.light_energy = 1.2
	lamp.omni_range = 4.5
	lamp.position = Vector3(0.0, 2.4, 0.2)
	root.add_child(lamp)


func _build_muster() -> void:
	for i in 3:
		FurnitureKit.bench(self, Vector3(5.4, 0.0, -12.0 - i * 2.4), 0.0, 2.6)
	FurnitureKit.locker_bank(self, Vector3(HALF - 0.35, 0.0, -10.0), -90.0, 3, Color(0.42, 0.32, 0.2), 401)
	FurnitureKit.locker_bank(self, Vector3(HALF - 0.35, 0.0, -14.2), -90.0, 3, Color(0.42, 0.32, 0.2), 404)
	MegablockKit.crate(self, Vector3(9.6, 0.0, -2.2), 10.0)
	MegablockKit.crate(self, Vector3(8.2, 0.0, -1.8), -14.0)
	MegablockKit.crate(self, Vector3(9.1, 1.0, -2.0), 35.0)
	GrimeKit.model(self, "tool_cart", Vector3(3.0, 0.0, -2.4), 25.0)
	for x: float in [-4.6, 4.6]:
		FurnitureKit.banner(self, Vector3(x, 7.4, -DEPTH + 0.1), 0.0, Color(0.35, 0.16, 0.06), Color(0.85, 0.6, 0.28), 1.3, 3.4)
	_sign("THE FIRE OF INDUSTRY WAITS FOR NO MAN", Vector3(3.6, 6.3, -0.03), 180.0, 74)


func _build_lights() -> void:
	for spot: Vector3 in [Vector3(-5.0, 6.2, -5.5), Vector3(5.0, 6.2, -7.5), Vector3(-5.0, 6.2, -15.5), Vector3(5.0, 6.2, -17.0), Vector3(-4.6, 6.2, -25.5), Vector3(5.2, 6.2, -26.0)]:
		FurnitureKit.pendant_lamp(self, Vector3(spot.x, HEIGHT - 0.9, spot.z), 1.3, Color(1.0, 0.76, 0.48), 5.5, 12.5)
	var hatch := OmniLight3D.new()
	hatch.light_color = Color(1.0, 0.8, 0.55)
	hatch.light_energy = 1.2
	hatch.omni_range = 5.0
	hatch.position = Vector3(-9.6, 2.9, STORES_Z)
	add_child(hatch)


# --- People ------------------------------------------------------------------------

func _add_people() -> void:
	boss = CrewBoss.new()
	boss.name = "Vetch"
	boss.dialogue_id = "crew_boss_depot"
	boss.position = BOSS_AT_CAGE + Vector3(-0.4, 0.0, 1.2) if DagboreShift.flag("shaft_up") else (BOSS_AT_CAGE if DagboreShift.flag("shaft_kit") else BOSS)
	if FoundryShift.flag("foundry_kit"):
		boss.position = BOSS_AT_FOUNDRY
	add_child(boss)
	boss.face(to_global(FOUNDRY_DOOR) if FoundryShift.flag("foundry_kit") else to_global(CAGE_AT if DagboreShift.flag("shaft_up") else ARRIVAL))
	# The storeman, behind his hatch.
	var storeman := _person("depot_pike", "Ambrose Pike", "Storeman", "depot_stores", Vector3(-9.0, 0.0, STORES_Z), Vector3(0.0, 1.5, STORES_Z), 404, 0.75)
	storeman.idle = "Idle_Hands_On_Hips"
	storeman.look["gear"] = [["apron", Color(0.3, 0.22, 0.15)]]
	storeman.faction = "dagbore"
	add_child(storeman)
	# Hands waiting for a site that isn't calling.
	var waiting: Array = [[Vector3(4.6, 0.0, -11.1), Vector3(6.0, 1.5, -10.6), 51, 0.4], [Vector3(6.0, 0.0, -10.4), Vector3(4.6, 1.5, -11.1), 77, 0.6], [Vector3(8.4, 0.0, -20.6), Vector3(12.0, 2.0, -19.0), 93, 0.25]]
	for i in waiting.size():
		var hand := _person("depot_hand_%d" % i, "Hand", "Waiting hand", "depot_hand", waiting[i][0], waiting[i][1], waiting[i][2], waiting[i][3])
		add_child(hand)
	for s: float in [-1.0, 1.0]:
		var guard := DagboreGuard.new()
		guard.name = "DepotGuard%d" % int(s + 1.0)
		guard.npc_id = "depot_guard_%d" % int(s + 1.0)
		guard.display_name = "Warden Stroud" if s < 0.0 else "Warden Gant"
		guard.dialogue_id = "depot_guard"
		guard.position = Vector3(s * 3.9, 0.0, CAGE_AT.z + 3.4)
		add_child(guard)
		guard.model.snap_facing(Vector3.BACK)
		guard.face(to_global(Vector3(s * 3.4, 1.5, -5.0)))


func _person(id: String, shown: String, role: String, dialogue: String, pos: Vector3, facing: Vector3, rng_seed: int, age: float) -> Npc:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var person := Npc.new()
	person.name = id.to_pascal_case()
	person.npc_id = id
	person.display_name = shown
	person.role = role
	person.dialogue_id = dialogue
	person.anchored = true
	person.position = pos
	person.look = NpcCast.random_look(rng)
	person.look["face"] = NpcCast.face_for({"seed": rng_seed, "age": age})
	person.look["outfit"] = ["male_worksuit01", "toigo_ankle_boots_male", "jujube_newsboy_cap"]
	person.voice = {"pitch": rng.randf_range(92.0, 135.0), "vowels": "aeo", "rasp": 0.3, "rate": 0.95}
	person.ready.connect(func() -> void: person.face(to_global(facing)), CONNECT_ONE_SHOT)
	return person


# --- Helpers -----------------------------------------------------------------------

static func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))


func _sign(text: String, pos: Vector3, rot_y_deg: float, font_size: int, color := Color(1.0, 0.78, 0.45)) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = MenuStyle.font(800)
	label.font_size = font_size
	label.pixel_size = 0.005
	label.modulate = color
	label.outline_size = 0
	label.double_sided = false
	label.position = pos
	label.rotation_degrees.y = rot_y_deg
	add_child(label)
