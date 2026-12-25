class_name KingsBarrack
extends RefCounted
## The barrack on Floor 2 (KingsQuarter): six flats in two rows behind the
## north fronts, with most of the walls between them knocked down, some by
## the Kings and some by whatever came through the ceiling. What's left of
## the walls still has each flat's paint on it. The Kings sleep along the
## back wall and lift by the front; the junkies get the corner by the
## Kronos table.

## The walls that were there: the party wall down the middle, and the ones
## between flats. [from, to (x, z), stretches still standing along it (m),
## paint one side, paint the other].
const WALLS: Array = [
	[Vector2(31.4, -18.45), Vector2(31.4, 9.25), [Vector2(0.0, 2.4), Vector2(8.6, 11.0), Vector2(20.0, 22.6), Vector2(26.2, 27.7)], Color(0.42, 0.46, 0.36), Color(0.5, 0.4, 0.3)],
	[Vector2(21.55, -12.6), Vector2(31.4, -12.6), [Vector2(0.0, 3.0), Vector2(8.0, 9.85)], Color(0.36, 0.44, 0.48), Color(0.52, 0.42, 0.32)],
	[Vector2(31.4, -12.6), Vector2(41.25, -12.6), [Vector2(0.0, 1.4), Vector2(6.4, 9.85)], Color(0.5, 0.34, 0.3), Color(0.4, 0.46, 0.42)],
	[Vector2(21.55, -3.0), Vector2(31.4, -3.0), [Vector2(0.0, 4.2)], Color(0.52, 0.42, 0.32), Color(0.34, 0.42, 0.36)],
	[Vector2(31.4, -3.0), Vector2(41.25, -3.0), [Vector2(7.0, 9.85)], Color(0.4, 0.46, 0.42), Color(0.5, 0.46, 0.34)],
	[Vector2(21.55, 3.6), Vector2(31.4, 3.6), [Vector2(0.0, 1.4), Vector2(6.0, 9.85)], Color(0.34, 0.42, 0.36), Color(0.5, 0.36, 0.34)],
	[Vector2(31.4, 3.6), Vector2(41.25, 3.6), [Vector2(0.0, 2.2), Vector2(5.6, 9.85)], Color(0.5, 0.46, 0.34), Color(0.36, 0.4, 0.48)],
]
const COLUMN := 0.5
const THICK := 0.22
## Where the ceiling's down, and how far up you can see through it.
const HOLE := Rect2(33.0, -2.2, 4.4, 4.4)
const ABOVE := 2.6
const BLANKETS: Array[Color] = [Color(0.4, 0.13, 0.1), Color(0.28, 0.3, 0.24), Color(0.3, 0.27, 0.22), Color(0.22, 0.25, 0.32)]
## [x, z, colour, energy, range, kind]. No more than eight reach any one tile.
const LAMPS: Array = [
	[26.4, -5.4, KingsQuarter.SODIUM, 1.5, 8.0, PracticalLight.Kind.STEADY],
	[37.0, -8.2, KingsQuarter.TUBE, 1.1, 7.5, PracticalLight.Kind.FLUORESCENT],
	[36.6, -15.6, KingsQuarter.RED, 1.4, 7.0, PracticalLight.Kind.STEADY],
	[26.0, 0.4, KingsQuarter.TUBE, 1.3, 7.5, PracticalLight.Kind.STEADY],
	[27.4, 6.6, KingsQuarter.SODIUM, 1.3, 7.5, PracticalLight.Kind.FLUORESCENT],
	[37.4, 6.4, KingsQuarter.SODIUM, 1.2, 7.0, PracticalLight.Kind.STEADY],
]


static var _papers := {}


