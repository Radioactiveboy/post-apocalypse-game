class_name DepotKit
extends RefCounted
## Painted things and patched cloth for Ration Depot 7 (RationDepot). The
## pictures come from tools/depot/paint.py, lettering and all.

const ART := "res://assets/depot/"

static var _made: Dictionary = {}


## One of the pictures as a material. A .png is see-through round the edges.
## `lit` is how much it glows by itself, `repeat` tiles it.
static func paint(file: String, lit := 0.0, tint := Color.WHITE) -> StandardMaterial3D:
	var key := "%s %.2f %s" % [file, lit, tint]
	if _made.has(key):
		return _made[key]
	var material := StandardMaterial3D.new()
	material.albedo_texture = load(ART + file)
	material.albedo_color = tint
	material.roughness = 0.85
	if file.ends_with(".png"):
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if lit > 0.0:
		material.emission_enabled = true
		material.emission_texture = material.albedo_texture
		material.emission_energy_multiplier = lit
	_made[key] = material
	return material


## Patched cloth, seen from both sides. `glow` lets a lamp behind it through.
static func cloth(file: String, tint := Color.WHITE, glow := 0.0) -> StandardMaterial3D:
	var key := "cloth %s %s %.2f" % [file, tint, glow]
	if _made.has(key):
		return _made[key]
	var material := paint(file, 0.0, tint).duplicate() as StandardMaterial3D
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 1.0
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = Color(1.0, 0.55, 0.25)
		material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		material.emission_texture = material.albedo_texture
		material.emission_energy_multiplier = glow
	_made[key] = material
	return material


## A picture on a surface, facing its +Z turned by `rot_y_deg`, or lying on
## the floor and read by somebody facing that way.
static func put(parent: Node3D, file: String, pos: Vector3, size: Vector2, rot_y_deg: float, lit := 0.0, flat := false) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	quad.orientation = PlaneMesh.FACE_Y if flat else PlaneMesh.FACE_Z
	quad.material = paint(file, lit)
	var picture := MeshInstance3D.new()
	picture.name = file.get_basename().to_pascal_case()
	picture.mesh = quad
	picture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	picture.position = pos
	picture.rotation_degrees.y = rot_y_deg
	parent.add_child(picture)
	return picture


## A blanket pegged up between two points, in soft folds, sagging between its
## pegs. `metres` is how much cloth one repeat of the picture covers, and
## `from_u` where in it to start.
static func hang(batch: MeshBatch, material: Material, from: Vector3, to: Vector3, drop: float, metres := 1.5, from_u := 0.0, depth := 0.05) -> void:
	var span := to - from
	var length := span.length()
	var out := span.normalized().cross(Vector3.UP)
	var strips := maxi(6, roundi(length / 0.085))
	var pegs := maxf(1.0, roundf(length / 0.45))
	var last := Vector3.ZERO
	var last_low := Vector3.ZERO
	for i in strips + 1:
		var t := float(i) / strips
		var fold := (sin(t * length * 19.0 + from_u * 9.0) + 0.5 * sin(t * length * 31.0 + from_u * 5.0)) * depth * 0.6
		var top := from + span * t - Vector3.UP * 0.035 * absf(sin(t * pegs * PI)) + out * fold * 0.45
		var low := from + span * t - Vector3.UP * (drop + 0.03 * sin(t * 7.0 + from_u * 3.0)) + out * fold
		if i > 0:
			var a := from_u + (t - 1.0 / strips) * length / metres
			var b := from_u + t * length / metres
			_strip(batch, material, last, top, low, last_low, Rect2(a, 0.0, b - a, drop / metres))
		last = top
		last_low = low


## A patched cloth pulled tight over four corners (top left, top right, bottom
## right, bottom left), sagging `sag` in the middle.
static func sheet(batch: MeshBatch, material: Material, corners: Array[Vector3], sag: float, metres := 1.5) -> void:
	const CUTS := 8
	var wide := corners[0].distance_to(corners[1]) / metres
	var tall := corners[0].distance_to(corners[3]) / metres
	var at := func(u: float, v: float) -> Vector3:
		var point := corners[0].lerp(corners[1], u).lerp(corners[3].lerp(corners[2], u), v)
		return point - Vector3.UP * sag * sin(u * PI) * sin(v * PI) - Vector3.UP * sag * 0.35 * absf(sin(u * PI * 3.0)) * v
	for i in CUTS:
		for j in CUTS:
			var u := float(i) / CUTS
			var v := float(j) / CUTS
			var step := 1.0 / CUTS
			_strip(batch, material, at.call(u, v), at.call(u + step, v), at.call(u + step, v + step), at.call(u, v + step), Rect2(u * wide, v * tall, wide * step, tall * step))


## Four corners from the top left, clockwise as seen from the front, showing
## the `uv` part of the picture.
static func _strip(batch: MeshBatch, material: Material, a: Vector3, b: Vector3, c: Vector3, d: Vector3, uv: Rect2) -> void:
	var st := batch._tool(material)
	var normal := (d - b).cross(a - c).normalized()
	var corners: Array[Vector3] = [a, b, c, d]
	var uvs: Array[Vector2] = [uv.position, uv.position + Vector2(uv.size.x, 0.0), uv.end, uv.position + Vector2(0.0, uv.size.y)]
	for i: int in [3, 1, 2, 3, 0, 1]:
		batch._vertex(st, corners[i], normal, uvs[i], Color.WHITE)
