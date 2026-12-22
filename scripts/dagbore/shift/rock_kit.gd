class_name RockKit
extends RefCounted
## Cut rock: tunnels with rough, faceted walls and broken boulders. Both are
## made from a seed, so the shaft is the same shaft every time.

const ARCH := 15
const RING := 0.75
## Rings to a mesh.
const STRETCH := 14


static func rock() -> StandardMaterial3D:
	return GrimeMaterials.dirty_concrete(Color(0.40, 0.33, 0.28))


static func ground() -> StandardMaterial3D:
	return GrimeMaterials.dirty_concrete(Color(0.30, 0.25, 0.21))


## Digs a tunnel from z = 0 to z = -length under `parent`, closed at both
## ends. `shape` takes a distance in and returns Vector3(middle x, half
## width, height). The floor is flat, at y = 0. Solid from inside.
static func tunnel(parent: Node3D, length: float, shape: Callable, rng_seed: int) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = rng_seed
	noise.frequency = 0.42
	noise.fractal_octaves = 3
	var rings: Array[PackedVector3Array] = []
	var count := int(ceil(length / RING))
	for i in count + 1:
		var in_from := minf(i * RING, length)
		rings.append(_ring(noise, in_from, shape.call(in_from)))
	var faces := PackedVector3Array()
	var widest := 0.0
	for i in count + 1:
		var at: Vector3 = shape.call(minf(i * RING, length))
		widest = maxf(widest, absf(at.x) + at.y)
	var ground_batch := MeshBatch.new()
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
		if start == 0:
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
		ground_batch.box(ground(), Vector3(widest * 2.0 + 2.0, 0.6, to - from), Transform3D(Basis.IDENTITY, Vector3(0.0, -0.3, -(from + to) / 2.0)))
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
static func boulders(parent: Node3D, node_name: String, rocks: Array, rng: RandomNumberGenerator) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for entry: Array in rocks:
		_boulder(st, entry[0], entry[1], rng)
	st.generate_normals()
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = st.commit()
	instance.material_override = rock()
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
				_tri(st, rows[i][k], rows[i][n], rows[i + 1][k])
			if i < UP - 1:
				_tri(st, rows[i][n], rows[i + 1][n], rows[i + 1][k])
