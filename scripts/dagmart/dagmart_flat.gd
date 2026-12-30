class_name DagMartFlat
extends Node3D
## Over the Dag-Mart (DagMart), up a ladder from the staff door: the loft
## where the people who look after the shop live, four bunks to three of
## them. They've furnished it out of the bins and off the shelves downstairs.
## Minato's relief, who is also called Minato, is up here frying something.
##
## Its origin is its own floor, under the shop's. It's only drawn (and lit)
## while you're up there or at the foot of the ladder.

const FLOOR := 3.5
const HEIGHT := 2.75
const SLAB := 0.14
## The hole the ladder comes up, in X and Z.
const HATCH := Rect2(2.15, 6.6, 0.95, 0.95)
const LANDING := Vector3(2.62, 0.05, 6.05)
const STOVE := Vector3(-0.6, 0.0, 7.45)

const LEFT := DagMart.LEFT
const RIGHT := DagMart.RIGHT
const FRONT := DagMart.FRONT_WALL
const BACK := DagMart.DEPTH

const WALL := Color(0.4, 0.37, 0.27)
const LAMP := Color(1.0, 0.72, 0.42)

var locker: Stash
var write_offs: Stash

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 909
	for part: Array in [["Shell", _build_shell], ["Kitchen", _build_kitchen], ["Living", _build_living], ["Wall", _build_wall], ["Washing", _build_washing], ["Stock", _build_stock]]:
		var batch := MeshBatch.new()
		(part[1] as Callable).call(batch)
		batch.build(self, part[0])
	_furnish()
	_dirty()
	_build_lights()
	_build_stashes()
	_place_relief()


## True if `at`, in the shop's space, is somewhere this can be seen from.
static func in_view(at: Vector3) -> bool:
	if at.x < LEFT - 0.5 or at.x > RIGHT + 0.5 or at.z < FRONT or at.z > BACK + 1.5:
		return false
	return at.y > 1.8 or (at.x > DagMart.HALL.x and at.z > DagMart.HALL.y)


static func _at(x: float, y: float, z: float, turn := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn), Vector3(x, y, z))


