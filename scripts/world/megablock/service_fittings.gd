class_name ServiceFittings
extends RefCounted
## The plumbing, wiring and lamps of the ground floor's maintenance tunnels
## (BackOfHouse). Everything here comes with what holds it up: pipes have
## joints at their bends, flanges where they go through a wall and clamps
## back to it, boxes sit on the wall with a conduit feeding them, and lamps
## hang off something. Put things up with these and tools/world/check_tunnels.gd
## stays quiet.

## How far apart a pipe's clamps and joints are.
const SPACING := 4.0
const TRAY_WIDTH := 0.46
const DEAD_TUBE := Color(0.33, 0.35, 0.31)


# --- Finishes ------------------------------------------------------------------

## Old pipe: rust right through, dark with soot.
static func rusty() -> Material:
	return FloorGrime.iron(Color(0.5, 0.4, 0.34))


## Pipe that was painted once.
static func painted() -> Material:
	return MegablockKit.metal_panel(Color(0.27, 0.31, 0.26))


## Brackets, trays and lamp housings.
static func steel() -> Material:
	return FloorGrime.iron(Color(0.36, 0.33, 0.31))


static func lagging() -> Material:
	return MegablockKit.flat(Color(0.27, 0.235, 0.17), 0.98)


# --- Pipes ---------------------------------------------------------------------

## A pipe through `points`, with a cast joint at each bend. Its ends are left
## bare, so end it in a wall (flange()), another pipe (tee()) or a machine.
static func pipe(batch: MeshBatch, material: Material, radius: float, points: Array[Vector3]) -> void:
	for i in points.size() - 1:
		var from := points[i]
		var to := points[i + 1]
		batch.rod(material, radius, from, to)
		var way := (to - from).normalized()
		if i > 0:
			_ring(batch, material, radius * 1.28, radius * 0.5, from + way * radius * 1.5, way)
		if i < points.size() - 2:
			_ring(batch, material, radius * 1.28, radius * 0.5, to - way * radius * 1.5, way)
			tee(batch, material, radius, to)


## A round casting where pipes meet or turn.
static func tee(batch: MeshBatch, material: Material, radius: float, at: Vector3) -> void:
	var profile := PackedVector2Array()
	for k in 7:
		var a := lerpf(-PI / 2.0, PI / 2.0, k / 6.0)
		profile.append(Vector2(cos(a), sin(a)) * radius * 1.22)
	batch.lathe(material, profile, Transform3D(Basis.IDENTITY, at), 12)


## The plate and collar where a pipe goes into a wall. `out` points out of it.
static func flange(batch: MeshBatch, radius: float, at: Vector3, out: Vector3) -> void:
	var size := radius * 3.2 + 0.05
	batch.box(steel(), Vector3(size, size, 0.05), Transform3D(_facing(out), at + out * 0.015), false)
	_ring(batch, steel(), radius * 1.4, 0.1, at + out * 0.08, out)


## A ring round a pipe and the block that holds it off the wall. `to_wall`
## goes from the pipe's middle to the wall.
static func clamp_to(batch: MeshBatch, radius: float, at: Vector3, along: Vector3, to_wall: Vector3, plate := true) -> void:
	var out := -to_wall.normalized()
	var length := to_wall.length()
	_ring(batch, steel(), radius * 1.14 + 0.006, 0.08, at, along)
	var turn := Basis(along, out.cross(along), out)
	batch.box(steel(), Vector3(0.06, maxf(radius * 0.7, 0.05), length), Transform3D(turn, at + to_wall / 2.0), false)
	if plate:
		batch.box(steel(), Vector3(0.12, radius * 2.0 + 0.2, 0.03), Transform3D(turn, at + to_wall * (1.0 - 0.01 / length)), false)


## A ring round a pipe on a rod from the ceiling.
static func hanger(batch: MeshBatch, radius: float, at: Vector3, along: Vector3, top: float) -> void:
	_ring(batch, steel(), radius * 1.14 + 0.006, 0.07, at, along)
	batch.rod(steel(), 0.018, at + Vector3.UP * radius, Vector3(at.x, top, at.z))


## A stretch of old lagging round a pipe, strapped on.
static func lag(batch: MeshBatch, radius: float, from: Vector3, to: Vector3) -> void:
	var way := (to - from).normalized()
	batch.rod(lagging(), radius * 1.2 + 0.015, from, to, true)
	var straps := maxi(roundi(from.distance_to(to) / 0.6), 1)
	for k in straps + 1:
		_ring(batch, steel(), radius * 1.2 + 0.022, 0.035, from.lerp(to, lerpf(0.04, 0.96, float(k) / straps)), way)


