class_name MoramiKit
extends RefCounted
## The Morami Corporation's house style, for anything they build: white
## porcelain panels, black lacquer, hairlines of gold and a jade glow, all
## of it clean, which nothing else in the block is. Also their crest, their
## lettering, and the pills and ampoules that stock their shelves.

const JADE := Color(0.22, 1.0, 0.76)
const GOLD := Color(0.86, 0.66, 0.34)
const WARN := Color(1.0, 0.2, 0.12)
const DAYLIGHT := Color(0.9, 0.97, 1.0)

static var _materials: Dictionary[String, Material] = {}


# --- Materials -------------------------------------------------------------

## Glazed white wall panel.
static func porcelain() -> StandardMaterial3D:
	return MegablockKit.flat(Color(0.78, 0.86, 0.9), 0.3)


## The same, in shadow gaps and on secondary panels.
static func ash() -> StandardMaterial3D:
	return MegablockKit.flat(Color(0.5, 0.54, 0.55), 0.35)


static func lacquer() -> StandardMaterial3D:
	if not _materials.has("lacquer"):
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.012, 0.018, 0.024)
		material.roughness = 0.25
		# Less sheen than most, or the amber haze outside turns it brown.
		material.metallic_specular = 0.2
		_materials["lacquer"] = material
	return _materials["lacquer"] as StandardMaterial3D


static func gold() -> StandardMaterial3D:
	return MegablockKit.flat(GOLD, 0.28, 0.9)


static func chrome() -> StandardMaterial3D:
	return MegablockKit.flat(Color(0.74, 0.77, 0.79), 0.2, 0.9)


static func cushion() -> StandardMaterial3D:
	return MegablockKit.flat(Color(0.07, 0.1, 0.11), 0.6)


static func jade(strength := 2.4) -> StandardMaterial3D:
	return MegablockKit.glow(JADE, strength)


static func light_panel(strength := 2.2) -> StandardMaterial3D:
	return MegablockKit.glow(DAYLIGHT, strength)


## Spotless armoured glass; `tint` alpha is how much it shows.
static func glass(tint := Color(0.62, 0.9, 0.86, 0.13)) -> StandardMaterial3D:
	var key := "glass" + tint.to_html()
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = tint
		material.roughness = 0.04
		material.metallic = 0.4
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materials[key] = material
	return _materials[key] as StandardMaterial3D


# --- Lettering and the crest --------------------------------------------------

