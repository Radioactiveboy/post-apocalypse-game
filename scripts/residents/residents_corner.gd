class_name ResidentsCorner
extends Node3D
## The Residents' Association's end of the row, where it turns the corner into
## the alley: the front carried on to the alley's mouth, its face down the
## alley, and the strip inside with the stair up to the meeting hall
## (ResidentsHall) and the back door out of the office. Built in the shop's own
## space (see Residents), as a child of it.
##
## BackOfHouse.build_alley leaves its near side to this one, and leaves the
## alley's mouth open to the ceiling, so the corner shows from the concourse.

const DEPTH := Shop.DEPTH
const FRONT_WALL := Shop.FRONT_WALL
## Where the shop's own frontage stops, and the alley's edge.
const INNER := Shop.WIDTH / 2.0
const EDGE := Residents.EDGE
const WALL := 0.3
const INSIDE := EDGE - WALL
const UP := Residents.UPSTAIRS
## Under the hall's floor.
const UNDER := UP - 0.25
## How far the plaster stands off the front. The first gallery's posters go up
## under it.
const FACE := 0.045
## The stair: its foot and its top, along Z.
const FOOT := 1.55
const TOP := 6.95
## Where the hall's floor is cut away over it.
const WELL := Rect2(INNER, 3.2, INSIDE - INNER, TOP - 3.2)
## The way in from the public side, and from the back office, through the
## shop's wall.
const ARCH := Vector2(0.44, 1.32)
const OFFICE_WAY := Vector2(6.2, 7.2)
const WAY_HIGH := 2.12
## The back door, in the alley's wall.
const BACK_DOOR := Vector2(6.2, 7.22)
const BACK_DOOR_HIGH := 2.14
## Closes off the space under the stair, short of the back door.
const CUPBOARD := 5.55
## Walls to build on: X along, Y up, +Z out into the open.
const STREET := Transform3D(Basis(Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 1.0, 0.0), Vector3(0.0, 0.0, -1.0)), Vector3.ZERO)
const ALLEY := Transform3D(Basis(Vector3(0.0, 0.0, -1.0), Vector3(0.0, 1.0, 0.0), Vector3(1.0, 0.0, 0.0)), Vector3(EDGE, 0.0, 0.0))
## The windows upstairs, as [wall, from, to, sill, head, panes].
const WINDOWS: Array = [
	[STREET, -6.12, -4.42, 4.85, 6.5, 4], [ALLEY, -2.3, -0.42, 4.85, 6.5, 4],
	[STREET, -3.35, -1.2, 6.3, 7.2, 5], [STREET, 1.2, 3.35, 6.3, 7.2, 5],
	[ALLEY, -4.95, -3.25, 5.1, 6.5, 4], [ALLEY, -7.4, -5.7, 5.1, 6.5, 4],
]

var door: ResidentsDoor
## The paper in the windows upstairs, lit by whatever's on in there.
var paper: StandardMaterial3D

var _day_lights: Array[Light3D] = []
var _timber: Material
var _dark: Material
var _pale: Material
var _paint: Material
var _plaster: Material
var _concrete: Material
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 1301
	_concrete = MegablockKit.old_concrete()
	_timber = BoozerKit.wood(Color(0.55, 0.4, 0.3), 0.75)
	_dark = BoozerKit.wood(Color(0.33, 0.24, 0.19), 0.85)
	_pale = BoozerKit.wood(Color(0.95, 0.76, 0.55), 0.7)
	_paint = ResidentsKit.aged(ResidentsKit.CELADON, 0.6)
	_plaster = ResidentsKit.aged(Color(0.3, 0.265, 0.19), 0.9)
	paper = StandardMaterial3D.new()
	paper.albedo_color = Color(0.42, 0.33, 0.21)
	paper.roughness = 0.9
	paper.emission_enabled = true
	paper.emission = Color(0.95, 0.6, 0.27)
	for part: Array in [["Walls", _build_walls], ["Front", _build_front], ["Upper", _build_upper], ["AlleyFace", _build_alley_face], ["Stair", _build_stair], ["Lobby", _build_lobby], ["BackWay", _build_back_way], ["CornerPapers", _build_papers]]:
		var batch := MeshBatch.new()
		(part[1] as Callable).call(batch)
		batch.build(self, part[0], part[0] != "CornerPapers")
	_build_roof()
	_build_props()
	_build_lights()
	door = ResidentsDoor.new()
	door.name = "BackDoor"
	door.position = Vector3(EDGE - 0.16, 0.0, (BACK_DOOR.x + BACK_DOOR.y) / 2.0)
	door.rotation.y = PI / 2.0
	add_child(door)
	light_up(1.0)


## How bright it is behind the paper upstairs: 0 to 1, and more for a meeting.
func light_up(level: float) -> void:
	paper.emission_energy_multiplier = 0.02 + 0.55 * level


