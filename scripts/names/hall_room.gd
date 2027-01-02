class_name HallRoom
extends Node3D
## Inside the Hall of Names: two storeys of drawers either side, a projector
## in the middle of the floor (HallGhost), Ren Sogabe's bench, the fortune
## machine, Brannick's crew's board and the shard, wired in under the loft where the
## Sogabes live (HallLoft). Same space as the hall itself (HallOfNames), which
## runs it.

const LEFT := HallOfNames.SIDE_WALL - HallOfNames.WIDTH / 2.0
const RIGHT := HallOfNames.WIDTH / 2.0
const TOP := 9.2
## The loft's floor, and where its front edge is.
const LOFT_Y := 3.1
const LOFT_Z := 5.4
## The stair up to it, along the wall.
const STAIR_FOOT := 1.75
const STAIR_X := LEFT + 0.53
const STAIR_WIDTH := 0.9
const DESK := Vector3(2.5, 0.0, 2.4)
const DESK_HEIGHT := 0.96
const MACHINE := Vector3(RIGHT - 0.38, 0.0, 0.95)
const PROJECTOR := Vector3(0.2, 0.0, 4.2)
const BOX := Vector3(0.2, 0.0, 2.95)
const SHRINE := Vector3(0.2, 0.0, 7.75)
const CREW_BOARD := Vector3(RIGHT, 1.86, 4.36)
const CREW_COLUMNS := 8
const CREW_ROWS := 5
const CREW_SCALE := 0.68
## Where on the board the four who've been in to look at their own are.
const VISITED: Array[int] = [10, 21, 27, 33]
## Emric Sallow's drawer.
const SALLOW_AT := Vector3(RIGHT - 0.04, 1.72, 3.28)
## The ones who owe, under the loft: a drawer each for NamesLines.UNPAID.
const RACK := Vector3(LEFT, 1.5, 6.75)
const RACK_COLUMNS := 4
const RACK_SCALE := 1.2
const TIES := Vector3(RIGHT - 0.1, 1.9, 0.95)

const FACING_LEFT := Basis(Vector3.UP, -PI / 2.0)
const FACING_RIGHT := Basis(Vector3.UP, PI / 2.0)
const FACING_FRONT := Basis(Vector3.UP, PI)

var ghost: HallGhost
var rack: MultiMeshInstance3D
## The cell of the sheet Emric Sallow's drawer is showing.
var sallow_cell := HallFaces.VACANT

var _rng := RandomNumberGenerator.new()
var _steel: Material
var _rust: Material
var _iron: Material
var _cable: Material
var _sallow: MultiMeshInstance3D
var _threads: MeshInstance3D
var _tied: MultiMeshInstance3D
var _paper_places: Array[Transform3D] = []


func _ready() -> void:
	_rng.seed = 4141
	_steel = FukuGrime.dirty(Color(0.15, 0.145, 0.14), 0.6)
	_rust = FukuGrime.dirty(Color(0.19, 0.09, 0.05), 0.85)
	_iron = FukuGrime.dirty(Color(0.07, 0.068, 0.066), 0.6)
	_cable = NewsKit.cable()
	# In parts, since the web renderer only lights each mesh with the nearest
	# few lamps.
	for part: Array in [["Shell", _build_shell], ["Frames", _build_frames], ["Stair", _build_stair], ["Desk", _build_desk], ["Machine", _build_machine], ["Box", _build_box], ["CrewBoard", _build_crew_board], ["Rack", _build_rack], ["Shrine", _build_shrine], ["Cables", _build_cables]]:
		var batch := MeshBatch.new()
		(part[1] as Callable).call(batch)
		batch.build(self, part[0])
	_fill_walls()
	_hang_old_tags()
	_build_changing()
	_letter()
	ghost = HallGhost.new()
	ghost.name = "Ghost"
	ghost.position = PROJECTOR
	ghost.rotation.y = PI
	add_child(ghost)
	var loft := HallLoft.new()
	loft.name = "Loft"
	add_child(loft)
	HallGrime.dress_room(self)
	_build_lights()


# --- What changes ---------------------------------------------------------------

## The drawers of the ones who owe, as HallLedger has them.
func show_rack() -> void:
	for i in NamesLines.UNPAID.size():
		var cell := int(NamesLines.UNPAID[i][0])
		match HallLedger.of(i):
			HallLedger.KEPT:
				HallKit.light_drawer(rack, i, cell, HallKit.KEPT)
			HallLedger.TAKEN:
				HallKit.light_drawer(rack, i, HallFaces.VACANT, HallKit.GONE, 0.0)
			HallLedger.WIPED:
				HallKit.light_drawer(rack, i, HallFaces.VACANT, HallKit.GONE, 0.7)
			_:
				var hours := HallLedger.hours_for(i)
				if hours <= HallLedger.WIPE_EVERY:
					HallKit.light_drawer(rack, i, cell, HallKit.LATE, 1.0, 0.7)
				else:
					HallKit.light_drawer(rack, i, cell, HallKit.OWING, 0.85, clampf(0.4 - hours / 1200.0, 0.04, 0.4))


## Emric Sallow's drawer: "" for dark, "out" with him on it, "wall" with it
## lit and nothing on it that Dagbore could read.
func show_sallow(how: String) -> void:
	match how:
		"out":
			sallow_cell = HallFaces.SALLOW
			HallKit.light_drawer(_sallow, 0, sallow_cell, HallKit.KEPT, 1.0, 0.03)
		"wall":
			sallow_cell = HallFaces.SCRAMBLED
			HallKit.light_drawer(_sallow, 0, sallow_cell, HallKit.OWING, 0.9, 0.5)
		_:
			sallow_cell = HallFaces.VACANT
			HallKit.light_drawer(_sallow, 0, sallow_cell, HallKit.GONE, 0.0)


## Red thread on the pulls of the ones who've been in to look at them.
func show_threads(shown: bool) -> void:
	_threads.visible = shown


## Your fortune, tied up with everyone else's.
func show_tied(shown: bool) -> void:
	_tied.visible = shown


# --- The room -----------------------------------------------------------------------

