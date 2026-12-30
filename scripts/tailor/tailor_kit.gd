class_name TailorKit
extends RefCounted
## The makings of Kasuga the tailor's (KasugaTailor): dyed cloth on the bolt,
## folded, hung and worn by dress forms, the treadle machine, and the shop's
## own hand for lettering. The cloths are painted by tools/tailor/cloth.py.

const SIGN_FONT := "res://assets/fonts/DelaGothicOne-Tailor.ttf"
const BRUSH_FONT := "res://assets/fonts/YujiBoku-Tailor.ttf"
const SHEET := 4
## Places in the sheet of cloths (bolts.png), left to right and down.
const BLUES: Array[int] = [0, 1, 2, 3, 14, 15]
const REDS: Array[int] = [4, 5, 6, 7]
const EARTHS: Array[int] = [8, 9, 10, 11, 12, 13]

const INDIGO := Color(0.075, 0.115, 0.24)
const NAVY := Color(0.03, 0.042, 0.09)
const CREAM := Color(0.72, 0.66, 0.52)
const LAMP := Color(1.0, 0.72, 0.42)

static var _made: Dictionary[String, Variant] = {}


# --- Materials ---------------------------------------------------------------------

## The sheet of sixteen cloths, for uv() rectangles of it.
static func cloths() -> StandardMaterial3D:
	return _painted("bolts", 0.95)


static func kimono() -> StandardMaterial3D:
	return _painted("kimono", 0.7)


static func tatami() -> StandardMaterial3D:
	return _painted("tatami", 0.9)


static func patterns() -> StandardMaterial3D:
	var material := _painted("patterns", 0.95)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	return material


## Indigo with hemp-leaf stitching, laid on by where it is, so it can go on
## anything.
static func sashiko() -> StandardMaterial3D:
	if not _made.has("sashiko"):
		var material := StandardMaterial3D.new()
		material.albedo_texture = load("res://assets/tailor/sashiko.png")
		material.albedo_color = Color(0.8, 0.8, 0.8)
		material.normal_enabled = true
		material.normal_texture = load("res://assets/tailor/sashiko_normal.png")
		material.roughness = 0.95
		material.uv1_triplanar = true
		material.uv1_scale = Vector3.ONE * 2.2
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_made["sashiko"] = material
	return _made["sashiko"]


## Rusty sheet for patching with, gone dull.
static func tin() -> StandardMaterial3D:
	if not _made.has("tin"):
		var material := MegablockKit.rusted_metal().duplicate() as StandardMaterial3D
		material.albedo_color = Color(0.55, 0.47, 0.42)
		_made["tin"] = material
	return _made["tin"]


## Lit tube, in its own colour. (MegablockKit.glow is for lamps: anything
## that bright comes out white through the grade.)
static func neon(color: Color) -> StandardMaterial3D:
	var key := "neon_" + color.to_html()
	if not _made.has(key):
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = color
		_made[key] = material
	return _made[key]


## A thing made of light, `color` with lines running through it. Unlike
## MegablockKit.holo_material it keeps its colour in front of a warm wall.
static func ghost(color: Color, solid := 0.5) -> ShaderMaterial:
	var key := "ghost_%s_%.2f" % [color.to_html(), solid]
	if not _made.has(key):
		var shader := Shader.new()
		shader.code = """
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 tint : source_color;
uniform float solid;
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float scan = 0.6 + 0.4 * sin(at.y * 70.0 - TIME * 6.0);
	float band = smoothstep(0.0, 0.25, fract(at.y * 0.4 - TIME * 0.3));
	float edge = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	ALBEDO = tint.rgb * (0.7 + 0.5 * edge);
	ALPHA = clamp(solid * scan * (0.55 + 0.45 * band) + 0.3 * edge * edge, 0.0, 1.0);
}
"""
		var material := ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter("tint", color)
		material.set_shader_parameter("solid", solid)
		_made[key] = material
	return _made[key]


## Rusted steel that's been handled, smoked at and painted over till it's
## mostly dark.
static func iron() -> StandardMaterial3D:
	if not _made.has("iron"):
		var material := MegablockKit.rusted_metal().duplicate() as StandardMaterial3D
		material.albedo_color = Color(0.34, 0.27, 0.25)
		_made["iron"] = material
	return _made["iron"]


