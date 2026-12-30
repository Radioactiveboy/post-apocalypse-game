class_name UnclaimedThings
extends RefCounted
## What dead hands had on them (UnclaimedFiles), built in code out of worn
## iron, brass, leather and paper. Each stands or leans on the origin, up to
## about a metre across, facing +Z; scale it to suit. Colours are painted into
## the vertices, so each is one mesh of a surface or two.

const PAPERS := "res://assets/unclaimed/papers.png"
## Which cell of papers.png a thing is printed on, and its size.
const SHEETS := {
	"letter": [0, Vector2(0.78, 0.78)], "postcard": [1, Vector2(0.95, 0.66)], "permit": [2, Vector2(0.86, 0.6)],
	"route_map": [3, Vector2(0.86, 0.86)], "photograph": [4, Vector2(0.66, 0.8)], "notebook": [5, Vector2(0.62, 0.82)],
	"marked_card": [6, Vector2(0.56, 0.82)],
}
const TIN_LABEL := 7

const IRON := Color(0.2, 0.18, 0.17)
const STEEL := Color(0.42, 0.41, 0.39)
const BRASS := Color(0.55, 0.38, 0.15)
const RUST := Color(0.3, 0.13, 0.06)
const LEATHER := Color(0.2, 0.11, 0.06)
const CANVAS := Color(0.36, 0.31, 0.22)
const BONE := Color(0.66, 0.6, 0.48)
const SOOT := Color(0.06, 0.05, 0.045)

static var _made := {}


static func make(id: String) -> MeshInstance3D:
	var thing := MeshInstance3D.new()
	thing.name = id.to_pascal_case()
	thing.mesh = mesh(id)
	return thing


static func mesh(id: String) -> ArrayMesh:
	if not _made.has(id):
		var batch := MeshBatch.new()
		var picture: Array = []
		if SHEETS.has(id):
			picture = _paper(batch, id)
		else:
			(UnclaimedThings as GDScript).call("_" + id, batch)
		_made[id] = _painted(batch, picture)
	return _made[id]


## A batch as one worn-looking mesh of two surfaces, for UnclaimedKit.
static func painted(batch: MeshBatch) -> ArrayMesh:
	return _painted(batch, [])


## The batch as two surfaces, matt and metal, each part's colour in its
## vertices, and then its picture if it has one.
static func _painted(batch: MeshBatch, picture: Array) -> ArrayMesh:
	var holder := Node3D.new()
	var built := batch.build(holder, "Thing").mesh as ArrayMesh
	var result := ArrayMesh.new()
	for metal: bool in [false, true]:
		var points := PackedVector3Array()
		var normals := PackedVector3Array()
		var colors := PackedColorArray()
		for surface in built.get_surface_count():
			var made := built.surface_get_material(surface) as StandardMaterial3D
			if (made.metallic > 0.3) != metal:
				continue
			var arrays := built.surface_get_arrays(surface)
			points.append_array(arrays[Mesh.ARRAY_VERTEX])
			normals.append_array(arrays[Mesh.ARRAY_NORMAL])
			var paint := PackedColorArray()
			paint.resize((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
			paint.fill(made.albedo_color)
			colors.append_array(paint)
		if points.is_empty():
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		result.surface_set_material(result.get_surface_count() - 1, _worn(metal))
	if not picture.is_empty():
		var sheet := MeshBatch.new()
		sheet.quad_from_sheet(papers(), picture[0], picture[1], picture[2])
		var face := sheet.build(holder, "Picture").mesh as ArrayMesh
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, face.surface_get_arrays(0))
		result.surface_set_material(result.get_surface_count() - 1, papers())
	holder.free()
	return result


## Old metal or old anything else: blotched, scratched and handled.
static func _worn(metal: bool) -> StandardMaterial3D:
	var key := "worn_%s" % metal
	if not _made.has(key):
		var noise := FastNoiseLite.new()
		noise.seed = 4 if metal else 9
		noise.frequency = 0.03
		noise.fractal_octaves = 5
		noise.fractal_gain = 0.62
		var ramp := Gradient.new()
		ramp.set_color(0, Color(0.36, 0.3, 0.26))
		ramp.set_color(1, Color(1.0, 0.98, 0.95))
		ramp.add_point(0.45, Color(0.78, 0.73, 0.68))
		var blotches := NoiseTexture2D.new()
		blotches.width = 256
		blotches.height = 256
		blotches.seamless = true
		blotches.noise = noise
		blotches.color_ramp = ramp
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.albedo_texture = blotches
		material.uv1_triplanar = true
		material.uv1_scale = Vector3.ONE * 1.6
		material.roughness = 0.5 if metal else 0.92
		material.metallic = 0.45 if metal else 0.0
		_made[key] = material
	return _made[key]


static func papers() -> StandardMaterial3D:
	if not _made.has("papers"):
		var material := StandardMaterial3D.new()
		material.albedo_texture = load(PAPERS)
		material.albedo_color = Color(0.8, 0.77, 0.72)
		material.roughness = 0.95
		_made["papers"] = material
	return _made["papers"]


static func paper_uv(cell: int) -> Rect2:
	return Rect2((cell % 4) / 4.0, (cell / 4) / 2.0, 0.25, 0.5)


# --- Shapes -----------------------------------------------------------------------

static func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))


static func _dull(color: Color) -> Material:
	return MegablockKit.flat(color, 0.95)


static func _metal(color: Color) -> Material:
	return MegablockKit.flat(color, 0.5, 0.8)


static func _ball(batch: MeshBatch, material: Material, centre: Vector3, radii: Vector3, turn := Basis.IDENTITY, sides := 16) -> void:
	var profile := PackedVector2Array()
	for i in 10:
		var a := deg_to_rad(i * 20.0)
		profile.append(Vector2(maxf(sin(a), 0.0001), -cos(a)))
	batch.lathe(material, profile, Transform3D(turn * Basis.from_scale(radii), centre), sides)


static func _turned(batch: MeshBatch, material: Material, points: Array, xform := Transform3D.IDENTITY, sides := 22) -> void:
	batch.lathe(material, PackedVector2Array(points), xform, sides)


