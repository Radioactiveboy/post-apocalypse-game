class_name Memorial
extends Node3D
## The founders' memorial in the middle of the atrium: a dry fountain of
## dressed stone, cracked and picked over, with the holo-tree's projector
## bolted to the plinth where the founders' statue stood.
##
## The basin is built from wedge-shaped blocks with dark joints between them:
## a moulded rim, a step down inside it, and rings of paving. All the stone
## shares one material, tinted block by block and darkened into the corners by
## vertex colour, so the whole thing is a handful of draw calls.

const GREEN := Color(0.35, 1.0, 0.65)
const BLOCKS := 20
## The rim in section, (radius from the middle line, height), outside to in.
const WALL: Array[Vector2] = [Vector2(0.4, 0.0), Vector2(0.4, 0.13), Vector2(0.33, 0.18), Vector2(0.27, 0.2), Vector2(0.27, 0.62), Vector2(0.33, 0.68)]
const COPING: Array[Vector2] = [Vector2(0.33, 0.68), Vector2(0.4, 0.71), Vector2(0.4, 0.82), Vector2(0.36, 0.86), Vector2(-0.34, 0.86), Vector2(-0.38, 0.82), Vector2(-0.38, 0.72), Vector2(-0.3, 0.68)]
const INSIDE: Array[Vector2] = [Vector2(-0.3, 0.68), Vector2(-0.3, 0.3), Vector2(-0.8, 0.27), Vector2(-0.84, 0.23), Vector2(-0.84, 0.03)]
const PLINTH: Array[Vector2] = [Vector2(2.0, 0.03), Vector2(2.0, 0.16), Vector2(1.94, 0.2), Vector2(1.72, 0.2), Vector2(1.72, 0.3), Vector2(1.6, 0.38), Vector2(1.5, 0.42), Vector2(1.5, 0.74), Vector2(1.56, 0.8), Vector2(1.7, 0.84), Vector2(1.7, 0.93), Vector2(1.66, 0.97), Vector2(1.1, 0.97)]
## Rim blocks with their coping knocked off, and the plaques: gone from some.
const BROKEN: Array[int] = [3, 12, 13]
const PLAQUES_GONE: Array[int] = [6, 14]

static var _stone: StandardMaterial3D

## Radius to the middle of the rim.
var radius := 6.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 2207
	_rim()
	_floor()
	_plinth()
	_projector()
	_dressing()


## Stone that takes its tint from the vertex colour.
static func _stone_material() -> StandardMaterial3D:
	if _stone == null:
		_stone = MegablockKit.concrete().duplicate() as StandardMaterial3D
		_stone.vertex_color_use_as_albedo = true
		_stone.vertex_color_is_srgb = true
	return _stone


## A block's own shade of stone: some paler, some gone brown or green.
func _shade() -> Color:
	var shade := Color(1.0, 0.97, 0.9).darkened(_rng.randf_range(0.0, 0.28))
	return shade.lerp(Color(0.62, 0.7, 0.55), _rng.randf_range(0.0, 0.3))


func _rim() -> void:
	var batch := MeshBatch.new()
	var stone := _stone_material()
	var bronze := MegablockKit.flat(Color(0.27, 0.2, 0.11), 0.45, 0.45)
	var worn := MegablockKit.flat(Color(0.52, 0.42, 0.25), 0.4, 0.4)
	# What shows in the joints and under the missing coping.
	_sweep(batch, stone, _offset([Vector2(0.24, 0.0), Vector2(0.24, 0.66), Vector2(-0.27, 0.66), Vector2(-0.27, 0.0)]), 0.0, TAU, 60, Color(0.3, 0.28, 0.25))
	for i in BLOCKS:
		var gap := 0.0025
		var from := TAU * i / BLOCKS + gap
		var to := TAU * (i + 1) / BLOCKS - gap
		var shade := _shade()
		_sweep(batch, stone, _offset(WALL), from, to, 4, shade, 0.55)
		_sweep(batch, stone, _offset(INSIDE), from, to, 4, _shade().darkened(0.1), 0.5)
		if BROKEN.has(i):
			# Half of it still there, the rest in bits on the ground.
			var stop := lerpf(from, to, _rng.randf_range(0.3, 0.6))
			_sweep(batch, stone, _offset(COPING), from, stop, 2, shade)
			_end(batch, stone, _offset(COPING), stop, shade.lightened(0.15))
			for k in 5:
				var a := lerpf(stop, to, _rng.randf_range(0.1, 0.9))
				var size := Vector3(_rng.randf_range(0.14, 0.42), _rng.randf_range(0.08, 0.15), _rng.randf_range(0.12, 0.3))
				var r := radius + (_rng.randf_range(0.5, 0.75) if k < 3 else _rng.randf_range(-1.7, -1.1))
				var turn := Basis.from_euler(Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf() * TAU, _rng.randf_range(-0.3, 0.3)))
				batch.bevel_box(stone, size, Transform3D(turn, _round(a, r, size.y * 0.5)), 0.025, false, shade.lightened(0.1))
		else:
			_sweep(batch, stone, _offset(COPING), from, to, 4, shade)
			_end(batch, stone, _offset(COPING), from, shade.darkened(0.3))
			_end(batch, stone, _offset(COPING), to, shade.darkened(0.3))
		if i % 2 == 0:
			_plaque(batch, bronze, worn, (from + to) / 2.0, PLAQUES_GONE.has(i))
	# Solid as it always was: straight boxes round the ring.
	for i in 16:
		var a := TAU * (i + 0.5) / 16.0
		batch.add_solid(Vector3(TAU * radius / 16.0 + 0.12, 0.86, 0.6), Transform3D(Basis(Vector3.UP, -a + PI / 2.0), _round(a, radius, 0.43)))
	batch.build(self, "Rim")


