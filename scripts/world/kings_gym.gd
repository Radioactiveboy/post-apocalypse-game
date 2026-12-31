class_name KingsGym
extends Node3D
## The Kronos Kings' gym on Floor 2, up their stair (KingsStair), loaded as
## its own area like the Wesland Working Terminus (AreaLoader). It was the
## block's corporate wellness centre: a recessed sports hall with an old
## basketball court sunk a storey below the entrance. The Kings have dug the
## court up into fighting pits, rimmed with tyres, mats and chain-link, and
## lift on the gallery round it.
##
## You come in on the entrance gallery and look down over the railing:
## stairs either end go down past the bleachers to the court. Four pits sit
## in the court's boards, two of them with Kings sparring (SparringPair) and a
## crowd outside the fence; the Crown who runs the floor watches it all from a dais of
## stacked plates under the scoreboard. In the end pit (BOUT_PIT) a Rep called
## Eleventy waits for whoever Brask sends him (KingsBout): when that starts,
## everyone stops and gathers round it. A doorway in the back corner leads into
## the old locker room, where they go when they're done (KingsSweatbox).
##
## It's all finished in GymFinish.
##
## Local layout, in metres, +Z toward the way out:
##   gallery   x -16 .. 16, z 4 .. 12 at y 0 (the doors at z 12)
##   stairs    x ±(14.2 .. 15.9), down from z 4 to STAIR_FOOT_Z
##   court     x -16 .. 16, z -24 .. 4 at COURT_Y, the lines on x ±7,
##             z -22 .. 2, pits as PITS
##   bleachers x ±(10.2 .. 14), z -20 .. 1
##   Sweatbox  x 16.4 .. 28.4, z -23.6 .. -9.6, through the east wall at z -22
## Rebuilt on every visit; it keeps no state of its own.

const AREA := "kings_gym"
const TITLE := "Kronos Kings Gym"
const SUBTITLE := "Happy Heights // Floor 2 // Old wellness centre"
const HALF := 16.0
const BACK := -24.0
const FRONT := 12.0
const EDGE_Z := 4.0
const COURT_Y := -3.2
const PIT_DEPTH := 0.9
const CEILING := 7.0
const WALL := 0.4
const STEPS := 18
const RISE := -COURT_Y / STEPS
const TREAD := 0.28
const STAIR_FOOT_Z := EDGE_Z - TREAD * STEPS
## What the lamps over the pits hang at.
const LAMP_Y := 2.5
## Between the gallery rail's posts (m).
const SPAN := 2.0
const STAIR_X := Vector2(14.2, 15.9)
## The court's painted lines (x half-width, z ends).
const COURT_HALF := 7.0
const COURT_Z := Vector2(-22.0, 2.0)
## Pits: [centre x, centre z, size, entry side (-1: -X, 1: +X)].
const PITS: Array = [
	[-3.6, -15.0, 5.6, -1.0],
	[3.6, -15.0, 5.6, 1.0],
	[-3.6, -6.0, 5.6, -1.0],
	[3.6, -6.0, 5.6, 1.0],
]
## The pit Brask tries people out in.
const BOUT_PIT := 0
const BRASK := Vector3(0.0, COURT_Y + 0.5, BACK + 2.4)
## In front of his dais, where you're stood up after a bout.
const BEFORE_BRASK := Vector3(0.0, COURT_Y + 0.05, -19.6)
## Where the crowd stands for a bout: outside the fence, on the three sides
## there's room.
const RINGSIDE: Array[Vector3] = [
	Vector3(-6.4, COURT_Y, -10.6), Vector3(-4.7, COURT_Y, -10.7), Vector3(-2.9, COURT_Y, -10.6), Vector3(-1.2, COURT_Y, -10.7),
	Vector3(-6.3, COURT_Y, -19.3), Vector3(-4.6, COURT_Y, -19.4), Vector3(-2.9, COURT_Y, -19.3),
	Vector3(-7.9, COURT_Y, -17.6), Vector3(-8.0, COURT_Y, -16.4), Vector3(-7.9, COURT_Y, -13.6), Vector3(-8.0, COURT_Y, -12.4),
]
## Things the camera looks straight past but nobody walks through.
const FENCE_LAYER := 2
## How far signs hang clear of the walls' finish.
const OFF := 0.012
const BLEACHER_X := Vector2(10.2, 14.0)
const BLEACHER_Z := Vector2(-20.0, 1.0)
const BLEACHER_TIERS := 4
## Where the crowd stands to watch the sparring: outside the pits' fences, on
## the court's boards (x, z), and the pit they're watching.
const RAILSIDE: Array = [
	[Vector2(-5.1, -1.95), 2], [Vector2(-2.5, -1.85), 2], [Vector2(-7.75, -8.2), 2],
	[Vector2(2.3, -1.9), 3], [Vector2(5.0, -1.85), 3], [Vector2(7.8, -3.7), 3],
]
## The boards stop here (x), a bit past the lines.
const BOARDS := 8.2
## The heavy bags' gantry on the gallery: its ends (x), and what they hang at.
const GANTRY := Vector2(-12.7, -7.7)
const BAGS_Z := 7.6
const BAGS_Y := 2.72
const WOOD := Color(0.42, 0.28, 0.16)
const MAT_COLORS: Array[Color] = [Color(0.18, 0.24, 0.37), Color(0.42, 0.13, 0.1), Color(0.2, 0.2, 0.21)]
const BLACK := Color(0.11, 0.11, 0.115)
const VINYL := Color(0.36, 0.09, 0.07)
const SODIUM := Color(1.0, 0.74, 0.46)
const TUBE := Color(0.8, 0.95, 0.86)
const BOUT_CHEERS: Array[String] = ["Drop him, Eleventy!", "HIT HIM!", "Go on, skinny!", "One! Two! Nine!", "Ten pins on the skinny!", "In the ribs!", "Get UP!", "KINGS! KINGS! KINGS!", "Ha! Felt that one."]
const CHEERS: Array[String] = ["HIT HIM!", "Again! AGAIN!", "Guard up, Rep!", "Pin him!", "KINGS!", "Crown him!", "Lift, bro!", "Get UP!", "Ha! Felt that one."]

var _concrete: Material
var _steel: Material
var _dark: Material
var _rng := RandomNumberGenerator.new()
var _pairs: Array[SparringPair] = []
## The finish on the walls, floors and ceiling, a mesh for every few metres so
## the web renderer's limit on lights to a mesh doesn't leave any dark.
var _finish: Dictionary[Vector3i, MeshBatch] = {}
var sweatbox: KingsSweatbox
var bags: Array[HeavyBag] = []
var _crowd: Array[Npc] = []
var _cheer_in := 2.0
var brask: Npc
var bout: KingsBout
## How many Kings are in, so that each is dressed differently (KingsLook).
var _kings := 0
## The bout pit's tyres and fence, by side: +Z, then a quarter turn at a time.
var bout_rim: Array[MeshInstance3D] = []
## Everyone who comes to watch a bout: [person, where they were, their yaw, what
## they were facing (world space)].
var watchers: Array = []
var _gathered := false


func _ready() -> void:
	_rng.seed = 2202
	_concrete = MegablockKit.concrete()
	_steel = FloorGrime.iron(Color(0.62, 0.56, 0.5))
	_dark = FloorGrime.iron(Color(0.36, 0.33, 0.31))
	_build_shell()
	_build_gallery()
	_build_stairs()
	_build_court()
	for pit: Array in PITS:
		_build_pit(pit)
	_build_bleachers()
	_build_weights()
	_build_dais()
	_build_walls_dressing()
	_build_roof()
	for key: Vector3i in _finish:
		_finish[key].build(self, "Finish")
	_build_lights()
	_add_exit()
	_add_people()
	sweatbox = KingsSweatbox.new()
	sweatbox.name = "Sweatbox"
	sweatbox.gym = self
	add_child(sweatbox)


## Where the player appears: just inside the doors, on the gallery,
## looking out over the court.
func arrival() -> Transform3D:
	return global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1, FRONT - 1.6))


## Middle of a pit's floor, in the gym's own space.
static func pit_floor(index: int) -> Vector3:
	return Vector3(PITS[index][0], COURT_Y - PIT_DEPTH, PITS[index][1])


## Everyone off to ringside, or back to what they were doing. At once, so do it
## with the lights out (KingsBout).
func gather_round(gathered: bool) -> void:
	_gathered = gathered
	for pair in _pairs:
		pair.watching = gathered
	var ring := to_global(pit_floor(BOUT_PIT)) + Vector3.UP
	for i in watchers.size():
		var npc: Npc = watchers[i][0]
		var spot: Vector3 = RINGSIDE[i] if gathered else watchers[i][1]
		npc.position = spot
		var at := ring if gathered else watchers[i][2] as Vector3
		npc.model.snap_facing(Vector3(at.x - npc.global_position.x, 0.0, at.z - npc.global_position.z).normalized())
		npc.face(at)
	brask.face(ring if gathered else to_global(Vector3(0.0, COURT_Y + 1.6, -6.0)))


func _process(delta: float) -> void:
	_cheer_in -= delta
	if _cheer_in <= 0.0 and not _crowd.is_empty():
		_cheer_in = _rng.randf_range(1.6, 3.4)
		var fan := _crowd[_rng.randi() % _crowd.size()]
		var cheers := BOUT_CHEERS if _gathered else CHEERS
		fan.say(cheers[_rng.randi() % cheers.size()], 1.8)