func keep_hours(open: bool) -> void:
	for light in _day_lights:
		light.visible = open
	door.set_locked(not open)


# --- Outside -----------------------------------------------------------------------

func _build_walls(batch: MeshBatch) -> void:
	var h := Megablock.CEILING
	var mid := (INNER + EDGE) / 2.0
	batch.box_at(_concrete, Vector3(EDGE - INNER, h, FRONT_WALL), Vector3(mid, h / 2.0, FRONT_WALL / 2.0))
	batch.box_at(_concrete, Vector3(EDGE - INNER, h, Shop.BACK_WALL), Vector3(mid, h / 2.0, DEPTH + Shop.BACK_WALL / 2.0))
	# The alley's wall, round the back door.
	for piece: Array in [[Vector2(FRONT_WALL, BACK_DOOR.x), 0.0], [BACK_DOOR, BACK_DOOR_HIGH], [Vector2(BACK_DOOR.y, DEPTH), 0.0]]:
		var span: Vector2 = piece[0]
		var foot: float = piece[1]
		batch.box_at(_concrete, Vector3(WALL, h - foot, span.y - span.x), Vector3(EDGE - WALL / 2.0, (h + foot) / 2.0, (span.x + span.y) / 2.0))


## The ground floor's front, carried on to the corner and a little way round it.
func _build_front(batch: MeshBatch) -> void:
	var plaster := ResidentsKit.aged(Color(0.36, 0.33, 0.24), 0.9)
	for run: Array in [[STREET, -EDGE, -INNER], [ALLEY, -2.42, 0.0]]:
		var wall: Transform3D = run[0]
		var from: float = run[1]
		var to: float = run[2]
		_face(batch, _paint, wall, Vector2(from, to), Vector2(0.0, 0.95), 0.03)
		_face(batch, plaster, wall, Vector2(from, to), Vector2(0.95, 3.4), 0.02)
		var x := from + 0.12
		while x < to - 0.02:
			batch.box(_paint, Vector3(0.03, 0.95, 0.02), wall * Transform3D(Basis.IDENTITY, Vector3(x, 0.475, 0.036)), false)
			x += 0.2
		batch.bevel_box(_timber, Vector3(to - from, 0.07, 0.13), wall * Transform3D(Basis.IDENTITY, Vector3((from + to) / 2.0, 0.97, 0.048)), 0.012, false)
	# Where the boards give out down the alley.
	batch.box(_timber, Vector3(0.12, 3.4, 0.09), ALLEY * Transform3D(Basis.IDENTITY, Vector3(-2.46, 1.7, 0.03)), false)
	# A lamp behind paper at the foot of the stair, both sides of the corner.
	_shoji(batch, STREET, Vector2(-6.05, -4.5), Vector2(1.95, 2.85), 4, BoozerKit.lit_paper(Color(0.8, 0.55, 0.28), 0.42), 2)
	_shoji(batch, ALLEY, Vector2(-1.95, -0.5), Vector2(1.95, 2.85), 4, BoozerKit.lit_paper(Color(0.8, 0.55, 0.28), 0.42), 3)
	# The post the whole corner hangs off, and iron round the foot of it where
	# the carts come by.
	batch.bevel_box(_dark, Vector3(0.24, 8.25, 0.24), Transform3D(Basis.IDENTITY, Vector3(EDGE - 0.03, 4.125, 0.03)), 0.025, false)
	batch.bevel_box(MegablockKit.rusted_metal(), Vector3(0.29, 1.05, 0.29), Transform3D(Basis.IDENTITY, Vector3(EDGE - 0.03, 0.525, 0.03)), 0.02, false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(0.3, 0.32, 0.3), Transform3D(Basis.IDENTITY, Vector3(EDGE - 0.03, 0.72, 0.03)), false)
	for x: float in [4.35, 6.2]:
		batch.rod(_timber, 0.05, Vector3(x, 2.85, 0.0), Vector3(x, 3.4, -0.85), true)


