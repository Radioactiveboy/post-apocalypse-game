class_name GachaToys
extends RefCounted
## The things in the capsules, built in code: twelve big-headed figures, six
## creatures, six badges, six picture cards and six charms (GachaSets). Each
## stands on the origin, about a metre tall, facing +Z; scale it to suit.
## Everything but its picture is one mesh with painted vertices, so a cabinet
## full of them is a draw call or two each.

const BADGES := "res://assets/gacha/badges.png"
const CARDS := "res://assets/gacha/cards.png"
const BADGE_CELLS: Array[String] = ["badge_dagbore", "badge_heights", "badge_kings", "badge_baseline", "badge_rune", "badge_morami"]
const CARD_CELLS: Array[String] = ["card_tree", "card_shaft", "card_carrier", "card_ship", "card_pour", "card_door"]

const INK := Color(0.05, 0.035, 0.04)
const WHITE := Color(0.93, 0.91, 0.86)
const GOLD := Color(0.95, 0.63, 0.16)
const RED := Color(0.75, 0.07, 0.06)
const STEEL := Color(0.55, 0.58, 0.62)
const PALE := Color(0.95, 0.72, 0.55)

## The figures: skin, hair, top, legs, and what else they've got on ("extra"
## and "holds" are looked up in _dress and _hold).
const FOLK := {
	"ozzo": {"skin": Color(0.9, 0.66, 0.46), "hair": Color(0.1, 0.08, 0.08), "top": Color(0.82, 0.76, 0.62), "legs": Color(0.22, 0.23, 0.3), "apron": Color(0.88, 0.85, 0.78), "wide": 1.15, "extra": ["moustache"], "holds": "noodles"},
	"grue": {"skin": PALE, "hair": Color(0.6, 0.58, 0.55), "top": Color(0.3, 0.24, 0.19), "legs": Color(0.17, 0.14, 0.13), "hat": Color(0.24, 0.18, 0.14), "extra": ["fedora", "beard"], "holds": "coin"},
	"crake": {"skin": PALE, "hair": Color(0.3, 0.24, 0.2), "top": Color(0.28, 0.26, 0.62), "legs": Color(0.2, 0.2, 0.26), "extra": ["sleepy"], "holds": "pillow"},
	"arata": {"skin": Color(0.88, 0.65, 0.46), "hair": Color(0.62, 0.68, 0.78), "top": Color(0.72, 0.68, 0.54), "legs": Color(0.2, 0.22, 0.28), "apron": Color(0.1, 0.17, 0.34), "extra": ["goggles"], "holds": "bulb"},
	"fukuda": {"skin": Color(0.92, 0.68, 0.48), "hair": Color(0.13, 0.11, 0.11), "top": Color(0.62, 0.56, 0.42), "legs": Color(0.16, 0.14, 0.13), "apron": Color(0.45, 0.06, 0.05), "wide": 1.25, "extra": ["headband", "blush"], "holds": "steamer"},
	"shimizu": {"skin": Color(0.88, 0.64, 0.46), "hair": Color(0.9, 0.92, 0.95), "top": Color(0.2, 0.32, 0.55), "legs": Color(0.16, 0.18, 0.24), "extra": ["headband", "long_beard", "brows"], "holds": "bottle"},
	"pip": {"skin": Color(0.96, 0.74, 0.58), "hair": Color(0.42, 0.22, 0.12), "top": Color(0.36, 0.44, 0.24), "legs": Color(0.32, 0.27, 0.2), "hat": Color(0.75, 0.24, 0.18), "extra": ["cloche", "blush"], "holds": "sack"},
	"dunmore": {"skin": Color(0.4, 0.23, 0.15), "hair": Color(0.07, 0.05, 0.05), "top": Color(0.12, 0.28, 0.45), "legs": Color(0.12, 0.28, 0.45), "hat": Color(0.24, 0.22, 0.2), "wide": 1.12, "extra": ["cap", "beard"], "holds": "spanner"},
	"magnus": {"skin": PALE, "hair": Color(0.5, 0.36, 0.2), "top": Color(0.32, 0.38, 0.38), "legs": Color(0.22, 0.26, 0.27), "extra": ["moustache", "tie"], "holds": "rune"},
	"aske": {"skin": Color(0.93, 0.7, 0.54), "hair": Color(0.85, 0.83, 0.8), "top": Color(0.5, 0.35, 0.19), "legs": Color(0.5, 0.35, 0.19), "hat": Color(0.44, 0.3, 0.16), "extra": ["robe", "hood", "beard"], "holds": "tree"},
	"goro": {"skin": Color(0.86, 0.62, 0.44), "hair": Color(0.08, 0.07, 0.08), "top": Color(0.13, 0.12, 0.14), "legs": Color(0.12, 0.12, 0.15), "apron": Color(0.3, 0.05, 0.06), "wide": 1.2, "extra": ["headband", "brows"], "holds": "beer"},
	"rook": {"skin": Color(0.93, 0.69, 0.52), "hair": Color(0.1, 0.08, 0.08), "top": Color(0.32, 0.2, 0.15), "legs": Color(0.16, 0.13, 0.12), "wide": 1.35, "extra": ["pauldron", "tattoo", "brows"], "holds": "pole"},
}

static var _meshes := {}
static var _plastic: StandardMaterial3D


## A new node showing the thing.
static func make(id: String) -> MeshInstance3D:
	var toy := MeshInstance3D.new()
	toy.name = "Toy" + id.to_pascal_case()
	toy.mesh = mesh(id)
	return toy


static func mesh(id: String) -> ArrayMesh:
	if not _meshes.has(id):
		var batch := MeshBatch.new()
		var picture: Array = []
		if FOLK.has(id):
			_figure(batch, FOLK[id])
		elif id in BADGE_CELLS:
			picture = _badge(batch, BADGE_CELLS.find(id))
		elif id in CARD_CELLS:
			picture = _card(batch, CARD_CELLS.find(id))
		else:
			match id:
				"rat":
					_rat(batch, false)
				"rat_king":
					_rat(batch, true)
				"roach":
					_roach(batch)
				"mushroom":
					_mushroom(batch)
				"pigeon":
					_pigeon(batch)
				"eel":
					_eel(batch)
				"daruma":
					_daruma(batch)
				"rain_doll":
					_rain_doll(batch)
				"bun":
					_bun(batch)
				"lantern":
					_lantern(batch)
				"omamori":
					_omamori(batch)
				"cat":
					_cat(batch)
		_meshes[id] = _painted(batch, picture)
	return _meshes[id]


## The whole batch as one surface, each material's colour in its vertices,
## and then the picture, if it has one: [material, size, transform, uv].
static func _painted(batch: MeshBatch, picture: Array) -> ArrayMesh:
	var holder := Node3D.new()
	var built := batch.build(holder, "Toy").mesh as ArrayMesh
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	for surface in built.get_surface_count():
		var arrays := built.surface_get_arrays(surface)
		var tint := (built.surface_get_material(surface) as StandardMaterial3D).albedo_color
		points.append_array(arrays[Mesh.ARRAY_VERTEX])
		normals.append_array(arrays[Mesh.ARRAY_NORMAL])
		var paint := PackedColorArray()
		paint.resize((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
		paint.fill(tint)
		colors.append_array(paint)
	holder.free()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	result.surface_set_material(0, plastic())
	if not picture.is_empty():
		var sheet := MeshBatch.new()
		sheet.quad_from_sheet(picture[0], picture[1], picture[2], picture[3])
		var other := Node3D.new()
		var face := sheet.build(other, "Picture").mesh as ArrayMesh
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, face.surface_get_arrays(0))
		result.surface_set_material(1, picture[0])
		other.free()
	return result


## Glossy vinyl, coloured by its vertices.
static func plastic() -> StandardMaterial3D:
	if _plastic == null:
		_plastic = StandardMaterial3D.new()
		_plastic.vertex_color_use_as_albedo = true
		_plastic.vertex_color_is_srgb = true
		_plastic.roughness = 0.32
	return _plastic


static func printed(path: String) -> StandardMaterial3D:
	if not _meshes.has(path):
		var material := StandardMaterial3D.new()
		material.albedo_texture = load(path)
		material.roughness = 0.3
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		_meshes[path] = material
	return _meshes[path]


# --- Shapes -----------------------------------------------------------------------

static func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))


