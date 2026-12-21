class_name SecurityArmour
extends RefCounted
## Heavy corporate security plate for the Wesland guards: thick orange plate
## over a dark undersuit, and a full helmet with a smoked visor and a glowing
## sight slit.
##
## The plates are made from the wearer's own body, not stuck-on shapes: the
## body mesh is copied, cut into pieces by the bone each part of it follows
## (chest, belly, pauldrons, arm and leg plates, knee cops), smoothed, and
## lifted along its surface until it clears whatever clothes are over each
## spot (the undersuit, boots, gloves; see NpcOutfit), plus the plate's
## thickness. Each plate keeps the body's skinning, so it bends exactly as
## the body and clothes do and never cuts into them. The gaps between pieces
## show the undersuit, so it reads as segmented armour.
##
## The helmet is a dome shrink-wrapped round the head: in every direction out
## of the skull, as far as the head reaches plus a margin, smoothed, so it
## follows his skull without showing a nose or lips. It rides the head bone.
##
## Both are built once per source mesh and shared by every guard.

## Safety orange, scuffed and stained (the colour multiplies a grime scan).
const PLATE := Color(1.45, 0.62, 0.14)
## The dark rubberised trim: belt, collar, helmet rim.
const TRIM := Color(0.07, 0.07, 0.08)
const STEEL := Color(0.36, 0.36, 0.38)
const HAZARD := Color(0.95, 0.72, 0.1)
## The visor's sight glow.
const SIGHT := Color(1.0, 0.32, 0.08)
## Scan the plates are painted over (see GrimeMaterials).
const GRIME := "res://assets/kit/textures/concrete_wall_006/concrete_wall_006_diff.jpg"
## The wardrobe item the plates are cut from, and the body the helmet fits
## (and the arm plates are cut from, below the sleeves).
const SUIT := "survivor_male_worksuit01"
const BODY := "survivor_npcbody"

## Plates: [group, from, to, thickness (m), material]. A body triangle goes
## to the first plate of its group (the bone that moves it most) that it lies
## within. Limb groups measure along the bone (0 at the joint, 1 at the next
## one); trunk groups by height in metres. Anything else is left as
## undersuit showing between the plates. Thickness is how far the plate
## stands off the clothes under it.
const PLATES := [
	# Pauldron, riding high and thick over the shoulder, then the arm.
	["upperarm", -0.2, 0.42, 0.03, "plate"],
	["upperarm", 0.5, 0.9, 0.012, "plate"],
	["lowerarm", 0.06, 0.93, 0.012, "plate"],
	["thigh", 0.06, 0.46, 0.014, "plate"],
	["thigh", 0.52, 0.9, 0.014, "plate"],
	# Knee cop, standing proud, then the greave down over the boot.
	["calf", -0.12, 0.1, 0.024, "dark"],
	["calf", 0.16, 0.82, 0.014, "plate"],
	# Trunk, by height: breastplate, two belly bands, belt.
	["chest", 1.205, 9.0, 0.018, "plate"],
	["chest", 1.13, 1.18, 0.014, "plate"],
	["chest", 1.06, 1.115, 0.014, "plate"],
	["spine_01", 1.13, 1.18, 0.014, "plate"],
	["spine_01", 1.06, 1.115, 0.014, "plate"],
	["spine_01", 0.96, 1.045, 0.016, "trim"],
	["pelvis", 0.96, 1.045, 0.016, "trim"],
	# A rubber neck seal up into the helmet.
	["neck", 0.0, 9.0, 0.014, "trim"],
]
## Smoothing passes over each plate (see _relax).
const RELAX_PASSES := 12
## Clothes closer to the body than this sideways count as under a point.
const CLOTH_REACH := 0.045
## Size of the grid cells clothes are sorted into to find them quickly.
const CLOTH_CELL := 0.05
## Limb bones (no side), each with the joint it runs towards.
const LIMBS := {"upperarm": "lowerarm", "lowerarm": "hand", "thigh": "calf", "calf": "foot"}
## Trunk bones and the plate group each belongs to. (The head is under the
## helmet, built separately.)
const TRUNK := {"spine_02": "chest", "spine_03": "chest", "spine_01": "spine_01", "pelvis": "pelvis", "neck_01": "neck"}

