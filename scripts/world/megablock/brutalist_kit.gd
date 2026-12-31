class_name BrutalistKit
extends RefCounted
## Heavy grimdark pieces for fortified spots (the Kronos Kings' toll gate,
## their gym): cast-concrete buttresses with shadow slots and chamfered caps,
## riveted I-beams, spiked lintels, sandbag walls, razor wire, weight plates
## and the Kings' crown-over-barbell tag. Everything is added to a MeshBatch
## the caller builds, so a whole gatehouse is a few draw calls; pieces are
## solid unless they're trim. Placements are in the batch's space; each
## piece's front faces its xform's +Z.

const SANDBAG := Color(0.27, 0.23, 0.17)
const KINGS_RED := Color(0.62, 0.07, 0.05)
const KRONOS_AMBER := Color(1.0, 0.62, 0.15)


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


## Sandbags stacked `rows` high along a line, staggered like brickwork.
static func sandbags(batch: MeshBatch, from: Vector3, to: Vector3, rows := 3, solid := true) -> void:
	var cloth := FloorGrime.soft()
	var along := to - from
	along.y = 0.0
	var length := along.length()
	var dir := along / length
	var basis := Basis(dir, Vector3.UP, dir.cross(Vector3.UP)).orthonormalized()
	if basis.determinant() < 0.0:
		basis = Basis(dir, Vector3.UP, -dir.cross(Vector3.UP))
	var bag := Vector3(0.6, 0.17, 0.36)
	for row in rows:
		var offset := 0.3 if row % 2 == 1 else 0.0
		var count := int((length - offset) / bag.x)
		for i in count:
			var x := offset + bag.x * (i + 0.5)
			var pos := from + dir * x + Vector3.UP * (bag.y * (row + 0.5))
			var squash := Basis(Vector3.UP, 0.08 * sin(float(i * 7 + row * 3)))
			batch.pillow(cloth, Vector3(bag.x + 0.015, bag.y + 0.03, bag.z - 0.04 * float((i + row) % 2)), Transform3D(basis * squash, pos), SANDBAG.lightened(0.05 * ((i * 5 + row * 3) % 4)).darkened(0.09 * ((i * 3 + row) % 3)))
	if solid:
		batch.add_solid(Vector3(length, bag.y * rows, bag.z), Transform3D(basis, from + dir * length / 2.0 + Vector3.UP * bag.y * rows / 2.0))


## A coil of razor wire from `from` to `to`, `radius` round.
static func razor_wire(batch: MeshBatch, from: Vector3, to: Vector3, radius := 0.22) -> void:
	var wire := MegablockKit.flat(Color(0.5, 0.5, 0.48), 0.4, 0.8)
	var along := to - from
	var length := along.length()
	var dir := along / length
	var side := dir.cross(Vector3.UP).normalized()
	var up := side.cross(dir).normalized()
	var turns := int(length / 0.18)
	var steps := turns * 6
	var last := from + up * radius
	for i in range(1, steps + 1):
		var t := float(i) / steps
		var angle := TAU * turns * t
		var p := from + dir * length * t + (up * cos(angle) + side * sin(angle)) * radius
		batch.rod(wire, 0.006, last, p)
		last = p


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