# --- Shell ---------------------------------------------------------------------

## Which mesh the finish at `at` goes in.
func _coats(at: Vector3) -> MeshBatch:
	var key := Vector3i(floori(at.x / 8.0), 0 if at.y < 2.0 else 1, floori(at.z / 8.0))
	if not _finish.has(key):
		_finish[key] = MeshBatch.new()
	return _finish[key]


func _build_shell() -> void:
	var batch := MeshBatch.new()
	var depth := FRONT - BACK
	var mid_z := (FRONT + BACK) / 2.0
	var bottom := COURT_Y - PIT_DEPTH - 0.4
	var height := CEILING - bottom
	batch.box(_concrete, Vector3(WALL, height, depth + WALL * 2.0), _at(Vector3(-HALF - WALL / 2.0, bottom + height / 2.0, mid_z)))
	# The east wall, round the Sweatbox's doorway.
	var door := Vector2(KingsSweatbox.DOOR_Z - KingsSweatbox.DOOR.x / 2.0, KingsSweatbox.DOOR_Z + KingsSweatbox.DOOR.x / 2.0)
	var lintel := COURT_Y + KingsSweatbox.DOOR.y
	for span: Vector2 in [Vector2(BACK - WALL, door.x), Vector2(door.y, FRONT + WALL)]:
		batch.box(_concrete, Vector3(WALL, height, span.y - span.x), _at(Vector3(HALF + WALL / 2.0, bottom + height / 2.0, (span.x + span.y) / 2.0)))
	batch.box(_concrete, Vector3(WALL, CEILING - lintel, door.y - door.x), _at(Vector3(HALF + WALL / 2.0, (CEILING + lintel) / 2.0, KingsSweatbox.DOOR_Z)))
	batch.box(_concrete, Vector3(WALL, 0.4, door.y - door.x), _at(Vector3(HALF + WALL / 2.0, COURT_Y - 0.2, KingsSweatbox.DOOR_Z)))
	for z: float in [BACK - WALL / 2.0, FRONT + WALL / 2.0]:
		batch.box(_concrete, Vector3(HALF * 2.0, height, WALL), _at(Vector3(0.0, bottom + height / 2.0, z)))
	batch.box(_concrete, Vector3(HALF * 2.0 + WALL * 2.0, 0.4, depth + WALL * 2.0), _at(Vector3(0.0, CEILING + 0.2, mid_z)))
	# Pilasters down the long walls, a brutalist beat every four metres.
	for side: float in [-1.0, 1.0]:
		var z := BACK + 2.0
		while z < FRONT - 1.0:
			if side < 0.0 or z > door.y:
				batch.box(_concrete, Vector3(0.45, CEILING - COURT_Y, 0.6), _at(Vector3(side * (HALF - 0.22), (COURT_Y + CEILING) / 2.0, z)))
				_coat_pilaster(side, z)
			z += 4.0
	batch.build(self, "Shell")
	# Everything over it, four metres at a time. Down the sides, each has its
	# own idea of where the floor is.
	for k in 9:
		var z := BACK + 4.0 * k
		var foot := COURT_Y if z < EDGE_Z else 0.0
		for side: float in [-1.0, 1.0]:
			if side > 0.0 and k == 0:
				_coat_side(side, BACK, door.x, foot)
				_coat_side(side, door.x, door.y, lintel)
				_coat_side(side, door.y, z + 4.0, foot)
			else:
				_coat_side(side, z, z + 4.0, foot)
		for i in 8:
			var area := Rect2(-HALF + 4.0 * i, z, 4.0, 4.0)
			var under := Vector3(area.get_center().x, CEILING, area.get_center().y)
			GymFinish.coat_ceiling(_coats(under), area, CEILING, foot)
			if z >= EDGE_Z:
				GymFinish.coat_floor(_coats(under + Vector3.DOWN * CEILING), area, 0.0)
	for i in 8:
		var x := -HALF + 4.0 * (i + 0.5)
		_coat_face(Vector2(4.0, CEILING - COURT_Y), Vector3(x, COURT_Y, BACK), 0.0, COURT_Y)
		_coat_face(Vector2(4.0, CEILING), Vector3(x, 0.0, FRONT), PI, 0.0)
		# The gallery's front, over the court.
		_coat_face(Vector2(4.0, -COURT_Y - 0.2), Vector3(x, COURT_Y, EDGE_Z), PI, COURT_Y)


## The finish on a side wall between two z's, from `foot` up.
func _coat_side(side: float, from: float, to: float, foot: float) -> void:
	_coat_face(Vector2(to - from, CEILING - foot), Vector3(side * HALF, foot, (from + to) / 2.0), -side * PI / 2.0, 0.0 if from >= EDGE_Z else COURT_Y)


## The finish on a face `size` big, standing on `foot` (its middle), in halves
## so the top's lit apart from the bottom.
func _coat_face(size: Vector2, foot: Vector3, yaw: float, ground: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	for k in 2:
		var at := foot + Vector3.UP * size.y * (0.25 + 0.5 * k)
		GymFinish.coat_wall(_coats(at + turn.z * 0.3), Vector2(size.x, size.y / 2.0), Transform3D(turn, at), ground)


func _coat_pilaster(side: float, z: float) -> void:
	var foot := COURT_Y if z < EDGE_Z else 0.0
	_coat_face(Vector2(0.6, CEILING - foot), Vector3(side * (HALF - 0.445), foot, z), -side * PI / 2.0, foot)
	for s: float in [-1.0, 1.0]:
		_coat_face(Vector2(0.445, CEILING - foot), Vector3(side * (HALF - 0.2225), foot, z + s * 0.3), 0.0 if s > 0.0 else PI, foot)


func _build_gallery() -> void:
	var batch := MeshBatch.new()
	# The deck, solid down to the court, with a lip over the court edge.
	batch.box(_concrete, Vector3(HALF * 2.0, -COURT_Y + 0.4, FRONT - EDGE_Z), _at(Vector3(0.0, (COURT_Y - 0.4) / 2.0, (EDGE_Z + FRONT) / 2.0)))
	batch.box(MegablockKit.hazard_stripes(), Vector3(HALF * 2.0, 0.2, 0.05), _at(Vector3(0.0, -0.1, EDGE_Z - 0.02)), false)
	batch.box(_dark, Vector3(HALF * 2.0, 0.03, 0.16), _at(Vector3(0.0, 0.0, EDGE_Z + 0.05)), false)
	# Rubber mats under the iron, laid edge to edge once.
	for side: float in [-1.0, 1.0]:
		for i in 5:
			for j in 3:
				if (i * 3 + j) % 7 == 3:
					continue
				var tile := _at(Vector3(side * (4.6 + i * 1.84), 0.022, 6.3 + j * 1.84)) * Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.025, 0.025)), Vector3.ZERO)
				batch.bevel_box(GymFinish.worn(), Vector3(1.81, 0.026, 1.81), tile, 0.008, false, BLACK.lightened(0.05 * (i % 2)))
	# Railing along the edge, open where the stairs go down.
	var rail_y := 1.05
	var span := Vector2(-STAIR_X.x, STAIR_X.x)
	batch.rod(_steel, 0.04, Vector3(span.x, rail_y, EDGE_Z + 0.08), Vector3(span.y, rail_y, EDGE_Z + 0.08))
	batch.rod(_steel, 0.025, Vector3(span.x, 0.55, EDGE_Z + 0.08), Vector3(span.y, 0.55, EDGE_Z + 0.08))
	var x := span.x
	while x <= span.y + 0.01:
		batch.bevel_box(_dark, Vector3(0.09, rail_y, 0.09), _at(Vector3(x, rail_y / 2.0, EDGE_Z + 0.08)), 0.01, false)
		batch.box(_steel, Vector3(0.2, 0.02, 0.16), _at(Vector3(x, 0.02, EDGE_Z + 0.1)), false)
		x += SPAN
	batch.quad(MegablockKit.railing_mesh(), Vector2(span.y - span.x, 0.9), _at(Vector3(0.0, 0.55, EDGE_Z + 0.08)), Color.WHITE, true)
	batch.add_solid(Vector3(span.y - span.x, 1.2, 0.12), _at(Vector3((span.x + span.y) / 2.0, 0.6, EDGE_Z + 0.08)))
	for hung: Array in [[-7.3, 0.4, Color(0.5, 0.46, 0.38)], [3.2, 0.36, Color(0.38, 0.07, 0.06)], [8.7, 0.42, Color(0.3, 0.3, 0.31)]]:
		GymFinish.hung_cloth(batch, _at(Vector3(hung[0], rail_y + 0.03, EDGE_Z + 0.08)), hung[1], 0.42, 0.5, hung[2])
	# The doors behind the arrival point.
	var door := Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.0, FRONT - 0.02))
	batch.bevel_box(_dark, Vector3(2.6, 2.9, 0.12), door * _at(Vector3(0.0, 1.45, 0.0)), 0.02, false)
	for side: float in [-1.0, 1.0]:
		batch.bevel_box(GymFinish.worn(), Vector3(0.96, 2.5, 0.08), door * _at(Vector3(side * 0.5, 1.25, 0.06)), 0.012, false, Color(0.34, 0.14, 0.1))
		batch.box(_steel, Vector3(0.7, 0.32, 0.012), door * _at(Vector3(side * 0.5, 0.25, 0.105)), false)
		batch.box(_steel, Vector3(0.62, 0.06, 0.05), door * _at(Vector3(side * 0.5, 1.02, 0.12)), false)
	batch.build(self, "Gallery")
	MegablockKit.neon_sign(self, Vector3(0.0, 3.3, FRONT - 0.02), "WAY OUT", Color(0.4, 1.0, 0.5), 180.0, 0.45)


