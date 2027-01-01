class_name OpeningFleet
extends RefCounted
## House Takahashi's ships over Ichiro Prime, in the opening film
## (OpeningOrbit): a flagship that's a palace with a hull under it, and the
## frigates that stand either side of her. They're armoured as the House's own
## guard once was, in lacquered scales laced with crimson, with a crest at the
## prow and the twelve-petalled sun on either flank. Noses are -Z.
##
## The plating itself is hull.gdshader's.

const FLAGSHIP_LONG := 104.0
const FRIGATE_LONG := 46.0

## Down a hull: [z, half the beam, top, bottom].
const FLAGSHIP: Array = [[-58.0, 0.3, 0.5, 0.6], [-50.0, 1.7, 1.3, 1.6], [-38.0, 4.6, 2.3, 3.2], [-22.0, 8.2, 3.4, 5.2], [-4.0, 11.2, 4.4, 7.0], [14.0, 12.8, 5.0, 8.2], [30.0, 12.4, 5.2, 8.0], [40.0, 10.4, 4.7, 6.8], [46.0, 8.4, 3.8, 5.4]]
const FRIGATE: Array = [[-27.0, 0.15, 0.3, 0.35], [-21.0, 1.1, 0.8, 1.0], [-13.0, 2.4, 1.25, 1.8], [-3.0, 3.6, 1.7, 2.5], [7.0, 4.2, 1.9, 2.8], [14.0, 3.9, 1.8, 2.5], [19.0, 3.0, 1.5, 2.0]]

static var _skins := {}


static func _hull(tint: Color, plate: float, windows: float, deck := 0.62, shine := 0.35) -> ShaderMaterial:
	var key := [tint, plate, windows, deck, shine]
	if not _skins.has(key):
		var skin := ShaderMaterial.new()
		skin.shader = load("res://scripts/story/opening/hull.gdshader")
		skin.set_shader_parameter("tint", tint)
		skin.set_shader_parameter("plate", plate)
		skin.set_shader_parameter("windows", windows)
		skin.set_shader_parameter("deck", deck)
		skin.set_shader_parameter("shine", shine)
		_skins[key] = skin
	return _skins[key]


static func _ink(plate := 3.4, windows := 0.22) -> ShaderMaterial:
	return _hull(Color(0.20, 0.205, 0.27), plate, windows)


static func _bone(plate := 2.6, windows := 0.3) -> ShaderMaterial:
	return _hull(Color(0.40, 0.355, 0.32), plate, windows)


static func _dark() -> ShaderMaterial:
	return _hull(Color(0.10, 0.10, 0.115), 1.5, 0.12)


static func _lacquer() -> ShaderMaterial:
	return _hull(Color(0.44, 0.022, 0.03), 2.2, 0.0, 0.62, 0.9)


static func _gold() -> StandardMaterial3D:
	if not _skins.has("gold"):
		var gold := MegablockKit.flat(Color(0.90, 0.50, 0.15), 0.3, 0.55).duplicate() as StandardMaterial3D
		# There's nothing out here for it to reflect.
		gold.emission_enabled = true
		gold.emission = Color(0.55, 0.27, 0.06)
		gold.emission_energy_multiplier = 0.2
		_skins["gold"] = gold
	return _skins["gold"]


## Lets go of the materials, once the film's done with them.
static func forget() -> void:
	_skins.clear()


# --- The two of them ---------------------------------------------------------------