## A bronze plate to one of the founders, too worn to read, or the bolts and
## pale patch where one was.
func _plaque(batch: MeshBatch, bronze: Material, worn: Material, a: float, gone: bool) -> void:
	var at := Transform3D(Basis(Vector3.UP, -a + PI / 2.0), _round(a, radius + 0.265, 0.41))
	if not gone:
		batch.bevel_box(bronze, Vector3(0.86, 0.32, 0.05), at, 0.014, false)
		for k in 4:
			var wide := 0.44 if k == 0 else _rng.randf_range(0.5, 0.66)
			batch.box(worn, Vector3(wide, 0.03 if k == 0 else 0.014, 0.008), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.095 - k * 0.058, 0.027)), false)
	else:
		batch.box(_stone_material(), Vector3(0.84, 0.3, 0.02), at, false, Color(1.0, 0.98, 0.92))
	for x: float in [-0.39, 0.39]:
		for y: float in [-0.12, 0.12]:
			batch.box(worn, Vector3(0.025, 0.025, 0.02), at * Transform3D(Basis(Vector3.BACK, PI / 4.0), Vector3(x, y, 0.028)), false)


## Rings of paving, a few slabs lifted, with the old pipework run round it.
func _floor() -> void:
	var batch := MeshBatch.new()
	var stone := _stone_material()
	batch.cylinder(MegablockKit.flat(Color(0.05, 0.047, 0.042), 0.85), radius - 0.3, 0.03, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.015, 0.0)), true, false, 40)
	var edges: Array[float] = [1.98, 2.75, 3.5, 4.3, 5.17]
	var counts: Array[int] = [12, 16, 20, 24]
	for ring in counts.size():
		for i in counts[ring]:
			if _rng.randf() < 0.07:
				continue  # Prised up and sold.
			var r0 := edges[ring] + 0.012
			var r1 := edges[ring + 1] - 0.012
			var turn := ring * 0.13
			var from := TAU * i / counts[ring] + turn + 0.012 / r0
			var to := TAU * (i + 1) / counts[ring] + turn - 0.012 / r0
			var shade := _shade().darkened(0.12)
			if ring % 2 == 1:
				shade = shade.lerp(Color(0.5, 0.42, 0.34), 0.5)
			var top := 0.045 + _rng.randf_range(0.0, 0.012)
			_sweep(batch, stone, PackedVector2Array([Vector2(r1, 0.02), Vector2(r1, top - 0.008), Vector2(r1 - 0.01, top), Vector2(r0 + 0.01, top), Vector2(r0, top - 0.008), Vector2(r0, 0.02)]), from, to, 3, shade)
	# The dry main and its jets.
	var pipe := MegablockKit.flat(Color(0.2, 0.115, 0.07), 0.85, 0.2)
	var brass := MegablockKit.flat(Color(0.5, 0.38, 0.2), 0.4, 0.45)
	const JETS := 12
	const MAIN := 3.9
	for i in JETS * 2:
		if i == 9 or i == 10:
			continue  # Somebody had that length away.
		batch.rod(pipe, 0.045, _round(TAU * i / (JETS * 2.0), MAIN, 0.12), _round(TAU * (i + 1) / (JETS * 2.0), MAIN, 0.12), true)
	for i in JETS:
		if i == 5:
			continue
		var foot := _round(TAU * i / JETS, MAIN, 0.06)
		batch.cylinder(pipe, 0.085, 0.13, Transform3D(Basis.IDENTITY, foot + Vector3(0.0, 0.05, 0.0)), true)
		batch.lathe(brass, PackedVector2Array([Vector2(0.05, 0.1), Vector2(0.05, 0.2), Vector2(0.03, 0.26), Vector2(0.036, 0.3), Vector2(0.0, 0.3)]), Transform3D(Basis(Vector3.RIGHT, _rng.randf_range(-0.12, 0.12)), foot), 8)
	batch.build(self, "Basin")