## Helmet: centre of the skull in rest pose, how far it stands off the head,
## and its grid (rings from the crown down, segments round).
const SKULL := Vector3(0.0, 1.735, 0.025)
const HELMET_MARGIN := 0.022
const HELMET_RINGS := 40
const HELMET_SEGMENTS := 72
## How far down the helmet comes, in degrees from the crown.
const HELMET_REACH := 122.0
## The visor band and sight slit: degrees from the crown, and how far round
## from the front either way.
const VISOR_TOP := 72.0
const VISOR_BOTTOM := 96.0
const VISOR_WIDTH := 78.0
const SLIT_TOP := 83.0
const SLIT_BOTTOM := 85.5
const SLIT_WIDTH := 52.0

## Source mesh instance id -> built mesh, shared by every guard.
static var _plates_cache := {}
static var _helmet_cache := {}
static var _materials := {}


## Armours a dressed CharacterModel (its outfit must include the suit).
## `stencil` is printed on the chest.
static func apply(model: CharacterModel, stencil := "WESLAND") -> void:
	var skeleton := model.get_skeleton()
	if skeleton == null:
		return
	var suit := skeleton.get_node_or_null(SUIT) as MeshInstance3D
	var body := skeleton.get_node_or_null(BODY) as MeshInstance3D
	if suit == null or body == null:
		push_warning("SecurityArmour: dress him in male_worksuit01 first")
		return
	var plates := MeshInstance3D.new()
	plates.name = "ArmourPlates"
	plates.mesh = _plates_for(suit, skeleton)
	plates.skin = suit.skin
	skeleton.add_child(plates)
	plates.skeleton = plates.get_path_to(skeleton)

	var chest := _chest_front(plates.mesh as ArrayMesh)
	var trim := _material("trim")
	var steel := _metal(STEEL)
	_fix(skeleton, "head", [
		_mesh(_helmet_for(body, skeleton), Vector3.ZERO, Vector3.ZERO),
		# A short antenna off the left side.
		_cylinder(steel, 0.004, 0.004, 0.15, Vector3(0.13, 1.83, -0.04), Vector3(-12.0, 0.0, -8.0)),
	])
	_fix(skeleton, "spine_03", [
		_stencil(stencil, Vector3(0.0, 1.42, chest.y + 0.004), chest.x),
		_box(_flat(HAZARD), Vector3(0.18, 0.025, 0.01), Vector3(0.0, 1.3, chest.z + 0.002), Vector3(chest.x, 0.0, 0.0)),
		# Power pack on the back, with two cooling fins and a status lamp.
		_box(trim, Vector3(0.28, 0.3, 0.1), Vector3(0.0, 1.33, -0.17), Vector3(4.0, 0.0, 0.0)),
		_box(_material("plate"), Vector3(0.3, 0.07, 0.11), Vector3(0.0, 1.45, -0.175), Vector3(4.0, 0.0, 0.0)),
		_box(steel, Vector3(0.025, 0.2, 0.04), Vector3(-0.08, 1.31, -0.235), Vector3(4.0, 0.0, 0.0)),
		_box(steel, Vector3(0.025, 0.2, 0.04), Vector3(0.08, 1.31, -0.235), Vector3(4.0, 0.0, 0.0)),
		_box(_glow(HAZARD, 1.5), Vector3(0.05, 0.02, 0.01), Vector3(0.0, 1.22, -0.223), Vector3(4.0, 0.0, 0.0)),
	])
	# Shock maul hung on the right hip, head down, and a pouch on the left.
	_fix(skeleton, "pelvis", [
		_cylinder(trim, 0.018, 0.018, 0.42, Vector3(-0.235, 0.84, 0.03), Vector3(0.0, 0.0, -5.0)),
		_cylinder(steel, 0.04, 0.04, 0.11, Vector3(-0.241, 0.64, 0.03), Vector3(0.0, 0.0, -5.0)),
		_cylinder(_glow(Color(0.4, 0.7, 1.0), 2.0), 0.03, 0.03, 0.02, Vector3(-0.244, 0.58, 0.03), Vector3(0.0, 0.0, -5.0)),
		_box(trim, Vector3(0.07, 0.09, 0.05), Vector3(0.16, 0.99, 0.1), Vector3(0.0, 30.0, 0.0)),
	])


