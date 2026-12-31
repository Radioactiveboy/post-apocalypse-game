extends SceneTree
## Checks that everything in the ground floor's maintenance tunnels
## (BackOfHouse) is fixed to something. Run it after changing them:
##
##     godot --headless --path . --script res://tools/world/check_tunnels.gd
##
## Every separate piece of the meshes has to touch the walls, floor or
## ceiling, or something that does, and both ends of every pipe, rod and
## conduit have to be up against something. Pieces are compared by their
## bounding boxes, so it can miss a gap beside something slanting, but it
## doesn't cry wolf. Takes a few seconds, as it only builds the tunnels.

## Gaps smaller than this can't be seen (m).
const TOUCH := 0.012
## A pipe's end can be this far into the open past what it's joined to.
const END_TOUCH := 0.03
## Shorter than this it's a fitting, not a run of pipe.
const RUN := 0.8
const CELL := 2.0
## The shops' back wall, which isn't built here.
const SHOP_WALL := BackOfHouse.CORRIDOR_START


class Piece:
	var name := ""
	var box := AABB()
	var fixed := false
	var ends: Array[Vector3] = []


var _pieces: Array[Piece] = []
var _grid := {}


func _initialize() -> void:
	var level := Megablock.new()
	level._hooks = Node3D.new()
	level.add_child(level._hooks)
	level._props = Node3D.new()
	level.add_child(level._props)
	level._back = BackOfHouse.new(level)
	for side in 4:
		var root_node := Node3D.new()
		root_node.name = "Side" + Megablock.SIDE_NAMES[side].capitalize()
		root_node.transform = Megablock.side_frame(side)
		level.add_child(root_node)
		for key in Megablock.ALLEY_SLOTS:
			if key.x == side:
				var cx := -Megablock.SHOP_FRONT + Megablock.SLOT_WIDTH * (key.y + 0.5)
				level._back.build_alley(root_node, side, cx)
				if Residents.has_corner(side, cx):
					# That side of it is the Residents' Association's to build.
					var wall := MeshBatch.new()
					var deep := SHOP_WALL - Megablock.SHOP_FRONT
					wall.box_at(MegablockKit.old_concrete(), Vector3(0.3, Megablock.CEILING, deep), Vector3(cx - BackOfHouse.ALLEY_HALF - 0.15, Megablock.CEILING / 2.0, Megablock.SHOP_FRONT + deep / 2.0))
					wall.build(root_node, "ResidentsWall")
				if key == Megablock.THUG_ALLEY:
					level._back.mark_turf(root_node, side, cx)
		level._build_back_of_house(root_node, side)
	_run.call_deferred(level)


func _run(level: Node3D) -> void:
	# (It's never put in the tree: its _ready would build the rest of the block.)
	for node in level.find_children("*", "MeshInstance3D", true, false):
		_take(node as MeshInstance3D, level)
	for i in _pieces.size():
		for cell in _cells(_pieces[i].box):
			if not _grid.has(cell):
				_grid[cell] = []
			_grid[cell].append(i)
	var held := {}
	var queue: Array[int] = []
	for i in _pieces.size():
		if _pieces[i].fixed:
			held[i] = true
			queue.append(i)
	while not queue.is_empty():
		var near := _pieces[queue.pop_back()].box.grow(TOUCH)
		for cell in _cells(near):
			for j: int in _grid.get(cell, []):
				if not held.has(j) and near.intersects(_pieces[j].box):
					held[j] = true
					queue.append(j)
	var bad := 0
	for i in _pieces.size():
		if not held.has(i):
			bad += 1
			print("LOOSE  %s at %.2v, size %.2v" % [_pieces[i].name, _pieces[i].box.get_center(), _pieces[i].box.size])
		for end in _pieces[i].ends:
			if not _stopped(end, i):
				bad += 1
				print("OPEN   %s ends in mid air at %.2v" % [_pieces[i].name, end])
	print("%d pieces checked, %d loose or open-ended" % [_pieces.size(), bad])
	level.free()
	quit(1 if bad else 0)


func _cells(box: AABB) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x in range(floori(box.position.x / CELL), floori(box.end.x / CELL) + 1):
		for z in range(floori(box.position.z / CELL), floori(box.end.z / CELL) + 1):
			cells.append(Vector2i(x, z))
	return cells


func _stopped(end: Vector3, piece: int) -> bool:
	if _on_shell(AABB(end, Vector3.ZERO).grow(END_TOUCH)):
		return true
	for cell in _cells(AABB(end, Vector3.ZERO).grow(END_TOUCH)):
		for j: int in _grid.get(cell, []):
			if j != piece and _pieces[j].box.grow(END_TOUCH).has_point(end):
				return true
	return false