static func dress(q: KingsQuarter, i: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2021
	q.shell(i, GrimeMaterials.concrete_floor(RoomGrid.FLOOR_TINT), HOLE)
	for wall: Array in WALLS:
		_broken_wall(q, i, wall, rng)
	_hole(q, i, rng)
	_front_breach(q, i, rng)
	_bunks(q, i, rng)
	_fire(q, i)
	_iron(q, i)
	_kronos_table(q, i)
	_junkies_corner(q, i)
	_tables(q, i)
	_walls(q, i)
	for entry: Array in LAMPS:
		q.lamp(i, Vector3(entry[0], KingsQuarter.HEIGHT - 0.1, entry[1]), entry[2], entry[3], entry[4], entry[5], entry[0] > 31.0)
	FloorGrime.strew(q, i, KingsQuarter.BARRACK.grow(-0.4), 210, 2101)
	FloorGrime.cables(q, i, KingsQuarter.BARRACK.grow(-0.3), 6, 2102)
	var room := q.room_root(i)
	MegablockKit.rubbish_pile(room, Vector3(22.6, 0.0, 8.4), 0.8, 2103)
	MegablockKit.rubbish_pile(room, Vector3(40.5, 0.0, 2.6), 0.7, 2104)
	for k in 6:
		var at: Vector2 = [Vector2(26.0, -14.6), Vector2(33.6, -6.4), Vector2(25.6, 0.8), Vector2(35.4, 6.8), Vector2(28.4, 6.4), Vector2(38.4, -13.6)][k]
		MegablockKit.litter(room, Vector3(at.x, 0.03, at.y), 3.0, 26, 2110 + k)
	var middle := Vector3(31.4, 1.6, -4.6)
	q.hook(i, "atmo_dust", middle, {"extents": q.world_extents(Vector3(9.5, 1.5, 13.5)), "strength": 1.4})
	q.hook(i, "atmo_crowd", middle, {"strength": 0.3})
	for at: Vector3 in [Vector3(34.0, 3.0, -1.0), Vector3(24.0, 3.0, -15.0), Vector3(39.0, 3.0, 5.0)]:
		q.hook(i, "atmo_drip", at)


# --- Walls knocked through --------------------------------------------------------------

## A wall with `standing` stretches of it left, each ragged where it was
## broken off, rebar showing, and a line of rubble where the rest was.
static func _broken_wall(q: KingsQuarter, i: int, wall: Array, rng: RandomNumberGenerator) -> void:
	var from := Vector3(wall[0].x, 0.0, wall[0].y)
	var to := Vector3(wall[1].x, 0.0, wall[1].y)
	var length := from.distance_to(to)
	var along := (to - from) / length
	var turn := Basis(Vector3.UP, atan2(-along.z, along.x))
	var concrete := MegablockKit.concrete()
	var d := 0.0
	for stretch: Vector2 in wall[2]:
		_rubble(q, i, from + along * d, from + along * stretch.x, rng)
		d = stretch.y
		var start_free := stretch.x > 0.05
		var end_free := stretch.y < length - 0.05
		var solid_from := stretch.x + (COLUMN * 2.0 if start_free else 0.0)
		var solid_to := stretch.y - (COLUMN * 2.0 if end_free else 0.0)
		_wall_box(q, i, concrete, from + along * (solid_from + solid_to) / 2.0, turn, solid_to - solid_from, KingsQuarter.HEIGHT, wall)
		# Two courses stepping down to where it was broken off.
		for side: float in [-1.0, 1.0]:
			if not (start_free if side < 0.0 else end_free):
				continue
			for k in 2:
				var edge := (solid_from if side < 0.0 else solid_to) + side * COLUMN * (k + 0.5)
				var tall := KingsQuarter.HEIGHT * (rng.randf_range(0.5, 0.78) if k == 0 else rng.randf_range(0.16, 0.4))
				var at := from + along * edge
				_wall_box(q, i, concrete, at, turn, COLUMN, tall, wall)
				for bar in 2:
					var foot := at + Vector3.UP * (tall - 0.05) + along * rng.randf_range(-0.18, 0.18)
					q.batch_at(i, at).rod(MegablockKit.rusted_metal(), 0.012, foot, foot + Vector3(rng.randf_range(-0.12, 0.12), rng.randf_range(0.2, 0.5), rng.randf_range(-0.12, 0.12)) + along * side * 0.15)
	_rubble(q, i, from + along * d, to, rng)


static func _wall_box(q: KingsQuarter, i: int, concrete: Material, at: Vector3, turn: Basis, wide: float, tall: float, wall: Array) -> void:
	var batch := q.batch_at(i, at)
	var xform := Transform3D(turn, at + Vector3.UP * tall / 2.0)
	batch.box(concrete, Vector3(wide, tall, THICK), xform)
	# The paper still on it: a different flat either side.
	for side: float in [-1.0, 1.0]:
		var paint: Color = wall[3] if side < 0.0 else wall[4]
		var face := xform * Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI), Vector3(0.0, -0.06, side * (THICK / 2.0 + 0.006)))
		batch.quad(_paper(paint), Vector2(wide - 0.04, tall - 0.24), face)
		FloorGrime.coat_wall(batch, Vector2(wide - 0.04, tall - 0.12), face)
		batch.box(MegablockKit.flat(paint.darkened(0.45), 0.9), Vector3(wide, 0.14, 0.02), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, -tall / 2.0 + 0.07, side * (THICK / 2.0 + 0.01))), false)


