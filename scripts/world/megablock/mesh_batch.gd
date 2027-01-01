class_name MeshBatch
extends RefCounted
## Collects boxes, quads and cylinders and builds them as one mesh with a
## surface per material, plus one static body holding all the collision
## boxes. A whole region of the level becomes a handful of draw calls
## instead of hundreds of nodes, which matters on the web build.
##
## Keep regions small enough (a shop, an 8 m stretch of wall) that the web
## renderer's per-mesh light limit doesn't leave parts of them unlit.

## For each face: outward normal, then the face's own right and up axes.
const FACES: Array = [
	[Vector3.RIGHT, Vector3.FORWARD, Vector3.UP],
	[Vector3.LEFT, Vector3.BACK, Vector3.UP],
	[Vector3.UP, Vector3.RIGHT, Vector3.FORWARD],
	[Vector3.DOWN, Vector3.RIGHT, Vector3.BACK],
	[Vector3.BACK, Vector3.RIGHT, Vector3.UP],
	[Vector3.FORWARD, Vector3.LEFT, Vector3.UP],
]
const CYLINDER_SIDES := 12
## Bodies in this group are solid to walk into but the camera passes through
## them: things out in the open that are only just as tall as the camera.
const CAMERA_IGNORES := "camera_ignores"

## Material -> SurfaceTool.
var _tools: Dictionary = {}
var _shapes: Array[CollisionShape3D] = []
## What was drawn last: whatever's made solid next is made of it (Surfaces).
var _last: Material
## Flat art painted or stuck on a wall (see mark_art).
var _art: Array[Dictionary] = []


func is_empty() -> bool:
	return _tools.is_empty() and _shapes.is_empty()


## A box of `size` centred on `xform.origin`, turned by `xform.basis`.
func box(material: Material, size: Vector3, xform: Transform3D, solid := true, color := Color.WHITE) -> void:
	var st := _tool(material)
	var half := size / 2.0
	for face: Array in FACES:
		var normal: Vector3 = face[0]
		var right: Vector3 = face[1]
		var up: Vector3 = face[2]
		var center := normal * half
		var du := right * absf(right.dot(half))
		var dv := up * absf(up.dot(half))
		var width := absf(right.dot(size))
		var height := absf(up.dot(size))
		_add_face(st, xform, normal, [center - du - dv, center + du - dv, center + du + dv, center - du + dv], Vector2(width, height), color)
	if solid:
		add_solid(size, xform)


## Shorthand for an axis-aligned box at a position.
func box_at(material: Material, size: Vector3, pos: Vector3, solid := true) -> void:
	box(material, size, Transform3D(Basis.IDENTITY, pos), solid)


## Notes that `material` draws a tag or poster of `size` centred on `xform`,
## facing its +Z, so tools/world/check_wall_art.gd can check there's a wall
## behind it. Draws nothing.
func mark_art(what: String, material: Material, size: Vector2, xform: Transform3D) -> void:
	_art.append({"what": what, "material": material, "size": size, "xform": xform})


## A flat rectangle in the XY plane of `xform`, facing its +Z. UVs run in
## metres from the bottom-left corner, so tiling materials line up.
func quad(material: Material, size: Vector2, xform: Transform3D, color := Color.WHITE, double_sided := false) -> void:
	var st := _tool(material)
	var hx := size.x / 2.0
	var hy := size.y / 2.0
	var corners: Array = [Vector3(-hx, -hy, 0.0), Vector3(hx, -hy, 0.0), Vector3(hx, hy, 0.0), Vector3(-hx, hy, 0.0)]
	_add_face(st, xform, Vector3.BACK, corners, size, color)
	if double_sided:
		var flipped := xform * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
		_add_face(st, flipped, Vector3.BACK, corners, size, color)


## A rectangle like quad()'s showing just the `uv` part of a picture, for
## sheets with several on.
func quad_from_sheet(material: Material, size: Vector2, xform: Transform3D, uv: Rect2, color := Color.WHITE) -> void:
	var st := _tool(material)
	var half := size / 2.0
	var n := (xform.basis * Vector3.BACK).normalized()
	for corner: Vector2 in [Vector2(0.0, 1.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0), Vector2(0.0, 0.0), Vector2(1.0, 0.0)]:
		var at := Vector3(lerpf(-half.x, half.x, corner.x), lerpf(half.y, -half.y, corner.y), 0.0)
		_vertex(st, xform * at, n, uv.position + uv.size * corner, color)


