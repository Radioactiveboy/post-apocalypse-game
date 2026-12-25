class_name HallRoom
extends Node3D
## Inside the Hall of Names: both walls hung with tags to the beams, more
## overhead, Ren Sogabe's desk under one bare bulb, the box of paper
## fortunes, Crew 41's board, and the altar with the shard on it. Same space
## as the hall itself (HallOfNames), which runs it.

const LEFT := HallOfNames.SIDE_WALL - HallOfNames.WIDTH / 2.0
const RIGHT := HallOfNames.WIDTH / 2.0
const BEAM_Y := 3.72
const DESK := Vector3(2.5, 0.0, 2.4)
const DESK_HEIGHT := 0.96
const CABINET := Vector3(LEFT + 0.27, 0.0, 3.1)
const CABINET_HEIGHT := 1.12
const WIRES := Vector3(LEFT + 0.55, 0.0, 4.75)
const BOX := Vector3(0.0, 0.0, 5.15)
const BURNER := Vector3(0.0, 0.0, 6.1)
const ALTAR_Z := 6.7
const TIER := Vector2(0.52, 0.42)  ## Deep, and high.
const CREW_BOARD := Vector3(RIGHT, 2.0, 5.3)
const CREW_COLUMNS := 8
const CREW_ROWS := 5
## Where on the board the four who've been in to read their own are.
const VISITED: Array[int] = [10, 21, 27, 33]
const HOOK := Vector3(RIGHT - 0.13, 1.95, 4.16)
const PAID_RACK := Vector3(LEFT, 2.75, 5.95)
const PAID_COLUMNS := 8
const PAID_ROWS := 6
const PAID_BEFORE := 7

const VERMILION := Color(0.42, 0.06, 0.03)
const SHARD := Color(0.3, 0.75, 1.0)
const FACING_LEFT := Basis(Vector3.UP, -PI / 2.0)
const FACING_RIGHT := Basis(Vector3.UP, PI / 2.0)

var height := Megablock.CEILING

var _rng := RandomNumberGenerator.new()
var _timber: Material
var _dark: Material
var _lacquer: Material
var _paid: MultiMeshInstance3D
var _sallow: Node3D
var _threads: MeshInstance3D
var _tied: MultiMeshInstance3D
var _paper_places: Array[Transform3D] = []


func _ready() -> void:
	_rng.seed = 4141
	_timber = BoozerKit.wood(Color(0.42, 0.3, 0.22), 0.85)
	_dark = BoozerKit.wood(Color(0.2, 0.15, 0.13), 0.8)
	_lacquer = MegablockKit.flat(Color(0.045, 0.02, 0.018), 0.25)
	# In parts, since the web renderer only lights each mesh with the nearest
	# few lamps.
	for part: Array in [["Shell", _build_shell], ["Beams", _build_beams], ["Desk", _build_desk], ["Fortunes", _build_fortunes], ["Wires", _build_wires], ["CrewBoard", _build_crew_board], ["OfferingBox", _build_box], ["Altar", _build_altar], ["Window", _build_window], ["Candles", _build_candles]]:
		var batch := MeshBatch.new()
		(part[1] as Callable).call(batch)
		batch.build(self, part[0])
	_hang_walls()
	_hang_lines()
	_build_extras()
	HallGrime.dress_room(self)
	_build_lights()
	_build_smoke()


# --- What changes ---------------------------------------------------------------

## How many of the tags on the rack by the altar are ones you've paid for.
func show_paid(count: int) -> void:
	if _paid:
		_paid.multimesh.visible_instance_count = mini(PAID_BEFORE + count, PAID_COLUMNS * PAID_ROWS)


## Emric Sallow's tag on its hook: "" for not there, "out" with his name
## showing, "wall" with it to the wall.
func show_sallow(how: String) -> void:
	_sallow.visible = how != ""
	_sallow.rotation.y = -PI / 2.0 + (PI if how == "wall" else 0.0)


## Red thread round the tags of the ones who've been in to look at them.
func show_threads(shown: bool) -> void:
	_threads.visible = shown


## Your fortune, tied to the wire with everyone else's.
func show_tied(shown: bool) -> void:
	_tied.visible = shown


# --- The room -----------------------------------------------------------------------

func _build_shell(batch: MeshBatch) -> void:
	var front := HallOfNames.FRONT_WALL
	var deep := HallOfNames.DEPTH
	var wide := HallOfNames.WIDTH
	var concrete := MegablockKit.concrete()
	batch.box_at(concrete, Vector3(HallOfNames.SIDE_WALL, height, deep - front), Vector3(LEFT - HallOfNames.SIDE_WALL / 2.0, height / 2.0, (deep + front) / 2.0))
	batch.box_at(concrete, Vector3(wide, height, HallOfNames.BACK_WALL), Vector3(0.0, height / 2.0, deep + HallOfNames.BACK_WALL / 2.0))
	batch.box_at(concrete, Vector3(wide, 0.3, deep), Vector3(0.0, HallOfNames.INSIDE_HEIGHT + 0.15, deep / 2.0), false)
	# Floorboards, front to back, no two the same age.
	var floors: Array[Material] = [_timber, BoozerKit.wood(Color(0.34, 0.24, 0.18), 0.7), BoozerKit.wood(Color(0.38, 0.29, 0.23), 0.9)]
	var x := LEFT
	while x < RIGHT - 0.01:
		var broken := _rng.randf_range(2.0, 6.5)
		for run: Vector2 in [Vector2(front, broken), Vector2(broken, deep)]:
			batch.box_at(floors[_rng.randi() % 3], Vector3(0.212, 0.02, run.y - run.x - 0.006), Vector3(x + 0.11, 0.006 + _rng.randf() * 0.004, (run.x + run.y) / 2.0), false)
		x += 0.22
	# Dark boards behind the tags, and a ledge for candles under them.
	for side: float in [-1.0, 1.0]:
		var wall := LEFT if side < 0.0 else RIGHT
		batch.box_at(_dark, Vector3(0.04, 3.7, deep - front), Vector3(wall - side * 0.02, 1.85, (deep + front) / 2.0), false)
		batch.bevel_box(_timber, Vector3(0.16, 0.05, 6.0), Transform3D(Basis.IDENTITY, Vector3(wall - side * 0.08, 0.62, 3.45)), 0.01, false)
		batch.box_at(_timber, Vector3(0.05, 0.12, deep - front), Vector3(wall - side * 0.045, 0.07, (deep + front) / 2.0), false)
	batch.box_at(_dark, Vector3(wide - 0.3, 3.7, 0.03), Vector3(0.15, 1.85, deep - 0.015), false)


