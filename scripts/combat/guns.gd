class_name Guns
extends RefCounted
## Firearms: how each one shoots, and how it sits in the hands.
##
## A gun is an item worn in the "weapon" equipment slot, like a melee weapon
## (Weapons), but Gun fires it instead of Fists swinging it, and GunArms
## points it. The models are in assets/weapons/runetech.glb
## (tools/weapons/export_runetech.py) and boyz.glb (export_boyz.py), one mesh per gun named by item id,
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
## - "sound": what it sounds like (GunSounds.SHOTS), and "works": what loading it
##   does (GunSounds.WORKS); "drops": what it throws out as it fires, if it does;
## - "misfire": how often it only clicks. The round's gone all the same.
const DEFS := {
	"rune_pistol": {
		"damage": 24.0, "pellets": 1, "range": 45.0, "ammo": "pistol_rounds", "magazine": 10,
		"interval": 0.24, "auto": false, "reload": 1.4, "spread": Vector2(0.5, 2.8), "bloom": 0.9, "kick": 1.1,
		"muzzle": Vector3(0.0, 0.092, 0.17), "support": Vector3(0.016, -0.012, 0.014), "wraps": true, "stock": 0.0, "sound": "pistol", "works": "magazine", "drops": "casing",
	},
	"rune_smg": {
		"damage": 13.0, "pellets": 1, "range": 38.0, "ammo": "pistol_rounds", "magazine": 24,
		"interval": 0.09, "auto": true, "reload": 1.9, "spread": Vector2(1.3, 4.2), "bloom": 0.45, "kick": 0.42,
		"muzzle": Vector3(0.0, 0.09, 0.345), "support": Vector3(0.0, 0.062, 0.215), "wraps": false, "stock": 0.29, "sound": "smg", "works": "smg", "drops": "casing",
	},
	"rune_shotgun": {
		"damage": 10.0, "pellets": 8, "range": 24.0, "ammo": "shotgun_shells", "magazine": 5,
		"interval": 0.9, "auto": false, "reload": 0.55, "by_shell": true, "pump": true, "spread": Vector2(3.2, 5.0), "bloom": 0.0, "kick": 3.4,
		"muzzle": Vector3(0.0, 0.097, 0.61), "support": Vector3(0.0, 0.05, 0.33), "wraps": false, "stock": 0.36, "sound": "shotgun", "works": "shells", "drops": "hull",
	},
	# Drax's own (tools/weapons/drax.py), on its contractors and nobody's
	# shelf: slower than an SMG, hits harder, and sits still while it does it.
	"drax_carbine": {
		"damage": 24.0, "pellets": 1, "range": 62.0, "ammo": "pistol_rounds", "magazine": 24,
		"interval": 0.13, "auto": true, "reload": 2.1, "spread": Vector2(0.45, 2.6), "bloom": 0.3, "kick": 0.5,
		"muzzle": Vector3(0.0, 0.095, 0.47), "support": Vector3(0.0, 0.048, 0.235), "wraps": false, "stock": 0.35, "sound": "drax", "works": "drax", "drops": "casing",
	},
	# What Jakob's Boyz make on Floor 3 (tools/weapons/boyz.py): they hit as
	# hard as the real thing, when they go off and where they point.
	"pipe_pistol": {
		"damage": 27.0, "pellets": 1, "range": 34.0, "ammo": "pistol_rounds", "magazine": 1,
		"interval": 0.35, "auto": false, "reload": 0.95, "spread": Vector2(1.9, 5.0), "bloom": 1.2, "kick": 1.9, "misfire": 0.08,
		"muzzle": Vector3(0.0, 0.083, 0.17), "support": Vector3(0.016, -0.012, 0.014), "wraps": true, "stock": 0.0, "sound": "pipe", "works": "pipe",
	},
	"slam_gun": {
		"damage": 10.0, "pellets": 9, "range": 18.0, "ammo": "shotgun_shells", "magazine": 1,
		"interval": 0.5, "auto": false, "reload": 1.05, "by_shell": true, "pump": true, "spread": Vector2(5.0, 7.5), "bloom": 0.0, "kick": 4.4, "misfire": 0.06,
		"muzzle": Vector3(0.0, 0.088, 0.572), "support": Vector3(0.0, 0.05, 0.33), "wraps": false, "stock": 0.36, "sound": "slam", "works": "shells", "drops": "hull",
	},
	"rattler": {
		"damage": 11.0, "pellets": 1, "range": 30.0, "ammo": "pistol_rounds", "magazine": 18,
		"interval": 0.115, "auto": true, "reload": 2.3, "spread": Vector2(2.6, 6.0), "bloom": 0.7, "kick": 0.65, "misfire": 0.05,
		"muzzle": Vector3(0.0, 0.087, 0.31), "support": Vector3(0.0, 0.02, 0.15), "wraps": false, "stock": 0.29, "sound": "rattler", "works": "smg", "drops": "casing",
	},
	# Jakob's own. It was for hanging girders, and it always goes off.
	"final_notice": {
		"damage": 44.0, "pellets": 1, "range": 36.0, "ammo": "rivets", "magazine": 8,
		"interval": 0.46, "auto": true, "reload": 2.9, "spread": Vector2(1.2, 4.6), "bloom": 1.0, "kick": 2.6,
		"muzzle": Vector3(0.0, 0.105, 0.6), "support": Vector3(0.0, 0.05, 0.31), "wraps": false, "stock": 0.34, "sound": "rivet", "works": "rivets",
	},
}


static func is_gun(id: String) -> bool:
	return DEFS.has(id)


## The item is ammunition for one of them.
static func is_ammo(id: String) -> bool:
	return DEFS.values().any(func(def: Dictionary) -> bool: return def["ammo"] == id)


## What it does to whoever's in front of it, for the item tooltip.
static func describe(id: String) -> String:
	var def: Dictionary = DEFS[id]
	var damage := "%d" % int(def["damage"]) if def["pellets"] == 1 else "%d x %d" % [int(def["damage"]), def["pellets"]]
	return "Damage %s, holds %d %s%s" % [damage, def["magazine"], Items.display_name(def["ammo"]).to_lower(), ", fully automatic" if def["auto"] else ""] + (". Doesn't always go off" if def.has("misfire") else "")


## The guns that take this ammunition, for its tooltip.
static func fits(ammo: String) -> String:
	var names: PackedStringArray = []
	for id: String in DEFS:
		if DEFS[id]["ammo"] == ammo:
			names.append(Items.display_name(id))
	return "Fits: %s" % ", ".join(names)
