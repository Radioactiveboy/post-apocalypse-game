class_name NoodleStall
extends Node3D
## Ozzo's street-food counter in the atrium, still trading: a ramen yatai
## under a tiled roof with upswept corners, its name standing on the ridge in
## neon. Red lacquered posts, a split curtain over the counter, paper
## lanterns along the eaves, menu slips on the tiled kitchen wall, banners
## either side and a lucky cat by the till. Faces +Z, toward the fountain;
## the cook works between the counter and the range. Megablock places it, and
## sets the café tables out in front.
##
## Ozzo pulls shutters down over the counter and both open ends at curfew
## (ShopHours), and takes the curtain in with him.
##
## The Japanese is in BoozerKit's fonts, which hold only the characters in
## use: run tools/ui/boozer_fonts.py after writing new ones here.

const LACQUER := Color(0.46, 0.05, 0.035)
const CREAM := Color(0.95, 0.86, 0.7)
const INK := Color(0.07, 0.03, 0.02)
const GLAZE := Color(0.17, 0.25, 0.24)
const CLOTH := Color(0.45, 0.035, 0.03)
## Where the posts stand, either side of the middle, and front and back.
const POST_X := 2.35
const POST_Z := Vector2(-1.25, 1.05)
## The roof: half its width, the overhang from the ridge, and its heights.
const EAVE_X := 3.05
const EAVE_Z := 1.95
const EAVE_Y := 3.28
const RIDGE_Y := 4.35
## How far the corners sweep up.
const UPSWEEP := 0.3
const TILE_COLUMNS := 27
const ROOF_STEPS := 6
## The board across the front, which boxes the shutter's housing in.
const FASCIA_Z := 1.27
const FASCIA := Vector2(2.72, 3.2)
const COUNTER_TOP := 1.09

var hours: ShopHours

var _rng := RandomNumberGenerator.new()
var _iron: Material
var _lacquer: Material
var _dark_wood: Material
var _pale_wood: Material
var _tiles: Material
## The curtain, the open sign and the counter's light: out while he's trading.
var _trading: Node3D


func _ready() -> void:
	_rng.seed = 811
	_iron = FurnitureKit.black_iron()
	_lacquer = MegablockKit.flat(LACQUER, 0.45)
	_dark_wood = BoozerKit.wood(Color(0.62, 0.52, 0.48), 0.6)
	_pale_wood = BoozerKit.wood(Color(1.0, 0.95, 0.85), 0.45)
	_tiles = MegablockKit.flat(GLAZE, 0.42)
	_build_frame()
	_build_roof()
	_build_counter()
	_build_kitchen()
	_build_signs()
	_build_curtain()
	_build_street()
	_build_lights()
	_build_shutters()


# --- The building ----------------------------------------------------------

## The kitchen wall and its short ends, the posts, and the boards that close
## in the shutter housings.
func _build_frame() -> void:
	var batch := MeshBatch.new()
	var concrete := FurnitureKit.cast_concrete()
	batch.bevel_box(concrete, Vector3(5.0, 3.3, 0.3), _at(0.0, 1.65, -1.5), 0.05)
	batch.quad(BoozerKit.tiles(Color(0.72, 0.8, 0.72)), Vector2(4.5, 2.0), _at(0.0, 1.55, -1.342))
	batch.box_at(_lacquer, Vector3(4.5, 0.05, 0.03), Vector3(0.0, 2.57, -1.335), false)
	for side: float in [-1.0, 1.0]:
		batch.bevel_box(concrete, Vector3(0.28, 2.6, 1.2), _at(side * 2.45, 1.3, -0.85), 0.05)
		# Planks outside, over the concrete.
		batch.box_at(_dark_wood, Vector3(0.04, 2.5, 1.24), Vector3(side * 2.61, 1.28, -0.85), false)
		for y: float in [0.5, 1.9]:
			batch.box_at(_dark_wood, Vector3(0.03, 0.08, 1.26), Vector3(side * 2.64, y, -0.85), false)
	# The back, seen from the north concourse: planks between battens.
	batch.box_at(_dark_wood, Vector3(5.1, 3.2, 0.04), Vector3(0.0, 1.62, -1.67), false)
	for i in 6:
		batch.box_at(_dark_wood, Vector3(0.09, 3.2, 0.04), Vector3(-2.5 + i, 1.62, -1.7), false)
	for x: float in [-POST_X, POST_X]:
		for z: float in [POST_Z.x, POST_Z.y]:
			batch.bevel_box(_lacquer, Vector3(0.15, 3.2, 0.15), _at(x, 1.6, z), 0.02, z > 0.0)
			batch.bevel_box(_iron, Vector3(0.19, 0.28, 0.19), _at(x, 0.14, z), 0.012, false)
	# Beams run out past the posts, front and back, as on a gate.
	for z: float in [FASCIA_Z - 0.07, POST_Z.x - 0.52]:
		batch.bevel_box(_lacquer, Vector3(5.7, 0.15, 0.13), _at(0.0, FASCIA.y + 0.05, z), 0.02, false)
	batch.box_at(_dark_wood, Vector3(5.24, FASCIA.y - FASCIA.x, 0.05), Vector3(0.0, (FASCIA.x + FASCIA.y) / 2.0, FASCIA_Z), false)
	batch.bevel_box(_lacquer, Vector3(5.3, 0.06, 0.09), _at(0.0, FASCIA.x, FASCIA_Z), 0.012, false)
	for side: float in [-1.0, 1.0]:
		batch.box_at(_dark_wood, Vector3(0.05, 0.6, 1.62), Vector3(side * 2.8, 2.88, 0.46), false)
		# Up into the gable.
		batch.bevel_box(_lacquer, Vector3(0.12, 0.13, 3.3), _at(side * 2.72, FASCIA.y + 0.1, -0.05), 0.02, false)
		batch.bevel_box(_lacquer, Vector3(0.12, 0.95, 0.12), _at(side * 2.72, 3.78, 0.0), 0.02, false)
	# Paper lit from inside, between the front beam and the roof.
	BoozerKit.lattice(batch, _at(0.0, 3.41, FASCIA_Z - 0.09), Vector2(5.2, 0.2), Color(0.75, 0.3, 0.09), _iron, 17)
	batch.build(self, "Frame")


