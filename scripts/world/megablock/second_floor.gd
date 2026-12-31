class_name SecondFloor
extends Node3D
## The Floor 2 gallery right round the atrium, made walkable like the first
## floor's (FirstFloor): the floor, the apartment fronts, the railing, the
## Floor 3 gallery overhead, the corner ducts and the riser pipes, and some
## lamps. Tower draws what you see. Floor 2 is its own area behind a
## loading screen (FloorTwo builds this, in place over the block); the
## only way up is the Kronos Kings' stair (KingsStair), whose doors are in
## the west fronts at KingsStair.F2_GAP. The other gaps lead into what the
## Kings hold behind the fronts (KingsQuarter) and to the stair to Floor 3
## (FloorThreeStair). Tower leaves the same gaps in what it draws, and
## FloorTwoFronts fills them while Floor 2 isn't loaded.
##
## Works in the sides' frames (Megablock.side_frame) at the block's own
## heights, like FirstFloor.

const FLOOR_Y := FirstFloor.FLOOR_Y + Megablock.FLOOR_HEIGHT
const EDGE_Z := Megablock.ATRIUM_HALF
const FACADE_Z := FirstFloor.FACADE_Z
const FACADE_THICKNESS := FirstFloor.FACADE_THICKNESS
## Underside of the Floor 3 gallery, the top of the fronts.
const UPPER_Y := FLOOR_Y + Megablock.FLOOR_HEIGHT - 0.5
const LINTEL_Y := FLOOR_Y + 2.5
## Ways through the Floor 2 fronts, by side: x ranges in the side's frame.
const FACADE_OPENINGS: Dictionary = {
	0: [FloorThreeStair.GAP, SouthRows.EAST_WAY, SouthRows.WEST_WAY],
	1: [KingsQuarter.EAST_GATE, KingsQuarter.EAST_DOOR],
	2: [KingsQuarter.NORTH_BREACH, KingsQuarter.NORTH_DOOR],
	3: [KingsStair.F2_GAP],
}


## The openings in a side's Floor 2 fronts, sorted along X.
static func openings(side: int) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for gap: Vector2 in FACADE_OPENINGS.get(side, []):
		result.append(gap)
	result.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	return result


func _ready() -> void:
	for side in 4:
		_build_side(side)


func _build_side(side: int) -> void:
	var root := Node3D.new()
	root.name = "Gallery" + Megablock.SIDE_NAMES[side].capitalize()
	root.transform = Megablock.side_frame(side)
	add_child(root)
	var half := Megablock.ATRIUM_HALF
	var far := FACADE_Z + FACADE_THICKNESS
	var batch := MeshBatch.new()
	# The floor, owning the corner, reaching just past the edge.
	var lip := EDGE_Z - 0.1
	batch.add_solid(Vector3(half + far, 0.5, far - lip), Transform3D(Basis.IDENTITY, Vector3((far - half) / 2.0, FLOOR_Y - 0.25, (lip + far) / 2.0)))
	# The fronts, from the far face of the previous side's to the next
	# corner, cut where a way leads back into the block.
	var gaps := openings(side)
	for span in FirstFloor.spans_between(-FACADE_Z, far, gaps):
		batch.add_solid(Vector3(span.y - span.x, UPPER_Y - FLOOR_Y, 0.5), Transform3D(Basis.IDENTITY, Vector3((span.x + span.y) / 2.0, (FLOOR_Y + UPPER_Y) / 2.0, FACADE_Z + 0.15)))
	for gap in gaps:
		batch.add_solid(Vector3(gap.y - gap.x, UPPER_Y - LINTEL_Y, 0.4), Transform3D(Basis.IDENTITY, Vector3((gap.x + gap.y) / 2.0, (LINTEL_Y + UPPER_Y) / 2.0, FACADE_Z + 0.2)))
	# The Floor 3 gallery's slab, so the camera can't swing up through it.
	batch.add_solid(Vector3(half + far, 0.5, far - EDGE_Z), Transform3D(Basis.IDENTITY, Vector3((far - half) / 2.0, UPPER_Y + 0.25, (EDGE_Z + far) / 2.0)))
	# The railing, solid all along even where a length of it has gone.
	batch.add_solid(Vector3(half * 2.0, 1.4, 0.1), Transform3D(Basis.IDENTITY, Vector3(0.0, FLOOR_Y + 0.7, EDGE_Z + 0.08)))
	# The corner duct and the risers up the fronts (Tower._build_risers).
	batch.add_solid(Vector3(1.4, UPPER_Y - FLOOR_Y, 1.4), Transform3D(Basis.IDENTITY, Vector3(half + 0.4, (FLOOR_Y + UPPER_Y) / 2.0, half + 0.4)))
	var rust_x := -6.5 + side * 1.5
	batch.add_solid(Vector3(0.7, UPPER_Y - FLOOR_Y, 0.7), Transform3D(Basis.IDENTITY, Vector3(rust_x, (FLOOR_Y + UPPER_Y) / 2.0, FACADE_Z - 0.5)))
	batch.add_solid(Vector3(0.9, UPPER_Y - FLOOR_Y, 0.5), Transform3D(Basis.IDENTITY, Vector3(9.75, (FLOOR_Y + UPPER_Y) / 2.0, FACADE_Z - 0.3)))
	batch.build(root, "Gallery", false)
	_dress(root, side)


## Lamps along the gallery, fewer working than downstairs, and litter.
func _dress(root: Node3D, side: int) -> void:
	var fittings := MeshBatch.new()
	for x: float in [-10.0, 0.0, 10.0]:
		# Every third tube's dead, the Kings' side runs red.
		if (side * 3 + int(x / 10.0) + 4) % 3 == 0:
			continue
		var light := OmniLight3D.new()
		light.name = "GalleryLamp"
		light.light_color = Color(1.0, 0.35, 0.25) if side == KingsStair.SIDE else Color(0.95, 0.72, 0.45)
		light.light_energy = 1.0
		light.omni_range = 7.0
		light.position = Vector3(x - side * 1.1, FLOOR_Y + 3.0, FACADE_Z - 0.8)
		root.add_child(PracticalLight.make(light, PracticalLight.Kind.FLUORESCENT if (side + int(x > 0.0)) % 2 == 0 else PracticalLight.Kind.STEADY))
		# A caged tube under the slab overhead.
		var at := Transform3D(Basis.IDENTITY, Vector3(x - side * 1.1, UPPER_Y - 0.08, FACADE_Z - 0.8))
		fittings.box(MegablockKit.metal_panel(Color(0.25, 0.24, 0.22)), Vector3(1.3, 0.06, 0.2), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 0.0)), false)
		fittings.box(MegablockKit.glow(light.light_color.lightened(0.3), 1.6), Vector3(1.2, 0.05, 0.08), at, false)
	fittings.build(root, "Lamps", false)
	MegablockKit.litter(root, Vector3(-12.0 + side * 6.0, FLOOR_Y, 19.4), 1.6, 14, 1720 + side)
	MegablockKit.decal(root, ["oil", "dirt", "puddle", "dirt"][side], Vector3(8.0 - side * 4.0, FLOOR_Y, 19.6), Vector3(2.4, 0.0, 1.6), side * 55.0)
