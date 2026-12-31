class_name ParlourBack
extends RefCounted
## The far end of Tengoku: Banri's prize counter under its little roof, the
## shelves behind, and in the burnt corner a boarded-up room with STAFF ONLY
## on the door. That room's back wall has a hatch in it, on to the service
## corridor (PrizeHatch).

const COUNTER_Z := 6.45
const COUNTER_TOP := 1.04
## Where Banri stands.
const BANRI := Vector3(-1.75, 0.05, 7.02)
## The glass case at the end of the counter.
const CASE := Vector2(-0.15, 1.3)
## The boarded-up room takes up the rest of the width.
const ROOM_X := 1.62
const ROOM_Z := 5.95
## The hatch through the back wall: x across, y up.
const HATCH := Rect2(2.42, 1.0, 0.72, 0.5)


static func build(shop: Node3D, height: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 88
	for part: Array in [["BackWall", _back_wall.bind(height)], ["Counter", _counter.bind(shop, rng)], ["PrizeShelves", _shelves.bind(shop, rng)], ["StaffRoom", _staff_room.bind(shop, rng)]]:
		var batch := MeshBatch.new()
		(part[1] as Callable).call(batch)
		batch.build(shop, part[0])
	_lights(shop)
	var case := PrizeCase.new()
	case.name = "PrizeCase"
	case.parlour = shop as TengokuParlour
	case.position = Vector3((CASE.x + CASE.y) / 2.0, 0.0, COUNTER_Z - 0.35)
	shop.add_child(case)
	var hatch := PrizeHatch.new()
	hatch.name = "PrizeHatch"
	hatch.parlour = shop as TengokuParlour
	hatch.position = Vector3(HATCH.get_center().x, 0.0, Shop.DEPTH + Shop.BACK_WALL)
	shop.add_child(hatch)


static func _at(pos: Vector3, turn := Basis.IDENTITY) -> Transform3D:
	return Transform3D(turn, pos)


static func _back_wall(batch: MeshBatch, height: float) -> void:
	var half := Shop.WIDTH / 2.0
	var z := Shop.DEPTH + Shop.BACK_WALL / 2.0
	for hole: Array in [[-half, HATCH.position.x, 0.0, height], [HATCH.end.x, half, 0.0, height], [HATCH.position.x, HATCH.end.x, 0.0, HATCH.position.y], [HATCH.position.x, HATCH.end.x, HATCH.end.y, height]]:
		batch.box(MegablockKit.old_concrete(), Vector3(hole[1] - hole[0], hole[3] - hole[2], Shop.BACK_WALL), _at(Vector3((hole[0] + hole[1]) / 2.0, (hole[2] + hole[3]) / 2.0, z)))
	var lino := FurnitureKit.vinyl(Color(0.12, 0.045, 0.045))
	batch.box(lino, Vector3(ROOM_X - TengokuParlour.LEFT, 0.016, Shop.DEPTH - TengokuParlour.FLOOR_BREAK), _at(Vector3((ROOM_X + TengokuParlour.LEFT) / 2.0, 0.006, (Shop.DEPTH + TengokuParlour.FLOOR_BREAK) / 2.0)), false)


static func _counter(batch: MeshBatch, shop: Node3D, rng: RandomNumberGenerator) -> void:
	var left := TengokuParlour.LEFT
	var red := TengokuKit.chipped(ParlourFront.OXBLOOD)
	var brass := TengokuKit.rust()
	var solid := CASE.x - left
	var cx := left + solid / 2.0
	batch.box(red, Vector3(solid, COUNTER_TOP - 0.06, 0.6), _at(Vector3(cx, (COUNTER_TOP - 0.06) / 2.0, COUNTER_Z)), false)
	batch.bevel_box(BoozerKit.wood(Color(0.24, 0.18, 0.15), 0.7), Vector3(solid, 0.06, 0.74), _at(Vector3(cx, COUNTER_TOP - 0.03, COUNTER_Z)), 0.012, false)
	batch.add_solid(Vector3(ROOM_X - left, 1.3, 0.7), _at(Vector3((ROOM_X + left) / 2.0, 0.65, COUNTER_Z)))
	for y: float in [0.1, 0.9]:
		batch.box(brass, Vector3(solid, 0.03, 0.62), _at(Vector3(cx, y, COUNTER_Z)), false)
	# Its front's the side of a cargo box. Above, bars, with a gap to serve through.
	batch.box(TengokuKit.rust(), Vector3(solid - 0.1, 0.66, 0.02), _at(Vector3(cx, 0.5, COUNTER_Z - 0.31)), false)
	for i in 9:
		batch.box(red, Vector3(0.12, 0.62, 0.03), _at(Vector3(left + 0.25 + i * (solid - 0.5) / 8.0, 0.5, COUNTER_Z - 0.325)), false)
	var bar := FurnitureKit.black_iron()
	for span: Array in [[left, ROOM_X, 2.4], [left, BANRI.x - 0.55, 1.62], [BANRI.x + 0.55, ROOM_X, 1.62], [BANRI.x - 0.55, BANRI.x + 0.55, 2.0]]:
		batch.rod(bar, 0.016, Vector3(span[0], span[2], COUNTER_Z - 0.2), Vector3(span[1], span[2], COUNTER_Z - 0.2), true)
	for i in 44:
		var x := left + 0.07 + i * 0.125
		if x < ROOM_X:
			var gap := absf(x - BANRI.x) < 0.52
			batch.rod(bar, 0.009, Vector3(x, 2.0 if gap else COUNTER_TOP, COUNTER_Z - 0.2), Vector3(x, 2.4, COUNTER_Z - 0.2), true)
	_case(batch, rng)
	# A till, the ball counter with its hopper, and the cat.
	var till := GrimeKit.model(shop, "CashRegister_01", Vector3(-0.62, COUNTER_TOP, COUNTER_Z + 0.05), 0.0, 1.0, false)
	for part: MeshInstance3D in till.find_children("*", "MeshInstance3D", true, false):
		for i in part.mesh.get_surface_count():
			var smoked := part.get_active_material(i).duplicate() as StandardMaterial3D
			if smoked:
				smoked.albedo_color = Color(0.3, 0.24, 0.18)
				part.set_surface_override_material(i, smoked)
	var hopper := Vector3(-3.1, COUNTER_TOP, COUNTER_Z + 0.02)
	batch.bevel_box(TengokuKit.chipped(Color(0.2, 0.2, 0.18)), Vector3(0.66, 0.26, 0.5), _at(hopper + Vector3(0.0, 0.13, 0.0)), 0.02, false)
	batch.box(MegablockKit.flat(Color(0.02, 0.02, 0.02), 0.6), Vector3(0.54, 0.01, 0.36), _at(hopper + Vector3(0.0, 0.263, 0.02)), false)
	for i in 60:
		batch.cylinder(TengokuKit.ball_steel(), 0.013, 0.013, _at(hopper + Vector3(rng.randf_range(-0.25, 0.25), 0.27 + rng.randf_range(0.0, 0.012), rng.randf_range(-0.14, 0.18))), true, false, 6)
	batch.box(FurnitureKit.gunmetal(), Vector3(0.3, 0.2, 0.05), _at(hopper + Vector3(0.0, 0.42, 0.16), Basis(Vector3.RIGHT, 0.25)), false)
	batch.box(MegablockKit.glow(Color(1.0, 0.16, 0.08), 0.3), Vector3(0.25, 0.13, 0.01), _at(hopper + Vector3(0.0, 0.42, 0.13), Basis(Vector3.RIGHT, 0.25)), false)
	var tally := BoozerKit.text(shop, "8888", hopper + Vector3(0.0, 0.42, 0.122), 180.0, 64, Color(1.0, 0.35, 0.2), true, 0.0017)
	tally.rotation.x = 0.25
	_lucky_cat(batch, Vector3(-2.42, COUNTER_TOP, COUNTER_Z - 0.02), 1.0)
	# Its own tiled roof, off something older.
	var span := ROOM_X - left
	var mid := (ROOM_X + left) / 2.0
	TengokuKit.eave(batch, _at(Vector3(mid, 3.4, COUNTER_Z + 0.3), Basis(Vector3.UP, PI)), span, 0.85, 0.36, rng)
	batch.box(red, Vector3(span, 0.94, 0.1), _at(Vector3(mid, 2.93, COUNTER_Z + 0.33)), false)
	for x: float in [left + 0.07, ROOM_X - 0.07]:
		batch.box(red, Vector3(0.12, 3.4, 0.12), _at(Vector3(x, 1.7, COUNTER_Z + 0.33)), false)
	batch.box(TengokuKit.chipped(Color(0.3, 0.2, 0.08)), Vector3(3.3, 0.4, 0.02), _at(Vector3(mid, 2.72, COUNTER_Z + 0.27)), false)
	TengokuKit.bulbs(batch, TengokuKit.RED, Vector3(mid - 1.65, 2.48, COUNTER_Z + 0.255), Vector3(mid + 1.65, 2.48, COUNTER_Z + 0.255), ParlourFront.OUT, 0.15)
	TengokuKit.lettering(shop, "景品交換", Vector3(mid + 0.55, 2.73, COUNTER_Z + 0.255), 180.0, 0.33, Color(0.8, 0.62, 0.36), false, false)
	TengokuKit.lettering(shop, "PRIZE\nCOUNTER", Vector3(mid - 1.0, 2.72, COUNTER_Z + 0.255), 180.0, 0.13, Color(0.66, 0.5, 0.3), false, false)
	BoozerKit.lantern(shop, Vector3(left + 0.35, 2.62, COUNTER_Z - 0.42), 0.4, Color(0.75, 0.22, 0.07))


## Glass, lit, with what people think they're playing for.
static func _case(batch: MeshBatch, rng: RandomNumberGenerator) -> void:
	var brass := BoozerKit.brass()
	var wide := CASE.y - CASE.x
	var cx := (CASE.x + CASE.y) / 2.0
	var front := COUNTER_Z - 0.34
	batch.box(TengokuKit.chipped(ParlourFront.OXBLOOD), Vector3(wide + 0.32, 0.3, 0.68), _at(Vector3(cx + 0.16, 0.15, COUNTER_Z)), false)
	batch.box(MegablockKit.flat(Color(0.25, 0.02, 0.05), 0.95), Vector3(wide + 0.3, COUNTER_TOP - 0.3, 0.03), _at(Vector3(cx + 0.15, 0.67, COUNTER_Z + 0.32)), false)
	batch.box(FurnitureKit.glass(), Vector3(wide, COUNTER_TOP - 0.32, 0.015), _at(Vector3(cx, 0.67, front)), false)
	batch.box(FurnitureKit.glass(), Vector3(wide, 0.015, 0.68), _at(Vector3(cx, COUNTER_TOP - 0.01, COUNTER_Z)), false)
	batch.box(TengokuKit.chipped(ParlourFront.OXBLOOD), Vector3(0.32, COUNTER_TOP, 0.68), _at(Vector3(CASE.y + 0.16, COUNTER_TOP / 2.0, COUNTER_Z)), false)
	for x: float in [CASE.x, CASE.y]:
		for y: float in [0.31, COUNTER_TOP]:
			batch.rod(brass, 0.012, Vector3(x, y, front), Vector3(x, y, COUNTER_Z + 0.33))
		batch.rod(brass, 0.012, Vector3(x, 0.3, front), Vector3(x, COUNTER_TOP, front))
	for y: float in [0.31, COUNTER_TOP]:
		batch.rod(brass, 0.012, Vector3(CASE.x, y, front), Vector3(CASE.y, y, front))
	batch.box(MegablockKit.glow(Color(1.0, 0.6, 0.28), 0.7), Vector3(wide - 0.06, 0.015, 0.02), _at(Vector3(cx, COUNTER_TOP - 0.03, front + 0.03)), false)
	batch.box(FurnitureKit.glass(), Vector3(wide, 0.012, 0.42), _at(Vector3(cx, 0.64, COUNTER_Z + 0.08)), false)
	# Below: tins, a bottle or two, a lighter on its box. Above, on velvet of
	# their own, the plaques.
	for i in 9:
		var x := CASE.x + 0.12 + i * 0.152
		var foot := Vector3(x, 0.302, COUNTER_Z - 0.05 + (i % 2) * 0.13)
		if i % 3 == 0:
			batch.cylinder(TengokuKit.enamel([Color(0.3, 0.08, 0.06), Color(0.36, 0.26, 0.1), Color(0.13, 0.18, 0.2)][(i / 3) % 3]), 0.042, 0.12, _at(foot + Vector3.UP * 0.06), true, false, 14)
			batch.cylinder(FurnitureKit.bright_metal(), 0.039, 0.004, _at(foot + Vector3.UP * 0.122), true, false, 14)
		elif i % 3 == 1:
			batch.box(TengokuKit.enamel([Color(0.44, 0.38, 0.28), Color(0.15, 0.2, 0.13), Color(0.24, 0.1, 0.09)][(i / 3) % 3]), Vector3(0.1, 0.16, 0.06), _at(foot + Vector3.UP * 0.08, Basis(Vector3.UP, rng.randf_range(-0.3, 0.3))), false)
		else:
			batch.lathe(TengokuKit.enamel(Color(0.12, 0.2, 0.1)), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.034, 0.0), Vector2(0.034, 0.13), Vector2(0.013, 0.18), Vector2(0.013, 0.23), Vector2(0.0, 0.23)]), _at(foot), 12)
	var gold := MegablockKit.flat(Color(1.0, 0.68, 0.2), 0.25, 0.8)
	var silver := FurnitureKit.bright_metal()
	for i in 7:
		var x := CASE.x + 0.16 + i * 0.188
		var lean := _at(Vector3(x, 0.71, COUNTER_Z - 0.02), Basis(Vector3.RIGHT, 0.45))
		var metal := gold if i in [2, 3, 4] else silver
		batch.box(FurnitureKit.cloth(Color(0.12, 0.02, 0.1)), Vector3(0.15, 0.03, 0.14), _at(Vector3(x, 0.66, COUNTER_Z)), false)
		batch.box(metal, Vector3(0.084, 0.124, 0.008), lean, false)
		batch.box(MegablockKit.flat(Color(0.28, 0.03, 0.04) if metal == silver else Color(0.03, 0.025, 0.03), 0.3), Vector3(0.074, 0.114, 0.01), lean, false)
		batch.box(metal, Vector3(0.042, 0.036, 0.014), lean, false)