## Timber and plaster upstairs, under a roof of its own.
func _build_upper(batch: MeshBatch) -> void:
	var top := 8.25
	for run: Array in [[STREET, -EDGE, INNER, [-6.27, -4.2, -3.55, -1.02, 1.02, 3.55]], [ALLEY, -DEPTH - 0.3, 0.0, [-8.6, -7.6, -5.32, -3.1, -2.48, -0.27]]]:
		var wall: Transform3D = run[0]
		var span := Vector2(run[1], run[2])
		var low := 3.4 if wall == STREET else 4.35
		_face(batch, _plaster, wall, span, Vector2(low, top), FACE)
		for x: float in run[3]:
			batch.box(_dark, Vector3(0.15, top - low, 0.07), wall * Transform3D(Basis.IDENTITY, Vector3(x, (top + low) / 2.0, 0.045)), false)
		for y: float in [low + 0.08, 7.35] if wall == ALLEY else [5.9, 7.35]:
			batch.box(_dark, Vector3(span.y - span.x, 0.14, 0.06), wall * Transform3D(Basis.IDENTITY, Vector3((span.x + span.y) / 2.0, y, 0.045)), false)
	for i in WINDOWS.size():
		var window: Array = WINDOWS[i]
		_shoji(batch, window[0], Vector2(window[1], window[2]), Vector2(window[3], window[4]), window[5], paper, i)
	# A rail along the foot of the corner windows, with what's been put out on it.
	for run: Array in [[STREET, -6.35, -4.3], [ALLEY, -2.4, -0.1]]:
		var wall: Transform3D = run[0]
		var wide: float = run[2] - run[1]
		var mid: float = (run[1] + run[2]) / 2.0
		batch.box(_dark, Vector3(wide, 0.06, 0.34), wall * Transform3D(Basis.IDENTITY, Vector3(mid, 4.62, 0.2)), false)
		for y: float in [4.85, 5.12]:
			batch.box(_dark, Vector3(wide, 0.045, 0.045), wall * Transform3D(Basis.IDENTITY, Vector3(mid, y, 0.35)), false)
		var bars := roundi(wide / 0.24)
		for i in bars + 1:
			batch.box(_dark, Vector3(0.03, 0.5, 0.03), wall * Transform3D(Basis.IDENTITY, Vector3(mid - wide / 2.0 + wide * i / bars, 4.88, 0.35)), false)


## Down the alley: the back door, and everything that's been screwed to the
## wall round it.
func _build_alley_face(batch: MeshBatch) -> void:
	var mid := -(BACK_DOOR.x + BACK_DOOR.y) / 2.0
	var wide := BACK_DOOR.y - BACK_DOOR.x
	for side: float in [-1.0, 1.0]:
		batch.box(_dark, Vector3(0.12, BACK_DOOR_HIGH + 0.06, WALL + 0.1), ALLEY * Transform3D(Basis.IDENTITY, Vector3(mid + side * (wide / 2.0 + 0.03), (BACK_DOOR_HIGH + 0.06) / 2.0, -WALL / 2.0)), false)
	batch.box(_dark, Vector3(wide + 0.3, 0.14, WALL + 0.12), ALLEY * Transform3D(Basis.IDENTITY, Vector3(mid, BACK_DOOR_HIGH + 0.05, -WALL / 2.0)), false)
	batch.box(MegablockKit.metal_panel(Color(0.32, 0.3, 0.27)), Vector3(wide, 0.02, WALL + 0.16), ALLEY * Transform3D(Basis.IDENTITY, Vector3(mid, 0.012, -WALL / 2.0 + 0.04)), false)
	# A tin hood.
	var tin := MegablockKit.rusted_metal()
	batch.box(tin, Vector3(wide + 0.7, 0.03, 0.75), ALLEY * Transform3D(Basis(Vector3.RIGHT, 0.32), Vector3(mid, 2.62, 0.34)), false)
	for side: float in [-1.0, 1.0]:
		batch.rod(FurnitureKit.black_iron(), 0.018, ALLEY * Vector3(mid + side * 0.7, 2.35, 0.0), ALLEY * Vector3(mid + side * 0.7, 2.56, 0.5))
	# The plate by the door, and a bell push nobody's wired to anything.
	batch.bevel_box(_timber, Vector3(0.34, 1.02, 0.05), ALLEY * Transform3D(Basis.IDENTITY, Vector3(mid + 0.88, 1.62, 0.025)), 0.012, false)
	batch.box(FurnitureKit.black_iron(), Vector3(0.09, 0.13, 0.03), ALLEY * Transform3D(Basis.IDENTITY, Vector3(mid - 0.72, 1.3, 0.015)), false)
	batch.cylinder(MegablockKit.flat(Color(0.4, 0.05, 0.03), 0.4), 0.022, 0.02, ALLEY * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(mid - 0.72, 1.3, 0.035)))
	# Old letterboxes, for a building with a post round.
	for i in 6:
		var at := Vector3(-5.45 + (i % 3) * 0.33, 2.35 - (i / 3) * 0.3, 0.07)
		batch.bevel_box(ResidentsKit.aged([Color(0.3, 0.12, 0.08), Color(0.2, 0.25, 0.22), Color(0.3, 0.28, 0.22)][i * 5 % 3], 0.6), Vector3(0.3, 0.26, 0.14), ALLEY * Transform3D(Basis.IDENTITY, at), 0.01, false)
		batch.box(MegablockKit.flat(Color(0.02, 0.02, 0.02)), Vector3(0.2, 0.022, 0.01), ALLEY * Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.05, 0.068)), false)


