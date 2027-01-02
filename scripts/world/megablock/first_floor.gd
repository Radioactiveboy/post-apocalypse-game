class_name FirstFloor
extends Node3D
## The first-floor gallery (balcony) right round the atrium, made walkable:
## Tower only draws it, so this adds the collision on all four sides (the
## gallery floor, the apartment fronts, the railing and the second-floor
## gallery overhead, plus the big corner ducts and riser pipes) and a few
## lamps. The fronts are cut open wherever a way leads back into the block,
## listed in FACADE_OPENINGS, and Tower leaves the same gaps in what it draws.
##
## Behind the fronts on the north-east, FirstFloorBackways builds the
## service corridors and rooms the north and east openings lead into.
##
## Works in the sides' frames (Megablock.side_frame): local +Z looks out
## from the atrium, the gallery runs z EDGE_Z .. FACADE_Z, and each side
## owns the corner on its +X end, like Tower.

const FLOOR_Y := Megablock.CEILING + Megablock.CEILING_THICKNESS
const EDGE_Z := Megablock.ATRIUM_HALF
## Where the apartment fronts stand (Tower.facade_z).
const FACADE_Z := 21.2
const FACADE_THICKNESS := 0.4
## Underside of the second-floor gallery, which is also the top of the fronts.
const UPPER_Y := FLOOR_Y + Megablock.FLOOR_HEIGHT - 0.5
## Height of the lintel over every opening in the fronts.
const LINTEL_Y := FLOOR_Y + 2.5
## The ways into FirstFloorBackways' service corridors, through the east
## fronts (where flat 1-07 would be) and the north fronts near the corner.
const SERVICE_EAST := Vector2(6.4, 9.4)
const SERVICE_NORTH := Vector2(-13.4, -10.4)
## Ways through the apartment fronts, by side: x ranges in the side's frame.
## Side 1 (east): the east stair's passage, and the way into the service
## corridors where flat 1-07 would be. Side 2 (north): the corridors' other
## way in, near the north-east corner. Side 3 (west): the Kronos Kings'
## toll gate onto their stair up to Floor 2.
const FACADE_OPENINGS: Dictionary = {
	1: [Vector2(EastStair.B_X.x - EastStair.WALL, EastStair.B_X.y + EastStair.WALL), SERVICE_EAST],
	2: [SERVICE_NORTH],
	3: [KingsStair.FRONT_GAP],
}

var _steel: Material


## The openings in a side's first-floor fronts, sorted along X.
static func openings(side: int) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for gap: Vector2 in FACADE_OPENINGS.get(side, []):
		result.append(gap)
	result.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	return result


## `from`..`to` along X with the `gaps` taken out.
static func spans_between(from: float, to: float, gaps: Array[Vector2]) -> Array[Vector2]:
	var spans: Array[Vector2] = []
	var cursor := from
	for gap in gaps:
		if gap.x > cursor:
			spans.append(Vector2(cursor, gap.x))
		cursor = maxf(cursor, gap.y)
	if to > cursor:
		spans.append(Vector2(cursor, to))
	return spans


func _ready() -> void:
	_steel = MegablockKit.metal_panel(Color(0.4, 0.38, 0.35))
	for side in 4:
		_build_side(side)
	var backways := FirstFloorBackways.new()
	backways.name = "Backways"
	add_child(backways)


