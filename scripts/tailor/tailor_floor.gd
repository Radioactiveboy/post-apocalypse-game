class_name TailorFloor
extends Node3D
## The workroom behind Kasuga the tailor's counter: two benches of industrial
## machines under strip lights, Dagbore's quota board over them, a cutting
## arm on the big table, and steel stairs up the back wall to where everybody
## sleeps (TailorLoft). TailorCrew sits people at it.
##
## The board and the meters on the machines are Dagbore's till the shop's
## free, then the crew's own.

const CYAN := Color(0.2, 0.8, 1.0)
const PINK := Color(1.0, 0.22, 0.5)
const AMBER := Color(1.0, 0.6, 0.18)
const RED := Color(1.0, 0.13, 0.08)
const GREEN := Color(0.25, 1.0, 0.45)

const BENCHES: Array[float] = [3.3, 5.3]
const BENCH_X := Vector2(-1.95, 1.0)
const BENCH_TOP := 0.78
const SEATS_X: Array[float] = [-1.47, -0.47, 0.53]
## Who's at each machine (TailorCrew), front bench first; "" for nobody.
const STATIONS: Array[String] = ["tailor_sumi", "tailor_dov", "tailor_hana", "tailor_ilya", "", "tailor_rosa"]
const GANTRY := 2.02

## The stairs, foot to head, and how wide.
const STAIR_FROM := Vector3(-2.7, 0.0, 7.98)
const STAIR_TO := Vector3(1.35, 3.8, 7.98)
const STAIR_WIDTH := 1.0
const STEPS := 18
const TABLE := Vector3(2.7, 0.0, 4.45)

var shop: KasugaTailor

var _arm: Node3D
var _elbow: Node3D
var _beam: Node3D
var _count: Label3D
var _pieces := 412.0
var _hum: Array[AudioStreamPlayer3D] = []
var _time := 0.0


## How high each row's duckboards are, and what's under Sumi's stool.
const BOARDS := 0.1
const BOOST: Array[float] = [0.13, 0.0, 0.05, 0.03, 0.0, 0.03]


## The middle of the seat at a station, on whatever it stands on, and its needle.
static func seat(station: int) -> Vector3:
	return Vector3(SEATS_X[station % 3], BOARDS + BOOST[station], BENCHES[station / 3] + 0.72)


static func needle(station: int) -> Vector3:
	return Vector3(SEATS_X[station % 3], BENCH_TOP + 0.03, BENCHES[station / 3] + 0.06)


func _ready() -> void:
	for i in BENCHES.size():
		var batch := MeshBatch.new()
		_build_bench(batch, i)
		batch.build(self, "Bench%d" % i)
	for part: Array in [["Stairs", _build_stairs], ["Under", _build_under_stairs]]:
		var batch := MeshBatch.new()
		(part[1] as Callable).call(batch)
		batch.build(self, part[0])
	_build_board()
	_build_cutter()
	_build_sound()


# --- The benches --------------------------------------------------------------------

