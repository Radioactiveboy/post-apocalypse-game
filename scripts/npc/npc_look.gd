class_name NpcLook
extends RefCounted
## Dresses a copy of the player model as someone else: tints for skin, hair
## and each piece of clothing, height and build, a few parts left off, and
## small pieces of gear (beanies, respirators, packs...) fixed to bones.
## Every NPC shares the player's mesh, skeleton and animations, so a crowd
## costs no extra download.
##
## A look is a Dictionary; every key is optional:
##   "skin", "hair", "top", "legs", "boots", "wraps": Color multiplied into
##       that part's texture (values above 1 lighten a channel a little).
##   "bald": true hides the hair; "bare_hands": true hides the hand wraps.
##   "height", "build": scale, 1.0 is the player's size (build is width).
##   "gear": Array of [kind, Color] pairs, see NpcGear.KINDS.
##   "face": a face from NpcFace (head shape and skin texture).
##   "outfit": Array of wardrobe item names (NpcOutfit); swaps the player's
##       clothes for fitted ones. "hat" and "mask" tint head and face items.

## Mesh name fragment -> look key. Names come from the MPFB asset names.
const PARTS := {
	"body": "skin",
	"short02": "hair",
	"eyebrow": "hair",
	"sweater": "top",
	"pants": "legs",
	"boots": "boots",
	"gloves": "wraps",
}
## Gear that covers the head; the hair is hidden under it.
const HIDES_HAIR: Array[String] = ["beanie", "cap", "hood_wrap", "hair_bun"]


## Applies `look` to a CharacterModel whose model has loaded.
static func apply(model: CharacterModel, look: Dictionary) -> void:
	var height: float = look.get("height", 1.0)
	var build: float = look.get("build", 1.0)
	model.scale = Vector3(build, height, build)
	var outfit: Array = look.get("outfit", [])
	if not outfit.is_empty():
		NpcOutfit.dress(model, outfit)
	var face: Dictionary = look.get("face", {})
	NpcFace.apply(model, face)
	var skin_texture := NpcFace.skin_texture(face)
	var bald: bool = look.get("bald", false) or NpcOutfit.covers_head(outfit)
	for gear: Array in look.get("gear", []):
		if gear[0] in HIDES_HAIR:
			bald = true
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		var key: String = mesh_instance.get_meta("look_key", _part_key(mesh_instance.name.to_lower()))
		if key == "":
			continue
		if (key == "hair" and bald and mesh_instance.name.to_lower().contains("short02")) or (key == "wraps" and look.get("bare_hands", false)):
			mesh_instance.visible = false
			continue
		if key == "skin" and skin_texture != null:
			_tint(mesh_instance, look.get(key, Color.WHITE), skin_texture)
		elif look.has(key):
			_tint(mesh_instance, look[key])
	var skeleton := model.get_skeleton()
	if skeleton == null:
		return
	for gear: Array in look.get("gear", []):
		var color: Color = gear[1] if gear.size() > 1 else Color(0.3, 0.3, 0.28)
		NpcGear.attach(skeleton, gear[0], color)


static func _part_key(mesh_name: String) -> String:
	for fragment: String in PARTS:
		if mesh_name.contains(fragment):
			return PARTS[fragment]
	return ""


## Gives this instance its own copies of the part's materials, tinted.
## `texture` replaces the albedo texture when given.
static func _tint(mesh_instance: MeshInstance3D, tint: Color, texture: Texture2D = null) -> void:
	var mesh := mesh_instance.mesh
	for i in mesh.get_surface_count():
		var source := mesh.surface_get_material(i) as BaseMaterial3D
		if source == null:
			continue
		var material := source.duplicate() as BaseMaterial3D
		# Alpha stays: torn cloth cuts its holes out of the texture's alpha.
		if texture != null:
			material.albedo_texture = texture
		material.albedo_color = Color(source.albedo_color.r * tint.r, source.albedo_color.g * tint.g, source.albedo_color.b * tint.b, source.albedo_color.a)
		mesh_instance.set_surface_override_material(i, material)
