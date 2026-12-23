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
## in the court's boards, two of them with Kings sparring and a crowd round
## the rim; the Crown who runs the floor watches it all from a dais of
## stacked plates under the scoreboard. In the end pit (BOUT_PIT) a Rep called
## Eleventy waits for whoever Brask sends him (KingsBout): when that starts,
## everyone stops and gathers round it.
##
## Local layout, in metres, +Z toward the way out:
##   gallery   x -16 .. 16, z 4 .. 12 at y 0 (the doors at z 12)
##   stairs    x ±(14.2 .. 15.9), down from z 4 to STAIR_FOOT_Z
##   court     x -16 .. 16, z -24 .. 4 at COURT_Y, the lines on x ±7,
##             z -22 .. 2, pits as PITS
##   bleachers x ±(10.2 .. 14), z -20 .. 1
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
const BLEACHER_X := Vector2(10.2, 14.0)
const BLEACHER_Z := Vector2(-20.0, 1.0)
const BLEACHER_TIERS := 4
const WOOD := Color(0.62, 0.42, 0.24)
const PAINT := Color(0.82, 0.78, 0.68)
const MAT_COLORS: Array[Color] = [Color(0.12, 0.2, 0.42), Color(0.45, 0.08, 0.06), Color(0.15, 0.15, 0.16)]
const BOUT_CHEERS: Array[String] = ["Drop him, Eleventy!", "HIT HIM!", "Go on, skinny!", "One! Two! Nine!", "Ten pins on the skinny!", "In the ribs!", "Get UP!", "KINGS! KINGS! KINGS!", "Ha! Felt that one."]
const CHEERS: Array[String] = ["HIT HIM!", "Again! AGAIN!", "Guard up, Rep!", "Pin him!", "KINGS!", "Crown him!", "Lift, bro!", "Get UP!", "Ha! Felt that one."]

var _concrete: Material
var _floor: Material
var _steel: Material
var _dark: Material
var _rng := RandomNumberGenerator.new()
## [attacker, defender] for each sparring pair, and when each next throws.
var _pairs: Array = []
var _pair_timers: Array[float] = []
var _crowd: Array[Npc] = []
var _cheer_in := 2.0
var brask: Npc
var bout: KingsBout
## The bout pit's tyres and fence, by side: +Z, then a quarter turn at a time.
var bout_rim: Array[MeshInstance3D] = []
## Everyone who comes to watch a bout: [person, where they were, their yaw, what
## they were facing (world space)].
var watchers: Array = []
var _gathered := false


func _ready() -> void:
	_rng.seed = 2202
	_concrete = MegablockKit.concrete()
	_floor = MegablockKit.concrete_floor()
	_steel = MegablockKit.metal_panel(Color(0.4, 0.38, 0.35))
	_dark = MegablockKit.metal_panel(Color(0.2, 0.19, 0.18))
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
	_build_lights()
	_add_exit()
	_add_people()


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
	if not _gathered:
		_spar(delta)
	_cheer_in -= delta
	if _cheer_in <= 0.0 and not _crowd.is_empty():
		_cheer_in = _rng.randf_range(1.6, 3.4)
		var fan := _crowd[_rng.randi() % _crowd.size()]
		var cheers := BOUT_CHEERS if _gathered else CHEERS
		fan.say(cheers[_rng.randi() % cheers.size()], 1.8)


# --- Shell ---------------------------------------------------------------------

func _build_shell() -> void:
	var batch := MeshBatch.new()
	var depth := FRONT - BACK
	var mid_z := (FRONT + BACK) / 2.0
	var bottom := COURT_Y - PIT_DEPTH - 0.4
	var height := CEILING - bottom
	for side: float in [-1.0, 1.0]:
		batch.box(_concrete, Vector3(WALL, height, depth + WALL * 2.0), _at(Vector3(side * (HALF + WALL / 2.0), bottom + height / 2.0, mid_z)))
	for z: float in [BACK - WALL / 2.0, FRONT + WALL / 2.0]:
		batch.box(_concrete, Vector3(HALF * 2.0, height, WALL), _at(Vector3(0.0, bottom + height / 2.0, z)))
	batch.box(_concrete, Vector3(HALF * 2.0 + WALL * 2.0, 0.4, depth + WALL * 2.0), _at(Vector3(0.0, CEILING + 0.2, mid_z)))
	# Pilasters down the long walls, a brutalist beat every four metres.
	for side: float in [-1.0, 1.0]:
		var z := BACK + 2.0
		while z < FRONT - 1.0:
			batch.box(_concrete, Vector3(0.45, CEILING - COURT_Y, 0.6), _at(Vector3(side * (HALF - 0.22), (COURT_Y + CEILING) / 2.0, z)))
			z += 4.0
	batch.build(self, "Shell")