## Boards over the shop's ceiling, with a hole in them, and patched walls.
func _build_shell(batch: MeshBatch) -> void:
	var boards: Array[Material] = [DagMartKit.enamel(Color(0.27, 0.19, 0.11), 0.7), DagMartKit.enamel(Color(0.22, 0.16, 0.1), 0.7), DagMartKit.enamel(Color(0.31, 0.23, 0.14), 0.7)]
	var under := DagMartKit.enamel(Color(0.1, 0.1, 0.09))
	# The slab, in four round the hatch.
	for part: Rect2 in [
		Rect2(LEFT, FRONT, RIGHT - LEFT, HATCH.position.y - FRONT), Rect2(LEFT, HATCH.end.y, RIGHT - LEFT, BACK - HATCH.end.y),
		Rect2(LEFT, HATCH.position.y, HATCH.position.x - LEFT, HATCH.size.y), Rect2(HATCH.end.x, HATCH.position.y, RIGHT - HATCH.end.x, HATCH.size.y),
	]:
		batch.box(under, Vector3(part.size.x, SLAB, part.size.y), _at(part.get_center().x, -SLAB / 2.0 - 0.02, part.get_center().y))
		# Boards run front to back, each laid when there was one to lay.
		var x := part.position.x
		while x < part.end.x - 0.01:
			var wide := minf(0.24, part.end.x - x)
			batch.box(boards[_rng.randi() % 3], Vector3(wide - 0.008, 0.02, part.size.y), _at(x + wide / 2.0, -0.01 - _rng.randf() * 0.004, part.get_center().y), false)
			x += wide
	var mid := Vector2((LEFT + RIGHT) / 2.0, (FRONT + BACK) / 2.0)
	batch.box(DagMartKit.enamel(Color(0.24, 0.23, 0.2)), Vector3(RIGHT - LEFT, 0.2, BACK - FRONT), _at(mid.x, HEIGHT + 0.1, mid.y))
	for i in 4:
		batch.box(FurnitureKit.black_iron(), Vector3(RIGHT - LEFT, 0.16, 0.12), _at(mid.x, HEIGHT - 0.08, FRONT + 1.2 + i * 1.95), false)
	var plaster := DagMartKit.enamel(WALL)
	var dado := DagMartKit.enamel(Color(0.17, 0.2, 0.16))
	for wall: Array in [[_at(LEFT + 0.012, 0.0, mid.y, PI / 2.0), BACK - FRONT], [_at(RIGHT - 0.012, 0.0, mid.y, -PI / 2.0), BACK - FRONT], [_at(mid.x, 0.0, FRONT + 0.012), RIGHT - LEFT], [_at(mid.x, 0.0, BACK - 0.012, PI), RIGHT - LEFT]]:
		batch.box(plaster, Vector3(wall[1], HEIGHT, 0.02), (wall[0] as Transform3D) * _at(0.0, HEIGHT / 2.0, 0.0), false)
		batch.box(dado, Vector3(wall[1], 0.95, 0.012), (wall[0] as Transform3D) * _at(0.0, 0.475, 0.014), false)
	batch.add_solid(Vector3(0.1, HEIGHT, BACK - FRONT), _at(RIGHT + 0.05, HEIGHT / 2.0, mid.y))
	# Round the hatch: three rails, and grab posts where the ladder comes up.
	var rail := DagMartKit.enamel(DagMartKit.AMBER)
	var a := HATCH.position - Vector2(0.04, 0.0)
	var b := HATCH.end + Vector2(0.04, 0.04)
	for y: float in [0.5, 1.0]:
		batch.rod(rail, 0.02, Vector3(a.x, y, a.y), Vector3(a.x, y, b.y))
		batch.rod(rail, 0.02, Vector3(b.x, y, a.y), Vector3(b.x, y, b.y))
		batch.rod(rail, 0.02, Vector3(a.x, y, b.y), Vector3(b.x, y, b.y))
	for post: Vector2 in [a, Vector2(b.x, a.y), Vector2(a.x, b.y), b]:
		batch.rod(rail, 0.024, Vector3(post.x, 0.0, post.y), Vector3(post.x, 1.02, post.y))
	batch.add_solid(Vector3(b.x - a.x, 1.1, b.y - a.y), _at((a.x + b.x) / 2.0, 0.55, (a.y + b.y) / 2.0))


## A bench along the back wall: two rings, a sink, and a shelf of what
## wouldn't sell.
func _build_kitchen(batch: MeshBatch) -> void:
	var z := BACK - 0.32
	var x := -1.0
	var long := 3.4
	batch.box(DagMartKit.enamel(Color(0.3, 0.33, 0.28)), Vector3(long, 0.84, 0.56), _at(x, 0.42, z))
	batch.box(FurnitureKit.steel(), Vector3(long + 0.06, 0.04, 0.62), _at(x, 0.87, z), false)
	for i in 5:
		batch.box(DagMartKit.enamel(Color(0.36, 0.38, 0.32)), Vector3(0.6, 0.7, 0.02), _at(x - long / 2.0 + 0.38 + i * 0.66, 0.44, z - 0.29), false)
		batch.box(FurnitureKit.bright_metal(), Vector3(0.14, 0.02, 0.03), _at(x - long / 2.0 + 0.38 + i * 0.66, 0.72, z - 0.31), false)
	# The rings: one red, one that isn't.
	batch.bevel_box(DagMartKit.enamel(Color(0.12, 0.12, 0.11)), Vector3(0.7, 0.08, 0.4), _at(STOVE.x, 0.93, z), 0.015, false)
	for k in 2:
		batch.cylinder(MegablockKit.glow(Color(1.0, 0.22, 0.05), 2.2) if k == 0 else FurnitureKit.black_iron(), 0.12, 0.012, _at(STOVE.x + 0.17 - k * 0.34, 0.976, z))
	batch.cylinder(FurnitureKit.black_iron(), 0.14, 0.05, _at(STOVE.x + 0.17, 1.005, z))
	batch.rod(FurnitureKit.black_iron(), 0.012, Vector3(STOVE.x + 0.24, 1.01, z - 0.1), Vector3(STOVE.x + 0.42, 1.05, z - 0.26))
	# The sink.
	batch.box(DagMartKit.enamel(Color(0.05, 0.05, 0.045)), Vector3(0.5, 0.012, 0.36), _at(-2.15, 0.893, z), false)
	batch.rod(FurnitureKit.bright_metal(), 0.014, Vector3(-2.15, 0.89, z + 0.2), Vector3(-2.15, 1.16, z + 0.2))
	batch.rod(FurnitureKit.bright_metal(), 0.014, Vector3(-2.15, 1.16, z + 0.2), Vector3(-2.15, 1.14, z + 0.02))
	# Downstairs' write-offs, on two shelves.
	for k in 2:
		var y := 1.5 + k * 0.4
		batch.box(boards_color(), Vector3(long, 0.025, 0.24), _at(x, y - 0.013, BACK - 0.14), false)
		var cells: Array[Vector2i] = []
		for c in 8:
			cells.append(Vector2i(c, 5 if k == 0 else 6))
		DagMartKit.stock_shelf(batch, _rng, _at(x + long / 2.0, y, BACK - 0.26, PI), long, cells, 0.4, 2, false, false)
	batch.box(MegablockKit.glow(LAMP, 1.4), Vector3(0.7, 0.03, 0.05), _at(-0.6, 1.44, BACK - 0.2), false)


