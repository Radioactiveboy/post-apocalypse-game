class_name SumiGrime
extends RefCounted
## What the hive's done to the Sumi-ba (SumiBa): the roof leaks, the plaster's
## coming off in sheets, the mats are worn through and taped, and there's ink
## on everything. She sweeps. It doesn't show.

const TAPE := Color(0.17, 0.165, 0.15)


## Pipes, cables, stains and rubbish on and around the front.
static func dress_front(shop: Node3D) -> void:
	var wall := -0.012
	for stain: Array in [
		["leak", Vector3(-1.7, 7.6, wall), Vector2(1.7, 4.2)], ["leak", Vector3(2.4, 8.2, wall), Vector2(1.8, 3.4)],
		["rust_streak", Vector3(0.4, 7.0, wall), Vector2(1.3, 3.0)], ["rust_streak", Vector3(2.0, 6.3, wall), Vector2(0.9, 2.2)],
		["dirt", Vector3(0.9, 0.3, -0.045), Vector2(4.4, 0.75)], ["leak", Vector3(-1.24, 0.75, -0.046), Vector2(0.5, 1.4)],
		["dirt", Vector3(-3.5, 0.7, -0.046), Vector2(0.75, 1.5)], ["graffiti_2", Vector3(1.7, 0.24, -0.05), Vector2(1.1, 0.4)],
	]:
		MegablockKit.wall_decal(shop, stain[0], stain[1], stain[2], 180.0)
	for stain: Array in [
		["puddle", Vector3(0.9, 0.0, -1.5), Vector3(2.6, 0.0, 1.3)], ["oil", Vector3(-1.2, 0.0, -1.2), Vector3(2.0, 0.0, 1.2)],
		["dirt", Vector3(2.7, 0.0, -1.0), Vector3(2.6, 0.0, 2.0)], ["dirt", Vector3(-2.4, 0.0, -1.3), Vector3(3.0, 0.0, 2.2)],
	]:
		MegablockKit.decal(shop, stain[0], stain[1], stain[2], (stain[1] as Vector3).x * 40.0)
	GrimeKit.model(shop, "exterior_aircon_unit", Vector3(1.4, 6.75, -0.32), 180.0, 1.0, false, "rusted")
	GrimeKit.vent(shop, Vector3(-0.9, 7.9, -0.02), 180.0, true, 0.9)
	MegablockKit.pipe_run(shop, Vector3(-3.88, 0.0, -0.4), Vector3(-3.88, 9.6, -0.4), 0.07)
	MegablockKit.pipe_run(shop, Vector3(1.4, 6.75, -0.1), Vector3(-1.9, 6.75, -0.1), 0.04)
	MegablockKit.cable_run(shop, Vector3(3.7, 6.2, -0.3), Vector3(-3.8, 6.4, -0.35), 0.6, 4)
	MegablockKit.cable_run(shop, Vector3(3.5, 3.9, -0.3), Vector3(-3.7, 3.95, -0.25), 0.2, 3)
	# Three weeks of soot-black rags in bags, under the window.
	for bag: Array in [[Vector3(3.1, 0.0, -0.75), 20.0, 0.95], [Vector3(2.55, 0.0, -0.9), 140.0, 0.8], [Vector3(2.95, 0.0, -1.3), 250.0, 0.7]]:
		GrimeKit.model(shop, "trashbag", bag[0], bag[1], bag[2])
	NpcNavigation.block(shop, Vector3(2.85, 0.0, -0.95), 0.8)
	MegablockKit.litter(shop, Vector3(1.6, 0.0, -1.4), 2.2, 30, 8931)