static func _paint(color: Color) -> Material:
	return MegablockKit.flat(color, 0.3)


## A ball squashed to `radii`. `from` and `to` are how much of it there is,
## in degrees from the bottom (0) to the top (180).
static func _ball(batch: MeshBatch, color: Color, centre: Vector3, radii: Vector3, turn := Basis.IDENTITY, from := 0.0, to := 180.0, sides := 18) -> void:
	var profile := PackedVector2Array()
	var steps := 10
	for i in steps + 1:
		var a := deg_to_rad(lerpf(from, to, float(i) / steps))
		profile.append(Vector2(maxf(sin(a), 0.0001), -cos(a)))
	batch.lathe(_paint(color), profile, Transform3D(turn * Basis.from_scale(radii), centre), sides)


static func _turned(batch: MeshBatch, color: Color, points: Array, xform: Transform3D, sides := 18) -> void:
	batch.lathe(_paint(color), PackedVector2Array(points), xform, sides)


static func _rod(batch: MeshBatch, color: Color, radius: float, from: Vector3, to: Vector3) -> void:
	batch.rod(_paint(color), radius, from, to, true)


## A thick limb with round ends.
static func _limb(batch: MeshBatch, color: Color, radius: float, points: Array[Vector3]) -> void:
	for i in points.size():
		_ball(batch, color, points[i], Vector3.ONE * radius, Basis.IDENTITY, 0.0, 180.0, 12)
		if i > 0:
			batch.rod(_paint(color), radius, points[i - 1], points[i])


static func _box(batch: MeshBatch, color: Color, size: Vector3, xform: Transform3D, bevel := 0.02) -> void:
	batch.bevel_box(_paint(color), size, xform, bevel, false)


## The disc everything stands on.
static func _stand(batch: MeshBatch, color := Color(0.14, 0.13, 0.15)) -> void:
	_turned(batch, color, [Vector2(0.0, 0.0), Vector2(0.27, 0.0), Vector2(0.27, 0.025), Vector2(0.25, 0.045), Vector2(0.0, 0.045)], Transform3D.IDENTITY, 28)


# --- Figures ----------------------------------------------------------------------

static func _figure(batch: MeshBatch, look: Dictionary) -> void:
	var wide: float = look.get("wide", 1.0)
	var skin: Color = look["skin"]
	var top: Color = look["top"]
	var extra: Array = look["extra"]
	_stand(batch)
	if "robe" in extra:
		_turned(batch, top, [Vector2(0.21, 0.045), Vector2(0.2, 0.1), Vector2(0.13, 0.42), Vector2(0.1, 0.5), Vector2(0.0, 0.52)], Transform3D.IDENTITY)
		_turned(batch, Color(0.78, 0.66, 0.42), [Vector2(0.168, 0.255), Vector2(0.18, 0.265), Vector2(0.172, 0.285)], Transform3D.IDENTITY)
	else:
		for s: float in [-1.0, 1.0]:
			_ball(batch, INK, Vector3(s * 0.075 * wide, 0.075, 0.025), Vector3(0.062, 0.045, 0.09))
			_turned(batch, look["legs"], [Vector2(0.062, 0.08), Vector2(0.068, 0.25)], _at(s * 0.07 * wide, 0.0, 0.0), 14)
		_turned(batch, top, [Vector2(0.0, 0.2), Vector2(0.125, 0.2), Vector2(0.142, 0.26), Vector2(0.135, 0.38), Vector2(0.1, 0.48), Vector2(0.0, 0.5)], Transform3D(Basis.from_scale(Vector3(wide, 1.0, 0.86 * lerpf(1.0, wide, 0.6))), Vector3.ZERO), 22)
	# The left arm hangs, the right one holds something up.
	var shoulder := 0.125 * wide
	_limb(batch, top, 0.045, [Vector3(-shoulder, 0.42, 0.0), Vector3(-shoulder - 0.06, 0.31, 0.03)])
	_ball(batch, skin, Vector3(-shoulder - 0.075, 0.265, 0.045), Vector3.ONE * 0.042)
	_limb(batch, top, 0.045, [Vector3(shoulder, 0.42, 0.0), Vector3(shoulder + 0.055, 0.33, 0.06), Vector3(shoulder + 0.02, 0.35, 0.15)])
	var hand := Vector3(shoulder + 0.0, 0.36, 0.19)
	_ball(batch, skin, hand, Vector3.ONE * 0.044)
	if look.has("apron"):
		_apron(batch, look["apron"], wide)
	_head(batch, look)
	for part: String in extra:
		_dress(batch, part, look, wide)
	_hold(batch, look["holds"], hand)


static func _apron(batch: MeshBatch, color: Color, wide: float) -> void:
	# A strip of a slightly bigger body, round the front.
	var points: Array[Vector2] = [Vector2(0.155, 0.13), Vector2(0.152, 0.26), Vector2(0.142, 0.38), Vector2(0.125, 0.43)]
	var steps := 8
	var depth := 0.86 * lerpf(1.0, wide, 0.6)
	for i in steps:
		var a0 := lerpf(-1.05, 1.05, float(i) / steps)
		var a1 := lerpf(-1.05, 1.05, float(i + 1) / steps)
		for k in points.size() - 1:
			var narrow := 1.0 if k < 2 else 0.62
			var low := points[k]
			var high := points[k + 1]
			var corner := func(a: float, p: Vector2) -> Vector3: return Vector3(sin(a * narrow) * p.x * wide, p.y, cos(a * narrow) * p.x * depth)
			var a: Vector3 = corner.call(a0, low)
			var b: Vector3 = corner.call(a1, low)
			var c: Vector3 = corner.call(a1, high)
			var d: Vector3 = corner.call(a0, high)
			batch.triangle(_paint(color), a, b, c, Transform3D.IDENTITY)
			batch.triangle(_paint(color), a, c, d, Transform3D.IDENTITY)


const HEAD := Vector3(0.0, 0.7, 0.01)
const HEAD_SIZE := Vector3(0.245, 0.225, 0.225)


## A point on the face: `x` and `y` in head radii from its middle, `out`
## how far off the skin.
static func _face(x: float, y: float, out := 0.0) -> Vector3:
	var z := sqrt(maxf(1.0 - x * x - y * y, 0.0))
	return HEAD + Vector3(x * HEAD_SIZE.x, y * HEAD_SIZE.y, z * HEAD_SIZE.z + out)


