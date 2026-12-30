class_name BodyArmour
extends RefCounted
## Armour worn over the survivor's own clothes: RuneTech's vests, which bend
## with the back, and helmet, which sits on the head. The models are with the
## guns (Weapons.mesh, tools/weapons/runetech.py); the vests are cut to the
## survivor's sweater in his rest pose, so here they only need tying to the
## spine.

const VESTS: Array[String] = ["padded_vest", "plate_vest", "site_plate"]
const HELMET := "ballistic_helmet"
## The middle of the skull in the rest pose (the helmet's origin).
const SKULL := Vector3(0.0, 1.772, 0.055)
const HEAD_BONES: Array[String] = ["head", "Head"]
const SPINE: Array[String] = ["spine_01", "spine_02", "spine_03"]
## How far a flashlight clipped to the chest has to come out to clear them (m).
const VEST_DEPTH := 0.045

static var _tied := {}  # item id -> ArrayMesh with the spine's weights


static func is_vest(id: String) -> bool:
	return Tailoring.base(id) in VESTS


## The vest on this skeleton, or null if it hasn't the bones for one. Add it
## as a child of the skeleton.
static func make_vest(id: String, skeleton: Skeleton3D) -> MeshInstance3D:
	for bone in SPINE:
		if skeleton.find_bone(bone) == -1:
			return null
	if not _tied.has(id):
		_tied[id] = _tie(Weapons.mesh(Tailoring.base(id)), skeleton)
	var vest := MeshInstance3D.new()
	vest.mesh = _tied[id]
	vest.skin = skeleton.create_skin_from_rest_transforms()
	return vest


## The helmet, placed for a BoneAttachment3D on the head.
static func make_helmet(skeleton: Skeleton3D) -> Node3D:
	var helmet := Node3D.new()
	helmet.name = "Helmet"
	var shell := MeshInstance3D.new()
	shell.mesh = Weapons.mesh(HELMET)
	helmet.add_child(shell)
	for bone in HEAD_BONES:
		var index := skeleton.find_bone(bone) if skeleton else -1
		if index != -1:
			shell.transform = skeleton.get_bone_global_rest(index).affine_inverse() * Transform3D(Basis.IDENTITY, SKULL)
			break
	return helmet


## The mesh with each point hung between the two spine bones nearest its height.
static func _tie(source: Mesh, skeleton: Skeleton3D) -> ArrayMesh:
	var bones := PackedInt32Array()
	var heights := PackedFloat32Array()
	for bone in SPINE:
		var index := skeleton.find_bone(bone)
		bones.append(index)
		heights.append(skeleton.get_bone_global_rest(index).origin.y)
	var tied := ArrayMesh.new()
	for surface in source.get_surface_count():
		var arrays := source.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var which := PackedInt32Array()
		var weights := PackedFloat32Array()
		which.resize(points.size() * 4)
		weights.resize(points.size() * 4)
		for i in points.size():
			# Each bone has hold of what's halfway up to the next.
			var y := points[i].y
			var lower := 0 if y < (heights[1] + heights[2]) / 2.0 else 1
			var from := (heights[lower] + heights[lower + 1]) / 2.0
			var share := smoothstep(from, from + (heights[lower + 1] - heights[lower]), y)
			which[i * 4] = bones[lower]
			which[i * 4 + 1] = bones[lower + 1]
			weights[i * 4] = 1.0 - share
			weights[i * 4 + 1] = share
		arrays[Mesh.ARRAY_BONES] = which
		arrays[Mesh.ARRAY_WEIGHTS] = weights
		tied.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		tied.surface_set_material(surface, source.surface_get_material(surface))
	return tied
