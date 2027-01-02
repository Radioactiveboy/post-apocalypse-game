class_name TunnelLooks
extends RefCounted
## How each stretch of the service ways behind Floor 1's flats is finished
## and dressed (FirstFloorBackways has the plan, and says what each of them
## is). Everything's in the east side's frame, like the plan, and on the floor
## at Y.

const Y := FirstFloor.FLOOR_Y
const HIGH := FirstFloorBackways.HEIGHT
const WALL := FirstFloorBackways.WALL
## Stretches with nothing more to them than pipes and a gutter.
const PLAIN: Array[String] = ["EastWayIn", "NorthWayIn", "Alley", "LiftWay", "LiftTurn"]
const WET: Array[String] = ["Bilge", "BilgeNorth", "Sump"]
const GLAZE := Color(0.72, 0.74, 0.62)
const GREEN := Color(0.1, 0.24, 0.18)
const LAGGING := Color(0.3, 0.26, 0.2)
## Above the floor: the water, and the boards laid over it.
const WATER := 0.04
const BOARDS := 0.075
## The pipe the Kings have tapped (TunnelQuests' "Nobody on shift"), from the
## boiler to their sweat room.
const WARM_PIPE: Array[Vector3] = [
	Vector3(41.2, 2.62, 9.9), Vector3(41.85, 2.62, 9.9), Vector3(41.85, 2.62, 35.3),
]


static func is_plain(stretch: String) -> bool:
	return stretch in PLAIN


static func finish_of(stretch: String) -> Material:
	match stretch:
		"Flues", "BoilerRoom":
			return FloorGrime.solid("flues", Y, 3.3, {"paint": Color(0.2, 0.11, 0.07), "wash": Color(0.36, 0.29, 0.23)})
		"Lines", "Laundry":
			return FloorGrime.solid("lines", Y, 3.3, {"paint": Color(0.12, 0.25, 0.27), "wash": Color(0.5, 0.52, 0.45)})
		"Shelves", "Alley":
			return PlantFittings.brick()
		"Bilge", "BilgeNorth", "Sump", "Still":
			return FloorGrime.solid("bilge", Y, 3.3, {"paint": Color(0.08, 0.17, 0.12), "wash": Color(0.27, 0.33, 0.26), "paint_to": 0.7})
		"Den", "SweatRoom":
			return FloorGrime.solid("den", Y, 3.3, {"paint": Color(0.25, 0.06, 0.04), "wash": Color(0.4, 0.33, 0.25)})
		"Drip":
			return FloorGrime.solid("drip", Y, 3.3, {"paint": Color(0.15, 0.17, 0.2), "wash": Color(0.4, 0.4, 0.38)})
	return MegablockKit.old_gallery()


static func floor_of(stretch: String) -> Material:
	match stretch:
		"TileStreet":
			return BoozerKit.tiles(Color(0.17, 0.185, 0.165), 0.24)
		"Drip":
			return finish_of("Drip")
		"SweatRoom":
			return BoozerKit.tiles(Color(0.34, 0.16, 0.12), 0.15)
		"Flues":
			return grating()
	return MegablockKit.old_gallery()


static func dress(w: FirstFloorBackways, i: int) -> void:
	match FirstFloorBackways.AREAS[i][0] as String:
		"TileStreet":
			_tile_street(w, i)
		"Flues":
			_flues(w, i)
		"Lines":
			_lines(w, i)
		"Shelves":
			_shelves(w, i)
		"Bilge", "BilgeNorth":
			_bilge(w, i)
		"Sump":
			_sump(w, i)
		"Drip":
			_drip(w, i)


static var _grate: StandardMaterial3D
static var _pool: StandardMaterial3D


## The same grating as everywhere, sixty years dirtier.
static func grating() -> StandardMaterial3D:
	if _grate == null:
		_grate = MegablockKit.floor_grate().duplicate() as StandardMaterial3D
		_grate.albedo_color = Color(0.2, 0.18, 0.17)
		_grate.roughness = 0.6
	return _grate


# --- Bits ---------------------------------------------------------------------

static func _at(x: float, y: float, z: float, turn := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), Vector3(x, Y + y, z))


## Something `deep` thick all along every bare wall of an area, between two heights.
static func _face_walls(w: FirstFloorBackways, i: int, material: Material, low: float, high: float, deep: float) -> void:
	for face: Array in w.faces(i):
		var turn := Basis(Vector3.UP, deg_to_rad(face[2]))
		w._batches[i].box(material, Vector3(float(face[1]) - 0.3, high - low, deep), Transform3D(turn, (face[0] as Vector3) + Vector3.UP * (Y + (low + high) / 2.0) + turn * Vector3(0.0, 0.0, deep / 2.0)), false)


static func words(w: FirstFloorBackways, i: int, text: String, at: Vector3, turn: float, size: float, color: Color, font := UnclaimedKit.STENCIL) -> Label3D:
	return UnclaimedKit.words(w._roots[i], text, at + Vector3.UP * Y, turn, size, color, font)


## A board on two rods from the roof, to read from both sides along X or Z.
static func _hung_sign(w: FirstFloorBackways, i: int, at: Vector3, turn: float, text: Array[String]) -> void:
	var batch := w._batches[i]
	var here := _at(at.x, at.y, at.z, turn)
	batch.bevel_box(MegablockKit.flat(GREEN.darkened(0.3), 0.4), Vector3(2.9, 0.42, 0.06), here, 0.015, false)
	for s: float in [-1.0, 1.0]:
		batch.rod(FurnitureKit.black_iron(), 0.012, here * Vector3(s * 1.0, 0.18, 0.0), here * Vector3(s * 1.0, HIGH - at.y, 0.0))
		words(w, i, text[0 if s > 0.0 else 1], here * Vector3(0.0, 0.0, s * 0.034) - Vector3.UP * Y, turn + (0.0 if s > 0.0 else 180.0), 0.26, Color(0.9, 0.86, 0.7))