## An upright cylinder of `height` centred on `xform.origin` (sides only,
## plus caps when `caps` is true). `sides` above the default rounds off
## large discs such as table tops.
func cylinder(material: Material, radius: float, height: float, xform: Transform3D, caps := true, solid := false, sides := CYLINDER_SIDES) -> void:
	var st := _tool(material)
	var h := height / 2.0
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var p0 := Vector3(cos(a0), 0.0, sin(a0)) * radius
		var p1 := Vector3(cos(a1), 0.0, sin(a1)) * radius
		var n0 := xform.basis * Vector3(cos(a0), 0.0, sin(a0))
		var n1 := xform.basis * Vector3(cos(a1), 0.0, sin(a1))
		var u0 := radius * a0
		var u1 := radius * a1
		# Two clockwise triangles (seen from outside) per side panel.
		var b0 := xform * (p0 + Vector3(0.0, -h, 0.0))
		var t0 := xform * (p0 + Vector3(0.0, h, 0.0))
		var b1 := xform * (p1 + Vector3(0.0, -h, 0.0))
		var t1 := xform * (p1 + Vector3(0.0, h, 0.0))
		_vertex(st, b0, n0, Vector2(u0, height), Color.WHITE)
		_vertex(st, b1, n1, Vector2(u1, height), Color.WHITE)
		_vertex(st, t1, n1, Vector2(u1, 0.0), Color.WHITE)
		_vertex(st, b0, n0, Vector2(u0, height), Color.WHITE)
		_vertex(st, t1, n1, Vector2(u1, 0.0), Color.WHITE)
		_vertex(st, t0, n0, Vector2(u0, 0.0), Color.WHITE)
		if caps:
			var up := (xform.basis * Vector3.UP).normalized()
			_vertex(st, xform * Vector3(0.0, h, 0.0), up, Vector2.ZERO, Color.WHITE)
			_vertex(st, t0, up, Vector2(p0.x, p0.z), Color.WHITE)
			_vertex(st, t1, up, Vector2(p1.x, p1.z), Color.WHITE)
			_vertex(st, xform * Vector3(0.0, -h, 0.0), -up, Vector2.ZERO, Color.WHITE)
			_vertex(st, b1, -up, Vector2(p1.x, p1.z), Color.WHITE)
			_vertex(st, b0, -up, Vector2(p0.x, p0.z), Color.WHITE)
	if solid:
		var shape := CylinderShape3D.new()
		shape.radius = radius
		shape.height = height
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.transform = xform
		_keep(collision)