func _build_shell(batch: MeshBatch) -> void:
	var front := HallOfNames.FRONT_WALL
	var deep := HallOfNames.DEPTH
	var wide := HallOfNames.WIDTH
	var height := Megablock.CEILING
	var concrete := MegablockKit.old_concrete()
	batch.box_at(concrete, Vector3(HallOfNames.SIDE_WALL, height, deep - front), Vector3(LEFT - HallOfNames.SIDE_WALL / 2.0, height / 2.0, (deep + front) / 2.0))
	batch.box_at(concrete, Vector3(wide, height, HallOfNames.BACK_WALL), Vector3(0.0, height / 2.0, deep + HallOfNames.BACK_WALL / 2.0))
	batch.box_at(concrete, Vector3(0.04, height, deep - front), Vector3(RIGHT - 0.02, height / 2.0, (deep + front) / 2.0), false)
	batch.box_at(concrete, Vector3(wide, 0.3, deep), Vector3(0.0, TOP + 0.15, deep / 2.0), false)
	# Steel plate, a panel at a time, a few lifted where the cables go under.
	for i in 6:
		for k in 6:
			var size := Vector2((RIGHT - LEFT) / 6.0, (deep - front) / 6.0)
			var at := Vector3(LEFT + (i + 0.5) * size.x, 0.008 + _rng.randf() * 0.006, front + (k + 0.5) * size.y)
			var tilt := Basis(Vector3.BACK, _rng.randf_range(-0.006, 0.006))
			batch.box(_steel if _rng.randf() < 0.75 else _rust, Vector3(size.x - 0.012, 0.02, size.y - 0.012), Transform3D(tilt, at), false)
	batch.box_at(MegablockKit.floor_grate(), Vector3(1.3, 0.012, 2.3), Vector3(0.2, 0.03, 1.55), false)
	for x: float in [-0.5, 0.9]:
		batch.box_at(MegablockKit.hazard_stripes(), Vector3(0.09, 0.008, 2.3), Vector3(x, 0.032, 1.55), false)
	for z: float in [1.2, 3.4, LOFT_Z]:
		batch.box_at(_rust, Vector3(wide - 0.3, 0.32, 0.2), Vector3(0.15, TOP - 0.16, z), false)


## Uprights and rails the drawers run in.
func _build_frames(batch: MeshBatch) -> void:
	for bay: Array in _bays():
		var turn: Basis = bay[0]
		var corner: Vector3 = bay[1]
		var columns: int = bay[2]
		var rows: int = bay[3]
		var across := turn * Vector3.RIGHT
		var out := turn * Vector3.BACK
		var tall := rows * PITCH.y
		var wide := columns * PITCH.x
		batch.box(_iron, Vector3(wide, tall, 0.02), Transform3D(turn, corner + across * wide / 2.0 + Vector3.UP * tall / 2.0 + out * 0.01), false)
		for i in range(0, columns + 1, 3):
			batch.box(_rust, Vector3(0.035, tall + 0.1, 0.09), Transform3D(turn, corner + across * minf(i, columns) * PITCH.x + Vector3.UP * tall / 2.0 + out * 0.05), false)
		for i in range(0, rows + 1, 4):
			batch.box(_rust, Vector3(wide, 0.035, 0.1), Transform3D(turn, corner + across * wide / 2.0 + Vector3.UP * i * PITCH.y + out * 0.05), false)


const PITCH := Vector2(0.312, 0.412)


## Every bit of wall with drawers on: [which way it faces, the corner it starts
## from (at the bottom, on its own left), columns, rows].
func _bays() -> Array:
	return [
		# Over the way up, and beside it.
		[FACING_RIGHT, Vector3(LEFT, 0.5, 5.3), 12, 20],
		[FACING_RIGHT, Vector3(LEFT, 0.5, 1.5), 3, 20],
		[FACING_RIGHT, Vector3(LEFT, 5.45, 8.45), 10, 8],
		# Behind the bench, over the machine and over the crew's board.
		[FACING_LEFT, Vector3(RIGHT - 0.04, 0.5, 1.52), 5, 20],
		[FACING_LEFT, Vector3(RIGHT - 0.04, 2.98, 0.5), 3, 14],
		[FACING_LEFT, Vector3(RIGHT - 0.04, 3.4, 3.1), 7, 13],
		[FACING_LEFT, Vector3(RIGHT - 0.04, 5.45, 5.4), 9, 8],
		# Either side of the shard, and of the ring up on the back wall.
		[FACING_FRONT, Vector3(3.45, 0.5, HallOfNames.DEPTH), 5, 5],
		[FACING_FRONT, Vector3(-1.5, 0.5, HallOfNames.DEPTH), 5, 5],
		[FACING_FRONT, Vector3(3.9, 5.45, HallOfNames.DEPTH), 6, 8],
		[FACING_FRONT, Vector3(-1.75, 5.45, HallOfNames.DEPTH), 6, 8],
	]


func _fill_walls() -> void:
	for bay: Array in _bays():
		var turn: Basis = bay[0]
		var places: Array[Transform3D] = []
		for row: int in bay[3]:
			for column: int in bay[2]:
				var out := 0.045
				if _rng.randf() < 0.012:
					out = _rng.randf_range(0.1, 0.24)  # Left open.
				places.append(Transform3D(turn, bay[1] + turn * Vector3((column + 0.5) * PITCH.x, (row + 0.5) * PITCH.y, out)))
		HallKit.light_wall(HallKit.drawers(self, "Drawers", places, 0.85), _rng)