static func flagship(parent: Node3D) -> Node3D:
	var ship := Node3D.new()
	ship.name = "Flagship"
	parent.add_child(ship)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1867
	var batch := MeshBatch.new()
	var warm := MegablockKit.glow(Color(1.0, 0.66, 0.32), 5.0)
	_loft(batch, _ink(), FLAGSHIP)
	_waist(batch, FLAGSHIP, -44.0, 44.0, 0.55, warm, rng)
	# Decks, stepping in and up, each with a bone-white wall to it.
	_terrace(batch, _bone(), FLAGSHIP, -30.0, 41.0, 0.78, 3.2, 2.7)
	_terrace(batch, _ink(2.4, 0.5), FLAGSHIP, -20.0, 39.0, 0.62, 5.2, 2.6)
	_terrace(batch, _bone(2.2, 0.5), FLAGSHIP, -11.0, 37.0, 0.46, 7.2, 2.3)
	_terrace(batch, _dark(), FLAGSHIP, -34.0, 41.0, 0.66, 0.84, -2.6)
	_terrace(batch, _ink(2.4, 0.4), FLAGSHIP, -18.0, 36.0, 0.44, 1.10, -2.6)
	_scales(batch, FLAGSHIP, -40.0, 35.0, 3.9, 3.3)
	for s: float in [-1.0, 1.0]:
		for z: float in [-9.0, 0.5]:
			_bay(batch, FLAGSHIP, s, z, Vector2(5.4, 2.0), warm)
		_sun(batch, Transform3D(Basis(Vector3.UP, s * PI / 2.0), Vector3(s * 14.9, 0.4, 20.0)), 7.2)
		for z: float in [15.5, 24.5]:
			batch.rod(_dark(), 0.55, Vector3(s * 10.0, 3.4, z), Vector3(s * 14.6, 2.4, z))
			batch.rod(_dark(), 0.55, Vector3(s * 10.0, -3.6, z), Vector3(s * 14.6, -2.0, z))
		for k in 7:
			var z := -31.0 + k * 5.0
			_turret(batch, Vector3(s * _at(FLAGSHIP, z).x * 0.72, _at(FLAGSHIP, z).y * 0.84, z), 1.0, s * -0.28)
		for k in 5:
			var z := -20.0 + k * 9.0
			_turret(batch, Vector3(s * _at(FLAGSHIP, z).x * 0.66, -_at(FLAGSHIP, z).z * 0.86, z), 0.9, s * -0.2, -1.0)
	# The palace on top of it: three keeps, and everybody who serves them.
	_keep(batch, Vector3(0.0, 9.4, 15.0), 11.5, 7, warm)
	_keep(batch, Vector3(0.0, 9.2, -1.5), 6.6, 5, warm)
	_keep(batch, Vector3(0.0, 9.2, 30.5), 7.4, 5, warm)
	for s: float in [-1.0, 1.0]:
		_keep(batch, Vector3(s * 6.6, 7.6, 7.0), 3.0, 4, warm)
		_keep(batch, Vector3(s * 6.8, 7.6, 23.0), 3.2, 4, warm)
	_torii(batch, Vector3(0.0, 4.2, -21.0), 7.4, 7.6)
	_torii(batch, Vector3(0.0, 3.3, -28.5), 5.6, 5.8)
	_crest(batch, Vector3(0.0, 2.4, -38.5), 11.0)
	_fan(batch, Vector3(0.0, 5.0, 41.0), 19.0)
	# Hung under her, with their own lights on.
	for spot: Array in [[Vector3(0.0, -9.5, 12.0), 3.4, 17.0], [Vector3(0.0, -9.0, 26.0), 2.5, 11.0], [Vector3(0.0, -8.6, -2.0), 2.3, 10.0], [Vector3(-4.6, -8.0, 19.0), 1.5, 7.5], [Vector3(4.6, -8.0, 19.0), 1.5, 7.5]]:
		_drop(batch, spot[0], spot[1], spot[2])
	# A gold keel line, up over the nose.
	for k in FLAGSHIP.size() - 1:
		var a: Array = FLAGSHIP[k]
		var b: Array = FLAGSHIP[k + 1]
		if k < 4:
			batch.rod(_gold(), 0.16, Vector3(0.0, a[2] + 0.05, a[0]), Vector3(0.0, b[2] + 0.05, b[0]), true)
			batch.rod(_gold(), 0.16, Vector3(0.0, -a[3] - 0.05, a[0]), Vector3(0.0, -b[3] - 0.05, b[0]), true)
	# The drives, turning over.
	batch.bevel_box(_dark(), Vector3(14.5, 7.4, 3.0), _put(0.0, -0.8, 46.4), 0.7, false)
	for spot: Array in [[Vector2(0.0, -0.8), 2.5], [Vector2(-4.6, -0.8), 1.9], [Vector2(4.6, -0.8), 1.9], [Vector2(-2.5, 2.1), 1.0], [Vector2(2.5, 2.1), 1.0], [Vector2(-2.5, -3.7), 1.0], [Vector2(2.5, -3.7), 1.0]]:
		_drive(ship, batch, Vector3(spot[0].x, spot[0].y, 47.6), spot[1], 1.2)
	batch.build(ship, "Hull")
	_clutter(ship, FLAGSHIP, rng, 2600, 1.0)
	_town(ship, rng)
	_lights(ship, [[Vector3(13.4, 3.0, 36.0), Color(0.2, 1.0, 0.45)], [Vector3(-13.4, 3.0, 36.0), Color(1.0, 0.1, 0.05)], [Vector3(0.0, -27.4, 12.0), Color(1.0, 0.1, 0.05)], [Vector3(0.0, 0.0, -58.4), Color(1.0, 0.9, 0.75)]], 0.34)
	return ship


static func frigate(parent: Node3D) -> Node3D:
	var ship := Node3D.new()
	ship.name = "Frigate"
	parent.add_child(ship)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1603
	var batch := MeshBatch.new()
	var warm := MegablockKit.glow(Color(1.0, 0.66, 0.32), 5.0)
	_loft(batch, _ink(2.4, 0.3), FRIGATE)
	_waist(batch, FRIGATE, -19.0, 18.0, 0.34, warm, rng)
	_terrace(batch, _bone(1.9, 0.4), FRIGATE, -12.0, 16.5, 0.72, 1.3, 1.3)
	_terrace(batch, _ink(1.8, 0.5), FRIGATE, -6.0, 15.5, 0.5, 2.3, 1.2)
	_terrace(batch, _dark(), FRIGATE, -14.0, 15.0, 0.6, 0.84, -1.2)
	_scales(batch, FRIGATE, -17.5, 15.0, 2.0, 1.45)
	for s: float in [-1.0, 1.0]:
		_bay(batch, FRIGATE, s, -4.0, Vector2(2.4, 0.8), warm)
		_sun(batch, Transform3D(Basis(Vector3.UP, s * PI / 2.0), Vector3(s * 5.0, 0.1, 7.5)), 2.7)
		for k in 4:
			var z := -13.0 + k * 3.4
			_turret(batch, Vector3(s * _at(FRIGATE, z).x * 0.62, _at(FRIGATE, z).y * 0.9, z), 0.5, s * -0.2)
		# Fins, swept back.
		for n: float in [1.0, -1.0]:
			_fin(batch, Vector3(s * 2.3, n * 1.1, 13.0), s, n, 8.0 if n > 0.0 else 5.4)
	_keep(batch, Vector3(0.0, 3.4, 8.0), 3.9, 5, warm)
	_keep(batch, Vector3(0.0, 3.3, 1.2), 2.2, 3, warm)
	_torii(batch, Vector3(0.0, 1.5, -9.0), 2.7, 2.9)
	_crest(batch, Vector3(0.0, 0.9, -17.0), 5.2)
	_drop(batch, Vector3(0.0, -3.2, 6.0), 1.1, 5.4)
	_drop(batch, Vector3(0.0, -3.0, -1.0), 0.8, 3.6)
	batch.bevel_box(_dark(), Vector3(5.6, 3.0, 1.6), _put(0.0, -0.2, 19.2), 0.3, false)
	for spot: Array in [[Vector2(0.0, -0.2), 1.05], [Vector2(-1.85, -0.2), 0.8], [Vector2(1.85, -0.2), 0.8]]:
		_drive(ship, batch, Vector3(spot[0].x, spot[0].y, 19.9), spot[1], 1.7)
	batch.build(ship, "Hull")
	_clutter(ship, FRIGATE, rng, 1100, 0.5)
	_lights(ship, [[Vector3(4.5, 1.2, 15.0), Color(0.2, 1.0, 0.45)], [Vector3(-4.5, 1.2, 15.0), Color(1.0, 0.1, 0.05)], [Vector3(0.0, 0.0, -27.2), Color(1.0, 0.9, 0.75)]], 0.2)
	return ship