func _build_gallery() -> void:
	var batch := MeshBatch.new()
	# The deck, solid down to the court, with a lip over the court edge.
	batch.box(_concrete, Vector3(HALF * 2.0, -COURT_Y + 0.4, FRONT - EDGE_Z), _at(Vector3(0.0, (COURT_Y - 0.4) / 2.0, (EDGE_Z + FRONT) / 2.0)))
	batch.box(MegablockKit.floor_grate(), Vector3(HALF * 2.0 - 4.0, 0.02, FRONT - EDGE_Z - 0.6), _at(Vector3(0.0, 0.011, (EDGE_Z + FRONT) / 2.0 + 0.3)), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(HALF * 2.0, 0.2, 0.05), _at(Vector3(0.0, -0.1, EDGE_Z - 0.02)), false)
	# Railing along the edge, open where the stairs go down.
	var rail_y := 1.05
	for span: Vector2 in [Vector2(-STAIR_X.x, STAIR_X.x)]:
		batch.rod(_steel, 0.04, Vector3(span.x, rail_y, EDGE_Z + 0.08), Vector3(span.y, rail_y, EDGE_Z + 0.08))
		batch.rod(_steel, 0.025, Vector3(span.x, 0.55, EDGE_Z + 0.08), Vector3(span.y, 0.55, EDGE_Z + 0.08))
		var x := span.x
		while x <= span.y + 0.01:
			batch.box(_steel, Vector3(0.06, rail_y, 0.06), _at(Vector3(x, rail_y / 2.0, EDGE_Z + 0.08)), false)
			x += 2.0
		batch.add_solid(Vector3(span.y - span.x, 1.2, 0.12), _at(Vector3((span.x + span.y) / 2.0, 0.6, EDGE_Z + 0.08)))
	# The doors behind the arrival point.
	var door := Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.0, FRONT - 0.02))
	batch.box(_dark, Vector3(2.6, 2.9, 0.12), door * _at(Vector3(0.0, 1.45, 0.0)), false)
	for side: float in [-1.0, 1.0]:
		batch.box(MegablockKit.metal_panel(Color(0.42, 0.3, 0.22)), Vector3(0.96, 2.5, 0.08), door * _at(Vector3(side * 0.5, 1.25, 0.06)), false)
	batch.build(self, "Gallery")
	MegablockKit.neon_sign(self, Vector3(0.0, 3.3, FRONT), "WAY OUT", Color(0.4, 1.0, 0.5), 180.0, 0.45)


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
			batch.box(MegablockKit.hazard_stripes(), Vector3(width, 0.03, 0.05), _at(Vector3(x, top + 0.005, EDGE_Z - TREAD * i - 0.025)), false)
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