## Painted paper gone brown and patchy: the block's concrete, in a colour.
static func _paper(color: Color) -> StandardMaterial3D:
	if not _papers.has(color):
		var paper := MegablockKit.concrete().duplicate() as StandardMaterial3D
		paper.albedo_color = Color(color.r * 1.9, color.g * 1.9, color.b * 1.9)
		_papers[color] = paper
	return _papers[color]


## Broken blocks along the line a wall used to stand on, low enough to walk
## over.
static func _rubble(q: KingsQuarter, i: int, from: Vector3, to: Vector3, rng: RandomNumberGenerator) -> void:
	var length := from.distance_to(to)
	for k in int(length * 3.0):
		var at := from.lerp(to, rng.randf()) + Vector3(rng.randf_range(-0.35, 0.35), 0.0, rng.randf_range(-0.35, 0.35))
		var size := Vector3(rng.randf_range(0.08, 0.32), rng.randf_range(0.04, 0.12), rng.randf_range(0.08, 0.28))
		q.batch_at(i, at).box(MegablockKit.concrete(), size, Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.2, 0.2), rng.randf() * TAU, rng.randf_range(-0.2, 0.2))), at + Vector3.UP * size.y * 0.4), false)


## The hole in the ceiling: the slab hanging off its bars, a heap where the
## rest of it landed, and somebody's front room on Floor 3 in the dark.
static func _hole(q: KingsQuarter, i: int, rng: RandomNumberGenerator) -> void:
	var c := Vector3(HOLE.get_center().x, 0.0, HOLE.get_center().y)
	var batch := q.batch_at(i, c)
	var concrete := MegablockKit.concrete()
	var top := KingsQuarter.HEIGHT + RoomGrid.ROOF
	var half := HOLE.size / 2.0
	for side: float in [-1.0, 1.0]:
		batch.box_at(concrete, Vector3(0.2, ABOVE, HOLE.size.y + 0.4), c + Vector3(side * (half.x + 0.1), top + ABOVE / 2.0, 0.0))
		batch.box_at(concrete, Vector3(HOLE.size.x, ABOVE, 0.2), c + Vector3(0.0, top + ABOVE / 2.0, side * (half.y + 0.1)))
	batch.box_at(MegablockKit.flat(Color(0.04, 0.04, 0.045)), Vector3(HOLE.size.x + 0.4, 0.2, HOLE.size.y + 0.4), c + Vector3(0.0, top + ABOVE, 0.0))
	# Bites out of a square hole: pieces of slab still clinging to the edge.
	for k in 14:
		var side := k % 4
		var slide := rng.randf_range(-0.9, 0.9)
		var reach := rng.randf_range(0.3, 0.9)
		var at := Vector3(slide * half.x, 0.0, half.y - reach / 2.0) if side == 0 else Vector3(slide * half.x, 0.0, -half.y + reach / 2.0) if side == 1 else Vector3(half.x - reach / 2.0, 0.0, slide * half.y) if side == 2 else Vector3(-half.x + reach / 2.0, 0.0, slide * half.y)
		var size := Vector3(rng.randf_range(0.5, 1.1), 0.26, reach) if side < 2 else Vector3(reach, 0.26, rng.randf_range(0.5, 1.1))
		batch.box(concrete, size, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.15, 0.15)), c + at + Vector3.UP * (KingsQuarter.HEIGHT + 0.15)), false)
		var tip := c + at + Vector3.UP * (KingsQuarter.HEIGHT + 0.1)
		batch.rod(MegablockKit.rusted_metal(), 0.013, tip, tip + Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.7, -0.2), rng.randf_range(-0.3, 0.3)))
	# The slab that came down, on its side on the heap.
	batch.box(concrete, Vector3(2.4, 0.26, 1.9), Transform3D(Basis.from_euler(Vector3(0.12, 0.5, 0.62)), c + Vector3(0.7, 0.72, 0.4)))
	batch.box(concrete, Vector3(1.5, 0.26, 1.2), Transform3D(Basis.from_euler(Vector3(-0.3, 1.4, -0.35)), c + Vector3(-0.8, 0.36, -0.7)))
	for k in 26:
		var spot := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.2, 2.2)
		var s := Vector3(rng.randf_range(0.15, 0.6), rng.randf_range(0.1, 0.35), rng.randf_range(0.15, 0.5)) * (1.3 - spot.length() * 0.35)
		batch.box(concrete, s, Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))), c + Vector3(spot.x, s.y * 0.35, spot.y)), k % 3 == 0)
	MegablockKit.rubbish_pile(q.room_root(i), c + Vector3(-1.2, 0.0, 1.0), 0.8, 2022)
	# Cold light coming down from wherever Floor 3 gets it.
	q.glow_light(i, c + Vector3(0.0, top + 1.4, 0.0), Color(0.55, 0.7, 0.95), 1.6, 7.0, PracticalLight.Kind.FLUORESCENT)
	# Props under what's left either side of it.
	for at: Vector3 in [Vector3(32.4, 0.0, -2.9), Vector3(38.0, 0.0, 1.4), Vector3(29.0, 0.0, -9.4), Vector3(25.2, 0.0, 2.6)]:
		var post := q.batch_at(i, at)
		post.rod(MegablockKit.rusted_metal(), 0.05, at, at + Vector3.UP * KingsQuarter.HEIGHT)
		post.rod(FurnitureKit.bright_metal(), 0.065, at, at + Vector3.UP * 1.7)
		for y: float in [0.02, KingsQuarter.HEIGHT - 0.04]:
			post.box_at(FurnitureKit.black_iron(), Vector3(0.3, 0.04, 0.3), at + Vector3.UP * y, false)
		post.add_solid(Vector3(0.16, KingsQuarter.HEIGHT, 0.16), Transform3D(Basis.IDENTITY, at + Vector3.UP * KingsQuarter.HEIGHT / 2.0))


