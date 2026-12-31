class_name TailorLoft
extends Node3D
## Over Kasuga the tailor's, up the steel stairs: where everybody who works
## there lives. A wall of bunks built out of whatever was going, each with its
## own light; a warm table on the mats; a ring to cook on; washing on the
## lines; and Orie Kasuga's corner behind a screen, with the kimono.

const FLOOR := 3.8
const TOP := 7.6
## The hole the stairs come up through (x and z).
const HOLE := Rect2(-1.2, 7.44, 2.6, 1.06)
const LEFT := KasugaTailor.LEFT
const RIGHT := KasugaTailor.HALF
const FRONT := KasugaTailor.FRONT_WALL
const BACK := KasugaTailor.DEPTH

const TABLE := Vector3(-0.35, FLOOR, 2.7)
const EATER := Vector3(2.45, FLOOR, 2.55)

const BUNK_DEPTH := 0.98
const BUNK_LONG := 2.08
const BUNK_TALL := 1.14
const BUNKS_FROM := 0.52
## Whose light's whose, by bay and tier from the front; the top tier's for storage.
const BUNK_LIGHTS: Array[Color] = [Color(1.0, 0.2, 0.5), Color(0.25, 0.6, 1.0), Color(1.0, 0.62, 0.2), Color(0.3, 1.0, 0.45), Color(0.7, 0.35, 1.0), Color(0.3, 0.9, 1.0)]
const SLEEPER := 4

var shop: KasugaTailor


## The middle of a bunk's bed, on its boards.
static func _bunk(index: int) -> Vector3:
	return Vector3(LEFT + 0.03 + BUNK_DEPTH / 2.0, FLOOR + 0.14 + (index % 2) * BUNK_TALL, BUNKS_FROM + BUNK_LONG * (index / 2 + 0.5))


static func sleeper_feet() -> Vector3:
	return _bunk(SLEEPER) + Vector3(0.02, 0.29, 0.84)


static func sleeper_head() -> Vector3:
	return sleeper_feet() + Vector3(0.0, 0.0, -1.6)


func _ready() -> void:
	for part: Array in [["Shell", _build_shell], ["WallLeft", _build_wall.bind(-1.0)], ["WallRight", _build_wall.bind(1.0)], ["Ends", _build_ends], ["Roof", _build_roof], ["Bunks", _build_bunks], ["Mats", _build_mats], ["Kitchen", _build_kitchen], ["Corner", _build_corner], ["Rails", _build_rails]]:
		var batch := MeshBatch.new()
		(part[1] as Callable).call(batch)
		batch.build(self, part[0])
	_build_washing()
	_build_lights()


# --- The room ----------------------------------------------------------------------

func _build_shell(batch: MeshBatch) -> void:
	var slab := MegablockKit.old_concrete()
	var boards := FukuGrime.dirty(Color(0.26, 0.21, 0.17), 0.85)
	var wide := RIGHT - LEFT
	var mid := (LEFT + RIGHT) / 2.0
	# The floor, in three pieces round the hole.
	for piece: Rect2 in [Rect2(LEFT, FRONT, wide, HOLE.position.y - FRONT), Rect2(LEFT, HOLE.position.y, HOLE.position.x - LEFT, BACK - HOLE.position.y), Rect2(HOLE.end.x, HOLE.position.y, RIGHT - HOLE.end.x, BACK - HOLE.position.y)]:
		var centre := piece.get_center()
		batch.box(slab, Vector3(piece.size.x, FLOOR - KasugaTailor.INSIDE_HEIGHT - 0.01, piece.size.y), Transform3D(Basis.IDENTITY, Vector3(centre.x, (FLOOR + KasugaTailor.INSIDE_HEIGHT - 0.01) / 2.0, centre.y)))
		batch.box(boards, Vector3(piece.size.x, 0.02, piece.size.y), Transform3D(Basis.IDENTITY, Vector3(centre.x, FLOOR - 0.008, centre.y)), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(HOLE.size.x, 0.12, 0.015), Transform3D(Basis.IDENTITY, Vector3(HOLE.get_center().x, FLOOR - 0.1, HOLE.position.y + 0.008)), false)


