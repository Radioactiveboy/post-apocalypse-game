class_name KingsLabs
extends RefCounted
## The four Kronos labs down the side of the King's Court (KingsDistillery),
## knocked together out of scrap plate, timber and plastic sheet. Each does
## one step of it, so walking down the row is walking through a batch:
##
##   1  the reactor: a big flask in a heating mantle under a condenser
##   2  the boil: stock pots on gas rings, and the buckets it's cut in
##   3  the drying room: trays of it under heat lamps and a fan
##   4  Doc Pell's: weighed, filled into pins, racked and crated
##
## Each has a strip curtain to walk in through (StripCurtain), a sheeted
## window beside it, a bench along the back wall under a hood, and a side
## table and shelves along the near wall. The cooks work round each one
## (KingsCrew._cooking()), so keep the middle of the floor clear.

const LAB := KingsDistillery.LAB
const X := KingsDistillery.LAB_X
const TALL := 2.3
## The way in, along Z from the start of the lab.
const DOOR := Vector2(0.9, 2.5)
const BENCH_X := 7.75
const TOP := 0.78
const AMBER := Color(0.72, 0.2, 0.015)
const PALE := Color(0.78, 0.42, 0.08)
## Small things stop being drawn this far off (m).
const DETAIL := 24.0

static var _plastic: StandardMaterial3D

var _q: KingsQuarter
var _i: int
var _k: int
var _z: float
var _room: Node3D
var _batch: MeshBatch
var _small: MeshBatch
var _glass: MeshBatch
var _rng := RandomNumberGenerator.new()


## With its power gone to the lift.
static func is_dark() -> bool:
	return LiftPower.choice() == LiftPower.LAB


## A lamp, a flame or something that shines: none of them do with the power
## gone to the lift (LiftPower).
static func _lit(color: Color, strength: float) -> StandardMaterial3D:
	return MegablockKit.flat(color.darkened(0.82), 0.5) if is_dark() else MegablockKit.glow(color, strength)


static func build(q: KingsQuarter, i: int, k: int) -> void:
	var lab := KingsLabs.new()
	lab._q = q
	lab._i = i
	lab._k = k
	lab._z = KingsDistillery.LABS[k]
	lab._rng.seed = 2700 + k
	lab._make()


func _make() -> void:
	_room = Node3D.new()
	_room.name = "Lab%d" % (_k + 1)
	_q.room_root(_i).add_child(_room)
	_batch = MeshBatch.new()
	_small = MeshBatch.new()
	_glass = MeshBatch.new()
	_walls()
	_front()
	_bench_and_hood()
	_side_table()
	if _k != 2:
		_pegs()
	match _k:
		0:
			_reactor()
		1:
			_boil()
		2:
			_drying()
		3:
			_filling()
	_floor()
	_batch.build(_room, "Lab")
	var small := _small.build(_room, "Clutter", false)
	small.visibility_range_end = DETAIL
	var glass := _glass.build(_room, "Glass", false)
	glass.visibility_range_end = DETAIL


func _at(x: float, y: float, along: float) -> Vector3:
	return Vector3(x, y, _z + along)


static func _put(pos: Vector3, turn := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn), pos)


static func _liquor(pale := false) -> Material:
	return _lit(PALE if pale else AMBER, 0.3)


static func _sheet() -> StandardMaterial3D:
	if _plastic:
		return _plastic
	var sheet := StandardMaterial3D.new()
	sheet.albedo_color = Color(0.5, 0.47, 0.36, 0.5)
	sheet.roughness = 0.3
	_plastic = sheet
	sheet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sheet.cull_mode = BaseMaterial3D.CULL_DISABLED
	return sheet


## A model that's only there to be looked at up close.
func _model(asset: String, pos: Vector3, turn := 0.0, scale := 1.0, solid := false) -> void:
	var node := GrimeKit.model(_room, asset, pos, turn, scale, solid)
	for mesh in node.find_children("*", "GeometryInstance3D", true, false):
		(mesh as GeometryInstance3D).visibility_range_end = DETAIL


# --- What it's built of ------------------------------------------------------------------

func _walls() -> void:
	var plate := GrimeMaterials.rusted_metal(Color(0.42, 0.36, 0.33))
	var iron := FurnitureKit.black_iron()
	var mid := X + LAB.x / 2.0
	for along: float in [0.0, LAB.y]:
		if _k > 0 and along == 0.0:
			# The gap to the last one's wall: closed off, front and top.
			_batch.box_at(plate, Vector3(0.06, TALL, 0.4), _at(X, TALL / 2.0, -0.2))
			_batch.box_at(iron, Vector3(LAB.x, 0.05, 0.42), _at(mid, TALL, -0.2), false)
		_batch.box_at(plate, Vector3(LAB.x, TALL, 0.06), _at(mid, TALL / 2.0, along))
		_batch.box_at(iron, Vector3(LAB.x, 0.08, 0.1), _at(mid, TALL, along), false)
		_batch.box_at(iron, Vector3(0.12, TALL + 0.1, 0.12), _at(X, TALL / 2.0 + 0.05, along))
	# Sheeting taped over the plate inside, to keep the rust out of it.
	var sheet := _sheet()
	for along: float in [0.045, LAB.y - 0.045]:
		var inward := 0.0 if along < 1.0 else PI
		for n in 3:
			_glass.quad(sheet, Vector2(1.42, 1.95 - 0.12 * ((n + _k) % 3)), Transform3D(Basis(Vector3.UP, inward) * Basis(Vector3.BACK, 0.02 * (n - 1)), _at(X + 0.85 + n * 1.36, 1.2, along)))
			for tape: float in [-0.62, 0.0, 0.62]:
				_small.box_at(MegablockKit.flat(Color(0.5, 0.5, 0.47), 0.6), Vector3(0.16, 0.05, 0.012), _at(X + 0.85 + n * 1.36 + tape, 2.13 - 0.06 * ((n + _k) % 3), along), false)