## Where the roof's surface is: `x` along the ridge, `t` from the eave (0) to
## the ridge (1), on the front (`side` 1) or the back (-1).
static func roof_point(x: float, t: float, side: float) -> Vector3:
	# Steeper toward the ridge, and sweeping up at the corners.
	var rise := (RIDGE_Y - EAVE_Y) * (0.55 * t + 0.45 * t * t)
	var sweep := UPSWEEP * pow(absf(x) / EAVE_X, 4.0) * (1.0 - t)
	return Vector3(x, EAVE_Y + rise + sweep, side * EAVE_Z * (1.0 - t))


func _build_roof() -> void:
	var batch := MeshBatch.new()
	var gap := EAVE_X * 2.0 / TILE_COLUMNS
	var radius := gap * 0.34
	for side: float in [-1.0, 1.0]:
		for column in TILE_COLUMNS:
			var left := -EAVE_X + column * gap
			for step in ROOF_STEPS:
				var t0 := float(step) / ROOF_STEPS
				var t1 := float(step + 1) / ROOF_STEPS
				# The pan tiles, and boards on the underside.
				var a := roof_point(left, t0, side)
				var b := roof_point(left + gap, t0, side)
				var c := roof_point(left + gap, t1, side)
				var d := roof_point(left, t1, side)
				_face(batch, _tiles, [a, b, c, d], Vector3.UP)
				var under := Vector3(0.0, -0.05, 0.0)
				_face(batch, _dark_wood, [a + under, b + under, c + under, d + under], Vector3.DOWN)
			_cover_tiles(batch, left, side, radius)
			# The edge of the eave, closed with a board.
			var from := roof_point(left, 0.0, side)
			var to := roof_point(left + gap, 0.0, side)
			var drop := Vector3(0.0, -0.09, 0.0)
			_face(batch, _dark_wood, [from + drop, to + drop, to, from], Vector3(0.0, 0.0, side))
			if column % 2 == 0:
				var inner := roof_point(left, 0.45, side)
				var rafter := Vector3(0.0, -0.09, 0.0)
				batch.rod(_lacquer, 0.03, from + rafter + Vector3(0.0, 0.0, -side * 0.06), inner + rafter, true)
		_cover_tiles(batch, EAVE_X, side, radius)
		# Bargeboards up the gable ends.
		for end: float in [-1.0, 1.0]:
			for step in ROOF_STEPS:
				var a := roof_point(end * EAVE_X, float(step) / ROOF_STEPS, side)
				var b := roof_point(end * EAVE_X, float(step + 1) / ROOF_STEPS, side)
				var drop := Vector3(0.0, -0.17, 0.0)
				for out: float in [-1.0, 1.0]:
					var shift := Vector3(out * 0.025, 0.0, 0.0)
					_face(batch, _lacquer, [a + drop + shift, b + drop + shift, b + shift, a + shift], Vector3(out, 0.0, 0.0))
				_face(batch, _lacquer, [a + drop + Vector3(-0.025, 0.0, 0.0), a + drop + Vector3(0.025, 0.0, 0.0), b + drop + Vector3(0.025, 0.0, 0.0), b + drop + Vector3(-0.025, 0.0, 0.0)], Vector3.DOWN)
	# The ridge: courses of tile, a round cap, and a horned tile at each end.
	batch.bevel_box(_tiles, Vector3(EAVE_X * 2.0 - 0.1, 0.12, 0.3), _at(0.0, RIDGE_Y + 0.05, 0.0), 0.015, false)
	batch.bevel_box(_tiles, Vector3(EAVE_X * 2.0 - 0.04, 0.09, 0.22), _at(0.0, RIDGE_Y + 0.155, 0.0), 0.015, false)
	batch.rod(_tiles, 0.085, Vector3(-EAVE_X, RIDGE_Y + 0.23, 0.0), Vector3(EAVE_X, RIDGE_Y + 0.23, 0.0), true)
	var horned := PackedVector2Array([Vector2(-0.24, -0.12), Vector2(0.24, -0.12), Vector2(0.2, 0.18), Vector2(0.27, 0.46), Vector2(0.1, 0.32), Vector2(-0.1, 0.32), Vector2(-0.27, 0.46), Vector2(-0.2, 0.18)])
	for end: float in [-1.0, 1.0]:
		batch.prism(_tiles, horned, 0.1, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(end * (EAVE_X + 0.03), RIDGE_Y + 0.12, 0.0)), false)
	batch.build(self, "Roof")