func _build_beams(batch: MeshBatch) -> void:
	for z: float in [0.75, 2.55, 4.35, 6.3]:
		batch.bevel_box(_timber, Vector3(RIGHT - LEFT, 0.26, 0.2), Transform3D(Basis.IDENTITY, Vector3((LEFT + RIGHT) / 2.0, BEAM_Y, z)), 0.02, false)
		for x: float in [LEFT + 0.1, RIGHT - 0.1]:
			batch.bevel_box(_timber, Vector3(0.18, BEAM_Y, 0.18), Transform3D(Basis.IDENTITY, Vector3(x, BEAM_Y / 2.0, z)), 0.02, false)
	for x: float in [-1.9, 2.1]:
		batch.bevel_box(_timber, Vector3(0.16, 0.18, 8.0), Transform3D(Basis.IDENTITY, Vector3(x, BEAM_Y + 0.2, 4.45)), 0.02, false)


## Every wall there's room on, as far up as a ladder goes.
func _hang_walls() -> void:
	var rails := MeshBatch.new()
	for bay: Array in [[LEFT, FACING_RIGHT, 0.95, 2.4], [LEFT, FACING_RIGHT, 2.7, 4.2], [LEFT, FACING_RIGHT, 4.5, 5.3], [RIGHT, FACING_LEFT, 0.95, 2.4], [RIGHT, FACING_LEFT, 2.7, 3.95]]:
		var turn: Basis = bay[1]
		var out: Vector3 = turn * Vector3.BACK
		var places: Array[Transform3D] = []
		var cells: Array[int] = []
		for row in 12:
			var y := 3.5 - row * 0.232
			rails.rod(_timber, 0.01, Vector3(bay[0], y, bay[2]) + out * 0.06, Vector3(bay[0], y, bay[3]) + out * 0.06)
			var z: float = bay[2] + 0.05
			while z < bay[3] - 0.03:
				# Two and three deep in places. A few have been turned round.
				for layer in 1 + (1 if _rng.randf() < 0.3 else 0):
					var turned := PI if _rng.randf() < 0.03 else 0.0
					var skew := Basis(Vector3.BACK, _rng.randf_range(-0.07, 0.07)) * Basis(Vector3.UP, turned + _rng.randf_range(-0.12, 0.12))
					places.append(Transform3D(turn * skew, Vector3(bay[0], y - 0.004 - layer * 0.02, z + layer * 0.02) + out * (0.08 + layer * 0.014)))
					cells.append(HallKit.any_tag(_rng))
				z += _rng.randf_range(0.084, 0.1) if _rng.randf() > 0.02 else 0.2
		HallKit.tags(self, "WallTags", places, cells, _rng, 0.5)
	rails.build(self, "WallRails", false)


## And strung across under the beams, with paper strips between.
func _hang_lines() -> void:
	var lines := MeshBatch.new()
	var strips: Array[Transform3D] = []
	var twine := MegablockKit.flat(VERMILION, 0.9)
	for z: float in [1.2, 1.75, 2.95, 3.5, 4.75, 5.7]:
		var places: Array[Transform3D] = []
		var cells: Array[int] = []
		var high := _rng.randf_range(3.44, 3.56)
		var sag := _rng.randf_range(0.14, 0.26)
		var last := Vector3(LEFT + 0.1, high, z)
		for i in 58:
			var t := (i + 1.0) / 59.0
			var at := Vector3(lerpf(LEFT + 0.1, RIGHT - 0.1, t), high - sag * sin(PI * t), z)
			if i % 6 == 5 or i == 57:
				lines.rod(twine, 0.006, last, at)
				last = at
			if _rng.randf() < 0.1:
				continue
			var turn := Basis(Vector3.UP, PI + _rng.randf_range(-0.35, 0.35))
			if i % 7 == 3:
				strips.append(Transform3D(turn, at))
			else:
				places.append(Transform3D(turn * Basis.from_scale(Vector3.ONE * 1.15), at))
				cells.append(HallKit.any_tag(_rng))
		lines.rod(twine, 0.006, last, Vector3(RIGHT - 0.1, high, z))
		HallKit.tags(self, "LineTags", places, cells, _rng, 1.6)
	lines.build(self, "Lines", false)
	HallKit.strips(self, "Strips", strips, _rng)


# --- Ren's desk -------------------------------------------------------------------------

