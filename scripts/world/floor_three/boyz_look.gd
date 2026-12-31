class_name BoyzLook
extends RefCounted
## What Jakob's Boyz wear: whatever they came down from Floor 4 in and
## whatever they've had off people since. Work clothes, long coats, masks and
## goggles for the muzzle smoke, bandages where a gun's gone wrong, and on
## every one of them a rag or a scarf in the green that comes off copper pipe.
##
## Everything here is an NpcLook. Count along a group with `k` and no two
## standing together match.

## The colour of old copper: what they tie on, and paint with.
const VERDIGRIS := Color(0.2, 0.6, 0.5)
const DARK_GREEN := Color(0.12, 0.34, 0.29)
const BLACK := Color(0.16, 0.16, 0.18)
const SOOT := Color(0.32, 0.31, 0.3)
const MUD := Color(0.5, 0.42, 0.32)
const CANVAS := Color(0.62, 0.56, 0.44)
const RUST := Color(0.5, 0.27, 0.16)

## "wear" is what a body can be stripped of, as in ThugLook.KITS.
const KITS: Array[Dictionary] = [
	{  # Goggles pushed down, scarf up, dockers' overalls.
		"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "toigo_gloves_short"], "top": CANVAS, "legs": MUD, "wraps": MUD,
		"gear": [["face_rag", VERDIGRIS], ["goggles", Color(0.7, 0.42, 0.12)], ["beanie", BLACK]],
		"wear": {"hands": ["work_gloves", "toigo_gloves_short"], "feet": ["hobnail_boots", "toigo_ankle_boots_male"]},
	},
	{  # Shaved, inked, sleeves off, tin on one shoulder.
		"outfit": ["cutoff_sweatshirt", "cortu_cargo_pants", "toigo_ankle_boots_male", "learning_mma_fighting_gloves"], "top": SOOT, "legs": BLACK, "wraps": CANVAS,
		"bald": true, "build": 1.14, "height": 1.03, "skin_texture": "tattooed", "body": "bruiser", "gear": [["pauldron", VERDIGRIS], ["scarf", DARK_GREEN]],
		"wear": {"back": ["scrap_pauldron", "pauldron"], "legs": ["patched_trousers", "cortu_cargo_pants"], "feet": ["hobnail_boots", "toigo_ankle_boots_male"]},
	},
	{  # Hood up, breathing through a tin.
		"outfit": ["sweatshirt", "cortu_cargo_pants", "shoes02", "toigo_gloves_short"], "top": BLACK, "legs": SOOT, "wraps": BLACK,
		"gear": [["hood_wrap", DARK_GREEN], ["respirator", Color(0.4, 0.42, 0.36)], ["satchel", Color(0.28, 0.2, 0.13)]], "build": 0.95,
		"wear": {"torso": ["stained_sweater", "sweatshirt"], "legs": ["patched_trousers", "cortu_cargo_pants"]},
	},
	{  # Somebody's good suit, and a scarf to go with it.
		"outfit": ["male_casualsuit01", "shoes03", "jujube_newsboy_cap", "rehmanpolanski_moustache_viking"], "top": Color(0.52, 0.46, 0.42), "legs": SOOT, "hat": RUST,
		"gear": [["scarf", VERDIGRIS]], "wear": {},
	},
	{  # Biker's lid, for his own gun's sake.
		"outfit": ["male_casualsuit05", "toigo_ankle_boots_male", "culturalibre_motorcycle_helmet", "toigo_gloves_short"], "top": Color(0.45, 0.42, 0.4), "legs": BLACK, "hat": VERDIGRIS, "wraps": BLACK, "build": 1.05,
		"wear": {"feet": ["hobnail_boots", "toigo_ankle_boots_male"]},
	},
	{  # A boy, in both senses.
		"outfit": ["gym_singlet", "joggers", "trainers", "ski_mask"], "top": CANVAS, "legs": SOOT, "hat": DARK_GREEN, "height": 0.95, "build": 0.9, "young": true,
		"gear": [["satchel", Color(0.3, 0.24, 0.16)]], "wear": {},
	},
	{  # Beard, wool hat, two jumpers.
		"outfit": ["toigo_fisherman_sweater", "toigo_wool_pants", "toigo_ankle_boots_male", "aethelraed_unraed_cloche_hat", "learning_mma_fighting_gloves", "wdg_scruffy_beard"], "top": MUD, "legs": SOOT, "hat": DARK_GREEN, "wraps": CANVAS,
		"gear": [["scarf", VERDIGRIS]],
		"wear": {"hands": ["knuckle_wraps", "learning_mma_fighting_gloves"], "legs": ["patched_trousers", "toigo_wool_pants"], "feet": ["hobnail_boots", "toigo_ankle_boots_male"]},
	},
	{  # Pot on his head, apron full of shells.
		"outfit": ["sweatshirt", "toigo_wool_pants", "shoes03", "toigo_gloves_short"], "top": RUST, "legs": MUD, "wraps": MUD,
		"gear": [["pot_helmet", Color(0.38, 0.46, 0.42)], ["face_rag", BLACK], ["apron", Color(0.24, 0.2, 0.15)]],
		"wear": {"torso": ["stained_sweater", "sweatshirt"], "legs": ["patched_trousers", "toigo_wool_pants"]},
	},
]
const RACES: Array[String] = ["caucasian", "african", "asian"]


## One of the Boyz. `more` goes on top.
static func boy(k: int, more := {}) -> Dictionary:
	var look: Dictionary = KITS[posmod(k, KITS.size())].duplicate(true)
	var young: bool = look.get("young", false)
	look["height"] = look.get("height", 0.99) + 0.012 * (k * 5 % 4)
	look["build"] = look.get("build", 0.98) + 0.015 * (k * 3 % 4)
	look["boots"] = Color.WHITE * (0.55 + 0.1 * (k % 4))
	look["hair"] = KingsLook.HAIR[posmod(k, KingsLook.HAIR.size())]
	if not look.has("body"):
		look["body"] = "slight" if young else ["wiry", "cut"][k % 2]
	look["scars"] = posmod(k * 3 + 1, CharacterLook.SCAR_SETS + 1)
	look["face"] = NpcCast.face_for({"seed": 7300 + k * 13, "race": RACES[posmod(k, 3)], "age": 0.1 if young else 0.25 + 0.09 * (k % 6)})
	if look.has("skin_texture"):
		look["face"]["skin_texture"] = look["skin_texture"]
	look.merge(more, true)
	return look