# --- Plates ------------------------------------------------------------------

static func _plates_for(suit: MeshInstance3D, skeleton: Skeleton3D) -> ArrayMesh:
	var key := suit.mesh.get_instance_id()
	if not _plates_cache.has(key):
		# The whole body, before NpcOutfit cut away the skin under the clothes.
		var body: ArrayMesh = NpcOutfit._meshes.get(NpcOutfit.BODY)
		if body == null:
			return ArrayMesh.new()
		var by_material := {}
		_cut_plates(by_material, body, NpcOutfit._skins[NpcOutfit.BODY], skeleton, PLATES, _cloth_grid(skeleton))
		var flags: int = body.surface_get_format(0) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		_plates_cache[key] = _plates_mesh(by_material, flags)
	return _plates_cache[key]


## Cuts `plates` out of `source` and adds them to `by_material` (material ->
## [vertices, normals, bones, weights, indices]).
static func _cut_plates(by_material: Dictionary, source: ArrayMesh, skin: Skin, skeleton: Skeleton3D, plates: Array, cloth: Dictionary) -> void:
	var arrays := source.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var per_vertex := bones.size() / verts.size()
	var point_of := _weld(verts)
	var normals := _smooth_normals(verts, indices, point_of)
	var bind_names := _bind_names(skin, skeleton)
	var joints := {}
	for i in skeleton.get_bone_count():
		joints[skeleton.get_bone_name(i)] = skeleton.get_bone_global_rest(i).origin

	# Per plate: the body vertices it uses (old index -> new) and its triangles.
	var plate_maps: Array[Dictionary] = []
	var plate_tris: Array[PackedInt32Array] = []
	for p in plates.size():
		plate_maps.append({})
		plate_tris.append(PackedInt32Array())
	for t in range(0, indices.size(), 3):
		var tri: Array[int] = [indices[t], indices[t + 1], indices[t + 2]]
		# The bone that moves this triangle most.
		var pull := {}
		for v in tri:
			for k in per_vertex:
				var w := weights[v * per_vertex + k]
				if w > 0.0:
					var bone_name: String = bind_names[bones[v * per_vertex + k]]
					pull[bone_name] = float(pull.get(bone_name, 0.0)) + w
		var top := ""
		for bone_name: String in pull:
			if top == "" or pull[bone_name] > pull[top]:
				top = bone_name
		var centre: Vector3 = (verts[tri[0]] + verts[tri[1]] + verts[tri[2]]) / 3.0
		var group := ""
		var along := 0.0
		var base := top.trim_suffix("_l").trim_suffix("_r")
		if base == "clavicle":
			# Out at the shoulder it's under the pauldron, else the chest.
			group = "upperarm" if absf(centre.x) > 0.13 else "chest"
			along = -0.1 if group == "upperarm" else centre.y
		elif LIMBS.has(base):
			var side := top.substr(base.length())
			var a: Vector3 = joints.get(top, Vector3.ZERO)
			var b: Vector3 = joints.get(str(LIMBS[base]) + side, a + Vector3.DOWN)
			group = base
			along = (centre - a).dot(b - a) / (b - a).length_squared()
		elif TRUNK.has(top):
			group = TRUNK[top]
			along = centre.y if group != "neck" else 0.5
		if group == "":
			continue
		for p in plates.size():
			var plate: Array = plates[p]
			if plate[0] == group and along >= plate[1] and along < plate[2]:
				for v in tri:
					if not plate_maps[p].has(v):
						plate_maps[p][v] = plate_maps[p].size()
					plate_tris[p].append(plate_maps[p][v])
				break

	# One surface per material, each plate pushed out by its own offset.
	for p in plates.size():
		if plate_tris[p].is_empty():
			continue
		var material: String = plates[p][4]
		if not by_material.has(material):
			by_material[material] = [PackedVector3Array(), PackedVector3Array(), PackedInt32Array(), PackedFloat32Array(), PackedInt32Array()]
		var out: Array = by_material[material]
		var out_verts: PackedVector3Array = out[0]
		var out_normals: PackedVector3Array = out[1]
		var out_bones: PackedInt32Array = out[2]
		var out_weights: PackedFloat32Array = out[3]
		var out_indices: PackedInt32Array = out[4]
		var start := out_verts.size()
		var order := PackedInt32Array()
		order.resize(plate_maps[p].size())
		for v: int in plate_maps[p]:
			order[plate_maps[p][v]] = v
		plate_tris[p] = _main_pieces(order, plate_tris[p], point_of)
		var offset: float = plates[p][3]
		# Lift each point clear of the clothes, then smooth the lot.
		var clear := {}
		var lifted := {}
		for v in order:
			var point := point_of[v]
			if not clear.has(point):
				clear[point] = _cloth_height(cloth, verts[v], normals[v])
				lifted[point] = verts[v] + normals[v] * (float(clear[point]) + offset)
		var relaxed := _relax(lifted, order, plate_tris[p], point_of)
		for v in order:
			# Never let the smoothing sink it back into the clothes.
			var moved: Vector3 = relaxed[point_of[v]]
			var height := (moved - verts[v]).dot(normals[v])
			var lowest := float(clear[point_of[v]]) + 0.006
			out_verts.append(moved + normals[v] * maxf(lowest - height, 0.0))
			out_normals.append(normals[v])
			for k in per_vertex:
				out_bones.append(bones[v * per_vertex + k])
				out_weights.append(weights[v * per_vertex + k])
		for index in plate_tris[p]:
			out_indices.append(start + index)
		by_material[material] = [out_verts, out_normals, out_bones, out_weights, out_indices]


