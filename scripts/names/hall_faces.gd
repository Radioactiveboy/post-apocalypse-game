class_name HallFaces
extends RefCounted
## Who's in the Hall of Names' drawers: one person for each name on the
## sheet (tools/names/names_art.py has them in the same order), so that the
## picture on a drawer and the recording that stands up over the projector
## (HallGhost) are the same face.

const COUNT := 38
## Cells of the sheet with nobody on: one that says there's no signal, and one
## that's been wiped.
const SCRAMBLED := 38
const VACANT := 39
## The ones in the story.
const BRANNICK := 35
const QUILL := 36
const SALLOW := 37
## How old some of them were, where what's said of them gives it away.
const AGES := {4: 0.95, 0: 0.45, 1: 0.8, 13: 0.85, 19: 0.9, 22: 0.12, 28: 0.5, 30: 0.7, 36: 0.1, 37: 0.4}
## Read as women's names.
const WOMEN: Array[int] = [1, 4, 6, 8, 11, 14, 17, 19, 21, 23]
const OUTFITS: Array[Array] = [
	["sweatshirt", "cortu_cargo_pants", "toigo_ankle_boots_male"],
	["toigo_basic_tucked_t-shirt", "toigo_wool_pants", "shoes03"],
	["toigo_fisherman_sweater", "cortu_cargo_pants", "toigo_ankle_boots_male"],
	["male_casualsuit03", "shoes03"],
	["toigo_fisherman_sweater", "toigo_wool_pants", "shoes02"],
	["male_casualsuit05", "shoes02"],
]


## What NpcLook needs to make them.
static func look(i: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7100 + i * 13
	var race := "asian" if i < 26 else ("african" if i in [28, 31, 33] else "caucasian")
	var age: float = AGES.get(i, rng.randf_range(0.15, 0.9))
	var face := NpcFace.random(rng, {"race": race, "age": age})
	var shapes: Dictionary = face["shapes"]
	shapes.erase("eyebrows-angle-down")
	face["skin_texture"] = "%s_%s" % ["young" if age < 0.3 else "middleage" if age < 0.7 else "old", race]
	var grey := clampf((age - 0.5) * 3.4, 0.2, 1.7)
	var result := {
		"face": face, "outfit": OUTFITS[i % OUTFITS.size()], "hair": Color(grey, grey, grey),
		"top": Color.from_hsv(rng.randf(), 0.12, rng.randf_range(0.4, 0.65)), "height": rng.randf_range(0.9, 1.02), "build": rng.randf_range(0.85, 1.08),
	}
	if i in WOMEN:
		shapes.merge({"head-oval": 0.9, "chin-width-decr": 0.8, "chin-prominent-decr": 0.5, "nose-scale-horiz-decr": 0.5, "neck-scale-horiz-decr": 0.7, "eye-scale-incr": 0.4, "mouth-upperlip-volume-incr": 0.4, "eyebrows-trans-up": 0.4}, true)
		result["gear"] = [["hood_wrap", Color(0.4, 0.38, 0.36)]] if i % 2 == 0 else [["headband", Color(0.6, 0.57, 0.5)], ["scarf", Color(0.35, 0.33, 0.32)]]
		result["height"] = 0.9
		result["build"] = 0.82
	elif i % 6 == 3:
		result["gear"] = [["beanie", Color(0.26, 0.25, 0.24)]]
	elif i % 7 == 5:
		result["bald"] = true
	return result


## Them, standing in `parent`, facing its +Z.
static func person(parent: Node, i: int) -> CharacterModel:
	var model := CharacterModel.new()
	model.model_path = "res://assets/characters/player.glb"
	parent.add_child(model)
	model.add_clip_library("res://assets/characters/npc_clips.glb", "npc")
	NpcLook.apply(model, look(i))
	model.snap_facing(Vector3.BACK)
	model.use_clip("idle", "Idle")
	return model
