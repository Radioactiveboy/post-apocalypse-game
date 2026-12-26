class_name ThugLook
extends RefCounted
## Turns the survivor model into a back-alley thug: shaved head, rags dyed
## darker and redder, a rag tied over the lower face and a scrap of sheet
## metal strapped to the left shoulder. The model's materials are shared with
## the player, so every change is a per-instance override.
##
## That's the one in the alley by the gate hall. Everybody else (the curfew
## thugs, the pod raiders) is dressed from the wardrobe out of KITS, no two
## alike: see random().

## Material name part -> colour multiplied into the albedo.
const TINTS := {
	"sweater": Color(0.62, 0.36, 0.3),
	"pants": Color(0.55, 0.55, 0.6),
	"gloves": Color(0.45, 0.4, 0.38),
	"boots": Color(0.7, 0.66, 0.62),
	"body": Color(0.93, 0.86, 0.82),
}
## Meshes left off: the hair (he's shaved).
const HIDDEN_PARTS: Array[String] = ["short02"]
## Equipment slot -> the part of him that shows it (a mesh name part, or one
## of the pieces strapped on below), so stripping his body takes it off him.
const WORN_PARTS := {
	"face": "facerag",
	"torso": "sweater",
	"hands": "gloves",
	"legs": "pants",
	"feet": "boots",
	"back": "shoulderplate",
}
## What he has on: equipment slot -> item id (see Items).
const OUTFIT := {
	"face": "kings_rag",
	"torso": "stained_sweater",
	"hands": "knuckle_wraps",
	"legs": "patched_trousers",
	"feet": "hobnail_boots",
	"back": "scrap_pauldron",
}
## Bones the rag and the shoulder plate hang off (GearVisuals uses them too,
## when the player puts them on).
const FACE_BONE := "head"
const SHOULDER_BONE := "upperarm_l"
const RAG_COLOR := Color(0.32, 0.07, 0.06)