## One column of round tiles down the slope, over the joint at `x`, with a
## round end tile at the eave.
func _cover_tiles(batch: MeshBatch, x: float, side: float, radius: float) -> void:
	const FACETS := 4
	for step in ROOF_STEPS:
		var low := roof_point(x, float(step) / ROOF_STEPS, side)
		var high := roof_point(x, float(step + 1) / ROOF_STEPS, side)
		# Each tile is a touch wider at its lower end, so the courses show.
		for facet in FACETS:
			var a := PI * facet / FACETS
			var b := PI * (facet + 1) / FACETS
			var out_a := Vector3(cos(a), sin(a), 0.0)
			var out_b := Vector3(cos(b), sin(b), 0.0)
			_face(batch, _tiles, [low + out_a * radius * 1.14, low + out_b * radius * 1.14, high + out_b * radius * 0.92, high + out_a * radius * 0.92], out_a + out_b)
	batch.cylinder(_tiles, radius * 1.3, 0.05, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), roof_point(x, 0.0, side) + Vector3(0.0, 0.0, side * 0.01)))


# --- The counter and the kitchen -------------------------------------------

## A slab of scrubbed timber on a slatted front, with what a noodle bar keeps
## on it. The customers stand at +Z.
func _build_counter() -> void:
	var batch := MeshBatch.new()
	var z := 0.4
	batch.bevel_box(_iron, Vector3(4.1, 0.14, 0.58), _at(0.0, 0.07, z - 0.03), 0.01, false)
	batch.bevel_box(FurnitureKit.paint(Color(0.2, 0.07, 0.06)), Vector3(4.2, 0.88, 0.66), _at(0.0, 0.58, z), 0.02, false)
	for i in 35:
		batch.box_at(_pale_wood, Vector3(0.045, 0.74, 0.035), Vector3(-2.04 + i * 0.12, 0.58, z + 0.35), false)
	for y: float in [0.19, 0.97]:
		batch.bevel_box(_lacquer, Vector3(4.2, 0.07, 0.07), _at(0.0, y, z + 0.36), 0.012, false)
	for side: float in [-1.0, 1.0]:
		batch.bevel_box(_lacquer, Vector3(0.16, 1.02, 0.8), _at(side * 2.12, 0.51, z), 0.02, false)
	# (Turned, so that the grain runs along it.)
	batch.bevel_box(_pale_wood, Vector3(1.0, 0.07, 4.46), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0.0, 1.055, z + 0.12)), 0.02, false)
	batch.bevel_box(FurnitureKit.steel(), Vector3(3.9, 0.03, 0.16), _at(0.0, 0.72, z - 0.43), 0.01, false)
	batch.add_solid(Vector3(4.4, 1.1, 0.7), _at(0.0, 0.55, z))
	# Chopsticks, soy, chilli and a napkin tin, at each pair of stools.
	var bamboo := MegablockKit.flat(Color(0.62, 0.46, 0.24), 0.7)
	for x: float in [-0.95, 1.05]:
		var at := Vector3(x, COUNTER_TOP, z + 0.12)
		_lathe(batch, bamboo, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.042, 0.0), Vector2(0.042, 0.13), Vector2(0.034, 0.13), Vector2(0.034, 0.03), Vector2(0.0, 0.03)]), at)
		for i in 9:
			var a := TAU * i / 9.0
			var foot := at + Vector3(cos(a) * 0.014, 0.03, sin(a) * 0.014)
			batch.rod(MegablockKit.flat(Color(0.5, 0.1, 0.05) if i % 3 == 0 else Color(0.7, 0.56, 0.34), 0.7), 0.004, foot, at + Vector3(cos(a) * 0.036, 0.235 + 0.012 * (i % 3), sin(a) * 0.036), true)
		_lathe(batch, MegablockKit.flat(Color(0.05, 0.02, 0.015), 0.15), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.032, 0.0), Vector2(0.034, 0.075), Vector2(0.014, 0.11), Vector2(0.014, 0.125)]), at + Vector3(0.12, 0.0, 0.02))
		_lathe(batch, _lacquer, PackedVector2Array([Vector2(0.014, 0.12), Vector2(0.019, 0.12), Vector2(0.017, 0.145), Vector2(0.0, 0.145)]), at + Vector3(0.12, 0.0, 0.02))
		_lathe(batch, MegablockKit.flat(Color(0.55, 0.1, 0.03), 0.5), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.026, 0.0), Vector2(0.026, 0.07), Vector2(0.0, 0.085)]), at + Vector3(0.2, 0.0, -0.02))
	# Two bowls nobody's cleared, and a stack of clean ones.
	_noodle_bowl(batch, Vector3(-0.35, COUNTER_TOP, z + 0.3), true)
	_noodle_bowl(batch, Vector3(0.55, COUNTER_TOP, z + 0.26), true)
	for i in 5:
		_noodle_bowl(batch, Vector3(-1.25, COUNTER_TOP + i * 0.035, z - 0.1), false)
	# Bamboo steamers, by the range side.
	for i in 3:
		_steamer(batch, Vector3(-1.78, COUNTER_TOP + i * 0.105, z + 0.02), i == 2)
	batch.build(self, "Counter")
	GrimeKit.model(self, "CashRegister_01", Vector3(1.75, COUNTER_TOP, 0.35), 180.0, 0.75, false)
	_lucky_cat(Vector3(1.36, COUNTER_TOP, z + 0.12))
	for i in 4:
		GrimeKit.model(self, "metal_stool_01", Vector3(-1.5 + i * 1.0, 0.0, 1.2), _rng.randf_range(0.0, 360.0))


