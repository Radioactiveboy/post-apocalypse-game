class_name RideClutter
extends Node3D
## What gets bolted, hung and stood on RideSkyline's boxes, so they stop
## being boxes: balconies, air conditioners, pipes, fire escapes, tanks,
## masts. One mesh of each kind, put up as often as you like with add() and
## drawn in one go after finish().

enum Kind { BALCONY, WASHING, AIRCON, PIPES, STAIRS, DUCT, BLADE, TANK, PLANT, MAST, RAIL, AWNING }

## A window bay and a storey: CELL in ride_walls.gdshader.
const BAY := 2.7
const STOREY := 3.3

## What's on the signs, a letter each: strokes as middle x, y, width, height.
const GLYPHS: Array = [
	[[0.0, 0.42, 0.9, 0.09], [0.0, 0.0, 0.09, 0.85], [-0.3, -0.1, 0.09, 0.45], [0.3, -0.1, 0.09, 0.45], [0.0, -0.42, 0.7, 0.09]],
	[[-0.36, 0.0, 0.09, 0.9], [0.36, 0.0, 0.09, 0.9], [0.0, 0.42, 0.8, 0.09], [0.0, 0.05, 0.62, 0.09], [0.0, -0.42, 0.8, 0.09]],
	[[0.0, 0.3, 1.0, 0.09], [-0.12, -0.05, 0.09, 0.9], [0.22, -0.2, 0.5, 0.09], [0.42, -0.32, 0.09, 0.3]],
	[[0.0, 0.44, 0.5, 0.09], [0.0, 0.18, 0.95, 0.09], [-0.25, -0.18, 0.09, 0.55], [0.25, -0.18, 0.09, 0.55], [0.0, -0.18, 0.4, 0.09]],
]

var _where: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	name = "Clutter"
	_rng.seed = 5150


## One of `kind` at `frame`: on a wall, +Z sticks out of it and Y is up; on a
## roof, Y is up.
func add(kind: Kind, frame: Transform3D) -> void:
	if not _where.has(kind):
		_where[kind] = []
	_where[kind].append(frame)


## Covers a wall. `face` is the middle of its foot, +Z out of it; `span` and
## `tall` are the building's, so things sit square with its windows. `full`
## is how much of it is covered, from 0 to 1.
func dress(face: Transform3D, span: float, tall: float, full := 1.0) -> void:
	var bays := int(span / BAY / 2.0 - 0.4)
	var floors := int(tall / STOREY - 0.3)
	if bays < 1 or floors < 1:
		return
	# Some fronts have a stack of balconies, some a fire escape, all have pipes.
	var stairs := _rng.randi_range(-bays, bays - 1) if _rng.randf() < 0.45 * full and floors > 2 else 999
	var stack := _rng.randi_range(-bays, bays - 1) if _rng.randf() < 0.6 else 999
	for i in range(-bays, bays):
		var x := (i + 0.5) * BAY
		for j in floors:
			var spot := face * Transform3D(Basis.IDENTITY, Vector3(x, j * STOREY, 0.0))
			if i == stairs:
				if j < floors - 1:
					add(Kind.STAIRS, spot)
				continue
			var roll := _rng.randf() / maxf(full, 0.01)
			if j == 0:
				# Leaves the shop sign underneath alone.
				if roll < 0.3:
					add(Kind.AIRCON, spot)
			elif i == stack or roll < 0.1:
				add(Kind.BALCONY, spot)
				if _rng.randf() < 0.45:
					add(Kind.WASHING, spot)
			elif roll < 0.3:
				add(Kind.AIRCON, spot * Transform3D(Basis.IDENTITY, Vector3(_rng.randf_range(-0.5, 0.5), 0.0, 0.0)))
			elif roll < 0.36:
				add(Kind.AWNING, spot)
	for k in maxi(1, int(span / 11.0)):
		var x := _rng.randi_range(-bays, bays) * BAY
		for j in floors:
			add(Kind.PIPES, face * Transform3D(Basis.IDENTITY, Vector3(x, j * STOREY, 0.0)))
	if _rng.randf() < 0.4 * full:
		var x := (_rng.randi_range(-bays, bays - 1) + 0.5) * BAY
		for j in range(1, floors):
			add(Kind.DUCT, face * Transform3D(Basis.IDENTITY, Vector3(x, j * STOREY, 0.0)))
	if _rng.randf() < 0.55 * full and floors > 2:
		add(Kind.BLADE, face * Transform3D(Basis.IDENTITY, Vector3((-1.0 if _rng.randf() < 0.5 else 1.0) * (span / 2.0 - 0.6), STOREY * _rng.randi_range(1, floors - 2), 0.0)))


