class_name WarDamage
extends RefCounted
## What the fight's done to Floor 3 (FloorThree): bullet holes, burns, blood,
## spent cases and bits knocked out of the walls. Painted by
## tools/world/war_paint.py. Everything over one area goes in one mesh, so a
## room full of holes costs a draw for each kind of mark and no more.

const HOLES: Array[String] = ["war_holes_1", "war_holes_1", "war_holes_2", "war_holes_3"]
const SIZES := {
	"war_holes_1": Vector2(1.5, 1.5), "war_holes_2": Vector2(2.6, 0.81), "war_holes_3": Vector2(1.1, 1.1), "war_burn": Vector2(2.6, 2.6),
	"war_blood_spray": Vector2(1.5, 1.5), "war_blood_hand": Vector2(0.34, 0.68), "war_blood_pool": Vector2(1.6, 1.6), "war_blood_drag": Vector2(3.0, 0.94), "scorch": Vector2(2.4, 2.4),
}
const BRASS := Color(0.62, 0.42, 0.14)
const RED_CARD := Color(0.42, 0.05, 0.04)
## Off the wall, past whatever's painted there.
const OUT := 0.02
## The whole picture, once: MeshBatch.quad() would repeat it every metre.
const WHOLE := Rect2(0.0, 0.0, 1.0, 1.0)

static var _wets := {}


## Shoots up area `i` of a RoomGrid: about `holes` lots of bullet holes on its
## walls, `burns` scorched places and `blood` bloody ones, cases and rubble
## on the floor.
static func ravage(q: RoomGrid, i: int, holes: int, burns: int, blood: int, rng_seed: int, on := Rect2()) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var batch := MeshBatch.new()
	var r := q.rect(i)
	var tall := q.height(i)
	var walls := _stretches(q, i)
	if not walls.is_empty():
		for k in holes:
			_on_wall(batch, q, walls, HOLES[rng.randi() % HOLES.size()], rng, Vector2(0.9, tall - 0.9))
		for k in burns:
			_on_wall(batch, q, walls, "war_burn", rng, Vector2(1.3, 1.3))
		for k in blood:
			if k % 3 == 2:
				_on_wall(batch, q, walls, "war_blood_hand", rng, Vector2(0.9, 1.25))
			else:
				_on_wall(batch, q, walls, "war_blood_spray", rng, Vector2(0.9, 1.5))
	if on.has_area():
		r = on
	for k in burns + 1:
		on_floor(batch, "scorch", Vector3(rng.randf_range(r.position.x + 1.4, r.end.x - 1.4), 0.034, rng.randf_range(r.position.y + 1.4, r.end.y - 1.4)), rng)
	for k in blood:
		on_floor(batch, "war_blood_drag" if k % 3 == 1 else "war_blood_pool", Vector3(rng.randf_range(r.position.x + 1.5, r.end.x - 1.5), 0.038 + k * 0.001, rng.randf_range(r.position.y + 1.5, r.end.y - 1.5)), rng)
	cases(batch, r.grow(-0.5), int(r.get_area() * 0.6), rng)
	rubble(batch, r.grow(-0.3), int(r.get_area() * 0.35), rng)
	batch.build(q.room_root(i), "Damage", false).visibility_range_end = 48.0


## Lengths of bare wall round an area, [middle, facing in, length].
static func _stretches(q: RoomGrid, i: int) -> Array:
	var found: Array = []
	var r := q.rect(i)
	for way: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var along_z := way.x != 0
		var count := roundi(r.size.y if along_z else r.size.x)
		var run := 0
		for k in count + 1:
			var cell := Vector2i.ZERO
			if along_z:
				cell = Vector2i(roundi((r.end.x if way.x > 0 else r.position.x) - RoomGrid.OFFSET) - (1 if way.x > 0 else 0), roundi(r.position.y - RoomGrid.OFFSET) + k)
			else:
				cell = Vector2i(roundi(r.position.x - RoomGrid.OFFSET) + k, roundi((r.end.y if way.y > 0 else r.position.y) - RoomGrid.OFFSET) - (1 if way.y > 0 else 0))
			if k < count and q.is_walled(cell, way):
				run += 1
				continue
			if run >= 2:
				var mid := (r.position.y if along_z else r.position.x) + k - run / 2.0
				var line := (r.end.x if way.x > 0 else r.position.x) if along_z else (r.end.y if way.y > 0 else r.position.y)
				found.append([Vector3(line, 0.0, mid) if along_z else Vector3(mid, 0.0, line), Vector3(-way.x, 0.0, -way.y), float(run)])
			run = 0
	return found


static func _on_wall(batch: MeshBatch, _q: RoomGrid, walls: Array, kind: String, rng: RandomNumberGenerator, high: Vector2) -> void:
	var size: Vector2 = SIZES[kind]
	var wall: Array = walls[rng.randi() % walls.size()]
	var spare: float = wall[2] - size.x - 0.3
	if spare < 0.0:
		return
	var out: Vector3 = wall[1]
	var at: Vector3 = wall[0] + out.cross(Vector3.UP) * rng.randf_range(-spare, spare) / 2.0 + Vector3.UP * rng.randf_range(high.x, high.y)
	at += out * (RoomGrid.face_off(wall[0], out) + OUT + rng.randf() * 0.006)
	on_wall(batch, kind, at, out, size * rng.randf_range(0.85, 1.15) if kind != "war_burn" else size)


## A mark standing on a wall at `at`, facing `out`.
static func on_wall(batch: MeshBatch, kind: String, at: Vector3, out: Vector3, size := Vector2.ZERO) -> void:
	batch.quad_from_sheet(GrimeMaterials.decal(kind), size if size != Vector2.ZERO else SIZES[kind], Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), at), WHOLE)


