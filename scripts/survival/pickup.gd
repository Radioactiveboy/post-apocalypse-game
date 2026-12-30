class_name Pickup
extends Area3D
## A loot item lying in the world. The player picks it up with the interact key.
## Placeholder meshes for now; swap in .glb props by item later.

## Everything lying about, for saves (SaveGame).
const GROUP := "pickups"
const SPIN_SPEED := 1.2
const BOB_HEIGHT := 0.08

@export var item_id := "canned_food"
@export var amount := 1

var _visual: Node3D
var _time := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	_time = randf() * TAU
	var shape := SphereShape3D.new()
	shape.radius = 0.5
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.4
	add_child(collision)
	_visual = build_visual(item_id)
	add_child(_visual)


func _process(delta: float) -> void:
	_time += delta
	_visual.rotation.y += SPIN_SPEED * delta
	_visual.position.y = 0.35 + sin(_time * 2.0) * BOB_HEIGHT


func prompt() -> String:
	var label := Items.display_name(item_id)
	if amount > 1:
		label += " x%d" % amount
	return "[E] Pick up %s" % label


## The placeholder mesh for an item, also used for backpack icons.
static func build_visual(item_id: String) -> Node3D:
	var tint := Items.color(item_id)
	item_id = Tailoring.base(item_id)
	if item_id == "straw_hat":
		return GearVisuals.make_straw_hat()
	if item_id == "lift_gear":
		var wheel := Node3D.new()
		wheel.position.y = 0.2
		wheel.rotation_degrees.z = 12.0
		LiftWinder.gear_wheel(wheel, 0.2)
		return wheel
	if MaskKit.is_mask(item_id):
		return MaskKit.make_pickup(item_id)
	if item_id == "miners_helmet":
		return GearVisuals.make_miners_helmet()
	if item_id == "porters_pack":
		return TailorTrim.pack_model()
	if (Weapons.is_weapon(item_id) or Guns.is_gun(item_id)) and Weapons.mesh(item_id):
		return _weapon_visual(item_id)
	if Weapons.mesh(item_id):
		return _goods_visual(item_id)
	if FlashlightModel.mesh(item_id):
		return _flashlight_visual(item_id)
	var def: Dictionary = Items.DEFS.get(item_id, {})
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.5
	material.metallic = 0.4 if item_id in ["canned_food", "scrap"] else 0.0
	material.emission_enabled = true
	material.emission = material.albedo_color * 0.15

	var mesh: Mesh
	match item_id:
		"canned_food":
			var can := CylinderMesh.new()
			can.top_radius = 0.1
			can.bottom_radius = 0.1
			can.height = 0.22
			mesh = can
		"water":
			var bottle := CylinderMesh.new()
			bottle.top_radius = 0.05
			bottle.bottom_radius = 0.08
			bottle.height = 0.4
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			material.albedo_color.a = 0.75
			mesh = bottle
		"recycled_water", "siphoned_water", "barley_tea", "water_jug":
			var glass := CylinderMesh.new()
			var jug := item_id == "water_jug"
			glass.top_radius = 0.09 if jug else 0.03
			glass.bottom_radius = 0.12 if jug else 0.06
			glass.height = 0.34 if jug else 0.3
			material.roughness = 0.15
			mesh = glass
		"medkit":
			var box := BoxMesh.new()
			box.size = Vector3(0.35, 0.18, 0.25)
			mesh = box
		"hydrasol", "moramend", "vigoril", "numbrel", "renewal_serum", "glim":
			# Pharmacy cartons: pocket-sized.
			var carton := BoxMesh.new()
			carton.size = Vector3(0.14, 0.05, 0.09)
			mesh = carton
		"courier_parcel":
			var parcel := BoxMesh.new()
			parcel.size = Vector3(0.3, 0.16, 0.22)
			material.roughness = 0.9
			mesh = parcel
		"till_takings":
			var bag := SphereMesh.new()
			bag.radius = 0.13
			bag.height = 0.2
			material.roughness = 1.0
			mesh = bag
		"lockpick":
			return _lockpick_visual(material)
		"imperial_kin":
			return _kin_visual(material)
		"scrap_pauldron":
			var shell := SphereMesh.new()
			shell.radius = 0.16
			shell.height = 0.12
			shell.is_hemisphere = true
			material.metallic = 0.7
			material.roughness = 0.55
			mesh = shell
		"hobnail_boots", "pit_boots":
			var boot := BoxMesh.new()
			boot.size = Vector3(0.14, 0.2, 0.32)
			material.metallic = 0.0
			material.roughness = 0.85
			mesh = boot
		"stained_sweater", "patched_trousers", "kings_rag", "knuckle_wraps", "quilted_jacket", "work_gloves", "plated_trousers", "dagbore_jacket", "foreman_coat", "dagbore_trousers", "foundry_gauntlets", "sashiko_coat":
			# Folded cloth: a soft, flat bundle.
			var cloth := BoxMesh.new()
			cloth.size = Vector3(0.36, 0.07, 0.28) if item_id not in ["kings_rag", "knuckle_wraps", "work_gloves", "foundry_gauntlets"] else Vector3(0.26, 0.04, 0.18)
			material.roughness = 1.0
			material.metallic = 0.0
			mesh = cloth
		_:
			var plate := BoxMesh.new()
			plate.size = Vector3(0.4, 0.05, 0.3)
			mesh = plate
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	return instance