func _build_desk(batch: MeshBatch) -> void:
	var top := DESK + Vector3(0.0, DESK_HEIGHT, 0.0)
	batch.bevel_box(BoozerKit.wood(Color(0.5, 0.35, 0.25), 0.55), Vector3(0.74, 0.06, 1.7), Transform3D(Basis.IDENTITY, top - Vector3(0.0, 0.03, 0.0)), 0.015)
	batch.bevel_box(_timber, Vector3(0.6, DESK_HEIGHT - 0.06, 1.5), Transform3D(Basis.IDENTITY, DESK + Vector3(0.0, (DESK_HEIGHT - 0.06) / 2.0, 0.0)), 0.015)
	for i in 5:
		batch.box_at(_dark, Vector3(0.02, 0.7, 0.24), DESK + Vector3(-0.305, 0.45, -0.6 + i * 0.3), false)
	# The tag on the go, the ones waiting, ink, brushes, the ledger.
	var paper := MegablockKit.flat(Color(0.5, 0.45, 0.34), 0.95)
	var fresh := MegablockKit.flat(Color(0.5, 0.36, 0.2), 0.8)
	batch.box(MegablockKit.flat(Color(0.12, 0.03, 0.025), 0.95), Vector3(0.4, 0.008, 0.5), Transform3D(Basis.IDENTITY, top + Vector3(0.1, 0.004, 0.0)), false)
	batch.box(fresh, Vector3(0.24, 0.012, 0.09), Transform3D(Basis(Vector3.UP, 0.1), top + Vector3(0.12, 0.014, 0.02)), false)
	for i in 14:
		batch.box(fresh, Vector3(0.22, 0.013, 0.09), Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.12, 0.12)), top + Vector3(-0.1 + 0.02 * (i % 2), 0.008 + (i / 2) * 0.014, 0.52 + 0.12 * (i % 2))), false)
	batch.bevel_box(MegablockKit.flat(Color(0.02, 0.02, 0.022), 0.35), Vector3(0.12, 0.03, 0.18), Transform3D(Basis.IDENTITY, top + Vector3(0.14, 0.015, -0.33)), 0.008, false)
	batch.cylinder(MegablockKit.flat(Color(0.12, 0.16, 0.2), 0.3), 0.045, 0.12, Transform3D(Basis.IDENTITY, top + Vector3(-0.08, 0.06, -0.34)))
	for i in 5:
		var tip := Vector3(_rng.randf_range(-0.07, 0.07), 0.29, _rng.randf_range(-0.07, 0.07))
		var foot := top + Vector3(-0.08, 0.05, -0.34)
		batch.rod(FurnitureKit.paint(Color(0.3, 0.2, 0.1)), 0.005, foot, foot + tip)
		batch.rod(MegablockKit.flat(Color(0.03, 0.025, 0.02), 0.9), 0.008, foot + tip, foot + tip * 1.12)
	for side: float in [-1.0, 1.0]:
		batch.box(paper, Vector3(0.24, 0.02, 0.17), Transform3D(Basis(Vector3.RIGHT, side * 0.06), top + Vector3(0.0, 0.014, -0.62 + side * 0.087)), false)
	HallKit.candle(batch, top + Vector3(-0.27, 0.0, 0.3), 0.07)
	# One bulb on a flex.
	var bulb := DESK + Vector3(-0.1, 2.32, 0.0)
	batch.rod(FurnitureKit.black_iron(), 0.006, bulb + Vector3(0.0, 0.12, 0.0), Vector3(bulb.x, BEAM_Y + 0.15, bulb.z))
	batch.cylinder(BoozerKit.brass(), 0.022, 0.07, Transform3D(Basis.IDENTITY, bulb + Vector3(0.0, 0.09, 0.0)))
	batch.lathe(MegablockKit.glow(Color(1.0, 0.76, 0.42), 5.0), PackedVector2Array([Vector2(0.0, -0.055), Vector2(0.03, -0.045), Vector2(0.045, -0.01), Vector2(0.036, 0.025), Vector2(0.018, 0.06)]), Transform3D(Basis.IDENTITY, bulb), 12)
	# Emric's hook.
	batch.bevel_box(_timber, Vector3(0.1, 2.4, 0.24), Transform3D(Basis.IDENTITY, Vector3(RIGHT - 0.06, 1.85, HOOK.z)), 0.02, false)
	batch.rod(BoozerKit.brass(), 0.008, HOOK + Vector3(0.05, 0.005, 0.0), HOOK + Vector3(-0.03, 0.005, 0.0))


# --- Fortunes ---------------------------------------------------------------------------

func _build_fortunes(batch: MeshBatch) -> void:
	var size := Vector3(0.46, CABINET_HEIGHT, 1.42)
	batch.bevel_box(BoozerKit.wood(Color(0.42, 0.17, 0.11), 0.5), size, Transform3D(Basis.IDENTITY, CABINET + Vector3(0.0, size.y / 2.0, 0.0)), 0.02)
	batch.bevel_box(_lacquer, Vector3(size.x + 0.08, 0.05, size.z + 0.08), Transform3D(Basis.IDENTITY, CABINET + Vector3(0.0, size.y, 0.0)), 0.015, false)
	# A drawer for every number on a stick.
	var face := CABINET.x + size.x / 2.0
	for row in 6:
		for i in 9:
			var at := Vector3(face + 0.006, 0.17 + row * 0.158, CABINET.z - 0.6 + i * 0.15)
			var out := 0.035 if _rng.randf() < 0.08 else 0.0
			batch.bevel_box(_timber, Vector3(0.024, 0.142, 0.136), Transform3D(Basis.IDENTITY, at + Vector3(out, 0.0, 0.0)), 0.008, false)
			batch.cylinder(BoozerKit.brass(), 0.011, 0.02, Transform3D(Basis(Vector3.BACK, PI / 2.0), at + Vector3(out + 0.02, -0.03, 0.0)), true, false, 8)
			batch.quad(MegablockKit.flat(Color(0.5, 0.46, 0.36), 0.95), Vector2(0.05, 0.035), Transform3D(FACING_RIGHT, at + Vector3(out + 0.0135, 0.03, 0.0)))
	# The box of sticks: six sides, and a hole in the end just big enough.
	var top := CABINET + Vector3(0.02, CABINET_HEIGHT + 0.025, -0.25)
	batch.cylinder(FukuGrime.dirty(VERMILION, 0.4), 0.085, 0.3, Transform3D(Basis.IDENTITY, top + Vector3(0.0, 0.15, 0.0)), true, false, 6)
	for y: float in [0.02, 0.28]:
		batch.cylinder(BoozerKit.brass(), 0.09, 0.025, Transform3D(Basis.IDENTITY, top + Vector3(0.0, y, 0.0)), true, false, 6)
	for i in 3:
		batch.rod(_timber, 0.004, top + Vector3(0.0, 0.29, 0.0), top + Vector3(0.02 * (i - 1), 0.36 + 0.02 * i, 0.012 * i))
	batch.lathe(BoozerKit.brass(), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.09, 0.05), Vector2(0.08, 0.05), Vector2(0.0, 0.012)]), Transform3D(Basis.IDENTITY, top + Vector3(0.04, 0.0, 0.3)), 16)
	for i in 3:
		HallKit.candle(batch, top + Vector3(-0.08 + 0.05 * i, 0.0, 0.55 + i * 0.1), 0.06 + 0.05 * i)
	# Its board, on the wall over it.
	batch.bevel_box(_lacquer, Vector3(0.05, 0.98, 0.42), Transform3D(Basis.IDENTITY, Vector3(LEFT + 0.14, 2.1, CABINET.z - 0.1)), 0.015, false)


