class_name GalleryIron
extends RefCounted
## The metal along the Floor 1 and Floor 2 galleries. Tower draws the railing, the corner
## ducts and the riser pipes as plain shapes, alike on every floor; this goes
## round the ones up here, where you walk right past them: rust, flanges,
## bolts, seams, and what people have tied and welded on. Floor 2's has the
## Kings' crown on it too (`kings`).
##
## Built in a side's frame with y 0 the gallery floor. None of it is solid: it
## stays inside what's solid already (SecondFloor).

const RAIL_Z := SecondFloor.EDGE_Z + 0.08
const RAIL_TOP := 1.1
const DUCT := SecondFloor.EDGE_Z + 0.4
const DUCT_HALF := 0.7
const TAPE: Array[Color] = [Color(0.36, 0.05, 0.04), Color(0.32, 0.26, 0.16), Color(0.1, 0.1, 0.1)]


static func dress(root: Node3D, side: int, kings := true, reach := 60.0) -> void:
	var tall := SecondFloor.UPPER_Y - SecondFloor.FLOOR_Y
	var rng := RandomNumberGenerator.new()
	rng.seed = (3300 if kings else 3100) + side
	# In thirds, for the web renderer's limit on lights per mesh.
	var half := SecondFloor.EDGE_Z
	for third in 3:
		var batch := MeshBatch.new()
		for k in 4:
			_bay(batch, -half + (third * 4 + k) * 3.0, rng)
		if third == 2:
			_duct(batch, tall)
			for pipe: Array in [[9.5, SecondFloor.FACADE_Z - 0.3, 0.18], [10.0, SecondFloor.FACADE_Z - 0.25, 0.12]]:
				_pipe(batch, Vector3(pipe[0], 0.0, pipe[1]), pipe[2], tall)
		elif third == 1 or side == 0:
			var x := -6.5 + side * 1.5
			if (third == 0) == (x < -6.0):
				_pipe(batch, Vector3(x, 0.0, SecondFloor.FACADE_Z - 0.5), 0.35, tall)
		batch.build(root, "Iron%d" % third, false).visibility_range_end = reach
	if not kings:
		return
	MegablockKit.wall_decal(root, "kings_crown", Vector3(DUCT - DUCT_HALF - 0.05, 1.75, DUCT), Vector2(0.95, 0.86), -90.0)