func _plinth() -> void:
	var batch := MeshBatch.new()
	var stone := _stone_material()
	const SIDES := 8
	for i in SIDES:
		var from := TAU * i / SIDES + 0.004
		var to := TAU * (i + 1) / SIDES - 0.004
		_sweep(batch, stone, PackedVector2Array(PLINTH), from, to, 5, _shade(), 0.6)
	batch.cylinder(MegablockKit.flat(Color(0.05, 0.047, 0.042), 0.85), 1.45, 0.94, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.47, 0.0)), true, true, 24)
	batch.build(self, "Plinth")


## The tree's projector: a steel collar bolted over the founders' feet, a
## lens in the middle, and cables run off to a box nobody admits to wiring.
func _projector() -> void:
	var batch := MeshBatch.new()
	var steel := MegablockKit.flat(Color(0.13, 0.135, 0.14), 0.45, 0.7)
	var bare := MegablockKit.flat(Color(0.42, 0.43, 0.42), 0.35, 0.85)
	var rubber := GrimeMaterials.rubber()
	var lit := MegablockKit.glow(GREEN, 2.0)
	_sweep(batch, steel, PackedVector2Array([Vector2(1.38, 0.96), Vector2(1.38, 1.03), Vector2(1.32, 1.08), Vector2(1.06, 1.08), Vector2(0.98, 1.0)]), 0.0, TAU, 40, Color.WHITE)
	_sweep(batch, bare, PackedVector2Array([Vector2(1.0, 1.0), Vector2(1.0, 1.07), Vector2(0.9, 1.07), Vector2(0.88, 1.0)]), 0.0, TAU, 40, Color.WHITE)
	# The lens, and a thin line of the same light round the collar.
	batch.cylinder(MegablockKit.glow(GREEN, 3.0), 0.89, 0.03, Transform3D(Basis.IDENTITY, Vector3(0.0, 1.02, 0.0)), true, false, 40)
	_sweep(batch, lit, PackedVector2Array([Vector2(1.386, 0.985), Vector2(1.386, 1.005)]), 0.0, TAU, 40, Color.WHITE)
	for k in 6:
		var a := TAU * k / 6.0
		var at := Transform3D(Basis(Vector3.UP, -a + PI / 2.0), _round(a, 1.2, 1.13))
		batch.bevel_box(steel, Vector3(0.3, 0.12, 0.24), at, 0.02, false)
		batch.box(lit, Vector3(0.14, 0.025, 0.012), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.025, -0.122)), false)
		for x: float in [-0.21, 0.21]:
			batch.cylinder(bare, 0.022, 0.03, at * Transform3D(Basis.IDENTITY, Vector3(x, -0.04, 0.0)), true, false, 6)
	# Cables: over the edge of the plinth, across the floor, up to the box.
	var box := _round(0.62, 4.55, 0.0)
	for k in 3:
		var a := 0.5 + k * 0.09
		var route: Array[Vector3] = [_round(a, 1.36, 1.0), _round(a, 1.74, 0.98), _round(a, 1.78, 0.6), _round(a, 1.86, 0.24), _round(a, 2.05, 0.08), _round(a + 0.05 * (k - 1), 3.2, 0.08), _round(a + 0.02, 3.86, 0.2), box + Vector3(0.0, 0.14 + k * 0.05, 0.0)]
		for i in route.size() - 1:
			batch.rod(rubber, 0.022, route[i], route[i + 1], true)
	var stand := Transform3D(Basis(Vector3.UP, -0.62 + PI / 2.0), box)
	batch.bevel_box(steel, Vector3(0.62, 0.42, 0.36), stand * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.27, 0.0)), 0.02, true)
	for k in 5:
		batch.box(bare, Vector3(0.26, 0.012, 0.01), stand * Transform3D(Basis.IDENTITY, Vector3(-0.12, 0.17 + k * 0.045, 0.182)), false)
	batch.box(lit, Vector3(0.05, 0.05, 0.012), stand * Transform3D(Basis.IDENTITY, Vector3(0.2, 0.38, 0.182)), false)
	batch.build(self, "Projector", false)


