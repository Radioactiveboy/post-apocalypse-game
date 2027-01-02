class_name FloorFourFronts
extends Node3D
## Floor 4 as the rest of the block sees it while it isn't loaded: warm light
## and a bit of movement at the Boyz' corner, and black doorways everywhere
## else. Once the switchroom's on, those have a red light in them. FloorFour
## hides it while the real thing's there. Like FloorThreeFronts, next floor up.

const GROUP := "floor_four_fronts"
const DEEP := 2.2
const WARM := Color(1.0, 0.56, 0.22)
const SEEN_FROM := 85.0


func _ready() -> void:
	add_to_group(GROUP)
	for side in 4:
		var root := Node3D.new()
		root.name = "Fronts" + Megablock.SIDE_NAMES[side].capitalize()
		root.transform = Megablock.side_frame(side) * Transform3D(Basis.IDENTITY, Vector3(0.0, FourthFloor.FLOOR_Y, 0.0))
		add_child(root)
		var batch := MeshBatch.new()
		for gap in FourthFloor.openings(side):
			var lived_in := gap == NorthDeck.MESS_GATE and side == NorthDeck.SIDE or gap == WestDeck.STAIR_GATE and side == WestDeck.SIDE
			# The landing of Floor 3's stair is right behind its one (FloorFourStair).
			var deep := 0.03 if gap == WestDeck.STAIR_GATE and side == WestDeck.SIDE else DEEP
			_room(batch, gap, WARM * 0.5 if lived_in else Color(0.05, 0.012, 0.01), deep)
		if side == NorthDeck.SIDE:
			_plate(batch, NorthDeck.WELD_X)
		elif side == WestDeck.SIDE:
			_plate(batch, WestDeck.WELD_X)
		batch.build(root, "Gaps", false)
		# Only for looking at, and hidden is still solid: the plate in here has no
		# door in it, and it'd be stood right behind the real one.
		var solid := root.get_node_or_null("GapsCollision")
		if solid:
			solid.free()
		for entry: Array in DarkGallery.MARKS[side]:
			MegablockKit.wall_decal(root, entry[0], Vector3(entry[1], entry[2], FourthFloor.FACADE_Z - 0.014), RoomGrid.painted_size(entry[0], entry[3]), 180.0)
		for node in root.find_children("Decal_*", "GeometryInstance3D", true, false):
			(node as GeometryInstance3D).visibility_range_end = SEEN_FROM


func _plate(batch: MeshBatch, x: float) -> void:
	PlantKit.weld(batch, Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(x, 0.0, 0.0)), FourthFloor.EDGE_Z - 0.5, FourthFloor.FACADE_Z, FourthFloor.TALL, 441)


func _room(batch: MeshBatch, gap: Vector2, glow: Color, deep: float) -> void:
	var near := FourthFloor.FACADE_Z + SecondFloor.FACADE_THICKNESS
	var mid := (gap.x + gap.y) / 2.0
	var wide := gap.y - gap.x + 1.0
	var tall := FourthFloor.TALL
	var dark := MegablockKit.flat(Color(0.02, 0.018, 0.018))
	batch.quad(MegablockKit.window_glow(), Vector2(wide, tall), Transform3D(Basis(Vector3.UP, PI), Vector3(mid, tall / 2.0, near + deep)), glow)
	for s: float in [-1.0, 1.0]:
		batch.box_at(dark, Vector3(0.05, tall, deep), Vector3(mid + s * wide / 2.0, tall / 2.0, near + deep / 2.0), false)
	batch.box_at(dark, Vector3(wide, 0.05, deep), Vector3(mid, tall, near + deep / 2.0), false)
