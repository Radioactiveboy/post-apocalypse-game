class_name FloorThreeFronts
extends Node3D
## Floor 3 as the rest of the block sees it while it isn't loaded: fires and
## shapes through the holes in its fronts, each side's paint where the real
## ones are (WarGallery.MARKS), and the shooting (FarFire). FloorThree hides it
## while the real thing's there. Like FloorTwoFronts, next floor up.

const GROUP := "floor_three_fronts"
const DEEP := 2.6
const FIRELIGHT := Color(1.0, 0.42, 0.13)
const GREENLIGHT := Color(0.25, 0.7, 0.52)
const REDLIGHT := Color(0.9, 0.12, 0.06)
const SEEN_FROM := 85.0

var fire: FarFire


func _ready() -> void:
	add_to_group(GROUP)
	for side in 4:
		var root := Node3D.new()
		root.name = "Fronts" + Megablock.SIDE_NAMES[side].capitalize()
		root.transform = Megablock.side_frame(side) * Transform3D(Basis.IDENTITY, Vector3(0.0, ThirdFloor.FLOOR_Y, 0.0))
		add_child(root)
		var batch := MeshBatch.new()
		var gaps := ThirdFloor.openings(side)
		for k in gaps.size():
			var glow := FIRELIGHT * 0.55 if k % 2 == 0 else (REDLIGHT if side == 0 else GREENLIGHT) * 0.4
			_room(batch, gaps[k], glow, 60 + side * 10 + k)
		batch.build(root, "Gaps", false)
		for entry: Array in WarGallery.MARKS[side]:
			MegablockKit.wall_decal(root, entry[0], Vector3(entry[1], entry[2], ThirdFloor.FACADE_Z - 0.014), RoomGrid.painted_size(entry[0], entry[3]), 180.0)
		for node in root.find_children("Decal_*", "GeometryInstance3D", true, false):
			(node as GeometryInstance3D).visibility_range_end = SEEN_FROM
	fire = FarFire.new()
	fire.name = "Fire"
	add_child(fire)


## A shallow box behind a gap with a lit back wall, and things in the way.
func _room(batch: MeshBatch, gap: Vector2, glow: Color, rng_seed: int) -> void:
	var near := ThirdFloor.FACADE_Z + SecondFloor.FACADE_THICKNESS
	var far := near + DEEP
	var tall := ThirdFloor.UPPER_Y - ThirdFloor.FLOOR_Y
	var mid := (gap.x + gap.y) / 2.0
	var wide := gap.y - gap.x + 2.0
	var dark := MegablockKit.flat(Color(0.035, 0.03, 0.028))
	for k in 5:
		batch.quad(MegablockKit.window_glow(), Vector2(wide, tall / 5.0), Transform3D(Basis(Vector3.UP, PI), Vector3(mid, tall / 5.0 * (k + 0.5), far)), glow * lerpf(1.0, 0.16, k / 4.0))
	for s: float in [-1.0, 1.0]:
		batch.box_at(dark, Vector3(0.05, tall, DEEP), Vector3(mid + s * wide / 2.0, tall / 2.0, (near + far) / 2.0), false)
	batch.box_at(dark, Vector3(wide, 0.05, DEEP), Vector3(mid, tall, (near + far) / 2.0), false)
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	BrutalistKit.sandbags(batch, Vector3(gap.x, 0.0, near + 1.0), Vector3(lerpf(gap.x, gap.y, 0.6), 0.0, near + 1.0), 4, false)
	for k in 4:
		var foot := Vector3(rng.randf_range(gap.x - 0.6, gap.y + 0.6), 0.0, far - 0.4)
		batch.rod(dark, 0.06, foot, foot + Vector3(rng.randf_range(-0.8, 0.8), rng.randf_range(1.4, tall), 0.1))
	WarDamage.breach(batch, gap, near, rng)