# --- Hulls -------------------------------------------------------------------------

## How big a hull is at `z`: (half the beam, top, bottom).
static func _at(line: Array, z: float) -> Vector3:
	for k in line.size() - 1:
		if z <= float(line[k + 1][0]) or k == line.size() - 2:
			var part := clampf((z - float(line[k][0])) / (float(line[k + 1][0]) - float(line[k][0])), 0.0, 1.0)
			return Vector3(line[k][1], line[k][2], line[k][3]).lerp(Vector3(line[k + 1][1], line[k + 1][2], line[k + 1][3]), part)
	return Vector3.ZERO


static func _rib(at: Vector3, z: float) -> PackedVector3Array:
	var right := PackedVector3Array([Vector3(at.x * 0.42, at.y, z), Vector3(at.x * 0.80, at.y * 0.80, z), Vector3(at.x * 0.97, at.y * 0.30, z), Vector3(at.x, 0.0, z), Vector3(at.x * 0.95, -at.z * 0.28, z), Vector3(at.x * 0.74, -at.z * 0.76, z), Vector3(at.x * 0.34, -at.z, z)])
	var all := right.duplicate()
	for k in range(right.size() - 1, -1, -1):
		all.append(right[k] * Vector3(-1.0, 1.0, 1.0))
	return all


## The hull itself: ribs down `line`, and flat plate between them.
static func _loft(batch: MeshBatch, skin: Material, line: Array) -> void:
	var before := PackedVector3Array()
	for station: Array in line:
		var rib := _rib(Vector3(station[1], station[2], station[3]), station[0])
		for k in before.size():
			var n := (k + 1) % before.size()
			_facet(batch, skin, before[k], rib[k], rib[n], before[n])
		before = rib
	for k in range(1, before.size() - 1):
		batch.triangle(skin, before[0], before[k + 1], before[k], Transform3D.IDENTITY)


