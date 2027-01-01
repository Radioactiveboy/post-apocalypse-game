class_name KingsQuarter
extends RoomGrid
## The Kronos Kings' floor behind the Floor 2 fronts, on the north and east
## sides of the atrium. FloorTwo builds it in place, and SecondFloor cuts
## the ways into it through the fronts:
##
##   the barrack      a row of flats with the walls knocked through, behind
##                    the north fronts (KingsBarrack): bunks, burn barrels,
##                    Kings off shift and the junkies who'd do anything for a pin
##   back corridors   a long hall round the north-east corner, a way out to
##                    the east gallery, and an alley behind it
##   flats            2-20 to 2-26 off the corridors, all the Kings' now
##                    (KingsFlats)
##   the lift bay     behind the bunks, for when there are lifts, and the toll
##                    in front of it (LiftBay)
##   the distillery   behind the east fronts, where the King holds court and
##                    his cooks make Kronos (KingsDistillery)
##
## Built in the east side's frame, like FirstFloorBackways underneath: local
## +Z leads away from the east gallery and +X away from the north one.
## People are KingsCrew's.

const SIDE := 1
const HEIGHT := 3.2
const STILL_HEIGHT := 7.0
## The ways in, as x ranges of the fronts in their own side's frame, for
## SecondFloor.FACADE_OPENINGS. The north side's local x is minus z here.
const NORTH_BREACH := Vector2(4.6, 8.6)
const NORTH_DOOR := Vector2(-8.4, -5.4)
const EAST_GATE := Vector2(-2.6, 1.4)
const EAST_DOOR := Vector2(11.4, 14.4)

const BARRACK := Rect2(21.4, -18.6, 20.0, 28.0)
const DISTILLERY := Rect2(-19.6, 21.4, 28.0, 23.0)
## The locked back way into the distillery, off the end of the alley.
const BACK_DOOR := Vector3(8.4, 0.0, 43.4)

const TUBE := Color(0.85, 0.95, 0.85)
const SODIUM := Color(1.0, 0.72, 0.42)
const RED := Color(1.0, 0.3, 0.2)
const AMBER := Color(1.0, 0.6, 0.2)
## [area, x, z, colour, kind].
const CORRIDOR_LAMPS: Array = [
	["LongHall", 27.9, 12.4, SODIUM, PracticalLight.Kind.STEADY],
	["LongHall", 27.9, 20.0, TUBE, PracticalLight.Kind.FLUORESCENT],
	["BackHall", 26.5, 28.9, RED, PracticalLight.Kind.STEADY],
	["BackHall", 18.4, 28.9, SODIUM, PracticalLight.Kind.STEADY],
	["BackHall", 11.0, 28.9, TUBE, PracticalLight.Kind.FLUORESCENT],
	["EastWayIn", 12.9, 23.6, RED, PracticalLight.Kind.FLUORESCENT],
	["Alley", 11.9, 35.0, TUBE, PracticalLight.Kind.FLUORESCENT],
	["AlleyEnd", 10.6, 42.9, RED, PracticalLight.Kind.STEADY],
]

## What's painted on the gallery's fronts, by side: [decal, x, y, size].
const GALLERY_MARKS: Array = [
	[["kings_three", -4.0, 2.88, Vector2(1.5, 0.95)], ["kings_crown", 1.75, 1.6, Vector2(1.1, 0.98)], ["kings_skinnies", 6.0, 2.88, Vector2(1.4, 0.9)]],
	[["kings_crown", -3.55, 1.6, Vector2(1.7, 1.52)], ["kings_tax", 4.6, 2.88, Vector2(1.5, 0.94)], ["kings_count", 10.85, 1.6, Vector2(0.95, 0.7)]],
	[["kings_two", 3.15, 1.6, Vector2(2.6, 1.6)], ["kings_crown", -9.35, 1.6, Vector2(1.7, 1.52)], ["kings_tax", -4.65, 1.6, Vector2(1.3, 0.8)]],
	[["kings_two", 5.5, 1.6, Vector2(1.7, 1.05)], ["kings_tax", -2.0, 2.88, Vector2(1.5, 0.94)]],
]
## Bags and boxes against the gallery's fronts, by side (x, z).
const RUBBISH: Array = [[Vector2(15.6, 20.6), Vector2(-15.0, 20.6)], [Vector2(6.6, 20.6), Vector2(-12.6, 20.6)], [Vector2(2.2, 20.6), Vector2(-12.4, 20.6)], [Vector2(7.6, 20.6), Vector2(-13.0, 20.6)]]

