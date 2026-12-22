class_name MoramiDress
extends RefCounted
## What Morami's pharmacists wear: a white lab coat to the knee over shirt
## and tie, a close white cap with the camellia on it, a surgical mask and a
## jade visor. Not much of a face left, which is how the company likes it.
##
## The coat's top half is the wardrobe suit's own jacket with a white texture
## (tools/morami/print.py), so it bends as the jacket does. Its skirt hangs
## from the hips, open at the front. Meant for somebody standing at a
## counter: the skirt doesn't follow the knees.

const COAT := "res://assets/characters/morami_coat.jpg"
const SUIT := "survivor_toigo_male_suit_3"
const CLOTH := Color(0.86, 0.9, 0.9)
## The skirt's rings from the waist down (rest pose, metres): height,
## half-width, how far out front and back.
const SKIRT: Array[Vector4] = [
	Vector4(1.0, 0.196, 0.196, 0.142),
	Vector4(0.93, 0.212, 0.194, 0.146),
	Vector4(0.86, 0.226, 0.194, 0.152),
	Vector4(0.72, 0.238, 0.2, 0.162),
	Vector4(0.52, 0.25, 0.206, 0.176),
]
const SKIRT_STEPS := 48
## How far round from the front the opening starts, at the waist and the hem.
const OPENING := Vector2(0.05, 0.3)


## Dresses `model`, which must already be in the suit.
static func apply(model: CharacterModel) -> void:
	var skeleton := model.get_skeleton()
	if skeleton == null:
		return
	var suit := skeleton.get_node_or_null(SUIT) as MeshInstance3D
	if suit:
		var white := (suit.mesh.surface_get_material(0) as BaseMaterial3D).duplicate() as BaseMaterial3D
		white.albedo_texture = load(COAT)
		white.albedo_color = Color.WHITE
		suit.set_surface_override_material(0, white)
	var skirt := MeshInstance3D.new()
	skirt.name = "CoatSkirt"
	skirt.mesh = _skirt_mesh()
	_fix(skeleton, "pelvis", [skirt])

	var cap := MeshInstance3D.new()
	cap.name = "Cap"
	cap.mesh = _cap_mesh()
	var badge := MeshBatch.new()
	MoramiKit.crest(badge, Transform3D(Basis(Vector3.RIGHT, -0.42), Vector3(0.0, 1.838, 0.172)), 0.019, MoramiKit.gold(), MoramiKit.gold(), MoramiKit.jade(2.0))
	var head := _fix(skeleton, "head", [cap])
	badge.build(head, "CapCrest", false)
	head.add_child(_visor(MoramiKit.glass(Color(0.1, 0.85, 0.65, 0.42)), 1.722, 1.79, 0.0))
	head.add_child(_visor(MoramiKit.jade(2.2), 1.788, 1.792, 0.001))
	head.add_child(_visor(MoramiKit.chrome(), 1.719, 1.723, 0.001))


## A curved strip across the eyes between two heights.
static func _visor(material: Material, low: float, high: float, lift: float) -> MeshInstance3D:
	const STEPS := 28
	const REACH := 1.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in STEPS + 1:
		var a := lerpf(-REACH, REACH, float(i) / STEPS)
		var out := Vector3(sin(a), 0.0, cos(a))
		for y: float in [low, high]:
			# Leaning in a touch at the bottom, over the mask.
			var r := 1.0 - (high - y) * 0.25
			st.set_normal(out)
			st.add_vertex(Vector3(out.x * (0.113 + lift) * r, y, 0.05 + out.z * (0.142 + lift) * r))
	for i in STEPS:
		for k: int in [0, 1, 2, 2, 1, 3]:
			st.add_index(i * 2 + k)
	var node := MeshInstance3D.new()
	node.name = "Visor"
	node.mesh = st.commit()
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## A close surgeon's cap: high on the brow, down to the nape behind, with a
## turned-up band round the edge.
static func _cap_mesh() -> ArrayMesh:
	const ROUND := 48
	const RINGS := 14
	const MIDDLE := Vector3(0.0, 1.785, 0.052)
	const SIZE := Vector3(0.106, 0.107, 0.124)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in RINGS + 1:
		for i in ROUND + 1:
			var a := TAU * i / ROUND
			var rim := lerpf(1.715, 1.8, 0.5 + 0.5 * cos(a))
			var band := rim + 0.022
			# The last three rings are the band: its fold, its face, its edge.
			var y := rim if ring >= RINGS - 1 else band
			var down := acos(clampf((y - MIDDLE.y) / SIZE.y, -1.0, 1.0))
			if ring < RINGS - 3:
				down *= float(ring) / (RINGS - 3)
			var out := 1.035 if ring == RINGS - 2 or ring == RINGS - 1 else 1.0
			st.set_smooth_group(0)
			st.add_vertex(MIDDLE + Vector3(sin(a) * sin(down) * SIZE.x * out, cos(down) * SIZE.y, cos(a) * sin(down) * SIZE.z * out))
	var row := ROUND + 1
	for ring in RINGS:
		for i in ROUND:
			var at := ring * row + i
			for index: int in [at, at + 1, at + row, at + row, at + 1, at + row + 1]:
				st.add_index(index)
	st.generate_normals()
	var material := _cloth()
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(material)
	return st.commit()


static func _skirt_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in SKIRT.size():
		var size := SKIRT[ring]
		var down := float(ring) / (SKIRT.size() - 1)
		var gap := lerpf(OPENING.x, OPENING.y, down * down)
		for i in SKIRT_STEPS + 1:
			var a := lerpf(gap, TAU - gap, float(i) / SKIRT_STEPS)
			# Soft folds, deeper toward the hem.
			var fold := 1.0 + 0.028 * down * sin(a * 9.0 + 0.7)
			var reach := size.z if cos(a) > 0.0 else size.w
			st.set_smooth_group(0)
			st.set_uv(Vector2(float(i) / SKIRT_STEPS, down))
			st.add_vertex(Vector3(sin(a) * size.y * fold, size.x, 0.0 + cos(a) * reach * fold))
	var row := SKIRT_STEPS + 1
	for ring in SKIRT.size() - 1:
		for i in SKIRT_STEPS:
			var at := ring * row + i
			for index: int in [at, at + 1, at + row, at + row, at + 1, at + row + 1]:
				st.add_index(index)
	st.generate_normals()
	var material := _cloth()
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(material)
	return st.commit()


static func _cloth() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = CLOTH
	material.roughness = 0.85
	return material


## Fixes `parts`, placed in the rest pose, to a bone; returns their holder.
static func _fix(skeleton: Skeleton3D, bone_name: String, parts: Array) -> Node3D:
	var attachment := BoneAttachment3D.new()
	attachment.bone_name = bone_name
	skeleton.add_child(attachment)
	var holder := Node3D.new()
	holder.transform = skeleton.get_bone_global_rest(skeleton.find_bone(bone_name)).affine_inverse()
	attachment.add_child(holder)
	for part: Node3D in parts:
		holder.add_child(part)
	return holder
