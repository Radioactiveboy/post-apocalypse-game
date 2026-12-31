class_name NpcGait
extends RefCounted
## How somebody carries themselves: which walk is theirs, how fast they go
## and the ways they stand about. Picked from their age, build and who they
## work for, always the same for the same person, unless NpcCast (or whoever
## makes them) says otherwise with "walk".
##
## The clips are motion capture (tools/character/npc_motion.py).

## Walk -> its pace (m/s), and what they're like stood still (Npc.IDLES).
const WALKS := {
	"Walk_Casual": {"pace": 1.3, "idles": ["Idle", "Idle_Look_Around", "Idle_Wait"]},
	"Walk_Easy": {"pace": 1.15, "idles": ["Idle", "Idle_Arms_Crossed", "Idle_Look_Around"]},
	"Walk_Cool": {"pace": 1.1, "idles": ["Idle_Pockets", "Idle", "Idle_Look_Around"]},
	"Walk_Pockets": {"pace": 1.1, "idles": ["Idle_Pockets", "Idle_Look_Around", "Idle_Pockets"]},
	"Walk_Proud": {"pace": 1.35, "idles": ["Idle_Hands_On_Hips", "Idle", "Idle_Arms_Crossed"]},
	"Walk_Rushed": {"pace": 1.9, "idles": ["Idle_Check_Watch", "Idle_Look_Around", "Idle_Wait"]},
	"Walk_Hands_Behind": {"pace": 1.1, "idles": ["Idle_Hands_Behind", "Idle", "Idle_Hands_Behind"]},
	"Walk_Stiff": {"pace": 0.9, "idles": ["Idle_Hands_Behind", "Idle", "Idle_Look_Around"]},
	"Walk_Heavy": {"pace": 1.15, "idles": ["Idle_Hands_On_Hips", "Idle", "Idle_Wait"]},
	"Walk_Strut": {"pace": 0.8, "idles": ["Idle_Tough", "Idle_Arms_Crossed", "Idle_Pockets"]},
	"Walk_Swagger": {"pace": 0.8, "idles": ["Idle_Tough", "Idle_Hands_On_Hips", "Idle_Arms_Crossed"]},
	"Walk_Weary": {"pace": 0.8, "idles": ["Idle_Weary", "Idle", "Idle_Weary"]},
	"Walk_Limp": {"pace": 0.8, "idles": ["Idle", "Idle_Weary", "Idle_Hands_On_Hips"]},
	"Walk_Stick": {"pace": 0.75, "idles": ["Idle_Stick"]},
	"Walk_Drunk": {"pace": 1.0, "idles": ["Idle_Weary", "Idle_Wait", "Idle"]},
}
const OLD: Array[String] = ["Walk_Stick", "Walk_Weary", "Walk_Hands_Behind", "Walk_Limp"]
const GREYING: Array[String] = ["Walk_Hands_Behind", "Walk_Weary", "Walk_Casual", "Walk_Limp"]
const YOUNG: Array[String] = ["Walk_Rushed", "Walk_Cool", "Walk_Easy", "Walk_Pockets"]
const HEAVY: Array[String] = ["Walk_Heavy", "Walk_Proud", "Walk_Casual"]
const ANYONE: Array[String] = ["Walk_Casual", "Walk_Easy", "Walk_Cool", "Walk_Pockets", "Walk_Proud", "Walk_Hands_Behind", "Walk_Weary"]
const KINGS: Array[String] = ["Walk_Swagger", "Walk_Strut", "Walk_Cool", "Walk_Heavy"]
const BOYZ: Array[String] = ["Walk_Cool", "Walk_Strut", "Walk_Rushed", "Walk_Easy"]
const GUARDS: Array[String] = ["Walk_Proud", "Walk_Stiff"]
## With something in their hands: a sack or a bag, or both arms round a crate.
const LOADED_WALK := "Walk_Casual"
const CRATE_WALK := "Walk_Carry"


## The walk that suits somebody, by their looks (NpcLook) and faction.
static func pick(id: String, look: Dictionary, faction: String) -> String:
	var face: Dictionary = look.get("face", {})
	var age: float = face.get("age", 0.4)
	var pool := ANYONE
	match faction:
		"recyclers":
			return "Walk_Casual"  # Side by side, one of them behind a cart.
		"kronos_kings":
			pool = KINGS
		"jakobs_boyz":
			pool = BOYZ
		"wesland", "dagbore", "morami":
			pool = GUARDS
		_:
			if age > 0.8:
				pool = OLD
			elif age > 0.62:
				pool = GREYING
			elif age < 0.2:
				pool = YOUNG
			elif float(look.get("build", 1.0)) > 1.07:
				pool = HEAVY
	return pool[absi(hash(id + "walk")) % pool.size()]


static func pace(walk: String) -> float:
	return (WALKS.get(walk, WALKS["Walk_Casual"]) as Dictionary)["pace"]


## How they stand about, their usual way first: `own` if they have one.
static func idles(walk: String, own: String) -> Array[String]:
	var ways: Array[String] = []
	if own != "":
		ways.append(own)
	for way: String in (WALKS.get(walk, WALKS["Walk_Casual"]) as Dictionary)["idles"]:
		if walk == "Walk_Stick" or own == "" or (way != own and ways.size() < 3):
			ways.append(way)
	return ways