## The front: plate one side of the way in, a window of plastic sheet the
## other, and the curtain between.
func _front() -> void:
	var plate := GrimeMaterials.rusted_metal(Color(0.36, 0.31, 0.28))
	var iron := FurnitureKit.black_iron()
	var wood := Scenery.wood(Color(0.34, 0.26, 0.17))
	_batch.box_at(iron, Vector3(0.1, 0.1, LAB.y), _at(X, TALL, LAB.y / 2.0), false)
	_batch.box_at(plate, Vector3(0.05, TALL, DOOR.x), _at(X, TALL / 2.0, DOOR.x / 2.0))
	for along: float in [DOOR.x, DOOR.y]:
		_batch.box_at(iron, Vector3(0.1, TALL, 0.08), _at(X, TALL / 2.0, along))
	var wide := LAB.y - DOOR.y
	var mid := DOOR.y + wide / 2.0
	_batch.box_at(plate, Vector3(0.05, 1.0, wide), _at(X, 0.5, mid), false)
	_batch.add_solid(Vector3(0.1, TALL, wide), _put(_at(X, TALL / 2.0, mid)))
	for y: float in [1.03, TALL - 0.09]:
		_batch.box_at(wood, Vector3(0.07, 0.07, wide), _at(X, y, mid), false)
	for part: float in [0.04, 0.5, 0.96]:
		_batch.box_at(wood, Vector3(0.06, TALL - 1.0, 0.06), _at(X, (TALL + 1.0) / 2.0, DOOR.y + wide * part), false)
	_glass.quad(_sheet(), Vector2(wide, TALL - 1.05), Transform3D(Basis(Vector3.UP, -PI / 2.0), _at(X - 0.04, (TALL + 1.0) / 2.0, mid)))
	# The rail and its curtain.
	_batch.rod(FurnitureKit.bright_metal(), 0.02, _at(X, TALL - 0.1, DOOR.x), _at(X, TALL - 0.1, DOOR.y))
	StripCurtain.hang(_room, _at(X, TALL - 0.11, (DOOR.x + DOOR.y) / 2.0), PI / 2.0, DOOR.y - DOOR.x - 0.1, TALL - 0.16, 2710 + _k)
	# Whose it is, on the plate by the door, and what you're walking into.
	MegablockKit.wall_decal(_room, "kings_lab_%d" % (_k + 1), _at(X - 0.03, 1.75, DOOR.x / 2.0), Vector2(0.78, 0.52), -90.0)
	MegablockKit.wall_decal(_room, ["kings_mask_on", "kings_no_smoke", "kings_dont_lick", "kings_knock"][_k], _at(X - 0.03, 0.58, mid), Vector2(1.4, 0.7), -90.0)


