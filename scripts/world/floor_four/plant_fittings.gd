class_name PlantFittings
extends RefCounted
## What makes Floor 4's rooms (FloorFour) look built and lived in: the steel
## holding the roof up and what's slung from it, and the small things, each
## made to stand where it's put. All of it goes into a MeshBatch at `at`: y 0
## on the floor, unless it says it hangs on a wall, and its front facing
## `at`'s +Z.

const BEAM := Vector2(0.2, 0.2)
const PAPERS: Array[Color] = [Color(0.72, 0.68, 0.56), Color(0.62, 0.57, 0.44), Color(0.7, 0.7, 0.66), Color(0.66, 0.52, 0.34)]
const COATS: Array[Color] = [Color(0.1, 0.15, 0.135), Color(0.14, 0.115, 0.085), Color(0.075, 0.085, 0.105), Color(0.17, 0.125, 0.065), Color(0.11, 0.11, 0.1)]
const TINS: Array[Color] = [Color(0.5, 0.36, 0.16), Color(0.42, 0.13, 0.1), Color(0.26, 0.34, 0.28), Color(0.56, 0.54, 0.48)]

static var _made: Dictionary[String, StandardMaterial3D] = {}


# --- Materials -----------------------------------------------------------------------

## Paint on steel that's been wiped down and leant on for years: whatever
## colour it's told, which the kit's panels aren't (they're all green under).
static func enamel(tint: Color, metal := 0.15, rough := 0.5) -> StandardMaterial3D:
	var key := "enamel_%s_%.2f_%.2f" % [tint.to_html(), metal, rough]
	if not _made.has(key):
		var material := GrimeMaterials.concrete().duplicate() as StandardMaterial3D
		material.albedo_color = Color(minf(tint.r * 1.7, 1.0), minf(tint.g * 1.7, 1.0), minf(tint.b * 1.7, 1.0))
		material.normal_scale = 0.35
		material.roughness_texture = null
		material.roughness = rough
		material.metallic_texture = null
		material.metallic = metal
		material.uv1_scale = Vector3.ONE * 0.6
		_made[key] = material
	return _made[key]


## Galvanised sheet, for ducts and trays.
static func zinc() -> StandardMaterial3D:
	return enamel(Color(0.46, 0.475, 0.48), 0.35, 0.45)


static func brick() -> StandardMaterial3D:
	if not _made.has("brick"):
		var material := StandardMaterial3D.new()
		var base := GrimeMaterials.TEXTURES + "sewer_brick/sewer_brick"
		material.albedo_texture = load(base + "_diff.jpg")
		material.albedo_color = Color(0.72, 0.62, 0.56)
		material.normal_enabled = true
		material.normal_texture = load(base + "_nor_gl.jpg")
		material.roughness = 0.95
		material.uv1_triplanar = true
		material.uv1_world_triplanar = true
		material.uv1_scale = Vector3.ONE * 0.55
		_made["brick"] = material
	return _made["brick"]


static func dark() -> StandardMaterial3D:
	return MegablockKit.flat(Color(0.015, 0.015, 0.016))


static func _at(at: Transform3D, x: float, y: float, z: float, turn := Basis.IDENTITY) -> Transform3D:
	return at * Transform3D(turn, Vector3(x, y, z))


# --- The roof ------------------------------------------------------------------------