static func _head(batch: MeshBatch, look: Dictionary) -> void:
	var skin: Color = look["skin"]
	_ball(batch, skin, HEAD, HEAD_SIZE, Basis.IDENTITY, 0.0, 180.0, 26)
	for s: float in [-1.0, 1.0]:
		_ball(batch, skin, HEAD + Vector3(s * 0.24, -0.02, 0.0), Vector3(0.035, 0.05, 0.03))
		if "sleepy" in look["extra"]:
			_box(batch, INK, Vector3(0.07, 0.012, 0.015), Transform3D(Basis(Vector3.BACK, -s * 0.12), _face(s * 0.38, -0.08, 0.002)), 0.004)
		else:
			_ball(batch, INK, _face(s * 0.38, -0.06, -0.008), Vector3(0.027, 0.04, 0.02), Basis(Vector3.UP, s * 0.38))
			_ball(batch, Color.WHITE, _face(s * 0.38 + 0.035, 0.01, 0.006), Vector3(0.009, 0.011, 0.008))
	_box(batch, INK, Vector3(0.05, 0.01, 0.012), Transform3D(Basis(Vector3.BACK, 0.12), _face(0.02, -0.42, 0.0)), 0.004)
	# Hair, sat back off the forehead.
	_ball(batch, look["hair"], HEAD + Vector3(0.0, 0.012, -0.012), HEAD_SIZE * 1.07, Basis(Vector3.RIGHT, -0.62), 84.0, 180.0, 26)


static func _dress(batch: MeshBatch, part: String, look: Dictionary, wide: float) -> void:
	var hair: Color = look["hair"]
	match part:
		"moustache":
			for s: float in [-1.0, 1.0]:
				_ball(batch, hair, _face(s * 0.17, -0.27, 0.005), Vector3(0.06, 0.02, 0.022), Basis(Vector3.BACK, -s * 0.4))
		"beard":
			_ball(batch, hair, HEAD + Vector3(0.0, -0.035, 0.012), HEAD_SIZE * Vector3(1.03, 1.03, 1.06), Basis(Vector3.RIGHT, 0.5), 0.0, 58.0, 26)
		"long_beard":
			_ball(batch, hair, HEAD + Vector3(0.0, -0.035, 0.012), HEAD_SIZE * Vector3(1.03, 1.03, 1.06), Basis(Vector3.RIGHT, 0.5), 0.0, 58.0, 26)
			_turned(batch, hair, [Vector2(0.004, 0.0), Vector2(0.07, 0.13), Vector2(0.1, 0.26), Vector2(0.0, 0.32)], Transform3D(Basis(Vector3.RIGHT, -0.12) * Basis.from_scale(Vector3(1.0, 1.0, 0.55)), Vector3(0.0, 0.27, 0.16)))
			for s: float in [-1.0, 1.0]:
				_ball(batch, hair, _face(s * 0.17, -0.28, 0.008), Vector3(0.07, 0.02, 0.022), Basis(Vector3.BACK, -s * 0.5))
		"brows":
			for s: float in [-1.0, 1.0]:
				_box(batch, hair, Vector3(0.085, 0.022, 0.02), Transform3D(Basis(Vector3.BACK, s * 0.28), _face(s * 0.38, 0.17, 0.006)), 0.006)
		"blush":
			for s: float in [-1.0, 1.0]:
				_ball(batch, Color(0.92, 0.36, 0.32), _face(s * 0.6, -0.27, -0.003), Vector3(0.032, 0.02, 0.008), Basis(Vector3.UP, s * 0.65))
		"goggles":
			_turned(batch, Color(0.2, 0.14, 0.1), [Vector2(1.075, -0.09), Vector2(1.085, 0.0), Vector2(1.05, 0.09)], Transform3D(Basis(Vector3.RIGHT, -0.32) * Basis.from_scale(HEAD_SIZE), HEAD + Vector3(0.0, 0.105, 0.0)), 26)
			for s: float in [-1.0, 1.0]:
				var lens := Transform3D(Basis(Vector3.UP, s * 0.38) * Basis(Vector3.RIGHT, PI / 2.0 - 0.5), _face(s * 0.36, 0.5, 0.02))
				batch.cylinder(_paint(GOLD), 0.062, 0.045, lens, true, false, 18)
				batch.cylinder(_paint(Color(0.3, 0.75, 0.8)), 0.046, 0.052, lens, true, false, 18)
		"headband":
			_turned(batch, WHITE, [Vector2(1.08, -0.12), Vector2(1.1, 0.0), Vector2(1.07, 0.12)], Transform3D(Basis(Vector3.RIGHT, -0.2) * Basis.from_scale(HEAD_SIZE), HEAD + Vector3(0.0, 0.075, 0.0)), 26)
			for s: float in [-1.0, 1.0]:
				_ball(batch, WHITE, HEAD + Vector3(0.1 + s * 0.03, 0.12, 0.215), Vector3(0.045, 0.02, 0.02), Basis(Vector3.BACK, s * 0.6))
		"fedora":
			_turned(batch, look["hat"], [Vector2(0.0, 0.0), Vector2(0.34, -0.015), Vector2(0.35, 0.0), Vector2(0.235, 0.022), Vector2(0.21, 0.13), Vector2(0.17, 0.16), Vector2(0.0, 0.14)], Transform3D(Basis(Vector3.RIGHT, -0.1), HEAD + Vector3(0.0, 0.1, -0.005)), 28)
			_turned(batch, INK, [Vector2(0.238, 0.02), Vector2(0.232, 0.06)], Transform3D(Basis(Vector3.RIGHT, -0.1), HEAD + Vector3(0.0, 0.1, -0.005)), 28)
		"cloche":
			_ball(batch, look["hat"], HEAD + Vector3(0.0, 0.02, 0.0), HEAD_SIZE * 1.16, Basis(Vector3.RIGHT, -0.3), 88.0, 180.0, 26)
			_turned(batch, look["hat"].darkened(0.25), [Vector2(1.14, -0.06), Vector2(1.22, 0.02), Vector2(1.12, 0.12)], Transform3D(Basis(Vector3.RIGHT, -0.3) * Basis.from_scale(HEAD_SIZE), HEAD + Vector3(0.0, 0.03, 0.0)), 26)
		"cap":
			_ball(batch, look["hat"], HEAD + Vector3(0.0, 0.045, -0.01), HEAD_SIZE * Vector3(1.17, 1.02, 1.17), Basis(Vector3.RIGHT, -0.16), 92.0, 180.0, 26)
			_ball(batch, look["hat"].darkened(0.3), HEAD + Vector3(0.0, 0.085, 0.2), Vector3(0.17, 0.02, 0.11), Basis(Vector3.RIGHT, 0.2))
		"hood":
			_ball(batch, look["hat"], HEAD + Vector3(0.0, 0.005, -0.02), HEAD_SIZE * Vector3(1.2, 1.2, 1.2), Basis(Vector3.RIGHT, -1.05), 66.0, 180.0, 28)
			_turned(batch, look["hat"].darkened(0.15), [Vector2(0.2, 0.0), Vector2(0.21, 0.04), Vector2(0.14, 0.08)], _at(0.0, 0.44, 0.0), 24)
		"tie":
			_box(batch, WHITE, Vector3(0.09, 0.1, 0.02), Transform3D(Basis(Vector3.RIGHT, -0.18), Vector3(0.0, 0.425, 0.105)), 0.006)
			_box(batch, Color(0.1, 0.45, 0.28), Vector3(0.032, 0.17, 0.02), Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0.0, 0.385, 0.121)), 0.006)
		"pauldron":
			_ball(batch, RED, Vector3(-0.125 * wide - 0.01, 0.425, 0.0), Vector3(0.095, 0.075, 0.095), Basis(Vector3.BACK, 0.5), 78.0, 180.0)
			for k in 3:
				_ball(batch, STEEL, Vector3(-0.125 * wide - 0.075 + k * 0.045, 0.45 + k * 0.022, 0.055), Vector3.ONE * 0.013)
		"tattoo":
			for k in 3:
				_box(batch, Color(0.16, 0.22, 0.32), Vector3(0.014, 0.06, 0.008), Transform3D(Basis(Vector3.UP, 0.6) * Basis(Vector3.BACK, 0.3), _face(0.58 + k * 0.08, -0.3 + k * 0.05, 0.002)), 0.002)