## A maneki-neko, black to the ears: it was in the fire, and it's the only thing
## anybody carried out.
static func _lucky_cat(batch: MeshBatch, foot: Vector3, size: float) -> void:
	var white := TengokuKit.enamel(Color(0.17, 0.15, 0.13), 0.9)
	var red := TengokuKit.enamel(Color(0.2, 0.05, 0.04), 0.9)
	var gold := BoozerKit.brass()
	var black := MegablockKit.flat(Color(0.03, 0.03, 0.03), 0.4)
	var at := func(x: float, y: float, z: float, turn := Basis.IDENTITY) -> Transform3D: return Transform3D(turn.scaled(Vector3.ONE * size), foot + Vector3(x, y, z) * size)
	batch.lathe(red, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.12, 0.0), Vector2(0.12, 0.03), Vector2(0.0, 0.03)]), at.call(0.0, 0.0, 0.0), 20)
	batch.lathe(white, PackedVector2Array([Vector2(0.09, 0.03), Vector2(0.112, 0.07), Vector2(0.105, 0.14), Vector2(0.075, 0.2), Vector2(0.06, 0.215)]), at.call(0.0, 0.0, 0.0), 18)
	batch.lathe(red, PackedVector2Array([Vector2(0.07, 0.2), Vector2(0.076, 0.212), Vector2(0.07, 0.224)]), at.call(0.0, 0.0, 0.0), 18)
	batch.lathe(white, PackedVector2Array([Vector2(0.0, 0.205), Vector2(0.07, 0.222), Vector2(0.094, 0.265), Vector2(0.09, 0.31), Vector2(0.055, 0.345), Vector2(0.0, 0.352)]), at.call(0.0, 0.0, 0.0), 18)
	batch.cylinder(gold, 0.018, 0.02, at.call(0.0, 0.2, -0.08, Basis(Vector3.RIGHT, PI / 2.0)), true, false, 10)
	batch.bevel_box(gold, Vector3(0.05, 0.09, 0.02), at.call(0.03, 0.12, -0.108, Basis(Vector3.BACK, 0.2)), 0.008, false)
	for side: float in [-1.0, 1.0]:
		batch.prism(white, PackedVector2Array([Vector2(-0.032, 0.0), Vector2(0.032, 0.0), Vector2(0.0, 0.055)]), 0.02, at.call(side * 0.052, 0.33, 0.0, Basis(Vector3.BACK, -side * 0.3)), false)
		batch.prism(red, PackedVector2Array([Vector2(-0.018, 0.0), Vector2(0.018, 0.0), Vector2(0.0, 0.034)]), 0.022, at.call(side * 0.052, 0.335, 0.0, Basis(Vector3.BACK, -side * 0.3)), false)
		batch.box(black, Vector3(0.026, 0.007, 0.006), at.call(side * 0.034, 0.288, -0.088, Basis(Vector3.BACK, side * 0.25)), false)
		for k in 2:
			batch.box(black, Vector3(0.03, 0.002, 0.002), at.call(side * 0.062, 0.262 - k * 0.012, -0.078, Basis(Vector3.BACK, side * (0.1 - k * 0.2))), false)
	batch.box(red, Vector3(0.012, 0.009, 0.008), at.call(0.0, 0.27, -0.094), false)
	batch.rod(white, 0.027 * size, foot + Vector3(-0.09, 0.17, -0.03) * size, foot + Vector3(-0.112, 0.34, -0.055) * size, true)
	batch.bevel_box(white, Vector3(0.056, 0.05, 0.05), at.call(-0.112, 0.355, -0.06), 0.016, false)
	batch.rod(white, 0.026 * size, foot + Vector3(0.08, 0.17, -0.05) * size, foot + Vector3(0.05, 0.1, -0.1) * size, true)