## Old limewash, the colour of tea, and black where the damp gets in.
static func plaster() -> StandardMaterial3D:
	if not _made.has("plaster"):
		var stains := FastNoiseLite.new()
		stains.seed = 41
		stains.frequency = 0.02
		stains.fractal_octaves = 4
		var noise := stains.get_seamless_image(256, 256)
		var image := Image.create(256, 256, false, Image.FORMAT_RGB8)
		for x in 256:
			for y in 256:
				var level := clampf(0.45 + noise.get_pixel(x, y).r * 0.9, 0.4, 1.0)
				image.set_pixel(x, y, Color(level, level * lerpf(0.84, 1.0, level), level * lerpf(0.62, 1.0, level)))
		image.generate_mipmaps()
		var material := StandardMaterial3D.new()
		material.albedo_texture = ImageTexture.create_from_image(image)
		material.albedo_color = Color(0.36, 0.32, 0.245)
		material.roughness = 0.97
		material.uv1_triplanar = true
		material.uv1_scale = Vector3.ONE * 0.4
		_made["plaster"] = material
	return _made["plaster"]


## Rubs years of hands and smoke into a model, or `tint` anyway.
static func age(model: Node3D, tint: Color) -> void:
	if model == null:
		return
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in part.mesh.get_surface_count():
			var material := part.get_active_material(i) as BaseMaterial3D
			if material:
				var aged := material.duplicate() as BaseMaterial3D
				aged.albedo_color *= tint
				part.set_surface_override_material(i, aged)


static func _painted(file: String, roughness: float) -> StandardMaterial3D:
	if not _made.has(file):
		var material := StandardMaterial3D.new()
		material.albedo_texture = load("res://assets/tailor/%s.png" % file)
		material.albedo_color = Color(0.82, 0.82, 0.82)
		material.roughness = roughness
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_made[file] = material
	return _made[file]


## Where one cloth is in the sheet, a hair in from its edges, or `part` of it.
static func uv(cloth: int, part := Rect2(0.0, 0.0, 1.0, 1.0)) -> Rect2:
	var cell := 1.0 / SHEET
	var inset := cell * 0.03
	var corner := Vector2((cloth % SHEET) * cell, (cloth / SHEET) * cell) + Vector2.ONE * inset
	var size := Vector2.ONE * (cell - inset * 2.0)
	return Rect2(corner + size * part.position, size * part.size)


# --- Cloth ----------------------------------------------------------------------------

## A bolt of cloth `length` long lying along X of `xform`, wound on a board.
static func bolt(batch: MeshBatch, xform: Transform3D, length: float, radius: float, cloth: int) -> void:
	var sides := 10
	var chord := 2.0 * radius * sin(PI / sides) * 1.02
	for i in sides:
		var turn := Transform3D(Basis(Vector3.RIGHT, TAU * i / sides), Vector3.ZERO)
		var face := xform * turn * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, radius * cos(PI / sides)))
		batch.quad_from_sheet(cloths(), Vector2(length, chord), face, uv(cloth, Rect2(0.0, float(i % 5) / 5.0, 1.0, 0.2)))
	# The ends: wound cloth, and the board through the middle.
	for side: float in [-1.0, 1.0]:
		var end := xform * Transform3D(Basis(Vector3.UP, side * PI / 2.0), Vector3(side * length / 2.0, 0.0, 0.0))
		var tilt := end * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)
		batch.cylinder(MegablockKit.flat(Color(0.3, 0.27, 0.22), 0.95), radius * 0.97, 0.006, tilt, true, false, sides)
		batch.box(BoozerKit.wood(Color(0.7, 0.55, 0.4), 0.8), Vector3(radius * 1.1, 0.02, 0.03), end, false)