## The boards, cut round the pits, a slab a pit deep; the lines painted on.
func _build_court() -> void:
	var batch := MeshBatch.new()
	var wood := Scenery.wood(WOOD)
	var holes: Array[Rect2] = []
	for pit: Array in PITS:
		var size: float = pit[2]
		holes.append(Rect2(pit[0] - size / 2.0, pit[1] - size / 2.0, size, size))
	var thick := PIT_DEPTH + 0.3
	for cell: Rect2 in _cells(Rect2(-HALF, BACK, HALF * 2.0, EDGE_Z - BACK), holes):
		var material := wood if absf(cell.get_center().x) < COURT_HALF + 1.2 else _floor
		_floor_cells(batch, material, cell, COURT_Y, thick, absf(cell.get_center().x) < COURT_HALF + 1.2)
	# Lines: sidelines, baselines, half court, centre circle, keys.
	var paint := MegablockKit.flat(PAINT, 0.7)
	var y := COURT_Y + 0.006
	var lines: Array = []
	for x: float in [-COURT_HALF, COURT_HALF]:
		lines.append([Vector3(x, y, COURT_Z.x), Vector3(x, y, COURT_Z.y)])
	for z: float in [COURT_Z.x, COURT_Z.y, (COURT_Z.x + COURT_Z.y) / 2.0]:
		lines.append([Vector3(-COURT_HALF, y, z), Vector3(COURT_HALF, y, z)])
	for end: float in [COURT_Z.x, COURT_Z.y]:
		var into := 1.0 if end < 0.0 else -1.0
		for x: float in [-2.4, 2.4]:
			lines.append([Vector3(x, y, end), Vector3(x, y, end + into * 5.8)])
		lines.append([Vector3(-2.4, y, end + into * 5.8), Vector3(2.4, y, end + into * 5.8)])
	for line: Array in lines:
		_paint_line(batch, paint, line[0], line[1], holes)
	_paint_arc(batch, paint, Vector3(0.0, y, (COURT_Z.x + COURT_Z.y) / 2.0), 1.8, 0.0, TAU, holes)
	for end: float in [COURT_Z.x, COURT_Z.y]:
		var into := 1.0 if end < 0.0 else -1.0
		_paint_arc(batch, paint, Vector3(0.0, y, end + into * 5.8), 1.8, 0.0 if into > 0.0 else PI, PI, holes)
		_paint_arc(batch, paint, Vector3(0.0, y, end + into * 1.6), 6.4, 0.0 if into > 0.0 else PI, PI, holes)
	batch.build(self, "Court")
	# The hoop under the gallery's lip still hangs; the back one's been torn
	# down to make room for the Crown, leaving a bent bracket.
	var hoops := MeshBatch.new()
	hoops.rod(_steel, 0.06, Vector3(0.0, COURT_Y + 3.4, BACK), Vector3(0.3, COURT_Y + 3.1, BACK + 0.9))
	hoops.rod(_steel, 0.05, Vector3(0.0, COURT_Y + 1.8, BACK), Vector3(0.0, COURT_Y + 2.6, BACK + 0.5))
	for end: float in [COURT_Z.y]:
		var into := 1.0 if end < 0.0 else -1.0
		var board_z := end + into * 1.2
		var board := Transform3D(Basis(Vector3.UP, 0.0 if into > 0.0 else PI), Vector3(0.0, COURT_Y + 3.4, board_z))
		hoops.box(MegablockKit.flat(Color(0.75, 0.75, 0.72), 0.4), Vector3(1.8, 1.05, 0.05), board)
		hoops.box(MegablockKit.flat(Color(0.6, 0.15, 0.08), 0.6), Vector3(0.6, 0.45, 0.06), board * _at(Vector3(0.0, -0.1, 0.0)), false)
		var rim := board * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.4, 0.3))
		hoops.cylinder(MegablockKit.flat(Color(0.9, 0.35, 0.1), 0.5, 0.6), 0.23, 0.02, rim, false)
		hoops.rod(MegablockKit.flat(Color(0.7, 0.68, 0.6), 0.8), 0.01, rim.origin + Vector3(0.18, 0.0, 0.0), rim.origin + Vector3(0.1, -0.35, 0.05))
		hoops.rod(MegablockKit.flat(Color(0.7, 0.68, 0.6), 0.8), 0.01, rim.origin + Vector3(-0.18, 0.0, 0.0), rim.origin + Vector3(-0.05, -0.38, -0.05))
		hoops.rod(_steel, 0.05, Vector3(-0.6, -0.3, EDGE_Z), board * Vector3(-0.6, 0.5, 0.0))
		hoops.rod(_steel, 0.05, Vector3(0.6, -0.3, EDGE_Z), board * Vector3(0.6, 0.5, 0.0))
	hoops.build(self, "Hoops")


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
	# Stained floor, sawdust and blood.
	batch.box(MegablockKit.flat(Color(0.28, 0.22, 0.17), 0.95), Vector3(size, 0.02, size), _at(Vector3(cx, bottom + 0.01, cz)), false)
	batch.add_solid(Vector3(size, 0.4, size), _at(Vector3(cx, bottom - 0.2, cz)))
	# Mats up the walls, in old corporate colours.
	for i in 4:
		var basis := Basis(Vector3.UP, i * PI / 2.0)
		var color: Color = MAT_COLORS[(i + int(cz)) % MAT_COLORS.size()]
		batch.box(MegablockKit.flat(color, 0.8), Vector3(size - 0.1, PIT_DEPTH - 0.05, 0.08), Transform3D(basis, Vector3(cx, bottom + PIT_DEPTH / 2.0, cz) + basis * Vector3(0.0, 0.0, half - 0.04)), false)
	# Three steps down at the entry, against that wall.
	var steps := 3
	for k in steps:
		var top := COURT_Y - PIT_DEPTH * (k + 1) / (steps + 1.0)
		var sx := cx + entry * (half - 0.25 - k * 0.4)
		batch.box(_concrete, Vector3(0.4, top - bottom, 1.4), _at(Vector3(sx, (top + bottom) / 2.0, cz)))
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
			rim.cylinder(GrimeMaterials.rubber(), 0.32, 0.24, Transform3D(Basis.IDENTITY, p), false)
			rim.cylinder(MegablockKit.flat(Color(0.03, 0.03, 0.03)), 0.16, 0.25, Transform3D(Basis.IDENTITY, p), true)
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
			for end: float in [span.x, span.y]:
				rim.rod(_dark, 0.04, base + basis * Vector3(end, 0.0, 0.0), base + basis * Vector3(end, fence_h + 0.1, 0.0))
	batch.build(self, "Pit")
	if watched:
		for i in 4:
			bout_rim.append(sides[i].build(self, "BoutRim%d" % i))
	MegablockKit.decal(self, "scorch", Vector3(cx + 0.4, bottom + 0.025, cz - 0.3), Vector3(1.4, 0.1, 1.1))
	MegablockKit.decal(self, "oil", Vector3(cx - 0.6, bottom + 0.025, cz + 0.5), Vector3(0.9, 0.1, 0.8), 40.0)