## Raised letters `height` metres tall (cap height, near enough), centred on
## `pos` and facing +Z before `rot_y_deg`. Cut from the font's own outlines
## rather than with TextMesh, which can't fill Orbitron's A (its crossbar is
## a second shape laid over the first).
static func lettering(parent: Node3D, text: String, pos: Vector3, height: float, material: Material, rot_y_deg := 0.0, weight := 500, spacing := 6, depth := 0.05) -> MeshInstance3D:
	const SIZE := 48
	var scale := height / 34.0
	var ts := TextServerManager.get_primary_interface()
	var line := TextLine.new()
	line.add_string(text, MenuStyle.font(weight, spacing), SIZE)
	var batch := MeshBatch.new()
	var x := -line.get_size().x / 2.0
	for glyph: Dictionary in ts.shaped_text_get_glyphs(line.get_rid()):
		# Line-break hints (after a hyphen) come through as an empty box.
		var hint := (glyph["flags"] as int) & TextServer.GRAPHEME_IS_VIRTUAL != 0
		if (glyph["font_rid"] as RID).is_valid() and not hint:
			var origin := Vector2(x, -SIZE * 0.36) + (glyph["offset"] as Vector2)
			for piece in _glyph_pieces(ts, glyph):
				# Placed and scaled by the transform: the triangulator drops
				# corners if the outline itself is moved or shrunk to metres.
				batch.prism(material, piece, depth / scale, Transform3D(Basis.from_scale(Vector3.ONE * scale), Vector3(origin.x, origin.y, 0.0) * scale), false)
		x += glyph["advance"] as float
	var node := batch.build(parent, "Lettering", false)
	node.position = pos
	node.rotation_degrees.y = rot_y_deg
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## A glyph as simple polygons without holes, in font pixels with Y up
## (contours come with it down).
static func _glyph_pieces(ts: TextServer, glyph: Dictionary) -> Array[PackedVector2Array]:
	var data := ts.font_get_glyph_contours(glyph["font_rid"] as RID, glyph["font_size"] as int, glyph["index"] as int)
	var solids: Array[PackedVector2Array] = []
	var holes: Array[PackedVector2Array] = []
	if data.is_empty():
		return solids
	var points: PackedVector3Array = data["points"]
	var start := 0
	for end: int in data["contours"]:
		var loop := _flatten(points.slice(start, end + 1))
		start = end + 1
		if Geometry2D.is_polygon_clockwise(loop) != (data["orientation"] as bool):
			holes.append(loop)
		else:
			solids.append(loop)
	# Overlapping strokes become one shape.
	var merged: Array[PackedVector2Array] = []
	for solid in solids:
		var shape := solid
		var k := 0
		while k < merged.size():
			var union := Geometry2D.merge_polygons(merged[k], shape)
			var outers := union.filter(func(p: PackedVector2Array) -> bool: return not Geometry2D.is_polygon_clockwise(p))
			if outers.size() == 1:
				shape = outers[0]
				holes.append_array(union.filter(func(p: PackedVector2Array) -> bool: return Geometry2D.is_polygon_clockwise(p)))
				merged.remove_at(k)
				k = 0
			else:
				k += 1
		merged.append(shape)
	# Cut through the middle of each hole, so nothing is left with one.
	for hole in holes:
		var middle := _bounds(hole).get_center().x
		var next: Array[PackedVector2Array] = []
		for shape in merged:
			if Geometry2D.intersect_polygons(shape, hole).is_empty():
				next.append(shape)
				continue
			for side: float in [-1.0, 1.0]:
				var far := middle + side * 1000.0
				var half := PackedVector2Array([Vector2(middle, -1000.0), Vector2(far, -1000.0), Vector2(far, 1000.0), Vector2(middle, 1000.0)])
				for part in Geometry2D.intersect_polygons(shape, half):
					for left in Geometry2D.clip_polygons(part, hole):
						# Not the hairlines rounding leaves along the cut.
						var box := _bounds(left)
						if minf(box.size.x, box.size.y) > 0.5:
							next.append(left)
		merged = next
	return merged


static func _bounds(loop: PackedVector2Array) -> Rect2:
	var rect := Rect2(loop[0], Vector2.ZERO)
	for p in loop:
		rect = rect.expand(p)
	return rect


## A TrueType outline (Z holds the point type: 1 on the curve, 0 a control
## point) as straight segments.
static func _flatten(points: PackedVector3Array) -> PackedVector2Array:
	var full: Array[Vector3] = []
	for i in points.size():
		var p := points[i] * Vector3(1.0, -1.0, 1.0)
		var q := points[(i + 1) % points.size()] * Vector3(1.0, -1.0, 1.0)
		full.append(p)
		if p.z != 1.0 and q.z != 1.0:
			full.append(Vector3((p.x + q.x) / 2.0, (p.y + q.y) / 2.0, 1.0))
	var loop := PackedVector2Array()
	for i in full.size():
		var p := Vector2(full[i].x, full[i].y)
		if full[i].z == 1.0:
			loop.append(p)
			continue
		var before := full[posmod(i - 1, full.size())]
		var after := full[(i + 1) % full.size()]
		for t: float in [0.25, 0.5, 0.75]:
			var a := Vector2(before.x, before.y).lerp(p, t)
			loop.append(a.lerp(p.lerp(Vector2(after.x, after.y), t), t))
	return loop


## Small flat print.
static func label(parent: Node3D, text: String, pos: Vector3, rot_y_deg := 0.0, size := 0.06, color := Color(0.85, 0.95, 0.93), weight := 500) -> Label3D:
	var node := Label3D.new()
	node.text = text
	node.font = MenuStyle.font(weight, 2)
	node.font_size = 48
	node.pixel_size = size / 34.0
	node.modulate = color
	node.outline_size = 0
	node.double_sided = false
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.position = pos
	node.rotation_degrees.y = rot_y_deg
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


