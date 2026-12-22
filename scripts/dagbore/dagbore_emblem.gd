class_name DagboreEmblem
extends Control
## The badge of Dagbore Industries: a bronze bull's head on a cogged wheel.
##
## One faceted model (POINTS, HEAD, HORN...) makes every copy of it. In the
## world, add_bull() and add_cog() put it into a MeshBatch as a solid relief,
## as big or small as needed. In menus this Control draws the same facets flat,
## lit from the upper left, with the cog turning when `turns_per_second` is
## set. tools/dagbore/posters.py reads the same tables for the poster art, so
## keep them as plain number arrays.
##
## Units: the head is about 1.6 tall round the origin, the horns reach 1.05
## out to each side, and the cog's teeth end at COG_TIP. +Z is out of the wall.

## The right half of the head (x >= 0); the left is its mirror image.
const POINTS := [
	[0.0, 0.60, 0.16], [0.0, 0.34, 0.42], [0.0, 0.06, 0.48], [0.0, -0.30, 0.56], [0.0, -0.50, 0.64], [0.0, -0.66, 0.70], [0.0, -0.82, 0.58], [0.0, -0.98, 0.34],
	[0.26, 0.60, 0.12], [0.42, 0.50, 0.08], [0.24, 0.32, 0.38], [0.48, 0.24, 0.10], [0.15, 0.10, 0.45], [0.42, 0.15, 0.26], [0.20, -0.06, 0.34], [0.39, -0.02, 0.18],
	[0.38, -0.26, 0.02], [0.20, -0.30, 0.42], [0.20, -0.50, 0.50], [0.33, -0.62, 0.38], [0.16, -0.65, 0.64], [0.25, -0.80, 0.42], [0.27, -0.58, 0.04], [0.14, -0.95, 0.20],
]
## Triangles of the half head, as indices into POINTS.
const HEAD := [
	[0, 1, 10], [0, 10, 8], [8, 10, 9], [9, 10, 11], [1, 2, 12], [1, 12, 10], [10, 12, 13], [10, 13, 11],
	[12, 14, 13], [14, 15, 13], [11, 13, 15], [11, 15, 16], [2, 14, 12], [2, 3, 17], [2, 17, 14], [14, 17, 15], [15, 17, 16],
	[3, 4, 18], [3, 18, 17], [17, 18, 19], [17, 19, 16], [16, 19, 22], [4, 5, 20], [4, 20, 18], [18, 20, 19],
	[5, 6, 20], [6, 21, 20], [20, 21, 19], [6, 7, 23], [6, 23, 21], [21, 23, 19], [19, 23, 22],
]
## The eye: a slanted slit under the brow.
const EYE := [[0.20, 0.035, 0.42], [0.37, 0.085, 0.31], [0.345, 0.015, 0.27], [0.235, -0.025, 0.37]]
const NOSTRIL := [[0.10, -0.60, 0.70], [0.215, -0.585, 0.615], [0.235, -0.655, 0.60], [0.145, -0.69, 0.665]]
## The ear: a rim of four points round a ridge.
const EAR := [[0.44, 0.22, 0.06], [0.68, 0.24, 0.02], [0.86, 0.08, 0.0], [0.58, 0.04, 0.02]]
const EAR_RIDGE := [0.64, 0.14, 0.12]
## The horn's spine from the skull to its tip, and how thick it is at each.
const HORN := [[0.34, 0.42, 0.14], [0.58, 0.40, 0.16], [0.82, 0.48, 0.18], [0.99, 0.66, 0.22], [1.05, 0.90, 0.28], [0.98, 1.14, 0.36]]
const HORN_RADIUS := [0.15, 0.14, 0.12, 0.09, 0.055, 0.0]
const HORN_SIDES := 8
const TEETH := 16
const COG_RADIUS := 1.32
const COG_TIP := 1.52
## The ring's inner edge; the hub fills inside it.
const COG_INNER := 1.08

const BRONZE := Color(0.74, 0.50, 0.26)
const BRONZE_DARK := Color(0.36, 0.24, 0.14)
const HORN_COLOR := Color(0.88, 0.70, 0.44)
const EMBER := Color(1.0, 0.50, 0.12)

## Half the drawing's width, in emblem units.
const EXTENT := 1.6
## In one colour the head shrinks a little, so the horns stay clear of the ring.
const STAMP_HEAD := 0.8
const LIGHT := Vector3(-0.45, 0.65, 0.62)

@export var turns_per_second := 0.0:
	set(value):
		turns_per_second = value
		set_process(value != 0.0)