## A bent rod with round joints.
static func _wire(batch: MeshBatch, material: Material, radius: float, points: Array[Vector3]) -> void:
	for i in range(1, points.size()):
		batch.rod(material, radius, points[i - 1], points[i], true)
		if i < points.size() - 1:
			_ball(batch, material, points[i], Vector3.ONE * radius, Basis.IDENTITY, 8)


## A ring of `radius` standing up, facing +Z of `xform`.
static func _hoop(batch: MeshBatch, material: Material, radius: float, thick: float, xform: Transform3D, from := 0.0, to := TAU, sides := 22) -> void:
	var points: Array[Vector3] = []
	for i in sides + 1:
		var a := lerpf(from, to, float(i) / sides)
		points.append(xform * Vector3(cos(a) * radius, sin(a) * radius, 0.0))
	_wire(batch, material, thick, points)


static func _facing() -> Basis:
	return Basis(Vector3.RIGHT, PI / 2.0)


## A small easel of bent wire for what won't stand by itself.
static func _easel(batch: MeshBatch, wide := 0.2) -> void:
	for s: float in [-1.0, 1.0]:
		_wire(batch, _metal(IRON), 0.012, [Vector3(s * wide, 0.05, 0.13), Vector3(s * wide, 0.01, 0.1), Vector3(s * wide, 0.01, -0.22), Vector3(s * wide * 0.4, 0.5, -0.07)])


## A sheet of something, leant on an easel. Returns its picture.
static func _paper(batch: MeshBatch, id: String) -> Array:
	var size: Vector2 = SHEETS[id][1]
	_easel(batch)
	var lean := Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(0.0, 0.02 + size.y / 2.0, 0.0))
	var thick := 0.07 if id == "notebook" else 0.008
	batch.box(_dull(LEATHER if id == "notebook" else BONE.darkened(0.3)), Vector3(size.x, size.y, thick), lean * _at(0.0, 0.0, -thick / 2.0 - 0.001), false)
	return [size, lean, paper_uv(SHEETS[id][0])]


# --- Edda Krail ----------------------------------------------------------------------

static func _lamp_tag(batch: MeshBatch) -> void:
	_easel(batch)
	var lean := Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(0.0, 0.36, 0.02))
	batch.cylinder(_metal(BRASS), 0.34, 0.03, lean * Transform3D(_facing(), Vector3.ZERO), true, false, 32)
	_hoop(batch, _metal(BRASS.darkened(0.3)), 0.31, 0.012, lean * _at(0.0, 0.0, 0.016))
	batch.cylinder(_dull(SOOT), 0.04, 0.034, lean * Transform3D(_facing(), Vector3(0.0, 0.24, 0.0)), true, false, 12)
	# 38, over 17.
	var ink := _dull(SOOT)
	for stroke: Array in [
		[-0.05, 0.07, 0.022, 0.15], [-0.09, 0.135, 0.09, 0.022], [-0.08, 0.07, 0.07, 0.022], [-0.09, 0.005, 0.09, 0.022],
		[0.05, 0.07, 0.022, 0.15], [0.13, 0.07, 0.022, 0.15], [0.09, 0.135, 0.09, 0.022], [0.09, 0.07, 0.09, 0.022], [0.09, 0.005, 0.09, 0.022],
		[-0.08, -0.13, 0.022, 0.15], [0.08, -0.065, 0.11, 0.022], [0.1, -0.13, 0.022, 0.15],
	]:
		batch.box(ink, Vector3(stroke[2], stroke[3], 0.012), lean * _at(stroke[0], stroke[1], 0.014), false)


static func _cap_lamp(batch: MeshBatch) -> void:
	batch.bevel_box(_dull(Color(0.11, 0.1, 0.1)), Vector3(0.4, 0.42, 0.2), _at(0.16, 0.21, -0.12), 0.04, false)
	batch.box(_metal(STEEL), Vector3(0.42, 0.05, 0.22), _at(0.16, 0.37, -0.12), false)
	var head := Transform3D(Basis(Vector3.UP, 0.3) * Basis(Vector3.RIGHT, -0.15) * _facing(), Vector3(-0.2, 0.24, 0.08))
	_turned(batch, _metal(IRON), [Vector2(0.0, -0.14), Vector2(0.1, -0.13), Vector2(0.17, -0.02), Vector2(0.23, 0.05), Vector2(0.24, 0.09), Vector2(0.2, 0.09)], head)
	_turned(batch, _metal(BRASS), [Vector2(0.24, 0.05), Vector2(0.255, 0.07), Vector2(0.24, 0.1)], head)
	batch.cylinder(_dull(Color(1.0, 0.72, 0.34)), 0.2, 0.01, head * _at(0.0, 0.075, 0.0), true, false, 22)
	_wire(batch, _dull(SOOT), 0.022, [Vector3(-0.2, 0.3, -0.05), Vector3(-0.12, 0.5, -0.14), Vector3(0.05, 0.54, -0.16), Vector3(0.14, 0.42, -0.14)])


static func _chalk(batch: MeshBatch) -> void:
	var lying := Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.BACK, PI / 2.0 - 0.02), Vector3(0.02, 0.12, 0.1))
	_turned(batch, _dull(Color(0.78, 0.75, 0.68)), [Vector2(0.0, -0.3), Vector2(0.09, -0.29), Vector2(0.115, 0.18), Vector2(0.06, 0.27), Vector2(0.0, 0.28)], lying, 14)
	batch.box(_dull(CANVAS.darkened(0.35)), Vector3(0.9, 0.012, 0.6), Transform3D(Basis(Vector3.UP, 0.1), Vector3(0.0, 0.006, 0.04)), false)
	for k in 9:
		_ball(batch, _dull(Color(0.7, 0.67, 0.6)), Vector3(0.26 + sin(k * 2.4) * 0.12, 0.016, 0.16 + cos(k * 1.7) * 0.1), Vector3.ONE * (0.008 + 0.006 * (k % 3)), Basis.IDENTITY, 6)


