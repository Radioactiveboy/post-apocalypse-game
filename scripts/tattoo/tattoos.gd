class_name Tattoos
extends RefCounted
## The designs Sumire Onda will put on you at the Sumi-ba (SumiBa): one, for
## good. Each is a full back and both arms (TattooInk) and a small lasting
## benefit, which Progression adds to what the skill of the same name gives.
##
## The black's soot and glue like anybody's. The colour is one of the three
## metals out of Deep Shaft 7, ground wet on a stone.

const DEFS := {
	"dragon": {
		"name": "Rising dragon", "kanji": "昇龍", "ink": "veyrite",
		"blurb": "Climbs from the small of your back with its claws out.",
		"cost": {"veyrite": 4, "imperial_kin": 40},
		"skill": "strength", "bonus": 0.08, "health": 0.0,
		"color": Color(0.1, 0.8, 0.66),
	},
	"carp": {
		"name": "Carp upstream", "kanji": "鯉", "ink": "lachrym",
		"blurb": "Swims up a waterfall, and doesn't get out of breath.",
		"cost": {"lachrym": 3, "imperial_kin": 40},
		"skill": "endurance", "bonus": 0.16, "health": 0.0,
		"color": Color(0.62, 0.4, 0.98),
	},
	"tortoise": {
		"name": "Old tortoise", "kanji": "玄亀", "ink": "ossium",
		"blurb": "Ten thousand years old. Has been hit before.",
		"cost": {"ossium": 3, "imperial_kin": 40},
		"skill": "toughness", "bonus": 0.05, "health": 0.0,
		"color": Color(0.88, 0.82, 0.68),
	},
	"crown": {
		"name": "The Kings' crown", "kanji": "王冠", "ink": "veyrite",
		"blurb": "Three spikes over a barbell. Everybody can read it.",
		"cost": {"veyrite": 2, "ossium": 2, "lachrym": 2, "imperial_kin": 60},
		"skill": "", "bonus": 0.0, "health": 15.0,
		"color": Color(1.0, 0.55, 0.16),
	},
}
const ORDER: Array[String] = ["dragon", "carp", "tortoise", "crown"]


static func title(design: String) -> String:
	return DEFS[design]["name"]


## What `design` adds to `skill`, as a fraction ("" for bare skin adds nothing).
static func bonus(design: String, skill: String) -> float:
	var def: Dictionary = DEFS.get(design, {})
	return float(def["bonus"]) if def.get("skill", "") == skill and skill != "" else 0.0


static func bonus_health(design: String) -> float:
	return float((DEFS.get(design, {}) as Dictionary).get("health", 0.0))


## What it does for you, in the Skills page's words.
static func describe(design: String) -> String:
	var def: Dictionary = DEFS[design]
	if def["skill"] == "":
		return "+%d max health" % roundi(def["health"])
	return Progression.SKILLS[def["skill"]]["format"] % roundi(float(def["bonus"]) * 100.0)