static func boards_color() -> Material:
	return DagMartKit.enamel(Color(0.3, 0.21, 0.12), 0.7)


## A low table made of a door, cushions, and the evening's empties.
func _build_living(batch: MeshBatch) -> void:
	var table := Vector3(-0.35, 0.0, 3.6)
	batch.box(boards_color(), Vector3(1.5, 0.05, 0.8), _at(table.x, 0.36, table.z))
	batch.box(DagMartKit.enamel(DagMartKit.AMBER), Vector3(1.5, 0.02, 0.12), _at(table.x, 0.388, table.z + 0.22), false)
	for x: float in [-0.6, 0.6]:
		batch.box(DagMartKit.enamel(DagMartKit.OX), Vector3(0.26, 0.33, 0.42), _at(table.x + x, 0.165, table.z), false)
	for cushion: Array in [[Vector3(-0.8, 0.05, 2.75), Color(0.5, 0.1, 0.06), 0.2], [Vector3(0.3, 0.05, 2.8), Color(0.2, 0.26, 0.34), -0.3], [Vector3(-0.3, 0.05, 4.5), Color(0.55, 0.34, 0.08), 0.1]]:
		batch.bevel_box(FurnitureKit.cloth(cushion[1]), Vector3(0.52, 0.1, 0.52), Transform3D(Basis(Vector3.UP, cushion[2]), cushion[0]), 0.045, false)
	for i in 9:
		var cell := Vector2i(_rng.randi() % 8, [0, 0, 1, 5][_rng.randi() % 4])
		DagMartKit.product(batch, cell, _at(table.x + _rng.randf_range(-0.65, 0.65), 0.39, table.z + _rng.randf_range(-0.3, 0.15), PI + _rng.randf_range(-0.8, 0.8)))
	for i in 3:
		DagMartKit.product(batch, Vector2i(i * 2, 2), Transform3D(Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, -PI / 2.0), Vector3(table.x - 0.45 + i * 0.42, 0.44, table.z + 0.1)))
	# And on the floor, all round it.
	for i in 14:
		var cell := Vector2i(_rng.randi() % 8, _rng.randi() % 7)
		DagMartKit.product(batch, cell, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, -PI / 2.0), Vector3(_rng.randf_range(-2.3, 2.6), 0.005 + DagMartKit.size_of(cell).z, _rng.randf_range(1.2, 6.2))))
	# A bar heater, and a box for the television.
	batch.bevel_box(FurnitureKit.steel(), Vector3(0.7, 0.42, 0.14), _at(1.35, 0.27, 2.2, -PI / 2.0 - 0.3), 0.02, false)
	for y: float in [0.2, 0.34]:
		var turn := Basis(Vector3.UP, -PI / 2.0 - 0.3)
		batch.rod(MegablockKit.glow(Color(1.0, 0.32, 0.07), 2.6), 0.014, Vector3(1.35, y, 2.2) + turn * Vector3(-0.28, 0.0, 0.085), Vector3(1.35, y, 2.2) + turn * Vector3(0.28, 0.0, 0.085))
	batch.box(DagMartKit.enamel(Color(0.42, 0.3, 0.17)), Vector3(0.8, 0.5, 0.5), _at(-0.3, 0.25, FRONT + 0.35))


