class_name TattooInk
extends RefCounted
## Puts a tattoo (Tattoos.DEFS) on a CharacterModel's skin. The ink is a
## picture laid out like the skin's own texture (tools/tattoo/ink.py), mixed
## over it as the material's detail layer, which both renderers have.

const SKIN := "body"
const SURVIVOR_SKIN := preload("res://assets/characters/player_survivor_skin_diffuse.jpg")
## Where the ink starts and ends down the skin's texture, for `done`.
const TOP := 0.02
const FOOT := 0.6
const EDGE := 0.03

## Marks the skin's material once it's a copy of ours.
const OURS := &"tattoo_skin"


static func texture(design: String) -> Texture2D:
	return load("res://assets/tattoo/%s_skin.webp" % design) as Texture2D


## Inks `model` with `design` ("" for bare skin). With `done` below 1 only
## that much of it's there yet, from the shoulders down.
static func apply(model: Node, design: String, done := 1.0) -> void:
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if not str(part.name).to_lower().contains(SKIN) or part.mesh == null:
			continue
		for surface in part.mesh.get_surface_count():
			_ink(part, surface, design, done)


static func _ink(part: MeshInstance3D, surface: int, design: String, done: float) -> void:
	var skin := part.get_active_material(surface) as BaseMaterial3D
	if skin == null or (design == "" and not skin.has_meta(OURS)):
		return
	if not skin.has_meta(OURS):
		skin = skin.duplicate() as BaseMaterial3D
		skin.set_meta(OURS, "")
		part.set_surface_override_material(surface, skin)
	if str(skin.get_meta(OURS)) != design:
		skin.set_meta(OURS, design)
		skin.detail_enabled = design != ""
		skin.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		skin.detail_uv_layer = BaseMaterial3D.DETAIL_UV_1
		skin.detail_albedo = texture(design) if design != "" else null
		# Scars go in the same layer; these are inked over.
		skin.detail_normal = null
	skin.detail_mask = null if done >= 1.0 else _mask(skin.detail_mask, done)


## White down to where she's got to, black past it.
static func _mask(old: Texture2D, done: float) -> GradientTexture2D:
	var mask := old as GradientTexture2D
	if mask == null:
		mask = GradientTexture2D.new()
		mask.width = 4
		mask.height = 256
		mask.fill_from = Vector2(0.0, 0.0)
		mask.fill_to = Vector2(0.0, 1.0)
		mask.gradient = Gradient.new()
	var line := lerpf(TOP - EDGE, FOOT, clampf(done, 0.0, 1.0))
	mask.gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color.BLACK, Color.BLACK])
	mask.gradient.offsets = PackedFloat32Array([0.0, clampf(line, 0.0, 0.98), clampf(line + EDGE, 0.01, 0.99), 1.0])
	return mask


## Strips the survivor's top off, for the mat and the mirror: the wardrobe's
## whole body in trousers, with their own skin on it.
static func bare(model: CharacterModel) -> void:
	NpcOutfit.dress(model, ["toigo_wool_pants"])
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.has_meta("look_key") and part.get_meta("look_key") == "skin":
			for surface in part.mesh.get_surface_count():
				var skin := part.get_active_material(surface).duplicate() as BaseMaterial3D
				skin.albedo_texture = SURVIVOR_SKIN
				skin.set_meta(OURS, "")
				part.set_surface_override_material(surface, skin)