static func _harmonica(batch: MeshBatch) -> void:
	var lean := Transform3D(Basis(Vector3.UP, -0.2) * Basis(Vector3.RIGHT, -0.25), Vector3(0.0, 0.17, 0.0))
	batch.bevel_box(_dull(LEATHER.darkened(0.2)), Vector3(0.94, 0.13, 0.24), lean, 0.02, false)
	for s: float in [-1.0, 1.0]:
		batch.bevel_box(_metal(STEEL), Vector3(0.86, 0.075, 0.25), lean * _at(0.0, s * 0.1, -0.01), 0.03, false)
	for k in 10:
		batch.box(_dull(SOOT), Vector3(0.05, 0.07, 0.01), lean * _at(-0.36 + k * 0.08, 0.0, 0.118), false)
	batch.box(_dull(SOOT), Vector3(0.3, 0.012, 0.01), lean * _at(-0.1, 0.1, 0.118), false)


static func _rope_end(batch: MeshBatch) -> void:
	var line := _dull(CANVAS)
	var coil: Array[Vector3] = []
	for i in 64:
		var a := i * 0.42
		var r := 0.33 - 0.03 * sin(i * 0.9)
		coil.append(Vector3(cos(a) * r, 0.04 + i * 0.0032, sin(a) * r * 0.85))
	_wire(batch, line, 0.036, coil)
	# The knot, laid across the top.
	_wire(batch, line, 0.038, [Vector3(0.3, 0.24, 0.05), Vector3(0.12, 0.3, 0.12), Vector3(-0.06, 0.34, 0.06), Vector3(-0.06, 0.34, -0.08), Vector3(0.08, 0.36, -0.08), Vector3(0.1, 0.38, 0.08), Vector3(-0.1, 0.38, 0.12), Vector3(-0.28, 0.33, 0.16), Vector3(-0.42, 0.18, 0.28), Vector3(-0.46, 0.04, 0.34)])
	for k in 5:
		_wire(batch, line, 0.008, [Vector3(-0.46, 0.05, 0.34), Vector3(-0.54 + k * 0.02, 0.015, 0.38 + k * 0.025)])


# --- Tomas Vey ------------------------------------------------------------------------

static func _glove(batch: MeshBatch) -> void:
	var hide := _dull(LEATHER.lightened(0.06))
	var burnt := _dull(SOOT)
	_turned(batch, hide, [Vector2(0.0, 0.0), Vector2(0.21, 0.0), Vector2(0.19, 0.16), Vector2(0.145, 0.34), Vector2(0.16, 0.44)], Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.6)), Vector3.ZERO), 16)
	_ball(batch, hide, Vector3(0.0, 0.52, 0.01), Vector3(0.19, 0.17, 0.1))
	for k in 4:
		var x := -0.125 + k * 0.083
		var high: float = 0.8 + [0.0, 0.05, 0.035, -0.03][k]
		# Curled, round a handle that isn't there.
		_wire(batch, hide, 0.044, [Vector3(x, 0.6, 0.02), Vector3(x * 1.1, high, 0.06), Vector3(x * 1.1, high - 0.03, 0.17)])
		_wire(batch, burnt, 0.047, [Vector3(x * 1.1, high - 0.03, 0.17), Vector3(x * 1.05, high - 0.12, 0.2)])
	_wire(batch, hide, 0.05, [Vector3(0.14, 0.46, 0.04), Vector3(0.25, 0.58, 0.1), Vector3(0.2, 0.67, 0.18)])
	_turned(batch, burnt, [Vector2(0.196, 0.1), Vector2(0.2, 0.12), Vector2(0.19, 0.15)], Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.6)), Vector3.ZERO), 16)


static func _goggles(batch: MeshBatch) -> void:
	for s: float in [-1.0, 1.0]:
		var cup := Transform3D(Basis(Vector3.UP, s * 0.22) * _facing(), Vector3(s * 0.23, 0.24, 0.1))
		_turned(batch, _dull(LEATHER), [Vector2(0.2, -0.16), Vector2(0.215, -0.08), Vector2(0.19, 0.02)], cup)
		_turned(batch, _metal(BRASS), [Vector2(0.18, 0.01), Vector2(0.21, 0.02), Vector2(0.21, 0.07), Vector2(0.16, 0.075)], cup)
		batch.cylinder(_metal(Color(0.05, 0.11, 0.09)), 0.165, 0.05, cup * _at(0.0, 0.03, 0.0), true, false, 22)
		_wire(batch, _dull(LEATHER.darkened(0.3)), 0.03, [Vector3(s * 0.42, 0.24, 0.04), Vector3(s * 0.5, 0.17, -0.14), Vector3(s * 0.3, 0.05, -0.3), Vector3(0.0, 0.04, -0.34)])
	batch.rod(_metal(BRASS), 0.022, Vector3(-0.06, 0.26, 0.13), Vector3(0.06, 0.26, 0.13))
	for k in 7:
		_ball(batch, _metal(RUST), Vector3(0.23 + sin(k * 2.1) * 0.09, 0.24 + cos(k * 1.3) * 0.09, 0.165), Vector3.ONE * 0.013, Basis.IDENTITY, 6)


static func _flask(batch: MeshBatch) -> void:
	_turned(batch, _metal(STEEL), [Vector2(0.0, 0.0), Vector2(0.17, 0.0), Vector2(0.18, 0.03), Vector2(0.18, 0.62), Vector2(0.12, 0.72), Vector2(0.09, 0.74), Vector2(0.09, 0.78)])
	_turned(batch, _dull(CANVAS.darkened(0.2)), [Vector2(0.184, 0.12), Vector2(0.192, 0.14), Vector2(0.192, 0.48), Vector2(0.184, 0.5)])
	_turned(batch, _metal(IRON), [Vector2(0.11, 0.76), Vector2(0.11, 0.9), Vector2(0.09, 0.93), Vector2(0.0, 0.93)])
	_wire(batch, _metal(IRON), 0.01, [Vector3(0.11, 0.84, 0.0), Vector3(0.2, 0.74, 0.03), Vector3(0.185, 0.6, 0.02)])


static func _brass_bull(batch: MeshBatch) -> void:
	batch.bevel_box(_metal(BRASS.darkened(0.45)), Vector3(0.5, 0.07, 0.34), _at(0.0, 0.035, 0.0), 0.015, false)
	batch.cylinder(_metal(BRASS.darkened(0.45)), 0.06, 0.2, _at(0.0, 0.13, -0.02))
	DagboreEmblem.add_bull(batch, Transform3D(Basis(Vector3.RIGHT, -0.12).scaled(Vector3.ONE * 0.4), Vector3(0.0, 0.58, 0.0)))