## Two kanji, one above the other, `height` metres tall in all: "yakkyoku"
## (pharmacy), "furo" (never ageing) or "choju" (long life). Drawn by
## tools/morami/kanji.py.
static func kanji(parent: Node3D, sign_name: String, pos: Vector3, height: float, color: Color, rot_y_deg := 0.0) -> Sprite3D:
	var node := Sprite3D.new()
	node.name = "Kanji"
	node.texture = load("res://assets/signs/morami_%s.png" % sign_name)
	node.pixel_size = height / node.texture.get_height()
	node.modulate = color
	node.double_sided = false
	node.position = pos
	node.rotation_degrees.y = rot_y_deg
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


## An upswept eave along X, `width` metres across and centred on `pos`: a
## lacquered beam whose ends lift like a shrine gate's, edged in gold.
static func eave(batch: MeshBatch, pos: Vector3, width: float, depth: float) -> void:
	const STEPS := 16
	var under := PackedVector2Array()
	var over := PackedVector2Array()
	for i in STEPS + 1:
		var t := lerpf(-1.0, 1.0, float(i) / STEPS)
		var lift := 0.42 * pow(absf(t), 4.0)
		under.append(Vector2(t * width / 2.0, lift))
		over.append(Vector2(t * (width / 2.0 + 0.12), lift + 0.2))
	for i in STEPS:
		# In short lengths, each one convex.
		batch.prism(lacquer(), PackedVector2Array([under[i], under[i + 1], over[i + 1], over[i]]), depth, Transform3D(Basis.IDENTITY, pos), false)
		batch.prism(gold(), PackedVector2Array([over[i], over[i + 1], over[i + 1] + Vector2(0.0, 0.045), over[i] + Vector2(0.0, 0.045)]), depth + 0.06, Transform3D(Basis.IDENTITY, pos), false)


## A shoji screen in XY of `xform`: paper lit from behind in a lacquer grid.
static func shoji(batch: MeshBatch, xform: Transform3D, size: Vector2, columns: int, rows: int) -> void:
	batch.box(MegablockKit.glow(Color(0.95, 0.93, 0.84), 0.8), Vector3(size.x, size.y, 0.012), xform, false)
	for i in columns + 1:
		var bar := 0.05 if i == 0 or i == columns else 0.018
		batch.box(lacquer(), Vector3(bar, size.y + 0.05, 0.035), xform.translated_local(Vector3((float(i) / columns - 0.5) * size.x, 0.0, 0.0)), false)
	for j in rows + 1:
		var bar := 0.05 if j == 0 or j == rows else 0.018
		batch.box(lacquer(), Vector3(size.x, bar, 0.035), xform.translated_local(Vector3(0.0, (float(j) / rows - 0.5) * size.y, 0.0)), false)


## A little pine, trained for longer than anybody down here has been alive.
static func bonsai(batch: MeshBatch, foot: Vector3) -> void:
	var bark := MegablockKit.flat(Color(0.16, 0.1, 0.07), 0.9)
	var needles := MegablockKit.flat(Color(0.07, 0.24, 0.12), 0.85)
	batch.bevel_box(lacquer(), Vector3(0.4, 0.09, 0.26), Transform3D(Basis.IDENTITY, foot + Vector3(0.0, 0.055, 0.0)), 0.015, false)
	batch.box(gold(), Vector3(0.41, 0.012, 0.27), Transform3D(Basis.IDENTITY, foot + Vector3(0.0, 0.092, 0.0)), false)
	batch.box(MegablockKit.flat(Color(0.1, 0.17, 0.07), 1.0), Vector3(0.36, 0.02, 0.22), Transform3D(Basis.IDENTITY, foot + Vector3(0.0, 0.1, 0.0)), false)
	var trunk: Array[Vector3] = [Vector3(0.06, 0.1, 0.0), Vector3(0.0, 0.2, 0.01), Vector3(0.05, 0.29, -0.01), Vector3(-0.03, 0.38, 0.0), Vector3(-0.01, 0.47, 0.0)]
	for i in trunk.size() - 1:
		batch.rod(bark, 0.026 - i * 0.005, foot + trunk[i], foot + trunk[i + 1])
	for pad: Array in [[1, Vector3(-0.17, 0.26, 0.02), 0.1], [2, Vector3(0.18, 0.34, 0.0), 0.095], [3, Vector3(-0.13, 0.42, -0.02), 0.08], [4, Vector3(0.0, 0.5, 0.0), 0.095]]:
		var tip: Vector3 = foot + pad[1]
		var radius: float = pad[2]
		batch.rod(bark, 0.009, foot + trunk[pad[0]], tip)
		# Clouds of needles, clipped flat underneath.
		for layer in 3:
			batch.cylinder(needles, radius * (1.0 - layer * 0.27), 0.022, Transform3D(Basis.IDENTITY, tip + Vector3(0.0, 0.01 + layer * 0.021, 0.0)), true, false, 9)