static func on_floor(batch: MeshBatch, kind: String, at: Vector3, rng: RandomNumberGenerator) -> void:
	var size: Vector2 = SIZES[kind]
	# Never the same spill twice.
	if kind == "war_blood_pool":
		size *= Vector2(rng.randf_range(0.6, 1.25), rng.randf_range(0.6, 1.25))
	batch.quad_from_sheet(_wet(kind) if kind.begins_with("war_blood") else GrimeMaterials.decal(kind), size * rng.randf_range(0.8, 1.2), Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, -PI / 2.0), at), WHOLE)


## Blood lying on a floor: near black till the light catches it.
static func _wet(kind: String) -> StandardMaterial3D:
	if not _wets.has(kind):
		var wet := GrimeMaterials.decal(kind).duplicate() as StandardMaterial3D
		wet.albedo_color = Color(0.3, 0.22, 0.22)
		wet.roughness = 0.32
		_wets[kind] = wet
	return _wets[kind]


## Spent cases, most of them short brass ones and some red card.
static func cases(batch: MeshBatch, area: Rect2, count: int, rng: RandomNumberGenerator) -> void:
	var brass := MegablockKit.flat(BRASS, 0.35, 0.8)
	var card := MegablockKit.flat(RED_CARD, 0.7)
	for k in count:
		var at := Vector3(rng.randf_range(area.position.x, area.end.x), 0.036, rng.randf_range(area.position.y, area.end.y))
		var turn := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.BACK, PI / 2.0)
		if k % 4 == 0:
			batch.cylinder(card, 0.011, 0.055, Transform3D(turn, at), false, false, 6)
			batch.cylinder(brass, 0.012, 0.016, Transform3D(turn, at + turn * Vector3.UP * 0.03), true, false, 6)
		else:
			batch.cylinder(brass, 0.007, 0.024, Transform3D(turn, at), true, false, 5)


## Lumps of the building, low enough to walk over.
static func rubble(batch: MeshBatch, area: Rect2, count: int, rng: RandomNumberGenerator) -> void:
	for k in count:
		var s := Vector3(rng.randf_range(0.06, 0.3), rng.randf_range(0.04, 0.12), rng.randf_range(0.06, 0.26))
		var at := Vector3(rng.randf_range(area.position.x, area.end.x), s.y * 0.4 + 0.02, rng.randf_range(area.position.y, area.end.y))
		batch.box(MegablockKit.concrete(), s, Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))), at), false)


## The ragged edges of a hole blown in the fronts, `gap` along x at `z`, and
## what fell out of it. In a side's frame, the floor at 0.
static func breach(batch: MeshBatch, gap: Vector2, z: float, rng: RandomNumberGenerator) -> void:
	for end: float in [gap.x, gap.y]:
		var inward := 1.0 if end == gap.x else -1.0
		for k in 6:
			var s := Vector3(rng.randf_range(0.12, 0.42), rng.randf_range(0.3, 0.55), 0.44)
			batch.box(MegablockKit.concrete(), s, Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.25, 0.25)), Vector3(end + inward * s.x * 0.3, 0.2 + k * 0.42, z)), false)
			if k % 2 == 0:
				var bar := Vector3(end, 0.4 + k * 0.42, z)
				batch.rod(MegablockKit.rusted_metal(), 0.013, bar, bar + Vector3(inward * rng.randf_range(0.3, 0.75), rng.randf_range(-0.2, 0.2), rng.randf_range(-0.2, 0.2)))
	for k in int((gap.y - gap.x) * 1.6):
		var s := Vector3(rng.randf_range(0.2, 0.6), rng.randf_range(0.12, 0.3), 0.4)
		batch.box(MegablockKit.concrete(), s, Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.3, 0.3)), Vector3(rng.randf_range(gap.x, gap.y), 2.5 - s.y * 0.2, z)), false)
	rubble(batch, Rect2(gap.x - 0.4, z - 0.9, gap.y - gap.x + 0.8, 1.8), int((gap.y - gap.x) * 7.0), rng)


## Something still burning: a heap of char with flames on it and its light.
static func fire(parent: Node3D, at: Vector3, size := 0.45) -> void:
	var batch := MeshBatch.new()
	var char_black := MegablockKit.flat(Color(0.03, 0.028, 0.026), 0.98)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(at.x * 31.0 + at.z * 17.0)
	for k in 12:
		var spot := Vector2.from_angle(rng.randf() * TAU) * rng.randf() * size * 1.5
		var s := Vector3(rng.randf_range(0.2, 0.6), rng.randf_range(0.05, 0.12), rng.randf_range(0.06, 0.16)) * (0.6 + size)
		batch.box(char_black, s, Transform3D(Basis.from_euler(Vector3(0.0, rng.randf() * TAU, rng.randf_range(-0.5, 0.5))), at + Vector3(spot.x, 0.08 + rng.randf() * 0.12, spot.y)), false)
	batch.box_at(MegablockKit.glow(Color(1.0, 0.32, 0.06), 2.6), Vector3(size, 0.05, size), at + Vector3.UP * 0.08, false)
	batch.build(parent, "Embers", false)
	var flames := BarrelFire.new()
	flames.radius = size
	flames.position = at + Vector3.UP * 0.14
	parent.add_child(flames)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.5, 0.2)
	light.light_energy = 2.2
	light.omni_range = 7.0
	light.position = at + Vector3.UP * 0.9
	parent.add_child(PracticalLight.make(light, PracticalLight.Kind.FIRE))