static func _slag_bead(batch: MeshBatch) -> void:
	_wire(batch, _metal(IRON), 0.012, [Vector3(-0.3, 0.01, 0.1), Vector3(-0.34, 0.3, 0.0), Vector3(-0.16, 0.62, -0.03), Vector3(0.14, 0.64, -0.03), Vector3(0.32, 0.34, 0.0), Vector3(0.3, 0.02, 0.14), Vector3(0.0, 0.01, 0.2), Vector3(-0.3, 0.01, 0.1)])
	var glass := _metal(Color(0.07, 0.24, 0.13))
	_ball(batch, glass, Vector3(0.0, 0.15, 0.17), Vector3(0.16, 0.14, 0.13), Basis(Vector3.BACK, 0.4), 9)
	_ball(batch, glass, Vector3(0.1, 0.12, 0.2), Vector3(0.09, 0.08, 0.08), Basis.IDENTITY, 7)


static func _ring(batch: MeshBatch) -> void:
	batch.bevel_box(_dull(Color(0.12, 0.05, 0.05)), Vector3(0.62, 0.2, 0.5), _at(0.0, 0.1, 0.0), 0.05, false)
	batch.box(_dull(SOOT), Vector3(0.4, 0.01, 0.07), _at(0.0, 0.2, 0.0), false)
	_hoop(batch, _metal(Color(0.5, 0.45, 0.4)), 0.24, 0.045, Transform3D(Basis(Vector3.UP, 0.25), Vector3(0.0, 0.41, 0.0)), 0.0, TAU, 30)
	_ball(batch, _metal(Color(0.62, 0.56, 0.48)), Vector3(0.0, 0.67, 0.0), Vector3(0.09, 0.04, 0.06), Basis.IDENTITY, 7)


# --- Bartho Renn ------------------------------------------------------------------------

static func _gear_knob(batch: MeshBatch) -> void:
	batch.cylinder(_metal(IRON), 0.05, 0.4, _at(0.0, 0.2, 0.0))
	_turned(batch, _metal(BRASS), [Vector2(0.0, 0.0), Vector2(0.2, 0.0), Vector2(0.2, 0.05), Vector2(0.07, 0.1)])
	_turned(batch, _metal(BRASS), [Vector2(0.07, 0.36), Vector2(0.12, 0.4), Vector2(0.1, 0.45)])
	_ball(batch, _metal(Color(0.42, 0.2, 0.05)), Vector3(0.0, 0.62, 0.0), Vector3(0.23, 0.21, 0.23), Basis.IDENTITY, 24)
	# The moth, pressed up against the near side.
	for s: float in [-1.0, 1.0]:
		batch.triangle(_dull(BONE), Vector3(0.0, 0.7, 0.232), Vector3(s * 0.12, 0.72, 0.215), Vector3(s * 0.07, 0.58, 0.236), Transform3D.IDENTITY)
	_ball(batch, _dull(LEATHER), Vector3(0.0, 0.64, 0.232), Vector3(0.012, 0.055, 0.01), Basis.IDENTITY, 6)


static func _cab_keys(batch: MeshBatch) -> void:
	_hoop(batch, _metal(STEEL), 0.2, 0.014, Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0.0, 0.62, -0.05)))
	_wire(batch, _metal(IRON), 0.015, [Vector3(0.0, 0.01, -0.3), Vector3(0.0, 0.84, -0.13), Vector3(0.0, 0.83, 0.0)])
	batch.box(_metal(IRON), Vector3(0.4, 0.02, 0.4), _at(0.0, 0.01, -0.15), false)
	for k in 9:
		var hang := Transform3D(Basis(Vector3.BACK, (k - 4) * 0.13) * Basis(Vector3.UP, sin(k * 2.0) * 0.5), Vector3((k - 4) * 0.035, 0.44, 0.01 + (k % 3) * 0.022))
		var metal := _metal([BRASS, STEEL, RUST][k % 3])
		_hoop(batch, metal, 0.045, 0.014, hang * _at(0.0, -0.02, 0.0), 0.0, TAU, 10)
		batch.box(metal, Vector3(0.022, 0.24, 0.016), hang * _at(0.0, -0.18, 0.0), false)
		batch.box(metal, Vector3(0.055, 0.03, 0.016), hang * _at(0.028, -0.27, 0.0), false)
		batch.box(metal, Vector3(0.045, 0.025, 0.016), hang * _at(0.022, -0.21, 0.0), false)


static func _lead_saint(batch: MeshBatch) -> void:
	var lead := _metal(Color(0.26, 0.27, 0.29))
	_turned(batch, lead, [Vector2(0.0, 0.0), Vector2(0.24, 0.0), Vector2(0.24, 0.05), Vector2(0.18, 0.08), Vector2(0.15, 0.3), Vector2(0.17, 0.5), Vector2(0.19, 0.6), Vector2(0.06, 0.68)], Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.75)), Vector3.ZERO), 10)
	for s: float in [-1.0, 1.0]:
		batch.bevel_box(lead, Vector3(0.16, 0.13, 0.2), Transform3D(Basis(Vector3.BACK, s * -0.3), Vector3(s * 0.2, 0.6, 0.0)), 0.04, false)
		_wire(batch, lead, 0.042, [Vector3(s * 0.21, 0.55, 0.02), Vector3(s * 0.2, 0.42, 0.09), Vector3(s * 0.04, 0.4, 0.17)])
	batch.bevel_box(lead, Vector3(0.17, 0.2, 0.18), _at(0.0, 0.78, 0.01), 0.045, false)
	batch.box(_dull(Color(0.45, 0.05, 0.03)), Vector3(0.12, 0.022, 0.01), _at(0.0, 0.79, 0.101), false)
	batch.prism(lead, PackedVector2Array([Vector2(-0.02, 0.0), Vector2(0.02, 0.0), Vector2(0.035, 0.18), Vector2(-0.035, 0.18)]), 0.2, _at(0.0, 0.84, 0.0), false)
	batch.box(lead, Vector3(0.035, 0.62, 0.02), _at(0.0, 0.36, 0.2), false)
	batch.box(lead, Vector3(0.16, 0.03, 0.03), _at(0.0, 0.47, 0.2), false)
	batch.box(_metal(BRASS), Vector3(0.12, 0.09, 0.01), _at(0.0, 0.57, 0.135), false)