## Behind him, floor to lintel: tins, boxes, darumas, and bottles he won't discuss.
static func _shelves(batch: MeshBatch, shop: Node3D, rng: RandomNumberGenerator) -> void:
	var left := TengokuParlour.LEFT + 0.06
	var right := ROOM_X - 0.1
	var z := Shop.DEPTH - 0.24
	var wood := BoozerKit.wood(Color(0.26, 0.19, 0.16), 0.85)
	var wide := right - left
	var mid := (left + right) / 2.0
	batch.box(TengokuKit.enamel(Color(0.2, 0.03, 0.05)), Vector3(wide, 3.2, 0.03), _at(Vector3(mid, 1.6, Shop.DEPTH - 0.02)), false)
	batch.add_solid(Vector3(wide, 2.6, 0.42), _at(Vector3(mid, 1.3, z)))
	for i in 5:
		batch.box(wood, Vector3(0.045, 2.75, 0.42), _at(Vector3(left + wide * i / 4.0, 1.37, z)), false)
	var tones: Array[Color] = [Color(0.26, 0.07, 0.05), Color(0.34, 0.24, 0.1), Color(0.13, 0.18, 0.19), Color(0.42, 0.37, 0.28), Color(0.18, 0.16, 0.14), Color(0.15, 0.2, 0.12)]
	for row in 6:
		var y := 0.12 + row * 0.52
		batch.box(wood, Vector3(wide, 0.035, 0.42), _at(Vector3(mid, y, z)), false)
		if row == 5:
			continue
		if row in [2, 4]:
			batch.box(MegablockKit.glow(Color(1.0, 0.5, 0.2), 0.35), Vector3(wide - 0.1, 0.012, 0.016), _at(Vector3(mid, y + 0.47, z - 0.18)), false)
		for bay in 4:
			var x0 := left + wide * bay / 4.0 + 0.06
			var span := wide / 4.0 - 0.12
			match (row * 2 + bay) % 5:
				0:
					BoozerKit.bottles(batch, Vector3(x0 + 0.05, y + 0.018, z - 0.05), span - 0.1, 9, rng)
				1:
					for k in 4:
						_daruma(batch, Vector3(x0 + 0.12 + k * span / 4.0, y + 0.018, z - 0.04), rng.randf_range(0.8, 1.15))
				2:
					for k in 10:
						batch.cylinder(TengokuKit.enamel(tones[(k / 5 + row) % 6]), 0.042, 0.12, _at(Vector3(x0 + 0.06 + (k % 5) * 0.15, y + 0.08 + (k / 5) * 0.122, z - 0.04)), true, false, 12)
				3:
					var x := x0
					while x < x0 + span - 0.1:
						var size := Vector3(rng.randf_range(0.1, 0.2), rng.randf_range(0.16, 0.38), 0.2)
						batch.box(TengokuKit.enamel(tones[rng.randi() % 6]), size, _at(Vector3(x + size.x / 2.0, y + 0.018 + size.y / 2.0, z - 0.02)), false)
						batch.box(MegablockKit.flat(Color(0.46, 0.4, 0.3), 0.95), Vector3(size.x * 0.7, size.y * 0.3, 0.004), _at(Vector3(x + size.x / 2.0, y + 0.018 + size.y * 0.55, z - 0.122)), false)
						x += size.x + 0.015
				4:
					# Nobody's won enough to need this one filled.
					batch.box(TengokuKit.rust(), Vector3(0.3, 0.2, 0.24), _at(Vector3(x0 + 0.3, y + 0.118, z - 0.02), Basis(Vector3.UP, 0.15)), false)
	GrimeKit.model(shop, "wall_clock", Vector3(-1.45, 3.05, Shop.DEPTH - 0.04), 180.0, 1.0, false)