## Bad fortunes, folded and tied and left behind.
func _build_wires(batch: MeshBatch) -> void:
	var half := 0.55
	for side: float in [-1.0, 1.0]:
		var foot := WIRES + Vector3(0.0, 0.0, side * half)
		batch.bevel_box(_timber, Vector3(0.07, 1.62, 0.07), Transform3D(Basis.IDENTITY, foot + Vector3(0.0, 0.81, 0.0)), 0.01, false)
		batch.bevel_box(_timber, Vector3(0.36, 0.06, 0.08), Transform3D(Basis.IDENTITY, foot + Vector3(0.0, 0.03, 0.0)), 0.01, false)
	batch.bevel_box(_timber, Vector3(0.1, 0.07, half * 2.0 + 0.3), Transform3D(Basis.IDENTITY, WIRES + Vector3(0.0, 1.62, 0.0)), 0.01, false)
	batch.add_solid(Vector3(0.3, 1.6, half * 2.0), Transform3D(Basis.IDENTITY, WIRES + Vector3(0.0, 0.8, 0.0)))
	for row in 5:
		var y := 1.45 - row * 0.24
		batch.rod(FurnitureKit.black_iron(), 0.004, WIRES + Vector3(0.0, y, -half), WIRES + Vector3(0.0, y, half))
		var z := -half + 0.06
		while z < half - 0.04:
			if _rng.randf() < 0.86:
				_paper_places.append(_knot(WIRES + Vector3(0.0, y + 0.012, z)))
			z += _rng.randf_range(0.035, 0.06)


func _knot(at: Vector3) -> Transform3D:
	return Transform3D(FACING_RIGHT * Basis(Vector3.UP, _rng.randf_range(-0.5, 0.5)) * Basis(Vector3.BACK, _rng.randf_range(-0.35, 0.35)) * Basis.from_scale(Vector3(0.32, _rng.randf_range(0.28, 0.46), 0.32)), at)


# --- Crew 41 -----------------------------------------------------------------------------

func _build_crew_board(batch: MeshBatch) -> void:
	var hazard := FukuGrime.dirty(Color(0.5, 0.31, 0.04), 0.7)
	batch.bevel_box(_lacquer, Vector3(0.06, 2.5, 1.62), Transform3D(Basis.IDENTITY, CREW_BOARD + Vector3(-0.07, 0.0, 0.0)), 0.015, false)
	for side: float in [-1.0, 1.0]:
		batch.bevel_box(hazard, Vector3(0.1, 0.07, 1.74), Transform3D(Basis.IDENTITY, CREW_BOARD + Vector3(-0.08, side * 1.25, 0.0)), 0.01, false)
		batch.bevel_box(hazard, Vector3(0.1, 2.56, 0.07), Transform3D(Basis.IDENTITY, CREW_BOARD + Vector3(-0.08, 0.0, side * 0.84)), 0.01, false)
	for row in CREW_ROWS:
		var y := _crew_place(row * CREW_COLUMNS).origin.y
		batch.rod(FurnitureKit.black_iron(), 0.008, CREW_BOARD + Vector3(-0.11, y - CREW_BOARD.y, -0.72), CREW_BOARD + Vector3(-0.11, y - CREW_BOARD.y, 0.72))
	# What came back up: a few helmets.
	batch.bevel_box(_timber, Vector3(0.38, 0.05, 1.7), Transform3D(Basis.IDENTITY, Vector3(RIGHT - 0.22, 0.66, CREW_BOARD.z)), 0.012, false)
	for z: float in [-0.7, 0.7]:
		batch.box_at(_timber, Vector3(0.3, 0.62, 0.05), Vector3(RIGHT - 0.2, 0.32, CREW_BOARD.z + z), false)
	batch.add_solid(Vector3(0.4, 0.7, 1.7), Transform3D(Basis.IDENTITY, Vector3(RIGHT - 0.2, 0.35, CREW_BOARD.z)))
	for i in 6:
		HallKit.candle(batch, Vector3(RIGHT - 0.35 + 0.03 * (i % 2), 0.685, CREW_BOARD.z - 0.72 + i * 0.29), _rng.randf_range(0.04, 0.14), i != 4)


func _crew_place(i: int) -> Transform3D:
	var at := CREW_BOARD + Vector3(-0.13, 0.78 - (i / CREW_COLUMNS) * 0.385, -0.63 + (i % CREW_COLUMNS) * 0.18)
	return Transform3D(FACING_LEFT * Basis.from_scale(Vector3.ONE * 1.7), at)


# --- The altar ---------------------------------------------------------------------------------