## Stairs down either end of the gallery, along the side walls.
func _build_stairs() -> void:
	var batch := MeshBatch.new()
	var width := STAIR_X.y - STAIR_X.x
	for side: float in [-1.0, 1.0]:
		var x := side * (STAIR_X.x + STAIR_X.y) / 2.0
		for i in STEPS:
			var top := -RISE * (i + 1)
			var z := EDGE_Z - TREAD * (i + 0.5)
			batch.box(_concrete, Vector3(width, top - COURT_Y + 0.4, TREAD), _at(Vector3(x, (top + COURT_Y - 0.4) / 2.0, z)), false)
			batch.box(_steel, Vector3(width, 0.03, 0.05), _at(Vector3(x, top + 0.005, EDGE_Z - TREAD * i - 0.025)), false)
		var run := Vector3(0.0, COURT_Y, -TREAD * STEPS)
		var basis := Basis(Vector3.RIGHT, -atan2(run.y, absf(run.z)) * signf(run.z))
		batch.add_solid(Vector3(width, 0.3, run.length()), Transform3D(basis, Vector3(x, COURT_Y / 2.0, EDGE_Z + run.z / 2.0) - basis.y * 0.15))
		# Rail on the inner side, over the bleachers.
		var rx := side * (STAIR_X.x - 0.05)
		batch.rod(_steel, 0.035, Vector3(rx, 1.0, EDGE_Z), Vector3(rx, COURT_Y + 1.0, STAIR_FOOT_Z))
		for k in 4:
			var t := float(k) / 3.0
			batch.box(_steel, Vector3(0.05, 1.0, 0.05), _at(Vector3(rx, lerpf(0.0, COURT_Y, t) + 0.5, lerpf(EDGE_Z, STAIR_FOOT_Z, t))), false)
		batch.add_solid(Vector3(0.1, 1.2, EDGE_Z - STAIR_FOOT_Z), Transform3D(basis, Vector3(rx, COURT_Y / 2.0 + 0.6, (EDGE_Z + STAIR_FOOT_Z) / 2.0)))
	batch.build(self, "Stairs")


# --- The court and the pits --------------------------------------------------

## The boards, cut round the pits, a slab a pit deep. The lines are painted on
## by the finish (gym_floor.gdshader).
func _build_court() -> void:
	var batch := MeshBatch.new()
	var holes: Array[Rect2] = []
	for pit: Array in PITS:
		var size: float = pit[2]
		holes.append(Rect2(pit[0] - size / 2.0, pit[1] - size / 2.0, size, size))
	var thick := PIT_DEPTH + 0.3
	var long := EDGE_Z - BACK
	for cell: Rect2 in _cells(Rect2(-BOARDS, BACK, BOARDS * 2.0, long), holes):
		_slab(batch, cell, thick)
		GymFinish.lay(_coats(Vector3(cell.get_center().x, COURT_Y, cell.get_center().y)), "BOARDS", cell, COURT_Y)
	for side: float in [-1.0, 1.0]:
		var wide := HALF - BOARDS
		_slab(batch, Rect2(-HALF if side < 0.0 else BOARDS, BACK, wide, long), thick)
		for k in 7:
			for i in 2:
				var area := Rect2((-HALF if side < 0.0 else BOARDS) + i * wide / 2.0, BACK + k * 4.0, wide / 2.0, 4.0)
				GymFinish.coat_floor(_coats(Vector3(area.get_center().x, COURT_Y, area.get_center().y)), area, COURT_Y)
		# A brass strip where the boards stop.
		batch.box(MegablockKit.flat(Color(0.3, 0.22, 0.1), 0.4, 0.7), Vector3(0.05, 0.008, long), _at(Vector3(side * BOARDS, COURT_Y + 0.004, BACK + long / 2.0)), false)
	batch.build(self, "Court")
	MegablockKit.decal(self, "kings_crown", Vector3(0.0, COURT_Y + 0.004, (COURT_Z.x + COURT_Z.y) / 2.0), Vector3(1.75, 0.0, 1.58))
	# The hoop under the gallery's lip still hangs; the back one's been torn
	# down to make room for the Crown, leaving a bent bracket.
	var hoops := MeshBatch.new()
	hoops.rod(_steel, 0.06, Vector3(-3.1, COURT_Y + 5.4, BACK), Vector3(-2.8, COURT_Y + 5.1, BACK + 0.9))
	hoops.rod(_steel, 0.05, Vector3(-3.1, COURT_Y + 4.7, BACK), Vector3(-3.0, COURT_Y + 5.2, BACK + 0.5))
	var board := Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.BACK, 0.05), Vector3(0.0, COURT_Y + 3.4, COURT_Z.y - 1.2))
	hoops.bevel_box(GymFinish.worn(), Vector3(1.8, 1.05, 0.05), board, 0.01, true, Color(0.72, 0.7, 0.64))
	var red := Color(0.55, 0.12, 0.08)
	for bar: Array in [[Vector2(0.62, 0.05), Vector2(0.0, 0.14)], [Vector2(0.62, 0.05), Vector2(0.0, -0.31)], [Vector2(0.05, 0.5), Vector2(-0.29, -0.085)], [Vector2(0.05, 0.5), Vector2(0.29, -0.085)]]:
		hoops.box(GymFinish.worn(), Vector3(bar[0].x, bar[0].y, 0.006), board * _at(Vector3(bar[1].x, bar[1].y, 0.027)), false, red)
	var rust := MegablockKit.rusted_metal()
	var rim := board * _at(Vector3(0.0, -0.4, 0.27))
	for k in 16:
		var a0 := TAU * k / 16.0
		var a1 := TAU * (k + 1) / 16.0
		hoops.rod(rust, 0.011, rim * (Vector3(cos(a0), 0.0, sin(a0)) * 0.225), rim * (Vector3(cos(a1), 0.0, sin(a1)) * 0.225))
		if k % 2 == 0 and k < 11:
			# What's left of the net.
			var foot := rim * (Vector3(cos(a0 + 0.5) * 0.14, -0.38 - 0.05 * (k % 3), sin(a0 + 0.5) * 0.14))
			hoops.rod(MegablockKit.flat(Color(0.42, 0.4, 0.34), 0.95), 0.006, rim * (Vector3(cos(a0), 0.0, sin(a0)) * 0.22), foot)
	for x: float in [-0.6, 0.6]:
		hoops.rod(_steel, 0.05, Vector3(x, -0.3, EDGE_Z), board * Vector3(-x, 0.5, 0.0))
	hoops.build(self, "Hoops")


func _slab(batch: MeshBatch, cell: Rect2, thick: float) -> void:
	batch.box(_concrete, Vector3(cell.size.x, thick, cell.size.y), _at(Vector3(cell.get_center().x, COURT_Y - thick / 2.0, cell.get_center().y)))