## A paper window facing out of `wall`: `x` and `y` are its edges. One pane has
## been patched with something else.
func _shoji(batch: MeshBatch, wall: Transform3D, x: Vector2, y: Vector2, panes: int, sheet: Material, patched: int) -> void:
	var wide := (x.y - x.x) / panes
	var tall := y.y - y.x
	var mid := (y.x + y.y) / 2.0
	batch.box(sheet, Vector3(x.y - x.x, tall, 0.02), wall * Transform3D(Basis.IDENTITY, Vector3((x.x + x.y) / 2.0, mid, 0.055)), false)
	for i in panes + 1:
		batch.box(_timber, Vector3(0.09 if i in [0, panes] else 0.055, tall + 0.05, 0.08), wall * Transform3D(Basis.IDENTITY, Vector3(x.x + i * wide, mid, 0.055)), false)
	for edge: float in [y.x, y.y]:
		batch.box(_timber, Vector3(x.y - x.x + 0.14, 0.09, 0.1), wall * Transform3D(Basis.IDENTITY, Vector3((x.x + x.y) / 2.0, edge, 0.058)), false)
	var rows := maxi(roundi(tall / 0.32), 2)
	for j in range(1, rows):
		batch.box(_timber, Vector3(x.y - x.x, 0.018, 0.03), wall * Transform3D(Basis.IDENTITY, Vector3((x.x + x.y) / 2.0, y.x + tall * j / rows, 0.062)), false)
	for i in panes:
		batch.box(_timber, Vector3(0.018, tall, 0.03), wall * Transform3D(Basis.IDENTITY, Vector3(x.x + (i + 0.5) * wide, mid, 0.063)), false)
	var at := Vector3(x.x + (patched % panes + 0.27) * wide, y.x + tall * ((patched % rows) + 0.5) / rows, 0.069)
	batch.quad_from_sheet(ResidentsKit.sheet(), Vector2(wide * 0.46, tall / rows * 0.92), wall * Transform3D(Basis(Vector3.BACK, 0.03), at), ResidentsKit.uv("notice", patched))


## Tiles over the lot, round the corner and down the alley.
func _build_roof() -> void:
	var street := MeshBatch.new()
	ResidentsKit.eave(street, -4.05, EDGE + 0.85, Vector2(8.42, 0.0), Vector2(7.78, -1.1))
	street.build(self, "RoofStreet")
	var turned := Node3D.new()
	turned.name = "RoofAlley"
	turned.position.x = EDGE
	turned.rotation.y = -PI / 2.0
	add_child(turned)
	var alley := MeshBatch.new()
	ResidentsKit.eave(alley, -0.85, DEPTH + 0.2, Vector2(8.42, 0.0), Vector2(7.78, -0.95))
	alley.build(turned, "Tiles")
	var ridge := MeshBatch.new()
	var tile := MegablockKit.flat(Color(0.05, 0.1, 0.09), 0.45, 0.1)
	ridge.rod(tile, 0.11, Vector3(EDGE, 8.5, 0.0), Vector3(EDGE + 1.0, 8.02, -1.15), true)
	ridge.build(self, "Hip")


# --- Inside: the stair, and the way through at the back ------------------------------

func _build_stair(batch: MeshBatch) -> void:
	var x := Vector2(INNER + 0.02, INSIDE - 0.02)
	var mid := (x.x + x.y) / 2.0
	var steps := 22
	var tread := (TOP - FOOT) / steps
	var rise := UP / steps
	for i in steps:
		var z := FOOT + (i + 0.5) * tread
		var y := (i + 1) * rise
		batch.box(_timber, Vector3(x.y - x.x, 0.05, tread + 0.03), Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.006, 0.006)), Vector3(mid, y - 0.025, z)), false)
		batch.box(_dark, Vector3(x.y - x.x, rise, 0.03), Transform3D(Basis.IDENTITY, Vector3(mid, y - rise / 2.0 - 0.02, z - tread / 2.0 + 0.02)), false)
		# Worn pale down the middle, and brass on the edge where there's any left.
		if i % 5 != 3:
			batch.box(BoozerKit.brass(), Vector3(0.95, 0.008, 0.035), Transform3D(Basis.IDENTITY, Vector3(mid, y + 0.003, z - tread / 2.0)), false)
	# Its underside, which is the back lobby's ceiling, and what your feet are on.
	var from := Vector3(mid, 0.0, FOOT - 0.12)
	var to := Vector3(mid, UP, TOP)
	var run := to - from
	var slope := Basis(Vector3.RIGHT, -atan2(run.y, run.z))
	batch.add_solid(Vector3(x.y - x.x + 0.04, 0.3, run.length()), Transform3D(slope, (from + to) / 2.0 - slope.y * 0.15))
	batch.box(_dark, Vector3(x.y - x.x, 0.06, run.length() * 0.94), Transform3D(slope, (from + to) / 2.0 - slope.y * 0.27), false)
	for side: float in [x.x + 0.03, x.y - 0.03]:
		batch.box(_dark, Vector3(0.05, 0.34, run.length()), Transform3D(slope, Vector3(side, 0.0, 0.0) + ((from + to) / 2.0 + slope.y * 0.02) * Vector3(0.0, 1.0, 1.0)), false)
	# Handrails, one of them rope.
	batch.rod(_timber, 0.03, Vector3(x.y - 0.1, 0.92, FOOT), Vector3(x.y - 0.1, UP + 0.92, TOP), true)
	for i in 5:
		var at := Vector3(x.y, lerpf(0.92, UP + 0.92, (i + 0.5) / 5.0), lerpf(FOOT, TOP, (i + 0.5) / 5.0))
		batch.rod(FurnitureKit.black_iron(), 0.012, at + Vector3(0.02, -0.08, 0.0), at + Vector3(-0.1, 0.0, 0.0))
	var rope := FurnitureKit.cloth(Color(0.34, 0.27, 0.16))
	for i in 7:
		var a := lerpf(0.0, 0.42, i / 7.0)
		var b := lerpf(0.0, 0.42, (i + 1) / 7.0)
		var sag := func(t: float) -> float: return -0.09 * absf(sin(t / 0.42 * PI * 2.0))
		batch.rod(rope, 0.022, Vector3(x.x + 0.07, 0.95 + UP * a + sag.call(a), lerpf(FOOT, TOP, a)), Vector3(x.x + 0.07, 0.95 + UP * b + sag.call(b), lerpf(FOOT, TOP, b)), true)