## One flat colour instead of shaded bronze, for stamps and watermarks.
@export var ink := Color(0.0, 0.0, 0.0, 0.0)

var _turn := 0.0
static var _facets: Array = []
static var _materials := {}


# --- The model -------------------------------------------------------------

## Every facet of the bull as [a, b, c, kind], wound counter-clockwise from
## the front. `kind` is "head", "horn", "ear", "eye" or "nostril".
static func facets() -> Array:
	if not _facets.is_empty():
		return _facets
	for side: float in [1.0, -1.0]:
		var heart := Vector3(0.0, -0.15, -0.6)
		for face: Array in HEAD:
			_add(_vec(POINTS[face[0]], side), _vec(POINTS[face[1]], side), _vec(POINTS[face[2]], side), heart, "head")
		for quad: Array in [[EYE, "eye"], [NOSTRIL, "nostril"]]:
			var p: Array = quad[0]
			_add(_vec(p[0], side), _vec(p[1], side), _vec(p[2], side), heart, quad[1])
			_add(_vec(p[0], side), _vec(p[2], side), _vec(p[3], side), heart, quad[1])
		for i in EAR.size():
			_add(_vec(EAR[i], side), _vec(EAR[(i + 1) % EAR.size()], side), _vec(EAR_RIDGE, side), _vec(EAR_RIDGE, side) - Vector3(0, 0, 1), "ear")
		_horn(side)
	return _facets


static func _horn(side: float) -> void:
	var rings: Array = []
	for i in HORN.size():
		var at := _vec(HORN[i], side)
		var along := (_vec(HORN[mini(i + 1, HORN.size() - 1)], side) - _vec(HORN[maxi(i - 1, 0)], side)).normalized()
		var across := along.cross(Vector3.BACK).normalized()
		var out := across.cross(along).normalized()
		var ring: Array[Vector3] = []
		for k in HORN_SIDES:
			var a := TAU * k / HORN_SIDES
			ring.append(at + (across * cos(a) + out * sin(a)) * float(HORN_RADIUS[i]))
		rings.append(ring)
	for i in HORN.size() - 1:
		var spine := (_vec(HORN[i], side) + _vec(HORN[i + 1], side)) / 2.0
		for k in HORN_SIDES:
			var n := (k + 1) % HORN_SIDES
			_add(rings[i][k], rings[i][n], rings[i + 1][n], spine, "horn")
			_add(rings[i][k], rings[i + 1][n], rings[i + 1][k], spine, "horn")


static func _vec(p: Array, side: float) -> Vector3:
	return Vector3(float(p[0]) * side, p[1], p[2])


static func _add(a: Vector3, b: Vector3, c: Vector3, inside: Vector3, kind: String) -> void:
	var normal := (b - a).cross(c - a)
	if normal.length_squared() < 0.0000001:
		return
	if normal.dot((a + b + c) / 3.0 - inside) < 0.0:
		_facets.append([a, c, b, kind])
	else:
		_facets.append([a, b, c, kind])