## A red bowl with a pale rim, `full` of broth, noodles and half an egg.
func _noodle_bowl(batch: MeshBatch, at: Vector3, full: bool) -> void:
	_lathe(batch, _lacquer, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.045, 0.0), Vector2(0.045, 0.014), Vector2(0.075, 0.03), Vector2(0.1, 0.075)]), at)
	_lathe(batch, MegablockKit.flat(CREAM, 0.4), PackedVector2Array([Vector2(0.1, 0.075), Vector2(0.104, 0.082), Vector2(0.096, 0.08), Vector2(0.075, 0.04), Vector2(0.0, 0.026)]), at)
	if not full:
		return
	batch.cylinder(MegablockKit.flat(Color(0.4, 0.2, 0.07), 0.15), 0.09, 0.004, _at(at.x, at.y + 0.064, at.z))
	var noodle := MegablockKit.flat(Color(0.82, 0.66, 0.34), 0.5)
	for i in 7:
		var a := i * 2.4
		var middle := at + Vector3(cos(a) * 0.022, 0.068 + i * 0.001, sin(a) * 0.022)
		var along := Vector3(cos(a * 1.7), 0.0, sin(a * 1.7)) * 0.05
		batch.rod(noodle, 0.0045, middle - along, middle + along)
	batch.cylinder(MegablockKit.flat(CREAM, 0.5), 0.024, 0.02, _at(at.x + 0.035, at.y + 0.07, at.z - 0.03))
	batch.cylinder(MegablockKit.flat(Color(0.9, 0.45, 0.08), 0.5), 0.012, 0.022, _at(at.x + 0.035, at.y + 0.07, at.z - 0.03))
	batch.box(MegablockKit.flat(Color(0.03, 0.06, 0.04), 0.8), Vector3(0.06, 0.075, 0.004), Transform3D(Basis(Vector3.RIGHT, -0.25), at + Vector3(-0.03, 0.09, -0.07)), false)