func _build_bench(batch: MeshBatch, row: int) -> void:
	var z := BENCHES[row]
	var mid := (BENCH_X.x + BENCH_X.y) / 2.0
	var wide := BENCH_X.y - BENCH_X.x
	var steel := MegablockKit.metal_panel(Color(0.34, 0.36, 0.38))
	var frame := TailorKit.iron()
	batch.bevel_box(steel, Vector3(wide, 0.045, 0.64), Transform3D(Basis.IDENTITY, Vector3(mid, BENCH_TOP - 0.022, z)), 0.012, false)
	batch.add_solid(Vector3(wide, BENCH_TOP + 0.35, 0.64), Transform3D(Basis.IDENTITY, Vector3(mid, (BENCH_TOP + 0.35) / 2.0, z)))
	for x: float in [BENCH_X.x + 0.05, mid - 0.49, mid + 0.51, BENCH_X.y - 0.05]:
		for side: float in [-0.27, 0.27]:
			batch.box(frame, Vector3(0.045, BENCH_TOP - 0.04, 0.045), Transform3D(Basis.IDENTITY, Vector3(x, (BENCH_TOP - 0.04) / 2.0, z + side)), false)
	# A modesty panel toward the front, tagged and stickered.
	batch.box(FukuGrime.dirty(Color(0.16, 0.19, 0.2), 0.8), Vector3(wide - 0.1, 0.42, 0.015), Transform3D(Basis.IDENTITY, Vector3(mid, 0.53, z - 0.29)), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(wide - 0.1, 0.05, 0.004), Transform3D(Basis.IDENTITY, Vector3(mid, 0.34, z - 0.3)), false)
	for k in 3:
		_machine(batch, row * 3 + k)
		if BOOST[row * 3 + k] > 0.0:
			var box := seat(row * 3 + k)
			batch.box(FukuGrime.dirty(Color(0.36, 0.28, 0.2), 0.9), Vector3(0.62, BOOST[row * 3 + k], 0.9), Transform3D(Basis.IDENTITY, Vector3(box.x, BOARDS + BOOST[row * 3 + k] / 2.0, box.z - 0.25)), false)
	for i in 9:
		batch.box(FukuGrime.dirty(Color(0.3, 0.24, 0.18), 0.9), Vector3(wide + 0.1, 0.025, 0.1), Transform3D(Basis.IDENTITY, Vector3(mid, BOARDS - 0.012, z - 0.05 + i * 0.12)), false)
	batch.box(MegablockKit.flat(Color(0.03, 0.025, 0.02), 1.0), Vector3(wide, BOARDS - 0.025, 1.0), Transform3D(Basis.IDENTITY, Vector3(mid, (BOARDS - 0.025) / 2.0, z + 0.43)), false)
	batch.add_solid(Vector3(wide + 0.1, BOARDS, 1.1), Transform3D(Basis.IDENTITY, Vector3(mid, BOARDS / 2.0, z + 0.43)))
	# The gantry: power, light and thread for all three.
	for x: float in [BENCH_X.x + 0.04, BENCH_X.y - 0.04]:
		batch.box(frame, Vector3(0.05, GANTRY - BENCH_TOP, 0.05), Transform3D(Basis.IDENTITY, Vector3(x, (GANTRY + BENCH_TOP) / 2.0, z - 0.28)), false)
		batch.rod(frame, 0.012, Vector3(x, GANTRY - 0.3, z - 0.28), Vector3(x, GANTRY, z + 0.02))
	batch.box(steel, Vector3(wide, 0.05, 0.3), Transform3D(Basis.IDENTITY, Vector3(mid, GANTRY, z - 0.14)), false)
	batch.box(MegablockKit.glow(CYAN.lerp(Color.WHITE, 0.3), 1.7), Vector3(wide - 0.5, 0.022, 0.035), Transform3D(Basis.IDENTITY, Vector3(mid, GANTRY - 0.038, z - 0.05)), false)
	shop.add_day_light(shop.add_lamp("BenchLight%d" % row, Vector3(mid, GANTRY - 0.2, z + 0.25), CYAN.lerp(Color.WHITE, 0.55), 2.3, 3.6, PracticalLight.Kind.FLUORESCENT if row == 1 else PracticalLight.Kind.STEADY))
	var threads: Array[Color] = [Color(0.6, 0.06, 0.05), Color(0.1, 0.2, 0.55), Color(0.75, 0.68, 0.5), Color(0.6, 0.35, 0.06), Color(0.12, 0.32, 0.14), Color(0.05, 0.05, 0.06)]
	for i in 13:
		var at := Vector3(BENCH_X.x + 0.2 + i * 0.212, GANTRY + 0.025, z - 0.2 + 0.1 * (i % 2))
		batch.lathe(FurnitureKit.cloth(threads[(i * 5 + row) % 6]), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.034, 0.0), Vector2(0.034, 0.012), Vector2(0.015, 0.085), Vector2(0.0, 0.085)]), Transform3D(Basis.IDENTITY, at), 9)
	# Hung from the ceiling by its own cables, like everything else.
	for i in 3:
		NewsKit.hang(batch, Vector3(mid - 1.1 + i * 1.0, GANTRY + 0.02, z - 0.2), Vector3(mid - 0.5 + i * 0.6, KasugaTailor.INSIDE_HEIGHT, z + 0.5 - i * 0.3), 0.22, 0.014)
	# Bundles waiting, and bundles done.
	var bundles: Array[Array] = [[3, 14, 3, 14], [15, 3, 15], [13, 11, 13, 11, 13], [14, 3, 14]]
	for i in 4:
		TailorKit.stack(batch, Vector3(BENCH_X.x + 0.35 + i * 0.72, 0.02, z + 0.02), Vector2(0.4, 0.34), Array(bundles[(i + row) % 4], TYPE_INT, &"", null), 0.1 * (i - 1))


