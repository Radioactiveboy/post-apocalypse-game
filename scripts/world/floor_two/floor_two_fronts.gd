class_name FloorTwoFronts
extends Node3D
## Floor 2 as the rest of the block sees it while it isn't loaded: a cheap
## likeness of the Kings' fronts, so you can tell from the atrium floor whose
## it is. FloorTwo hides it while the real thing's there.
##
##   the gaps    firelight and shapes through the hole into the barrack, the
##               gate to the Court with its sign lit, the back ways glowing,
##               and the way to Floor 3 plated over as it is
##   the shop    Sabo's front, lit up (Sabos)
##   the paint   KingsQuarter.GALLERY_MARKS, where the real ones are
##   the Court   its crown and colours (KingsLanding.court_front)
##
## What the Kings hang on the outside of the railing is FloorTwoSigns, which
## stays. The Kings' stair has its own doors.

const GROUP := "floor_two_fronts"
## How far back the likeness of a room goes.
const DEEP := 2.6
const FIRELIGHT := Color(1.0, 0.42, 0.13)
const REDLIGHT := Color(0.9, 0.12, 0.06)
const TUBELIGHT := Color(0.75, 0.85, 0.62)
## Decals are drawn from right across the atrium here, and from below.
const SEEN_FROM := 85.0


func _ready() -> void:
	add_to_group(GROUP)
	for side in 4:
		var root := Node3D.new()
		root.name = "Fronts" + Megablock.SIDE_NAMES[side].capitalize()
		root.transform = Megablock.side_frame(side) * Transform3D(Basis.IDENTITY, Vector3(0.0, SecondFloor.FLOOR_Y, 0.0))
		add_child(root)
		_build_side(root, side)


func _build_side(root: Node3D, side: int) -> void:
	var batch := MeshBatch.new()
	match side:
		KingsQuarter.SIDE:
			_room(batch, KingsQuarter.EAST_GATE, FIRELIGHT * 0.5, 31)
			_room(batch, KingsQuarter.EAST_DOOR, REDLIGHT * 0.4, 0)
			CourtGate.build(root, KingsQuarter.EAST_GATE)
			KingsLanding.court_front(root, KingsQuarter.EAST_GATE)
		2:
			_room(batch, KingsQuarter.NORTH_BREACH, FIRELIGHT * 0.65, 47)
			_room(batch, KingsQuarter.NORTH_DOOR, REDLIGHT * 0.4, 0)
		KingsStair.SIDE:
			pass
		SouthRows.SIDE:
			_plate_over(batch, FloorThreeStair.GAP, side)
			_room(batch, SouthRows.EAST_WAY, TUBELIGHT * 0.4, 0)
			_room(batch, SouthRows.WEST_WAY, TUBELIGHT * 0.25, 0)
			Sabos.build_front(root)
	batch.build(root, "Gaps", false)
	for entry: Array in KingsQuarter.GALLERY_MARKS[side]:
		MegablockKit.wall_decal(root, entry[0], Vector3(entry[1], entry[2], SecondFloor.FACADE_Z), entry[3], 180.0)
	for node in root.find_children("Decal_*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).visibility_range_end = SEEN_FROM
	# One lamp for all the gallery's, reaching far enough to be seen lit.
	var light := OmniLight3D.new()
	light.name = "GalleryGlow"
	light.light_color = Color(1.0, 0.35, 0.25) if side == KingsStair.SIDE else Color(1.0, 0.6, 0.34)
	light.light_energy = 1.7
	light.omni_range = 14.0
	light.position = Vector3(0.0, 2.7, SecondFloor.EDGE_Z + 0.9)
	root.add_child(PracticalLight.make(light, PracticalLight.Kind.STEADY))


## A shallow box behind a gap with a lit back wall, brighter low down, and
## things standing against the light if there's a `rng_seed`.
func _room(batch: MeshBatch, gap: Vector2, glow: Color, rng_seed: int) -> void:
	var near := SecondFloor.FACADE_Z + SecondFloor.FACADE_THICKNESS
	var far := near + DEEP
	var tall := SecondFloor.UPPER_Y - SecondFloor.FLOOR_Y
	var mid := (gap.x + gap.y) / 2.0
	var wide := gap.y - gap.x + 2.0
	var dark := MegablockKit.flat(Color(0.035, 0.03, 0.028))
	var facing := Basis(Vector3.UP, PI)
	const BANDS := 5
	for k in BANDS:
		var high := tall / BANDS
		batch.quad(MegablockKit.window_glow(), Vector2(wide, high), Transform3D(facing, Vector3(mid, high * (k + 0.5), far)), glow * lerpf(1.0, 0.16, k / (BANDS - 1.0)))
	for s: float in [-1.0, 1.0]:
		batch.box(dark, Vector3(0.05, tall, DEEP), Transform3D(Basis.IDENTITY, Vector3(mid + s * wide / 2.0, tall / 2.0, (near + far) / 2.0)), false)
	batch.box(dark, Vector3(wide, 0.05, DEEP), Transform3D(Basis.IDENTITY, Vector3(mid, tall, (near + far) / 2.0)), false)
	if rng_seed == 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	# Bunks or stills, a duct, and cable hanging across.
	var x := gap.x - 0.4
	while x < gap.y + 0.4:
		var size := Vector3(rng.randf_range(0.35, 0.9), rng.randf_range(1.5, 2.5), 0.4)
		batch.box(dark, size, Transform3D(Basis.IDENTITY, Vector3(x + size.x / 2.0, size.y / 2.0, far - 0.5)), false)
		x += size.x + rng.randf_range(0.35, 1.0)
	batch.rod(dark, 0.16, Vector3(mid - wide / 2.0, 2.75, far - 0.8), Vector3(mid + wide / 2.0, 2.6, far - 0.8))
	for k in 3:
		batch.rod(dark, 0.025, Vector3(gap.x + k * 0.9, tall, far - 1.0), Vector3(gap.x + k * 0.9 + 0.5, 1.9, far - 1.0))


## Sheet steel and the Kings' crown over a gap, and the dark behind.
func _plate_over(batch: MeshBatch, gap: Vector2, side: int) -> void:
	var wide := gap.y - gap.x
	var mid := (gap.x + gap.y) / 2.0
	var z := SecondFloor.FACADE_Z + 0.32
	batch.box(MegablockKit.flat(Color(0.03, 0.03, 0.03)), Vector3(wide, 3.0, 0.04), Transform3D(Basis.IDENTITY, Vector3(mid, 1.0, z)), false)
	var sheets := maxi(roundi(wide / 1.1), 2)
	for k in sheets:
		var tall := 2.1 + 0.18 * ((k * 5 + side) % 3)
		var at := Vector3(gap.x + wide * (k + 0.5) / sheets, tall / 2.0, z - 0.08 - 0.03 * (k % 2))
		batch.box(MegablockKit.metal_panel([Color(0.36, 0.28, 0.23), Color(0.28, 0.3, 0.3), Color(0.42, 0.36, 0.28)][(k + side) % 3]), Vector3(wide / sheets + 0.05, tall, 0.03), Transform3D(Basis(Vector3.BACK, 0.03 * ((k % 3) - 1)), at), false)
	BrutalistKit.crown_tag(batch, Transform3D(Basis(Vector3.UP, PI), Vector3(mid, 1.25, z - 0.15)), 1.1)