## Sheet steel, patched, and cold.
func _build_wall(batch: MeshBatch, side: float) -> void:
	var tall := TOP - FLOOR
	var run := BACK - FRONT
	var wall := LEFT if side < 0.0 else RIGHT
	batch.box(_sheet() if side < 0.0 else _other(), Vector3(0.05, tall, run), Transform3D(Basis.IDENTITY, Vector3(wall - side * 0.025, FLOOR + tall / 2.0, FRONT + run / 2.0)))
	for i in 5:
		batch.box(TailorKit.iron(), Vector3(0.05, tall, 0.07), Transform3D(Basis.IDENTITY, Vector3(wall - side * 0.07, FLOOR + tall / 2.0, FRONT + 0.05 + run * i / 4.02)), false)


static func _sheet() -> Material:
	return MegablockKit.metal_panel(Color(0.36, 0.4, 0.43))


static func _other() -> Material:
	return MegablockKit.metal_panel(Color(0.46, 0.41, 0.36))


func _build_ends(batch: MeshBatch) -> void:
	var tall := TOP - FLOOR
	var wide := RIGHT - LEFT
	var mid := (LEFT + RIGHT) / 2.0
	for z: float in [FRONT + 0.012, BACK - 0.012]:
		batch.box(_other() if z < 1.0 else _sheet(), Vector3(wide, tall, 0.024), Transform3D(Basis.IDENTITY, Vector3(mid, FLOOR + tall / 2.0, z)), false)
	# The two windows over the sign, from behind: paper, and the street's light in it.
	for x: float in [-2.55, 2.55]:
		BoozerKit.lattice(batch, Transform3D(Basis.IDENTITY, Vector3(x, 6.65, FRONT + 0.05)), Vector2(1.9, 1.55), Color(0.5, 0.16, 0.34) if x > 0.0 else Color(0.14, 0.36, 0.48), MegablockKit.flat(Color(0.05, 0.05, 0.055), 0.7), 31 + int(x))
	for patch: Array in [[Vector3(1.0, 5.4, FRONT + 0.03), Vector3(1.1, 0.8, 0.01), 0.05], [Vector3(-2.4, 6.7, BACK - 0.03), Vector3(1.3, 1.0, 0.01), -0.04]]:
		batch.box(TailorKit.tin(), patch[1], Transform3D(Basis(Vector3.BACK, patch[2]), patch[0]), false)


func _build_roof(batch: MeshBatch) -> void:
	var wide := RIGHT - LEFT
	var mid := (LEFT + RIGHT) / 2.0
	batch.box(MegablockKit.metal_panel(Color(0.2, 0.21, 0.22)), Vector3(wide, 0.1, BACK - FRONT), Transform3D(Basis.IDENTITY, Vector3(mid, TOP + 0.05, (BACK + FRONT) / 2.0)))
	for z: float in [2.3, 4.4, 6.6]:
		batch.box(TailorKit.iron(), Vector3(wide, 0.18, 0.12), Transform3D(Basis.IDENTITY, Vector3(mid, TOP - 0.09, z)), false)
	# The block's own duct comes through, whether they like it or not.
	batch.bevel_box(MegablockKit.metal_panel(Color(0.32, 0.33, 0.34)), Vector3(0.62, 0.5, BACK - FRONT), Transform3D(Basis.IDENTITY, Vector3(1.75, TOP - 0.42, (BACK + FRONT) / 2.0)), 0.03, false)
	for z: float in [1.5, 3.6, 5.7, 7.8]:
		batch.box(TailorKit.iron(), Vector3(0.68, 0.56, 0.05), Transform3D(Basis.IDENTITY, Vector3(1.75, TOP - 0.42, z)), false)
	MegablockKit.pipe_run(self, Vector3(-1.2, TOP - 0.22, FRONT), Vector3(-1.2, TOP - 0.22, BACK), 0.06)
	MegablockKit.pipe_run(self, Vector3(-1.0, TOP - 0.2, FRONT), Vector3(-1.0, TOP - 0.2, BACK), 0.035)
	for i in 9:
		NewsKit.hang(batch, Vector3(LEFT + 0.9, TOP - 0.15 - (i % 3) * 0.05, 0.9 + i * 0.75), Vector3(1.5, TOP - 0.2, 1.6 + ((i * 5) % 9) * 0.65), 0.25 + 0.07 * (i % 4), 0.012 + 0.004 * (i % 2))
	FurnitureKit.ceiling_fan(self, Vector3(-0.1, TOP - 0.05, 3.3), 0.35)


# --- The bunks ----------------------------------------------------------------------