var distillery: KingsDistillery
var lift_gate: KingsGate


func _init() -> void:
	transform = Megablock.side_frame(SIDE) * Transform3D(Basis.IDENTITY, Vector3(0.0, SecondFloor.FLOOR_Y, 0.0))
	areas = [
		["Barrack", "barrack", BARRACK, HEIGHT],
		["LongHall", "corridor", Rect2(26.4, 9.4, 3.0, 18.0), HEIGHT],
		["BackHall", "corridor", Rect2(9.4, 27.4, 20.0, 3.0), HEIGHT],
		["EastWayIn", "corridor", Rect2(11.4, 21.4, 3.0, 6.0), HEIGHT],
		["Alley", "corridor", Rect2(10.4, 30.4, 3.0, 11.0), HEIGHT],
		["AlleyEnd", "corridor", Rect2(8.4, 41.4, 5.0, 3.0), HEIGHT],
		["Flat2_20", "2-20", Rect2(21.4, 10.4, 5.0, 6.0), HEIGHT],
		["Flat2_21", "2-21", Rect2(21.4, 16.4, 5.0, 6.0), HEIGHT],
		["Flat2_22", "2-22", Rect2(29.4, 10.4, 8.0, 6.0), HEIGHT],
		["Flat2_23", "2-23", Rect2(29.4, 16.4, 8.0, 6.0), HEIGHT],
		["Flat2_24", "2-24", Rect2(29.4, 23.4, 8.0, 7.0), HEIGHT],
		["Flat2_25", "2-25", Rect2(16.4, 30.4, 8.0, 7.0), HEIGHT],
		["Flat2_26", "2-26", Rect2(15.4, 22.4, 6.0, 5.0), HEIGHT],
		["Distillery", "distillery", DISTILLERY, STILL_HEIGHT],
		["LiftBay", "lifts", LiftBay.RECT, HEIGHT],
	]
	doors = [
		[across_x(21.4, -NORTH_BREACH.y, -NORTH_BREACH.x), "open"],
		[across_x(21.4, -NORTH_DOOR.y, -NORTH_DOOR.x), "open"],
		[across_z(EAST_GATE.x, EAST_GATE.y, 21.4), "gate"],
		[across_z(EAST_DOOR.x, EAST_DOOR.y, 21.4), "open"],
		[across_z(26.4, 29.4, 9.4), "open"],  # Barrack -> long hall
		[across_x(26.4, 12.4, 14.4), "door"],  # 2-20
		[across_x(26.4, 18.4, 20.4), "door"],  # 2-21
		[across_x(29.4, 12.4, 14.4), "door"],  # 2-22
		[across_x(29.4, 18.4, 20.4), "door"],  # 2-23
		[across_x(29.4, 27.9, 29.9), "door"],  # 2-24
		[across_z(19.4, 21.4, 30.4), "door"],  # 2-25
		[across_z(17.4, 19.4, 27.4), "door"],  # 2-26
		[across_x(BACK_DOOR.x, 42.4, 44.4), "door"],  # Alley -> distillery
		[across_x(LiftBay.RECT.position.x, LiftBay.WAY_IN.x, LiftBay.WAY_IN.y), "gate"],  # Barrack -> lift bay
		[across_x(LiftBay.RECT.end.x, LiftBay.RECT.position.y, LiftBay.RECT.end.y), "open"],  # LiftBay walls this side itself
		[across_z(SouthRows.ALLEY_DOOR.x, SouthRows.ALLEY_DOOR.y, 44.4), "door"],  # Alley -> maintenance (SouthRows)
	]