## A sunken pit: mats up the walls, steps down on the entry side, tyres
## round the rim and a chain-link fence with a gap at the steps.
func _build_pit(pit: Array) -> void:
	var batch := MeshBatch.new()
	var cx: float = pit[0]
	var cz: float = pit[1]
	var size: float = pit[2]
	var entry: float = pit[3]
	var half := size / 2.0
	var bottom := COURT_Y - PIT_DEPTH
	var worn := GymFinish.worn()
	GymFinish.lay(_coats(Vector3(cx, bottom, cz)), "CANVAS", Rect2(cx - half, cz - half, size, size), bottom + 0.012, Vector2(cx, cz))
	batch.add_solid(Vector3(size, 0.4, size), _at(Vector3(cx, bottom - 0.2, cz)))
	# Crash mats strapped up the walls, in old corporate colours, taped where
	# they've split; a timber kerb along the top.
	for i in 4:
		var basis := Basis(Vector3.UP, i * PI / 2.0)
		var pads := 6
		var wide := (size - 0.16) / pads
		for k in pads:
			var color: Color = MAT_COLORS[(i + k + int(absf(cz))) % MAT_COLORS.size()] if _rng.randf() < 0.3 else MAT_COLORS[(i + int(absf(cz))) % MAT_COLORS.size()]
			var pad := Transform3D(basis, Vector3(cx, bottom + PIT_DEPTH / 2.0 - 0.01, cz) + basis * Vector3((k - (pads - 1) / 2.0) * wide, 0.0, half - 0.06)) * Transform3D(Basis(Vector3.BACK, _rng.randf_range(-0.012, 0.012)), Vector3.ZERO)
			batch.bevel_box(worn, Vector3(wide - 0.012, PIT_DEPTH - 0.06, 0.12), pad, 0.035, false, color.lightened(_rng.randf() * 0.06))
			if _rng.randf() < 0.35:
				batch.box(worn, Vector3(0.34, 0.055, 0.006), pad * Transform3D(Basis(Vector3.BACK, _rng.randf_range(-0.7, 0.7)), Vector3(_rng.randf_range(-0.2, 0.2), _rng.randf_range(-0.25, 0.25), -0.062)), false, Color(0.45, 0.45, 0.46))
		batch.bevel_box(worn, Vector3(size + 0.24, 0.05, 0.14), Transform3D(basis, Vector3(cx, COURT_Y + 0.008, cz) + basis * Vector3(0.0, 0.0, half + 0.02)), 0.012, false, WOOD.darkened(0.2))
	# Three steps down at the entry, against that wall.
	var steps := 3
	for k in steps:
		var top := COURT_Y - PIT_DEPTH * (k + 1) / (steps + 1.0)
		var sx := cx + entry * (half - 0.25 - k * 0.4)
		batch.box(_concrete, Vector3(0.4, top - bottom, 1.4), _at(Vector3(sx, (top + bottom) / 2.0, cz)))
		batch.bevel_box(worn, Vector3(0.42, 0.035, 1.42), _at(Vector3(sx, top + 0.006, cz)), 0.008, false, WOOD.lightened(0.04 * k))
	# The bout pit's rim is a mesh a side, so KingsBout can hide the one the
	# camera's behind.
	var watched := pit == PITS[BOUT_PIT]
	var sides: Array[MeshBatch] = [MeshBatch.new(), MeshBatch.new(), MeshBatch.new(), MeshBatch.new()]
	# Tyres round the rim, with gaps at the corners and the steps.
	for i in 4:
		var basis := Basis(Vector3.UP, i * PI / 2.0)
		var out := basis * Vector3(0.0, 0.0, 1.0)
		var rim := sides[i] if watched else batch
		for k in 5:
			var along := -half + 0.7 + k * (size - 1.4) / 4.0
			var p := Vector3(cx, COURT_Y + 0.13, cz) + out * (half + 0.35) + basis * Vector3(along, 0.0, 0.0)
			if absf(out.x - entry) < 0.01 and absf(along) < 0.8:
				continue
			GymFinish.tyre(rim, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), p + Vector3.DOWN * 0.015))
			if k in [0, 4] and _rng.randf() < 0.6:
				GymFinish.tyre(rim, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, _rng.randf_range(-0.05, 0.05)), p + Vector3(_rng.randf_range(-0.03, 0.03), 0.21, _rng.randf_range(-0.03, 0.03))), 0.3, 0.2)
	# Fence: posts, a top rail, chain-link; the gap at the steps.
	# A ramp along the steps' edges, or nobody could walk back up them.
	var run := Vector3(entry * 0.4 * (steps + 1), PIT_DEPTH, 0.0)
	var slope := Basis(Vector3.BACK, atan2(run.y, run.x) if entry > 0.0 else atan2(-run.y, -run.x))
	batch.add_solid(Vector3(run.length(), 0.1, 1.4), Transform3D(slope, Vector3(cx + entry * (half - 0.05), COURT_Y, cz) - run / 2.0 - slope.y * 0.05))
	var fence := StaticBody3D.new()
	fence.name = "Fence"
	fence.collision_layer = FENCE_LAYER
	fence.collision_mask = 0
	add_child(fence)
	var fence_h := 1.6
	var worn_foam := GymFinish.rubber()
	var r := half + 0.75
	var link := Scenery.chain_link(Vector2(size * 1.5, fence_h * 1.5))
	for i in 4:
		var basis := Basis(Vector3.UP, i * PI / 2.0)
		var out := basis * Vector3(0.0, 0.0, 1.0)
		var rim := sides[i] if watched else batch
		var gap := absf(out.x - entry) < 0.01
		var spans: Array[Vector2] = [Vector2(-r, r)]
		if gap:
			spans = [Vector2(-r, -0.8), Vector2(0.8, r)]
		for span: Vector2 in spans:
			var mid := (span.x + span.y) / 2.0
			var length := span.y - span.x
			var base := Vector3(cx, COURT_Y, cz) + out * r
			var at := base + basis * Vector3(mid, fence_h / 2.0, 0.0)
			rim.quad(link, Vector2(length, fence_h), Transform3D(basis, at), Color.WHITE, true)
			var shape := BoxShape3D.new()
			shape.size = Vector3(length, fence_h, 0.08)
			var panel := CollisionShape3D.new()
			panel.shape = shape
			panel.transform = Transform3D(basis, at)
			fence.add_child(panel)
			rim.rod(_steel, 0.03, base + basis * Vector3(span.x, fence_h, 0.0), base + basis * Vector3(span.y, fence_h, 0.0))
			rim.rod(_dark, 0.012, base + basis * Vector3(span.x, 0.12, 0.0), base + basis * Vector3(span.y, 0.12, 0.0))
			for end: float in [span.x, span.y]:
				rim.rod(_dark, 0.045, base + basis * Vector3(end, 0.0, 0.0), base + basis * Vector3(end, fence_h + 0.1, 0.0), true)
				rim.box(_steel, Vector3(0.2, 0.02, 0.2), Transform3D(basis, base + basis * Vector3(end, 0.012, 0.0)), false)
				# Foam round the posts, for heads.
				rim.cylinder(worn_foam, 0.085, 0.7, Transform3D(Basis.IDENTITY, base + basis * Vector3(end, 1.08, 0.0)), true, false, 10)
			if length > 4.0 and _rng.randf() < 0.7:
				GymFinish.hung_cloth(rim, Transform3D(basis, base + basis * Vector3(_rng.randf_range(-1.8, 1.8), fence_h + 0.02, 0.0)), 0.36, _rng.randf_range(0.35, 0.6), 0.4, [Color(0.5, 0.46, 0.38), Color(0.4, 0.07, 0.06), Color(0.28, 0.28, 0.3)][i % 3])
	batch.build(self, "Pit")
	if watched:
		for i in 4:
			bout_rim.append(sides[i].build(self, "BoutRim%d" % i))
	MegablockKit.decal(self, "kings_crown", Vector3(cx, bottom + 0.016, cz), Vector3(1.9, 0.0, 1.7), 90.0 * entry)


## Tiered bleachers down both long sides, between the stairs and the court:
## planks on concrete, some of them gone.
func _build_bleachers() -> void:
	var batch := MeshBatch.new()
	var depth := (BLEACHER_X.y - BLEACHER_X.x) / BLEACHER_TIERS
	var length := BLEACHER_Z.y - BLEACHER_Z.x
	var mid_z := (BLEACHER_Z.x + BLEACHER_Z.y) / 2.0
	var bays := 7
	var bay := length / bays
	for side: float in [-1.0, 1.0]:
		for t in BLEACHER_TIERS:
			var top := COURT_Y + 0.45 * (t + 1)
			var x := side * (BLEACHER_X.x + depth * (t + 0.5))
			batch.box(_concrete, Vector3(depth, top - COURT_Y, length), _at(Vector3(x, (top + COURT_Y) / 2.0, mid_z)))
			var face := x - side * depth / 2.0
			for b in bays:
				var z := BLEACHER_Z.x + bay * (b + 0.5)
				var coats := _coats(Vector3(x, COURT_Y, z))
				GymFinish.coat_floor(coats, Rect2(x - depth / 2.0, z - bay / 2.0, depth, bay), top)
				GymFinish.coat_wall(coats, Vector2(bay, 0.45), Transform3D(Basis(Vector3.UP, -side * PI / 2.0), Vector3(face, top - 0.225, z)), COURT_Y)
				for plank in 3:
					# Somebody's had these for firewood.
					if _rng.randf() < 0.13 or (t == 2 and b == 3):
						continue
					var loose := _rng.randf() < 0.1
					var turn := Basis(Vector3.UP, _rng.randf_range(-0.08, 0.08) if loose else 0.0) * Basis(Vector3.BACK, _rng.randf_range(-0.2, 0.2) if loose else 0.0)
					coats.bevel_box(GymFinish.worn(), Vector3(0.17, 0.04, bay - 0.03), Transform3D(turn, Vector3(face + side * (0.12 + plank * 0.185), top + 0.05, z)), 0.007, false, WOOD.lightened(_rng.randf() * 0.14))
				coats.box(_dark, Vector3(0.54, 0.03, 0.05), _at(Vector3(face + side * 0.3, top + 0.016, z - bay * 0.35)), false)
		# The end of the tiers, by the stairs' foot and at the back.
		for z: float in [BLEACHER_Z.x, BLEACHER_Z.y]:
			for t in BLEACHER_TIERS:
				GymFinish.coat_wall(_coats(Vector3(side * 12.0, COURT_Y, z)), Vector2(depth, 0.45 * (t + 1)), Transform3D(Basis(Vector3.UP, 0.0 if z > mid_z else PI), Vector3(side * (BLEACHER_X.x + depth * (t + 0.5)), COURT_Y + 0.225 * (t + 1), z)), COURT_Y)
	batch.build(self, "Bleachers")
	for z: float in [-16.0, -3.0]:
		MegablockKit.litter(self, Vector3(11.5, COURT_Y + 0.92, z), 1.0, 8, int(z) + 4000)
		MegablockKit.litter(self, Vector3(-11.5, COURT_Y + 0.92, z), 1.0, 8, int(z) + 4100)