const BLACK := Color(0.16, 0.16, 0.18)
const SOOT := Color(0.32, 0.31, 0.3)
const MUD := Color(0.5, 0.42, 0.32)
const OLIVE := Color(0.42, 0.45, 0.32)
const NAVY := Color(0.27, 0.32, 0.45)
const OXBLOOD := Color(0.5, 0.2, 0.17)
const BLOOD := Color(0.32, 0.07, 0.06)
## Looks (NpcLook) from hooded kids to dockers gone bad. "tops" and "bottoms"
## are the colours it comes in. "wear" is what a body can be stripped of:
## slot -> [item id, the wardrobe item or gear that shows it].
const KITS: Array[Dictionary] = [
	{  # Ski mask and a dark jumper: he's here for the shutters.
		"outfit": ["sweatshirt", "cortu_cargo_pants", "toigo_ankle_boots_male", "ski_mask", "toigo_gloves_short"],
		"tops": [BLACK, NAVY], "bottoms": [SOOT, BLACK], "hat": BLACK, "wraps": BLACK,
		"wear": {"torso": ["stained_sweater", "sweatshirt"], "legs": ["patched_trousers", "cortu_cargo_pants"], "feet": ["hobnail_boots", "toigo_ankle_boots_male"]},
	},
	{  # Tracksuit, cap, rag over his mouth.
		"outfit": ["sweatshirt", "joggers", "trainers", "ball_cap"],
		"tops": [NAVY, OLIVE, SOOT], "bottoms": [SOOT, NAVY], "hat": SOOT, "prints": {"sweatshirt": "stripes"},
		"gear": [["face_rag", BLOOD]],
		"wear": {"face": ["kings_rag", "face_rag"]},
	},
	{  # A docker who stopped going in.
		"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "wdg_scruffy_beard", "toigo_gloves_short"],
		"tops": [MUD, OLIVE, Color(0.62, 0.45, 0.3)], "bottoms": [MUD], "wraps": Color(0.95, 0.75, 0.45),
		"gear": [["beanie", Color(0.36, 0.2, 0.12)]], "build": 1.1,
		"wear": {"hands": ["work_gloves", "toigo_gloves_short"], "feet": ["hobnail_boots", "toigo_ankle_boots_male"]},
	},
	{  # Big, shaved, inked, sleeves off.
		"outfit": ["cutoff_sweatshirt", "cortu_cargo_pants", "toigo_ankle_boots_male", "learning_mma_fighting_gloves"],
		"tops": [OXBLOOD, SOOT], "bottoms": [SOOT, OLIVE], "wraps": MUD, "bald": true, "height": 1.05, "build": 1.17, "skin_texture": "tattooed", "body": "bruiser",
		"gear": [["pauldron", RAG_COLOR]],
		"wear": {"back": ["scrap_pauldron", "pauldron"], "hands": ["knuckle_wraps", "learning_mma_fighting_gloves"], "legs": ["patched_trousers", "cortu_cargo_pants"], "feet": ["hobnail_boots", "toigo_ankle_boots_male"]},
	},
	{  # Down from the ducts: goggles, mask, everything he owns on his back.
		"outfit": ["sweatshirt", "toigo_wool_pants", "shoes03"],
		"tops": [OLIVE, MUD], "bottoms": [SOOT, MUD],
		"gear": [["hood_wrap", Color(0.27, 0.24, 0.18)], ["goggles", Color(0.7, 0.42, 0.12)], ["respirator", Color(0.35, 0.36, 0.3)], ["satchel", Color(0.28, 0.2, 0.13)]], "build": 0.94,
		"wear": {"torso": ["stained_sweater", "sweatshirt"], "legs": ["patched_trousers", "toigo_wool_pants"]},
	},
	{  # Flat cap and a scarf; calls you sir.
		"outfit": ["male_casualsuit01", "shoes03", "jujube_newsboy_cap", "rehmanpolanski_moustache_viking"],
		"tops": [Color(0.6, 0.55, 0.5), Color(0.5, 0.42, 0.4)], "bottoms": [SOOT], "hat": Color(0.4, 0.36, 0.32),
		"gear": [["scarf", Color(0.32, 0.12, 0.1)]],
		"wear": {},
	},
	{  # Biker with nothing left to ride.
		"outfit": ["male_casualsuit05", "toigo_ankle_boots_male", "culturalibre_motorcycle_helmet", "toigo_gloves_short"],
		"tops": [Color(0.5, 0.46, 0.44), Color(0.6, 0.5, 0.42)], "bottoms": [SOOT], "hat": Color(0.5, 0.42, 0.36), "wraps": BLACK, "height": 1.02, "build": 1.06,
		"wear": {"feet": ["hobnail_boots", "toigo_ankle_boots_male"]},
	},
	{  # Skinny, young, no sense.
		"outfit": ["gym_singlet", "joggers", "trainers", "balaclava"],
		"tops": [Color(0.75, 0.7, 0.6), OLIVE], "bottoms": [SOOT, NAVY], "hat": MUD, "height": 0.97, "build": 0.92, "young": true,
		"wear": {},
	},
	{  # Wool hat, stained tee, wrapped fists.
		"outfit": ["toigo_basic_tucked_t-shirt", "toigo_wool_pants", "toigo_ankle_boots_male", "aethelraed_unraed_cloche_hat", "learning_mma_fighting_gloves", "wdg_scruffy_beard"],
		"tops": [Color(0.62, 0.56, 0.46), OXBLOOD], "bottoms": [SOOT, OLIVE], "hat": Color(0.4, 0.42, 0.34), "wraps": Color(0.7, 0.62, 0.5),
		"wear": {"hands": ["knuckle_wraps", "learning_mma_fighting_gloves"], "legs": ["patched_trousers", "toigo_wool_pants"], "feet": ["hobnail_boots", "toigo_ankle_boots_male"]},
	},
	{  # Hood up, face covered, hardly there.
		"outfit": ["sweatshirt", "cortu_cargo_pants", "shoes02"],
		"tops": [BLACK, SOOT], "bottoms": [BLACK, OLIVE],
		"gear": [["hood_wrap", Color(0.13, 0.13, 0.14)], ["face_rag", Color(0.2, 0.2, 0.17)]],
		"wear": {"legs": ["patched_trousers", "cortu_cargo_pants"]},
	},
]


## Somebody out of KITS, coloured, sized and faced at random. Never in the
## same kit as anyone in `others` (their looks), while there's one spare.
static func random(others: Array = []) -> Dictionary:
	var spare: Array = range(KITS.size())
	for other: Dictionary in others:
		if spare.size() > 1:
			spare.erase(other.get("kit", -1))
	return kitted(spare.pick_random())