## Three metres of railing, from the post at `x`.
static func _bay(batch: MeshBatch, x: float, rng: RandomNumberGenerator) -> void:
	var rust := FloorGrime.iron()
	var dark := FloorGrime.iron(Color(0.36, 0.33, 0.31))
	var bolt := FurnitureKit.bright_metal()
	# The post: boxed in, on a plate bolted to the slab, with a cap.
	batch.bevel_box(dark, Vector3(0.105, RAIL_TOP + 0.02, 0.105), _at(Vector3(x, RAIL_TOP / 2.0, RAIL_Z)), 0.012, false)
	batch.bevel_box(rust, Vector3(0.24, 0.025, 0.2), _at(Vector3(x, 0.02, RAIL_Z + 0.03)), 0.006, false)
	for s: float in [-1.0, 1.0]:
		batch.cylinder(bolt, 0.014, 0.03, _at(Vector3(x + s * 0.09, 0.04, RAIL_Z + 0.1)), true, false, 6)
	batch.bevel_box(rust, Vector3(0.15, 0.03, 0.15), _at(Vector3(x, RAIL_TOP + 0.055, RAIL_Z)), 0.01, false)
	# The handrail: a pipe over the flat bar, rubbed bare where people lean.
	var from := Vector3(x, RAIL_TOP + 0.045, RAIL_Z)
	var to := from + Vector3.RIGHT * 3.0
	batch.box(dark, Vector3(3.0, 0.085, 0.112), _at((from + to) / 2.0 + Vector3.DOWN * 0.045), false)
	batch.cylinder(rust, 0.042, 3.0, Transform3D(Basis(Vector3.BACK, PI / 2.0), (from + to) / 2.0), false, false, 10)
	var bare := x + rng.randf_range(0.5, 1.8)
	batch.rod(FloorGrime.iron(Color(1.0, 0.95, 0.9)), 0.0435, Vector3(bare, from.y, RAIL_Z), Vector3(bare + rng.randf_range(0.5, 1.1), from.y, RAIL_Z))
	batch.cylinder(dark, 0.052, 0.07, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(x + 1.5, from.y, RAIL_Z)), true, false, 10)
	# A bar halfway up holding the wire on, and a kick board.
	batch.rod(dark, 0.016, Vector3(x, 0.6, RAIL_Z + 0.02), Vector3(x + 3.0, 0.6 + rng.randf_range(-0.03, 0.03), RAIL_Z + 0.02))
	batch.box(rust, Vector3(2.86, 0.16, 0.018), _at(Vector3(x + 1.5, 0.1, RAIL_Z + 0.035)), false)
	for n in 5:
		batch.box(bolt, Vector3(0.022, 0.022, 0.012), _at(Vector3(x + 0.3 + n * 0.6, 0.13, RAIL_Z + 0.048)), false)
	for n in 3:
		batch.rod(dark, 0.006, Vector3(x + 0.05 + n * 1.45, 0.62, RAIL_Z), Vector3(x + 0.05 + n * 1.45, 1.06, RAIL_Z))
	match rng.randi() % 5:
		0:  # A sheet of something welded over a hole in the wire.
			var wide := rng.randf_range(0.7, 1.3)
			var turn := Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.05, 0.05)), Vector3(x + rng.randf_range(0.9, 2.0), 0.6, RAIL_Z + 0.05))
			batch.box(GrimeMaterials.container_metal(Color(0.5, 0.3, 0.24)), Vector3(wide, 0.72, 0.015), turn, false)
			for s: float in [-1.0, 1.0]:
				for y: float in [-0.31, 0.31]:
					batch.cylinder(bolt, 0.018, 0.02, turn * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(s * (wide / 2.0 - 0.06), y, 0.012)), true, false, 6)
		1, 2:  # Tape and rag round the rail, in somebody's colours.
			var at := x + rng.randf_range(0.4, 2.4)
			var tint := TAPE[rng.randi() % TAPE.size()]
			for n in 5:
				batch.cylinder(FurnitureKit.cloth(tint), 0.05 + 0.004 * (n % 2), 0.06, Transform3D(Basis(Vector3.BACK, PI / 2.0 + rng.randf_range(-0.12, 0.12)), Vector3(at + n * 0.055, from.y, RAIL_Z)), true, false, 9)
			batch.box(FurnitureKit.cloth(tint), Vector3(0.07, 0.34, 0.008), Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.2, 0.2)), Vector3(at + 0.1, from.y - 0.2, RAIL_Z + 0.065)), false)
		3:  # Rebar where the wire gave out.
			for n in 6:
				var foot := x + 0.7 + n * 0.22
				batch.rod(rust, 0.011, Vector3(foot, 0.08, RAIL_Z + 0.03), Vector3(foot + rng.randf_range(-0.09, 0.09), 1.08, RAIL_Z + 0.03))


