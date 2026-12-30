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
## Gym kit and head coverings, on the same rig (tools/character/gymwear.py).
const GYMWEAR_PATH := "res://assets/characters/gymwear.glb"
## Belts, helmets, plates and the like, for NpcGear (tools/character/gear.py).
const GEAR_PATH := "res://assets/characters/gear.glb"
## Hairstyles, instead of the player's own (tools/character/hair.json).
const HAIR_PATH := "res://assets/characters/hair.glb"
const BODY := "npcbody"
const PREFIX := "survivor_"
## Wardrobe items by slot. "full" covers top and legs.
const ITEMS := {
	"top": ["toigo_fisherman_sweater", "toigo_basic_tucked_t-shirt", "rehmanpolanski_viking_tunic", "gym_singlet", "gym_stringer", "gym_tee", "sweatshirt", "cutoff_sweatshirt"],
	"legs": ["cortu_cargo_pants", "toigo_wool_pants", "rehmanpolanski_viking_pants", "joggers", "gym_trunks"],
	"full": ["male_casualsuit01", "male_casualsuit03", "male_casualsuit05", "male_worksuit01", "toigo_male_suit_3", "donitz_monk_robe"],
	"feet": ["rehmanpolanski_viking_boots", "toigo_ankle_boots_male", "shoes02", "shoes03", "trainers"],
	"head": ["jujube_newsboy_cap", "aethelraed_unraed_cloche_hat", "culturalibre_motorcycle_helmet", "fedora01", "donitz_monk_robe_hood", "ball_cap", "balaclava", "ski_mask", "scrap_helm"],
	"neck": ["donitz_monk_robe_hood_down"],
	"face": ["joepal_medical_mouth_protection"],
	"beard": ["wdg_scruffy_beard", "rehmanpolanski_beard_viking", "rehmanpolanski_moustache_viking"],
	"chin": ["goatee"],
	"hair": ["ponytail01", "o4saken_long01", "sonntag78_junglebook_hair", "short04", "afro01"],
	"hands": ["toigo_gloves_short", "learning_mma_fighting_gloves"],
}
## Items cut down from another one: [the item, the part of it that's kept, in
## the rest pose].
const TRIMMED := {
	"goatee": ["rehmanpolanski_beard_viking", AABB(Vector3(-0.022, 1.602, 0.1), Vector3(0.044, 0.1, 0.1))],
}
## Beards made of a longer one: [it, the height it hangs free from
## (rest pose, m), how much of what hangs below that is left].
## The scruffy beard that came with the wardrobe looked like black petals.
const CROPPED := {
	"wdg_scruffy_beard": ["rehmanpolanski_beard_viking", 1.625, 0.4],
}
## Tops altered at the bottom, over the height given, so they meet any trousers
## in any pose: "lift" is how much further out they hang (over a waistband,
## not in it) and "drop" how much longer they are (tucked in, with no skin
## showing above low trousers). "behind" is how much further out again at the
## back. Metres.
const ALTERED := {
	"toigo_fisherman_sweater": {"from": 1.2, "to": 1.08, "lift": 0.014, "drop": 0.0},
	"toigo_basic_tucked_t-shirt": {"from": 1.22, "to": 1.13, "lift": 0.024, "drop": 0.15, "behind": 0.05},
}
## The neck, in the rest pose: its middle, how far round that it goes and how
## far down. Skin that a collar covers here stays on, drawn in by NECK_TUCK so it
## doesn't poke through. Cut away, you could see down inside the collar.
const NECK := Vector2(0.0, 0.035)
const NECK_REACH := 0.11
const NECK_FOOT := 1.5
const NECK_TUCK := 0.007
## What hangs clear of the legs, and between what heights (rest pose, metres)
## nothing of them shows: the skin there goes, so none of it comes through when
## they run.
const HIDES_LEGS := {"donitz_monk_robe": Vector2(0.24, 1.0)}
## Look key (NpcLook) that tints each slot.
const SLOT_TINT := {"top": "top", "full": "top", "legs": "legs", "feet": "boots", "hands": "wraps", "head": "hat", "neck": "top", "face": "mask", "beard": "hair", "chin": "hair", "hair": "hair"}
## player.glb meshes the wardrobe body and clothes replace.
const REPLACED: Array[String] = ["survivor_body", "sweater", "pants", "boots", "gloves"]

static var _meshes := {}
static var _skins := {}
static var _as_made := {}  # What's in ALTERED, before it was.
## [mesh instance id, surface] -> LOD index arrays, see lods_of().
static var _lods := {}


## The slot an item goes in, or "".
static func slot_of(item: String) -> String:
	for slot: String in ITEMS:
		if item in ITEMS[slot]:
			return slot
	return ""