func _build_bunks(batch: MeshBatch) -> void:
	var frame := TailorKit.iron()
	var panels: Array[Material] = [MegablockKit.metal_panel(Color(0.4, 0.44, 0.46)), MegablockKit.metal_panel(Color(0.52, 0.4, 0.2)), MegablockKit.metal_panel(Color(0.44, 0.26, 0.22)), MegablockKit.metal_panel(Color(0.3, 0.38, 0.36))]
	var x := LEFT + 0.03 + BUNK_DEPTH / 2.0
	var lip := LEFT + 0.03 + BUNK_DEPTH
	var high := 0.14 + BUNK_TALL * 3.0
	for bay in 4:
		var z := BUNKS_FROM + BUNK_LONG * bay
		batch.box(panels[bay], Vector3(BUNK_DEPTH, high, 0.03), Transform3D(Basis.IDENTITY, Vector3(x, FLOOR + high / 2.0, z)), false)
		batch.box(frame, Vector3(0.06, high, 0.06), Transform3D(Basis.IDENTITY, Vector3(lip, FLOOR + high / 2.0, z)), false)
	for tier in 4:
		var y := FLOOR + 0.12 + BUNK_TALL * tier
		batch.box(panels[(tier + 1) % 4], Vector3(BUNK_DEPTH, 0.04, BUNK_LONG * 3.0), Transform3D(Basis.IDENTITY, Vector3(x, y, BUNKS_FROM + BUNK_LONG * 1.5)), false)
		batch.box(frame, Vector3(0.04, 0.09, BUNK_LONG * 3.0), Transform3D(Basis.IDENTITY, Vector3(lip, y, BUNKS_FROM + BUNK_LONG * 1.5)), false)
	batch.add_solid(Vector3(BUNK_DEPTH + 0.05, high, BUNK_LONG * 3.0), Transform3D(Basis.IDENTITY, Vector3(x, FLOOR + high / 2.0, BUNKS_FROM + BUNK_LONG * 1.5)))
	var blankets: Array[Color] = [Color(0.36, 0.1, 0.13), Color(0.13, 0.2, 0.3), Color(0.34, 0.26, 0.14), Color(0.16, 0.27, 0.17), Color(0.2, 0.17, 0.2), Color(0.24, 0.25, 0.27)]
	var linen := FurnitureKit.cloth(Color(0.42, 0.39, 0.33))
	for i in 6:
		var bed := _bunk(i)
		var light := BUNK_LIGHTS[i]
		batch.bevel_box(linen, Vector3(BUNK_DEPTH - 0.1, 0.13, BUNK_LONG - 0.1), Transform3D(Basis.IDENTITY, bed + Vector3(0.0, 0.07, 0.0)), 0.045, false)
		batch.bevel_box(linen, Vector3(0.52, 0.12, 0.32), Transform3D(Basis(Vector3.UP, 0.12 * (i % 3 - 1)), bed + Vector3(0.0, 0.19, -0.78)), 0.05, false)
		var blanket := FurnitureKit.cloth(blankets[i])
		if i == SLEEPER:
			# Pulled up over them: a long low mound, tucked in at the feet.
			var mound := Transform3D(Basis(Vector3.RIGHT, PI / 2.0).scaled(Vector3(1.0, 0.98, 1.0)), bed + Vector3(0.0, 0.17, -0.42))
			batch.lathe(TailorKit.sashiko(), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.36, 0.0), Vector2(0.41, 0.05), Vector2(0.42, 0.35), Vector2(0.41, 0.7), Vector2(0.37, 1.05), Vector2(0.36, 1.25), Vector2(0.27, 1.38), Vector2(0.0, 1.42)]), mound, 24)
		elif i % 2 == 0:
			batch.bevel_box(blanket, Vector3(BUNK_DEPTH - 0.12, 0.09, 1.1), Transform3D(Basis(Vector3.UP, 0.05), bed + Vector3(0.0, 0.16, 0.35)), 0.04, false)
		else:
			# Made, and folded square.
			batch.bevel_box(blanket, Vector3(0.6, 0.16, 0.36), Transform3D(Basis.IDENTITY, bed + Vector3(0.0, 0.21, 0.72)), 0.05, false)
		# The strip of light along the top of it, and what they've wired up.
		batch.box(TailorKit.neon(light), Vector3(0.014, 0.018, BUNK_LONG - 0.3), Transform3D(Basis.IDENTITY, bed + Vector3(BUNK_DEPTH / 2.0 - 0.08, BUNK_TALL - 0.09, 0.0)), false)
		var back := bed.x - BUNK_DEPTH / 2.0 + 0.012
		if i != 3:
			batch.bevel_box(FurnitureKit.black_iron(), Vector3(0.03, 0.26, 0.38), Transform3D(Basis.IDENTITY, Vector3(back + 0.02, bed.y + 0.66, bed.z + 0.5)), 0.01, false)
			batch.quad(FurnitureKit.screen(light, 1.8), Vector2(0.33, 0.21), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(back + 0.037, bed.y + 0.66, bed.z + 0.5)))
		for k in 3:
			# Pictures off packets, letters, a postcard of outside.
			batch.quad(FukuGrime.dirty([Color(0.6, 0.5, 0.34), Color(0.3, 0.4, 0.5), Color(0.55, 0.3, 0.25), Color(0.5, 0.52, 0.44)][(i + k) % 4], 0.9), Vector2(0.14, 0.18 if k % 2 else 0.11), Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.BACK, 0.08 * (k - 1)), Vector3(back + 0.004, bed.y + 0.5 + 0.12 * (k % 2), bed.z - 0.75 + k * 0.27)))
		NewsKit.hang(batch, bed + Vector3(0.44, BUNK_TALL - 0.1, 0.96), bed + Vector3(0.52, -0.05, 0.98), 0.02, 0.008)
	# Curtains, on whichever side they've been shoved.
	for drape: Array in [[0, -0.95, -0.35, 0], [1, 0.3, 0.98, 3], [2, 0.45, 0.98, 4], [3, -0.98, 0.98, 9], [5, -0.98, -0.2, 14]]:
		var bed := _bunk(drape[0])
		var from := float(drape[1])
		var to := float(drape[2])
		TailorKit.hang(self, TailorKit.cloths(), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(lip + 0.05, bed.y + BUNK_TALL - 0.1, bed.z + (from + to) / 2.0)), Vector2(to - from, BUNK_TALL - 0.14), TailorKit.uv(drape[3]), 0.035, drape[0])
	# The top tier's for bales, boxes and cloth nobody's to know about.
	var up := FLOOR + 0.14 + BUNK_TALL * 2.0
	for i in 8:
		var at := Vector3(x + 0.1 * ((i * 3) % 3 - 1), up, BUNKS_FROM + 0.45 + i * 0.74)
		if i % 3 == 1:
			TailorKit.stack(batch, at, Vector2(0.6, 0.5), [2, 9, 4, 13, 7, 1] as Array[int], 0.1)
		else:
			batch.bevel_box(FukuGrime.dirty([Color(0.4, 0.31, 0.2), Color(0.24, 0.27, 0.3)][i % 2], 0.85), Vector3(0.7, 0.42 + 0.12 * (i % 3), 0.58), Transform3D(Basis(Vector3.UP, 0.1 * (i % 3 - 1)), at + Vector3(0.0, 0.21 + 0.06 * (i % 3), 0.0)), 0.03, false)
	# Ladder up to the higher ones.
	for side: float in [-0.19, 0.19]:
		batch.rod(frame, 0.018, Vector3(lip + 0.2, FLOOR, 2.6 + side), Vector3(lip + 0.05, FLOOR + 2.4, 2.6 + side), true)
	for i in 7:
		var t := (i + 0.7) / 7.4
		var rung := Vector3(lip + 0.2, FLOOR, 2.6).lerp(Vector3(lip + 0.05, FLOOR + 2.4, 2.6), t)
		batch.rod(frame, 0.013, rung - Vector3(0.0, 0.0, 0.19), rung + Vector3(0.0, 0.0, 0.19))
	# Eight pairs of shoes, in a row, because of Rosa.
	for i in 8:
		for foot: float in [-0.055, 0.055]:
			batch.bevel_box(FukuGrime.dirty([Color(0.12, 0.1, 0.09), Color(0.25, 0.17, 0.1), Color(0.3, 0.3, 0.32)][i % 3], 0.8), Vector3(0.26, 0.075, 0.09), Transform3D(Basis(Vector3.UP, 0.12 * (i % 3 - 1)), Vector3(lip + 0.24, FLOOR + 0.04, 3.4 + i * 0.32 + foot)), 0.03, false)