## A box with its edges and corners chamfered by `bevel` metres. The bevels
## catch the light along every edge, which is most of what makes a hard
## surface read as solid and well made rather than a grey block.
func bevel_box(material: Material, size: Vector3, xform: Transform3D, bevel := 0.02, solid := true, color := Color.WHITE) -> void:
	var half := size / 2.0
	var b := minf(bevel, minf(half.x, minf(half.y, half.z)) * 0.9)
	if b <= 0.0005:
		box(material, size, xform, solid, color)
		return
	var st := _tool(material)
	var inner := half - Vector3.ONE * b
	var axes: Array[Vector3] = [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	for i in 3:
		var j := (i + 1) % 3
		var k := (i + 2) % 3
		for s: float in [-1.0, 1.0]:
			# The flat face, inset by the bevel on all four sides.
			var n := axes[i] * s
			var c := n * half[i]
			var u := axes[j] * inner[j]
			var v := axes[k] * inner[k]
			_quad_pts(st, xform, c - u - v, c + u - v, c + u + v, c - u + v, n, color)
			# The chamfer running along axis k between faces i and j.
			for t: float in [-1.0, 1.0]:
				var en := (axes[i] * s + axes[j] * t).normalized()
				var a := axes[i] * s * half[i] + axes[j] * t * inner[j]
				var d := axes[i] * s * inner[i] + axes[j] * t * half[j]
				var w := axes[k] * inner[k]
				_quad_pts(st, xform, a - w, d - w, d + w, a + w, en, color)
	# The eight corner triangles.
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var corner := Vector3(sx, sy, sz)
				var cn := corner.normalized()
				var p0 := Vector3(half.x, inner.y, inner.z) * corner
				var p1 := Vector3(inner.x, half.y, inner.z) * corner
				var p2 := Vector3(inner.x, inner.y, half.z) * corner
				_tri(st, xform, p0, p1, p2, cn, color)
	if solid:
		add_solid(size, xform)


## A flat-sided solid made by pushing the polygon `profile` (in the XY plane
## of `xform`) `depth` metres along Z, centred. Good for wedges, kerbs,
## chamfered beams and the stepped outlines of brutalist concrete.
## Collision, when `solid`, is the profile's convex hull.
func prism(material: Material, profile: PackedVector2Array, depth: float, xform: Transform3D, solid := true, color := Color.WHITE) -> void:
	var st := _tool(material)
	var hz := depth / 2.0
	var count := profile.size()
	# Counter-clockwise outline, so side normals point outward.
	var area := 0.0
	for i in count:
		var p := profile[i]
		var q := profile[(i + 1) % count]
		area += p.x * q.y - q.x * p.y
	var points := profile.duplicate()
	if area < 0.0:
		points.reverse()
	for i in count:
		var p := points[i]
		var q := points[(i + 1) % count]
		var edge := q - p
		if edge.length_squared() < 0.0000001:
			continue
		var n := Vector3(edge.y, -edge.x, 0.0).normalized()
		_quad_pts(st, xform, Vector3(p.x, p.y, hz), Vector3(q.x, q.y, hz), Vector3(q.x, q.y, -hz), Vector3(p.x, p.y, -hz), n, color)
	var tris := Geometry2D.triangulate_polygon(points)
	for t in range(0, tris.size(), 3):
		var a := points[tris[t]]
		var b := points[tris[t + 1]]
		var c := points[tris[t + 2]]
		_tri(st, xform, Vector3(a.x, a.y, hz), Vector3(b.x, b.y, hz), Vector3(c.x, c.y, hz), Vector3.BACK, color)
		_tri(st, xform, Vector3(a.x, a.y, -hz), Vector3(b.x, b.y, -hz), Vector3(c.x, c.y, -hz), Vector3.FORWARD, color)
	if solid:
		var hull := PackedVector3Array()
		for p in points:
			hull.append(Vector3(p.x, p.y, hz))
			hull.append(Vector3(p.x, p.y, -hz))
		var shape := ConvexPolygonShape3D.new()
		shape.points = hull
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.transform = xform
		_keep(collision)


## A round, hollow shape turned about `xform`'s Y axis: `profile` is
## (radius, height) from the bottom up. For stills, flasks and funnels.
func lathe(material: Material, profile: PackedVector2Array, xform: Transform3D, sides := 20) -> void:
	var st := _tool(material)
	# Normals shared by the panels either side, so the curve shades smoothly.
	var slopes: Array[Vector2] = []
	for k in profile.size():
		var way := profile[mini(k + 1, profile.size() - 1)] - profile[maxi(k - 1, 0)]
		slopes.append(Vector2(way.y, -way.x).normalized())
	for i in sides:
		var a0 := Vector3(cos(TAU * i / sides), 0.0, sin(TAU * i / sides))
		var a1 := Vector3(cos(TAU * (i + 1) / sides), 0.0, sin(TAU * (i + 1) / sides))
		for k in profile.size() - 1:
			var low := profile[k]
			var high := profile[k + 1]
			# Clockwise from outside, as in cylinder().
			var corners: Array = [[a0, low, slopes[k]], [a1, low, slopes[k]], [a1, high, slopes[k + 1]], [a0, low, slopes[k]], [a1, high, slopes[k + 1]], [a0, high, slopes[k + 1]]]
			for corner: Array in corners:
				var around: Vector3 = corner[0]
				var at: Vector2 = corner[1]
				var slope: Vector2 = corner[2]
				_vertex(st, xform * (around * at.x + Vector3.UP * at.y), (xform.basis * (around * slope.x + Vector3.UP * slope.y)).normalized(), Vector2(at.x * TAU * i / sides, at.y), Color.WHITE)


## A smooth skin over a grid of points: `rows` of equal length, in local
## space. It faces the way (next row - this one) x (next point - this one)
## points. A row that ends where it starts is closed, and shades as round.
## UVs run in metres along the first row and column.
func skin(material: Material, rows: Array[PackedVector3Array], xform: Transform3D, color := Color.WHITE) -> void:
	var st := _tool(material)
	var wide := rows[0].size()
	var tall := rows.size()
	var closed := rows[tall / 2][0].is_equal_approx(rows[tall / 2][wide - 1])
	var normals: Array[PackedVector3Array] = []
	var uvs: Array[PackedVector2Array] = []
	var along := 0.0
	for i in tall:
		var turned := PackedVector3Array()
		var flat := PackedVector2Array()
		along += rows[i][0].distance_to(rows[i - 1][0]) if i > 0 else 0.0
		var across := 0.0
		for j in wide:
			var before := j - 1
			var after := j + 1
			if closed:
				before = wide - 2 if j == 0 else before
				after = 1 if j == wide - 1 else after
			var dj := rows[i][mini(after, wide - 1)] - rows[i][maxi(before, 0)]
			var di := rows[mini(i + 1, tall - 1)][j] - rows[maxi(i - 1, 0)][j]
			turned.append((xform.basis * di.cross(dj)).normalized())
			# (Off the middle row, so a narrow end doesn't bunch it up.)
			across += rows[tall / 2][j].distance_to(rows[tall / 2][j - 1]) if j > 0 else 0.0
			flat.append(Vector2(along, across))
		normals.append(turned)
		uvs.append(flat)
	for i in tall - 1:
		for j in wide - 1:
			for at: Vector2i in [Vector2i(i, j), Vector2i(i, j + 1), Vector2i(i + 1, j + 1), Vector2i(i, j), Vector2i(i + 1, j + 1), Vector2i(i + 1, j)]:
				_vertex(st, xform * rows[at.x][at.y], normals[at.x][at.y], uvs[at.x][at.y], color)


## One triangle in local space, wound to face `normal` (also local).
func triangle(material: Material, a: Vector3, b: Vector3, c: Vector3, xform: Transform3D, color := Color.WHITE) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 0.0000001:
		return
	_tri(_tool(material), xform, a, b, c, n.normalized(), color)


## A straight cylinder between two points, for pipes, cables and rails.
func rod(material: Material, radius: float, from: Vector3, to: Vector3, caps := false) -> void:
	var axis := to - from
	var length := axis.length()
	if length < 0.001:
		return
	var up := axis / length
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD).normalized()
	var basis := Basis(side, up, side.cross(up)).orthonormalized()
	# Keep the basis right-handed so the faces wind the right way.
	if basis.determinant() < 0.0:
		basis = Basis(-side, up, side.cross(up))
	cylinder(material, radius, length, Transform3D(basis, (from + to) / 2.0), caps)


