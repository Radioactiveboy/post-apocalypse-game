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
## item id -> the mesh/material name part it recolours. The colour's in TINTS,
## or else it's the thug's (ThugLook.TINTS).
const CLOTHES := {
	"stained_sweater": "sweater",
	"patched_trousers": "pants",
	"knuckle_wraps": "gloves",
	"hobnail_boots": "boots",
	"quilted_jacket": "sweater",
	"work_gloves": "gloves",
	"plated_trousers": "pants",
	"sashiko_coat": "sweater",
	"dagbore_jacket": "sweater",
	"foreman_coat": "sweater",
	"dagbore_trousers": "pants",
	"pit_boots": "boots",
	"foundry_gauntlets": "gloves",
}
## Item id -> colour multiplied into the model's own.
const TINTS := {
	"work_gloves": Color(1.9, 1.4, 0.75),
	"plated_trousers": Color(1.3, 1.2, 0.95),
}
## Item id -> its own cloth, in place of the model's: [texture, normal map,
## how often it repeats, and how rough it is if not 0.9]. Dagbore's are painted
## to fit (tools/character/workwear_tex.py), so they don't repeat. It covers the holes torn in the survivor's too.
const FABRICS := {
	"quilted_jacket": ["res://assets/characters/quilted_jacket.png", "res://assets/characters/quilted_jacket_normal.png", 3.0],
	"sashiko_coat": ["res://assets/tailor/sashiko.png", "res://assets/tailor/sashiko_normal.png", 3.0],
	"dagbore_jacket": ["res://assets/characters/workwear/dagbore_jacket.jpg", "res://assets/characters/workwear/dagbore_jacket_normal.jpg", 1.0, 0.9],
	"foreman_coat": ["res://assets/characters/workwear/foreman_coat.jpg", "res://assets/characters/workwear/foreman_coat_normal.jpg", 1.0, 0.8],
	"dagbore_trousers": ["res://assets/characters/workwear/dagbore_trousers.jpg", "res://assets/characters/workwear/dagbore_trousers_normal.jpg", 1.0, 0.9],
	"pit_boots": ["res://assets/characters/workwear/pit_boots.jpg", "res://assets/characters/workwear/pit_boots_normal.jpg", 1.0, 0.6],
	"foundry_gauntlets": ["res://assets/characters/workwear/foundry_gauntlets.jpg", "res://assets/characters/workwear/foundry_gauntlets_normal.jpg", 1.0, 0.45],
}
## The bones of the two shins, for the plates on the plated trousers.
const SHIN_BONES: Array[String] = ["calf_l", "calf_r"]
## Where to put gear when the model has no skeleton (the capsule stand-in).
const FALLBACK_OFFSETS := {"head": Vector3(0.0, 1.8, 0.0), "weapon": Vector3(-0.35, 0.95, 0.0)}
## Offset from the head bone's origin (the top of the neck) to the hat's band.
const HAT_OFFSET := Vector3(0.0, 0.1, 0.0)
const HELMET_PATH := "res://assets/characters/helmet/miners_helmet.glb"
## The middle of its rim from the head bone: down to the brow, over the hair.
const HELMET_OFFSET := Vector3(0.0, 0.07, 0.016)
## Tipped back a little, off the eyes.
const HELMET_TILT := -5.0
## Marks a surface override material as one of our recolours.
const TINT_META := &"gear_tint"
## On a visual that hangs off a bone of its own and not its slot's.
const OWN_BONE := &"own_bone"

var _model: Node3D
var _equipment: Equipment
var _skeleton: Skeleton3D
var _attached := {}  # slot -> Node3D
var _shins: Array[BoneAttachment3D] = []
## slot -> [item id, what the tailor added to it (TailorTrim)]
var _trims := {}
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


## A miner's steel pit helmet, life size: the middle of its rim at the origin,
## facing +Z like the survivor (tools/character/helmet.py).
static func make_miners_helmet() -> Node3D:
	return (load(HELMET_PATH) as PackedScene).instantiate() as Node3D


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
	var legs := _equipment.get_item("legs")
	_plate_shins(Tailoring.base(legs) == "plated_trousers" or Tailoring.has_work(legs, "plated"))
	_trim_clothes()
	if _grip:
		var held := _equipment.get_item("weapon")
		_grip.active = Weapons.is_weapon(held) or Guns.is_gun(held)


## Puts on the plates and pockets of what's been to the tailor.
func _trim_clothes() -> void:
	if _skeleton == null:
		return
	for slot: String in ["torso", "legs"]:
		var id := _equipment.get_item(slot)
		if (_trims.get(slot, [""]) as Array)[0] == id:
			continue
		if _trims.has(slot):
			for piece: Node3D in _trims[slot][1]:
				piece.queue_free()
		_trims[slot] = [id, TailorTrim.attach(_skeleton, id)]


## Straps the trousers' plates on, or takes them off.
func _plate_shins(on: bool) -> void:
	if on == not _shins.is_empty() or _skeleton == null:
		return
	for attachment in _shins:
		attachment.queue_free()
	_shins.clear()
	if not on:
		return
	for bone_name in SHIN_BONES:
		var bone := _skeleton.find_bone(bone_name)
		if bone == -1:
			continue
		var attachment := BoneAttachment3D.new()
		attachment.bone_name = bone_name
		_skeleton.add_child(attachment)
		var plate := _shin_plate()
		# Set out in the model's own space, as it stands at rest, facing +Z.
		var rest := _skeleton.get_bone_global_rest(bone)
		plate.transform = rest.affine_inverse() * Transform3D(Basis.IDENTITY, rest.origin + Vector3(0.0, -0.17, 0.0))
		attachment.add_child(plate)
		_shins.append(attachment)