## An industrial machine: enamel worn to the metal, a readout, a lamp at the
## needle, and Dagbore's meter wired in at the side.
func _machine(batch: MeshBatch, station: int) -> void:
	var at := needle(station) - Vector3(0.0, 0.03, 0.0)
	var on := STATIONS[station] != ""
	var shell := FukuGrime.dirty([Color(0.42, 0.5, 0.46), Color(0.5, 0.48, 0.42), Color(0.34, 0.42, 0.48)][station % 3], 0.45)
	var dark := FurnitureKit.black_iron()
	var place := func(x: float, y: float, z: float) -> Transform3D: return Transform3D(Basis.IDENTITY, at + Vector3(x, y, z))
	batch.bevel_box(dark, Vector3(0.62, 0.03, 0.24), place.call(0.1, 0.015, -0.02), 0.008, false)
	# Upright, arm and head: the needle's at the left of it.
	batch.bevel_box(shell, Vector3(0.13, 0.32, 0.16), place.call(0.32, 0.19, -0.04), 0.025, false)
	batch.bevel_box(shell, Vector3(0.42, 0.11, 0.13), place.call(0.14, 0.31, -0.04), 0.028, false)
	batch.bevel_box(shell, Vector3(0.11, 0.2, 0.14), place.call(-0.02, 0.26, -0.04), 0.022, false)
	batch.rod(FurnitureKit.bright_metal(), 0.007, at + Vector3(0.0, 0.17, -0.04), at + Vector3(0.0, 0.04, -0.04))
	batch.box(FurnitureKit.bright_metal(), Vector3(0.05, 0.008, 0.06), place.call(0.0, 0.045, -0.02), false)
	# The handwheel, and the motor with its belt.
	batch.cylinder(dark, 0.075, 0.03, Transform3D(Basis(Vector3.BACK, PI / 2.0), at + Vector3(0.41, 0.3, -0.04)), true, false, 16)
	batch.bevel_box(dark, Vector3(0.12, 0.13, 0.13), place.call(0.42, 0.085, -0.17), 0.02, false)
	# Readout.
	batch.bevel_box(dark, Vector3(0.17, 0.11, 0.03), Transform3D(Basis(Vector3.RIGHT, -0.35), at + Vector3(0.2, 0.43, -0.03)), 0.008, false)
	if on:
		batch.quad(FurnitureKit.screen([CYAN, AMBER, GREEN][station % 3], 2.6), Vector2(0.145, 0.085), Transform3D(Basis(Vector3.RIGHT, -0.35), at + Vector3(0.2, 0.436, -0.012)))
		batch.box(MegablockKit.glow(Color(1.0, 0.95, 0.85), 5.0), Vector3(0.05, 0.008, 0.03), place.call(-0.02, 0.157, 0.01), false)
	else:
		# Its cover's on: somebody's asleep.
		batch.bevel_box(FurnitureKit.cloth(Color(0.2, 0.2, 0.22)), Vector3(0.66, 0.42, 0.3), place.call(0.12, 0.23, -0.04), 0.05, false)
	# Cloth under the needle, running off the front of the bench.
	if on:
		var cloth: int = [3, 14, 15, 3, 0, 13][station]
		batch.quad_from_sheet(TailorKit.cloths(), Vector2(0.44, 0.42), Transform3D(Basis(Vector3.UP, 0.05) * Basis(Vector3.RIGHT, -PI / 2.0), at + Vector3(-0.06, 0.034, 0.03)), TailorKit.uv(cloth))
		TailorKit.hang(self, TailorKit.cloths(), Transform3D(Basis.IDENTITY, at + Vector3(-0.06, 0.03, 0.262)), Vector2(0.42, 0.34), TailorKit.uv(cloth), 0.03, station)
	NewsKit.hang(batch, at + Vector3(0.42, 0.15, -0.2), Vector3(at.x + 0.3, GANTRY - 0.02, at.z - 0.3), -0.05, 0.009)
	batch.rod(FurnitureKit.cloth(Color(0.7, 0.66, 0.55)), 0.0022, at + Vector3(0.1, 0.37, -0.04), Vector3(at.x + 0.02, GANTRY + 0.12, at.z - 0.22))
	# The meter: red and Dagbore's, then green and nobody's.
	batch.bevel_box(MegablockKit.flat(Color(0.4, 0.3, 0.05), 0.6), Vector3(0.1, 0.07, 0.05), place.call(-0.3, 0.035, -0.22), 0.008, false)
	for mine: bool in [false, true]:
		var lamp := MeshInstance3D.new()
		lamp.name = "Meter"
		var bead := BoxMesh.new()
		bead.size = Vector3(0.06, 0.018, 0.012)
		bead.material = TailorKit.neon(GREEN if mine else RED)
		lamp.mesh = bead
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamp.position = at + Vector3(-0.3, 0.045, -0.193)
		add_child(lamp)
		shop.show_when(lamp, mine)
	var stool := GrimeKit.model(self, "metal_stool_02", seat(station), station * 40.0, 1.0, false)
	if stool:
		var tall := GrimeKit.bounds_of(stool).size.y
		stool.scale *= Vector3(1.0, 0.45 / maxf(tall, 0.1), 1.0)