## The bench along the back, the hood over it, its flue up to the duct and a
## bare tube to see by.
func _bench_and_hood() -> void:
	var steel := FurnitureKit.gunmetal()
	var bench := _at(BENCH_X, 0.0, LAB.y / 2.0)
	FurnitureKit.steel_table(_room, bench, -90.0, Vector2(3.4, 0.86), Color(0.42, 0.42, 0.4))
	# A lower shelf, with what doesn't fit on top.
	_batch.box_at(steel, Vector3(0.66, 0.03, 3.1), bench + Vector3(0.0, 0.3, 0.0), false)
	for n in 7:
		_tub(_at(BENCH_X - 0.12 + 0.2 * (n % 2), 0.315, 0.7 + n * 0.44), 0.11 + 0.02 * ((n + _k) % 3), 0.2 + 0.05 * ((n * 2 + _k) % 3), n)
	var hood := bench + Vector3(-0.05, 2.12, 0.0)
	_batch.lathe(steel, PackedVector2Array([Vector2(0.95, 0.0), Vector2(0.95, 0.12), Vector2(0.24, 0.55), Vector2(0.2, 0.65)]), Transform3D(Basis(Vector3.UP, PI / 4.0).scaled(Vector3(0.66, 1.0, 1.75)), hood), 4)
	_batch.rod(steel, 0.17, hood + Vector3(0.0, 0.6, 0.0), hood + Vector3(0.0, 3.28, 0.0))
	for y: float in [1.2, 2.2, 3.1]:
		_small.cylinder(FurnitureKit.black_iron(), 0.185, 0.05, _put(hood + Vector3(0.0, y, 0.0)), false, false, 12)
	var tint: Color = [Color(1.0, 0.66, 0.3), Color(1.0, 0.72, 0.4), Color(1.0, 0.4, 0.2), Color(0.85, 0.92, 0.8)][_k]
	_batch.box_at(_lit(tint, 2.2), Vector3(0.05, 0.04, 1.3), hood + Vector3(-0.42, -0.03, 0.0), false)
	if is_dark():
		# One battery lamp between two labs, and nothing on the boil.
		if _k % 2 == 1:
			_q.glow_light(_i, hood + Vector3(-0.6, -0.2, 0.0), Color(1.0, 0.1, 0.05), 0.5, 4.0, PracticalLight.Kind.STEADY)
		return
	_q.glow_light(_i, hood + Vector3(-0.6, -0.2, 0.0), tint, 1.7, 4.8, PracticalLight.Kind.FLUORESCENT if _k == 1 else PracticalLight.Kind.STEADY)
	# Foil duct, round from the far side and into the hood.
	var foil := MegablockKit.flat(Color(0.62, 0.62, 0.6), 0.35, 0.8)
	var points: Array[Vector3] = [_at(7.95, 0.25, 3.88), _at(7.95, 1.1, 3.9), _at(7.9, 1.75, 3.86), _at(7.8, 2.2, 3.6), _at(7.75, 2.42, 3.1), _at(7.7, 2.5, 2.6)]
	for n in points.size() - 1:
		_small.rod(foil, 0.1, points[n], points[n + 1], true)
		var rings := int(points[n].distance_to(points[n + 1]) / 0.09)
		for r in rings:
			var p := points[n].lerp(points[n + 1], (r + 0.5) / rings)
			var way := (points[n + 1] - points[n]).normalized()
			_small.rod(foil, 0.112, p - way * 0.018, p + way * 0.018)
	_q.hook(_i, "atmo_steam_vent", bench + Vector3(-0.1, 1.3, 0.3), {"direction": Vector3.UP, "strength": 0.3})
	# Leads, off a socket board screwed to the wall.
	var board := _at(8.225, 1.45, 0.55)
	_small.box_at(MegablockKit.flat(Color(0.75, 0.72, 0.62), 0.6), Vector3(0.05, 0.12, 0.5), board, false)
	for n in 4:
		_small.box_at(MegablockKit.flat(Color(0.06, 0.06, 0.06), 0.7), Vector3(0.07, 0.06, 0.06), board + Vector3(-0.04, 0.0, -0.18 + n * 0.12), false)
		FloorGrime.sling(_small, board + Vector3(-0.06, -0.02, -0.18 + n * 0.12), _at(8.1, 0.8, 1.0 + n * 0.62), 0.18 + 0.05 * n, 1)


## Along the near wall: a table, two shelves of whatever they can get, and
## drums across from it.
func _side_table() -> void:
	var side := _at(5.35, 0.0, 0.5)
	FurnitureKit.steel_table(_room, side, 0.0, Vector2(1.9, 0.72), Color(0.4, 0.38, 0.35))
	KingsDistillery.pin_rack(_small, _put(side + Vector3(-0.55, TOP, 0.0), 0.1), 6 - _k % 3)
	_model(["vintage_electric_kettle", "WetFloorSign_01", "modified_thermos", "binder_notebook"][_k], side + (Vector3(0.6, TOP, 0.1) if _k != 1 else Vector3(1.4, 0.0, 0.1)), 30.0 + _k * 50.0)
	_scale(side + Vector3(0.1, TOP, 0.02))
	for y: float in [1.42, 1.8]:
		_small.box_at(Scenery.wood(Color(0.3, 0.23, 0.16)), Vector3(2.2, 0.03, 0.24), _at(5.35, y, 0.18), false)
		var x := 4.35
		var n := 0
		while x < 6.4:
			var r := _rng.randf_range(0.035, 0.075)
			if _rng.randf() < 0.55:
				_bottle(Vector3(x + r, y + 0.016, _z + 0.19), r, _rng.randf_range(0.14, 0.27), n)
			else:
				_tub(Vector3(x + r, y + 0.016, _z + 0.19), r, _rng.randf_range(0.1, 0.18), n)
			x += r * 2.0 + _rng.randf_range(0.01, 0.09)
			n += 1
	# Drums of what goes in, one with a pump in it, and gas.
	for n in 2:
		var drum := _at(4.5 + n * 0.68, 0.0, 3.62 - 0.05 * n)
		MegablockKit.barrel(_room, drum, _k * 80.0 + n * 50.0)
		if n == 1:
			_small.rod(FurnitureKit.bright_metal(), 0.02, drum + Vector3(0.12, 0.85, 0.0), drum + Vector3(0.12, 1.3, 0.0))
			_small.rod(FurnitureKit.bright_metal(), 0.015, drum + Vector3(-0.08, 1.28, 0.0), drum + Vector3(0.26, 1.34, 0.0))
			_hose(drum + Vector3(0.12, 1.18, 0.02), _at(7.5, TOP + 0.02, 3.3), 0.5)
	_model(["propane_tank", "propane_tank", "plastic_jerrycan", "multi_cleaner_5_litre"][_k], _at(5.95, 0.0, 3.7), _k * 35.0, 1.0, true)
	_model(["multi_cleaner_5_litre", "propane_tank", "bleach_bottle", "bleach_bottle"][_k], _at(6.4, 0.0, 3.76), _k * 60.0, 1.0, true)


