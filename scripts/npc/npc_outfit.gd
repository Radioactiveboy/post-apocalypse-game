class_name NpcOutfit
extends RefCounted
## Dresses an NPC from the wardrobe: real MakeHuman clothing fitted to the
## survivor's body and skinned to the same rig (assets/characters/wardrobe.glb,
## made by tools/character/wardrobe.py). The player's own body and clothes are
## swapped for a full body with the skin under each chosen item cut away, so
## nothing pokes through when they move.
##
## An outfit is an Array of item names, at most one per slot (see ITEMS).

const WARDROBE_PATH := "res://assets/characters/wardrobe.glb"
const BODY := "npcbody"
const PREFIX := "survivor_"
## Wardrobe items by slot. "full" covers top and legs.
const ITEMS := {
	"top": ["toigo_fisherman_sweater", "toigo_basic_tucked_t-shirt", "rehmanpolanski_viking_tunic"],
	"legs": ["cortu_cargo_pants", "toigo_wool_pants", "rehmanpolanski_viking_pants"],
	"full": ["male_casualsuit01", "male_casualsuit03", "male_casualsuit05", "male_worksuit01", "toigo_male_suit_3", "donitz_monk_robe"],
	"feet": ["rehmanpolanski_viking_boots", "toigo_ankle_boots_male", "shoes02", "shoes03"],
	"head": ["jujube_newsboy_cap", "aethelraed_unraed_cloche_hat", "culturalibre_motorcycle_helmet", "fedora01", "donitz_monk_robe_hood"],
	"neck": ["donitz_monk_robe_hood_down"],
	"face": ["joepal_medical_mouth_protection"],
	"beard": ["wdg_scruffy_beard", "rehmanpolanski_beard_viking", "rehmanpolanski_moustache_viking"],
	"hands": ["toigo_gloves_short", "learning_mma_fighting_gloves"],
}
## Look key (NpcLook) that tints each slot.
const SLOT_TINT := {"top": "top", "full": "top", "legs": "legs", "feet": "boots", "hands": "wraps", "head": "hat", "neck": "top", "face": "mask", "beard": "hair"}
## player.glb meshes the wardrobe body and clothes replace.
const REPLACED: Array[String] = ["survivor_body", "sweater", "pants", "boots", "gloves"]

static var _meshes := {}
static var _skins := {}


## The slot an item goes in, or "".
static func slot_of(item: String) -> String:
	for slot: String in ITEMS:
		if item in ITEMS[slot]:
			return slot
	return ""


## Swaps the model's body and clothes for `outfit`. Call before NpcFace.apply.
static func dress(model: CharacterModel, outfit: Array) -> void:
	var skeleton := model.get_skeleton()
	if skeleton == null or not _load():
		return
	for node in skeleton.get_children():
		if node is MeshInstance3D and _replaced(str(node.name)):
			skeleton.remove_child(node)
			node.queue_free()
	var hidden := {}
	var shapes := load(NpcFace.SHAPES_PATH) as FaceShapes
	for item: String in outfit:
		if not _meshes.has(item):
			push_warning("NpcOutfit: no wardrobe item " + item)
			continue
		var part := _add(skeleton, item)
		part.set_meta("look_key", SLOT_TINT.get(slot_of(item), ""))
		if shapes != null:
			for v: int in shapes.hides.get(item, PackedInt32Array()):
				hidden[v] = true
	var body := _add(skeleton, BODY)
	body.set_meta("look_key", "skin")
	if not hidden.is_empty():
		body.mesh = _cut(body.mesh as ArrayMesh, hidden)


## True if the outfit covers the head (hair is hidden under it).
static func covers_head(outfit: Array) -> bool:
	for item: String in outfit:
		if slot_of(item) == "head":
			return true
	return false


static func _load() -> bool:
	if not _meshes.is_empty():
		return true
	var scene := load(WARDROBE_PATH) as PackedScene
	if scene == null:
		push_warning("NpcOutfit: no wardrobe at " + WARDROBE_PATH)
		return false
	var root := scene.instantiate()
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var item := str(mi.name).trim_prefix(PREFIX)
		_meshes[item] = mi.mesh
		_skins[item] = mi.skin
	root.free()
	return true


static func _replaced(mesh_name: String) -> bool:
	for fragment in REPLACED:
		if mesh_name == fragment or mesh_name.contains(fragment):
			return true
	return false


static func _add(skeleton: Skeleton3D, item: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = PREFIX + item
	mi.mesh = _meshes[item]
	mi.skin = _skins[item]
	skeleton.add_child(mi)
	mi.skeleton = mi.get_path_to(skeleton)
	return mi


## A copy of `source` without the triangles that touch a hidden vertex.
static func _cut(source: ArrayMesh, hidden: Dictionary) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for s in source.get_surface_count():
		var arrays := source.surface_get_arrays(s)
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var kept := PackedInt32Array()
		kept.resize(indices.size())
		var n := 0
		for t in range(0, indices.size(), 3):
			var a := indices[t]
			var b := indices[t + 1]
			var c := indices[t + 2]
			if hidden.has(a) or hidden.has(b) or hidden.has(c):
				continue
			kept[n] = a
			kept[n + 1] = b
			kept[n + 2] = c
			n += 3
		kept.resize(n)
		arrays[Mesh.ARRAY_INDEX] = kept
		var flags := source.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		mesh.add_surface_from_arrays(source.surface_get_primitive_type(s), arrays, [], {}, flags)
		mesh.surface_set_material(s, source.surface_get_material(s))
	return mesh
