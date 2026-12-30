class_name HallLoft
extends Node3D
## Where the Sogabes live: a steel shelf across the back of the Hall of
## Names, up a stair, open at the front, with the machines that keep the
## drawers lit along one side and two beds along the other. It's warm, at
## least. Same space as the hall (HallOfNames).

const FLOOR := HallRoom.LOFT_Y
const FRONT := HallRoom.LOFT_Z
const BACK := HallOfNames.DEPTH
const LEFT := HallRoom.LEFT
const RIGHT := HallRoom.RIGHT
## The middle of the neon ring on the wall over it.
const RING := Vector3(0.2, 6.95, HallOfNames.DEPTH - 0.02)
const RING_RADIUS := 1.22
const TERMINAL := Vector3(-0.95, FLOOR, 7.35)
## Where Itsuki stands, and the edge of the opening the stair comes up by.
const SPLICER_POST := Vector3(-0.95, FLOOR + 0.05, 6.55)
const STAIR_EDGE := HallRoom.STAIR_X + HallRoom.STAIR_WIDTH / 2.0 + 0.02

var _rng := RandomNumberGenerator.new()
var _rust: Material
var _iron: Material
var _steel: Material


func _ready() -> void:
	_rng.seed = 4177
	_rust = FukuGrime.dirty(Color(0.19, 0.09, 0.05), 0.85)
	_iron = FukuGrime.dirty(Color(0.07, 0.068, 0.066), 0.6)
	_steel = FukuGrime.dirty(Color(0.15, 0.145, 0.14), 0.6)
	for part: Array in [["Deck", _build_deck], ["Servers", _build_servers], ["Home", _build_home], ["Ring", _build_ring], ["Washing", _build_washing]]:
		var batch := MeshBatch.new()
		(part[1] as Callable).call(batch)
		batch.build(self, part[0])
	_furnish()
	HallKit.lamp(self, "LoftBulb", Vector3(1.35, FLOOR + 1.75, 6.5), Color(1.0, 0.72, 0.42), 2.0, 4.0)
	HallKit.lamp(self, "ServerGlow", Vector3(-0.6, FLOOR + 1.3, 7.3), Color(0.35, 0.95, 0.75), 1.2, 3.2, PracticalLight.Kind.FLUORESCENT)


func _build_deck(batch: MeshBatch) -> void:
	var middle := Vector3((LEFT + RIGHT) / 2.0, FLOOR - 0.06, (FRONT + BACK) / 2.0)
	batch.box_at(_steel, Vector3(RIGHT - LEFT, 0.12, BACK - FRONT), middle)
	for z: float in [FRONT + 0.08, 6.4, 7.4]:
		batch.box_at(_rust, Vector3(RIGHT - LEFT, 0.2, 0.12), Vector3(middle.x, FLOOR - 0.2, z), false)
	batch.box_at(MegablockKit.hazard_stripes(), Vector3(RIGHT - LEFT, 0.12, 0.02), Vector3(middle.x, FLOOR - 0.06, FRONT - 0.01), false)
	for x: float in [LEFT + 0.1, STAIR_EDGE + 0.05, RIGHT - 0.12]:
		batch.box_at(_rust, Vector3(0.12, FLOOR - 0.1, 0.12), Vector3(x, (FLOOR - 0.1) / 2.0, FRONT + 0.1))
	# The rail, with whatever's been tied on to stop things rolling off.
	var from := Vector3(STAIR_EDGE, FLOOR, FRONT + 0.04)
	var to := Vector3(RIGHT - 0.06, FLOOR, FRONT + 0.04)
	batch.add_solid(Vector3(to.x - from.x, 1.05, 0.06), Transform3D(Basis.IDENTITY, (from + to) / 2.0 + Vector3(0.0, 0.52, 0.0)))
	for y: float in [0.35, 0.68, 1.02]:
		batch.rod(_steel, 0.02 if y > 1.0 else 0.012, from + Vector3(0.0, y, 0.0), to + Vector3(0.0, y, 0.0), true)
	for i in 7:
		var at := from.lerp(to, i / 6.0)
		batch.rod(_steel, 0.018, at, at + Vector3(0.0, 1.02, 0.0))
	for i in 5:
		var at := from.lerp(to, 0.08 + i * 0.09)
		batch.box(_rust if i % 2 else _iron, Vector3(0.52, 0.62, 0.012), Transform3D(Basis(Vector3.BACK, _rng.randf_range(-0.05, 0.05)), at + Vector3(0.0, 0.4, 0.02)), false)


