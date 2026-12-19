extends SceneTree
## Turns the face shapes written by extract_faces.py into
## assets/characters/face_shapes.res, keyed to the vertices of player.glb's
## meshes as Godot imported them (matched by rest position).
## godot --headless -s res://tools/character/bake_face_shapes.gd -- /tmp/faceshapes/

const MODEL := "res://assets/characters/player.glb"
const OUT := "res://assets/characters/face_shapes.res"
## Deltas below this (metres) are dropped.
const MIN_DELTA := 0.0001


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0] if args.size() > 0 else "/tmp/faceshapes/"
	var header: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("shapes.json")))
	var blob := FileAccess.get_file_as_bytes(dir.path_join("shapes.bin"))
	var scene := (load(MODEL) as PackedScene).instantiate()
	var data := {}
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var key := ""
		for part: String in header:
			if mi.name.ends_with(part):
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
				var found := _nearest(grid, source, verts[i])
				matched[i] = found
				worst = maxf(worst, verts[i].distance_to(source[found]))
			print(mi.name, " surface ", s, ": ", verts.size(), " verts, worst matched ", worst)
			# Source vertex -> the imported vertices sitting on it.
			var users := {}
			for i in matched.size():
				if not users.has(matched[i]):
					users[matched[i]] = PackedInt32Array()
				users[matched[i]].append(i)
			var shapes := {}
			for shape: String in entry["shapes"]:
				var sd: Dictionary = entry["shapes"][shape]
				var n := int(sd["n"])
				var idx := blob.slice(int(sd["idx"]), int(sd["idx"]) + n * 4).to_int32_array()
				var deltas := _vectors(blob, int(sd["d"]), n)
				var out_idx := PackedInt32Array()
				var out_d := PackedVector3Array()
				for j in n:
					if deltas[j].length() < MIN_DELTA or not users.has(idx[j]):
						continue
					for v: int in users[idx[j]]:
						out_idx.append(v)
						out_d.append(deltas[j])
				if out_idx.size() > 0:
					shapes[shape] = [out_idx, out_d]
			surfaces.append(shapes)
		data[str(mi.name)] = surfaces
	var res := FaceShapes.new()
	res.meshes = data
	print("save ", ResourceSaver.save(res, OUT, ResourceSaver.FLAG_COMPRESS))
	quit()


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


func _nearest(grid: Dictionary, points: PackedVector3Array, p: Vector3) -> int:
	var c := Vector3i((p / CELL).floor())
	var best := -1
	var best_d := INF
	for r in 4:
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
