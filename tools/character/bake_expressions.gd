extends SceneTree
## Turns what extract_expressions.py wrote into
## assets/characters/face_expressions.res, keyed to the vertices of the meshes
## as Godot imported them. Run bake_face_shapes.gd first: beards and masks
## follow the skin by the weights it keeps.
## godot --headless --path . -s res://tools/character/bake_expressions.gd -- /tmp/expressions/

const OUT := "res://assets/characters/face_expressions.res"
const BODY := "survivor_npcbody"
const PLAYER := "res://assets/characters/player.glb"
const WARDROBE := "res://assets/characters/wardrobe.glb"
const WORN_IN: Array[String] = ["res://assets/characters/wardrobe.glb", "res://assets/characters/gymwear.glb", "res://assets/characters/gear.glb"]
## Parts of the face besides the skin.
const PARTS: Array[String] = ["eyebrow002", "eyelashes02", "high-poly", "teeth_base", "tongue01"]
## What's worn on the face and soft enough, or grown on it, to move with it.
const WORN: Array[String] = ["wdg_scruffy_beard", "rehmanpolanski_beard_viking", "rehmanpolanski_moustache_viking",
	"joepal_medical_mouth_protection", "balaclava", "ski_mask", "gear_face_rag"]
## Moves below this (metres) are dropped; for what's worn, below WORN_DELTA.
const MIN_DELTA := 0.00015
const WORN_DELTA := 0.0006
## Rounded to this, so they pack smaller.
const FINEST := 1.0 / 32768.0
const FINEST_TURN := 1.0 / 64.0

var _blob: PackedByteArray


func _init() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]
	var header: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("expressions.json")))
	_blob = FileAccess.get_file_as_bytes(dir.path_join("expressions.bin"))
	var out := FaceExpressions.new()
	var body := _mesh(WARDROBE, BODY)
	var whole := _shapes(header["body"], body, 0)
	_cut_skin(out, body, whole)
	for part in PARTS:
		var mesh := _mesh(PLAYER, "survivor_" + part)
		var surfaces := []
		for s in mesh.get_surface_count():
			surfaces.append(_shapes(header[part], mesh, s))
		out.meshes["survivor_" + part] = surfaces
	var eyes: Array = header["high-poly"]["eyes"]
	_find_lids(out, body, whole, Vector3(eyes[0][0], eyes[0][1], eyes[0][2]))
	out.eyes = (Vector3(eyes[0][0], eyes[0][1], eyes[0][2]) + Vector3(eyes[1][0], eyes[1][1], eyes[1][2])) / 2.0
	var refs := load("res://assets/characters/face_shapes.res") as FaceShapes
	for item in WORN:
		var surfaces := []
		for surface: Dictionary in refs.meshes["survivor_" + item]:
			surfaces.append(_followed(surface["__ref"], whole))
		out.meshes["survivor_" + item] = surfaces
	for mesh: String in out.meshes:
		var count := 0
		for surface: Dictionary in out.meshes[mesh]:
			for shape: String in surface:
				count += (surface[shape][0] as PackedInt32Array).size()
		print(mesh, ": ", out.meshes[mesh][0].size(), " shapes, ", count, " moves")
	print("skin ", out.skin.size(), " of ", body.surface_get_array_len(0), ", lids ", out.lids, " travel ", out.lid_travel, ", eyes ", out.eyes)
	print("save ", ResourceSaver.save(out, OUT, ResourceSaver.FLAG_COMPRESS))
	quit()


func _mesh(path: String, node: String) -> ArrayMesh:
	var root_node := (load(path) as PackedScene).instantiate()
	var mesh := (root_node.find_child(node, true, false) as MeshInstance3D).mesh as ArrayMesh
	root_node.free()
	return mesh


## {shape: [vertices, moves, turns]} for one imported surface, matched to the
## extracted mesh by rest position.
func _shapes(entry: Dictionary, mesh: ArrayMesh, surface: int) -> Dictionary:
	var source := _vectors(int(entry["pos"]), int(entry["count"]))
	var grid := {}
	for i in source.size():
		var cell := Vector3i((source[i] / 0.01).floor())
		if not grid.has(cell):
			grid[cell] = []
		grid[cell].append(i)
	var users := {}
	var verts: PackedVector3Array = mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
	var worst := 0.0
	for i in verts.size():
		var near := -1
		var least := INF
		var cell := Vector3i((verts[i] / 0.01).floor())
		for x in range(-1, 2):
			for y in range(-1, 2):
				for z in range(-1, 2):
					for j: int in grid.get(cell + Vector3i(x, y, z), []):
						var d := verts[i].distance_squared_to(source[j])
						if d < least:
							least = d
							near = j
		if near == -1:
			continue
		worst = maxf(worst, sqrt(least))
		if not users.has(near):
			users[near] = PackedInt32Array()
		users[near].append(i)
	print("matched ", verts.size(), " vertices, worst ", worst)
	var shapes := {}
	for shape: String in entry["shapes"]:
		var spec: Dictionary = entry["shapes"][shape]
		var n := int(spec["n"])
		var ids := _blob.slice(int(spec["idx"]), int(spec["idx"]) + n * 4).to_int32_array()
		var moves := _vectors(int(spec["d"]), n)
		var turns := _vectors(int(spec["dn"]), n) if spec.has("dn") else PackedVector3Array()
		var out := [PackedInt32Array(), PackedVector3Array(), PackedVector3Array()]
		for j in n:
			if moves[j].length() < MIN_DELTA:
				continue
			for v: int in users.get(ids[j], PackedInt32Array()):
				out[0].append(v)
				out[1].append(moves[j].snappedf(FINEST))
				if not turns.is_empty():
					out[2].append(turns[j].snappedf(FINEST_TURN))
		if not (out[0] as PackedInt32Array).is_empty():
			shapes[shape] = out
	return shapes