## Steel joists across the shorter way, each on a bracket at either end, with
## cable clipped along under them, and rods for any lamp that isn't up against
## the roof. Comes last, as it keeps out from over the lamps. `clear` are
## places along the room a joist can't go.
static func roof(q: RoomGrid, i: int, rng_seed: int, clear: Array = [], cables := true) -> void:
	var r := q.rect(i)
	var h := q.height(i)
	var along_x := r.size.x >= r.size.y
	var from := r.position.x if along_x else r.position.y
	var long := maxf(r.size.x, r.size.y)
	var near := (r.position.y if along_x else r.position.x) + RoomGrid.WALL / 2.0
	var far := (r.end.y if along_x else r.end.x) - RoomGrid.WALL / 2.0
	var iron := FloorGrime.iron(Color(0.4, 0.36, 0.33))
	var busy := clear.duplicate()
	for lamp: Node in q.room_root(i).get_children():
		if not (lamp is PlantLamp or lamp is Light3D or String(lamp.name).begins_with("PendantLamp")):
			continue
		var at := (lamp as Node3D).position
		if h - at.y < 0.4:
			busy.append(at.x if along_x else at.z)
		elif lamp is PlantLamp:
			var turn := Basis(Vector3.UP, (lamp as Node3D).rotation.y)
			for s: float in [-0.5, 0.5]:
				var foot := at + turn * Vector3(s, 0.05, 0.0)
				q.batch_at(i, foot).rod(FurnitureKit.black_iron(), 0.012, foot, Vector3(foot.x, h, foot.z))
	var bays := maxi(roundi(long / 2.9), 1)
	var marks: Array[float] = []
	var turned := Basis.IDENTITY if along_x else Basis(Vector3.UP, PI / 2.0)
	for k in range(1, bays):
		var d := from + long * k / bays
		var tries := 0
		while tries < 12 and busy.any(func(b: float) -> bool: return absf(b - d) < 0.42):
			tries += 1
			d = from + long * k / bays + 0.12 * ceilf(tries / 2.0) * (1.0 if tries % 2 == 0 else -1.0)
		marks.append(d)
		var mid := Vector3(d, 0.0, (near + far) / 2.0) if along_x else Vector3((near + far) / 2.0, 0.0, d)
		var batch := q.batch_at(i, mid)
		var place := Transform3D(turned, mid)
		for y: float in [h - 0.012, h - BEAM.y + 0.012]:
			batch.box(iron, Vector3(BEAM.x * 0.75, 0.024, far - near), _at(place, 0.0, y, 0.0), false)
		batch.box(iron, Vector3(0.024, BEAM.y, far - near), _at(place, 0.0, h - BEAM.y / 2.0, 0.0), false)
		for s: float in [-1.0, 1.0]:
			var end := _at(place, 0.0, h - BEAM.y, s * (far - near) / 2.0, Basis(Vector3.UP, 0.0 if s < 0.0 else PI))
			batch.box(iron, Vector3(0.24, 0.42, 0.02), end * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.01)), false)
			batch.prism(iron, PackedVector2Array([Vector2(0.0, -0.2), Vector2(0.26, 0.0), Vector2(0.0, 0.0)]), 0.02, end * Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3.ZERO), false)
			for b: Vector2 in [Vector2(-0.085, -0.15), Vector2(0.085, -0.15), Vector2(-0.085, 0.15), Vector2(0.085, 0.15)]:
				batch.box(FurnitureKit.black_iron(), Vector3(0.03, 0.03, 0.02), end * Transform3D(Basis.IDENTITY, Vector3(b.x, b.y, 0.025)), false)
	if not cables or marks.is_empty():
		return
	# Along the room, clipped up under every joist.
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var stops: Array[float] = [from + RoomGrid.WALL / 2.0]
	stops.append_array(marks)
	stops.append(from + long - RoomGrid.WALL / 2.0)
	for side: float in [near + rng.randf_range(0.5, 0.8), far - rng.randf_range(0.5, 0.8)]:
		for n in rng.randi_range(2, 4):
			var w := side + n * 0.045
			for k in stops.size() - 1:
				var last := Vector3.ZERO
				var dip := rng.randf_range(0.03, 0.09)
				for t in 7:
					var d := lerpf(stops[k], stops[k + 1], t / 6.0)
					var y := h - BEAM.y - 0.015 - dip * 4.0 * (t / 6.0) * (1.0 - t / 6.0)
					var next := Vector3(d, y, w) if along_x else Vector3(w, y, d)
					if t > 0:
						q.batch_at(i, next).rod(GrimeMaterials.rubber(), 0.013, last, next)
					last = next


# --- On the walls ---------------------------------------------------------------------