## Stands things about on a roof `size` across, `at` its middle.
func top_off(at: Transform3D, size: Vector2, count: int) -> void:
	for i in count:
		var kind: Kind = [Kind.TANK, Kind.PLANT, Kind.MAST, Kind.PLANT, Kind.MAST][_rng.randi() % 5]
		var spot := Vector3(_rng.randf_range(-0.38, 0.38) * size.x, 0.0, _rng.randf_range(-0.38, 0.38) * size.y)
		add(kind, at * Transform3D(Basis(Vector3.UP, _rng.randi_range(0, 3) * PI / 2.0), spot))
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI / 2.0)
		var long := size.x if side % 2 == 0 else size.y
		var out := (size.y if side % 2 == 0 else size.x) / 2.0 - 0.2
		add(Kind.RAIL, at * Transform3D(turn, turn * Vector3(0.0, 0.0, out)) * Transform3D(Basis.from_scale(Vector3(long / 6.0, 1.0, 1.0)), Vector3.ZERO))


func finish() -> void:
	for kind: int in _where:
		var spots: Array = _where[kind]
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = _mesh_of(kind)
		many.instance_count = spots.size()
		for i in spots.size():
			many.set_instance_transform(i, spots[i])
		var node := MultiMeshInstance3D.new()
		node.name = String(Kind.keys()[kind]).capitalize()
		node.multimesh = many
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