## The cog's toothed outline, counter-clockwise.
static func cog_outline(turn := 0.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	var step := TAU / TEETH
	for i in TEETH:
		for corner: Array in [[-0.30, COG_RADIUS], [-0.19, COG_TIP], [0.19, COG_TIP], [0.30, COG_RADIUS]]:
			points.append(Vector2.from_angle(turn + (i + float(corner[0])) * step) * float(corner[1]))
	return points


# --- In the world ----------------------------------------------------------

static func bronze() -> StandardMaterial3D:
	return _metal("bronze", BRONZE, 0.34)


static func dark_bronze() -> StandardMaterial3D:
	return _metal("dark", BRONZE_DARK, 0.5)


static func horn_bronze() -> StandardMaterial3D:
	return _metal("horn", HORN_COLOR, 0.28)


static func _metal(key: String, color: Color, roughness: float) -> StandardMaterial3D:
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		# Part metal only: the level has little to reflect, and a true metal
		# would go black.
		material.metallic = 0.5
		material.roughness = roughness
		_materials[key] = material
	return _materials[key]


## The bull's head, facing the +Z of `xform`, its scale set by the basis.
static func add_bull(batch: MeshBatch, xform: Transform3D) -> void:
	var by_kind := {
		"head": bronze(), "ear": bronze(), "horn": horn_bronze(),
		"eye": MegablockKit.glow(EMBER, 3.5), "nostril": MegablockKit.flat(Color(0.05, 0.03, 0.02)),
	}
	for facet: Array in facets():
		batch.triangle(by_kind[facet[3]], facet[0], facet[1], facet[2], xform)
	# The ring through its nose.
	for i in 10:
		var a := PI + PI * i / 10.0
		var b := PI + PI * (i + 1) / 10.0
		var hang := Vector3(0.0, -0.70, 0.70)
		batch.rod(horn_bronze(), 0.022 * xform.basis.x.length(), xform * (hang + Vector3(cos(a) * 0.12, sin(a) * 0.17, 0.03)), xform * (hang + Vector3(cos(b) * 0.12, sin(b) * 0.17, 0.03)))


## The cogged wheel behind it, `depth` thick, its front face on the plane of `xform`.
static func add_cog(batch: MeshBatch, xform: Transform3D, depth := 0.16) -> void:
	batch.prism(dark_bronze(), cog_outline(), depth, xform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -depth / 2.0)), false)
	# A raised rim, a sunken hub with spokes, and a bolt at every tooth.
	var segments := TEETH * 2
	for i in segments:
		var a := TAU * i / segments
		var b := TAU * (i + 1) / segments
		var ring := PackedVector2Array([Vector2.from_angle(a) * COG_INNER, Vector2.from_angle(a) * (COG_RADIUS - 0.03), Vector2.from_angle(b) * (COG_RADIUS - 0.03), Vector2.from_angle(b) * COG_INNER])
		batch.prism(bronze(), ring, 0.05, xform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.025)), false)
	for i in 8:
		var turned := xform * Transform3D(Basis(Vector3.BACK, TAU * i / 8.0), Vector3.ZERO)
		batch.box(bronze(), Vector3(0.09, COG_INNER, 0.03), turned * Transform3D(Basis.IDENTITY, Vector3(0.0, COG_INNER / 2.0, 0.015)), false)
	for i in TEETH:
		var at := Vector2.from_angle(TAU * i / TEETH) * (COG_INNER + COG_RADIUS - 0.03) / 2.0
		batch.cylinder(horn_bronze(), 0.04, 0.05, xform * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(at.x, at.y, 0.06)), true, false, 6)


## A complete badge under `parent`: the head fixed, the cog turning behind it
## if `turns_per_second` isn't zero. `radius` is out to the cog's teeth.
static func relief(parent: Node3D, pos: Vector3, radius: float, rot_y_deg := 0.0, turning := 0.0) -> Node3D:
	var root := Node3D.new()
	root.name = "DagboreEmblem"
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	parent.add_child(root, true)
	var size := Transform3D(Basis.from_scale(Vector3.ONE * radius / COG_TIP), Vector3.ZERO)
	var wheel: Node3D = root
	if turning != 0.0:
		var spinner := KitSpinner.new()
		spinner.name = "Wheel"
		spinner.turns_per_second = turning
		root.add_child(spinner)
		wheel = spinner
	var cog := MeshBatch.new()
	add_cog(cog, size)
	cog.build(wheel, "Cog", radius > 0.5)
	var head := MeshBatch.new()
	add_bull(head, size * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.06, 0.04)))
	head.build(root, "Bull", radius > 0.5)
	return root


# --- On screen -------------------------------------------------------------

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_turn += TAU * turns_per_second * delta
		queue_redraw()


func _draw() -> void:
	var unit := minf(size.x, size.y) / 2.0 / EXTENT
	draw_badge(self, size / 2.0, unit, _turn, ink)