func _ready() -> void:
	lay_out()
	KingsBarrack.dress(self, index_of("Barrack"))
	lift_gate = LiftBay.dress(self, index_of("LiftBay"))
	for i in areas.size():
		if areas[i][1] == "corridor":
			shell(i, GrimeMaterials.concrete_floor(RoomGrid.FLOOR_TINT))
			corridor(i)
	_mark_corridors()
	_mark_gallery()
	KingsFlats.dress(self)
	for flat: String in ["Barrack", "Flat2_20", "Flat2_21"]:
		var r := rect(index_of(flat))
		BoardedDoors.inside(self, index_of(flat), 2, Vector2(r.position.y, r.end.y))
	BoardedDoors.inside(self, index_of("Distillery"), 1, Vector2(DISTILLERY.position.x, DISTILLERY.end.x))
	distillery = KingsDistillery.new()
	distillery.name = "Works"
	add_child(distillery)
	distillery.dress(self, index_of("Distillery"))
	for entry: Array in CORRIDOR_LAMPS:
		var i := index_of(entry[0])
		var r := rect(i)
		lamp(i, Vector3(entry[1], HEIGHT - 0.1, entry[2]), entry[3], 1.3, 7.0, entry[4], r.size.y > r.size.x)
	# Corridors and flats alike.
	for i in areas.size():
		if areas[i][0] in ["Barrack", "Distillery", "LiftBay"]:
			continue
		var r := rect(i).grow(-0.35)
		FloorGrime.strew(self, i, r, int(r.get_area() * 0.9), 2400 + i)
		FloorGrime.cables(self, i, r, 2, 2420 + i)
	finish()


## Theirs from the gallery too: the gate to the Court (CourtGate), and paint on the fronts either side of every way in.
func _mark_gallery() -> void:
	var face := SecondFloor.FACADE_Z
	for side in 4:
		var root := Node3D.new()
		root.name = "Fronts" + Megablock.SIDE_NAMES[side].capitalize()
		root.transform = transform.affine_inverse() * Megablock.side_frame(side) * Transform3D(Basis.IDENTITY, Vector3(0.0, SecondFloor.FLOOR_Y, 0.0))
		add_child(root)
		for entry: Array in GALLERY_MARKS[side]:
			MegablockKit.wall_decal(root, entry[0], Vector3(entry[1], entry[2], face - 0.012), entry[3], 180.0)
		_foul_front(root, side)
		BoardedDoors.outside(root, side)
		GalleryIron.dress(root, side)
		if side == 1:
			CourtGate.build(root, EAST_GATE)
			KingsLanding.court_front(root, EAST_GATE)
		elif side == 2:
			KingsLanding.breach_fire(root, NORTH_BREACH)
		elif side == KingsStair.SIDE:
			KingsLanding.build(root)


## Soot, damp and rubbish along one side of the gallery.
func _foul_front(root: Node3D, side: int) -> void:
	var face := SecondFloor.FACADE_Z
	var tall := SecondFloor.UPPER_Y - SecondFloor.FLOOR_Y
	var lintel := SecondFloor.LINTEL_Y - SecondFloor.FLOOR_Y
	var edge := SecondFloor.EDGE_Z
	var batch := MeshBatch.new()
	var gaps := SecondFloor.openings(side)
	# A flat's width at a time, seen through where it has a door and window.
	var doors_at := BoardedDoors.along(side)
	for span in FirstFloor.spans_between(-face, face, gaps):
		var from := span.x
		while from < span.y - 0.01:
			var unit := floorf((from + 0.01 + edge) / Tower.UNIT_SPACING) * Tower.UNIT_SPACING - edge
			var to := minf(unit + Tower.UNIT_SPACING, span.y)
			var lived_in := doors_at.any(func(x: float) -> bool: return x > unit and x < unit + Tower.UNIT_SPACING)
			FloorGrime.coat_wall(batch, Vector2(to - from, tall), Transform3D(Basis(Vector3.UP, PI), Vector3((from + to) / 2.0, tall / 2.0, face - 0.012)), Color(1.0, 1.0, 1.0, 0.0 if lived_in else 1.0), true)
			from = to
	for k in 9:
		# The last is the corner past the railing's end.
		var x := -edge + edge * (k + 0.5) / 4.0 if k < 8 else (edge + face) / 2.0
		var middle := (edge + face) / 2.0
		FloorGrime.coat_floor(batch, Vector2(edge / 4.0 if k < 8 else face - edge, face - edge), Vector3(x, 0.006, middle), true)
		FloorGrime.coat_ceiling(batch, Vector2(edge / 4.0 if k < 8 else face - edge, face - edge), Vector3(x, tall, middle), true)
	# The stairs have thresholds of their own.
	for gap in gaps:
		if gap != FloorThreeStair.GAP and gap != KingsStair.F2_GAP:
			FloorGrime.threshold(batch, gap, face)
	FloorGrime.sling(batch, Vector3(-17.0, tall - 0.06, face - 0.5), Vector3(-1.0, tall - 0.06, face - 0.9), 0.05, 4)
	FloorGrime.sling(batch, Vector3(-1.0, tall - 0.06, face - 0.9), Vector3(17.0, tall - 0.06, face - 0.4), 0.07, 3)
	batch.build(root, "Grime", false)
	for k in 5:
		MegablockKit.litter(root, Vector3(-15.0 + k * 7.0 + side, 0.02, face - 1.0), 1.6, 16, 2260 + side * 10 + k)
	for at: Vector2 in RUBBISH[side]:
		MegablockKit.rubbish_pile(root, Vector3(at.x, 0.0, at.y), 0.6, 2280 + side * 10 + int(at.x))