static func _plates_mesh(by_material: Dictionary, flags: int) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for material: String in by_material:
		var out: Array = by_material[material]
		var surface := []
		surface.resize(Mesh.ARRAY_MAX)
		surface[Mesh.ARRAY_VERTEX] = out[0]
		# Shade the relaxed shape, not the cloth it came from.
		surface[Mesh.ARRAY_NORMAL] = _smooth_normals(out[0], out[4], _weld(out[0]))
		surface[Mesh.ARRAY_BONES] = out[2]
		surface[Mesh.ARRAY_WEIGHTS] = out[3]
		surface[Mesh.ARRAY_INDEX] = out[4]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface, [], {}, flags)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _material(material))
	return mesh


## Every vertex of the clothes he has on (rest pose), sorted into a grid of
## CLOTH_CELL cubes: cell -> PackedVector3Array.
static func _cloth_grid(skeleton: Skeleton3D) -> Dictionary:
	var grid := {}
	for node in skeleton.get_children():
		var worn := node as MeshInstance3D
		if worn == null or worn.mesh == null or not worn.visible:
			continue
		if NpcOutfit.slot_of(str(worn.name).trim_prefix(NpcOutfit.PREFIX)) == "":
			continue  # The body, or a part of the head.
		for s in worn.mesh.get_surface_count():
			for v: Vector3 in worn.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				var cell := Vector3i((v / CLOTH_CELL).floor())
				var in_cell: PackedVector3Array = grid.get(cell, PackedVector3Array())
				in_cell.append(v)
				grid[cell] = in_cell
	return grid