static func kitted(k: int) -> Dictionary:
	var look := KITS[k].duplicate(true)
	look["kit"] = k
	look["top"] = (look["tops"] as Array).pick_random()
	look["legs"] = (look["bottoms"] as Array).pick_random()
	look["height"] = look.get("height", 1.0) + randf_range(-0.03, 0.03)
	look["build"] = look.get("build", 1.0) + randf_range(-0.04, 0.05)
	look["boots"] = Color.WHITE * randf_range(0.55, 0.9)
	# Most of them don't eat regularly, and most have lost a fight or two.
	if not look.has("body") and look["build"] < 1.05:
		look["body"] = "slight" if look.get("young", false) else ["wiry", "wiry", "cut"].pick_random()
	look["scars"] = randi_range(0, CharacterLook.SCAR_SETS)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var face := NpcFace.random(rng, {"age": randf_range(0.05, 0.25) if look.get("young", false) else randf_range(0.2, 0.75)})
	face["skin_texture"] = look.get("skin_texture", face["skin_texture"])
	look["face"] = face
	look["hair"] = NpcCast.HAIRS[4] if face["race"] != "caucasian" else NpcCast.HAIRS.pick_random()
	return look


## What somebody in `look` can be stripped of, as Thug._outfit() has it.
static func outfit_of(look: Dictionary) -> Dictionary:
	var worn := {}
	for slot: String in look["wear"]:
		worn[slot] = look["wear"][slot][0]
	return worn


## `look` with whatever's gone from `equipment` left off.
static func stripped(look: Dictionary, equipment: Equipment) -> Dictionary:
	var left := look.duplicate(true)
	for slot: String in look["wear"]:
		if equipment.get_item(slot) != "":
			continue
		var part: String = look["wear"][slot][1]
		(left["outfit"] as Array).erase(part)
		left["gear"] = (left.get("gear", []) as Array).filter(func(gear: Array) -> bool: return gear[0] != part)
	return left


static func apply(model: Node3D) -> void:
	var skeleton: Skeleton3D = null
	for node in model.find_children("*", "", true, false):
		if node is Skeleton3D and skeleton == null:
			skeleton = node
		var mesh_instance := node as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		var mesh_name := mesh_instance.name.to_lower()
		if _matches(mesh_name, HIDDEN_PARTS):
			mesh_instance.visible = false
			continue
		for i in mesh_instance.mesh.get_surface_count():
			var source := mesh_instance.mesh.surface_get_material(i) as BaseMaterial3D
			if source == null:
				continue
			for part: String in TINTS:
				if source.resource_name.to_lower().contains(part):
					var material := source.duplicate() as BaseMaterial3D
					material.albedo_color = source.albedo_color * TINTS[part]
					mesh_instance.set_surface_override_material(i, material)
					break
	if skeleton:
		for piece: MeshInstance3D in [face_rag(), shoulder_plate()]:
			if piece:
				skeleton.add_child(piece)
				piece.skeleton = piece.get_path_to(skeleton)


## Shows the parts of his outfit still in `equipment` and hides the rest, so
## a looted body lies there in whatever it was left in.
static func show_worn(model: Node3D, equipment: Equipment) -> void:
	for node in model.find_children("*", "", true, false):
		var node_3d := node as Node3D
		if node_3d == null or not node_3d is MeshInstance3D:
			continue
		var node_name := node_3d.name.to_lower()
		if _matches(node_name, HIDDEN_PARTS):
			continue
		for slot: String in WORN_PARTS:
			if node_name.contains(WORN_PARTS[slot]):
				node_3d.visible = equipment.get_item(slot) != ""
				break


static func _matches(text: String, parts: Array[String]) -> bool:
	for part in parts:
		if text.contains(part):
			return true
	return false


## A strip of filthy cloth wound round the jaw and nose, knotted behind.
## Skinned, like the plate: they go straight on the skeleton.
static func face_rag(color := RAG_COLOR) -> MeshInstance3D:
	return NpcGear.fitted("face_rag", color)


## Lapped plates of sheet metal over the shoulder, strapped round the arm.
static func shoulder_plate() -> MeshInstance3D:
	var plate := NpcGear.fitted("pauldron", RAG_COLOR)
	if plate:
		plate.name = "ShoulderPlate"
	return plate
