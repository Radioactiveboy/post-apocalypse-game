class_name DarkGallery
extends Node3D
## The Floor 4 gallery (FloorFour): the Boyz' corner of it, lamps lit and
## sandbagged, and the other three quarters, which isn't. Between them is the
## weld, across it in two places. There's a door in the west one that only
## opens from the wrong side.
##
## Built in each side's own frame, y 0 the gallery floor.

## [decal, x, y, width].
const MARKS: Array = [
	[["night_rows", 8.3, 1.8, 1.6], ["night_let_us", -8.6, 1.6, 2.2], ["night_hush", 14.6, 1.7, 1.9], ["night_tallies", -15.2, 1.5, 2.2]],
	[["night_air", 1.4, 1.9, 1.9], ["night_dont_run", 12.4, 1.6, 1.9], ["night_five", -9.6, 1.8, 1.8], ["night_scratches", 16.6, 1.2, 1.7]],
	[["boyz_mark", 5.2, 1.8, 1.7], ["night_boyz_home", 11.6, 1.8, 2.8], ["night_ears", -6.4, 1.7, 1.7], ["night_sealed", -10.6, 1.8, 2.4], ["night_light", -15.2, 1.8, 1.8]],
	[["boyz_tag", -14.4, 1.8, 2.8], ["night_plant", -7.3, 1.9, 1.6], ["night_water", 11.0, 1.8, 1.6], ["night_stand_still", 17.4, 1.6, 1.8]],
]
## Where the Boyz' own lamps are, by side: x.
const LIT: Dictionary = {2: [12.6, 3.2, -6.0], 3: [-15.0, -8.6]}
const DARK: Dictionary = {0: [15.0, 1.0, -11.6], 1: [14.0, -2.0, -13.0], 2: [-17.6], 3: [2.4, 14.0]}

## The way back through the weld.
var door: PlantDoor


func _ready() -> void:
	position.y = FourthFloor.FLOOR_Y
	for side in 4:
		var root := Node3D.new()
		root.name = "Dark" + Megablock.SIDE_NAMES[side].capitalize()
		root.transform = Megablock.side_frame(side)
		add_child(root)
		_grime(root, side)
		_lamps(root, side)
		for entry: Array in MARKS[side]:
			MegablockKit.wall_decal(root, entry[0], Vector3(entry[1], entry[2], FourthFloor.FACADE_Z - 0.014), RoomGrid.painted_size(entry[0], entry[3]), 180.0)
	_welds()
	_fall()
	_bridge()


func _side(side: int) -> Node3D:
	return get_node("Dark" + Megablock.SIDE_NAMES[side].capitalize())


func _grime(root: Node3D, side: int) -> void:
	var face := FourthFloor.FACADE_Z
	var edge := FourthFloor.EDGE_Z
	var tall := FourthFloor.TALL
	var gaps := FourthFloor.openings(side)
	var batch := MeshBatch.new()
	for span in FirstFloor.spans_between(-face, face, gaps):
		var from := span.x
		while from < span.y - 0.01:
			var to := minf(from + 4.0, span.y)
			FloorGrime.coat_wall(batch, Vector2(to - from, tall), Transform3D(Basis(Vector3.UP, PI), Vector3((from + to) / 2.0, tall / 2.0, face - 0.012)), Color.WHITE, true)
			from = to
	for k in 9:
		var x := -edge + edge * (k + 0.5) / 4.0 if k < 8 else (edge + face) / 2.0
		var wide := edge / 4.0 if k < 8 else face - edge
		FloorGrime.coat_floor(batch, Vector2(wide, face - edge), Vector3(x, 0.006, (edge + face) / 2.0), true)
		FloorGrime.coat_ceiling(batch, Vector2(wide, face - edge), Vector3(x, tall, (edge + face) / 2.0), true)
	for gap in gaps:
		FloorGrime.threshold(batch, gap, face)
	batch.build(root, "Grime", false)
	FloorGrime.strew_under(root, Rect2(-edge, edge + 0.3, edge * 2.0, face - edge - 0.6), 60, 4960 + side)


func _lamps(root: Node3D, side: int) -> void:
	for x: float in LIT.get(side, []):
		var light := OmniLight3D.new()
		light.name = "GalleryLamp"
		light.light_color = Color(1.0, 0.72, 0.4)
		light.light_energy = 1.3
		light.omni_range = 7.5
		light.position = Vector3(x, 2.9, FourthFloor.FACADE_Z - 0.9)
		root.add_child(PracticalLight.make(light, PracticalLight.Kind.STEADY))
		GrimeKit.cage_lamp(root, Vector3(x, 3.1, FourthFloor.FACADE_Z - 0.9), Color(1.0, 0.72, 0.4))
	for x: float in DARK.get(side, []):
		var lamp := PlantLamp.new()
		lamp.circuit = "light"
		lamp.color = Color(0.9, 0.34, 0.2)
		lamp.energy = 0.55
		lamp.reach = 6.5
		lamp.faulty = true
		lamp.position = Vector3(x, 3.3, 19.8)
		root.add_child(lamp)