## How far out along `normal` the clothes reach over body point `at` (0 if
## it's bare).
static func _cloth_height(grid: Dictionary, at: Vector3, normal: Vector3) -> float:
	var height := 0.0
	var cell := Vector3i((at / CLOTH_CELL).floor())
	for x in range(-1, 2):
		for y in range(-1, 2):
			for z in range(-1, 2):
				var near: PackedVector3Array = grid.get(cell + Vector3i(x, y, z), PackedVector3Array())
				for v in near:
					var d := v - at
					var out := d.dot(normal)
					if out > height and d.length_squared() - out * out < CLOTH_REACH * CLOTH_REACH:
						height = out
	return minf(height, 0.07)


## The plate's triangles without the small loose pieces of the suit that
## lie on top of it (pockets, buckles, strap ends): they'd stand out as lumps
## or flicker against the plate. Keeps every piece at least a quarter the
## size of the biggest (so both legs, both arms).
static func _main_pieces(order: PackedInt32Array, tris: PackedInt32Array, point_of: PackedInt32Array) -> PackedInt32Array:
	var parent := {}
	for v in order:
		parent[point_of[v]] = point_of[v]
	for t in range(0, tris.size(), 3):
		var a := _root(parent, point_of[order[tris[t]]])
		for k in [1, 2]:
			var b := _root(parent, point_of[order[tris[t + k]]])
			if a != b:
				parent[b] = a
	var sizes := {}
	for point: int in parent:
		var root := _root(parent, point)
		sizes[root] = int(sizes.get(root, 0)) + 1
	var biggest := 0
	for root: int in sizes:
		biggest = maxi(biggest, sizes[root])
	var kept := PackedInt32Array()
	for t in range(0, tris.size(), 3):
		if sizes[_root(parent, point_of[order[tris[t]]])] * 4 >= biggest:
			kept.append_array([tris[t], tris[t + 1], tris[t + 2]])
	return kept


static func _root(parent: Dictionary, point: int) -> int:
	while parent[point] != point:
		parent[point] = parent[parent[point]]
		point = parent[point]
	return point


## Smooths one plate so it reads as a moulded shell: cloth folds, straps and
## buckles are ironed out of its surface, and its cut edge (ragged, as whole
## triangles were picked) is straightened. Returns point -> new position.
## `start` is point -> position; `order` lists the plate's vertices and
## `tris` indexes into it.
static func _relax(start: Dictionary, order: PackedInt32Array, tris: PackedInt32Array, point_of: PackedInt32Array) -> Dictionary:
	var positions := start.duplicate()
	var edge_uses := {}
	var neighbours := {}
	for t in range(0, tris.size(), 3):
		for k in 3:
			var a := point_of[order[tris[t + k]]]
			var b := point_of[order[tris[t + (k + 1) % 3]]]
			if a == b:
				continue
			var edge := Vector2i(mini(a, b), maxi(a, b))
			edge_uses[edge] = int(edge_uses.get(edge, 0)) + 1
			for pair: Vector2i in [Vector2i(a, b), Vector2i(b, a)]:
				if not neighbours.has(pair.x):
					neighbours[pair.x] = {}
				neighbours[pair.x][pair.y] = true
	# Along the cut edge, points only follow the edge's own neighbours.
	var rim := {}
	for edge: Vector2i in edge_uses:
		if edge_uses[edge] == 1:
			for pair: Vector2i in [edge, Vector2i(edge.y, edge.x)]:
				if not rim.has(pair.x):
					rim[pair.x] = []
				rim[pair.x].append(pair.y)
	for pass_index in RELAX_PASSES:
		var next := positions.duplicate()
		for point: int in positions:
			var around: Array = rim[point] if rim.has(point) else (neighbours[point] as Dictionary).keys() if neighbours.has(point) else []
			if around.is_empty() or (rim.has(point) and around.size() != 2):
				continue
			var mean := Vector3.ZERO
			for other: int in around:
				mean += positions[other]
			next[point] = (positions[point] as Vector3).lerp(mean / around.size(), 0.5)
		positions = next
	return positions