## Steel treads on two strings, and a rail on the open side.
func _build_stair(batch: MeshBatch) -> void:
	var foot := Vector3(STAIR_X, 0.0, STAIR_FOOT)
	var head := Vector3(STAIR_X, LOFT_Y, LOFT_Z)
	var run := head - foot
	var pitch := Basis(Vector3.RIGHT, -atan2(run.y, run.z))
	batch.add_solid(Vector3(STAIR_WIDTH, 0.2, run.length() + 0.1), Transform3D(pitch, (foot + head) / 2.0 - pitch.y * 0.1))
	for side: float in [-1.0, 1.0]:
		batch.box(_rust, Vector3(0.04, 0.2, run.length()), Transform3D(pitch, (foot + head) / 2.0 + Vector3(side * STAIR_WIDTH / 2.0, -0.06, 0.0)), false)
	for i in 14:
		var at := foot.lerp(head, (i + 0.7) / 14.0)
		batch.box_at(MegablockKit.floor_grate(), Vector3(STAIR_WIDTH - 0.04, 0.03, 0.27), at - Vector3(0.0, 0.02, 0.0), false)
		batch.box_at(MegablockKit.hazard_stripes() if i in [0, 13] else _iron, Vector3(STAIR_WIDTH - 0.04, 0.035, 0.03), at + Vector3(0.0, -0.018, -0.135), false)
	var open := STAIR_WIDTH / 2.0 + 0.02
	var up := Vector3(open, 0.95, 0.0)
	batch.rod(_steel, 0.022, foot + up, head + up, true)
	batch.rod(_steel, 0.014, foot + up * Vector3(1.0, 0.5, 1.0), head + up * Vector3(1.0, 0.5, 1.0))
	for i in 5:
		var at := foot.lerp(head, i / 4.0) + Vector3(open, 0.0, 0.0)
		batch.rod(_steel, 0.018, at - Vector3(0.0, 0.1, 0.0), at + Vector3(0.0, 0.95, 0.0))
	batch.add_solid(Vector3(0.05, 0.95, run.length()), Transform3D(pitch, (foot + head) / 2.0 + Vector3(open, 0.5, 0.0)))


# --- Ren's bench ------------------------------------------------------------------------

func _build_desk(batch: MeshBatch) -> void:
	var top := DESK + Vector3(0.0, DESK_HEIGHT, 0.0)
	batch.bevel_box(_steel, Vector3(0.78, 0.05, 1.7), Transform3D(Basis.IDENTITY, top - Vector3(0.0, 0.025, 0.0)), 0.012)
	batch.bevel_box(_iron, Vector3(0.6, DESK_HEIGHT - 0.05, 1.56), Transform3D(Basis.IDENTITY, DESK + Vector3(0.0, (DESK_HEIGHT - 0.05) / 2.0, 0.0)), 0.012)
	for i in 3:
		batch.box(_rust, Vector3(0.02, 0.76, 0.46), Transform3D(Basis(Vector3.RIGHT, 0.008 * (i - 1)), DESK + Vector3(-0.305, 0.47, -0.5 + i * 0.5)), false)
	# A drawer with its back off and its core out, on a rubber mat.
	batch.box(MegablockKit.flat(Color(0.03, 0.05, 0.045), 0.95), Vector3(0.46, 0.008, 0.62), Transform3D(Basis.IDENTITY, top + Vector3(0.06, 0.004, 0.0)), false)
	batch.bevel_box(_rust, Vector3(0.3, 0.05, 0.4), Transform3D(Basis(Vector3.UP, 0.12), top + Vector3(0.08, 0.034, 0.06)), 0.008, false)
	batch.box(MegablockKit.flat(Color(0.02, 0.09, 0.05), 0.5), Vector3(0.24, 0.012, 0.3), Transform3D(Basis(Vector3.UP, 0.12), top + Vector3(0.08, 0.062, 0.06)), false)
	for i in 9:
		batch.box(_iron if i % 3 else BoozerKit.brass(), Vector3(0.03, 0.02, 0.045), Transform3D(Basis(Vector3.UP, 0.12), top + Vector3(-0.01 + (i % 3) * 0.075, 0.076, -0.04 + (i / 3) * 0.09)), false)
	core(batch, Transform3D(Basis(Vector3.UP, 0.7), top + Vector3(0.0, 0.05, -0.36)), true)
	for i in 4:
		core(batch, Transform3D(Basis(Vector3.UP, 1.4 + i * 0.1), top + Vector3(0.22, 0.045, 0.42 + i * 0.1)), i == 1)
	NewsKit.hang(batch, top + Vector3(0.0, 0.07, -0.3), top + Vector3(0.06, 0.08, 0.02), 0.02, 0.005, MegablockKit.flat(Color(0.35, 0.03, 0.02), 0.6))
	# What Ren still does by hand: the name, on a strip, with a brush.
	batch.box(FukuGrime.dirty(HallKit.BONE), Vector3(0.09, 0.006, 0.3), Transform3D(Basis(Vector3.UP, -0.2), top + Vector3(-0.27, 0.004, -0.1)), false)
	batch.cylinder(MegablockKit.flat(Color(0.12, 0.16, 0.2), 0.3), 0.04, 0.1, Transform3D(Basis.IDENTITY, top + Vector3(-0.28, 0.05, -0.62)))
	for i in 4:
		var tip := Vector3(_rng.randf_range(-0.06, 0.06), 0.27, _rng.randf_range(-0.06, 0.06))
		var foot := top + Vector3(-0.28, 0.04, -0.62)
		batch.rod(FurnitureKit.paint(Color(0.3, 0.2, 0.1)), 0.005, foot, foot + tip)
		batch.rod(MegablockKit.flat(Color(0.03, 0.025, 0.02), 0.9), 0.008, foot + tip, foot + tip * 1.12)
	# Two screens on arms, turned to whoever's behind the bench.
	for spot: Array in [[-0.62, 0.36, -0.35], [0.66, 0.42, 0.4]]:
		var at := top + Vector3(-0.2, spot[1], spot[0])
		var turn := Basis(Vector3.UP, PI / 2.0 + spot[2])
		batch.rod(_iron, 0.016, at + Vector3(0.0, -0.05, 0.0), Vector3(at.x, top.y, at.z))
		batch.bevel_box(NewsKit.casing(), Vector3(0.46, 0.32, 0.06), Transform3D(turn, at), 0.015, false)
		batch.quad(FurnitureKit.screen(HallKit.GHOST if spot[0] < 0.0 else HallKit.OWING, 1.0), Vector2(0.41, 0.27), Transform3D(turn, at + turn * Vector3(0.0, 0.0, 0.032)))
	# The lamp, on a spring arm.
	var elbow := top + Vector3(0.28, 0.62, -0.5)
	var bulb := top + Vector3(0.06, 0.58, -0.08)
	batch.rod(_iron, 0.012, top + Vector3(0.3, 0.0, -0.7), elbow, true)
	batch.rod(_iron, 0.012, elbow, bulb, true)
	batch.lathe(FurnitureKit.paint(Color(0.25, 0.05, 0.03)), PackedVector2Array([Vector2(0.03, 0.06), Vector2(0.1, -0.05), Vector2(0.09, -0.05), Vector2(0.02, 0.05)]), Transform3D(Basis.IDENTITY, bulb), 14)
	batch.cylinder(MegablockKit.glow(Color(1.0, 0.76, 0.42), 4.0), 0.035, 0.03, Transform3D(Basis.IDENTITY, bulb - Vector3(0.0, 0.03, 0.0)), true, false, 10)
	# Emric's drawer, by itself between two uprights.
	batch.box(_iron, Vector3(0.05, 3.3, 0.34), Transform3D(Basis.IDENTITY, Vector3(RIGHT - 0.03, 1.7, SALLOW_AT.z)), false)