func _build_side(side: int) -> void:
	var root := Node3D.new()
	root.name = "Gallery" + Megablock.SIDE_NAMES[side].capitalize()
	root.transform = Megablock.side_frame(side)
	add_child(root)
	var half := Megablock.ATRIUM_HALF
	var batch := MeshBatch.new()
	# The floor, owning the corner, reaching just past the edge to take in
	# the fascia strip.
	var lip := EDGE_Z - 0.1
	var far := FACADE_Z + FACADE_THICKNESS
	batch.add_solid(Vector3(half + far, 0.5, far - lip), Transform3D(Basis.IDENTITY, Vector3((far - half) / 2.0, FLOOR_Y - 0.25, (lip + far) / 2.0)))
	# The fronts, full height up to the gallery overhead, standing 0.1 m
	# proud to take in the sills and door frames. Like Tower's they run
	# from the far face of the previous side's fronts to the next corner.
	var gaps := openings(side)
	var wall_from := -FACADE_Z
	var wall_to := FACADE_Z + FACADE_THICKNESS
	for span in spans_between(wall_from, wall_to, gaps):
		batch.add_solid(Vector3(span.y - span.x, UPPER_Y - FLOOR_Y, 0.5), Transform3D(Basis.IDENTITY, Vector3((span.x + span.y) / 2.0, (FLOOR_Y + UPPER_Y) / 2.0, FACADE_Z + 0.15)))
	for gap in gaps:
		batch.add_solid(Vector3(gap.y - gap.x, UPPER_Y - LINTEL_Y, 0.4), Transform3D(Basis.IDENTITY, Vector3((gap.x + gap.y) / 2.0, (LINTEL_Y + UPPER_Y) / 2.0, FACADE_Z + 0.2)))
	# The second-floor gallery's slab, so the camera can't swing up through it.
	batch.add_solid(Vector3(half + far, 0.5, far - EDGE_Z), Transform3D(Basis.IDENTITY, Vector3((far - half) / 2.0, UPPER_Y + 0.25, (EDGE_Z + far) / 2.0)))
	# The railing, solid all along even where a length of it has gone.
	batch.add_solid(Vector3(half * 2.0, 1.4, 0.1), Transform3D(Basis.IDENTITY, Vector3(0.0, FLOOR_Y + 0.7, EDGE_Z + 0.08)))
	# The corner duct (Tower._build_risers) stands on this side's corner.
	batch.add_solid(Vector3(1.4, UPPER_Y - FLOOR_Y, 1.4), Transform3D(Basis.IDENTITY, Vector3(half + 0.4, (FLOOR_Y + UPPER_Y) / 2.0, half + 0.4)))
	# The risers up the fronts: one fat rusty pipe and a pair of thin ones.
	var rust_x := -6.5 + side * 1.5
	batch.add_solid(Vector3(0.7, UPPER_Y - FLOOR_Y, 0.7), Transform3D(Basis.IDENTITY, Vector3(rust_x, (FLOOR_Y + UPPER_Y) / 2.0, FACADE_Z - 0.5)))
	batch.add_solid(Vector3(0.9, UPPER_Y - FLOOR_Y, 0.5), Transform3D(Basis.IDENTITY, Vector3(9.75, (FLOOR_Y + UPPER_Y) / 2.0, FACADE_Z - 0.3)))
	# Frames round the openings, but the stairs dress their own.
	for gap in gaps:
		if (side == EastStair.SIDE and gap.x < 0.0) or side == KingsStair.SIDE:
			continue
		_door_frame(batch, gap)
		_sign(root, gap, "SERVICE WAY 1-%s" % Megablock.SIDE_NAMES[side].left(1))
	batch.build(root, "Gallery", false)
	_dress(root, side)
	_foul(root, side)


## Steel posts and a hazard-striped lintel round a way through the fronts.
func _door_frame(batch: MeshBatch, gap: Vector2) -> void:
	var fz := FACADE_Z - 0.03
	var dark := MegablockKit.metal_panel(Color(0.22, 0.21, 0.2))
	for x: float in [gap.x - 0.1, gap.y + 0.1]:
		batch.box(dark, Vector3(0.2, LINTEL_Y - FLOOR_Y, 0.5), Transform3D(Basis.IDENTITY, Vector3(x, (FLOOR_Y + LINTEL_Y) / 2.0, fz + 0.2)), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(gap.y - gap.x + 0.4, 0.2, 0.5), Transform3D(Basis.IDENTITY, Vector3((gap.x + gap.y) / 2.0, LINTEL_Y + 0.1, fz + 0.2)), false)