func _mesh_of(kind: Kind) -> Mesh:
	var batch := MeshBatch.new()
	var iron := MegablockKit.metal_panel(Color(0.3, 0.27, 0.24))
	var rust := MegablockKit.rusted_metal()
	var concrete := MegablockKit.concrete()
	var dark := MegablockKit.flat(Color(0.03, 0.028, 0.026))
	match kind:
		Kind.BALCONY:
			batch.box(concrete, Vector3(2.5, 0.16, 1.3), _put(0.0, 0.2, 0.65), false)
			batch.box(rust, Vector3(2.5, 0.06, 0.06), _put(0.0, 1.3, 1.27), false)
			for k in 9:
				batch.box(iron, Vector3(0.035, 1.05, 0.035), _put(-1.22 + k * 0.305, 0.78, 1.27), false)
			for s: float in [-1.0, 1.0]:
				batch.box(rust, Vector3(0.05, 0.05, 1.3), _put(s * 1.22, 1.3, 0.65), false)
				batch.box(iron, Vector3(0.03, 1.0, 1.25), _put(s * 1.22, 0.78, 0.65), false)
				batch.rod(rust, 0.05, Vector3(s * 1.0, -0.6, 0.0), Vector3(s * 1.0, 0.12, 1.0))
			batch.bevel_box(MegablockKit.flat(Color(0.2, 0.13, 0.08)), Vector3(0.6, 0.5, 0.4), _put(-0.8, 0.53, 0.8), 0.04, false)
			batch.cylinder(MegablockKit.flat(Color(0.09, 0.13, 0.06)), 0.22, 0.7, _put(0.75, 0.63, 0.9), true, false, 7)
		Kind.WASHING:
			batch.rod(dark, 0.012, Vector3(-1.2, 2.25, 1.2), Vector3(1.2, 2.25, 1.2))
			for k in 5:
				var cloth: Color = [Color(0.42, 0.36, 0.28), Color(0.35, 0.1, 0.06), Color(0.16, 0.22, 0.25), Color(0.45, 0.42, 0.36), Color(0.33, 0.23, 0.08)][k]
				var long: float = [0.9, 0.6, 0.75, 0.5, 0.85][k]
				batch.box(MegablockKit.flat(cloth), Vector3(0.36, long, 0.02), Transform3D(Basis(Vector3.RIGHT, 0.05 * (k % 3 - 1)), Vector3(-0.95 + k * 0.47, 2.24 - long / 2.0, 1.2)), false)
		Kind.AIRCON:
			batch.bevel_box(MegablockKit.flat(Color(0.34, 0.31, 0.26), 0.7), Vector3(0.95, 0.66, 0.42), _put(0.0, 0.5, 0.3), 0.04, false)
			batch.cylinder(dark, 0.25, 0.03, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(-0.12, 0.5, 0.52)), true, false, 14)
			for k in 4:
				batch.box(iron, Vector3(0.52, 0.02, 0.02), Transform3D(Basis(Vector3.BACK, k * PI / 4.0), Vector3(-0.12, 0.5, 0.545)), false)
			for s: float in [-1.0, 1.0]:
				batch.rod(rust, 0.025, Vector3(s * 0.38, 0.0, 0.0), Vector3(s * 0.38, 0.17, 0.5))
			batch.rod(dark, 0.02, Vector3(0.42, 0.3, 0.1), Vector3(0.5, -1.6, 0.04))
		Kind.PIPES:
			for k in 3:
				var fat: float = [0.11, 0.06, 0.08][k]
				batch.rod(rust if k != 1 else iron, fat, Vector3(-0.26 + k * 0.25, 0.0, 0.16), Vector3(-0.26 + k * 0.25, STOREY, 0.16))
			batch.box(iron, Vector3(0.75, 0.09, 0.2), _put(0.0, 1.0, 0.12), false)
			batch.cylinder(rust, 0.17, 0.12, _put(-0.26, 2.4, 0.16), true, false, 10)
		Kind.STAIRS:
			# A landing and the flight up to the next one.
			batch.box(MegablockKit.floor_grate(), Vector3(2.6, 0.06, 1.2), _put(0.0, 0.1, 0.7), false)
			for y: float in [0.65, 1.15]:
				batch.box(rust, Vector3(2.6, 0.04, 0.04), _put(0.0, y, 1.3), false)
			for k in 5:
				batch.box(rust, Vector3(0.04, 1.1, 0.04), _put(-1.28 + k * 0.64, 0.65, 1.3), false)
			for z: float in [0.75, 1.25]:
				batch.rod(iron, 0.05, Vector3(-1.05, 0.12, z), Vector3(1.05, STOREY + 0.1, z))
			for k in 9:
				batch.box(iron, Vector3(0.26, 0.03, 0.5), _put(-0.95 + k * 0.235, 0.35 + k * 0.355, 1.0), false)
			for s: float in [-1.0, 1.0]:
				batch.box(iron, Vector3(0.07, STOREY, 0.07), _put(s * 1.3, STOREY / 2.0, 1.28), false)
		Kind.DUCT:
			batch.box(iron, Vector3(0.9, STOREY - 0.12, 0.6), _put(0.0, STOREY / 2.0, 0.34), false)
			batch.box(rust, Vector3(1.0, 0.12, 0.7), _put(0.0, STOREY - 0.06, 0.34), false)
			for s: float in [-1.0, 1.0]:
				batch.rod(rust, 0.03, Vector3(-0.44, 0.2 if s < 0.0 else STOREY - 0.3, 0.65), Vector3(0.44, STOREY - 0.3 if s < 0.0 else 0.2, 0.65))
		Kind.BLADE:
			# A sign sticking out of the wall, in nobody's alphabet from here.
			batch.box(dark, Vector3(0.3, 5.4, 1.5), _put(0.0, 1.6, 1.15), false)
			for y: float in [-0.7, 3.9]:
				batch.box(rust, Vector3(0.1, 0.12, 0.5), _put(0.0, y, 0.2), false)
			for s: float in [-1.0, 1.0]:
				var light := MegablockKit.glow(Color(1.0, 0.3, 0.12) if s < 0.0 else Color(0.3, 0.9, 0.82), 2.6)
				for y: float in [-0.95, 4.15]:
					batch.box(light, Vector3(0.05, 0.06, 1.3), _put(s * 0.17, y, 1.15), false)
				for k in 4:
					for bar: Array in GLYPHS[k]:
						batch.box(light, Vector3(0.04, bar[3], bar[2]), _put(s * 0.17, 3.45 - k * 1.22 + float(bar[1]), 1.15 + float(bar[0]) * -s), false)
		Kind.TANK:
			batch.cylinder(rust, 1.5, 2.6, _put(0.0, 3.2, 0.0), true, false, 18)
			batch.cylinder(iron, 1.56, 0.14, _put(0.0, 2.5, 0.0), true, false, 18)
			batch.cylinder(iron, 1.56, 0.14, _put(0.0, 3.9, 0.0), true, false, 18)
			batch.cylinder(iron, 0.5, 0.3, _put(0.0, 4.6, 0.0), true, false, 12)
			for s: float in [-1.0, 1.0]:
				for n: float in [-1.0, 1.0]:
					batch.box(rust, Vector3(0.16, 1.95, 0.16), _put(s, 0.97, n), false)
				batch.rod(iron, 0.04, Vector3(s, 0.2, -1.0), Vector3(s, 1.8, 1.0))
				batch.rod(iron, 0.04, Vector3(-1.0, 0.2, s), Vector3(1.0, 1.8, s))
			batch.rod(rust, 0.12, Vector3(0.4, 0.0, 0.4), Vector3(0.4, 2.0, 0.4))
		Kind.PLANT:
			batch.bevel_box(iron, Vector3(3.4, 1.7, 2.2), _put(0.0, 0.95, 0.0), 0.08, false)
			for s: float in [-1.0, 1.0]:
				batch.cylinder(rust, 0.72, 0.35, _put(s * 0.82, 1.95, 0.0), true, false, 16)
				batch.cylinder(dark, 0.6, 0.02, _put(s * 0.82, 2.14, 0.0), true, false, 16)
				for k in 7:
					batch.box(dark, Vector3(2.9, 0.09, 0.03), _put(0.0, 0.4 + k * 0.18, s * 1.11), false)
			batch.rod(rust, 0.18, Vector3(1.7, 0.6, 0.4), Vector3(3.2, 0.6, 0.4))
			batch.rod(rust, 0.18, Vector3(3.2, 0.0, 0.4), Vector3(3.2, 2.9, 0.4), true)
		Kind.MAST:
			for s: float in [-1.0, 1.0]:
				for n: float in [-1.0, 1.0]:
					batch.rod(rust, 0.05, Vector3(s * 0.4, 0.0, n * 0.4), Vector3(s * 0.12, 8.0, n * 0.12))
			for k in 7:
				var wide := 0.38 - k * 0.04
				batch.rod(rust, 0.03, Vector3(-wide, 0.4 + k * 1.1, wide), Vector3(wide, 1.5 + k * 1.1, wide))
				batch.rod(rust, 0.03, Vector3(wide, 0.4 + k * 1.1, -wide), Vector3(-wide, 1.5 + k * 1.1, -wide))
			batch.rod(iron, 0.03, Vector3(0.0, 8.0, 0.0), Vector3(0.0, 11.5, 0.0))
			for k in 3:
				batch.box(iron, Vector3(1.5 - k * 0.3, 0.05, 0.05), _put(0.0, 8.7 + k * 0.7, 0.0), false)
			batch.cylinder(MegablockKit.flat(Color(0.3, 0.28, 0.25), 0.6), 0.75, 0.12, Transform3D(Basis(Vector3.RIGHT, 1.1), Vector3(0.0, 5.0, 0.6)), true, false, 16)
			batch.box(MegablockKit.glow(Color(1.0, 0.08, 0.04), 6.0), Vector3.ONE * 0.2, _put(0.0, 11.6, 0.0), false)
		Kind.RAIL:
			# Six metres; stretched to fit.
			for y: float in [0.55, 1.05]:
				batch.box(rust, Vector3(6.0, 0.05, 0.05), _put(0.0, y, 0.0), false)
			for k in 5:
				batch.box(rust, Vector3(0.05, 1.05, 0.05), _put(-3.0 + k * 1.5, 0.52, 0.0), false)
		Kind.AWNING:
			batch.box(rust, Vector3(2.0, 0.04, 0.9), Transform3D(Basis(Vector3.RIGHT, 0.45), Vector3(0.0, 2.75, 0.42)), false)
			for s: float in [-1.0, 1.0]:
				batch.rod(iron, 0.02, Vector3(s * 0.9, 2.1, 0.0), Vector3(s * 0.9, 2.55, 0.8))
	var bench := Node3D.new()
	var mesh := batch.build(bench, "Part", false).mesh
	bench.free()
	return mesh


static func _put(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))