func _build_lobby(batch: MeshBatch) -> void:
	var mid := (INNER + INSIDE) / 2.0
	var wide := INSIDE - INNER
	var cream := ResidentsKit.aged(Color(0.33, 0.29, 0.19), 0.9)
	# Lino at the foot of the stair, bare screed at the back.
	batch.box_at(ResidentsKit.aged(Color(0.1, 0.15, 0.12), 0.5), Vector3(wide, 0.014, FOOT + 0.1 - FRONT_WALL), Vector3(mid, 0.006, (FRONT_WALL + FOOT + 0.1) / 2.0), false)
	# Boards to the elbow and cream above, on whichever walls you can see.
	_dado(batch, cream, Vector3(INSIDE, 0.0, 0.0), -PI / 2.0, Vector2(FRONT_WALL, BACK_DOOR.x - 0.08), Vector2(0.0, UNDER))
	_dado(batch, cream, Vector3(INNER, 0.0, 0.0), PI / 2.0, Vector2(ARCH.y + 0.06, OFFICE_WAY.x - 0.06), Vector2(0.0, UNDER))
	for over: Vector2 in [ARCH, OFFICE_WAY]:
		batch.box_at(cream, Vector3(0.02, UNDER - WAY_HIGH, over.y - over.x), Vector3(INNER + 0.01, (UNDER + WAY_HIGH) / 2.0, (over.x + over.y) / 2.0), false)
	batch.box_at(cream, Vector3(wide, UNDER - 1.25, 0.02), Vector3(mid, (UNDER + 1.25) / 2.0, FRONT_WALL + 0.01), false)
	batch.box_at(_paint, Vector3(wide, 1.25, 0.03), Vector3(mid, 0.625, FRONT_WALL + 0.015), false)
	# Frames round both ways through.
	for way: Vector2 in [ARCH, OFFICE_WAY]:
		for z: float in [way.x, way.y]:
			batch.box_at(_timber, Vector3(0.2, WAY_HIGH + 0.05, 0.09), Vector3(INNER - 0.04, (WAY_HIGH + 0.05) / 2.0, z), false)
		batch.box_at(_timber, Vector3(0.22, 0.12, way.y - way.x + 0.09), Vector3(INNER - 0.04, WAY_HIGH + 0.02, (way.x + way.y) / 2.0), false)


