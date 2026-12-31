class_name BoardedDoors
extends RefCounted
## The old flats' front doors along the Floor 2 galleries. The Kings knocked
## the flats through behind them, so none of them opens: every one's been
## shut for good with planks, bars or a plate. The Tower paints the doors
## themselves (Tower._build_units), so where they are comes from its sums.
##
## Where there's a room behind the front, the same door shows on the inside,
## in the same place and shut the same way, so the two sides agree.

const TALL := 2.2
const WIDE := 1.1
## Painted on the plates, one or the other or neither.
const WORDS: Array[String] = ["kings_not_a_door", "kings_go_round", ""]


## The doors showing along `side`: where along it (its own x).
static func along(side: int) -> Array[float]:
	var result: Array[float] = []
	var half := SecondFloor.EDGE_Z
	for k in int(half * 2.0 / Tower.UNIT_SPACING):
		var x := -half + Tower.UNIT_SPACING * (k + 0.5)
		# As Tower._build_units leaves them out round a way in.
		if SecondFloor.openings(side).any(func(gap: Vector2) -> bool: return x - 1.5 < gap.y and x + 1.7 > gap.x):
			continue
		result.append(x - 0.9)
	return result


## Shuts every door along one side of the gallery; `root` in that side's frame.
static func outside(root: Node3D, side: int) -> void:
	var batch := MeshBatch.new()
	for x in along(side):
		# Sabo's front stands over that one.
		if side == Sabos.SIDE and absf(x - Sabos.FRONT_X) < 2.0:
			continue
		_shut(root, batch, Transform3D(Basis(Vector3.UP, PI), Vector3(x, 0.0, SecondFloor.FACADE_Z - 0.012)), side, x)
	batch.build(root, "BoardedDoors", false)


## The same doors from inside a room that backs onto `side`'s fronts. `span`
## is how much of the front is this room's, along the wall in its grid's
## space.
static func inside(q: RoomGrid, i: int, side: int, span: Vector2) -> void:
	var north := side == 2
	var out := Vector3.RIGHT if north else Vector3.BACK
	for x in along(side):
		var at := -x if north else x
		if at < span.x or at > span.y:
			continue
		# Clear of the room's own corners.
		at = clampf(at, span.x + 0.85, span.y - 0.85)
		var pos := Vector3(RoomGrid.FRONT, 0.0, at) if north else Vector3(at, 0.0, RoomGrid.FRONT)
		var xform := Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), pos + out * (RoomGrid.WALL / 2.0 + RoomGrid.FRONT_SKIN))
		var batch := q.batch_at(i, pos + out)
		_leaf(batch, xform, absi(roundi(x * 10.0)))
		_shut(q.room_root(i), batch, xform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.045)), side, x)


## The door itself, which on the outside is the Tower's.
static func _leaf(batch: MeshBatch, xform: Transform3D, own: int) -> void:
	var dark := MegablockKit.metal_panel(Color(0.3, 0.3, 0.3))
	var tint := Color(0.5, 0.5, 0.5).lerp(Color(0.45, 0.3, 0.22), (own % 7) / 6.0)
	batch.box(MegablockKit.tinted_metal_panel(), Vector3(WIDE, TALL, 0.04), xform * _at(Vector3(0.0, TALL / 2.0, 0.02)), false, MegablockKit.panel_tint(tint))
	for s: float in [-1.0, 1.0]:
		batch.box(dark, Vector3(0.1, TALL + 0.06, 0.07), xform * _at(Vector3(s * (WIDE / 2.0 + 0.05), TALL / 2.0, 0.035)), false)
	batch.box(dark, Vector3(WIDE + 0.2, 0.12, 0.08), xform * _at(Vector3(0.0, TALL + 0.06, 0.04)), false)
	batch.box(FurnitureKit.bright_metal(), Vector3(0.05, 0.14, 0.05), xform * _at(Vector3(-0.42, 1.02, 0.06)), false)


## Planks, bars or a plate across a door, `xform` the foot of it with +Z out.
static func _shut(root: Node3D, batch: MeshBatch, xform: Transform3D, side: int, x: float) -> void:
	var own := side * 9 + roundi((x + 18.0) / Tower.UNIT_SPACING)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3100 + own
	match own % 3:
		0:
			_planks(batch, xform, rng)
		1:
			_bars(batch, xform, rng)
		2:
			_plate(batch, xform, rng)
			var words := WORDS[own / 3 % WORDS.size()]
			if words != "":
				var at := xform * _at(Vector3(0.02, 1.55, 0.066))
				MegablockKit.wall_decal(root, words, at.origin, RoomGrid.painted_size(words, 0.92), rad_to_deg(xform.basis.get_euler().y))