# --- Kiyo Nishida ----------------------------------------------------------------------------

static func _respirator(batch: MeshBatch) -> void:
	var rubber := _dull(Color(0.1, 0.1, 0.095))
	_ball(batch, rubber, Vector3(0.0, 0.34, 0.0), Vector3(0.24, 0.29, 0.2))
	_turned(batch, rubber, [Vector2(0.29, -0.02), Vector2(0.31, 0.0), Vector2(0.28, 0.03)], Transform3D(_facing() * Basis.from_scale(Vector3(0.95, 1.0, 1.1)), Vector3(0.0, 0.35, -0.05)))
	for s: float in [-1.0, 1.0]:
		var can := Transform3D(Basis(Vector3.UP, s * 0.75) * _facing(), Vector3(s * 0.21, 0.23, 0.14))
		_turned(batch, _metal(IRON), [Vector2(0.09, -0.06), Vector2(0.15, 0.0), Vector2(0.155, 0.1), Vector2(0.13, 0.12), Vector2(0.0, 0.12)], can)
		for k in 14:
			# A scratch for every day it was only good for thirty of.
			var a := TAU * k / 14.0
			batch.box(_metal(STEEL.lightened(0.2)), Vector3(0.006, 0.06, 0.006), can * _at(cos(a) * 0.156, 0.05, sin(a) * 0.156), false)
		_wire(batch, _dull(CANVAS.darkened(0.3)), 0.022, [Vector3(s * 0.22, 0.46, -0.04), Vector3(s * 0.36, 0.38, -0.2), Vector3(s * 0.28, 0.1, -0.34), Vector3(0.0, 0.03, -0.38)])
	_turned(batch, _metal(BRASS.darkened(0.3)), [Vector2(0.07, 0.0), Vector2(0.075, 0.05), Vector2(0.0, 0.06)], Transform3D(_facing(), Vector3(0.0, 0.36, 0.18)))


static func _magnet(batch: MeshBatch) -> void:
	var red := _dull(Color(0.32, 0.06, 0.04))
	var bow := _at(0.0, 0.44, 0.0)
	for i in 12:
		var a := PI * (i + 0.5) / 12.0
		batch.box(red, Vector3(0.15, 0.085, 0.14), bow * Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a), sin(a), 0.0) * 0.23), false)
	for s: float in [-1.0, 1.0]:
		batch.box(red, Vector3(0.15, 0.24, 0.14), _at(s * 0.23, 0.33, 0.0), false)
		batch.box(_metal(STEEL), Vector3(0.15, 0.14, 0.14), _at(s * 0.23, 0.14, 0.0), false)
	_wire(batch, _dull(CANVAS), 0.014, [Vector3(0.0, 0.72, 0.09), Vector3(0.05, 0.86, 0.04), Vector3(0.16, 0.8, -0.1), Vector3(0.36, 0.4, -0.18), Vector3(0.44, 0.03, -0.1), Vector3(0.3, 0.02, 0.2), Vector3(-0.2, 0.02, 0.28)])
	for k in 16:
		# Filings, hanging off the poles.
		var s := -1.0 if k % 2 == 0 else 1.0
		var x := s * 0.23 + sin(k * 3.1) * 0.06
		batch.rod(_metal(IRON), 0.005, Vector3(x, 0.08, 0.02 * (k % 4)), Vector3(x + sin(k * 1.9) * 0.03, 0.01, 0.03 * (k % 4)))


static func _enamel_mug(batch: MeshBatch) -> void:
	var enamel := _dull(Color(0.56, 0.55, 0.48))
	_turned(batch, enamel, [Vector2(0.0, 0.0), Vector2(0.26, 0.0), Vector2(0.28, 0.03), Vector2(0.28, 0.56)], Transform3D.IDENTITY, 28)
	_turned(batch, _dull(Color(0.35, 0.33, 0.28)), [Vector2(0.265, 0.56), Vector2(0.26, 0.1), Vector2(0.0, 0.08)], Transform3D.IDENTITY, 28)
	_turned(batch, _dull(Color(0.06, 0.09, 0.2)), [Vector2(0.262, 0.55), Vector2(0.272, 0.585), Vector2(0.292, 0.57), Vector2(0.285, 0.545)], Transform3D.IDENTITY, 28)
	_wire(batch, enamel, 0.028, [Vector3(0.27, 0.47, 0.0), Vector3(0.42, 0.46, 0.02), Vector3(0.46, 0.3, 0.03), Vector3(0.4, 0.14, 0.02), Vector3(0.27, 0.11, 0.0)])
	for chip: Array in [[0.4, 0.53, 0.07], [0.7, 0.5, 0.05], [-0.7, 0.05, 0.06], [-0.2, 0.22, 0.035]]:
		var a: float = chip[0]
		_ball(batch, _metal(RUST), Vector3(sin(a) * 0.277, chip[1], cos(a) * 0.277), Vector3(chip[2], (chip[2] as float) * 0.8, 0.008), Basis(Vector3.UP, a), 7)


static func _claw(batch: MeshBatch) -> void:
	_wire(batch, _dull(LEATHER.lightened(0.05)), 0.045, [Vector3(-0.44, 0.06, 0.12), Vector3(-0.2, 0.2, 0.04), Vector3(0.02, 0.32, 0.0)])
	for k in 7:
		var t := 0.5 + k * 0.07
		batch.cylinder(_metal(STEEL), 0.053, 0.014, Transform3D(Basis(Vector3.BACK, -1.05), Vector3(-0.44, 0.06, 0.12).lerp(Vector3(0.02, 0.32, 0.0), t)))
	for k in 3:
		var z := (k - 1) * 0.13
		_wire(batch, _metal(RUST.lightened(0.05)), 0.02, [Vector3(0.0, 0.31, z * 0.2), Vector3(0.2, 0.45, z), Vector3(0.38, 0.36, z * 1.2), Vector3(0.43, 0.02, z * 1.25)])