## The corner duct: sheet steel in sections, on angle iron.
static func _duct(batch: MeshBatch, tall: float) -> void:
	var dark := FloorGrime.iron(Color(0.36, 0.33, 0.31))
	var rust := FloorGrime.iron(Color(0.7, 0.6, 0.52))
	var skin := MegablockKit.metal_panel(Color(0.3, 0.32, 0.29))
	var bolt := FurnitureKit.bright_metal()
	var middle := Vector3(DUCT, 0.0, DUCT)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			batch.box(dark, Vector3(0.13, tall, 0.13), _at(middle + Vector3(x * (DUCT_HALF - 0.035), tall / 2.0, z * (DUCT_HALF - 0.035))), false)
	batch.box(rust, Vector3(DUCT_HALF * 2.0 + 0.12, 0.26, DUCT_HALF * 2.0 + 0.12), _at(middle + Vector3.UP * 0.13), false)
	for quarter in 4:
		var face := Transform3D(Basis(Vector3.UP, quarter * PI / 2.0), middle) * _at(Vector3(0.0, 0.0, DUCT_HALF))
		for y: float in [1.2, 2.3, tall - 0.06]:
			batch.box(dark, Vector3(DUCT_HALF * 2.0, 0.1, 0.05), face * _at(Vector3(0.0, y, 0.015)), false)
			for n in 5:
				batch.cylinder(bolt, 0.02, 0.03, face * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(-0.52 + n * 0.26, y, 0.045)), true, false, 6)
		# Panels between: beaten steel, or louvres low down on every other face.
		for n in 3:
			var y: float = [0.7, 1.75, 2.85][n]
			if n == 0 and quarter % 2 == 0:
				batch.box(MegablockKit.flat(Color(0.015, 0.014, 0.013)), Vector3(1.0, 0.74, 0.01), face * _at(Vector3(0.0, y, 0.006)), false)
				for slat in 7:
					batch.box(rust, Vector3(1.0, 0.085, 0.012), face * Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(0.0, y - 0.31 + slat * 0.104, 0.03)), false)
				continue
			batch.bevel_box(skin if n != 2 else rust, Vector3(1.12, 0.84, 0.03), face * _at(Vector3(0.0, y, 0.012)), 0.014, false)
			batch.box(dark, Vector3(1.0, 0.02, 0.012), face * Transform3D(Basis(Vector3.BACK, 0.68), Vector3(0.0, y, 0.03)), false)
			batch.box(dark, Vector3(1.0, 0.02, 0.012), face * Transform3D(Basis(Vector3.BACK, -0.68), Vector3(0.0, y, 0.03)), false)


## Collars, bolts and clamps up a pipe.
static func _pipe(batch: MeshBatch, foot: Vector3, radius: float, tall: float) -> void:
	var dark := FloorGrime.iron(Color(0.36, 0.33, 0.31))
	var bolt := FurnitureKit.bright_metal()
	var big := radius > 0.3
	batch.cylinder(dark, radius * 1.35, 0.07, _at(foot + Vector3.UP * 0.035), true, false, 18)
	for y: float in ([0.95, 2.35] if big else [0.8, 2.1]):
		for gap: float in [-1.0, 1.0]:
			batch.cylinder(dark, radius * 1.22, 0.05, _at(foot + Vector3.UP * (y + gap * 0.034)), true, false, 18)
		for n in (10 if big else 6):
			var a := TAU * n / (10.0 if big else 6.0)
			batch.cylinder(bolt, 0.017 if big else 0.011, 0.15, _at(foot + Vector3(cos(a) * radius * 1.12, y, sin(a) * radius * 1.12)), true, false, 6)
	# A strap back to the wall.
	batch.cylinder(FloorGrime.iron(), radius * 1.06, 0.09, _at(foot + Vector3.UP * 1.65), false, false, 18)
	batch.box(FloorGrime.iron(), Vector3(radius * 2.0 + 0.24, 0.09, 0.05), _at(Vector3(foot.x, 1.65, SecondFloor.FACADE_Z - 0.05)), false)
	if big:
		# Leaking at the seam, patched with a sleeve and a pair of clips.
		batch.cylinder(MegablockKit.metal_panel(Color(0.34, 0.36, 0.33)), radius * 1.05, 0.5, _at(foot + Vector3.UP * 0.42), false, false, 18)
		for y: float in [0.2, 0.64]:
			batch.cylinder(bolt, radius * 1.075, 0.025, _at(foot + Vector3.UP * y), false, false, 18)


static func _at(pos: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, pos)