# --- The middle ---------------------------------------------------------------------

## Mats round a warm table: a lamp under it, a quilt over it, dinner on it.
func _build_mats(batch: MeshBatch) -> void:
	for i in 3:
		batch.quad_from_sheet(TailorKit.tatami(), Vector2(0.98, 2.5), Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(-1.35 + i, FLOOR + 0.022, 2.75)), Rect2(0.0, 0.0, 1.0, 1.0))
	var quilt := TailorKit.sashiko()
	var up := Vector3(0.0, 1.0, 0.0)
	for turn in 4:
		var way := Basis(up, turn * PI / 2.0)
		batch.box(quilt, Vector3(1.12, 0.36, 0.03), Transform3D(way * Basis(Vector3.RIGHT, -0.5), TABLE + way * Vector3(0.0, 0.2, 0.54)), false)
		batch.box(TailorKit.neon(Color(1.0, 0.3, 0.06)), Vector3(0.8, 0.012, 0.012), Transform3D(way, TABLE + way * Vector3(0.0, 0.035, 0.6)), false)
	batch.bevel_box(BoozerKit.wood(Color(0.42, 0.29, 0.2), 0.6), Vector3(0.95, 0.045, 0.95), Transform3D(Basis.IDENTITY, TABLE + Vector3(0.0, 0.4, 0.0)), 0.014, false)
	batch.add_solid(Vector3(1.15, 0.42, 1.15), Transform3D(Basis.IDENTITY, TABLE + Vector3(0.0, 0.21, 0.0)))
	var top := TABLE + Vector3(0.0, 0.424, 0.0)
	var bowls: Array[Color] = [Color(0.5, 0.12, 0.08), Color(0.14, 0.2, 0.3), Color(0.45, 0.42, 0.34)]
	for i in 5:
		var at := top + Vector3([0.02, -0.3, 0.28, -0.22, 0.32][i], 0.0, [0.3, 0.12, 0.1, -0.28, -0.26][i])
		batch.lathe(FurnitureKit.paint(bowls[i % 3]), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.035, 0.012), Vector2(0.07, 0.055), Vector2(0.064, 0.055), Vector2(0.03, 0.018), Vector2(0.0, 0.018)]), Transform3D(Basis.IDENTITY, at), 14)
		if i == 0:
			batch.cylinder(FurnitureKit.paint(Color(0.6, 0.42, 0.16)), 0.058, 0.004, Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.045, 0.0)), true, false, 14)
			for k: float in [-0.012, 0.012]:
				batch.rod(MegablockKit.flat(Color(0.25, 0.05, 0.04), 0.5), 0.0035, at + Vector3(-0.07 + k, 0.06, -0.06), at + Vector3(0.1 + k, 0.063, 0.05))
	batch.lathe(FurnitureKit.black_iron(), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.075, 0.0), Vector2(0.09, 0.05), Vector2(0.06, 0.1), Vector2(0.015, 0.11), Vector2(0.018, 0.13), Vector2(0.0, 0.135)]), Transform3D(Basis.IDENTITY, top + Vector3(-0.02, 0.0, -0.02)), 16)
	# The tin the takings go in.
	batch.bevel_box(FukuGrime.dirty(Color(0.5, 0.36, 0.08), 0.5), Vector3(0.2, 0.09, 0.13), Transform3D(Basis(Vector3.UP, 0.3), top + Vector3(0.1, 0.045, -0.34)), 0.012, false)
	for seat: Array in [[Vector3(-1.05, 0.0, 0.0), 0.1, 0], [Vector3(1.05, 0.0, 0.05), -0.12, 1], [Vector3(0.05, 0.0, -1.0), 0.05, 2]]:
		batch.bevel_box(FurnitureKit.cloth([Color(0.4, 0.08, 0.08), Color(0.1, 0.24, 0.3), Color(0.36, 0.26, 0.08)][seat[2]]), Vector3(0.48, 0.075, 0.46), Transform3D(Basis(Vector3.UP, seat[1]), TABLE + (seat[0] as Vector3) + Vector3(0.0, 0.06, 0.0)), 0.034, false)
	# The wall screen, which plays one advert.
	var screen := FurnitureKit.wall_screen(self, Vector3(0.0, FLOOR + 2.05, FRONT + 0.02), 0.0, Vector2(1.25, 0.72), Color(1.0, 0.35, 0.65), "床\nSHINE-O\nFLOORS YOU CAN\nLOOK UP TO", 0.0024)
	shop.add_day_glow(screen)