func _build_box(batch: MeshBatch) -> void:
	var size := Vector3(1.3, 0.62, 0.56)
	var wood := BoozerKit.wood(Color(0.55, 0.36, 0.24), 0.6)
	batch.add_solid(size, Transform3D(Basis.IDENTITY, BOX + Vector3(0.0, size.y / 2.0, 0.0)))
	batch.bevel_box(wood, Vector3(size.x, size.y - 0.1, size.z), Transform3D(Basis.IDENTITY, BOX + Vector3(0.0, (size.y - 0.1) / 2.0 + 0.04, 0.0)), 0.015, false)
	batch.box_at(MegablockKit.flat(Color(0.01, 0.01, 0.01)), Vector3(size.x - 0.1, 0.01, size.z - 0.1), BOX + Vector3(0.0, size.y - 0.055, 0.0), false)
	for i in 12:
		batch.box(wood, Vector3(0.05, 0.05, size.z - 0.04), Transform3D(Basis(Vector3.BACK, PI / 4.0), BOX + Vector3(-0.58 + i * 0.1055, size.y - 0.03, 0.0)), false)
	for side: float in [-1.0, 1.0]:
		batch.bevel_box(wood, Vector3(size.x + 0.1, 0.08, 0.06), Transform3D(Basis.IDENTITY, BOX + Vector3(0.0, size.y, side * size.z / 2.0)), 0.012, false)
		batch.bevel_box(wood, Vector3(0.07, size.y + 0.03, size.z + 0.06), Transform3D(Basis.IDENTITY, BOX + Vector3(side * size.x / 2.0, size.y / 2.0, 0.0)), 0.012, false)
		for y: float in [0.14, 0.48]:
			batch.box_at(BoozerKit.brass(), Vector3(0.12, 0.05, 0.01), BOX + Vector3(side * 0.56, y, -size.z / 2.0 - 0.008), false)
	# A bell to wake them with, and the rope to ring it.
	var rope := Vector3(0.62, BEAM_Y - 0.1, BOX.z - 0.1)
	batch.lathe(BoozerKit.brass(), PackedVector2Array([Vector2(0.0, -0.32), Vector2(0.1, -0.29), Vector2(0.15, -0.18), Vector2(0.12, -0.06), Vector2(0.03, 0.0), Vector2(0.0, 0.0)]), Transform3D(Basis.IDENTITY, rope), 16)
	var cloths: Array[Material] = [FukuGrime.dirty(VERMILION, 0.95), FukuGrime.dirty(HallKit.BONE, 0.95)]
	for strand in 2:
		var last := Vector3.ZERO
		for i in 27:
			var turn := i * 0.8 + strand * PI
			var at := rope + Vector3(cos(turn) * 0.016, -0.3 - i * 0.075, sin(turn) * 0.016)
			if i > 0:
				batch.rod(cloths[strand], 0.019, last, at, true)
			last = at
	batch.lathe(cloths[0], PackedVector2Array([Vector2(0.0, -0.22), Vector2(0.075, -0.22), Vector2(0.05, 0.0), Vector2(0.0, 0.02)]), Transform3D(Basis.IDENTITY, rope + Vector3(0.0, -2.25, 0.0)), 12)
	# Where the incense goes: a bronze bowl of ash on a stand.
	var bronze := MegablockKit.flat(Color(0.12, 0.085, 0.045), 0.4, 0.6)
	batch.lathe(bronze, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.24, 0.0), Vector2(0.2, 0.06), Vector2(0.09, 0.14), Vector2(0.07, 0.42), Vector2(0.13, 0.5), Vector2(0.27, 0.6), Vector2(0.31, 0.74), Vector2(0.33, 0.82), Vector2(0.29, 0.82), Vector2(0.27, 0.77), Vector2(0.0, 0.76)]), Transform3D(Basis.IDENTITY, BURNER), 24)
	batch.cylinder(MegablockKit.flat(Color(0.3, 0.29, 0.27), 1.0), 0.28, 0.01, Transform3D(Basis.IDENTITY, BURNER + Vector3(0.0, 0.775, 0.0)), true, false, 20)
	batch.add_solid(Vector3(0.5, 0.8, 0.5), Transform3D(Basis.IDENTITY, BURNER + Vector3(0.0, 0.4, 0.0)))
	for i in 16:
		var spot := Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * 0.2
		var foot := BURNER + Vector3(spot.x, 0.77, spot.y)
		var tip := foot + Vector3(_rng.randf_range(-0.03, 0.03), _rng.randf_range(0.06, 0.24), _rng.randf_range(-0.03, 0.03))
		batch.rod(MegablockKit.flat(Color(0.16, 0.08, 0.05), 0.9), 0.0035, foot, tip)
		batch.box_at(MegablockKit.glow(Color(1.0, 0.3, 0.06), 4.0), Vector3(0.009, 0.012, 0.009), tip, false)


