class_name TunnelRooms
## What's piled into the rooms off Floor 1's service ways (FirstFloorBackways
## builds the rooms themselves). Nobody down here has the space they need, so
## everything's in everybody's way, and the ceiling's half pipe. Keep clear of
## TunnelFolk.PLACES and a metre or so between things: people have to get round.

const Y := FirstFloor.FLOOR_Y
const HIGH := FirstFloorBackways.HEIGHT

const SACKING: Array[Color] = [Color(0.42, 0.37, 0.27), Color(0.3, 0.3, 0.26), Color(0.36, 0.25, 0.19), Color(0.24, 0.28, 0.3)]
const RAG: Array[Color] = [Color(0.5, 0.46, 0.36), Color(0.34, 0.12, 0.1), Color(0.2, 0.24, 0.3), Color(0.42, 0.32, 0.18), Color(0.28, 0.3, 0.22)]


static func dress(w: FirstFloorBackways, i: int, kind: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4410 + i
	match kind:
		"laundry":
			_laundry(w, i, rng)
		"boiler":
			_boiler(w, i, rng)
		"shrine":
			_shrine(w, i, rng)
		"still":
			_still(w, i, rng)


static func _at(x: float, y: float, z: float, turn := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), Vector3(x, Y + y, z))


## A full sack, slumped.
static func _sack(batch: MeshBatch, at: Transform3D, size: float, color: Color) -> void:
	var cloth := FurnitureKit.cloth(color)
	batch.lathe(cloth, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.27, 0.01), Vector2(0.34, 0.14), Vector2(0.32, 0.32), Vector2(0.21, 0.48), Vector2(0.07, 0.56), Vector2(0.12, 0.66), Vector2(0.0, 0.64)]), at.scaled_local(Vector3(size, size, size * 0.85)), 11)


## Rows of pipe hung close under the roof, on straps.
static func _overhead(w: FirstFloorBackways, i: int, from: Vector2, to: Vector2, count: int, height := 2.72) -> void:
	var batch := w._batches[i]
	var along := (to - from).normalized()
	var aside := Vector2(-along.y, along.x)
	var metals: Array[Material] = [w._rust, FurnitureKit.black_iron(), FurnitureKit.paint(Color(0.3, 0.34, 0.28))]
	for k in count:
		var a := from + aside * 0.27 * k
		var b := to + aside * 0.27 * k
		batch.rod(metals[k % 3], 0.1 - 0.02 * (k % 2), Vector3(a.x, Y + height, a.y), Vector3(b.x, Y + height, b.y), true)
	var reach := 0.27 * (count - 1)
	for k in range(1, ceili(from.distance_to(to) / 1.8)):
		var mid := from + along * k * 1.8 + aside * reach / 2.0
		var turn := rad_to_deg(atan2(along.x, along.y))
		batch.box(w._dark, Vector3(reach + 0.3, 0.05, 0.08), _at(mid.x, height - 0.12, mid.y, turn), false)
		for s: float in [-1.0, 1.0]:
			var end := mid + aside * s * (reach / 2.0 + 0.13)
			batch.box(w._dark, Vector3(0.03, HIGH - height + 0.12, 0.05), _at(end.x, (HIGH + height - 0.12) / 2.0, end.y, turn), false)


# --- The wash house ------------------------------------------------------------------------