## A bent strip of ducting and the two straps that hold it on.
static func _shin_plate() -> Node3D:
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.4, 0.37, 0.33)
	steel.roughness = 0.5
	steel.metallic = 0.7
	var strap := StandardMaterial3D.new()
	strap.albedo_color = Color(0.1, 0.075, 0.055)
	strap.roughness = 0.85
	var holder := Node3D.new()
	holder.name = "ShinPlate"
	# Three flats, folded round the front of the shin.
	for side: int in [-1, 0, 1]:
		var flat := BoxMesh.new()
		flat.size = Vector3(0.048, 0.25, 0.006)
		flat.material = steel
		var piece := _mesh(flat, Vector3(side * 0.042, 0.0, 0.078 - absf(side) * 0.016))
		piece.rotation.y = side * 0.75
		holder.add_child(piece)
	for height: float in [-0.08, 0.08]:
		var band := CylinderMesh.new()
		band.top_radius = 0.072
		band.bottom_radius = 0.072
		band.height = 0.022
		band.radial_segments = 16
		band.material = strap
		holder.add_child(_mesh(band, Vector3(0.0, height, 0.008)))
	return holder


## The pack Orie Kasuga makes for the lift porters, on both shoulders.
func _porters_pack() -> Node3D:
	var pack := TailorTrim.porters_pack()
	var bone := _skeleton.find_bone(TailorTrim.PACK_BONE) if _skeleton else -1
	if bone != -1:
		pack.transform = _skeleton.get_bone_global_rest(bone).affine_inverse() * pack.transform
		pack.set_meta(OWN_BONE, TailorTrim.PACK_BONE)
	return pack


func _add_grip() -> void:
	_grip = GripModifier.new()
	_grip.name = "WeaponGrip"
	_grip.active = false
	_skeleton.add_child(_grip)
	if not _grip.setup(_skeleton, "r"):
		_grip.queue_free()
		_grip = null


func _make_visual(id: String) -> Node3D:
	if MaskKit.is_mask(id):
		return MaskKit.make_worn(id, _skeleton)
	match id:
		"straw_hat":
			var hat := make_straw_hat()
			hat.position = HAT_OFFSET
			hat.rotation_degrees.x = -8.0  # Tipped back a little.
			var holder := Node3D.new()
			holder.add_child(hat)
			return holder
		"miners_helmet":
			var helmet := make_miners_helmet()
			helmet.position = HELMET_OFFSET
			helmet.rotation_degrees.x = HELMET_TILT
			var head_holder := Node3D.new()
			head_holder.add_child(helmet)
			return head_holder
		PlantGas.MASK:
			return NpcGear.fitted("respirator", Items.color(id))
		"kings_rag":
			return ThugLook.face_rag()
		"scrap_pauldron":
			return ThugLook.shoulder_plate()
		"porters_pack":
			return _porters_pack()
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
	var wearing := {}  # mesh name part -> item id
	for slot: String in Equipment.SLOTS:
		var id := _equipment.get_item(slot)
		var part: String = CLOTHES.get(Tailoring.base(id), "")
		if part != "":
			wearing[part] = id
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
				if not wearing.has(part):
					if current and current.has_meta(TINT_META):
						mesh_instance.set_surface_override_material(i, null)
				elif current == null or current.get_meta(TINT_META, "") != wearing[part]:
					mesh_instance.set_surface_override_material(i, cloth_of(wearing[part], source))
				break


## What the model's own `source` cloth turns into with `id` on.
static func cloth_of(id: String, source: BaseMaterial3D) -> BaseMaterial3D:
	var base := Tailoring.base(id)
	var dye := Tailoring.dye_of(id)
	var tint: Color = _dyed(dye, FABRICS.has(base)) if dye != "" else TINTS.get(base, ThugLook.TINTS.get(CLOTHES[base], Color.WHITE))
	var material := source.duplicate() as BaseMaterial3D
	material.albedo_color = source.albedo_color * tint
	if FABRICS.has(base):
		_change_cloth(material, FABRICS[base])
		if dye != "":
			material.albedo_color = tint
	material.set_meta(TINT_META, id)
	return material


## What a garment's own colours are multiplied by in this dye.
static func _dyed(dye: String, own_cloth: bool) -> Color:
	var color: Color = Tailoring.DYES[dye]["color"]
	# The model's own clothes are painted dark.
	return color.lerp(Color(color.get_luminance(), color.get_luminance(), color.get_luminance()), 0.15) * (1.7 if own_cloth else 2.7)


static func _change_cloth(material: BaseMaterial3D, fabric: Array) -> void:
	material.albedo_color = Color(0.72, 0.72, 0.72)
	material.albedo_texture = load(fabric[0])
	material.normal_enabled = true
	material.normal_texture = load(fabric[1])
	material.uv1_scale = Vector3.ONE * float(fabric[2])
	material.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	material.grow = true
	material.grow_amount = 0.003  # Hangs outside the trousers.
	material.roughness_texture = null
	material.roughness = float(fabric[3]) if fabric.size() > 3 else 0.9
	material.metallic = 0.0


func _attach(slot: String, visual: Node3D) -> void:
	if visual.has_meta(OWN_BONE) and _skeleton:
		var own := BoneAttachment3D.new()
		own.bone_name = visual.get_meta(OWN_BONE)
		_skeleton.add_child(own)
		own.add_child(visual)
		visual.tree_exiting.connect(own.queue_free)
		return
	if visual is MeshInstance3D and (visual as MeshInstance3D).skin:
		# Skinned: it moves with the whole back, not one bone.
		_skeleton.add_child(visual)
		(visual as MeshInstance3D).skeleton = visual.get_path_to(_skeleton)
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