## The back lobby, under the top of the stair.
func _build_back_way(batch: MeshBatch) -> void:
	var mid := (INNER + INSIDE) / 2.0
	var wide := INSIDE - INNER
	var cream := ResidentsKit.aged(Color(0.33, 0.29, 0.19), 0.9)
	batch.box_at(MegablockKit.flat(Color(0.13, 0.11, 0.09), 0.95), Vector3(wide, 0.014, DEPTH - CUPBOARD), Vector3(mid, 0.005, (CUPBOARD + DEPTH) / 2.0), false)
	batch.box_at(ResidentsKit.aged(Color(0.25, 0.17, 0.1), 1.0), Vector3(1.1, 0.02, 0.62), Vector3(INSIDE - 0.7, 0.018, 6.72), false)
	_dado(batch, cream, Vector3(INSIDE, 0.0, 0.0), -PI / 2.0, Vector2(BACK_DOOR.y + 0.08, DEPTH), Vector2(0.0, UNDER))
	_dado(batch, cream, Vector3(INNER, 0.0, 0.0), PI / 2.0, Vector2(OFFICE_WAY.y + 0.06, DEPTH), Vector2(0.0, UNDER))
	batch.box_at(cream, Vector3(0.02, UNDER - BACK_DOOR_HIGH - 0.1, BACK_DOOR.y - BACK_DOOR.x + 0.16), Vector3(INSIDE - 0.01, (UNDER + BACK_DOOR_HIGH + 0.1) / 2.0, (BACK_DOOR.x + BACK_DOOR.y) / 2.0), false)
	batch.box_at(cream, Vector3(wide, UNDER - 1.25, 0.02), Vector3(mid, (UNDER + 1.25) / 2.0, DEPTH - 0.01), false)
	batch.box_at(_paint, Vector3(wide, 1.25, 0.03), Vector3(mid, 0.625, DEPTH - 0.015), false)
	# The end of the cupboard under the stair, with a door in it that's painted shut.
	var high := (CUPBOARD - FOOT) / (TOP - FOOT) * UP - 0.32
	batch.box_at(_timber, Vector3(wide, high, 0.06), Vector3(mid, high / 2.0, CUPBOARD - 0.03))
	batch.bevel_box(_paint, Vector3(0.78, 1.85, 0.04), Transform3D(Basis.IDENTITY, Vector3(mid, 0.95, CUPBOARD + 0.01)), 0.012, false)
	batch.cylinder(BoozerKit.brass(), 0.028, 0.05, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(mid + 0.3, 0.95, CUPBOARD + 0.05)))
	# A shelf of outdoor shoes by the back door: more of them than there are members.
	for y: float in [0.12, 0.42, 0.72]:
		batch.box_at(_timber, Vector3(1.5, 0.03, 0.3), Vector3(mid + 0.1, y, DEPTH - 0.19), false)
		for i in 5:
			if _rng.randf() < 0.25:
				continue
			var leather := FurnitureKit.cloth([Color(0.09, 0.07, 0.06), Color(0.16, 0.1, 0.06), Color(0.12, 0.13, 0.12)][_rng.randi() % 3])
			for foot: float in [-0.055, 0.055]:
				var at := Vector3(mid - 0.5 + i * 0.3 + foot, y + 0.05, DEPTH - 0.18 + _rng.randf_range(-0.02, 0.02))
				batch.bevel_box(leather, Vector3(0.085, 0.07, 0.24), Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.12, 0.12)), at), 0.025, false)
				batch.bevel_box(leather, Vector3(0.08, 0.09, 0.1), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.05, 0.06)), 0.02, false)
	for side: float in [-1.0, 1.0]:
		batch.box_at(_timber, Vector3(0.03, 0.78, 0.3), Vector3(mid + 0.1 + side * 0.76, 0.39, DEPTH - 0.19))
	for i in 3:
		ResidentsKit.pile(batch, Vector3(INNER + 0.22, 0.0, 7.55 + i * 0.32), [1.1, 0.6, 1.4][i], _rng, Vector2(0.3, 0.24))
	batch.add_solid(Vector3(0.36, 1.2, 0.95), Transform3D(Basis.IDENTITY, Vector3(INNER + 0.22, 0.6, 7.87)))


## Painted boards and a rail along a wall inside, over `z` and up to `y`.
func _dado(batch: MeshBatch, cream: Material, foot: Vector3, turn: float, z: Vector2, y: Vector2) -> void:
	var out := Basis(Vector3.UP, turn)
	var long := z.y - z.x
	var at := foot + Vector3(0.0, y.x, (z.x + z.y) / 2.0)
	batch.box(_paint, Vector3(long, 1.25, 0.03), Transform3D(out, at + out * Vector3(0.0, 0.625, 0.015)), false)
	batch.box(cream, Vector3(long, y.y - y.x - 1.25, 0.02), Transform3D(out, at + out * Vector3(0.0, (y.y - y.x + 1.25) / 2.0, 0.01)), false)
	batch.box(_timber, Vector3(long, 0.08, 0.05), Transform3D(out, at + out * Vector3(0.0, 1.27, 0.025)), false)