static func _laundry(w: FirstFloorBackways, i: int, rng: RandomNumberGenerator) -> void:
	var batch := w._batches[i]
	var root := w._roots[i]
	# The sorting bench in the middle of it all, and everybody's washing on it.
	var wood := Scenery.wood(Color(0.36, 0.27, 0.18))
	var c := Vector2(14.5, 35.5)
	batch.box(wood, Vector3(2.5, 0.07, 0.9), _at(c.x, 0.82, c.y))
	batch.box(wood, Vector3(2.3, 0.05, 0.8), _at(c.x, 0.22, c.y), false)
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			batch.box(wood, Vector3(0.09, 0.8, 0.09), _at(c.x + s * 1.15, 0.4, c.y + t * 0.36), false)
	batch.add_solid(Vector3(2.5, 0.85, 0.9), _at(c.x, 0.42, c.y))
	for k in 5:
		var x := c.x - 0.98 + k * 0.49
		for n in 2 + (k * 3) % 4:
			batch.bevel_box(FurnitureKit.cloth(RAG[(k + n * 2) % RAG.size()]), Vector3(0.4, 0.07, 0.5), _at(x, 0.89 + n * 0.068, c.y + rng.randf_range(-0.08, 0.08), rng.randf_range(-9.0, 9.0)), 0.025, false)
	for k in 4:
		_sack(batch, _at(c.x - 0.84 + k * 0.56, 0.25, c.y, k * 70.0), 0.72, SACKING[k])
	# Bags nobody's got to yet, up the walls in the corners.
	for spot: Array in [[10.95, 33.0, 1.05], [11.55, 32.95, 0.9], [10.95, 33.55, 0.85], [18.95, 36.9, 0.95], [18.95, 37.5, 1.1], [15.5, 33.0, 1.0], [16.1, 32.95, 0.85], [10.9, 36.9, 0.9], [10.95, 37.5, 1.0]]:
		_sack(batch, _at(spot[0], 0.0, spot[1], rng.randf() * 360.0), spot[2], SACKING[rng.randi() % SACKING.size()])
		batch.add_solid(Vector3(0.6, 0.6, 0.55), _at(spot[0], 0.3, spot[1]))
	_sack(batch, _at(11.2, 0.55, 33.1, 40.0), 0.8, SACKING[1])
	GrimeKit.model(root, "wooden_bucket_01", Vector3(16.15, Y, 36.1), 20.0, 1.0, false)
	GrimeKit.model(root, "wicker_basket_01", Vector3(13.0, Y, 36.15), 70.0, 1.0, false)
	GrimeKit.model(root, "bleach_bottle", Vector3(15.6, Y + 0.86, 35.2), 30.0, 1.0, false)
	_overhead(w, i, Vector2(10.6, 38.55), Vector2(19.2, 38.55), 2, 2.86)
	for spot: Array in [[14.6, 36.75, 1.0], [12.4, 35.2, 0.6], [16.9, 36.6, 0.5]]:
		TunnelLooks.pool(batch, Vector3(spot[0], 0.0, spot[1]), spot[2])
	TunnelLooks.words(w, i, "YOUR HOUR IS YOUR HOUR", Vector3(16.9, 2.3, 32.6), 0.0, 0.17, Color(0.7, 0.66, 0.5))


# --- Boiler 1-NE -----------------------------------------------------------------------------

