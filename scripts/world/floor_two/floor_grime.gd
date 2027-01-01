class_name FloorGrime
extends RefCounted
## The filth on Floor 2: a finish for its walls, floors and ceilings, all
## chipped paint, brick, cracks, lino and boards (kings_surface.gdshader), under
## soot, damp and mould (kings_grime.png, painted by
## tools/world/kings_grime.py), and what people
## have dropped, kicked into the corners and left hanging. RoomGrid puts the
## coats on as it builds, and strew() and cables() dress an area. Nothing here
## is solid.
##
## The ground floor and Floor 1 are built in the same finish by solid(), which
## MegablockKit.old_concrete(), old_gallery() and old_room() give out.
##
## The coats are one picture with four parts, so a whole tile of a room's
## walls, floor and ceiling adds a single draw.

const SHEET := "kings_grime"
const SURFACE := preload("res://shaders/kings_surface.gdshader")
const HALF := 0.5
## Kept off the edges of each part, or the next one shows along the joins.
const INSET := 0.004
const WALLS: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(HALF, 0.0)]
const FLOOR := Vector2(0.0, HALF)
const CEILING := Vector2(HALF, HALF)
## In front of the concrete, behind paint and posters.
const CLEAR := 0.006
const RAGS: Array[Color] = [Color(0.2, 0.17, 0.13), Color(0.24, 0.08, 0.06), Color(0.13, 0.15, 0.15)]
const AMBER := Color(1.0, 0.55, 0.12)


static var _soft_material: StandardMaterial3D
## How high the floor being built is, which the finish measures damp and dirt
## up from. Floor 3 sets it while it builds (FloorThree), and puts it back.
static var ground := SecondFloor.FLOOR_Y
## [fronts, ground] -> its material.
static var _finishes: Dictionary[Array, ShaderMaterial] = {}
static var _variants: Dictionary[String, Shader] = {}
static var _solids: Dictionary[String, ShaderMaterial] = {}
static var _irons: Dictionary[Color, StandardMaterial3D] = {}


## What a room's surfaces are finished in. `fronts` is for the gallery, where
## it goes over doors and windows and lets them show.
static func finish(fronts := false) -> ShaderMaterial:
	var key := [fronts, ground]
	if not _finishes.has(key):
		var material := ShaderMaterial.new()
		material.shader = SURFACE
		if fronts:
			material.shader = _variant("FRONTS")
		material.set_shader_parameter("ground", ground)
		_give_textures(material)
		_finishes[key] = material
	return _finishes[key]


## The same finish as something to build in, for the floors below: walls,
## floors and ceilings can all be boxes of it, in one draw. `floor_y` is the
## height of the floor, and `top` how high the walls go. `look` sets any more
## of the shader's own numbers.
static func solid(key: String, floor_y: float, top: float, look := {}) -> ShaderMaterial:
	if not _solids.has(key):
		var material := ShaderMaterial.new()
		material.shader = _variant("SOLID")
		material.set_shader_parameter("ground", floor_y)
		material.set_shader_parameter("wall_top", top)
		for uniform: String in look:
			material.set_shader_parameter(uniform, look[uniform])
		_give_textures(material)
		# It's a plain surface: DrawDistance takes other shaders for lights.
		material.set_meta(DrawDistance.UNLIT_SURFACE, true)
		_solids[key] = material
	return _solids[key]


static func _variant(define: String) -> Shader:
	if not _variants.has(define):
		var shader := Shader.new()
		shader.code = SURFACE.code.replace("shader_type spatial;", "shader_type spatial;\n#define " + define)
		_variants[define] = shader
	return _variants[define]


static func _give_textures(material: ShaderMaterial) -> void:
	material.set_shader_parameter("filth", GrimeMaterials.decal(SHEET).albedo_texture)
	for part: Array in [["wall", GrimeMaterials.concrete()], ["floor", GrimeMaterials.concrete_floor()]]:
		material.set_shader_parameter(part[0] + "_colour", (part[1] as StandardMaterial3D).albedo_texture)
		material.set_shader_parameter(part[0] + "_bumps", (part[1] as StandardMaterial3D).normal_texture)
	material.set_shader_parameter("noise", load(GrimeMaterials.TEXTURES + "kings_noise.png"))
	material.set_shader_parameter("brick_colour", load(GrimeMaterials.TEXTURES + "sewer_brick/sewer_brick_diff.jpg"))
	material.set_shader_parameter("brick_bumps", load(GrimeMaterials.TEXTURES + "sewer_brick/sewer_brick_nor_gl.jpg"))


## Old steel for rails, frames and brackets: the rust's drawn small enough to
## see on something no wider than a hand.
static func iron(tint := Color(0.62, 0.55, 0.5)) -> StandardMaterial3D:
	if not _irons.has(tint):
		var material := GrimeMaterials.rusted_metal(tint).duplicate() as StandardMaterial3D
		material.uv1_scale = Vector3.ONE * 1.7
		_irons[tint] = material
	return _irons[tint]