## Swaps the model's body and clothes for `outfit`. Call before NpcFace.apply.
## `tied` is for something tied over the top (an apron, a belt): the top stays
## close, as it was made, or it'd come through.
static func dress(model: CharacterModel, outfit: Array, tied := false) -> void:
	var skeleton := model.get_skeleton()
	if skeleton == null or not _load():
		return
	for node in skeleton.get_children():
		if node is MeshInstance3D and _replaced(str(node.name)):
			skeleton.remove_child(node)
			node.queue_free()
	var hidden := {}
	var collared := {}
	var shapes := load(NpcFace.SHAPES_PATH) as FaceShapes
	for item: String in outfit:
		if not _meshes.has(item):
			push_warning("NpcOutfit: no wardrobe item " + item)
			continue
		var part := _add(skeleton, item, tied)
		part.set_meta("look_key", SLOT_TINT.get(slot_of(item), ""))
		if shapes != null:
			for v: int in shapes.hides.get(item, PackedInt32Array()):
				hidden[v] = true
				if slot_of(item) in ["top", "full"]:
					collared[v] = true
	var body := _add(skeleton, BODY)
	for item: String in HIDES_LEGS:
		if item in outfit:
			var between: Vector2 = HIDES_LEGS[item]
			var skin: PackedVector3Array = (body.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for v in skin.size():
				if skin[v].y > between.x and skin[v].y < between.y and absf(skin[v].x) < 0.4:
					hidden[v] = true
	body.set_meta("look_key", "skin")
	if not hidden.is_empty():
		body.mesh = _cut(body.mesh as ArrayMesh, hidden, collared)


## True if the outfit covers the head (hair is hidden under it).
static func covers_head(outfit: Array) -> bool:
	for item: String in outfit:
		if slot_of(item) == "head":
			return true
	return false


## True if it has a hairstyle of its own, in place of the player's.
static func has_hair(outfit: Array) -> bool:
	return outfit.any(func(item: String) -> bool: return slot_of(item) == "hair")


## A wardrobe item's mesh, or null.
static func mesh_of(item: String) -> Mesh:
	return _meshes.get(item) if _load() else null


static func skin_of(item: String) -> Skin:
	return _skins.get(item)


static func _load() -> bool:
	if not _meshes.is_empty():
		return true
	var scene := load(WARDROBE_PATH) as PackedScene
	if scene == null:
		push_warning("NpcOutfit: no wardrobe at " + WARDROBE_PATH)
		return false
	for path: String in [WARDROBE_PATH, GYMWEAR_PATH, GEAR_PATH, HAIR_PATH]:
		scene = load(path) as PackedScene
		if scene == null:
			push_warning("NpcOutfit: nothing at " + path)
			continue
		var root := scene.instantiate()
		for node in root.find_children("*", "MeshInstance3D", true, false):
			var mi := node as MeshInstance3D
			var item := str(mi.name).trim_prefix(PREFIX)
			_meshes[item] = mi.mesh
			_skins[item] = mi.skin
			if path == HAIR_PATH:
				CharacterLook.apply_to(mi.mesh)
		root.free()
	for item: String in ALTERED:
		_as_made[item] = _meshes[item]
		_meshes[item] = _altered(_meshes[item] as ArrayMesh, ALTERED[item])
	for item: String in TRIMMED:
		var whole: String = TRIMMED[item][0]
		_meshes[item] = _trim(_meshes[whole] as ArrayMesh, TRIMMED[item][1])
		_skins[item] = _skins[whole]
	for item: String in CROPPED:
		var long: String = CROPPED[item][0]
		_meshes[item] = _crop(_meshes[long] as ArrayMesh, CROPPED[item][1], CROPPED[item][2])
		_skins[item] = _skins[long]
	return true


## A beard cut to `left` of its length below `from`.
static func _crop(source: ArrayMesh, from: float, left: float) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for s in source.get_surface_count():
		var arrays := source.surface_get_arrays(s)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for v in vertices.size():
			if vertices[v].y < from:
				vertices[v].y = from - (from - vertices[v].y) * left
		arrays[Mesh.ARRAY_VERTEX] = vertices
		mesh.add_surface_from_arrays(source.surface_get_primitive_type(s), arrays, [], lods_of(source, s), source.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		mesh.surface_set_material(s, source.surface_get_material(s))
		mesh.surface_set_name(s, source.surface_get_name(s))
	return mesh


## `source` let out or down as ALTERED says.
static func _altered(source: ArrayMesh, how: Dictionary) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for s in source.get_surface_count():
		var arrays := source.surface_get_arrays(s)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for v in vertices.size():
			var at := vertices[v]
			if at.y < how["from"] and absf(at.x) < 0.3:
				var much := smoothstep(0.0, 1.0, inverse_lerp(how["from"], how["to"], at.y))
				var out := Vector3(at.x, 0.0, at.z - NECK.y).normalized()
				vertices[v] = at + out * (float(how["lift"]) + float(how.get("behind", 0.0)) * maxf(-out.z, 0.0)) * much + Vector3.DOWN * float(how["drop"]) * much
		arrays[Mesh.ARRAY_VERTEX] = vertices
		mesh.add_surface_from_arrays(source.surface_get_primitive_type(s), arrays, [], lods_of(source, s), source.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		mesh.surface_set_material(s, source.surface_get_material(s))
		mesh.surface_set_name(s, source.surface_get_name(s))
	return mesh


## Only the triangles whose middles are in `kept`. The vertices all stay, so
## the face shapes still fit.
static func _trim(source: ArrayMesh, kept: AABB) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for s in source.get_surface_count():
		var arrays := source.surface_get_arrays(s)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var all: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var indices := PackedInt32Array()
		for t in range(0, all.size(), 3):
			if kept.has_point((vertices[all[t]] + vertices[all[t + 1]] + vertices[all[t + 2]]) / 3.0):
				indices.append_array(all.slice(t, t + 3))
		arrays[Mesh.ARRAY_INDEX] = indices
		mesh.add_surface_from_arrays(source.surface_get_primitive_type(s), arrays, [], {}, source.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		mesh.surface_set_material(s, source.surface_get_material(s))
		mesh.surface_set_name(s, source.surface_get_name(s))
	return mesh


static func _replaced(mesh_name: String) -> bool:
	for fragment in REPLACED:
		if mesh_name == fragment or mesh_name.contains(fragment):
			return true
	return false


static func _add(skeleton: Skeleton3D, item: String, tied := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = PREFIX + item
	if TRIMMED.has(item):
		mi.set_meta("shaped_as", PREFIX + str(TRIMMED[item][0]))
	elif CROPPED.has(item):
		mi.set_meta("shaped_as", PREFIX + str(CROPPED[item][0]))
	mi.mesh = _as_made[item] if tied and _as_made.has(item) else _meshes[item]
	mi.skin = _skins[item]
	skeleton.add_child(mi)
	mi.skeleton = mi.get_path_to(skeleton)
	if not CROPPED.has(item):
		LooseCloth.apply(skeleton, mi)
	return mi


## The simpler versions (LODs) the importer made for a mesh surface, as
## add_surface_from_arrays() takes them: {detail threshold: indices}. A copy
## made with add_surface_from_arrays() loses them unless they're passed on,
## and then the full mesh is drawn at every distance (and in every shadow).
static func lods_of(mesh: ArrayMesh, surface: int) -> Dictionary:
	var key := [mesh.get_instance_id(), surface]
	if _lods.has(key):
		return _lods[key]
	var lods := {}
	var data: Array = mesh.get("_surfaces")
	if surface < data.size():
		var info: Dictionary = data[surface]
		var count: int = info.get("index_count", 0)
		var main: PackedByteArray = info.get("index_data", PackedByteArray())
		var levels: Array = info.get("lods", [])
		if count > 0 and main.size() > 0:
			var wide := main.size() / count >= 4
			for i in range(0, levels.size() - 1, 2):
				var bytes: PackedByteArray = levels[i + 1]
				var indices: PackedInt32Array
				if wide:
					indices = bytes.to_int32_array()
				else:
					indices.resize(bytes.size() / 2)
					for j in indices.size():
						indices[j] = bytes.decode_u16(j * 2)
				if not indices.is_empty():
					lods[float(levels[i])] = indices
	_lods[key] = lods
	return lods


## A copy of `source` without the triangles that touch a hidden vertex.
static func _cut(source: ArrayMesh, hidden: Dictionary, collared: Dictionary) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for s in source.get_surface_count():
		var arrays := source.surface_get_arrays(s)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for v: int in collared:
			var out := Vector2(vertices[v].x, vertices[v].z) - NECK
			if vertices[v].y > NECK_FOOT and out.length() < NECK_REACH:
				hidden.erase(v)
				out = out.limit_length(maxf(out.length() - NECK_TUCK, 0.0))
				vertices[v] = Vector3(NECK.x + out.x, vertices[v].y, NECK.y + out.y)
		arrays[Mesh.ARRAY_VERTEX] = vertices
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
		var lods := {}
		var source_lods := lods_of(source, s)
		for level: float in source_lods:
			var lod_indices := _without(source_lods[level], hidden)
			if not lod_indices.is_empty():
				lods[level] = lod_indices
		var flags := source.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		mesh.add_surface_from_arrays(source.surface_get_primitive_type(s), arrays, [], lods, flags)
		mesh.surface_set_material(s, source.surface_get_material(s))
	return mesh


## `indices` without the triangles that touch a hidden vertex.
static func _without(indices: PackedInt32Array, hidden: Dictionary) -> PackedInt32Array:
	var kept := PackedInt32Array()
	kept.resize(indices.size())
	var n := 0
	for t in range(0, indices.size() - 2, 3):
		if hidden.has(indices[t]) or hidden.has(indices[t + 1]) or hidden.has(indices[t + 2]):
			continue
		kept[n] = indices[t]
		kept[n + 1] = indices[t + 1]
		kept[n + 2] = indices[t + 2]
		n += 3
	kept.resize(n)
	return kept
