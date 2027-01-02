class_name BlockStair
extends Node3D
## The block's own staircase, the same on every floor: the one the Kings have
## walled off from Floor 1 to Floor 2 (KingsStair), to its sizes and in its
## finish, for the floors above to build in a room of their own. Up the right
## to a half landing, and back up the left, over your own head, to a landing
## with a pair of doors in the front wall. 3 to 4 is FloorFourStair, 4 to 5 is
## in EastDeck.
##
## x 0 is the middle of the hall, z 0 the foot of both flights with +Z leading
## into the block, and y 0 the floor:
##   entry      z front .. 0 at 0
##   flight A   x A_X, z 0 (0) .. LANDING_Z (MID_Y)
##   flight B   x B_X, z LANDING_Z (MID_Y) .. 0 (TOP_Y)
##   top        z front .. 0 at TOP_Y (and over flight A's foot)
## The room it's in wants to be HEIGHT high. What's between its walls and the
## hall's gets filled in.

const TOP_Y := KingsStair.TOP_Y - KingsStair.FLOOR_Y
const MID_Y := TOP_Y / 2.0
const HEIGHT := KingsStair.ROOF_Y - KingsStair.FLOOR_Y
const HALL_X := KingsStair.HALL_X
const A_X := KingsStair.A_X
const B_X := KingsStair.B_X
const STEPS := KingsStair.STEPS
const RISE := MID_Y / STEPS
const TREAD := KingsStair.TREAD
const LANDING_Z := TREAD * STEPS
const TOP_A_END := KingsStair.TOP_A_END - KingsStair.FOOT_Z
## The way in, and the doors at the top, both in the front wall.
const GATE := KingsStair.OPENING
const DOOR := KingsStair.F2_DOOR
const LINTEL := KingsStair.LINTEL
## How thick the hall's own skin is over the front wall: the doors stand back
## in it.
const FRONT_THICK := 0.2

## The faces of the room's walls: left and right (x), front and back (z).
var room := Rect2(-3.25, -3.85, 6.5, 9.7)
## Another way in, through the wall on flight A's side: its z range.
var side_way := Vector2.ZERO
## What the doors are painted.
var paint := Color(0.36, 0.3, 0.26)
## The height of the floor in the world, which the grime goes by.
var ground := 0.0

var _concrete: Material
var _steel: Material
var _dark: Material


func _ready() -> void:
	_concrete = finish(ground)
	_steel = MegablockKit.metal_panel(Color(0.4, 0.38, 0.35))
	_dark = MegablockKit.metal_panel(Color(0.2, 0.19, 0.18))
	_hall()
	_flights()
	_top_landing()


## The concrete KingsStair's made of (MegablockKit.old_gallery()), for a floor
## at `height`.
static func finish(height: float) -> ShaderMaterial:
	return FloorGrime.solid("block_stair_%d" % roundi(height * 10.0), height, 3.3, {"paint": Color(0.33, 0.27, 0.14)})


## Inside face of the front wall.
func front() -> float:
	return room.position.y + FRONT_THICK


## In front of the doors at the top.
func top() -> Vector3:
	return Vector3((DOOR.x + DOOR.y) / 2.0, TOP_Y, front() + 0.6)


## Where you walk, from just inside the gate up to the doors.
func way_up() -> Array[Vector3]:
	var a := (A_X.x + A_X.y) / 2.0
	var b := (B_X.x + B_X.y) / 2.0
	return [
		Vector3(0.0, 0.0, front() + 0.5), Vector3(a, 0.0, -0.3), Vector3(a, MID_Y, LANDING_Z + 0.9),
		Vector3(b, MID_Y, LANDING_Z + 0.9), Vector3(b, TOP_Y, -0.3), top(),
	]