## A coat on a nail. `at` is the nail, on the wall's face.
static func coat(batch: MeshBatch, at: Transform3D, tint: Color, rng: RandomNumberGenerator) -> void:
	var cloth := FloorGrime.soft()
	batch.rod(FurnitureKit.black_iron(), 0.008, at * Vector3.ZERO, at * Vector3(0.0, 0.02, 0.08), true)
	var long := rng.randf_range(0.82, 1.02)
	var lean := rng.randf_range(-0.03, 0.03)
	var phase := rng.randf() * TAU
	# [down it, half as wide, how far it stands off the wall].
	var shape: Array = [[0.0, 0.035, 0.075], [0.05, 0.08, 0.1], [0.12, 0.17, 0.115], [0.24, 0.2, 0.125], [0.55, 0.2, 0.115], [1.0, 0.245, 0.13]]
	var rows: Array[PackedVector3Array] = []
	for n in 15:
		var t := n / 14.0
		var k := 0
		while k < shape.size() - 2 and t > float(shape[k + 1][0]):
			k += 1
		var s := inverse_lerp(float(shape[k][0]), float(shape[k + 1][0]), t)
		var wide := lerpf(shape[k][1], shape[k + 1][1], s)
		var deep := lerpf(shape[k][2], shape[k + 1][2], s)
		var row := PackedVector3Array()
		for m in 19:
			var a := PI - PI * m / 18.0
			var fold := 1.0 + 0.2 * t * sin(m * 1.9 + phase) * sin(a)
			row.append(Vector3(cos(a) * wide + lean * t, 0.01 - long * t, 0.004 + sin(a) ** 0.6 * deep * fold))
		rows.append(row)
	batch.skin(cloth, rows, at, tint)
	# An edge down the front, and the sleeves hanging.
	batch.box(cloth, Vector3(0.012, long * 0.8, 0.01), _at(at, 0.02 + lean * 0.5, -long * 0.56, 0.128), false, tint.darkened(0.5))
	for s: float in [-1.0, 1.0]:
		var arm: Array[PackedVector3Array] = []
		for n in 7:
			var t := n / 6.0
			var ring := PackedVector3Array()
			var mid := Vector3(s * lerpf(0.165, 0.225, sqrt(t)), -0.13 - 0.6 * t, 0.065 + 0.025 * sin(t * 4.0))
			var thick := lerpf(0.062, 0.048, t)
			for m in 11:
				var a := -TAU * m / 10.0
				ring.append(mid + Vector3(cos(a) * thick, 0.0, sin(a) * thick))
			arm.append(ring)
		batch.skin(cloth, arm, at, tint.darkened(0.12))


## A rail of pegs with coats on most of them. `at` is the middle of the rail.
static func coats(batch: MeshBatch, at: Transform3D, wide: float, count: int, rng_seed: int, every := 0.85) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	batch.box(BoozerKit.wood(Color(0.5, 0.42, 0.34)), Vector3(wide, 0.12, 0.025), _at(at, 0.0, 0.0, 0.0125), false)
	for k in count:
		var x := -wide / 2.0 + wide * (k + 0.5) / count
		if rng.randf() < every:
			coat(batch, _at(at, x, 0.0, 0.025), COATS[rng.randi() % COATS.size()], rng)
		else:
			batch.rod(FurnitureKit.black_iron(), 0.008, at * Vector3(x, 0.0, 0.025), at * Vector3(x, 0.02, 0.1), true)