## Iron on the gallery: benches and a power rack on the right, the heavy bags
## on their gantry on the left, a rack of dumbbells either side, mirrors along
## the front wall and a Kronos pump station glowing amber.
func _build_weights() -> void:
	var batch := MeshBatch.new()
	var worn := GymFinish.worn()
	var iron := FurnitureKit.black_iron()
	# Two benches with loaded bars on uprights.
	for k in 2:
		var bench := _at(Vector3(5.6 + k * 3.0, 0.03, 7.8)) * Transform3D(Basis(Vector3.UP, 0.05 - 0.12 * k), Vector3.ZERO)
		batch.bevel_box(worn, Vector3(0.34, 0.1, 1.25), bench * _at(Vector3(0.0, 0.46, 0.0)), 0.035, true, VINYL)
		batch.box(worn, Vector3(0.36, 0.012, 0.1), bench * _at(Vector3(0.0, 0.508, 0.2)), false, Color(0.45, 0.45, 0.46))
		batch.box(_dark, Vector3(0.09, 0.07, 1.2), bench * _at(Vector3(0.0, 0.38, 0.0)), false)
		for z: float in [-0.5, 0.5]:
			batch.box(_dark, Vector3(0.08, 0.38, 0.08), bench * _at(Vector3(0.0, 0.19, z)), false)
			batch.box(_dark, Vector3(0.62, 0.05, 0.08), bench * _at(Vector3(0.0, 0.03, z)), false)
		for s: float in [-1.0, 1.0]:
			batch.box(_dark, Vector3(0.07, 1.12, 0.07), bench * _at(Vector3(s * 0.55, 0.56, -0.55)), false)
			batch.box(_dark, Vector3(0.09, 0.05, 0.14), bench * _at(Vector3(s * 0.55, 1.08, -0.52)), false)
			batch.box(_dark, Vector3(0.07, 0.05, 0.6), bench * _at(Vector3(s * 0.55, 0.03, -0.45)), false)
		BrutalistKit.barbell(batch, bench * _at(Vector3(0.0, 1.13, -0.53)), 1.9, 2 + k)
	_power_rack(batch, _at(Vector3(12.2, 0.03, 7.6)))
	for side: float in [-1.0, 1.0]:
		# A plate tree and a dumbbell rack against the front wall.
		var tree := Vector3(side * 13.6, 0.0, 11.0)
		batch.box(_dark, Vector3(0.1, 1.2, 0.1), _at(tree + Vector3(0.0, 0.6, 0.0)), false)
		batch.bevel_box(_dark, Vector3(0.7, 0.06, 0.7), _at(tree + Vector3(0.0, 0.03, 0.0)), 0.01)
		for k in 8:
			BrutalistKit.weight_plate(batch, Transform3D(Basis(Vector3.UP, PI / 2.0 * (k / 2 % 2)), tree) * _at(Vector3(0.0, 0.28 + k / 2 * 0.27, 0.1 if k % 2 == 0 else -0.1)), 0.25 - k / 2 * 0.03)
		var rack := Vector3(side * 8.0, 0.0, 11.55)
		for shelf: float in [0.45, 0.85]:
			batch.box(_dark, Vector3(2.4, 0.05, 0.42), Transform3D(Basis(Vector3.RIGHT, -0.12), rack + Vector3(0.0, shelf, 0.0)), false)
		for s: float in [-1.15, 1.15]:
			batch.box(_dark, Vector3(0.07, 0.95, 0.5), _at(rack + Vector3(s, 0.475, 0.0)), false)
		for k in 14:
			if (k * 5 + int(side)) % 9 == 0:
				continue  # Somebody's walked off with it.
			_dumbbell(batch, Transform3D(Basis(Vector3.UP, PI / 2.0 + _rng.randf_range(-0.06, 0.06)), rack + Vector3(-0.98 + k % 7 * 0.32, 0.55 + 0.4 * (k / 7), 0.0)), 0.055 + 0.005 * (k % 7))
		batch.add_solid(Vector3(2.4, 0.95, 0.5), _at(rack + Vector3(0.0, 0.475, 0.0)))
	for spot: Array in [[4.3, 6.2, 0.6], [7.1, 9.5, 2.0], [10.3, 6.5, 1.1], [-6.0, 9.4, 0.3]]:
		_dumbbell(batch, Transform3D(Basis(Vector3.UP, spot[2]), Vector3(spot[0], 0.12, spot[1])), 0.085)
	for k in 5:
		BrutalistKit.weight_plate(batch, Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.RIGHT, -0.16), Vector3(3.55 + k * 0.08, 0.27, 11.55)), 0.24)
	# Mirrors, so they can see how it's going.
	for k in 4:
		var mirror := Transform3D(Basis(Vector3.UP, PI), Vector3([4.75, 6.15, 9.95, 11.35][k], 1.55, FRONT - 0.03))
		batch.bevel_box(FurnitureKit.gunmetal(), Vector3(1.34, 1.94, 0.04), mirror, 0.01, false)
		batch.quad(MegablockKit.flat(Color(0.42, 0.45, 0.46), 0.1, 0.9), Vector2(1.26, 1.86), mirror * _at(Vector3(0.0, 0.0, 0.023)))
		if k == 1:
			for ray in 8:
				var a := ray * 0.83
				batch.rod(iron, 0.003, mirror * Vector3(0.1, 0.2, 0.025), mirror * Vector3(clampf(0.1 + cos(a) * 0.9, -0.62, 0.62), clampf(0.2 + sin(a) * 0.9, -0.9, 0.9), 0.025))
	# The gantry: scaffold, bolted to the deck.
	for x: float in [GANTRY.x, GANTRY.y]:
		for s: float in [-1.0, 1.0]:
			batch.rod(_steel, 0.045, Vector3(x, 0.0, BAGS_Z + s * 0.75), Vector3(x, BAGS_Y + 0.05, BAGS_Z))
			batch.box(_dark, Vector3(0.24, 0.03, 0.24), _at(Vector3(x, 0.03, BAGS_Z + s * 0.75)), false)
		batch.rod(_steel, 0.03, Vector3(x, 0.9, BAGS_Z - 0.5), Vector3(x, 0.9, BAGS_Z + 0.5))
		batch.add_solid(Vector3(0.12, 1.9, 1.3), _at(Vector3(x, 0.95, BAGS_Z)))
	batch.rod(_steel, 0.055, Vector3(GANTRY.x - 0.2, BAGS_Y + 0.05, BAGS_Z), Vector3(GANTRY.y + 0.2, BAGS_Y + 0.05, BAGS_Z), true)
	# The pump station: tanks on a skid, hoses, the amber glow.
	for k in 3:
		BrutalistKit.kronos_tank(batch, _at(Vector3(-5.5 + k * 0.7, 0.1, 5.9)), 1.0 + 0.15 * (k % 2))
	batch.bevel_box(_dark, Vector3(2.5, 0.12, 0.95), _at(Vector3(-4.8, 0.06, 5.9)), 0.015)
	for k in 3:
		batch.rod(GrimeMaterials.rubber(), 0.02, Vector3(-5.5 + k * 0.7, 0.9, 5.62), Vector3(-5.3 + k * 0.7, 0.05, 5.3))
	# A board on two posts behind the tanks for the pump station's sign.
	batch.bevel_box(worn, Vector3(2.0, 1.0, 0.04), _at(Vector3(-4.8, 2.2, 5.42)), 0.01, false, Color(0.13, 0.12, 0.11))
	for x: float in [-5.6, -4.0]:
		batch.box(_steel, Vector3(0.06, 2.75, 0.06), _at(Vector3(x, 1.375, 5.37)), false)
	batch.build(self, "Weights")
	for k in 2:
		bags.append(HeavyBag.hang(self, Vector3(lerpf(GANTRY.x, GANTRY.y, 0.27 + 0.46 * k), BAGS_Y, BAGS_Z), [VINYL, Color(0.24, 0.24, 0.25)][k]))
	var glow := OmniLight3D.new()
	glow.position = Vector3(-4.8, 1.2, 6.2)
	glow.light_color = BrutalistKit.KRONOS_AMBER
	glow.light_energy = 1.2
	glow.omni_range = 4.0
	add_child(PracticalLight.make(glow, PracticalLight.Kind.STEADY))
	_sign("kings_pumps", Vector3(-4.8, 2.2, 5.444), 1.75, 0.0)


func _dumbbell(batch: MeshBatch, at: Transform3D, radius: float) -> void:
	batch.rod(FurnitureKit.bright_metal(), 0.015, at * Vector3(-0.17, 0.0, 0.0), at * Vector3(0.17, 0.0, 0.0))
	for e: float in [-0.13, 0.13]:
		batch.cylinder(GymFinish.rubber(), radius, 0.085, at * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(e, 0.0, 0.0)), true, false, 8)


## A cage of box steel with a bar across it that nobody ought to lift.
func _power_rack(batch: MeshBatch, at: Transform3D) -> void:
	for x: float in [-0.6, 0.6]:
		for z: float in [-0.6, 0.6]:
			batch.box(_dark, Vector3(0.08, 2.3, 0.08), at * _at(Vector3(x, 1.15, z)))
			batch.box(_steel, Vector3(0.18, 0.02, 0.18), at * _at(Vector3(x, 0.01, z)), false)
			for k in 9:
				batch.box(MegablockKit.flat(Color(0.02, 0.02, 0.02)), Vector3(0.082, 0.02, 0.02), at * _at(Vector3(x, 0.6 + k * 0.14, z)), false)
		for y: float in [0.1, 0.75, 2.26]:
			batch.box(_dark, Vector3(0.06, 0.06, 1.2), at * _at(Vector3(x, y, 0.0)), false)
		batch.box(_steel, Vector3(0.1, 0.07, 0.16), at * _at(Vector3(x, 1.4, 0.68)), false)
	for z: float in [-0.6, 0.6]:
		batch.box(_dark, Vector3(1.2, 0.06, 0.06), at * _at(Vector3(0.0, 2.26, z)), false)
	BrutalistKit.barbell(batch, at * _at(Vector3(0.0, 1.46, 0.7)), 2.2, 5)