## A valve on a pipe: a body round it and a wheel on a stem, out along `out`.
static func valve(batch: MeshBatch, radius: float, at: Vector3, along: Vector3, out: Vector3) -> void:
	_ring(batch, rusty(), radius * 1.3, radius * 2.4, at, along)
	var hub := at + out * (radius * 1.3 + 0.16)
	batch.rod(steel(), 0.022, at, hub)
	var red := MegablockKit.flat(Color(0.36, 0.07, 0.05), 0.65, 0.3)
	var wheel := maxf(radius * 0.9, 0.11)
	var side := along * wheel
	var up := out.cross(along) * wheel
	for k in 10:
		var a := TAU * k / 10.0
		var b := TAU * (k + 1) / 10.0
		batch.rod(red, 0.013, hub + side * cos(a) + up * sin(a), hub + side * cos(b) + up * sin(b))
	batch.rod(red, 0.01, hub - side, hub + side)
	batch.rod(red, 0.01, hub - up, hub + up)


# --- Wiring --------------------------------------------------------------------

## A cable tray along X against a wall at z = `wall_z`, from `x0` to `x1`,
## with its brackets and what's been laid in it. `join` carries the cables on
## round the corner at x1 into the next tray.
static func tray(batch: MeshBatch, x0: float, x1: float, y: float, wall_z: float, rng: RandomNumberGenerator, join := false) -> void:
	var middle := (x0 + x1) / 2.0
	var front := wall_z - TRAY_WIDTH
	batch.box(steel(), Vector3(x1 - x0, 0.03, TRAY_WIDTH), Transform3D(Basis.IDENTITY, Vector3(middle, y, wall_z - TRAY_WIDTH / 2.0)), false)
	var lip_end := x1 - TRAY_WIDTH if join else x1
	batch.box(steel(), Vector3(lip_end - x0, 0.1, 0.02), Transform3D(Basis.IDENTITY, Vector3((x0 + lip_end) / 2.0, y + 0.04, front + 0.012)), false)
	var rubber := GrimeMaterials.rubber()
	for k in 4:
		var off := 0.08 + k * 0.09
		var from := x0 - (TRAY_WIDTH - off if join else 0.0)
		batch.rod(rubber, 0.018 + 0.007 * (k % 3), Vector3(maxf(from, x0), y + 0.04, wall_z - off), Vector3(x1 - off if join else x1, y + 0.04, wall_z - off))
	var x := x0 + 1.0
	while x < x1 - 0.3:
		# An arm under it and a stay back down to the wall.
		batch.box(steel(), Vector3(0.05, 0.05, TRAY_WIDTH), Transform3D(Basis.IDENTITY, Vector3(x, y - 0.035, wall_z - TRAY_WIDTH / 2.0)), false)
		batch.rod(steel(), 0.016, Vector3(x, y - 0.05, front + 0.05), Vector3(x, y - 0.42, wall_z))
		# A cable that's come out of it and hangs in a loop.
		if rng.randf() < 0.45:
			var wide := rng.randf_range(1.0, 2.2)
			if x + wide < x1 - 0.5:
				slack(batch, Vector3(x, y + 0.05, front), Vector3(x + wide, y + 0.05, front), rng.randf_range(0.25, 0.6))
		x += SPACING


## One cable hanging between two points.
static func slack(batch: MeshBatch, from: Vector3, to: Vector3, sag: float, radius := 0.014) -> void:
	var last := from
	for k in 8:
		var t := (k + 1) / 8.0
		var next := from.lerp(to, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
		batch.rod(GrimeMaterials.rubber(), radius, last, next)
		last = next


## A fuse box on a wall, its back middle at `at`, facing `out`, with the
## conduit that feeds it from `feed_y` above. `open` leaves its door hanging.
static func fuse_box(batch: MeshBatch, at: Vector3, out: Vector3, feed_y: float, live: bool, open := false) -> void:
	var face := Transform3D(_facing(out), at)
	var shell := MegablockKit.metal_panel(Color(0.46, 0.5, 0.46))
	batch.bevel_box(shell, Vector3(0.6, 0.8, 0.22), face * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.1)), 0.015, false)
	var door := Vector3(0.52, 0.72, 0.025)
	if open:
		batch.box(MegablockKit.flat(Color(0.03, 0.03, 0.03)), Vector3(0.5, 0.7, 0.01), face * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.212)), false)
		for row in 3:
			for k in 4:
				batch.box(MegablockKit.flat(Color(0.16, 0.15, 0.13), 0.5), Vector3(0.07, 0.13, 0.05), face * Transform3D(Basis.IDENTITY, Vector3(-0.17 + k * 0.11, -0.2 + row * 0.2, 0.225)), false)
		# Swung right round on its hinges.
		var turn := Basis(Vector3.UP, -1.9)
		batch.box(shell, door, face * Transform3D(turn, Vector3(-0.26, 0.0, 0.225) + turn * Vector3(door.x / 2.0, 0.0, 0.0)), false)
	else:
		batch.bevel_box(shell, door, face * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.22)), 0.008, false)
		batch.box(MegablockKit.hazard_stripes(), Vector3(0.3, 0.09, 0.006), face * Transform3D(Basis.IDENTITY, Vector3(-0.02, -0.2, 0.235)), false)
		batch.box(steel(), Vector3(0.025, 0.12, 0.04), face * Transform3D(Basis.IDENTITY, Vector3(0.21, 0.0, 0.245)), false)
	for y: float in [-0.24, 0.24]:
		batch.rod(steel(), 0.014, face * Vector3(-0.27, y - 0.05, 0.225), face * Vector3(-0.27, y + 0.05, 0.225))
	batch.box(MegablockKit.glow(Color(0.3, 1.0, 0.4) if live else Color(1.0, 0.2, 0.1), 3.0), Vector3(0.03, 0.03, 0.02), face * Transform3D(Basis.IDENTITY, Vector3(0.2, 0.378, 0.21)), false)
	conduit(batch, face * Vector3(0.12, 0.38, 0.04), feed_y, -out)
	conduit(batch, face * Vector3(-0.12, 0.38, 0.04), feed_y, -out)