## The part of a drawer that has somebody in it: a glass slug in a brass clip.
static func core(batch: MeshBatch, xform: Transform3D, lit: bool) -> void:
	batch.bevel_box(BoozerKit.brass(), Vector3(0.07, 0.03, 0.17), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.02, 0.0)), 0.006, false)
	var lie := Basis(Vector3.RIGHT, PI / 2.0)
	batch.cylinder(MegablockKit.glow(HallKit.GHOST, 1.3) if lit else MegablockKit.flat(Color(0.05, 0.08, 0.08), 0.15), 0.026, 0.12, xform * Transform3D(lie, Vector3(0.0, 0.012, 0.0)), true, false, 10)
	for z: float in [-0.065, 0.065]:
		batch.cylinder(BoozerKit.brass(), 0.031, 0.022, xform * Transform3D(lie, Vector3(0.0, 0.012, z)), true, false, 10)


# --- The fortune machine ------------------------------------------------------------------

## An old drinks machine in a shrine's clothes: a tiled lid, a cracked screen, a
## drum of sticks behind glass, and a slot that's still sticking its tongue out.
func _build_machine(batch: MeshBatch) -> void:
	var red := FukuGrime.dirty(Color(0.3, 0.035, 0.025), 0.55)
	var frame := Transform3D(FACING_LEFT, MACHINE)  # Its front's +Z.
	var put := func(material: Material, size: Vector3, at: Vector3, bevel := 0.012) -> void:
		batch.bevel_box(material, size, frame * Transform3D(Basis.IDENTITY, at), bevel, false)
	batch.add_solid(Vector3(0.9, 2.3, 0.7), frame * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.15, 0.0)))
	put.call(red, Vector3(0.88, 2.02, 0.62), Vector3(0.0, 1.05, -0.02), 0.03)
	put.call(_iron, Vector3(0.92, 0.1, 0.66), Vector3(0.0, 0.05, -0.02))
	# The screen, up at face height, with a hood.
	put.call(NewsKit.casing(), Vector3(0.66, 0.6, 0.08), Vector3(0.0, 1.56, 0.3))
	batch.quad(FurnitureKit.screen(HallKit.NEON, 0.9), Vector2(0.56, 0.5), frame * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.56, 0.342)))
	put.call(_rust, Vector3(0.74, 0.03, 0.2), Vector3(0.0, 1.89, 0.36))
	# Cracks across it, from one good kick.
	var from := Vector3(0.13, 1.42, 0.345)
	for i in 7:
		var way := Vector2.from_angle(0.4 + i * 0.93) * _rng.randf_range(0.12, 0.34)
		var to := Vector3(clampf(from.x + way.x, -0.27, 0.27), clampf(from.y + way.y, 1.32, 1.8), 0.345)
		batch.rod(MegablockKit.flat(Color(0.01, 0.01, 0.01)), 0.0022, frame * from, frame * to)
	# The drum of sticks behind its window.
	put.call(_iron, Vector3(0.4, 0.36, 0.06), Vector3(-0.17, 0.98, 0.29))
	batch.cylinder(MegablockKit.flat(Color(0.35, 0.2, 0.08), 0.7), 0.13, 0.3, frame * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(-0.17, 0.98, 0.26)), true, false, 8)
	for i in 6:
		batch.rod(MegablockKit.flat(Color(0.5, 0.38, 0.22), 0.8), 0.006, frame * Vector3(-0.31 + i * 0.055, 0.9, 0.385), frame * Vector3(-0.3 + i * 0.052, 1.08, 0.39))
	batch.quad(FurnitureKit.glass(), Vector2(0.34, 0.3), frame * Transform3D(Basis.IDENTITY, Vector3(-0.17, 0.98, 0.4)))
	# Coin slot, buttons, and a dent where people hit it.
	put.call(_steel, Vector3(0.2, 0.34, 0.04), Vector3(0.24, 0.98, 0.3))
	batch.box(MegablockKit.flat(Color(0.01, 0.01, 0.01)), Vector3(0.012, 0.07, 0.01), frame * Transform3D(Basis.IDENTITY, Vector3(0.24, 1.08, 0.322)), false)
	for i in 3:
		batch.cylinder(MegablockKit.glow([HallKit.NEON, HallKit.OWING, HallKit.GHOST][i], 1.6 if i != 1 else 0.05), 0.022, 0.02, frame * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.18 + i * 0.06, 0.92, 0.33)), true, false, 10)
	# The mouth, and what's come out of it that nobody took.
	put.call(_iron, Vector3(0.5, 0.12, 0.08), Vector3(0.0, 0.64, 0.29))
	var paper := MegablockKit.flat(Color(0.5, 0.51, 0.46), 0.9)
	var last := Vector3(0.0, 0.64, 0.33)
	for i in 9:
		var t := (i + 1) / 9.0
		var next := Vector3(0.03 * sin(t * 5.0), 0.64 - 0.6 * t * t, 0.33 + 0.13 * sin(t * 2.2) + 0.12 * t * t)
		var mid := (last + next) / 2.0
		var way := next - last
		batch.quad(paper, Vector2(0.11, way.length() + 0.004), frame * Transform3D(Basis(Vector3.RIGHT, atan2(-way.z, -way.y)), mid), Color.WHITE, true)
		last = next
	for i in 7:
		batch.quad(paper, Vector2(0.11, 0.22), frame * Transform3D(Basis(Vector3.UP, i * 1.7) * Basis(Vector3.RIGHT, -PI / 2.0 + 0.12 * sin(i * 2.0)), Vector3(_rng.randf_range(-0.3, 0.3), 0.045 + i * 0.004, _rng.randf_range(0.42, 0.7))), Color.WHITE, true)
	NewsShop.tiled_roof(batch, frame * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.42, 0.1)), 1.16, 0.32, 0.42)
	put.call(red, Vector3(1.0, 0.16, 0.5), Vector3(0.0, 2.14, 0.0))
	# Where the bad ones are tied: every cable the machine's fed by.
	for k in 5:
		var y := 2.9 - k * 0.12
		var a := Vector3(RIGHT - 0.12 - k * 0.05, y, 0.44)
		var b := Vector3(RIGHT - 0.12 - k * 0.05, y - 0.1, 1.5)
		NewsKit.hang(batch, a, b, 0.05, 0.011)
		for i in 13:
			if _rng.randf() < 0.9:
				var t := (i + 0.7) / 13.6
				_paper_places.append(_knot(a.lerp(b, t) + Vector3(-0.012, -0.2 * t * (1.0 - t), 0.0)))


