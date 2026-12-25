class_name RockKit
extends RefCounted
## Cut rock: tunnels with rough, faceted walls and broken boulders. Both are
## made from a seed, so the shaft is the same shaft every time.

const ARCH := 21
const RING := 0.75
## Rings to a mesh.
const STRETCH := 14


## A dug tunnel, for finding places on its walls and roof.
class Dug:
	var rings: Array[PackedVector3Array] = []

	func _ring(d: float) -> int:
		return clampi(roundi(d / RockKit.RING), 1, rings.size() - 2)

	## On the wall `y` up, `d` metres in, on the left (`side` -1) or right:
	## +Z comes out of the rock.
	func wall(d: float, side: float, y: float) -> Transform3D:
		var i := _ring(d)
		var ring := rings[i]
		var step := 1 if side < 0.0 else -1
		var k := 0 if side < 0.0 else ring.size() - 1
		while k + step * 2 >= 0 and k + step * 2 < ring.size() and ring[k + step].y < y:
			k += step
		var a := ring[k]
		var b := ring[k + step]
		var point := a.lerp(b, clampf((y - a.y) / maxf(b.y - a.y, 0.01), 0.0, 1.0))
		var out := (rings[i + 1][k] - rings[i - 1][k]).cross(b - a).normalized()
		if out.x * side > 0.0:
			out = -out
		return Transform3D(Basis.looking_at(-out, Vector3.UP), point)

	## The height of the roof over `x` (from the tunnel's own middle line), `d` in.
	func roof(x: float, d: float) -> float:
		var ring := rings[_ring(d)]
		for k in ring.size() - 1:
			if ring[k].x <= x and ring[k + 1].x > x:
				return lerpf(ring[k].y, ring[k + 1].y, (x - ring[k].x) / (ring[k + 1].x - ring[k].x))
		return 0.0


static func rock() -> StandardMaterial3D:
	return GrimeMaterials.dirty_concrete(Color(0.40, 0.33, 0.28))


static func ground() -> StandardMaterial3D:
	return GrimeMaterials.dirty_concrete(Color(0.30, 0.25, 0.21))


## Digs a tunnel from z = 0 to z = -length under `parent`, closed at both
## ends. `shape` takes a distance in and returns Vector3(middle x, half
## width, height). The floor is flat, at y = 0, and missing over each of
## `gaps` (from, to). Solid from inside. With `open`, the near end's left open,
## for something else to lead into it.
static func tunnel(parent: Node3D, length: float, shape: Callable, rng_seed: int, gaps: Array[Vector2] = [], open := false) -> Dug:
	var noise := FastNoiseLite.new()
	noise.seed = rng_seed
	noise.frequency = 0.42
	noise.fractal_octaves = 3
	var dug := Dug.new()
	var rings := dug.rings
	var count := int(ceil(length / RING))
	for i in count + 1:
		var in_from := minf(i * RING, length)
		rings.append(_ring(noise, in_from, shape.call(in_from)))
	var faces := PackedVector3Array()
	var widest := 0.0
	for i in count + 1:
		var at: Vector3 = shape.call(minf(i * RING, length))
		widest = maxf(widest, absf(at.x) + at.y)
	# In stretches, so no one mesh is lit by more lamps than the web
	# renderer allows.
	for start in range(0, count, STRETCH):
		var end := mini(start + STRETCH, count)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		for i in range(start, end):
			for k in ARCH - 1:
				_tri(st, rings[i][k], rings[i][k + 1], rings[i + 1][k])
				_tri(st, rings[i][k + 1], rings[i + 1][k + 1], rings[i + 1][k])
		if start == 0 and not open:
			_cap(st, rings[0], 0.5, false)
		if end == count:
			_cap(st, rings[count], -0.5, true)
		st.generate_normals()
		var walls := MeshInstance3D.new()
		walls.name = "Rock%d" % start
		walls.mesh = st.commit()
		walls.material_override = rock()
		# Nothing outside it to shade, and torchlight speckles on the web.
		walls.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(walls)
		faces.append_array(walls.mesh.get_faces())
		var from := start * RING
		var to := minf(end * RING, length)
		var ground_batch := MeshBatch.new()
		for piece in _whole(from, to, gaps):
			ground_batch.box(ground(), Vector3(widest * 2.0 + 2.0, 0.6, piece.y - piece.x), Transform3D(Basis.IDENTITY, Vector3(0.0, -0.3, -(piece.x + piece.y) / 2.0)))
		if not ground_batch.is_empty():
			ground_batch.build(parent, "Ground%d" % start, false)
	var body := StaticBody3D.new()
	body.name = "RockCollision"
	var trimesh := ConcavePolygonShape3D.new()
	trimesh.backface_collision = true
	trimesh.set_faces(faces)
	var collision := CollisionShape3D.new()
	collision.shape = trimesh
	body.add_child(collision)
	parent.add_child(body)
	return dug