static func _facet(batch: MeshBatch, skin: Material, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	# Whichever way round, its outside's away from the middle of the ship.
	var middle := (a + b + c + d) / 4.0
	var out := middle * Vector3(1.0, 1.0, 0.0)
	if (b - a).cross(c - a).dot(out) < 0.0 or ((b - a).cross(c - a).length() < 0.0001 and (c - a).cross(d - a).dot(out) < 0.0):
		batch.triangle(skin, a, c, b, Transform3D.IDENTITY)
		batch.triangle(skin, a, d, c, Transform3D.IDENTITY)
	else:
		batch.triangle(skin, a, b, c, Transform3D.IDENTITY)
		batch.triangle(skin, a, c, d, Transform3D.IDENTITY)


## The gap round her middle that everybody lives in: dark, and lit from inside.
static func _waist(batch: MeshBatch, line: Array, from: float, to: float, tall: float, warm: Material, rng: RandomNumberGenerator) -> void:
	var step := tall * 1.9
	for s: float in [-1.0, 1.0]:
		var z := from
		while z < to - step:
			var a := Vector3(s * (_at(line, z).x + tall * 0.12), 0.0, z)
			var b := Vector3(s * (_at(line, z + step).x + tall * 0.12), 0.0, z + step)
			var way := (b - a).normalized()
			var on := Transform3D(Basis(Vector3.UP.cross(-way).normalized(), Vector3.UP, -way), (a + b) / 2.0)
			batch.box(_dark(), Vector3(tall * 0.5, tall, a.distance_to(b) + 0.02), on, false)
			if rng.randf() < 0.8:
				batch.box(warm, Vector3(tall * 0.56, tall * rng.randf_range(0.14, 0.3), step * rng.randf_range(0.25, 0.8)), on * _put(0.0, rng.randf_range(-0.2, 0.2) * tall, 0.0), false)
			for n: float in [-1.0, 1.0]:
				batch.box(_gold(), Vector3(tall * 0.68, tall * 0.13, a.distance_to(b) + 0.03), on * _put(0.0, n * tall * 0.6, 0.0), false)
			z += step


## A deck set in from the one under it by `much`, standing on `foot`.
## Hung under her instead if `tall` is less than nothing, and then it's as far
## down as her keel is, and `foot` of that.
static func _terrace(batch: MeshBatch, skin: Material, line: Array, from: float, to: float, much: float, foot: float, tall: float) -> void:
	var low := PackedVector3Array()
	var spots: Array[float] = [from]
	for station: Array in line:
		if float(station[0]) > from + 2.0 and float(station[0]) < to - 2.0:
			spots.append(station[0])
	spots.append(to)
	var walls: Array[Vector2] = []
	for k in spots.size():
		# Cut to a point at the front of it.
		walls.append(Vector2(_at(line, spots[k]).x * much * (0.12 if k == 0 else 1.0), spots[k]))
	var lean := 0.88
	for s: float in [-1.0, 1.0]:
		for k in walls.size() - 1:
			var a := Vector3(s * walls[k].x, foot, walls[k].y)
			var b := Vector3(s * walls[k + 1].x, foot, walls[k + 1].y)
			if tall < 0.0:
				a.y = -_at(line, a.z).z * foot
				b.y = -_at(line, b.z).z * foot
			var up := Vector3(lean, 1.0, 1.0)
			_facet(batch, skin, a, b, b * up + Vector3(0.0, tall, 0.0), a * up + Vector3(0.0, tall, 0.0))
			batch.rod(_gold(), 0.045 * absf(tall), a * up + Vector3(0.0, tall, 0.0), b * up + Vector3(0.0, tall, 0.0), true)
			low.append(a * up + Vector3(0.0, tall, 0.0))
			if k == walls.size() - 2:
				low.append(b * up + Vector3(0.0, tall, 0.0))
	var half := low.size() / 2
	for k in half - 1:
		_facet(batch, skin, low[k], low[k + 1], low[half + k + 1], low[half + k])
	# Shut fore and aft.
	for end: Vector2 in [walls[0], walls[walls.size() - 1]]:
		var wide := end.x * 2.0
		var y := foot if tall > 0.0 else -_at(line, end.y).z * foot
		batch.box(skin, Vector3(wide * 0.94, absf(tall), 0.3), _put(0.0, y + tall / 2.0, end.y), false)


## The scales down her sides: lacquered, lapped, laced with crimson cord and
## edged in gold.
static func _scales(batch: MeshBatch, line: Array, from: float, to: float, step: float, tall: float) -> void:
	var lacquer := _lacquer()
	var ink := _hull(Color(0.15, 0.15, 0.20), step * 0.9, 0.0, 0.62, 0.85)
	for s: float in [-1.0, 1.0]:
		var count := int((to - from) / step)
		for k in count:
			var z := from + (k + 0.5) * step
			var size := _at(line, z)
			var wide := size.x
			var slope := atan2(_at(line, z + step * 0.5).x - _at(line, z - step * 0.5).x, step)
			for row in 4:
				# Two above the waist and two below.
				var n := 1.0 if row < 2 else -1.0
				var deep := size.y if n > 0.0 else size.z
				var h := minf(tall, deep * 0.52)
				var outer := row % 2 == 0
				var y := n * (h * 0.62 + tall * 0.12 if outer else h * 1.28 + tall * 0.08)
				var x := wide * (1.005 if outer else 0.90) + tall * 0.05
				if y * n + h * 0.3 > deep * 0.96:
					continue
				var turn := Basis(Vector3.UP, s * slope) * Basis(Vector3.BACK, s * n * (0.20 if outer else 0.62)) * Basis(Vector3.UP, s * 0.055)
				var at := Transform3D(turn, Vector3(s * x, y, z))
				var skin: Material = lacquer if (k + row) % 5 == 0 else ink
				batch.bevel_box(skin, Vector3(tall * 0.11, h, step * 1.06), at, tall * 0.03, false)
				batch.box(_gold(), Vector3(tall * 0.13, tall * 0.045, step * 1.04), at * _put(0.0, -n * h * 0.47, 0.0), false)
				for c in 3:
					batch.box(lacquer if skin == ink else _gold(), Vector3(tall * 0.135, h * 0.5, tall * 0.035), at * _put(0.0, n * h * 0.16, (c - 1) * step * 0.3), false)


## A way in, with the lights on and somebody's craft in it.
static func _bay(batch: MeshBatch, line: Array, s: float, z: float, size: Vector2, warm: Material) -> void:
	var x := _at(line, z).x
	var slope := atan2(_at(line, z + 1.0).x - _at(line, z - 1.0).x, 2.0)
	var at := Transform3D(Basis(Vector3.UP, s * slope), Vector3(s * (x + size.y * 0.16), -size.y * 0.95, z))
	batch.box(_dark(), Vector3(size.y * 0.3, size.y * 1.5, size.x * 1.14), at, false)
	batch.box(MegablockKit.glow(Color(1.0, 0.74, 0.44), 1.6), Vector3(size.y * 0.32, size.y * 0.9, size.x * 0.96), at, false)
	for k in 6:
		batch.box(_dark(), Vector3(size.y * 0.42, size.y, size.y * 0.07), at * _put(0.0, 0.0, (k - 2.5) * size.x / 6.0), false)
	batch.box(_dark(), Vector3(size.y * 0.38, size.y * 0.34, size.x * 0.8), at * _put(0.0, -size.y * 0.3, 0.0), false)
	batch.box(warm, Vector3(size.y * 0.5, size.y * 0.06, size.x), at * _put(0.0, size.y * 0.56, 0.0), false)
	batch.box(_gold(), Vector3(size.y * 0.5, size.y * 0.12, size.x * 1.2), at * _put(0.0, size.y * 0.74, 0.0), false)
	batch.box(_bone(), Vector3(size.y * 0.9, size.y * 0.12, size.x * 1.1), at * _put(s * size.y * 0.3, -size.y * 0.62, 0.0), false)


# --- What's the House's about them -------------------------------------------------

## The twelve-petalled sun, in gold on a crimson shield, facing +Z.
static func _sun(batch: MeshBatch, at: Transform3D, wide: float) -> void:
	var lie := Basis(Vector3.RIGHT, PI / 2.0)
	batch.lathe(_dark(), PackedVector2Array([Vector2(0.0, -wide * 0.11), Vector2(wide * 0.86, -wide * 0.11), Vector2(wide * 1.05, -wide * 0.04), Vector2(wide * 1.08, wide * 0.03)]), at * Transform3D(lie, Vector3.ZERO), 48)
	batch.lathe(_lacquer(), PackedVector2Array([Vector2(wide * 0.97, wide * 0.02), Vector2(wide * 0.6, wide * 0.045), Vector2(0.0, wide * 0.06)]), at * Transform3D(lie, Vector3.ZERO), 48)
	for ring: Array in [[1.03, 0.055], [0.90, 0.016]]:
		var profile := PackedVector2Array()
		for k in 9:
			profile.append(Vector2(wide * (ring[0] + ring[1] * cos(-PI / 2.0 + PI * 2.0 * k / 8.0)), wide * (0.045 + ring[1] * sin(-PI / 2.0 + PI * 2.0 * k / 8.0))))
		batch.lathe(_gold(), profile, at * Transform3D(lie, Vector3.ZERO), 60)
	# Each petal's a shallow ridge, round at the end.
	for k in 12:
		var turn := Transform3D(Basis(Vector3.BACK, TAU * k / 12.0), Vector3.ZERO)
		var rows: Array[PackedVector3Array] = []
		for i in 15:
			# Round at the end: closer together as it gets there.
			var tip := clampf((i - 5) / 9.0, 0.0, 1.0) * PI / 2.0
			var r := lerpf(0.25, 0.67, minf(i / 5.0, 1.0)) + 0.16 * sin(tip)
			var half := 0.235 * minf(r, 0.67) * cos(tip)
			var row := PackedVector3Array()
			for j in 9:
				var x := j / 4.0 - 1.0
				row.append(Vector3(-x * half * wide, r * wide, wide * (0.06 + 0.045 * (1.0 - x * x))))
			rows.append(row)
		batch.skin(_gold(), rows, at * turn)
	batch.lathe(_gold(), PackedVector2Array([Vector2(wide * 0.2, wide * 0.05), Vector2(wide * 0.18, wide * 0.11), Vector2(wide * 0.1, wide * 0.15), Vector2(0.0, wide * 0.16)]), at * Transform3D(lie, Vector3.ZERO), 24)
	# Lamps on arms, so it's never in the dark.
	for k in 8:
		var way := Vector3(cos(TAU * (k + 0.5) / 8.0), sin(TAU * (k + 0.5) / 8.0), 0.0) * wide
		batch.rod(_dark(), wide * 0.014, at * (way * 1.05), at * (way * 1.13 + Vector3(0.0, 0.0, wide * 0.16)))
		batch.box(MegablockKit.glow(Color(1.0, 0.8, 0.5), 6.0), Vector3.ONE * wide * 0.035, at * Transform3D(Basis.IDENTITY, way * 1.13 + Vector3(0.0, 0.0, wide * 0.16)), false)


## A tower keep: a roof to every floor, each turned up at its corners.
static func _keep(batch: MeshBatch, foot: Vector3, wide: float, floors: int, warm: Material) -> void:
	var wall := _hull(Color(0.62, 0.55, 0.48), wide * 0.3, 0.62, wide * 0.062, 0.2)
	batch.bevel_box(_ink(wide * 0.4, 0.3), Vector3(wide * 1.16, wide * 0.18, wide * 1.16), Transform3D(Basis.IDENTITY, foot), wide * 0.03, false)
	var y := foot.y + wide * 0.08
	var size := wide
	for k in floors:
		var tall := size * 0.34 + wide * 0.035
		batch.bevel_box(wall, Vector3(size * 0.74, tall, size * 0.74), _put(foot.x, y + tall / 2.0, foot.z), size * 0.02, false)
		for s: float in [-1.0, 1.0]:
			# Posts, and a lit gallery behind them.
			batch.box(warm, Vector3(size * 0.60, tall * 0.12, size * 0.752), _put(foot.x, y + tall * 0.3, foot.z), false)
			batch.box(warm, Vector3(size * 0.752, tall * 0.12, size * 0.60), _put(foot.x, y + tall * 0.3, foot.z), false)
			for n in 5:
				var along := (n - 2) * size * 0.172
				batch.box(_lacquer(), Vector3(size * 0.03, tall, size * 0.03), _put(foot.x + along, y + tall / 2.0, foot.z + s * size * 0.385), false)
				batch.box(_lacquer(), Vector3(size * 0.03, tall, size * 0.03), _put(foot.x + s * size * 0.385, y + tall / 2.0, foot.z + along), false)
		y += tall
		_roof(batch, Vector3(foot.x, y, foot.z), size * 0.66, size * (0.33 if k < floors - 1 else 0.04), size * (0.15 if k < floors - 1 else 0.42))
		y += size * (0.10 if k < floors - 1 else 0.38)
		size *= 0.82
	# Rings up a spire.
	batch.rod(_gold(), wide * 0.012, Vector3(foot.x, y, foot.z), Vector3(foot.x, y + wide * 0.55, foot.z), true)
	for k in 6:
		batch.cylinder(_gold(), wide * (0.042 - 0.005 * k), wide * 0.012, _put(foot.x, y + wide * (0.07 + 0.055 * k), foot.z), true, false, 12)


## One roof, from `out` at the eaves to `top` under the next floor.
static func _roof(batch: MeshBatch, at: Vector3, out: float, top: float, rise: float) -> void:
	var tiles := _hull(Color(0.105, 0.12, 0.155), out * 0.16, 0.0, 0.62, 0.8)
	for side in 4:
		var turn := Transform3D(Basis(Vector3.UP, side * PI / 2.0), at)
		var rows: Array[PackedVector3Array] = []
		var under: Array[PackedVector3Array] = []
		for i in 5:
			var part := i / 4.0
			var reach := lerpf(out, top, part)
			var row := PackedVector3Array()
			var low := PackedVector3Array()
			for j in 9:
				var x := j / 4.0 - 1.0
				# Hollow up the slope, and up at the corners.
				var y := rise * pow(part, 1.5) + out * 0.17 * pow(absf(x), 3.0) * pow(1.0 - part, 2.0)
				row.append(Vector3(x * reach, y, reach))
				low.append(Vector3(-x * reach, y - out * 0.035, reach))
			rows.append(row)
			under.append(low)
		batch.skin(tiles, [rows[4], rows[3], rows[2], rows[1], rows[0]] as Array[PackedVector3Array], turn)
		batch.skin(_lacquer(), [under[4], under[2], under[0]] as Array[PackedVector3Array], turn)
		for j in 8:
			batch.rod(_gold(), out * 0.022, turn * rows[0][j], turn * rows[0][j + 1], true)
		for i in 4:
			batch.rod(_gold(), out * 0.018, turn * rows[i][8], turn * rows[i + 1][8], true)
		batch.box(MegablockKit.glow(Color(1.0, 0.55, 0.22), 6.0), Vector3.ONE * out * 0.045, turn * Transform3D(Basis.IDENTITY, rows[0][8] - Vector3(0.0, out * 0.07, 0.0)), false)


## The gates over her foredeck.
static func _torii(batch: MeshBatch, foot: Vector3, wide: float, tall: float) -> void:
	var red := _hull(Color(0.62, 0.05, 0.03), wide * 0.3, 0.0, 0.62, 0.8)
	for s: float in [-1.0, 1.0]:
		batch.rod(red, wide * 0.045, foot + Vector3(s * wide * 0.40, 0.0, 0.0), foot + Vector3(s * wide * 0.35, tall, 0.0), true)
		batch.cylinder(_dark(), wide * 0.066, tall * 0.13, _put(foot.x + s * wide * 0.395, foot.y + tall * 0.06, foot.z), true, false, 12)
	batch.box(red, Vector3(wide * 0.92, tall * 0.07, wide * 0.05), _put(foot.x, foot.y + tall * 0.73, foot.z), false)
	batch.box(_gold(), Vector3(wide * 0.1, tall * 0.17, wide * 0.06), _put(foot.x, foot.y + tall * 0.84, foot.z), false)
	# The lintel, up at the ends.
	var last := Vector3.INF
	for k in 11:
		var x := (k / 5.0 - 1.0) * wide * 0.62
		var spot := foot + Vector3(x, tall * (0.96 + 0.09 * pow(k / 5.0 - 1.0, 2.0)), 0.0)
		if last != Vector3.INF:
			var on := Transform3D(Basis(Vector3.BACK, atan2(spot.y - last.y, spot.x - last.x)), (spot + last) / 2.0)
			var long := spot.distance_to(last) * 1.04
			batch.box(red, Vector3(long, tall * 0.07, wide * 0.075), on, false)
			batch.box(_dark(), Vector3(long, tall * 0.045, wide * 0.12), on * _put(0.0, tall * 0.055, 0.0), false)
			batch.box(_gold(), Vector3(long, tall * 0.012, wide * 0.125), on * _put(0.0, tall * 0.085, 0.0), false)
		last = spot


## The crest at the prow: two gold horns off a helmet, and the sun between them.
static func _crest(batch: MeshBatch, foot: Vector3, tall: float) -> void:
	for s: float in [-1.0, 1.0]:
		var rows: Array[PackedVector3Array] = []
		for i in 15:
			var part := i / 14.0
			var angle := lerpf(-0.35, 1.42, part)
			var middle := foot + Vector3(s * (0.06 + 0.46 * sin(angle + 0.35)) * tall, (0.02 + part * 0.98) * tall, -0.10 * tall + 0.34 * tall * part * part)
			var half := tall * 0.075 * sin(PI * minf(part * 0.9 + 0.1, 1.0)) * (1.0 - part * 0.45) + 0.004 * tall
			var deep := half * 0.35
			var across := Vector3(s * cos(angle * 0.8), -sin(angle * 0.8) * 0.8, 0.0).normalized()
			var ring := PackedVector3Array()
			for j in 9:
				var a := TAU * j / 8.0
				ring.append(middle + across * cos(a) * half + Vector3.BACK * sin(a) * deep)
			rows.append(ring)
		if s > 0.0:
			rows.reverse()
		batch.skin(_gold(), rows, Transform3D.IDENTITY)
	_sun(batch, Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.12), foot + Vector3(0.0, tall * 0.17, -tall * 0.17)), tall * 0.16)
	batch.bevel_box(_lacquer(), Vector3(tall * 0.34, tall * 0.2, tall * 0.34), Transform3D(Basis(Vector3.RIGHT, 0.2), foot + Vector3(0.0, 0.02 * tall, 0.02 * tall)), tall * 0.04, false)


