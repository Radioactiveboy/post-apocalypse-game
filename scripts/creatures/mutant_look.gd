class_name MutantLook
extends RefCounted
## The bodies of Floor 4's night shift (NightShift), and what goes on them.
## The meshes and skins are made by tools/character/mutants.py.

const DIR := "res://assets/characters/mutants/"
const KINDS: Array[String] = ["reacher", "crawler", "bloat"]
const SKIN: Dictionary[String, String] = {"reacher": "skin_pale", "crawler": "skin_pale", "bloat": "skin_sick"}
## The ways their mouths open, in the meshes.
const HOWL := "howl"

static var _made: Dictionary[String, Material] = {}


static func path(kind: String) -> String:
	return DIR + kind + ".glb"


## Skins a model that's loaded path(`kind`). `number` is which of them it is, so
## no two are quite the same colour or size.
static func apply(model: CharacterModel, kind: String, number: int) -> void:
	var tint := number % 4
	model.scale = Vector3.ONE * (0.98 + 0.03 * (number * 5 % 4)) * (1.06 if kind == "reacher" else 1.0)
	var skeleton := model.get_skeleton()
	if skeleton == null:
		return
	for part in parts(skeleton):
		var which := String(part.name)
		part.material_override = _material(which, kind, tint)
		# Bodies folded over and reaching aren't where they were when they were measured.
		part.custom_aabb = AABB(Vector3(-1.6, -0.6, -1.6), Vector3(3.2, 3.2, 3.2))


static func parts(skeleton: Skeleton3D) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	for node in skeleton.get_children():
		var part := node as MeshInstance3D
		if part and String(part.name) in ["skin", "teeth", "rags", "bone"]:
			found.append(part)
	return found


## How wide their mouth is, 0 to 1.
static func howl(skeleton: Skeleton3D, wide: float) -> void:
	for part in parts(skeleton):
		if String(part.name) in ["skin", "teeth"]:
			part.set_blend_shape_value(0, wide)


static func _material(part: String, kind: String, tint: int) -> Material:
	var key := "%s %s %d" % [part, SKIN[kind] if part == "skin" else "", tint if part in ["skin", "rags"] else 0]
	if _made.has(key):
		return _made[key]
	var m := StandardMaterial3D.new()
	match part:
		"skin":
			var skin := DIR + SKIN[kind]
			m.albedo_texture = load(skin + ".jpg")
			m.albedo_color = [Color(0.68, 0.7, 0.64), Color(0.58, 0.66, 0.56), Color(0.7, 0.6, 0.57), Color(0.57, 0.6, 0.67)][tint]
			m.normal_enabled = true
			m.normal_texture = load(skin + "_normal.jpg")
			m.normal_scale = 1.0
			m.roughness_texture = load(skin + "_wet.jpg")
			m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			m.metallic_specular = 0.5
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			m.subsurf_scatter_enabled = true
			m.subsurf_scatter_strength = 0.25
			m.subsurf_scatter_skin_mode = true
			m.rim_enabled = true
			m.rim = 0.25
			m.rim_tint = 0.4
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"teeth":
			m.albedo_texture = load("res://assets/characters/player_teeth.jpg")
			m.albedo_color = Color(0.56, 0.45, 0.27)
			m.roughness = 0.25
		"rags":
			m.albedo_texture = load(DIR + "rags.png")
			m.albedo_color = [Color(1.1, 1.1, 1.1), Color(0.8, 0.85, 1.0), Color(1.0, 0.85, 0.7), Color(0.7, 0.7, 0.7)][tint]
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.alpha_scissor_threshold = 0.5
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.roughness = 0.9
			m.metallic_specular = 0.25
		"bone":
			m.vertex_color_use_as_albedo = true
			m.roughness = 0.3
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_made[key] = m
	return m