## A thin steel pick with a bent tip and a wrapped grip.
static func _lockpick_visual(material: StandardMaterial3D) -> Node3D:
	material.metallic = 0.9
	material.roughness = 0.3
	var root := Node3D.new()
	var shaft := BoxMesh.new()
	shaft.size = Vector3(0.36, 0.012, 0.018)
	shaft.material = material
	var shaft_mesh := MeshInstance3D.new()
	shaft_mesh.mesh = shaft
	root.add_child(shaft_mesh)
	var tip := BoxMesh.new()
	tip.size = Vector3(0.012, 0.05, 0.018)
	tip.material = material
	var tip_mesh := MeshInstance3D.new()
	tip_mesh.mesh = tip
	tip_mesh.position = Vector3(0.174, 0.02, 0.0)
	root.add_child(tip_mesh)
	var wrap := StandardMaterial3D.new()
	wrap.albedo_color = Color(0.35, 0.12, 0.08)
	wrap.roughness = 1.0
	var grip := BoxMesh.new()
	grip.size = Vector3(0.12, 0.03, 0.035)
	grip.material = wrap
	var grip_mesh := MeshInstance3D.new()
	grip_mesh.mesh = grip
	grip_mesh.position = Vector3(-0.12, 0.0, 0.0)
	root.add_child(grip_mesh)
	return root


## A short, slightly toppled stack of octagonal brass Kin chits.
static func _kin_visual(material: StandardMaterial3D) -> Node3D:
	material.metallic = 0.85
	material.roughness = 0.35
	var root := Node3D.new()
	var chit := CylinderMesh.new()
	chit.top_radius = 0.07
	chit.bottom_radius = 0.07
	chit.height = 0.018
	chit.radial_segments = 8
	chit.rings = 1
	chit.material = material
	for i in 5:
		var piece := MeshInstance3D.new()
		piece.mesh = chit
		piece.position = Vector3(sin(i * 1.7) * 0.012, 0.009 + i * 0.019, cos(i * 2.3) * 0.012)
		piece.rotation.y = i * 0.4
		root.add_child(piece)
	var loose := MeshInstance3D.new()
	loose.mesh = chit
	loose.position = Vector3(0.13, 0.03, 0.04)
	loose.rotation = Vector3(0.0, 0.3, 1.2)
	root.add_child(loose)
	return root


## The flashlight or batteries, twice life size so they can be spotted on the
## floor, centred so they spin about their middle.
static func _flashlight_visual(item_id: String) -> Node3D:
	var model := MeshInstance3D.new()
	model.mesh = FlashlightModel.mesh(item_id)
	model.scale = Vector3.ONE * 2.0
	model.position = -model.mesh.get_aabb().get_center() * 2.0
	var holder := Node3D.new()
	holder.add_child(model)
	return holder


## RuneTech's ammunition and armour, standing up, centred so it spins about
## its middle. Ammunition's twice life size so it can be spotted.
static func _goods_visual(item_id: String) -> Node3D:
	var model := Weapons.make_model(item_id)
	model.scale = Vector3.ONE * (2.0 if Guns.is_ammo(item_id) else 0.8)
	model.position = -model.mesh.get_aabb().get_center() * model.scale.x
	var holder := Node3D.new()
	holder.add_child(model)
	return holder


## A weapon lying on its side, centred so it spins about its middle.
static func _weapon_visual(item_id: String) -> Node3D:
	var model := Weapons.make_model(item_id)
	var centre := model.mesh.get_aabb().get_center()
	model.position = -centre
	var flat := Node3D.new()
	flat.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	flat.add_child(model)
	var holder := Node3D.new()
	holder.add_child(flat)
	return holder