## Tiered bleachers down both long sides, between the stairs and the court.
func _build_bleachers() -> void:
	var batch := MeshBatch.new()
	var seat := Scenery.wood(Color(0.45, 0.32, 0.2))
	var depth := (BLEACHER_X.y - BLEACHER_X.x) / BLEACHER_TIERS
	var length := BLEACHER_Z.y - BLEACHER_Z.x
	var mid_z := (BLEACHER_Z.x + BLEACHER_Z.y) / 2.0
	for side: float in [-1.0, 1.0]:
		for t in BLEACHER_TIERS:
			var top := COURT_Y + 0.45 * (t + 1)
			var x := side * (BLEACHER_X.x + depth * (t + 0.5))
			batch.box(_concrete, Vector3(depth, top - COURT_Y, length), _at(Vector3(x, (top + COURT_Y) / 2.0, mid_z)))
			batch.box(seat, Vector3(depth * 0.55, 0.06, length - 0.2), _at(Vector3(x - side * depth * 0.2, top + 0.03, mid_z)), false)
		# Somebody's torn a run of seats out.
		batch.box(MegablockKit.flat(Color(0.04, 0.04, 0.04)), Vector3(depth * 0.56, 0.065, 2.6), _at(Vector3(side * (BLEACHER_X.x + depth * 2.3), COURT_Y + 0.45 * 3 + 0.031, -9.0)), false)
	batch.build(self, "Bleachers")
	for z: float in [-16.0, -3.0]:
		MegablockKit.litter(self, Vector3(11.5, COURT_Y + 0.9, z), 1.5, 8, int(z) + 4000)
		MegablockKit.litter(self, Vector3(-11.5, COURT_Y + 0.9, z), 1.5, 8, int(z) + 4100)