## Aprons and spare gloves, on pegs down the far wall.
func _pegs() -> void:
	var wall := LAB.y - 0.06
	_small.box_at(Scenery.wood(Color(0.3, 0.23, 0.16)), Vector3(1.9, 0.09, 0.025), _at(6.5, 1.82, wall), false)
	for n in 5:
		var peg := _at(5.7 + n * 0.4, 1.8, wall - 0.05)
		_small.rod(FurnitureKit.bright_metal(), 0.01, peg + Vector3(0.0, 0.0, 0.05), peg + Vector3(0.0, 0.03, -0.03), true)
		match (n + _k) % 3:
			0:
				var rubber := MegablockKit.flat([Color(0.13, 0.12, 0.11), Color(0.36, 0.33, 0.25)][n % 2], 0.4)
				_small.box(rubber, Vector3(0.36, 0.62, 0.02), Transform3D(Basis(Vector3.BACK, 0.04 * (n - 2)), peg + Vector3(0.0, -0.52, 0.0)), false)
				_small.box(rubber, Vector3(0.2, 0.24, 0.02), Transform3D(Basis(Vector3.BACK, 0.04 * (n - 2)), peg + Vector3(0.0, -0.13, 0.0)), false)
			1:
				for s: float in [-1.0, 1.0]:
					_small.box(MegablockKit.flat(Color(0.5, 0.24, 0.05), 0.45), Vector3(0.08, 0.27, 0.025), Transform3D(Basis(Vector3.BACK, s * 0.12), peg + Vector3(s * 0.045, -0.14, 0.0)), false)


# --- 1: the reactor -----------------------------------------------------------------------

func _reactor() -> void:
	var steel := FurnitureKit.bright_metal()
	var glass := FurnitureKit.glass()
	var base := _at(BENCH_X + 0.02, TOP, 1.75)
	# The mantle, and the flask sat in it, two thirds full.
	_batch.lathe(FurnitureKit.gunmetal(), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.24, 0.0), Vector2(0.27, 0.05), Vector2(0.27, 0.2), Vector2(0.22, 0.21)]), _put(base), 18)
	_small.box_at(_lit(Color(1.0, 0.15, 0.05), 2.5), Vector3(0.02, 0.025, 0.05), base + Vector3(-0.27, 0.08, 0.0), false)
	_ball(base + Vector3(0.0, 0.3, 0.0), 0.22, 0.6, false)
	# Three necks: the condenser, a dropping funnel and a thermometer.
	_glass.rod(glass, 0.035, base + Vector3(0.0, 0.5, 0.0), base + Vector3(0.0, 0.66, 0.0))
	_condenser(base + Vector3(0.0, 0.66, 0.0), base + Vector3(0.0, 1.2, 0.0))
	_glass.rod(glass, 0.024, base + Vector3(0.0, 0.46, -0.13), base + Vector3(0.0, 0.62, -0.22))
	_glass.lathe(glass, PackedVector2Array([Vector2(0.015, 0.0), Vector2(0.02, 0.08), Vector2(0.075, 0.18), Vector2(0.075, 0.3), Vector2(0.03, 0.36)]), _put(base + Vector3(0.0, 0.62, -0.22)), 12)
	_small.lathe(_liquor(true), PackedVector2Array([Vector2(0.014, 0.06), Vector2(0.066, 0.18), Vector2(0.066, 0.23), Vector2(0.0, 0.23)]), _put(base + Vector3(0.0, 0.62, -0.22)), 12)
	_small.rod(steel, 0.006, base + Vector3(0.0, 0.3, 0.12), base + Vector3(-0.05, 0.86, 0.26))
	# The stand it's clamped to, and the water for the condenser.
	for along: float in [-0.36, 0.36]:
		_small.rod(steel, 0.013, base + Vector3(0.16, 0.0, along), base + Vector3(0.16, 1.25, along))
	for y: float in [0.62, 1.1]:
		_small.rod(steel, 0.01, base + Vector3(0.16, y, -0.36), base + Vector3(0.16, y, 0.36))
		_small.rod(steel, 0.01, base + Vector3(0.16, y, 0.0), base + Vector3(0.03, y, 0.0))
	_hose(base + Vector3(-0.05, 0.72, 0.0), _at(7.3, 0.35, 0.75), 0.25)
	_hose(base + Vector3(-0.05, 1.14, 0.0), _at(7.2, 0.35, 0.95), 0.4)
	_bucket(_at(7.05, 0.0, 0.85), true)
	# Over the top and down through a second one into the receiver.
	var over: Array[Vector3] = [base + Vector3(0.0, 1.2, 0.0), base + Vector3(0.0, 1.27, 0.08), base + Vector3(0.0, 1.2, 0.3), base + Vector3(0.0, 1.05, 0.5)]
	for n in 3:
		_glass.rod(glass, 0.022, over[n], over[n + 1], true)
	_condenser(base + Vector3(0.0, 1.05, 0.5), base + Vector3(0.0, 0.52, 0.85))
	_glass.rod(glass, 0.016, base + Vector3(0.0, 0.52, 0.85), base + Vector3(0.0, 0.34, 0.92))
	_flask(base + Vector3(0.0, 0.0, 0.92), 0.9, 0.5, false)
	for n in 3:
		_flask(_at(BENCH_X + 0.05 - 0.12 * (n % 2), TOP, 3.05 + n * 0.2), 0.55 + 0.1 * (n % 2), 0.3 + 0.2 * n, n == 1)
	for n in 5:
		_jar(_at(BENCH_X - 0.2 + 0.13 * (n % 3), TOP, 0.6 + n * 0.13), n % 2 == 0)