## A folded length lying flat, its middle at `xform`.
static func folded(batch: MeshBatch, xform: Transform3D, size: Vector3, cloth: int) -> void:
	var half := size / 2.0
	var top := Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0.0, half.y, 0.0))
	batch.quad_from_sheet(cloths(), Vector2(size.x, size.z), xform * top, uv(cloth))
	for turn in 4:
		var wide := size.x if turn % 2 == 0 else size.z
		var out := half.z if turn % 2 == 0 else half.x
		var side := Basis(Vector3.UP, turn * PI / 2.0)
		# Two folds showing, a line of shadow between.
		for k in 2:
			var at := Transform3D(side * Basis(Vector3.RIGHT, 0.12 - k * 0.24), side * Vector3(0.0, (k - 0.5) * -half.y, out))
			batch.quad_from_sheet(cloths(), Vector2(wide, half.y * 0.97), xform * at, uv(cloth, Rect2(0.0, 0.4 + k * 0.12, 1.0, 0.12)))


## A pile of folded lengths up from `foot`.
static func stack(batch: MeshBatch, foot: Vector3, size: Vector2, each: Array[int], turn := 0.0) -> void:
	for i in each.size():
		var tall := 0.055 + 0.012 * ((i * 7) % 3)
		var twist := Basis(Vector3.UP, turn + 0.05 * sin(i * 2.3))
		folded(batch, Transform3D(twist, foot + Vector3(0.0, 0.06 * i + 0.03, 0.0)), Vector3(size.x, tall, size.y), each[i])


## Cloth hung by its top edge from the middle of `xform`, facing its +Z, in
## soft folds. `part` is the bit of `material`'s picture it shows.
static func hang(parent: Node3D, material: Material, xform: Transform3D, size: Vector2, part: Rect2, fold := 0.03, rng_seed := 0) -> MeshInstance3D:
	var columns := maxi(int(size.x / 0.05), 6)
	var rows := 8
	var at := func(u: float, v: float) -> Vector3:
		# Deeper toward the hem, and pulled in a little by the folds.
		var deep := fold * (0.35 + 0.65 * v)
		var wave := sin(u * size.x * 17.0 + rng_seed * 1.7) + 0.45 * sin(u * size.x * 31.0 + rng_seed * 2.9 + v * 1.2)
		return Vector3((u - 0.5) * size.x * (1.0 - 0.03 * v), -v * size.y + 0.012 * sin(u * 9.0 + rng_seed) * v, wave * deep)
	return _sheet(parent, material, xform, columns, rows, at, part)


## Cloth slung over the pole or beam at the middle of `xform`, hanging down
## both sides, `size` wide and long down the front.
static func slung(parent: Node3D, material: Material, xform: Transform3D, size: Vector2, back: float, part: Rect2, rng_seed := 0) -> MeshInstance3D:
	var over := 0.05
	var total := size.y + back
	var at := func(u: float, v: float) -> Vector3:
		var along := v * total - back  # Below zero is behind the pole.
		var wave := 0.022 * sin(u * size.x * 15.0 + rng_seed * 1.3)
		var x := (u - 0.5) * size.x
		if along < 0.0:
			return Vector3(x, along + 0.02, -over + wave * minf(-along * 3.0, 1.0))
		return Vector3(x, -along + 0.02, over + wave * minf(along * 3.0, 1.0))
	return _sheet(parent, material, xform, maxi(int(size.x / 0.06), 6), 14, at, part)


static func _sheet(parent: Node3D, material: Material, xform: Transform3D, columns: int, rows: int, at: Callable, part: Rect2) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for row in rows + 1:
		for column in columns + 1:
			var u := float(column) / columns
			var v := float(row) / rows
			st.set_uv(part.position + part.size * Vector2(u, v))
			st.add_vertex(at.call(u, v))
	for row in rows:
		for column in columns:
			var a := row * (columns + 1) + column
			var b := a + columns + 1
			for i: int in [a, a + 1, b, a + 1, b + 1, b]:
				st.add_index(i)
	st.generate_normals()
	st.set_material(material)
	var cloth := MeshInstance3D.new()
	cloth.name = "Cloth"
	cloth.mesh = st.commit()
	cloth.transform = xform
	parent.add_child(cloth, true)
	return cloth