## Iron on the gallery: racks of plates, benches, barbells, a Kronos pump
## station glowing amber.
func _build_weights() -> void:
	var batch := MeshBatch.new()
	var leather := MegablockKit.flat(Color(0.14, 0.05, 0.04), 0.6)
	for side: float in [-1.0, 1.0]:
		# Two benches with loaded bars on uprights.
		for k in 2:
			var bench := Vector3(side * (6.0 + k * 3.4), 0.0, 8.0)
			batch.box(leather, Vector3(0.36, 0.1, 1.3), _at(bench + Vector3(0.0, 0.48, 0.0)))
			batch.box(_dark, Vector3(0.08, 0.44, 0.08), _at(bench + Vector3(0.0, 0.22, 0.5)), false)
			batch.box(_dark, Vector3(0.08, 0.44, 0.08), _at(bench + Vector3(0.0, 0.22, -0.5)), false)
			for s: float in [-1.0, 1.0]:
				batch.box(_dark, Vector3(0.06, 1.15, 0.06), _at(bench + Vector3(s * 0.55, 0.575, -0.55)), false)
			BrutalistKit.barbell(batch, _at(bench + Vector3(0.0, 1.12, -0.55)), 1.9, 2 + k)
		# A plate tree and a dumbbell rack against the front wall.
		var tree := Vector3(side * 12.6, 0.0, 10.9)
		batch.box(_dark, Vector3(0.1, 1.2, 0.1), _at(tree + Vector3(0.0, 0.6, 0.0)), false)
		batch.box(_dark, Vector3(0.7, 0.06, 0.7), _at(tree + Vector3(0.0, 0.03, 0.0)))
		for k in 4:
			BrutalistKit.weight_plate(batch, Transform3D(Basis(Vector3.UP, PI / 2.0 * (k % 2)), tree + Vector3(0.0, 0.3 + k * 0.22, 0.0)), 0.24 - k * 0.025)
		var rack := Vector3(side * 8.0, 0.0, 11.4)
		batch.box(_dark, Vector3(2.4, 0.06, 0.5), _at(rack + Vector3(0.0, 0.45, 0.0)))
		batch.box(_dark, Vector3(2.4, 0.06, 0.5), _at(rack + Vector3(0.0, 0.85, 0.0)), false)
		for k in 6:
			var x := -1.0 + k * 0.4
			for shelf: float in [0.53, 0.93]:
				var db := Transform3D(Basis(Vector3.UP, PI / 2.0), rack + Vector3(x, shelf, 0.0))
				batch.rod(MegablockKit.flat(Color(0.5, 0.5, 0.5), 0.4, 0.9), 0.015, db * Vector3(-0.18, 0.0, 0.0), db * Vector3(0.18, 0.0, 0.0))
				for e: float in [-0.13, 0.13]:
					batch.cylinder(MegablockKit.flat(Color(0.08, 0.08, 0.08), 0.5, 0.6), 0.065, 0.07, db * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(e, 0.0, 0.0)), true)
		batch.add_solid(Vector3(2.4, 0.9, 0.5), _at(rack + Vector3(0.0, 0.45, 0.0)))
	# The pump station: tanks on a skid, hoses, the amber glow.
	for k in 3:
		BrutalistKit.kronos_tank(batch, _at(Vector3(-2.2 + k * 0.7, 0.0, 6.0)), 1.0 + 0.15 * (k % 2))
	batch.box(_dark, Vector3(2.4, 0.12, 0.9), _at(Vector3(-1.5, 0.06, 6.0)))
	# A board on two posts behind the tanks for the pump station's sign.
	batch.box(_dark, Vector3(1.9, 0.85, 0.04), _at(Vector3(-1.5, 2.2, 5.52)), false)
	for x: float in [-2.3, -0.7]:
		batch.box(_steel, Vector3(0.06, 2.6, 0.06), _at(Vector3(x, 1.3, 5.47)), false)
	batch.build(self, "Weights")
	var glow := OmniLight3D.new()
	glow.position = Vector3(-1.5, 1.2, 6.0)
	glow.light_color = BrutalistKit.KRONOS_AMBER
	glow.light_energy = 1.2
	glow.omni_range = 4.0
	add_child(glow)
	var sign := Label3D.new()
	sign.text = "KRONOS\nPINS · PUMPS · DUST\nKINGS ONLY"
	sign.font_size = 34
	sign.pixel_size = 0.005
	sign.modulate = BrutalistKit.KRONOS_AMBER
	sign.outline_size = 0
	sign.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sign.position = Vector3(-1.5, 2.2, 5.55)
	add_child(sign)


