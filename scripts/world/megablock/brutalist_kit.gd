class_name BrutalistKit
extends RefCounted
## Heavy grimdark pieces for fortified spots (the Kronos Kings' toll gate,
## their gym): cast-concrete buttresses with shadow slots and chamfered caps,
## riveted I-beams, spiked lintels, sandbag walls, razor wire, weight plates
## and the Kings' crown-over-barbell tag. Everything is added to a MeshBatch
## the caller builds, so a whole gatehouse is a few draw calls; pieces are
## solid unless they're trim. Placements are in the batch's space; each
## piece's front faces its xform's +Z.

const KINGS_RED := Color(0.62, 0.07, 0.05)
const KRONOS_AMBER := Color(1.0, 0.62, 0.15)

## sacking(), by tint and scale.
static var _sacking := {}


## A cast-concrete pier `size` big, standing on xform's origin: a plinth,
## a shaft with two dark shadow slots up the front and a hazard band, and a
## cap that overhangs and steps back (the chamfer).
static func buttress(batch: MeshBatch, xform: Transform3D, size: Vector3) -> void:
	var concrete := MegablockKit.concrete()
	var dark := MegablockKit.flat(Color(0.05, 0.05, 0.05))
	var plinth := 0.35
	var cap := 0.45
	batch.box(concrete, Vector3(size.x + 0.16, plinth, size.z + 0.16), xform * _at(Vector3(0.0, plinth / 2.0, 0.0)))
	var shaft := size.y - plinth - cap
	batch.box(concrete, Vector3(size.x, shaft, size.z), xform * _at(Vector3(0.0, plinth + shaft / 2.0, 0.0)))
	for side: float in [-1.0, 1.0]:
		batch.box(dark, Vector3(0.05, shaft - 0.4, 0.02), xform * _at(Vector3(side * size.x * 0.22, plinth + shaft / 2.0, size.z / 2.0 + 0.005)), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(size.x + 0.02, 0.22, size.z + 0.02), xform * _at(Vector3(0.0, plinth + 0.35, 0.0)), false)
	batch.box(concrete, Vector3(size.x + 0.24, cap * 0.55, size.z + 0.24), xform * _at(Vector3(0.0, size.y - cap + cap * 0.275, 0.0)))
	batch.box(concrete, Vector3(size.x * 0.75, cap * 0.45, size.z * 0.75), xform * _at(Vector3(0.0, size.y - cap * 0.225, 0.0)))
	# Rebar poking out of a broken corner of the cap.
	var rust := MegablockKit.rusted_metal()
	for k in 3:
		var base := Vector3(size.x * 0.35 - k * 0.07, size.y - 0.05, size.z * 0.3)
		batch.rod(rust, 0.012, xform * base, xform * (base + Vector3(0.05 * k, 0.28 + k * 0.08, -0.04)))


## A riveted steel I-beam from `from` to `to` (horizontal), `depth` deep,
## web upright.
static func girder(batch: MeshBatch, from: Vector3, to: Vector3, depth := 0.45, solid := true) -> void:
	var steel := MegablockKit.metal_panel(Color(0.3, 0.28, 0.26))
	var length := from.distance_to(to)
	var along := (to - from).normalized()
	var basis := Basis(along, Vector3.UP, along.cross(Vector3.UP)).orthonormalized()
	if basis.determinant() < 0.0:
		basis = Basis(along, Vector3.UP, -along.cross(Vector3.UP))
	var mid := (from + to) / 2.0
	var xform := Transform3D(basis, mid)
	var flange := 0.32
	batch.box(steel, Vector3(length, 0.05, flange), xform * _at(Vector3(0.0, depth / 2.0 - 0.025, 0.0)), solid)
	batch.box(steel, Vector3(length, 0.05, flange), xform * _at(Vector3(0.0, -depth / 2.0 + 0.025, 0.0)), solid)
	batch.box(steel, Vector3(length, depth - 0.1, 0.04), xform, solid)
	var rivet := MegablockKit.metal_panel(Color(0.45, 0.42, 0.38))
	var count := int(length / 0.35)
	for i in count:
		var x := -length / 2.0 + 0.175 + i * 0.35
		for side: float in [-1.0, 1.0]:
			batch.box(rivet, Vector3(0.04, 0.02, 0.04), xform * _at(Vector3(x, depth / 2.0 + 0.01, side * flange * 0.35)), false)