func _build_kitchen(batch: MeshBatch) -> void:
	FurnitureKit.steel_table(self, Vector3(RIGHT - 0.42, FLOOR, 1.75), 90.0, Vector2(2.1, 0.6), Color(0.42, 0.43, 0.42))
	var top := FLOOR + 0.92
	var x := RIGHT - 0.42
	# A ring, lit, with the rice on it.
	batch.bevel_box(FurnitureKit.black_iron(), Vector3(0.42, 0.08, 0.36), Transform3D(Basis.IDENTITY, Vector3(x, top + 0.04, 1.2)), 0.015, false)
	batch.cylinder(MegablockKit.glow(Color(1.0, 0.25, 0.06), 3.0), 0.12, 0.006, Transform3D(Basis.IDENTITY, Vector3(x, top + 0.084, 1.2)), true, false, 18)
	batch.lathe(FurnitureKit.steel(), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.13, 0.0), Vector2(0.145, 0.03), Vector2(0.145, 0.19), Vector2(0.16, 0.2), Vector2(0.13, 0.22), Vector2(0.03, 0.25), Vector2(0.03, 0.27), Vector2(0.0, 0.275)]), Transform3D(Basis.IDENTITY, Vector3(x, top + 0.088, 1.2)), 20)
	# Basin, tap, and the water it's allowed.
	batch.lathe(FurnitureKit.steel(), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.17, 0.0), Vector2(0.23, 0.12), Vector2(0.24, 0.12), Vector2(0.18, -0.01)]), Transform3D(Basis.IDENTITY, Vector3(x, top + 0.01, 1.95)), 20)
	batch.rod(FurnitureKit.bright_metal(), 0.014, Vector3(RIGHT - 0.1, top + 0.36, 1.95), Vector3(x + 0.08, top + 0.36, 1.95), true)
	batch.rod(FurnitureKit.bright_metal(), 0.012, Vector3(x + 0.08, top + 0.36, 1.95), Vector3(x + 0.08, top + 0.27, 1.95), true)
	batch.bevel_box(FurnitureKit.black_iron(), Vector3(0.05, 0.13, 0.2), Transform3D(Basis.IDENTITY, Vector3(RIGHT - 0.1, top + 0.52, 2.3)), 0.01, false)
	batch.box(MegablockKit.glow(Color(0.25, 0.85, 1.0), 2.6), Vector3(0.006, 0.05, 0.13), Transform3D(Basis.IDENTITY, Vector3(RIGHT - 0.128, top + 0.54, 2.3)), false)
	for i in 6:
		batch.lathe(FurnitureKit.paint([Color(0.5, 0.12, 0.08), Color(0.14, 0.2, 0.3)][i % 2]), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.035, 0.0), Vector2(0.072, 0.055), Vector2(0.066, 0.055), Vector2(0.0, 0.02)]), Transform3D(Basis.IDENTITY, Vector3(x - 0.05, top + 0.005 + i * 0.022, 2.55)), 14)
	FurnitureKit.wall_shelf(self, Vector3(RIGHT - 0.06, FLOOR + 1.62, 1.75), -90.0, 1.7, true, 91)
	GrimeKit.model(self, "plastic_jerrycan", Vector3(RIGHT - 0.35, FLOOR, 3.05), 70.0, 1.0, false)
	GrimeKit.model(self, "plastic_jerrycan", Vector3(RIGHT - 0.4, FLOOR, 3.42), 95.0, 1.0, false)
	MegablockKit.vent(self, Vector3(RIGHT - 0.06, FLOOR + 2.75, 1.3), -90.0, true, 0.7)
	# The rules of the house.
	batch.box(BoozerKit.lit_paper(Color(0.5, 0.42, 0.28), 0.4), Vector3(0.006, 0.72, 0.5), Transform3D(Basis(Vector3.RIGHT, 0.03), Vector3(RIGHT - 0.07, FLOOR + 1.75, 3.25)), false)
	TailorKit.words(self, "針を数えて寝る", Vector3(RIGHT - 0.077, FLOOR + 1.75, 3.37), -90.0, 0.088, Color(0.1, 0.05, 0.04), true, true)
	var rules := BoozerKit.text(self, "COUNT\nYOUR\nNEEDLES\nTHEN\nSLEEP", Vector3(RIGHT - 0.077, FLOOR + 1.75, 3.17), -90.0, 48, Color(0.35, 0.05, 0.04), true, 0.0011)
	rules.font = MenuStyle.font(700, 0)
	# A shelf for whoever's listening.
	batch.box(BoozerKit.wood(Color(0.45, 0.32, 0.22), 0.7), Vector3(0.26, 0.03, 0.55), Transform3D(Basis.IDENTITY, Vector3(RIGHT - 0.18, FLOOR + 2.05, 4.25)), false)
	batch.bevel_box(BoozerKit.wood(Color(0.55, 0.4, 0.27), 0.6), Vector3(0.14, 0.22, 0.2), Transform3D(Basis.IDENTITY, Vector3(RIGHT - 0.16, FLOOR + 2.175, 4.25)), 0.008, false)
	batch.prism(BoozerKit.wood(Color(0.3, 0.2, 0.14), 0.7), PackedVector2Array([Vector2(-0.17, 0.0), Vector2(0.17, 0.0), Vector2(0.0, 0.11)]), 0.2, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(RIGHT - 0.16, FLOOR + 2.285, 4.25)), false)
	for side: float in [-0.2, 0.2]:
		batch.cylinder(FurnitureKit.cloth(TailorKit.CREAM), 0.014, 0.07, Transform3D(Basis.IDENTITY, Vector3(RIGHT - 0.2, FLOOR + 2.1, 4.25 + side)), true, false, 8)
		batch.box(MegablockKit.glow(Color(1.0, 0.6, 0.2), 4.0), Vector3(0.01, 0.022, 0.01), Transform3D(Basis.IDENTITY, Vector3(RIGHT - 0.2, FLOOR + 2.148, 4.25 + side)), false)