## Each skin bind's bone name.
static func _bind_names(skin: Skin, skeleton: Skeleton3D) -> Array[String]:
	var names: Array[String] = []
	for b in skin.get_bind_count():
		var bind_name := str(skin.get_bind_name(b))
		if bind_name == "":
			bind_name = skeleton.get_bone_name(skin.get_bind_bone(b))
		names.append(bind_name)
	return names


## Which point each vertex is: UV seams split one point into several
## vertices, and they must move together or the plate tears open.
static func _weld(verts: PackedVector3Array) -> PackedInt32Array:
	var by_point := {}
	var point_of := PackedInt32Array()
	point_of.resize(verts.size())
	for v in verts.size():
		var point_key := Vector3i((verts[v] * 2000.0).round())
		if not by_point.has(point_key):
			by_point[point_key] = by_point.size()
		point_of[v] = by_point[point_key]
	return point_of


## Vertex normals averaged over every copy of a point.
static func _smooth_normals(verts: PackedVector3Array, indices: PackedInt32Array, point_of: PackedInt32Array) -> PackedVector3Array:
	var sums := PackedVector3Array()
	sums.resize(verts.size())
	for t in range(0, indices.size(), 3):
		var a := verts[indices[t]]
		# Front faces wind clockwise, so this way round points out.
		var face := (verts[indices[t + 2]] - a).cross(verts[indices[t + 1]] - a)
		for k in 3:
			sums[point_of[indices[t + k]]] += face
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	for v in verts.size():
		normals[v] = sums[point_of[v]].normalized()
	return normals


## The breastplate's front down the middle: (tilt in degrees, z at the
## stencil's height, z at the hazard stripe's height).
static func _chest_front(plates: ArrayMesh) -> Vector3:
	var high := -1.0
	var low := -1.0
	for s in plates.get_surface_count():
		var verts: PackedVector3Array = plates.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
		for v in verts:
			if absf(v.x) < 0.03:
				if absf(v.y - 1.42) < 0.02:
					high = maxf(high, v.z)
				elif absf(v.y - 1.3) < 0.02:
					low = maxf(low, v.z)
	if high < 0.0 or low < 0.0:
		return Vector3(0.0, 0.17, 0.17)
	return Vector3(rad_to_deg(atan2(high - low, 0.12)), high, low)


# --- Helmet ------------------------------------------------------------------

## Fitted to the wardrobe's shared body, so every guard shares one helmet.
static func _helmet_for(body: MeshInstance3D, skeleton: Skeleton3D) -> ArrayMesh:
	var source: ArrayMesh = NpcOutfit._meshes.get(NpcOutfit.BODY, body.mesh)
	var key := source.get_instance_id()
	if not _helmet_cache.has(key):
		_helmet_cache[key] = _build_helmet(source, body.skin, skeleton)
	return _helmet_cache[key]