## Three steps up to the shard, everything on them left by somebody.
func _build_altar(batch: MeshBatch) -> void:
	var gold := MegablockKit.flat(Color(0.36, 0.24, 0.07), 0.35, 0.5)
	var cloth := FukuGrime.dirty(Color(0.36, 0.3, 0.21), 0.95)
	for i in 3:
		var wide := 5.7 - i * 0.9
		var front := ALTAR_Z + i * TIER.x
		var deep := HallOfNames.DEPTH - front
		batch.box_at(_lacquer, Vector3(wide, TIER.y, deep), Vector3(0.1, TIER.y * (i + 0.5) + 0.05, front + deep / 2.0), i == 0)
		batch.bevel_box(gold, Vector3(wide + 0.04, 0.035, 0.04), Transform3D(Basis.IDENTITY, Vector3(0.1, _tier(i) - 0.018, front)), 0.01, false)
		# A runner down the middle, over each edge.
		batch.box_at(cloth, Vector3(1.0, 0.012, TIER.x + 0.02), Vector3(0.0, _tier(i) + 0.004, front + TIER.x / 2.0), false)
		batch.box_at(cloth, Vector3(1.0, TIER.y - 0.06, 0.012), Vector3(0.0, _tier(i) - TIER.y / 2.0 + 0.03, front - 0.026), false)
		batch.box_at(FukuGrime.dirty(VERMILION, 0.95), Vector3(1.0, 0.04, 0.014), Vector3(0.0, _tier(i) - TIER.y + 0.09, front - 0.027), false)
	# Tablets for the ones somebody could afford it for.
	for i in 3:
		var z := ALTAR_Z + (i + 0.62) * TIER.x
		for side: float in [-1.0, 1.0]:
			for k in 4 if i < 2 else 3:
				var tall := 1.0 + 0.16 * i + _rng.randf_range(-0.12, 0.12)
				var at := Vector3(0.1 * i + side * (0.72 + k * 0.42), _tier(i), z + _rng.randf_range(-0.05, 0.05))
				if _rng.randf() < 0.14:
					continue
				var turn := Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.14, 0.14)), at)
				batch.bevel_box(gold, Vector3(0.24, 0.05, 0.13) * tall, turn * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.025, 0.0)), 0.01, false)
				batch.bevel_box(_lacquer, Vector3(0.17, 0.4, 0.03) * tall, turn * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05 + 0.2 * tall, 0.0)), 0.01, false)
				batch.quad_from_sheet(HallKit.art("tablets"), Vector2(0.15, 0.375) * tall, turn * Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.05 + 0.2 * tall, -0.017 * tall)), Rect2((_rng.randi() % 4) / 4.0, 0.0, 0.25, 1.0))
	# Oranges, piled the way you do, and a bowl of rice with the sticks in.
	var orange := MegablockKit.flat(Color(0.62, 0.24, 0.03), 0.6)
	for x: float in [-0.3, 0.3]:
		var dish := Vector3(x, _tier(1) + 0.01, ALTAR_Z + TIER.x + 0.2)
		batch.lathe(gold, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.03, 0.05), Vector2(0.13, 0.08), Vector2(0.0, 0.075)]), Transform3D(Basis.IDENTITY, dish), 16)
		for spot: Vector3 in [Vector3(-0.045, 0.12, -0.03), Vector3(0.045, 0.12, -0.03), Vector3(0.0, 0.12, 0.05), Vector3(0.0, 0.19, 0.0)]:
			batch.lathe(orange, PackedVector2Array([Vector2(0.0, -0.042), Vector2(0.034, -0.027), Vector2(0.046, 0.0), Vector2(0.034, 0.027), Vector2(0.0, 0.038)]), Transform3D(Basis.IDENTITY, dish + spot), 10)
	var rice := Vector3(0.0, _tier(0) + 0.01, ALTAR_Z + 0.2)
	batch.lathe(MegablockKit.flat(Color(0.16, 0.22, 0.3), 0.3), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.04, 0.0), Vector2(0.085, 0.075), Vector2(0.0, 0.07)]), Transform3D(Basis.IDENTITY, rice), 16)
	batch.lathe(MegablockKit.flat(Color(0.62, 0.6, 0.54), 0.9), PackedVector2Array([Vector2(0.078, 0.07), Vector2(0.05, 0.115), Vector2(0.0, 0.13)]), Transform3D(Basis.IDENTITY, rice), 16)
	for side: float in [-1.0, 1.0]:
		batch.rod(FurnitureKit.paint(VERMILION), 0.004, rice + Vector3(side * 0.012, 0.08, 0.0), rice + Vector3(side * 0.02, 0.3, 0.0))
	for spot: Vector3 in [Vector3(-2.55, _tier(0), 6.95), Vector3(2.75, _tier(0), 6.95), Vector3(-2.1, _tier(1), 7.5), Vector3(2.3, _tier(1), 7.5)]:
		HallKit.flowers(self, batch, spot, _rng)
		HallKit.flowers(self, batch, spot + Vector3(0.14, 0.0, 0.1), _rng)
	# The shard this place started with, in a dish of its own.
	var dais := Vector3(0.0, _tier(2), ALTAR_Z + TIER.x * 2.0 + 0.36)
	batch.lathe(gold, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.2, 0.0), Vector2(0.12, 0.08), Vector2(0.27, 0.17), Vector2(0.0, 0.15)]), Transform3D(Basis.IDENTITY, dais), 20)
	for splinter: Array in [[0.0, 0.0, 0.85, 0.085, 0.1], [0.11, 0.02, 0.5, 0.055, -0.35], [-0.1, 0.03, 0.42, 0.05, 0.42], [0.02, -0.1, 0.3, 0.045, 0.1], [0.07, -0.08, 0.2, 0.03, -0.6]]:
		var tall: float = splinter[2]
		var thick: float = splinter[3]
		batch.lathe(MegablockKit.glow(Color(0.08, 0.5, 1.0), 1.1 if tall > 0.6 else 0.7), PackedVector2Array([Vector2(thick * 0.6, 0.0), Vector2(thick, tall * 0.3), Vector2(thick * 0.8, tall * 0.72), Vector2(0.0, tall)]), Transform3D(Basis(Vector3.BACK, splinter[4]), dais + Vector3(splinter[0], 0.13, splinter[1])), 6)


static func _tier(i: int) -> float:
	return TIER.y * (i + 1) + 0.05