## A kimono spread on its stand, for showing: the pole's middle is `at`, and
## it faces `rot_y_deg`.
static func kimono_stand(parent: Node3D, at: Vector3, rot_y_deg: float) -> void:
	var root := Node3D.new()
	root.name = "KimonoStand"
	root.position = at
	root.rotation_degrees.y = rot_y_deg
	parent.add_child(root)
	var whole := Vector2(1.62, 1.42)
	# One picture across the lot: body, then a square sleeve each side.
	for piece: Rect2 in [Rect2(0.46, 0.0, 0.7, 1.42), Rect2(0.0, 0.0, 0.45, 0.62), Rect2(1.17, 0.0, 0.45, 0.62)]:
		var middle := piece.position.x + piece.size.x / 2.0 - whole.x / 2.0
		hang(root, kimono(), Transform3D(Basis.IDENTITY, Vector3(middle, 0.0, 0.03)), piece.size, Rect2(piece.position / whole, piece.size / whole), 0.012, 3)
	var batch := MeshBatch.new()
	var lacquer := MegablockKit.flat(Color(0.05, 0.012, 0.01), 0.25)
	batch.rod(lacquer, 0.018, Vector3(-0.95, 0.0, 0.0), Vector3(0.95, 0.0, 0.0), true)
	for x: float in [-0.88, 0.88]:
		batch.box(lacquer, Vector3(0.035, at.y, 0.035), Transform3D(Basis.IDENTITY, Vector3(x, -at.y / 2.0, 0.0)), false)
		batch.box(lacquer, Vector3(0.05, 0.04, 0.5), Transform3D(Basis.IDENTITY, Vector3(x, 0.02 - at.y, 0.0)), false)
	batch.box(lacquer, Vector3(1.76, 0.03, 0.025), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.25 - at.y, 0.0)), false)
	# The collar, turned back, and the red lining in it.
	for side: float in [-1.0, 1.0]:
		var band := Transform3D(Basis(Vector3.BACK, side * 0.13), Vector3(side * 0.075, -0.24, 0.062))
		batch.box(FurnitureKit.cloth(Color(0.42, 0.06, 0.05)), Vector3(0.03, 0.5, 0.012), band * Transform3D(Basis.IDENTITY, Vector3(-side * 0.035, 0.0, 0.0)), false)
		batch.box(FurnitureKit.cloth(CREAM), Vector3(0.05, 0.52, 0.014), band, false)
	batch.build(root, "Stand")


## A dress form on a post, `foot` its base; `up` metres to the hips.
static func form(batch: MeshBatch, foot: Vector3, up: float, skin: Material, turn := 0.0) -> void:
	var iron := FurnitureKit.black_iron()
	var wood := BoozerKit.wood(Color(0.5, 0.32, 0.2), 0.5)
	batch.lathe(iron, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.17, 0.0), Vector2(0.16, 0.025), Vector2(0.05, 0.05), Vector2(0.025, 0.1), Vector2(0.02, up)]), Transform3D(Basis.IDENTITY, foot))
	var body := Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(Vector3(1.0, 1.0, 0.7)), foot + Vector3.UP * up)
	batch.lathe(skin, PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.17, 0.005), Vector2(0.185, 0.08), Vector2(0.175, 0.16), Vector2(0.142, 0.27), Vector2(0.15, 0.36),
		Vector2(0.182, 0.47), Vector2(0.192, 0.55), Vector2(0.175, 0.62), Vector2(0.11, 0.67), Vector2(0.062, 0.7), Vector2(0.055, 0.76), Vector2(0.0, 0.765)]), body, 24)
	batch.lathe(wood, PackedVector2Array([Vector2(0.062, 0.755), Vector2(0.062, 0.775), Vector2(0.03, 0.79), Vector2(0.02, 0.82), Vector2(0.0, 0.83)]), body, 16)


# --- The machine -------------------------------------------------------------------------