func _knot(at: Vector3) -> Transform3D:
	return Transform3D(FACING_LEFT * Basis(Vector3.UP, _rng.randf_range(-0.5, 0.5)) * Basis(Vector3.BACK, _rng.randf_range(-0.35, 0.35)) * Basis.from_scale(Vector3(0.36, _rng.randf_range(0.3, 0.5), 0.36)), at)


# --- The offering box ---------------------------------------------------------------------

## The old pine box, with a card reader and a lot of tape on it, and a pan of
## electric joss sticks where the ash used to be.
func _build_box(batch: MeshBatch) -> void:
	var size := Vector3(1.05, 0.62, 0.46)
	var wood := BoozerKit.wood(Color(0.3, 0.2, 0.15), 0.8)
	batch.add_solid(size + Vector3(0.0, 0.2, 0.0), Transform3D(Basis.IDENTITY, BOX + Vector3(0.0, size.y / 2.0, 0.0)))
	batch.bevel_box(wood, Vector3(size.x, size.y - 0.1, size.z), Transform3D(Basis.IDENTITY, BOX + Vector3(0.0, (size.y - 0.1) / 2.0 + 0.04, 0.0)), 0.015, false)
	batch.box_at(MegablockKit.flat(Color(0.01, 0.01, 0.01)), Vector3(size.x - 0.1, 0.01, size.z - 0.1), BOX + Vector3(0.0, size.y - 0.055, 0.0), false)
	for i in 6:
		batch.box(wood, Vector3(0.045, 0.045, size.z - 0.04), Transform3D(Basis(Vector3.BACK, PI / 4.0), BOX + Vector3(-0.46 + i * 0.1, size.y - 0.03, 0.0)), false)
	for side: float in [-1.0, 1.0]:
		batch.bevel_box(_rust, Vector3(0.08, size.y + 0.03, size.z + 0.05), Transform3D(Basis.IDENTITY, BOX + Vector3(side * size.x / 2.0, size.y / 2.0, 0.0)), 0.012, false)
		batch.bevel_box(wood, Vector3(size.x + 0.08, 0.07, 0.05), Transform3D(Basis.IDENTITY, BOX + Vector3(0.0, size.y, side * size.z / 2.0)), 0.012, false)
	batch.bevel_box(NewsKit.casing(), Vector3(0.3, 0.26, 0.1), Transform3D(Basis(Vector3.RIGHT, 0.4), BOX + Vector3(-0.3, 0.42, -0.26)), 0.015, false)
	batch.quad(FurnitureKit.screen(HallKit.OWING, 1.1), Vector2(0.22, 0.12), Transform3D(FACING_FRONT * Basis(Vector3.RIGHT, -0.4), BOX + Vector3(-0.3, 0.46, -0.327)))
	NewsKit.hang(batch, BOX + Vector3(-0.3, 0.3, -0.2), PROJECTOR + Vector3(-0.5, 0.05, -0.5), 0.0, 0.016)
	var pan := BOX + Vector3(0.26, size.y + 0.02, 0.0)
	batch.lathe(MegablockKit.flat(Color(0.12, 0.085, 0.045), 0.4, 0.6), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.1, 0.0), Vector2(0.17, 0.1), Vector2(0.15, 0.1), Vector2(0.0, 0.07)]), Transform3D(Basis.IDENTITY, pan), 18)
	for i in 15:
		var spot := Vector2.from_angle(i * 2.4) * sqrt(i / 15.0) * 0.12
		HallKit.joss(batch, pan + Vector3(spot.x, 0.06, spot.y), _rng.randf_range(0.2, 0.3), i % 4 != 1)


# --- Brannick's crew -----------------------------------------------------------------------------

func _build_crew_board(batch: MeshBatch) -> void:
	var hazard := MegablockKit.hazard_stripes()
	batch.bevel_box(_iron, Vector3(0.06, 2.5, 1.9), Transform3D(Basis.IDENTITY, CREW_BOARD + Vector3(-0.05, 0.0, 0.0)), 0.015, false)
	for side: float in [-1.0, 1.0]:
		batch.bevel_box(hazard, Vector3(0.1, 0.07, 1.98), Transform3D(Basis.IDENTITY, CREW_BOARD + Vector3(-0.07, side * 1.25, 0.0)), 0.01, false)
		batch.bevel_box(hazard, Vector3(0.1, 2.56, 0.07), Transform3D(Basis.IDENTITY, CREW_BOARD + Vector3(-0.07, 0.0, side * 0.96)), 0.01, false)
	# What came back up: a few helmets, on a shelf with some lights.
	batch.bevel_box(_rust, Vector3(0.38, 0.04, 1.9), Transform3D(Basis.IDENTITY, Vector3(RIGHT - 0.24, 0.74, CREW_BOARD.z)), 0.01, false)
	for z: float in [-0.8, 0.8]:
		batch.box_at(_rust, Vector3(0.3, 0.72, 0.05), Vector3(RIGHT - 0.2, 0.36, CREW_BOARD.z + z), false)
	batch.add_solid(Vector3(0.4, 0.78, 1.9), Transform3D(Basis.IDENTITY, Vector3(RIGHT - 0.22, 0.39, CREW_BOARD.z)))
	for i in 7:
		HallKit.joss(batch, Vector3(RIGHT - 0.38 + 0.03 * (i % 2), 0.76, CREW_BOARD.z - 0.84 + i * 0.28), 0.14, i != 4)