## A round paper window with a lamp behind it, and cloths either side.
func _build_window(batch: MeshBatch) -> void:
	var middle := Vector3(0.0, 2.55, HallOfNames.DEPTH - 0.05)
	var radius := 1.12
	var flat := Basis(Vector3.RIGHT, PI / 2.0)
	batch.cylinder(BoozerKit.lit_paper(Color(0.95, 0.42, 0.16), 0.2), radius, 0.02, Transform3D(flat, middle), true, false, 40)
	for i in 40:
		var a := Vector2.from_angle(TAU * i / 40.0) * radius
		var b := Vector2.from_angle(TAU * (i + 1) / 40.0) * radius
		batch.rod(_lacquer, 0.055, middle + Vector3(a.x, a.y, -0.03), middle + Vector3(b.x, b.y, -0.03))
	for i in 7:
		var off := (i - 3) * 0.3
		var reach := sqrt(radius * radius - off * off)
		batch.box_at(_dark, Vector3(0.022, reach * 2.0, 0.02), middle + Vector3(off, 0.0, -0.025), false)
		if i % 2 == 1:
			batch.box_at(_dark, Vector3(reach * 2.0, 0.022, 0.02), middle + Vector3(0.0, off, -0.03), false)
	var words: Array[String] = ["忘れじ", "名を呼べ", "灯を絶やすな", "安らかに"]
	for i in 4:
		var x: float = [2.95, 1.75, -1.6, -2.75][i]
		var at := Vector3(x, 2.5, HallOfNames.DEPTH - 0.09)
		batch.box_at(FurnitureKit.cloth(Color(0.36, 0.31, 0.22)), Vector3(0.52, 2.0, 0.012), at, false)
		batch.box_at(FukuGrime.dirty(VERMILION, 0.95), Vector3(0.52, 0.07, 0.016), at + Vector3(0.0, -0.9, 0.0), false)
		batch.rod(_dark, 0.02, at + Vector3(-0.32, 1.0, 0.0), at + Vector3(0.32, 1.0, 0.0), true)
		HallKit.lettering(self, words[i], at + Vector3(0.0, 0.05, -0.012), 180.0, minf(0.4, 1.68 / words[i].length()), HallFront.INK, true)


## Several people's worth of candles.
func _build_candles(batch: MeshBatch) -> void:
	for i in 40:
		var tier := i % 3
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * _rng.randf_range(0.55, 2.5 - tier * 0.42)
		HallKit.candle(batch, Vector3(x, _tier(tier), ALTAR_Z + tier * TIER.x + _rng.randf_range(0.05, 0.17)), _rng.randf_range(0.05, 0.2), _rng.randf() < 0.85)
	for i in 14:
		HallKit.candle(batch, Vector3(_rng.randf_range(-0.42, 0.42), _tier(2) + 0.008, 7.82 + _rng.randf_range(0.0, 0.1)), _rng.randf_range(0.04, 0.1))
	for side: float in [-1.0, 1.0]:
		var stand := Vector3(side * 1.45 + 0.05, 0.0, 6.42)
		batch.lathe(FurnitureKit.black_iron(), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.15, 0.0), Vector2(0.13, 0.03), Vector2(0.02, 0.07), Vector2(0.016, 1.05), Vector2(0.12, 1.12), Vector2(0.0, 1.11)]), Transform3D(Basis.IDENTITY, stand), 14)
		HallKit.candle(batch, stand + Vector3(0.0, 1.115, 0.0), 0.24)
	for side: float in [-1.0, 1.0]:
		for i in 9:
			if side < 0.0 and i in [2, 3, 4, 5]:
				continue
			HallKit.candle(batch, Vector3((LEFT if side < 0.0 else RIGHT) - side * 0.1, 0.645, 0.85 + i * 0.38 + _rng.randf_range(-0.1, 0.1)), _rng.randf_range(0.03, 0.09), _rng.randf() < 0.6)


# --- Loose things ------------------------------------------------------------------------------