## A war fan, open behind the keeps.
static func _fan(batch: MeshBatch, foot: Vector3, wide: float) -> void:
	var ribs := 19
	var spread := 2.5
	for k in ribs:
		var a := lerpf(-spread / 2.0, spread / 2.0, k / float(ribs - 1))
		var way := Vector3(sin(a), cos(a), 0.10)
		batch.rod(_gold(), wide * 0.008, foot + way * wide * 0.1, foot + way * wide * 1.03, true)
		batch.box(MegablockKit.glow(Color(1.0, 0.5, 0.2), 6.0), Vector3.ONE * wide * 0.016, _put(foot.x + way.x * wide * 1.045, foot.y + way.y * wide * 1.045, foot.z + way.z * wide * 1.045), false)
		if k == ribs - 1:
			break
		var b := lerpf(-spread / 2.0, spread / 2.0, (k + 1) / float(ribs - 1))
		var next := Vector3(sin(b), cos(b), 0.10)
		# Pleated: each leaf folds back to its middle.
		var fold := (way + next).normalized() + Vector3(0.0, 0.0, 0.035)
		for band: Array in [[0.30, 0.52, _ink(wide * 0.12, 0.0)], [0.53, 0.86, _lacquer()], [0.87, 1.0, _gold()]]:
			for leaf: Array in [[way, fold], [fold, next]]:
				var p: Vector3 = foot + leaf[0] * wide * float(band[0])
				var q: Vector3 = foot + leaf[1] * wide * float(band[0])
				var r: Vector3 = foot + leaf[1] * wide * float(band[1])
				var t: Vector3 = foot + leaf[0] * wide * float(band[1])
				for lift: float in [0.0, 0.02]:
					var off := Vector3(0.0, 0.0, lift * wide * 0.3)
					if lift > 0.0:
						batch.triangle(band[2], p + off, q + off, r + off, Transform3D.IDENTITY)
						batch.triangle(band[2], p + off, r + off, t + off, Transform3D.IDENTITY)
					else:
						batch.triangle(band[2], p, r, q, Transform3D.IDENTITY)
						batch.triangle(band[2], p, t, r, Transform3D.IDENTITY)
	batch.lathe(_dark(), PackedVector2Array([Vector2(wide * 0.15, -wide * 0.03), Vector2(wide * 0.15, wide * 0.03), Vector2(0.0, wide * 0.05)]), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), foot), 24)