## A row of welded spikes along a line, each sticking out by `point`
## (give or take a little).
static func spikes(batch: MeshBatch, from: Vector3, to: Vector3, point: Vector3, spacing := 0.22) -> void:
	var rust := MegablockKit.rusted_metal()
	var count := maxi(int(from.distance_to(to) / spacing), 1)
	for i in count + 1:
		var base := from.lerp(to, float(i) / count)
		batch.rod(rust, 0.018, base, base + point * (0.8 + 0.15 * float(i % 3)))


## Woven sacking, `repeats` of the weave to the metre. Tinted by vertex colour.
static func sacking(tint := Color.WHITE, repeats := 4.5) -> StandardMaterial3D:
	var key := "%s:%.2f" % [tint.to_html(), repeats]
	if not _sacking.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = tint
		material.albedo_texture = load("res://assets/kit/textures/sacking/sacking_diff.jpg")
		material.normal_enabled = true
		material.normal_texture = load("res://assets/kit/textures/sacking/sacking_nor_gl.jpg")
		material.normal_scale = 0.9
		material.roughness = 1.0
		material.vertex_color_use_as_albedo = true
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.uv1_scale = Vector3.ONE * repeats
		_sacking[key] = material
	return _sacking[key]


## Sandbags stacked `rows` high along a line, staggered like brickwork with
## half-filled ones making up the ends.
static func sandbags(batch: MeshBatch, from: Vector3, to: Vector3, rows := 3, solid := true) -> void:
	var along := to - from
	along.y = 0.0
	var length := along.length()
	var dir := along / length
	var basis := Basis(dir, Vector3.UP, dir.cross(Vector3.UP))
	var high := 0.17
	var deep := 0.36
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(from.snappedf(0.01)) ^ rows
	var count := maxi(roundi(length / 0.6), 1)
	var pitch := length / count
	for row in rows:
		var halves := row % 2 == 1
		for k in count + (1 if halves else 0):
			var middle: float = pitch * (k if halves else k + 0.5)
			var wide := pitch
			if halves and (k == 0 or k == count):
				wide = pitch / 2.0
				middle += wide / 2.0 if k == 0 else -wide / 2.0
			var pos: Vector3 = from + dir * middle + Vector3.UP * high * row
			pos += basis.z * rng.randf_range(-0.03, 0.03)
			var turn := Basis.from_euler(Vector3(rng.randf_range(-0.05, 0.05), rng.randf_range(-0.09, 0.09), rng.randf_range(-0.03, 0.03)))
			sandbag(batch, Vector3(wide + 0.05, high + 0.045, deep + rng.randf_range(0.0, 0.05)), Transform3D(basis * turn, pos), rng)
	if solid:
		batch.add_solid(Vector3(length, high * rows, deep), Transform3D(basis, from + dir * length / 2.0 + Vector3.UP * high * rows / 2.0))


## One full sack lying on `foot`, its length along X: flat underneath, fat in
## the middle, creased toward the hems it's sewn shut with.
static func sandbag(batch: MeshBatch, size: Vector3, foot: Transform3D, rng: RandomNumberGenerator) -> void:
	# (Kept light: there are walls of these.)
	const RINGS := 7
	const SIDES := 8
	var fill := rng.randf_range(0.9, 1.06)
	var lean := rng.randf_range(-0.2, 0.2)
	var phase := rng.randf() * TAU
	var skin: Array[PackedVector3Array] = []
	for i in RINGS + 1:
		var t := -cos(PI * i / RINGS)  # Closer together at the ends.
		var from_end := 1.0 - absf(t)
		var tall := size.y * fill * maxf(pow(1.0 - pow(absf(t), 3.2), 0.6), 0.09)
		var wide := size.z * lerpf(0.74, 1.0, pow(1.0 - pow(absf(t), 4.0), 0.5))
		# Low in the middle of the fill, up at the hems.
		var lift := 0.03 * pow(absf(t), 5.0)
		var ring := PackedVector3Array()
		for j in SIDES + 1:
			var a := TAU * (j % SIDES) / SIDES
			var c := cos(a)
			var s := sin(a)
			var z := signf(c) * pow(absf(c), 0.72) * wide / 2.0
			var y := (signf(s) * pow(absf(s), 0.8 if s > 0.0 else 0.45) + 1.0) / 2.0 * tall
			# Creases pulled in from the hems, and lumps where it's settled.
			var crease := 0.011 * sin(a * 4.0 + phase) * smoothstep(0.55, 0.05, from_end) * smoothstep(0.0, 0.06, from_end)
			var lump := 0.008 * sin(t * 5.0 + phase) * cos(a * 2.0 + phase)
			y += (crease + lump) * maxf(s, 0.0) + lift
			z += (crease + lump) * c
			ring.append(Vector3(t * size.x / 2.0 + 0.012 * sin(a + phase) * absf(t), y, z + lean * 0.06 * t))
		skin.append(ring)
	var tone := Color(0.58, 0.54, 0.46).lerp([Color(0.42, 0.45, 0.37), Color(0.5, 0.42, 0.35), Color(0.7, 0.66, 0.57)][rng.randi() % 3], rng.randf() * 0.8) * rng.randf_range(0.72, 1.0)
	tone.a = 1.0
	batch.skin(sacking(), skin, foot, tone)
	# The stitching along each hem.
	var thread := MegablockKit.flat(Color(0.2, 0.15, 0.1), 1.0)
	for s: float in [-1.0, 1.0]:
		var x := s * size.x * 0.468
		batch.box(thread, Vector3(0.006, 0.006, size.z * 0.66), foot * Transform3D(Basis.IDENTITY, Vector3(x, size.y * 0.2 + 0.03, 0.0)), false)


