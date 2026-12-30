extends SceneTree
## Picks the points of BodyPoints off the wardrobe's full body. Run it again
## after rebuilding player.glb and wardrobe.glb:
##
##     godot --headless -s res://tools/character/bake_body_points.gd
##
## Prints where the features of the face are too, for Wounds.FACE.

const SAVE_AS := "res://assets/characters/wounds/body_points.res"
## One point to each cube this big (m), smaller on the head.
const APART := 0.03
const APART_HEAD := 0.017
const HEAD_FROM := 1.58


func _initialize() -> void:
	var root_node := (load(NpcOutfit.WARDROBE_PATH) as PackedScene).instantiate()
	var body := root_node.find_child("survivor_npcbody", true, false) as MeshInstance3D
	var skeleton := root_node.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var player := (load("res://assets/characters/player.glb") as PackedScene).instantiate()
	var theirs := player.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var arrays := body.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var points := BodyPoints.new()
	var taken := {}
	for v in vertices.size():
		var apart := APART_HEAD if vertices[v].y > HEAD_FROM else APART
		var cube := [Vector3i((vertices[v] / apart).floor()), apart]
		if taken.has(cube):
			continue
		taken[cube] = true
		points.at.append(vertices[v])
		points.out.append(normals[v].normalized())
		var order := [0, 1, 2, 3]
		order.sort_custom(func(a: int, b: int) -> bool: return weights[v * 4 + a] > weights[v * 4 + b])
		for i: int in order:
			var bind := bones[v * 4 + i]
			var bone_name := String(body.skin.get_bind_name(bind))
			if bone_name == "":
				bone_name = skeleton.get_bone_name(body.skin.get_bind_bone(bind))
			points.bones.append(theirs.find_bone(bone_name))
			points.weights.append(weights[v * 4 + i])
	print(points.at.size(), " points, ", error_string(ResourceSaver.save(points, SAVE_AS, ResourceSaver.FLAG_COMPRESS)))
	var nose := Vector3.ZERO
	for v in vertices:
		if v.y > 1.6 and v.z > nose.z:
			nose = v
	print("nose ", nose)
	for part: MeshInstance3D in player.find_children("*", "MeshInstance3D", true, false):
		var of := part.name.to_lower()
		if of.contains("eye") or of.contains("poly") or of.contains("teeth"):
			var box := part.mesh.get_aabb()
			print(part.name, " ", box.position, " to ", box.end)
	root_node.free()
	player.free()
	quit()