## A board with the day's paper pinned on it. `at` is its middle.
static func board(batch: MeshBatch, at: Transform3D, size: Vector2, rng_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var wood := BoozerKit.wood(Color(0.42, 0.34, 0.26))
	batch.box(FloorGrime.soft(), Vector3(size.x, size.y, 0.02), _at(at, 0.0, 0.0, 0.01), false, Color(0.3, 0.2, 0.12))
	for s: float in [-1.0, 1.0]:
		batch.box(wood, Vector3(size.x + 0.06, 0.05, 0.035), _at(at, 0.0, s * size.y / 2.0, 0.0175), false)
		batch.box(wood, Vector3(0.05, size.y, 0.035), _at(at, s * size.x / 2.0, 0.0, 0.0175), false)
	var across := maxi(int(size.x / 0.27), 1)
	var down := maxi(int(size.y / 0.34), 1)
	for k in across * down:
		if rng.randf() < 0.2:
			continue
		var x := -size.x / 2.0 + size.x * (k % across + 0.5) / across + rng.randf_range(-0.02, 0.02)
		var y := size.y / 2.0 - size.y * (k / across + 0.5) / down + rng.randf_range(-0.02, 0.02)
		paper(batch, _at(at, x, y, 0.024, Basis(Vector3.BACK, rng.randf_range(-0.09, 0.09))), Vector2(rng.randf_range(0.15, 0.21), rng.randf_range(0.2, 0.28)), PAPERS[rng.randi() % PAPERS.size()], rng)


## A sheet of writing, flat against whatever `at` is on, its top +Y.
static func paper(batch: MeshBatch, at: Transform3D, size: Vector2, tint: Color, rng: RandomNumberGenerator) -> void:
	var soft := FloorGrime.soft()
	batch.quad(soft, size, at, tint)
	var y := size.y / 2.0 - 0.035
	while y > -size.y / 2.0 + 0.03:
		var wide := size.x * rng.randf_range(0.35, 0.78)
		batch.quad(soft, Vector2(wide, 0.006), _at(at, -size.x * 0.4 + wide / 2.0, y, 0.0015), Color(0.12, 0.12, 0.15))
		y -= 0.022


## A cast iron radiator on its feet, off the wall behind, with its pipe and
## valve. Everywhere on this floor's got one. It's where the heat's from.
static func radiator(batch: MeshBatch, at: Transform3D, columns: int, tint := Color(0.5, 0.48, 0.4)) -> void:
	var iron := enamel(tint, 0.1, 0.55)
	var wide := columns * 0.085
	for k in columns:
		var x := -wide / 2.0 + 0.085 * (k + 0.5)
		for z: float in [0.085, 0.185]:
			batch.cylinder(iron, 0.032, 0.52, _at(at, x, 0.42, z), false, false, 8)
		for y: float in [0.16, 0.68]:
			batch.bevel_box(iron, Vector3(0.074, 0.07, 0.165), _at(at, x, y, 0.135), 0.02, false)
	for s: float in [-1.0, 1.0]:
		batch.box(iron, Vector3(0.05, 0.13, 0.12), _at(at, s * (wide / 2.0 - 0.05), 0.065, 0.135), false)
	var side := wide / 2.0
	var pipe := FloorGrime.iron(Color(0.5, 0.45, 0.4))
	batch.rod(pipe, 0.018, at * Vector3(side, 0.16, 0.135), at * Vector3(side + 0.1, 0.16, 0.135), true)
	batch.rod(pipe, 0.018, at * Vector3(side + 0.1, 0.16, 0.135), at * Vector3(side + 0.1, 0.0, 0.135))
	batch.cylinder(FurnitureKit.paint(Color(0.5, 0.1, 0.07)), 0.035, 0.03, _at(at, side + 0.1, 0.2, 0.135), true, false, 10)
	batch.add_solid(Vector3(wide, 0.75, 0.24), _at(at, 0.0, 0.37, 0.12))


## A mirror over a basin. `at` is its middle, on the wall's face.
static func mirror(batch: MeshBatch, at: Transform3D, size: Vector2) -> void:
	batch.bevel_box(BoozerKit.wood(Color(0.34, 0.34, 0.32), 0.8), Vector3(size.x, size.y, 0.03), _at(at, 0.0, 0.0, 0.015), 0.008, false)
	var glass := size - Vector2(0.07, 0.07)
	batch.quad(MegablockKit.flat(Color(0.13, 0.17, 0.17), 0.06, 0.5), glass, _at(at, 0.0, 0.0, 0.0315))
	# The light it catches, and where the silver's gone at the bottom.
	for k in 2:
		batch.quad(MegablockKit.flat(Color(0.24, 0.29, 0.29), 0.06, 0.5), Vector2(0.05 + 0.05 * k, glass.y * 0.9), _at(at, -glass.x * 0.16 + k * 0.11, 0.0, 0.032, Basis(Vector3.BACK, -0.3)))
	batch.quad(FloorGrime.soft(), Vector2(glass.x, 0.06), _at(at, 0.0, -glass.y / 2.0 + 0.03, 0.0325), Color(0.09, 0.08, 0.06))


## Conduit up a wall from a switch or a box to the roof. `at` is the foot of
## the wall; `from` how high the box is.
static func conduit(batch: MeshBatch, at: Transform3D, from: float, roof_y: float, big := false) -> void:
	var shell := enamel(Color(0.24, 0.26, 0.26), 0.3)
	var size := Vector3(0.4, 0.55, 0.16) if big else Vector3(0.1, 0.16, 0.07)
	batch.bevel_box(shell, size, _at(at, 0.0, from, size.z / 2.0), 0.012, false)
	if big:
		batch.box(shell, Vector3(0.34, 0.49, 0.012), _at(at, 0.0, from, size.z + 0.006), false)
		batch.box(FurnitureKit.black_iron(), Vector3(0.03, 0.1, 0.025), _at(at, 0.13, from, size.z + 0.02), false)
		batch.box(FurnitureKit.paint(Color(0.6, 0.45, 0.08)), Vector3(0.1, 0.09, 0.004), _at(at, -0.05, from + 0.13, size.z + 0.014), false)
	else:
		batch.box(FurnitureKit.black_iron(), Vector3(0.02, 0.05, 0.03), _at(at, 0.0, from, size.z + 0.01), false)
	for x: float in ([-0.1, 0.0, 0.1] if big else [0.0]):
		batch.rod(zinc(), 0.014, at * Vector3(x, from + size.y / 2.0, 0.03), at * Vector3(x, roof_y, 0.03))
		batch.box(FurnitureKit.black_iron(), Vector3(0.06, 0.02, 0.045), _at(at, x, lerpf(from, roof_y, 0.6), 0.024), false)


## What's in a hanging_picture_frame_01: two people, a long time ago. `at` is
## where the frame was put.
static func picture(batch: MeshBatch, at: Transform3D) -> void:
	var soft := FloorGrime.soft()
	var brown := Color(0.1, 0.075, 0.05)
	batch.quad(soft, Vector2(0.44, 0.66), _at(at, 0.0, 0.0, 0.022), Color(0.42, 0.34, 0.23))
	batch.quad(soft, Vector2(0.34, 0.5), _at(at, 0.0, 0.0, 0.0235), Color(0.3, 0.24, 0.16))
	for s: float in [-1.0, 1.0]:
		var tall := 0.03 * s
		batch.cylinder(soft, 0.036, 0.002, _at(at, s * 0.06, 0.09 + tall, 0.025, Basis(Vector3.RIGHT, PI / 2.0)), true, false, 14)
		batch.quad(soft, Vector2(0.115, 0.27 + tall), _at(at, s * 0.06, -0.1 + tall / 2.0, 0.025 + 0.0005 * s), brown if s > 0.0 else brown.lightened(0.16))


## The wall over the line where a low part of a room opens into a high one,
## from `low` up to `high`, with the girder that carries it. `at` is the
## middle of it, its tall side +Z.
static func step(batch: MeshBatch, at: Transform3D, wide: float, low: float, high: float) -> void:
	batch.box(MegablockKit.concrete(), Vector3(wide, high - low + RoomGrid.ROOF, 0.3), _at(at, 0.0, (low + high + RoomGrid.ROOF) / 2.0, 0.0))
	var pieces := maxi(roundi(wide / 4.5), 1)
	for k in pieces:
		FloorGrime.coat_wall(batch, Vector2(wide / pieces, high - low), _at(at, -wide / 2.0 + wide * (k + 0.5) / pieces, (low + high) / 2.0, 0.15))
	var iron := FloorGrime.iron(Color(0.4, 0.36, 0.33))
	for y: float in [low - 0.15, low + 0.15]:
		batch.box(iron, Vector3(wide, 0.03, 0.42), _at(at, 0.0, y, 0.0), false)
	batch.box(iron, Vector3(wide, 0.3, 0.32), _at(at, 0.0, low, 0.0), false)
	for k in int(wide / 0.9):
		batch.box(iron, Vector3(0.03, 0.28, 0.4), _at(at, -wide / 2.0 + 0.45 + k * 0.9, low, 0.0), false)


# --- Furniture ------------------------------------------------------------------------

## A mess table: scrubbed planks on trestles.
static func table(batch: MeshBatch, at: Transform3D, size: Vector2, tint := Color(0.5, 0.55, 0.52)) -> void:
	var wood := BoozerKit.wood(tint, 0.85)
	var planks := maxi(roundi(size.y / 0.19), 2)
	var wide := size.y / planks
	for k in planks:
		batch.bevel_box(wood, Vector3(size.x - 0.03 * (k % 2), 0.045, wide - 0.008), _at(at, 0.008 * (k % 3 - 1), 0.757, -size.y / 2.0 + wide * (k + 0.5)), 0.006, false)
	_trestles(batch, at, size, 0.735, wood)
	batch.add_solid(Vector3(size.x, 0.78, size.y), _at(at, 0.0, 0.39, 0.0))


## The bench that goes with it.
static func form(batch: MeshBatch, at: Transform3D, long: float, tint := Color(0.46, 0.51, 0.48)) -> void:
	var wood := BoozerKit.wood(tint, 0.85)
	for s: float in [-1.0, 1.0]:
		batch.bevel_box(wood, Vector3(long, 0.04, 0.145), _at(at, 0.0, 0.44, s * 0.077), 0.006, false)
	_trestles(batch, at, Vector2(long, 0.3), 0.42, wood)
	batch.add_solid(Vector3(long, 0.46, 0.3), _at(at, 0.0, 0.23, 0.0))


static func _trestles(batch: MeshBatch, at: Transform3D, size: Vector2, tall: float, wood: Material) -> void:
	for s: float in [-1.0, 1.0]:
		var x := s * (size.x / 2.0 - 0.28)
		batch.box(wood, Vector3(0.07, 0.07, size.y - 0.08), _at(at, x, tall - 0.035, 0.0), false)
		for side: float in [-1.0, 1.0]:
			var head := Vector3(x, tall - 0.05, side * size.y * 0.24)
			var foot := Vector3(x, 0.0, side * (size.y / 2.0 - 0.05))
			var way := head - foot
			batch.box(wood, Vector3(0.06, way.length(), 0.06), at * Transform3D(Basis(Vector3.RIGHT, atan2(way.z, way.y)), (head + foot) / 2.0 + Vector3.UP * 0.005), false)
		batch.box(wood, Vector3(0.045, 0.06, size.y * 0.7), _at(at, x, tall * 0.36, 0.0), false)
	batch.box(wood, Vector3(size.x - 0.56, 0.06, 0.04), _at(at, 0.0, tall * 0.36 + 0.06, 0.0), false)


## Goods along a shelf: tins, jars and cartons, `wide` across and no deeper
## than `deep`. `at` is the middle of the shelf's top.
static func goods(batch: MeshBatch, at: Transform3D, wide: float, deep: float, tall: float, rng_seed: int, full := 0.75) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var x := -wide / 2.0
	while x < wide / 2.0 - 0.1:
		if rng.randf() > full:
			x += rng.randf_range(0.08, 0.25)
			continue
		if rng.randf() < 0.55:
			# A stack of the same tin.
			var r := rng.randf_range(0.035, 0.055)
			var h := minf(rng.randf_range(0.09, 0.14), tall)
			var tin := enamel(TINS[rng.randi() % TINS.size()])
			for z in maxi(int(deep / (r * 2.3)), 1):
				for up in rng.randi_range(1, maxi(int(tall / (h + 0.01)), 1)):
					batch.cylinder(tin, r, h - 0.004, _at(at, x + r, h * (up + 0.5), deep / 2.0 - r - z * r * 2.2), true, false, 10)
			x += r * 2.0 + 0.015
		else:
			var size := Vector3(rng.randf_range(0.14, 0.3), rng.randf_range(0.1, minf(tall, 0.28)), rng.randf_range(deep * 0.6, deep * 0.92))
			size.x = minf(size.x, wide / 2.0 - x)
			var card := Color(0.36, 0.26, 0.15).lightened(rng.randf() * 0.15)
			batch.box(FloorGrime.soft(), size, _at(at, x + size.x / 2.0, size.y / 2.0, 0.0), false, card)
			batch.box(FloorGrime.soft(), Vector3(size.x + 0.002, 0.03, size.z + 0.002), _at(at, x + size.x / 2.0, size.y * 0.55, 0.0), false, card.darkened(0.35))
			x += size.x + 0.02


## Boots side by side, toes to +Z.
static func boots(batch: MeshBatch, at: Transform3D, tint := Color(0.07, 0.055, 0.045)) -> void:
	var hide := FurnitureKit.vinyl(tint)
	for s: float in [-0.065, 0.065]:
		var foot := _at(at, s, 0.0, 0.0, Basis(Vector3.UP, s * 2.0))
		batch.bevel_box(hide, Vector3(0.095, 0.075, 0.27), _at(foot, 0.0, 0.045, 0.02), 0.03, false)
		batch.cylinder(hide, 0.05, 0.2, _at(foot, 0.0, 0.15, -0.065), false, false, 10)
		batch.cylinder(dark(), 0.045, 0.002, _at(foot, 0.0, 0.235, -0.065), true, false, 10)
		batch.box(MegablockKit.flat(Color(0.03, 0.03, 0.03)), Vector3(0.1, 0.02, 0.28), _at(foot, 0.0, 0.01, 0.02), false)


static func mug(batch: MeshBatch, at: Transform3D, tint := Color(0.5, 0.49, 0.44)) -> void:
	batch.cylinder(enamel(tint, 0.0, 0.3), 0.04, 0.08, _at(at, 0.0, 0.04, 0.0), false, false, 12)
	batch.cylinder(MegablockKit.flat(Color(0.05, 0.035, 0.02), 0.2), 0.037, 0.002, _at(at, 0.0, 0.07, 0.0), true, false, 12)
	batch.box(enamel(tint, 0.0, 0.3), Vector3(0.03, 0.045, 0.012), _at(at, 0.05, 0.04, 0.0), false)


## A cloth hung from a wire between two beds. `at` is the middle of the wire.
static func screen(batch: MeshBatch, at: Transform3D, wide: float, drop: float, tint: Color, rng_seed := 0) -> void:
	batch.rod(FurnitureKit.black_iron(), 0.005, at * Vector3(-wide / 2.0 - 0.15, 0.0, 0.0), at * Vector3(wide / 2.0 + 0.15, 0.0, 0.0))
	var rows: Array[PackedVector3Array] = []
	for n in 9:
		var t := n / 8.0
		var row := PackedVector3Array()
		for m in 41:
			var x := lerpf(-0.5, 0.5, m / 40.0)
			row.append(Vector3(x * wide * (1.0 - 0.06 * sin(t * PI)), -drop * t - 0.02 * sin(x * 9.0 + rng_seed) * t, 0.03 * sin(x * wide * 24.0 + rng_seed + t) * (0.5 + t * 0.6)))
		rows.append(row)
	batch.skin(FloorGrime.soft(), rows, at, tint)
	# (Cloth has two sides.)
	for row in rows:
		row.reverse()
	batch.skin(FloorGrime.soft(), rows, at, tint.darkened(0.15))


# --- What they left --------------------------------------------------------------------

## A moulded case, far too clean for here: what they carried up. `lid` is how
## it's been left: on, or leant against the back of it.
static func case(batch: MeshBatch, at: Transform3D, lid_on: bool) -> void:
	var shell := MegablockKit.flat(Color(0.085, 0.092, 0.1), 0.42, 0.1)
	var steel := FurnitureKit.bright_metal()
	var size := Vector3(1.15, 0.52, 0.72)
	if lid_on:
		batch.bevel_box(shell, size, _at(at, 0.0, size.y / 2.0, 0.0), 0.035, false)
	else:
		for s: float in [-1.0, 1.0]:
			batch.bevel_box(shell, Vector3(size.x, size.y, 0.05), _at(at, 0.0, size.y / 2.0, s * (size.z / 2.0 - 0.025)), 0.015, false)
			batch.bevel_box(shell, Vector3(0.05, size.y, size.z), _at(at, s * (size.x / 2.0 - 0.025), size.y / 2.0, 0.0), 0.015, false)
		# Foam, cut to take four of something.
		batch.box(MegablockKit.flat(Color(0.13, 0.13, 0.14)), Vector3(size.x - 0.1, 0.3, size.z - 0.1), _at(at, 0.0, 0.2, 0.0), false)
		for k in 4:
			batch.cylinder(dark(), 0.115, 0.004, _at(at, -0.39 + k * 0.26, 0.352, 0.0), true, false, 20)
	var lid := _at(at, 0.0, size.y + 0.045, 0.0) if lid_on else _at(at, 0.06, 0.42, -size.z / 2.0 - 0.16, Basis(Vector3.RIGHT, PI / 2.0 + 0.18))
	batch.bevel_box(shell, Vector3(size.x + 0.02, 0.09, size.z + 0.02), lid, 0.03, false)
	for x: float in [-0.4, 0.0, 0.4]:
		batch.bevel_box(shell, Vector3(0.09, size.y - 0.04, size.z + 0.03), _at(at, x, size.y / 2.0, 0.0), 0.012, false) if lid_on else batch.bevel_box(shell, Vector3(0.09, size.y - 0.04, 0.03), _at(at, x, size.y / 2.0, size.z / 2.0 + 0.01), 0.012, false)
	for x: float in [-0.25, 0.25]:
		batch.bevel_box(steel, Vector3(0.07, 0.1, 0.02), _at(at, x, size.y - 0.05, size.z / 2.0 + 0.012), 0.006, false)
	batch.add_solid(Vector3(size.x, size.y + 0.05, size.z), _at(at, 0.0, size.y / 2.0, 0.0))


## A tall pressure cylinder, pale, with a yellow shoulder. Its tap's open.
static func canister(batch: MeshBatch, at: Transform3D, solid := true) -> void:
	var skin := MegablockKit.flat(Color(0.46, 0.5, 0.5), 0.35, 0.2)
	batch.lathe(skin, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.095, 0.0), Vector2(0.105, 0.02), Vector2(0.105, 0.78), Vector2(0.098, 0.84), Vector2(0.06, 0.9), Vector2(0.032, 0.92), Vector2(0.032, 0.97), Vector2(0.0, 0.97)]), at, 20)
	batch.cylinder(MegablockKit.flat(Color(0.66, 0.5, 0.06), 0.4), 0.1065, 0.07, _at(at, 0.0, 0.73, 0.0), false, false, 20)
	batch.cylinder(FurnitureKit.bright_metal(), 0.024, 0.07, _at(at, 0.0, 1.0, 0.0), true, false, 10)
	batch.cylinder(FurnitureKit.bright_metal(), 0.016, 0.07, _at(at, 0.0, 1.0, 0.04, Basis(Vector3.RIGHT, PI / 2.0)), true, false, 10)
	batch.cylinder(MegablockKit.flat(Color(0.07, 0.07, 0.07), 0.4), 0.045, 0.02, _at(at, 0.0, 1.045, 0.0), true, false, 12)
	if solid:
		batch.add_solid(Vector3(0.21, 1.0, 0.21), _at(at, 0.0, 0.5, 0.0))