## Racks of whatever would hold a recording, still warm.
func _build_servers(batch: MeshBatch) -> void:
	for i in 5:
		var at := Vector3(-2.35 + i * 0.7, FLOOR, BACK - 0.32)
		if i == 2:
			continue  # Behind the terminal.
		var tall := 2.0 - 0.18 * (i % 2)
		batch.bevel_box(_iron, Vector3(0.64, tall, 0.56), Transform3D(Basis.IDENTITY, at + Vector3(0.0, tall / 2.0, 0.0)), 0.015)
		for k in int(tall / 0.15) - 1:
			var y := 0.14 + k * 0.15
			var out := 0.04 if _rng.randf() < 0.12 else 0.0
			batch.box_at(_steel if _rng.randf() < 0.7 else _rust, Vector3(0.56, 0.125, 0.03), at + Vector3(0.0, y, -0.29 - out), false)
			for light in 5:
				if _rng.randf() < 0.55:
					var color: Color = HallKit.KEPT if _rng.randf() < 0.72 else (HallKit.OWING if _rng.randf() < 0.6 else HallKit.LATE)
					batch.box_at(MegablockKit.glow(color, 2.2), Vector3(0.014, 0.01, 0.008), at + Vector3(-0.22 + light * 0.045, y + 0.02, -0.309 - out), false)
			batch.box_at(MegablockKit.flat(Color(0.008, 0.008, 0.01)), Vector3(0.2, 0.05, 0.004), at + Vector3(0.14, y, -0.307 - out), false)
		for k in 5:
			NewsKit.hang(batch, at + Vector3(-0.2 + k * 0.1, tall, 0.0), Vector3(at.x + _rng.randf_range(-0.6, 0.6), FLOOR + 3.2 + _rng.randf(), BACK - 0.1), _rng.randf_range(0.05, 0.25), 0.014)
	NewsKit.hang(batch, Vector3(-2.3, FLOOR + 1.9, 8.0), Vector3(LEFT + 0.1, FLOOR + 1.6, 6.2), 0.4, 0.02)


