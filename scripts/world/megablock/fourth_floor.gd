class_name FourthFloor
extends Node3D
## The Floor 4 gallery right round the atrium, made walkable like the floors'
## below (ThirdFloor): the floor, the apartment fronts, the railing, the
## Floor 5 gallery overhead, the corner ducts and the riser pipes, and the
## skybridge Tower hangs across the shaft here. Tower draws it, and leaves the
## same gaps in the fronts (openings()). FloorFour builds this, in place over
## the block.

const FLOOR_Y := ThirdFloor.FLOOR_Y + Megablock.FLOOR_HEIGHT
const EDGE_Z := SecondFloor.EDGE_Z
const FACADE_Z := SecondFloor.FACADE_Z
const UPPER_Y := FLOOR_Y + Megablock.FLOOR_HEIGHT - 0.5
const LINTEL_Y := FLOOR_Y + 2.5
const TALL := UPPER_Y - FLOOR_Y
## Ways through the Floor 4 fronts, by side: x ranges in the side's frame.
const FACADE_OPENINGS: Dictionary = {
	0: [SouthDeck.EAST_WAY, SouthDeck.WEST_WAY, SouthDeck.SCHOOL_DOOR],
	1: [EastDeck.AIR_GATE, EastDeck.STAIR_GATE],
	2: [NorthDeck.MESS_GATE, NorthDeck.FUSE_GATE],
	3: [WestDeck.STAIR_GATE, WestDeck.HOME_BREACH, WestDeck.WATER_GATE],
}
## The skybridge (Tower._build_bridge()): from the west gallery to the east,
## its middle at this z in the world, and how much of its width you can walk.
const BRIDGE_Z := 7.575
const BRIDGE_WIDE := 4.0


## The openings in a side's Floor 4 fronts, sorted along X.
static func openings(side: int) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for gap: Vector2 in FACADE_OPENINGS.get(side, []):
		result.append(gap)
	result.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	return result


## The bridge's x range in a side's frame, or nothing.
static func bridge_gap(side: int) -> Vector2:
	match side:
		1:
			return Vector2(-BRIDGE_Z - 1.75, -BRIDGE_Z + 1.75)
		3:
			return Vector2(BRIDGE_Z - 1.75, BRIDGE_Z + 1.75)
	return Vector2.ZERO


func _ready() -> void:
	for side in 4:
		_build_side(side)
	_build_bridge()


func _build_side(side: int) -> void:
	var root := Node3D.new()
	root.name = "Gallery" + Megablock.SIDE_NAMES[side].capitalize()
	root.transform = Megablock.side_frame(side)
	add_child(root)
	var half := EDGE_Z
	var far := FACADE_Z + SecondFloor.FACADE_THICKNESS
	var middle := (FLOOR_Y + UPPER_Y) / 2.0
	var batch := MeshBatch.new()
	# The floor, owning the corner, reaching just past the edge.
	var lip := half - 0.1
	batch.add_solid(Vector3(half + far, 0.5, far - lip), _at(Vector3((far - half) / 2.0, FLOOR_Y - 0.25, (lip + far) / 2.0)))
	var gaps := openings(side)
	for span in FirstFloor.spans_between(-FACADE_Z, far, gaps):
		batch.add_solid(Vector3(span.y - span.x, TALL, 0.5), _at(Vector3((span.x + span.y) / 2.0, middle, FACADE_Z + 0.15)))
	for gap in gaps:
		batch.add_solid(Vector3(gap.y - gap.x, UPPER_Y - LINTEL_Y, 0.4), _at(Vector3((gap.x + gap.y) / 2.0, (LINTEL_Y + UPPER_Y) / 2.0, FACADE_Z + 0.2)))
	# The Floor 5 gallery's slab, so the camera can't swing up through it.
	batch.add_solid(Vector3(half + far, 0.5, far - half), _at(Vector3((far - half) / 2.0, UPPER_Y + 0.25, (half + far) / 2.0)))
	# The corner duct and the risers up the fronts (Tower._build_risers).
	batch.add_solid(Vector3(1.4, TALL, 1.4), _at(Vector3(half + 0.4, middle, half + 0.4)))
	batch.add_solid(Vector3(0.7, TALL, 0.7), _at(Vector3(-6.5 + side * 1.5, middle, FACADE_Z - 0.5)))
	batch.add_solid(Vector3(0.9, TALL, 0.5), _at(Vector3(9.75, middle, FACADE_Z - 0.3)))
	# The railing, open where the bridge comes in.
	var bridge := bridge_gap(side)
	var ways: Array[Vector2] = []
	if bridge != Vector2.ZERO:
		ways.append(bridge)
	for span in FirstFloor.spans_between(-half, half, ways):
		batch.add_solid(Vector3(span.y - span.x, 1.4, 0.1), _at(Vector3((span.x + span.y) / 2.0, FLOOR_Y + 0.7, half + 0.08)))
	batch.build(root, "Gallery", false)


## The deck, and what stops you walking off it.
func _build_bridge() -> void:
	var batch := MeshBatch.new()
	batch.add_solid(Vector3(EDGE_Z * 2.0 + 0.4, 0.6, BRIDGE_WIDE), _at(Vector3(0.0, FLOOR_Y - 0.3, BRIDGE_Z)))
	for s: float in [-1.0, 1.0]:
		batch.add_solid(Vector3(EDGE_Z * 2.0, 1.5, 0.12), _at(Vector3(0.0, FLOOR_Y + 0.75, BRIDGE_Z + s * (BRIDGE_WIDE / 2.0 - 0.1))))
	batch.build(self, "Bridge", false)


static func _at(pos: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, pos)