## Employees of the month. It's been a strong year for Minato.
func _build_wall(batch: MeshBatch) -> void:
	for i in 9:
		var at := _at(RIGHT - 0.05, 1.98 - (i / 5) * 0.62, 1.5 + (i % 5) * 0.62 + (0.31 if i >= 5 else 0.0), -PI / 2.0) * Transform3D(Basis(Vector3.BACK, _rng.randf_range(-0.05, 0.05)), Vector3.ZERO)
		batch.box(FurnitureKit.black_iron(), Vector3(0.42, 0.56, 0.02), at, false)
		DagMartKit.sign_quad(batch, "hiring", 0.36, at * _at(0.0, 0.0, 0.013))
	DagMartKit.sign_quad(batch, "rota", 0.62, _at(1.55, 1.7, BACK - 0.03, PI))
	DagMartKit.sign_quad(batch, "overtime", 0.6, _at(LEFT + 0.03, 1.7, 5.55, PI / 2.0))
	# The back of the billboard comes through where the wall's thin.
	batch.box(MegablockKit.glow(Color(1.0, 0.6, 0.2), 0.55), Vector3(1.9, 0.5, 0.012), _at(-1.75, 2.0, FRONT + 0.03), false)
	for k in 6:
		batch.box(FurnitureKit.black_iron(), Vector3(0.05, 0.56, 0.03), _at(-2.7 + k * 0.38, 2.0, FRONT + 0.04), false)
	for y: float in [1.74, 2.26]:
		batch.box(FurnitureKit.black_iron(), Vector3(2.0, 0.05, 0.03), _at(-1.75, y, FRONT + 0.04), false)


## Uniforms, drying since they were wet.
func _build_washing(batch: MeshBatch) -> void:
	WashingLine.hang(batch, Vector3(LEFT + 0.1, 2.5, 6.0), Vector3(-1.5, 2.5, 5.7), _rng, 0.1, 0.9)
	WashingLine.hang(batch, Vector3(1.15, 2.5, FRONT + 0.1), Vector3(RIGHT - 0.1, 2.5, 3.2), _rng, 0.14, 0.75)