## The breach in the north fronts: the edges ragged, and the Kings' colours
## over it on the inside.
static func _front_breach(q: KingsQuarter, i: int, rng: RandomNumberGenerator) -> void:
	for z: float in [-KingsQuarter.NORTH_BREACH.y, -KingsQuarter.NORTH_BREACH.x]:
		var side := 1.0 if z < -6.0 else -1.0
		for k in 5:
			var size := Vector3(0.42, rng.randf_range(0.3, 0.6), rng.randf_range(0.12, 0.4))
			var at := Vector3(21.4, 0.25 + k * 0.5, z + side * size.z / 2.0)
			q.batch_at(i, at).box(MegablockKit.concrete(), size, Transform3D(Basis(Vector3.RIGHT, rng.randf_range(-0.2, 0.2)), at))
	_rubble(q, i, Vector3(21.4, 0.0, -8.4), Vector3(21.4, 0.0, -4.8), rng)
	FurnitureKit.banner(q.room_root(i), Vector3(21.66, 2.95, -10.4), 90.0, Color(0.38, 0.05, 0.05), Color(0.9, 0.65, 0.2), 1.2, 2.2, "KK")


# --- What the Kings have put in it -------------------------------------------------------

## Bunks two high along the back wall, heads to it, lockers between.
static func _bunks(q: KingsQuarter, i: int, rng: RandomNumberGenerator) -> void:
	var room := q.room_root(i)
	var row: Array[float] = [-17.4, -15.4, -10.9, -8.9, -6.9, -4.6, -1.4, 0.6, 5.2, 7.2]
	for k in row.size():
		FurnitureKit.bunk(room, Vector3(40.15, 0.0, row[k]), -90.0, BLANKETS[k % BLANKETS.size()], k % 3 != 1)
	FurnitureKit.locker_bank(room, Vector3(40.9, 0.0, -13.4), -90.0, 2, Color(0.4, 0.2, 0.16), 21)
	FurnitureKit.locker_bank(room, Vector3(40.9, 0.0, 2.55), -90.0, 3, Color(0.4, 0.2, 0.16), 27)
	for k in 5:
		GrimeKit.model(room, ["trashbag", "russian_food_cans_01", "old_military_crate", "trashbag", "plastic_crate_03"][k], Vector3(38.4, 0.0, row[k * 2] + 1.0), rng.randf() * 360.0, 1.0, k in [2, 4])
	q.stash(i, "barrack locker", "A row of dented red lockers. One's been left on the latch. There's a crown scratched into the door, and under it somebody's mum's address.", {"imperial_kin": 14, "canned_food": 1, "bandage_roll": 1}, Vector3(40.0, 0.0, 2.55))
	q.stash(i, "King's footlocker", "An army footlocker at the end of a bunk, chained to it. Whoever it belongs to can bench the bunk.", {"imperial_kin": 28, "kronos": 1, "numbrel": 1}, Vector3(38.5, 0.0, -8.0), 2)
	MegablockKit.crate(room, Vector3(38.5, 0.0, -8.0), 90.0, "military")