## What's collected in it since the water stopped.
func _dressing() -> void:
	MegablockKit.decal(self, "puddle", _round(4.1, 3.3, 0.062), Vector3(2.6, 0.0, 1.9), 40.0)
	MegablockKit.decal(self, "puddle", _round(1.75, 3.6, 0.062), Vector3(1.7, 0.0, 1.5), 110.0)
	for spot: Array in [[0.9, 3.4, 2.6], [2.7, 3.7, 2.4], [5.3, 3.4, 2.8]]:
		MegablockKit.decal(self, "dirt", _round(spot[0], spot[1], 0.06), Vector3(spot[2], 0.0, spot[2]), rad_to_deg(spot[0]))
	for i in 7:
		var a := TAU * (i + 0.3 + _rng.randf_range(0.0, 0.3)) / 7.0
		var at := _round(a, radius + 0.285, 0.33)
		MegablockKit.wall_decal(self, "leak" if i % 2 == 0 else "water_slime", at, Vector2(0.55, 0.6), rad_to_deg(-a + PI / 2.0))
	MegablockKit.rubbish_pile(self, Vector3(-2.5, 0.03, 3.0), 1.4, 401)
	MegablockKit.rubbish_pile(self, Vector3(3.0, 0.03, -3.2), 1.1, 402)
	MegablockKit.litter(self, Vector3(0.0, 0.05, 0.0), radius - 1.0, 60, 403)


# --- Building round the middle ----------------------------------------------

func _round(a: float, r: float, y: float) -> Vector3:
	return Vector3(cos(a) * r, y, sin(a) * r)


func _offset(section: Array[Vector2]) -> PackedVector2Array:
	var moved := PackedVector2Array()
	for p in section:
		moved.append(Vector2(p.x + radius, p.y))
	return moved


## Sweeps `section`, (radius, height) from the outside in, round from one
## angle to another. Hard edges along the section, smooth round the curve.
## Low down it darkens towards `foot` of its colour, where grime gathers.
func _sweep(batch: MeshBatch, material: Material, section: PackedVector2Array, from: float, to: float, steps: int, color: Color, foot := 1.0) -> void:
	var st := batch._tool(material)
	var run := 0.0
	for k in section.size() - 1:
		var p := section[k]
		var q := section[k + 1]
		var way := (q - p).normalized()
		var next := run + p.distance_to(q)
		var shades: Array[Color] = []
		for h: float in [p.y, q.y]:
			var low := color * lerpf(foot, 1.0, smoothstep(0.0, 0.45, h))
			low.a = 1.0
			shades.append(low)
		for i in steps:
			var a0 := lerpf(from, to, float(i) / steps)
			var a1 := lerpf(from, to, float(i + 1) / steps)
			# Clockwise from outside, as in MeshBatch.lathe().
			for corner: Array in [[a0, p, run, 0], [a1, p, run, 0], [a1, q, next, 1], [a0, p, run, 0], [a1, q, next, 1], [a0, q, next, 1]]:
				var a: float = corner[0]
				var at: Vector2 = corner[1]
				batch._vertex(st, _round(a, at.x, at.y), Vector3(cos(a) * way.y, -way.x, sin(a) * way.y), Vector2(a * section[0].x, -corner[2]), shades[corner[3]])
		run = next


## Closes off the end of a sweep.
func _end(batch: MeshBatch, material: Material, section: PackedVector2Array, a: float, color: Color) -> void:
	var middle := Vector2.ZERO
	for p in section:
		middle += p / section.size()
	for side: float in [-1.0, 1.0]:
		var normal := Vector3(-sin(a), 0.0, cos(a)) * side
		for k in section.size():
			var p := section[k]
			var q := section[(k + 1) % section.size()]
			batch._tri(batch._tool(material), Transform3D.IDENTITY, _round(a, middle.x, middle.y), _round(a, p.x, p.y), _round(a, q.x, q.y), normal, color)
