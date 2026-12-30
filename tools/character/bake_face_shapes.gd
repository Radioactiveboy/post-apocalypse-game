extends SceneTree
## Turns the face shapes written by extract_faces.py into
## assets/characters/face_shapes.res, keyed to the vertices of player.glb's and
## wardrobe.glb's meshes as Godot imported them (matched by rest position),
## along with the body vertices each wardrobe item hides (wardrobe_hides.json).
## godot --headless -s res://tools/character/bake_face_shapes.gd -- /tmp/faceshapes/
##
## With "add" after the folder it leaves what's baked alone and only adds the
## items in gymwear.glb, gear.glb and hair.glb (from extract_faces.py --wardrobe
## gymwear.json or hair.json).

const MODELS: Array[String] = ["res://assets/characters/player.glb", "res://assets/characters/wardrobe.glb"]
const ADDED: Array[String] = ["res://assets/characters/gymwear.glb", "res://assets/characters/gear.glb", "res://assets/characters/hair.glb"]
const WARDROBE_BODY := "survivor_npcbody"
const OUT := "res://assets/characters/face_shapes.res"
## Deltas below this (metres) are dropped.
const MIN_DELTA := 0.0003
## Body vertices past this are MakeHuman's helper shapes, not skin.
const SKIN_VERTICES := 13380
## player.glb meshes NPCs swap for wardrobe ones; no shapes needed.
const SKIP: Array[String] = ["survivor_body", "survivor_toigo_fisherman_sweater", "survivor_rehmanpolanski_viking_pants",
	"survivor_rehmanpolanski_viking_boots", "survivor_learning_mma_fighting_gloves"]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0] if args.size() > 0 else "/tmp/faceshapes/"
	var header: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("shapes.json")))
	var blob := FileAccess.get_file_as_bytes(dir.path_join("shapes.bin"))
	var data := {}
	var body_users := {}
	var nodes: Array[Node] = []
	var adding := "add" in args
	for model: String in ([MODELS[1]] + ADDED if adding else MODELS):
		if ResourceLoader.exists(model):
			for node in (load(model) as PackedScene).instantiate().find_children("*", "MeshInstance3D", true, false):
				if model == MODELS[0] and str(node.name) in SKIP:
					continue
				if adding and model == MODELS[1] and str(node.name) != WARDROBE_BODY:
					continue
				# The wardrobe body goes first: its items are keyed to it.
				if str(node.name) == WARDROBE_BODY:
					nodes.push_front(node)
				else:
					nodes.append(node)
	for node in nodes:
		var mi := node as MeshInstance3D
		var key := ""
		for part: String in header:
			if mi.name == "survivor_" + part or (key == "" and mi.name.ends_with(part)):
				key = part
		if key == "":
			print("skip ", mi.name)
			continue
		var entry: Dictionary = header[key]
		var source := _vectors(blob, int(entry["pos"]), int(entry["count"]))
		var grid := _grid(source)
		var surfaces := []
		for s in mi.mesh.get_surface_count():
			var verts: PackedVector3Array = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			var matched := PackedInt32Array()
			matched.resize(verts.size())
			var worst := 0.0
			for i in verts.size():
				var found := _nearest(grid, source, verts[i], 24)
				matched[i] = found
				worst = maxf(worst, verts[i].distance_to(source[found]))
			print(mi.name, " surface ", s, ": ", verts.size(), " verts, worst matched ", worst)
			# Source vertex -> the imported vertices sitting on it.
			var users := {}
			for i in matched.size():
				if not users.has(matched[i]):
					users[matched[i]] = PackedInt32Array()
				users[matched[i]].append(i)
			if mi.name == WARDROBE_BODY and s == 0:
				body_users = _with_helpers(users, source)
				if adding:
					surfaces.clear()
					break
			if entry.has("ref") and str(mi.name).begins_with("survivor_") and not body_users.is_empty() and mi.owner != null and _from_wardrobe(mi):
				var ref_src := blob.slice(int(entry["ref"]["idx"]), int(entry["ref"]["idx"]) + int(entry["count"]) * 12).to_int32_array()
				var ref_w := blob.slice(int(entry["ref"]["w"]), int(entry["ref"]["w"]) + int(entry["count"]) * 12).to_float32_array()
				var ids := PackedInt32Array()
				var weights := PackedFloat32Array()
				ids.resize(verts.size() * 3)
				weights.resize(verts.size() * 3)
				for i in verts.size():
					for k in 3:
						var users_of: PackedInt32Array = body_users.get(ref_src[matched[i] * 3 + k], PackedInt32Array())
						ids[i * 3 + k] = users_of[0] if users_of.size() > 0 else 0
						weights[i * 3 + k] = ref_w[matched[i] * 3 + k] if users_of.size() > 0 else 0.0
				surfaces.append({"__ref": [ids, weights]})
				continue
			var shapes := {}
			for shape: String in entry["shapes"]:
				var is_body := shape.begins_with("body-")
				var sd: Dictionary = entry["shapes"][shape]
				var n := int(sd["n"])
				var idx := blob.slice(int(sd["idx"]), int(sd["idx"]) + n * 4).to_int32_array()
				var deltas := _vectors(blob, int(sd["d"]), n)
				var turns := _vectors(blob, int(sd["dn"]), n) if sd.has("dn") else PackedVector3Array()
				var out_n := PackedVector3Array()
				var out_idx := PackedInt32Array()
				var out_d := PackedVector3Array()
				for j in n:
					if deltas[j].length() < MIN_DELTA or not users.has(idx[j]):
						continue
					for v: int in users[idx[j]]:
						out_idx.append(v)
						out_d.append(deltas[j])
						if is_body:
							out_n.append(turns[j])
				if out_idx.size() > 0:
					# Bodies also turn the surface: how each normal changes.
					shapes[shape] = [out_idx, out_d, out_n] if is_body else [out_idx, out_d]
			surfaces.append(shapes)
		if not (adding and mi.name == WARDROBE_BODY):
			data[str(mi.name)] = surfaces
	var res := (load(OUT) as FaceShapes) if adding else FaceShapes.new()
	res.meshes.merge(data, true)
	var hides_path := dir.path_join("wardrobe_hides.json")
	if FileAccess.file_exists(hides_path):
		var hides: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(hides_path))
		for item: String in hides:
			var ids := PackedInt32Array()
			for v in hides[item]:
				if int(v) >= SKIN_VERTICES:
					continue
				for u: int in body_users.get(int(v), PackedInt32Array()):
					ids.append(u)
			res.hides[item] = ids
	if adding:
		_bare_wrists(res)
	print("save ", ResourceSaver.save(res, OUT, ResourceSaver.FLAG_COMPRESS))
	quit()