## The Crown's dais at the back of the court, under the dead scoreboard: a
## platform of stacked plates and pallets, a throne made from a weight bench
## and a tractor tyre, and the crown painted huge on the wall behind.
func _build_dais() -> void:
	var batch := MeshBatch.new()
	var worn := GymFinish.worn()
	# Deep enough for Brask to stand on.
	batch.box(_concrete, Vector3(5.0, 0.5, 2.9), _at(Vector3(0.0, COURT_Y + 0.25, BACK + 1.45)))
	for k in 2:
		batch.box(_concrete, Vector3(5.0 - 0.6 * k, 0.17 * (2 - k), 0.35 * (k + 1)), _at(Vector3(0.0, COURT_Y + 0.085 * (2 - k), BACK + 2.9 + 0.175 * (k + 1))))
	batch.add_solid(Vector3(5.0, 0.05, 0.9), Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(0.0, COURT_Y + 0.23, BACK + 3.22)))
	# Pallet boards over it, and mats from the pits.
	for k in 14:
		batch.bevel_box(worn, Vector3(5.04, 0.03, 0.19), _at(Vector3(0.0, COURT_Y + 0.51, BACK + 0.14 + k * 0.204)), 0.006, false, WOOD.lightened(_rng.randf() * 0.12))
	var z := BACK + 1.2
	# Throne: tyre seat, backrest of plates on a post.
	var seat := Vector3(0.0, COURT_Y + 0.52, z - 0.3)
	for k in 2:
		GymFinish.tyre(batch, _at(seat + Vector3(0.0, 0.13 + k * 0.25, 0.0)), 0.6 - 0.04 * k, 0.26)
	batch.bevel_box(worn, Vector3(0.78, 0.09, 0.74), _at(seat + Vector3(0.0, 0.54, 0.02)), 0.04, false, VINYL)
	batch.add_solid(Vector3(1.0, 0.6, 1.0), _at(seat + Vector3(0.0, 0.3, 0.0)))
	batch.box(_dark, Vector3(0.12, 2.3, 0.12), _at(seat + Vector3(0.0, 1.15, -0.58)), false)
	for k in 7:
		var a := lerpf(-1.25, 1.25, k / 6.0)
		BrutalistKit.weight_plate(batch, _at(seat + Vector3(sin(a) * 0.62, 1.15 + cos(a) * 0.62, -0.56 + 0.012 * (k % 2))), 0.27)
		batch.rod(_steel, 0.022, seat + Vector3(sin(a) * 0.8, 1.15 + cos(a) * 0.8, -0.58), seat + Vector3(sin(a) * 1.35, 1.15 + cos(a) * 1.35, -0.58), true)
	BrutalistKit.weight_plate(batch, _at(seat + Vector3(0.0, 1.12, -0.52)), 0.44)
	# What the floor's paid in, and the light he likes.
	for side: float in [-1.0, 1.0]:
		BrutalistKit.kronos_tank(batch, _at(Vector3(side * 1.9, COURT_Y + 0.52, z - 0.55)), 1.15)
		for k in 6:
			batch.cylinder(FloorGrime.iron(Color(0.34, 0.32, 0.31)), 0.24 - 0.012 * k, 0.05, _at(Vector3(side * 1.25 + 0.015 * (k % 3), COURT_Y + 0.55 + k * 0.051, z + 0.75)), true, false, 18)
		FurnitureKit.banner(self, Vector3(side * 4.8, COURT_Y + 6.8, BACK + 0.12), 0.0, Color(0.4, 0.05, 0.045), Color(0.75, 0.52, 0.2), 1.9, 5.0)
		MegablockKit.wall_decal(self, "kings_crown", Vector3(side * 4.8, COURT_Y + 4.7, BACK + 0.15), Vector2(1.3, 1.17), 0.0)
	# Twice over, or it doesn't hold its own against the wall.
	for coat in 2:
		_sign("kings_crown", Vector3(0.0, COURT_Y + 4.35, BACK + OFF + 0.004 * coat), 4.4, 0.0)
	# The scoreboard, high on the back wall: dead but for a few amber digits.
	var board := _at(Vector3(0.0, CEILING - 1.4, BACK + 0.25))
	batch.bevel_box(_dark, Vector3(6.0, 1.8, 0.4), board, 0.03, false)
	batch.box(MegablockKit.flat(Color(0.02, 0.02, 0.02)), Vector3(5.6, 1.4, 0.02), board * _at(Vector3(0.0, 0.0, 0.21)), false)
	batch.build(self, "Dais")
	var score := Label3D.new()
	score.text = "KINGS  99        RATS  00"
	score.font_size = 64
	score.pixel_size = 0.008
	score.modulate = Color(1.0, 0.55, 0.15)
	score.outline_size = 0
	score.position = board.origin + Vector3(0.0, 0.0, 0.24)
	add_child(score)


func _build_walls_dressing() -> void:
	var batch := MeshBatch.new()
	# The old corporate mural down one long wall, on panels fixed across the
	# pilasters, coming off them.
	var mural := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-HALF + 0.5, 3.0, -8.0))
	for k in 7:
		var panel := mural * Transform3D(Basis(Vector3.BACK, 0.05 if k == 5 else 0.0), Vector3((k - 3) * 2.0, -0.1 if k == 5 else 0.0, 0.0))
		batch.box(_dark, Vector3(1.97, 2.4, 0.04), panel * _at(Vector3(0.0, 0.0, -0.022)), false)
		for band: Array in [[Vector2(1.97, 1.9), 0.25, Color(0.36, 0.5, 0.54)], [Vector2(1.97, 0.5), -0.95, Color(0.62, 0.55, 0.36)]]:
			GymFinish.coat_wall(_coats(panel.origin + Vector3.RIGHT), band[0], panel * _at(Vector3(0.0, band[1], 0.0)), COURT_Y, band[2])
		# The hills, and the sun over them, that somebody was paid to paint.
		var hill := PackedVector2Array([Vector2(-0.98, -0.7), Vector2(0.98, -0.7), Vector2(0.98, -0.25 + 0.3 * sin((k + 1) * 1.3)), Vector2(0.0, -0.12 + 0.3 * sin((k + 0.5) * 1.3)), Vector2(-0.98, -0.25 + 0.3 * sin(k * 1.3))])
		batch.prism(GymFinish.worn(), hill, 0.006, panel * _at(Vector3(0.0, 0.0, 0.011)), false, Color(0.24, 0.36, 0.24))
	batch.cylinder(MegablockKit.flat(Color(0.5, 0.4, 0.2), 0.95), 0.42, 0.008, mural * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(-3.0, 0.62, 0.012)), true, false, 24)
	# Clerestory windows, grimy, high on both long walls: barred, and a few
	# boarded over.
	var glass := MegablockKit.glow(Color(0.42, 0.36, 0.27), 0.5)
	for side: float in [-1.0, 1.0]:
		var z := BACK + 4.0
		var n := 0
		while z < FRONT - 2.0:
			var window := Transform3D(Basis(Vector3.UP, -side * PI / 2.0), Vector3(side * (HALF - 0.014), CEILING - 1.0, z))
			batch.quad(glass, Vector2(2.6, 1.0), window)
			batch.box(_dark, Vector3(2.76, 0.08, 0.08), window * _at(Vector3(0.0, 0.52, 0.02)), false)
			batch.box(_dark, Vector3(2.76, 0.08, 0.1), window * _at(Vector3(0.0, -0.52, 0.02)), false)
			for k in 7:
				batch.box(_dark, Vector3(0.05, 1.04, 0.05), window * _at(Vector3((k - 3) * 0.433, 0.0, 0.02)), false)
			if (n + int(side)) % 3 == 0:
				for k in 3:
					batch.box(GymFinish.worn(), Vector3(2.9, 0.24, 0.035), window * Transform3D(Basis(Vector3.BACK, _rng.randf_range(-0.09, 0.09)), Vector3(_rng.randf_range(-0.1, 0.1), -0.32 + k * 0.32, 0.07)), false, WOOD.lightened(_rng.randf() * 0.1))
			z += 4.0
			n += 1
	batch.build(self, "WallDressing")
	var words := Label3D.new()
	words.text = "HAPPY HEIGHTS WELLNESS CENTRE   ·   A HEALTHY WORKER IS A HAPPY WORKER"
	words.font_size = 40
	words.pixel_size = 0.006
	words.modulate = Color(0.12, 0.11, 0.1, 0.85)
	words.shaded = true
	words.outline_size = 0
	words.position = mural * Vector3(0.0, -0.95, 0.025)
	words.rotation.y = PI / 2.0
	add_child(words)
	# The Kings have had a pen since.
	_sign("kings_crown", mural * Vector3(3.0, 0.1, 0.03), 2.2, 90.0)
	_sign("kings_lift", Vector3(HALF - OFF, 1.7, -12.0), 3.3, -90.0)
	_sign("kings_heavier", Vector3(HALF - OFF, 1.9, -4.0), 3.3, -90.0)
	_sign("kings_two", Vector3(-9.6, -1.65, EDGE_Z - OFF), 4.2, 180.0)
	_sign("kings_scrawl_1", Vector3(9.4, -1.75, EDGE_Z - OFF), 5.0, 180.0)
	_sign("kings_scrawl_2", Vector3(10.6, COURT_Y + 1.9, BACK + OFF), 5.0, 0.0)
	_sign("kings_count", Vector3(-10.8, COURT_Y + 1.9, BACK + OFF), 2.6, 0.0)
	_sign("kings_sweatbox", Vector3(HALF - OFF, COURT_Y + 2.75, -22.05), 2.7, -90.0)
	_sign("kings_bag", Vector3(-10.4, 1.9, FRONT - OFF), 1.9, 180.0)
	_sign("kings_no_crying", Vector3(2.5, 1.65, FRONT - OFF), 0.95, 180.0)
	_sign("kings_eat", Vector3(-3.0, 1.7, FRONT - OFF), 1.3, 180.0)
	_sign("kings_tax", Vector3(-HALF + OFF, 1.9, 8.0), 2.6, 90.0)
	for leak: Array in [[1.0, -8.0, 4.0], [1.0, 4.0, 3.4], [-1.0, -20.0, 2.0], [-1.0, 0.0, 3.6]]:
		MegablockKit.wall_decal(self, "leak", Vector3(float(leak[0]) * (HALF - OFF), leak[2], leak[1]), Vector2(2.2, 3.0), -90.0 * float(leak[0]))
	GrimeKit.burn_barrel(self, Vector3(-9.0, COURT_Y, -22.0))
	GrimeKit.burn_barrel(self, Vector3(8.4, COURT_Y, -22.6))
	MegablockKit.crate(self, Vector3(-14.5, 0.0, 6.0), 10.0, "military")
	MegablockKit.barrel(self, Vector3(14.8, 0.0, 6.2), 0.0)
	GrimeKit.model(self, "painted_wooden_bench", Vector3(-4.6, 0.0, 11.4), 180.0)
	GrimeKit.model(self, "korean_fire_extinguisher_01", Vector3(1.75, 0.0, 11.7), 170.0)
	GrimeKit.model(self, "wooden_bucket_01", Vector3(-7.75, COURT_Y, -3.9), 20.0)
	GrimeKit.model(self, "metal_stool_02", Vector3(7.75, COURT_Y, -8.0), 40.0)
	MegablockKit.rubbish_pile(self, Vector3(-14.7, COURT_Y, -22.7), 0.8, 4203)
	MegablockKit.litter(self, Vector3(0.0, 0.04, 8.0), 4.0, 24, 4201)
	MegablockKit.litter(self, Vector3(0.0, COURT_Y + 0.01, -10.0), 7.0, 40, 4202)
	MegablockKit.litter(self, Vector3(12.5, COURT_Y + 0.01, -22.0), 2.2, 24, 4204)
	MegablockKit.decal(self, "puddle", Vector3(-9.3, COURT_Y + 0.012, -12.2), Vector3(2.0, 0.0, 1.5), 25.0)
	hook(self, "atmo_drip", Vector3(-9.3, CEILING - 0.05, -12.2))
	hook(self, "atmo_dust", Vector3(0.0, 0.4, -10.0), {"extents": Vector3(9.0, 3.4, 12.0), "strength": 1.5})


