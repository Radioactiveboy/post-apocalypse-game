class_name ThugLook
extends RefCounted
## Turns the survivor model into a back-alley thug: shaved head, rags dyed
## darker and redder, a rag tied over the lower face and a scrap of sheet
## metal strapped to the left shoulder. The model's materials are shared with
## the player, so every change is a per-instance override.

## Material name part -> colour multiplied into the albedo.
const TINTS := {
	"sweater": Color(0.62, 0.36, 0.3),
	"pants": Color(0.55, 0.55, 0.6),
	"gloves": Color(0.45, 0.4, 0.38),
	"boots": Color(0.7, 0.66, 0.62),
	"body": Color(0.93, 0.86, 0.82),
}
## Meshes left off: the hair (he's shaved).
const HIDDEN_PARTS: Array[String] = ["short02"]
## Equipment slot -> the part of him that shows it (a mesh name part, or one
## of the pieces strapped on below), so stripping his body takes it off him.
const WORN_PARTS := {
	"face": "facerag",
	"torso": "sweater",
	"hands": "gloves",
	"legs": "pants",
	"feet": "boots",
	"back": "shoulderplate",
}
## What he has on: equipment slot -> item id (see Items).
const OUTFIT := {
	"face": "kings_rag",
	"torso": "stained_sweater",
	"hands": "knuckle_wraps",
	"legs": "patched_trousers",
	"feet": "hobnail_boots",
	"back": "scrap_pauldron",
}
## Bones the rag and the shoulder plate hang off (GearVisuals uses them too,
## when the player puts them on).
const FACE_BONE := "head"
const SHOULDER_BONE := "upperarm_l"
const RAG_COLOR := Color(0.32, 0.07, 0.06)
const METAL_COLOR := Color(0.38, 0.34, 0.3)


static func apply(model: Node3D) -> void:
	var skeleton: Skeleton3D = null
	for node in model.find_children("*", "", true, false):
		if node is Skeleton3D and skeleton == null:
			skeleton = node
		var mesh_instance := node as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		var mesh_name := mesh_instance.name.to_lower()
		if _matches(mesh_name, HIDDEN_PARTS):
			mesh_instance.visible = false
			continue
		for i in mesh_instance.mesh.get_surface_count():
			var source := mesh_instance.mesh.surface_get_material(i) as BaseMaterial3D
			if source == null:
				continue
			for part: String in TINTS:
				if source.resource_name.to_lower().contains(part):
					var material := source.duplicate() as BaseMaterial3D
					material.albedo_color = source.albedo_color * TINTS[part]
					mesh_instance.set_surface_override_material(i, material)
					break
	if skeleton:
		_attach(skeleton, FACE_BONE, face_rag())
		_attach(skeleton, SHOULDER_BONE, shoulder_plate())


## Shows the parts of his outfit still in `equipment` and hides the rest, so
## a looted body lies there in whatever it was left in.
static func show_worn(model: Node3D, equipment: Equipment) -> void:
	for node in model.find_children("*", "", true, false):
		var node_3d := node as Node3D
		if node_3d == null or not (node_3d is MeshInstance3D or node_3d.name in ["FaceRag", "ShoulderPlate"]):
			continue
		var node_name := node_3d.name.to_lower()
		if _matches(node_name, HIDDEN_PARTS):
			continue
		for slot: String in WORN_PARTS:
			if node_name.contains(WORN_PARTS[slot]):
				node_3d.visible = equipment.get_item(slot) != ""
				break


static func _matches(text: String, parts: Array[String]) -> bool:
	for part in parts:
		if text.contains(part):
			return true
	return false


static func _attach(skeleton: Skeleton3D, bone_name: String, visual: Node3D) -> void:
	if skeleton.find_bone(bone_name) == -1:
		return
	var attachment := BoneAttachment3D.new()
	attachment.bone_name = bone_name
	skeleton.add_child(attachment)
	attachment.add_child(visual)


## A strip of filthy red cloth wound round the jaw and nose, knotted behind.
## Made to sit on FACE_BONE.
static func face_rag() -> Node3D:
	var cloth := _material(RAG_COLOR, 1.0)
	var rag := Node3D.new()
	rag.name = "FaceRag"
	var wrap := CylinderMesh.new()
	wrap.top_radius = 0.09
	wrap.bottom_radius = 0.074
	wrap.height = 0.08
	wrap.radial_segments = 20
	wrap.rings = 1
	wrap.material = cloth
	rag.add_child(_mesh(wrap, Vector3(0.0, -0.025, 0.038), Vector3(1.0, 1.0, 1.28)))
	var knot := SphereMesh.new()
	knot.radius = 0.025
	knot.height = 0.045
	knot.material = cloth
	rag.add_child(_mesh(knot, Vector3(0.0, -0.005, -0.065)))
	for side: float in [-1.0, 1.0]:
		var tail := BoxMesh.new()
		tail.size = Vector3(0.03, 0.12, 0.008)
		tail.material = cloth
		var tail_instance := _mesh(tail, Vector3(side * 0.018, -0.06, -0.075))
		tail_instance.rotation = Vector3(0.25, 0.0, side * 0.2)
		rag.add_child(tail_instance)
	return rag


## A dented plate of sheet metal over the shoulder, held by a strap. Made to
## sit on SHOULDER_BONE.
static func shoulder_plate() -> Node3D:
	var plate := Node3D.new()
	plate.name = "ShoulderPlate"
	var shell := SphereMesh.new()
	shell.radius = 0.085
	shell.height = 0.085
	shell.is_hemisphere = true
	shell.radial_segments = 12
	shell.rings = 4
	shell.material = _material(METAL_COLOR, 0.55, 0.7)
	var shell_instance := _mesh(shell, Vector3(0.0, 0.02, 0.0), Vector3(1.0, 1.2, 1.25))
	plate.add_child(shell_instance)
	var strap := TorusMesh.new()
	strap.inner_radius = 0.052
	strap.outer_radius = 0.064
	strap.rings = 12
	strap.ring_segments = 4
	strap.material = _material(Color(0.12, 0.09, 0.07), 0.8)
	plate.add_child(_mesh(strap, Vector3(0.0, 0.07, 0.0)))
	return plate


static func _material(color: Color, roughness: float, metallic := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


static func _mesh(mesh: Mesh, offset: Vector3, scale_by := Vector3.ONE) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = offset
	instance.scale = scale_by
	return instance
