class_name ThirdFloor
extends Node3D
## The Floor 3 gallery right round the atrium, made walkable like the second
## floor's (SecondFloor): the floor, the apartment fronts, the railing, the
## Floor 4 gallery overhead, the corner ducts and the riser pipes. Tower draws
## what you see, and leaves the same gaps in the fronts (openings()).
## FloorThree builds this, in place over the block.
##
## Two gangs shoot at each other across the shaft from here, so the railing's
## on a layer of its own: it stops people, and not bullets.

const FLOOR_Y := SecondFloor.FLOOR_Y + Megablock.FLOOR_HEIGHT
const EDGE_Z := SecondFloor.EDGE_Z
const FACADE_Z := SecondFloor.FACADE_Z
## Underside of the Floor 4 gallery, the top of the fronts.
const UPPER_Y := FLOOR_Y + Megablock.FLOOR_HEIGHT - 0.5
const LINTEL_Y := FLOOR_Y + 2.5
## Railings that shots go through. The player's always stopped by it.
const RAIL_LAYER := 1 << 12
## Ways through the Floor 3 fronts, by side: x ranges in the side's frame.
const FACADE_OPENINGS: Dictionary = {
	0: [KingsFront.STAIR_GATE, KingsFront.REDOUBT_BREACH, KingsFront.FLAT_BREACH, KingsFront.AID_DOOR],
	1: EastRows.WAYS,
	2: [BoyzFront.LINE_GATE, BoyzFront.LINE_BREACH, BoyzFront.WORKSHOP_DOOR, BoyzFront.BUNKS_BREACH],
	3: [BoyzFront.STAIR_GATE, BoyzFront.WEST_BREACH] + WestRows.WAYS,
}


## The openings in a side's Floor 3 fronts, sorted along X.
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
	var half := EDGE_Z
	var far := FACADE_Z + SecondFloor.FACADE_THICKNESS
	var tall := UPPER_Y - FLOOR_Y
	var middle := (FLOOR_Y + UPPER_Y) / 2.0
	var batch := MeshBatch.new()
	# The floor, owning the corner, reaching just past the edge.
	var lip := half - 0.1
	batch.add_solid(Vector3(half + far, 0.5, far - lip), _at(Vector3((far - half) / 2.0, FLOOR_Y - 0.25, (lip + far) / 2.0)))
	var gaps := openings(side)
	for span in FirstFloor.spans_between(-FACADE_Z, far, gaps):
		batch.add_solid(Vector3(span.y - span.x, tall, 0.5), _at(Vector3((span.x + span.y) / 2.0, middle, FACADE_Z + 0.15)))
	for gap in gaps:
		batch.add_solid(Vector3(gap.y - gap.x, UPPER_Y - LINTEL_Y, 0.4), _at(Vector3((gap.x + gap.y) / 2.0, (LINTEL_Y + UPPER_Y) / 2.0, FACADE_Z + 0.2)))
	# The Floor 4 gallery's slab, so the camera can't swing up through it.
	batch.add_solid(Vector3(half + far, 0.5, far - half), _at(Vector3((far - half) / 2.0, UPPER_Y + 0.25, (half + far) / 2.0)))
	# The corner duct and the risers up the fronts (Tower._build_risers).
	batch.add_solid(Vector3(1.4, tall, 1.4), _at(Vector3(half + 0.4, middle, half + 0.4)))
	batch.add_solid(Vector3(0.7, tall, 0.7), _at(Vector3(-6.5 + side * 1.5, middle, FACADE_Z - 0.5)))
	batch.add_solid(Vector3(0.9, tall, 0.5), _at(Vector3(9.75, middle, FACADE_Z - 0.3)))
	batch.build(root, "Gallery", false)
	var rail := StaticBody3D.new()
	rail.name = "Railing"
	rail.collision_layer = RAIL_LAYER
	rail.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(half * 2.0, 1.4, 0.1)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, FLOOR_Y + 0.7, half + 0.08)
	rail.add_child(collision)
	root.add_child(rail)


static func _at(pos: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, pos)