## Something painted on a wall, as tall as it needs to be at `width`.
func _sign(kind: String, at: Vector3, width: float, yaw_deg: float) -> void:
	MegablockKit.wall_decal(self, kind, at, RoomGrid.painted_size(kind, width), yaw_deg)


## Something for the atmosphere to dress (Atmosphere.populate).
static func hook(parent: Node3D, group: String, at: Vector3, metas := {}) -> void:
	var marker := Marker3D.new()
	marker.name = group.trim_prefix("atmo_").to_pascal_case()
	marker.position = at
	for key: String in metas:
		marker.set_meta(key, metas[key])
	marker.add_to_group(group)
	parent.add_child(marker, true)


## Girders, the old air ducts down both sides, and everything the Kings have
## slung between them.
func _build_roof() -> void:
	var batch := MeshBatch.new()
	var z := BACK + 2.0
	while z < FRONT - 1.0:
		BrutalistKit.girder(batch, Vector3(-HALF, CEILING - 0.3, z), Vector3(HALF, CEILING - 0.3, z), 0.55, false)
		z += 4.0
	var rust := MegablockKit.rusted_metal()
	for side: float in [-1.0, 1.0]:
		var x := side * 13.2
		var y := CEILING - 1.05
		batch.cylinder(FloorGrime.iron(Color(0.6, 0.58, 0.55)), 0.42, FRONT - BACK, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x, y, (FRONT + BACK) / 2.0)), false, false, 18)
		for k in 18:
			var at := BACK + 1.0 + k * 2.0
			batch.cylinder(rust, 0.45, 0.05, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x, y, at)), true, false, 18)
			if k % 2 == 0:
				batch.rod(_dark, 0.012, Vector3(x - 0.44, y, at + 0.1), Vector3(x - 0.44, CEILING, at + 0.1))
				batch.rod(_dark, 0.012, Vector3(x + 0.44, y, at + 0.1), Vector3(x + 0.44, CEILING, at + 0.1))
			if k % 4 == 1:
				batch.box(_dark, Vector3(0.05, 0.34, 0.7), Transform3D(Basis(Vector3.BACK, side * 0.5), Vector3(x - side * 0.37, y - 0.2, at + 1.0)), false)
		batch.rod(rust, 0.07, Vector3(side * 15.2, CEILING - 1.9, BACK), Vector3(side * 15.2, CEILING - 1.9, FRONT))
	for run: Array in [[Vector3(-12.6, CEILING - 0.6, -17.6), Vector3(12.6, CEILING - 0.6, -17.6)], [Vector3(-12.6, CEILING - 0.6, -3.6), Vector3(12.6, CEILING - 0.6, -3.2)], [Vector3(-0.4, CEILING - 0.6, BACK + 0.4), Vector3(0.5, CEILING - 0.6, FRONT - 0.2)]]:
		FloorGrime.sling(batch, run[0], run[1], 0.22, 3)
	batch.build(self, "Roof")


func _build_lights() -> void:
	# Over each pit, a hard lamp on a chain, low enough to see by; tubes over
	# the bleachers and the gallery.
	var lamps := MeshBatch.new()
	for i in PITS.size():
		var pit: Array = PITS[i]
		var lamp := Vector3(pit[0], LAMP_Y, pit[1])
		lamps.rod(FurnitureKit.black_iron(), 0.012, lamp + Vector3.UP * 0.3, Vector3(lamp.x, CEILING - 0.5, lamp.z))
		lamps.lathe(FloorGrime.iron(Color(0.4, 0.42, 0.36)), PackedVector2Array([Vector2(0.44, -0.06), Vector2(0.42, 0.0), Vector2(0.18, 0.16), Vector2(0.09, 0.2), Vector2(0.07, 0.34), Vector2(0.0, 0.35)]), _at(lamp), 20)
		lamps.lathe(MegablockKit.flat(Color(0.75, 0.68, 0.55), 0.5), PackedVector2Array([Vector2(0.0, 0.15), Vector2(0.16, 0.14), Vector2(0.41, -0.01), Vector2(0.43, -0.06)]), _at(lamp), 20)
		lamps.lathe(MegablockKit.glow(Color(1.0, 0.86, 0.64), 4.0), PackedVector2Array([Vector2(0.0, -0.05), Vector2(0.08, -0.02), Vector2(0.1, 0.05), Vector2(0.05, 0.13)]), _at(lamp), 12)
		GymFinish.shaft(self, lamp, LAMP_Y - COURT_Y + PIT_DEPTH, 2.9, SODIUM, 0.075)
		var light := SpotLight3D.new()
		light.position = lamp
		light.rotation.x = -PI / 2.0
		light.light_color = Color(1.0, 0.83, 0.6)
		light.light_energy = 8.0
		light.spot_range = 10.0
		light.spot_angle = 42.0
		light.spot_attenuation = 0.8
		# So whoever's in it stands on something.
		light.shadow_enabled = i != 1
		add_child(PracticalLight.make(light, PracticalLight.Kind.STEADY))
	# [where, colour, energy, range, kind, a tube to see it by].
	var spots: Array = [
		[Vector3(0.0, 3.9, 8.8), Color(1.0, 0.8, 0.58), 3.4, 10.5, PracticalLight.Kind.STEADY, true],
		[Vector3(8.4, 3.9, 8.2), TUBE, 3.0, 9.5, PracticalLight.Kind.STEADY, true],
		[Vector3(-11.6, 3.9, 8.0), TUBE, 3.0, 8.5, PracticalLight.Kind.FLUORESCENT, true],
		[Vector3(-12.0, 3.0, -15.0), TUBE, 1.7, 10.0, PracticalLight.Kind.STEADY, true],
		[Vector3(-12.0, 3.0, -4.0), TUBE, 1.7, 10.0, PracticalLight.Kind.FLUORESCENT, true],
		[Vector3(12.0, 3.0, -15.0), TUBE, 1.5, 10.0, PracticalLight.Kind.FLUORESCENT, true],
		[Vector3(12.0, 3.0, -4.0), TUBE, 1.7, 10.0, PracticalLight.Kind.STEADY, true],
		[Vector3(0.0, 1.2, -20.2), Color(1.0, 0.25, 0.12), 3.0, 9.0, PracticalLight.Kind.STEADY, false],
		[Vector3(0.0, 0.6, -10.4), Color(1.0, 0.82, 0.62), 1.5, 13.0, PracticalLight.Kind.STEADY, false],
		[Vector3(14.6, COURT_Y + 2.0, -22.0), Color(1.0, 0.45, 0.15), 1.8, 5.0, PracticalLight.Kind.STEADY, false],
	]
	for spot: Array in spots:
		var at: Vector3 = spot[0]
		if spot[5]:
			lamps.box(_dark, Vector3(0.26, 0.09, 1.7), _at(at + Vector3.UP * 0.35), false)
			lamps.box(MegablockKit.glow(spot[1], 2.4), Vector3(0.09, 0.05, 1.55), _at(at + Vector3.UP * 0.29), false)
			for z: float in [-0.7, 0.7]:
				lamps.rod(FurnitureKit.black_iron(), 0.008, at + Vector3(0.0, 0.38, z), Vector3(at.x, CEILING, at.z + z))
		var light := OmniLight3D.new()
		light.position = at
		light.light_color = spot[1]
		light.light_energy = spot[2]
		light.omni_range = spot[3]
		add_child(PracticalLight.make(light, spot[4]))
	lamps.build(self, "Lamps", false)