func _crew_place(i: int) -> Transform3D:
	var at := CREW_BOARD + Vector3(-0.1, 0.72 - (i / CREW_COLUMNS) * 0.31, -0.77 + (i % CREW_COLUMNS) * 0.22)
	return Transform3D(FACING_LEFT * Basis.from_scale(Vector3.ONE * CREW_SCALE), at)


# --- Under the loft ----------------------------------------------------------------------

func _build_rack(batch: MeshBatch) -> void:
	var wide := RACK_COLUMNS * PITCH.x * RACK_SCALE
	batch.bevel_box(_iron, Vector3(0.05, 2.24, wide + 0.12), Transform3D(Basis.IDENTITY, RACK + Vector3(0.025, 0.0, 0.0)), 0.01, false)
	for side: float in [-1.0, 1.0]:
		batch.box_at(_rust, Vector3(0.14, 2.3, 0.05), RACK + Vector3(0.07, 0.0, side * (wide / 2.0 + 0.05)), false)
	batch.bevel_box(_rust, Vector3(0.16, 0.3, wide + 0.15), Transform3D(Basis.IDENTITY, RACK + Vector3(0.08, 1.24, 0.0)), 0.012, false)
	batch.box_at(_rust, Vector3(0.26, 0.05, wide + 0.15), RACK + Vector3(0.13, -1.1, 0.0), false)
	# Shelves of dead ones across from it, waiting to be used again.
	for y: float in [0.5, 1.1, 1.7, 2.3]:
		batch.box_at(_rust, Vector3(0.42, 0.03, 2.3), Vector3(RIGHT - 0.25, y, 6.85), false)
		for i in 16:
			if _rng.randf() < 0.75:
				core(batch, Transform3D(Basis(Vector3.UP, PI / 2.0 + _rng.randf_range(-0.2, 0.2)), Vector3(RIGHT - 0.25 + _rng.randf_range(-0.06, 0.06), y + 0.05, 5.8 + i * 0.14)), _rng.randf() < 0.05)
	for z: float in [5.72, 7.98]:
		for x: float in [RIGHT - 0.44, RIGHT - 0.07]:
			batch.box_at(_iron, Vector3(0.04, 2.5, 0.04), Vector3(x, 1.25, z), false)
	batch.add_solid(Vector3(0.45, 2.4, 2.35), Transform3D(Basis.IDENTITY, Vector3(RIGHT - 0.25, 1.2, 6.85)))


func rack_place(i: int) -> Transform3D:
	var at := RACK + Vector3(0.075, (1.5 - i / RACK_COLUMNS) * PITCH.y * RACK_SCALE, (1.5 - i % RACK_COLUMNS) * PITCH.x * RACK_SCALE)
	return Transform3D(FACING_RIGHT * Basis.from_scale(Vector3.ONE * RACK_SCALE), at)


## The shard it all started with, clamped in a ring and run off like a
## generator: everything in the place is plugged into it.
func _build_shrine(batch: MeshBatch) -> void:
	var gold := MegablockKit.flat(Color(0.3, 0.2, 0.07), 0.4, 0.5)
	batch.bevel_box(_iron, Vector3(3.0, 0.5, 1.4), Transform3D(Basis.IDENTITY, SHRINE + Vector3(0.0, 0.25, 0.05)), 0.02)
	batch.bevel_box(_rust, Vector3(1.9, 0.4, 0.9), Transform3D(Basis.IDENTITY, SHRINE + Vector3(0.0, 0.7, 0.25)), 0.02)
	for i in 7:
		batch.box_at(MegablockKit.flat(Color(0.01, 0.01, 0.012)), Vector3(0.3, 0.03, 0.01), SHRINE + Vector3(-1.2 + i * 0.4, 0.3, -0.655), false)
		batch.box_at(MegablockKit.glow(HallKit.GHOST if i % 3 else HallKit.LATE, 1.8), Vector3(0.02, 0.012, 0.012), SHRINE + Vector3(-1.2 + i * 0.4, 0.4, -0.655), false)
	var heart := SHRINE + Vector3(0.0, 1.62, 0.2)
	for i in 28:
		var a := Vector2.from_angle(TAU * i / 28.0) * 0.72
		var b := Vector2.from_angle(TAU * (i + 1) / 28.0) * 0.72
		batch.rod(gold if i % 7 else _rust, 0.05, heart + Vector3(a.x, a.y, 0.0), heart + Vector3(b.x, b.y, 0.0))
	for i in 8:
		var way := Vector2.from_angle(TAU * (i + 0.5) / 8.0)
		batch.rod(_steel, 0.022, heart + Vector3(way.x, way.y, 0.0) * 0.72, heart + Vector3(way.x * 0.2, way.y * 0.34, 0.0), true)
		NewsKit.hang(batch, heart + Vector3(way.x, way.y, 0.02) * 0.74, SHRINE + Vector3(way.x * 1.6, 0.5 if way.y < 0.0 else LOFT_Y - 0.16, 0.5), 0.05, 0.02)
	for splinter: Array in [[0.0, 0.0, 0.9, 0.1, 0.06], [0.1, 0.03, 0.55, 0.06, -0.3], [-0.1, 0.03, 0.5, 0.055, 0.34]]:
		var tall: float = splinter[2]
		var thick: float = splinter[3]
		batch.lathe(MegablockKit.glow(Color(0.08, 0.5, 1.0), 1.3), PackedVector2Array([Vector2(0.0, 0.0), Vector2(thick * 0.7, tall * 0.12), Vector2(thick, tall * 0.4), Vector2(thick * 0.8, tall * 0.72), Vector2(0.0, tall)]), Transform3D(Basis(Vector3.BACK, splinter[4]), heart + Vector3(splinter[0], -tall / 2.0, splinter[1])), 6)
	# The old tablets, and what people have left in front of them.
	for i in 9:
		var at := SHRINE + Vector3(-1.3 + i * 0.325, 0.5, -0.36 + 0.08 * (i % 2))
		if i == 4:
			continue
		var turn := Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.2, 0.2)) * Basis(Vector3.BACK, _rng.randf_range(-0.05, 0.05)), at)
		batch.bevel_box(MegablockKit.flat(Color(0.045, 0.02, 0.018), 0.3), Vector3(0.17, 0.4, 0.03), turn * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.2, 0.0)), 0.01, false)
		batch.quad_from_sheet(HallKit.art("tablets"), Vector2(0.15, 0.375), turn * Transform3D(FACING_FRONT, Vector3(0.0, 0.2, -0.017)), Rect2((_rng.randi() % 4) / 4.0, 0.0, 0.25, 1.0))
	for i in 18:
		HallKit.joss(batch, SHRINE + Vector3(-1.35 + i * 0.16, 0.5, -0.56 + 0.05 * (i % 3)), _rng.randf_range(0.14, 0.24), _rng.randf() < 0.8)
	for x: float in [-1.05, 1.1]:
		HallKit.flowers(self, batch, SHRINE + Vector3(x, 0.0, -0.82), _rng)
		HallKit.flowers(self, batch, SHRINE + Vector3(x + 0.16, 0.0, -0.78), _rng)