func _build_home(batch: MeshBatch) -> void:
	# Mats, with a low table and its quilt on them.
	for i in 3:
		batch.bevel_box(FurnitureKit.cloth(Color(0.32, 0.3, 0.17)), Vector3(0.86, 0.04, 1.75), Transform3D(Basis(Vector3.UP, 0.01 * (i - 1)), Vector3(0.35 + i * 0.88, FLOOR + 0.02, 6.6)), 0.01, false)
	var table := Vector3(1.3, FLOOR + 0.04, 6.6)
	var quilt := FurnitureKit.cloth(Color(0.3, 0.07, 0.06))
	batch.bevel_box(quilt, Vector3(1.0, 0.27, 1.0), Transform3D(Basis.IDENTITY, table + Vector3(0.0, 0.15, 0.0)), 0.06)
	batch.bevel_box(quilt, Vector3(1.4, 0.06, 1.4), Transform3D(Basis(Vector3.UP, 0.05), table + Vector3(0.0, 0.03, 0.0)), 0.025, false)
	batch.bevel_box(BoozerKit.wood(Color(0.36, 0.23, 0.16), 0.5), Vector3(0.86, 0.035, 0.86), Transform3D(Basis.IDENTITY, table + Vector3(0.0, 0.31, 0.0)), 0.01, false)
	# Tea for two, a bowl nobody's washed, a game half played, oranges.
	var china := MegablockKit.flat(Color(0.2, 0.26, 0.3), 0.3)
	for spot: Vector3 in [Vector3(-0.26, 0.33, 0.12), Vector3(0.24, 0.33, -0.2)]:
		batch.lathe(china, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.025, 0.0), Vector2(0.036, 0.07), Vector2(0.03, 0.07), Vector2(0.0, 0.05)]), Transform3D(Basis.IDENTITY, table + spot), 12)
	batch.lathe(china, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.035, 0.0), Vector2(0.085, 0.07), Vector2(0.075, 0.07), Vector2(0.0, 0.03)]), Transform3D(Basis.IDENTITY, table + Vector3(0.05, 0.33, 0.24)), 14)
	for i in 3:
		batch.lathe(MegablockKit.flat(Color(0.5, 0.2, 0.03), 0.6), PackedVector2Array([Vector2(0.0, -0.035), Vector2(0.03, -0.02), Vector2(0.038, 0.0), Vector2(0.03, 0.02), Vector2(0.0, 0.032)]), Transform3D(Basis.IDENTITY, table + Vector3(-0.1 + i * 0.075, 0.365, -0.22 + 0.05 * (i % 2))), 10)
	for i in 14:
		batch.box_at(MegablockKit.flat(HallKit.BONE if i % 2 else Color(0.04, 0.04, 0.045), 0.5), Vector3(0.022, 0.012, 0.03), table + Vector3(0.12 + (i % 5) * 0.04, 0.335, -0.02 + (i / 5) * 0.05), false)
	for spot: Vector3 in [Vector3(0.45, 0.06, 6.4), Vector3(2.15, 0.06, 6.85)]:
		batch.bevel_box(FurnitureKit.cloth(Color(0.12, 0.16, 0.22)), Vector3(0.46, 0.09, 0.46), Transform3D(Basis(Vector3.UP, spot.x), Vector3(spot.x, FLOOR + spot.y + 0.03, spot.z)), 0.035, false)
	# The bulb over it.
	var bulb := table + Vector3(0.05, 1.7, -0.1)
	batch.rod(_iron, 0.006, bulb + Vector3(0.0, 0.08, 0.0), Vector3(bulb.x, HallRoom.TOP - 0.1, bulb.z))
	batch.lathe(FukuGrime.dirty(Color(0.32, 0.26, 0.16)), PackedVector2Array([Vector2(0.03, 0.1), Vector2(0.24, -0.02), Vector2(0.23, -0.03), Vector2(0.02, 0.08)]), Transform3D(Basis.IDENTITY, bulb), 16)
	batch.cylinder(MegablockKit.glow(Color(1.0, 0.76, 0.42), 4.5), 0.035, 0.07, Transform3D(Basis.IDENTITY, bulb), true, false, 10)
	# A shelf of a kitchen at the head of the stair.
	var kitchen := Vector3(LEFT + 0.32, FLOOR, 7.85)
	batch.bevel_box(_rust, Vector3(0.56, 0.82, 1.1), Transform3D(Basis.IDENTITY, kitchen + Vector3(0.0, 0.41, 0.0)), 0.015)
	batch.bevel_box(_steel, Vector3(0.6, 0.03, 1.14), Transform3D(Basis.IDENTITY, kitchen + Vector3(0.0, 0.84, 0.0)), 0.008, false)
	batch.cylinder(_iron, 0.12, 0.04, Transform3D(Basis.IDENTITY, kitchen + Vector3(0.05, 0.87, -0.3)), true, false, 14)
	batch.lathe(FukuGrime.dirty(Color(0.3, 0.32, 0.3), 0.3), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.11, 0.0), Vector2(0.12, 0.08), Vector2(0.05, 0.16), Vector2(0.0, 0.17)]), Transform3D(Basis.IDENTITY, kitchen + Vector3(0.05, 0.89, -0.3)), 14)
	batch.bevel_box(FukuGrime.dirty(HallKit.BONE, 0.4), Vector3(0.26, 0.22, 0.28), Transform3D(Basis.IDENTITY, kitchen + Vector3(0.0, 0.96, 0.25)), 0.05, false)
	batch.box_at(MegablockKit.glow(HallKit.OWING, 2.0), Vector3(0.006, 0.012, 0.03), kitchen + Vector3(0.132, 0.92, 0.25), false)
	batch.box_at(_rust, Vector3(0.24, 0.03, 1.1), kitchen + Vector3(-0.18, 1.5, 0.0), false)
	for i in 6:
		batch.cylinder(china if i % 2 else FukuGrime.dirty(Color(0.4, 0.3, 0.12), 0.5), 0.05, 0.1 + 0.03 * (i % 3), Transform3D(Basis.IDENTITY, kitchen + Vector3(-0.18, 1.57 + 0.015 * (i % 3), -0.45 + i * 0.17)), true, false, 10)


