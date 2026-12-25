class_name FlashlightModel
extends Node3D
## The flashlight as the survivor wears it, clipped to the chest with its lamp
## facing forwards. wear() fixes it to their skeleton; set_glow() lights the
## lens. mesh() also gives Pickup the flashlight and batteries lying about.
## Models from tools/flashlight/export_model.py.

const MODELS_PATH := "res://assets/flashlight/flashlight.glb"
const CHEST_BONES: Array[String] = ["spine_03", "Spine2", "mixamorig:Spine2", "DEF-spine.003"]
## The foot of the barrel from the chest bone, in the model's own frame, which
## faces +Z: to the wearer's right, down, and out to the front of the clothes.
const CHEST_OFFSET := Vector3(-0.085, 0.02, 0.206)
## Leaning back with the slope of the chest.
const LEAN_DEGREES := -3.0
## The lens on the model (HEAD_Z, LENS_Y and LENS_R in tools/ui/item_icons/flashlight.py).
const LENS := Vector3(0.0, 0.118, 0.0365)
const LENS_RADIUS := 0.0228
const GLOW := Color(1.0, 0.86, 0.62)

static var _meshes := {}  # item id -> Mesh

var _lens: StandardMaterial3D
var _clipped: Transform3D


## The mesh for "flashlight" or "batteries"; null if it isn't there.
static func mesh(id: String) -> Mesh:
	if _meshes.is_empty() and ResourceLoader.exists(MODELS_PATH):
		var root := (load(MODELS_PATH) as PackedScene).instantiate()
		for node in root.find_children("*", "MeshInstance3D", true, false):
			_meshes[String(node.name)] = (node as MeshInstance3D).mesh
		root.free()
	return _meshes.get(id)


func _init() -> void:
	name = "Flashlight"
	var body := MeshInstance3D.new()
	body.mesh = mesh(Flashlight.ITEM)
	add_child(body)
	_lens = StandardMaterial3D.new()
	_lens.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lens.albedo_color = GLOW
	var glass := CylinderMesh.new()
	glass.top_radius = LENS_RADIUS
	glass.bottom_radius = LENS_RADIUS
	glass.height = 0.001
	glass.radial_segments = 20
	glass.rings = 1
	glass.material = _lens
	var lens := MeshInstance3D.new()
	lens.name = "Lens"
	lens.mesh = glass
	lens.position = LENS
	lens.rotation_degrees.x = 90.0
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lens)
	set_glow(0.0)


## Clips it to the chest of a character.
func wear(model: CharacterModel) -> void:
	var skeleton := model.get_skeleton()
	var bone := -1
	if skeleton:
		for bone_name in CHEST_BONES:
			bone = skeleton.find_bone(bone_name)
			if bone != -1:
				break
	if bone == -1:
		# The capsule stand-in, which faces -Z.
		position = Vector3(0.1, 1.3, -0.42)
		rotation.y = PI
		model.add_child(self)
		return
	var rest := skeleton.get_bone_global_rest(bone)
	var worn := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(LEAN_DEGREES)), rest.origin + CHEST_OFFSET)
	_clipped = rest.affine_inverse() * worn
	transform = _clipped
	var attachment := BoneAttachment3D.new()
	attachment.bone_name = skeleton.get_bone_name(bone)
	skeleton.add_child(attachment)
	attachment.add_child(self)


## Clips it to the outside of something `depth` metres thick instead.
func stand_out(depth: float) -> void:
	if get_parent() is BoneAttachment3D:
		transform = _clipped * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, depth))


## Lights the lens: 0 is off, 1 is full.
func set_glow(level: float) -> void:
	_lens.albedo_color = Color(0.16, 0.16, 0.15).lerp(GLOW * 2.0, level)