## A stencilled sign over an opening, facing the gallery.
func _sign(root: Node3D, gap: Vector2, text: String) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 40
	label.pixel_size = 0.005
	label.outline_size = 0
	label.modulate = Color(0.95, 0.82, 0.55)
	label.position = Vector3((gap.x + gap.y) / 2.0, LINTEL_Y + 0.55, FACADE_Z - 0.06)
	label.rotation.y = PI
	root.add_child(label)


## Lamps along the gallery (the east one has the stair's), and a bench,
## a planter and some litter against the fronts, kept off the doors.
func _dress(root: Node3D, side: int) -> void:
	if side != EastStair.SIDE:
		for x: float in [-10.0, 10.0]:
			var light := OmniLight3D.new()
			light.name = "GalleryLamp"
			light.light_color = Color(1.0, 0.72, 0.42) if side != 3 else Color(0.8, 0.9, 0.85)
			light.light_energy = 1.1
			light.omni_range = 7.5
			light.position = Vector3(x + side * 1.3, FLOOR_Y + 3.0, FACADE_Z - 0.8)
			root.add_child(PracticalLight.make(light, PracticalLight.Kind.FLUORESCENT if (side + int(x > 0.0)) % 2 == 0 else PracticalLight.Kind.STEADY))
	var junk: Array = [
		# [x, kind] in front of the window halves (Tower's units are 4 m
		# apart, window at +0.9 from the unit centre, door at -0.9).
		[-15.1 + side * 4.0, "litter"], [-3.1 + side * 4.0, "bench"], [12.9 - side * 4.0, "planter"],
	]
	for entry: Array in junk:
		var x: float = entry[0]
		if _blocks_a_door(side, x):
			continue
		var pos := Vector3(x, FLOOR_Y, FACADE_Z - 0.6)
		match entry[1]:
			"bench":
				FurnitureKit.bench(root, pos + Vector3(0.0, 0.0, 0.15), 180.0, 1.6)
			"planter":
				FurnitureKit.planter(root, pos + Vector3(0.0, 0.0, 0.2), 180.0, 1.4, false, 60 + side)
			_:
				MegablockKit.litter(root, pos + Vector3(0.0, 0.0, -0.6), 1.2, 12, 940 + side * 3 + int(x))
	MegablockKit.decal(root, ["dirt", "oil", "puddle", "dirt"][side], Vector3(-6.0 + side * 3.0, FLOOR_Y, 19.6), Vector3(2.4, 0.0, 1.6), side * 40.0)


## Rust and bolts on the ironwork, cables under the slab overhead, and what's
## been dropped along the foot of the fronts, as on Floor 2.
func _foul(root: Node3D, side: int) -> void:
	var deck := Node3D.new()
	deck.name = "Grime"
	deck.position.y = FLOOR_Y
	root.add_child(deck)
	GalleryIron.dress(deck, side, false, 26.0)
	var tall := UPPER_Y - FLOOR_Y
	var batch := MeshBatch.new()
	FloorGrime.sling(batch, Vector3(-17.0, tall - 0.06, FACADE_Z - 0.9), Vector3(0.0, tall - 0.06, FACADE_Z - 0.6), 0.06, 3)
	FloorGrime.sling(batch, Vector3(0.0, tall - 0.06, FACADE_Z - 0.6), Vector3(17.0, tall - 0.06, FACADE_Z - 1.0), 0.05, 4)
	batch.build(deck, "Cables", false)
	FloorGrime.strew_under(deck, Rect2(-EDGE_Z, EDGE_Z + 0.3, EDGE_Z * 2.0, FACADE_Z - EDGE_Z - 0.4), 70, 3140 + side, 0.0, 14.0)


## True if junk at `x` would stand in front of an opening or a flat's door.
func _blocks_a_door(side: int, x: float) -> bool:
	for gap in openings(side):
		if x > gap.x - 1.2 and x < gap.y + 1.2:
			return true
	for entry: Dictionary in Apartments.units():
		if Apartments.side_of(entry) == side and absf(float(entry["x"]) - x) < 1.2:
			return true
	return false