## A burn barrel with whatever there was to sit on round it.
static func _fire(q: KingsQuarter, i: int) -> void:
	var room := q.room_root(i)
	var fire := Vector3(26.2, 0.0, -9.4)
	GrimeKit.burn_barrel(room, fire)
	GrimeKit.model(room, "sofa_02", fire + Vector3(0.2, 0.0, -2.0), 0.0)
	GrimeKit.model(room, "sofa_02", fire + Vector3(-2.6, 0.0, -0.2), 90.0)
	GrimeKit.model(room, "metal_stool_01", fire + Vector3(1.6, 0.0, 0.5), 20.0)
	GrimeKit.model(room, "old_tyre", fire + Vector3(1.4, 0.0, -1.1), 0.0)
	FurnitureKit.rug(room, fire + Vector3(-0.4, 0.0, -0.4), Vector2(4.0, 2.8), 6.0, Color(0.28, 0.12, 0.1), Color(0.55, 0.42, 0.22))
	MegablockKit.litter(room, fire, 3.0, 50, 2023)
	MegablockKit.decal(room, "scorch", fire + Vector3(0.0, 0.05, 0.0), Vector3(2.2, 0.0, 2.2))


## The iron by the front wall, and a cracked mirror to look at it in.
static func _iron(q: KingsQuarter, i: int) -> void:
	var room := q.room_root(i)
	var iron := FurnitureKit.black_iron()
	for k in 2:
		var at := Vector3(24.4 + k * 2.6, 0.0, 0.4)
		var batch := q.batch_at(i, at)
		batch.bevel_box(FurnitureKit.vinyl(Color(0.35, 0.08, 0.07)), Vector3(0.36, 0.09, 1.3), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.46, 0.0)), 0.03)
		for z: float in [-0.5, 0.5]:
			batch.box_at(iron, Vector3(0.3, 0.42, 0.07), at + Vector3(0.0, 0.21, z), false)
		for x: float in [-0.5, 0.5]:
			batch.rod(iron, 0.03, at + Vector3(x, 0.0, -0.62), at + Vector3(x, 1.12, -0.62))
		BrutalistKit.barbell(batch, Transform3D(Basis.IDENTITY, at + Vector3(0.0, 1.1, -0.62)), 1.9, 2 + k)
	var floor_iron := q.batch_at(i, Vector3(25.0, 0.0, -1.6))
	BrutalistKit.barbell(floor_iron, Transform3D(Basis(Vector3.UP, 0.2), Vector3(28.6, 0.24, -1.4)), 2.0, 3)
	for k in 7:
		BrutalistKit.weight_plate(floor_iron, Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.RIGHT, -0.14), Vector3(21.85 + k * 0.09, 0.24, -1.4 + 0.02 * k)), 0.24)
	# The mirror, off a wardrobe; the crack goes through whoever looks.
	var mirror := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(21.67, 1.35, 0.6))
	var glass := q.batch_at(i, mirror.origin)
	glass.bevel_box(FurnitureKit.gunmetal(), Vector3(2.2, 1.7, 0.06), mirror, 0.02, false)
	glass.quad(MegablockKit.flat(Color(0.5, 0.54, 0.56), 0.08, 0.9), Vector2(2.06, 1.56), mirror * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.034)))
	var crack := MegablockKit.flat(Color(0.04, 0.04, 0.05), 0.6)
	var hit := Vector3(0.35, 0.25, 0.038)
	for ray: Vector2 in [Vector2(-1.35, 0.5), Vector2(-0.9, -0.95), Vector2(0.65, -0.6), Vector2(0.4, 0.5), Vector2(-0.2, 0.52), Vector2(0.1, -1.0)]:
		glass.rod(crack, 0.004, mirror * hit, mirror * (hit + Vector3(ray.x, ray.y, 0.0)))
	q.mark(i, "kings_count", Vector3(21.4, 1.7, 2.75 - 0.35), Vector2(1.5, 0.95), 90.0)
	GrimeKit.model(room, "plastic_jerrycan", Vector3(22.0, 0.0, 1.9), 40.0)
	MegablockKit.decal(room, "dirt", Vector3(25.6, 0.05, 0.2), Vector3(4.4, 0.0, 2.6), 10.0)