# --- 2: the boil --------------------------------------------------------------------------

func _boil() -> void:
	var iron := FurnitureKit.black_iron()
	for n in 3:
		var ring := _at(BENCH_X, TOP, 0.95 + n * 1.02)
		var r := 0.27 - 0.03 * (n % 2)
		for leg in 4:
			var a := TAU * leg / 4.0 + 0.4
			_small.rod(iron, 0.012, ring + Vector3(cos(a) * 0.24, 0.0, sin(a) * 0.24), ring + Vector3(cos(a) * 0.2, 0.12, sin(a) * 0.2))
		_small.cylinder(_lit(Color(0.2, 0.45, 1.0), 2.4), 0.13, 0.03, _put(ring + Vector3(0.0, 0.085, 0.0)), false, false, 14)
		_small.cylinder(iron, 0.15, 0.025, _put(ring + Vector3(0.0, 0.05, 0.0)), true, false, 14)
		_pot(ring + Vector3(0.0, 0.125, 0.0), r, 0.42 + 0.06 * (n % 2), n)
		_hose(ring + Vector3(-0.15, 0.05, 0.0), _at(6.1, 0.5, 3.6), 0.3)
	# Boiled over, more than once.
	for n in 11:
		var spill := _at(BENCH_X - 0.36 + 0.09 * (n % 4), TOP + 0.003 + 0.001 * (n % 3), 0.7 + n * 0.25)
		_small.cylinder(MegablockKit.flat(Color(0.26, 0.09, 0.01), 0.2), 0.06 + 0.035 * (n % 3), 0.004, _put(spill), true, false, 11)
	for n in 5:
		_bucket(_at(6.75 - 0.42 * n, 0.0, 0.92) if n < 2 else _at(4.35 + 0.42 * (n - 2), 0.0, 2.95), n % 2 == 0)
	_model("korean_fire_extinguisher_01", _at(8.05, 0.0, 0.3), 200.0)


func _pot(at: Vector3, r: float, tall: float, n: int) -> void:
	var steel := MegablockKit.flat(Color(0.42, 0.4, 0.37), 0.45, 0.75)
	_batch.lathe(steel, PackedVector2Array([Vector2(0.0, 0.0), Vector2(r, 0.0), Vector2(r, tall), Vector2(r + 0.012, tall + 0.008), Vector2(r - 0.015, tall), Vector2(r - 0.015, tall - 0.08)]), _put(at), 20)
	_small.cylinder(MegablockKit.flat(Color(0.07, 0.05, 0.03), 0.95), r + 0.003, tall * 0.34, _put(at + Vector3(0.0, tall * 0.17, 0.0)), false, false, 20)
	_small.cylinder(_liquor(n == 1), r - 0.016, 0.01, _put(at + Vector3(0.0, tall - 0.06, 0.0)), true, false, 20)
	for b in 16:
		var a := b * 2.399
		var spot := at + Vector3(cos(a), 0.0, sin(a)) * (r - 0.05) * sqrt(b / 16.0) + Vector3.UP * (tall - 0.05)
		_small.cylinder(MegablockKit.flat(Color(0.7, 0.36, 0.1), 0.35), 0.015 + 0.012 * (b % 3), 0.015, _put(spot), true, false, 7)
	for side: float in [-1.0, 1.0]:
		_small.rod(steel, 0.012, at + Vector3(0.0, tall * 0.75, side * (r + 0.05)), at + Vector3(0.0, tall * 0.75, side * r))
		_small.rod(steel, 0.012, at + Vector3(-0.06, tall * 0.75, side * (r + 0.045)), at + Vector3(0.06, tall * 0.75, side * (r + 0.045)))
	# A paddle somebody's left in it.
	if n != 1:
		_small.rod(Scenery.wood(Color(0.4, 0.3, 0.2)), 0.014, at + Vector3(0.02, tall - 0.2, 0.02), at + Vector3(-r - 0.03, tall + 0.32, 0.1))


# --- 3: the drying room ---------------------------------------------------------------------