## A coat over a stretch of wall. `face` is its middle, facing +Z.
## `paint` covers it to the top, if it's not white.
static func coat_wall(batch: MeshBatch, size: Vector2, face: Transform3D, paint := Color.WHITE, fronts := false) -> void:
	# The same along any one wall, so each stretch runs into the next.
	var line := face.basis.z.dot(face.origin)
	_coat(batch, size, face, WALLS[absi(roundi(line * 2.0)) % 2], CLEAR, paint, fronts)


## coat_wall() for something narrow: a slice of the sheet, not all of it squeezed in.
static func coat_post(batch: MeshBatch, size: Vector2, face: Transform3D) -> void:
	var line := face.basis.z.dot(face.origin)
	var part := Rect2(WALLS[absi(roundi(line * 2.0)) % 2], Vector2.ONE * HALF).grow(-INSET)
	part.size.x *= minf(size.x / 5.0, 1.0)
	batch.quad_from_sheet(finish(), size, face * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, CLEAR)), part)


static func coat_floor(batch: MeshBatch, size: Vector2, at: Vector3, fronts := false) -> void:
	_coat_flat(batch, size, at + Vector3.UP * CLEAR, FLOOR, -PI / 2.0, fronts)


## The floor through an opening in a gallery's fronts, which are at z `face`
## with the room's floor from `face` + 0.2: the gallery's coat carried on, and a
## steel strip over the step up.
static func threshold(batch: MeshBatch, gap: Vector2, face: float) -> void:
	var mid := (gap.x + gap.y) / 2.0
	var wide := gap.y - gap.x
	coat_floor(batch, Vector2(wide, 0.2), Vector3(mid, 0.006, face + 0.1), true)
	batch.box_at(iron(Color(0.44, 0.41, 0.37)), Vector3(wide, 0.06, 0.14), Vector3(mid, 0.006, face + 0.2), false)


static func coat_ceiling(batch: MeshBatch, size: Vector2, at: Vector3, fronts := false) -> void:
	_coat_flat(batch, size, at + Vector3.DOWN * CLEAR, CEILING, PI / 2.0, fronts)


static func _coat_flat(batch: MeshBatch, size: Vector2, at: Vector3, part: Vector2, tilt: float, fronts: bool) -> void:
	_coat(batch, size, Transform3D(Basis(Vector3.RIGHT, tilt), at), part, 0.0, Color.WHITE, fronts)


static func _coat(batch: MeshBatch, size: Vector2, face: Transform3D, part: Vector2, off: float, paint: Color, fronts: bool) -> void:
	batch.quad_from_sheet(finish(fronts), size, face * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, off)), Rect2(part, Vector2.ONE * HALF).grow(-INSET), paint)


## Things lying about are drawn in patches this big (m), gone past RANGE.
const PATCH := 10.0
const RANGE := 24.0

## What's underfoot over an area (x, z), most of it along the walls: spent
## pins, bottles, cans, rags, flattened boxes and bits of the building.
static func strew(q: RoomGrid, i: int, area: Rect2, count: int, rng_seed: int) -> void:
	strew_under(q.room_root(i), area, count, rng_seed)


## The same anywhere: `floor_y` is the floor's height under `root`, and it's
## gone past `reach`.
static func strew_under(root: Node3D, area: Rect2, count: int, rng_seed: int, floor_y := 0.0, reach := RANGE) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var patches := {}
	for k in count:
		var spot := Vector2(rng.randf(), rng.randf())
		if rng.randf() < 0.65:
			# Kicked to one side.
			spot[k % 2] = 0.04 + rng.randf() * 0.09 if rng.randf() < 0.5 else 0.96 - rng.randf() * 0.09
		var at := Vector3(area.position.x + area.size.x * spot.x, floor_y + 0.02, area.position.y + area.size.y * spot.y)
		var patch := Vector2i(floori(at.x / PATCH), floori(at.z / PATCH))
		if not patches.has(patch):
			patches[patch] = MeshBatch.new()
		_drop(patches[patch], at, rng)
	for patch: Vector2i in patches:
		_lay((patches[patch] as MeshBatch).build(root, "Strewn", false), reach)


static func _lay(drawn: MeshInstance3D, reach: float) -> void:
	drawn.visibility_range_end = reach


## Cloth and card in any colour, all one material.
## Cloth, card and paper: any colour, by the vertex.
static func soft() -> StandardMaterial3D:
	if _soft_material == null:
		_soft_material = StandardMaterial3D.new()
		_soft_material.vertex_color_use_as_albedo = true
		_soft_material.vertex_color_is_srgb = true
		_soft_material.roughness = 0.97
	return _soft_material