## The Kings' markings along the corridors, and what they've left about.
func _mark_corridors() -> void:
	var hall := index_of("LongHall")
	mark(hall, "kings_two", Vector3(26.4, 1.75, 16.4), Vector2(3.0, 1.5), 90.0)
	mark(hall, "kings_tax", Vector3(29.4, 1.6, 23.2), Vector2(2.4, 1.5), -90.0)
	mark(hall, "kings_crown", Vector3(27.9, 1.7, 30.4), Vector2(1.9, 1.7), 180.0)
	mark(hall, "leak", Vector3(29.4, 2.2, 16.4), Vector2(1.6, 1.8), -90.0)
	GrimeKit.model(room_root(hall), "sofa_02", Vector3(26.95, 0.0, 23.6), 90.0)
	MegablockKit.crate(room_root(hall), Vector3(29.0, 0.0, 10.4), 8.0, "military")
	GrimeKit.model(room_root(hall), "trashbag", Vector3(26.9, 0.0, 26.3), 30.0)
	BrutalistKit.kronos_tank(batch_at(hall, Vector3(28.95, 0.0, 21.6)), Transform3D(Basis.IDENTITY, Vector3(28.95, 0.0, 21.6)))
	GrimeKit.security_camera(room_root(hall), Vector3(29.1, 2.7, 15.4), -90.0)
	mark(hall, "kings_scrawl_1", Vector3(26.4, 1.7, 23.2), Vector2(3.6, 1.8), 90.0)
	var back := index_of("BackHall")
	mark(back, "kings_skinnies", Vector3(24.0, 1.7, 30.4), Vector2(2.8, 1.4), 180.0)
	mark(back, "kings_skinnies", Vector3(15.0, 1.5, 30.4), Vector2(2.4, 1.4), 180.0)
	mark(back, "rust_streak", Vector3(22.4, 2.0, 27.4), Vector2(1.6, 1.8), 0.0)
	mark(back, "kings_crown", Vector3(9.4, 1.7, 28.9), Vector2(1.6, 1.45), 90.0)
	GrimeKit.model(room_root(back), "metal_trash_can", Vector3(9.95, 0.0, 28.1), 0.0)
	MegablockKit.rubbish_pile(room_root(back), Vector3(10.0, 0.0, 29.7), 0.6, 2210)
	FurnitureKit.bench(room_root(back), Vector3(23.8, 0.0, 29.95), 180.0, 2.0)
	painted(back, "kings_rents", Vector3(18.0, 2.6, 30.4), 2.2, 180.0)
	var way := index_of("EastWayIn")
	mark(way, "kings_crown", Vector3(11.4, 1.6, 24.4), Vector2(1.5, 1.35), 90.0)
	mark(way, "kings_crown", Vector3(14.4, 1.7, 24.6), Vector2(1.5, 1.34), -90.0)
	var alley := index_of("Alley")
	mark(alley, "kings_scrawl_2", Vector3(10.4, 1.6, 34.6), Vector2(3.8, 1.9), 90.0)
	mark(alley, "kings_count", Vector3(10.4, 1.5, 38.4), Vector2(2.2, 1.4), 90.0)
	MegablockKit.rubbish_pile(room_root(alley), Vector3(11.0, 0.0, 32.0), 0.6, 2211)
	for k in 3:
		MegablockKit.barrel(room_root(alley), Vector3(10.95, 0.0, 36.0 + k * 0.72), k * 40.0)
	var end := index_of("AlleyEnd")
	painted(end, "kings_deliveries", Vector3(8.4, 2.82, 43.4), 1.5, 90.0)
	mark(end, "kings_crown", Vector3(13.4, 1.6, 42.6), Vector2(1.5, 1.35), -90.0)
	MegablockKit.crate(room_root(end), Vector3(12.7, 0.0, 43.7), 12.0, "plastic")