func _drying() -> void:
	var iron := FurnitureKit.black_iron()
	for n in 3:
		_tray(_put(_at(BENCH_X - 0.02, TOP, 0.95 + n * 1.08), 0.04 * (n - 1)), Vector2(0.62, 0.92), n)
		# A heat lamp on a chain over each.
		var lamp := _at(BENCH_X - 0.1, TOP + 0.72, 0.95 + n * 1.08)
		_small.rod(iron, 0.006, lamp + Vector3(0.0, 0.1, 0.0), lamp + Vector3(0.0, 0.65, 0.0))
		_small.lathe(FurnitureKit.gunmetal(), PackedVector2Array([Vector2(0.15, 0.0), Vector2(0.1, 0.09), Vector2(0.04, 0.13), Vector2(0.03, 0.2)]), _put(lamp), 14)
		_small.cylinder(_lit(Color(1.0, 0.16, 0.05), 3.5), 0.055, 0.05, _put(lamp + Vector3(0.0, 0.01, 0.0)), true, false, 12)
	# A bakery rack of more of it, by the drums.
	var rack := _at(7.0, 0.0, 3.72)
	for x: float in [-0.38, 0.38]:
		for along: float in [-0.24, 0.24]:
			_batch.rod(FurnitureKit.bright_metal(), 0.014, rack + Vector3(x, 0.0, along), rack + Vector3(x, 1.8, along))
	for n in 7:
		_tray(_put(rack + Vector3(0.0, 0.25 + n * 0.23, 0.0)), Vector2(0.74, 0.46), n + 3)
	_batch.add_solid(Vector3(0.8, 1.8, 0.5), _put(rack + Vector3(0.0, 0.9, 0.0)))
	# The fan, in a box of its own, going.
	var fan := _at(6.55, 0.0, 0.42)
	for part: Array in [[Vector3(0.0, 0.03, 0.0), Vector3(0.6, 0.06, 0.2)], [Vector3(0.0, 0.63, 0.0), Vector3(0.6, 0.06, 0.2)], [Vector3(-0.28, 0.33, 0.0), Vector3(0.05, 0.6, 0.2)], [Vector3(0.28, 0.33, 0.0), Vector3(0.05, 0.6, 0.2)]]:
		_small.box_at(MegablockKit.metal_panel(Color(0.34, 0.38, 0.36)), part[1], fan + part[0], false)
	for n in 6:
		_small.rod(iron, 0.004, fan + Vector3(-0.26, 0.09 + n * 0.1, 0.1), fan + Vector3(0.26, 0.09 + n * 0.1, 0.1))
	var spinner := KitSpinner.new()
	spinner.name = "Fan"
	spinner.axis = Vector3.BACK
	spinner.turns_per_second = 3.0
	spinner.position = fan + Vector3(0.0, 0.33, 0.0)
	_room.add_child(spinner)
	var blades := MeshBatch.new()
	for n in 4:
		blades.box(FurnitureKit.gunmetal(), Vector3(0.1, 0.24, 0.012), Transform3D(Basis(Vector3.BACK, TAU * n / 4.0) * Basis(Vector3.UP, 0.5), Basis(Vector3.BACK, TAU * n / 4.0) * Vector3(0.0, 0.13, 0.0)), false)
	blades.build(spinner, "Blades", false).visibility_range_end = DETAIL


## A steel tray of amber going hard: poured, dried, and broken up by hand.
func _tray(xform: Transform3D, size: Vector2, n: int) -> void:
	var steel := FurnitureKit.gunmetal()
	_small.box(steel, Vector3(size.x, 0.012, size.y), xform * _put(Vector3(0.0, 0.006, 0.0)), false)
	for side: float in [-1.0, 1.0]:
		_small.box(steel, Vector3(0.012, 0.045, size.y), xform * _put(Vector3(side * size.x / 2.0, 0.022, 0.0)), false)
		_small.box(steel, Vector3(size.x, 0.045, 0.012), xform * _put(Vector3(0.0, 0.022, side * size.y / 2.0)), false)
	var slab := _lit(Color(0.7, 0.2, 0.02), 0.22)
	if n % 3 == 0:
		_small.box(slab, Vector3(size.x - 0.05, 0.016, size.y - 0.05), xform * _put(Vector3(0.0, 0.02, 0.0)), false)
		return
	for shard in 16:
		var spot := Vector3((shard % 4 - 1.5) * size.x * 0.23, 0.02, (shard / 4 - 1.5) * size.y * 0.23)
		_small.box(slab, Vector3(size.x * _rng.randf_range(0.12, 0.22), 0.014, size.y * _rng.randf_range(0.12, 0.22)), xform * Transform3D(Basis.from_euler(Vector3(_rng.randf_range(-0.08, 0.08), _rng.randf() * 1.5, 0.05)), spot), false)


# --- 4: Doc Pell's ---------------------------------------------------------------------------

