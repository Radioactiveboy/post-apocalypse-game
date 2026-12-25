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
const METAL_COLOR := Color(0.38, 0.34, 0.3)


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
		"outfit": ["toigo_fisherman_sweater", "cortu_cargo_pants", "toigo_ankle_boots_male", "ski_mask", "toigo_gloves_short"],
		"tops": [BLACK, NAVY], "bottoms": [SOOT, BLACK], "hat": BLACK, "wraps": BLACK,
		"wear": {"torso": ["stained_sweater", "toigo_fisherman_sweater"], "legs": ["patched_trousers", "cortu_cargo_pants"], "feet": ["hobnail_boots", "toigo_ankle_boots_male"]},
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
		"tops": [OXBLOOD, SOOT], "bottoms": [SOOT, OLIVE], "wraps": MUD, "bald": true, "height": 1.05, "build": 1.17, "skin_texture": "tattooed",
		"gear": [["pauldron", RAG_COLOR]],
		"wear": {"back": ["scrap_pauldron", "pauldron"], "hands": ["knuckle_wraps", "learning_mma_fighting_gloves"], "legs": ["patched_trousers", "cortu_cargo_pants"], "feet": ["hobnail_boots", "toigo_ankle_boots_male"]},
	},
	{  # Down from the ducts: goggles, mask, everything he owns on his back.
		"outfit": ["toigo_fisherman_sweater", "toigo_wool_pants", "shoes03"],
		"tops": [OLIVE, MUD], "bottoms": [SOOT, MUD],
		"gear": [["hood_wrap", Color(0.27, 0.24, 0.18)], ["goggles", Color(0.7, 0.42, 0.12)], ["respirator", Color(0.35, 0.36, 0.3)], ["satchel", Color(0.28, 0.2, 0.13)]], "build": 0.94,
		"wear": {"torso": ["stained_sweater", "toigo_fisherman_sweater"], "legs": ["patched_trousers", "toigo_wool_pants"]},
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
		_attach(skeleton, FACE_BONE, face_rag())
		_attach(skeleton, SHOULDER_BONE, shoulder_plate())


## Shows the parts of his outfit still in `equipment` and hides the rest, so
## a looted body lies there in whatever it was left in.
static func show_worn(model: Node3D, equipment: Equipment) -> void:
	for node in model.find_children("*", "", true, false):
		var node_3d := node as Node3D
		if node_3d == null or not (node_3d is MeshInstance3D or node_3d.name in ["FaceRag", "ShoulderPlate"]):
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


static func _attach(skeleton: Skeleton3D, bone_name: String, visual: Node3D) -> void:
	if skeleton.find_bone(bone_name) == -1:
		return
	var attachment := BoneAttachment3D.new()
	attachment.bone_name = bone_name
	skeleton.add_child(attachment)
	attachment.add_child(visual)


## A strip of filthy red cloth wound round the jaw and nose, knotted behind.
## Made to sit on FACE_BONE.
static func face_rag(color := RAG_COLOR) -> Node3D:
	var cloth := _material(color, 1.0)
	var rag := Node3D.new()
	rag.name = "FaceRag"
	var wrap := CylinderMesh.new()
	wrap.top_radius = 0.09
	wrap.bottom_radius = 0.074
	wrap.height = 0.08
	wrap.radial_segments = 20
	wrap.rings = 1
	wrap.material = cloth
	rag.add_child(_mesh(wrap, Vector3(0.0, -0.025, 0.038), Vector3(1.0, 1.0, 1.28)))
	var knot := SphereMesh.new()
	knot.radius = 0.025
	knot.height = 0.045
	knot.material = cloth
	rag.add_child(_mesh(knot, Vector3(0.0, -0.005, -0.065)))
	for side: float in [-1.0, 1.0]:
		var tail := BoxMesh.new()
		tail.size = Vector3(0.03, 0.12, 0.008)
		tail.material = cloth
		var tail_instance := _mesh(tail, Vector3(side * 0.018, -0.06, -0.075))
		tail_instance.rotation = Vector3(0.25, 0.0, side * 0.2)
		rag.add_child(tail_instance)
	return rag


## A dented plate of sheet metal over the shoulder, held by a strap. Made to
## sit on SHOULDER_BONE.
static func shoulder_plate() -> Node3D:
	var plate := Node3D.new()
	plate.name = "ShoulderPlate"
	var shell := SphereMesh.new()
	shell.radius = 0.085
	shell.height = 0.085
	shell.is_hemisphere = true
	shell.radial_segments = 12
	shell.rings = 4
	shell.material = _material(METAL_COLOR, 0.55, 0.7)
	var shell_instance := _mesh(shell, Vector3(0.0, 0.02, 0.0), Vector3(1.0, 1.2, 1.25))
	plate.add_child(shell_instance)
	var strap := TorusMesh.new()
	strap.inner_radius = 0.052
	strap.outer_radius = 0.064
	strap.rings = 12
	strap.ring_segments = 4
	strap.material = _material(Color(0.12, 0.09, 0.07), 0.8)
	plate.add_child(_mesh(strap, Vector3(0.0, 0.07, 0.0)))
	return plate


static func _material(color: Color, roughness: float, metallic := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


static func _mesh(mesh: Mesh, offset: Vector3, scale_by := Vector3.ONE) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = offset
	instance.scale = scale_by
	return instance