## The same indoors. `left` and `right` are the walls' faces, `up` the mats'.
static func dress_inside(shop: Node3D, left: float, right: float, back: float, up: float, ceiling: float) -> void:
	for stain: Array in [
		["leak", Vector3(left + 0.052, 2.4, 1.1), Vector2(1.5, 2.8), 90.0], ["leak", Vector3(left + 0.052, 2.5, 7.0), Vector2(1.6, 2.6), 90.0],
		["water_mould", Vector3(left + 0.052, 1.0, 2.4), Vector2(1.6, 1.5), 90.0], ["dirt", Vector3(left + 0.052, 0.8, 6.6), Vector2(3.4, 1.2), 90.0],
		["leak", Vector3(right - 0.052, 2.5, 2.5), Vector2(1.6, 2.6), -90.0], ["rust_streak", Vector3(right - 0.052, 2.5, 6.5), Vector2(1.2, 2.4), -90.0],
		["dirt", Vector3(right - 0.052, 0.7, 5.0), Vector2(4.0, 1.1), -90.0], ["water_mould", Vector3(right - 0.052, 1.1, 7.6), Vector2(1.5, 1.7), -90.0],
		["leak", Vector3(0.9, 2.6, back - 0.03), Vector2(2.2, 2.4), 180.0], ["scorch", Vector3(2.6, 3.0, back - 0.032), Vector2(3.0, 1.8), 180.0],
		["water_mould", Vector3(-1.05, 1.1, back - 0.034), Vector2(1.0, 1.7), 180.0], ["leak", Vector3(-1.1, 2.6, back - 0.036), Vector2(1.0, 2.2), 180.0],
	]:
		MegablockKit.wall_decal(shop, stain[0], stain[1], stain[2], stain[3])
	var mat := up + 0.014
	for stain: Array in [
		["dirt", Vector3(-0.4, 0.016, 1.6), Vector3(4.6, 0.0, 2.2), 8.0], ["puddle", Vector3(1.4, 0.016, 1.3), Vector3(1.6, 0.0, 0.9), 40.0],
		["puddle", Vector3(-2.3, 0.016, 0.95), Vector3(1.4, 0.0, 0.9), 20.0], ["oil", Vector3(0.3, 0.016, 2.0), Vector3(1.5, 0.0, 0.9), 70.0],
		# Forty years of people coming up onto the mats, and of spilt ink.
		["dirt", Vector3(-1.1, mat, 4.1), Vector3(4.2, 0.0, 1.6), 5.0], ["dirt", Vector3(0.2, mat + 0.002, 5.2), Vector3(3.0, 0.0, 2.6), 50.0],
		["oil", Vector3(1.0, mat + 0.003, 6.65), Vector3(1.5, 0.0, 0.8), 12.0], ["oil", Vector3(-0.35, mat + 0.003, 6.35), Vector3(0.7, 0.0, 0.5), 80.0],
		["dirt", Vector3(-2.2, mat, 6.6), Vector3(2.8, 0.0, 2.4), 100.0], ["oil", Vector3(-1.35, mat + 0.003, 6.05), Vector3(0.6, 0.0, 0.4), 30.0],
		["dirt", Vector3(3.0, mat, 6.8), Vector3(2.0, 0.0, 2.6), 0.0], ["scorch", Vector3(2.9, mat + 0.003, 4.5), Vector3(0.9, 0.0, 0.7), 60.0],
	]:
		MegablockKit.decal(shop, stain[0], stain[1], stain[2], stain[3])
	MegablockKit.litter(shop, Vector3(0.6, 0.014, 1.5), 1.8, 22, 8932)
	MegablockKit.litter(shop, Vector3(3.2, up + 0.012, 7.2), 0.7, 7, 8933)
	var batch := MeshBatch.new()
	_patches(batch, left, right, back, ceiling)
	_tape(batch, up)
	_buckets(batch, up)
	batch.build(shop, "Patches", false)