func _filling() -> void:
	var steel := FurnitureKit.bright_metal()
	var glass := FurnitureKit.glass()
	# A carboy upside down on a frame, and a manifold that fills six at once.
	var base := _at(BENCH_X + 0.05, TOP, 1.35)
	for along: float in [-0.26, 0.26]:
		for x: float in [-0.14, 0.14]:
			_small.rod(steel, 0.012, base + Vector3(x, 0.0, along), base + Vector3(x, 0.7, along))
	_small.box_at(steel, Vector3(0.32, 0.02, 0.56), base + Vector3(0.0, 0.7, 0.0), false)
	_glass.lathe(glass, PackedVector2Array([Vector2(0.03, 0.0), Vector2(0.04, 0.08), Vector2(0.17, 0.2), Vector2(0.17, 0.46), Vector2(0.0, 0.5)]), _put(base + Vector3(0.0, 0.62, 0.0)), 16)
	_small.lathe(_liquor(), PackedVector2Array([Vector2(0.025, 0.02), Vector2(0.035, 0.09), Vector2(0.16, 0.205), Vector2(0.16, 0.36), Vector2(0.0, 0.36)]), _put(base + Vector3(0.0, 0.62, 0.0)), 16)
	_small.rod(steel, 0.018, base + Vector3(-0.1, 0.32, -0.22), base + Vector3(-0.1, 0.32, 0.22), true)
	_hose(base + Vector3(0.0, 0.63, 0.0), base + Vector3(-0.1, 0.33, 0.0), 0.05)
	for n in 6:
		_small.rod(steel, 0.004, base + Vector3(-0.1, 0.31, -0.19 + n * 0.076), base + Vector3(-0.1, 0.2, -0.19 + n * 0.076))
	KingsDistillery.pin_rack(_small, _put(base + Vector3(-0.1, 0.0, 0.0), PI / 2.0), 7)
	for n in 4:
		KingsDistillery.pin_rack(_small, _put(_at(BENCH_X - 0.18 + 0.24 * (n % 2), TOP, 2.45 + 0.5 * (n / 2)), PI / 2.0 + 0.05 * (n - 1)), 7)
	# His own things: a microscope, and a lamp that points where he wants it.
	var scope := _at(BENCH_X - 0.05, TOP, 0.72)
	_small.box_at(FurnitureKit.black_iron(), Vector3(0.22, 0.03, 0.15), scope + Vector3(0.0, 0.015, 0.0), false)
	_small.box(FurnitureKit.black_iron(), Vector3(0.04, 0.3, 0.05), Transform3D(Basis(Vector3.BACK, 0.12), scope + Vector3(0.08, 0.17, 0.0)), false)
	_small.rod(FurnitureKit.black_iron(), 0.022, scope + Vector3(-0.02, 0.14, 0.0), scope + Vector3(-0.09, 0.38, 0.0), true)
	_small.box_at(steel, Vector3(0.11, 0.012, 0.11), scope + Vector3(-0.02, 0.1, 0.0), false)
	_model("desk_lamp_arm_01", _at(BENCH_X + 0.15, TOP, 3.45), 220.0)
	_flask(_at(BENCH_X + 0.15, TOP, 2.2), 0.6, 0.4, true)
	# Packed: trays of pins in straw, in crates, a crown on the lid.
	for n in 2:
		var crate := _at(6.35 - 0.05 * n, 0.33 * n, 3.12)
		_batch.box_at(Scenery.wood(Color(0.42, 0.32, 0.2)), Vector3(0.7, 0.32, 0.46), crate + Vector3(0.0, 0.16, 0.0))
		for y: float in [0.06, 0.26]:
			_small.box_at(Scenery.wood(Color(0.3, 0.22, 0.14)), Vector3(0.72, 0.05, 0.48), crate + Vector3(0.0, y, 0.0), false)
	for n in 60:
		var straw := _at(6.3 + _rng.randf_range(-0.33, 0.33), 0.67 + _rng.randf_range(0.0, 0.03), 3.12 + _rng.randf_range(-0.2, 0.2))
		_small.box(MegablockKit.flat(Color(0.62, 0.5, 0.24), 0.95), Vector3(0.16, 0.006, 0.008), Transform3D(Basis.from_euler(Vector3(0.0, _rng.randf() * TAU, _rng.randf_range(-0.25, 0.25))), straw), false)
	KingsDistillery.pin_rack(_small, _put(_at(6.3, 0.68, 3.12), 0.2), 7)


# --- Glass and the rest of it --------------------------------------------------------------------

## A round flask of `r`, `full` of its height, no neck.
func _ball(at: Vector3, r: float, full: float, pale: bool) -> void:
	var out := PackedVector2Array()
	var level := PackedVector2Array()
	for n in 13:
		var a := PI * n / 12.0
		var p := Vector2(sin(a) * r, -cos(a) * r)
		out.append(p)
		if p.y < r * (full * 2.0 - 1.0):
			level.append(p * 0.95)
	level.append(Vector2(0.0, level[level.size() - 1].y))
	_small.lathe(_liquor(pale), level, _put(at), 18)
	_glass.lathe(FurnitureKit.glass(), out, _put(at), 18)


## A cone flask stood on `at`.
func _flask(at: Vector3, scale: float, full: float, pale: bool) -> void:
	var stand := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * scale), at)
	var y := 0.24 * full
	_glass.lathe(FurnitureKit.glass(), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.15, 0.005), Vector2(0.155, 0.03), Vector2(0.045, 0.27), Vector2(0.04, 0.36), Vector2(0.05, 0.37)]), stand, 14)
	_small.lathe(_liquor(pale), PackedVector2Array([Vector2(0.0, 0.006), Vector2(0.143, 0.01), Vector2(0.147, 0.03), Vector2(lerpf(0.147, 0.04, y / 0.24), 0.03 + y), Vector2(0.0, 0.03 + y)]), stand, 14)


func _jar(at: Vector3, pale: bool) -> void:
	_small.cylinder(_liquor(pale), 0.046, 0.11, _put(at + Vector3(0.0, 0.06, 0.0)), true, false, 10)
	_glass.cylinder(FurnitureKit.glass(), 0.055, 0.16, _put(at + Vector3(0.0, 0.08, 0.0)), false, false, 10)
	_small.cylinder(FurnitureKit.gunmetal(), 0.052, 0.02, _put(at + Vector3(0.0, 0.17, 0.0)), true, false, 10)


## A glass jacket with a coil in it, from `a` up or down to `b`.
func _condenser(a: Vector3, b: Vector3) -> void:
	var glass := FurnitureKit.glass()
	_glass.rod(glass, 0.05, a.lerp(b, 0.06), a.lerp(b, 0.94), true)
	_glass.rod(glass, 0.02, a, b)
	var way := (b - a).normalized()
	var across := way.cross(Vector3.RIGHT).normalized()
	var up := way.cross(across)
	var last := a.lerp(b, 0.1) + across * 0.032
	for n in range(1, 49):
		var turn := TAU * n / 8.0
		var p := a.lerp(b, 0.1 + 0.8 * n / 48.0) + (across * cos(turn) + up * sin(turn)) * 0.032
		_small.rod(MegablockKit.flat(Color(0.75, 0.62, 0.4), 0.2), 0.006, last, p)
		last = p