static func _hold(batch: MeshBatch, what: String, hand: Vector3) -> void:
	match what:
		"noodles":
			_turned(batch, RED, [Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.1, 0.075), Vector2(0.09, 0.075)], Transform3D(Basis.IDENTITY, hand + Vector3(-0.03, 0.03, 0.03)))
			_ball(batch, Color(0.93, 0.76, 0.38), hand + Vector3(-0.03, 0.095, 0.03), Vector3(0.088, 0.03, 0.088))
			for s: float in [-1.0, 1.0]:
				_rod(batch, Color(0.42, 0.24, 0.12), 0.007, hand + Vector3(-0.03 + s * 0.012, 0.1, 0.03), hand + Vector3(0.05 + s * 0.02, 0.26, 0.05))
		"coin":
			batch.cylinder(_paint(GOLD), 0.068, 0.022, Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - 0.1), hand + Vector3(0.0, 0.09, 0.0)), true, false, 24)
			batch.cylinder(_paint(GOLD.darkened(0.3)), 0.028, 0.026, Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - 0.1), hand + Vector3(0.0, 0.09, 0.0)), true, false, 4)
		"pillow":
			_ball(batch, WHITE, hand + Vector3(-0.06, -0.01, 0.02), Vector3(0.15, 0.1, 0.055), Basis(Vector3.BACK, 0.25))
			for s: float in [-1.0, 1.0]:
				_ball(batch, Color(0.55, 0.62, 0.9), hand + Vector3(-0.06 + s * 0.13, -0.01 + s * 0.034, 0.02), Vector3(0.022, 0.085, 0.045), Basis(Vector3.BACK, 0.25))
		"bulb":
			_ball(batch, Color(1.0, 0.9, 0.42), hand + Vector3(0.0, 0.135, 0.0), Vector3.ONE * 0.065)
			_turned(batch, STEEL, [Vector2(0.028, 0.0), Vector2(0.034, 0.02), Vector2(0.028, 0.035), Vector2(0.036, 0.055), Vector2(0.045, 0.075)], Transform3D(Basis.IDENTITY, hand + Vector3(0.0, 0.02, 0.0)))
		"steamer":
			var base := hand + Vector3(-0.045, 0.03, 0.03)
			_turned(batch, Color(0.72, 0.5, 0.25), [Vector2(0.0, 0.0), Vector2(0.115, 0.0), Vector2(0.115, 0.06), Vector2(0.1, 0.06), Vector2(0.0, 0.05)], Transform3D(Basis.IDENTITY, base), 24)
			_turned(batch, Color(0.45, 0.28, 0.12), [Vector2(0.118, 0.022), Vector2(0.121, 0.03), Vector2(0.118, 0.038)], Transform3D(Basis.IDENTITY, base), 24)
			_turned(batch, WHITE, [Vector2(0.075, 0.05), Vector2(0.082, 0.08), Vector2(0.055, 0.115), Vector2(0.0, 0.135)], Transform3D(Basis.IDENTITY, base))
		"bottle":
			_turned(batch, Color(0.3, 0.55, 0.6), [Vector2(0.0, 0.0), Vector2(0.045, 0.0), Vector2(0.048, 0.12), Vector2(0.018, 0.16), Vector2(0.018, 0.2)], Transform3D(Basis.IDENTITY, hand + Vector3(0.0, 0.01, 0.02)))
			_turned(batch, WHITE, [Vector2(0.05, 0.03), Vector2(0.05, 0.085)], Transform3D(Basis.IDENTITY, hand + Vector3(0.0, 0.01, 0.02)))
			batch.cylinder(_paint(RED), 0.022, 0.025, Transform3D(Basis.IDENTITY, hand + Vector3(0.0, 0.22, 0.02)))
		"sack":
			_ball(batch, Color(0.6, 0.45, 0.27), hand + Vector3(0.03, -0.03, 0.0), Vector3(0.09, 0.1, 0.08))
			_turned(batch, Color(0.6, 0.45, 0.27), [Vector2(0.03, 0.0), Vector2(0.055, 0.045)], Transform3D(Basis.IDENTITY, hand + Vector3(0.03, 0.055, 0.0)))
			batch.cylinder(_paint(RED), 0.036, 0.018, Transform3D(Basis.IDENTITY, hand + Vector3(0.03, 0.06, 0.0)))
		"spanner":
			_rod(batch, STEEL, 0.018, hand + Vector3(0.0, -0.06, 0.0), hand + Vector3(0.0, 0.17, 0.0))
			for s: float in [-1.0, 1.0]:
				_box(batch, STEEL, Vector3(0.03, 0.085, 0.036), Transform3D(Basis(Vector3.BACK, -s * 0.25), hand + Vector3(s * 0.036, 0.21, 0.0)), 0.008)
			_box(batch, STEEL, Vector3(0.09, 0.035, 0.036), Transform3D(Basis.IDENTITY, hand + Vector3(0.0, 0.17, 0.0)), 0.008)
		"rune":
			var plate := Transform3D(Basis(Vector3.UP, -0.1), hand + Vector3(-0.02, 0.1, 0.02))
			_box(batch, Color(0.1, 0.3, 0.2), Vector3(0.15, 0.17, 0.025), plate, 0.012)
			_box(batch, WHITE, Vector3(0.018, 0.12, 0.012), plate * _at(-0.03, 0.0, 0.014), 0.004)
			_box(batch, WHITE, Vector3(0.07, 0.018, 0.012), plate * Transform3D(Basis(Vector3.BACK, -0.6), Vector3(0.005, 0.04, 0.014)), 0.004)
			_box(batch, WHITE, Vector3(0.07, 0.018, 0.012), plate * Transform3D(Basis(Vector3.BACK, 0.6), Vector3(0.005, 0.005, 0.014)), 0.004)
			_box(batch, WHITE, Vector3(0.08, 0.018, 0.012), plate * Transform3D(Basis(Vector3.BACK, -0.85), Vector3(0.01, -0.03, 0.014)), 0.004)
		"tree":
			_turned(batch, STEEL, [Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.05, 0.03), Vector2(0.0, 0.03)], Transform3D(Basis.IDENTITY, hand + Vector3(0.0, 0.03, 0.0)))
			_rod(batch, Color(0.3, 0.85, 0.58), 0.014, hand + Vector3(0.0, 0.05, 0.0), hand + Vector3(0.0, 0.16, 0.0))
			for puff: Vector4 in [Vector4(0.0, 0.22, 0.0, 0.07), Vector4(-0.05, 0.18, 0.01, 0.05), Vector4(0.055, 0.185, 0.0, 0.052), Vector4(0.0, 0.18, 0.045, 0.045)]:
				_ball(batch, Color(0.35, 0.95, 0.62), hand + Vector3(puff.x, puff.y, puff.z), Vector3.ONE * puff.w, Basis.IDENTITY, 0.0, 180.0, 12)
		"beer":
			_turned(batch, Color(0.85, 0.5, 0.08), [Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.056, 0.12)], Transform3D(Basis.IDENTITY, hand + Vector3(0.0, 0.03, 0.02)))
			_ball(batch, WHITE, hand + Vector3(0.0, 0.155, 0.02), Vector3(0.062, 0.035, 0.062))
		"pole":
			_rod(batch, STEEL, 0.02, Vector3(hand.x, 0.05, hand.z), Vector3(hand.x, 0.93, hand.z))
			_box(batch, Color(0.35, 0.3, 0.28), Vector3(0.075, 0.06, 0.075), Transform3D(Basis.IDENTITY, Vector3(hand.x, 0.88, hand.z)), 0.01)
			batch.cylinder(_paint(RED), 0.027, 0.13, Transform3D(Basis.IDENTITY, hand))