# --- Orie's corner --------------------------------------------------------------------

func _build_corner(batch: MeshBatch) -> void:
	for i in 2:
		batch.quad_from_sheet(TailorKit.tatami(), Vector2(0.9, 2.1), Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(2.35 + i * 0.92, FLOOR + 0.022, 5.95)), Rect2(0.0, 0.0, 1.0, 1.0))
	var bed := Vector3(3.12, FLOOR, 5.75)
	batch.bevel_box(FurnitureKit.cloth(Color(0.5, 0.46, 0.38)), Vector3(0.88, 0.12, 1.8), Transform3D(Basis.IDENTITY, bed + Vector3(0.0, 0.08, 0.0)), 0.045, false)
	batch.bevel_box(TailorKit.sashiko(), Vector3(0.94, 0.09, 1.2), Transform3D(Basis(Vector3.UP, 0.04), bed + Vector3(0.0, 0.17, 0.3)), 0.04, false)
	batch.bevel_box(FurnitureKit.cloth(Color(0.6, 0.55, 0.45)), Vector3(0.44, 0.11, 0.26), Transform3D(Basis.IDENTITY, bed + Vector3(0.0, 0.19, -0.7)), 0.05, false)
	var screen := GrimeKit.model(self, "chinese_screen_panels", Vector3(1.98, FLOOR, 5.55), 82.0, 0.92, true)
	if screen:
		TailorKit.age(screen, Color(0.7, 0.66, 0.6))
	# Hung where she sees it first, and you see it from the stairs.
	var stand := Node3D.new()
	stand.name = "Kimono"
	stand.position.y = FLOOR
	add_child(stand)
	TailorKit.kimono_stand(stand, Vector3(3.2, 1.86, 7.75), -118.0)
	batch.box(MegablockKit.glow(Color(1.0, 0.8, 0.5), 2.2), Vector3(0.02, 0.02, 1.2), Transform3D(Basis.IDENTITY, Vector3(RIGHT - 0.08, FLOOR + 2.3, 7.7)), false)