static func _boiler(w: FirstFloorBackways, i: int, rng: RandomNumberGenerator) -> void:
	var batch := w._batches[i]
	var root := w._roots[i]
	# The bunker behind it: whatever burns. Mostly it isn't coal.
	var bin := Vector2(38.0, 1.3)
	for z: float in [0.66, 1.94]:
		batch.box(w._rust, Vector3(3.2, 0.9, 0.05), _at(bin.x, 0.45, z), false)
	for x: float in [-1.6, 1.6]:
		batch.box(w._dark, Vector3(0.07, 1.05, 1.34), _at(bin.x + x, 0.52, bin.y), false)
	batch.add_solid(Vector3(3.3, 1.0, 1.35), _at(bin.x, 0.5, bin.y))
	var coal := MegablockKit.flat(Color(0.045, 0.042, 0.045), 0.55)
	var broken := Scenery.wood(Color(0.3, 0.21, 0.14))
	batch.box(coal, Vector3(3.1, 0.62, 1.2), _at(bin.x, 0.32, bin.y), false)
	for k in 46:
		var x := rng.randf_range(-1.42, 1.42)
		var size := rng.randf_range(0.14, 0.32)
		batch.bevel_box(coal, Vector3(size, size * 0.8, size * 0.9), Transform3D(Basis.from_euler(Vector3(rng.randf() * 3.0, rng.randf() * 3.0, 0.4)), Vector3(bin.x + x, Y + 0.66 + 0.2 * (1.0 - absf(x) / 1.5) + rng.randf() * 0.08, bin.y + rng.randf_range(-0.46, 0.46))), size * 0.25, false)
	for k in 7:
		# Somebody's chairs. Somebody's door.
		batch.box(broken, Vector3(0.07, 0.07, rng.randf_range(0.7, 1.2)), Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.9, -0.3), rng.randf_range(-1.4, 1.4), 0.0)), Vector3(bin.x + rng.randf_range(-1.1, 1.1), Y + 1.02, bin.y)), false)
	# Coke sleeps next to it. It's the only warm bed on the floor.
	batch.bevel_box(FurnitureKit.vinyl(Color(0.3, 0.26, 0.2)), Vector3(0.8, 0.16, 1.9), _at(34.1, 0.3, 2.75), 0.05, false)
	batch.box(w._dark, Vector3(0.84, 0.05, 1.94), _at(34.1, 0.2, 2.75), false)
	for z: float in [1.85, 3.65]:
		batch.box(w._dark, Vector3(0.8, 0.2, 0.05), _at(34.1, 0.1, z), false)
	batch.add_solid(Vector3(0.84, 0.4, 1.95), _at(34.1, 0.2, 2.75))
	batch.box(FurnitureKit.cloth(RAG[2]), Vector3(0.84, 0.05, 1.15), _at(34.1, 0.4, 3.1, 5.0), false)
	batch.bevel_box(FurnitureKit.cloth(SACKING[0]), Vector3(0.55, 0.12, 0.32), _at(34.1, 0.44, 2.02, -6.0), 0.04, false)
	# Three risers in the way of everything, with a wheel on each.
	for k in 3:
		var x := 35.9 + k * 0.5
		batch.rod(w._rust if k != 1 else FurnitureKit.black_iron(), 0.11, Vector3(x, Y, 7.35), Vector3(x, Y + HIGH, 7.35))
		FoundryKit.hoop(batch, FurnitureKit.black_iron(), 0.14, 0.035, _at(x, 0.5, 7.35), 12)
		FoundryKit.hoop(batch, FurnitureKit.black_iron(), 0.14, 0.035, _at(x, 2.3, 7.35), 12)
		TunnelLooks.wheel(batch, _at(x, 1.15 + 0.22 * (k % 2), 7.43), 0.15)
	batch.add_solid(Vector3(1.3, HIGH, 0.3), _at(36.4, HIGH / 2.0, 7.35))
	_overhead(w, i, Vector2(33.7, 8.3), Vector2(41.1, 8.3), 4, 2.7)
	_overhead(w, i, Vector2(40.5, 0.7), Vector2(40.5, 8.0), 2, 2.55)
	# Ash, by the barrowful and by the bag.
	for spot: Array in [[40.85, 5.6, 1.0], [40.85, 6.2, 0.9], [34.0, 9.85, 1.0], [34.6, 9.9, 0.9], [34.05, 9.3, 0.8]]:
		_sack(batch, _at(spot[0], 0.0, spot[1], rng.randf() * 360.0), spot[2], SACKING[1].darkened(0.3))
		batch.add_solid(Vector3(0.6, 0.6, 0.55), _at(spot[0], 0.3, spot[1]))
	GrimeKit.model(root, "modified_thermos", Vector3(34.75, Y, 2.1), 0.0, 1.0, false)
	TunnelLooks.words(w, i, "IF IT KNOCKS, LET IT", Vector3(33.6, 2.1, 2.8), 90.0, 0.17, Color(0.8, 0.5, 0.25), UnclaimedKit.BRUSH)


# --- The shrine ----------------------------------------------------------------------------------