static func _teeth(batch: MeshBatch) -> void:
	var tin := _metal(Color(0.24, 0.17, 0.08))
	batch.bevel_box(tin, Vector3(0.74, 0.11, 0.5), _at(0.0, 0.055, 0.08), 0.03, false)
	batch.box(_dull(BONE), Vector3(0.64, 0.02, 0.4), _at(0.0, 0.115, 0.08), false)
	batch.bevel_box(tin, Vector3(0.74, 0.5, 0.05), Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0.0, 0.35, -0.26)), 0.02, false)
	batch.box(_dull(Color(0.35, 0.09, 0.05)), Vector3(0.5, 0.2, 0.01), Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0.0, 0.35, -0.232)), false)
	for k in 4:
		var at := Vector3(-0.2 + k * 0.135, 0.15, 0.06 + 0.07 * (k % 2))
		var turn := Basis(Vector3.UP, k * 1.7) * Basis(Vector3.RIGHT, 0.4 * (k % 3))
		var gold := _metal(Color(0.72, 0.47, 0.12))
		batch.bevel_box(gold, Vector3(0.085, 0.07, 0.08), Transform3D(turn, at + Vector3(0.0, 0.02, 0.0)), 0.022, false)
		for s: float in [-1.0, 1.0]:
			batch.rod(_dull(BONE.darkened(0.2)), 0.015, Transform3D(turn, at) * Vector3(s * 0.022, 0.0, 0.0), Transform3D(turn, at) * Vector3(s * 0.03, -0.06, 0.0), true)


static func _teacup(batch: MeshBatch) -> void:
	var glaze := MegablockKit.flat(Color(0.86, 0.87, 0.84), 0.95)
	_turned(batch, glaze, [Vector2(0.14, 0.0), Vector2(0.15, 0.05), Vector2(0.27, 0.16), Vector2(0.33, 0.34), Vector2(0.35, 0.52)], Transform3D.IDENTITY, 32)
	_turned(batch, glaze, [Vector2(0.34, 0.52), Vector2(0.32, 0.34), Vector2(0.25, 0.18), Vector2(0.0, 0.12)], Transform3D.IDENTITY, 32)
	_turned(batch, _dull(Color(0.12, 0.2, 0.4)), [Vector2(0.334, 0.4), Vector2(0.342, 0.42), Vector2(0.344, 0.44)], Transform3D.IDENTITY, 32)
	# The mends.
	var gold := _metal(Color(0.8, 0.54, 0.16))
	var profile: Array[Vector2] = [Vector2(0.155, 0.05), Vector2(0.275, 0.16), Vector2(0.336, 0.34), Vector2(0.356, 0.52)]
	for seam: Array in [[-0.9, 0.35, 0.3], [0.15, 0.5, -0.35], [0.9, -0.3, 0.4], [2.4, 0.3, 0.2], [3.9, -0.2, 0.3]]:
		var points: Array[Vector3] = []
		for i in 4:
			var a: float = seam[0] + [0.0, seam[1], seam[1] + seam[2], seam[1] * 0.6][i]
			points.append(Vector3(sin(a) * profile[i].x, profile[i].y, cos(a) * profile[i].x))
		_wire(batch, gold, 0.009, points)


# --- Lorne Stack --------------------------------------------------------------------------------

static func _truncheon(batch: MeshBatch) -> void:
	var lying := Transform3D(Basis(Vector3.UP, 0.35) * Basis(Vector3.BACK, PI / 2.0 - 0.12), Vector3(0.0, 0.13, 0.05))
	_turned(batch, _dull(Color(0.13, 0.07, 0.04)), [Vector2(0.0, -0.52), Vector2(0.06, -0.51), Vector2(0.055, -0.22), Vector2(0.075, -0.19), Vector2(0.06, -0.16), Vector2(0.085, 0.4), Vector2(0.06, 0.49), Vector2(0.0, 0.51)], lying, 14)
	for k in 11:
		batch.box(_dull(BONE.darkened(0.25)), Vector3(0.05, 0.012, 0.03), lying * _at(0.0, -0.08 + k * 0.034, 0.066), false)
	_wire(batch, _dull(LEATHER), 0.012, [lying * Vector3(0.0, -0.48, 0.0), Vector3(0.5, 0.02, 0.0), Vector3(0.36, 0.02, 0.3), Vector3(0.2, 0.02, 0.26), lying * Vector3(0.0, -0.46, 0.05)])


static func _whistle(batch: MeshBatch) -> void:
	var nickel := _metal(STEEL.lightened(0.08))
	batch.cylinder(nickel, 0.2, 0.24, Transform3D(_facing(), Vector3(0.12, 0.2, 0.0)), true, false, 24)
	batch.box(nickel, Vector3(0.5, 0.13, 0.24), Transform3D(Basis(Vector3.BACK, -0.05), Vector3(-0.2, 0.32, 0.0)), false)
	batch.box(nickel, Vector3(0.2, 0.06, 0.25), Transform3D(Basis(Vector3.BACK, 0.12), Vector3(-0.42, 0.32, 0.0)), false)
	batch.box(_dull(SOOT), Vector3(0.09, 0.02, 0.18), _at(-0.04, 0.387, 0.0), false)
	_hoop(batch, nickel, 0.07, 0.012, _at(0.36, 0.27, 0.0), 0.0, TAU, 12)
	_wire(batch, _dull(Color(0.09, 0.08, 0.07)), 0.02, [Vector3(0.42, 0.25, 0.0), Vector3(0.5, 0.05, 0.1), Vector3(0.3, 0.02, 0.32), Vector3(-0.1, 0.02, 0.34), Vector3(-0.4, 0.02, 0.22)])


static func _watch_badge(batch: MeshBatch) -> void:
	_easel(batch)
	var lean := Transform3D(Basis(Vector3.RIGHT, -0.2).scaled(Vector3.ONE * 0.36), Vector3(0.0, 0.46, 0.04))
	DagboreEmblem.add_cog(batch, lean, 0.14)
	DagboreEmblem.add_bull(batch, lean)