func _welds() -> void:
	var across := func(x: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(x, 0.0, 0.0))
	var edge := FourthFloor.EDGE_Z - 0.5
	var face := FourthFloor.FACADE_Z
	var tall := FourthFloor.TALL
	var north := MeshBatch.new()
	PlantKit.weld(north, across.call(NorthDeck.WELD_X), edge, face, tall, 441)
	BrutalistKit.razor_wire(north, Vector3(NorthDeck.WELD_X + 0.4, 2.6, edge), Vector3(NorthDeck.WELD_X + 0.4, 2.7, face), 0.3)
	BrutalistKit.sandbags(north, Vector3(NorthDeck.WELD_X + 2.4, 0.0, 18.6), Vector3(NorthDeck.WELD_X + 2.4, 0.0, 19.9), 4)
	north.build(_side(2), "Weld", false)
	var west := MeshBatch.new()
	var door_from := WestDeck.WELD_DOOR_Z - 0.6
	PlantKit.weld(west, across.call(WestDeck.WELD_X), edge, door_from, tall, 442)
	PlantKit.weld(west, across.call(WestDeck.WELD_X), door_from + 1.2, face, tall, 443)
	west.box_at(FloorGrime.iron(Color(0.34, 0.33, 0.32)), Vector3(0.14, tall - 2.2, 1.3), Vector3(WestDeck.WELD_X, 2.2 + (tall - 2.2) / 2.0, WestDeck.WELD_DOOR_Z))
	BrutalistKit.sandbags(west, Vector3(WestDeck.WELD_X - 2.6, 0.0, 18.6), Vector3(WestDeck.WELD_X - 2.6, 0.0, 19.6), 4)
	west.build(_side(3), "Weld", false)
	door = PlantDoor.new()
	door.name = "WeldDoor"
	door.wide = 1.2
	door.tall = 2.2
	door.label = "Lift the bar"
	# On the dark side of the plate, sliding out over it towards the rail.
	door.transform = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(WestDeck.WELD_X + 0.4, 0.0, WestDeck.WELD_DOOR_Z))
	_side(3).add_child(door)
	# What's written on it is on a sheet of its own: the plates are all angles.
	for spot: Array in [[2, NorthDeck.WELD_X, 90.0, "night_sealed"], [2, NorthDeck.WELD_X, -90.0, "night_let_us"], [3, WestDeck.WELD_X, -90.0, "night_ears"]]:
		var out := signf(spot[2])
		var size := RoomGrid.painted_size(spot[3], 1.5)
		var sheet := MeshBatch.new()
		sheet.box_at(FloorGrime.iron(Color(0.3, 0.29, 0.28)), Vector3(0.03, size.y + 0.16, size.x + 0.12), Vector3(spot[1] + out * 0.285, 1.55, 19.0), false)
		sheet.build(_side(spot[0]), "Sheet", false)
		MegablockKit.wall_decal(_side(spot[0]), spot[3], Vector3(spot[1] + out * 0.31, 1.55, 19.0), size, spot[2])


## The Floor 5 gallery, in pieces, on this one.
func _fall() -> void:
	var batch := MeshBatch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 451
	var concrete := MegablockKit.concrete()
	var mid := (SouthDeck.FALL.x + SouthDeck.FALL.y) / 2.0
	for slab: Array in [[Vector3(3.0, 0.45, 3.4), Vector3(mid - 0.2, 1.5, 19.6), Vector3(0.1, 0.2, 0.75)], [Vector3(2.4, 0.45, 2.6), Vector3(mid + 0.9, 1.0, 19.2), Vector3(-0.3, 0.5, -0.9)], [Vector3(2.0, 0.4, 2.2), Vector3(mid, 2.7, 20.0), Vector3(0.5, 0.1, 0.3)]]:
		batch.box(concrete, slab[0], Transform3D(Basis.from_euler(slab[2]), slab[1]), false)
	for k in 46:
		var size := rng.randf_range(0.15, 0.7)
		var at := Vector3(mid + rng.randf_range(-2.1, 2.1), 0.0, rng.randf_range(18.3, 21.0))
		at.y = maxf(0.9 - absf(at.x - mid) * 0.5, 0.06) * rng.randf()
		batch.box(concrete, Vector3(size, size * 0.7, size * 0.8), Transform3D(Basis.from_euler(Vector3(rng.randf() * 3.0, rng.randf() * 3.0, rng.randf() * 3.0)), at), false)
	for k in 9:
		var from := Vector3(mid + rng.randf_range(-1.6, 1.6), rng.randf_range(0.8, 2.6), rng.randf_range(18.4, 20.8))
		batch.rod(MegablockKit.rusted_metal(), 0.014, from, from + Vector3(rng.randf_range(-0.8, 0.8), rng.randf_range(0.1, 0.8), rng.randf_range(-0.5, 0.5)))
	batch.add_solid(Vector3(SouthDeck.FALL.y - SouthDeck.FALL.x, FourthFloor.TALL, FourthFloor.FACADE_Z - FourthFloor.EDGE_Z + 0.5), Transform3D(Basis.IDENTITY, Vector3(mid, FourthFloor.TALL / 2.0, 19.4)))
	batch.build(_side(0), "Fall", false)


## Rails along the skybridge, where Tower's only got panels.
func _bridge() -> void:
	var batch := MeshBatch.new()
	var steel := MegablockKit.metal_panel(Color(0.4, 0.38, 0.35))
	var long := FourthFloor.EDGE_Z
	for s: float in [-1.0, 1.0]:
		var z := FourthFloor.BRIDGE_Z + s * 1.94
		for k in 13:
			batch.box_at(steel, Vector3(0.07, 1.1, 0.07), Vector3(-long + k * long / 6.0, 0.55, z), false)
		batch.box_at(steel, Vector3(long * 2.0, 0.07, 0.09), Vector3(0.0, 1.1, z), false)
		batch.box_at(steel, Vector3(long * 2.0, 0.04, 0.05), Vector3(0.0, 0.6, z), false)
	FloorGrime.coat_floor(batch, Vector2(long * 2.0, FourthFloor.BRIDGE_WIDE), Vector3(0.0, 0.006, FourthFloor.BRIDGE_Z))
	batch.build(self, "Bridge", false)