## Standing water, thin enough to see the floor through and flat enough to hold a lamp.
static func pool(batch: MeshBatch, at: Vector3, radius: float) -> void:
	if _pool == null:
		_pool = StandardMaterial3D.new()
		_pool.albedo_color = Color(0.03, 0.04, 0.045, 0.62)
		_pool.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_pool.roughness = 0.04
		_pool.metallic_specular = 0.9
	var count := 22
	for k in count:
		var edge := func(n: int) -> Vector3:
			var a := n * TAU / count
			var out := radius * (1.0 + 0.16 * sin(a * 2.0 + at.x) + 0.09 * sin(a * 5.0 + at.z))
			return Vector3(cos(a) * out * 1.25, 0.0, sin(a) * out * 0.85)
		batch.triangle(_pool, Vector3.ZERO, edge.call(k), edge.call((k + 1) % count), _at(at.x, 0.032, at.z))


## A wheel to turn on a pipe, facing along the transform's +Z.
static func wheel(batch: MeshBatch, at: Transform3D, radius := 0.16) -> void:
	var red := FurnitureKit.paint(Color(0.5, 0.1, 0.07))
	FoundryKit.hoop(batch, red, radius, 0.018, at * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, 0.0, 0.16)), 20)
	batch.rod(FurnitureKit.bright_metal(), 0.02, at.origin, at * Vector3(0.0, 0.0, 0.18), true)
	for k in 3:
		var a := k * PI / 3.0
		var out := Vector3(cos(a), sin(a), 0.0) * radius
		batch.rod(red, 0.011, at * (Vector3(0.0, 0.0, 0.16) - out), at * (Vector3(0.0, 0.0, 0.16) + out))


## Pipe bound in sacking, with a hoop of wire every so often.
static func lagged(batch: MeshBatch, points: Array[Vector3], radius := 0.13) -> void:
	for k in points.size() - 1:
		var a := points[k] + Vector3.UP * Y
		var b := points[k + 1] + Vector3.UP * Y
		batch.rod(FurnitureKit.cloth(LAGGING), radius, a, b, true)
		var long := a.distance_to(b)
		var d := 0.6
		while d < long:
			batch.rod(FurnitureKit.black_iron(), radius + 0.012, a.move_toward(b, d), a.move_toward(b, d + 0.05), true)
			d += 1.3


# --- Tile Street ----------------------------------------------------------------

static func _tile_street(w: FirstFloorBackways, i: int) -> void:
	var batch := w._batches[i]
	var root := w._roots[i]
	_face_walls(w, i, BoozerKit.tiles(GLAZE, 0.2), 0.0, 2.02, 0.045)
	_face_walls(w, i, BoozerKit.tiles(GREEN, 0.2), 2.02, 2.17, 0.055)
	_face_walls(w, i, BoozerKit.tiles(GREEN, 0.2), 0.0, 0.3, 0.055)
	# A row of tiled posts down the middle, with the street's name on them.
	for k in 3:
		var x := 4.9 + k * 6.3
		batch.bevel_box(BoozerKit.tiles(GLAZE, 0.2), Vector3(0.5, HIGH, 0.5), _at(x, HIGH / 2.0, 29.9), 0.03)
		for y: float in [0.15, 2.1]:
			batch.box(BoozerKit.tiles(GREEN, 0.2), Vector3(0.53, 0.3 if y < 1.0 else 0.15, 0.53), _at(x, y, 29.9), false)
		for turn: float in [90.0, -90.0]:
			var face := _at(x, 1.72, 29.9, turn)
			batch.bevel_box(MegablockKit.flat(Color(0.62, 0.59, 0.48), 0.4), Vector3(0.44, 0.26, 0.02), face * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.262)), 0.008, false)
			words(w, i, "TILE ST", face * Vector3(0.0, 0.0, 0.274) - Vector3.UP * Y, turn, 0.115, GREEN)
	_hung_sign(w, i, Vector3(9.8, 2.68, 29.9), 90.0, ["GALLERY  >", "<  THE DRIP"] as Array[String])
	_hung_sign(w, i, Vector3(19.6, 2.68, 29.9), 90.0, ["WASH HOUSE  GALLERY", "THE DRIP  LIFTS"] as Array[String])
	# Where the glaze has come away, and what's come through behind it.
	for spot: Array in [[2.9, 32.2, 180.0, "water_mould"], [9.9, 32.2, 180.0, "leak"], [20.0, 27.62, 0.0, "water_mould"], [4.0, 27.62, 0.0, "rust_streak"]]:
		MegablockKit.wall_decal(root, spot[3], Vector3(spot[0], Y + 1.2, spot[1]), Vector2(1.5, 1.7), spot[2])
	# Places to wait, for something that stopped coming.
	for x: float in [7.3, 17.0]:
		FurnitureKit.bench(root, Vector3(x, Y, 31.85), 180.0, 2.2)
	FurnitureKit.planter(root, Vector3(20.2, Y, 31.85), 180.0, 1.3, false, 71)
	GrimeKit.model(root, "wall_clock", Vector3(16.0, Y + 2.45, 32.2), 180.0, 1.0, false)
	GrimeKit.model(root, "korean_fire_extinguisher_01", Vector3(11.6, Y, 31.95), 180.0, 1.0, false)
	GrimeKit.model(root, "WetFloorSign_01", Vector3(14.9, Y, 30.9), 35.0, 1.0, false)
	GrimeKit.vent(root, Vector3(2.9, Y + 2.65, 27.57), 0.0, true, 0.6)
	batch.rod(w._steel, 0.05, Vector3(1.6, Y + 2.98, 31.9), Vector3(21.3, Y + 2.98, 31.9))
	batch.rod(w._rust, 0.09, Vector3(1.6, Y + 2.95, 27.75), Vector3(21.3, Y + 2.95, 27.75))
	for x in range(3, 21, 3):
		for z: float in [31.9, 27.75]:
			batch.box(w._dark, Vector3(0.06, 0.24, 0.1), _at(x, 3.08, z), false)
	pool(batch, Vector3(14.6, 0.0, 30.6), 0.8)
	MegablockKit.decal(root, "dirt", Vector3(6.0, Y + 0.03, 28.9), Vector3(2.4, 0.0, 1.8), 70.0)
	w._hook("atmo_drip", Vector3(14.5, Y + HIGH - 0.1, 30.5))
	w._hook("atmo_dust", Vector3(11.4, Y + 1.6, 29.9), {"extents": Vector3(2.5, 1.5, 9.0), "strength": 0.4})