static func _daruma(batch: MeshBatch, foot: Vector3, size: float) -> void:
	var at := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), foot)
	batch.lathe(TengokuKit.enamel(Color(0.32, 0.06, 0.04)), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.055, 0.004), Vector2(0.082, 0.05), Vector2(0.078, 0.1), Vector2(0.05, 0.145), Vector2(0.0, 0.158)]), at, 16)
	batch.bevel_box(MegablockKit.flat(Color(0.5, 0.42, 0.32), 0.9), Vector3(0.085, 0.056, 0.03), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1, -0.062)), 0.012, false)
	# One eye in: somebody's still waiting on their wish.
	batch.box(MegablockKit.flat(Color(0.02, 0.02, 0.02), 0.4), Vector3(0.015, 0.015, 0.005), at * Transform3D(Basis.IDENTITY, Vector3(0.02, 0.106, -0.079)), false)
	batch.box(BoozerKit.brass(), Vector3(0.05, 0.03, 0.01), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.045, -0.08)), false)


## Ply and a steel door where the fire started. Nobody's allowed in, and
## nobody will tell you what's there.
static func _staff_room(batch: MeshBatch, shop: Node3D, rng: RandomNumberGenerator) -> void:
	var right := Shop.WIDTH / 2.0
	var wide := right - ROOM_X
	var mid := (ROOM_X + right) / 2.0
	var tall := 3.5
	var soot := MegablockKit.flat(Color(0.05, 0.045, 0.042), 0.97)
	batch.box(soot, Vector3(wide, tall, 0.1), _at(Vector3(mid, tall / 2.0, ROOM_Z)))
	batch.box(soot, Vector3(0.1, tall, Shop.DEPTH - ROOM_Z), _at(Vector3(ROOM_X, tall / 2.0, (Shop.DEPTH + ROOM_Z) / 2.0)))
	var ply: Array[Material] = [BoozerKit.wood(Color(0.3, 0.22, 0.15), 0.95), BoozerKit.wood(Color(0.24, 0.17, 0.12), 0.95), BoozerKit.wood(Color(0.11, 0.085, 0.07), 0.97)]
	var z := ROOM_Z - 0.065
	for spec: Array in [[ROOM_X + 0.3, 0.62, 0.6, 1.24, 0], [ROOM_X + 0.3, 1.9, 0.6, 1.28, 1], [ROOM_X + 1.2, 2.72, 2.35, 0.72, 0], [right - 0.36, 1.25, 0.56, 2.2, 2]]:
		batch.box(ply[spec[4]], Vector3(spec[2], spec[3], 0.025), _at(Vector3(spec[0], spec[1], z), Basis(Vector3.BACK, rng.randf_range(-0.02, 0.02))), false)
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			batch.box(FurnitureKit.gunmetal(), Vector3(0.018, 0.018, 0.012), _at(Vector3(spec[0] + corner.x * (spec[2] / 2.0 - 0.05), spec[1] + corner.y * (spec[3] / 2.0 - 0.05), z - 0.016)), false)
	# The door, newer than anything round it.
	var door := Vector3(2.75, 1.05, ROOM_Z - 0.07)
	batch.box(FurnitureKit.gunmetal(), Vector3(1.0, 2.2, 0.06), _at(door + Vector3(0.0, 0.05, 0.0)), false)
	batch.bevel_box(FurnitureKit.steel(), Vector3(0.86, 2.04, 0.06), _at(door + Vector3(0.0, 0.0, -0.03)), 0.01, false)
	batch.box(BoozerKit.brass(), Vector3(0.05, 0.16, 0.02), _at(door + Vector3(-0.34, 0.0, -0.07)), false)
	batch.rod(FurnitureKit.bright_metal(), 0.012, door + Vector3(-0.34, 0.02, -0.1), door + Vector3(-0.2, 0.02, -0.1), true)
	batch.box(TengokuKit.enamel(Color(0.5, 0.44, 0.34), 0.9), Vector3(0.6, 0.3, 0.006), _at(door + Vector3(0.0, 0.52, -0.066)), false)
	TengokuKit.lettering(shop, "立入禁止", door + Vector3(0.0, 0.57, -0.072), 180.0, 0.115, Color(0.75, 0.04, 0.04), false, false)
	BoozerKit.text(shop, "STAFF ONLY. NOTHING HERE.", door + Vector3(0.0, 0.445, -0.072), 180.0, 44, Color(0.1, 0.07, 0.07), false, 0.0008)
	# Tape across what's left of 23 and 24, and what's been swept up under them.
	var tape := MegablockKit.hazard_stripes()
	for spec: Array in [[0.95, 0.9, 1.12], [1.35, 1.38, 1.1]]:
		batch.box(tape, Vector3(0.004, 0.06, 2.05), _at(Vector3(TengokuParlour.RIGHT - 0.75 - 0.03, spec[1], 4.95), Basis(Vector3.RIGHT, 0.06 if spec[0] < 1.0 else -0.05)), false)
	for post: float in [3.93, 5.86]:
		batch.rod(FurnitureKit.gunmetal(), 0.022, Vector3(TengokuParlour.RIGHT - 0.76, 0.0, post), Vector3(TengokuParlour.RIGHT - 0.76, 1.5, post), true)
	batch.add_solid(Vector3(0.75, 1.5, 2.0), _at(Vector3(TengokuParlour.RIGHT - 0.38, 0.75, 4.9)))
	for i in 26:
		var size := rng.randf_range(0.04, 0.16)
		batch.box(soot, Vector3(size, size * 0.6, size * 1.4), _at(Vector3(rng.randf_range(2.95, 3.8), size * 0.25, rng.randf_range(5.0, 5.8)), Basis.from_euler(Vector3(rng.randf() * 0.6, rng.randf() * TAU, rng.randf() * 0.6))), false)
	GrimeKit.model(shop, "metal_trash_can", Vector3(1.95, 0.0, 5.55), 20.0, 1.0, true, "rust")
	for spec: Array in [[3.0, 2.4, ROOM_Z - 0.052, 2.4, 2.8, 180.0], [ROOM_X + 0.4, 2.6, ROOM_Z - 0.052, 1.4, 2.4, 180.0]]:
		MegablockKit.wall_decal(shop, "scorch", Vector3(spec[0], spec[1], spec[2]), Vector2(spec[3], spec[4]), spec[5])
	for spec: Array in [[4.9, 2.2, 3.4, 3.4], [3.6, 2.6, 2.0, 2.6]]:
		MegablockKit.wall_decal(shop, "scorch", Vector3(TengokuParlour.RIGHT - 0.045, spec[1], spec[0]), Vector2(spec[2], spec[3]), -90.0)
	MegablockKit.decal(shop, "scorch", Vector3(3.0, 0.016, 4.9), Vector3(2.4, 0.0, 2.6), 40.0)


static func _lights(shop: Node3D) -> void:
	# A lamp over the hatch, and one inside to see the hand by.
	for spec: Array in [["HatchLamp", Vector3(HATCH.get_center().x, 2.5, Shop.DEPTH + Shop.BACK_WALL + 0.55), Color(1.0, 0.6, 0.35), 1.5, 4.0], ["HatchGlow", Vector3(HATCH.get_center().x, 1.75, Shop.DEPTH - 0.55), Color(1.0, 0.72, 0.4), 1.4, 2.0]]:
		var light := OmniLight3D.new()
		light.name = spec[0]
		light.position = spec[1]
		light.light_color = spec[2]
		light.light_energy = spec[3]
		light.omni_range = spec[4]
		light.light_specular = 0.15
		shop.add_child(light)
