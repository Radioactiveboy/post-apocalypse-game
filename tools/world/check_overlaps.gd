extends SceneTree
## Finds surfaces that fight: two flat faces of different materials in the
## same place, looking the same way, so which one shows flickers as you move.
## Goes over the block (ground floor, shops, Floor 1 and the stairs), flat
## faces square to the world only, and leaves out what's buried in something
## solid, and anything against the grimy concrete (MegablockKit.old_concrete()),
## which gives way by itself:
##
##     godot --headless --path . --script res://tools/world/check_overlaps.gd
##
## Add `-- min=0.2` for the least overlap that counts, in square metres (0.02
## if left out), and `floor_two` to load Floor 2 as well. Prints the worst
## first and exits with 1 if there are any.

## Faces nearer each other than this fight (m).
const APART := 0.0008
const THIN := 0.015

var _least := 0.02
var _floor_two := false


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("min="):
			_least = float(arg.trim_prefix("min="))
		elif arg == "floor_two":
			_floor_two = true
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	_run.call_deferred(main)


func _run(main: Node3D) -> void:
	for i in 6:
		await physics_frame
	var level := main.get_node("Megablock")
	if _floor_two:
		main.add_child(FloorTwo.new())
		for i in 6:
			await physics_frame
	# [axis, way it faces, plane in steps] -> [[rect, plane, material, mesh], ...]
	var planes := {}
	for node in (main if _floor_two else level).find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.mesh is ArrayMesh and part.skin == null and part.is_visible_in_tree() and part.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			_take(part, planes)
	var space := main.get_world_3d().direct_space_state
	var found := {}
	for key: Vector3i in planes:
		var faces: Array = planes[key]
		faces = faces + planes.get(key + Vector3i(0, 0, 1), [])
		faces.sort_custom(func(a: Array, b: Array) -> bool: return a[0].position.x < b[0].position.x)
		for i in faces.size():
			for j in range(i + 1, faces.size()):
				if faces[j][0].position.x >= faces[i][0].end.x:
					break
				_compare(faces[i], faces[j], key, space, found)
	var worst := found.values()
	worst.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for entry: Array in worst:
		print("%7.2f m2 in %3d  near (%.2f, %.2f, %.2f) facing %s  %s" % [entry[0], entry[1], entry[2].x, entry[2].y, entry[2].z, entry[3], entry[4]])
	print("Overlaps: %s" % ("OK" if worst.is_empty() else "%d kinds" % worst.size()))
	quit(0 if worst.is_empty() else 1)


func _take(part: MeshInstance3D, planes: Dictionary) -> void:
	for s in part.mesh.get_surface_count():
		var material := part.get_active_material(s)
		# What's see-through is drawn over the rest, in its own order.
		if material is BaseMaterial3D and (material as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		var arrays := part.mesh.surface_get_arrays(s)
		if arrays[Mesh.ARRAY_INDEX] != null and not (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
			continue
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		# MeshBatch writes a rectangle as six corners.
		for k in range(0, points.size() - 5, 6):
			var out := (part.global_basis * normals[k]).normalized()
			var axis := out.abs().max_axis_index()
			if absf(out[axis]) < 0.9999 or not normals[k].is_equal_approx(normals[k + 5]):
				continue
			var box := AABB(part.global_transform * points[k], Vector3.ZERO)
			for n in range(1, 6):
				box = box.expand(part.global_transform * points[k + n])
			var u := (axis + 1) % 3
			var v := (axis + 2) % 3
			var rect := Rect2(box.position[u], box.position[v], box.size[u], box.size[v])
			var area := (points[k + 1] - points[k]).cross(points[k + 2] - points[k]).length()
			if box.size[axis] > 0.001 or absf(area - rect.get_area()) > 0.01 * area + 0.0001:
				continue
			var plane := box.get_center()[axis]
			var key := Vector3i(axis, int(signf(out[axis])), floori(plane / 0.002))
			if not planes.has(key):
				planes[key] = []
			(planes[key] as Array).append([rect, plane, material, part])


func _compare(a: Array, b: Array, key: Vector3i, space: PhysicsDirectSpaceState3D, found: Dictionary) -> void:
	if a[2] == b[2] or absf(a[1] - b[1]) > APART or _settled(a[2], b[2]):
		return
	var shared: Rect2 = (a[0] as Rect2).intersection(b[0])
	if minf(shared.size.x, shared.size.y) < THIN or shared.get_area() < _least:
		return
	var at := Vector3.ZERO
	at[key.x] = a[1]
	at[(key.x + 1) % 3] = shared.get_center().x
	at[(key.x + 2) % 3] = shared.get_center().y
	var query := PhysicsPointQueryParameters3D.new()
	query.position = at
	query.position[key.x] += key.y * 0.03
	if not space.intersect_point(query, 1).is_empty():
		return
	var names := [_name(a), _name(b)]
	names.sort()
	var kind := "%s  <>  %s" % names
	var way: String = ["x", "y", "z"][key.x]
	if not found.has(kind + way):
		found[kind + way] = [0.0, 0, at, ("+" if key.y > 0 else "-") + way, kind]
	found[kind + way][0] += shared.get_area()
	found[kind + way][1] += 1


## Whether one of the two always gives way to the other (kings_surface.gdshader).
## Plain concrete is never what's meant to show, so that still counts.
static func _settled(a: Material, b: Material) -> bool:
	var grimy := a.has_meta(DrawDistance.UNLIT_SURFACE)
	if grimy != b.has_meta(DrawDistance.UNLIT_SURFACE):
		return (b if grimy else a) != MegablockKit.concrete()
	return grimy and _gives_way(a) != _gives_way(b)


static func _gives_way(material: Material) -> float:
	var own: Variant = (material as ShaderMaterial).get_shader_parameter("gives_way")
	return 0.0004 if own == null else float(own)


static func _name(face: Array) -> String:
	var part: Node = face[3]
	var material: Material = face[2]
	var what := ""
	if material is BaseMaterial3D and (material as BaseMaterial3D).albedo_texture:
		what = (material as BaseMaterial3D).albedo_texture.resource_path.get_file().get_basename()
	elif material is BaseMaterial3D:
		what = "#" + (material as BaseMaterial3D).albedo_color.to_html(false)
	elif material is ShaderMaterial and material.has_meta(DrawDistance.UNLIT_SURFACE):
		what = "grime %.1f" % (material as ShaderMaterial).get_shader_parameter("ground")
	else:
		what = "shader"
	return "%s/%s [%s]" % [String(part.get_parent().name).rstrip("0123456789@"), String(part.name).rstrip("0123456789_"), what]