# --- The Flues --------------------------------------------------------------------

static func _flues(w: FirstFloorBackways, i: int) -> void:
	var batch := w._batches[i]
	var root := w._roots[i]
	# What's under the grating: nothing you'd want to drop a key through.
	batch.box(MegablockKit.flat(Color(0.03, 0.02, 0.02)), Vector3(4.0, 0.01, 23.0), _at(31.4, 0.005, 15.9), false)
	# The main duct, slung under the roof, and the pipes up the east wall.
	PlantKit.duct(batch, Vector3(30.25, Y + 2.84, 4.9), Vector3(30.25, Y + 2.84, 27.2), 1.1, 0.6)
	for k in 7:
		batch.rod(FurnitureKit.black_iron(), 0.015, Vector3(30.85, Y + 2.5, 6.0 + k * 3.4), Vector3(30.85, Y + HIGH, 6.0 + k * 3.4))
		batch.box(FurnitureKit.black_iron(), Vector3(1.3, 0.04, 0.08), _at(30.22, 2.5, 6.0 + k * 3.4), false)
	for pipe: Array in [[2.95, 0.13, w._rust, 4.8], [2.62, 0.08, w._steel, 4.8], [1.95, 0.05, FurnitureKit.bright_metal(), 9.0], [0.72, 0.12, w._rust, 9.0], [0.36, 0.16, PlantFittings.enamel(Color(0.4, 0.12, 0.07)), 9.0]]:
		var x := 33.25 - float(pipe[1]) - 0.03
		batch.rod(pipe[2], pipe[1], Vector3(x, Y + float(pipe[0]), pipe[3]), Vector3(x, Y + float(pipe[0]), 27.1), true)
	var z := 9.3
	while z < 27.0:
		batch.box(w._dark, Vector3(0.34, 0.06, 0.1), _at(33.09, 0.16, z), false)
		for y: float in [0.56, 1.86, 2.5, 2.8]:
			batch.box(w._dark, Vector3(0.2, 0.05, 0.1), _at(33.15, y, z), false)
		batch.box(w._dark, Vector3(0.03, 3.1, 0.12), _at(33.235, 1.56, z), false)
		z += 2.9
	# Risers, flanged, and the wheels on them.
	for spot: Array in [[33.0, 11.4, 0.1], [33.0, 16.6, 0.14], [33.0, 22.9, 0.1], [29.82, 15.0, 0.12], [29.82, 24.6, 0.16], [29.82, 8.2, 0.1]]:
		var r: float = spot[2]
		batch.rod(w._rust, r, Vector3(spot[0], Y, spot[1]), Vector3(spot[0], Y + HIGH, spot[1]))
		for y: float in [0.1, 1.25, 2.3]:
			batch.cylinder(w._dark, r + 0.06, 0.07, _at(spot[0], y, spot[1]), true)
		batch.add_solid(Vector3(0.4, HIGH, 0.4), _at(spot[0], HIGH / 2.0, spot[1]))
		wheel(batch, _at(float(spot[0]) + (-r if spot[0] > 31.0 else r), 1.5, spot[1], -90.0 if spot[0] > 31.0 else 90.0))
	for spot: Array in [[13.6, 0.13], [19.8, 0.17], [24.2, 0.11]]:
		PlantKit.dial(batch, _at(33.24, 1.55, spot[0], -90.0), spot[1], 1.4)
	MegablockKit.wall_decal(root, "stencil_warning", Vector3(29.57, Y + 1.5, 17.0), Vector2(1.2, 1.0), 90.0)
	words(w, i, "THE FLUES", Vector3(29.57, 2.12, 22.7), 90.0, 0.3, Color(0.85, 0.6, 0.36))
	words(w, i, "HOT. YES, ALL OF IT.", Vector3(29.57, 1.86, 22.7), 90.0, 0.13, Color(0.85, 0.6, 0.36), UnclaimedKit.BRUSH)
	for spot: Vector3 in [Vector3(32.9, 0.9, 14.6), Vector3(30.0, 2.4, 20.9)]:
		w._hook("atmo_steam_vent", spot + Vector3.UP * Y, {"direction": Megablock.side_frame(1).basis * Vector3(-0.3, 1.0, 0.2), "strength": 0.35})
	w._hook("atmo_hum", Vector3(31.4, Y + 2.6, 15.0), {"strength": 0.5})
	w._hook("atmo_dust", Vector3(31.4, Y + 1.6, 16.0), {"extents": Vector3(11.0, 1.5, 2.0), "strength": 0.6})


