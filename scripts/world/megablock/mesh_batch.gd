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

## Material -> SurfaceTool.
var _tools: Dictionary = {}
var _shapes: Array[CollisionShape3D] = []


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


## An upright cylinder of `height` centred on `xform.origin` (sides only,
## plus caps when `caps` is true).
func cylinder(material: Material, radius: float, height: float, xform: Transform3D, caps := true, solid := false) -> void:
	var st := _tool(material)
	var h := height / 2.0
	for i in CYLINDER_SIDES:
		var a0 := TAU * i / CYLINDER_SIDES
		var a1 := TAU * (i + 1) / CYLINDER_SIDES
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
		_shapes.append(collision)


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


## A collision box with no visuals.
func add_solid(size: Vector3, xform: Transform3D) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.transform = xform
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
		parent.add_child(instance)
	if not _shapes.is_empty():
		var body := StaticBody3D.new()
		body.name = node_name + "Collision"
		for collision in _shapes:
			body.add_child(collision)
		parent.add_child(body)
	_tools.clear()
	_shapes.clear()
	return instance


func _tool(material: Material) -> SurfaceTool:
	if not _tools.has(material):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[material] = st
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
