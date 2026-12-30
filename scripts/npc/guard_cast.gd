class_name GuardCast
extends RefCounted
## The other half of each company's guard post: who relieves the guard who's
## always been there (GuardRota). Each is that guard's own class with some of
## its variables changed, "look" added to rather than replaced.
##
## By the post's "company" meta (Megablock._post_guards); Morami posts its own.
## "from" is when the usual guard starts, then when the relief does. They're
## clear of curfew, and not all at once.

const COMPANIES := {
	"wesland": {
		"from": [7.5, 19.5],
		"set": {
			"npc_id": "wesland_guard_night", "display_name": "Officer Pell", "dialogue_id": "wesland_guard_night",
			"examine": "Orange plate, WESLAND across the chest, a badge number with a scratch through the last digit. A size smaller than the usual slab, if you can call that small. The sight behind the visor keeps drifting to the clock over the stairs.",
			"voice": {"pitch": 118.0, "vowels": "eai", "rasp": 0.35, "rate": 1.0},
			"look": {"height": 1.07, "build": 1.24},
		},
	},
	"dagbore": {
		"from": [18.5, 6.5],
		"set": {
			"npc_id": "dagbore_guard_day", "display_name": "Warden Tull", "dialogue_id": "dagbore_guard_day",
			"examine": "The same iron, the same horns, the same shield, and somebody else inside. This one's polished the bronze. There's a row of small neat scratches down the edge of the shield, in fives.",
			"voice": {"pitch": 92.0, "vowels": "aeo", "rasp": 0.5, "rate": 0.95},
			"look": {"height": 1.1, "build": 1.32},
		},
	},
	"runetech": {
		"from": [20.5, 8.5],
		"set": {
			"npc_id": "rune_guard_day", "display_name": "Contractor Lisk", "dialogue_id": "rune_guard_day",
			"examine": "Gunmetal plate with a green stripe down it. This one fits. A lanyard says HELLO I'M and then nothing. The green sight in the visor looks at your pockets first and works outwards.",
			"voice": {"pitch": 150.0, "vowels": "iea", "rasp": 0.2, "rate": 1.15},
			"look": {"height": 1.03, "build": 1.14},
		},
	},
	"morami": {
		"from": [9.0, 20.0],
		"set": {
			"npc_id": "morami_guard_night", "display_name": "Warden Sato", "dialogue_id": "morami_guard_night",
			"examine": "White plate, a gold camellia, not one mark on any of it. You'd swear it was the same warden, but this one stands a hand taller and hums, very quietly, always the same four notes.",
			"voice": {"pitch": 112.0, "vowels": "oei", "rasp": 0.1, "rate": 0.8},
			"look": {"height": 1.18, "build": 1.26},
		},
	},
}


## Changes `guard`, before it's added, by `changes` (its variables).
static func recast(guard: Node3D, changes: Dictionary) -> void:
	for key: String in changes:
		if key == "look":
			var look: Dictionary = (guard.get("look") as Dictionary).duplicate()
			look.merge(changes[key], true)
			guard.set("look", look)
		elif guard.get(key) is Array:
			(guard.get(key) as Array).assign(changes[key])
		else:
			guard.set(key, changes[key])


## A rota for `usual`, already on the post, and `relief`, both in the tree.
## It still needs its `way_home`, and adding.
static func rota(company: String, usual: SecurityOfficer, relief: SecurityOfficer, post: Vector3, facing: Vector3) -> GuardRota:
	var result := GuardRota.new()
	result.name = company.to_pascal_case() + "Rota"
	result.id = company
	result.members = [usual, relief] as Array[Node3D]
	result.hours.assign(COMPANIES[company]["from"])
	result.post = post
	result.facing = facing
	return result


## The doorway off the concourse the townsfolk would go home by.
static func nearest_way_out(from: Vector3) -> Vector3:
	var best := Townsfolk.HOME_DOORS[0]
	for door in Townsfolk.HOME_DOORS:
		if door.distance_squared_to(from) < best.distance_squared_to(from):
			best = door
	return best
