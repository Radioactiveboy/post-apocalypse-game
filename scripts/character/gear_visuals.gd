class_name GearVisuals
extends Node
## Shows worn equipment on a CharacterModel: each item is a small mesh fixed
## to a bone of the model's skeleton (the head for hats). Placeholder meshes
## built in code until there are real gear models.

## Equipment slot -> bone names to try, UE-style (MPFB game_engine) first.
const SLOT_BONES := {
	"head": ["head", "Head", "mixamorig:Head", "DEF-spine.006"],
}
## Where to put gear when the model has no skeleton (the capsule stand-in).
const FALLBACK_OFFSETS := {"head": Vector3(0.0, 1.8, 0.0)}
## Offset from the head bone's origin (the top of the neck) to the hat's band.
const HAT_OFFSET := Vector3(0.0, 0.085, 0.0)

var _model: Node3D
var _equipment: Equipment
var _skeleton: Skeleton3D
var _attached := {}  # slot -> Node3D


func bind(model: Node3D, equipment: Equipment) -> void:
	_model = model
	_equipment = equipment
	_skeleton = _find_skeleton(model)
	equipment.changed.connect(_refresh)
	_refresh()


## A wide-brimmed straw hat, about 40 cm across, its base at the origin.
static func make_straw_hat() -> Node3D:
	var straw := StandardMaterial3D.new()
	straw.albedo_color = Items.color("straw_hat")
	straw.roughness = 0.9
	var band := StandardMaterial3D.new()
	band.albedo_color = Color(0.35, 0.18, 0.12)
	band.roughness = 0.8

	var hat := Node3D.new()
	hat.name = "StrawHat"
	var brim := CylinderMesh.new()
	brim.top_radius = 0.2
	brim.bottom_radius = 0.21
	brim.height = 0.012
	brim.radial_segments = 24
	brim.material = straw
	hat.add_child(_mesh(brim, Vector3(0.0, 0.006, 0.0)))

	var crown := CylinderMesh.new()
	crown.top_radius = 0.075
	crown.bottom_radius = 0.1
	crown.height = 0.1
	crown.radial_segments = 20
	crown.material = straw
	hat.add_child(_mesh(crown, Vector3(0.0, 0.06, 0.0)))

	var ribbon := CylinderMesh.new()
	ribbon.top_radius = 0.098
	ribbon.bottom_radius = 0.102
	ribbon.height = 0.025
	ribbon.radial_segments = 20
	ribbon.material = band
	hat.add_child(_mesh(ribbon, Vector3(0.0, 0.025, 0.0)))
	return hat


func _refresh() -> void:
	for slot: String in Equipment.SLOTS:
		var id := _equipment.get_item(slot)
		var current: Node3D = _attached.get(slot)
		if current and current.get_meta("item_id", "") == id:
			continue
		if current:
			current.queue_free()
			_attached.erase(slot)
		if id == "":
			continue
		var visual := _make_visual(id)
		if visual == null:
			continue
		visual.set_meta("item_id", id)
		_attach(slot, visual)
		_attached[slot] = visual


func _make_visual(id: String) -> Node3D:
	match id:
		"straw_hat":
			var hat := make_straw_hat()
			hat.position = HAT_OFFSET
			hat.rotation_degrees.x = -8.0  # Tipped back a little.
			var holder := Node3D.new()
			holder.add_child(hat)
			return holder
	return null


func _attach(slot: String, visual: Node3D) -> void:
	var bone := -1
	if _skeleton:
		for bone_name: String in SLOT_BONES.get(slot, []):
			bone = _skeleton.find_bone(bone_name)
			if bone != -1:
				break
	if bone == -1:
		visual.position = FALLBACK_OFFSETS.get(slot, Vector3.ZERO)
		_model.add_child(visual)
		return
	var attachment := BoneAttachment3D.new()
	attachment.bone_name = _skeleton.get_bone_name(bone)
	_skeleton.add_child(attachment)
	attachment.add_child(visual)
	visual.set_meta("attachment", attachment)
	visual.tree_exiting.connect(attachment.queue_free)


func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found:
			return found
	return null


static func _mesh(mesh: Mesh, offset: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = offset
	return instance