## A conduit up a wall from `from` to `top`, clipped to it every metre or so.
static func conduit(batch: MeshBatch, from: Vector3, top: float, to_wall: Vector3) -> void:
	batch.rod(steel(), 0.02, from, Vector3(from.x, top, from.z))
	var side := to_wall.cross(Vector3.UP)
	for k in range(1, ceili((top - from.y) / 1.3)):
		batch.box(steel(), Vector3(0.09, 0.035, 0.075), Transform3D(Basis(side, Vector3.UP, side.cross(Vector3.UP)), Vector3(from.x, from.y + k * 1.3, from.z) + to_wall * 0.01), false)


# --- Lamps ---------------------------------------------------------------------

## A tube lamp's housing, `length` along X: `at` is the middle of its back,
## and it shines along `out`. Returns where its tube goes, for tube().
static func batten(batch: MeshBatch, at: Vector3, out: Vector3, length := 1.3) -> Transform3D:
	var face := Transform3D(_facing(out), at)
	batch.bevel_box(steel(), Vector3(length + 0.14, 0.16, 0.07), face * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.03)), 0.012, false)
	for s: float in [-1.0, 1.0]:
		batch.box(steel(), Vector3(0.04, 0.09, 0.12), face * Transform3D(Basis.IDENTITY, Vector3(s * (length / 2.0 + 0.02), 0.0, 0.09)), false)
	# Wire guard.
	for k in 5:
		var x := lerpf(-0.42, 0.42, k / 4.0) * length
		for s: float in [-1.0, 1.0]:
			batch.rod(steel(), 0.005, face * Vector3(x, s * 0.075, 0.06), face * Vector3(x, s * 0.03, 0.155))
		batch.rod(steel(), 0.005, face * Vector3(x, -0.03, 0.155), face * Vector3(x, 0.03, 0.155))
	return face * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.0, 0.0, 0.105))


static func tube(batch: MeshBatch, glow: Material, place: Transform3D, length := 1.3) -> void:
	batch.cylinder(glow, 0.024, length, place, true, false, 8)


## The glowing part of a lamp that has a light of its own: it's a mesh to
## itself, as a failing lamp's whole mesh is dimmed and lit (FaultyLight).
static func link(root: Node3D, bulb: MeshBatch, light: Light3D, glow: StandardMaterial3D, kind: PracticalLight.Kind) -> void:
	var mesh := bulb.build(root, "LampGlow", false)
	root.add_child(PracticalLight.make(light, kind, glow if kind != PracticalLight.Kind.STEADY else null))
	light.set_meta("emissive_mesh", light.get_path_to(mesh))


## A small caged lamp fixed to a wall at `at`, with its conduit going up to
## `feed_y`.
static func bulkhead_lamp(batch: MeshBatch, at: Vector3, out: Vector3, glow: Material, feed_y: float) -> void:
	var face := Transform3D(_facing(out), at)
	batch.bevel_box(steel(), Vector3(0.2, 0.3, 0.06), face * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.025)), 0.012, false)
	batch.bevel_box(glow, Vector3(0.11, 0.2, 0.08), face * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.085)), 0.03, false)
	for y: float in [-0.07, 0.0, 0.07]:
		batch.box(steel(), Vector3(0.15, 0.012, 0.1), face * Transform3D(Basis.IDENTITY, Vector3(0.0, y, 0.09)), false)
	conduit(batch, face * Vector3(0.0, 0.14, 0.035), feed_y, -out)


# --- Internals -----------------------------------------------------------------

static func _ring(batch: MeshBatch, material: Material, radius: float, wide: float, at: Vector3, along: Vector3) -> void:
	batch.rod(material, radius, at - along * wide / 2.0, at + along * wide / 2.0, true)


## Turns +Z to face `out`: upright for a wall, X kept for a ceiling.
static func _facing(out: Vector3) -> Basis:
	if absf(out.y) > 0.9:
		return Basis(Vector3.RIGHT, -PI / 2.0 if out.y > 0.0 else PI / 2.0)
	return Basis(Vector3.UP.cross(out).normalized(), Vector3.UP, out)