func _build_extras() -> void:
	HallKit.lettering(self, "御籤", Vector3(LEFT + 0.17, 2.16, CABINET.z - 0.1), 90.0, 0.33, Color(0.72, 0.52, 0.2), true)
	BoozerKit.text(self, "FORTUNES", Vector3(LEFT + 0.17, 1.74, CABINET.z - 0.1), 90.0, 40, Color(0.6, 0.54, 0.42), false, 0.0016)
	HallKit.lettering(self, "奉納", BOX + Vector3(0.0, 0.33, -0.3), 180.0, 0.3, HallFront.INK)
	HallKit.lettering(self, "第四十一班", CREW_BOARD + Vector3(-0.105, 1.07, 0.0), -90.0, 0.2, Color(0.62, 0.42, 0.1))
	BoozerKit.text(self, "DAGBORE CREW 41", CREW_BOARD + Vector3(-0.105, 0.89, 0.0), -90.0, 44, Color(0.6, 0.54, 0.42), false, 0.0018)
	# Ren's rates, inside the door.
	BoozerKit.text(self, "NAMES  5 KIN\nWRITTEN WHILE YOU WAIT.\nTHEY'VE WAITED LONG ENOUGH.", DESK + Vector3(-0.335, 0.52, 0.0), -90.0, 44, Color(0.62, 0.55, 0.42), false, 0.0016)
	HallKit.lettering(self, "寄進", PAID_RACK + Vector3(0.07, 0.36, 0.0), 90.0, 0.24, Color(0.72, 0.52, 0.2))
	FurnitureKit.rug(self, Vector3(0.0, 0.02, 2.55), Vector2(1.25, 4.1), 0.0, Color(0.2, 0.035, 0.025), Color(0.36, 0.25, 0.09))
	# The names nobody has paid for.
	GrimeKit.model(self, "wicker_basket_01", Vector3(3.5, 0.0, 1.1), 20.0, 2.0, false)
	GrimeKit.model(self, "old_military_crate", Vector3(3.45, 0.0, 6.65), 96.0)
	var tags: Array[Transform3D] = []
	var cells: Array[int] = []
	for i in 34:
		var spot := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf() * 0.17
		tags.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, _rng.randf_range(-1.4, -0.5)), Vector3(3.5 + spot.x, 0.36 + _rng.randf() * 0.12, 1.1 + spot.y)))
		cells.append(HallKit.any_tag(_rng))
	HallKit.tags(self, "UnpaidTags", tags, cells, _rng, 0.0)
	# Crew 41's.
	var crew: Array[Transform3D] = []
	var names: Array[int] = []
	for i in CREW_COLUMNS * CREW_ROWS:
		crew.append(_crew_place(i))
		names.append(_rng.randi() % HallKit.BRANNICK)
	names[VISITED[0]] = HallKit.BRANNICK
	names[VISITED[1]] = HallKit.QUILL
	HallKit.tags(self, "CrewTags", crew, names, _rng, 0.6)
	var thread := MeshBatch.new()
	for i in VISITED:
		var at := _crew_place(i).origin
		for turn in 3:
			var y := at.y - 0.05 - turn * 0.012
			for face: float in [-0.012, 0.012]:
				thread.rod(MegablockKit.glow(Color(0.9, 0.05, 0.03), 0.6), 0.004, Vector3(at.x + face, y, at.z - 0.07), Vector3(at.x + face, y + 0.01, at.z + 0.07))
		thread.rod(MegablockKit.glow(Color(0.9, 0.05, 0.03), 0.6), 0.004, at + Vector3(-0.014, -0.07, 0.0), at + Vector3(-0.016, -0.3, 0.02))
	_threads = thread.build(self, "RedThreads", false)
	_threads.visible = false
	for i in 3:
		var helmet := GearVisuals.make_miners_helmet()
		helmet.position = Vector3(RIGHT - 0.18, 0.69, CREW_BOARD.z - 0.5 + i * 0.5)
		helmet.rotation_degrees.y = -90.0 + _rng.randf_range(-30.0, 30.0)
		add_child(helmet)
	# Paid for: seven to start with, and room for yours.
	var rack := MeshBatch.new()
	var paid: Array[Transform3D] = []
	var paid_cells: Array[int] = []
	for row in PAID_ROWS:
		var y := PAID_RACK.y - row * 0.33
		rack.rod(BoozerKit.brass(), 0.01, PAID_RACK + Vector3(0.07, y - PAID_RACK.y, -0.5), PAID_RACK + Vector3(0.07, y - PAID_RACK.y, 0.5))
		for i in PAID_COLUMNS:
			paid.append(Transform3D(FACING_RIGHT * Basis.from_scale(Vector3.ONE * 1.4), PAID_RACK + Vector3(0.09, y - PAID_RACK.y - 0.004, 0.43 - i * 0.123)))
			var yours := paid_cells.size() - PAID_BEFORE
			paid_cells.append(_rng.randi() % HallKit.BRANNICK if yours < 0 else int(NamesLines.UNPAID[yours % NamesLines.UNPAID.size()][0]))
	rack.bevel_box(_lacquer, Vector3(0.05, 0.36, 0.62), Transform3D(Basis.IDENTITY, PAID_RACK + Vector3(0.04, 0.36, 0.0)), 0.012, false)
	rack.build(self, "PaidRack", false)
	_paid = HallKit.tags(self, "PaidTags", paid, paid_cells, _rng, 0.6)
	for i in paid.size():
		_paid.multimesh.set_instance_color(i, Color(1.35, 1.25, 1.1))  # New wood.
	show_paid(0)
	var sallow: Array[Transform3D] = [Transform3D(Basis.from_scale(Vector3.ONE * 1.8), Vector3.ZERO)]
	_sallow = Node3D.new()
	_sallow.name = "Sallow"
	_sallow.position = HOOK
	add_child(_sallow)
	HallKit.tags(_sallow, "Tag", sallow, [HallKit.SALLOW] as Array[int], _rng, 0.8)
	show_sallow("")
	HallKit.strips(self, "TiedFortunes", _paper_places, _rng, 1.0)
	_tied = HallKit.strips(self, "YourFortune", [_knot(WIRES + Vector3(0.012, 1.465, -0.1))] as Array[Transform3D], _rng, 1.0)
	_tied.multimesh.set_instance_color(0, Color(1.5, 1.2, 1.1))
	_tied.visible = false


func _build_lights() -> void:
	HallKit.lamp(self, "Bulb", DESK + Vector3(-0.1, 2.2, 0.0), Color(1.0, 0.78, 0.5), 2.4, 5.2)
	HallKit.lamp(self, "AltarGlow", Vector3(0.0, 2.1, 6.55), Color(1.0, 0.55, 0.24), 2.6, 5.4, PracticalLight.Kind.FIRE)
	HallKit.lamp(self, "FortuneCandles", Vector3(LEFT + 0.95, 1.75, 3.4), Color(1.0, 0.6, 0.3), 1.6, 3.8, PracticalLight.Kind.FIRE)
	HallKit.lamp(self, "CrewCandles", Vector3(RIGHT - 0.95, 1.35, 5.3), Color(1.0, 0.58, 0.27), 1.6, 3.2, PracticalLight.Kind.FIRE)
	HallKit.lamp(self, "ShardGlow", Vector3(0.0, 2.2, 7.5), SHARD, 1.6, 2.8)


## Three thin threads of smoke off the incense.
func _build_smoke() -> void:
	var smoke := CPUParticles3D.new()
	smoke.name = "Smoke"
	smoke.position = BURNER + Vector3(0.0, 0.98, 0.0)
	smoke.amount = 36
	smoke.lifetime = 5.0
	smoke.preprocess = 5.0
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = 0.1
	smoke.direction = Vector3.UP
	smoke.spread = 6.0
	smoke.gravity = Vector3(0.0, 0.03, 0.0)
	smoke.initial_velocity_min = 0.22
	smoke.initial_velocity_max = 0.36
	smoke.angle_max = 360.0
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.25))
	grow.add_point(Vector2(1.0, 1.0))
	smoke.scale_amount_curve = grow
	smoke.scale_amount_min = 0.7
	smoke.scale_amount_max = 1.2
	smoke.color_ramp = AtmosphereFx.fade_ramp(Color(0.62, 0.55, 0.5, 0.075), 0.12, 0.4)
	smoke.mesh = AtmosphereFx.quad(0.55, AtmosphereFx.particle_material(AtmosphereFx.soft_dot()))
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(smoke)