func _build_rails(batch: MeshBatch) -> void:
	var pipe := TailorKit.iron()
	var z := HOLE.position.y - 0.03
	var corner := Vector3(HOLE.position.x, FLOOR, z)
	for y: float in [0.5, 0.98]:
		batch.rod(pipe, 0.022, corner + Vector3.UP * y, Vector3(HOLE.end.x, FLOOR + y, z), true)
		batch.rod(pipe, 0.022, corner + Vector3.UP * y, Vector3(corner.x, FLOOR + y, BACK), true)
	for i in 4:
		batch.rod(pipe, 0.02, Vector3(lerpf(HOLE.position.x, HOLE.end.x, i / 3.0), FLOOR, z), Vector3(lerpf(HOLE.position.x, HOLE.end.x, i / 3.0), FLOOR + 0.98, z))
	batch.add_solid(Vector3(HOLE.size.x, 1.0, 0.05), Transform3D(Basis.IDENTITY, Vector3(HOLE.get_center().x, FLOOR + 0.5, z)))
	batch.add_solid(Vector3(0.05, 1.0, HOLE.size.y), Transform3D(Basis.IDENTITY, Vector3(HOLE.position.x, FLOOR + 0.5, HOLE.get_center().y)))


func _build_washing() -> void:
	var lines := MeshBatch.new()
	for z: float in [4.75, 5.85]:
		lines.rod(NewsKit.cable(), 0.006, Vector3(LEFT + 1.05, FLOOR + 2.72, z), Vector3(1.4, FLOOR + 2.78, z))
	var i := 0
	for piece: Array in [[-2.1, 4.75, 0.55, 0.75, 3], [-1.4, 4.75, 0.4, 0.5, 6], [-0.8, 4.75, 0.6, 0.85, 12], [0.1, 4.75, 0.3, 0.4, 8], [0.75, 4.75, 0.5, 0.7, 15], [-1.8, 5.85, 0.6, 0.7, 13], [-0.9, 5.85, 0.45, 0.8, 0], [0.0, 5.85, 0.6, 0.55, 7], [0.85, 5.85, 0.4, 0.75, 14]]:
		TailorKit.slung(self, TailorKit.cloths(), Transform3D(Basis(Vector3.UP, 0.06 * (i % 3 - 1)), Vector3(piece[0], FLOOR + 2.74, piece[1])), Vector2(piece[2], piece[3]), 0.22, TailorKit.uv(piece[4]), i)
		i += 1
	# Socks. Nobody's.
	for k in 7:
		lines.bevel_box(FurnitureKit.cloth([Color(0.5, 0.48, 0.42), Color(0.3, 0.1, 0.1), Color(0.15, 0.2, 0.3)][k % 3]), Vector3(0.075, 0.2, 0.02), Transform3D(Basis(Vector3.BACK, 0.08 * (k % 3 - 1)), Vector3(-0.35 + k * 0.05 + (0.62 if k > 3 else 0.0), FLOOR + 2.64, 4.75)), 0.008, false)
	lines.build(self, "Lines", false)
	for stain: Array in [["leak", Vector3(RIGHT - 0.055, FLOOR + 2.4, 5.4), Vector2(1.6, 2.4), -90.0], ["water_mould", Vector3(RIGHT - 0.055, FLOOR + 1.2, 6.7), Vector2(1.1, 1.2), -90.0], ["leak", Vector3(0.6, FLOOR + 2.3, BACK - 0.03), Vector2(1.9, 2.4), 180.0], ["rust_streak", Vector3(2.4, FLOOR + 2.2, BACK - 0.03), Vector2(1.0, 2.6), 180.0]]:
		MegablockKit.wall_decal(self, stain[0], stain[1], stain[2], stain[3])
	for stain: Array in [["dirt", Vector3(0.7, FLOOR + 0.024, 4.8), Vector3(3.0, 0.0, 2.4)], ["puddle", Vector3(2.6, FLOOR + 0.025, 2.5), Vector3(1.0, 0.0, 0.8)], ["oil", Vector3(2.5, FLOOR + 0.024, 1.4), Vector3(0.9, 0.0, 0.8)]]:
		MegablockKit.decal(self, stain[0], stain[1], stain[2], (stain[1] as Vector3).z * 50.0)
	MegablockKit.litter(self, Vector3(1.2, FLOOR + 0.025, 6.2), 0.8, 7, 91)


