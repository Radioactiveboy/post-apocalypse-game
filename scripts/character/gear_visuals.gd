class_name GearVisuals
extends Node
## Shows worn equipment on a CharacterModel. Hats and the like are small
## meshes fixed to a bone of the model's skeleton (the head for hats);
## clothes the model already has a mesh for (the sweater, trousers, hand
## wraps and boots of the survivor model) recolour that mesh instead, so
## putting on the Kronos Kings thug's sweater turns yours into his.
##
## Placeholder meshes built in code until there are real gear models. A
## melee weapon (see Weapons) goes in the right hand, its grip in the fist,
## and a GripModifier closes the fingers round it; a gun (see Guns) too, held
## up by GunArms. RuneTech's vests and helmet are BodyArmour.

## Equipment slot -> bone names to try, UE-style (MPFB game_engine) first.
const SLOT_BONES := {
	"head": ["head", "Head", "mixamorig:Head", "DEF-spine.006"],
	"face": [ThugLook.FACE_BONE, "Head", "mixamorig:Head", "DEF-spine.006"],
	"back": [ThugLook.SHOULDER_BONE, "LeftArm", "mixamorig:LeftArm", "DEF-upper_arm.L"],
	"weapon": ["hand_r", "RightHand", "mixamorig:RightHand", "DEF-hand.R"],
}
## Items worn as a recolour of one of the model's own clothing meshes:
## item id -> the mesh/material name part it recolours (tints in ThugLook).
const CLOTHES := {
	"stained_sweater": "sweater",
	"patched_trousers": "pants",
	"knuckle_wraps": "gloves",
	"hobnail_boots": "boots",
}
## Where to put gear when the model has no skeleton (the capsule stand-in).
const FALLBACK_OFFSETS := {"head": Vector3(0.0, 1.8, 0.0), "weapon": Vector3(-0.35, 0.95, 0.0)}
## Offset from the head bone's origin (the top of the neck) to the hat's band.
const HAT_OFFSET := Vector3(0.0, 0.1, 0.0)
## Marks a surface override material as one of our recolours.
const TINT_META := &"gear_tint"

var _model: Node3D
var _equipment: Equipment
var _skeleton: Skeleton3D
var _attached := {}  # slot -> Node3D
## Curls the right hand's fingers while a weapon is held.
var _grip: GripModifier


func bind(model: Node3D, equipment: Equipment) -> void:
	_model = model
	_equipment = equipment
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
	crown.top_radius = 0.08
	crown.bottom_radius = 0.108
	crown.height = 0.11
	crown.radial_segments = 20
	crown.material = straw
	hat.add_child(_mesh(crown, Vector3(0.0, 0.065, 0.0)))

	var ribbon := CylinderMesh.new()
	ribbon.top_radius = 0.105
	ribbon.bottom_radius = 0.11
	ribbon.height = 0.025
	ribbon.radial_segments = 20
	ribbon.material = band
	hat.add_child(_mesh(ribbon, Vector3(0.0, 0.025, 0.0)))
	return hat


func _refresh() -> void:
	if _skeleton == null:
		# The model loads its body when it enters the tree; it may not have yet.
		_skeleton = _find_skeleton(_model)
		if _skeleton:
			_add_grip()
	_recolour_clothes()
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
	if _grip:
		var held := _equipment.get_item("weapon")
		_grip.active = Weapons.is_weapon(held) or Guns.is_gun(held)


func _add_grip() -> void:
	_grip = GripModifier.new()
	_grip.name = "WeaponGrip"
	_grip.active = false
	_skeleton.add_child(_grip)
	if not _grip.setup(_skeleton, "r"):
		_grip.queue_free()
		_grip = null


func _make_visual(id: String) -> Node3D:
	match id:
		"straw_hat":
			var hat := make_straw_hat()
			hat.position = HAT_OFFSET
			hat.rotation_degrees.x = -8.0  # Tipped back a little.
			var holder := Node3D.new()
			holder.add_child(hat)
			return holder
		"kings_rag":
			return ThugLook.face_rag()
		"scrap_pauldron":
			return ThugLook.shoulder_plate()
		BodyArmour.HELMET:
			return BodyArmour.make_helmet(_skeleton)
	if Weapons.is_weapon(id) or Guns.is_gun(id):
		var gun := Guns.is_gun(id)
		var holder := Node3D.new()
		holder.name = "Weapon"
		var held := Weapons.make_model(id)
		held.name = "GunModel" if gun else "WeaponModel"
		holder.add_child(held)
		if _skeleton:
			holder.transform = Weapons.grip_in_hand(_skeleton, "r", 0.0 if gun else Weapons.GRIP_TILT)
		return holder
	if BodyArmour.is_vest(id) and _skeleton:
		return BodyArmour.make_vest(id, _skeleton)
	return null


## Tints each clothing mesh named in CLOTHES whose item is worn, and puts the
## rest back to the model's own colours.
func _recolour_clothes() -> void:
	var tints := {}  # mesh name part -> tint
	for slot: String in Equipment.SLOTS:
		var part: String = CLOTHES.get(_equipment.get_item(slot), "")
		if part != "":
			tints[part] = ThugLook.TINTS.get(part, Color.WHITE)
	for node in _model.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		for i in mesh_instance.mesh.get_surface_count():
			var source := mesh_instance.mesh.surface_get_material(i) as BaseMaterial3D
			if source == null:
				continue
			var source_name := source.resource_name.to_lower()
			for part: String in CLOTHES.values():
				if not source_name.contains(part):
					continue
				var current := mesh_instance.get_surface_override_material(i)
				if not tints.has(part):
					if current and current.has_meta(TINT_META):
						mesh_instance.set_surface_override_material(i, null)
				elif current == null or current.get_meta(TINT_META, "") != part:
					var material := source.duplicate() as BaseMaterial3D
					material.albedo_color = source.albedo_color * tints[part]
					material.set_meta(TINT_META, part)
					mesh_instance.set_surface_override_material(i, material)
				break


func _attach(slot: String, visual: Node3D) -> void:
	if visual is MeshInstance3D and (visual as MeshInstance3D).skin:
		# Skinned: it moves with the whole back, not one bone.
		_skeleton.add_child(visual)
		return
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