# --- From the drain ------------------------------------------------------------------

static func _rat(batch: MeshBatch, crowned: bool) -> void:
	var fur := Color(0.46, 0.38, 0.5) if crowned else Color(0.24, 0.32, 0.45)
	var pink := Color(0.85, 0.48, 0.5)
	_stand(batch, Color(0.5, 0.36, 0.1) if crowned else Color(0.14, 0.13, 0.15))
	# Sat up, begging.
	_ball(batch, fur, Vector3(0.0, 0.26, -0.03), Vector3(0.2, 0.23, 0.19))
	_ball(batch, fur.lightened(0.28), Vector3(0.0, 0.25, 0.035), Vector3(0.14, 0.18, 0.14))
	var head := Vector3(0.0, 0.58, 0.04)
	_ball(batch, fur, head, Vector3(0.19, 0.17, 0.18))
	_ball(batch, fur.lightened(0.12), head + Vector3(0.0, -0.045, 0.14), Vector3(0.095, 0.075, 0.12))
	_ball(batch, pink, head + Vector3(0.0, -0.02, 0.26), Vector3.ONE * 0.028)
	_box(batch, Color(0.96, 0.9, 0.7), Vector3(0.05, 0.06, 0.018), Transform3D(Basis(Vector3.RIGHT, 0.1), head + Vector3(0.0, -0.125, 0.21)), 0.005)
	for s: float in [-1.0, 1.0]:
		_ball(batch, fur, head + Vector3(s * 0.15, 0.15, -0.03), Vector3(0.095, 0.1, 0.03), Basis(Vector3.UP, s * 0.3))
		_ball(batch, pink, head + Vector3(s * 0.152, 0.148, -0.012), Vector3(0.068, 0.072, 0.024), Basis(Vector3.UP, s * 0.3))
		_ball(batch, Color(1.0, 0.78, 0.1), head + Vector3(s * 0.085, 0.03, 0.145), Vector3(0.036, 0.04, 0.03))
		_ball(batch, INK, head + Vector3(s * 0.088, 0.03, 0.168), Vector3(0.012, 0.028, 0.014))
		_limb(batch, fur, 0.035, [Vector3(s * 0.15, 0.36, 0.06), Vector3(s * 0.09, 0.32, 0.17)])
		_ball(batch, pink, Vector3(s * 0.075, 0.325, 0.2), Vector3(0.03, 0.026, 0.03))
		_ball(batch, pink, Vector3(s * 0.11, 0.07, 0.11), Vector3(0.05, 0.028, 0.095), Basis(Vector3.UP, s * 0.25))
		for k in 2:
			_rod(batch, INK, 0.003, head + Vector3(s * 0.05, -0.05 - k * 0.02, 0.22), head + Vector3(s * 0.2, -0.03 - k * 0.055, 0.2))
	for k in 6:
		# Bristles down its back.
		var y := 0.26 + k * 0.075
		_turned(batch, fur.darkened(0.4), [Vector2(0.02, 0.0), Vector2(0.002, 0.09)], Transform3D(Basis(Vector3.RIGHT, -1.0), Vector3(0.0, y, -0.2 + (0.05 if k > 3 else 0.0))), 6)
	var tail: Array[Vector3] = [Vector3(0.0, 0.09, -0.18), Vector3(0.14, 0.07, -0.2), Vector3(0.23, 0.07, -0.08), Vector3(0.24, 0.09, 0.06), Vector3(0.21, 0.14, 0.12)]
	_limb(batch, pink, 0.022, tail)
	if crowned:
		var brow := head + Vector3(0.0, 0.14, 0.0)
		_turned(batch, GOLD, [Vector2(0.1, 0.0), Vector2(0.108, 0.02), Vector2(0.112, 0.07), Vector2(0.098, 0.07), Vector2(0.095, 0.0)], Transform3D(Basis.IDENTITY, brow), 20)
		for k in 6:
			var way := Vector3(sin(TAU * k / 6.0), 0.0, cos(TAU * k / 6.0)) * 0.105
			_turned(batch, GOLD, [Vector2(0.036, 0.0), Vector2(0.004, 0.085)], Transform3D(Basis.IDENTITY, brow + way + Vector3(0.0, 0.06, 0.0)), 8)
			_ball(batch, RED, brow + way + Vector3(0.0, 0.15, 0.0), Vector3.ONE * 0.016, Basis.IDENTITY, 0.0, 180.0, 8)


static func _roach(batch: MeshBatch) -> void:
	var shell := Color(0.4, 0.15, 0.05)
	_stand(batch)
	# Up on its hind legs, wings shut like a tailcoat.
	var lean := Basis(Vector3.RIGHT, -0.18)
	_ball(batch, shell.lightened(0.2), Vector3(0.0, 0.42, 0.01), Vector3(0.17, 0.3, 0.12), lean)
	for k in 4:
		_box(batch, shell, Vector3(0.24 - absf(k - 1.4) * 0.03, 0.014, 0.02), Transform3D(lean, Vector3(0.0, 0.28 + k * 0.08, 0.13 - k * 0.012)), 0.005)
	for s: float in [-1.0, 1.0]:
		_ball(batch, shell, Vector3(s * 0.075, 0.4, -0.055), Vector3(0.115, 0.32, 0.11), lean * Basis(Vector3.BACK, s * 0.08))
	_ball(batch, shell.darkened(0.25), Vector3(0.0, 0.67, -0.02), Vector3(0.19, 0.09, 0.13), lean)
	var head := Vector3(0.0, 0.78, 0.03)
	_ball(batch, shell, head, Vector3(0.13, 0.11, 0.11))
	for s: float in [-1.0, 1.0]:
		_ball(batch, WHITE, head + Vector3(s * 0.06, 0.03, 0.085), Vector3.ONE * 0.044)
		_ball(batch, INK, head + Vector3(s * 0.055, 0.025, 0.122), Vector3.ONE * 0.019)
		_limb(batch, shell.darkened(0.3), 0.008, [head + Vector3(s * 0.05, 0.09, 0.03), head + Vector3(s * 0.16, 0.2, 0.06), head + Vector3(s * 0.27, 0.17, 0.12)] as Array[Vector3])
		for k in 3:
			var hip := Vector3(s * 0.13, 0.58 - k * 0.15, 0.06)
			var foot := Vector3(s * (0.24 - k * 0.03), 0.62 - k * 0.2, 0.17) if k < 2 else Vector3(s * 0.13, 0.06, 0.08)
			_limb(batch, shell.darkened(0.3), 0.017, [hip, hip.lerp(foot, 0.5) + Vector3(s * 0.07, -0.03, 0.0), foot] as Array[Vector3])


