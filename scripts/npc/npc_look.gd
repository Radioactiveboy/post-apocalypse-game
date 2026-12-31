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
##   "body": what sort of body he has, see BodyShape. Left out, his build and
##       age decide.
##   "gear": Array of [kind, Color] pairs, see NpcGear.KINDS and MechanicatorGear.KINDS.
##   "face": a face from NpcFace (head shape and skin texture).
##   "outfit": Array of wardrobe item names (NpcOutfit); swaps the player's
##       clothes for fitted ones. "hat" and "mask" tint head and face items.
##   "sweat": true for somebody who's been at it. "scars": which scars he has,
##       1 to CharacterLook.SCAR_SETS, or 0 for none.
##   "prints": {wardrobe item: print}, stripes, crowns and lettering laid over
##       the item in their own colours: <item>_<print>.png in PRINT_DIR.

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
const PRINT_DIR := "res://assets/characters/prints/"
## Gear that covers the head; the hair is hidden under it.
const HIDES_HAIR: Array[String] = ["beanie", "cap", "hood_wrap", "hair_bun"]
## Gear that goes round the waist, over the top.
const TIED: Array[String] = ["apron", "weight_belt"]


## Applies `look` to a CharacterModel whose model has loaded.
static func apply(model: CharacterModel, look: Dictionary) -> void:
	model.scale = BodyShape.scale_of(look)
	_undress(model)
	var outfit: Array = look.get("outfit", [])
	if not outfit.is_empty():
		NpcOutfit.dress(model, outfit, look.get("gear", []).any(func(gear: Array) -> bool: return gear[0] in TIED))
	# Before the face goes on: hats and masks have to follow it.
	var skeleton := model.get_skeleton()
	for gear: Array in look.get("gear", []):
		var color: Color = gear[1] if gear.size() > 1 else Color(0.3, 0.3, 0.28)
		if skeleton != null:
			NpcGear.attach(skeleton, gear[0], color)
	var face: Dictionary = look.get("face", {})
	var body := BodyShape.of(look)
	NpcFace.apply(model, face, body)
	if skeleton != null:
		BodyShape.set_frame(skeleton, body)
		MechanicatorGear.fit(skeleton, body)
	var skin_texture := NpcFace.skin_texture(face)
	var bald: bool = look.get("bald", false) or NpcOutfit.covers_head(outfit)
	for gear: Array in look.get("gear", []):
		if gear[0] in HIDES_HAIR:
			bald = true
	var restyled := NpcOutfit.has_hair(outfit)
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		var key: String = mesh_instance.get_meta("look_key", _part_key(mesh_instance.name.to_lower()))
		if key == "":
			continue
		var hairstyle := NpcOutfit.slot_of(str(mesh_instance.name).trim_prefix(NpcOutfit.PREFIX)) == "hair"
		if (bald and hairstyle) or ((bald or restyled) and mesh_instance.name.to_lower().contains("short02")) or (key == "wraps" and look.get("bare_hands", false)):
			mesh_instance.visible = false
			continue
		if key == "skin":
			_tint(mesh_instance, look.get(key, Color.WHITE), skin_texture)
			_surface(mesh_instance, look, body)
		elif look.has(key):
			_tint(mesh_instance, look[key])
	var prints: Dictionary = look.get("prints", {})
	for item: String in prints:
		_print(model, item, prints[item])


## Takes off whatever an earlier look put on, so a body can be stripped a
## piece at a time (the player's own clothes don't come back).
static func _undress(model: CharacterModel) -> void:
	var skeleton := model.get_skeleton()
	if skeleton == null:
		return
	for node in skeleton.get_children():
		if node.has_meta(NpcGear.META) or node.has_meta("look_key"):
			skeleton.remove_child(node)
			node.queue_free()
		elif node.name.to_lower().contains("short02"):
			(node as Node3D).visible = true


## Lays a print over a wardrobe item the model has on, after it's tinted.
static func _print(model: CharacterModel, item: String, picture: String) -> void:
	var texture := load(PRINT_DIR + "%s_%s.png" % [item, picture]) as Texture2D
	var worn := model.find_child(NpcOutfit.PREFIX + item, true, false) as MeshInstance3D
	if texture == null or worn == null:
		push_warning("NpcLook: can't print %s on %s" % [picture, item])
		return
	for i in worn.mesh.get_surface_count():
		var material := worn.get_surface_override_material(i) as BaseMaterial3D
		if material == null:
			material = worn.mesh.surface_get_material(i).duplicate() as BaseMaterial3D
			worn.set_surface_override_material(i, material)
		material.detail_enabled = true
		material.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		material.detail_uv_layer = BaseMaterial3D.DETAIL_UV_1
		material.detail_albedo = texture


## Muscle, age, sweat and scars, on this instance's own skin material.
static func _surface(mesh_instance: MeshInstance3D, look: Dictionary, body: Dictionary) -> void:
	var lean: float = body.get("body-bruiser", 0.0) + body.get("body-cut", 0.0) + body.get("body-wiry", 0.0) * 0.6
	var soft: float = body.get("body-heavy", 0.0) + body.get("body-slight", 0.0)
	var age: float = look.get("face", {}).get("age", 0.45)
	var detail := "old" if age > 0.65 else ("soft" if soft > lean else "lean")
	var strength := 0.55 + 0.55 * lean if detail == "lean" else 0.9
	for i in mesh_instance.mesh.get_surface_count():
		var skin := mesh_instance.get_surface_override_material(i) as BaseMaterial3D
		if skin == null:
			continue
		CharacterLook.skin_surface(skin, detail, strength, look.get("sweat", false))
		# Ink and scars in the same places only make a mess of both.
		if look.get("scars", 0) > 0 and not str(look.get("face", {}).get("skin_texture", "")).contains("tattoo"):
			CharacterLook.scars(skin, look["scars"])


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