## A treadle sewing machine on its iron stand, worked from its -Z side.
static func machine(batch: MeshBatch, xform: Transform3D) -> void:
	var iron := FurnitureKit.black_iron()
	var top := BoozerKit.wood(Color(0.62, 0.4, 0.26), 0.45)
	var high := 0.74
	batch.bevel_box(top, Vector3(1.0, 0.045, 0.46), xform * _at(0.0, high, 0.0), 0.012, false)
	batch.bevel_box(top, Vector3(0.24, 0.13, 0.36), xform * _at(-0.37, high - 0.09, 0.0), 0.01, false)
	batch.cylinder(BoozerKit.brass(), 0.014, 0.02, xform * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(-0.37, high - 0.09, -0.19)))
	# The cast ends: an X with a ring in it, on splayed feet.
	for side: float in [-1.0, 1.0]:
		var x := side * 0.4
		for pair: Array in [[Vector3(x, 0.03, -0.21), Vector3(x, high - 0.03, 0.15)], [Vector3(x, 0.03, 0.21), Vector3(x, high - 0.03, -0.15)], [Vector3(x, 0.03, -0.23), Vector3(x, 0.03, 0.23)], [Vector3(x, high - 0.04, -0.2), Vector3(x, high - 0.04, 0.2)], [Vector3(x, 0.03, -0.21), Vector3(x, high - 0.04, -0.2)], [Vector3(x, 0.03, 0.21), Vector3(x, high - 0.04, 0.2)]]:
			batch.rod(iron, 0.013, xform * (pair[0] as Vector3), xform * (pair[1] as Vector3), true)
		_ring(batch, iron, xform * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(x, 0.37, 0.0)), 0.095, 0.011)
	batch.rod(iron, 0.012, xform * Vector3(-0.4, 0.37, 0.12), xform * Vector3(0.4, 0.37, 0.12))
	batch.rod(iron, 0.012, xform * Vector3(-0.4, 0.13, 0.0), xform * Vector3(0.4, 0.13, 0.0))
	# The treadle, tipped, its rod, and the wheel it drives.
	var plate := xform * Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(-0.02, 0.13, 0.0))
	for i in 7:
		batch.box(iron, Vector3(0.44, 0.012, 0.022), plate * _at(0.0, 0.0, -0.14 + i * 0.047), false)
	for side: float in [-0.21, 0.0, 0.21]:
		batch.box(iron, Vector3(0.02, 0.016, 0.31), plate * _at(side, 0.0, 0.0), false)
	var wheel := xform * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0.33, 0.32, 0.02))
	_ring(batch, iron, wheel, 0.17, 0.014)
	for i in 6:
		batch.rod(iron, 0.007, wheel.origin, wheel * (Vector3(cos(TAU * i / 6.0), sin(TAU * i / 6.0), 0.0) * 0.17))
	batch.rod(iron, 0.008, xform * Vector3(0.2, 0.14, 0.1), xform * Vector3(0.31, 0.38, 0.04))
	var hide := MegablockKit.flat(Color(0.12, 0.07, 0.04), 0.8)
	for side: float in [-0.06, 0.06]:
		batch.rod(hide, 0.005, xform * Vector3(0.335, 0.34, side * 2.6 + 0.02), xform * Vector3(0.335, high + 0.17, side))
	# The head: bed, pillar, arm and face, black with a gold line round it.
	var black := MegablockKit.flat(Color(0.012, 0.012, 0.014), 0.18, 0.3)
	var gold := BoozerKit.brass()
	var bright := FurnitureKit.bright_metal()
	var bed := high + 0.022
	batch.bevel_box(black, Vector3(0.44, 0.045, 0.17), xform * _at(0.05, bed + 0.022, 0.0), 0.012, false)
	batch.box(gold, Vector3(0.4, 0.002, 0.003), xform * _at(0.05, bed + 0.046, -0.07), false)
	batch.box(gold, Vector3(0.4, 0.002, 0.003), xform * _at(0.05, bed + 0.046, 0.07), false)
	batch.lathe(black, PackedVector2Array([Vector2(0.062, 0.0), Vector2(0.05, 0.03), Vector2(0.04, 0.1), Vector2(0.044, 0.18), Vector2(0.05, 0.25), Vector2(0.03, 0.275), Vector2(0.0, 0.28)]), xform * _at(0.2, bed + 0.04, 0.0), 20)
	var arm := xform * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.2, bed + 0.265, 0.0))
	batch.lathe(black, PackedVector2Array([Vector2(0.046, -0.03), Vector2(0.044, 0.06), Vector2(0.034, 0.18), Vector2(0.038, 0.29), Vector2(0.0, 0.3)]), arm, 20)
	batch.bevel_box(black, Vector3(0.06, 0.15, 0.075), xform * _at(-0.09, bed + 0.225, 0.0), 0.016, false)
	batch.box(bright, Vector3(0.004, 0.12, 0.055), xform * _at(-0.122, bed + 0.225, 0.0), false)
	batch.rod(bright, 0.006, xform * Vector3(-0.09, bed + 0.16, 0.0), xform * Vector3(-0.09, bed + 0.055, 0.0))
	batch.box(bright, Vector3(0.022, 0.004, 0.035), xform * _at(-0.09, bed + 0.052, 0.0), false)
	batch.box(gold, Vector3(0.16, 0.022, 0.002), xform * _at(0.06, bed + 0.265, -0.042), false)
	var hand := xform * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0.27, bed + 0.265, 0.0))
	_ring(batch, bright, hand, 0.062, 0.011)
	batch.cylinder(black, 0.055, 0.02, hand * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO))
	batch.rod(bright, 0.003, xform * Vector3(0.08, bed + 0.3, 0.0), xform * Vector3(0.08, bed + 0.39, 0.0))
	batch.cylinder(FurnitureKit.cloth(Color(0.5, 0.06, 0.05)), 0.018, 0.05, xform * _at(0.08, bed + 0.345, 0.0))