func _steamer(batch: MeshBatch, at: Vector3, lid: bool) -> void:
	var bamboo := MegablockKit.flat(Color(0.56, 0.4, 0.2), 0.75)
	var band := MegablockKit.flat(Color(0.36, 0.23, 0.1), 0.75)
	batch.cylinder(bamboo, 0.16, 0.1, _at(at.x, at.y + 0.05, at.z), true, false, 18)
	for y: float in [0.015, 0.085]:
		batch.cylinder(band, 0.164, 0.018, _at(at.x, at.y + y, at.z), true, false, 18)
	if lid:
		_lathe(batch, bamboo, PackedVector2Array([Vector2(0.166, 0.1), Vector2(0.15, 0.125), Vector2(0.08, 0.142), Vector2(0.0, 0.146)]), at, 18)
		batch.box_at(band, Vector3(0.09, 0.02, 0.02), at + Vector3(0.0, 0.155, 0.0), false)


## A lucky cat, its paw still going.
func _lucky_cat(at: Vector3) -> void:
	var cat := Node3D.new()
	cat.name = "LuckyCat"
	cat.position = at
	add_child(cat)
	var white := MegablockKit.flat(Color(0.82, 0.78, 0.7), 0.3)
	var red := MegablockKit.flat(Color(0.6, 0.05, 0.04), 0.4)
	var black := MegablockKit.flat(Color(0.02, 0.02, 0.02), 0.4)
	var batch := MeshBatch.new()
	_lathe(batch, white, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.07, 0.0), Vector2(0.082, 0.03), Vector2(0.076, 0.08), Vector2(0.052, 0.13), Vector2(0.0, 0.14)]), Vector3.ZERO)
	_lathe(batch, red, PackedVector2Array([Vector2(0.05, 0.118), Vector2(0.06, 0.124), Vector2(0.05, 0.134)]), Vector3.ZERO)
	_lathe(batch, white, PackedVector2Array([Vector2(0.0, 0.12), Vector2(0.045, 0.13), Vector2(0.068, 0.165), Vector2(0.062, 0.2), Vector2(0.035, 0.222), Vector2(0.0, 0.226)]), Vector3.ZERO)
	var ear := PackedVector2Array([Vector2(-0.022, 0.0), Vector2(0.022, 0.0), Vector2(0.004, 0.045)])
	for side: float in [-1.0, 1.0]:
		var turned := Basis(Vector3.UP, 0.0 if side < 0.0 else PI)
		batch.prism(white, ear, 0.018, Transform3D(turned, Vector3(side * 0.038, 0.205, 0.0)), false)
		batch.box_at(black, Vector3(0.018, 0.005, 0.006), Vector3(side * 0.025, 0.182, 0.061), false)
	batch.box_at(red, Vector3(0.01, 0.007, 0.006), Vector3(0.0, 0.168, 0.067), false)
	batch.cylinder(BoozerKit.brass(), 0.014, 0.02, _at(0.0, 0.115, 0.06))
	# The coin it holds.
	batch.cylinder(BoozerKit.brass(), 0.03, 0.01, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.03, 0.07, 0.08)))
	batch.build(cat, "Body")
	var paw := Node3D.new()
	paw.name = "Paw"
	paw.position = Vector3(-0.064, 0.115, 0.02)
	cat.add_child(paw)
	_lathe(batch, white, PackedVector2Array([Vector2(0.0, -0.02), Vector2(0.018, -0.01), Vector2(0.017, 0.08), Vector2(0.023, 0.1), Vector2(0.018, 0.125), Vector2(0.0, 0.13)]), Vector3.ZERO, 8)
	batch.build(paw, "Arm", false)
	var wave := paw.create_tween().set_loops()
	wave.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	wave.tween_property(paw, "rotation:x", 0.75, 0.8).from(-0.1)
	wave.tween_property(paw, "rotation:x", -0.1, 0.8)