# --- Dagbore's board --------------------------------------------------------------------

func _build_board() -> void:
	var at := Vector3(-0.47, 2.98, 6.35)
	var batch := MeshBatch.new()
	for x: float in [-0.95, 0.95]:
		batch.rod(FurnitureKit.black_iron(), 0.014, at + Vector3(x, 0.2, 0.1), Vector3(at.x + x, KasugaTailor.INSIDE_HEIGHT, at.z + 0.1))
	for i in 3:
		NewsKit.hang(batch, at + Vector3(-0.3 + i * 0.3, 0.3, 0.12), Vector3(at.x + 1.3 + i * 0.2, KasugaTailor.INSIDE_HEIGHT, at.z + 0.3), 0.15, 0.012)
	batch.build(self, "BoardHanger", false)
	var theirs := FurnitureKit.wall_screen(self, at + Vector3(0.0, 0.0, 0.17), 180.0, Vector2(2.3, 0.62), RED)
	var ours := FurnitureKit.wall_screen(self, at + Vector3(0.0, 0.0, 0.17), 180.0, Vector2(2.3, 0.62), CYAN)
	_board_text(theirs, "DAGBORE ASSET RECOVERY", 0.2, 0.09, RED)
	_count = _board_text(theirs, "QUOTA 0412 / 0600", -0.02, 0.135, Color(1.0, 0.45, 0.3))
	_board_text(theirs, "SPEECH IS DEDUCTED", -0.22, 0.09, RED)
	TailorKit.words(ours, "本日", Vector3(-0.85, 0.0, 0.17), 0.0, 0.27, Color(0.8, 1.0, 1.0), false)
	_board_text(ours, "TODAY: ONE COAT", 0.09, 0.125, Color(0.8, 1.0, 1.0)).position.x = 0.34
	_board_text(ours, "SING IF YOU LIKE", -0.12, 0.085, CYAN).position.x = 0.34
	shop.show_when(theirs, false)
	shop.show_when(ours, true)
	shop.add_day_light(shop.add_lamp("BoardGlow", at + Vector3(0.0, -0.15, -0.5), PINK, 1.5, 3.4, PracticalLight.Kind.NEON))


func _board_text(screen: Node3D, text: String, y: float, size: float, color: Color) -> Label3D:
	var label := BoozerKit.text(screen, text, Vector3(0.0, y, 0.17), 0.0, 64, color, true, size / 64.0)
	label.font = MenuStyle.font(700, 2)
	return label


# --- The cutter ------------------------------------------------------------------------