static func _drop(batch: MeshBatch, at: Vector3, rng: RandomNumberGenerator) -> void:
	var turn := Basis(Vector3.UP, rng.randf() * TAU)
	var flat := turn * Basis(Vector3.BACK, PI / 2.0)
	match rng.randi() % 8:
		0, 1:  # A spent pin, a drop left in it.
			batch.cylinder(FurnitureKit.bright_metal(), 0.012, 0.09, Transform3D(flat, at + Vector3.UP * 0.012), true, false, 6)
			batch.cylinder(MegablockKit.glow(AMBER, 1.2), 0.009, 0.03, Transform3D(flat, at + flat * Vector3(0.0, 0.06, 0.0) + Vector3.UP * 0.012), true, false, 6)
		2:  # A bottle.
			var glass := MegablockKit.flat(Color(0.08, 0.08, 0.04), 0.15, 0.1)
			batch.lathe(glass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.036, 0.0), Vector2(0.036, 0.15), Vector2(0.013, 0.2), Vector2(0.014, 0.26), Vector2(0.0, 0.26)]), Transform3D(flat, at + Vector3.UP * 0.036) if rng.randf() < 0.7 else Transform3D(turn, at + Vector3.DOWN * 0.02), 8)
		3:  # A can, stood on.
			batch.cylinder(MegablockKit.rusted_metal(), 0.034, 0.05 + rng.randf() * 0.06, Transform3D(flat, at + Vector3.UP * 0.03), true, false, 8)
		4, 5:  # A flattened box.
			var card := Color(0.2, 0.145, 0.09).darkened(rng.randf() * 0.55)
			batch.box(soft(), Vector3(rng.randf_range(0.3, 0.8), 0.012, rng.randf_range(0.25, 0.6)), Transform3D(turn * Basis(Vector3.RIGHT, rng.randf_range(-0.03, 0.03)), at + Vector3.UP * 0.008), false, card)
		6:  # A rag.
			var rag := RAGS[rng.randi() % RAGS.size()]
			for fold in 3:
				batch.bevel_box(soft(), Vector3(rng.randf_range(0.14, 0.34), 0.045, rng.randf_range(0.1, 0.22)), Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.2, 0.2)), at + Vector3(rng.randf_range(-0.09, 0.09), 0.018 + fold * 0.014, rng.randf_range(-0.09, 0.09))), 0.02, false, rag)
		_:  # Bits of the building.
			for chip in 4:
				var size := Vector3(rng.randf_range(0.04, 0.16), rng.randf_range(0.03, 0.08), rng.randf_range(0.04, 0.13))
				batch.box(MegablockKit.concrete(), size, Transform3D(Basis.from_euler(Vector3(rng.randf() * 0.4, rng.randf() * TAU, rng.randf() * 0.4)), at + Vector3(rng.randf_range(-0.2, 0.2), size.y * 0.35, rng.randf_range(-0.2, 0.2))), false)


## Cables slung across an area under its roof, with a few ends hanging.
static func cables(q: RoomGrid, i: int, area: Rect2, runs: int, rng_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var top := q.height(i) - 0.06
	var batch := MeshBatch.new()
	for k in runs:
		var across := k % 2 == 0
		var a := Vector3(area.position.x, top, rng.randf_range(area.position.y, area.end.y)) if across else Vector3(rng.randf_range(area.position.x, area.end.x), top, area.position.y)
		var b := Vector3(area.end.x, top, rng.randf_range(area.position.y, area.end.y)) if across else Vector3(rng.randf_range(area.position.x, area.end.x), top, area.end.y)
		sling(batch, a, b, rng.randf_range(0.03, 0.07), rng.randi_range(2, 4))
		var loose := a.lerp(b, rng.randf_range(0.25, 0.75))
		batch.rod(GrimeMaterials.rubber(), 0.012, loose, loose + Vector3(rng.randf_range(-0.15, 0.15), -rng.randf_range(0.6, 1.0), rng.randf_range(-0.15, 0.15)))
	batch.build(q.room_root(i), "Cables", false)


## `count` cables side by side from `a` to `b`, clipped up every few metres
## and sagging `sag` between.
static func sling(batch: MeshBatch, a: Vector3, b: Vector3, sag: float, count: int) -> void:
	var clips := maxi(roundi(a.distance_to(b) / 3.5), 1)
	var side := (b - a).cross(Vector3.UP).normalized() * 0.04
	for c in count:
		var last := a + side * c
		for k in clips * 4:
			var t := float(k + 1) / (clips * 4)
			var dip: float = [0.75, 1.0, 0.75, 0.0][k % 4] * sag * (1.0 + 0.3 * c)
			var next := a.lerp(b, t) + side * c + Vector3.DOWN * dip
			batch.rod(GrimeMaterials.rubber(), 0.014, last, next)
			last = next
