class_name GymFinish
extends RefCounted
## What everything in the Kings' gym (KingsGym) and its old locker room
## (KingsSweatbox) is finished in: Floor 2's filthy walls (FloorGrime,
## kings_surface.gdshader) measured from the gym's own floors, and the wellness
## centre's court boards, canvas and tiles (gym_floor.gdshader), and one worn
## material for anything painted or padded (gym_worn.gdshader), coloured by
## vertex.

const FLOOR := preload("res://shaders/gym_floor.gdshader")
const WORN := preload("res://shaders/gym_worn.gdshader")
const SHAFT := preload("res://shaders/lamp_shaft.gdshader")
const CLEAR := 0.006
## No coat's drawn bigger than this (m) in one piece: each has the filth
## picture across it once.
const PIECE := 4.5
const RUBBER := Color(0.13, 0.13, 0.135)
## The centre's own paint, to waist height.
const PAINT := Color(0.17, 0.27, 0.28)

static var _made: Dictionary[String, ShaderMaterial] = {}


static func _noise() -> Texture2D:
	return load(GrimeMaterials.TEXTURES + "kings_noise.png")


## Floor 2's finish, painted to waist height above `ground` (the world's y).
static func filth(ground: float) -> ShaderMaterial:
	var key := "filth%.2f" % ground
	if not _made.has(key):
		var material := FloorGrime.finish().duplicate() as ShaderMaterial
		material.set_shader_parameter("ground", ground)
		material.set_shader_parameter("paint", PAINT)
		_made[key] = material
	return _made[key]


## "BOARDS", "CANVAS" or "TILES" (gym_floor.gdshader).
static func laid(kind: String) -> ShaderMaterial:
	if not _made.has(kind):
		var shader := Shader.new()
		shader.code = FLOOR.code.replace("shader_type spatial;", "shader_type spatial;\n#define " + kind)
		var material := ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter("noise", _noise())
		material.set_shader_parameter("under_colour", GrimeMaterials.concrete_floor().albedo_texture)
		_made[kind] = material
	return _made[kind]


## Padding, painted wood and steel: give MeshBatch the colour.
static func worn() -> ShaderMaterial:
	return _worn("worn", Color.WHITE, 0.5, 0.42)


## The same for what MeshBatch can't colour (rods, tyres).
static func rubber() -> ShaderMaterial:
	return _worn("rubber", RUBBER, 0.1, 0.3)


static func _worn(key: String, tint: Color, wear: float, gloss: float) -> ShaderMaterial:
	if not _made.has(key):
		var material := ShaderMaterial.new()
		material.shader = WORN
		material.set_shader_parameter("noise", _noise())
		material.set_shader_parameter("tint", tint)
		material.set_shader_parameter("wear", wear)
		material.set_shader_parameter("gloss", gloss)
		if key == "rubber":
			material.set_shader_parameter("under", Color(0.3, 0.29, 0.27))
		_made[key] = material
	return _made[key]


# --- Coats ------------------------------------------------------------------------------

## Floor 2's finish over a stretch of wall: `face` is its middle, facing +Z.
## `paint` covers it to the top, if it's not white.
static func coat_wall(batch: MeshBatch, size: Vector2, face: Transform3D, ground: float, paint := Color.WHITE) -> void:
	_coat(batch, size, face, ground, FloorGrime.WALLS, paint)


static func coat_floor(batch: MeshBatch, area: Rect2, y: float) -> void:
	var middle := area.get_center()
	_coat(batch, area.size, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(middle.x, y, middle.y)), y, [FloorGrime.FLOOR] as Array[Vector2])


static func coat_ceiling(batch: MeshBatch, area: Rect2, y: float, ground: float) -> void:
	var middle := area.get_center()
	_coat(batch, area.size, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(middle.x, y, middle.y)), ground, [FloorGrime.CEILING] as Array[Vector2])


