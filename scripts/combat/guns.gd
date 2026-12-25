class_name Guns
extends RefCounted
## Firearms: how each one shoots, and how it sits in the hands.
##
## A gun is an item worn in the "weapon" equipment slot, like a melee weapon
## (Weapons), but Gun fires it instead of Fists swinging it, and GunArms
## points it. The models are in assets/weapons/runetech.glb
## (tools/weapons/export_runetech.py), one mesh per gun named by item id,
## built round the grip: +Y runs up out of the fist and +Z down the barrel.

## Per gun:
## - "damage" (each pellet), "pellets", "range" (m);
## - "ammo": the item it takes, "magazine": how many it holds;
## - "interval": seconds between shots; "auto": keeps firing while held;
## - "reload": seconds for a full one, or for each shell with "by_shell";
## - "spread": how far off a shot can go (degrees) aimed and from the hip,
##   "bloom": how much each shot adds to that until it settles;
## - "kick": how far it throws the view up (degrees);
## - "muzzle": the end of the barrel; "support": where the left hand holds,
##   and "wraps" if that's round the right hand and not under the barrel;
## - "stock": how far in front of the shoulder the grip sits, 0 for a pistol;
## - "sound": GunSounds kind.
const DEFS := {
	"rune_pistol": {
		"damage": 24.0, "pellets": 1, "range": 45.0, "ammo": "pistol_rounds", "magazine": 10,
		"interval": 0.24, "auto": false, "reload": 1.4, "spread": Vector2(0.5, 2.8), "bloom": 0.9, "kick": 1.1,
		"muzzle": Vector3(0.0, 0.092, 0.17), "support": Vector3(0.016, -0.012, 0.014), "wraps": true, "stock": 0.0, "sound": "pistol",
	},
	"rune_smg": {
		"damage": 13.0, "pellets": 1, "range": 38.0, "ammo": "pistol_rounds", "magazine": 24,
		"interval": 0.09, "auto": true, "reload": 1.9, "spread": Vector2(1.3, 4.2), "bloom": 0.45, "kick": 0.42,
		"muzzle": Vector3(0.0, 0.09, 0.345), "support": Vector3(0.0, 0.062, 0.215), "wraps": false, "stock": 0.29, "sound": "smg",
	},
	"rune_shotgun": {
		"damage": 10.0, "pellets": 8, "range": 24.0, "ammo": "shotgun_shells", "magazine": 5,
		"interval": 0.9, "auto": false, "reload": 0.55, "by_shell": true, "pump": true, "spread": Vector2(3.2, 5.0), "bloom": 0.0, "kick": 3.4,
		"muzzle": Vector3(0.0, 0.097, 0.61), "support": Vector3(0.0, 0.05, 0.33), "wraps": false, "stock": 0.36, "sound": "shotgun",
	},
}
## A round that lands this high up somebody (m) lands on their head.
const HEAD_HEIGHT := 1.5
const HEAD_DAMAGE := 1.75


static func is_gun(id: String) -> bool:
	return DEFS.has(id)


## The item is ammunition for one of them.
static func is_ammo(id: String) -> bool:
	return DEFS.values().any(func(def: Dictionary) -> bool: return def["ammo"] == id)


## What it does to whoever's in front of it, for the item tooltip.
static func describe(id: String) -> String:
	var def: Dictionary = DEFS[id]
	var damage := "%d" % int(def["damage"]) if def["pellets"] == 1 else "%d x %d" % [int(def["damage"]), def["pellets"]]
	return "Damage %s, holds %d %s%s" % [damage, def["magazine"], Items.display_name(def["ammo"]).to_lower(), ", fully automatic" if def["auto"] else ""]


## The guns that take this ammunition, for its tooltip.
static func fits(ammo: String) -> String:
	var names: PackedStringArray = []
	for id: String in DEFS:
		if DEFS[id]["ammo"] == ammo:
			names.append(Items.display_name(id))
	return "Fits: %s" % ", ".join(names)