## A great ring of neon that came off the front of something, with the wall's
## fan behind it: the nearest the hall's got to a window.
func _build_ring(batch: MeshBatch) -> void:
	for i in 40:
		var a := Vector2.from_angle(TAU * i / 40.0)
		var b := Vector2.from_angle(TAU * (i + 1) / 40.0)
		batch.rod(_rust, 0.085, RING + Vector3(a.x, a.y, 0.0) * (RING_RADIUS + 0.12), RING + Vector3(b.x, b.y, 0.0) * (RING_RADIUS + 0.12))
		if not i in [27, 28, 29]:  # A length that's burnt out.
			batch.rod(MegablockKit.glow(HallKit.NEON, 2.6), 0.026, RING + Vector3(a.x * RING_RADIUS, a.y * RING_RADIUS, -0.14), RING + Vector3(b.x * RING_RADIUS, b.y * RING_RADIUS, -0.14))
	batch.cylinder(MegablockKit.flat(Color(0.02, 0.01, 0.01), 0.7), RING_RADIUS + 0.1, 0.04, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), RING), true, false, 36)
	for i in 9:
		batch.rod(_rust, 0.014, RING + Vector3(-1.1 + i * 0.275, -sqrt(1.6 - pow(-1.1 + i * 0.275, 2.0)), -0.1), RING + Vector3(-1.1 + i * 0.275, sqrt(1.6 - pow(-1.1 + i * 0.275, 2.0)), -0.1))
	HallKit.sign_text(self, "霊", RING + Vector3(0.0, 0.0, -0.17), 180.0, 1.35, Color(1.0, 0.2, 0.12), HallKit.FONT)
	var fan := KitSpinner.new()
	fan.name = "Fan"
	fan.position = RING + Vector3(0.0, 0.0, -0.05)
	fan.turns_per_second = 0.35
	add_child(fan)
	var blades := MeshBatch.new()
	for i in 5:
		var turn := Basis(Vector3.BACK, TAU * i / 5.0)
		blades.box(_rust, Vector3(0.36, 1.0, 0.012), Transform3D(turn * Basis(Vector3.UP, 0.3), turn * Vector3(0.0, 0.6, 0.0)), false)
	blades.build(fan, "Blades", false)


func _build_washing(batch: MeshBatch) -> void:
	WashingLine.hang(batch, Vector3(-1.2, FLOOR + 2.15, 5.75), Vector3(RIGHT - 0.1, FLOOR + 2.15, 5.75), _rng, 0.14, 0.7)
	batch.rod(_rust, 0.02, Vector3(-1.2, FLOOR, 5.75), Vector3(-1.2, FLOOR + 2.2, 5.75), true)


func _furnish() -> void:
	var terminal := FurnitureKit.terminal(self, TERMINAL, 180.0, HallKit.GHOST, "SPLICE 04\n> breath\n> breath\n> name\n> (gap)", false)
	terminal.name = "Splicer"
	FurnitureKit.bunk(self, Vector3(RIGHT - 0.58, FLOOR, 7.3), 0.0, Color(0.2, 0.24, 0.3), true)
	GrimeKit.model(self, "Television_01", Vector3(2.55, FLOOR + 0.42, 8.1), 190.0)
	GrimeKit.model(self, "plastic_crate_03", Vector3(2.55, FLOOR, 8.1), 4.0)
	GrimeKit.model(self, "cardboard_box_01", Vector3(1.75, FLOOR, 8.15), 20.0)
	GrimeKit.model(self, "plastic_jerrycan", Vector3(LEFT + 0.35, FLOOR, 7.0), 80.0)
	GrimeKit.model(self, "metal_stool_01", Vector3(-1.75, FLOOR, 6.9), 30.0)
	FurnitureKit.wall_shelf(self, Vector3(1.9, FLOOR + 1.5, BACK - 0.01), 180.0, 1.3, true, 4178)
	FurnitureKit.planter(self, Vector3(2.9, FLOOR, FRONT + 0.32), 180.0, 1.3, true, 4179)
	MegablockKit.litter(self, Vector3(0.0, FLOOR + 0.01, 6.6), 1.6, 10, 4180)
	for stain: Array in [["dirt", Vector3(-1.4, FLOOR + 0.002, 6.6), Vector3(2.6, 0.0, 2.2)], ["oil", Vector3(-0.4, FLOOR + 0.002, 7.5), Vector3(1.8, 0.0, 1.0)]]:
		MegablockKit.decal(self, stain[0], stain[1], stain[2], 30.0)
