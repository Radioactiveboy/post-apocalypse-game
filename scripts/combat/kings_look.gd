class_name KingsLook
extends RefCounted
## What the Kronos Kings wear: gym kit. Singlets, stringers, sleeveless
## sweatshirts, joggers and trainers in the Kings' red, black and grey, with
## something on the head that's either for the gym (a sweatband, a cap, a
## boxer's headguard) or that somebody's welded up to be hit in (NpcGear's strap_helmet and pot_helmet, the
## wardrobe's scrap_helm).
## Whoever's on guard has a helmet or a mask, and a pauldron; the Reps and
## the ones off shift haven't.
##
## Everything here is an NpcLook. Each gives a different one for each `k`, so
## count along a group and no two standing together match.

const RED := Color(0.6, 0.09, 0.075)
const DARK_RED := Color(0.42, 0.07, 0.06)
const BLACK := Color(0.15, 0.15, 0.16)
const CHARCOAL := Color(0.3, 0.3, 0.32)
const GREY := Color(0.62, 0.62, 0.62)
const BONE := Color(0.85, 0.8, 0.7)
const AMBER := Color(1.0, 0.6, 0.18)
const LEATHER := Color(0.24, 0.13, 0.08)
const STEEL := Color(0.42, 0.4, 0.37)
const RUST := Color(0.36, 0.22, 0.14)

## On guard, armed: the pauldron goes on over these.
const GUARD_KITS: Array[Dictionary] = [
	{"outfit": ["gym_singlet", "joggers", "trainers", "scrap_helm"], "top": RED, "legs": BLACK, "prints": {"gym_singlet": "crown", "joggers": "stripes", "scrap_helm": "crown"}, "gear": [["weight_belt", LEATHER]]},
	{"outfit": ["cutoff_sweatshirt", "joggers", "trainers"], "top": CHARCOAL, "legs": GREY, "prints": {"cutoff_sweatshirt": "kronos"}, "gear": [["strap_helmet", STEEL]]},
	{"outfit": ["gym_stringer", "joggers", "trainers", "ski_mask"], "top": BLACK, "legs": DARK_RED, "hat": DARK_RED, "prints": {"gym_stringer": "crown", "joggers": "stripes"}, "gear": [["weight_belt", BLACK]]},
	{"outfit": ["gym_tee", "gym_trunks", "trainers"], "top": BONE, "legs": RED, "prints": {"gym_tee": "lift", "gym_trunks": "stripes"}, "gear": [["pot_helmet", STEEL]]},
	{"outfit": ["sweatshirt", "joggers", "trainers", "balaclava"], "top": RED, "legs": RED, "hat": BLACK, "prints": {"sweatshirt": "stripes", "joggers": "stripes"}},
	{"outfit": ["gym_singlet", "gym_trunks", "trainers"], "top": BLACK, "legs": BLACK, "prints": {"gym_singlet": "stripes", "gym_trunks": "amber"}, "gear": [["strap_helmet", RUST], ["weight_belt", LEATHER]]},
	{"outfit": ["cutoff_sweatshirt", "gym_trunks", "trainers", "scrap_helm"], "top": GREY, "legs": BLACK, "prints": {"cutoff_sweatshirt": "crown", "scrap_helm": "stripe"}},
	{"outfit": ["gym_stringer", "joggers", "trainers"], "top": RED, "legs": CHARCOAL, "prints": {"gym_stringer": "number", "joggers": "amber"}, "gear": [["pot_helmet", RUST], ["weight_belt", LEATHER]]},
]
## Reps and the ones off shift.
const GYM_KITS: Array[Dictionary] = [
	{"outfit": ["gym_stringer", "joggers", "trainers"], "top": BONE, "legs": BLACK, "prints": {"gym_stringer": "lift", "joggers": "stripes"}, "gear": [["headband", RED]]},
	{"outfit": ["gym_singlet", "gym_trunks", "trainers"], "top": RED, "legs": BLACK, "prints": {"gym_singlet": "number", "gym_trunks": "stripes"}, "gear": [["headguard", LEATHER]]},
	{"outfit": ["cutoff_sweatshirt", "joggers", "trainers", "ball_cap"], "top": GREY, "legs": CHARCOAL, "hat": RED, "prints": {"cutoff_sweatshirt": "kronos", "ball_cap": "crown"}},
	{"outfit": ["gym_tee", "joggers", "trainers"], "top": BLACK, "legs": GREY, "prints": {"gym_tee": "crown"}, "gear": [["towel", Color(0.58, 0.54, 0.46)]], "bald": true},
	{"outfit": ["gym_stringer", "gym_trunks", "trainers"], "top": CHARCOAL, "legs": RED, "prints": {"gym_stringer": "stripes", "gym_trunks": "stripes"}, "gear": [["weight_belt", LEATHER], ["hood_wrap", BLACK]]},
	{"outfit": ["sweatshirt", "gym_trunks", "trainers"], "top": BLACK, "legs": GREY, "prints": {"sweatshirt": "crown"}, "gear": [["beanie", DARK_RED]]},
	{"outfit": ["gym_singlet", "joggers", "trainers"], "top": GREY, "legs": DARK_RED, "prints": {"gym_singlet": "crown", "joggers": "stripes"}, "gear": [["towel", DARK_RED], ["headband", BONE]]},
	{"outfit": ["sweatshirt", "joggers", "trainers", "balaclava"], "top": GREY, "legs": GREY, "hat": RED, "prints": {"sweatshirt": "kronos"}},
	{"outfit": ["gym_tee", "gym_trunks", "trainers", "ball_cap"], "top": RED, "legs": CHARCOAL, "hat": BLACK, "prints": {"gym_tee": "stripes", "gym_trunks": "amber", "ball_cap": "crown"}},
]
const SHOES: Array[Color] = [Color(1.0, 0.97, 0.92), Color(0.72, 0.36, 0.32), Color(0.4, 0.4, 0.42)]
const WRAPS: Array[Color] = [Color(0.8, 0.25, 0.2), Color(1.2, 1.15, 1.05), Color(0.35, 0.33, 0.32)]
const HAIR: Array[Color] = [Color(0.3, 0.27, 0.25), Color(0.1, 0.09, 0.08), Color(0.5, 0.35, 0.2)]


## A King on guard. `more` goes on top (a face, a height).
static func guard(k: int, more := {}) -> Dictionary:
	var look := _dress(GUARD_KITS, k, more)
	(look["outfit"] as Array).append("learning_mma_fighting_gloves")
	(look["gear"] as Array).append(["pauldron", BrutalistKit.KINGS_RED])
	return look


## A Rep, hands taped, or with `taped` false a King with nothing to do.
static func gym(k: int, more := {}, taped := true) -> Dictionary:
	var look := _dress(GYM_KITS, k, more)
	look["sweat"] = look.get("sweat", true)
	if taped:
		(look["outfit"] as Array).append("learning_mma_fighting_gloves")
	return look


static func _dress(kits: Array[Dictionary], k: int, more: Dictionary) -> Dictionary:
	var look: Dictionary = kits[posmod(k, kits.size())].duplicate(true)
	look["gear"] = look.get("gear", [])
	look["boots"] = SHOES[posmod(k, SHOES.size())]
	look["wraps"] = WRAPS[posmod(k / 2, WRAPS.size())]
	look["hair"] = HAIR[posmod(k, HAIR.size())]
	look["body"] = "bruiser"
	look["scars"] = posmod(k * 3, CharacterLook.SCAR_SETS + 1)
	look.merge(more, true)
	return look