## A secondhand robot arm, bolted to the big table, that cuts by light: it
## runs a red line over the cloth and a ghost of the pattern floats above it.
func _build_cutter() -> void:
	var foot := TABLE + Vector3(0.72, 0.89, 0.34)
	var body := FukuGrime.dirty(Color(0.62, 0.42, 0.08), 0.5)
	var dark := FurnitureKit.black_iron()
	var base := MeshBatch.new()
	base.cylinder(dark, 0.11, 0.06, Transform3D(Basis.IDENTITY, foot + Vector3.UP * 0.03))
	base.cylinder(body, 0.075, 0.14, Transform3D(Basis.IDENTITY, foot + Vector3.UP * 0.13))
	NewsKit.hang(base, foot + Vector3(0.08, 0.05, 0.05), Vector3(foot.x + 0.3, KasugaTailor.INSIDE_HEIGHT, foot.z), -0.1, 0.014)
	base.build(self, "CutterBase", false)
	_arm = Node3D.new()
	_arm.name = "CutterArm"
	_arm.position = foot + Vector3.UP * 0.2
	add_child(_arm)
	var upper := MeshBatch.new()
	upper.cylinder(dark, 0.07, 0.13, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO), true, false, 14)
	upper.bevel_box(body, Vector3(0.075, 0.085, 0.56), Transform3D(Basis(Vector3.RIGHT, 0.62), Vector3(0.0, 0.16, -0.23)), 0.02, false)
	upper.rod(NewsKit.cable(), 0.01, Vector3(0.05, 0.05, 0.0), Vector3(0.05, 0.36, -0.42))
	upper.build(_arm, "Upper", false)
	_elbow = Node3D.new()
	_elbow.name = "Elbow"
	_elbow.position = Vector3(0.0, 0.32, -0.45)
	_arm.add_child(_elbow)
	var fore := MeshBatch.new()
	fore.cylinder(dark, 0.055, 0.11, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO), true, false, 14)
	fore.bevel_box(body, Vector3(0.055, 0.06, 0.4), Transform3D(Basis(Vector3.RIGHT, -0.45), Vector3(0.0, -0.08, -0.17)), 0.014, false)
	fore.cylinder(dark, 0.03, 0.12, Transform3D(Basis.IDENTITY, Vector3(0.0, -0.2, -0.34)), true, false, 12)
	fore.build(_elbow, "Fore", false)
	_beam = Node3D.new()
	_beam.name = "Beam"
	_elbow.add_child(_beam)
	var light := MeshBatch.new()
	light.cylinder(TailorKit.neon(RED), 0.004, 0.24, Transform3D(Basis.IDENTITY, Vector3(0.0, -0.37, -0.34)), false, false, 6)
	light.build(_beam, "Light", false)
	shop.add_day_glow(_beam)
	# The pattern, hanging in the air over the cloth.
	var ghost := MeshBatch.new()
	var blue := TailorKit.neon(Color(0.06, 0.6, 0.75))
	var over := TABLE + Vector3(-0.35, 1.32, 0.0)
	var outline: Array[Vector2] = [Vector2(-0.3, -0.36), Vector2(0.3, -0.36), Vector2(0.27, 0.12), Vector2(0.44, 0.24), Vector2(0.36, 0.36), Vector2(0.14, 0.3), Vector2(0.0, 0.26), Vector2(-0.14, 0.3), Vector2(-0.36, 0.36), Vector2(-0.44, 0.24), Vector2(-0.27, 0.12)]
	for layer in 2:
		var lift := Vector3(0.0, 0.0, 0.07 * layer - 0.03)
		for i in outline.size():
			var a := outline[i]
			var b := outline[(i + 1) % outline.size()]
			ghost.rod(blue, 0.006, over + Vector3(a.x, a.y, 0.0) + lift, over + Vector3(b.x, b.y, 0.0) + lift)
	for i in 4:
		ghost.rod(blue, 0.003, over + Vector3(-0.27, -0.24 + i * 0.13, 0.0), over + Vector3(0.27, -0.24 + i * 0.13, 0.0))
	var node := ghost.build(self, "Ghost", false)
	if node:
		shop.add_day_glow(node)
	shop.add_day_light(shop.add_lamp("CutterGlow", over + Vector3(0.0, 0.2, 0.0), CYAN, 1.8, 3.0))


# --- The stairs ------------------------------------------------------------------------