func _build_kitchen() -> void:
	var range_node := FurnitureKit.cooking_range(self, Vector3(0.0, 0.0, -0.95), 0.0, 2.8, 3, true, 4.75)
	for burner: Vector3 in range_node.get_meta("burners"):
		GrimeKit.model(self, "pot_enamel_01", Vector3(burner.x, burner.y, -0.95 + burner.z), _rng.randf() * 360.0, 1.5, false)
	FurnitureKit.wall_screen(self, Vector3(-1.75, 2.35, -1.35), 0.0, Vector2(1.0, 0.62), Color(1.0, 0.45, 0.6), "OZZO'S SYNTH NOODLE\nBOWL ...... 3 KIN\nBROTH ..... 1 KIN\nKAFF ...... 2 KIN\nNO CREDIT. NO RATS.", 0.0013)
	FurnitureKit.wall_shelf(self, Vector3(1.75, 2.0, -1.35), 0.0, 1.0, true, 811)
	GrimeKit.model(self, "propane_tank", Vector3(-1.95, 0.0, -1.0), 30.0)
	GrimeKit.model(self, "plastic_jerrycan", Vector3(1.85, 0.0, -1.05), -20.0)
	var batch := MeshBatch.new()
	# A cap on the flue, where it comes out through the roof.
	batch.bevel_box(_iron, Vector3(0.66, 0.05, 0.62), _at(0.0, 4.9, -1.0), 0.01, false)
	for x: float in [-0.2, 0.2]:
		batch.box_at(_iron, Vector3(0.03, 0.16, 0.4), Vector3(x, 4.8, -1.0), false)
	# What's on, on slips: synth meat, chicken, beans; sake, beer, water.
	var dishes: Array[String] = ["合成肉", "焼鳥", "焼豆", "酒", "生", "水"]
	var paper: Array[Color] = [Color(0.72, 0.64, 0.46), Color(0.66, 0.28, 0.2), Color(0.76, 0.7, 0.54)]
	for i in dishes.size():
		var x := -2.12 + i * 0.19 if i < 3 else 1.66 + (i - 3) * 0.19
		BoozerKit.slip(self, batch, Vector3(x, 1.62 + 0.02 * (i % 2), -1.325), 0.0, dishes[i], paper[i % paper.size()])
	# A ladle, a skimmer and noodle baskets, hanging from the hood's edge.
	batch.rod(_iron, 0.01, Vector3(-1.4, 1.86, -0.53), Vector3(1.4, 1.86, -0.53), true)
	for i in 5:
		var x: float = [-1.25, -1.05, -0.85, 1.0, 1.22][i]
		batch.rod(FurnitureKit.bright_metal(), 0.007, Vector3(x, 1.86, -0.53), Vector3(x, 1.58, -0.53))
		_lathe(batch, FurnitureKit.bright_metal(), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.01), Vector2(0.05, 0.05 if i < 3 else 0.1)]), Vector3(x, 1.5 if i < 3 else 1.46, -0.53), 10)
	batch.build(self, "Menu", false)


# --- Signs, curtain and street ---------------------------------------------

func _build_signs() -> void:
	var batch := MeshBatch.new()
	# RAMEN, standing on the ridge on an iron frame.
	var sign_y := RIDGE_Y + 0.83
	for y: float in [-0.5, 0.5]:
		batch.rod(_iron, 0.025, Vector3(-1.95, sign_y + y, 0.1), Vector3(1.95, sign_y + y, 0.1), true)
	for i in 5:
		var x := -1.95 + i * 0.975
		batch.rod(_iron, 0.02, Vector3(x, RIDGE_Y + 0.2, 0.1), Vector3(x, sign_y + 0.5, 0.1), true)
		if i % 2 == 0:
			batch.rod(_iron, 0.015, Vector3(x, sign_y + 0.4, 0.1), Vector3(x, RIDGE_Y - 0.2, -0.5))
	BoozerKit.neon(self, "らーめん", Vector3(0.0, sign_y, 0.15), 0.0, 0.92, BoozerKit.RED)
	BoozerKit.neon(self, "らーめん", Vector3(0.0, sign_y, 0.05), 180.0, 0.92, BoozerKit.RED)
	# His name on the board under the eaves.
	BoozerKit.neon(self, "OZZO'S SYNTH NOODLE", Vector3(0.0, 2.97, FASCIA_Z + 0.035), 0.0, 0.19, BoozerKit.PAPER)
	# Six small lanterns along the eaves, synth meat and open for business,
	# and a big one at each corner.
	var words: Array[String] = ["合", "成", "肉", "営", "業", "中"]
	for i in words.size():
		var x := (-2.25 + i * 0.3) if i < 3 else (1.65 + (i - 3) * 0.3)
		var hook := Vector3(x, 3.04, FASCIA_Z + 0.28)
		batch.rod(_iron, 0.005, hook, Vector3(x, 3.3, hook.z))
		BoozerKit.lantern(self, hook, 0.4, BoozerKit.LANTERN, words[i])
	for side: float in [-1.0, 1.0]:
		var hook := Vector3(side * 2.86, 3.22, FASCIA_Z + 0.32)
		batch.rod(_iron, 0.008, hook, hook + Vector3(0.0, 0.25, 0.0))
		BoozerKit.lantern(self, hook, 0.95, BoozerKit.LANTERN)
		_upright("らーめん", hook + Vector3(0.0, -0.475, 0.335), 0.0, 0.17, INK)
	# On the back, for the north concourse: a lit box.
	batch.bevel_box(_iron, Vector3(2.7, 0.78, 0.14), _at(0.0, 2.3, -1.78), 0.02, false)
	batch.quad(MegablockKit.window_glow(), Vector2(2.58, 0.66), Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 2.3, -1.853)), Color(0.55, 0.035, 0.025))
	BoozerKit.lettering(self, "らーめん", Vector3(0.0, 2.3, -1.86), 180.0, 0.52, CREAM)
	batch.build(self, "Signs", false)