func _hall() -> void:
	var batch := MeshBatch.new()
	var back := room.end.y
	# The side walls, out to the room's own.
	for s: float in [-1.0, 1.0]:
		var inner := HALL_X.x if s < 0.0 else HALL_X.y
		var outer := room.position.x if s < 0.0 else room.end.x
		var thick := absf(outer - inner)
		var x := (inner + outer) / 2.0
		var way := side_way if s < 0.0 else Vector2.ZERO
		if way == Vector2.ZERO:
			batch.box_at(_concrete, Vector3(thick, HEIGHT, room.size.y), Vector3(x, HEIGHT / 2.0, room.get_center().y))
			continue
		for span: Vector2 in [Vector2(room.position.y, way.x), Vector2(way.y, back)]:
			batch.box_at(_concrete, Vector3(thick, HEIGHT, span.y - span.x), Vector3(x, HEIGHT / 2.0, (span.x + span.y) / 2.0))
		batch.box_at(_concrete, Vector3(thick, HEIGHT - LINTEL, way.y - way.x), Vector3(x, (HEIGHT + LINTEL) / 2.0, (way.x + way.y) / 2.0))
		batch.box_at(MegablockKit.hazard_stripes(), Vector3(0.05, 0.2, way.y - way.x), Vector3(inner + 0.02, LINTEL + 0.1, (way.x + way.y) / 2.0), false)
	# Over the front wall, round the gate below and the doors above.
	var mid_z := room.position.y + FRONT_THICK / 2.0
	for level: Array in [[0.0, TOP_Y, GATE], [TOP_Y, HEIGHT, DOOR]]:
		var gap: Vector2 = level[2]
		var tall: float = level[1] - level[0]
		for span: Vector2 in [Vector2(HALL_X.x, gap.x), Vector2(gap.y, HALL_X.y)]:
			batch.box_at(_concrete, Vector3(span.y - span.x, tall, FRONT_THICK), Vector3((span.x + span.y) / 2.0, level[0] + tall / 2.0, mid_z))
		batch.box_at(_concrete, Vector3(gap.y - gap.x, tall - LINTEL, FRONT_THICK), Vector3((gap.x + gap.y) / 2.0, level[0] + LINTEL + (tall - LINTEL) / 2.0, mid_z))
	batch.box_at(MegablockKit.hazard_stripes(), Vector3(GATE.y - GATE.x, 0.02, 0.3), Vector3(0.0, 0.035, room.position.y + 0.05), false)
	# Ribs up the side walls.
	for x: float in [HALL_X.x + 0.06, HALL_X.y - 0.06]:
		var z := front() + 0.9
		while z < back - 0.4:
			var foot := 0.1
			if x < 0.0 and z > side_way.x - 0.2 and z < side_way.y + 0.2:
				foot = TOP_Y
			batch.box_at(_concrete, Vector3(0.12, HEIGHT - 0.1 - foot, 0.22), Vector3(x, (HEIGHT - 0.1 + foot) / 2.0, z), false)
			z += 1.6
	# The dead space under flight B.
	batch.box_at(_concrete, Vector3(B_X.y - B_X.x, MID_Y, 0.2), Vector3((B_X.x + B_X.y) / 2.0, MID_Y / 2.0, 0.1))
	doors(batch, Transform3D(Basis.IDENTITY, Vector3((DOOR.x + DOOR.y) / 2.0, TOP_Y, room.position.y + 0.06)), paint, FRONT_THICK - 0.06)
	batch.add_solid(Vector3(DOOR.y - DOOR.x, LINTEL, 0.1), Transform3D(Basis.IDENTITY, Vector3((DOOR.x + DOOR.y) / 2.0, TOP_Y + LINTEL / 2.0, room.position.y + 0.1)))
	batch.build(self, "Hall")


func _flights() -> void:
	var batch := MeshBatch.new()
	var stripes := MegablockKit.hazard_stripes()
	# Each solid to the floor.
	for flight: Array in [[A_X, 0.0, 0.0, 1.0], [B_X, MID_Y, LANDING_Z, -1.0]]:
		var x: float = (flight[0].x + flight[0].y) / 2.0
		var wide: float = flight[0].y - flight[0].x
		var foot: float = flight[1]
		var from: float = flight[2]
		var way: float = flight[3]
		for k in STEPS:
			var tall := foot + RISE * (k + 1)
			batch.box_at(_concrete, Vector3(wide, tall, TREAD), Vector3(x, tall / 2.0, from + way * TREAD * (k + 0.5)), false)
			batch.box_at(stripes, Vector3(wide, 0.03, 0.05), Vector3(x, tall + 0.005, from + way * (TREAD * k + 0.025)), false)
		_ramp(batch, Vector3(x, foot, from), Vector3(x, foot + MID_Y, from + way * LANDING_Z), wide)
	var width := HALL_X.y - HALL_X.x
	var deep := room.end.y - LANDING_Z
	batch.box_at(_concrete, Vector3(width, MID_Y, deep), Vector3(0.0, MID_Y / 2.0, LANDING_Z + deep / 2.0))
	batch.box_at(MegablockKit.floor_grate(), Vector3(width, 0.02, deep), Vector3(0.0, MID_Y + 0.011, LANDING_Z + deep / 2.0), false)
	# The spine between them, and a parapet on it beside flight B.
	var spine := B_X.x - A_X.y
	batch.box_at(_concrete, Vector3(spine, TOP_Y, LANDING_Z), Vector3(0.0, TOP_Y / 2.0, LANDING_Z / 2.0))
	batch.box_at(_concrete, Vector3(spine, 1.0, LANDING_Z - TOP_A_END), Vector3(0.0, TOP_Y + 0.5, (TOP_A_END + LANDING_Z) / 2.0))
	_rail(batch, Vector3(A_X.x + 0.12, 0.0, 0.0), Vector3(A_X.x + 0.12, MID_Y, LANDING_Z), -1.0)
	_rail(batch, Vector3(B_X.y - 0.12, MID_Y, LANDING_Z), Vector3(B_X.y - 0.12, TOP_Y, 0.0), 1.0)
	batch.rod(_steel, 0.035, Vector3(0.0, TOP_Y + 1.0, TOP_A_END), Vector3(0.0, TOP_Y + 1.0, LANDING_Z))
	batch.build(self, "Flights")