## A fin in lacquer on gold battens.
static func _fin(batch: MeshBatch, root: Vector3, s: float, n: float, long: float) -> void:
	var out := Vector3(s * 0.62, n * 0.78, 0.0).normalized()
	var ends: Array[Vector3] = [root + Vector3(0.0, 0.0, -long * 0.36), root + Vector3(0.0, 0.0, long * 0.34), root + out * long + Vector3(0.0, 0.0, long * 0.92), root + out * long + Vector3(0.0, 0.0, long * 0.60)]
	var thick := out.cross(Vector3.BACK).normalized() * long * 0.012
	for t: float in [-1.0, 1.0]:
		var p: Array[Vector3] = []
		for spot in ends:
			p.append(spot + thick * t)
		if t < 0.0:
			p.reverse()
		batch.triangle(_lacquer(), p[0], p[1], p[2], Transform3D.IDENTITY)
		batch.triangle(_lacquer(), p[0], p[2], p[3], Transform3D.IDENTITY)
	for k in 7:
		var part := k / 6.0
		batch.rod(_gold(), long * 0.011, ends[0].lerp(ends[3], part), ends[1].lerp(ends[2], part), true)
	for k in 4:
		batch.rod(_gold(), long * (0.016 if k in [0, 3] else 0.007), ends[0].lerp(ends[1], k / 3.0), ends[3].lerp(ends[2], k / 3.0), true)