## Where the pins are handed out: a table across the corner, two tanks behind
## it and a King to say no.
static func _kronos_table(q: KingsQuarter, i: int) -> void:
	var room := q.room_root(i)
	var table := Vector3(34.6, 0.0, -16.2)
	var batch := q.batch_at(i, table)
	FurnitureKit.steel_table(room, table, 90.0, Vector2(2.2, 0.8), Color(0.45, 0.42, 0.38))
	KingsDistillery.pin_rack(batch, Transform3D(Basis(Vector3.UP, PI / 2.0), table + Vector3(0.0, 0.78, 0.5)), 7)
	KingsDistillery.pin_rack(batch, Transform3D(Basis(Vector3.UP, PI / 2.0), table + Vector3(0.05, 0.78, -0.5)), 7)
	for z: float in [-17.7, -17.0]:
		BrutalistKit.kronos_tank(batch, Transform3D(Basis.IDENTITY, Vector3(36.7, 0.0, z)), 1.2)
	q.glow_light(i, Vector3(36.0, 1.4, -17.0), BrutalistKit.KRONOS_AMBER, 1.1, 4.0)
	FurnitureKit.wall_shelf(room, Vector3(35.4, 1.6, -18.45), 0.0, 1.6, true, 41)
	BrutalistKit.sandbags(batch, Vector3(33.2, 0.0, -17.4), Vector3(33.2, 0.0, -15.2), 3)
	q.mark(i, "kings_skinnies", Vector3(37.9, 1.9, -18.6), Vector2(2.4, 1.2), 0.0)
	q.stash(i, "pin tray", "Amber pins in a steel tray, brass caps up, six to a row. The King behind the table has counted them. Badly, but he's counted them.", {"kronos": 2}, table + Vector3(-0.2, 0.8, 0.0))


