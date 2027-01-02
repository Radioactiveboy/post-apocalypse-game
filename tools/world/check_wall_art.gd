extends SceneTree
## Finds graffiti, posters and signs that aren't on a wall. Loads the main
## scene and the interiors, fires rays at every decal, Label3D, poster and
## neon sign from in front, and prints the ones with nothing behind them
## (floating) or that are sunk into something (buried):
##
##     godot --headless --path . --script res://tools/world/check_wall_art.gd
##
## Add `-- flats` for the block and the first-floor flats alone: with every
## floor loaded as well the physics runs out of room and the flats, which are
## last, all look as if they've no walls. Add `-- all` to list everything checked. Exits with 1 if anything floats
## or is buried, so run it after moving walls or adding signs.

## How far behind the art its wall may be, and how far in front of the art
## the rays start.
const MAX_GAP := 0.08
const NEON_GAP := 0.06
const START := 0.35
const STEPS := Vector2i(11, 7)
## Share of the art allowed to hang over an edge or doorway. Lettering and
## signs get more: a Label3D's box has blank space above and below the words.
const MAX_LOOSE := 0.08
const MAX_LOOSE_LABEL := 0.2
## Share of the art allowed to be behind something close in front of it.
## Posters and stains may be covered by whatever was put up later.
const MAX_BURIED := 0.9
## Art that's meant to hang in the air: projected light, and labels that
## belong to people and combat rather than to the building.
const FREE_STANDING: Array[String] = ["HoloAdvert", "Advert", "Speech"]

var _scene_root: Node3D
var _owners := {}
var _images := {}
var _bad := 0
var _checked := 0
var _list_all := false


func _initialize() -> void:
	_list_all = "all" in OS.get_cmdline_user_args()
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(main)
	current_scene = main
	_scene_root = main
	_run.call_deferred()


func _run() -> void:
	for i in 5:
		await process_frame
	var interiors: Array[Node3D] = [WeslandTerminus.new(), KingsGym.new(), Laundrette.new(), BaselineBoozer.new(), BoozerToilets.new(), Sewers.new(), Sabos.new(), FloorTwo.new(), FloorThree.new(), FloorFour.new()]
	var flats_only := "flats" in OS.get_cmdline_user_args()
	if flats_only:
		for interior in interiors:
			interior.free()
		interiors.clear()
	for i in interiors.size():
		interiors[i].name = "Interior%d_%s" % [i, (interiors[i].get_script() as Script).get_global_name()]
		# Floor 2 is built in place, over the block.
		if not interiors[i].has_method("in_place"):
			interiors[i].position = Vector3(400.0 + i * 200.0, 0.0, 400.0)
		_scene_root.add_child(interiors[i])
	for unit: Dictionary in Apartments.units() if flats_only else ([] as Array[Dictionary]):
		var flat := ApartmentInterior.new()
		flat.name = "Flat_" + String(unit["id"])
		flat.unit_id = unit["id"]
		flat.position = Vector3(400.0 + interiors.size() * 60.0, 0.0, 800.0)
		interiors.append(flat)
		_scene_root.add_child(flat)
	for i in 5:
		await process_frame
	paused = true
	for node in _scene_root.find_children("*", "GeometryInstance3D", true, false):
		_add_collider(node as GeometryInstance3D)
	for i in 3:
		await physics_frame
	for node in _scene_root.find_children("*", "Node3D", true, false):
		_check(node as Node3D)
	print("%d checked, %d floating or buried" % [_checked, _bad])
	quit(1 if _bad else 0)


## A collider matching what's drawn, so art is checked against the walls
## you see and not the simpler shapes you bump into.
func _add_collider(node: GeometryInstance3D) -> void:
	var transforms: Array[Transform3D] = []
	var mesh: Mesh
	if node is MeshInstance3D:
		if (node as MeshInstance3D).skin or not (node as MeshInstance3D).skeleton.is_empty() and node.get_node_or_null((node as MeshInstance3D).skeleton) is Skeleton3D:
			return
		mesh = (node as MeshInstance3D).mesh
		transforms.append(node.global_transform)
	elif node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh:
		var multi := (node as MultiMeshInstance3D).multimesh
		mesh = multi.mesh
		for i in multi.instance_count:
			transforms.append(node.global_transform * multi.get_instance_transform(i))
	if mesh == null or _is_art(node):
		return
	var faces := PackedVector3Array()
	for surface in mesh.get_surface_count():
		if _see_through(node, mesh, surface):
			continue
		var arrays := mesh.surface_get_arrays(surface)
		if arrays.is_empty():
			continue
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if indices.is_empty():
			faces.append_array(points)
		else:
			for index in indices:
				faces.append(points[index])
	if faces.is_empty() or faces.size() % 3 != 0:
		return
	# One body however many copies: with every floor loaded at once, one each
	# is more than the physics has room for, and the last ones go missing.
	var body := StaticBody3D.new()
	body.collision_layer = 1 << 20
	body.collision_mask = 0
	for xform in transforms:
		var world := PackedVector3Array()
		for point in faces:
			world.append(xform * point)
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(world)
		shape.backface_collision = true
		var collision := CollisionShape3D.new()
		collision.shape = shape
		body.add_child(collision)
	root.add_child(body)
	_owners[body] = node