## A collision box with no visuals. A round hitting it sounds as if it's
## made of whatever was drawn just before.
func add_solid(size: Vector3, xform: Transform3D) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.transform = xform
	_keep(collision)


func _keep(collision: CollisionShape3D) -> void:
	if _last:
		collision.set_meta(Surfaces.STUFF, _last)
	_shapes.append(collision)


## Adds the batched mesh (and collision body, if any) under `parent`.
func build(parent: Node3D, node_name: String, cast_shadows := true) -> MeshInstance3D:
	var instance: MeshInstance3D = null
	if not _tools.is_empty():
		var mesh := ArrayMesh.new()
		for material: Material in _tools:
			var st: SurfaceTool = _tools[material]
			st.generate_tangents()
			st.set_material(material)
			st.commit(mesh)
		instance = MeshInstance3D.new()
		instance.name = node_name
		instance.mesh = mesh
		if not cast_shadows:
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not _art.is_empty():
			instance.set_meta("wall_art", _art.duplicate())
		parent.add_child(instance)
	if not _shapes.is_empty():
		var body := StaticBody3D.new()
		body.name = node_name + "Collision"
		for collision in _shapes:
			body.add_child(collision)
		parent.add_child(body)
	_tools.clear()
	_shapes.clear()
	_art.clear()
	_last = null
	return instance


func _tool(material: Material) -> SurfaceTool:
	if not _tools.has(material):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[material] = st
	_last = material
	return _tools[material]


## One rectangle from four corners listed counter-clockwise as seen from the
## front, written as two clockwise triangles (Godot's front-face winding).
func _add_face(st: SurfaceTool, xform: Transform3D, normal: Vector3, corners: Array, size: Vector2, color: Color) -> void:
	var n := (xform.basis * normal).normalized()
	var uvs: Array[Vector2] = [Vector2(0.0, size.y), Vector2(size.x, size.y), Vector2(size.x, 0.0), Vector2(0.0, 0.0)]
	for i: int in [0, 2, 1, 0, 3, 2]:
		_vertex(st, xform * (corners[i] as Vector3), n, uvs[i], color)


func _vertex(st: SurfaceTool, pos: Vector3, normal: Vector3, uv: Vector2, color: Color) -> void:
	st.set_color(color)
	st.set_normal(normal)
	st.set_uv(uv)
	st.add_vertex(pos)


## A four-sided face from corners in local space, wound to face `normal`.
func _quad_pts(st: SurfaceTool, xform: Transform3D, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, color: Color) -> void:
	_tri(st, xform, a, b, c, normal, color)
	_tri(st, xform, a, c, d, normal, color)


## One triangle, wound clockwise as seen from the side `normal` points to
## (Godot's front face). UVs are planar in metres along the normal's
## strongest axis, so tiling materials line up across faces.
func _tri(st: SurfaceTool, xform: Transform3D, a: Vector3, b: Vector3, c: Vector3, normal: Vector3, color: Color) -> void:
	if (b - a).cross(c - a).dot(normal) > 0.0:
		var swap := b
		b = c
		c = swap
	var n := (xform.basis * normal).normalized()
	var ax := absf(normal.x)
	var ay := absf(normal.y)
	var az := absf(normal.z)
	for p: Vector3 in [a, b, c]:
		var uv := Vector2(p.x, -p.y)
		if ay >= ax and ay >= az:
			uv = Vector2(p.x, p.z)
		elif ax >= az:
			uv = Vector2(p.z, -p.y)
		_vertex(st, xform * p, n, uv, color)