# --- The Lines ----------------------------------------------------------------------

static func _lines(w: FirstFloorBackways, i: int) -> void:
	var batch := w._batches[i]
	var root := w._roots[i]
	var rng := RandomNumberGenerator.new()
	rng.seed = 88
	for k in 11:
		var z := 32.9 + k * 0.95
		var y := Y + 2.72 + 0.11 * ((k * 5) % 4)
		for x: float in [6.55, 9.25]:
			batch.box(FurnitureKit.black_iron(), Vector3(0.14, 0.04, 0.04), Transform3D(Basis.IDENTITY, Vector3(x, y, z)), false)
		WashingLine.hang(batch, Vector3(6.62, y, z), Vector3(9.18, y, z), rng, 0.09, 0.86)
	# One down either side, where there's a bit of wall to lean on.
	WashingLine.hang(batch, Vector3(6.85, Y + 2.2, 36.2), Vector3(6.85, Y + 2.2, 39.8), rng, 0.1, 0.75)
	for z: float in [36.2, 39.8]:
		batch.box(FurnitureKit.black_iron(), Vector3(0.34, 0.04, 0.04), _at(6.7, 2.2, z), false)
	for spot: Vector3 in [Vector3(8.95, 0.0, 35.0), Vector3(6.9, 0.0, 41.9), Vector3(8.9, 0.0, 42.3)]:
		batch.cylinder(PlantFittings.zinc(), 0.26, 0.3, _at(spot.x, 0.15, spot.z), true, true, 18)
		batch.cylinder(MegablockKit.flat(Color(0.16, 0.2, 0.2), 0.15, 0.2), 0.23, 0.01, _at(spot.x, 0.302, spot.z), true)
	GrimeKit.model(root, "wicker_basket_01", Vector3(8.9, Y, 38.2), 30.0, 1.0, false)
	GrimeKit.model(root, "wooden_stool_01", Vector3(8.9, Y, 39.0), 0.0, 1.0, false)
	for k in 4:
		pool(batch, Vector3(7.5 + 0.8 * (k % 2), 0.0, 34.0 + k * 2.6), 0.5 + 0.12 * (k % 3))
		w._hook("atmo_drip", Vector3(7.4 + 0.9 * (k % 2), Y + 2.4, 33.6 + k * 2.6))
	words(w, i, "TAKE WHAT'S YOURS", Vector3(6.57, 1.5, 34.3), 90.0, 0.2, Color(0.78, 0.74, 0.6), UnclaimedKit.BRUSH)
	words(w, i, "I KNOW EVERY SOCK. MAGS", Vector3(9.23, 1.42, 41.2), -90.0, 0.13, Color(0.78, 0.74, 0.6), UnclaimedKit.BRUSH)


# --- The Shelves ----------------------------------------------------------------------

const BLANKETS: Array[Color] = [Color(0.26, 0.24, 0.2), Color(0.3, 0.13, 0.1), Color(0.16, 0.22, 0.24), Color(0.3, 0.26, 0.15), Color(0.2, 0.18, 0.24)]
const SHELF_NAMES: Array[String] = ["OYA", "the twins", "NOT FREE", "Pim", "mind the step", "G. + R.", "(he snores)", "TAKEN", "Auntie", "Dell"]