func _top_landing() -> void:
	var batch := MeshBatch.new()
	for part: Array in [[HALL_X.x, B_X.x, TOP_A_END], [B_X.x, B_X.y, 0.0]]:
		var deep: float = part[2] - room.position.y
		batch.box_at(_concrete, Vector3(part[1] - part[0], 0.35, deep), Vector3((part[0] + part[1]) / 2.0, TOP_Y - 0.175, part[2] - deep / 2.0))
	batch.box_at(MegablockKit.hazard_stripes(), Vector3(B_X.x - HALL_X.x, 0.15, 0.05), Vector3((HALL_X.x + B_X.x) / 2.0, TOP_Y - 0.3, TOP_A_END + 0.02), false)
	# The railing over the stairwell.
	var z := TOP_A_END - 0.05
	batch.rod(_steel, 0.035, Vector3(HALL_X.x, TOP_Y + 1.05, z), Vector3(0.0, TOP_Y + 1.05, z))
	for x: float in [HALL_X.x + 0.4, -1.5, -0.2]:
		batch.box_at(_steel, Vector3(0.06, 1.05, 0.06), Vector3(x, TOP_Y + 0.52, z), false)
	batch.quad(MegablockKit.railing_mesh(), Vector2(-HALL_X.x, 0.9), Transform3D(Basis.IDENTITY, Vector3(HALL_X.x / 2.0, TOP_Y + 0.5, z)), Color.WHITE, true)
	batch.add_solid(Vector3(-HALL_X.x, 1.1, 0.1), Transform3D(Basis.IDENTITY, Vector3(HALL_X.x / 2.0, TOP_Y + 0.55, z)))
	batch.build(self, "TopLanding")


## The pair of plated doors a stair comes out by, like the ones onto Floor 2
## (KingsStair.build_f2_door()), from one side: `at` is the middle of the foot
## of them, facing +Z, and the frame stands `proud` of that.
static func doors(batch: MeshBatch, at: Transform3D, leaf_paint: Color, proud := 0.1) -> void:
	var wide := DOOR.y - DOOR.x
	var panel := MegablockKit.metal_panel(leaf_paint)
	var dark := MegablockKit.metal_panel(Color(0.2, 0.19, 0.18))
	for side: float in [-1.0, 1.0]:
		var leaf := at * Transform3D(Basis.IDENTITY, Vector3(side * wide / 4.0, LINTEL / 2.0, 0.0))
		batch.box(panel, Vector3(wide / 2.0 - 0.03, LINTEL, 0.08), leaf, false)
		batch.box(MegablockKit.hazard_stripes(), Vector3(wide / 2.0 - 0.03, 0.2, 0.02), leaf * Transform3D(Basis.IDENTITY, Vector3(0.0, -LINTEL / 2.0 + 0.25, 0.05)), false)
		batch.box(MegablockKit.flat(Color(0.05, 0.05, 0.06), 0.2, 0.4), Vector3(0.3, 0.42, 0.02), leaf * Transform3D(Basis.IDENTITY, Vector3(-side * 0.18, 0.45, 0.05)), false)
		batch.box(MegablockKit.metal_panel(Color(0.6, 0.55, 0.45)), Vector3(0.05, 0.4, 0.05), leaf * Transform3D(Basis.IDENTITY, Vector3(-side * (wide / 4.0 - 0.15), -0.1, 0.07)), false)
		batch.box(dark, Vector3(0.2, LINTEL, 0.14), at * Transform3D(Basis.IDENTITY, Vector3(side * (wide / 2.0 + 0.1), LINTEL / 2.0, proud)), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(wide + 0.4, 0.2, 0.14), at * Transform3D(Basis.IDENTITY, Vector3(0.0, LINTEL + 0.1, proud)), false)


## A slope to walk on, from one nosing line to the other.
func _ramp(batch: MeshBatch, from: Vector3, to: Vector3, width: float) -> void:
	var run := to - from
	var tilt := Basis(Vector3.RIGHT, -atan2(run.y, absf(run.z)) * signf(run.z))
	batch.add_solid(Vector3(width, 0.3, run.length()), Transform3D(tilt, (from + to) / 2.0 - tilt.y * 0.15))


## A handrail on brackets off the wall on the `wall_side` (-1 or +1 in X).
func _rail(batch: MeshBatch, from: Vector3, to: Vector3, wall_side: float) -> void:
	var up := Vector3.UP * 0.95
	batch.rod(_steel, 0.035, from + up, to + up)
	var brackets := maxi(int(from.distance_to(to) / 1.5), 1)
	for k in brackets + 1:
		var p := from.lerp(to, float(k) / brackets) + up
		batch.rod(_steel, 0.02, p, p + Vector3(wall_side * 0.12, -0.1, 0.0))