## What comes in when he shuts: the curtain over the counter, RAMEN one
## character to a panel, the neon that says he's open, and the counter's light.
func _build_curtain() -> void:
	_trading = Node3D.new()
	_trading.name = "Trading"
	add_child(_trading)
	var batch := MeshBatch.new()
	BoozerKit.noren(_trading, batch, _at(0.0, 2.64, FASCIA_Z + 0.06), Vector2(3.5, 0.5), "らーめん", CLOTH, CREAM)
	# The lit strip under the counter's lip, which the shutter comes down behind.
	batch.box_at(MegablockKit.glow(BoozerKit.LANTERN, 2.2), Vector3(3.9, 0.02, 0.02), Vector3(0.0, 1.0, 0.95), false)
	batch.build(_trading, "Curtain")
	BoozerKit.neon(_trading, "営業中", Vector3(1.75, 2.42, -1.32), 0.0, 0.2, BoozerKit.TEAL)


func _build_street() -> void:
	var batch := MeshBatch.new()
	_banner(batch, Vector3(-3.25, 0.0, 1.15), "合成らーめん", CLOTH, CREAM)
	_banner(batch, Vector3(3.3, 0.0, 0.95), "らーめん", CREAM.darkened(0.25), LACQUER)
	batch.build(self, "Banners")
	MegablockKit.crate(self, Vector3(2.95, 0.0, -0.9), 8.0, "cardboard")
	MegablockKit.crate(self, Vector3(3.0, 0.0, -0.1), -12.0, "plastic")
	BoozerKit.chalkboard(self, Vector3(3.1, 0.0, 1.9), -20.0, "TODAY\nNOODLES\nTOMORROW\nNOODLES", "本日")
	MegablockKit.litter(self, Vector3(0.0, 0.0, 2.5), 4.0, 50, 811)
	MegablockKit.decal(self, "oil", Vector3(0.5, 0.0, 1.6), Vector3(2.5, 0.0, 1.6), 10.0)
	MegablockKit.decal(self, "dirt", Vector3(0.0, 0.0, -0.4), Vector3(4.6, 0.0, 1.6), 0.0)
	GrimeKit.model(self, "street_rat", Vector3(-2.9, 0.0, -0.2), 120.0, 1.0, false)


## A tall cloth banner on a pole in a concrete foot, `words` down both sides.
func _banner(batch: MeshBatch, at: Vector3, words: String, cloth: Color, ink: Color) -> void:
	var size := Vector2(0.46, 1.95)
	var top := at + Vector3(0.0, 2.75, 0.0)
	batch.cylinder(FurnitureKit.cast_concrete(), 0.17, 0.16, _at(at.x, 0.08, at.z), true, true)
	batch.rod(_iron, 0.018, at, top + Vector3(0.0, 0.08, 0.0), true)
	batch.rod(_iron, 0.01, top, top + Vector3(size.x + 0.05, 0.0, 0.0), true)
	var material := FurnitureKit.cloth(cloth)
	var strips := 8
	for i in strips:
		var y0 := -size.y * i / strips
		var y1 := -size.y * (i + 1) / strips
		var z0 := 0.012 * sin(i * 1.1)
		var z1 := 0.012 * sin((i + 1) * 1.1)
		_face(batch, material, [top + Vector3(0.03, y1, z1), top + Vector3(0.03 + size.x, y1, z1), top + Vector3(0.03 + size.x, y0, z0), top + Vector3(0.03, y0, z0)], Vector3.BACK)
	var middle := top + Vector3(0.03 + size.x / 2.0, -size.y / 2.0, 0.0)
	var height := minf(0.36, size.y * 0.92 / words.length())
	_upright(words, middle + Vector3(0.0, 0.0, 0.02), 0.0, height, ink)
	_upright(words, middle - Vector3(0.0, 0.0, 0.02), 180.0, height, ink)


