class_name WashingLine
extends RefCounted
## Washing hung out to dry: a line that sags between two points, with
## shirts, trousers, sheets, towels and socks pegged along it, each turned
## a little by the draught. Everything goes into a MeshBatch, and all the
## cloth shares one material (a woven, stained fabric coloured per garment
## by vertex colour), so a line costs a single extra surface.

## Faded hab colours: greys, off-whites, work blues, rust reds, drab greens.
const COLORS: Array[Color] = [
	Color(0.72, 0.7, 0.62), Color(0.6, 0.58, 0.52), Color(0.32, 0.36, 0.44), Color(0.22, 0.27, 0.36),
	Color(0.52, 0.18, 0.14), Color(0.42, 0.4, 0.26), Color(0.3, 0.33, 0.27), Color(0.45, 0.32, 0.22),
	Color(0.68, 0.62, 0.45),
]

static var _cloth: StandardMaterial3D
static var _line: StandardMaterial3D
static var _pegs: StandardMaterial3D


## Hangs a line from `from` to `to` (its two tie points; keep them level)
## with garments along it, sagging `sag` metres in the middle. `fill` is
## roughly how much of the line is covered.
static func hang(batch: MeshBatch, from: Vector3, to: Vector3, rng: RandomNumberGenerator, sag := 0.12, fill := 0.75) -> void:
	var span := to - from
	var length := Vector2(span.x, span.z).length()
	if length < 0.5:
		return
	# The line, in short straight pieces along the curve.
	const PIECES := 8
	for k in PIECES:
		batch.rod(_line_material(), 0.008, _at(from, to, sag, float(k) / PIECES), _at(from, to, sag, float(k + 1) / PIECES))
	var along := Vector3(span.x, 0.0, span.z).normalized()
	var d := 0.25 + rng.randf_range(0.0, 0.3)
	while d < length - 0.35:
		if rng.randf() > fill:
			d += rng.randf_range(0.3, 0.7)
			continue
		var kind := _pick(rng)
		var width: float = {"shirt": 0.55, "trousers": 0.42, "sheet": rng.randf_range(0.9, 1.3), "towel": 0.42, "socks": 0.22, "vest": 0.4}[kind]
		if d + width > length - 0.2:
			# No room for it: finish the line off with something small.
			kind = "socks" if length - 0.2 - d < 0.42 else "towel"
			width = 0.22 if kind == "socks" else 0.42
			if d + width > length - 0.2:
				break
		var t := (d + width / 2.0) / length
		var top := _at(from, to, sag, t)
		# Turned a touch about the line, and swung out by the draught.
		var basis := Basis(along, Vector3.UP, along.cross(Vector3.UP)) * Basis(Vector3.RIGHT, rng.randf_range(-0.18, 0.18)) * Basis(Vector3.BACK, rng.randf_range(-0.05, 0.05))
		var color: Color = COLORS[rng.randi() % COLORS.size()] * rng.randf_range(0.85, 1.05)
		color.a = 1.0
		_garment(batch, kind, Transform3D(basis, top), width, color, rng)
		d += width + rng.randf_range(0.06, 0.3)


## A point on the sagging line, `t` of the way along.
static func _at(from: Vector3, to: Vector3, sag: float, t: float) -> Vector3:
	return from.lerp(to, t) - Vector3.UP * sag * 4.0 * t * (1.0 - t)


static func _pick(rng: RandomNumberGenerator) -> String:
	var roll := rng.randf()
	if roll < 0.3:
		return "shirt"
	if roll < 0.48:
		return "trousers"
	if roll < 0.62:
		return "sheet"
	if roll < 0.78:
		return "towel"
	if roll < 0.9:
		return "vest"
	return "socks"