# --- Cables, and what's left of the old place ---------------------------------------------

## Everything runs to the projector, down from the dark.
func _build_cables(batch: MeshBatch) -> void:
	var red := MegablockKit.flat(Color(0.28, 0.025, 0.02), 0.6)
	for i in 22:
		var a := TAU * i / 22.0
		var high := Vector3(PROJECTOR.x + cos(a) * _rng.randf_range(0.8, 3.0), TOP - 0.1, PROJECTOR.z + sin(a) * _rng.randf_range(0.5, 1.6) - 0.6)
		var gather := PROJECTOR + Vector3(cos(a) * 0.2, 5.6 + _rng.randf() * 0.3, sin(a) * 0.2)
		NewsKit.hang(batch, high, gather, _rng.randf_range(0.2, 0.7), _rng.randf_range(0.012, 0.03), red if i % 6 == 0 else null)
	# The lamp-head they gather in, looking down at whoever's standing there.
	var head := PROJECTOR + Vector3(0.0, 5.2, 0.0)
	batch.lathe(_rust, PackedVector2Array([Vector2(0.0, 0.6), Vector2(0.2, 0.55), Vector2(0.26, 0.2), Vector2(0.5, 0.0), Vector2(0.44, 0.0), Vector2(0.0, 0.1)]), Transform3D(Basis.IDENTITY, head), 16)
	batch.cylinder(MegablockKit.glow(HallKit.GHOST, 1.6), 0.3, 0.02, Transform3D(Basis.IDENTITY, head + Vector3(0.0, 0.05, 0.0)), true, false, 16)
	# Across from wall to wall.
	for spot: Array in [[1.1, 6.6, 0.7], [1.9, 7.9, 0.9], [2.7, 5.9, 0.6], [3.6, 7.2, 1.1], [4.9, 8.1, 0.8], [5.2, 6.3, 0.5]]:
		for k in 3:
			NewsKit.hang(batch, Vector3(LEFT + 0.1, spot[1] + k * 0.07, spot[0] + k * 0.04), Vector3(RIGHT - 0.1, spot[1] + 0.3 - k * 0.1, spot[0] - k * 0.05), spot[2] * (1.0 + k * 0.16), 0.014 + 0.006 * k)
	# Along the floor, from the shard to the projector.
	for k in 4:
		NewsKit.hang(batch, SHRINE + Vector3(-0.3 + k * 0.2, 0.05, -0.6), PROJECTOR + Vector3(-0.24 + k * 0.16, 0.05, 0.7), 0.012, 0.024, red if k == 2 else null)


## Wooden tags, from when that's all it was. Nobody's had the heart.
func _hang_old_tags() -> void:
	var strips: Array[Transform3D] = []
	for spot: Array in [[1.5, 5.1, 0.4], [2.3, 6.9, 0.6], [3.1, 5.0, 0.35], [4.6, 7.4, 0.7]]:
		var places: Array[Transform3D] = []
		var cells: Array[int] = []
		var lines := MeshBatch.new()
		var last := Vector3(LEFT + 0.1, spot[1], spot[0])
		for i in 56:
			var t := (i + 1.0) / 57.0
			var at := Vector3(lerpf(LEFT + 0.1, RIGHT - 0.1, t), spot[1] - spot[2] * 4.0 * t * (1.0 - t), spot[0])
			if i % 6 == 5:
				lines.rod(MegablockKit.flat(Color(0.3, 0.04, 0.02), 0.9), 0.006, last, at)
				last = at
			if _rng.randf() < 0.3:
				continue
			var turn := Basis(Vector3.UP, PI + _rng.randf_range(-0.35, 0.35))
			if i % 5 == 3:
				strips.append(Transform3D(turn, at))
			else:
				places.append(Transform3D(turn * Basis.from_scale(Vector3.ONE * 1.25), at))
				cells.append(HallKit.anybody(_rng))
		lines.rod(MegablockKit.flat(Color(0.3, 0.04, 0.02), 0.9), 0.006, last, Vector3(RIGHT - 0.1, spot[1], spot[0]))
		lines.build(self, "Line", false)
		HallKit.tags(self, "OldTags", places, cells, _rng, 1.6)
	HallKit.strips(self, "Strips", strips, _rng)


# --- Things HallOfNames changes -----------------------------------------------------------