## A coil of razor wire from `from` to `to`, `radius` round, its loops a bit
## uneven, with barbs along it. It wants something to lie on or hang from:
## for the top of a sandbag wall use sandbag_wire().
static func razor_wire(batch: MeshBatch, from: Vector3, to: Vector3, radius := 0.22) -> void:
	const AROUND := 9
	var wire := MegablockKit.flat(Color(0.42, 0.41, 0.39), 0.45, 0.8)
	var along := to - from
	var length := along.length()
	var dir := along / length
	var side := dir.cross(Vector3.UP).normalized()
	var up := side.cross(dir).normalized()
	var steps := maxi(int(length / 0.18), 1) * AROUND
	var last := from + up * radius
	for i in range(1, steps + 1):
		var angle := TAU * i / AROUND
		# Loops lean and vary, but all of them reach the bottom.
		var wide := radius * (1.0 + 0.1 * sin(angle * 0.37 + from.x))
		var p := from + dir * (length * i / steps + 0.03 * sin(angle * 0.61))
		p += up * (cos(angle) * wide + wide - radius) + side * sin(angle) * wide
		batch.rod(wire, 0.0045, last, p)
		if i % 3 == 0:
			var barb := ((p - last).normalized() + dir * (0.9 if i % 2 == 0 else -0.9)).normalized() * 0.028
			batch.rod(wire, 0.003, p - barb, p + barb)
		last = p


## Razor wire along the top of a wall of sandbags() with the same `from`, `to`
## and `rows`: the coil lies on the bags, round pickets driven down through
## them, with strands pulled tight between.
static func sandbag_wire(batch: MeshBatch, from: Vector3, to: Vector3, rows := 3, radius := 0.17) -> void:
	var dir := (to - from).normalized()
	var length := from.distance_to(to)
	var top := Vector3.UP * (0.17 * rows + 0.02)
	var start := from + dir * 0.1 + top
	var end := to - dir * 0.1 + top
	razor_wire(batch, start + Vector3.UP * radius, end + Vector3.UP * radius, radius)
	var iron := MegablockKit.rusted_metal()
	var strand := MegablockKit.flat(Color(0.42, 0.41, 0.39), 0.45, 0.8)
	var side := dir.cross(Vector3.UP)
	var pickets := maxi(roundi(length / 0.95), 1)
	var last := Vector3.ZERO
	var last_up := Vector3.UP
	for k in pickets + 1:
		var foot := start.lerp(end, lerpf(0.04, 0.96, float(k) / pickets))
		var lean := (Vector3.UP + side * (0.07 if k % 2 == 0 else -0.05) + dir * (0.05 if k % 2 == 0 else -0.04)).normalized()
		batch.rod(iron, 0.013, foot - lean * 0.15, foot + lean * (radius * 2.0 + 0.1), true)
		for high: float in [radius * 0.7, radius * 2.0]:
			# Twisted round the picket.
			batch.rod(strand, 0.019, foot + lean * (high - 0.012), foot + lean * (high + 0.012), true)
			if k > 0:
				batch.rod(strand, 0.0035, last + last_up * high, foot + lean * high)
		last = foot
		last_up = lean


