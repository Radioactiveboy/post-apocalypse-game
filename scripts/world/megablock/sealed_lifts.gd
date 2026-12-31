class_name SealedLifts
extends Node3D
## Where the three hab lifts were, across the back of the north lobby: each
## shaft plated over, welded and chained, with a painted warning and an order
## pasted up beside it. Reading the order (or trying a plate) moves "Get
## home" on to finding another way up (see QuestLog).
##
## The node sits on the floor against the lobby's back wall, facing along -Z,
## so the first shaft, on the left as you look at them, is toward +X.

const ACROSS: Array[float] = [4.5, 0.0, -4.5]
const WIDTH := 3.2
const HEIGHT := 3.9
const NOTICE := "The lifts are gone. All three shafts are plated over and welded shut. The order pasted on the steel says: WITHDRAWN FROM SERVICE. RESIDENTS ARE REMINDED THAT STAIRS EXIST."
const YELLOW := Color(0.62, 0.47, 0.12)


func _ready() -> void:
	var batch := MeshBatch.new()
	for i in ACROSS.size():
		_plate_over(batch, i)
	batch.build(self, "Plates")
	for i in ACROSS.size():
		_mark(i)
		var spot := Spot.new()
		spot.name = "SealedShaft%d" % (i + 1)
		spot.position = Vector3(ACROSS[i], 0.0, -1.1)
		add_child(spot)


## A steel surround with sheets welded across it, no two shafts alike.
func _plate_over(batch: MeshBatch, i: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 410 + i
	var x := ACROSS[i]
	var frame := MegablockKit.metal_panel(Color(0.34, 0.33, 0.3))
	var rust := MegablockKit.rusted_metal().duplicate() as StandardMaterial3D
	rust.albedo_color = Color(0.42, 0.36, 0.32)  # Years of soot on it.
	var weld := MegablockKit.flat(Color(0.2, 0.17, 0.15), 0.55, 0.7)
	for s: float in [-1.0, 1.0]:
		batch.box_at(frame, Vector3(0.28, HEIGHT, 0.34), Vector3(x + s * (WIDTH / 2.0 - 0.14), HEIGHT / 2.0, -0.17))
	batch.box_at(frame, Vector3(WIDTH, 0.4, 0.34), Vector3(x, HEIGHT - 0.2, -0.17), false)
	# Backing, so no gap between the sheets shows the wall.
	batch.box_at(MegablockKit.flat(Color(0.02, 0.02, 0.02)), Vector3(WIDTH - 0.5, HEIGHT - 0.4, 0.06), Vector3(x, (HEIGHT - 0.4) / 2.0, -0.05))
	var sheets := [[1.32, 0.66], [1.18, 1.86], [1.06, 2.92]]
	for row in sheets.size():
		var tall: float = sheets[row][0]
		var at := Vector3(x + rng.randf_range(-0.04, 0.04), sheets[row][1], -0.12 - 0.025 * (row % 2))
		var tilt := Basis(Vector3.BACK, rng.randf_range(-0.018, 0.018))
		var sheet: Material = rust if (row + i) % 3 != 1 else MegablockKit.metal_panel(Color(0.36, 0.38, 0.35))
		batch.box(sheet, Vector3(WIDTH - 0.34, tall, 0.05), Transform3D(tilt, at), false)
		# Bolts down each edge, and the bead of weld along the top.
		for s: float in [-1.0, 1.0]:
			for k in 4:
				var bolt := at + tilt * Vector3(s * (WIDTH / 2.0 - 0.28), lerpf(-tall / 2.0 + 0.12, tall / 2.0 - 0.12, k / 3.0), -0.035)
				batch.cylinder(weld, 0.032, 0.03, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), bolt), true, false, 6)
		for k in 14:
			var bead := at + tilt * Vector3(lerpf(-1.36, 1.36, k / 13.0) + rng.randf_range(-0.03, 0.03), tall / 2.0, -0.025)
			batch.box(weld, Vector3(0.13, rng.randf_range(0.02, 0.04), 0.025), Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.2, 0.2)), bead), false)
	# Two girders across the lot, and a chain for good measure.
	for s: float in [-1.0, 1.0]:
		var angle := s * (0.62 + 0.05 * i)
		if i == 1 or s < 0.0:
			batch.box(frame, Vector3(3.5, 0.17, 0.07), Transform3D(Basis(Vector3.BACK, angle), Vector3(x, 1.72, -0.24 - 0.04 * s)), false)
	batch.box_at(MegablockKit.hazard_stripes(), Vector3(WIDTH - 0.3, 0.24, 0.05), Vector3(x, 0.16, -0.21), false)


func _mark(i: int) -> void:
	var x := ACROSS[i]
	MegablockKit.wall_decal(self, "rust_streak", Vector3(x - 0.7, 2.5, -0.19), Vector2(0.7, 1.7), 180.0)
	# The lift's old number, and what's become of it, stencilled on the lintel.
	UnclaimedKit.words(self, "%d   SHAFT SEALED" % (i + 1), Vector3(x, HEIGHT - 0.2, -0.345), 180.0, 0.24, YELLOW, UnclaimedKit.STENCIL)
	_order(Vector3(x + [0.95, -0.95, 0.9][i], 1.62, -0.33), [-3.0, 2.0, 5.0][i])


## The order, typed on a sheet and pasted up.
func _order(at: Vector3, tilt: float) -> void:
	var sheet := Node3D.new()
	sheet.name = "Order"
	sheet.position = at
	sheet.rotation_degrees = Vector3(0.0, 180.0, tilt)
	add_child(sheet)
	var batch := MeshBatch.new()
	batch.box_at(MegablockKit.flat(UnclaimedKit.PAPER, 0.95), Vector3(0.46, 0.62, 0.006), Vector3.ZERO, false)
	batch.build(sheet, "Paper", false)
	UnclaimedKit.words(sheet, "昇降機", Vector3(0.0, 0.18, 0.006), 0.0, 0.13, UnclaimedKit.RED)
	var lines := UnclaimedKit.words(sheet, "WITHDRAWN\nFROM SERVICE\n\nRESIDENTS ARE\nREMINDED THAT\nSTAIRS EXIST", Vector3(0.0, -0.08, 0.006), 0.0, 0.042, UnclaimedKit.INK, UnclaimedKit.TYPED)
	lines.line_spacing = 14.0


## One of the shafts, to try or read.
class Spot extends Area3D:
	func _ready() -> void:
		monitoring = false
		var shape := BoxShape3D.new()
		shape.size = Vector3(2.6, 2.4, 1.8)
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position.y = 1.2
		add_child(collision)

	func prompt() -> String:
		return "[E] Read the order"

	func interact(player: Node) -> void:
		if player.has_signal("message"):
			player.emit_signal("message", NOTICE)
		var quests := player.get("quests") as QuestLog
		if quests:
			quests.set_stage("get_home", "find_way_up")