func _build_changing() -> void:
	var owing: Array[Transform3D] = []
	for i in NamesLines.UNPAID.size():
		owing.append(rack_place(i))
	rack = HallKit.drawers(self, "Owing", owing, 1.25)
	show_rack()
	_sallow = HallKit.drawers(self, "Sallow", [Transform3D(FACING_LEFT * Basis.from_scale(Vector3.ONE * 1.02), SALLOW_AT)] as Array[Transform3D], 1.25)
	show_sallow("")
	var crew: Array[Transform3D] = []
	for i in CREW_COLUMNS * CREW_ROWS:
		crew.append(_crew_place(i))
	var board := HallKit.drawers(self, "Crew", crew, 1.05)
	for i in crew.size():
		HallKit.light_drawer(board, i, _rng.randi() % HallFaces.BRANNICK, HallKit.OWING, _rng.randf_range(0.6, 0.9), 0.4 if _rng.randf() < 0.08 else 0.0)
	HallKit.light_drawer(board, VISITED[0], HallFaces.BRANNICK, HallKit.OWING, 0.9)
	HallKit.light_drawer(board, VISITED[1], HallFaces.QUILL, HallKit.OWING, 0.9)
	var thread := MeshBatch.new()
	var red := MegablockKit.glow(Color(0.9, 0.05, 0.03), 0.8)
	for i in VISITED:
		var pull := _crew_place(i) * Vector3(0.0, -HallKit.DRAWER.y / 2.0 + 0.023, 0.05)
		for turn in 4:
			thread.rod(red, 0.004, pull + Vector3(-0.008, 0.008, -0.02 + turn * 0.01), pull + Vector3(-0.008, -0.008, -0.015 + turn * 0.01))
		for side: float in [-1.0, 1.0]:
			thread.rod(red, 0.0045, pull + Vector3(-0.01, 0.0, 0.0), pull + Vector3(-0.012, -0.12, side * 0.018))
	_threads = thread.build(self, "RedThreads", false)
	_threads.visible = false
	for i in 3:
		var helmet := GearVisuals.make_miners_helmet()
		helmet.position = Vector3(RIGHT - 0.2, 0.77, CREW_BOARD.z - 0.5 + i * 0.5)
		helmet.rotation_degrees.y = -90.0 + _rng.randf_range(-30.0, 30.0)
		add_child(helmet)
	HallKit.strips(self, "TiedFortunes", _paper_places, _rng, 1.0)
	_tied = HallKit.strips(self, "YourFortune", [_knot(Vector3(RIGHT - 0.36, 2.44, 1.0))] as Array[Transform3D], _rng, 1.0)
	_tied.multimesh.set_instance_color(0, Color(1.5, 1.2, 1.1))
	_tied.visible = false


func _letter() -> void:
	var face := MACHINE + Vector3(-0.35, 0.0, 0.0)
	HallKit.sign_text(self, "御籤", face + Vector3(0.0, 1.62, 0.0), -90.0, 0.2, Color(1.0, 0.75, 0.6), HallKit.BLOCK)
	HallKit.sign_text(self, "FORTUNES  1 KIN", face + Vector3(0.0, 1.41, 0.0), -90.0, 0.05, Color(1.0, 0.7, 0.55), HallKit.TECH)
	HallKit.sign_text(self, "TAKES COINS. TAKES ITS TIME.", MACHINE + Vector3(-0.305, 0.765, 0.0), -90.0, 0.034, Color(0.62, 0.55, 0.42), HallKit.TECH, false, false)
	HallKit.sign_text(self, "奉納", BOX + Vector3(0.18, 0.33, -0.24), 180.0, 0.24, Color(0.5, 0.36, 0.16), HallKit.FONT, false, false)
	HallKit.sign_text(self, "KIN", BOX + Vector3(-0.3, 0.46, -0.335), 180.0, 0.07, Color(1.0, 0.8, 0.5), HallKit.TECH)
	HallKit.sign_text(self, "第七班", CREW_BOARD + Vector3(-0.095, 1.06, 0.42), -90.0, 0.165, Color(1.0, 0.62, 0.2), HallKit.DOTS)
	HallKit.sign_text(self, "BRANNICK'S CREW", CREW_BOARD + Vector3(-0.095, 1.06, -0.47), -90.0, 0.085, Color(0.8, 0.5, 0.2), HallKit.TECH)
	HallKit.sign_text(self, "滞納", RACK + Vector3(0.165, 1.245, 0.4), 90.0, 0.24, HallKit.LATE, HallKit.BLOCK)
	HallKit.sign_text(self, "IN ARREARS\nWIPED EVERY SECOND DAY", RACK + Vector3(0.165, 1.245, -0.26), 90.0, 0.075, Color(1.0, 0.55, 0.4), HallKit.TECH)
	HallKit.sign_text(self, "KEEP SOMEBODY LIT  5 KIN\nWE DON'T DO REFUNDS.\nWE DO TRY.", DESK + Vector3(-0.32, 0.56, 0.0), -90.0, 0.062, Color(0.6, 0.55, 0.45), HallKit.TECH, false, false)


func _build_lights() -> void:
	HallKit.lamp(self, "BenchLamp", DESK + Vector3(0.0, 1.5, -0.05), Color(1.0, 0.78, 0.5), 1.7, 3.6)
	HallKit.lamp(self, "MachineGlow", MACHINE + Vector3(-0.85, 1.5, 0.0), HallKit.NEON, 1.7, 3.4, PracticalLight.Kind.NEON)
	HallKit.lamp(self, "ProjectorGlow", PROJECTOR + Vector3(0.0, 1.0, -0.4), HallKit.GHOST, 0.9, 4.2)
	HallKit.lamp(self, "ShardGlow", SHRINE + Vector3(0.0, 1.6, -0.6), Color(0.3, 0.6, 1.0), 3.4, 4.4)
	HallKit.lamp(self, "RackGlow", RACK + Vector3(0.9, 0.3, 0.0), Color(1.0, 0.3, 0.12), 1.3, 2.8)
	HallKit.lamp(self, "CrewGlow", CREW_BOARD + Vector3(-0.9, 0.2, 0.0), Color(1.0, 0.55, 0.2), 1.2, 2.8)
	HallKit.lamp(self, "WallsLow", Vector3(-1.9, 4.9, 2.6), Color(0.45, 0.85, 0.85), 2.2, 5.6)
	HallKit.lamp(self, "RingGlow", Vector3(HallLoft.RING.x, HallLoft.RING.y, 6.9), HallKit.NEON, 2.4, 6.0, PracticalLight.Kind.NEON)
