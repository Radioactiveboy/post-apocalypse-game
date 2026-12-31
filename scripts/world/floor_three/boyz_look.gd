class_name BoyzLook
extends RefCounted
## What Jakob's Boyz wear. They were Mechanicators, who ran the block's plant,
## and they came down from it in what they had on: boilersuits, leather
## aprons, welding masks with teeth painted on, cutting gear on their backs,
## and a good deal of the machinery bolted to them since. On every one of them
## something's the green that comes off copper pipe.
##
## Everything here is an NpcLook; the heavy pieces are MechanicatorGear's.
## Count along a group with `k` and no two standing together match.

## The colour of old copper: what they tie on, and paint with.
const VERDIGRIS := Color(0.2, 0.6, 0.5)
const DARK_GREEN := Color(0.12, 0.34, 0.29)
const BLACK := Color(0.16, 0.16, 0.18)
const SOOT := Color(0.32, 0.31, 0.3)
const MUD := Color(0.5, 0.42, 0.32)
const CANVAS := Color(0.62, 0.56, 0.44)
const RUST := Color(0.5, 0.27, 0.16)
const HIDE := Color(0.26, 0.17, 0.1)
## Works issue, faded: the boilersuit most of them were given.
const ISSUE := Color(0.36, 0.46, 0.44)

## "wear" is what a body can be stripped of, as in ThugLook.KITS.
const KITS: Array[Dictionary] = [
	{  # Mask down, tools on. Most of what people see of them.
		"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "toigo_gloves_short"], "top": ISSUE, "wraps": HIDE,
		"gear": [["weld_mask", Color.WHITE], ["weight_belt", HIDE], ["tool_belt", Color.WHITE], ["scarf", VERDIGRIS]],
		"wear": {"hands": ["work_gloves", "toigo_gloves_short"], "feet": ["hobnail_boots", "toigo_ankle_boots_male"]},
	},
	{  # The furnace man: sleeves off, hide apron, a door for a face and half a gearbox on his shoulder.
		"outfit": ["cutoff_sweatshirt", "cortu_cargo_pants", "toigo_ankle_boots_male", "toigo_gloves_short"], "top": SOOT, "legs": BLACK, "wraps": HIDE,
		"bald": true, "build": 1.16, "height": 1.05, "skin_texture": "tattooed", "body": "bruiser",
		"gear": [["weld_plate", Color.WHITE], ["apron", HIDE], ["cog_pad", Color.WHITE]],
		"wear": {"back": ["scrap_pauldron", "cog_pad"], "legs": ["patched_trousers", "cortu_cargo_pants"], "feet": ["hobnail_boots", "toigo_ankle_boots_male"]},
	},
	{  # The cutter: gas on his back, breathing through a tin.
		"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "toigo_gloves_short"], "top": RUST, "wraps": BLACK,
		"gear": [["torch_rig", Color.WHITE], ["hood_wrap", DARK_GREEN], ["goggles", Color(0.35, 0.8, 0.6)], ["respirator", Color(0.4, 0.42, 0.36)]],
		"wear": {"hands": ["work_gloves", "toigo_gloves_short"], "feet": ["hobnail_boots", "toigo_ankle_boots_male"]},
	},
	{  # Mask up, to see what he's hit.
		"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "rehmanpolanski_moustache_viking"], "top": CANVAS,
		"gear": [["weld_mask_up", Color(0.75, 0.95, 0.88)], ["weight_belt", HIDE], ["tool_belt", Color.WHITE], ["scarf", DARK_GREEN]],
		"wear": {"feet": ["hobnail_boots", "toigo_ankle_boots_male"]},
	},
	{  # Pressure man. A boiler's his idea of light work.
		"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "toigo_gloves_short"], "top": BLACK, "wraps": MUD, "build": 1.08, "body": "bruiser",
		"gear": [["weld_plate", Color(0.8, 0.86, 0.84)], ["cog_pad", Color(0.8, 1.0, 0.92)], ["weight_belt", HIDE]],
		"wear": {"back": ["scrap_pauldron", "cog_pad"], "feet": ["hobnail_boots", "toigo_ankle_boots_male"]},
	},
	{  # The apprentice, in a mask made for somebody else.
		"outfit": ["gym_singlet", "toigo_wool_pants", "toigo_ankle_boots_male", "toigo_gloves_short"], "top": CANVAS, "legs": SOOT, "wraps": HIDE, "height": 0.95, "build": 0.92, "young": true,
		"gear": [["weld_plate_up", Color.WHITE], ["satchel", Color(0.3, 0.24, 0.16)], ["scarf", VERDIGRIS]],
		"wear": {"legs": ["patched_trousers", "toigo_wool_pants"]},
	},
	{  # Forty years on the pumps, and the beard to show for it.
		"outfit": ["toigo_fisherman_sweater", "toigo_wool_pants", "toigo_ankle_boots_male", "toigo_gloves_short", "wdg_scruffy_beard"], "top": MUD, "legs": SOOT, "wraps": HIDE,
		"gear": [["beanie", DARK_GREEN], ["goggles", Color(0.7, 0.42, 0.12)], ["apron", Color(0.2, 0.15, 0.1)], ["tool_belt", Color.WHITE]],
		"wear": {"torso": ["stained_sweater", "toigo_fisherman_sweater"], "legs": ["patched_trousers", "toigo_wool_pants"], "feet": ["hobnail_boots", "toigo_ankle_boots_male"]},
	},
	{  # Another cutter, who doesn't care to see what he's doing.
		"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "toigo_gloves_short"], "top": SOOT, "wraps": MUD,
		"gear": [["weld_mask", Color(0.62, 0.62, 0.66)], ["torch_rig", Color(0.85, 0.85, 0.85)], ["face_rag", VERDIGRIS]],
		"wear": {"hands": ["work_gloves", "toigo_gloves_short"], "feet": ["hobnail_boots", "toigo_ankle_boots_male"]},
	},
]
## What they've bolted on over it since the shooting started, whoever it was
## that found it first: [kinds, chance]. None of them has the lot. "_" is an arm or a leg, and each side takes its own chance.
const SCRAP: Array = [
	[["chest_sign", "chest_boiler", "chest_grate"], 0.55],
	[["arm_pipe_", "arm_rebar_", "arm_plate_"], 0.45],
	[["shin_plate_", "shin_tread_"], 0.35],
	[["pad_tread"], 0.3],
]
## How many of them never got round to it.
const GOES_WITHOUT := 0.3
const LUCK := 9015
## Nobody straps a radiator on over these.
const IN_THE_WAY := {"chest_": ["apron", "satchel"], "pad_tread": ["cog_pad"]}
const RACES: Array[String] = ["caucasian", "african", "asian"]
## Jakob: black plate from the neck down and a boiler to carry it, over the
## biggest boilersuit they ever issued. The plate's cut to the survivor's own
## body, so he's only scaled (SecurityArmour).
const JAKOB := {
	"outfit": ["male_worksuit01", "toigo_fisherman_sweater", "rehmanpolanski_viking_boots", "toigo_gloves_short"], "top": Color(0.1, 0.1, 0.11), "boots": Color(0.14, 0.14, 0.15), "wraps": Color(0.13, 0.13, 0.14),
	"height": 1.13, "build": 1.26, "body": BodyShape.NONE, "bald": true, "scars": 3,
	"gear": [["jakob_plate", Color.WHITE], ["jakob_front", Color.WHITE], ["jakob_limbs", Color.WHITE], ["jakob_helm", Color.WHITE], ["jakob_pads", Color.WHITE], ["jakob_pack", Color.WHITE]],
}