## The Crown's dais at the back of the court, under the dead scoreboard: a
## platform of stacked plates and pallets, a throne made from a weight bench
## and a tractor tyre, and the crown painted huge on the wall behind.
func _build_dais() -> void:
	var batch := MeshBatch.new()
	var z := BACK + 1.2
	batch.box(_concrete, Vector3(5.0, 0.5, 2.2), _at(Vector3(0.0, COURT_Y + 0.25, z)))
	for k in 2:
		batch.box(_concrete, Vector3(5.0, 0.25, 0.4), _at(Vector3(0.0, COURT_Y + 0.125 * (k + 1) - 0.0, z + 1.3 + 0.4 * (1 - k))), true)
	# Throne: tyre seat, backrest of plates on a post.
	var seat := Vector3(0.0, COURT_Y + 0.5, z - 0.3)
	batch.cylinder(GrimeMaterials.rubber(), 0.6, 0.35, _at(seat + Vector3(0.0, 0.18, 0.0)), true, true)
	batch.box(_dark, Vector3(0.12, 1.8, 0.12), _at(seat + Vector3(0.0, 0.9, -0.55)), false)
	for k in 3:
		BrutalistKit.weight_plate(batch, _at(seat + Vector3(0.0, 0.7 + k * 0.38, -0.5)), 0.42 - k * 0.08)
	BrutalistKit.crown_tag(batch, _at(Vector3(0.0, COURT_Y + 3.6, BACK + 0.01)), 4.2)
	# Banners either side.
	for side: float in [-1.0, 1.0]:
		var hang := _at(Vector3(side * 4.8, COURT_Y + 4.4, BACK + 0.05))
		batch.quad(MegablockKit.flat(BrutalistKit.KINGS_RED.darkened(0.2), 0.95), Vector2(1.8, 5.0), hang, Color.WHITE, true)
		BrutalistKit.crown_tag(batch, hang * _at(Vector3(0.0, 0.8, 0.02)), 1.2, Color(0.08, 0.06, 0.05))
		batch.box(MegablockKit.metal_panel(Color(0.75, 0.58, 0.25)), Vector3(2.2, 0.08, 0.08), hang * _at(Vector3(0.0, 2.55, 0.0)), false)
	# The scoreboard, high on the back wall: dead but for a few amber digits.
	var board := _at(Vector3(0.0, CEILING - 1.4, BACK + 0.25))
	batch.box(_dark, Vector3(6.0, 1.8, 0.4), board)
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
	# The old corporate mural down one long wall, faded, half painted over.
	var mural := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-HALF + 0.46, 3.0, -8.0))
	# (on panels fixed across the pilasters).
	batch.box(MegablockKit.flat(Color(0.35, 0.5, 0.55), 0.95), Vector3(14.0, 2.4, 0.04), mural * _at(Vector3(0.0, 0.0, -0.02)), false)
	batch.quad(MegablockKit.flat(Color(0.75, 0.68, 0.45), 0.95), Vector2(14.0, 0.5), mural * _at(Vector3(0.0, -0.95, 0.005)))
	BrutalistKit.crown_tag(batch, mural * _at(Vector3(3.0, 0.1, 0.01)), 2.4)
	# Clerestory windows, grimy, high on both long walls.
	var glass := MegablockKit.glow(Color(0.5, 0.42, 0.32), 0.6)
	for side: float in [-1.0, 1.0]:
		var z := BACK + 4.0
		while z < FRONT - 2.0:
			batch.quad(glass, Vector2(2.6, 1.0), Transform3D(Basis(Vector3.UP, -side * PI / 2.0), Vector3(side * (HALF - 0.01), CEILING - 1.0, z)))
			z += 4.0
	batch.build(self, "WallDressing")
	var words := Label3D.new()
	words.text = "HAPPY HEIGHTS WELLNESS CENTRE   ·   A HEALTHY WORKER IS A HAPPY WORKER"
	words.font_size = 40
	words.pixel_size = 0.006
	words.modulate = Color(0.22, 0.2, 0.18)
	words.outline_size = 0
	words.position = mural * Vector3(0.0, -0.95, 0.02)
	words.rotation.y = PI / 2.0
	add_child(words)
	var tag := Label3D.new()
	tag.text = "KINGS LIFT\nRATS PAY"
	tag.font_size = 90
	tag.pixel_size = 0.0068
	tag.modulate = BrutalistKit.KINGS_RED
	tag.outline_size = 0
	# Sprayed on the wall between two pilasters.
	tag.position = Vector3(HALF - 0.012, 3.4, -12.0)
	tag.rotation.y = -PI / 2.0
	add_child(tag)
	GrimeKit.burn_barrel(self, Vector3(-9.0, COURT_Y, -22.0))
	GrimeKit.burn_barrel(self, Vector3(9.0, COURT_Y, -22.0))
	MegablockKit.crate(self, Vector3(-14.5, 0.0, 6.5), 10.0, "military")
	MegablockKit.barrel(self, Vector3(14.8, 0.0, 6.2), 0.0)
	MegablockKit.litter(self, Vector3(0.0, 0.0, 8.0), 4.0, 24, 4201)
	MegablockKit.litter(self, Vector3(0.0, COURT_Y, -10.0), 7.0, 40, 4202)


func _build_roof() -> void:
	var batch := MeshBatch.new()
	var z := BACK + 2.0
	while z < FRONT - 1.0:
		BrutalistKit.girder(batch, Vector3(-HALF, CEILING - 0.3, z), Vector3(HALF, CEILING - 0.3, z), 0.55, false)
		z += 4.0
	batch.build(self, "Roof")


