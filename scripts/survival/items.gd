class_name Items
extends RefCounted
## Item definitions. "eat", "drink" and "heal" say what using one does;
## items without them are materials, kept for crafting later.

const DEFS := {
	"canned_food": {"name": "Canned beans", "eat": 35.0, "color": Color(0.7, 0.55, 0.3), "key": "1"},
	"water": {"name": "Water bottle", "drink": 45.0, "color": Color(0.35, 0.6, 0.85), "key": "2"},
	"medkit": {"name": "First aid kit", "heal": 40.0, "color": Color(0.85, 0.2, 0.2), "key": "3"},
	"scrap": {"name": "Scrap metal", "color": Color(0.5, 0.5, 0.52)},
}

## The order items show in the HUD and the action that uses each.
const USABLE := {
	"use_food": "canned_food",
	"use_water": "water",
	"use_medkit": "medkit",
}


static func display_name(id: String) -> String:
	return DEFS.get(id, {}).get("name", id)


static func is_usable(id: String) -> bool:
	var def: Dictionary = DEFS.get(id, {})
	return def.has("eat") or def.has("drink") or def.has("heal")


## Applies an item's effect to the stats.
static func apply(id: String, stats: SurvivalStats) -> void:
	var def: Dictionary = DEFS.get(id, {})
	if def.has("eat"):
		stats.eat(def["eat"])
	if def.has("drink"):
		stats.drink(def["drink"])
	if def.has("heal"):
		stats.heal(def["heal"])