static func _shelves(w: FirstFloorBackways, i: int) -> void:
	var batch := w._batches[i]
	var root := w._roots[i]
	var board := Scenery.wood(Color(0.4, 0.3, 0.2))
	var k := 0
	for cut: Array in FirstFloorBackways.ALCOVES:
		if cut[0] != "Shelves":
			continue
		var r: Rect2 = cut[1]
		var south := r.position.y > 45.0
		var x := r.get_center().x
		# Out to the wall's face in front, and back to the one behind.
		var front := r.position.y if south else r.end.y
		var back := r.end.y - 0.15 if south else r.position.y + 0.15
		var mid := (front + back) / 2.0
		var turn := 180.0 if south else 0.0
		for deck: float in [0.42, 1.68]:
			batch.box(board, Vector3(1.7, 0.06, absf(front - back)), _at(x, deck, mid), false)
			batch.box(w._dark, Vector3(1.7, 0.1, 0.05), _at(x, deck, front), false)
			var n := k * 2 + int(deck > 1.0)
			var tint := BLANKETS[n % BLANKETS.size()]
			if n % 5 != 3:
				var head := 1.0 if n % 2 == 0 else -1.0
				PlantKit.sleeper(batch, Transform3D(Basis(Vector3.UP, head * PI / 2.0).scaled(Vector3(0.84, 1.0, 0.86)), Vector3(x, Y + deck + 0.03, mid)), tint)
			else:
				# Out. They've left it how they want to find it.
				batch.bevel_box(FurnitureKit.cloth(tint), Vector3(0.5, 0.14, 0.4), _at(x - 0.5, deck + 0.1, mid, 8.0), 0.04, false)
			if n % 4 == 1:
				# Half a curtain, for the half they've still got to themselves.
				var z := front + (-0.06 if south else 0.06)
				FurnitureKit.curtain(root, Vector3(x - 0.8, Y + deck + 1.14, z), Vector3(x + 0.1, Y + deck + 1.14, z), 1.02, tint.lightened(0.1))
		batch.add_solid(Vector3(1.7, HIGH, absf(front - back)), _at(x, HIGH / 2.0, mid))
		for y: float in [0.85, 1.2]:
			batch.box(FurnitureKit.black_iron(), Vector3(0.26, 0.03, 0.05), _at(x + 1.02, y, front + (-0.17 if south else 0.17)), false)
		words(w, i, SHELF_NAMES[k], Vector3(x - 1.45 if k % 2 == 0 else x + 1.45, 1.52, (47.4 - 0.16) if south else (43.4 + 0.16)), turn, 0.15, Color(0.8, 0.74, 0.6), UnclaimedKit.BRUSH)
		var boots := Vector3(x + 0.5, 0.0, front + (-0.35 if south else 0.35))
		PlantFittings.boots(batch, _at(boots.x, 0.0, boots.z, 160.0 * (k % 3)))
		UnclaimedKit.candle(batch, Vector3(x - 0.7, Y + 0.45, front + (0.1 if south else -0.1)), 0.09, k % 3 == 0)
		k += 1
	# The ones who didn't get a shelf.
	for spot: Array in [[8.3, 44.0, 90.0], [25.3, 46.7, 90.0]]:
		batch.box(MegablockKit.flat(Color(0.4, 0.3, 0.19), 1.0), Vector3(0.9, 0.03, 2.0), _at(spot[0], 0.03, spot[1], spot[2]), false)
		PlantKit.sleeper(batch, _at(spot[0], 0.03, spot[1], spot[2]), BLANKETS[int(spot[0]) % 5])
		batch.add_solid(Vector3(2.0, 0.5, 0.7), _at(spot[0], 0.25, spot[1]))
	GrimeKit.burn_barrel(root, Vector3(18.9, Y, 45.2))
	for spot: Array in [[17.9, 45.9, "wooden_crate_01", 20.0], [19.7, 44.5, "folding_wooden_stool", 60.0], [12.3, 44.1, "vintage_suitcase", 75.0]]:
		GrimeKit.model(root, spot[2], Vector3(spot[0], Y, spot[1]), spot[3], 1.0, false)
	batch.rod(w._rust, 0.09, Vector3(6.6, Y + 2.98, 45.9), Vector3(27.2, Y + 2.98, 45.9))
	batch.rod(w._steel, 0.05, Vector3(6.6, Y + 2.98, 44.6), Vector3(27.2, Y + 2.98, 44.6))
	for x in range(8, 27, 4):
		for z: float in [44.6, 45.9]:
			batch.box(w._dark, Vector3(0.05, 0.26, 0.08), _at(x, 3.07, z), false)
	words(w, i, "QUIET.  PEOPLE LIVE HERE", Vector3(6.57, 1.9, 45.4), 90.0, 0.24, Color(0.85, 0.78, 0.6))
	MegablockKit.decal(root, "scorch", Vector3(18.9, Y + 0.03, 45.2), Vector3(1.6, 0.0, 1.6))
	w._hook("atmo_dust", Vector3(17.0, Y + 1.6, 45.4), {"extents": Vector3(2.0, 1.5, 10.0), "strength": 0.9})
	PlantKit.loop(root, "sleepers_loop", Vector3(16.0, Y + 1.0, 46.5), -11.0, 3.0, 16.0).play()


# --- The Bilge, and the Sump it all runs to -----------------------------------------------

static func _water(w: FirstFloorBackways, i: int) -> void:
	var r: Rect2 = FirstFloorBackways.AREAS[i][2]
	var material := SewerKit.water_material(Vector2(0.05, 0.02), 0.12)
	material.set_shader_parameter("murk", Color(0.03, 0.07, 0.05))
	material.set_shader_parameter("scum", Color(0.2, 0.3, 0.16))
	var water := SewerKit.water(w._roots[i], r.position, r.end, material)
	water.position.y = Y + WATER
	_face_walls(w, i, MegablockKit.flat(Color(0.05, 0.09, 0.05), 0.35), 0.0, 0.16, 0.035)
	SewerKit.mist(w._roots[i], Vector3(r.get_center().x, Y + 0.3, r.get_center().y), Vector3(r.size.x / 2.0, 0.2, r.size.y / 2.0), 10, 0.04)


## Boards laid end to end from one place to another, three wide and none straight.
static func _boards(w: FirstFloorBackways, i: int, from: Vector2, to: Vector2, rng: RandomNumberGenerator) -> void:
	var way := to - from
	var long := way.length()
	var turn := rad_to_deg(atan2(way.x, way.y))
	var side := Vector2(way.y, -way.x).normalized()
	var d := 0.0
	while d < long - 0.2:
		var piece := minf(rng.randf_range(1.7, 2.4), long - d)
		for k in 3:
			if rng.randf() < 0.07:
				continue
			var mid := from + way.normalized() * (d + piece / 2.0) + side * (k - 1) * 0.36
			w._batches[i].box(Scenery.wood(Color(0.36, 0.29, 0.2).darkened(0.15 * ((k + int(d)) % 3))), Vector3(0.3, 0.05, piece + 0.1), _at(mid.x, BOARDS - 0.025 + 0.002 * k, mid.y, turn + rng.randf_range(-2.0, 2.0)), false)
		for s: float in [-1.0, 1.0]:
			var foot := from + way.normalized() * (d + 0.15) + side * s * 0.45
			w._batches[i].box(MegablockKit.flat(Color(0.3, 0.29, 0.27), 1.0), Vector3(0.2, 0.05, 0.11), _at(foot.x, 0.03, foot.y, turn + 90.0), false)
		d += piece