static func _mushroom(batch: MeshBatch) -> void:
	_stand(batch, Color(0.1, 0.16, 0.12))
	var glow := Color(0.35, 0.95, 0.7)
	for cap: Array in [[Vector3(0.0, 0.0, 0.0), 1.0, 0.0], [Vector3(0.17, 0.0, 0.08), 0.46, -0.25], [Vector3(-0.16, 0.0, 0.1), 0.36, 0.3]]:
		var grow: float = cap[1]
		var frame := Transform3D(Basis(Vector3.BACK, cap[2]) * Basis.from_scale(Vector3.ONE * grow), (cap[0] as Vector3) + Vector3(0.0, 0.03, 0.0))
		_turned(batch, Color(0.85, 0.85, 0.72), [Vector2(0.12, 0.0), Vector2(0.09, 0.12), Vector2(0.075, 0.5)], frame)
		_turned(batch, Color(0.5, 0.75, 0.62), [Vector2(0.07, 0.48), Vector2(0.27, 0.47)], frame, 24)
		_turned(batch, Color(0.16, 0.42, 0.45), [Vector2(0.27, 0.46), Vector2(0.3, 0.5), Vector2(0.27, 0.63), Vector2(0.17, 0.76), Vector2(0.0, 0.81)], frame, 24)
		for k in 7:
			var a := TAU * k / 7.0 + 0.4
			var high := 0.68 if k % 2 == 0 else 0.59
			var out := 0.225 if k % 2 == 0 else 0.275
			_ball(batch, glow, frame * Vector3(sin(a) * out, high, cos(a) * out), Vector3(0.042, 0.042, 0.03) * grow, Basis(Vector3.UP, a), 0.0, 180.0, 10)
	# A face, naturally, looking put out.
	for s: float in [-1.0, 1.0]:
		_ball(batch, INK, Vector3(s * 0.035, 0.36, 0.085), Vector3(0.013, 0.022, 0.012))
	_box(batch, INK, Vector3(0.03, 0.008, 0.01), _at(0.0, 0.3, 0.09), 0.003)


static func _pigeon(batch: MeshBatch) -> void:
	var grey := Color(0.42, 0.46, 0.55)
	_stand(batch)
	_ball(batch, grey, Vector3(0.0, 0.34, -0.02), Vector3(0.21, 0.2, 0.26), Basis(Vector3.RIGHT, -0.35))
	_box(batch, grey.darkened(0.35), Vector3(0.17, 0.03, 0.24), Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0.0, 0.25, -0.29)), 0.01)
	_turned(batch, Color(0.14, 0.48, 0.42), [Vector2(0.17, 0.0), Vector2(0.13, 0.12), Vector2(0.115, 0.24)], Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0.0, 0.44, 0.08)))
	_turned(batch, Color(0.5, 0.24, 0.5), [Vector2(0.176, -0.02), Vector2(0.164, 0.05)], Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0.0, 0.44, 0.08)))
	var head := Vector3(0.0, 0.74, 0.12)
	_ball(batch, grey, head, Vector3(0.135, 0.13, 0.135))
	_turned(batch, Color(0.92, 0.62, 0.3), [Vector2(0.04, 0.0), Vector2(0.004, 0.12)], Transform3D(Basis(Vector3.RIGHT, PI / 2.0 + 0.2), head + Vector3(0.0, -0.02, 0.12)), 10)
	_ball(batch, WHITE, head + Vector3(0.0, 0.015, 0.14), Vector3(0.036, 0.022, 0.026))
	for s: float in [-1.0, 1.0]:
		_ball(batch, Color(1.0, 0.5, 0.12), head + Vector3(s * 0.105, 0.03, 0.06), Vector3(0.024, 0.044, 0.044))
		_ball(batch, INK, head + Vector3(s * 0.123, 0.03, 0.066), Vector3(0.012, 0.018, 0.018))
		_ball(batch, grey.lightened(0.15), Vector3(s * 0.17, 0.35, -0.05), Vector3(0.06, 0.14, 0.23), Basis(Vector3.RIGHT, -0.35))
		for k in 2:
			_box(batch, INK, Vector3(0.02, 0.12, 0.028), Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(s * 0.222, 0.33 - k * 0.02, -0.08 - k * 0.07)), 0.006)
		_rod(batch, Color(0.8, 0.3, 0.24), 0.016, Vector3(s * 0.07, 0.04, 0.03), Vector3(s * 0.07, 0.2, 0.0))
		for k in 3:
			_rod(batch, Color(0.8, 0.3, 0.24), 0.011, Vector3(s * 0.07, 0.055, 0.03), Vector3(s * 0.07 + (k - 1) * 0.045, 0.052, 0.12))


static func _eel(batch: MeshBatch) -> void:
	var skin := Color(0.12, 0.16, 0.2)
	# In his tub, looking over the side.
	_turned(batch, Color(0.5, 0.32, 0.16), [Vector2(0.0, 0.0), Vector2(0.25, 0.0), Vector2(0.3, 0.3), Vector2(0.27, 0.3), Vector2(0.25, 0.24)], Transform3D.IDENTITY, 24)
	for y: float in [0.06, 0.22]:
		_turned(batch, STEEL, [Vector2(0.255 + y * 0.165, y), Vector2(0.262 + y * 0.165, y + 0.02), Vector2(0.256 + y * 0.165, y + 0.04)], Transform3D.IDENTITY, 24)
	_turned(batch, Color(0.28, 0.52, 0.5), [Vector2(0.265, 0.25), Vector2(0.0, 0.255)], Transform3D.IDENTITY, 24)
	var spine: Array[Vector3] = [Vector3(0.1, 0.22, -0.05), Vector3(0.12, 0.4, -0.05), Vector3(0.06, 0.55, -0.03), Vector3(-0.02, 0.68, 0.0), Vector3(-0.03, 0.78, 0.06)]
	_limb(batch, skin, 0.082, spine)
	var belly: Array[Vector3] = []
	for p in spine:
		belly.append(p + Vector3(-0.012, -0.006, 0.026))
	_limb(batch, Color(0.8, 0.78, 0.6), 0.066, belly)
	_ball(batch, skin, Vector3(-0.03, 0.82, 0.12), Vector3(0.115, 0.09, 0.15))
	_ball(batch, Color(0.8, 0.78, 0.6), Vector3(-0.03, 0.79, 0.13), Vector3(0.1, 0.07, 0.135))
	for s: float in [-1.0, 1.0]:
		_ball(batch, WHITE, Vector3(-0.03 + s * 0.07, 0.885, 0.16), Vector3.ONE * 0.038)
		_ball(batch, INK, Vector3(-0.03 + s * 0.072, 0.888, 0.19), Vector3.ONE * 0.018)
		_ball(batch, skin.lightened(0.15), Vector3(-0.03 + s * 0.12, 0.74, 0.02), Vector3(0.06, 0.04, 0.02), Basis(Vector3.BACK, s * 0.4))
	# And the rest of him, coming up the other side.
	_limb(batch, skin, 0.045, [Vector3(-0.15, 0.23, 0.05), Vector3(-0.18, 0.34, 0.08), Vector3(-0.21, 0.42, 0.1)] as Array[Vector3])


# --- Flat things ------------------------------------------------------------------------

## Pinned to a square of card, on a stand. Returns its picture for _painted().
static func _badge(batch: MeshBatch, cell: int) -> Array:
	var lean := Transform3D(Basis(Vector3.RIGHT, -0.14), Vector3(0.0, 0.5, 0.0))
	_box(batch, Color(0.14, 0.13, 0.15), Vector3(0.5, 0.05, 0.24), _at(0.0, 0.025, 0.0), 0.012)
	_box(batch, Color(0.78, 0.7, 0.54), Vector3(0.84, 0.9, 0.02), lean, 0.008)
	_box(batch, RED, Vector3(0.84, 0.07, 0.024), lean * _at(0.0, 0.4, 0.0), 0.008)
	batch.cylinder(_paint(Color(0.5, 0.46, 0.4)), 0.352, 0.04, lean * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, -0.04, 0.03)), true, false, 36)
	var uv := Rect2((cell % 3) / 3.0, (cell / 3) / 2.0, 1.0 / 3.0, 0.5)
	return [printed(BADGES), Vector2(0.74, 0.74), lean * _at(0.0, -0.04, 0.053), uv]