## MakeHuman fits clothes partly to helper shapes that aren't in the game's
## mesh (a tights and a skirt layer just off the skin). Each of those points
## follows the skin nearest to it instead.
func _with_helpers(users: Dictionary, source: PackedVector3Array) -> Dictionary:
	var skin := PackedVector3Array()
	var ids: Array = users.keys()
	for v: int in ids:
		skin.append(source[v])
	var grid := _grid(skin)
	var all := users.duplicate()
	for v in source.size():
		if not all.has(v):
			var near := _nearest(grid, skin, source[v], 24)
			if near >= 0:
				all[v] = users[ids[near]]
	return all


## The fighting gloves are open at the cuff and across the back of the wrist,
## so the skin has to carry on inside them, as far as the hand.
func _bare_wrists(res: FaceShapes) -> void:
	const GLOVES := "learning_mma_fighting_gloves"
	const WRIST := Vector3(0.525, 1.157, 0.22)
	const FOREARM := Vector3(0.504, -0.482, 0.717)
	var body: ArrayMesh = null
	for node in (load(MODELS[1]) as PackedScene).instantiate().find_children(WARDROBE_BODY, "MeshInstance3D", true, false):
		body = (node as MeshInstance3D).mesh
	var verts: PackedVector3Array = body.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var kept := PackedInt32Array()
	for v: int in res.hides[GLOVES]:
		if (Vector3(absf(verts[v].x), verts[v].y, verts[v].z) - WRIST).dot(FOREARM) > 0.012:
			kept.append(v)
	print("gloves hide ", kept.size(), " of ", res.hides[GLOVES].size())
	res.hides[GLOVES] = kept


func _vectors(blob: PackedByteArray, offset: int, count: int) -> PackedVector3Array:
	var f := blob.slice(offset, offset + count * 12).to_float32_array()
	var out := PackedVector3Array()
	out.resize(count)
	for i in count:
		out[i] = Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2])
	return out


const CELL := 0.01


func _grid(points: PackedVector3Array) -> Dictionary:
	var grid := {}
	for i in points.size():
		var c := Vector3i((points[i] / CELL).floor())
		if not grid.has(c):
			grid[c] = []
		grid[c].append(i)
	return grid


func _nearest(grid: Dictionary, points: PackedVector3Array, p: Vector3, reach := 4) -> int:
	var c := Vector3i((p / CELL).floor())
	var best := -1
	var best_d := INF
	for r in reach:
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				for z in range(-r, r + 1):
					if maxi(absi(x), maxi(absi(y), absi(z))) != r:
						continue
					for i: int in grid.get(c + Vector3i(x, y, z), []):
						var d := p.distance_squared_to(points[i])
						if d < best_d:
							best_d = d
							best = i
		if best >= 0:
			break
	return best


func _from_wardrobe(node: Node) -> bool:
	return node.owner.scene_file_path.get_file() in ["wardrobe.glb", "gymwear.glb", "gear.glb", "hair.glb"] or str(node.owner.name) in ["wardrobe", "gymwear", "gear", "hair"]