func _build_stairs(batch: MeshBatch) -> void:
	var steel := MegablockKit.metal_panel(Color(0.26, 0.27, 0.29))
	var grate := MegablockKit.metal_panel(Color(0.62, 0.62, 0.6))
	var run := STAIR_TO - STAIR_FROM
	var angle := atan2(run.y, run.x)
	var basis_up := Basis(Vector3.BACK, angle)
	batch.add_solid(Vector3(run.length(), 0.3, STAIR_WIDTH), Transform3D(basis_up, (STAIR_FROM + STAIR_TO) / 2.0 - basis_up.y * 0.15))
	for side: float in [-1.0, 1.0]:
		batch.box(steel, Vector3(run.length() + 0.1, 0.2, 0.04), Transform3D(basis_up, (STAIR_FROM + STAIR_TO) / 2.0 + Vector3(0.0, -0.04, side * STAIR_WIDTH / 2.0)), false)
	for i in STEPS:
		var at := STAIR_FROM + run * ((i + 0.6) / STEPS)
		batch.box(grate, Vector3(0.27, 0.025, STAIR_WIDTH - 0.04), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.02, 0.0)), false)
		# Tape on the edges. Some of it's still stuck.
		if i % 5 != 2:
			batch.box(MegablockKit.glow(AMBER, 0.9), Vector3(0.018, 0.006, STAIR_WIDTH - 0.3), Transform3D(Basis.IDENTITY, at + Vector3(-0.125, 0.036, 0.0)), false)
	# A rail on the open side, and one you can't walk through up to the floor.
	var pipe := TailorKit.iron()
	var edge := STAIR_FROM.z - STAIR_WIDTH / 2.0
	var from := Vector3(STAIR_FROM.x, 0.95, edge) + Vector3(run.x, run.y, 0.0) * 0.12
	batch.rod(pipe, 0.024, from, from + Vector3(run.x, run.y, 0.0) * 0.58, true)
	for i in 5:
		var foot := Vector3(STAIR_FROM.x, 0.0, edge) + Vector3(run.x, run.y, 0.0) * (0.12 + i * 0.145)
		batch.rod(pipe, 0.016, foot, foot + Vector3.UP * 0.95)
	# (Upright pieces, and none by the bottom steps, so you can turn on to them.)
	for i in 6:
		var foot := Vector3(STAIR_FROM.x, 0.0, edge) + Vector3(run.x, run.y, 0.0) * (0.17 + i * 0.1)
		batch.add_solid(Vector3(0.42, 1.2, 0.04), Transform3D(Basis.IDENTITY, foot + Vector3.UP * 0.4))


## What's kept under them: bales for collection, and the fuse box that runs it all.
func _build_under_stairs(batch: MeshBatch) -> void:
	var sack := FukuGrime.dirty(Color(0.3, 0.33, 0.36), 0.7)
	for bale: Array in [[Vector3(0.95, 0.3, 7.98), 0.05], [Vector3(0.2, 0.3, 8.02), -0.08], [Vector3(0.62, 0.86, 8.0), 0.12]]:
		batch.bevel_box(sack, Vector3(0.68, 0.56, 0.78), Transform3D(Basis(Vector3.UP, bale[1]), bale[0]), 0.1, false)
		for side: float in [-0.18, 0.18]:
			batch.box(MegablockKit.flat(AMBER.darkened(0.3), 0.6), Vector3(0.03, 0.575, 0.795), Transform3D(Basis(Vector3.UP, bale[1]), (bale[0] as Vector3) + Vector3(side, 0.0, 0.0)), false)
	batch.add_solid(Vector3(2.4, 1.2, 1.0), Transform3D(Basis.IDENTITY, Vector3(0.45, 0.6, 7.98)))
	GrimeKit.junction_box(self, Vector3(1.58, 1.1, 8.46), 180.0, 1)
	for i in 5:
		NewsKit.hang(batch, Vector3(1.5 + i * 0.05, 1.8, 8.42), Vector3(0.9 - i * 0.7, KasugaTailor.INSIDE_HEIGHT - 0.02, 7.3 - (i % 3) * 0.7), 0.3 + 0.06 * i, 0.016)


# --- Running ---------------------------------------------------------------------------

func _build_sound() -> void:
	for i in 2:
		var stream := (load("res://assets/tailor/sewing.ogg") as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
		stream.loop = true
		var hum := WorldSounds.emitter(self, -15.0 - i * 2.0, 1.0, 11.0)
		hum.position = Vector3(-0.5, 1.0, BENCHES[i])
		hum.stream = stream
		hum.pitch_scale = [0.92, 1.13][i]
		_hum.append(hum)


func _process(delta: float) -> void:
	var working := shop.hours.is_open
	for hum in _hum:
		if hum.playing != working:
			hum.playing = working
	if not working:
		return
	_time += delta
	# Out over the cloth and along, stopping at the corners.
	var along := pingpong(_time * 0.22, 1.0)
	_arm.rotation.y = lerpf(0.35, 1.25, smoothstep(0.1, 0.9, along))
	_elbow.rotation.x = 0.16 * sin(_time * 1.7) * sin(_time * 0.43)
	if not KasugaTailor.is_free():
		# A piece every nine seconds; Dagbore's board loses one in fifty.
		var before := int(_pieces)
		_pieces += delta / 9.0
		if int(_pieces) != before:
			_count.text = "QUOTA %04d / 0600" % (412 + (int(_pieces) - 412) * 49 / 50)