static func _shrine(w: FirstFloorBackways, i: int, rng: RandomNumberGenerator) -> void:
	var batch := w._batches[i]
	var root := w._roots[i]
	# He sees through glass, so they bring him all of it they find. It hangs on
	# thread over the pews, thick as leaves, just over your head.
	var shard := MegablockKit.flat(Color(0.08, 0.1, 0.12), 0.06, 0.5)
	var bright := MegablockKit.flat(Color(0.45, 0.55, 0.55), 0.05, 0.6)
	var thread := MegablockKit.flat(Color(0.5, 0.45, 0.36), 1.0)
	for k in 130:
		var at := Vector3(rng.randf_range(22.8, 29.0), 0.0, rng.randf_range(15.9, 24.9))
		if absf(at.z - 20.4) < 0.75 and at.x < 24.6 or absf(at.z - 20.4) < 1.9 and at.x > 27.6:
			continue
		var low := rng.randf_range(2.12, 2.75)
		var size := rng.randf_range(0.05, 0.13)
		batch.box(thread, Vector3(0.006, HIGH - low, 0.006), _at(at.x, (HIGH + low) / 2.0, at.z), false)
		var turned := Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.2, 0.2), rng.randf() * TAU, 0.0)), Vector3(at.x, Y + low, at.z))
		for side: float in [0.0, PI]:
			batch.triangle(bright if k % 4 == 0 else shard, Vector3(-size * 0.5, 0.0, 0.0), Vector3(size * 0.6, -size * 0.2, 0.0), Vector3(0.0, -size * 2.2, 0.0), turned * Transform3D(Basis(Vector3.UP, side), Vector3.ZERO))
	# Dead screens up the walls, stacked like bricks, every one facing in.
	var case := MegablockKit.flat(Color(0.16, 0.15, 0.14), 0.7)
	for wall: Array in [[15.9, 1.0], [24.9, -1.0]]:
		for column in 4:
			var x := 24.15 + column * 0.68 if column < 2 else 27.0 + (column - 2) * 0.68
			if wall[1] < 0.0 and column >= 1:
				break  # The panel's along there.
			for row in 2 + (column + (1 if wall[1] < 0.0 else 0)) % 3:
				var front := _at(x, 0.27 + row * 0.52, wall[0], (0.0 if wall[1] > 0.0 else 180.0) + rng.randf_range(-7.0, 7.0))
				batch.bevel_box(case, Vector3(0.62, 0.5, 0.45), front, 0.03, false)
				batch.box(shard, Vector3(0.48, 0.38, 0.01), front * Transform3D(Basis.IDENTITY, Vector3(-0.04, 0.0, 0.228)), false)
				if row == 0:
					batch.add_solid(Vector3(0.66, 1.3, 0.5), _at(x, 0.65, wall[0]))
				if rng.randf() < 0.55:
					UnclaimedKit.candle(batch, front * Vector3(0.1, 0.25, 0.12), rng.randf_range(0.05, 0.12))
	# Mats down the sides for those who've stopped going home.
	for spot: Array in [[22.35, 16.45, 90.0], [22.35, 24.45, 90.0]]:
		batch.bevel_box(FurnitureKit.cloth(SACKING[rng.randi() % 4]), Vector3(0.7, 0.07, 1.7), _at(spot[0], 0.04, spot[1], spot[2] + 4.0), 0.02, false)
		batch.bevel_box(FurnitureKit.cloth(RAG[1]), Vector3(0.66, 0.06, 1.0), _at(spot[0] + 0.25, 0.1, spot[1], spot[2] - 5.0), 0.02, false)
	GrimeKit.model(root, "ornate_mirror_01", Vector3(21.62, Y + 0.75, 23.9), 90.0, 0.8, false)
	for k in 26:
		# Wax and light all down the edges of the carpet.
		var side := -1.0 if k % 2 == 0 else 1.0
		UnclaimedKit.candle(batch, Vector3(24.9 + (k / 2) * 0.33, Y, 20.4 + side * rng.randf_range(0.78, 0.86)), rng.randf_range(0.04, 0.14))
	for x: float in [25.4, 28.0]:
		var glow := OmniLight3D.new()
		glow.name = "Candlelight"
		glow.light_color = Color(1.0, 0.58, 0.26)
		glow.light_energy = 1.7
		glow.omni_range = 5.5
		glow.position = Vector3(x, Y + 1.0, 20.4)
		root.add_child(PracticalLight.make(glow, PracticalLight.Kind.FIRE))


# --- The still --------------------------------------------------------------------------------------