## Draws the badge on any canvas, `unit` pixels to the emblem unit. With an
## `ink` colour it's a one-colour stamp.
static func draw_badge(canvas: CanvasItem, centre: Vector2, unit: float, turn := 0.0, ink_color := Color(0.0, 0.0, 0.0, 0.0)) -> void:
	var stamped := ink_color.a > 0.0
	var outline := cog_outline(turn)
	for i in outline.size():
		outline[i] = centre + outline[i] * unit
	if stamped:
		# The wheel as a ring, the head solid inside it.
		var middle := (COG_RADIUS + COG_INNER) / 2.0
		canvas.draw_arc(centre, middle * unit, 0.0, TAU, 64, ink_color, (COG_RADIUS - COG_INNER) * unit, true)
		for i in TEETH:
			var tooth := PackedVector2Array()
			for k in 4:
				tooth.append(outline[i * 4 + k])
			canvas.draw_colored_polygon(tooth, ink_color)
		for shape in _silhouettes():
			var points := PackedVector2Array()
			for p: Vector2 in shape:
				points.append(centre + p * unit * STAMP_HEAD)
			canvas.draw_colored_polygon(points, ink_color)
		return
	canvas.draw_colored_polygon(outline, BRONZE_DARK)
	outline.append(outline[0])
	canvas.draw_polyline(outline, BRONZE.darkened(0.15), maxf(unit * 0.025, 1.0), true)
	canvas.draw_arc(centre, (COG_INNER + COG_RADIUS) / 2.0 * unit, 0.0, TAU, 72, BRONZE.darkened(0.3), (COG_RADIUS - COG_INNER - 0.05) * unit, true)
	canvas.draw_circle(centre, COG_INNER * unit, Color(0.13, 0.08, 0.05), true, -1.0, true)
	for i in 8:
		var spoke := Vector2.from_angle(turn + TAU * i / 8.0)
		canvas.draw_line(centre, centre + spoke * COG_INNER * unit, BRONZE_DARK, 0.09 * unit, true)
	for i in TEETH:
		var bolt := Vector2.from_angle(turn + TAU * i / TEETH) * (COG_INNER + COG_RADIUS) / 2.0
		canvas.draw_circle(centre + bolt * unit, 0.04 * unit, HORN_COLOR)
	for facet: Array in _sorted():
		var points := PackedVector2Array()
		for k in 3:
			var p: Vector3 = facet[k]
			points.append(centre + Vector2(p.x, -p.y - 0.02) * unit)
		canvas.draw_primitive(points, PackedColorArray([facet[4], facet[4], facet[4]]), PackedVector2Array())
	var ring := centre + Vector2(0.0, 0.72) * unit
	canvas.draw_arc(ring, 0.13 * unit, 0.0, PI, 16, HORN_COLOR, maxf(0.045 * unit, 1.0), true)


static var _flat_facets: Array = []
static var _shapes: Array = []


## Facets that face the viewer, back to front, with their lit colour fifth.
static func _sorted() -> Array:
	if _flat_facets.is_empty():
		var light := LIGHT.normalized()
		for facet: Array in facets():
			var normal: Vector3 = ((facet[1] as Vector3) - facet[0]).cross((facet[2] as Vector3) - facet[0]).normalized()
			if normal.z <= 0.0:
				continue
			var lit := 0.28 + 0.95 * maxf(normal.dot(light), 0.0)
			var shine := pow(maxf(normal.dot((light + Vector3.BACK).normalized()), 0.0), 18.0) * 0.3
			var color := BRONZE
			match facet[3]:
				"horn":
					color = HORN_COLOR
				"eye":
					color = EMBER
					lit = 1.15
					shine = 0.0
				"nostril":
					color = Color(0.09, 0.05, 0.03)
			var shaded := Color(color.r * lit + shine, color.g * lit + shine, color.b * lit + shine * 0.7)
			_flat_facets.append([facet[0], facet[1], facet[2], facet[3], shaded])
		_flat_facets.sort_custom(func(a: Array, b: Array) -> bool: return _depth(a) < _depth(b))
	return _flat_facets


static func _depth(facet: Array) -> float:
	var z: float = (facet[0].z + facet[1].z + facet[2].z) / 3.0
	# Horns come out from behind the skull; eyes and nostrils lie on it.
	return z + float({"horn": -2.0, "ear": -3.0, "eye": 2.0, "nostril": 2.0}.get(facet[3], 0.0))


## The head, ears and horns as flat outlines (y down), for stamping.
static func _silhouettes() -> Array:
	if _shapes.is_empty():
		var head := PackedVector2Array()
		for i: int in [0, 8, 9, 11, 15, 16, 19, 21, 23, 7]:
			head.append(Vector2(POINTS[i][0], -POINTS[i][1]))
		for i: int in [23, 21, 19, 16, 15, 11, 9, 8]:
			head.append(Vector2(-POINTS[i][0], -POINTS[i][1]))
		_shapes.append(head)
		for side: float in [1.0, -1.0]:
			var ear := PackedVector2Array()
			for p: Array in EAR:
				ear.append(Vector2(p[0] * side, -p[1]))
			_shapes.append(ear)
			var upper := PackedVector2Array()
			var lower := PackedVector2Array()
			for i in HORN.size():
				var at := Vector2(HORN[i][0], HORN[i][1])
				var along := Vector2(HORN[mini(i + 1, HORN.size() - 1)][0], HORN[mini(i + 1, HORN.size() - 1)][1]) - Vector2(HORN[maxi(i - 1, 0)][0], HORN[maxi(i - 1, 0)][1])
				var across := along.normalized().orthogonal() * float(HORN_RADIUS[i])
				upper.append((at + across) * Vector2(side, -1.0))
				if i < HORN.size() - 1:
					lower.append((at - across) * Vector2(side, -1.0))
			lower.reverse()
			upper.append_array(lower)
			_shapes.append(upper)
	return _shapes
