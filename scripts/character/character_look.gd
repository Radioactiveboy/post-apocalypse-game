class_name CharacterLook
extends RefCounted
## Gives an imported MPFB character better skin, eyes, hair and cloth shading
## than glTF can carry: subsurface scattering and light through the ears on
## skin, glossy eyes, soft-edged hair, a soft rim light everywhere.
##
## Materials are matched by name (MPFB names them after the asset, e.g.
## "survivor.body", "survivor.short02"). Subsurface scattering is a Forward+
## feature; the web build (Compatibility) skips them on its own,
## and the rest works in both renderers.

const SKIN_PARTS: Array[String] = ["body"]
const EYE_PARTS: Array[String] = ["high-poly", "low-poly", "eye"]
const HAIR_PARTS: Array[String] = ["short", "long", "hair", "ponytail", "bob", "braid", "afro"]
const BROW_PARTS: Array[String] = ["eyebrow", "eyelash"]
const MOUTH_PARTS: Array[String] = ["teeth", "tongue"]

## The skin's surface (tools/character/skin_maps.py): muscle, pores and lines as
## normal maps, and how oily or wet it is.
const SKIN_DIR := "res://assets/characters/skins/"
const DETAILS: Array[String] = ["lean", "soft", "old"]
const SCAR_SETS := 3

## Imported materials are shared by every instance of the model, so each one is
## only changed once.
const DONE_META := &"character_look_done"


static func apply(root: Node) -> void:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		for i in mesh_instance.mesh.get_surface_count():
			var material := mesh_instance.mesh.surface_get_material(i) as BaseMaterial3D
			if material == null or material.has_meta(DONE_META):
				continue
			material.set_meta(DONE_META, true)
			_style(material, material.resource_name.to_lower())


## The same for a mesh that isn't on anybody yet, such as a hairstyle.
static func apply_to(mesh: Mesh) -> void:
	for i in mesh.get_surface_count():
		var material := mesh.surface_get_material(i) as BaseMaterial3D
		if material and not material.has_meta(DONE_META):
			material.set_meta(DONE_META, true)
			_style(material, material.resource_name.to_lower())


static func _style(m: BaseMaterial3D, name: String) -> void:
	if _matches(name, SKIN_PARTS):
		_skin(m)
	elif _matches(name, BROW_PARTS):
		_brows(m)
	elif _matches(name, EYE_PARTS):
		_eyes(m)
	elif _matches(name, HAIR_PARTS):
		_hair(m)
	elif _matches(name, MOUTH_PARTS):
		m.roughness = 0.4
		# No light gets far into a mouth, whatever the renderer thinks.
		m.albedo_color *= Color(0.8, 0.72, 0.63)
	else:
		_cloth(m)


static func _matches(name: String, parts: Array[String]) -> bool:
	for part in parts:
		if name.contains(part):
			return true
	return false


static func _skin(m: BaseMaterial3D) -> void:
	m.roughness = 0.62
	m.metallic_specular = 0.35
	m.subsurf_scatter_enabled = true
	m.subsurf_scatter_strength = 0.35
	m.subsurf_scatter_skin_mode = true
	# Red light through thin parts (ears, nose, fingers) when backlit.
	m.subsurf_scatter_transmittance_enabled = true
	m.subsurf_scatter_transmittance_color = Color(0.85, 0.3, 0.2)
	m.subsurf_scatter_transmittance_depth = 0.08
	m.subsurf_scatter_transmittance_boost = 0.1
	m.rim_enabled = true
	m.rim = 0.2
	m.rim_tint = 0.6
	skin_surface(m, "lean", 0.6)


## Gives skin its relief: `detail` is one of DETAILS and `strength` how deep it
## goes. `sweat` wets it.
static func skin_surface(m: BaseMaterial3D, detail: String, strength: float, sweat := false) -> void:
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.normal_enabled = true
	m.normal_texture = load(SKIN_DIR + "detail_%s.jpg" % detail) as Texture2D
	m.normal_scale = strength
	m.roughness = 1.0
	m.roughness_texture = load(SKIN_DIR + ("sheen_wet.jpg" if sweat else "sheen.jpg")) as Texture2D
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.metallic_specular = 0.5 if sweat else 0.4


## Lays one of the SCAR_SETS (from 1) over skin. It takes the material's detail
## layer, which is also where tattoos go: whichever comes last shows.
static func scars(m: BaseMaterial3D, set_number: int) -> void:
	m.detail_enabled = true
	m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_1
	m.detail_albedo = load(SKIN_DIR + "scars_%d.webp" % set_number) as Texture2D
	m.detail_normal = load(SKIN_DIR + "scars_%d_detail.webp" % set_number) as Texture2D


static func _eyes(m: BaseMaterial3D) -> void:
	m.roughness = 0.08
	m.metallic_specular = 0.6
	m.clearcoat_enabled = true
	m.clearcoat = 0.6
	m.clearcoat_roughness = 0.05


static func _hair(m: BaseMaterial3D) -> void:
	m.roughness = 0.7
	m.metallic_specular = 0.3
	m.rim_enabled = true
	m.rim = 0.3
	m.rim_tint = 0.8
	_soft_alpha(m)


static func _brows(m: BaseMaterial3D) -> void:
	m.roughness = 0.7
	m.normal_enabled = false  # MPFB reuses the colour map as a bump map here.
	_soft_alpha(m)


## Hair cards: opaque core drawn with depth, soft edges blended on top, and
## both sides lit so thin strands don't vanish.
static func _soft_alpha(m: BaseMaterial3D) -> void:
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE


static func _cloth(m: BaseMaterial3D) -> void:
	if m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		# Torn cloth: holes and ragged edges are cut out of the texture's alpha.
		# A hard cut sorts correctly against the body; both sides are drawn so
		# the inside of the garment shows through the holes.
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
		m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.9
	m.metallic_specular = 0.25
	m.rim_enabled = true
	m.rim = 0.15
	m.rim_tint = 0.3