## A dome over the head: how far the head reaches in each direction from
## SKULL, binned on the helmet's own grid, gaps filled, smoothed, plus the
## margin.
static func _build_helmet(source: ArrayMesh, skin: Skin, skeleton: Skeleton3D) -> ArrayMesh:
	var arrays := source.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var per_vertex := bones.size() / verts.size()
	var bind_names := _bind_names(skin, skeleton)
	var rings := HELMET_RINGS + 1
	var segments := HELMET_SEGMENTS
	var max_theta := deg_to_rad(HELMET_REACH)
	var reach := PackedFloat32Array()
	reach.resize(rings * segments)
	for v in verts.size():
		var on_head := 0.0
		for k in per_vertex:
			if bind_names[bones[v * per_vertex + k]] in ["head", "neck_01"]:
				on_head += weights[v * per_vertex + k]
		if on_head < 0.5:
			continue
		var d := verts[v] - SKULL
		var r := d.length()
		var theta := acos(clampf(d.y / r, -1.0, 1.0))
		if theta > max_theta + 0.1:
			continue
		var cell := _cell(theta / max_theta * HELMET_RINGS, atan2(d.x, d.z) / TAU * segments, segments)
		reach[cell] = maxf(reach[cell], r)
	# Fill directions nothing reached from their neighbours.
	for pass_index in 60:
		var filled := reach.duplicate()
		var empty := 0
		for cell in reach.size():
			if reach[cell] > 0.0:
				continue
			empty += 1
			var total := 0.0
			var count := 0
			for n in _neighbours(cell, rings, segments, 1):
				if reach[n] > 0.0:
					total += reach[n]
					count += 1
			if count > 0:
				filled[cell] = total / count
		reach = filled
		if empty == 0:
			break
	# Smooth it, never letting a direction sink below the head it covers.
	var floor_reach := reach.duplicate()
	for pass_index in 8:
		var smoothed := reach.duplicate()
		for cell in reach.size():
			var total := reach[cell] * 2.0
			var count := 2.0
			for n in _neighbours(cell, rings, segments, 2):
				total += reach[n]
				count += 1.0
			smoothed[cell] = maxf(total / count, floor_reach[cell])
		reach = smoothed
	var crown := 0.0
	for segment in segments:
		crown = maxf(crown, reach[segment])

	var points := PackedVector3Array()
	points.resize(rings * (segments + 1))
	for ring in rings:
		var theta := float(ring) / HELMET_RINGS * max_theta
		for segment in segments + 1:
			var phi := float(segment) / segments * TAU
			var r := (crown if ring == 0 else reach[ring * segments + segment % segments]) + HELMET_MARGIN
			points[ring * (segments + 1) + segment] = SKULL + Vector3(sin(theta) * sin(phi), cos(theta), sin(theta) * cos(phi)) * r
	var tools := {}
	for part: String in ["plate", "visor", "slit", "trim"]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_smooth_group(0)
		tools[part] = tool
	for ring in HELMET_RINGS:
		var theta := rad_to_deg((ring + 0.5) / HELMET_RINGS * max_theta)
		for segment in segments:
			var phi := absf(wrapf(rad_to_deg((segment + 0.5) / segments * TAU), -180.0, 180.0))
			var part := "plate"
			if theta > SLIT_TOP and theta < SLIT_BOTTOM and phi < SLIT_WIDTH:
				part = "slit"
			elif theta > VISOR_TOP and theta < VISOR_BOTTOM and phi < VISOR_WIDTH:
				part = "visor"
			elif theta > VISOR_BOTTOM + 4.0 and phi < 32.0:
				part = "trim"  # The jaw guard's breathing grille.
			elif theta > HELMET_REACH - 6.0 or (phi < 3.0 and theta < VISOR_TOP - 8.0):
				part = "trim"  # Rubber rim round the bottom, and a crest ridge.
			var a := ring * (segments + 1) + segment
			var b := a + 1
			var c := a + segments + 1
			var d := c + 1
			var tool: SurfaceTool = tools[part]
			for index: int in [a, b, c, b, d, c]:
				tool.add_vertex(points[index])
	var mesh := ArrayMesh.new()
	for part: String in tools:
		var tool: SurfaceTool = tools[part]
		tool.index()
		tool.generate_normals()
		var surface := tool.commit_to_arrays()
		if (surface[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
			continue
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _material(part))
	return mesh


## Grid cell for a (ring, segment) position, rounded; segments wrap round.
static func _cell(ring: float, segment: float, segments: int) -> int:
	return clampi(roundi(ring), 0, HELMET_RINGS) * segments + posmod(roundi(segment), segments)


## Cells next to `cell`: up and down a ring, and `reach` segments either way.
static func _neighbours(cell: int, rings: int, segments: int, reach: int) -> PackedInt32Array:
	var ring := cell / segments
	var segment := cell % segments
	var out := PackedInt32Array()
	if ring > 0:
		out.append(cell - segments)
	if ring < rings - 1:
		out.append(cell + segments)
	for step in range(1, reach + 1):
		out.append(ring * segments + posmod(segment + step, segments))
		out.append(ring * segments + posmod(segment - step, segments))
	return out


# --- Materials and parts -----------------------------------------------------

## Shared materials by name: plate, dark, trim, visor, slit.
static func _material(kind: String) -> StandardMaterial3D:
	if _materials.has(kind):
		return _materials[kind]
	var material := StandardMaterial3D.new()
	match kind:
		"plate", "dark":
			# Painted plate, grimy: a stained concrete scan tinted orange.
			material.albedo_color = PLATE if kind == "plate" else PLATE.darkened(0.3)
			material.albedo_texture = load(GRIME)
			material.uv1_triplanar = true
			material.uv1_scale = Vector3.ONE * 1.5
			material.roughness = 0.62
			material.metallic = 0.1
			# The plates are one surface thick; this shows their inside at the edges.
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
		"trim":
			material.albedo_color = TRIM
			material.roughness = 0.8
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
		"visor":
			# Smoked, glossy and nearly black, with a faint amber sheen.
			material.albedo_color = Color(0.03, 0.03, 0.035)
			material.metallic = 0.6
			material.roughness = 0.06
			material.emission_enabled = true
			material.emission = Color(0.25, 0.08, 0.02)
			material.emission_energy_multiplier = 0.4
		"slit":
			material.albedo_color = SIGHT
			material.emission_enabled = true
			material.emission = SIGHT
			material.emission_energy_multiplier = 3.0
	_materials[kind] = material
	return material


static func _flat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.75
	return material


static func _metal(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.8
	material.roughness = 0.35
	return material


static func _glow(color: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material


## Fixes `parts`, placed in rest-pose space, to a bone (like NpcGear.attach).
static func _fix(skeleton: Skeleton3D, bone_name: String, parts: Array) -> void:
	var bone := skeleton.find_bone(bone_name)
	if bone == -1:
		return
	var attachment := BoneAttachment3D.new()
	attachment.name = "Armour" + bone_name.to_pascal_case()
	attachment.bone_name = bone_name
	skeleton.add_child(attachment)
	var holder := Node3D.new()
	holder.transform = skeleton.get_bone_global_rest(bone).affine_inverse()
	attachment.add_child(holder)
	for part: Node3D in parts:
		holder.add_child(part)


## The company name in stencil letters, flat on the breastplate.
static func _stencil(text: String, pos: Vector3, tilt_deg: float) -> Label3D:
	var label := Label3D.new()
	label.name = "Stencil"
	label.text = text
	label.font_size = 40
	label.pixel_size = 0.0016
	label.outline_size = 0
	label.modulate = Color(0.06, 0.06, 0.06, 0.9)
	label.shaded = true
	label.double_sided = false
	label.position = pos
	label.rotation_degrees = Vector3(tilt_deg, 0.0, 0.0)
	return label


static func _mesh(mesh: Mesh, pos: Vector3, rotation_deg: Vector3, material: Material = null) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = pos
	instance.rotation_degrees = rotation_deg
	return instance


static func _box(material: Material, size: Vector3, pos: Vector3, rotation_deg: Vector3) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	return _mesh(box, pos, rotation_deg, material)


static func _cylinder(material: Material, top: float, bottom: float, height: float, pos: Vector3, rotation_deg: Vector3) -> MeshInstance3D:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = top
	cylinder.bottom_radius = bottom
	cylinder.height = height
	cylinder.radial_segments = 16
	cylinder.rings = 1
	return _mesh(cylinder, pos, rotation_deg, material)
