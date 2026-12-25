class_name FloorGrime
extends RefCounted
## The filth on Floor 2: coats of soot, damp and mould over the concrete
## (kings_grime.png, painted by tools/world/kings_grime.py), and what people
## have dropped, kicked into the corners and left hanging. RoomGrid puts the
## coats on as it builds, and strew() and cables() dress an area. Nothing here
## is solid.
##
## The coats are one picture with four parts, so a whole tile of a room's
## walls, floor and ceiling adds a single draw.

const SHEET := "kings_grime"
const HALF := 0.5
## Kept off the edges of each part, or the next one shows along the joins.
const INSET := 0.004
const WALLS: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(HALF, 0.0)]
const FLOOR := Vector2(0.0, HALF)
const CEILING := Vector2(HALF, HALF)
## In front of the concrete, behind paint and posters.
const CLEAR := 0.006
const RAGS: Array[Color] = [Color(0.2, 0.17, 0.13), Color(0.24, 0.08, 0.06), Color(0.13, 0.15, 0.15)]
const AMBER := Color(1.0, 0.55, 0.12)


static var _soft_material: StandardMaterial3D


## A coat over a stretch of wall. `face` is its middle, facing +Z.
static func coat_wall(batch: MeshBatch, size: Vector2, face: Transform3D) -> void:
	# The same along any one wall, so each stretch runs into the next.
	var line := face.basis.z.dot(face.origin)
	_coat(batch, size, face, WALLS[absi(roundi(line * 2.0)) % 2], CLEAR)


static func coat_floor(batch: MeshBatch, size: Vector2, at: Vector3) -> void:
	_coat_flat(batch, size, at + Vector3.UP * CLEAR, FLOOR, -PI / 2.0)


static func coat_ceiling(batch: MeshBatch, size: Vector2, at: Vector3) -> void:
	_coat_flat(batch, size, at + Vector3.DOWN * CLEAR, CEILING, PI / 2.0)


static func _coat_flat(batch: MeshBatch, size: Vector2, at: Vector3, part: Vector2, tilt: float) -> void:
	_coat(batch, size, Transform3D(Basis(Vector3.RIGHT, tilt), at), part, 0.0)


static func _coat(batch: MeshBatch, size: Vector2, face: Transform3D, part: Vector2, off: float) -> void:
	batch.quad_from_sheet(GrimeMaterials.decal(SHEET), size, face * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, off)), Rect2(part, Vector2.ONE * HALF).grow(-INSET))


## Things lying about are drawn in patches this big (m), gone past RANGE.
const PATCH := 10.0
const RANGE := 24.0