## The corner nearest the pins, where the ones who can't get up again lie.
static func _junkies_corner(q: KingsQuarter, i: int) -> void:
	var room := q.room_root(i)
	var card := MegablockKit.flat(Color(0.42, 0.33, 0.22), 0.98)
	for spot: Array in [[Vector3(22.6, 0.0, -17.4), 0.1], [Vector3(25.0, 0.0, -17.6), -0.25], [Vector3(27.6, 0.0, -17.2), 0.2], [Vector3(22.7, 0.0, -14.2), 1.5], [Vector3(29.6, 0.0, -14.4), 1.2]]:
		mattress(q.batch_at(i, spot[0]), Transform3D(Basis(Vector3.UP, spot[1]), spot[0]), BLANKETS[int(spot[0].x) % BLANKETS.size()])
		q.batch_at(i, spot[0]).box(card, Vector3(0.9, 0.015, 1.3), Transform3D(Basis(Vector3.UP, spot[1] + 0.5), spot[0] + Vector3(0.8, 0.02, 0.7)), false)
	GrimeKit.model(room, "barrel_stove", Vector3(25.8, 0.0, -14.8), 40.0)
	q.glow_light(i, Vector3(25.8, 0.9, -14.4), Color(1.0, 0.5, 0.2), 1.4, 5.5, PracticalLight.Kind.FIRE)
	GrimeKit.model(room, "cardboard_box_01", Vector3(24.0, 0.0, -13.2), 25.0)
	GrimeKit.model(room, "wicker_basket_01", Vector3(28.6, 0.0, -18.0), 0.0)
	GrimeKit.model(room, "street_rat", Vector3(30.4, 0.0, -17.6), 200.0, 1.0, false)
	MegablockKit.rubbish_pile(room, Vector3(30.2, 0.0, -13.4), 0.8, 2024)
	MegablockKit.litter(room, Vector3(25.8, 0.0, -15.6), 3.6, 70, 2025)
	MegablockKit.decal(room, "puddle", Vector3(28.2, 0.05, -15.4), Vector3(2.2, 0.0, 1.6), 20.0)
	# Pins they've finished with.
	var empty := MegablockKit.flat(Color(0.55, 0.45, 0.28), 0.2, 0.1)
	for k in 40:
		var a := k * 2.399
		var at := Vector3(26.2, 0.02, -15.8) + Vector3(cos(a), 0.0, sin(a) * 0.55) * sqrt(k / 40.0) * 4.2
		q.batch_at(i, at).cylinder(empty, 0.011, 0.1, Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, PI / 2.0), at), true, false, 6)
	q.stash(i, "coat pile", "Everyone's coat, in one heap, for everyone. Something in it rustles.", {"imperial_kin": 3, "scrap": 2}, Vector3(28.6, 0.0, -17.6)).is_theirs = false
	q.mark(i, "den_tally", Vector3(24.8, 1.2, -18.6), Vector2(2.2, 0.7), 0.0)


## A mattress on the floor, stained, with a blanket kicked down it.
static func mattress(batch: MeshBatch, xform: Transform3D, blanket: Color) -> void:
	batch.bevel_box(FurnitureKit.vinyl(Color(0.4, 0.36, 0.28)), Vector3(0.95, 0.18, 1.95), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.09, 0.0)), 0.05, false)
	batch.box(FurnitureKit.cloth(blanket), Vector3(0.98, 0.04, 0.9), xform * Transform3D(Basis(Vector3.UP, 0.12), Vector3(0.0, 0.2, 0.45)), false)
	batch.bevel_box(FurnitureKit.cloth(Color(0.5, 0.47, 0.4)), Vector3(0.55, 0.1, 0.32), xform * Transform3D(Basis(Vector3.UP, 0.1), Vector3(0.05, 0.22, -0.74)), 0.04, false)


