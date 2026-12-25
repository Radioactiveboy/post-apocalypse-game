class_name MaskKit
extends RefCounted
## The masks Isamu Kure carves at Men-ya: their models, their paint, and
## which of them the player can wear. The carvings come from
## tools/masks/sculpt.py, set in the survivor's rest pose (metres, facing
## +Z), so a worn one only needs tying to the head.

const PATH := "res://assets/masks/"
## Item id -> [carving, finish] for the ones you can wear.
const WORN := {
	"blank_mask": ["blank", "white"],
	"fox_mask": ["fox", "white"],
	"demon_mask": ["demon", "red"],
	"old_man_mask": ["old_man", "pale"],
	"fool_mask": ["fool", "pale"],
}
## Carving -> every finish it comes in.
const FINISHES := {
	"blank": ["white", "black", "wood"],
	"fox": ["white", "black", "red", "wood"],
	"demon": ["red", "blue", "black", "wood"],
	"old_man": ["pale", "dark", "wood"],
	"fool": ["pale", "red", "wood"],
	"maiden": ["white", "crying", "wood"],
	"tengu": ["red", "wood"],
}
## The middle of a mask, in the rest pose it's modelled in.
const MIDDLE := Vector3(0.0, 1.735, 0.1)
## How much further out the shallow ones sit, to clear his fringe.
const CLEAR := {"blank": 0.013, "fox": 0.013}
const HEAD_BONES: Array[String] = ["head", "Head"]
## What the bare parts of each finish are painted with (a spout, a nose).
const SHELLS := {"pale": Color(0.62, 0.46, 0.33), "red": Color(0.4, 0.045, 0.03), "wood": Color(0.52, 0.36, 0.22)}

static var _made := {}


static func is_mask(id: String) -> bool:
	return WORN.has(id)


static func mesh(carving: String) -> Mesh:
	var key := "mesh_" + carving
	if not _made.has(key):
		var scene := (load(PATH + carving + ".glb") as PackedScene).instantiate()
		_made[key] = (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		scene.free()
	return _made[key]


## One mask, painted, where it would sit on the survivor in his rest pose.
static func make(carving: String, finish: String) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = "Mask"
	paint(instance, carving, finish)
	return instance


## Makes `instance` that mask, whatever it was before.
static func paint(instance: MeshInstance3D, carving: String, finish: String) -> void:
	instance.mesh = mesh(carving)
	for i in instance.mesh.get_surface_count():
		instance.set_surface_override_material(i, _material(carving, finish, instance.mesh.surface_get_material(i).resource_name))


## A mask hung with its middle at `at`.
static func hang(parent: Node3D, carving: String, finish: String, at: Transform3D, size := 1.0) -> MeshInstance3D:
	var mask := make(carving, finish)
	mask.transform = placed(at, size)
	parent.add_child(mask, true)
	return mask


## Where a mask goes for its middle to be at `at`.
static func placed(at: Transform3D, size := 1.0) -> Transform3D:
	return at * Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -MIDDLE)


## The mesh with its paint on, for a MultiMesh (MaskRack).
static func painted_mesh(carving: String, finish: String) -> Mesh:
	var key := "painted_%s_%s" % [carving, finish]
	if not _made.has(key):
		var painted := mesh(carving).duplicate() as ArrayMesh
		for i in painted.get_surface_count():
			painted.surface_set_material(i, _material(carving, finish, mesh(carving).surface_get_material(i).resource_name))
		_made[key] = painted
	return _made[key]


## A worn mask with the cord that holds it, placed for a BoneAttachment3D on
## the head.
static func make_worn(id: String, skeleton: Skeleton3D) -> Node3D:
	var holder := Node3D.new()
	holder.name = "WornMask"
	var spec: Array = WORN[id]
	var placed := Node3D.new()
	var mask := make(spec[0], spec[1])
	mask.position.z = CLEAR.get(spec[0], 0.0)
	placed.add_child(mask)
	placed.add_child(_cord())
	for bone in HEAD_BONES:
		var index := skeleton.find_bone(bone) if skeleton else -1
		if index != -1:
			placed.transform = skeleton.get_bone_global_rest(index).affine_inverse()
			break
	holder.add_child(placed)
	return holder


## A loose one, for a Pickup: at the middle of itself, facing you.
static func make_pickup(id: String) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Mask"
	hang(holder, WORN[id][0], WORN[id][1], Transform3D.IDENTITY, 1.15)
	return holder


## Red cord round the back of the head, from one side of the mask to the other.
static func _cord() -> MeshInstance3D:
	if not _made.has("cord"):
		var batch := MeshBatch.new()
		var red := FurnitureKit.cloth(Color(0.42, 0.03, 0.03))
		var before := Vector3.ZERO
		for i in 15:
			var a := lerpf(-0.18, PI + 0.18, i / 14.0)
			var at := Vector3(cos(a) * 0.1, 1.768 + 0.02 * sin(a), 0.063 - sin(a) * 0.128)
			if i > 0:
				batch.rod(red, 0.0035, before, at)
			before = at
		for side: float in [-1.0, 1.0]:
			batch.rod(red, 0.003, Vector3(0.0, 1.788, -0.067), Vector3(side * 0.022, 1.7, -0.078))
		batch.cylinder(red, 0.008, 0.012, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, 1.788, -0.067)))
		var parent := Node3D.new()
		batch.build(parent, "Cord", false)
		_made["cord"] = (parent.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		parent.free()
	var cord := MeshInstance3D.new()
	cord.name = "Cord"
	cord.mesh = _made["cord"]
	return cord


static func _material(carving: String, finish: String, part: String) -> StandardMaterial3D:
	var key := "%s_%s_%s" % [carving, finish, part] if part == "face" else part + ("_" + finish if part in ["shell", "horn", "hair"] else "")
	if _made.has(key):
		return _made[key]
	var material := StandardMaterial3D.new()
	match part:
		"face":
			material.albedo_texture = load("%s%s_%s.jpg" % [PATH, carving, finish])
			material.normal_enabled = true
			material.normal_texture = load("%s%s_normal.jpg" % [PATH, carving])
			var orm := load("%s%s_orm.jpg" % [PATH, carving]) as Texture2D
			material.ao_enabled = true
			material.ao_texture = orm
			material.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			material.ao_light_affect = 0.35
			material.roughness_texture = orm
			material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			if finish == "wood":
				material.roughness_texture = null
				material.roughness = 0.75
			else:
				material.metallic = 1.0
				material.metallic_texture = orm
				material.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		"edge":
			material.albedo_color = Color(0.035, 0.025, 0.02)
			material.roughness = 0.7
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
		"horn":
			material.albedo_color = Color(0.5, 0.36, 0.22) if finish == "wood" else Color(0.05, 0.04, 0.04)
			material.roughness = 0.35
		"shell":
			material.albedo_color = SHELLS.get(finish, SHELLS["wood"])
			material.roughness = 0.32
		"hair":
			material.albedo_color = Color(0.72, 0.69, 0.62)
			material.roughness = 1.0
			material.metallic_specular = 0.1
		"steel":
			material.albedo_color = Color(0.17, 0.17, 0.17)
			material.metallic = 0.6
			material.roughness = 0.45
		"band":
			material.albedo_color = Color(0.7, 0.47, 0.17)
			material.metallic = 0.8
			material.roughness = 0.35
	_made[key] = material
	return material