func _see_through(node: GeometryInstance3D, mesh: Mesh, surface: int) -> bool:
	var material := node.material_override
	if material == null and node is MeshInstance3D:
		material = (node as MeshInstance3D).get_active_material(surface)
	if material == null:
		material = mesh.surface_get_material(surface)
	for art: Dictionary in node.get_meta("wall_art", []):
		if art["material"] == material:
			return true
	if material is BaseMaterial3D:
		return (material as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA
	return material is ShaderMaterial and "blend_" in (material as ShaderMaterial).shader.code


func _is_art(node: Node) -> bool:
	return node is Label3D or node.is_in_group(GrimeKit.DECAL_GROUP)


func _check(node: Node3D) -> void:
	for free in FREE_STANDING:
		if free in String(_scene_root.get_path_to(node)):
			return
	if node is Label3D:
		var label := node as Label3D
		if label.billboard != BaseMaterial3D.BILLBOARD_DISABLED or label.text.strip_edges() == "":
			return
		var box := label.get_aabb()
		_report(node, "\"%s\"" % label.text.replace("\n", " / "), node.global_transform, Rect2(box.position.x, box.position.y, box.size.x, box.size.y), MAX_GAP)
	elif node.has_meta("wall_art"):
		for art: Dictionary in node.get_meta("wall_art"):
			var size: Vector2 = art["size"]
			_report(node, art["what"], node.global_transform * (art["xform"] as Transform3D), Rect2(-size / 2.0, size), MAX_GAP)
	elif node is MeshInstance3D and _is_art(node):
		var quad := (node as MeshInstance3D).mesh as QuadMesh
		if quad == null:
			return
		var xform := node.global_transform
		if quad.orientation == PlaneMesh.FACE_Y:
			xform *= Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO)
		_report(node, (quad.material as StandardMaterial3D).albedo_texture.resource_path.get_file().get_basename(), xform, Rect2(-quad.size / 2.0, quad.size), MAX_GAP, (quad.material as StandardMaterial3D).albedo_texture)
	elif node.is_in_group(GrimeKit.SIGN_GROUP):
		var box := AABB()
		for child in node.find_children("*", "MeshInstance3D", true, false):
			var part := node.global_transform.affine_inverse() * (child as MeshInstance3D).global_transform * (child as MeshInstance3D).get_aabb()
			box = part if box.size == Vector3.ZERO else box.merge(part)
		_report(node, "neon %s" % (node.find_children("*", "Label3D", false, false)[0] as Label3D).text, node.global_transform, Rect2(box.position.x, box.position.y, box.size.x, box.size.y), NEON_GAP)


func _report(node: Node3D, what: String, xform: Transform3D, area: Rect2, max_gap: float, texture: Texture2D = null) -> void:
	var space := _scene_root.get_world_3d().direct_space_state
	var normal := xform.basis.z.normalized()
	var skip: Array[RID] = []
	for body: StaticBody3D in _owners:
		if node.is_ancestor_of(_owners[body]):
			skip.append(body.get_rid())
	var on := 0
	var loose := 0
	var buried := 0
	var gaps := 0.0
	var behind := {}
	for ix in STEPS.x:
		for iy in STEPS.y:
			var uv := Vector2((ix + 0.5) / STEPS.x, (iy + 0.5) / STEPS.y)
			if texture and _alpha(texture, Vector2(uv.x, 1.0 - uv.y)) < 0.25:
				continue
			var at := xform * Vector3(area.position.x + uv.x * area.size.x, area.position.y + uv.y * area.size.y, 0.0)
			var query := PhysicsRayQueryParameters3D.create(at + normal * START, at - normal * 3.0, 1 << 20, skip)
			var hit := space.intersect_ray(query)
			var gap := 99.0 if hit.is_empty() else (at - (hit["position"] as Vector3)).dot(normal)
			if gap > max_gap:
				loose += 1
			elif gap < -0.001:
				buried += 1
			else:
				on += 1
				gaps = maxf(gaps, gap)
			if not hit.is_empty():
				var owner_name := "%s@%.2f" % [_owners[hit["collider"]].name, gap]
				behind[owner_name] = behind.get(owner_name, 0) + 1
	var total := maxi(on + loose + buried, 1)
	_checked += 1
	var state := "ok"
	var flat_on_floor := absf(normal.y) > 0.9
	var coverable := flat_on_floor or what in ["poster", "leak", "rust_streak", "dirt", "scorch"]
	if float(loose) / total > (MAX_LOOSE if texture or node.has_meta("wall_art") else MAX_LOOSE_LABEL):
		state = "FLOATING"
	elif not coverable and float(buried) / total > MAX_BURIED:
		state = "BURIED"
	if state != "ok":
		_bad += 1
	if state != "ok" or _list_all:
		print("%-8s loose %3d%% buried %3d%%  %-28s %s at %.2v facing %.1v  %s  behind: %s" % [state, loose * 100 / total, buried * 100 / total, what, area.size, xform.origin, normal, _scene_root.get_path_to(node), behind])


func _alpha(texture: Texture2D, uv: Vector2) -> float:
	if not _images.has(texture):
		var image := texture.get_image()
		if image.is_compressed():
			image.decompress()
		_images[texture] = image
	var image: Image = _images[texture]
	return image.get_pixel(int(uv.x * image.get_width()), int(uv.y * image.get_height())).a