## Things pinned up on the way.
func _build_papers(batch: MeshBatch) -> void:
	var right := INSIDE - 0.026
	# Up the stair, each a bit higher than the last.
	for i in 5:
		var z := 2.3 + i * 0.95
		var y := (z - FOOT) / (TOP - FOOT) * UP + 1.55
		if y < UNDER - 0.3 or z > WELL.position.y:
			ResidentsKit.pin(batch, "poster" if i % 2 == 0 else "notice", [3, 1, 2, 6, 1][i], Vector3(right, y, z), -90.0, 0.5 if i % 2 == 0 else 0.32, _rng.randf_range(-0.05, 0.05))
	ResidentsKit.pin(batch, "poster", 4, Vector3(4.55, 2.1, FRONT_WALL + 0.028), 0.0, 0.5, -0.02)
	ResidentsKit.pin(batch, "notice", 7, Vector3(5.75, 1.9, DEPTH - 0.028), 180.0, 0.34, 0.04)
	ResidentsKit.pin(batch, "notice", 3, Vector3(4.6, 1.95, DEPTH - 0.028), 180.0, 0.34, -0.03)
	ResidentsKit.pin(batch, "notice", 2, ALLEY * Vector3(-7.95, 1.55, 0.012), 90.0, 0.34, 0.05)
	ResidentsKit.pin(batch, "poster", 0, ALLEY * Vector3(-7.95, 2.15, 0.014), 90.0, 0.44, -0.04)


func _build_props() -> void:
	var mid := (BACK_DOOR.x + BACK_DOOR.y) / 2.0
	# What the plate by the back door says.
	for i in 3:
		ResidentsKit.lettering(self, "通用口"[i], ALLEY * Vector3(-mid + 0.88, 1.96 - i * 0.26, 0.053), 90.0, 0.2, ResidentsKit.INK, false, true)
	ResidentsKit.lettering(self, "STAFF. AND RATS, APPARENTLY", ALLEY * Vector3(-mid + 0.88, 1.2, 0.053), 90.0, 0.028, ResidentsKit.INK, true)
	# The sign that sticks out over the alley's mouth.
	var sign := MeshBatch.new()
	var at := Vector3(EDGE + 0.1, 5.35, -0.78)
	sign.bevel_box(_dark, Vector3(0.18, 2.3, 0.78), Transform3D(Basis.IDENTITY, at), 0.02, false)
	for side: float in [-1.0, 1.0]:
		sign.box(BoozerKit.lit_paper(Color(0.75, 0.42, 0.16), 0.5), Vector3(0.01, 2.12, 0.62), Transform3D(Basis.IDENTITY, at + Vector3(side * 0.095, 0.0, 0.0)), false)
		for i in 3:
			ResidentsKit.lettering(self, "集会所"[i], at + Vector3(side * 0.106, 0.68 - i * 0.66, 0.0), side * 90.0, 0.56, Color(0.2, 0.03, 0.02), false, true)
	for y: float in [4.6, 6.1]:
		sign.rod(FurnitureKit.black_iron(), 0.028, Vector3(at.x, y, 0.0), Vector3(at.x, y, -0.42))
	sign.build(self, "HallSign", false)
	# Which way up is.
	var board := MeshBatch.new()
	var over := Vector3(INNER - 0.11, WAY_HIGH + 0.34, (ARCH.x + ARCH.y) / 2.0)
	board.bevel_box(_timber, Vector3(0.05, 0.36, 0.92), Transform3D(Basis.IDENTITY, over), 0.012, false)
	board.box(_paint, Vector3(0.055, 0.3, 0.86), Transform3D(Basis.IDENTITY, over), false)
	BoozerKit.noren(self, board, Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(INNER - 0.1, WAY_HIGH - 0.06, (ARCH.x + ARCH.y) / 2.0)), Vector2(ARCH.y - ARCH.x - 0.12, 0.5), "二階", Color(0.28, 0.08, 0.05), Color(0.62, 0.52, 0.32))
	board.build(self, "HallBoard", false)
	ResidentsKit.lettering(self, "集会所　MEETING HALL", over + Vector3(-0.03, 0.05, 0.0), -90.0, 0.075, Color(0.75, 0.6, 0.32))
	ResidentsKit.lettering(self, "UPSTAIRS. MIND THE FOURTH ONE", over + Vector3(-0.03, -0.075, 0.0), -90.0, 0.045, Color(0.66, 0.6, 0.45), true)
	# Lanterns to the corner.
	for i in 2:
		BoozerKit.lantern(self, Vector3(4.5 + i * 1.5, 3.2, -1.0), 0.46, Color(0.85, 0.36, 0.08) if i == 1 else Color(0.62, 0.1, 0.05), "", 180.0)
	GrimeKit.aircon_unit(self, ALLEY * Vector3(-7.9, 3.35, 0.0), 90.0)
	GrimeKit.junction_box(self, ALLEY * Vector3(-3.0, 2.5, 0.0), 90.0)
	GrimeKit.model(self, "trashbag", Vector3(EDGE + 0.35, 0.0, 7.85), 20.0, 0.85, false)
	GrimeKit.model(self, "trashbag", Vector3(EDGE + 0.4, 0.0, 8.25), 140.0, 0.7, false)
	GrimeKit.model(self, "potted_plant_04", STREET * Vector3(-5.9, 4.65, 0.2), 40.0, 1.1, false)
	GrimeKit.model(self, "potted_plant_04", STREET * Vector3(-4.8, 4.65, 0.2), 170.0, 0.85, false)
	GrimeKit.model(self, "potted_plant_04", ALLEY * Vector3(-1.7, 4.65, 0.2), 170.0, 1.0, false)
	GrimeKit.model(self, "wooden_bucket_01", Vector3(4.6, 0.0, -0.34), 20.0, 0.9, false)
	GrimeKit.model(self, "vintage_suitcase", Vector3(INSIDE - 0.3, 0.0, 0.75), 80.0, 0.9, false)
	MegablockKit.pipe_run(self, ALLEY * Vector3(-8.2, 4.2, 0.1), ALLEY * Vector3(-8.2, 0.1, 0.1), 0.05)
	MegablockKit.cable_run(self, ALLEY * Vector3(-3.0, 2.9, 0.06), ALLEY * Vector3(-6.0, 2.78, 0.06), 0.18, 2)
	for stain: Array in [
		[ALLEY, "leak", Vector3(-5.35, 3.3, 0.012), Vector2(1.1, 1.8)], [ALLEY, "rust_streak", Vector3(-6.7, 3.45, 0.013), Vector2(1.2, 1.4)],
		[ALLEY, "dirt", Vector3(-7.8, 0.5, 0.012), Vector2(1.3, 1.0)], [ALLEY, "dirt", Vector3(-1.2, 0.45, 0.05), Vector2(2.0, 0.9)],
		[ALLEY, "leak", Vector3(-1.2, 7.7, 0.1), Vector2(1.6, 1.0)], [ALLEY, "rust_streak", Vector3(-5.35, 4.65, 0.09), Vector2(2.4, 0.9)],
		[STREET, "rust_streak", Vector3(-5.2, 4.3, 0.05), Vector2(1.7, 0.6)], [STREET, "leak", Vector3(0.0, 7.7, 0.1), Vector2(2.0, 0.9)],
		[STREET, "leak", Vector3(-4.7, 7.6, 0.1), Vector2(1.7, 0.9)], [STREET, "dirt", Vector3(-5.2, 0.4, 0.05), Vector2(2.0, 0.75)],
	]:
		var wall: Transform3D = stain[0]
		MegablockKit.wall_decal(self, stain[1], wall * (stain[2] as Vector3), stain[3], 180.0 if wall == STREET else 90.0)
	MegablockKit.wall_decal(self, "leak", Vector3(INSIDE - 0.035, 2.3, 2.2), Vector2(1.3, 1.9), -90.0)
	MegablockKit.wall_decal(self, "water_mould", Vector3(INNER + 0.035, 2.4, 7.8), Vector2(1.2, 1.1), 90.0)
	MegablockKit.decal(self, "dirt", Vector3(5.1, 0.03, 6.8), Vector3(1.8, 0.0, 1.8))
	MegablockKit.decal(self, "dirt", Vector3(5.0, 0.015, 1.0), Vector3(1.8, 0.0, 1.0))
	MegablockKit.litter(self, Vector3(5.1, 0.02, 6.8), 0.8, 14, 1302)