static func _ring(batch: MeshBatch, material: Material, xform: Transform3D, radius: float, thick: float) -> void:
	var sides := 20
	for i in sides:
		var a := Vector3(cos(TAU * i / sides), sin(TAU * i / sides), 0.0) * radius
		var b := Vector3(cos(TAU * (i + 1) / sides), sin(TAU * (i + 1) / sides), 0.0) * radius
		batch.rod(material, thick, xform * a, xform * b)


## Dressmaker's shears lying flat, points toward -Z.
static func shears(batch: MeshBatch, xform: Transform3D) -> void:
	var steel := FurnitureKit.bright_metal()
	for side: float in [-1.0, 1.0]:
		var half := xform * Transform3D(Basis(Vector3.UP, side * 0.16), Vector3(0.0, 0.004 * side, 0.0))
		batch.box(steel, Vector3(0.022, 0.005, 0.17), half * _at(0.0, 0.0, -0.085), false)
		_ring(batch, FurnitureKit.black_iron(), half * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(side * 0.01, 0.0, 0.055)), 0.032, 0.006)


# --- Lettering --------------------------------------------------------------------------

## Japanese lettering in the tailor's own fonts, which hold only what this
## shop says (tools/tailor/fonts.py). Otherwise BoozerKit.lettering().
static func words(parent: Node3D, text: String, pos: Vector3, rot_y_deg: float, size: float, color: Color, brush := true, upright := false) -> Label3D:
	var label := BoozerKit.text(parent, "\n".join(text.split("")) if upright else text, pos, rot_y_deg, 128, color, true, size / 128.0)
	label.font = load(BRUSH_FONT if brush else SIGN_FONT)
	if upright:
		label.line_spacing = 128.0 - label.font.get_height(128)
	return label


## A split curtain with one character to a panel, hung from `xform`.
static func noren(parent: Node3D, batch: MeshBatch, xform: Transform3D, size: Vector2, text: String, cloth: int, ink: Color) -> void:
	var wide := size.x / text.length()
	batch.rod(BoozerKit.wood(Color(0.5, 0.36, 0.25)), 0.02, xform * Vector3(-size.x / 2.0 - 0.12, 0.0, 0.0), xform * Vector3(size.x / 2.0 + 0.12, 0.0, 0.0), true)
	for i in text.length():
		var x := (i + 0.5) * wide - size.x / 2.0
		hang(parent, cloths(), xform * _at(x, 0.0, 0.0), Vector2(wide - 0.025, size.y), uv(cloth), 0.014, i)
		words(parent, text[i], xform * Vector3(x, -size.y * 0.52, 0.035), rad_to_deg(xform.basis.get_euler().y), wide * 0.6, ink)


static func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))
