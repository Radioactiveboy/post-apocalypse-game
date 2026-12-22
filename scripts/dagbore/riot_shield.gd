class_name RiotShield
extends Node3D
## Dagbore's riot shield: a curved slab of blackened iron with a bronze rim,
## a barred window to look through, the bull on the front and a lamp bar
## across the top. Built round its grip: +Z out of the face, +Y up.

const TOP := 0.52
const BOTTOM := -0.76
const HALF_WIDTH := 0.35
## How tightly it curves round him (m).
const CURVE := 0.55
const THICKNESS := 0.022
const COLUMNS := 16
## The window: from, to (height) and how far to each side.
const WINDOW := Vector2(0.17, 0.36)
const WINDOW_SHARE := 0.625
## How far the corners are cut.
const CORNER := 0.13


func _ready() -> void:
	var plate := SecurityArmour.part("plate", "dagbore")
	var faces := SurfaceTool.new()
	faces.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array[float] = [BOTTOM, BOTTOM + CORNER * 0.4, BOTTOM + CORNER, -0.4, -0.1, WINDOW.x, WINDOW.y, TOP - CORNER, TOP - CORNER * 0.4, TOP]
	for i in rows.size() - 1:
		for k in COLUMNS:
			var from := k * 2.0 / COLUMNS - 1.0
			var to := (k + 1) * 2.0 / COLUMNS - 1.0
			if is_equal_approx(rows[i], WINDOW.x) and absf((from + to) / 2.0) < WINDOW_SHARE:
				continue
			for back: bool in [false, true]:
				_quad(faces, [_on(from, rows[i], back), _on(to, rows[i], back), _on(to, rows[i + 1], back), _on(from, rows[i + 1], back)], back)
	faces.generate_normals()
	var shell := MeshInstance3D.new()
	shell.name = "Shell"
	shell.mesh = faces.commit()
	shell.material_override = plate
	add_child(shell)

	var batch := MeshBatch.new()
	var bronze := DagboreEmblem.bronze()
	var dark := MegablockKit.flat(Color(0.06, 0.055, 0.05), 0.5, 0.4)
	# The rim, right round.
	var rim: Array[Vector3] = []
	for k in COLUMNS + 1:
		rim.append(_on(k * 2.0 / COLUMNS - 1.0, BOTTOM, false))
	for i in range(1, rows.size()):
		rim.append(_on(1.0, rows[i], false))
	for k in range(COLUMNS - 1, -1, -1):
		rim.append(_on(k * 2.0 / COLUMNS - 1.0, TOP, false))
	for i in range(rows.size() - 2, 0, -1):
		rim.append(_on(-1.0, rows[i], false))
	for i in rim.size():
		batch.rod(bronze, 0.016, rim[i], rim[(i + 1) % rim.size()], true)
	# The window: smoked glass, a frame, and bars down it.
	var steps := roundi(COLUMNS * WINDOW_SHARE / 2.0) * 2
	for k in steps:
		var from := (k * 2.0 / steps - 1.0) * WINDOW_SHARE
		var to := ((k + 1) * 2.0 / steps - 1.0) * WINDOW_SHARE
		for y: float in [WINDOW.x, WINDOW.y]:
			batch.rod(dark, 0.014, _on(from, y, false), _on(to, y, false), true)
		var middle := (_on(from, WINDOW.x, true) + _on(to, WINDOW.y, true)) / 2.0
		batch.box(FurnitureKit.glass(), Vector3(_on(from, 0.0, true).distance_to(_on(to, 0.0, true)), WINDOW.y - WINDOW.x, 0.004), Transform3D(Basis(Vector3.UP, (from + to) / 2.0 * HALF_WIDTH / CURVE), middle), false)
	for k in 5:
		var u := (k / 2.0 - 1.0) * WINDOW_SHARE
		batch.rod(dark, 0.011, _on(u, WINDOW.x, false), _on(u, WINDOW.y, false))
	# Two ribs across it, bolted, and the lamp bar over the window.
	for y: float in [-0.52, 0.08]:
		for k in COLUMNS:
			var from := (k * 2.0 / COLUMNS - 1.0) * 0.94
			var to := ((k + 1) * 2.0 / COLUMNS - 1.0) * 0.94
			batch.rod(bronze if y < 0.0 else dark, 0.013, _on(from, y, false), _on(to, y, false), true)
		for u: float in [-0.84, 0.84]:
			batch.cylinder(DagboreEmblem.horn_bronze(), 0.02, 0.03, Transform3D(Basis(Vector3.UP, u * HALF_WIDTH / CURVE) * Basis(Vector3.RIGHT, PI / 2.0), _on(u, y, false)), true, false, 8)
	for k in 6:
		var from := (k / 3.0 - 1.0) * 0.4
		batch.rod(MegablockKit.glow(DagboreEmblem.EMBER, 1.3), 0.009, _on(from, 0.43, false) + Vector3(0, 0, 0.006), _on(from + 0.4 / 3.0, 0.43, false) + Vector3(0, 0, 0.006), true)
	# The grip and the forearm pad behind.
	batch.box(dark, Vector3(0.05, 0.2, 0.03), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.1)), false)
	batch.box(dark, Vector3(0.34, 0.09, 0.025), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.045)), false)
	batch.build(self, "Fittings")
	DagboreEmblem.relief(self, Vector3(0.0, -0.21, 0.012), 0.19)


## A point on the shield: `u` across (-1 to 1), `y` up, on its face or back.
func _on(u: float, y: float, back: bool) -> Vector3:
	var short := maxf(maxf(y - (TOP - CORNER), (BOTTOM + CORNER) - y), 0.0) / CORNER
	var half := HALF_WIDTH - CORNER * (1.0 - sqrt(1.0 - short * short * 0.92))
	var angle := u * half / CURVE
	var radius := CURVE - (THICKNESS if back else 0.0)
	return Vector3(sin(angle) * radius, y, cos(angle) * radius - CURVE)


func _quad(tool: SurfaceTool, p: Array[Vector3], back: bool) -> void:
	# Front faces wind clockwise.
	for i: int in ([0, 1, 2, 0, 2, 3] if back else [0, 2, 1, 0, 3, 2]):
		tool.set_smooth_group(1 if back else 0)
		tool.set_color(Color.WHITE)
		tool.add_vertex(p[i])