static func _card(batch: MeshBatch, cell: int) -> Array:
	var lean := Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0.0, 0.52, 0.0))
	_box(batch, Color(0.3, 0.17, 0.1), Vector3(0.52, 0.06, 0.2), _at(0.0, 0.03, 0.0), 0.012)
	_box(batch, Color(0.9, 0.85, 0.72), Vector3(0.6, 0.9, 0.014), lean, 0.004)
	var uv := Rect2((cell % 3) / 3.0, (cell / 3) / 2.0, 1.0 / 3.0, 0.5)
	return [printed(CARDS), Vector2(0.6, 0.9), lean * _at(0.0, 0.0, 0.0085), uv]


# --- Charms -------------------------------------------------------------------------------

## The loop of cord each hangs by, and its bell.
static func _cord(batch: MeshBatch, top: Vector3, color := RED) -> void:
	var loop: Array[Vector3] = [top, top + Vector3(-0.05, 0.09, 0.0), top + Vector3(0.0, 0.16, 0.0), top + Vector3(0.05, 0.09, 0.0), top]
	_limb(batch, color, 0.012, loop)
	_ball(batch, GOLD, top + Vector3(0.0, 0.01, 0.0), Vector3.ONE * 0.034)


static func _daruma(batch: MeshBatch) -> void:
	var red := Color(0.8, 0.06, 0.05)
	_turned(batch, red, [Vector2(0.0, 0.0), Vector2(0.2, 0.0), Vector2(0.32, 0.12), Vector2(0.35, 0.3), Vector2(0.31, 0.52), Vector2(0.23, 0.7), Vector2(0.1, 0.8), Vector2(0.0, 0.82)], Transform3D.IDENTITY, 28)
	_ball(batch, WHITE, Vector3(0.0, 0.49, 0.125), Vector3(0.225, 0.17, 0.185))
	for s: float in [-1.0, 1.0]:
		_ball(batch, Color.WHITE, Vector3(s * 0.088, 0.5, 0.285), Vector3(0.058, 0.058, 0.03))
		_ball(batch, INK, Vector3(s * 0.112, 0.585, 0.255), Vector3(0.09, 0.026, 0.03), Basis(Vector3.BACK, s * 0.35))
		_limb(batch, INK, 0.013, [Vector3(s * 0.03, 0.42, 0.302), Vector3(s * 0.12, 0.4, 0.27), Vector3(s * 0.17, 0.44, 0.24)] as Array[Vector3])
		_limb(batch, GOLD, 0.013, [Vector3(s * 0.08, 0.27, 0.335), Vector3(s * 0.2, 0.25, 0.28), Vector3(s * 0.28, 0.32, 0.19)] as Array[Vector3])
		_limb(batch, GOLD, 0.013, [Vector3(s * 0.08, 0.19, 0.33), Vector3(s * 0.2, 0.15, 0.27), Vector3(s * 0.28, 0.2, 0.2)] as Array[Vector3])
	# One eye done.
	_ball(batch, INK, Vector3(-0.086, 0.5, 0.31), Vector3(0.03, 0.03, 0.014))
	_ball(batch, Color(0.9, 0.55, 0.45), Vector3(0.0, 0.46, 0.31), Vector3(0.022, 0.028, 0.02))
	_cord(batch, Vector3(0.0, 0.82, 0.0), GOLD)


static func _rain_doll(batch: MeshBatch) -> void:
	var cloth := WHITE
	var skirt: Array[Vector2] = [Vector2(0.33, 0.06), Vector2(0.22, 0.2), Vector2(0.12, 0.34), Vector2(0.07, 0.42)]
	_turned(batch, cloth, skirt, Transform3D.IDENTITY, 9)
	_turned(batch, cloth.darkened(0.25), [Vector2(0.0, 0.3), Vector2(0.32, 0.065)], Transform3D.IDENTITY, 9)
	_ball(batch, cloth, Vector3(0.0, 0.6, 0.0), Vector3(0.21, 0.2, 0.2))
	_turned(batch, RED, [Vector2(0.075, 0.4), Vector2(0.09, 0.42), Vector2(0.075, 0.44)], Transform3D.IDENTITY)
	for s: float in [-1.0, 1.0]:
		_ball(batch, RED, Vector3(s * 0.055, 0.42, 0.09), Vector3(0.05, 0.026, 0.02), Basis(Vector3.BACK, s * 0.4))
		_ball(batch, INK, Vector3(s * 0.075, 0.615, 0.18), Vector3(0.018, 0.028, 0.016))
		_ball(batch, Color(0.95, 0.5, 0.48), Vector3(s * 0.125, 0.56, 0.148), Vector3(0.028, 0.017, 0.012), Basis(Vector3.UP, s * 0.6))
	_limb(batch, INK, 0.008, [Vector3(-0.045, 0.548, 0.19), Vector3(0.0, 0.53, 0.194), Vector3(0.045, 0.548, 0.19)] as Array[Vector3])
	_cord(batch, Vector3(0.0, 0.8, 0.0), Color(0.3, 0.45, 0.8))


static func _bun(batch: MeshBatch) -> void:
	var dough := Color(0.95, 0.9, 0.78)
	_turned(batch, Color(0.72, 0.5, 0.25), [Vector2(0.0, 0.0), Vector2(0.34, 0.0), Vector2(0.35, 0.16), Vector2(0.31, 0.16), Vector2(0.0, 0.12)], Transform3D.IDENTITY, 28)
	for y: float in [0.05, 0.11]:
		_turned(batch, Color(0.45, 0.28, 0.12), [Vector2(0.348, y - 0.01), Vector2(0.357, y), Vector2(0.35, y + 0.01)], Transform3D.IDENTITY, 28)
	_turned(batch, dough, [Vector2(0.24, 0.13), Vector2(0.29, 0.24), Vector2(0.27, 0.4), Vector2(0.17, 0.55), Vector2(0.06, 0.62), Vector2(0.0, 0.62)], Transform3D.IDENTITY, 28)
	for k in 10:
		# Pleats, twisting up to the knot.
		var a := TAU * k / 10.0
		var pleat: Array[Vector3] = []
		for step: Vector3 in [Vector3(0.25, 0.44, 0.0), Vector3(0.165, 0.565, 0.25), Vector3(0.05, 0.64, 0.55)]:
			pleat.append(Vector3(sin(a + step.z) * step.x, step.y, cos(a + step.z) * step.x))
		_limb(batch, dough.lightened(0.3), 0.02, pleat)
	_ball(batch, dough, Vector3(0.0, 0.66, 0.0), Vector3(0.055, 0.045, 0.055))
	for s: float in [-1.0, 1.0]:
		_ball(batch, INK, Vector3(s * 0.085, 0.33, 0.272), Vector3(0.02, 0.03, 0.016))
		_ball(batch, Color(0.95, 0.5, 0.45), Vector3(s * 0.15, 0.27, 0.242), Vector3(0.034, 0.02, 0.012), Basis(Vector3.UP, s * 0.55))
	_limb(batch, INK, 0.009, [Vector3(-0.035, 0.282, 0.288), Vector3(0.0, 0.265, 0.292), Vector3(0.035, 0.282, 0.288)] as Array[Vector3])
	_cord(batch, Vector3(0.0, 0.71, 0.0))