## A card table, a set nobody's watching and the rota.
static func _tables(q: KingsQuarter, i: int) -> void:
	var room := q.room_root(i)
	var cards := Vector3(35.4, 0.0, -7.2)
	FurnitureKit.round_table(room, cards)
	for k in 3:
		var a := k * TAU / 3.0 + 0.4
		GrimeKit.model(room, ["metal_stool_02", "plastic_monobloc_chair_01", "SchoolChair_01"][k], cards + Vector3(cos(a), 0.0, sin(a)) * 1.15, rad_to_deg(-a) - 90.0)
	var batch := q.batch_at(i, cards)
	for k in 9:
		var a := k * 1.7
		batch.box(MegablockKit.flat(Color(0.75, 0.7, 0.58), 0.8), Vector3(0.07, 0.004, 0.1), Transform3D(Basis(Vector3.UP, a), cards + Vector3(cos(a) * 0.3, 0.785, sin(a) * 0.3)), false)
	GrimeKit.model(room, "standing_chalkboard_01", Vector3(34.2, 0.0, 8.5), 180.0)
	FurnitureKit.steel_table(room, Vector3(33.0, 0.0, 6.0), 90.0, Vector2(1.5, 0.75))
	GrimeKit.model(room, "Television_01", Vector3(33.0, 0.78, 6.2), 90.0, 0.8, false)
	GrimeKit.model(room, "sofa_02", Vector3(36.0, 0.0, 6.1), -90.0)
	GrimeKit.model(room, "russian_food_cans_01", Vector3(33.0, 0.78, 5.5), 30.0, 1.0, false)
	# Somebody's bathroom: the bath's all that's left, and it's full of ice
	# melt and Kings with bad backs.
	var bath := Vector3(23.0, 0.0, 5.2 - 0.6)
	var tub := q.batch_at(i, bath)
	var enamel := MegablockKit.flat(Color(0.36, 0.33, 0.26), 0.5)
	for side: float in [-1.0, 1.0]:
		tub.bevel_box(enamel, Vector3(1.7, 0.5, 0.07), Transform3D(Basis.IDENTITY, bath + Vector3(0.0, 0.35, side * 0.36)), 0.02, false)
		tub.bevel_box(enamel, Vector3(0.07, 0.5, 0.78), Transform3D(Basis.IDENTITY, bath + Vector3(side * 0.85, 0.35, 0.0)), 0.02, false)
	tub.box_at(MegablockKit.flat(Color(0.2, 0.27, 0.28), 0.1, 0.2), Vector3(1.66, 0.02, 0.7), bath + Vector3(0.0, 0.5, 0.0), false)
	tub.add_solid(Vector3(1.75, 0.6, 0.8), Transform3D(Basis.IDENTITY, bath + Vector3(0.0, 0.3, 0.0)))
	MegablockKit.decal(room, "puddle", bath + Vector3(0.4, 0.05, 0.9), Vector3(1.8, 0.0, 1.0), 12.0)


static func _walls(q: KingsQuarter, i: int) -> void:
	q.mark(i, "kings_crown", Vector3(24.0, 1.75, 9.4), Vector2(2.2, 2.0), 180.0)
	q.mark(i, "kings_two", Vector3(36.6, 1.8, 9.4), Vector2(3.2, 1.6), 180.0)
	q.mark(i, "kings_tax", Vector3(41.4, 2.35, -13.0 + 0.0), Vector2(1.6, 1.0), -90.0)
	q.mark(i, "kings_tax", Vector3(21.4, 1.5, -14.4), Vector2(2.2, 1.3), 90.0)
	q.mark(i, "leak", Vector3(41.4, 2.0, 3.0), Vector2(1.6, 1.9), -90.0)
	q.mark(i, "kings_scrawl_1", Vector3(33.6, 1.7, -18.6), Vector2(4.4, 2.2), 0.0)
	q.mark(i, "kings_scrawl_2", Vector3(41.4, 1.75, 6.9), Vector2(3.8, 1.9), -90.0)
	q.mark(i, "den_awake", Vector3(27.8, 1.5, -18.6), Vector2(1.9, 1.2), 0.0)
	q.plate(i, "GOT PINS? ASK TALLY, 2-23\nNO PINS? LIFT", Vector3(31.0, 2.3, 9.4), 180.0, Color(0.95, 0.75, 0.4), 0.003)
	for at: Vector3 in [Vector3(27.0, 0.05, -5.8), Vector3(35.0, 0.05, -11.0), Vector3(36.0, 0.05, 4.8)]:
		MegablockKit.decal(q.room_root(i), "dirt", at, Vector3(3.6, 0.0, 2.8), at.x * 20.0)