static func _planks(batch: MeshBatch, xform: Transform3D, rng: RandomNumberGenerator) -> void:
	var woods: Array[Material] = [Scenery.wood(Color(0.42, 0.32, 0.21)), Scenery.wood(Color(0.3, 0.24, 0.17)), Scenery.wood(Color(0.36, 0.33, 0.28))]
	# Two uprights, and boards nailed over them any old how.
	for s: float in [-1.0, 1.0]:
		batch.box(woods[1], Vector3(0.09, 2.05, 0.035), xform * _at(Vector3(s * 0.5, 1.08, 0.018)), false)
	var y := 0.22
	while y < 2.1:
		var tall := rng.randf_range(0.17, 0.25)
		var turn := Basis(Vector3.BACK, rng.randf_range(-0.07, 0.07))
		var board := xform * Transform3D(turn, Vector3(rng.randf_range(-0.05, 0.05), y + tall / 2.0, 0.05))
		var long := rng.randf_range(1.3, 1.52)
		batch.box(woods[rng.randi() % 3], Vector3(long, tall, 0.028), board, false)
		for s: float in [-0.5, 0.5]:
			for n: float in [-0.25, 0.25]:
				batch.box(FurnitureKit.black_iron(), Vector3(0.018, 0.018, 0.008), board * _at(Vector3(s, n * tall, 0.017)), false)
		y += tall + rng.randf_range(0.015, 0.11)


static func _bars(batch: MeshBatch, xform: Transform3D, rng: RandomNumberGenerator) -> void:
	var iron := FurnitureKit.black_iron()
	var rust := GrimeMaterials.rusted_metal()
	for y: float in [0.3, 1.12, 1.94]:
		batch.box(rust, Vector3(1.42, 0.09, 0.02), xform * _at(Vector3(0.0, y, 0.06)), false)
		for s: float in [-1.0, 1.0]:
			batch.box(rust, Vector3(0.14, 0.16, 0.05), xform * _at(Vector3(s * 0.68, y, 0.03)), false)
			batch.box(FurnitureKit.bright_metal(), Vector3(0.035, 0.035, 0.015), xform * _at(Vector3(s * 0.68, y, 0.075)), false)
	for k in 8:
		var at := -0.52 + k * 0.149
		batch.rod(iron, 0.016, xform * Vector3(at, 0.1, 0.085), xform * Vector3(at + rng.randf_range(-0.03, 0.03), 2.12, 0.085), true)
	# And a chain through the lot.
	batch.rod(FurnitureKit.bright_metal(), 0.02, xform * Vector3(-0.6, 1.3, 0.11), xform * Vector3(0.05, 0.98, 0.115))
	batch.rod(FurnitureKit.bright_metal(), 0.02, xform * Vector3(0.05, 0.98, 0.115), xform * Vector3(0.6, 1.34, 0.11))
	batch.box(FurnitureKit.bright_metal(), Vector3(0.09, 0.11, 0.04), xform * _at(Vector3(0.05, 0.92, 0.125)), false)


static func _plate(batch: MeshBatch, xform: Transform3D, rng: RandomNumberGenerator) -> void:
	var steel: Material = GrimeMaterials.rusted_metal()
	var turn := Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.03, 0.03)), Vector3(0.0, 1.08, 0.035))
	batch.box(steel, Vector3(1.3, 1.16, 0.022), xform * turn * _at(Vector3(0.0, -0.46, 0.0)), false)
	batch.box(MegablockKit.metal_panel(Color(0.34, 0.33, 0.3)), Vector3(1.36, 1.12, 0.022), xform * turn * _at(Vector3(0.02, 0.5, 0.012)), false)
	for y: float in [-0.95, -0.3, 0.05, 0.55, 0.98]:
		for s: float in [-1.0, 1.0]:
			batch.box(FurnitureKit.bright_metal(), Vector3(0.045, 0.045, 0.02), xform * turn * _at(Vector3(s * 0.6, y, 0.028)), false)
	# Weld down the sides, where they ran out of bolts.
	for s: float in [-1.0, 1.0]:
		batch.box(FurnitureKit.black_iron(), Vector3(0.03, 1.5, 0.03), xform * turn * _at(Vector3(s * 0.665, -0.1, -0.008)), false)


static func _at(pos: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, pos)