func _build_lights() -> void:
	# Over each pit, a hard lamp; a couple over the bleachers and gallery.
	for pit: Array in PITS:
		var lamp := Vector3(pit[0], CEILING - 1.2, pit[1])
		GrimeKit.cage_lamp(self, lamp + Vector3(0.0, 0.3, 0.0), Color(1.0, 0.78, 0.5))
		var light := SpotLight3D.new()
		light.position = lamp
		light.rotation.x = -PI / 2.0
		light.light_color = Color(1.0, 0.8, 0.55)
		light.light_energy = 6.0
		light.spot_range = 12.0
		light.spot_angle = 38.0
		light.shadow_enabled = false
		add_child(light)
	var spots: Array = [
		[Vector3(0.0, 3.4, 8.0), Color(1.0, 0.7, 0.45), 1.6, 12.0, PracticalLight.Kind.STEADY],
		[Vector3(-12.0, 3.0, -9.0), Color(0.85, 0.95, 0.85), 1.4, 11.0, PracticalLight.Kind.FLUORESCENT],
		[Vector3(12.0, 3.0, -9.0), Color(0.85, 0.95, 0.85), 1.2, 11.0, PracticalLight.Kind.FLUORESCENT],
		[Vector3(0.0, 1.5, -20.5), Color(1.0, 0.25, 0.12), 2.6, 9.0, PracticalLight.Kind.STEADY],
		[Vector3(0.0, CEILING - 1.0, -10.0), Color(0.95, 0.85, 0.7), 1.4, 20.0, PracticalLight.Kind.STEADY],
	]
	for spot: Array in spots:
		var light := OmniLight3D.new()
		light.position = spot[0]
		light.light_color = spot[1]
		light.light_energy = spot[2]
		light.omni_range = spot[3]
		add_child(PracticalLight.make(light, spot[4]))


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
	brask = _person({
		"id": "kings_crown_brask", "name": "Brask", "role": "Crown of the Kings", "dialogue": "kings_crown",
		"idle": "Idle_Tough",
		"face": {"seed": 5301, "race": "caucasian", "age": 0.55, "skin": "face_tattoos"},
		"look": {
			"outfit": ["rehmanpolanski_viking_tunic", "rehmanpolanski_viking_pants", "rehmanpolanski_viking_boots"],
			"hair": Color(0.2, 0.18, 0.16), "bald": true, "height": 1.16, "build": 1.42,
			"gear": [["pauldron", BrutalistKit.KINGS_RED], ["headband", BrutalistKit.KRONOS_AMBER]],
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
		_pairs.append([a, b])
		_pair_timers.append(_rng.randf_range(0.5, 1.5))
		# The crowd round the rim.
		for k in 3:
			var angle := -PI / 2.0 + (k - 1) * 0.55 + (PI if i == 1 else 0.0)
			var r: float = pit[2] / 2.0 + 1.3
			var at := Vector3(cx + sin(angle) * r * 0.3, COURT_Y, cz + cos(angle) * r) if i == 0 else Vector3(cx + cos(angle) * r * 0.3, COURT_Y, cz - absf(cos(angle)) * r)
			_crowd.append(_spectator("kings_fan_%d_%d" % [i, k], 5500 + i * 20 + k, at, Vector3(cx, COURT_Y - 0.5, cz)))
	for npc: Npc in _crowd + _pairs[0] + _pairs[1]:
		watchers.append([npc, npc.position, npc.global_position - npc.model.global_basis.z * 2.0 + Vector3.UP * 1.5])
	# A lifter on the gallery and a couple more on the bleachers.
	_crowd.append(_spectator("kings_fan_bench", 5601, Vector3(6.4, 0.0, 7.0), Vector3(6.0, 1.0, 8.0)))
	_crowd.append(_spectator("kings_fan_stand_l", 5602, Vector3(-11.3, COURT_Y + 0.9, -6.5), Vector3(-3.6, COURT_Y, -6.0)))
	_crowd.append(_spectator("kings_fan_stand_r", 5603, Vector3(11.3, COURT_Y + 0.9, -5.0), Vector3(3.6, COURT_Y, -6.0)))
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


func _fighter(id: String, face_seed: int, pos: Vector3, face: Vector3) -> Npc:
	var npc := _person({
		"id": id, "name": "Rep", "role": "Kings Rep", "dialogue": "",
		"idle": "Idle_Tough",
		"face": {"seed": face_seed, "age": _rng.randf_range(0.25, 0.45)},
		"look": {
			"outfit": ["toigo_basic_tucked_t-shirt", "rehmanpolanski_viking_pants", "learning_mma_fighting_gloves"],
			"top": [Color(0.55, 0.12, 0.1), Color(0.3, 0.3, 0.3)][face_seed % 2], "bald": face_seed % 3 == 0,
			"height": _rng.randf_range(1.02, 1.1), "build": _rng.randf_range(1.15, 1.3),
		},
		"voice": {"pitch": _rng.randf_range(85.0, 110.0), "vowels": "aoe", "rasp": 0.4, "rate": 1.0},
	}, pos, face)
	npc.model.add_clip_library(Occupant.COMBAT_CLIPS, "combat")
	npc.model.add_action("punch_jab", ["punch_jab", "jab"])
	npc.model.add_action("punch_cross", ["punch_cross", "cross", "punch"])
	return npc


func _spectator(id: String, face_seed: int, pos: Vector3, face: Vector3) -> Npc:
	var idles: Array[String] = ["Idle_Tough", "Idle_Arms_Crossed", "Idle_Hands_On_Hips", "Idle_Smoke"]
	return _person({
		"id": id, "name": "King", "role": "Kronos King", "dialogue": "",
		"idle": idles[face_seed % idles.size()],
		"face": {"seed": face_seed, "age": _rng.randf_range(0.25, 0.6)},
		"look": {
			"outfit": ["rehmanpolanski_viking_tunic", "rehmanpolanski_viking_pants", "rehmanpolanski_viking_boots"] if face_seed % 2 == 0 else ["toigo_basic_tucked_t-shirt", "cortu_cargo_pants", "toigo_ankle_boots_male"],
			"top": Color(0.55, 0.12, 0.1), "bald": face_seed % 3 == 0,
			"height": _rng.randf_range(1.02, 1.12), "build": _rng.randf_range(1.12, 1.32),
			"gear": [["pauldron", BrutalistKit.KINGS_RED]] if face_seed % 2 == 0 else [["headband", BrutalistKit.KINGS_RED]],
		},
		"voice": {"pitch": _rng.randf_range(80.0, 115.0), "vowels": "aoe", "rasp": 0.45, "rate": 1.05},
	}, pos, face)


## Adds an Npc standing at `pos` looking toward `face` (both local).
func _person(spec: Dictionary, pos: Vector3, face: Vector3) -> Npc:
	var npc := Npc.new()
	npc.name = String(spec["id"]).to_pascal_case()
	npc.npc_id = spec["id"]
	npc.display_name = spec["name"]
	npc.role = spec["role"]
	npc.faction = "kronos_kings"
	npc.dialogue_id = spec.get("dialogue", "")
	npc.idle = spec.get("idle", "")
	npc.voice = spec.get("voice", {})
	var look: Dictionary = spec["look"]
	look["face"] = NpcCast.face_for(spec.get("face", {}))
	npc.look = look
	npc.anchored = true
	npc.position = pos
	add_child(npc)
	var to_face := face - pos
	npc.model.rotation.y = atan2(-to_face.x, -to_face.z)
	npc.face(to_global(face))
	return npc


## The sparring: one of each pair throws a jab or a cross every second or
## so; now and then the other one takes it.
func _spar(delta: float) -> void:
	for i in _pairs.size():
		_pair_timers[i] -= delta
		if _pair_timers[i] > 0.0:
			continue
		_pair_timers[i] = _rng.randf_range(0.8, 1.7)
		var pair: Array = _pairs[i]
		var hitter: Npc = pair[_rng.randi() % 2]
		var other: Npc = pair[0] if hitter == pair[1] else pair[1]
		hitter.play_action("punch_jab" if _rng.randf() < 0.6 else "punch_cross")
		if _rng.randf() < 0.35:
			get_tree().create_timer(0.25).timeout.connect(func() -> void:
				if is_instance_valid(other):
					other.play_action("hit"))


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


## A floor cell: its top at `top`, `thick` deep, with the court's boards on
## top (or plain concrete off the court).
func _floor_cells(batch: MeshBatch, material: Material, cell: Rect2, top: float, thick: float, boards: bool) -> void:
	var center := cell.get_center()
	batch.box(_concrete, Vector3(cell.size.x, thick, cell.size.y), _at(Vector3(center.x, top - thick / 2.0 - 0.02, center.y)))
	batch.box(material if boards else _floor, Vector3(cell.size.x, 0.04, cell.size.y), _at(Vector3(center.x, top - 0.02, center.y)), false)


## A painted line from `a` to `b`, skipping the bits over pits.
func _paint_line(batch: MeshBatch, paint: Material, a: Vector3, b: Vector3, holes: Array[Rect2]) -> void:
	var steps := maxi(int(a.distance_to(b) / 0.5), 1)
	for i in steps:
		var p0 := a.lerp(b, float(i) / steps)
		var p1 := a.lerp(b, float(i + 1) / steps)
		var mid := (p0 + p1) / 2.0
		if _over_hole(mid, holes):
			continue
		var along := (p1 - p0)
		var size := Vector3(absf(along.x) + 0.06, 0.004, absf(along.z) + 0.06)
		batch.box(paint, size, _at(mid), false)


## A painted arc round `center`, `radius` out, from `start` for `sweep`.
func _paint_arc(batch: MeshBatch, paint: Material, center: Vector3, radius: float, start: float, sweep: float, holes: Array[Rect2]) -> void:
	var steps := int(radius * absf(sweep) / 0.3) + 1
	for i in steps:
		var a := start + sweep * (i + 0.5) / steps
		var p := center + Vector3(cos(a), 0.0, sin(a)) * radius
		if _over_hole(p, holes):
			continue
		var length := radius * absf(sweep) / steps + 0.02
		batch.box(paint, Vector3(0.06, 0.004, length), Transform3D(Basis(Vector3.UP, -a), p), false)


static func _over_hole(p: Vector3, holes: Array[Rect2]) -> bool:
	for hole in holes:
		if hole.grow(0.05).has_point(Vector2(p.x, p.z)):
			return true
	return false