## What's underfoot over an area (x, z), most of it along the walls: spent
## pins, bottles, cans, rags, flattened boxes and bits of the building.
static func strew(q: RoomGrid, i: int, area: Rect2, count: int, rng_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var patches := {}
	for k in count:
		var spot := Vector2(rng.randf(), rng.randf())
		if rng.randf() < 0.65:
			# Kicked to one side.
			spot[k % 2] = 0.04 + rng.randf() * 0.09 if rng.randf() < 0.5 else 0.96 - rng.randf() * 0.09
		var at := Vector3(area.position.x + area.size.x * spot.x, 0.02, area.position.y + area.size.y * spot.y)
		var patch := Vector2i(floori(at.x / PATCH), floori(at.z / PATCH))
		if not patches.has(patch):
			patches[patch] = MeshBatch.new()
		_drop(patches[patch], at, rng)
	for patch: Vector2i in patches:
		_lay((patches[patch] as MeshBatch).build(q.room_root(i), "Strewn", false))


static func _lay(drawn: MeshInstance3D) -> void:
	drawn.visibility_range_end = RANGE


## Cloth and card in any colour, all one material.
static func _soft() -> StandardMaterial3D:
	if _soft_material == null:
		_soft_material = StandardMaterial3D.new()
		_soft_material.vertex_color_use_as_albedo = true
		_soft_material.vertex_color_is_srgb = true
		_soft_material.roughness = 0.97
	return _soft_material


static func _drop(batch: MeshBatch, at: Vector3, rng: RandomNumberGenerator) -> void:
	var turn := Basis(Vector3.UP, rng.randf() * TAU)
	var flat := turn * Basis(Vector3.BACK, PI / 2.0)
	match rng.randi() % 8:
		0, 1:  # A spent pin, a drop left in it.
			batch.cylinder(FurnitureKit.bright_metal(), 0.012, 0.09, Transform3D(flat, at + Vector3.UP * 0.012), true, false, 6)
			batch.cylinder(MegablockKit.glow(AMBER, 1.2), 0.009, 0.03, Transform3D(flat, at + flat * Vector3(0.0, 0.06, 0.0) + Vector3.UP * 0.012), true, false, 6)
		2:  # A bottle.
			var glass := MegablockKit.flat(Color(0.08, 0.08, 0.04), 0.15, 0.1)
			batch.lathe(glass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.036, 0.0), Vector2(0.036, 0.15), Vector2(0.013, 0.2), Vector2(0.014, 0.26), Vector2(0.0, 0.26)]), Transform3D(flat if rng.randf() < 0.7 else turn, at + (Vector3.UP * 0.036 if rng.randf() < 0.7 else Vector3.ZERO)), 8)
		3:  # A can, stood on.
			batch.cylinder(MegablockKit.rusted_metal(), 0.034, 0.05 + rng.randf() * 0.06, Transform3D(flat, at + Vector3.UP * 0.03), true, false, 8)
		4, 5:  # A flattened box.
			var card := Color(0.2, 0.145, 0.09).darkened(rng.randf() * 0.55)
			batch.box(_soft(), Vector3(rng.randf_range(0.3, 0.8), 0.012, rng.randf_range(0.25, 0.6)), Transform3D(turn * Basis(Vector3.RIGHT, rng.randf_range(-0.03, 0.03)), at + Vector3.UP * 0.008), false, card)
		6:  # A rag.
			var rag := RAGS[rng.randi() % RAGS.size()]
			for fold in 3:
				batch.bevel_box(_soft(), Vector3(rng.randf_range(0.14, 0.34), 0.045, rng.randf_range(0.1, 0.22)), Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.2, 0.2)), at + Vector3(rng.randf_range(-0.09, 0.09), 0.018 + fold * 0.014, rng.randf_range(-0.09, 0.09))), 0.02, false, rag)
		_:  # Bits of the building.
			for chip in 4:
				var size := Vector3(rng.randf_range(0.04, 0.16), rng.randf_range(0.03, 0.08), rng.randf_range(0.04, 0.13))
				batch.box(MegablockKit.concrete(), size, Transform3D(Basis.from_euler(Vector3(rng.randf() * 0.4, rng.randf() * TAU, rng.randf() * 0.4)), at + Vector3(rng.randf_range(-0.2, 0.2), size.y * 0.35, rng.randf_range(-0.2, 0.2))), false)


## Cables slung across an area under its roof, with a few ends hanging.
static func cables(q: RoomGrid, i: int, area: Rect2, runs: int, rng_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var top := q.height(i) - 0.06
	var batch := MeshBatch.new()
	for k in runs:
		var across := k % 2 == 0
		var a := Vector3(area.position.x, top, rng.randf_range(area.position.y, area.end.y)) if across else Vector3(rng.randf_range(area.position.x, area.end.x), top, area.position.y)
		var b := Vector3(area.end.x, top, rng.randf_range(area.position.y, area.end.y)) if across else Vector3(rng.randf_range(area.position.x, area.end.x), top, area.end.y)
		sling(batch, a, b, rng.randf_range(0.03, 0.07), rng.randi_range(2, 4))
		var loose := a.lerp(b, rng.randf_range(0.25, 0.75))
		batch.rod(GrimeMaterials.rubber(), 0.012, loose, loose + Vector3(rng.randf_range(-0.15, 0.15), -rng.randf_range(0.6, 1.0), rng.randf_range(-0.15, 0.15)))
	batch.build(q.room_root(i), "Cables", false)


## `count` cables side by side from `a` to `b`, clipped up every few metres
## and sagging `sag` between.
static func sling(batch: MeshBatch, a: Vector3, b: Vector3, sag: float, count: int) -> void:
	var clips := maxi(roundi(a.distance_to(b) / 3.5), 1)
	var side := (b - a).cross(Vector3.UP).normalized() * 0.04
	for c in count:
		var last := a + side * c
		for k in clips * 4:
			var t := float(k + 1) / (clips * 4)
			var dip: float = [0.75, 1.0, 0.75, 0.0][k % 4] * sag * (1.0 + 0.3 * c)
			var next := a.lerp(b, t) + side * c + Vector3.DOWN * dip
			batch.rod(GrimeMaterials.rubber(), 0.014, last, next)
			last = next