## What the shop couldn't shift, along the walls and over the beds, and the
## signs that came down with it.
func _build_stock(batch: MeshBatch) -> void:
	var board := boards_color()
	# Shelves on brackets: [where, how long, which rows of the sheet].
	for shelf: Array in [
		[_at(LEFT + 0.14, 2.02, 3.95, PI / 2.0), 1.7, [0, 4]], [_at(LEFT + 0.14, 1.9, 6.75, PI / 2.0), 1.2, [6, 1]], [_at(LEFT + 0.14, 1.5, 6.75, PI / 2.0), 1.2, [5, 3]],
		[_at(0.55, 1.75, FRONT + 0.14), 1.3, [1, 3]], [_at(0.55, 2.15, FRONT + 0.14), 1.3, [4, 0]],
	]:
		var on: Transform3D = shelf[0]
		var long: float = shelf[1]
		batch.box(board, Vector3(long, 0.025, 0.26), on * _at(0.0, -0.013, 0.0), false)
		for x: float in [-long / 2.0 + 0.12, long / 2.0 - 0.12]:
			batch.box(FurnitureKit.black_iron(), Vector3(0.025, 0.16, 0.2), on * _at(x, -0.1, -0.02), false)
		var cells: Array[Vector2i] = []
		for row: int in shelf[2]:
			for c in 4:
				cells.append(Vector2i((c * 3 + row) % 8, row))
		DagMartKit.stock_shelf(batch, _rng, on * _at(-long / 2.0, 0.0, 0.11), long, cells, 0.35, 2, false, false)
	# Cartons, stacked till they lean.
	var card: Array[Material] = [DagMartKit.enamel(Color(0.42, 0.3, 0.17)), DagMartKit.enamel(Color(0.36, 0.25, 0.14)), DagMartKit.enamel(DagMartKit.AMBER)]
	for stack: Array in [[Vector2(RIGHT - 0.35, 4.15), 5], [Vector2(RIGHT - 0.33, 3.6), 3], [Vector2(LEFT + 0.4, 5.55), 3], [Vector2(-2.35, FRONT + 0.35), 2], [Vector2(1.35, 7.95), 4]]:
		var y := 0.0
		for k in int(stack[1]):
			var size := Vector3(_rng.randf_range(0.42, 0.54), _rng.randf_range(0.26, 0.36), _rng.randf_range(0.4, 0.5))
			var foot := _at((stack[0] as Vector2).x + _rng.randf_range(-0.03, 0.03), y, (stack[0] as Vector2).y + _rng.randf_range(-0.03, 0.03), _rng.randf_range(-0.12, 0.12))
			batch.box(card[_rng.randi() % 3], size, foot * _at(0.0, size.y / 2.0, 0.0), k == 0)
			batch.box(MegablockKit.flat(Color(0.5, 0.42, 0.28), 0.5), Vector3(size.x + 0.003, 0.002, 0.06), foot * _at(0.0, size.y + 0.001, 0.0), false)
			y += size.y
	# Dead signs from the front, propped where they'd fit. One still works.
	DagMartKit.sign_box(batch, "drinks", 1.9, 0.09, _at(RIGHT - 0.1, 2.4, 5.5, -PI / 2.0), 0.9)
	DagMartKit.sign_box(batch, "closed", 0.8, 0.07, _at(LEFT + 0.32, 0.2, 7.9, PI / 2.0) * Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3.ZERO))
	for bill: Array in [["rice", _at(LEFT + 0.03, 1.62, 4.9, PI / 2.0), 0.5], ["law", _at(-3.05, 1.7, BACK - 0.03, PI), 0.5], ["rice", _at(-0.35, 1.9, FRONT + 0.03), 0.44], ["overtime", _at(2.9, 1.75, FRONT + 0.03), 0.5], ["law", _at(3.35, 1.75, FRONT + 0.03), 0.42]]:
		DagMartKit.sign_quad(batch, bill[0], bill[2], (bill[1] as Transform3D) * Transform3D(Basis(Vector3.BACK, _rng.randf_range(-0.06, 0.06)), Vector3.ZERO))
	# A string of bulbs out of a Christmas nobody can place.
	var colors: Array[Color] = [Color(1.0, 0.25, 0.12), Color(1.0, 0.75, 0.3), Color(0.2, 0.9, 0.75)]
	var from := Vector3(LEFT + 0.08, 2.55, FRONT + 0.2)
	for i in 26:
		var t := i / 25.0
		var at := from + Vector3(0.0, -0.22 * absf(sin(t * TAU * 1.5)), t * 5.2)
		if i > 0:
			batch.rod(FurnitureKit.black_iron(), 0.004, from + Vector3(0.0, -0.22 * absf(sin((i - 1) / 25.0 * TAU * 1.5)), (i - 1) / 25.0 * 5.2), at)
		if _rng.randf() < 0.8:
			batch.box(MegablockKit.glow(colors[i % 3], 2.4), Vector3(0.022, 0.035, 0.022), Transform3D(Basis.IDENTITY, at + Vector3.DOWN * 0.02), false)