## Plaster that's come away, and whatever was to hand nailed over the holes.
static func _patches(batch: MeshBatch, left: float, right: float, back: float, ceiling: float) -> void:
	var rust := MegablockKit.rusted_metal()
	var lath := FukuGrime.dirty(Color(0.13, 0.1, 0.075), 0.95)
	for sheet: Array in [
		[Vector3(left + 0.034, 1.15, 6.55), Vector3(0.02, 0.95, 0.8), 0.04], [Vector3(right - 0.034, 1.05, 1.95), Vector3(0.02, 0.9, 1.0), -0.05],
		[Vector3(right - 0.034, 0.85, 7.55), Vector3(0.02, 0.8, 0.95), 0.06],
	]:
		batch.box(rust, sheet[1], Transform3D(Basis(Vector3.RIGHT, sheet[2]), sheet[0]), false)
	batch.box(rust, Vector3(1.1, 0.75, 0.02), Transform3D(Basis(Vector3.BACK, -0.05), Vector3(2.75, 2.95, back - 0.02)), false)
	batch.box(lath, Vector3(0.75, 0.6, 0.008), Transform3D(Basis(Vector3.BACK, 0.3), Vector3(0.35, 3.0, back - 0.028)), false)
	for k in 6:
		batch.box(BoozerKit.wood(Color(0.3, 0.22, 0.17), 0.8), Vector3(0.62, 0.03, 0.012), Transform3D(Basis(Vector3.BACK, 0.02 * (k % 3 - 1)), Vector3(0.35, 2.76 + k * 0.09, back - 0.034)), false)
	# Boards down out of the ceiling, and the dark behind them.
	batch.box(MegablockKit.flat(Color(0.006, 0.006, 0.007), 1.0), Vector3(0.62, 0.01, 1.3), Transform3D(Basis.IDENTITY, Vector3(0.4, ceiling - 0.046, 5.5)), false)
	batch.box(BoozerKit.wood(Color(0.3, 0.23, 0.18), 0.8), Vector3(0.2, 0.02, 1.2), Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(0.62, ceiling - 0.24, 5.4)), false)


## The mats, held together.
static func _tape(batch: MeshBatch, up: float) -> void:
	var tape := FukuGrime.dirty(TAPE, 0.55)
	var y := up + 0.007
	for strip: Array in [[Vector3(-1.75, y, 4.35), 0.62, 0.2], [Vector3(-1.72, y + 0.001, 4.44), 0.5, 0.05], [Vector3(0.2, y, 4.9), 0.55, 1.5], [Vector3(0.28, y + 0.001, 4.88), 0.42, 1.65], [Vector3(2.6, y, 5.0), 0.7, -0.35], [Vector3(-0.75, y, 7.3), 0.8, 0.9]]:
		batch.box(tape, Vector3(strip[1], 0.003, 0.055), Transform3D(Basis(Vector3.UP, strip[2]), strip[0]), false)
	# Worn right through where people step up.
	for hole: Array in [[Vector3(-0.95, y, 3.62), 0.36, 0.2], [Vector3(-0.72, y, 3.72), 0.22, 0.13]]:
		batch.cylinder(FukuGrime.dirty(Color(0.085, 0.065, 0.045), 0.95), 0.5, 0.002, Transform3D(Basis.from_scale(Vector3(hole[1], 1.0, hole[2])), hole[0]), true, false, 9)


## Under the worst of the drips.
static func _buckets(batch: MeshBatch, up: float) -> void:
	for at: Array in [[Vector3(0.45, up, 4.95), 0.13], [Vector3(1.55, 0.0, 1.05), 0.15]]:
		var size: float = at[1]
		var pail := PackedVector2Array([Vector2(0.0, 0.004), Vector2(size * 0.76, 0.004), Vector2(size, size * 1.75), Vector2(size * 0.95, size * 1.75), Vector2(size * 0.9, size * 1.2), Vector2(0.0, size * 1.2)])
		batch.lathe(MegablockKit.rusted_metal(), pail, Transform3D(Basis.IDENTITY, at[0]), 14)
		batch.cylinder(MegablockKit.flat(Color(0.02, 0.022, 0.022), 0.06), size * 0.9, 0.004, Transform3D(Basis.IDENTITY, (at[0] as Vector3) + Vector3.UP * size * 1.22))