## What's left of a stretch of floor with the `gaps` taken out.
static func _whole(from: float, to: float, gaps: Array[Vector2]) -> Array[Vector2]:
	var pieces: Array[Vector2] = [Vector2(from, to)]
	for gap in gaps:
		var left: Array[Vector2] = []
		for piece in pieces:
			if gap.x > piece.x:
				left.append(Vector2(piece.x, minf(piece.y, gap.x)))
			if gap.y < piece.y:
				left.append(Vector2(maxf(piece.x, gap.y), piece.y))
		pieces.assign(left.filter(func(piece: Vector2) -> bool: return piece.y - piece.x > 0.01))
	return pieces


## The sides of a hole in the floor of `dug`, `deep` metres down.
static func pit(parent: Node3D, dug: Dug, gap: Vector2, deep: float, rng_seed: int) -> void:
	const DOWN := 9
	const ACROSS := 14
	var noise := FastNoiseLite.new()
	noise.seed = rng_seed
	noise.frequency = 0.16
	noise.fractal_octaves = 3
	# All the way round the edge, a point every metre or two.
	var first := int(floor(gap.x / RING))
	var last := int(ceil(gap.y / RING))
	var edge := PackedVector3Array()
	var near_left := dug.rings[first][0]
	var near_right := dug.rings[first][ARCH - 1]
	for k in ACROSS:
		edge.append(Vector3(lerpf(near_right.x, near_left.x, float(k) / ACROSS), 0.0, -gap.x))
	for i in range(first, last):
		edge.append(Vector3(dug.rings[i][0].x, 0.0, -clampf(i * RING, gap.x, gap.y)))
	var far_left := dug.rings[last][0]
	var far_right := dug.rings[last][ARCH - 1]
	for k in ACROSS:
		edge.append(Vector3(lerpf(far_left.x, far_right.x, float(k) / ACROSS), 0.0, -gap.y))
	for i in range(last, first, -1):
		edge.append(Vector3(dug.rings[i][ARCH - 1].x, 0.0, -clampf(i * RING, gap.x, gap.y)))
	var middle := Vector3.ZERO
	for p in edge:
		middle += p / edge.size()
	var rows: Array[PackedVector3Array] = []
	for r in DOWN + 1:
		var row := PackedVector3Array()
		for p in edge:
			var down := Vector3(p.x, -deep * r / DOWN, p.z)
			var inward := (middle - p).normalized()
			var rough := noise.get_noise_3dv(down * 1.3) * 2.6
			# Ragged, and never proud of the edge you stand on.
			row.append(down + inward * (rough - 0.6) * smoothstep(0.0, 2.0, float(r)))
		rows.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for r in DOWN:
		for k in edge.size():
			var n := (k + 1) % edge.size()
			_tri(st, rows[r][k], rows[r][n], rows[r + 1][k])
			_tri(st, rows[r][n], rows[r + 1][n], rows[r + 1][k])
	st.generate_normals()
	var sides := MeshInstance3D.new()
	sides.name = "Pit"
	sides.mesh = st.commit()
	sides.material_override = _both_sides()
	sides.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(sides)


static var _open_rock: StandardMaterial3D


## Rock seen from either side.
static func _both_sides() -> StandardMaterial3D:
	if _open_rock == null:
		_open_rock = rock().duplicate() as StandardMaterial3D
		_open_rock.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _open_rock


## Closes a ring off with a fan, dished by `depth`.
static func _cap(st: SurfaceTool, ring: PackedVector3Array, depth: float, far: bool) -> void:
	var centre := Vector3(0.0, 0.0, depth)
	for p in ring:
		centre += p / ARCH
	for k in ARCH:
		var a := ring[k]
		var b := ring[(k + 1) % ARCH]
		if far:
			_tri(st, a, b, centre)
		else:
			_tri(st, b, a, centre)