func _furnish() -> void:
	for bed: Array in [[1.75, Color(0.45, 0.26, 0.09)], [4.1, Color(0.24, 0.28, 0.34)]]:
		FurnitureKit.bunk(self, Vector3(LEFT + 0.55, 0.0, bed[0]), 0.0, bed[1], true)
	FurnitureKit.locker_bank(self, Vector3(RIGHT - 0.28, 0.0, 5.2), -90.0, 3, Color(0.42, 0.24, 0.08))
	FurnitureKit.rug(self, Vector3(-0.35, 0.0, 3.6), Vector2(2.9, 2.6), 3.0, Color(0.33, 0.1, 0.07), Color(0.6, 0.4, 0.14))
	GrimeKit.model(self, "Television_01", Vector3(-0.3, 0.5, FRONT + 0.35), 0.0, 1.0, false)
	GrimeKit.model(self, "sofa_02", Vector3(2.7, 0.0, 1.05), -12.0)
	GrimeKit.model(self, "pot_enamel_01", Vector3(STOVE.x - 0.17, 0.98, BACK - 0.32), 40.0, 1.0, false)
	for box: Array in [["cardboard_box_01", Vector3(-3.2, 0.0, 7.95), 10.0], ["cardboard_box_01", Vector3(3.55, 0.0, 7.0), -8.0], ["plastic_crate_03", Vector3(3.5, 0.0, 7.9), 5.0], ["plastic_crate_03", Vector3(3.5, 0.32, 7.9), -9.0], ["trashbag", Vector3(1.7, 0.0, 7.6), 60.0], ["trashbag", Vector3(-3.3, 0.0, 6.6), 10.0]]:
		GrimeKit.model(self, box[0], box[1], box[2], 0.9 if box[0] == "trashbag" else 1.0, (box[1] as Vector3).y == 0.0)
	GrimeKit.model(self, "SchoolChair_01", Vector3(1.55, 0.0, 6.75), 120.0)
	for thing: Array in [["plastic_monobloc_chair_01", Vector3(1.0, 0.0, 4.75), 200.0], ["plastic_jerrycan", Vector3(0.95, 0.0, 7.95), 20.0], ["street_rat", Vector3(-2.75, 0.0, 6.55), 130.0], ["wicker_basket_01", Vector3(-2.35, 0.0, 5.35), 40.0], ["bleach_bottle", Vector3(-2.45, 0.89, BACK - 0.2), 15.0], ["wall_clock", Vector3(2.3, 2.3, FRONT + 0.05), 0.0]]:
		GrimeKit.model(self, thing[0], thing[1], thing[2], 1.0, false)
	GrimeKit.vent(self, Vector3(0.6, 2.2, BACK - 0.03), 180.0, true, 0.6)
	GrimeKit.pipe_run(self, Vector3(LEFT + 0.1, 2.5, BACK - 0.15), Vector3(RIGHT - 0.1, 2.5, BACK - 0.15), 0.06)
	GrimeKit.cable_run(self, Vector3(LEFT + 0.1, HEIGHT - 0.2, 2.4), Vector3(RIGHT - 0.1, HEIGHT - 0.2, 3.4), 0.3, 3)


func _dirty() -> void:
	for stain: Array in [
		["leak", Vector3(LEFT + 0.03, 1.5, 6.9), Vector2(1.5, 2.3), 90.0], ["water_mould", Vector3(LEFT + 0.03, 0.8, 7.6), Vector2(1.4, 1.4), 90.0], ["leak", Vector3(RIGHT - 0.03, 1.5, 7.3), Vector2(1.6, 2.3), -90.0],
		["scorch", Vector3(-0.6, 1.25, BACK - 0.03), Vector2(1.8, 1.0), 180.0], ["leak", Vector3(2.6, 1.5, BACK - 0.03), Vector2(1.5, 2.3), 180.0], ["water_mould", Vector3(3.3, 1.2, FRONT + 0.03), Vector2(1.2, 1.8), 0.0],
		["leak", Vector3(1.1, 1.6, FRONT + 0.03), Vector2(1.4, 2.1), 0.0], ["dirt", Vector3(LEFT + 0.03, 0.7, 3.0), Vector2(2.6, 1.3), 90.0],
		["den_tally", Vector3(LEFT + 0.03, 2.1, 1.7), Vector2(1.5, 0.5), 90.0],  # The month in fives, by the bunks.
	]:
		GrimeKit.decal(self, stain[0], stain[1], stain[2], stain[3], true)
	for stain: Array in [
		["dirt", Vector3(2.4, 0.0, 5.3), Vector2(2.2, 1.8), 10.0], ["oil", Vector3(-0.6, 0.0, 7.3), Vector2(2.2, 1.2), 0.0], ["dirt", Vector3(1.4, 0.0, 3.6), Vector2(1.6, 3.0), 5.0],
		["dirt", Vector3(-1.6, 0.0, 6.2), Vector2(2.6, 1.6), 90.0], ["puddle", Vector3(-2.6, 0.0, 7.1), Vector2(1.3, 0.9), 20.0],
	]:
		GrimeKit.decal(self, stain[0], stain[1], stain[2], stain[3])
	GrimeKit.litter(self, Vector3(1.2, 0.0, 4.6), 1.6, 18, 91)
	GrimeKit.litter(self, Vector3(-1.4, 0.0, 6.6), 1.3, 14, 92)