# --- Works -------------------------------------------------------------------------

static func _turret(batch: MeshBatch, at: Vector3, size: float, lean: float, n := 1.0) -> void:
	var on := Transform3D(Basis(Vector3.BACK, lean) * Basis(Vector3.RIGHT, 0.0 if n > 0.0 else PI), at)
	if n < 0.0:
		on.basis = on.basis * Basis(Vector3.UP, PI)
	batch.cylinder(_dark(), size * 1.05, size * 0.5, on, true, false, 18)
	batch.cylinder(_gold(), size * 1.09, size * 0.08, on * _put(0.0, size * 0.2, 0.0), true, false, 18)
	batch.bevel_box(_ink(1.2, 0.0), Vector3(size * 1.6, size * 0.62, size * 1.7), on * _put(0.0, size * 0.56, size * 0.1), size * 0.16, false)
	batch.bevel_box(_ink(1.2, 0.0), Vector3(size * 1.1, size * 0.3, size * 0.9), on * _put(0.0, size * 0.98, size * 0.3), size * 0.08, false)
	for b in 3:
		var x := (b - 1) * size * 0.44
		batch.rod(_dark(), size * 0.11, on * Vector3(x, size * 0.58, -size * 0.6), on * Vector3(x, size * 0.86, -size * 3.1), true)
		batch.rod(_bone(), size * 0.15, on * Vector3(x, size * 0.58, -size * 0.6), on * Vector3(x, size * 0.70, -size * 1.5), true)


## A tower the other way up.
static func _drop(batch: MeshBatch, top: Vector3, wide: float, long: float) -> void:
	var at := top.y + wide * 0.3
	var size := wide
	for k in 5:
		var tall: float = long * [0.2, 0.2, 0.18, 0.16, 0.14][k]
		batch.bevel_box(_ink(1.6, 0.6) if k % 2 == 0 else _bone(1.4, 0.6), Vector3(size, tall, size), _put(top.x, at - tall / 2.0, top.z), size * 0.1, false)
		batch.box(_gold(), Vector3(size * 1.1, wide * 0.05, size * 1.1), _put(top.x, at - tall, top.z), false)
		at -= tall
		size *= 0.72
	batch.rod(_gold(), wide * 0.03, Vector3(top.x, at, top.z), Vector3(top.x, at - long * 0.22, top.z), true)