static func _coat(batch: MeshBatch, size: Vector2, face: Transform3D, ground: float, parts: Array[Vector2], paint := Color.WHITE) -> void:
	var across := maxi(ceili(size.x / PIECE), 1)
	var up := maxi(ceili(size.y / PIECE), 1)
	var piece := Vector2(size.x / across, size.y / up)
	for i in across:
		for j in up:
			var at := Vector3(-size.x / 2.0 + piece.x * (i + 0.5), -size.y / 2.0 + piece.y * (j + 0.5), CLEAR)
			batch.quad_from_sheet(filth(ground), piece, face * Transform3D(Basis.IDENTITY, at), Rect2(parts[i % parts.size()], Vector2.ONE * FloorGrime.HALF).grow(-FloorGrime.INSET), paint)


## Boards or canvas over `area` (x, z) at height `y`, laid out from `from`.
static func lay(batch: MeshBatch, kind: String, area: Rect2, y: float, from := Vector2.ZERO) -> void:
	var middle := area.get_center()
	batch.quad_from_sheet(laid(kind), area.size, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(middle.x, y, middle.y)), Rect2(area.position - from, area.size))


## Tiles over a wall: `face` is its middle, facing +Z.
static func tile(batch: MeshBatch, size: Vector2, face: Transform3D) -> void:
	# Measured along the wall and down from the top, so pieces line up.
	var along := face.basis.x.dot(face.origin) - size.x / 2.0
	batch.quad_from_sheet(laid("TILES"), size, face * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, CLEAR)), Rect2(Vector2(along, -face.origin.y - size.y / 2.0), size))


# --- Pieces -----------------------------------------------------------------------------

## A tyre lying flat, its middle at `xform`.
static func tyre(batch: MeshBatch, xform: Transform3D, radius := 0.32, tall := 0.22) -> void:
	var h := tall / 2.0
	var hole := radius * 0.56
	var ring := PackedVector2Array([
		Vector2(hole, -h * 0.55), Vector2(hole + 0.02, -h * 0.9), Vector2(radius - 0.05, -h), Vector2(radius - 0.01, -h * 0.62), Vector2(radius, 0.0),
		Vector2(radius - 0.01, h * 0.62), Vector2(radius - 0.05, h), Vector2(hole + 0.02, h * 0.9), Vector2(hole, h * 0.55), Vector2(hole + 0.05, 0.0), Vector2(hole, -h * 0.55),
	])
	batch.lathe(rubber(), ring, xform, 18)
	# Tread blocks.
	for k in 18:
		var a := TAU * (k + 0.5) / 18.0
		var out := Basis(Vector3.UP, -a)
		batch.box(worn(), Vector3(0.018, tall * 0.62, 0.052), xform * Transform3D(out * Basis(Vector3.RIGHT, 0.35), Vector3(cos(a), 0.0, sin(a)) * radius), false, RUBBER)


## A length of cloth hung over a rail at `at`, down both sides of it.
static func hung_cloth(batch: MeshBatch, at: Transform3D, wide: float, front: float, back: float, color: Color) -> void:
	for side: float in [-1.0, 1.0]:
		var long := front if side > 0.0 else back
		for fold in 3:
			var x := (fold - 1) * wide / 3.0
			batch.box(worn(), Vector3(wide / 3.0 + 0.004, long, 0.014), at * Transform3D(Basis(Vector3.UP, (fold - 1) * 0.22) * Basis(Vector3.RIGHT, side * 0.05), Vector3(x, -long / 2.0 + 0.02, side * (0.045 + 0.008 * (fold % 2)))), false, color)
	batch.box(worn(), Vector3(wide, 0.018, 0.1), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.03, 0.0)), false, color)


## A shaft of lit dust from a lamp at `top` down `tall` metres.
static func shaft(parent: Node3D, top: Vector3, tall: float, radius: float, tint: Color, strength: float) -> MeshInstance3D:
	var key := "shaft%s%.2f%.1f" % [tint.to_html(), strength, tall]
	if not _made.has(key):
		var material := ShaderMaterial.new()
		material.shader = SHAFT
		material.set_shader_parameter("tint", tint)
		material.set_shader_parameter("strength", strength)
		material.set_shader_parameter("tall", tall)
		_made[key] = material
	var batch := MeshBatch.new()
	batch.lathe(_made[key], PackedVector2Array([Vector2(radius, 0.0), Vector2(0.2, tall)]), Transform3D(Basis.IDENTITY, top + Vector3.DOWN * tall), 28)
	var drawn := batch.build(parent, "Shaft", false)
	drawn.visibility_range_end = 40.0
	return drawn