static func _round(batch: MeshBatch) -> void:
	_turned(batch, _metal(BRASS), [Vector2(0.0, 0.0), Vector2(0.15, 0.0), Vector2(0.15, 0.03), Vector2(0.125, 0.05), Vector2(0.14, 0.08), Vector2(0.132, 0.56), Vector2(0.115, 0.58)])
	_turned(batch, _metal(Color(0.36, 0.19, 0.11)), [Vector2(0.115, 0.57), Vector2(0.112, 0.68), Vector2(0.08, 0.8), Vector2(0.03, 0.88), Vector2(0.0, 0.89)])
	# STACK, near enough, down the side.
	for k in 5:
		for j in 3:
			var a := -0.14 + j * 0.14 + 0.05 * sin(k * 2.3 + j)
			batch.box(_dull(SOOT), Vector3(0.008 if j != 1 else 0.03, 0.045 if j != 1 else 0.007, 0.004), Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * 0.138, 0.47 - k * 0.075, cos(a) * 0.138)), false)


# --- Anselm Dray ---------------------------------------------------------------------------------

static func _spanner(batch: MeshBatch) -> void:
	var lying := Transform3D(Basis(Vector3.UP, 0.3) * Basis(Vector3.RIGHT, -PI / 2.0 + 0.16), Vector3(0.0, 0.1, 0.02))
	var steel := _metal(IRON.lightened(0.1))
	batch.bevel_box(steel, Vector3(0.6, 0.11, 0.045), lying, 0.012, false)
	batch.box(_metal(IRON), Vector3(0.42, 0.045, 0.05), lying, false)
	for s: float in [-1.0, 1.0]:
		var head := lying * Transform3D(Basis(Vector3.BACK, 0.26 if s > 0.0 else PI + 0.26), Vector3(s * 0.37, 0.0, 0.0))
		for prong: float in [-1.0, 1.0]:
			batch.prism(steel, PackedVector2Array([Vector2(-0.09, 0.02 * prong), Vector2(-0.02, 0.13 * prong), Vector2(0.13, 0.13 * prong), Vector2(0.15, 0.065 * prong), Vector2(0.01, 0.06 * prong)]), 0.05, head, false)


static func _grease_tin(batch: MeshBatch) -> void:
	_turned(batch, _metal(Color(0.24, 0.2, 0.1)), [Vector2(0.0, 0.0), Vector2(0.34, 0.0), Vector2(0.35, 0.02), Vector2(0.35, 0.24), Vector2(0.33, 0.25), Vector2(0.32, 0.2)], Transform3D.IDENTITY, 30)
	_turned(batch, _dull(Color(0.13, 0.09, 0.03)), [Vector2(0.325, 0.2), Vector2(0.24, 0.19), Vector2(0.12, 0.13), Vector2(0.0, 0.15)], Transform3D.IDENTITY, 30)
	_turned(batch, _dull(Color(0.38, 0.09, 0.05)), [Vector2(0.351, 0.05), Vector2(0.355, 0.06), Vector2(0.355, 0.18), Vector2(0.351, 0.19)], Transform3D.IDENTITY, 30)
	var lid := Transform3D(Basis(Vector3.RIGHT, -1.15), Vector3(0.12, 0.3, -0.36))
	_turned(batch, _metal(Color(0.24, 0.2, 0.1)), [Vector2(0.0, 0.03), Vector2(0.34, 0.03), Vector2(0.36, 0.0), Vector2(0.36, -0.05)], lid, 30)


static func _lift_button(batch: MeshBatch) -> void:
	_easel(batch)
	var lean := Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(0.0, 0.42, 0.02))
	batch.bevel_box(_metal(STEEL.darkened(0.2)), Vector3(0.6, 0.74, 0.04), lean, 0.012, false)
	for x: float in [-0.24, 0.24]:
		for y: float in [-0.31, 0.31]:
			batch.cylinder(_metal(IRON), 0.026, 0.015, lean * Transform3D(_facing(), Vector3(x, y, 0.024)))
	_turned(batch, _metal(BRASS), [Vector2(0.21, 0.0), Vector2(0.21, 0.04), Vector2(0.18, 0.05), Vector2(0.17, 0.03)], lean * Transform3D(_facing(), Vector3(0.0, -0.05, 0.02)))
	_turned(batch, _dull(Color(0.42, 0.37, 0.28)), [Vector2(0.17, 0.0), Vector2(0.165, 0.06), Vector2(0.1, 0.05), Vector2(0.0, 0.04)], lean * Transform3D(_facing(), Vector3(0.0, -0.05, 0.02)))
	_ball(batch, _metal(BRASS), lean * Vector3(-0.05, -0.04, 0.062), Vector3(0.055, 0.07, 0.01), Basis(Vector3.RIGHT, -0.2), 10)
	# 15, above it.
	for stroke: Array in [[-0.09, 0.27, 0.024, 0.13], [0.06, 0.325, 0.1, 0.02], [0.02, 0.3, 0.022, 0.05], [0.06, 0.275, 0.1, 0.02], [0.1, 0.245, 0.022, 0.05], [0.06, 0.215, 0.1, 0.02]]:
		batch.box(_dull(SOOT), Vector3(stroke[2], stroke[3], 0.01), lean * _at(stroke[0], stroke[1], 0.022), false)


static func _bell(batch: MeshBatch) -> void:
	batch.bevel_box(_dull(LEATHER), Vector3(0.6, 0.1, 0.42), _at(0.0, 0.05, 0.0), 0.02, false)
	batch.cylinder(_metal(IRON), 0.035, 0.46, _at(0.0, 0.3, 0.0))
	_turned(batch, _metal(BRASS), [Vector2(0.3, 0.2), Vector2(0.31, 0.22), Vector2(0.27, 0.36), Vector2(0.17, 0.48), Vector2(0.0, 0.53)], Transform3D.IDENTITY, 30)
	_turned(batch, _metal(BRASS.darkened(0.5)), [Vector2(0.0, 0.46), Vector2(0.16, 0.44), Vector2(0.29, 0.21)], Transform3D.IDENTITY, 30)
	_wire(batch, _metal(IRON), 0.02, [Vector3(0.24, 0.1, 0.05), Vector3(0.36, 0.14, 0.05), Vector3(0.36, 0.26, 0.05)])
	_ball(batch, _metal(IRON), Vector3(0.35, 0.27, 0.05), Vector3.ONE * 0.05)
	_ball(batch, _metal(IRON), Vector3(0.0, 0.55, 0.0), Vector3(0.05, 0.03, 0.05))