## The Morami crest: a camellia of five petals in a ring, a drop of
## something at its heart. Centred on `xform`, facing its +Z.
static func crest(batch: MeshBatch, xform: Transform3D, radius: float, petals: Material, ring: Material, drop: Material) -> void:
	const RING_STEPS := 40
	var tube := radius * 0.055
	for i in RING_STEPS:
		var a := TAU * (i + 0.5) / RING_STEPS
		var at := Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a), sin(a), 0.0) * radius)
		batch.box(ring, Vector3(tube, TAU * radius / RING_STEPS * 1.03, tube), xform * at, false)
	for i in 5:
		var turn := Transform3D(Basis(Vector3.BACK, TAU * i / 5.0), Vector3.ZERO)
		var outline := PackedVector2Array()
		# A broad petal with a notch in its tip.
		for p: Vector2 in [Vector2(0.0, 0.2), Vector2(0.17, 0.34), Vector2(0.29, 0.54), Vector2(0.28, 0.72), Vector2(0.15, 0.84), Vector2(0.0, 0.76), Vector2(-0.15, 0.84), Vector2(-0.28, 0.72), Vector2(-0.29, 0.54), Vector2(-0.17, 0.34)]:
			outline.append(p * radius)
		batch.prism(petals, outline, radius * 0.06, xform * turn, false)
	batch.cylinder(drop, radius * 0.13, radius * 0.1, xform * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), true, false, 20)


# --- Stock --------------------------------------------------------------------

## A shelf's worth of medicine: ampoules, bottles and cartons in neat rows
## between `from` and `to` (the shelf's front edge, left to right), standing on
## it. Tidy on purpose: the same thing repeated, squared up, gaps exact.
static func stock_row(batch: MeshBatch, from: Vector3, to: Vector3, rng: RandomNumberGenerator) -> void:
	var along := (to - from).normalized()
	var length := from.distance_to(to)
	var facing := Basis(along, Vector3.UP, along.cross(Vector3.UP))
	var x := 0.08
	while x < length - 0.2:
		var kind := rng.randi() % 4
		var count := rng.randi_range(3, 5)
		var step := 0.085 if kind != 2 else 0.13
		if x + count * step > length:
			break
		var tint: Material = [jade(0.9), MegablockKit.glow(Color(1.0, 0.62, 0.2), 0.8), MegablockKit.glow(Color(0.45, 0.7, 1.0), 0.8), porcelain()][rng.randi() % 4]
		for i in count:
			var at := Transform3D(facing, from + along * (x + (i + 0.5) * step))
			match kind:
				0:  # Ampoules in a chrome foot.
					batch.cylinder(tint, 0.018, 0.15, at * _up(0.1), true, false, 8)
					batch.cylinder(chrome(), 0.026, 0.03, at * _up(0.015), true, false, 8)
					batch.cylinder(chrome(), 0.012, 0.03, at * _up(0.19), true, false, 6)
				1:  # Pill bottles.
					batch.cylinder(porcelain(), 0.032, 0.12, at * _up(0.06), true, false, 10)
					batch.cylinder(lacquer(), 0.034, 0.035, at * _up(0.137), true, false, 10)
					batch.cylinder(tint, 0.0335, 0.03, at * _up(0.06), false, false, 10)
				2:  # Cartons.
					batch.box(porcelain(), Vector3(0.11, 0.17, 0.07), at * _up(0.085), false)
					batch.box(tint, Vector3(0.112, 0.03, 0.072), at * _up(0.12), false)
				_:  # Dark apothecary bottles, gold stoppers.
					batch.cylinder(lacquer(), 0.03, 0.14, at * _up(0.07), true, false, 10)
					batch.cylinder(gold(), 0.012, 0.05, at * _up(0.165), true, false, 8)
		x += count * step + 0.09


static func _up(y: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0.0, y, 0.0))