static func _bilge(w: FirstFloorBackways, i: int) -> void:
	var batch := w._batches[i]
	var root := w._roots[i]
	var rng := RandomNumberGenerator.new()
	rng.seed = 60 + i
	_water(w, i)
	if FirstFloorBackways.AREAS[i][0] == "Bilge":
		_boards(w, i, Vector2(33.0, 33.4), Vector2(45.6, 33.4), rng)
		batch.rod(w._rust, 0.2, Vector3(33.6, Y + 2.85, 31.85), Vector3(45.3, Y + 2.85, 31.85), true)
		for x in range(35, 45, 3):
			batch.box(w._dark, Vector3(0.1, 0.34, 0.5), _at(x, 3.03, 31.8), false)
		for spot: Array in [[36.2, 35.24, 180.0, "water_slime", 1.9], [40.0, 31.56, 0.0, "water_slime", 1.7], [38.6, 35.24, 180.0, "water_mould", 1.5]]:
			MegablockKit.wall_decal(root, spot[3], Vector3(spot[0], Y + 1.1, spot[1]), Vector2(spot[4], 1.9), spot[2])
		words(w, i, "IT'S ONLY WATER", Vector3(35.0, 1.75, 31.57), 0.0, 0.24, Color(0.6, 0.72, 0.5), UnclaimedKit.BRUSH)
		words(w, i, "IT ISN'T", Vector3(37.3, 1.5, 31.57), 0.0, 0.2, Color(0.7, 0.3, 0.2), UnclaimedKit.BRUSH)
		GrimeKit.model(root, "wooden_crate_01", Vector3(34.3, Y - 0.06, 34.7), 25.0)
		w._hook("atmo_drip", Vector3(39.0, Y + HIGH - 0.1, 34.2))
		w._hook("atmo_drip", Vector3(35.4, Y + HIGH - 0.1, 32.4))
		return
	_boards(w, i, Vector2(43.4, 32.2), Vector2(43.4, 8.0), rng)
	lagged(batch, WARM_PIPE)
	for z in range(11, 36, 3):
		batch.box(w._dark, Vector3(0.3, 0.04, 0.06), _at(41.7, 2.47, z), false)
	batch.rod(w._rust, 0.16, Vector3(45.0, Y + 2.8, 7.6), Vector3(45.0, Y + 2.8, 31.3), true)
	batch.rod(w._steel, 0.07, Vector3(45.13, Y + 2.45, 7.6), Vector3(45.13, Y + 2.45, 31.3), true)
	for z in range(9, 31, 4):
		batch.box(w._dark, Vector3(0.45, 0.05, 0.08), _at(45.05, 2.99, z), false)
		batch.box(w._dark, Vector3(0.03, 0.8, 0.12), _at(45.235, 2.7, z), false)
	for spot: Array in [[12.6, -90.0, "water_slime"], [17.6, 90.0, "water_slime"], [25.0, 90.0, "leak"], [27.6, -90.0, "water_mould"]]:
		MegablockKit.wall_decal(root, spot[2], Vector3(45.24 if spot[1] < 0.0 else 41.56, Y + 1.15, spot[0]), Vector2(1.8, 2.0), spot[1])
	for z: float in [11.0, 19.6, 25.6, 29.0]:
		w._hook("atmo_drip", Vector3(42.3 + fmod(z, 1.7), Y + HIGH - 0.1, z))
	words(w, i, "STILL  >", Vector3(41.57, 1.7, 23.4), 90.0, 0.26, Color(0.5, 0.85, 0.6))
	batch.rod(w._steel, 0.05, Vector3(44.9, Y + 0.02, 15.0), Vector3(44.9, Y + HIGH, 15.0))


static func _sump(w: FirstFloorBackways, i: int) -> void:
	var batch := w._batches[i]
	var root := w._roots[i]
	var rng := RandomNumberGenerator.new()
	rng.seed = 90
	_water(w, i)
	# A forest of posts, with a mark for how high it's been.
	for px in 3:
		for pz in 3:
			var x := 48.4 + px * 3.0
			var z := 31.4 + pz * 3.0 + (0.0 if pz == 0 else 0.55)
			batch.bevel_box(finish_of("Sump"), Vector3(0.7, HIGH, 0.7), _at(x, HIGH / 2.0, z), 0.05)
			batch.box(MegablockKit.flat(Color(0.04, 0.08, 0.05), 0.3), Vector3(0.73, 0.34, 0.73), _at(x, 0.17, z), false)
			for k in 4:
				batch.box(MegablockKit.flat(Color(0.7, 0.62, 0.3) if k % 2 == 0 else Color(0.1, 0.1, 0.1), 0.9), Vector3(0.1, 0.2, 0.74), _at(x - 0.2, 0.6 + k * 0.2, z), false)
	_boards(w, i, Vector2(45.2, 33.4), Vector2(56.6, 33.4), rng)
	_boards(w, i, Vector2(53.0, 33.4), Vector2(53.0, 38.6), rng)
	_boards(w, i, Vector2(50.0, 33.4), Vector2(50.0, 29.2), rng)
	PlantKit.pump(batch, _at(55.6, 0.0, 30.2, -90.0))
	PlantKit.pump(batch, _at(55.6, 0.0, 37.9, -90.0))
	batch.rod(w._rust, 0.28, Vector3(45.6, Y + 2.8, 29.0), Vector3(57.2, Y + 2.8, 29.0), true)
	batch.rod(w._rust, 0.28, Vector3(46.2, Y, 39.5), Vector3(46.2, Y + HIGH, 39.5))
	for x in range(47, 57, 3):
		batch.box(w._dark, Vector3(0.12, 0.2, 0.7), _at(x, 3.1, 29.0), false)
	# A door, on its way to somebody else's house.
	batch.box(Scenery.wood(Color(0.3, 0.2, 0.15)), Vector3(0.85, 0.06, 2.0), _at(47.2, 0.06, 36.4, 37.0), false)
	GrimeKit.model(root, "plastic_jerrycan", Vector3(54.6, Y - 0.05, 34.6), 80.0, 1.0, false)
	GrimeKit.model(root, "plastic_monobloc_chair_01", Vector3(53.1, Y + 0.05, 38.9), 180.0, 1.0, false)
	for spot: Array in [[48.0, 28.56, 0.0, "water_mould"], [52.5, 28.56, 0.0, "water_slime"], [50.5, 40.24, 180.0, "water_slime"], [57.24, 34.0, -90.0, "water_mould"]]:
		MegablockKit.wall_decal(root, spot[3], Vector3(spot[0], Y + 1.3, spot[1]), Vector2(2.0, 2.2), spot[2])
	words(w, i, "SUMP 1", Vector3(57.23, 2.35, 33.4), -90.0, 0.55, Color(0.7, 0.66, 0.45))
	words(w, i, "IF IT'S OVER YOUR BOOTS, RING SOMEBODY", Vector3(57.23, 1.95, 33.4), -90.0, 0.13, Color(0.7, 0.66, 0.45))
	for k in 4:
		w._hook("atmo_drip", Vector3(47.0 + k * 2.7, Y + HIGH - 0.1, 30.0 + (k * 5) % 9))
	w._hook("atmo_hum", Vector3(55.6, Y + 1.0, 34.0), {"strength": 0.5})