static func _shoe(batch: MeshBatch) -> void:
	var red := _dull(Color(0.33, 0.07, 0.05))
	var sole: PackedVector2Array = PackedVector2Array([Vector2(-0.4, 0.1), Vector2(-0.42, -0.02), Vector2(-0.32, -0.12), Vector2(0.1, -0.11), Vector2(0.34, -0.14), Vector2(0.46, -0.02), Vector2(0.4, 0.12), Vector2(0.1, 0.13), Vector2(-0.3, 0.13)])
	var turn := Basis(Vector3.UP, 0.5)
	batch.prism(_dull(SOOT.lightened(0.05)), sole, 0.05, Transform3D(turn * Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0.0, 0.025, 0.0)), false)
	_ball(batch, red, turn * Vector3(0.22, 0.1, 0.0), Vector3(0.23, 0.13, 0.14), turn)
	_ball(batch, red, turn * Vector3(-0.02, 0.09, 0.0), Vector3(0.38, 0.11, 0.128), turn)
	_turned(batch, red, [Vector2(0.17, 0.05), Vector2(0.165, 0.15), Vector2(0.155, 0.23), Vector2(0.14, 0.23), Vector2(0.145, 0.1)], Transform3D(turn * Basis.from_scale(Vector3(1.4, 1.0, 0.78)), turn * Vector3(-0.17, 0.0, 0.0)), 18)
	batch.box(red, Vector3(0.07, 0.02, 0.27), Transform3D(turn, turn * Vector3(0.04, 0.2, 0.0)), false)
	batch.cylinder(_metal(STEEL), 0.026, 0.02, Transform3D(turn * _facing(), turn * Vector3(0.04, 0.19, 0.137)))
	batch.box(_dull(CANVAS.darkened(0.3)), Vector3(1.0, 0.012, 0.72), Transform3D(Basis(Vector3.UP, 0.15), Vector3(0.0, -0.002, 0.0)), false)


# --- Issue -------------------------------------------------------------------------------------

static func _spoon(batch: MeshBatch) -> void:
	var steel := _metal(STEEL)
	var lying := Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.0, 0.05, 0.05))
	_ball(batch, steel, lying * Vector3(-0.34, 0.0, 0.0), Vector3(0.16, 0.035, 0.11), lying.basis)
	_wire(batch, steel, 0.02, [lying * Vector3(-0.2, 0.01, 0.0), lying * Vector3(-0.05, 0.05, 0.0), lying * Vector3(0.44, 0.02, 0.0)])
	batch.box(steel, Vector3(0.16, 0.02, 0.06), lying * _at(0.4, 0.025, 0.0), false)


static func _buttons(batch: MeshBatch) -> void:
	for k in 3:
		var at := Transform3D(Basis(Vector3.RIGHT, 0.1 * k) * Basis(Vector3.BACK, 0.12 * (k - 1)), Vector3(-0.27 + k * 0.27, 0.03 + 0.02 * k, 0.16 * (k % 2)))
		_turned(batch, _metal(BRASS), [Vector2(0.0, -0.02), Vector2(0.15, -0.02), Vector2(0.16, 0.01), Vector2(0.13, 0.04), Vector2(0.0, 0.05)], at)
		DagboreEmblem.add_bull(batch, at * Transform3D((Basis(Vector3.RIGHT, -PI / 2.0) as Basis).scaled(Vector3.ONE * 0.08), Vector3(0.0, 0.045, 0.0)))


static func _bootlace(batch: MeshBatch) -> void:
	var points: Array[Vector3] = []
	for i in 40:
		var a := i * 0.5
		points.append(Vector3(cos(a) * (0.12 + i * 0.006), 0.02 + 0.012 * (i % 3), sin(a * 1.03) * (0.1 + i * 0.005)))
	points.append(Vector3(0.5, 0.02, 0.25))
	_wire(batch, _dull(Color(0.13, 0.1, 0.08)), 0.016, points)


static func _mess_token(batch: MeshBatch) -> void:
	_easel(batch, 0.14)
	var lean := Transform3D(Basis(Vector3.RIGHT, -0.2) * _facing(), Vector3(0.0, 0.31, 0.02))
	batch.cylinder(_metal(Color(0.32, 0.25, 0.2)), 0.28, 0.035, lean, true, false, 8)
	batch.cylinder(_dull(SOOT), 0.07, 0.04, lean, true, false, 4)


# --- The tins ----------------------------------------------------------------------------------

## A sealed tin a metre long, lying on the origin, its label up: "Tin" is the
## body with whatever's in it, "Lid" turns back on its far edge.
static func tin(tone: Color) -> Node3D:
	var root := Node3D.new()
	var metal := _metal(Color(0.3, 0.27, 0.23))
	var body := MeshBatch.new()
	for s: float in [-1.0, 1.0]:
		body.box(metal, Vector3(1.0, 0.3, 0.03), _at(0.0, 0.15, s * 0.335), false)
		body.box(metal, Vector3(0.03, 0.3, 0.7), _at(s * 0.485, 0.15, 0.0), false)
		body.box(_dull(tone), Vector3(1.01, 0.12, 0.034), _at(0.0, 0.14, s * 0.336), false)
	body.box(_dull(SOOT), Vector3(0.96, 0.02, 0.66), _at(0.0, 0.01, 0.0), false)
	var shell := MeshInstance3D.new()
	shell.name = "Tin"
	shell.mesh = _painted(body, [])
	root.add_child(shell)
	var lid := MeshInstance3D.new()
	lid.name = "Lid"
	lid.position = Vector3(0.0, 0.3, -0.35)
	var top := MeshBatch.new()
	top.bevel_box(metal, Vector3(1.03, 0.03, 0.73), _at(0.0, 0.012, 0.35), 0.01, false)
	lid.mesh = _painted(top, [Vector2(0.6, 0.6), Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0.0, 0.0285, 0.35)), paper_uv(TIN_LABEL)])
	root.add_child(lid)
	return root
