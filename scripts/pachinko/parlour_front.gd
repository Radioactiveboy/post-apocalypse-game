class_name ParlourFront
extends RefCounted
## Tengoku from the concourse: heaven, in a neon that's half gone, on plate
## cut out of a burnt-out shop. A halo of old reinforcing bar behind the name,
## a tiled eave with the tiles coming off, and above it all the scorched wall
## and what's left of the last tenant's sign (Augmetic Repairs), which nobody's
## taken down.

const DOOR := Vector2(-3.05, -1.05)
const DOOR_HEIGHT := 2.55
const WINDOW := Vector2(-0.65, 3.55)
const WINDOW_Y := Vector2(0.36, 2.55)
const CANOPY_Y := Vector2(2.78, 3.42)
const CANOPY_OUT := 1.0
const SIGN := Rect2(-2.55, 4.15, 6.4, 3.35)
const OXBLOOD := Color(0.2, 0.05, 0.035)
## Facing the concourse.
const OUT := Basis(Vector3(-1.0, 0.0, 0.0), Vector3.UP, Vector3(0.0, 0.0, -1.0))


static func build(shop: Node3D, height: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7777
	for part: Array in [["FrontWall", _wall.bind(height)], ["Canopy", _canopy.bind(rng)], ["HeavenSign", _sign.bind(shop, rng)], ["UprightSign", _upright.bind(shop)], ["Doorstep", _doorstep.bind(shop, rng)]]:
		var batch := MeshBatch.new()
		(part[1] as Callable).call(batch)
		batch.build(shop, part[0])
	_words(shop)
	_scorch(shop)


static func _at(pos: Vector3, turn := Basis.IDENTITY) -> Transform3D:
	return Transform3D(turn, pos)


static func _wall(batch: MeshBatch, height: float) -> void:
	var wall := MegablockKit.old_concrete()
	var half := Shop.WIDTH / 2.0
	var thick := Shop.FRONT_WALL
	for hole: Array in [[-half, DOOR.x, 0.0, height], [DOOR.x, DOOR.y, DOOR_HEIGHT, height], [DOOR.y, WINDOW.x, 0.0, height], [WINDOW.x, WINDOW.y, 0.0, WINDOW_Y.x], [WINDOW.x, WINDOW.y, WINDOW_Y.y, height], [WINDOW.y, half, 0.0, height]]:
		batch.box(wall, Vector3(hole[1] - hole[0], hole[3] - hole[2], thick), _at(Vector3((hole[0] + hole[1]) / 2.0, (hole[2] + hole[3]) / 2.0, thick / 2.0)))
	# Oxblood over the piers, bare steel where people kick it.
	var red := TengokuKit.chipped(OXBLOOD)
	var rust := TengokuKit.rust()
	for span: Vector2 in [Vector2(-half + 0.02, DOOR.x), Vector2(DOOR.y, WINDOW.x), Vector2(WINDOW.y, half - 0.02)]:
		var mid := (span.x + span.y) / 2.0
		batch.bevel_box(red, Vector3(span.y - span.x, 2.76, 0.08), _at(Vector3(mid, 1.38, -0.04)), 0.015, false)
		batch.box(rust, Vector3(span.y - span.x + 0.01, 0.22, 0.09), _at(Vector3(mid, 0.12, -0.042)), false)
		for y: float in [0.6, 2.4]:
			batch.box(rust, Vector3(span.y - span.x - 0.08, 0.025, 0.09), _at(Vector3(mid, y, -0.042)), false)
	batch.box(red, Vector3(WINDOW.y - WINDOW.x, WINDOW_Y.x, 0.08), _at(Vector3((WINDOW.x + WINDOW.y) / 2.0, WINDOW_Y.x / 2.0, -0.04)), false)
	# The glass, in four, and a pair of doors shoved open for good.
	var pane := (WINDOW.y - WINDOW.x) / 4.0
	batch.box(FurnitureKit.glass(), Vector3(WINDOW.y - WINDOW.x, WINDOW_Y.y - WINDOW_Y.x, 0.025), _at(Vector3((WINDOW.x + WINDOW.y) / 2.0, (WINDOW_Y.x + WINDOW_Y.y) / 2.0, 0.2)))
	for i in 5:
		batch.box(rust, Vector3(0.05, WINDOW_Y.y - WINDOW_Y.x, 0.07), _at(Vector3(WINDOW.x + i * pane, (WINDOW_Y.x + WINDOW_Y.y) / 2.0, 0.2)), false)
	for y: float in [WINDOW_Y.x, WINDOW_Y.y]:
		batch.box(rust, Vector3(WINDOW.y - WINDOW.x, 0.05, 0.1), _at(Vector3((WINDOW.x + WINDOW.y) / 2.0, y, 0.2)), false)
	for x: float in [DOOR.x, DOOR.y]:
		batch.box(rust, Vector3(0.05, DOOR_HEIGHT, 0.44), _at(Vector3(x, DOOR_HEIGHT / 2.0, 0.19)), false)
	batch.box(rust, Vector3(DOOR.y - DOOR.x, 0.05, 0.44), _at(Vector3((DOOR.x + DOOR.y) / 2.0, DOOR_HEIGHT, 0.19)), false)
	batch.box(FurnitureKit.steel(), Vector3(DOOR.y - DOOR.x, 0.015, 0.42), _at(Vector3((DOOR.x + DOOR.y) / 2.0, 0.006, 0.2)), false)


## Over the door and the window: a deep fascia, with a light or two under it.
static func _canopy(batch: MeshBatch, rng: RandomNumberGenerator) -> void:
	var wide := Shop.WIDTH - 0.16
	var mid := (CANOPY_Y.x + CANOPY_Y.y) / 2.0
	var tall := CANOPY_Y.y - CANOPY_Y.x
	batch.box(MegablockKit.metal_panel(Color(0.2, 0.17, 0.17)), Vector3(wide, tall, CANOPY_OUT), _at(Vector3(0.0, mid, -CANOPY_OUT / 2.0)), false)
	batch.box(TengokuKit.chipped(OXBLOOD), Vector3(wide - 0.1, tall - 0.16, 0.02), _at(Vector3(0.0, mid, -CANOPY_OUT - 0.01)), false)
	for y: float in [CANOPY_Y.x, CANOPY_Y.y]:
		batch.box(TengokuKit.rust(), Vector3(wide + 0.06, 0.09, 0.07), _at(Vector3(0.0, y, -CANOPY_OUT - 0.02)), false)
		TengokuKit.bulbs(batch, TengokuKit.GOLD, Vector3(-wide / 2.0, y, -CANOPY_OUT - 0.062), Vector3(wide / 2.0, y, -CANOPY_OUT - 0.062), OUT)
	for side: float in [-1.0, 1.0]:
		var facing := Basis(Vector3.UP, side * PI / 2.0)
		TengokuKit.bulbs(batch, TengokuKit.GOLD, Vector3(side * (wide / 2.0 + 0.006), CANOPY_Y.x + 0.06, -0.1), Vector3(side * (wide / 2.0 + 0.006), CANOPY_Y.x + 0.06, -CANOPY_OUT), facing)
	# Underneath: lit panels, two of them still.
	var down := Basis(Vector3.RIGHT, PI / 2.0)
	for i in 6:
		var lit := Color(1.0, 0.62, 0.32) * (0.3 if i in [1, 4] else 0.02)
		batch.quad(MegablockKit.window_glow(), Vector2(wide / 6.0 - 0.06, CANOPY_OUT - 0.2), Transform3D(down, Vector3(-wide / 2.0 + wide * (i + 0.5) / 6.0, CANOPY_Y.x - 0.003, -CANOPY_OUT / 2.0)), lit)
	for z: float in [-CANOPY_OUT + 0.08]:
		TengokuKit.bulbs(batch, TengokuKit.GOLD, Vector3(-wide / 2.0 + 0.1, CANOPY_Y.x - 0.006, z), Vector3(wide / 2.0 - 0.1, CANOPY_Y.x - 0.006, z), down, 0.26)
	TengokuKit.eave(batch, Transform3D(OUT, Vector3(0.0, CANOPY_Y.y + 0.52, -0.04)), wide + 0.1, CANOPY_OUT + 0.12, 0.42, rng)


## The name, on whatever plate they could find, with a halo behind it.
static func _sign(batch: MeshBatch, shop: Node3D, rng: RandomNumberGenerator) -> void:
	var mid := SIGN.get_center()
	var rust := TengokuKit.rust()
	var iron := FurnitureKit.black_iron()
	var plates: Array[Material] = [rust, TengokuKit.chipped(Color(0.1, 0.08, 0.075)), TengokuKit.chipped(OXBLOOD), rust, MegablockKit.metal_panel(Color(0.28, 0.24, 0.2))]
	var each := Vector2(SIGN.size.x / 5.0, SIGN.size.y / 3.0)
	for column in 5:
		for row in 3:
			var at := Vector3(SIGN.position.x + (column + 0.5) * each.x, SIGN.position.y + (row + 0.5) * each.y, -0.12 - rng.randf_range(0.0, 0.05))
			batch.box(plates[rng.randi() % 5], Vector3(each.x + 0.08, each.y + 0.08, 0.03), _at(at, Basis(Vector3.BACK, rng.randf_range(-0.025, 0.025))), false)
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				batch.box(iron, Vector3(0.045, 0.045, 0.03), _at(at + Vector3(corner.x * (each.x / 2.0 - 0.09), corner.y * (each.y / 2.0 - 0.09), -0.025)), false)
	# The halo: a ring, and bar welded all round it, bent where it was bent.
	var hub := Vector3(mid.x, mid.y, -0.3)
	for i in 36:
		var a := TAU * i / 36.0
		var b := TAU * (i + 1) / 36.0
		for r: float in [1.36, 1.22]:
			batch.rod(iron, 0.035, hub + Vector3(cos(a), sin(a), 0.0) * r, hub + Vector3(cos(b), sin(b), 0.0) * r)
		if i % 2 == 0 and not i in [8, 22, 24]:
			var out := (2.0 if i % 4 == 0 else 1.72) + rng.randf_range(-0.12, 0.12)
			var way := Vector3(cos(a), sin(a), 0.0)
			batch.rod(rust, 0.024, hub + way * 1.22, hub + way * out + Vector3(rng.randf_range(-0.07, 0.07), rng.randf_range(-0.07, 0.07), -0.05), true)
	for y: float in [SIGN.position.y, SIGN.end.y]:
		batch.box(rust, Vector3(SIGN.size.x + 0.2, 0.1, 0.14), _at(Vector3(mid.x, y, -0.18)), false)
		TengokuKit.bulbs(batch, TengokuKit.GOLD, Vector3(SIGN.position.x, y, -0.26), Vector3(SIGN.end.x, y, -0.26), OUT, 0.3)
	for x: float in [SIGN.position.x, SIGN.end.x]:
		batch.box(rust, Vector3(0.1, SIGN.size.y + 0.2, 0.14), _at(Vector3(x, mid.y, -0.18)), false)
	# Two characters. The second's on its way out.
	var glowing := TengokuKit.lettering(shop, "天", Vector3(mid.x + 1.08, mid.y, -0.5), 180.0, 1.95, Color(1.0, 0.3, 0.12))
	glowing.name = "ShopSign"
	glowing.outline_size = 10
	glowing.outline_modulate = Color(0.45, 0.05, 0.02)
	var going := TengokuKit.lettering(shop, "国", Vector3(mid.x - 1.08, mid.y, -0.5), 180.0, 1.95, Color(0.42, 0.1, 0.05))
	going.outline_size = 10
	going.outline_modulate = Color(0.12, 0.02, 0.015)
	for x: float in [-1.9, -0.3, 0.3, 1.9]:
		batch.rod(iron, 0.018, Vector3(mid.x + x, mid.y - 0.75, -0.14), Vector3(mid.x + x, mid.y - 0.75, -0.5), true)
	# What it's all hung from.
	for x: float in [SIGN.position.x + 0.7, SIGN.end.x - 0.7]:
		batch.rod(iron, 0.035, Vector3(x, SIGN.end.y + 1.0, 0.0), Vector3(x, SIGN.end.y, -0.2))
	for k in 5:
		var x := SIGN.end.x - 0.4 - k * 0.11
		batch.rod(MegablockKit.flat(Color(0.05, 0.05, 0.05), 0.7), 0.016, Vector3(x, SIGN.end.y, -0.12), Vector3(x + rng.randf_range(-0.1, 0.1), Megablock.CEILING, -0.05))


## パチンコ, top to bottom, the way every one of them says it.
static func _upright(batch: MeshBatch, shop: Node3D) -> void:
	var at := Vector3(-3.3, 6.35, -0.36)
	var size := Vector2(1.02, 4.3)
	batch.box(FurnitureKit.gunmetal(), Vector3(size.x + 0.14, size.y + 0.14, 0.42), _at(at + Vector3(0.0, 0.0, 0.08)), false)
	batch.box(TengokuKit.chipped(Color(0.36, 0.22, 0.07)), Vector3(size.x, size.y, 0.02), _at(at + Vector3(0.0, 0.0, -0.14)), false)
	for x: float in [-size.x / 2.0, size.x / 2.0]:
		TengokuKit.bulbs(batch, TengokuKit.RED, at + Vector3(x, -size.y / 2.0, -0.157), at + Vector3(x, size.y / 2.0, -0.157), OUT)
	for y: float in [-size.y / 2.0, size.y / 2.0]:
		TengokuKit.bulbs(batch, TengokuKit.RED, at + Vector3(-size.x / 2.0, y, -0.157), at + Vector3(size.x / 2.0, y, -0.157), OUT)
	TengokuKit.lettering(shop, "パチンコ", at + Vector3(0.0, 0.0, -0.165), 180.0, 0.92, Color(0.95, 0.2, 0.08), true)


## What's out on the step: flags, lanterns, and flowers from the Kings.
static func _doorstep(batch: MeshBatch, shop: Node3D, rng: RandomNumberGenerator) -> void:
	TengokuKit.noren(shop, batch, Transform3D(OUT, Vector3((DOOR.x + DOOR.y) / 2.0, DOOR_HEIGHT - 0.03, -0.1)), Vector2(DOOR.y - DOOR.x - 0.1, 0.62), "天国", Color(0.2, 0.045, 0.035), Color(0.66, 0.54, 0.38))
	for spec: Array in [[-3.55, Color(0.62, 0.14, 0.05), "国"], [-0.85, Color(0.8, 0.26, 0.08), "天"]]:
		var at := Vector3(spec[0], CANOPY_Y.x - 0.02, -0.62)
		BoozerKit.lantern(shop, at, 0.52, spec[1])
		TengokuKit.lettering(shop, spec[2], at + Vector3(0.0, -0.26, -0.19), 180.0, 0.17, Color(0.1, 0.02, 0.01))
	# Only the one flag: the Boozer's board has the other side of the step.
	_flag(batch, shop, Vector3(3.86, 0.0, -1.25), Color(0.27, 0.19, 0.09), "本日開放", rng)
	_kings_corner(batch)
	_flowers(batch, shop, Vector3(3.05, 0.0, -0.62))


## Where the minder stands (TengokuMinder): the Kings' mark on the pier, and
## something to sit his kaff on.
static func _kings_corner(batch: MeshBatch) -> void:
	BrutalistKit.crown_tag(batch, _at(Vector3((DOOR.y + WINDOW.x) / 2.0, 1.62, -0.086), OUT), 0.36)
	var crate := Vector3(0.38, 0.0, -0.34)
	batch.bevel_box(TengokuKit.chipped(Color(0.17, 0.15, 0.1)), Vector3(0.52, 0.42, 0.36), _at(crate + Vector3.UP * 0.21, Basis(Vector3.UP, 0.12)), 0.012)
	batch.box(TengokuKit.rust(), Vector3(0.54, 0.03, 0.38), _at(crate + Vector3.UP * 0.4, Basis(Vector3.UP, 0.12)), false)
	batch.cylinder(TengokuKit.enamel(Color(0.3, 0.13, 0.05)), 0.033, 0.11, _at(crate + Vector3(0.12, 0.47, 0.03)), true, false, 12)
	# A plate off the bar, and what he does between customers.
	batch.cylinder(FurnitureKit.black_iron(), 0.2, 0.045, _at(Vector3(0.88, 0.2, -0.2), Basis(Vector3.RIGHT, PI / 2.0 - 0.22)), true, true, 24)
	batch.rod(TengokuKit.rust(), 0.018, Vector3(0.62, 0.075, -0.62), Vector3(0.98, 0.075, -0.52), true)
	for x: float in [0.64, 0.96]:
		batch.cylinder(FurnitureKit.black_iron(), 0.075, 0.1, _at(Vector3(x, 0.075, -0.62 + (x - 0.62) * 0.28), Basis(Vector3.UP, -0.27) * Basis(Vector3.BACK, PI / 2.0)), true, true, 14)


## A tall narrow cloth on a pole in a concrete foot.
static func _flag(batch: MeshBatch, shop: Node3D, foot: Vector3, tone: Color, words: String, rng: RandomNumberGenerator) -> void:
	batch.cylinder(MegablockKit.old_concrete(), 0.17, 0.16, _at(foot + Vector3.UP * 0.08), true, true, 14)
	batch.rod(FurnitureKit.bright_metal(), 0.014, foot, foot + Vector3.UP * 2.5, true)
	batch.rod(FurnitureKit.bright_metal(), 0.01, foot + Vector3(-0.02, 2.44, 0.0), foot + Vector3(0.52, 2.44, 0.0), true)
	var cloth := FurnitureKit.cloth(tone)
	var steps := 7
	var sway := rng.randf() * TAU
	for i in steps:
		var y0 := 2.42 - i * 1.85 / steps
		var y1 := y0 - 1.85 / steps
		var z0 := 0.02 * sin(i * 1.1 + sway)
		var z1 := 0.02 * sin((i + 1) * 1.1 + sway)
		batch.triangle(cloth, foot + Vector3(0.5, y0, z0), foot + Vector3(0.02, y0, z0), foot + Vector3(0.02, y1, z1), Transform3D.IDENTITY)
		batch.triangle(cloth, foot + Vector3(0.5, y0, z0), foot + Vector3(0.02, y1, z1), foot + Vector3(0.5, y1, z1), Transform3D.IDENTITY)
	for turn: float in [0.0, 180.0]:
		TengokuKit.lettering(shop, words, foot + Vector3(0.26, 1.5, 0.05 if turn == 0.0 else -0.05), turn, 0.36, Color(0.6, 0.52, 0.38), true, false)


## A congratulations wreath on its easel, on a weight plate, as the Kings send
## to everybody who opens. The flowers died the week they came.
static func _flowers(batch: MeshBatch, shop: Node3D, foot: Vector3) -> void:
	var middle := foot + Vector3(0.0, 1.55, 0.0)
	var wood := BoozerKit.wood(Color(0.7, 0.55, 0.42))
	for x: float in [-0.32, 0.32]:
		batch.rod(wood, 0.018, foot + Vector3(x, 0.0, -0.1), middle + Vector3(x * 0.2, 0.3, 0.03))
	batch.rod(wood, 0.018, foot + Vector3(0.0, 0.0, 0.35), middle + Vector3(0.0, 0.2, 0.05))
	batch.add_solid(Vector3(0.7, 1.6, 0.4), _at(foot + Vector3(0.0, 0.8, 0.1)))
	var petals: Array[Material] = [MegablockKit.flat(Color(0.2, 0.05, 0.04), 0.95), MegablockKit.flat(Color(0.3, 0.25, 0.17), 0.95), MegablockKit.flat(Color(0.26, 0.14, 0.05), 0.95)]
	var ring := 0
	for spec: Array in [[0.5, 22, 0], [0.39, 18, 1], [0.29, 14, 2]]:
		for i in int(spec[1]):
			var a := TAU * i / int(spec[1]) + ring * 0.2
			var at := middle + Vector3(cos(a), sin(a), 0.0) * float(spec[0]) + Vector3(0.0, 0.0, -0.05 - ring * 0.022)
			# Some have dropped.
			if (i * 7 + ring * 5) % 11 < 3:
				continue
			var tone: Material = petals[(i + int(spec[2])) % 3]
			batch.lathe(tone, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.075, 0.02), Vector2(0.05, 0.05), Vector2(0.0, 0.045)]), Transform3D(Basis(Vector3.BACK, a) * Basis(Vector3.RIGHT, -PI / 2.0), at), 7)
		ring += 1
	batch.cylinder(FurnitureKit.black_iron(), 0.46, 0.05, _at(middle, Basis(Vector3.RIGHT, PI / 2.0)), true, false, 28)
	batch.cylinder(TengokuKit.rust(), 0.17, 0.09, _at(middle, Basis(Vector3.RIGHT, PI / 2.0)), true, false, 20)
	batch.cylinder(MegablockKit.flat(Color(0.01, 0.01, 0.01), 1.0), 0.05, 0.1, _at(middle, Basis(Vector3.RIGHT, PI / 2.0)), true, false, 14)
	batch.box(TengokuKit.enamel(Color(0.5, 0.44, 0.34), 0.95), Vector3(0.34, 0.86, 0.012), _at(foot + Vector3(0.0, 0.62, -0.17)), false)
	TengokuKit.lettering(shop, "祝開店", foot + Vector3(-0.055, 0.68, -0.18), 180.0, 0.2, Color(0.75, 0.05, 0.05), true, false)
	BoozerKit.text(shop, "WITH RESPECT\nTHE KRONOS KINGS", foot + Vector3(0.0, 0.26, -0.18), 180.0, 40, Color(0.1, 0.05, 0.05), false, 0.0008)