## A cast-iron weight plate standing on edge, face toward xform's +Z.
static func weight_plate(batch: MeshBatch, xform: Transform3D, radius := 0.22, solid := false) -> void:
	var iron := MegablockKit.flat(Color(0.09, 0.09, 0.1), 0.55, 0.6)
	var face := xform * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)
	batch.cylinder(iron, radius, 0.05, face, true, solid)
	batch.cylinder(MegablockKit.flat(Color(0.25, 0.24, 0.22), 0.5, 0.7), radius * 0.22, 0.07, face, true)
	batch.cylinder(iron, radius * 0.92, 0.06, face, false)


## A barbell lying along xform's X with a plate pair either end.
static func barbell(batch: MeshBatch, xform: Transform3D, length := 2.0, plates := 2) -> void:
	var steel := MegablockKit.flat(Color(0.55, 0.55, 0.55), 0.35, 0.9)
	batch.rod(steel, 0.016, xform * Vector3(-length / 2.0, 0.0, 0.0), xform * Vector3(length / 2.0, 0.0, 0.0))
	for side: float in [-1.0, 1.0]:
		for p in plates:
			var at := xform * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(side * (length / 2.0 - 0.25 - p * 0.06), 0.0, 0.0))
			weight_plate(batch, at, 0.22 - p * 0.03)


## The Kronos Kings' tag: a three-spike crown over a barbell, in paint
## (flat, a hair off the surface) facing xform's +Z, `size` metres across.
static func crown_tag(batch: MeshBatch, xform: Transform3D, size := 1.0, color := KINGS_RED) -> void:
	var paint := MegablockKit.flat(color, 0.95)
	var s := size
	var t := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.01))
	batch.mark_art("crown tag", paint, Vector2(s, s), xform * t)
	# Barbell: bar and two plates.
	batch.quad(paint, Vector2(s, 0.07 * s), xform * t * _at(Vector3(0.0, -0.32 * s, 0.0)))
	for side: float in [-1.0, 1.0]:
		batch.quad(paint, Vector2(0.09 * s, 0.34 * s), xform * t * _at(Vector3(side * 0.36 * s, -0.32 * s, 0.0)))
		batch.quad(paint, Vector2(0.06 * s, 0.22 * s), xform * t * _at(Vector3(side * 0.45 * s, -0.32 * s, 0.0)))
	# Crown: a band and three spikes, each tipped with a dot.
	batch.quad(paint, Vector2(0.62 * s, 0.12 * s), xform * t * _at(Vector3(0.0, -0.08 * s, 0.0)))
	for k in 3:
		var x := (k - 1) * 0.25 * s
		var tall := 0.42 * s if k == 1 else 0.32 * s
		var lean := -(k - 1) * 0.28
		batch.quad(paint, Vector2(0.1 * s, tall), xform * t * Transform3D(Basis(Vector3.BACK, lean), Vector3(x, -0.02 * s + tall / 2.0, 0.0)))
		batch.quad(paint, Vector2(0.11 * s, 0.11 * s), xform * t * _at(Vector3(x - sin(lean) * tall, -0.02 * s + cos(lean) * tall + 0.03 * s, 0.0)))


## A Kronos pump tank: a squat steel cylinder with a glowing amber sight
## glass and a hose, standing on xform's origin.
static func kronos_tank(batch: MeshBatch, xform: Transform3D, height := 1.1) -> void:
	var steel := MegablockKit.metal_panel(Color(0.32, 0.3, 0.28))
	var radius := 0.28
	batch.cylinder(steel, radius, height, xform * _at(Vector3(0.0, height / 2.0, 0.0)), true, true)
	batch.cylinder(MegablockKit.glow(KRONOS_AMBER, 1.1), radius * 1.02, height * 0.45, xform * _at(Vector3(0.0, height * 0.5, 0.0)), false)
	for y: float in [0.22, 0.78]:
		batch.cylinder(steel, radius * 1.06, 0.05, xform * _at(Vector3(0.0, height * y, 0.0)), false)
	batch.rod(MegablockKit.flat(Color(0.08, 0.08, 0.08), 0.8), 0.02, xform * Vector3(0.0, height, 0.0), xform * Vector3(0.0, height + 0.15, 0.25))
	batch.rod(MegablockKit.flat(Color(0.08, 0.08, 0.08), 0.8), 0.02, xform * Vector3(0.0, height + 0.15, 0.25), xform * Vector3(0.0, 0.2, 0.42))


static func _at(pos: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, pos)