## A hose from `a` to `b`, sagging to the floor between.
static func hose(batch: MeshBatch, a: Vector3, b: Vector3, low: float, thick := 0.018) -> void:
	var last := a
	for k in range(1, 15):
		var t := k / 14.0
		var next := a.lerp(b, t)
		next.y = maxf(next.y - 4.0 * t * (1.0 - t) * (maxf(a.y, b.y) - low), low)
		batch.rod(MegablockKit.flat(Color(0.05, 0.05, 0.055), 0.5), thick, last, next, true)
		last = next


## A camera on legs, left running till whatever it ran on went flat.
static func camera(batch: MeshBatch, at: Transform3D) -> void:
	var black := MegablockKit.flat(Color(0.04, 0.04, 0.045), 0.35, 0.3)
	var steel := FurnitureKit.bright_metal()
	for k in 3:
		var a := PI / 2.0 + k * TAU / 3.0
		var knee := Vector3(cos(a) * 0.2, 0.68, sin(a) * 0.2)
		batch.rod(black, 0.016, at * Vector3(cos(a) * 0.04, 1.28, sin(a) * 0.04), at * knee)
		batch.rod(steel, 0.011, at * knee, at * Vector3(cos(a) * 0.42, 0.01, sin(a) * 0.42), true)
		batch.rod(black, 0.006, at * knee, at * Vector3(0.0, 0.74, 0.0))
	batch.rod(steel, 0.015, at * Vector3(0.0, 0.72, 0.0), at * Vector3(0.0, 1.36, 0.0), true)
	var head := _at(at, 0.0, 1.44, 0.0, Basis(Vector3.RIGHT, 0.09))
	batch.bevel_box(black, Vector3(0.11, 0.14, 0.26), head, 0.014, false)
	batch.cylinder(black, 0.046, 0.12, _at(head, 0.0, 0.01, 0.18, Basis(Vector3.RIGHT, PI / 2.0)), true, false, 18)
	batch.cylinder(MegablockKit.flat(Color(0.05, 0.07, 0.12), 0.03, 0.5), 0.038, 0.004, _at(head, 0.0, 0.01, 0.241, Basis(Vector3.RIGHT, PI / 2.0)), true, false, 18)
	batch.bevel_box(black, Vector3(0.02, 0.09, 0.12), _at(head, 0.1, 0.02, -0.06, Basis(Vector3.UP, 0.9)), 0.005, false)
	batch.rod(black, 0.012, head * Vector3(0.0, 0.09, -0.08), head * Vector3(0.0, 0.11, 0.1), true)
	batch.add_solid(Vector3(0.3, 1.5, 0.3), _at(at, 0.0, 0.75, 0.0))