func _build_lights() -> void:
	var flex := MeshBatch.new()
	for hung: Array in [[Vector3(-0.35, 1.95, 3.6), 0.42, Color(1.0, 0.45, 0.2)], [Vector3(0.35, 2.2, 7.2), 0.3, Color(1.0, 0.7, 0.4)], [Vector3(2.55, 2.2, 5.0), 0.3, Color(1.0, 0.5, 0.25)]]:
		BoozerKit.lantern(self, hung[0], hung[1], hung[2])
		flex.rod(FurnitureKit.black_iron(), 0.006, hung[0], Vector3((hung[0] as Vector3).x, HEIGHT, (hung[0] as Vector3).z))
	flex.build(self, "Flex", false)
	for lamp: Array in [
		["LanternLight", Vector3(-0.35, 1.75, 3.6), LAMP, 3.0, 6.5, PracticalLight.Kind.STEADY],
		["StoveLight", Vector3(-0.4, 1.9, 7.0), LAMP, 2.0, 4.2, PracticalLight.Kind.STEADY],
		["HeaterLight", Vector3(1.0, 0.4, 2.3), Color(1.0, 0.36, 0.1), 0.9, 2.6, PracticalLight.Kind.STEADY],
		["ScreenLight", Vector3(-0.3, 0.95, 1.3), Color(0.55, 0.75, 1.0), 1.0, 3.2, PracticalLight.Kind.NEON],
		["HatchLight", Vector3(3.2, 2.1, 5.5), Color(0.6, 0.9, 0.95), 1.7, 4.2, PracticalLight.Kind.NEON],
	]:
		var light := OmniLight3D.new()
		light.name = lamp[0]
		light.position = lamp[1]
		light.light_color = lamp[2]
		light.light_energy = lamp[3]
		light.omni_range = lamp[4]
		light.light_specular = 0.2
		add_child(light)
		PracticalLight.make(light, lamp[5])


func _build_stashes() -> void:
	locker = _stash("staff locker", {"imperial_kin": 9, "kaff_can": 1, "bandage_roll": 1, "batteries": 2}, "Three lockers, all labelled MINATO. This one has a padlock on it, so it's got something in it.", Vector3(RIGHT - 0.45, 0.0, 4.95), true)
	write_offs = _stash("write-offs", {"mystery_rice": 3, "dag_bento": 2, "overtime_can": 1}, "A box marked BIN THESE. Under that, in the same hand: later.", Vector3(-2.85, 0.0, 7.55), false)
	for notice: Array in [
		["Look at the photographs", "EMPLOYEE OF THE MONTH. Minato, Minato, Minato. In March it's a mop, in the cap.", Vector3(RIGHT - 0.6, 0.0, 2.75), Vector3(0.9, 2.2, 2.6)],
		["Look at the bunks", "Four beds and three names, all of them Minato. The bottom one by the ladder's never been slept in: it's still got the wrapper on.", Vector3(LEFT + 1.2, 0.0, 2.9), Vector3(0.8, 2.0, 3.2)],
		["Look through the slats", "The back of the big bento on the billboard. Warm, for once. Past it you can see most of the concourse, and the tops of two helmets.", Vector3(-1.75, 0.0, FRONT + 0.6), Vector3(1.6, 2.2, 0.9)],
	]:
		var spot := AreaDoor.new()
		spot.name = (notice[0] as String).to_pascal_case()
		spot.label = notice[0]
		spot.locked_message = notice[1]
		spot.position = notice[2]
		spot.size = notice[3]
		add_child(spot)


func _stash(label: String, contents: Dictionary, description: String, pos: Vector3, locked: bool) -> Stash:
	var stash := Stash.new()
	stash.name = label.to_pascal_case()
	stash.label = label
	stash.contents = contents
	stash.description = description
	stash.locked = locked
	stash.position = pos
	add_child(stash)
	return stash


func _place_relief() -> void:
	var spot := Marker3D.new()
	spot.name = "Relief"
	spot.position = STOVE + Vector3(0.17, 0.05, 0.0)
	spot.set_meta("task", "dagmart_flat")
	add_child(spot)
	spot.set_meta("face", to_global(Vector3(STOVE.x + 0.17, 1.2, BACK)))
	spot.add_to_group(Townsfolk.SPOT_GROUP)