static func _still(w: FirstFloorBackways, i: int, rng: RandomNumberGenerator) -> void:
	var batch := w._batches[i]
	var root := w._roots[i]
	# Settling baths: what comes in off the Bilge, and what it looks like after.
	var steel := FurnitureKit.steel()
	for k in 2:
		var z := 20.35 + k * 1.35
		for s: float in [-1.0, 1.0]:
			batch.box(steel, Vector3(1.9, 0.5, 0.04), _at(50.0, 0.55, z + s * 0.38), false)
			batch.box(steel, Vector3(0.04, 0.5, 0.8), _at(50.0 + s * 0.94, 0.55, z), false)
			batch.box(w._dark, Vector3(0.1, 0.32, 0.7), _at(50.0 + s * 0.75, 0.16, z), false)
		batch.box(MegablockKit.flat([Color(0.12, 0.11, 0.05), Color(0.07, 0.15, 0.13)][k], 0.05, 0.3), Vector3(1.86, 0.02, 0.74), _at(50.0, 0.68 - k * 0.06, z), false)
		batch.add_solid(Vector3(1.9, 0.8, 0.8), _at(50.0, 0.4, z))
		batch.rod(FurnitureKit.black_iron(), 0.035, Vector3(50.7, Y + 0.72, z), Vector3(50.7, Y + 2.75, z))
		batch.rod(FurnitureKit.black_iron(), 0.035, Vector3(50.7, Y + 2.75, z), Vector3(52.0, Y + 2.75, z))
	# Shelves of the finished article, every bottle a different bottle.
	for run: Array in [[46.0, 23.6, 90.0]]:
		for shelf in 4:
			batch.box(w._dark, Vector3(1.5, 0.03, 0.36), _at(run[0], 0.3 + shelf * 0.5, run[1], run[2]), false)
			for k in 9:
				var at := _at(run[0], 0.32 + shelf * 0.5, run[1], run[2]) * Vector3(-0.66 + k * 0.165, 0.0, rng.randf_range(-0.08, 0.08))
				var tall := rng.randf_range(0.16, 0.33)
				batch.cylinder(MegablockKit.flat([Color(0.16, 0.3, 0.2), Color(0.3, 0.2, 0.08), Color(0.3, 0.4, 0.42)][(k + shelf) % 3], 0.1, 0.1), rng.randf_range(0.04, 0.065), tall, Transform3D(Basis.IDENTITY, at + Vector3.UP * tall / 2.0), true, false, 8)
		for s: float in [-1.0, 1.0]:
			batch.box(w._dark, Vector3(0.04, 2.0, 0.36), _at(run[0], 1.0, run[1], run[2]) * Transform3D(Basis.IDENTITY, Vector3(s * 0.75, 0.0, 0.0)), false)
		batch.add_solid(Vector3(0.4, 2.0, 1.55), _at(run[0], 1.0, run[1]))
	# Drums along the back, and the queue's own cans with names on.
	for spot: Array in [[50.3, 24.85, "barrel"], [51.0, 24.8, "barrel"], [51.7, 24.9, "barrel"]]:
		MegablockKit.barrel(root, Vector3(spot[0], Y, spot[1]), rng.randf() * 360.0)
	for k in 5:
		GrimeKit.model(root, "plastic_jerrycan", Vector3(48.9 + (k % 3) * 0.45, Y + (0.0 if k < 3 else 0.42), 18.95), rng.randf_range(-14.0, 14.0), 1.0, k < 3)
	_overhead(w, i, Vector2(45.7, 22.7), Vector2(53.0, 22.7), 3, 2.74)
	for spot: Array in [[48.6, 21.9, 0.8], [47.9, 24.0, 0.6], [51.4, 23.5, 0.7]]:
		TunnelLooks.pool(batch, Vector3(spot[0], 0.0, spot[1]), spot[2])
	TunnelLooks.words(w, i, "BOIL IT AGAIN", Vector3(48.0, 2.35, 25.2), 180.0, 0.24, Color(0.75, 0.7, 0.5), UnclaimedKit.BRUSH)