func _build_lights() -> void:
	shop.add_day_light(shop.add_lamp("BunkPink", Vector3(-2.3, FLOOR + 1.3, 1.6), Color(1.0, 0.25, 0.55), 2.4, 3.8, PracticalLight.Kind.NEON))
	shop.add_day_light(shop.add_lamp("BunkBlue", Vector3(-2.3, FLOOR + 1.4, 5.6), Color(0.35, 0.65, 1.0), 2.6, 4.2))
	shop.add_day_light(shop.add_lamp("TableLamp", TABLE + Vector3(0.0, 1.75, 0.0), TailorKit.LAMP, 3.0, 5.0))
	shop.add_day_light(shop.add_lamp("KitchenLamp", Vector3(RIGHT - 0.7, FLOOR + 2.0, 1.9), Color(0.75, 0.95, 1.0), 3.6, 4.4))
	shop.add_day_light(shop.add_lamp("CornerLamp", Vector3(2.5, FLOOR + 2.1, 6.7), Color(1.0, 0.75, 0.45), 3.0, 4.6))
	var bulb := shop.add_bulb(TABLE + Vector3(0.0, 1.85, 0.0), 0.045, 4.0)
	shop.add_day_glow(bulb)
	var cord := MeshBatch.new()
	cord.rod(FurnitureKit.black_iron(), 0.006, TABLE + Vector3(0.0, 1.9, 0.0), Vector3(TABLE.x, TOP, TABLE.z))
	cord.build(self, "Cord", false)