## Finds the patch of skin that ever moves and renumbers the shapes to it.
func _cut_skin(out: FaceExpressions, body: ArrayMesh, whole: Dictionary) -> void:
	var moves := {}
	for shape: String in whole:
		for v: int in whole[shape][0]:
			moves[v] = true
	var needed := {}
	var indices: PackedInt32Array = body.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	for t in range(0, indices.size(), 3):
		if moves.has(indices[t]) or moves.has(indices[t + 1]) or moves.has(indices[t + 2]):
			for k in 3:
				needed[indices[t + k]] = true
	var chosen: Array = needed.keys()
	chosen.sort()
	out.skin = PackedInt32Array(chosen)
	var place := {}
	for i in chosen.size():
		place[chosen[i]] = i
	var shapes := {}
	for shape: String in whole:
		var ids := PackedInt32Array()
		for v: int in whole[shape][0]:
			ids.append(place.get(v, 0))
		shapes[shape] = [ids, whole[shape][1], whole[shape][2]]
	out.meshes[BODY] = [shapes]


## Three places along each upper lid's edge and the lower one's below them, and
## how far a full blink brings the one down towards the other.
func _find_lids(out: FaceExpressions, body: ArrayMesh, whole: Dictionary, centre: Vector3) -> void:
	var verts: PackedVector3Array = body.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var ids: PackedInt32Array = whole["blink"][0]
	var moved := {}
	for j in ids.size():
		moved[ids[j]] = whole["blink"][1][j].y
	for along: float in [-0.006, 0.0, 0.006]:
		for side: float in [-1.0, 1.0]:
			var x := side * (absf(centre.x) + along)
			var upper := -1
			for v: int in moved:
				if absf(verts[v].x - x) < 0.0016 and moved[v] < -0.006 and verts[v].z > centre.z + 0.01 and (upper == -1 or verts[v].y < verts[upper].y):
					upper = v
			var lower := -1
			for v in verts.size():
				var down := verts[upper].y - verts[v].y
				if absf(verts[v].x - x) < 0.0016 and down > 0.003 and down < 0.014 and verts[v].z > centre.z + 0.011:
					if absf(moved.get(v, 0.0)) < 0.001 and (lower == -1 or verts[v].y > verts[lower].y):
						lower = v
			if lower == -1:
				continue
			out.lids.append(upper)
			out.lids.append(lower)
			out.lid_travel.append(moved.get(lower, 0.0) - moved[upper])
			print("lid ", verts[upper], " to ", verts[lower], ", shuts at ", (verts[upper].y - verts[lower].y) / out.lid_travel[-1])


## The same shapes for something that follows the skin (FaceShapes' "__ref").
func _followed(ref: Array, whole: Dictionary) -> Dictionary:
	var ids: PackedInt32Array = ref[0]
	var weights: PackedFloat32Array = ref[1]
	var shapes := {}
	for shape: String in whole:
		var moves := {}
		var turns := {}
		for j in (whole[shape][0] as PackedInt32Array).size():
			moves[whole[shape][0][j]] = whole[shape][1][j]
			turns[whole[shape][0][j]] = whole[shape][2][j]
		var out := [PackedInt32Array(), PackedVector3Array(), PackedVector3Array()]
		for v in ids.size() / 3:
			var move := Vector3.ZERO
			var turn := Vector3.ZERO
			for k in range(v * 3, v * 3 + 3):
				move += moves.get(ids[k], Vector3.ZERO) * weights[k]
				turn += turns.get(ids[k], Vector3.ZERO) * weights[k]
			if move.length() > WORN_DELTA:
				out[0].append(v)
				out[1].append(move.snappedf(FINEST))
				out[2].append(turn.snappedf(FINEST_TURN))
		if (out[0] as PackedInt32Array).size() > 8:
			shapes[shape] = out
	return shapes


func _vectors(offset: int, count: int) -> PackedVector3Array:
	var f := _blob.slice(offset, offset + count * 12).to_float32_array()
	var out := PackedVector3Array()
	out.resize(count)
	for i in count:
		out[i] = Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2])
	return out