func _add_exit() -> void:
	var exit := AreaDoor.new()
	exit.name = "Exit"
	exit.label = "Leave the gym"
	exit.target = "megablock"
	exit.position = Vector3(0.0, 0.0, FRONT - 0.6)
	exit.size = Vector3(2.4, 2.4, 1.4)
	add_child(exit)


# --- People ----------------------------------------------------------------------

func _add_people() -> void:
	brask = person({
		"id": "kings_crown_brask", "name": "Brask", "role": "Crown of the Kings", "dialogue": "kings_crown",
		"idle": "Idle_Tough",
		"face": {"seed": 5301, "race": "caucasian", "age": 0.55, "skin": "face_tattoos"},
		"look": {
			"outfit": ["cutoff_sweatshirt", "joggers", "trainers"], "prints": {"cutoff_sweatshirt": "crown", "joggers": "amber"},
			"top": KingsLook.BLACK, "legs": KingsLook.BLACK, "hair": Color(0.2, 0.18, 0.16), "bald": true, "height": 1.16, "build": 1.42,
			"gear": [["weight_belt", KingsLook.LEATHER], ["pauldron", BrutalistKit.KINGS_RED], ["headband", BrutalistKit.KRONOS_AMBER]],
		},
		"voice": {"pitch": 78.0, "vowels": "aou", "rasp": 0.55, "rate": 0.8},
	}, BRASK, Vector3(0.0, COURT_Y + 1.6, -6.0))
	# Two pairs sparring in the front pits; one at the back stands empty, and
	# Eleventy has the other.
	for i in 2:
		var pit: Array = PITS[2 + i]
		var cx: float = pit[0]
		var cz: float = pit[1]
		var y := COURT_Y - PIT_DEPTH
		var a := _fighter("kings_rep_%d_a" % i, 5400 + i * 10, Vector3(cx - 0.7, y, cz), Vector3(cx + 1.0, y + 1.5, cz))
		var b := _fighter("kings_rep_%d_b" % i, 5405 + i * 10, Vector3(cx + 0.7, y, cz), Vector3(cx - 1.0, y + 1.5, cz))
		var pair := SparringPair.new()
		pair.name = "Sparring%d" % i
		add_child(pair)
		# Clear of the steps.
		pair.start(a, b, to_global(Vector3(cx - float(pit[3]) * 0.4, y, cz)), 5450 + i)
		_pairs.append(pair)
	# The crowd, along the fences.
	for k in RAILSIDE.size():
		var spot: Vector2 = RAILSIDE[k][0]
		var pit: Array = PITS[RAILSIDE[k][1]]
		_crowd.append(_spectator("kings_fan_%d" % k, 5500 + k * 7, Vector3(spot.x, COURT_Y, spot.y), Vector3(pit[0], COURT_Y - 0.5, pit[1])))
	var gathering: Array[Npc] = _crowd.duplicate()
	for pair in _pairs:
		gathering.append_array([pair.a, pair.b])
	for npc in gathering:
		watchers.append([npc, npc.position, npc.global_position - npc.model.global_basis.z * 2.0 + Vector3.UP * 1.5])
	# A lifter on the gallery and a couple more on the bleachers.
	_crowd.append(_spectator("kings_fan_bench", 5601, Vector3(6.9, 0.035, 9.0), Vector3(8.6, 1.0, 7.8)))
	_crowd.append(_spectator("kings_fan_stand_l", 5602, Vector3(-11.3, COURT_Y + 0.9, -6.5), Vector3(-3.6, COURT_Y, -6.0)))
	_crowd.append(_spectator("kings_fan_stand_r", 5603, Vector3(11.3, COURT_Y + 0.9, -5.0), Vector3(3.6, COURT_Y, -6.0)))
	for k in bags.size():
		var bag := bags[k]
		var man := BagMan.new()
		man.bag = bag
		var at := Vector3(bag.position.x, 0.035, bag.position.z) + Vector3(0.25 - 0.5 * k, 0.0, 1.0).normalized() * BagMan.STAND_OFF
		person(_rep("kings_bag_%d" % k, 5620 + k), at, bag.position, self, man)
	_add_bout()


func _add_bout() -> void:
	var rep := PitFighter.new()
	rep.name = "Eleventy"
	rep.position = pit_floor(BOUT_PIT) + Vector3(0.4, 0.05, 0.0)
	rep.home = to_global(rep.position)
	# Toward the steps, and whoever comes down them.
	rep.lurk_facing = Vector3.LEFT
	rep.add_to_group(GameMusic.ENEMY_GROUP)
	add_child(rep)
	bout = KingsBout.new()
	bout.name = "KingsBout"
	bout.gym = self
	bout.fighter = rep
	add_child(bout)


func _fighter(id: String, face_seed: int, pos: Vector3, face: Vector3) -> PitBoxer:
	return person(_rep(id, face_seed), pos, face, self, PitBoxer.new()) as PitBoxer


func _rep(id: String, face_seed: int) -> Dictionary:
	return {
		"id": id, "name": "Rep", "role": "Kings Rep", "dialogue": "",
		"idle": "Idle_Tough",
		"face": {"seed": face_seed, "age": _rng.randf_range(0.25, 0.45)},
		"look": KingsLook.gym(_kings, {"height": _rng.randf_range(1.02, 1.1), "build": _rng.randf_range(1.15, 1.3)}),
		"voice": {"pitch": _rng.randf_range(85.0, 110.0), "vowels": "aoe", "rasp": 0.4, "rate": 1.0},
	}


func _spectator(id: String, face_seed: int, pos: Vector3, face: Vector3) -> Npc:
	var idles: Array[String] = ["Idle_Tough", "Idle_Arms_Crossed", "Idle_Hands_On_Hips", "Idle_Smoke"]
	return person({
		"id": id, "name": "King", "role": "Kronos King", "dialogue": "",
		"idle": idles[face_seed % idles.size()],
		"face": {"seed": face_seed, "age": _rng.randf_range(0.25, 0.6)},
		"look": KingsLook.gym(_kings, {"height": _rng.randf_range(1.02, 1.12), "build": _rng.randf_range(1.12, 1.32)}, false),
		"voice": {"pitch": _rng.randf_range(80.0, 115.0), "vowels": "aoe", "rasp": 0.45, "rate": 1.05},
	}, pos, face)


## Adds an Npc standing at `pos` looking toward `face` (both local) under
## `parent`; `npc` for somebody who's more than that. A PitBoxer walks about,
## everyone else stays put.
func person(spec: Dictionary, pos: Vector3, face: Vector3, parent: Node3D = self, npc := Npc.new()) -> Npc:
	npc.name = String(spec["id"]).to_pascal_case()
	npc.npc_id = spec["id"]
	npc.display_name = spec["name"]
	npc.role = spec["role"]
	npc.faction = "kronos_kings"
	npc.dialogue_id = spec.get("dialogue", "")
	npc.idle = spec.get("idle", "")
	npc.voice = spec.get("voice", {})
	_kings += 1
	var look: Dictionary = spec["look"]
	look["face"] = NpcCast.face_for(spec.get("face", {}))
	npc.look = look
	npc.anchored = not (npc is PitBoxer)
	npc.position = pos
	parent.add_child(npc)
	var to_face := face - pos
	npc.model.rotation.y = atan2(-to_face.x, -to_face.z)
	npc.face(to_global(face))
	return npc


# --- Helpers ----------------------------------------------------------------------

static func _at(pos: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, pos)


## `area` split into rectangles that miss every one of `holes`, on the grid
## the holes' edges make.
static func _cells(area: Rect2, holes: Array[Rect2]) -> Array[Rect2]:
	var xs: Array[float] = [area.position.x, area.end.x]
	var zs: Array[float] = [area.position.y, area.end.y]
	for hole in holes:
		xs.append_array([hole.position.x, hole.end.x])
		zs.append_array([hole.position.y, hole.end.y])
	xs.sort()
	zs.sort()
	var cells: Array[Rect2] = []
	for i in xs.size() - 1:
		for j in zs.size() - 1:
			var cell := Rect2(xs[i], zs[j], xs[i + 1] - xs[i], zs[j + 1] - zs[j])
			if cell.size.x < 0.01 or cell.size.y < 0.01:
				continue
			var inside := false
			for hole in holes:
				if hole.encloses(cell):
					inside = true
					break
			if not inside:
				cells.append(cell)
	return cells