func _bottle(at: Vector3, r: float, tall: float, n: int) -> void:
	var tint: Color = [Color(0.17, 0.08, 0.02), Color(0.05, 0.1, 0.06), Color(0.2, 0.19, 0.16)][n % 3]
	_small.lathe(MegablockKit.flat(tint, 0.15), PackedVector2Array([Vector2(r, 0.0), Vector2(r, tall * 0.62), Vector2(r * 0.4, tall * 0.8), Vector2(r * 0.4, tall), Vector2(0.0, tall)]), _put(at), 9)
	if n % 2 == 0:
		_small.cylinder(MegablockKit.flat(Color(0.62, 0.57, 0.44), 0.9), r + 0.002, tall * 0.28, _put(at + Vector3(0.0, tall * 0.33, 0.0)), false, false, 9)


func _tub(at: Vector3, r: float, tall: float, n: int) -> void:
	var tint: Color = [Color(0.55, 0.53, 0.46), Color(0.2, 0.27, 0.32), Color(0.5, 0.42, 0.2)][n % 3]
	_small.cylinder(MegablockKit.flat(tint, 0.6), r, tall, _put(at + Vector3(0.0, tall / 2.0, 0.0)), true, false, 11)
	_small.cylinder(MegablockKit.flat(Color(0.4, 0.1, 0.07) if n % 2 else Color(0.12, 0.12, 0.12), 0.6), r * 1.05, tall * 0.14, _put(at + Vector3(0.0, tall, 0.0)), true, false, 11)


func _bucket(at: Vector3, full: bool) -> void:
	_small.lathe(MegablockKit.flat(Color(0.5, 0.49, 0.44), 0.6), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.13, 0.0), Vector2(0.165, 0.36), Vector2(0.175, 0.36), Vector2(0.155, 0.3)]), _put(at), 14)
	_small.cylinder(_liquor() if full else MegablockKit.flat(Color(0.12, 0.07, 0.03), 0.3), 0.153, 0.01, _put(at + Vector3(0.0, 0.29, 0.0)), true, false, 14)
	_small.rod(FurnitureKit.black_iron(), 0.005, at + Vector3(-0.17, 0.34, 0.0), at + Vector3(-0.08, 0.2, 0.17))
	_small.rod(FurnitureKit.black_iron(), 0.005, at + Vector3(-0.08, 0.2, 0.17), at + Vector3(0.16, 0.33, 0.06))


## A pan balance with a heap on it.
func _scale(at: Vector3) -> void:
	var steel := FurnitureKit.bright_metal()
	_small.box_at(FurnitureKit.black_iron(), Vector3(0.3, 0.035, 0.12), at + Vector3(0.0, 0.018, 0.0), false)
	_small.rod(steel, 0.01, at, at + Vector3(0.0, 0.24, 0.0))
	_small.rod(steel, 0.006, at + Vector3(-0.17, 0.215, 0.0), at + Vector3(0.17, 0.245, 0.0))
	for side: float in [-1.0, 1.0]:
		var pan := at + Vector3(side * 0.17, 0.1 + side * 0.015, 0.0)
		_small.cylinder(steel, 0.07, 0.008, _put(pan), true, false, 14)
		_small.rod(steel, 0.002, pan + Vector3(-0.06, 0.0, 0.0), pan + Vector3(0.0, 0.13, 0.0))
		_small.rod(steel, 0.002, pan + Vector3(0.06, 0.0, 0.0), pan + Vector3(0.0, 0.13, 0.0))
	_small.lathe(MegablockKit.flat(Color(0.85, 0.55, 0.2), 0.9), PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.02, 0.022), Vector2(0.0, 0.028)]), _put(at + Vector3(-0.17, 0.09, 0.0)), 10)


func _hose(a: Vector3, b: Vector3, sag: float) -> void:
	var rubber := MegablockKit.flat(Color(0.3, 0.13, 0.06), 0.6)
	var last := a
	for n in range(1, 13):
		var t := n / 12.0
		var p := a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
		p.y = maxf(p.y, 0.02)
		_small.rod(rubber, 0.012, last, p)
		last = p


## Dust sheets on the floor, what's soaked through them, and paper on the wall.
func _floor() -> void:
	var sheet := MegablockKit.flat(Color(0.2, 0.19, 0.16), 0.35)
	for n in 2:
		_small.box(sheet, Vector3(1.7, 0.006, 2.2), _put(_at(5.1 + n * 1.4, 0.028 + n * 0.005, 2.15), 0.06 - 0.13 * n), false)
	MegablockKit.decal(_room, ["scorch", "puddle", "oil", "dirt"][_k], _at(6.1, 0.05, 2.0), Vector3(1.9, 0.0, 1.7), _k * 50.0)
	MegablockKit.decal(_room, "puddle", _at(4.7, 0.055, 2.9), Vector3(1.0, 0.0, 0.8), _k * 80.0)
	# How it's done, chalked up over the bench for the ones who can read.
	MegablockKit.wall_decal(_room, "kings_recipe_%d" % (_k % 2 + 1), Vector3(8.4 - RoomGrid.WALL / 2.0 - 0.02, 1.5, _z + (2.9 if _k != 0 else 3.1)), Vector2(1.3, 0.87), -90.0)