static func _ring(noise: FastNoiseLite, in_from: float, shape: Vector3) -> PackedVector3Array:
	var points := PackedVector3Array()
	for k in ARCH:
		# Up one side, over and down the other: square-shouldered, not round.
		var a := PI * k / (ARCH - 1)
		var c := cos(a)
		var s := sin(a)
		var out := Vector2(signf(c) * pow(absf(c), 0.6), pow(s, 0.6))
		var at := Vector3(shape.x - out.x * shape.y, out.y * shape.z, -in_from)
		var rough := noise.get_noise_3d(at.x * 1.6, at.y * 1.6, at.z * 1.6) * 0.75
		# Big rooms are rough on a bigger scale.
		var big := smoothstep(4.5, 11.0, shape.y)
		if big > 0.0:
			rough += noise.get_noise_3d(at.x * 0.34, at.y * 0.34 + 50.0, at.z * 0.34) * 4.2 * big
		at.x -= out.x * rough
		at.y += out.y * rough * 0.8
		if k == 0 or k == ARCH - 1:
			at.y = -0.1
		points.append(at)
	return points


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	for p: Vector3 in [a, b, c]:
		st.add_vertex(p)


## Boulders as one mesh. Each is [position, radius].
static func boulders(parent: Node3D, node_name: String, rocks: Array, rng: RandomNumberGenerator, material: Material = null) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for entry: Array in rocks:
		_boulder(st, entry[0], entry[1], rng)
	st.generate_normals()
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = st.commit()
	instance.material_override = material if material else rock()
	parent.add_child(instance)
	return instance


static func _boulder(st: SurfaceTool, at: Vector3, radius: float, rng: RandomNumberGenerator) -> void:
	const AROUND := 7
	const UP := 4
	var turn := Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU)
	var squash := Vector3(rng.randf_range(0.8, 1.2), rng.randf_range(0.65, 0.95), rng.randf_range(0.8, 1.2))
	var rows: Array[PackedVector3Array] = []
	for i in UP + 1:
		var row := PackedVector3Array()
		var lean := PI * i / UP
		# One point for all of a pole, so it closes.
		var pole := i == 0 or i == UP
		var pole_r := rng.randf_range(0.8, 1.05)
		for k in AROUND:
			var a := TAU * k / AROUND
			var r := radius * (pole_r if pole else rng.randf_range(0.78, 1.15))
			row.append(at + turn * (Vector3(sin(lean) * cos(a), cos(lean), sin(lean) * sin(a)) * squash * r))
		rows.append(row)
	for i in UP:
		for k in AROUND:
			var n := (k + 1) % AROUND
			if i > 0:
				_tri(st, rows[i][k], rows[i + 1][k], rows[i][n])
			if i < UP - 1:
				_tri(st, rows[i][n], rows[i + 1][k], rows[i + 1][n])


## Six-sided spars standing out of a surface, as one mesh. Each is
## [foot, way it points, length, thickness].
static func spars(parent: Node3D, node_name: String, points: Array, material: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for entry: Array in points:
		var way := (entry[1] as Vector3).normalized()
		var frame := Basis.looking_at(way, Vector3.RIGHT if absf(way.y) > 0.9 else Vector3.UP)
		var foot: Vector3 = entry[0]
		var length: float = entry[2]
		var thick: float = entry[3]
		var tip := foot + way * length
		for k in 6:
			var a := frame * Vector3(cos(TAU * k / 6.0), sin(TAU * k / 6.0), 0.0) * thick
			var b := frame * Vector3(cos(TAU * (k + 1) / 6.0), sin(TAU * (k + 1) / 6.0), 0.0) * thick
			var shoulder := way * length * 0.74
			_tri(st, foot + a * 0.8, foot + b * 0.8, foot + shoulder + a)
			_tri(st, foot + b * 0.8, foot + shoulder + b, foot + shoulder + a)
			_tri(st, foot + shoulder + a, foot + shoulder + b, tip)
	st.generate_normals()
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = st.commit()
	instance.material_override = material
	parent.add_child(instance)
	return instance