static func _words(shop: Node3D) -> void:
	var y := (CANOPY_Y.x + CANOPY_Y.y) / 2.0
	var z := -CANOPY_OUT - 0.03
	TengokuKit.lettering(shop, "パチンコ天国", Vector3(1.55, y, z), 180.0, 0.4, Color(0.78, 0.62, 0.4), false, false)
	TengokuKit.lettering(shop, "TENGOKU PACHINKO", Vector3(-1.65, y, z), 180.0, 0.24, Color(0.62, 0.48, 0.3), false, false)
	var batch := MeshBatch.new()
	for spec: Array in [["poster_raijin.webp", 3.02, 1.28, -0.02], ["poster_crane.webp", 2.0, 1.2, 0.03]]:
		batch.quad_from_sheet(TengokuKit.picture(spec[0]), Vector2(0.62, 0.93), Transform3D(OUT * Basis(Vector3.BACK, spec[3]), Vector3(spec[1], spec[2], 0.18)), Rect2(0.0, 0.0, 1.0, 1.0))
	batch.build(shop, "WindowPosters", false)


## The fire came out of the window and went up the wall. It's still there,
## under the lights.
static func _scorch(shop: Node3D) -> void:
	for spec: Array in [[1.6, 8.6, 5.2, 3.0], [-1.2, 8.3, 4.0, 3.4], [3.0, 7.7, 2.6, 4.4], [-3.6, 3.6, 1.6, 3.0], [3.8, 3.9, 1.4, 3.6]]:
		MegablockKit.wall_decal(shop, "scorch", Vector3(spec[0], spec[1], -0.012), Vector2(spec[2], spec[3]), 180.0)
	for spec: Array in [[-0.85, 1.5, 0.7, 2.0], [3.75, 1.3, 0.6, 2.2]]:
		MegablockKit.wall_decal(shop, "leak", Vector3(spec[0], spec[1], -0.085), Vector2(spec[2], spec[3]), 180.0)
	# The last tenant, one bracket gone, and half the letters.
	var old := Node3D.new()
	old.name = "OldSign"
	old.position = Vector3(0.7, 8.75, -0.2)
	old.rotation_degrees.z = -7.0
	shop.add_child(old)
	var batch := MeshBatch.new()
	batch.box(MegablockKit.flat(Color(0.035, 0.03, 0.028), 0.95), Vector3(4.4, 0.78, 0.16), Transform3D.IDENTITY, false)
	batch.box(TengokuKit.rust(), Vector3(4.5, 0.06, 0.2), _at(Vector3(0.0, 0.4, 0.0)), false)
	batch.box(TengokuKit.rust(), Vector3(3.1, 0.06, 0.2), _at(Vector3(-0.7, -0.4, 0.0)), false)
	batch.build(old, "Charred", false)
	BoozerKit.text(old, "AUGM TIC  REP  RS", Vector3(0.0, 0.0, -0.085), 180.0, 96, Color(0.22, 0.3, 0.3), false, 0.0042)