func _build_lights() -> void:
	_day_lights.append(_lamp("StairLight", Vector3(5.4, 2.75, 1.2), ResidentsKit.LAMP, 1.9, 4.8))
	_day_lights.append(_lamp("LobbyLight", Vector3(5.0, 2.45, 7.5), Color(0.9, 0.9, 0.6), 1.8, 4.2))
	_day_lights.append(_lamp("CornerLight", Vector3(5.4, 2.7, -1.4), Color(1.0, 0.55, 0.22), 1.6, 4.5))
	# Over the back door, and over the sign: those stay on.
	PracticalLight.make(_lamp("UpperLight", Vector3(EDGE + 0.9, 6.3, -1.3), Color(1.0, 0.66, 0.34), 1.9, 5.5), PracticalLight.Kind.STEADY)
	GrimeKit.model(self, "industrial_wall_lamp", ALLEY * Vector3(-(BACK_DOOR.x + BACK_DOOR.y) / 2.0, 2.36, 0.0), 90.0, 0.8, false)
	PracticalLight.make(_lamp("BackDoorLight", ALLEY * Vector3(-(BACK_DOOR.x + BACK_DOOR.y) / 2.0, 2.3, 0.45), Color(1.0, 0.72, 0.4), 1.4, 4.2), PracticalLight.Kind.STEADY)


func _lamp(node_name: String, pos: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = node_name
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.light_specular = 0.15
	add_child(light)
	return light


## A skin over a wall, `thick` proud of it.
func _face(batch: MeshBatch, material: Material, wall: Transform3D, x: Vector2, y: Vector2, thick: float) -> void:
	batch.box(material, Vector3(x.y - x.x, y.y - y.x, thick), wall * Transform3D(Basis.IDENTITY, Vector3((x.x + x.y) / 2.0, (y.x + y.y) / 2.0, thick / 2.0)), false)