static func _drive(ship: Node3D, batch: MeshBatch, at: Vector3, wide: float, burn: float) -> void:
	var lie := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at)
	batch.lathe(_bone(1.0, 0.0), PackedVector2Array([Vector2(wide * 0.78, -wide * 0.3), Vector2(wide * 0.86, wide * 0.2), Vector2(wide * 1.0, wide * 0.75), Vector2(wide * 1.02, wide * 0.95)]), lie, 32)
	batch.lathe(_dark(), PackedVector2Array([Vector2(wide * 1.02, wide * 0.95), Vector2(wide * 0.92, wide * 0.9), Vector2(wide * 0.72, wide * 0.25)]), lie, 32)
	batch.cylinder(MegablockKit.glow(Color(0.42, 0.68, 1.0), 4.5), wide * 0.72, wide * 0.04, lie * _put(0.0, wide * 0.24, 0.0), true, false, 32)
	for k in 12:
		var a := TAU * k / 12.0
		batch.box(_dark(), Vector3(wide * 0.06, wide * 1.1, wide * 0.16), lie * Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a), 0.3, sin(a)) * wide * Vector3(0.98, 1.0, 0.98)), false)
	OpeningShips._burn(ship, at + Vector3(0.0, 0.0, wide * 0.5), wide * 1.3, wide * burn * 2.0)


## Everything a hull gathers: hatches, housings, pipes, one box many times over.
static func _clutter(ship: Node3D, line: Array, rng: RandomNumberGenerator, count: int, size: float) -> void:
	var spots: Array[Transform3D] = []
	var first: float = line[1][0]
	var last: float = line[line.size() - 1][0]
	for k in count:
		var z := lerpf(first, last, sqrt(rng.randf()))
		var at := _at(line, z)
		var rib := _rib(at, z)
		# Over the shoulders and under the belly; the sides are armoured.
		var edge: int = [0, 0, 1, 5, 5, 4][rng.randi() % 6]
		var spot := rib[edge].lerp(rib[edge + 1], rng.randf())
		var along := (rib[edge + 1] - rib[edge]).normalized()
		var out := Vector3(-along.y, along.x, 0.0)
		if out.dot(Vector3(spot.x, spot.y, 0.0)) < 0.0:
			out = -out
		var big := Vector3(rng.randf_range(0.15, 0.9), rng.randf_range(0.08, 0.42), rng.randf_range(0.2, 1.7)) * size
		if rng.randf() < 0.18:
			big = Vector3(0.09, 0.09, rng.randf_range(2.0, 5.0)) * size
		elif rng.randf() < 0.06:
			big = Vector3(0.07, rng.randf_range(1.2, 3.2), 0.07) * size
		if rng.randf() < 0.5:
			spot.x = -spot.x
			out.x = -out.x
			along = Vector3(along.x, -along.y, 0.0)
		var basis := Basis(out.cross(Vector3.BACK).normalized(), out, Vector3.BACK)
		spots.append(Transform3D(basis.scaled_local(big), spot + out * big.y * 0.45))
	_many(ship, "Clutter", spots, _hull(Color(0.27, 0.265, 0.29), 0.5 * size, 0.1, 0.3), rng)


## The flagship's own town, on her decks, round the keeps.
static func _town(ship: Node3D, rng: RandomNumberGenerator) -> void:
	var spots: Array[Transform3D] = []
	for k in 2600:
		var level := rng.randi() % 3
		var z := rng.randf_range([-28.0, -18.0, -9.0][level], [40.0, 38.0, 36.0][level])
		var inner: float = [0.56, 0.42, 0.0][level]
		var outer: float = [0.68, 0.53, 0.39][level]
		var x := _at(FLAGSHIP, z).x * rng.randf_range(inner, outer) * (1.0 if rng.randf() < 0.5 else -1.0)
		var foot: float = [5.9, 7.8, 9.5][level]
		var tall := (0.3 + 2.1 * pow(rng.randf(), 2.5)) * (1.0 + 0.25 * level)
		var big := Vector3(rng.randf_range(0.25, 0.7), tall, rng.randf_range(0.28, 1.0))
		spots.append(Transform3D(Basis.from_scale(big), Vector3(x, foot + tall / 2.0 - 0.1, z)))
	_many(ship, "Town", spots, _hull(Color(0.235, 0.215, 0.225), 0.8, 0.9, 0.2), rng)


static func _many(ship: Node3D, called: String, spots: Array[Transform3D], skin: Material, rng: RandomNumberGenerator) -> void:
	var box := BoxMesh.new()
	box.material = skin
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = box
	many.instance_count = spots.size()
	for k in spots.size():
		many.set_instance_transform(k, spots[k])
		var size := spots[k].basis.get_scale()
		many.set_instance_custom_data(k, Color(size.x, size.y, size.z, rng.randf()))
	var all := MultiMeshInstance3D.new()
	all.name = called
	all.multimesh = many
	ship.add_child(all)


static func _lights(ship: Node3D, spots: Array, size: float) -> void:
	var batch := MeshBatch.new()
	for spot: Array in spots:
		batch.box(MegablockKit.glow(spot[1], 10.0), Vector3.ONE * size, Transform3D(Basis.IDENTITY, spot[0]), false)
	batch.build(ship, "Lights", false)


static func _put(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))