static func _lantern(batch: MeshBatch) -> void:
	var paper: Array = []
	for i in 17:
		var t := i / 16.0
		paper.append(Vector2((0.19 + 0.1 * sin(PI * t)) * (1.0 if i % 2 == 1 else 0.95), 0.12 + 0.56 * t))
	_turned(batch, Color(0.9, 0.12, 0.06), paper, Transform3D.IDENTITY, 24)
	for y: float in [0.06, 0.68]:
		_turned(batch, INK, [Vector2(0.0, y), Vector2(0.19, y), Vector2(0.2, y + 0.035), Vector2(0.19, y + 0.07), Vector2(0.0, y + 0.07)], Transform3D.IDENTITY, 24)
	# 小, small, which it is.
	for stroke: Array in [[Vector3(0.0, 0.41, 0.292), Vector2(0.034, 0.26), 0.0], [Vector3(-0.085, 0.38, 0.276), Vector2(0.03, 0.13), -0.5], [Vector3(0.085, 0.38, 0.276), Vector2(0.03, 0.13), 0.5]]:
		_box(batch, INK, Vector3((stroke[1] as Vector2).x, (stroke[1] as Vector2).y, 0.02), Transform3D(Basis(Vector3.BACK, stroke[2]), stroke[0]), 0.005)
	for k in 5:
		_rod(batch, GOLD, 0.008, Vector3(-0.03 + k * 0.015, 0.06, 0.0), Vector3(-0.04 + k * 0.02, -0.0, 0.0))
	_cord(batch, Vector3(0.0, 0.77, 0.0), GOLD)


static func _omamori(batch: MeshBatch) -> void:
	var silk := Color(0.36, 0.14, 0.48)
	batch.prism(_paint(silk), PackedVector2Array([Vector2(-0.24, 0.0), Vector2(0.24, 0.0), Vector2(0.24, 0.56), Vector2(0.13, 0.72), Vector2(-0.13, 0.72), Vector2(-0.24, 0.56)]), 0.1, Transform3D.IDENTITY, false)
	for k in 4:
		# Gold thread, in waves.
		var y := 0.06 + k * 0.05
		_limb(batch, GOLD, 0.007, [Vector3(-0.23, y, 0.052), Vector3(-0.115, y + 0.022, 0.052), Vector3(0.0, y, 0.052), Vector3(0.115, y + 0.022, 0.052), Vector3(0.23, y, 0.052)] as Array[Vector3])
	_box(batch, WHITE, Vector3(0.17, 0.34, 0.02), _at(0.0, 0.42, 0.055), 0.004)
	# 守, more or less.
	var ink := Color(0.5, 0.05, 0.05)
	for stroke: Array in [[Vector3(0.0, 0.535, 0.067), Vector2(0.014, 0.035), 0.0], [Vector3(0.0, 0.512, 0.067), Vector2(0.12, 0.014), 0.0], [Vector3(-0.055, 0.492, 0.067), Vector2(0.014, 0.03), 0.0], [Vector3(0.055, 0.492, 0.067), Vector2(0.014, 0.03), 0.0], [Vector3(0.0, 0.43, 0.067), Vector2(0.13, 0.014), 0.0], [Vector3(0.025, 0.4, 0.067), Vector2(0.014, 0.14), 0.0], [Vector3(-0.03, 0.385, 0.067), Vector2(0.014, 0.04), -0.6]]:
		_box(batch, ink, Vector3((stroke[1] as Vector2).x, (stroke[1] as Vector2).y, 0.008), Transform3D(Basis(Vector3.BACK, stroke[2]), stroke[0]), 0.002)
	for s: float in [-1.0, 1.0]:
		_ball(batch, WHITE, Vector3(s * 0.06, 0.665, 0.065), Vector3(0.06, 0.03, 0.022), Basis(Vector3.BACK, s * 0.35))
		_rod(batch, WHITE, 0.011, Vector3(s * 0.02, 0.66, 0.066), Vector3(s * 0.06, 0.59, 0.07))
	_ball(batch, WHITE, Vector3(0.0, 0.665, 0.07), Vector3.ONE * 0.028)
	_cord(batch, Vector3(0.0, 0.74, 0.0), WHITE)


static func _cat(batch: MeshBatch) -> void:
	_box(batch, RED, Vector3(0.56, 0.07, 0.42), _at(0.0, 0.035, 0.0), 0.02)
	_ball(batch, WHITE, Vector3(0.0, 0.29, -0.02), Vector3(0.23, 0.25, 0.19))
	for s: float in [-1.0, 1.0]:
		_ball(batch, WHITE, Vector3(s * 0.12, 0.11, 0.14), Vector3(0.075, 0.05, 0.1))
	var head := Vector3(0.0, 0.62, 0.02)
	_ball(batch, WHITE, head, Vector3(0.235, 0.195, 0.19), Basis.IDENTITY, 0.0, 180.0, 24)
	for s: float in [-1.0, 1.0]:
		_turned(batch, WHITE, [Vector2(0.085, 0.0), Vector2(0.05, 0.08), Vector2(0.004, 0.15)], Transform3D(Basis(Vector3.BACK, -s * 0.35) * Basis.from_scale(Vector3(1.0, 1.0, 0.5)), head + Vector3(s * 0.135, 0.12, 0.0)), 12)
		_turned(batch, Color(0.95, 0.5, 0.5), [Vector2(0.05, 0.0), Vector2(0.004, 0.09)], Transform3D(Basis(Vector3.BACK, -s * 0.35) * Basis.from_scale(Vector3(1.0, 1.0, 0.5)), head + Vector3(s * 0.138, 0.135, 0.03)), 10)
		# Smiling eyes, and whiskers.
		_limb(batch, INK, 0.011, [head + Vector3(s * 0.13, 0.01, 0.155), head + Vector3(s * 0.095, 0.04, 0.176), head + Vector3(s * 0.055, 0.01, 0.186)] as Array[Vector3])
		for k in 2:
			_rod(batch, INK, 0.004, head + Vector3(s * 0.11, -0.045 - k * 0.03, 0.163), head + Vector3(s * 0.22, -0.03 - k * 0.045, 0.13))
	_ball(batch, Color(0.95, 0.42, 0.42), head + Vector3(0.0, -0.025, 0.188), Vector3(0.02, 0.014, 0.012))
	_ball(batch, Color(0.85, 0.45, 0.12), head + Vector3(0.12, 0.13, 0.07), Vector3(0.08, 0.05, 0.08))
	_turned(batch, RED, [Vector2(0.165, 0.45), Vector2(0.178, 0.47), Vector2(0.165, 0.49)], Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.0)), 24)
	_ball(batch, GOLD, Vector3(0.0, 0.44, 0.18), Vector3.ONE * 0.036)
	# One paw up, the other round a gold coin.
	_limb(batch, WHITE, 0.06, [Vector3(-0.2, 0.4, 0.04), Vector3(-0.29, 0.54, 0.07), Vector3(-0.28, 0.72, 0.1)] as Array[Vector3])
	_ball(batch, WHITE, Vector3(-0.275, 0.76, 0.115), Vector3(0.07, 0.062, 0.06))
	_ball(batch, GOLD, Vector3(0.08, 0.28, 0.19), Vector3(0.085, 0.125, 0.03))
	for k in 3:
		_box(batch, INK, Vector3(0.05, 0.01, 0.01), _at(0.08, 0.33 - k * 0.05, 0.222), 0.002)
	_limb(batch, WHITE, 0.052, [Vector3(0.2, 0.4, 0.04), Vector3(0.21, 0.29, 0.14), Vector3(0.15, 0.24, 0.2)] as Array[Vector3])