# --- The Drip ---------------------------------------------------------------------------

static func _drip(w: FirstFloorBackways, i: int) -> void:
	var well := DripWell.new()
	well.name = "DripWell"
	w._roots[i].add_child(well)
	var batch := w._batches[i]
	var root := w._roots[i]
	# What it's called after. Whatever's coming down the well, they catch it.
	var c := DripWell.MIDDLE
	batch.cylinder(PlantFittings.zinc(), 0.62, 0.8, _at(c.x, 0.4, c.y), false, true, 24)
	batch.cylinder(MegablockKit.flat(Color(0.05, 0.09, 0.09), 0.08, 0.2), 0.59, 0.01, _at(c.x, 0.7, c.y), true, false, 24)
	for y: float in [0.06, 0.42, 0.78]:
		batch.cylinder(FurnitureKit.black_iron(), 0.645, 0.05, _at(c.x, y, c.y), false, false, 24)
	var tin := w._rust
	for k in 4:
		var a := k * PI / 2.0 + PI / 4.0
		var out := Vector3(cos(a), 0.0, sin(a))
		var foot := Vector3(c.x, Y, c.y) + out * 1.15
		batch.rod(FurnitureKit.black_iron(), 0.03, foot, foot + Vector3.UP * 2.5)
		batch.add_solid(Vector3(0.1, 2.5, 0.1), Transform3D(Basis.IDENTITY, foot + Vector3.UP * 1.25))
		var turn := Basis(Vector3.UP, k * PI / 2.0)
		batch.triangle(tin, Vector3(-0.85, 2.5, 0.85), Vector3(0.85, 2.5, 0.85), Vector3(0.0, 1.55, 0.0), Transform3D(turn, Vector3(c.x, Y, c.y)))
		batch.triangle(tin, Vector3(0.85, 2.5, 0.85), Vector3(-0.85, 2.5, 0.85), Vector3(0.0, 1.55, 0.0), Transform3D(turn, Vector3(c.x, Y, c.y)))
	for k in 5:
		GrimeKit.model(root, "plastic_jerrycan", Vector3(c.x + 1.0 + k * 0.42, Y, c.y + 0.9 + 0.1 * (k % 2)), 90.0 + k * 13.0, 1.0, false)
	# The gutters it gets away by.
	for spot: Array in [[Vector3(10.6, 0.02, 0.35), Vector3(27.4, 0.03, 38.2)], [Vector3(0.35, 0.02, 9.6), Vector3(22.6, 0.03, 33.0)]]:
		batch.box(grating(), spot[0], Transform3D(Basis.IDENTITY, (spot[1] as Vector3) + Vector3.UP * Y), false)
	for spot: Array in [[25.2, 31.6, 1.5], [30.0, 35.4, 1.2], [24.4, 36.4, 0.9], [29.8, 29.8, 1.1], [26.3, 32.5, 0.8]]:
		pool(batch, Vector3(spot[0], 0.0, spot[1]), spot[2])
	words(w, i, "THE DRIP", Vector3(25.0, 2.55, 27.57), 0.0, 0.62, Color(0.6, 0.86, 0.9), UnclaimedKit.BRUSH)
	words(w, i, "<  LIFTS      BILGE  >", Vector3(25.0, 2.08, 27.57), 0.0, 0.2, Color(0.9, 0.82, 0.5))
	words(w, i, "SHELVES  >", Vector3(22.5, 2.3, 39.23), 180.0, 0.26, Color(0.9, 0.82, 0.5))
	MegablockKit.wall_decal(root, "graffiti_2", Vector3(30.0, Y + 1.3, 39.22), Vector2(2.6, 1.5), 180.0)
	MegablockKit.wall_decal(root, "graffiti_1", Vector3(33.22, Y + 1.4, 37.6), Vector2(2.2, 1.3), -90.0)
	for k in 4:
		w._hook("atmo_drip", Vector3(c.x + [0.0, -3.1, 2.8, 1.2][k], Y + 6.5, c.y + [0.0, 2.2, -2.7, 4.0][k]))
	w._hook("atmo_crowd", Vector3(c.x, Y + 9.0, c.y), {"strength": 0.3})
	w._hook("atmo_dust", Vector3(c.x, Y + 2.4, c.y), {"extents": Vector3(5.5, 2.4, 5.5), "strength": 0.6})


# --- The sweat room -------------------------------------------------------------------------