## One of the Boyz. `more` goes on top.
static func boy(k: int, more := {}) -> Dictionary:
	var look: Dictionary = KITS[posmod(k, KITS.size())].duplicate(true)
	var young: bool = look.get("young", false)
	look["height"] = look.get("height", 0.99) + 0.012 * (k * 5 % 4)
	look["build"] = look.get("build", 1.0) + 0.015 * (k * 3 % 4)
	look["boots"] = Color.WHITE * (0.45 + 0.1 * (k % 4))
	look["hair"] = KingsLook.HAIR[posmod(k, KingsLook.HAIR.size())]
	if not look.has("body"):
		look["body"] = "slight" if young else ["wiry", "cut"][k % 2]
	look["scars"] = posmod(k * 3 + 1, CharacterLook.SCAR_SETS + 1)
	look["face"] = NpcCast.face_for({"seed": 7300 + k * 13, "race": RACES[posmod(k, 3)], "age": 0.1 if young else 0.25 + 0.09 * (k % 6)})
	if look.has("skin_texture"):
		look["face"]["skin_texture"] = look["skin_texture"]
	look["gear"].append_array(_scrap(k, look["gear"]))
	look.merge(more, true)
	return look


## Boy `k`'s share of the SCRAP. By luck, but the same luck every time, so he
## has on what he had on when the game was saved.
static func _scrap(k: int, already: Array, luck := LUCK) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = luck + k * 37
	if rng.randf() < GOES_WITHOUT:
		return []
	var worn: Array = already.map(func(gear: Array) -> String: return gear[0])
	var result: Array = []
	for bin: Array in SCRAP:
		var kinds: Array = bin[0]
		for side: String in (["l", "r"] if (kinds[0] as String).ends_with("_") else [""]):
			var kind: String = kinds[rng.randi() % kinds.size()] + side
			var lucky := rng.randf() < float(bin[1])
			var shade := rng.randf_range(0.72, 1.0)
			for start: String in IN_THE_WAY:
				if kind.begins_with(start) and (IN_THE_WAY[start] as Array).any(func(other: String) -> bool: return other in worn):
					lucky = false
			if lucky:
				result.append([kind, Color(shade, shade * rng.randf_range(0.93, 1.0), shade * rng.randf_range(0.88, 1.0))])
	return result


static func jakob() -> Dictionary:
	var look: Dictionary = JAKOB.duplicate(true)
	look["face"] = NpcCast.face_for({"seed": 7022, "race": "caucasian", "age": 0.5})
	return look