## Brushed lettering reading downward, with the long vowel mark turned on end
## as it's written that way.
func _upright(words: String, pos: Vector3, rot_y_deg: float, size: float, color: Color) -> void:
	var middle := words.length() / 2.0
	var from := 0
	for part in words.split("ー"):
		# (Lettering is centred, so each run hangs from its own middle.)
		var centre := from + part.length() / 2.0
		BoozerKit.lettering(self, part, pos + Vector3(0.0, (middle - centre) * size, 0.0), rot_y_deg, size, color, true, true)
		from += part.length()
		if from < words.length():
			var mark := BoozerKit.lettering(self, "ー", pos + Vector3(0.0, (middle - from - 0.5) * size, 0.0), rot_y_deg, size, color, true)
			mark.rotation_degrees.z = -90.0
			from += 1


func _build_lights() -> void:
	for x: float in [-1.0, 1.0]:
		FurnitureKit.pendant_lamp(self, Vector3(x, 3.15, 0.35), 0.4, Color(1.0, 0.68, 0.4), 1.4, 5.0)
	# [position, colour, energy, range, kind]: the range, the lanterns, the
	# sign on the ridge.
	var lights: Array[Array] = [
		[Vector3(0.0, 1.7, -0.6), Color(1.0, 0.6, 0.35), 0.9, 4.0, PracticalLight.Kind.STEADY],
		[Vector3(0.0, 2.7, 2.3), BoozerKit.LANTERN, 1.5, 4.5, PracticalLight.Kind.STEADY],
		[Vector3(0.0, 5.1, 1.5), BoozerKit.RED, 2.4, 5.0, PracticalLight.Kind.NEON],
	]
	for spec in lights:
		var light := OmniLight3D.new()
		light.position = spec[0]
		light.light_color = spec[1]
		light.light_energy = spec[2]
		light.omni_range = spec[3]
		add_child(PracticalLight.make(light, spec[4]))


func _build_shutters() -> void:
	hours = ShopHours.new()
	hours.name = "ShopHours"
	hours.trader = "ozzo"
	hours.hurry_message = "Ozzo: \"Curfew! Out from under there, shutter's coming down.\""
	# [position, rotation, width, height]: across the counter, then the ends.
	for spec: Array in [[Vector3(0.0, 0.0, 0.9), 0.0, 4.5, 2.75], [Vector3(2.45, 0.0, 0.33), 90.0, 1.15, 2.6], [Vector3(-2.45, 0.0, 0.33), -90.0, 1.15, 2.6]]:
		var shutter := RollerShutter.new()
		shutter.name = "NightShutter"
		shutter.scripted = true
		shutter.start_open = true
		shutter.locked_message = "Ozzo's shutter is down and padlocked. Someone's chalked BACK AT 1ST SHIFT on it."
		shutter.position = spec[0]
		shutter.rotation_degrees.y = spec[1]
		shutter.width = spec[2]
		shutter.height = spec[3]
		add_child(shutter, true)
		hours.shutters.append(shutter)
	hours.keep_clear = AABB(Vector3(-2.8, -1.0, -1.5), Vector3(5.6, 4.0, 3.2))
	hours.changed.connect(func(open: bool) -> void: _trading.visible = open)
	add_child(hours)


# --- Helpers ---------------------------------------------------------------

static func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))


## A four-cornered face, wound whichever way faces `out`.
static func _face(batch: MeshBatch, material: Material, corners: Array[Vector3], out: Vector3) -> void:
	var points := corners.duplicate()
	if (points[1] - points[0]).cross(points[2] - points[0]).dot(out) < 0.0:
		points.reverse()
	batch.triangle(material, points[0], points[1], points[2], Transform3D.IDENTITY)
	batch.triangle(material, points[0], points[2], points[3], Transform3D.IDENTITY)


## Spins `profile` (radius, height; going up the outside) round a line up
## through `at`.
static func _lathe(batch: MeshBatch, material: Material, profile: PackedVector2Array, at: Vector3, sides := 14) -> void:
	for i in profile.size() - 1:
		var low := profile[i]
		var high := profile[i + 1]
		for s in sides:
			var a := Vector3(cos(TAU * s / sides), 0.0, sin(TAU * s / sides))
			var b := Vector3(cos(TAU * (s + 1) / sides), 0.0, sin(TAU * (s + 1) / sides))
			var foot := at + Vector3.UP * low.y
			var head := at + Vector3.UP * high.y
			batch.triangle(material, foot + b * low.x, foot + a * low.x, head + a * high.x, Transform3D.IDENTITY)
			batch.triangle(material, foot + b * low.x, head + a * high.x, head + b * high.x, Transform3D.IDENTITY)