## Off the Kings' den: two tiers of bench, a coil of somebody else's pipe, and a
## bucket to throw over it.
static func sweat_room(w: FirstFloorBackways, i: int) -> void:
	var batch := w._batches[i]
	var root := w._roots[i]
	_face_walls(w, i, BoozerKit.tiles(Color(0.42, 0.18, 0.13), 0.15), 0.0, 2.3, 0.04)
	var board := Scenery.wood(Color(0.5, 0.34, 0.22))
	# Along the back and the far side, a step and a seat.
	for tier: Array in [[0.45, 0.6], [0.9, 0.0]]:
		var y: float = tier[0]
		var off: float = tier[1]
		batch.box(board, Vector3(5.6, 0.07, 0.58), _at(42.4, y, 48.92 - off), false)
		batch.box(w._dark, Vector3(5.6, y, 0.06), _at(42.4, y / 2.0, 48.66 - off), false)
		batch.add_solid(Vector3(5.6, y, 0.6), _at(42.4, y / 2.0, 48.92 - off))
	# The coil, on a hearth of broken kerb.
	var c := Vector3(42.6, 0.0, 45.6)
	batch.bevel_box(FurnitureKit.cast_concrete(), Vector3(1.5, 0.3, 1.5), _at(c.x, 0.15, c.z), 0.04)
	var copper := MegablockKit.metal_panel(Color(0.62, 0.34, 0.18))
	for k in 6:
		FoundryKit.hoop(batch, copper, 0.46, 0.045, _at(c.x, 0.42 + k * 0.13, c.z), 22)
	for k in 9:
		var a := k * TAU / 9.0
		batch.bevel_box(MegablockKit.flat(Color(0.2, 0.18, 0.17), 1.0), Vector3(0.24, 0.17, 0.2), Transform3D(Basis.from_euler(Vector3(k, k * 2.0, 0.3)), Vector3(c.x + cos(a) * 0.2, Y + 0.42 + 0.09 * (k % 4), c.z + sin(a) * 0.2)), 0.04, false)
	batch.box(MegablockKit.glow(Color(1.0, 0.3, 0.08), 2.0), Vector3(0.34, 0.02, 0.34), _at(c.x, 0.32, c.z), false)
	lagged(batch, [Vector3(41.85, 2.62, 43.5), Vector3(41.85, 2.62, 45.6), Vector3(42.6, 2.62, 45.6), Vector3(42.6, 1.15, 45.6)] as Array[Vector3], 0.11)
	batch.add_solid(Vector3(1.1, 1.3, 1.1), _at(c.x, 0.65, c.z))
	GrimeKit.model(root, "wooden_bucket_02", Vector3(43.9, Y, 45.0), 0.0, 1.0, false)
	for k in 4:
		batch.box(FurnitureKit.cloth(Color(0.6, 0.56, 0.48).darkened(0.1 * k)), Vector3(0.42, 0.7, 0.03), _at(45.22, 1.5 - 0.06 * (k % 2), 44.3 + k * 0.55, 90.0), false)
		batch.box(FurnitureKit.black_iron(), Vector3(0.1, 0.03, 0.03), _at(45.2, 1.87 - 0.06 * (k % 2), 44.3 + k * 0.55), false)
	words(w, i, "NO WEAPONS\nNO CRYING", Vector3(40.9, 1.95, 43.6), 0.0, 0.2, Color(0.9, 0.7, 0.3), UnclaimedKit.BRUSH)
	pool(batch, Vector3(41.6, 0.0, 47.0), 0.9)
	w._lamp(i, Vector3(42.4, Y + HIGH - 0.1, 46.8), Color(1.0, 0.3, 0.14), 1.5, 6.5, PracticalLight.Kind.STEADY)


# --- Behind the shrine's wall -------------------------------------------------------------------

## Two metres between one wall and the next, where somebody's been living.
static func behind_the_shrine(w: FirstFloorBackways, i: int) -> void:
	var batch := w._batches[i]
	var root := w._roots[i]
	batch.bevel_box(FurnitureKit.vinyl(Color(0.3, 0.27, 0.22)), Vector3(1.9, 0.12, 0.8), _at(22.8, 0.07, 26.9), 0.04, false)
	batch.box(FurnitureKit.cloth(Color(0.25, 0.25, 0.22)), Vector3(1.2, 0.05, 0.75), _at(23.1, 0.16, 26.9, 4.0), false)
	batch.rod(w._rust, 0.1, Vector3(21.6, Y + 1.1, 25.75), Vector3(26.2, Y + 1.1, 25.75), true)
	for k in 9:
		# As many lines as he's been in here days.
		batch.box(MegablockKit.flat(Color(0.75, 0.72, 0.62), 1.0), Vector3(0.02, 0.2, 0.004), _at(24.2 + k * 0.07, 1.5, 27.243, 0.0), false)
	GrimeKit.model(root, "russian_food_cans_01", Vector3(24.4, Y, 27.0), 40.0, 1.0, false)
	UnclaimedKit.candle(batch, Vector3(24.0, Y, 26.6), 0.1)
	UnclaimedKit.candle(batch, Vector3(21.9, Y, 26.1), 0.06)
	# The way he came up: an old air raise, with the grating pushed off it.
	batch.box(PlantFittings.dark(), Vector3(0.9, 0.012, 0.9), _at(27.6, 0.03, 26.7), false)
	batch.box(grating(), Vector3(0.95, 0.03, 0.95), _at(27.5, 0.06, 26.15, 20.0), false)
	var light := OmniLight3D.new()
	light.name = "Candle"
	light.light_color = Color(1.0, 0.6, 0.28)
	light.light_energy = 0.8
	light.omni_range = 3.6
	light.position = Vector3(24.0, Y + 0.6, 26.5)
	root.add_child(PracticalLight.make(light, PracticalLight.Kind.FIRE))