## One garment hanging from `xform` (its origin on the line, X along the
## line, Y up), `width` wide along the line.
static func _garment(batch: MeshBatch, kind: String, xform: Transform3D, width: float, color: Color, rng: RandomNumberGenerator) -> void:
	var w := width
	match kind:
		"shirt":
			var body := Vector2(w * 0.72, rng.randf_range(0.55, 0.7))
			_panel(batch, xform, Vector2(0.0, -body.y / 2.0 - 0.02), body, color)
			# Sleeves hanging down and out from the shoulders.
			for s: float in [-1.0, 1.0]:
				var sleeve := Transform3D(Basis(Vector3.BACK, s * 0.35), Vector3(s * (body.x / 2.0 + 0.05), -0.12, 0.0))
				_panel(batch, xform * sleeve, Vector2(0.0, -0.16), Vector2(0.16, 0.32), color * 0.95)
			# Collar, a shade darker.
			_panel(batch, xform, Vector2(0.0, -0.05), Vector2(0.16, 0.08), color * 0.7, 0.004)
			_peg(batch, xform, -body.x / 2.0 + 0.04)
			_peg(batch, xform, body.x / 2.0 - 0.04)
		"vest":
			var body := Vector2(w * 0.8, rng.randf_range(0.5, 0.62))
			_panel(batch, xform, Vector2(0.0, -body.y / 2.0 - 0.02), body, color)
			_peg(batch, xform, -body.x / 2.0 + 0.04)
			_peg(batch, xform, body.x / 2.0 - 0.04)
		"trousers":
			# Pegged up by the cuffs, the legs hanging to the waistband.
			var leg := rng.randf_range(0.75, 0.95)
			for s: float in [-1.0, 1.0]:
				_panel(batch, xform, Vector2(s * w * 0.27, -leg / 2.0), Vector2(w * 0.42, leg), color)
				_peg(batch, xform, s * w * 0.27)
			_panel(batch, xform, Vector2(0.0, -leg + 0.12), Vector2(w * 0.96, 0.24), color * 0.9, 0.004)
			_panel(batch, xform, Vector2(0.0, -leg - 0.02), Vector2(w * 0.98, 0.05), color * 0.6, 0.006)
		"sheet":
			# Folded over the line: a long drop on one side, a short one behind.
			var drop := rng.randf_range(0.7, 0.95)
			_panel(batch, xform, Vector2(0.0, -drop / 2.0), Vector2(w, drop), color)
			_panel(batch, xform, Vector2(0.0, -drop * 0.3), Vector2(w * 0.98, drop * 0.6), color * 0.85, -0.02)
			# A darker stripe across the hem.
			_panel(batch, xform, Vector2(0.0, -drop + 0.08), Vector2(w, 0.06), color * 0.65, 0.004)
			for k in 3:
				_peg(batch, xform, -w / 2.0 + 0.06 + k * (w - 0.12) / 2.0)
		"towel":
			var drop := rng.randf_range(0.5, 0.65)
			_panel(batch, xform, Vector2(0.0, -drop / 2.0), Vector2(w, drop), color)
			_panel(batch, xform, Vector2(0.0, -drop * 0.25), Vector2(w * 0.98, drop * 0.5), color * 0.85, -0.018)
			for y: float in [-drop + 0.06, -drop + 0.1]:
				_panel(batch, xform, Vector2(0.0, y), Vector2(w, 0.02), color * 0.6, 0.004)
			_peg(batch, xform, -w / 2.0 + 0.05)
			_peg(batch, xform, w / 2.0 - 0.05)
		"socks":
			for s: float in [-1.0, 1.0]:
				var x := s * 0.05
				_panel(batch, xform, Vector2(x, -0.13), Vector2(0.08, 0.26), color)
				_panel(batch, xform * Transform3D(Basis.IDENTITY, Vector3(x + 0.03, -0.26, 0.0)), Vector2(0.0, 0.0), Vector2(0.12, 0.07), color)
				_peg(batch, xform, x)


## A flat cloth panel centred at `offset` (in the garment's X/Y), `size`
## wide and tall, nudged `depth` off the line along its normal.
static func _panel(batch: MeshBatch, xform: Transform3D, offset: Vector2, size: Vector2, color: Color, depth := 0.0) -> void:
	color.a = 1.0
	batch.quad(_cloth_material(), size, xform * Transform3D(Basis.IDENTITY, Vector3(offset.x, offset.y, depth)), color, true)


static func _peg(batch: MeshBatch, xform: Transform3D, x: float) -> void:
	batch.box(_peg_material(), Vector3(0.018, 0.07, 0.03), xform * Transform3D(Basis.IDENTITY, Vector3(x, -0.01, 0.0)), false)


# --- Materials ---------------------------------------------------------------

## Woven cloth: a fine weave with faint stains, white so the vertex colour
## gives each garment its own colour; both faces drawn.
static func _cloth_material() -> StandardMaterial3D:
	if _cloth == null:
		_cloth = StandardMaterial3D.new()
		_cloth.albedo_texture = _weave()
		_cloth.vertex_color_use_as_albedo = true
		_cloth.roughness = 1.0
		_cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
		_cloth.uv1_scale = Vector3(4.0, 4.0, 1.0)
		_cloth.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return _cloth


static func _line_material() -> StandardMaterial3D:
	if _line == null:
		_line = StandardMaterial3D.new()
		_line.albedo_color = Color(0.12, 0.11, 0.1)
		_line.roughness = 0.9
	return _line


static func _peg_material() -> StandardMaterial3D:
	if _pegs == null:
		_pegs = StandardMaterial3D.new()
		_pegs.albedo_color = Color(0.55, 0.45, 0.3)
		_pegs.roughness = 0.8
	return _pegs


## A 64 px tile of plain weave, with a couple of soft stains.
static func _weave() -> ImageTexture:
	const SIZE := 64
	var image := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var stains: Array[Vector3] = []
	for k in 3:
		stains.append(Vector3(rng.randf() * SIZE, rng.randf() * SIZE, rng.randf_range(6.0, 14.0)))
	for y in SIZE:
		for x in SIZE:
			# Over-under threads: alternate cells lit across and along.
			var warp := 0.5 + 0.5 * sin(x * PI / 2.0)
			var weft := 0.5 + 0.5 * sin(y * PI / 2.0)
			var over := warp if (x / 2 + y / 2) % 2 == 0 else weft
			var v := 0.82 + over * 0.14 + rng.randf_range(-0.04, 0.04)
			for s in stains:
				var dist := Vector2(x - s.x, y - s.y).length()
				v -= 0.1 * clampf(1.0 - dist / s.z, 0.0, 1.0)
			image.set_pixel(x, y, Color(v, v * 0.98, v * 0.94))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