## Whether it's touching the floor, the ceiling or the shops' back wall.
func _on_shell(box: AABB) -> bool:
	if box.position.y < 0.05 or box.end.y > Megablock.CEILING - 0.01:
		return true
	for side in 4:
		var local := Megablock.side_frame(side).affine_inverse() * box
		if local.position.z < SHOP_WALL + TOUCH and local.end.z > SHOP_WALL - 0.1 and absf(local.get_center().x) < Megablock.SHOP_FRONT and not _in_alley(side, local.get_center().x):
			return true
	return false


func _in_alley(side: int, x: float) -> bool:
	for key in Megablock.ALLEY_SLOTS:
		if key.x == side and absf(x + Megablock.SHOP_FRONT - Megablock.SLOT_WIDTH * (key.y + 0.5)) < BackOfHouse.ALLEY_HALF:
			return true
	return false


func _take(node: MeshInstance3D, level: Node3D) -> void:
	# Stains and posters are check_wall_art.gd's.
	if node.mesh == null or node.mesh is QuadMesh:
		return
	var place := node.transform
	var above := node.get_parent()
	while above != level:
		if above is Node3D:
			place = (above as Node3D).transform * place
		above = above.get_parent()
	var label := String(level.get_path_to(node))
	# A scan's one thing, however many bits it's modelled in.
	if not node.mesh is ArrayMesh or not node.mesh.resource_path.is_empty():
		_add(label, place * node.mesh.get_aabb(), false, [])
		return
	for surface in node.mesh.get_surface_count():
		_split(label, node.mesh, surface, place)


func _add(label: String, box: AABB, wall: bool, ends: Array[Vector3]) -> void:
	var piece := Piece.new()
	piece.name = label
	piece.box = box
	piece.fixed = wall or _on_shell(box)
	piece.ends = ends
	_pieces.append(piece)


## Sorts a surface's triangles into the separate boxes and rods it's made of.
func _split(label: String, mesh: Mesh, surface: int, place: Transform3D) -> void:
	var arrays := mesh.surface_get_arrays(surface)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var order := PackedInt32Array()
	if arrays[Mesh.ARRAY_INDEX] != null:
		order = arrays[Mesh.ARRAY_INDEX]
	else:
		order = PackedInt32Array(range(points.size()))
	var ids := {}
	var corners := PackedVector3Array()
	var parent := PackedInt32Array()
	var id_of := PackedInt32Array()
	for point in points:
		var key := Vector3i((point * 2000.0).round())
		if not ids.has(key):
			ids[key] = corners.size()
			parent.append(corners.size())
			corners.append(place * point)
		id_of.append(ids[key])
	for t in range(0, order.size(), 3):
		var a := _top(parent, id_of[order[t]])
		for k in 2:
			parent[_top(parent, id_of[order[t + 1 + k]])] = a
	var groups := {}
	for i in corners.size():
		var top := _top(parent, i)
		if not groups.has(top):
			groups[top] = PackedVector3Array()
		groups[top].append(corners[i])
	var material := mesh.surface_get_material(surface)
	var concrete := material is ShaderMaterial and material.has_meta(DrawDistance.UNLIT_SURFACE)
	for top: int in groups:
		var group: PackedVector3Array = groups[top]
		var box := AABB(group[0], Vector3.ZERO)
		for corner in group:
			box = box.expand(corner)
		_add(label, box, concrete and box.size.length() > 2.0, _ends_of(group, box))


## The two ends of an open-ended rod (MeshBatch.rod), or none if it's not one.
func _ends_of(group: PackedVector3Array, box: AABB) -> Array[Vector3]:
	var ends: Array[Vector3] = []
	if group.size() != MeshBatch.CYLINDER_SIDES * 2:
		return ends
	var axis := box.size.max_axis_index()
	if box.size[axis] < RUN or box.size[(axis + 1) % 3] > 0.7 or box.size[(axis + 2) % 3] > 0.7:
		return ends
	for low: bool in [true, false]:
		var middle := Vector3.ZERO
		var count := 0
		for corner in group:
			if (corner[axis] < box.get_center()[axis]) == low:
				middle += corner
				count += 1
		ends.append(middle / count)
	return ends


func _top(parent: PackedInt32Array, i: int) -> int:
	while parent[i] != i:
		i = parent[i]
	return i
